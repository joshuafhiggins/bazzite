#!/usr/bin/env bash
# Keep the NVIDIA userspace RPMs and rebuild just the kernel modules.
set -euo pipefail

kernel=$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)
version=$(rpm -q --qf '%{VERSION}' nvidia-driver)
echo "Building $NVIDIA_FLAVOR $version for $kernel"
if [[ $version != 620.85.02 ]]; then
    echo "Update the pinned NVIDIA sources, checksums and patches for $version" >&2
    exit 1
fi

work=$(mktemp -d /var/tmp/nvidia-build.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
cd "$work"

case "$NVIDIA_FLAVOR" in
    nvidia-open)
        # Use the source RPM and compatibility patches from the same akmod release.
        curl -fsSL --retry 5 --retry-all-errors -o akmod.rpm \
            "https://negativo17.org/repos/nvidia/fedora-45/x86_64/akmod-nvidia-$version-2.fc45.x86_64.rpm"
        echo "4f7d4a348a9c44007b9e5ca699a420d7d19bf7d5ac277967a72680a28bb9c201  akmod.rpm" | sha256sum -c -
        rpm2cpio akmod.rpm | cpio -id --quiet
        rpm2cpio usr/src/akmods/*.src.rpm | cpio -id --quiet
        mkdir src
        tar -xzf "open-gpu-kernel-modules-$version.tar.gz" -C src --strip-components=1
        cd src
        git apply --whitespace=nowarn ../38c5*.patch ../fa9a*.patch ../2cc9*.patch ../6991*.patch \
            /ctx/nvidia/patches/*.patch
        modules="kernel-open"
        license="Dual MIT/GPL"
        ;;
    nvidia-proprietary)
        installer="NVIDIA-Linux-x86_64-$version.run"
        curl -fsSL --retry 5 --retry-all-errors -o "$installer" \
            "https://download.nvidia.com/XFree86/Linux-x86_64/$version/$installer"
        echo "7e4d8a1e690ca3d4b9bd5650d19450b864ef970eb4d0a8b3a74dfcb84395e534  $installer" | sha256sum -c -
        # Extract just the proprietary objects and kernel interface, without running the installer.
        start=$(awk -F= '/^skip=[0-9]+$/ { print $2; exit }' "$installer")
        tail -n "+${start:?Missing NVIDIA archive offset}" "$installer" | zstd -dc | tar -xf - kernel
        rm "$installer"
        cd kernel
        modules=.
        license=NVIDIA
        ;;
    *) echo "Unknown NVIDIA flavor $NVIDIA_FLAVOR" >&2; exit 1 ;;
esac

# The runner's running kernel differs from the kernel in the target image.
headers="/usr/src/kernels/$kernel"
if ! make -j"$(nproc)" modules SYSSRC="$headers" SYSOUT="$headers" >build.log 2>&1; then
    grep -iE 'error:|fatal:' build.log | head -50 || true
    tail -50 build.log
    exit 1
fi

[[ $(modinfo -F license "$modules/nvidia.ko") == "$license" ]]
mkdir /var/tmp/nvidia-modules
for module in "$modules"/nvidia{,-drm,-modeset,-peermem,-uvm}.ko; do
    [[ $(modinfo -F version "$module") == "$version" ]]
    [[ $(modinfo -F vermagic "$module") == "$kernel "* ]]
    strip --strip-debug -o "/var/tmp/nvidia-modules/${module##*/}" "$module"
done
