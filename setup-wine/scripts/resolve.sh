#!/usr/bin/env bash
set -euo pipefail

WINEHQ_BASE_URL='https://dl.winehq.org/wine-builds/ubuntu'
manifest="${WINE_MANIFEST:?WINE_MANIFEST is required}"

fail() {
  echo "::error::$*" >&2
  exit 1
}

if [[ ! -r /etc/os-release ]]; then
  fail 'Cannot read /etc/os-release; setup-wine supports Ubuntu 24.04 and 26.04 x86-64 runners only.'
fi

# shellcheck disable=SC1091
. /etc/os-release

if [[ "${ID:-}" != 'ubuntu' ]]; then
  fail "setup-wine supports Ubuntu 24.04 and 26.04 x86-64 runners only (detected: ${PRETTY_NAME:-unknown})."
fi

case "${VERSION_ID:-}" in
  24.04)
    distro='noble'
    ;;
  26.04)
    distro='resolute'
    ;;
  *)
    fail "setup-wine supports Ubuntu 24.04 and 26.04 x86-64 runners only (detected: ${PRETTY_NAME:-unknown})."
    ;;
esac

if [[ "$(uname -m)" != 'x86_64' ]]; then
  fail "setup-wine supports x86-64 runners only (detected: $(uname -m)). Windows x86-64 binaries on ARM64 require an emulation layer such as Hangover/FEX."
fi

arch='x86_64'

for cmd in curl gzip awk jq dpkg; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    fail "Required command '$cmd' is not available on this runner."
  fi
done

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

index_url="${WINEHQ_BASE_URL}/dists/${distro}/main/binary-amd64/Packages.gz"
if ! curl -fsSL --retry 3 --retry-delay 2 "$index_url" | gzip -dc > "$tmpdir/Packages"; then
  fail "Failed to download the WineHQ package index for Ubuntu ${VERSION_ID} (${distro})."
fi

awk -v RS='' -F '\n' '
  {
    pkg = ""; ver = ""; file = ""; sha = "";
    for (i = 1; i <= NF; i++) {
      line = $i;
      sub(/\r$/, "", line);
      if (line ~ /^Package: /) pkg = substr(line, 10);
      else if (line ~ /^Version: /) ver = substr(line, 10);
      else if (line ~ /^Filename: /) file = substr(line, 11);
      else if (line ~ /^SHA256: /) sha = substr(line, 9);
    }
    if (pkg != "" && ver != "" && file != "" && sha != "") {
      printf "%s\t%s\t%s\t%s\n", pkg, ver, file, sha;
    }
  }
' "$tmpdir/Packages" > "$tmpdir/packages.tsv"

if [[ ! -s "$tmpdir/packages.tsv" ]]; then
  fail "The WineHQ package index for Ubuntu ${VERSION_ID} (${distro}) is empty."
fi

requested="${WINE_VERSION:-stable}"
channel=''
exact=''

case "$requested" in
  latest)
    channel='stable'
    ;;
  stable | devel | staging)
    channel="$requested"
    ;;
  *@*)
    channel="${requested%%@*}"
    exact="${requested#*@}"
    case "$channel" in
      stable | devel | staging) ;;
      *) fail "Invalid version '$requested'. Expected latest, stable, devel, staging, or <channel>@<package-version>." ;;
    esac
    [[ -n "$exact" ]] || fail "Invalid version '$requested': the package version after '@' is empty."
    ;;
  *)
    matches=$(awk -F '\t' -v v="$requested" '
      $1 ~ /^wine-(stable|devel|staging)$/ && $2 == v { print $1 }
    ' "$tmpdir/packages.tsv" | sort -u)
    match_count=$(printf '%s\n' "$matches" | grep -c . || true)
    if [[ "$match_count" -eq 0 ]]; then
      fail "Wine version '$requested' is not available for Ubuntu ${VERSION_ID} (${distro})."
    fi
    if [[ "$match_count" -gt 1 ]]; then
      channels=$(sed 's/^wine-//' <<<"$matches" | paste -sd ',' - | sed 's/,/, /g')
      fail "Wine version '$requested' matches multiple channels (${channels}); specify '<channel>@${requested}'."
    fi
    channel="${matches#wine-}"
    exact="$requested"
    ;;
esac

base="wine-${channel}"

get_row() {
  awk -F '\t' -v p="$1" -v v="$package_version" '
    $1 == p && $2 == v { print; found = 1; exit }
    END { if (!found) exit 1 }
  ' "$tmpdir/packages.tsv"
}

if [[ -n "$exact" ]]; then
  if ! awk -F '\t' -v p="$base" -v v="$exact" '
    $1 == p && $2 == v { found = 1; exit }
    END { exit !found }
  ' "$tmpdir/packages.tsv"; then
    fail "Wine ${channel} version '${exact}' is not available for Ubuntu ${VERSION_ID} (${distro})."
  fi
  package_version="$exact"
else
  package_version=''
  while IFS= read -r candidate; do
    [[ -n "$candidate" ]] || continue
    if [[ -z "$package_version" ]] || dpkg --compare-versions "$candidate" gt "$package_version"; then
      package_version="$candidate"
    fi
  done < <(awk -F '\t' -v p="$base" '$1 == p { print $2 }' "$tmpdir/packages.tsv")
  if [[ -z "$package_version" ]]; then
    fail "No Wine ${channel} packages were found for Ubuntu ${VERSION_ID} (${distro})."
  fi
fi

packages_json='[]'

add_package() {
  local pkg="$1"
  local mode="$2"
  local row relpath sha filename

  if ! row=$(get_row "$pkg"); then
    fail "Required WineHQ package '${pkg}' version '${package_version}' is not available for Ubuntu ${VERSION_ID} (${distro})."
  fi

  IFS=$'\t' read -r _ _ relpath sha <<<"$row"
  filename="${relpath##*/}"

  packages_json=$(jq -n \
    --argjson list "$packages_json" \
    --arg package "$pkg" \
    --arg filename "$filename" \
    --arg path "$relpath" \
    --arg url "${WINEHQ_BASE_URL}/${relpath}" \
    --arg sha256 "$sha" \
    --arg mode "$mode" \
    '$list + [{
      package: $package,
      filename: $filename,
      path: $path,
      url: $url,
      sha256: $sha256,
      mode: $mode
    }]')
}

if [[ "$distro" == 'noble' ]]; then
  # WineHQ's noble wine-<channel> package is a small meta package that also
  # depends on the i386 package. Install the amd64 package through apt so its
  # runtime dependencies are resolved, then extract the meta package for the
  # wine wrapper and shared data without pulling in i386.
  add_package "${base}-amd64" apt
  add_package "$base" extract
else
  # On Ubuntu 26.04 WineHQ ships a single WoW64 package.
  add_package "$base" apt
fi

resolved_version="${channel}@${package_version}"

mkdir -p "$(dirname "$manifest")"
jq -n \
  --arg version "$resolved_version" \
  --arg package_version "$package_version" \
  --arg channel "$channel" \
  --arg distro "$distro" \
  --arg arch "$arch" \
  --arg base_url "$WINEHQ_BASE_URL" \
  --argjson packages "$packages_json" \
  '{
    version: $version,
    package_version: $package_version,
    channel: $channel,
    distro: $distro,
    arch: $arch,
    base_url: $base_url,
    packages: $packages
  }' > "$manifest"

{
  echo "version=${resolved_version}"
  echo "distro=${distro}"
  echo "arch=${arch}"
} >> "$GITHUB_OUTPUT"

echo "Resolved Wine ${resolved_version} (Ubuntu ${VERSION_ID} ${arch})."
