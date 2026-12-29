#!/usr/bin/env bash
set -euo pipefail

version="${DARLING_VERSION:?DARLING_VERSION is required}"
arch="${DARLING_ARCH:?DARLING_ARCH is required}"
download_dir="${DARLING_DOWNLOAD_DIR:?DARLING_DOWNLOAD_DIR is required}"
initialize_prefix="${DARLING_INITIALIZE_PREFIX:-true}"

export DEBIAN_FRONTEND=noninteractive
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
  xz-utils libegl1 libgl1 libopengl0 libgles1 libgles2 libglu1-mesa \
  ocl-icd-libopencl1 libvulkan1 libgbm1 libx11-6 libxcursor1 libxext6 libxi6 libxrandr2 \
  libxkbfile1 libxkbcommon0 libwayland-client0 libwayland-cursor0 libwayland-egl1 \
  libcairo2 libfontconfig1 libfreetype6 libpng16-16t64 libjpeg-turbo8 libgif7 libtiff6 \
  libdbus-1-3 libpulse0 libfuse2t64 libllvm21 libavcodec62 libavformat62 libavutil60 \
  libswresample6 libswscale9

if [[ -d /opt/darling ]]; then
  if [[ -x /opt/darling/bin/darling ]]; then
    /opt/darling/bin/darling shutdown || true
  fi
  sudo rm -rf /opt/darling
fi

sudo tar -xJf "${download_dir}/${version}-macho.tar.xz" -C /
sudo tar -xJf "${download_dir}/${version}-host-${arch}.tar.xz" -C /
rm -rf "$download_dir"

if ! grep -qxF '/opt/darling/bin' "$GITHUB_PATH" 2>/dev/null; then
  echo '/opt/darling/bin' >>"$GITHUB_PATH"
fi

if [[ "$initialize_prefix" == 'true' ]]; then
  if ! /opt/darling/bin/darling prefix detect >/dev/null 2>&1; then
    /opt/darling/bin/darling prefix create
  fi

  # The first container start after `darling prefix create` mirrors the image
  # directories and records a stamp, printing a notice. Warm the prefix up
  # during setup so it cannot contaminate the output from `darling exec` commands.
  if ! /opt/darling/bin/darling shell /usr/bin/true; then
    /opt/darling/bin/darling shutdown || true
    exit 1
  fi
  /opt/darling/bin/darling shutdown
fi

echo "Installed Darling ${version} (${arch})."
