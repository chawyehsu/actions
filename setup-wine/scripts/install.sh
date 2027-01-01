#!/usr/bin/env bash
set -euo pipefail

manifest="${WINE_MANIFEST:?WINE_MANIFEST is required}"
download_dir="${WINE_DOWNLOAD_DIR:?WINE_DOWNLOAD_DIR is required}"
initialize_prefix="${WINE_INITIALIZE_PREFIX:-true}"

channel=$(jq -r '.channel' "$manifest")
resolved_version=$(jq -r '.version' "$manifest")

export DEBIAN_FRONTEND=noninteractive

mapfile -t apt_files < <(jq -r '.packages[] | select(.mode == "apt") | .filename' "$manifest")
if [[ "${#apt_files[@]}" -gt 0 ]]; then
  sudo apt-get update
  apt_paths=()
  for file in "${apt_files[@]}"; do
    apt_paths+=("${download_dir}/${file}")
  done
  sudo apt-get install -y --no-install-recommends --allow-downgrades "${apt_paths[@]}"
fi

mapfile -t extract_files < <(jq -r '.packages[] | select(.mode == "extract") | .filename' "$manifest")
for file in "${extract_files[@]}"; do
  sudo dpkg-deb -x "${download_dir}/${file}" /
done

wine_bin="/opt/wine-${channel}/bin"
if [[ ! -x "${wine_bin}/wine" ]]; then
  echo "::error::Wine installation did not provide ${wine_bin}/wine." >&2
  exit 1
fi

if ! grep -qxF "$wine_bin" "$GITHUB_PATH" 2>/dev/null; then
  echo "$wine_bin" >>"$GITHUB_PATH"
fi

if [[ "$initialize_prefix" == 'true' ]]; then
  prefix="${WINEPREFIX:-$HOME/.wine}"

  # Wine creates and initializes the prefix on first use and may prompt for
  # Mono/Gecko. Warm the prefix up during setup so later commands start clean.
  if ! WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml=' WINEPREFIX="$prefix" \
    "${wine_bin}/wine" wineboot -u; then
    WINEPREFIX="$prefix" "${wine_bin}/wineserver" -k >/dev/null 2>&1 || true
    exit 1
  fi
  if ! WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml=' WINEPREFIX="$prefix" \
    "${wine_bin}/wine" cmd /c exit; then
    WINEPREFIX="$prefix" "${wine_bin}/wineserver" -k >/dev/null 2>&1 || true
    exit 1
  fi
  WINEPREFIX="$prefix" "${wine_bin}/wineserver" -w
fi

rm -rf "$download_dir"

echo "Installed Wine ${resolved_version}."
