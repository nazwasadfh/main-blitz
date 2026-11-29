# BlitzArt Linux

Artix (dinit) based distro: btrfs + snapper + grub-btrfs, repos artix / arch / chaotic-aur / blackarch,
`blitz` system toolbox, `blitzinstall` installer (archinstall-like). Live ISO boots to tty.

## Build (on Artix)

    sudo pacman -S artools-iso        # build-iso offers to install the rest
    ./build-iso                       # one file, nothing else needed -> an ISO that installs fully OFFLINE
    ./build-iso -q                    # dry run (buildiso -q)
    ./build-iso --no-prebuild         # offline repo, but illogical-impulse / plugins / Python are left to the network
    ./build-iso -n                    # no offline repo at all (small ISO, the installer downloads everything)
    BLITZART_KERNELS=linux ./build-iso  # cache only these kernels (smaller ISO)

What `build-iso` does, in order (each phase shows a `[####....] n/7` header):

1. **Sources** - dots (`nazwasadfh/dots`, branch head), oh-my-zsh, sddm-slice, dots-hyprland, end4-pC (pinned commits),
   Bibata cursor and two Google fonts (pinned, sha256-checked).
2. **Keyrings** - one isolated build keyring (the host keyring is never touched): artix + archlinux, **chaotic-aur** and
   **blackarch** (each from its keyring *package*, whose signature is checked against the known signer fingerprints), and a
   **BlitzArt signing key** created once on the build machine (`/var/cache/blitzart-build/signing`, root only).
3. **Build chroot** (`/var/cache/blitzart-build/buildroot`, a clean Artix chroot reused between builds) - as the unprivileged
   user `builder`: illogical-impulse's meta packages (incl. **quickshell** and **microtex** from source) and every AUR-only
   dependency they need (found recursively through `.SRCINFO` + the AUR RPC), a `blitzart-keyring` package, **Python 3.12**
   (python-build-standalone via `uv`) + **wheels** for ii's venv, and the **Hyprland plugins** (hyprpm, the same
   `blitzart-hyprpm-setup` the installed system uses). Every built package is signed with the BlitzArt key. Unchanged recipes
   are not rebuilt; build logs: `/var/cache/blitzart-build/build-*.log`.
4. **Offline repo** - every package the installer can install (base, tools, all four kernels + headers, chaotic-aur and
   blackarch keyrings/mirrorlists, paru, the graphical stack incl. kitty/dolphin/brave, illogical-impulse) **with all
   dependencies**, signatures verified, into `/opt/blitzart/repo` on the ISO. A self-check resolves every package set
   against that repo alone and records the result (`blitzart-repo.info`): the installer reads it to decide what works offline.
   The **additional-packages catalogue** (graphics drivers for AMD / Intel / NVIDIA, browsers, GIMP, mpv,
   ... - `BA_DRIVER_CHOICES` / `BA_EXTRA_CHOICES` in `packages.sh`) is cached entry by entry: an entry that no longer
   exists or does not resolve is only a warning and is then installed from the network.
5. `buildiso -p blitzart -i dinit`.

Size: the full offline ISO is several GB (xorriso writes images over 4 GiB fine). Smaller: `BLITZART_KERNELS=linux`,
fewer entries in the catalogue, or `--no-prebuild`.

The build chroot is bind-mounted onto itself while it is used (pacman inside a chroot that is not a mount point cannot
check the disk space of its cache and refuses every install with "not enough free disk space").

## Install layout

- GPT + UEFI only: ESP 1G (`/boot/efi`) + btrfs root; no /home partition.
- Subvolumes: `@` (/, includes /home, /var/log, kernels) · `@snapshots` (/.snapshots) · `@pkg` (/var/cache/pacman/pkg).
  A snapshot of `/` therefore rolls back the whole system, home included. `/` in fstab has no `subvol=`
  so grub-btrfs snapshot entries boot correctly.
