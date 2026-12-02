#cloud-config
autoinstall:
  version: 1
  locale: en_US
  keyboard:
    layout: us
  updates: security
%{ if disable_security_suite ~}
  apt:
    disable_suites: [security]
%{ endif ~}
  # critical: true keeps the DHCP address and route when the installer
  # applies this config. Without it, the route can be gone for a short time
  # when the installer configures apt, and the install then uses only the ISO.
  network:
    version: 2
    ethernets:
      all-en:
        match:
          name: "en*"
        dhcp4: true
        critical: true
  ssh:
    install-server: true
    allow-pw: false
    disable_root: true
    ssh_quiet_keygen: true
    allow_public_ssh_keys: true
  packages:
%{ for package in packages ~}
    - ${package}
%{ endfor ~}
  storage:
    layout:
      name: direct
    swap:
      size: 0
  user-data:
    package_upgrade: true
    timezone: America/New_York
    users:
      - name: automation
        groups: [adm, sudo]
        lock-passwd: true
        sudo: ALL=(ALL) NOPASSWD:ALL
        shell: /bin/bash
        ssh_authorized_keys:
          - ${build_ssh_public_key}
