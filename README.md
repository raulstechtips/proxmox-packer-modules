# proxmox-packer-modules

Packer modules that build VM templates on Proxmox. This repository is public
and holds no secret. The var files that select a module and an environment are
in `proxmox-packer-config`.

## Layout

```
Jenkinsfile        the release job, releaseConfigurablePipeline()
CHANGELOG.md       the changes of each release
modules/
  ubuntu-24-04-template/
    template.pkr.hcl
    http/          cloud-init user-data
    files/         files and scripts that the build copies to the VM
```

One folder is one module.

## Versions and releases

The repository has one version, `X.Y.Z`. A release tags the whole repository,
so one release can hold changes to more than one module. A build checks out the
release tag and uses `modules/<module>/`.

`CHANGELOG.md` records each change and the reason for it. Add your entry under
`## [Unreleased]` in the same pull request as the change, in `### Added`,
`### Changed` or `### Fixed`.

To make a release:

1. Make sure `CHANGELOG.md` has at least one `- ` entry under `## [Unreleased]`.
2. In Jenkins, open the `main` job of this repository.
3. Click **Build with Parameters**.
4. Set `RELEASE_VERSION` to the new version, for example `1.1.0`. It must be
   higher than the latest `X.Y.Z` tag.
5. Start the build.

The job moves the `[Unreleased]` entries under `## [X.Y.Z] - <date>`, commits
`release: X.Y.Z` to `main`, and pushes the tag `X.Y.Z`. Push and pull request
builds of the job do nothing.

**A tag never moves and never gets deleted.** To change a module, make a new
release.

The older tags in the form `<module>/vX.Y.Z`, for example
`ubuntu-24-04-template/v1.0.0-rc1`, stay for the var files that still pin them.
No new tag of that form is made.

## Checks

`ci.yml` runs in GitHub Actions on each pull request and each merge into
`main`: `packer fmt`, a check for IP addresses, private keys and UUIDs,
actionlint and shellcheck, and `packer validate` for each module with fake
values.