- chrony + chrony-dinit installed, service `chronyd` enabled (time sync) - on the installed system and in the live ISO.
- snapper config `root` (what `blitz` expects), baseline snapshot after install, `grub-btrfsd` as dinit service.
- Plain `pacman`/`paru` transactions (install/upgrade/remove) get a snapper pre/post pair via pacman hooks
  (`blitzart-snap`). Skipped when pacman is driven by `blitz` (blitz update makes its own pair) or when
  `BLITZART_NO_SNAP=1` is set. Number cleanup keeps the last 50 (10 important).
- os-release: NAME/PRETTY_NAME = "BlitzArt", ID=artix, ID_LIKE=arch (re-applied by a pacman hook), /etc/motd.

## Sources

`src/` is the real source; `tools/bundle.sh` regenerates the single-file `build-iso`.
All BlitzArt scripts share one helper library, `src/profile/blitzart/live-overlay/usr/lib/blitzart/common.sh`
(messages, colours, `ba_step` progress headers, warning log): `tools/bundle.sh` inlines it into `build-iso`, build-iso
inlines it into `blitz` and `blitzart-hyprpm-setup` (they run on the installed system), `blitzinstall` sources it.

## Live ISO login (hostname: blitz-live)

Users `blitzart` (sudo, passwordless) and `root`; password for both: `blitz`.
Shown on the tty login prompt (/etc/issue), in /etc/motd and in a welcome box at the start of blitzinstall.

## User services (dinit)

`dinit-user-spawn` is installed and enabled (live via profile.yaml services, installed system via boot.d), so `dinitctl list` works as a normal
user (user services in `~/.config/dinit.d`). turnstile is intentionally not used (it conflicts with elogind's
rundir handling; the Artix wiki says not to run both).

GRUB on the installed system: `GRUB_TIMEOUT=-1` (menu waits for a choice), `GRUB_TIMEOUT_STYLE=menu`.

## Audio (PipeWire, per-user dinit services)

`pipewire`, `pipewire-pulse`, `wireplumber` + their `-dinit` packages are installed. The three user services
(`pipewire`, `pipewire-pulse`, `wireplumber`) are enabled via `~/.config/dinit.d/boot.d/` for the created user
and for `/etc/skel` (new users); in the live session through the live skel. Requires `dinit-user-spawn`.

## Graphical stack (EXPERIMENTAL, off by default)

blitzinstall menu: "Install graphical stuff (EXPERIMENTAL)" - default **No**. With No nothing changes
(the live ISO and the default install stay console-only).

With **Yes**, additionally:
- `sddm` + `sddm-dinit` (service enabled; never started in the live ISO), theme **sddm-slice**
  (cloned at build time, copied from the ISO; `/etc/sddm.conf` -> `[Theme] Current=sddm-slice`);
  theme deps `qt6-5compat`, `qt6-virtualkeyboard`, `ttf-roboto`; `xorg-server` for sddm's X11 greeter.
