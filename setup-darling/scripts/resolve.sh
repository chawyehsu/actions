#!/usr/bin/env bash
set -euo pipefail

BUCKET_URL='https://objectstorage.eu-frankfurt-1.oraclecloud.com/n/frkl6trjljgg/b/darlinghq/o'

fail() {
  echo "::error::$*" >&2
  exit 1
}

if [[ ! -r /etc/os-release ]]; then
  fail 'Cannot read /etc/os-release; setup-darling supports Ubuntu 26.04 runners only.'
fi

# shellcheck disable=SC1091
. /etc/os-release

if [[ "${ID:-}" != 'ubuntu' || "${VERSION_ID:-}" != '26.04' ]]; then
  fail "setup-darling supports Ubuntu 26.04 runners only (detected: ${PRETTY_NAME:-unknown})."
fi

case "$(uname -m)" in
  x86_64)
    arch='x86_64'
    ;;
  aarch64 | arm64)
    arch='arm64'
    ;;
  *)
    fail "setup-darling supports x86-64 and arm64 runners only (detected: $(uname -m))."
    ;;
esac

for cmd in curl jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    fail "Required command '$cmd' is not available on this runner."
  fi
done

requested="${DARLING_VERSION:-latest}"
listing=$(curl -fsSL --retry 3 --retry-delay 2 \
  "${BUCKET_URL}?fields=name,size,timeModified&delimiter=/&limit=1000&prefix=nightly/")

dates=$(jq -r '.prefixes[]? // empty' <<<"$listing" |
  sed -nE 's#^nightly/([0-9]{8})/$#\1#p' |
  sort -u)

if [[ -z "$dates" ]]; then
  fail 'No Darling nightly builds were found.'
fi

latest_date=$(tail -n 1 <<<"$dates")

case "$requested" in
  latest)
    date="$latest_date"
    requested_build=''
    ;;
  [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9])
    date="$requested"
    requested_build=''
    ;;
  darling-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-*)
    date="${requested#darling-}"
    date="${date%%-*}"
    requested_build="$requested"
    ;;
  *)
    fail "Invalid version '$requested'. Expected 'latest', YYYYMMDD, or darling-YYYYMMDD-<commit>."
    ;;
esac

if ! grep -qx "$date" <<<"$dates"; then
  fail "Darling nightly build for date '$date' is not available."
fi

folder_listing=$(curl -fsSL --retry 3 --retry-delay 2 \
  "${BUCKET_URL}?fields=name,size,timeModified&delimiter=/&limit=1000&prefix=nightly/${date}/")

builds=$(jq -r '.objects[]?.name // empty' <<<"$folder_listing" |
  sed -nE "s#^nightly/${date}/(darling-${date}-[0-9a-f]+)-macho\\.tar\\.xz\$#\\1#p" |
  sort -u)

if [[ -z "$builds" ]]; then
  fail "No Darling nightly build was found for date '$date'."
fi

if [[ -n "$requested_build" ]]; then
  if ! grep -qx "$requested_build" <<<"$builds"; then
    fail "Darling build '$requested_build' is not available in nightly/${date}/."
  fi
  build="$requested_build"
else
  build_count=$(wc -l <<<"$builds")
  if [[ "$build_count" -ne 1 ]]; then
    fail "Multiple Darling builds were found for date '$date'; specify the full build ID instead."
  fi
  build="$builds"
fi

for suffix in '-macho.tar.xz' "-host-${arch}.tar.xz" '-SHA256SUMS'; do
  expected="nightly/${date}/${build}${suffix}"
  if ! jq -e --arg name "$expected" '.objects[]? | select(.name == $name)' >/dev/null <<<"$folder_listing"; then
    fail "Required archive '${build}${suffix}' is missing from nightly/${date}/."
  fi
done

{
  echo "version=${build}"
  echo "arch=${arch}"
  echo "base-url=${BUCKET_URL}/nightly/${date}"
} >>"$GITHUB_OUTPUT"

echo "Resolved Darling nightly build ${build} (${arch}) from nightly/${date}."
