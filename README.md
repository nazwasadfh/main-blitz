# Revolt

Artix (dinit) based distro: btrfs + snapper + grub-btrfs, repos artix / arch / chaotic-aur / blackarch,
`revolt` system toolbox, `revolt-install` installer (archinstall-like). Live ISO boots to tty.

## Build (on Artix)

    sudo pacman -S artools-iso        # build-iso offers to install the rest
    ./build-iso                       # one file, nothing else needed -> an ISO that installs fully OFFLINE
    ./build-iso -q                    # dry run (buildiso -q)
    ./build-iso --no-prebuild         # offline repo, but illogical-impulse / plugins / Python are left to the network
    ./build-iso -n                    # no offline repo at all (small ISO, the installer downloads everything)
    REVOLT_KERNELS=linux ./build-iso  # cache only these kernels (smaller ISO)

What `build-iso` does, in order (each phase shows a `[####....] n/7` header):

1. **Sources** - dots (`nazwasadfh/dots`, branch head), oh-my-zsh, dots-hyprland, end4-pC, wall-hunt (pinned commits),
   two Google fonts (pinned, sha256-checked).
2. **Keyrings** - one isolated build keyring (the host keyring is never touched): artix + archlinux, **chaotic-aur** and
   **blackarch** (each from its keyring *package*, whose signature is checked against the known signer fingerprints), and a
   **Revolt signing key** created once on the build machine (`/var/cache/revolt-os-build/signing`, root only).
3. **Build chroot** (`/var/cache/revolt-os-build/buildroot`, a clean Artix chroot reused between builds) - as the unprivileged
   user `builder`: illogical-impulse's meta packages (incl. **quickshell** and **microtex** from source) and every AUR-only
   dependency they need (found recursively through `.SRCINFO` + the AUR RPC), a `revolt-keyring` package, **Python 3.12**
   (python-build-standalone via `uv`) + **wheels** for ii's venv, and the **Hyprland plugins** (hyprpm, the same
   `revolt-hyprpm-setup` the installed system uses). Every built package is signed with the Revolt key. Unchanged recipes
   are not rebuilt; build logs: `/var/cache/revolt-os-build/build-*.log`.
4. **Offline repo** - every package the installer can install (base, tools, all four kernels + headers, chaotic-aur and
   blackarch keyrings/mirrorlists, paru, the graphical stack incl. kitty/dolphin/brave, illogical-impulse) **with all
   dependencies**, signatures verified, into `/opt/revolt-os/repo` on the ISO. A self-check resolves every package set
   against that repo alone and records the result (`revolt-repo.info`): the installer reads it to decide what works offline.
   The **additional-packages catalogue** (graphics drivers for AMD / Intel / NVIDIA, browsers, GIMP, mpv,
   ... - `BA_DRIVER_CHOICES` / `BA_EXTRA_CHOICES` in `packages.sh`) is cached entry by entry: an entry that no longer
   exists or does not resolve is only a warning and is then installed from the network.
5. `buildiso -p blitzart -i dinit`; the image is then renamed to
   `revolt-blitz-<day>-<mon>-<year>-<hh>:<mm>-<arch>.iso`, e.g. `revolt-blitz-29-nov-2026-16:43-x86_64.iso`
   (end of the build, local time; checksum files next to it are renamed and updated too).

Size: the full offline ISO is several GB (xorriso writes images over 4 GiB fine). Smaller: `REVOLT_KERNELS=linux`,
fewer entries in the catalogue, or `--no-prebuild`.

The build chroot is bind-mounted onto itself while it is used (pacman inside a chroot that is not a mount point cannot
check the disk space of its cache and refuses every install with "not enough free disk space").

## Install layout

- GPT + UEFI only: ESP 1G (`/boot/efi`) + btrfs root; no /home partition.
- Subvolumes: `@` (/, includes /home, /var/log, kernels) · `@snapshots` (/.snapshots) · `@pkg` (/var/cache/pacman/pkg).
  A snapshot of `/` therefore rolls back the whole system, home included. `/` in fstab has no `subvol=`
  so grub-btrfs snapshot entries boot correctly.
- chrony + chrony-dinit installed, service `chronyd` enabled (time sync) - on the installed system and in the live ISO.
- snapper config `root` (what `revolt` expects), baseline snapshot after install, `grub-btrfsd` as dinit service.
- Plain `pacman`/`paru` transactions (install/upgrade/remove) get a snapper pre/post pair via pacman hooks
  (`revolt-snap`). Skipped when pacman is driven by `revolt` (revolt update makes its own pair) or when
  `REVOLT_NO_SNAP=1` is set. Number cleanup keeps the last 50 (10 important).
- os-release: NAME/PRETTY_NAME = "Revolt", ID=artix, ID_LIKE=arch (re-applied by a pacman hook), /etc/motd.

## Sources

`src/` is the real source; `tools/bundle.sh` regenerates the single-file `build-iso`.
All Revolt scripts share one helper library, `src/profile/blitzart/live-overlay/usr/lib/revolt-os/common.sh`
(messages, colours, `ba_step` progress headers, warning log): `tools/bundle.sh` inlines it into `build-iso`, build-iso
inlines it into `revolt` and `revolt-hyprpm-setup` (they run on the installed system), `revolt-install` sources it.

## Live ISO login (hostname: revolt-live)

Users `revolt` (sudo, passwordless) and `root`; password for both: `revolt`.
Shown on the tty login prompt (/etc/issue), in /etc/motd and in a welcome box at the start of revolt-install.

## Your dots (nazwasadfh/dots)

Applied from the ISO, no download: `fastfetch`, `eza`, `kitty`, `starship.toml`, `.zshrc`, oh-my-zsh, and with the
graphical option `hypr/` (Lua config, merged over ii's) and `config.json` (-> `~/.config/illogical-impulse/config.json`).
Like the dots' own `install.sh` also: `wall.jpg` -> `~/Photos/wall.jpg`, `face.jpg` -> `~/face.jpg` and `~/.face` (SDDM
avatar), `superduper.json` -> `~/.local/share/easyeffects/output/`, the LazyVim starter -> `~/.config/nvim` (pinned;
LazyVim downloads its plugins on the first `nvim`), `hypr/hyprstart` -> `/usr/local/bin/hyprstart`; the folders the config
points to (`~/Photos`, `~/Obrazy/Wallpapers`, `~/Wideo/rec`) are created.

