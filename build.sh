#!/usr/bin/env bash
# Makes the LonaOS image on an Arch-based system such as EndeavourOS:   ./build.sh
#   LODE_SRC=~/LoDE ./build.sh     uses your own copy of LoDE instead of the newest one from GitHub
#   LONA_QUICK=1 ./build.sh        quicker, but a bigger image
# Nothing on your system changes, except that the tools it needs get installed (it asks first).
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
die() { printf '\nLonaOS: %s\n' "$*" >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not with sudo. It asks for your password when needed."
command -v pacman >/dev/null || die "this needs an Arch-based system such as EndeavourOS."
export LONA_DIR="$PWD" LONA_VERSION="$(cat VERSION)" LONA_QUICK="${LONA_QUICK:-}"
WORK="${LONA_WORK:-$PWD/work}"; OUT="${LONA_OUT:-$PWD/out}"
mkdir -p "$WORK" "$OUT"
free=$(df --output=avail -BG "$WORK" | tail -1 | tr -dc 0-9)
[ "$free" -ge 25 ] || [ -n "${LONA_WORK:-}" ] || die "there are only $free GB free here, and it needs about 25."

say "1/4  Tools"
sudo pacman -S --needed archiso base-devel git grub hyprland pixman libdrm inter-font python-fonttools ttf-liberation
have=$(pacman -Q hyprland | cut -d' ' -f2); newest=$(pacman -Si hyprland | sed -n 's/^Version *: //p' | head -1)
[ "$have" = "$newest" ] || die "your Hyprland is $have and Arch has $newest. Update first with: sudo pacman -Syu"

say "2/4  LoDE and LonaOS packages"
if [ -z "${LODE_SRC:-}" ]; then
    rm -rf "$WORK/LoDE"; git clone -q --depth 1 https://github.com/NucleanYT/LoDE "$WORK/LoDE"; LODE_SRC="$WORK/LoDE"
fi
export LODE_SRC; LODE_SRC=$(readlink -f "$LODE_SRC"); echo "LoDE $(cat "$LODE_SRC/VERSION")"
REPO="$WORK/repo"; rm -rf "$REPO"; mkdir -p "$REPO"
for p in lode lonaos lonaos-installer; do
    rm -rf "$WORK/pkg-$p"; cp -r "packages/$p" "$WORK/pkg-$p"
    (cd "$WORK/pkg-$p" && PKGDEST="$REPO" PKGEXT=.pkg.tar.zst makepkg -df --noconfirm)      # -d: they are for the image, not for this computer
done
repo-add -q "$REPO/lonaos.db.tar.gz" "$REPO"/*.pkg.tar.zst

say "3/4  Recipe"
rm -rf "$WORK/profile"; cp -a iso "$WORK/profile"
sed -i "s|@REPO@|$REPO|" "$WORK/profile/pacman.conf"
T="$WORK/profile/grub/themes/lonaos"
for size in 16 20; do grub-mkfont -s $size -n Inter -o "$T/inter-$size.pf2" /usr/share/fonts/inter/InterVariable.ttf; done
cp /usr/share/grub/unicode.pf2 "$T/"

say "4/4  The image (this takes a while)"
sudo rm -rf "$WORK/iso"
sudo env LONA_VERSION="$LONA_VERSION" LONA_QUICK="$LONA_QUICK" mkarchiso -v -r -w "$WORK/iso" -o "$OUT" "$WORK/profile"
iso="$OUT/LonaOS-$LONA_VERSION-x86_64.iso"
(cd "$OUT" && sha256sum "$(basename "$iso")" > "$(basename "$iso").sha256")
say "Done: $iso ($(du -h "$iso" | cut -f1))"
