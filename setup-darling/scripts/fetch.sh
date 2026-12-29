#!/usr/bin/env bash
set -euo pipefail

version="${DARLING_VERSION:?DARLING_VERSION is required}"
arch="${DARLING_ARCH:?DARLING_ARCH is required}"
base_url="${DARLING_BASE_URL:?DARLING_BASE_URL is required}"
download_dir="${DARLING_DOWNLOAD_DIR:?DARLING_DOWNLOAD_DIR is required}"

macho="${version}-macho.tar.xz"
host="${version}-host-${arch}.tar.xz"
checksums="${version}-SHA256SUMS"

mkdir -p "$download_dir"
cd "$download_dir"

verify() {
  sha256sum -c --ignore-missing "$checksums"
}

have_all_files() {
  [[ -f "$macho" && -f "$host" && -f "$checksums" ]]
}

download() {
  local file
  for file in "$macho" "$host" "$checksums"; do
    echo "Downloading ${file}..."
    curl -fsSL --retry 3 --retry-delay 2 --output "$file" "${base_url}/${file}"
  done
}

if have_all_files; then
  if verify; then
    echo 'Using verified cached Darling downloads.'
    echo 'verified=true' >>"$GITHUB_OUTPUT"
    exit 0
  fi
  echo '::warning::Cached Darling downloads failed checksum verification; downloading them again.'
  rm -f "$macho" "$host" "$checksums"
fi

download

if ! verify; then
  echo '::error::Downloaded Darling archives failed checksum verification.' >&2
  exit 1
fi

echo 'verified=true' >>"$GITHUB_OUTPUT"