**User name:** the dots are written for the user `imfl`. Every `/home/imfl` (and the placeholder `/home/USERNAME`) in
them becomes the new user's real home directory - taken from the account, not assumed to be `/home/<user>`, because
JSON / Lua configs cannot use `~` - and any other `imfl` becomes the user name. Only the dots' text files are changed.

## User services (dinit)

`dinit-user-spawn` is installed and enables itself (its package has a pacman hook), so `dinitctl list` works as a normal
user (user services in `~/.config/dinit.d`). turnstile is intentionally not used (it conflicts with elogind's
rundir handling; the Artix wiki says not to run both).

GRUB on the installed system: `GRUB_TIMEOUT=-1` (menu waits for a choice), `GRUB_TIMEOUT_STYLE=menu`.

## Audio (PipeWire, per-user dinit services)

`pipewire`, `pipewire-pulse`, `wireplumber` + their `-dinit` packages are installed. The three user services
(`pipewire`, `pipewire-pulse`, `wireplumber`) are enabled via `~/.config/dinit.d/boot.d/` for the created user
and for `/etc/skel` (new users); in the live session through the live skel. Requires `dinit-user-spawn`.

## Graphical stack (on by default)

revolt-install menu: "Graphical stuff" - default **Yes**. With No the installed system stays console-only
(the live ISO is always console-only).

With **Yes**, additionally:
- `sddm` + `sddm-dinit` (service enabled; never started in the live ISO), Revolt's own theme **revolt**
  (`src/data/sddm-theme-revolt`; `/etc/sddm.conf` -> `[Theme] Current=revolt`, see "Login screen" below);
  `xorg-server` for sddm's X11 greeter.
