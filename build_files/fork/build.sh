#!/usr/bin/env bash
#
# Customizations for this fork, kept in one place so upstream rebases only
# touch the single line that calls this script from build_files/build.sh.
#
set -xeuo pipefail

echo "::group::Fork customizations"
trap 'echo "::endgroup::"' EXIT

# -- Helium browser --
# The copr repo is passed only to this install, so it never ships enabled. This
# skips `dnf5 copr enable`, whose copr API call hangs on the gitcoffee runners.
echo "==> Installing Helium..."
mkdir -p "$(realpath -m /opt)"
helium_repo="https://download.copr.fedorainfracloud.org/results/imput/helium"
dnf5 -y install \
    --repofrompath="copr-helium,${helium_repo}/fedora-$(rpm -E %fedora)-$(uname -m)/" \
    --setopt=copr-helium.gpgcheck=1 \
    --setopt=copr-helium.gpgkey="${helium_repo}/pubkey.gpg" \
    helium-bin

# /opt points at /var/opt on the booted system, which is not part of the image.
# Keep Helium in /usr/lib/opt and link it back at boot via tmpfiles.d.
mkdir -p /usr/lib/opt
mv "$(realpath /opt/helium)" /usr/lib/opt/helium

# -- ZSH as the default shell for new users --
echo "==> Installing ZSH..."
dnf5 -y install zsh
sed -i 's|^SHELL=.*|SHELL=/usr/bin/zsh|' /etc/default/useradd

# -- Ghostty terminal --
# Terra is still enabled at this point in the build (finalize.sh disables it).
echo "==> Installing Ghostty..."
dnf5 -y install ghostty

# -- reims-vgpu build dependencies --
# Lets reims-vgpu's install script build in place on the immutable image.
# mesa-libgbm-devel must come from terra-mesa to match Bazzite's patched Mesa;
# NVIDIA builds have already disabled that repo by now, so enable it here.
echo "==> Installing reims-vgpu build dependencies..."
dnf5 -y install --enablerepo=terra-mesa \
    gcc-c++ git ninja-build cmake clang \
    glib2-devel pixman-devel libslirp-devel libfdt-devel \
    pipewire-devel pulseaudio-libs-devel alsa-lib-devel \
    libusb1-devel spice-server-devel gnutls-devel \
    libX11-devel libXext-devel libXrandr-devel libXcursor-devel \
    libXi-devel libXfixes-devel libXScrnSaver-devel libXtst-devel \
    libxkbcommon-devel wayland-devel libdecor-devel libglvnd-devel \
    libdrm-devel mesa-libgbm-devel dbus-devel systemd-devel gtk3-devel
