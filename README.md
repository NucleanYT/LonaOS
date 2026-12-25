# LonaOS 0.3.0

A Linux-based system that feels familiar if you come from Windows. It is Arch Linux underneath, with [LoDE](https://github.com/NucleanYT/LoDE), the Lona Desktop Environment, built in. By the Leshi Company.

Start it from a USB stick to try it without changing your computer, and press **Install LonaOS** in the taskbar to keep it.

## Get the ISO

GitHub makes it. Sign in to GitHub, open [the newest run](https://github.com/NucleanYT/LonaOS/actions/workflows/iso.yml) with a green check mark, scroll down to **Artifacts** and click the `.iso`. Each one stays there for 90 days; "Run workflow" on the same page makes a fresh one with the newest packages.

## Or make it yourself

On EndeavourOS, or another system based on Arch, with about 25 GB free:

    sudo pacman -Syu
    git clone https://github.com/NucleanYT/LonaOS
    cd LonaOS
    ./build.sh

The image ends up in `out/`. Run it as your normal user; it asks for your password when it needs it. When you are happy with the image, you can delete the `work` folder with `sudo rm -r work`.

## Put it on a USB stick

**Everything on the stick is erased**, so check twice that you pick the right one.

    sudo pacman -S isoimagewriter

Open ISO Image Writer, choose the image from `out/` and your USB stick, and press Create.

Then restart, open your computer's boot menu (often F12, F8 or Esc right after turning it on; F8 or Esc on ASUS) and pick the stick. Secure Boot has to be off.

- **Start LonaOS** is the normal choice.
- **Start with basic graphics** is for when the screen stays black. It is slower, but works without a graphics driver.

There is no password on the stick. If something asks for one anyway, leave it empty.

## Install it

**This is an early version. Back up what matters first**, or use a disk that is empty.

Open **Install LonaOS** in the taskbar. It asks for your language, where LonaOS goes, your name and password, whether you want a second desktop (KDE Plasma, GNOME, Cinnamon or XFCE), and whether you want to open Windows apps. There are two ways:

- **Next to Windows** uses space on the disk that no partition uses. It never moves, shrinks or deletes a partition. To make room, open Disk Management in Windows, right-click C:, pick Shrink Volume and free up 30000 MB or more. This way needs a computer that starts with UEFI.
- **Use the whole disk** erases everything on it, after you have seen what is there and confirmed it.

It needs 16 GB or more, or 20 GB with Windows apps. An installed LonaOS gets updates in Settings → Updates.

If something goes wrong, `/var/log/lona-install.log` says what.

## Windows apps

They are optional. Say yes in the installer, or turn them on later in **Settings → Windows apps** (about 210 MB to download, 1.5 GB on the disk). Then double-click an `.exe` or `.msi` in Files. LonaOS asks once whether you trust it, and gets things ready the first time. Apps you install show up in Start, under Windows apps.

It uses [Wine](https://www.winehq.org), which runs many Windows programs but not all of them. Games with anti-cheat, programs with their own drivers and the newest Office usually don't work. A Windows app can read and change your files like any other app, so only open what you trust.

In Settings you can also remove apps, open their drive C:, start over, or turn it all off again.

LonaOS brings its own letters for them, because the ones in Wine have no Greek. They are the [Liberation fonts](https://github.com/liberationfonts/liberation-fonts) (SIL Open Font License) with smooth edges, under the name Lona.

## What is inside

| Folder | What it is |
|---|---|
| `build.sh` | makes the image |
| `packages/lode` | LoDE as a package, for every user of the computer |
| `packages/lonaos` | the name, logo, start-up screen, login screen, start menu, second desktops, Windows apps and defaults |
| `packages/lonaos-installer` | the installer: `Installer.qml` is the window, `lona-install` does the work |
| `iso` | the recipe for the USB image, made with Arch's `archiso` |
| `art` | the logo, and the script that draws the pictures for the start-up screen and menu |

## Plan

- **0.1** starts from USB, with LoDE ✓
- **0.2** an installer, a login screen, and a second desktop if you want one ✓
- **0.3** Windows apps (.exe and .msi) by double-click, through Wine, if you want them ✓
- **0.4** a welcome on the first start, and an easy way to get apps
- **1.0** its own updates, and tests on real computers
