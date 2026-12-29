#!/usr/bin/env bash
#
# Remove packages and configurations that conflict with NVIDIA drivers.
#
# Removes incompatible firmware and utilities.
#
set -xeuo pipefail

echo "::group::Remove Nvidia conflicts"
trap 'echo "::endgroup::"' EXIT

# -- Remove conflicting firmware and ROCm packages --
# nvidia-gpu-firmware conflicts with NVIDIA proprietary drivers.
echo "==> Removing conflicting firmware..."
dnf5 -y remove \
    nvidia-gpu-firmware \
    rocm-opencl \
    rocm-clinfo \
    rocm-smi

# -- Remove nvidia-deck configuration on non-deck images --
# The nvidia-deck.conf is only relevant for Steam Deck images.
if ! grep -q "deck" <<< "${IMAGE_NAME}"; then
    echo "    Removing nvidia-deck.conf (not a deck image)..."
    rm -f /usr/lib/modprobe.d/nvidia-deck.conf
fi