- `hyprland`, `hyprpm` (+ `ninja`, for building plugins) (+ portal, hyprlock, hypridle, qt wayland, wl-clipboard, playerctl, brightnessctl, swaybg),
  (the dots' `hypr` directory is NOT copied).
- `kitty`, `dolphin` and `brave-bin` (chaotic-aur).

Everything is cached in the ISO's offline repo. Built with `-n` it is downloaded instead.

sddm-slice fix: the theme ships Qt6 imports but no `QtVersion` in `metadata.desktop`, so SDDM started the
Qt5 greeter ("Library import requires a version") and fell back to the default theme. build-iso patches the
staged theme (`QtVersion=6`) and blitzinstall re-checks it when copying the theme to the target.

### Dark theme (GUI option only)

GTK 3/4: Adwaita-dark (`gnome-themes-extra`, `settings.ini`, `GTK_THEME=Adwaita:dark`, dconf default `prefer-dark`
+ `xdg-desktop-portal-gtk` settings portal). Qt6 and KDE apps (dolphin): platform theme `kde`
(`plasma-integration`, `QT_QPA_PLATFORMTHEME=kde`) reading `~/.config/kdeglobals` = BreezeDark + Breeze style + `breeze-dark` icons.
The dots' hypr `env.lua` also sets `QT_QPA_PLATFORMTHEME=kde`, which only works when `plasma-integration` is installed
(without it Qt silently falls back to the light default). `/usr/local/bin/dolphin` is a tiny wrapper that guarantees the env.
Image formats for thumbnails: `libheif`, `libavif`, `kimageformats`.

### Cursor (GUI option only)

Bibata-Modern-Classic (regular, size 24) for Wayland, X11 and XWayland. It is AUR-only, so build-iso bundles the upstream
release tarball into the ISO (cached in /var/cache/blitzart-build/bibata) and blitzinstall unpacks it to
`/usr/share/icons`. Set via `XCURSOR_THEME`/`XCURSOR_SIZE` (`/etc/profile.d/blitzart-cursor.sh`, `/etc/environment`),
`/usr/share/icons/default/index.theme` (X11 fallback), GTK `settings.ini` and a dconf default.


## illogical-impulse + end4-pC (GUI option only)

With the graphical option the installer sets up end-4's **illogical-impulse** the way its own installer does
(`curl -s https://ii.clsty.link/get` clones `end-4/dots-hyprland` into `~/.cache/dots-hyprland` and runs `./setup install`),
but from the ISO:

- **Packages:** ii's meta packages (`sdata/dist-arch/*`, incl. quickshell and microtex) and their AUR dependencies were built by
  build-iso and are installed from the offline repo. ii's installer then runs with
  `--skip-alldeps --force --skip-sysupdate --skip-plasmaintg --skip-fish --skip-allsetups`: it only installs its config
  files - no yay, no AUR, no network. (An ISO built with `--no-prebuild` falls back to ii's own dependency step, online.)
- **Python venv** (`~/.local/state/quickshell/.venv`): created offline from the bundled Python 3.12 (`/opt/blitzart/python`)
  and the prebuilt wheels - only if ii's `requirements.txt` matches the one they were built from, otherwise online with `uv`.
- `ii`'s setups step needs a running init, so its dinit equivalents are applied directly (i2c group + module, ydotool and
  bluetooth services, user services).
- **Priority:** your dots are applied LAST, over ii's: `kitty`, `fastfetch`, `eza`, `starship.toml`, `.zshrc` replace ii's,
  and your `hypr/` is MERGED over ii's (your files win; files only ii ships, such as
  `custom/scripts/__restore_video_wallpaper.sh`, stay).
- **end4-pC:** extracted to `~/.config/quickshell/end4-pC` AFTER ii (ii's file step does `rsync --delete` on all of
  `~/.config/quickshell`). Your `hypr` starts it with `qs -c ~/.config/quickshell/end4-pC/`.
- If ii's installer fails, the install continues with a warning; re-run `cd ~/.cache/dots-hyprland && ./setup install`.
- The built packages (`illogical-impulse-*`, `blitzart-keyring` and AUR builds) are in no online repository: `pacman -Qm`
  lists them. ii's own update flow (`git pull && ./setup install`) rebuilds them when you want newer versions.

## Offline installation and install order

blitzinstall checks the network at start. Without it, and with a complete offline repo, it offers **Install offline**:
basestrap and every later phase use only the ISO's repo (bind-mounted into the target as `[blitzart-local]` while
installing), the live keyring is populated from the keyrings the ISO carries (artix, archlinux, chaotic, blackarch,
blitzart). Kernels or extra packages that are not on the ISO are refused offline with a clear message.

Order (one `[####....] n/N` header per phase): disk -> base system -> configuration -> repositories (chaotic-aur and
blackarch keyrings/mirrorlists from the ISO, paru) -> graphical stack -> ii packages -> additional packages (ISO) ->
**update** -> packages from the network -> illogical-impulse files + venv -> Hyprland plugins -> bootloader.

