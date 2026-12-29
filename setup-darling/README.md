# setup-darling

Install a [Darling](https://www.darlinghq.org/) nightly build on Ubuntu 26.04
runners to run macOS software on Linux.

The action validates the runner, installs Darling's required runtime
dependencies, downloads and verifies the requested nightly build, installs it
to `/opt/darling`, adds `/opt/darling/bin` to `PATH`, and optionally initializes
the Darling prefix.

## Usage

```yaml
- name: Setup Darling
  uses: chawyehsu/actions/setup-darling@main
  # with:
  #   version: latest            # latest, YYYYMMDD, or darling-YYYYMMDD-<commit>
  #   cache: true                # cache downloaded nightly archives
  #   initialize-prefix: true    # create the Darling prefix

- name: Run a macOS command
  run: darling shell /usr/bin/sw_vers
```

## Inputs

| Input | Default | Description |
| --- | --- | --- |
| `version` | `latest` | Darling nightly version: `latest`, a build date `YYYYMMDD`, or a full build identifier such as `darling-20261228-589edfaa27`. |
| `cache` | `true` | Cache downloaded archives with GitHub Actions cache. |
| `initialize-prefix` | `true` | Run `darling prefix create` after installation. Respects `DPREFIX` if set, otherwise uses `~/.darling`. |

## Outputs

| Output | Description |
| --- | --- |
| `version` | Resolved full Darling build identifier. |

## Supported runners

Ubuntu 26.04 on x86-64 or arm64 (`ubuntu-26.04`, `ubuntu-26.04-arm`, and
`ubuntu-latest`). Other runners fail fast. Darling nightly builds are built
against Ubuntu 26.04's libraries, so older Ubuntu releases are not supported.

## Security

This action provisions the runner with elevated privileges: it installs system
packages with `sudo`, extracts Darling into `/opt/darling` as root, and sets up
Darling's setuid-root launcher, which runs third-party nightly binaries.
`SHA256SUMS` comes from the same download bucket as the archives, so checksum
verification confirms integrity rather than independent authenticity. Use this
action only where that trust boundary is acceptable, and avoid combining it with
untrusted code or long-lived self-hosted runners.

## Notes

- Required runtime dependencies from Darling's Ubuntu 26.04 instructions are
  installed automatically. Optional packages such as sound fonts, SANE, and
  XTEST are not installed.
- Nightly builds are untested snapshots and are kept for about 7 days, so a
  pinned build date will eventually stop being available.
- Downloads are cached per build and architecture and verified against
  `SHA256SUMS` on every run, including cache hits. Old cache entries are left
  to GitHub Actions' built-in eviction policy.
- When `initialize-prefix` is enabled, the action starts and stops the prefix
  once so Darling finishes its initial image directory sync during setup. This
  keeps later `darling exec` output free of the one-time
  `The Darling image has changed` notice.
- An existing `/opt/darling` installation is stopped and removed before the
  requested build is extracted. Your Darling prefix is kept.
