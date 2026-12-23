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
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' "${LONA_LEVEL:-19}" '-b' '1M')
file_permissions=(
    ["/etc/shadow"]="0:0:400"
    ["/etc/gshadow"]="0:0:400"
    ["/etc/sudoers.d"]="0:0:750"
    ["/etc/sudoers.d/live"]="0:0:440"
)