- **Update** (menu: "Update at the end", default Yes, only with network): everything from the ISO is installed first
  (older, but consistent), then one `pacman -Syu` brings the whole system up to date - never a partial upgrade.
  After it, only what is not on the ISO is installed, from the mirrors (the ISO's older versions must not downgrade anything).
  Offline, the ISO's versions stay; update later with `blitz update`.
- **Hyprland plugins** are prebuilt for the ISO's Hyprland. If the update brought a newer Hyprland they are rebuilt
  (network); offline nothing needs to be built.
- At the end: a summary dialog (time, number of warnings, a button that lists them); the log is copied to
  `/var/log/blitzinstall.log` on the new system.

- Snapshots: the "BlitzArt fresh install" baseline has no cleanup algorithm and `important=yes`, so snapper's
  number cleanup never removes it; `blitz snapshot prune` skips it too (delete it explicitly if you really want to).
- Dual-boot: `os-prober` is installed and enabled in GRUB (GRUB_DISABLE_OS_PROBER=false). It adds a few seconds
  to every `grub-mkconfig`, including the ones grub-btrfsd triggers after each snapshot.
- Disk picker: lists real disks by TYPE (virtio disks are no longer hidden) and warns if you pick the live medium.
- `linux-headers` for every selected kernel are installed (DKMS).
- [blackarch] and [chaotic-aur] use their mirrorlist packages, with the main server as a fallback `Server =` line.

## Kernels and additional packages

- **Kernels:** linux, linux-lts, linux-zen, linux-hardened (+ headers) - all on the ISO. The checklist marks each one
  `[ISO]` or `[online]` (e.g. with `BLITZART_KERNELS=linux`).
- **Additional packages:** a checklist of the catalogue (graphics drivers pre-ticked for the GPUs found in `/sys/bus/pci`),
  each entry marked `[ISO]` / `[online]`, plus a free-text field for anything else.
- What is on the ISO is installed before the final update; what is not is installed **from the network after it**
  ("Packages from the network" phase), so nothing mixes old and new versions. If one package fails, the others are
  installed one by one instead of all failing together.
- **Offline** and something is not on the ISO: the installer asks - configure the network (nmtui) and install it, skip it
  (at least one selected kernel must be on the ISO), or go back.

## Installer look

`dialog` uses a BlitzArt theme (`/usr/share/blitzart/dialogrc`: dark, magenta accent, cyan selection), a welcome screen
shows the logo, what the ISO carries offline and the network state; the main menu shows network and update choices.
The terminal output during the installation has a progress header per phase and pacman-style messages; every warning
is collected for the final summary.

## Pinned sources, BlackArch, ii, GRUB (notes)

- **Pins.** oh-my-zsh, sddm-slice, dots-hyprland, end4-pC are fetched at an exact commit and the Bibata cursor at a tag
  verified by sha256 (`PINS` block in `tools/build-iso.in`). `./build-iso --latest` ignores the pins. `tools/update-pins.sh`
  shows newer upstream versions (`--write` applies them; then run `tools/bundle.sh`). Your own dots follow the branch head
  unless `BLITZART_DOTS_REF=<full sha>` is set.
- **Security.** `build-iso` runs as root but never sources third-party PKGBUILDs itself: they are read and built only inside
  the build chroot, as the unprivileged `builder` user. AUR recipes are taken from the AUR head when first needed (not
  pinned; `--clean-buildroot` fetches and rebuilds everything). The packages built
  there are signed with this machine's BlitzArt key; the ISO trusts exactly that key (`blitzart` keyring).
- **BlackArch / chaotic-aur.** The keyring packages are verified at build time the way `strap.sh` (blackarch) and the
  chaotic-aur instructions do it (signature against the published signer fingerprints), shipped in the ISO and loaded with
  `pacman-key --populate`; then the repos are added with the default SigLevel. If that fails the repo is skipped with a warning.
- **illogical-impulse is interactive.** The installer is not auto-answered. If a command fails, ii's own prompt
  (`R` repeat / `i` ignore / `e` exit) waits for you. Log: `/var/log/blitzart-ii.log`; a failure summary is printed
  afterwards. To finish later: `cd ~/.cache/dots-hyprland && ./setup install`.
- **GRUB_TIMEOUT=-1.** The boot menu waits for a keypress, so `blitz update --reboot` asks before rebooting (and refuses with `-y`).
- **dinit services are best effort.** Service names (`chronyd`, `bluetoothd`, `NetworkManager`, ...) depend on the
  `*-dinit` packages; verify on a real system.
- **License.** `LICENSE` (MIT) covers BlitzArt's own scripts; see `THIRD-PARTY.md` for everything else.
- **CI.** `.github/workflows/ci.yml` regenerates `build-iso` and fails if it differs from the committed one, then runs syntax checks and shellcheck.

## Hyprland plugins (hyprpm)

With "Install graphical stuff", the plugins that the dots' `hypr/` config actually uses are installed and enabled
(`usr/share/blitzart/hyprpm-plugins.list`): **hyprflow**, **dynamic-cursors**, **hy3**, **hyprfocus** (from `hyprwm/hyprland-plugins`;
hyprpm builds all plugins of that repo but only hyprfocus is enabled) and **HyprWindowShade**
(`hyprexpo` / `hyprglass` are only commented-out experiments there, so they are not installed - add a line to the list to get them).

hyprpm is built for a *running* Hyprland: in a chroot `add`/`enable`/`update` fail ("Are you running hyprland?",
"Headers outdated"), and it refuses to run as root. `blitzart-hyprpm-setup` therefore runs the real hyprpm as a normal user
against a tiny stand-in socket that answers the three things hyprpm asks the compositor (version of the *installed* binary,
loaded plugins, `/plugin load`). Hyprland loads the plugins at login (the config runs `hyprpm reload -n`).

- **Prebuilt:** build-iso runs it in the build chroot and packs hyprpm's state (`/var/cache/hyprpm/<user>`, older hyprpm:
  `~/.local/share/hyprpm`) together with the Hyprland version. blitzinstall moves it to the new user and rewrites the paths
  - no compiling, no network. Only if Hyprland differs (the final update upgraded it) are they rebuilt during the install.
