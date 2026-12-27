# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

### Changed

- Dependency updates
  - Upgrade `actions/checkout` from `v4` to `v7`.

### Fixed

## [1.2.0] - 2026-12-02

### Added

- Add the `k3s-node-template` module for the K3s node VMs. It installs Ubuntu 24.04 directly from the 24.04 live-server ISO with a GRUB boot command, so there is no release upgrade. It installs all updates, adds the PAM users and the automation CA from `shared/`, turns off ufw as K3s recommends, and locks down sshd. It does not install Docker, Ansible or Terraform. Its user-data keeps the security suite on and installs only `qemu-guest-agent` and `sudo` ([DEVSECOPS-74](https://raulstechtips.atlassian.net/browse/DEVSECOPS-74))

### Changed

- Move the files that more than one template needs into `shared/`: `shared/cloud-init/99-pve.cfg`, `shared/pam-users/pam_users.sh`, `shared/automation-ca/automation_ca.sh` and `shared/sshd-lockdown/sshd_lockdown.sh`. `ubuntu-24-04-template` uses them from there. The files and the template that it builds do not change. The CI validate step now checks a copy with `modules/<module>/` and `shared/` ([DEVSECOPS-74](https://raulstechtips.atlassian.net/browse/DEVSECOPS-74))
- Share the autoinstall user-data: `shared/cloud-init/user-data.pkrtpl.hcl` replaces `modules/<module>/http/user-data.pkrtpl.hcl`. Each module gives its `packages` list and `disable_security_suite` in its `templatefile()` call. The user-data of `ubuntu-24-04-template` does not change (the rendered file is byte-identical) ([DEVSECOPS-74](https://raulstechtips.atlassian.net/browse/DEVSECOPS-74))

## [1.1.1] - 2026-12-01

### Fixed

- Keep the DHCP address and route of the build VM while the Ubuntu installer applies its network config, with an autoinstall `network` section (`dhcp4: true`, `critical: true`) for all `en*` interfaces. Before, the installer could see no default route at the moment it configured apt, then installed from the ISO only and failed with `Unable to locate package qemu-guest-agent`. This happened on a network where the DHCP answer takes about 180 ms ([DEVSECOPS-151](https://raulstechtips.atlassian.net/browse/DEVSECOPS-151))

## [1.1.0] - 2026-11-30

### Added

- Add the optional `storage_pool` variable to `ubuntu-24-04-template`, default `local-lvm`. It is the Proxmox storage ID for the template disk and the cloud-init drive, which were fixed to `local-lvm` before. Var files that do not set it build the same template as before. The ISO storage (`iso_storage_pool = "local"`) does not change ([DEVSECOPS-78](https://raulstechtips.atlassian.net/browse/DEVSECOPS-78))
- Add the optional `bridge` variable to `ubuntu-24-04-template`, default `vmbr0`. It is the Proxmox bridge or SDN VNet name for the network card of the build VM, which was fixed to `vmbr0` before. Var files that do not set it build the same template as before ([DEVSECOPS-78](https://raulstechtips.atlassian.net/browse/DEVSECOPS-78))

## [1.0.0] - 2026-11-28

### Added

- Add the `ubuntu-24-04-template` module. It is a Packer `proxmox-iso` template (`hashicorp/proxmox` plugin `1.1.8`) that builds an Ubuntu 24.04 VM template on Proxmox: it boots the Ubuntu 20.04 ISO and upgrades the release twice, then installs Docker, Ansible and Terraform, adds the PAM users and the automation CA, and locks down sshd. Its files are the same as in the earlier pre-release tag `ubuntu-24-04-template/v1.0.0-rc1`
- Release the whole repository by hand with the Jenkins `releaseConfigurablePipeline()`. A release is the tag `X.Y.Z` and the released `CHANGELOG.md`. A build uses `modules/<module>/` from the release tag ([DEVSECOPS-219](https://raulstechtips.atlassian.net/browse/DEVSECOPS-219))

### Changed

- Remove the GitHub Actions `release.yml` workflow, which made the tag `<module>/v<version>` on a module-only commit and a GitHub Release. GitHub Actions still runs `ci.yml` on pull requests and on `main` ([DEVSECOPS-219](https://raulstechtips.atlassian.net/browse/DEVSECOPS-219))

[Unreleased]: https://github.com/raulstechtips/proxmox-packer-modules/compare/1.2.0...HEAD
[1.2.0]: https://github.com/raulstechtips/proxmox-packer-modules/compare/1.1.1...1.2.0
[1.1.1]: https://github.com/raulstechtips/proxmox-packer-modules/compare/1.1.0...1.1.1
[1.1.0]: https://github.com/raulstechtips/proxmox-packer-modules/compare/1.0.0...1.1.0
[1.0.0]: https://github.com/raulstechtips/proxmox-packer-modules/releases/tag/1.0.0
