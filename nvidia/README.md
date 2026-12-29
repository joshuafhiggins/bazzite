# NVIDIA desktop images

Both variants use the standard Bazzite kernel and the same Universal Blue
NVIDIA userspace packages. The build replaces the five prebuilt modules
before generating the initramfs. Use `modinfo -F license nvidia` to check
which module is installed. The open driver reports `Dual MIT/GPL` and the
proprietary driver reports `NVIDIA`.

The open build applies the negativo17 akmod's patches first, then the
[Universal Blue OGC patches](https://github.com/ublue-os/akmods/tree/90628efbc9fd0fb4799d39c6de51b5d58fae533f/build_files/nvidia/patches/ogc)
and NVIDIA community fixes [1542](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1542),
[1705](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1705) and
[1706](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1706).
The last patch reuses the helpers and include from 1705. The proprietary
build uses the matching NVIDIA installer without the open patches.
When updating the driver, refresh both hashes in
`build_files/fork/build-nvidia.sh` and check for patches merged upstream.

CI signs modules with the `NVIDIA_MODULE_KEY` secret. Its public certificate
is `module-signing.der`. The Cosign image key is independent. Local builds
without this secret produce unsigned modules.

With Secure Boot disabled for the first boot, run
`ujust enroll-custom-secure-boot-key` and choose a one-time password.
Reboot, select **Enroll MOK**, **Continue**, then **Yes**. Enter the password
and reboot. Verify that `mokutil --test-key /usr/share/ublue-os/nvidia-module-signing.der`
reports the key is enrolled before enabling Secure Boot. Keep the original
Universal Blue certificate enrolled.