- `hyprland`, `hyprpm` (+ `ninja`, for building plugins) (+ portal, hyprlock, hypridle, qt wayland, wl-clipboard, playerctl, brightnessctl, swaybg),
  (the dots' `hypr` directory is NOT copied).
- `kitty`, `dolphin` and `brave-bin` (chaotic-aur).

Everything is cached in the ISO's offline repo. Built with `-n` it is downloaded instead.

### Dark theme (GUI option only)

GTK 3/4: Adwaita-dark (`gnome-themes-extra`, `settings.ini`, `GTK_THEME=Adwaita:dark`, dconf default `prefer-dark`
+ `xdg-desktop-portal-gtk` settings portal). Qt6 and KDE apps (dolphin): platform theme `kde`
(`plasma-integration`, `QT_QPA_PLATFORMTHEME=kde`) reading `~/.config/kdeglobals` = BreezeDark + Breeze style + `breeze-dark` icons.
The dots' hypr `env.lua` also sets `QT_QPA_PLATFORMTHEME=kde`, which only works when `plasma-integration` is installed
(without it Qt silently falls back to the light default). `/usr/local/bin/dolphin` is a tiny wrapper that guarantees the env.
Image formats for thumbnails: `libheif`, `libavif`, `kimageformats`.

### Cursor (GUI option only)

The installer does not install a cursor theme itself: illogical-impulse's own packages bring Bibata-Modern-Classic
(installing it twice ended in pacman's "exists in filesystem" error). It still **sets** it everywhere (size 24), only
in files no package owns: `XCURSOR_*`/`HYPRCURSOR_*` in `/etc/environment` + `/etc/profile.d/revolt-cursor.sh`,
`~/.icons/default` and `~/.local/share/icons/default` (X11/XWayland), GTK 3/4 `settings.ini`, dconf `cursor-theme`,
`kcminputrc` (Qt/KDE), `/etc/sddm.conf.d/10-revolt-cursor.conf` - for the user, `/etc/skel` and root.


## Live wallpapers: wall-hunt + `revolt wpapermgr` (GUI option only)

[wall-hunt](https://github.com/nazwasadfh/wall-hunt) draws procedural, interactive wallpapers (`.lwall` scenes:
an engraved eye that follows the cursor, blinks, reacts to clicks) on the GPU, at ~2% of one core, paused when hidden.
**The default wallpaper is the `eye-of-yhwh` scene.**

- **build-iso** builds the `wall-hunt` package from `PIN_WALLHUNT` in the build chroot (`src/data/wall-hunt/PKGBUILD.in`):
  `/usr/bin/wall-hunt`, `/usr/bin/wall-hunt-palette`, the scenes, one rendered frame per scene and
  `revolt-end4pc.patch` in `/usr/share/wall-hunt`. It goes into the offline repo with ii's packages.
- **revolt-end4pc.patch** is wall-hunt's `quickshell-ii.patch` adapted to end4-pC (the shell the dots run):
  without its kitty fix (end4-pC has its own), a new hunk for end4-pC's thumbnail generator, and `wall-hunt` found in
  `PATH` (`/usr/bin`) instead of only `~/.local/bin`. Checked against end4-pC at `PIN_E4` and its current head.
  With it, the shell treats `.lwall` like a video wallpaper: picker (SUPER+W, scenes listed first, rendered thumbnails),
  transparent background, Material You colours from a frame of the scene, lock screen / sidebar thumbnails, the pause
  button and pause-on-battery (mpv-style IPC), and the restore script at login.
- **The installer** runs `revolt wpapermgr integrate --install` as the new user: scenes to
  `~/.local/revolt-os/wallpapers-live`, the patch into `~/.config/quickshell/end4-pC` (the config the dots run; `ii` only
  on a system without end4-pC),
  `eye-of-yhwh` + its frame in `config.json`, and `~/.config/hypr/custom/scripts/__restore_video_wallpaper.sh`
  (the dots' `execs.lua` runs it). At login the scene starts at once; on the first login, as soon as the shell
  answers its IPC, the scene is also applied once through the shell's `switchwall.sh`, so the desktop colours come
  from it (retried at the next login if that fails). Log: `~/.local/state/revolt-os/wpapermgr.log`. Without wall-hunt (ISO built with `--no-prebuild`):
  `~/Photos/wall.jpg` from the dots.

`revolt wpapermgr` (also `revolt wallpaper`, `revolt wp`; run as your user):

    revolt wp                      # status: current wallpaper, scene running/paused, integration, palette
    revolt wp list                 # scenes + images of the picker folder (* = current)
    revolt wp set eye-of-yhwh      # a scene name, or any image / video / .lwall file
    revolt wp default              # back to eye-of-yhwh
    revolt wp random [scene|image]
    revolt wp pause | resume | toggle | stop | start
    revolt wp preview eye-of-yhwh  # the scene in a window, reloads on save
    revolt wp add my.toml pic.jpg  # .toml is packed, .lwall -> scenes, images/videos -> ~/Obrazy/Wallpapers
    revolt wp integrate [--undo]   # after updating end4-pC: scenes + patch again (--undo removes the patch)

Changing the wallpaper always goes through the shell's own `switchwall.sh`, so colours, lock screen and the picker
stay in sync. Tested here: package build steps, `integrate` (patch, scenes, default, idempotent, `--undo`), `list`,
`add`, rendering without a GPU. Not tested: the live session itself (Hyprland, the picker, IPC pause).

## ReVolt options tab (shell settings)

The settings dashboard of the shell (Revolt patch of end4-pC) opens on its own tab, **ReVolt options** (first in the
rail, before "All"; in "All" its sections come first):

- **Revolt** (top): "Revolt is managed mainly through the revolt CLI" with a `revolt help` button, and tiles: last
  full update (pacman's log), last snapshot (snapper), kernel, uptime.
- **Colours**: the Revolt palette card and the Material style.
- **Wallpaper**: the current wallpaper and the live scene's state; pick a wallpaper, pause / resume, a random scene,
  back to Eye of YHWH; pause switch; frame-rate cap (15 / 30 / 60 / 120, `revolt wpapermgr fps N`).
- **The eye looks at the terminal** (wall-hunt's `~/.config/wall-hunt/config.toml`, applied live): on/off, where it
  looks (text cursor - the default since wall-hunt a337376 / last line / window), when (always / when the mouse
  stops / after 0.5 s / 2 s), pupil, "Look away from passwords" (wall-hunt turns the eye away while the focused
  terminal asks for a password - it only reads the terminal's echo/line-mode settings, never what is typed) and
  "Wide pupils for password crackers" (the pupil fills the iris while hashcat or an aircrack-ng tool runs in the
  focused terminal; `revolt wpapermgr option crackers on|off|"hashcat john ..."`).
  "The eye: fear and music" (wall-hunt 8f46ca5): searching around in fear while no window has focus (and after how
  long), moving on the beat of the music through cava (accents or every hit, the bass on its own, which hits count, how far, the pupil
  kick). `revolt wpapermgr option scared.enabled|scared.idle|music.<key> VALUE` sets any of wall-hunt's `[scared]` /
  `[music]` keys; `cava` is in the graphical packages.
  The text cursor and the last line need kitty's remote control socket: `revolt wpapermgr kitty` adds `listen_on` to kitty.conf (the
  Wallpaper card has a button while it is missing).
- **System**: health check (`revolt doctor --json`; last result with its problems, "Check now", "Fix" and the full
  report in a terminal).
- **Firewall ports** (collapsed by default; the arrow opens it, the card grows): the open ports with a Close button
  each, a field for a port or range + TCP / UDP / Both + Open, and one-click chips for SSH, KDE Connect, LocalSend,
  Syncthing, HTTP, HTTPS, Minecraft. Every change runs `pkexec revolt fw open|close ...`: the shell's own polkit
  agent asks for the password (no passwordless rule); revolt validates the port and checks the ruleset with `nft -c`.

The tab reads `revolt ui-status` (JSON, no root) every 5 s while the settings are open (`services/RevoltSystem.qml`).
Commands: `revolt wpapermgr option [KEY [VALUE]]`, `revolt wpapermgr fps N`, `revolt wpapermgr kitty`,
`revolt ui-health`.

## Revolt palettes: `revolt palette` (GUI option only)

The colours are **always Material You**: matugen and illogical-impulse generate the shell, kitty, GTK, Qt ... colours
as usual, and the live wallpaper follows them (wall-hunt `--accent-from-ii`). A **Revolt palette is a preset** for it:

- **seed** - an official colour of a theme (Nord frost, Catppuccin mauve, Gruvbox yellow ...), from
  `tools/palettes-data.json` (copied from the themes' own sources: catppuccin/palette, folke/tokyonight.nvim,
  rebelot/kanagawa.nvim, rose-pine, morhetz/gruvbox, sainnhe/everforest, nordtheme/nord, draculatheme.com/spec,
  altercation/solarized);
- **Material variant** - Tonal (tonal-spot), Soft (neutral), Faithful (fidelity), Content, Expressive, Rainbow;
- **dark / light**.

Families: Nord, Catppuccin, Tokyo Night, Kanagawa, Rosé Pine, Gruvbox, Everforest, Dracula, Solarized - 5-6 presets
each (`tools/revolt-presets.json`). `tools/make-palettes.py` resolves the seeds, computes the previews with the same
Material engine the shell uses (materialyoucolor) and refuses presets of a family that look alike; output:
`src/data/palettes/presets.json` -> `/usr/share/revolt-os/palettes/`. Own presets: `~/.config/revolt-os/presets.json`
(`revolt palette edit`).

- **Used while the wallpaper is a live scene (`.lwall`)**: the patched `switchwall.sh` runs matugen with the preset's
  seed and variant (`revolt palette` passes the preset's mode). With an image or video wallpaper the colours come from
  the wallpaper; the chosen preset is kept for the next live scene. Also **custom** (one colour, the shell's own
  Material variant: `revolt palette type`) and **wallpaper**.
- **In the settings** (ReVolt options -> Colours): family tiles; a family opens into its presets (back tile to
  return), a preset tile applies it. Greyed out with a non-live wallpaper.

`revolt palette` (as your user):

    revolt palette                       # chosen preset, whether it is in use
    revolt palette list                  # families with their presets and swatches (* = chosen)
    revolt palette nord                  # a family = its default preset
    revolt palette nord soft             # family + preset; also: revolt palette set nord-soft
    revolt palette '#e0455a' | pick      # custom
    revolt palette wallpaper
    revolt palette edit                  # own presets

An older state (seed palettes, whole-palette schemes) moves to the family's default preset; the dots' Gruvbox accent
becomes Gruvbox Yellow. `revolt wpapermgr` only manages wallpapers.

The integration patch is versioned: the applied copy is kept as `.revolt-integration.patch` in the config; `revolt
wpapermgr integrate` replaces an older integration (also the first one, from its `*.orig` backups). The installer puts
the patch in `/usr/share/revolt-os/` (newest; the wall-hunt package carries a copy too).

## Undercover: `revolt undercover` (GUI option only)

[undercover](https://github.com/nazwasadfh/undercover) (pinned: `PIN_UNDERCOVER`) makes the session look like
Windows 10, Windows 11, macOS or an operations console, and puts everything back. build-iso packages it (with
MacShell for `--macos`) and adds the wallpapers its repository leaves out on purpose: put `win10.jpg` and `win11.jpg`
(or `.png`; `macos.jpg` optional) in `src/data/undercover/wallpapers/` before building. Without them undercover uses
its own drawings. The Microsoft wallpapers are not free to redistribute: keep such an ISO to yourself.

    revolt undercover win11          # on (win10, win11, macos, hacker)
    revolt undercover off            # back to your desktop
    revolt undercover status
    revolt undercover ...            # anything else goes to undercover itself

Only `revolt undercover`: the package puts undercover in `/usr/lib/revolt-os/` (not in PATH); its entry in the
app menu (Windows 10, and the actions Windows 11 / macOS / Hacker mode) starts it through `revolt undercover`. ReVolt options -> System has a card with the four profiles. While a disguise is on, the shell is stopped (undercover
starts it again on `off`). Settings: `~/.config/undercover/undercover.conf`.

## illogical-impulse + end4-pC (GUI option only)

With the graphical option the installer sets up end-4's **illogical-impulse** the way its own installer does
(`curl -s https://ii.clsty.link/get` clones `end-4/dots-hyprland` into `~/.cache/dots-hyprland` and runs `./setup install`),
but from the ISO:

- **Packages:** ii's meta packages (`sdata/dist-arch/*`, incl. quickshell and microtex) and their AUR dependencies were built by
  build-iso and are installed from the offline repo. ii's installer then runs with
  `--skip-alldeps --force --skip-sysupdate --skip-plasmaintg --skip-fish --skip-allsetups`: it only installs its config
  files - no yay, no AUR, no network. If a meta package could not be built, the installer still skips ii's dependency step (which compiles quickshell) and installs only that package's dependencies online; quickshell itself then comes as a binary (`quickshell-git` from Chaotic-AUR or `quickshell` from Arch). (An ISO built with `--no-prebuild` falls back to ii's own dependency step, online.)
- **Python venv** (`~/.local/state/quickshell/.venv`): created offline from the bundled Python 3.12 (`/opt/revolt-os/python`)
  and the prebuilt wheels - only if ii's `requirements.txt` matches the one they were built from, otherwise online with `uv`.
- `ii`'s setups step needs a running init, so its dinit equivalents are applied directly (i2c group + module, ydotool and
  bluetooth services, user services).
- **Priority:** your dots are applied LAST, over ii's: `kitty`, `fastfetch`, `eza`, `starship.toml`, `.zshrc` replace ii's,
  and your `hypr/` is MERGED over ii's (your files win; files only ii ships, such as
  `custom/scripts/__restore_video_wallpaper.sh`, stay).
- **end4-pC:** extracted to `~/.config/quickshell/end4-pC` AFTER ii (ii's file step does `rsync --delete` on all of
  `~/.config/quickshell`). Your `hypr` starts it with `qs -c ~/.config/quickshell/end4-pC/`.
- If ii's installer fails, the install continues with a warning; re-run `cd ~/.cache/dots-hyprland && ./setup install`.
- The built packages (`illogical-impulse-*`, `revolt-keyring` and AUR builds) are in no online repository: `pacman -Qm`
  lists them. ii's own update flow (`git pull && ./setup install`) rebuilds them when you want newer versions.

## Offline installation and install order

revolt-install checks the network at start. Without it, and with a complete offline repo, it offers **Install offline**:
basestrap and every later phase use only the ISO's repo (bind-mounted into the target as `[revolt-local]` while
installing), the live keyring is populated from the keyrings the ISO carries (artix, archlinux, chaotic, blackarch,
revolt). Kernels or extra packages that are not on the ISO are refused offline with a clear message.

Order (one `[####....] n/N` header per phase): disk -> base system -> configuration -> repositories (chaotic-aur and
blackarch keyrings/mirrorlists from the ISO, paru) -> graphical stack -> ii packages -> additional packages (ISO) ->
**update** -> packages from the network -> illogical-impulse files + venv -> Hyprland plugins -> bootloader.

- **Nothing is compiled or cloned during the installation.** "Update at the end" is **off by default**: the ISO's
  packages are one consistent set and everything prebuilt for it (Hyprland plugins, quickshell, Python + wheels,
  wall-hunt) matches them. Update after the first boot: `revolt update`. Turned on, one `pacman -Syu` runs at the end
  (never a partial upgrade); if that brings a newer Hyprland, the plugins are not built by the installer but at the
  first login: `revolt login` (started by the wallpaper restore script) opens a terminal running `revolt plugins fix`.
- **NVIDIA**: the catalogue's `nvidia-open-dkms` becomes the prebuilt `nvidia-open` (linux) / `nvidia-open-lts`
  (linux-lts), both on the ISO - no DKMS build; DKMS only for linux-zen / linux-hardened.
- **Hyprland plugins** are prebuilt for the ISO's Hyprland, together with their runtime libraries (hyprflow: `lua54`,
  Lua 5.4 - Arch's `lua` is a newer Lua; missing it made Hyprland refuse hyprflow).
- At the end: a summary dialog (time, number of warnings, a button that lists them); the log is copied to
  `/var/log/revolt-install.log` on the new system.

- Snapshots: the "Revolt fresh install" baseline has no cleanup algorithm and `important=yes`, so snapper's
  number cleanup never removes it; `revolt snapshot prune` skips it too (delete it explicitly if you really want to).
- Dual-boot: `os-prober` is installed and enabled in GRUB (GRUB_DISABLE_OS_PROBER=false). It adds a few seconds
  to every `grub-mkconfig`, including the ones grub-btrfsd triggers after each snapshot.
- Disk picker: lists real disks by TYPE (virtio disks are no longer hidden) and warns if you pick the live medium.
- `linux-headers` for every selected kernel are installed (DKMS).
- [blackarch] and [chaotic-aur] use their mirrorlist packages, with the main server as a fallback `Server =` line.

## Kernels and additional packages

- **Kernels:** linux, linux-lts, linux-zen, linux-hardened (+ headers) - all on the ISO. The checklist marks each one
  `[ISO]` or `[online]` (e.g. with `REVOLT_KERNELS=linux`).
- **Additional packages:** the catalogue grouped in categories - Graphics drivers (pre-ticked for the GPUs found in
  `/sys/bus/pci`), Internet, Multimedia, Graphics, System tools, Containers & compatibility, blackcat (aircrack-ng, hashcat, hcxdumptool, hcxtools,
  crunch) - one checklist per category, each with an `ALL` entry (ticks everything in it; unticking ALL clears it),
  each entry marked `[ISO]` / `[online]`, plus "Other packages" to type any name.
- What is on the ISO is installed before the final update; what is not is installed **from the network after it**
  ("Packages from the network" phase), so nothing mixes old and new versions. If one package fails, the others are
  installed one by one instead of all failing together.
- **Offline** and something is not on the ISO: the installer asks - configure the network (nmtui) and install it, skip it
  (at least one selected kernel must be on the ISO), or go back.

## Power management without a password

The group **powermanagment** may run `poweroff`, `reboot`, `halt`, `shutdown` (with any options) and
`loginctl poweroff|reboot|suspend|hibernate|hybrid-sleep|suspend-then-hibernate` through sudo **without a password**
(`/etc/sudoers.d/20-powermanagment`, checked with `visudo` during the installation). Nothing else is allowed without a
password. The user created by the installer is a member; add others with `sudo gpasswd -a USER powermanagment`.

## Encryption, swap, firewall (installer options)

- **Encryption** (`Encryption`, default **on**; `>> Install` refuses until the passphrase is set there, or
  "No encryption" is chosen): the root partition becomes LUKS2, btrfs with the same subvolumes inside;
  snapshots and booting them from GRUB work as before. GRUB asks for the passphrase (US keyboard layout at that prompt),
  then the initramfs opens the partition with a key file stored inside the encrypted root (`/crypto_keyfile.bin`, mode
  000, initramfs images 600) - one passphrase per boot. PBKDF2 / SHA-512 with a fixed 400k iterations and 512-byte
  sectors, because GRUB cannot read Argon2 and is much slower at PBKDF2 than cryptsetup. The ESP stays unencrypted.
- **Swap** (`Swap`, default **zram**): compressed swap in RAM (`revolt-zram` dinit service, 50 % of RAM, max 16 GiB, zstd,
  `vm.swappiness=180`; settings in `/etc/revolt-os/zram.conf`). Or a **swapfile** in its own `@swap` subvolume (not in
  snapshots, inside the encryption if chosen), or none.
- **Firewall** (`Firewall`, default **on**): nftables (`/etc/nftables.conf`): incoming blocked except replies, loopback,
  ICMP, DHCPv6 and mDNS; outgoing allowed. The output chain also names what is expected to go out - browsers (HTTP/HTTPS,
  QUIC/HTTP3), git (HTTPS, SSH, git://), DNS / DNS over TLS, NTP, DHCP, and **cloudflared** (Cloudflare Tunnel: TCP and
  UDP 7844 to the edge; the tunnel needs no incoming port, it reaches local services over loopback) - so all of it keeps
  working even with an output policy of drop (tested in network namespaces). cloudflared itself is not installed.
  `net.core.rmem_max/wmem_max = 7500000` (QUIC buffers, cloudflared otherwise warns). Examples for SSH server,
  KDE Connect and LocalSend are in the file.

- **DMA protection** (`DMA protection`, default **on**): against devices that read/write the RAM directly (Thunderbolt/
  USB4, PCIe, ExpressCard, FireWire - e.g. to take the disk key of a running or suspended machine). Kernel parameters
  `intel_iommu=on amd_iommu=force_isolation iommu=force iommu.passthrough=0 iommu.strict=1 efi=disable_early_pci_dma`
  (IOMMU on and strict, every device isolated, no bus mastering before the IOMMU is up), FireWire modules never loaded
  (`/etc/modprobe.d/revolt-dma.conf`), `bolt` for Thunderbolt device authorization (`boltctl`). VT-d / AMD-Vi and
  "Kernel DMA Protection" must also be on in the firmware setup. `revolt doctor` checks the IOMMU, the parameters,
  Thunderbolt's DMA protection and FireWire.

The choices are recorded in `/etc/revolt-os/install.conf` for `revolt doctor`.

## Login screen and disk passphrase screen

**Logo**: the Artix logo wearing a red robe (`src/data/logo/revolt-logo.png`, `tools/make-logo.py`). The A is the
Artix logo's three triangles (Simple Icons' `artixlinux.svg`), in Revolt's neon style - violet neon
outline, faint violet fill, glow. The robe is flat red cloth in two tones (lit from the left), straight edges
and sharp folds: a hood on the tip with a sharp peak, and a cloak from the right shoulder past the ground, its hem
cut on a slant. It is drawn 3/4 as wide as the Artix logo
(taller, slimmer). GRUB's menus (live ISO and installed system), the passphrase screen and the login screen all show
it (`tools/make-grub-art.py`).

**SDDM**: Revolt's own theme (`src/data/sddm-theme-revolt`, Qt 6 greeter, plain QtQuick): the Revolt logo on the
right and one column of text on the left - clock, date, user (`< >` or Up/Down with several users), the
password as an underlined line (magenta while typing, a shake and "Wrong password" on failure, Caps Lock hint), and
at the bottom, like GRUB's key hints, the session (click: next, right click: previous) and suspend / reboot / power
off. Colours, font and clock format: `/usr/share/sddm/themes/revolt/theme.conf`.

**Disk passphrase (before GRUB's menu)**: `/boot` is inside LUKS, so GRUB asks for the passphrase from its EFI image.
`revolt-grub-image` (run by the installer after grub-install, and by `revolt secureboot grub`) rebuilds that image
with `grub-mkimage`: a memdisk with the background (`src/data/luks-screen/background.png`) and a small font
(`revolt.pf2`, DejaVu Sans Mono 20 px, made with grub-mkfont), an early config that hands over to normal mode with
the screen's script - Revolt's colours, the passphrase prompt, and a retry on a wrong passphrase instead of
"grub rescue>" - then GRUB's usual menu. Every module is built in, so it also works under Secure Boot (there GRUB
refuses unsigned fonts and the screen is plain text in the same colours). grub-install's own image is kept in
`/var/lib/revolt-os/grub-image/` (not on the ESP, where an unsigned copy would confuse `sbctl verify`):
`sudo revolt-grub-image --restore` puts it back. Tested in QEMU/OVMF with a LUKS2 (pbkdf2) disk:
wrong passphrase -> retry, right passphrase -> GRUB's menu.

## Live ISO with Secure Boot on

The ISO starts with Secure Boot on through **shim** signed by Microsoft (AUR `shim-signed`: Fedora's shim and
MokManager). build-iso rebuilds the ISO's GRUB for it - every module built in, an SBAT section (shim requires it),
an early config that finds the ISO by a marker file - and signs GRUB and the kernel with the **Revolt MOK key** of
the build machine: `/var/cache/revolt-os-build/secureboot/MOK.{key,crt,cer}`, made once and kept, so a computer
enrolls it once for every ISO built there. `REVOLT_ISO_SECUREBOOT=0` turns it off.

First start with Secure Boot on: shim does not know the key yet and opens MokManager ->
**Enroll key from disk** -> the ISO's EFI partition -> `revolt-mok.cer` -> Continue -> Yes -> Reboot. From then on
the ISO starts (GRUB shows its text menu: locked down, it refuses unsigned fonts). With Secure Boot off nothing
changes. Works with the firmware's own keys and with keys enrolled by `revolt secureboot` (it keeps Microsoft's).
Tested in QEMU/OVMF with Secure Boot on (Microsoft keys): shim -> GRUB (SBAT checked, lockdown=y) -> menu.

## Security alerts: `revolt guard`

`revolt-guard` (dinit service, root; `/usr/local/bin/revolt-guard`) writes suspicious events to
`/var/log/revolt-guard.log` (JSON lines, readable by wheel). `revolt guard notify` - started at login by `revolt
login` - shows them as desktop notifications (critical ones stay), plus one summary of what happened while you were
away. ReVolt options -> System -> Security lists the last alerts and the Secure Boot state.

| what | how |
|---|---|
| wrong passwords, locked accounts | pam_faillock's records in `/run/faillock` (sudo, su, login, ssh, lock screen) |
| logins from the network | `who --ips` |
| new listening ports | `ss` every 20 s; critical when the firewall lets the port in |
| port scans, repeated attempts | the firewall logs refused attempts (`log prefix "revolt-drop "`, rate-limited) |
| new USB devices | `udevadm monitor`; a new keyboard is flagged (BadUSB) |
| kernel modules loaded later on | `/proc/modules` (not during boot, not right after a device was plugged in) |
| Secure Boot | off although keys are enrolled = critical; any change since the last boot |
| system files | sha256 of /boot (EFI, kernels, initramfs, grub.cfg, GRUB modules), passwd/shadow/group, sudoers, PAM, SSH, authorized_keys, cron, ld.so.preload, profile.d, modprobe/sysctl, polkit rules, nftables.conf, enabled services, SUID/SGID programs - every 30 min, at start and before every pacman transaction; pacman's own changes become the baseline after it (`revolt fw`, `revolt secureboot` too) |

    revolt guard                  # running?, Secure Boot, last alerts
    revolt guard log [N]          # the last alerts
    sudo revolt guard check       # check the files now
    sudo revolt guard baseline    # accept your own changes
    sudo revolt guard setup       # older install: service, pacman hooks, firewall log rule
    sudo revolt guard test

Settings: `/etc/revolt-os/guard.conf` (each watcher on/off, scan thresholds, ports not to report).

## Secure Boot: `revolt secureboot`

Own keys (sbctl) + Microsoft's (`enroll-keys -m`: GPU option ROMs and Windows keep working). GRUB is built for
Secure Boot: every module it needs is inside `grubx64.efi` (`--modules=...`, list in `common.sh`:
`ba_sb_grub_modules`) and it is installed with `--disable-shim-lock`; GRUB and every `/boot/vmlinuz-*` are signed,
`zz-revolt-secureboot.hook` signs new kernels. `/boot` is inside LUKS, so grub.cfg and the initramfs are covered by the
encryption; the ESP only holds the signed `grubx64.efi`.

The installer prepares it (option "Secure Boot", on by default) and checks the firmware before installing:
**Setup Mode** -> the keys are enrolled while installing (then turn Secure Boot on); **Secure Boot off** -> a note
that Revolt is installed without it (everything is signed, it can be enabled later: Setup Mode + `sudo revolt
secureboot enroll`); **Secure Boot on** -> Setup Mode (recommended) or Secure Boot off (not recommended), with a
"reboot into the firmware setup" (OsIndications) where the firmware supports it. With the option off and Secure Boot
on it refuses: the installed system would not start. Otherwise: firmware -> clear the Secure Boot keys / Setup Mode, boot, `sudo revolt secureboot enroll`. Turning
Secure Boot ON is always done by you in the firmware.

    revolt secureboot             # state, keys, enrolled, GRUB
    sudo revolt secureboot setup  # keys, GRUB for Secure Boot, signing, enrolling (older installs too)
    sudo revolt secureboot sign   # sign again

Notes: with Secure Boot on GRUB is locked down and refuses unsigned fonts, so `05_revolt_secureboot` turns the theme
off (`lockdown=y`) and the text menu is shown. Snapshots made before the kernels were signed contain unsigned
kernels: booting them from the snapshot menu needs Secure Boot off. If GRUB says "prohibited by secure boot policy",
turn Secure Boot off again (Revolt starts as before) and report it.

## revolt fw (opening ports)

Incoming connections are blocked by the firewall; `revolt fw` opens ports for programs you run:

    revolt fw                       # what is open, and whether the firewall runs
    sudo revolt fw open 22/tcp      # PORT or FIRST-LAST, /tcp (default) /udp /both
    sudo revolt fw open kdeconnect  # services: ssh http https kdeconnect localsend syncthing samba minecraft
    sudo revolt fw close 22/tcp

The ports live in the sets `open_tcp` / `open_udp` of `/etc/nftables.conf` (between `# BEGIN revolt fw` and
`# END revolt fw`), so they survive a reboot; every change is checked with `nft -c` and loaded right away (the old rules
come back if loading fails). An `nftables.conf` from before this command gets the section added on first use
(backup `*.bak-revolt-fw`). Tested in network namespaces: opened ports are reachable, closed ones blocked again.

## revolt doctor, revolt rollback

- `revolt doctor` runs every `revolt health` check plus a Revolt section (snapper config and hooks, grub-btrfsd,
  chaotic/blackarch/revolt keyrings trusted, zram/swapfile active, firewall loaded, LUKS key file and initramfs
  permissions, old `@.broken-*` copies, per user: Hyprland plugins and the illogical-impulse venv) and prints the
  command that fixes each problem. `revolt doctor --fix` applies the safe fixes (enable services, populate keyrings,
  restore the snapshot hooks, permissions, GRUB/initramfs regeneration).
- `revolt rollback` (= `revolt restore`): a menu of all snapshots (date, type, description, `[+home]`, `<- booted`
  preselected); the chosen one becomes the running system after a reboot, the previous one is kept as `@.broken-<date>`.
  Without `dialog` (or with `REVOLT_NO_DIALOG=1`) the numbered text list is used.

## Live ISO boot menu

The menu before the live system starts (kernel entries, language / keyboard / timezone pickers) comes from Artix'
GRUB files. `build-iso` runs `buildiso` in its stages (`-x`, `-sc`, `-bc`, `-zc`) and rebrands the ISO's `/boot/grub`
before the image is written: every "Artix" title/text becomes "Revolt" (kernel entries: "From CD/DVD/ISO: Revolt
(x86_64)"), and the theme gets Revolt's background (the Revolt logo), kernel icons and colours (`src/data/grub-theme`). Kernel
options such as `artixlabel=` / `artixbasedir=` and the ISO volume label are left alone - the initramfs finds the boot
medium by them. With an artools that cannot build in stages the ISO is built in one go and keeps the Artix menu.

The installed system gets the same look: `/usr/share/grub/themes/revolt` (`GRUB_THEME`), the same background with
"Grand Unified Bootloader for GNU" under REVOLT, Unifont from the grub package, and grub-btrfs' submenu is called
"Revolt snapshots". Both backgrounds are made by `tools/make-grub-art.py` (Pillow; the PNGs are committed).

### Computers that do not start the ISO

Under the first live entry are two more: **(safe graphics)** adds `nomodeset`, **(compatibility: safe graphics, IOMMU
off)** adds `nomodeset intel_iommu=off amd_iommu=off iommu=off`.

The live ISO is made to start anywhere; the **installed system is made for this computer** and copies none of that:
- IOMMU: if the firmware reports one (ACPI DMAR/IVRS - also when the ISO was started with `iommu=off`), it is used:
  DMA protection (strict) on by default, or at least `intel_iommu=on`. No IOMMU reported -> DMA protection is not
  offered as "on" (turn on VT-d / AMD-Vi in the firmware).
- only this CPU's microcode (`intel-ucode` or `amd-ucode`), the GPU drivers found (KMS, no `nomodeset`). NVIDIA:
  the open modules only for Turing and newer (+ `nvidia-drm.modeset=1 nvidia-drm.fbdev=1`); older cards get nouveau.
- what the computer has, and nothing it does not (`hw_detect`, packages in `BA_HW_CHOICES`, all cached in the ISO):
  laptop (battery / chassis type) -> power-profiles-daemon (+ thermald on Intel), Bluetooth adapter -> bluez +
  bluetoothd, Intel SOF audio -> sof-firmware + alsa-ucm-conf, fingerprint reader -> fprintd, Broadcom Wi-Fi without
  a driver -> broadcom-wl-dkms, Intel GPU before Broadwell -> libva-intel-driver, virtual machine -> its guest tools
  (QEMU/SPICE, VirtualBox, VMware), real hardware -> smartmontools + fwupd. Their services are enabled only when their
  package got installed. PCI devices the live kernel found no driver for are listed in the summary and the log.
- GRUB gets a submenu **Compatibility (safe graphics, IOMMU off)**: the same kernels with `nomodeset`, IOMMU off and
  whatever this computer needed to start the ISO (typed with `e`: `acpi=`, `pci=`, `i915.*`, ...). Parameters in
  `/etc/revolt-os/compat.conf` (`/etc/grub.d/11_revolt_compat`).

The keyring is made fresh at every install (after setting the clock by NTP and,
online, updating `artix-keyring`/`archlinux-keyring`); if basestrap fails (mostly "unknown trust"/"invalid or corrupted
package"), the downloaded packages are deleted, the keyring is made again and basestrap runs once more.

At the end the installer checks every service it enabled (boot.d link present, service exists, `dinitcheck`) and keeps
the list in `/etc/revolt-os/services.list`; `revolt doctor` reports the ones not enabled or not running (`--fix` starts
them).

## Installer look

`dialog` uses a Revolt theme (`/usr/share/revolt-os/dialogrc`: dark, magenta accent, cyan selection), a welcome screen
shows the logo, what the ISO carries offline and the network state; the main menu shows network and update choices.
The terminal output during the installation has a progress header per phase and pacman-style messages; every warning
is collected for the final summary.

## Pinned sources, BlackArch, ii, GRUB (notes)

- **Pins.** oh-my-zsh, dots-hyprland, end4-pC, wall-hunt, undercover are fetched at an exact commit, the fonts
  verified by sha256 (`PINS` block in `tools/build-iso.in`). `./build-iso --latest` ignores the pins. `tools/update-pins.sh`
  shows newer upstream versions (`--write` applies them; then run `tools/bundle.sh`). Your own dots follow the branch head
  unless `REVOLT_DOTS_REF=<full sha>` is set.
- **Security.** `build-iso` runs as root but never sources third-party PKGBUILDs itself: they are read and built only inside
  the build chroot, as the unprivileged `builder` user. AUR recipes are taken from the AUR head when first needed (not
  pinned; `--clean-buildroot` fetches and rebuilds everything). The packages built
  there are signed with this machine's Revolt key; the ISO trusts exactly that key (`revolt` keyring).
- **BlackArch / chaotic-aur.** The keyring packages are verified at build time the way `strap.sh` (blackarch) and the
  chaotic-aur instructions do it (signature against the published signer fingerprints), shipped in the ISO and loaded with
  `pacman-key --populate`; then the repos are added with the default SigLevel. If that fails the repo is skipped with a warning.
- **illogical-impulse is interactive.** The installer is not auto-answered. If a command fails, ii's own prompt
  (`R` repeat / `i` ignore / `e` exit) waits for you. Log: `/var/log/revolt-ii.log`; a failure summary is printed
  afterwards. To finish later: `cd ~/.cache/dots-hyprland && ./setup install`.
- **GRUB_TIMEOUT=-1.** The boot menu waits for a keypress, so `revolt update --reboot` asks before rebooting (and refuses with `-y`).
- **dinit services are best effort.** Service names (`chronyd`, `bluetoothd`, `NetworkManager`, ...) depend on the
  `*-dinit` packages; verify on a real system.
- **License.** `LICENSE` (MIT) covers Revolt's own scripts; see `THIRD-PARTY.md` for everything else.
- **CI.** `.github/workflows/ci.yml` regenerates `build-iso` and fails if it differs from the committed one, then runs syntax checks and shellcheck.

## Hyprland plugins (hyprpm)

`revolt plugins` (in the Hyprland session, as your user) shows each plugin hyprpm has enabled and whether the running
Hyprland really has it: it asks Hyprland to load the plugin's `.so` (a loaded one is refused harmlessly, a missing one
gets loaded now or Hyprland prints why not - e.g. built for another Hyprland, or "requires the OpenGL renderer").
`revolt plugins fix`: a plugin linked against a library that is gone (e.g. hyprflow: `liblua5.4.so.5.4`) gets that
library's package installed (`pacman -F`) and is loaded again; otherwise the headers and all plugins are rebuilt for the
installed Hyprland (`revolt-hyprpm-setup --update`, `hyprpm update -f`) and checked again; a plugin still failing
then gets its repository removed and added again (`hyprpm remove` + `hyprpm add`: a fresh clone - hyprpm's old copy
can be stale, that is what fixed hyprflow "Plugin failed to build"). hyprpm runs verbosely into
`~/.local/state/revolt/hyprpm-build.log`; on a failure the compiler's error lines are shown. `revolt-hyprpm-setup` marks
the packages of the plugins' libraries as explicitly installed, so cleaning orphans does not remove them.
build-iso records those packages for the prebuilt plugins (hyprflow needs lua 5.4, which in the build chroot only came
as a build dependency) in `hyprpm.info` and adds them to ii's package list, so they are on the ISO and get installed;
after restoring the plugins the installer checks each one with `ldd` and rebuilds them if a library is still missing.
A plugin that does not load turns its `plugin = { <name> = {...} }` settings into config errors; guard
them with `if hl.plugin.<name> then hl.config({ plugin = { <name> = {...} } }) end` (Hyprland reads the config again
after a plugin loads).

`revolt plugins force hyprflow`: hyprflow (alone among the plugins) refuses to load unless Hyprland's whole API hash
matches - the Hyprland commit plus the minor versions of aquamarine/hyprutils/hyprgraphics/hyprcursor/hyprlang, which a
distribution build can differ in without any ABI change (Hyprland itself does not check this). `force` builds hyprflow
from a local copy (`~/.local/share/revolt-os/hyprpm-src/hyprflow`) that compares the Hyprland commit only (a really
different Hyprland is still refused) and has no hyprpm commit pins; `revolt plugins unforce hyprflow` goes back.
hyprflow's source supports Hyprland 0.57.x (its 0.57 code path is chosen from the headers it is built against).

With "Install graphical stuff", the plugins that the dots' `hypr/` config actually uses are installed and enabled
(`usr/share/revolt-os/hyprpm-plugins.list`): **hyprflow**, **dynamic-cursors**, **hy3**, **hyprfocus** (from `hyprwm/hyprland-plugins`;
hyprpm builds all plugins of that repo but only hyprfocus is enabled) and **HyprWindowShade**
(`hyprexpo` / `hyprglass` are only commented-out experiments there, so they are not installed - add a line to the list to get them).

hyprpm is built for a *running* Hyprland: in a chroot `add`/`enable`/`update` fail ("Are you running hyprland?",
"Headers outdated"), and it refuses to run as root. `revolt-hyprpm-setup` therefore runs the real hyprpm as a normal user
against a tiny stand-in socket that answers the three things hyprpm asks the compositor (version of the *installed* binary,
loaded plugins, `/plugin load`). Hyprland loads the plugins at login (the config runs `hyprpm reload -n`).

- **Prebuilt:** build-iso runs it in the build chroot and packs hyprpm's state (`/var/cache/hyprpm/<user>`, older hyprpm:
  `~/.local/share/hyprpm`) together with the Hyprland version. revolt-install moves it to the new user and rewrites the paths
  - no compiling, no network. Only if Hyprland differs (the final update upgraded it) are they rebuilt during the install.
- A failure never fails the installation; re-run `revolt-hyprpm-setup` after the first boot (safe to repeat). Log: `/var/log/revolt-hyprpm.log`.
- After a Hyprland upgrade the plugins must be rebuilt for the new ABI: `revolt update` does it (`revolt-hyprpm-setup --update`).
- Not verified on a real Artix install - check `hyprpm list` after the first boot.

## illogical-impulse settings and fonts

- `config.json` from the root of the dots repo is copied to `~/.config/illogical-impulse/config.json` (graphical option only,
  applied after ii's installer so nothing overwrites it).
- Fonts it names: **JetBrains Mono NF**, **Space Grotesk**, **Readex Pro** come with ii's dependency list
  (`ttf-jetbrains-mono-nerd`, `otf-space-grotesk`, `ttf-readex-pro`); **Google Sans Flex** (variable font, the config sets its
  `wght`/`wdth`/`ROND` axes) and **Patrick Hand** have no stable Arch package, so `build-iso` takes them from `google/fonts`
  at a pinned commit (sha256-checked, OFL licences included) and the installer puts them in `/usr/share/fonts/revolt-os`.
- After the install, every font family found in `config.json` is checked with fontconfig; missing ones are reported as warnings.

## UEFI boot entries (before the bootloader is installed)

Right before `grub-install` registers the new `Revolt` entry, revolt-install lists the firmware boot entries (`efibootmgr -v`)
and lets you delete several, one or none (checklist, SPACE selects, Cancel/empty = delete nothing, then a confirmation).
Suggested - and pre-ticked - are only: entries whose GPT partition exists on no disk of this machine (`stale`, e.g. the old
install that was just wiped) and older `Revolt` / `BlitzArt` entries (`duplicate`). Windows, other distros, UEFI shell,
PXE, USB are listed but never pre-ticked. The new entry does not exist yet at that point, so it cannot be deleted by mistake.

The new entry is named **Revolt** (`grub-install --bootloader-id=Revolt`, GRUB in `\EFI\Revolt\`); if creating the
entry fails, GRUB goes to the removable path.

Naming: the system is called **Revolt** everywhere (os-release, GRUB menu, UEFI entry, installer, `/etc/issue`, paths,
commands, live login); only the motd and the installer's ASCII banner say **BlitzArt Revolt**. Commands: `revolt-install`
(installer), `revolt` (system toolbox, formerly `blitz`); paths `/usr/share/revolt-os`, `/usr/lib/revolt-os`, `/opt/revolt-os`,
build cache `/var/cache/revolt-os-build` (an old `/var/cache/blitzart-build` is moved there). Only the artools profile name
stays `blitzart` (`src/profile/blitzart`, `buildiso -p blitzart`); the ISO file is `revolt-blitz-*.iso`.
Machines installed before the rename keep working: their `blitz`/`blitzart-*` files are recognised (snapshots, hooks,
UEFI entries, hyprpm marker).