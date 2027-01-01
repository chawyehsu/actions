#!/usr/bin/env bash
set -euo pipefail

manifest="${WINE_MANIFEST:?WINE_MANIFEST is required}"
download_dir="${WINE_DOWNLOAD_DIR:?WINE_DOWNLOAD_DIR is required}"

mkdir -p "$download_dir"
cd "$download_dir"

mapfile -t files < <(jq -r '.packages[].filename' "$manifest")
checksums='SHA256SUMS'

if [[ "${#files[@]}" -eq 0 ]]; then
  echo '::error::No Wine packages were resolved.' >&2
  exit 1
fi

jq -r '.packages[] | "\(.sha256)  \(.filename)"' "$manifest" > "$checksums"

have_all_files() {
  local file
  for file in "${files[@]}"; do
    [[ -f "$file" ]] || return 1
  done
}

verify() {
  sha256sum -c --ignore-missing "$checksums"
}

download() {
  local file url
  for file in "${files[@]}"; do
    url=$(jq -r --arg f "$file" '.packages[] | select(.filename == $f) | .url' "$manifest")
    echo "Downloading ${file}..."
    curl -fsSL --retry 3 --retry-delay 2 --output "$file" "$url"
  done
}

if have_all_files; then
  if verify; then
    echo 'Using verified cached Wine packages.'
    echo 'verified=true' >>"$GITHUB_OUTPUT"
    exit 0
  fi
  echo '::warning::Cached Wine packages failed checksum verification; downloading them again.'
  rm -f "${files[@]}"
fi

download

if ! verify; then
  echo '::error::Downloaded Wine packages failed checksum verification.' >&2
  exit 1
fi

echo 'verified=true' >>"$GITHUB_OUTPUT"
