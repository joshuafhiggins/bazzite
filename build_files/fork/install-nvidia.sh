#!/usr/bin/env bash
# Run offline with the signing key mounted only for this step, before dracut.
set -euo pipefail

kernel=$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)
key=/run/secrets/NVIDIA_MODULE_KEY
cert=/usr/share/ublue-os/nvidia-module-signing.der
dest="/usr/lib/modules/$kernel/extra/nvidia"

if [[ -s $key ]]; then
    install -Dm644 /ctx/nvidia/module-signing.der "$cert"
    diff <(openssl pkey -in "$key" -pubout) <(openssl x509 -inform DER -in "$cert" -pubkey -noout)
elif [[ $IMAGE_BRANCH == local || $IMAGE_BRANCH == */merge ]]; then
    echo "Building unsigned NVIDIA modules for development"
else
    echo "NVIDIA_MODULE_KEY is required to publish NVIDIA images" >&2
    exit 1
fi

for module in /var/tmp/nvidia-modules/nvidia{,-drm,-modeset,-peermem,-uvm}.ko; do
    target="$dest/${module##*/}.xz"
    [[ -f $target ]]
    if [[ -s $key ]]; then
        "/usr/src/kernels/$kernel/scripts/sign-file" sha256 "$key" "$cert" "$module"
        [[ -n $(modinfo -F signer "$module") ]]
    fi
    xz --check=crc32 -c "$module" > "$target"
    rm "$module"
done
rmdir /var/tmp/nvidia-modules
depmod -a "$kernel"
modinfo -k "$kernel" nvidia | grep -E '^(filename|version|license|signer|vermagic):'
