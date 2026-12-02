# k3s-node-template
# ---
# Packer template for a K3s node VM template on Proxmox. It installs Ubuntu
# 24.04 directly from the 24.04 live-server ISO (no release upgrade), adds the
# PAM users and the automation CA, turns off ufw as K3s recommends, and locks
# down sshd. It does not install Docker, Ansible or Terraform: K3s brings its
# own container runtime.

packer {
  required_plugins {
    name = {
      version = "1.1.8"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

variable "env" {
  type = string
}

variable "proxmox_api_url" {
  type = string
}

variable "proxmox_api_token_id" {
  type = string
}

variable "proxmox_api_token_secret" {
  type      = string
  sensitive = true
}

variable "proxmox_node" {
  type = string
}

variable "storage_pool" {
  type        = string
  default     = "local-lvm"
  description = "Proxmox storage ID for the template disk and the cloud-init drive."
}

variable "bridge" {
  type        = string
  default     = "vmbr0"
  description = "Proxmox bridge or SDN VNet name for the network card of the build VM."
}

variable "proxmox_iso_file" {
  type        = string
  description = "The Ubuntu 24.04 live-server ISO, for example local:iso/ubuntu-24.04.5-live-server-amd64.iso. The boot command is for its GRUB menu."
}

variable "agent" {
  type = string
}

variable "vm_name" {
  type = string
}

variable "cores" {
  type = string
}

variable "memory" {
  type = string
}

variable "http_bind_address" {
  type = string
}

variable "http_bind_port" {
  type = string
}

variable "build_ssh_public_key" {
  type = string
}

variable "build_ssh_private_key_file" {
  type      = string
  sensitive = true
}

variable "automation_ca_public_key" {
  type = string
}

source "proxmox-iso" "vm-template" {

  proxmox_url              = var.proxmox_api_url
  username                 = var.proxmox_api_token_id
  token                    = var.proxmox_api_token_secret
  insecure_skip_tls_verify = true

  node                 = var.proxmox_node
  vm_name              = "${var.env}-${var.vm_name}-${var.agent}"
  template_description = "K3s node template created by HashiCorp Packer on ${timestamp()}."

  iso_file         = var.proxmox_iso_file
  iso_storage_pool = "local"
  unmount_iso      = true

  qemu_agent = true

  # Terraform makes the disk larger for each VM.
  scsi_controller = "virtio-scsi-pci"
  disable_kvm     = false

  disks {
    disk_size    = "20G"
    format       = "raw"
    storage_pool = var.storage_pool
    type         = "virtio"
  }

  cores  = var.cores
  memory = var.memory

  network_adapters {
    model    = "virtio"
    bridge   = var.bridge
    firewall = "false"
  }

  cloud_init              = true
  cloud_init_storage_pool = var.storage_pool

  # The 24.04 live-server ISO boots GRUB (the 20.04 ISO used isolinux).
  # "e" opens the first menu entry, the cursor goes to the end of the "linux"
  # line, the 4 back spaces remove " ---", and the autoinstall arguments go
  # in its place. F10 boots the edited entry. "\;" keeps GRUB from reading ";"
  # as the end of the command.
  boot_command = [
    "<esc><wait>",
    "e<wait>",
    "<down><down><down><end>",
    "<bs><bs><bs><bs><wait>",
    "autoinstall ds=nocloud-net\\;s=http://${var.http_bind_address}:${var.http_bind_port}/ ---<wait>",
    "<f10><wait>"
  ]
  boot      = "c"
  boot_wait = "10s"

  http_content = {
    "/user-data" = templatefile("${path.root}/../../shared/cloud-init/user-data.pkrtpl.hcl", {
      build_ssh_public_key   = var.build_ssh_public_key
      packages               = ["qemu-guest-agent", "sudo"]
      disable_security_suite = false
    })
    "/meta-data" = ""
  }
  http_bind_address = "0.0.0.0"
  http_port_min     = var.http_bind_port
  http_port_max     = var.http_bind_port

  ssh_username         = "automation"
  ssh_private_key_file = var.build_ssh_private_key_file
  ssh_timeout          = "60m"
}

build {

  name    = "${var.env}-${var.vm_name}-${var.agent}"
  sources = ["source.proxmox-iso.vm-template"]

  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 1; done",
    ]
  }

  # Proxmox gives the cloud-init data on a ConfigDrive.
  provisioner "file" {
    source      = "${path.root}/../../shared/cloud-init/99-pve.cfg"
    destination = "/tmp/99-pve.cfg"
  }

  provisioner "shell" {
    inline = ["sudo cp /tmp/99-pve.cfg /etc/cloud/cloud.cfg.d/99-pve.cfg"]
  }

  # Install all updates, including the security updates, then restart if a
  # package asks for it (for example a new kernel).
  provisioner "shell" {
    inline = [
      "sudo apt-get update -y",
      "sudo DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold' dist-upgrade"
    ]
  }

  provisioner "shell" {
    inline            = ["if [ -f /var/run/reboot-required ]; then sudo reboot; else echo 'No reboot needed'; fi"]
    expect_disconnect = true
    pause_after       = "60s"
  }

  provisioner "shell" {
    inline              = ["echo 'Connected after the update'"]
    start_retry_timeout = "15m"
  }

  provisioner "file" {
    source      = "${path.root}/../../shared/pam-users/pam_users.sh"
    destination = "/tmp/pam_users.sh"
  }

  provisioner "file" {
    source      = "${path.root}/../../shared/automation-ca/automation_ca.sh"
    destination = "/tmp/automation_ca.sh"
  }

  provisioner "file" {
    content     = "${var.automation_ca_public_key}\n"
    destination = "/tmp/infisical_ca.pub"
  }

  provisioner "file" {
    source      = "${path.root}/files/scripts/ufw_off.sh"
    destination = "/tmp/ufw_off.sh"
  }

  provisioner "file" {
    source      = "${path.root}/../../shared/sshd-lockdown/sshd_lockdown.sh"
    destination = "/tmp/sshd_lockdown.sh"
  }

  provisioner "shell" {
    inline = [
      "chmod +x /tmp/pam_users.sh",
      "sudo /tmp/pam_users.sh"
    ]
  }

  provisioner "shell" {
    inline = [
      "chmod +x /tmp/automation_ca.sh",
      "sudo /tmp/automation_ca.sh"
    ]
  }

  provisioner "shell" {
    inline = [
      "chmod +x /tmp/ufw_off.sh",
      "sudo /tmp/ufw_off.sh"
    ]
  }

  # Lock down sshd, then clean up the template. This must stay the last
  # provisioner: after sshd_lockdown.sh, a new login with the build key fails.
  # The installer network files are removed, so that the Proxmox cloud-init
  # values (ipconfig0) set the network of each VM.
  provisioner "shell" {
    inline = [
      "chmod +x /tmp/sshd_lockdown.sh",
      "sudo /tmp/sshd_lockdown.sh",
      "rm -f /tmp/ufw_off.sh /tmp/pam_users.sh /tmp/automation_ca.sh /tmp/99-pve.cfg",
      "echo 'Starting template clean up'",
      "sudo rm /etc/ssh/ssh_host_*",
      "sudo truncate -s 0 /etc/machine-id",
      "sudo apt -y autoremove --purge",
      "sudo apt -y clean",
      "sudo apt -y autoclean",
      "sudo cloud-init clean",
      "sudo rm -f /etc/cloud/cloud.cfg.d/subiquity-disable-cloudinit-networking.cfg /etc/cloud/cloud.cfg.d/90-installer-network.cfg",
      "sudo rm -f /etc/netplan/00-installer-config.yaml /etc/netplan/50-cloud-init.yaml",
      "sudo sync"
    ]
  }

}
