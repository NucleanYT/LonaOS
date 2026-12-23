# LonaOS 0.1.0

A Linux-based system that feels familiar if you come from Windows. It is Arch Linux underneath, with [LoDE](https://github.com/NucleanYT/LoDE), the Lona Desktop Environment, built in. By the Leshi Company.

**0.1 starts from a USB stick.** You can try everything without changing your computer. It can't be installed yet: the installer comes in 0.2.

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

There is no password. If something asks for one anyway, leave it empty.

## What is inside

| Folder | What it is |
|---|---|
| `build.sh` | makes the image |
| `packages/lode` | LoDE as a package, for every user of the computer |
| `packages/lonaos` | the name, logo, start-up screen and defaults |
| `iso` | the recipe for the USB image, made with Arch's `archiso` |
| `art` | the logo, and the script that draws the pictures for the start-up screen and menu |

## Plan

- **0.1** starts from USB, with LoDE
- **0.2** an installer, with a page that asks if you want a second desktop such as KDE Plasma, and a login screen
- **0.3** Windows apps (.exe) by double-click, through Wine
- **0.4** a welcome on the first start, and an easy way to get apps
- **1.0** its own updates, and tests on real computers
