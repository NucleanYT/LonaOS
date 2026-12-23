#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="LonaOS"
iso_label="LONAOS"
iso_publisher="LonaOS <https://github.com/NucleanYT/LonaOS>"
iso_application="LonaOS, started from USB"
iso_version="${LONA_VERSION:?build.sh sets this}"
install_dir="lona"
bootmodes=('bios.syslinux' 'uefi.grub')
arch="x86_64"
pacman_conf="pacman.conf"
kernel_params_x86_64="quiet splash loglevel=3 rd.udev.log_level=3 systemd.show_status=false vt.global_cursor_default=0"
airootfs_image_type="squashfs"
# xz makes the smallest image: a file on a GitHub release can't be bigger than 2 GB
if [ -n "${LONA_QUICK:-}" ]; then airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '3' '-b' '1M')
else airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '1M'); fi
file_permissions=(
    ["/etc/shadow"]="0:0:400"
    ["/etc/gshadow"]="0:0:400"
    ["/etc/sudoers.d"]="0:0:750"
    ["/etc/sudoers.d/live"]="0:0:440"
)
