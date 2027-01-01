# setup-wine

Install [Wine](https://www.winehq.org/) from WineHQ packages on Ubuntu x86-64
runners to run Windows software on Linux.

The action validates the runner, resolves the requested WineHQ channel or
version, downloads and verifies the packages, installs Wine with its required
runtime dependencies, adds the Wine binaries to `PATH`, and optionally
initializes the Wine prefix.

## Usage

```yaml
- name: Setup Wine
  uses: chawyehsu/actions/setup-wine@main
  # with:
  #   version: stable            # stable, devel, staging, latest, or exact version
  #   cache: true                # cache downloaded WineHQ packages
  #   initialize-prefix: true    # create the Wine prefix

- name: Run a Windows command
  run: wine cmd /c echo WIN32_OK
```

## Inputs

| Input | Default | Description |
| --- | --- | --- |
| `version` | `stable` | WineHQ channel or exact package version: `latest` (latest `stable`), `stable`, `devel`, `staging`, `<channel>@<package-version>`, or a package version that uniquely matches one channel. |
| `cache` | `true` | Cache downloaded WineHQ packages with GitHub Actions cache. |
| `initialize-prefix` | `true` | Initialize the Wine prefix after installation. Respects `WINEPREFIX` if set, otherwise uses `~/.wine`. |

## Outputs

| Output | Description |
| --- | --- |
| `version` | Resolved WineHQ channel and package version, formatted as `<channel>@<package-version>`. |

## Supported runners

Ubuntu 24.04 and 26.04 on x86-64 (`ubuntu-24.04`, `ubuntu-26.04`, and
`ubuntu-latest`). Other runners fail fast.

ARM64 Linux runners are not supported in v1. Running x86-64 Windows binaries on
ARM64 requires an emulation layer such as Hangover, FEX, or Box64 rather than
Wine alone.

## Security

This action installs packages with elevated privileges: it resolves WineHQ
packages from WineHQ's per-distro `Packages` index and installs them with
`sudo`. Checksums come from the same WineHQ host as the packages, so
verification confirms integrity rather than independent authenticity. Wine runs
Windows software with the runner user's privileges and is not a sandbox; use it
only where that trust boundary is acceptable.

## Notes

- Only WineHQ's required runtime dependencies are installed; recommended
  packages are not.
- Ubuntu 24.04 uses WineHQ's `wine-<channel>-amd64` package plus the shared
  `wine-<channel>` data package. Ubuntu 26.04 uses WineHQ's single WoW64
  `wine-<channel>` package.
- v1 targets 64-bit Windows executables. 32-bit Windows support is not
  guaranteed.
- Downloads are cached per resolved version, Ubuntu release, and architecture
  and verified on every run, including cache hits. Old cache entries are left to
  GitHub Actions' built-in eviction policy.
- When `initialize-prefix` is enabled, the action warms the prefix with
  `wineboot -u`, a trivial `wine cmd /c exit`, and `wineserver -w`, with
  `WINEDEBUG=-all` and Mono/Gecko prompts disabled for the warm-up. This keeps
  later `wine` output free of first-run prefix creation notices.
- The prefix itself is not cached. Wine prefixes are tied to the Wine version
  and can change on upgrade.
- Wine is a compatibility layer, not Windows. Behavior is best-effort; GUI
  applications need additional setup such as Xvfb. Headless Wine can still emit
  display driver diagnostics (for example `nodrv_CreateWindow` when no X display
  is available); set `WINEDEBUG=-all` in your steps if you need quieter output.