- A failure never fails the installation; re-run `blitzart-hyprpm-setup` after the first boot (safe to repeat). Log: `/var/log/blitzart-hyprpm.log`.
- After a Hyprland upgrade the plugins must be rebuilt for the new ABI: `blitz update` does it (`blitzart-hyprpm-setup --update`).
- Not verified on a real Artix install - check `hyprpm list` after the first boot.

## illogical-impulse settings and fonts

- `config.json` from the root of the dots repo is copied to `~/.config/illogical-impulse/config.json` (graphical option only,
  applied after ii's installer so nothing overwrites it).
- Fonts it names: **JetBrains Mono NF**, **Space Grotesk**, **Readex Pro** come with ii's dependency list
  (`ttf-jetbrains-mono-nerd`, `otf-space-grotesk`, `ttf-readex-pro`); **Google Sans Flex** (variable font, the config sets its
  `wght`/`wdth`/`ROND` axes) and **Patrick Hand** have no stable Arch package, so `build-iso` takes them from `google/fonts`
  at a pinned commit (sha256-checked, OFL licences included) and the installer puts them in `/usr/share/fonts/blitzart`.
- After the install, every font family found in `config.json` is checked with fontconfig; missing ones are reported as warnings.

## UEFI boot entries (before the bootloader is installed)

Right before `grub-install` registers the new `BlitzArt` entry, blitzinstall lists the firmware boot entries (`efibootmgr -v`)
and lets you delete several, one or none (checklist, SPACE selects, Cancel/empty = delete nothing, then a confirmation).
Suggested - and pre-ticked - are only: entries whose GPT partition exists on no disk of this machine (`stale`, e.g. the old
install that was just wiped) and older `BlitzArt` entries (`duplicate`). Windows, other distros, UEFI shell, PXE, USB are
listed but never pre-ticked. The new entry does not exist yet at that point, so it cannot be deleted by mistake.
