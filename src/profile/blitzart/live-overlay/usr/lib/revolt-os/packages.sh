# shellcheck shell=bash disable=SC2034
# Package sets shared by build-iso (offline repo) and revolt-install. EVERYTHING listed here is cached in the ISO's
# offline repo (/opt/revolt-os/repo) together with all dependencies, so an installation needs no network.
# Packages from chaotic-aur and blackarch are cached too (verified with their own keyrings), and the AUR/source
# parts of illogical-impulse are built by build-iso in a clean chroot and signed with the build's Revolt key.

BA_TOOLS_PKGS=(
    eza ugrep tree fastfetch git starship
    zsh zsh-syntax-highlighting zsh-autosuggestions zsh-history-substring-search
    fzf bat mcfly zoxide
    # fonts: kitty config uses VictorMono Nerd Font Mono; symbols = fallback glyphs for any font
    ttf-victor-mono-nerd ttf-nerd-fonts-symbols
    # used by aliases in the dots .zshrc
    expac hwinfo python-pygments pkgfile
    # menus of `revolt rollback` / `revolt snapshot`
    dialog
)

BA_BASE_PKGS=(
    base base-devel dinit elogind-dinit dbus-dinit dinit-user-spawn
    linux-firmware intel-ucode amd-ucode
    mkinitcpio artix-keyring artix-archlinux-support archlinux-keyring
    btrfs-progs dosfstools efibootmgr os-prober grub snapper grub-btrfs inotify-tools cryptsetup
    networkmanager networkmanager-dinit acpid-dinit cronie-dinit
    sudo nano neovim curl wget rsync man-db man-pages
    pacman-contrib reflector
    chrony chrony-dinit
    pipewire pipewire-pulse wireplumber
    pipewire-dinit pipewire-pulse-dinit wireplumber-dinit
)

# firewall (installer option "Firewall", on by default): nftables with Revolt's ruleset, started by dinit
BA_FIREWALL_PKGS=(nftables nftables-dinit)

# every kernel offered by the installer (+ headers for DKMS) - all cached in the ISO
# ("name|description" for the installer's checklist)
BA_KERNEL_CHOICES=(
    "linux|Mainline (default)"
    "linux-lts|Long term support"
    "linux-zen|Zen (desktop tuned)"
    "linux-hardened|Hardened (security patches)"
)
BA_KERNELS=(); for _k in "${BA_KERNEL_CHOICES[@]}"; do BA_KERNELS+=("${_k%%|*}"); done; unset _k

# "Additional packages" catalogue: cached in the ISO, picked in the installer's checklist. Anything else can still be
# typed in (it then comes from the network). "pkg[,pkg...]|description" - one entry may install several packages.
# Graphics drivers are pre-ticked for the GPUs revolt-install finds (/sys/bus/pci).
BA_DRIVER_CHOICES=(
    "mesa,vulkan-radeon,lib32-mesa,lib32-vulkan-radeon,vulkan-icd-loader,lib32-vulkan-icd-loader|AMD graphics (Mesa, Vulkan)"
    "mesa,vulkan-intel,intel-media-driver,lib32-mesa,lib32-vulkan-intel,vulkan-icd-loader,lib32-vulkan-icd-loader|Intel graphics (Mesa, Vulkan, VA-API)"
    "nvidia-open-dkms,nvidia-utils,lib32-nvidia-utils,nvidia-settings,egl-wayland|NVIDIA graphics (open kernel modules, Turing+)"
)
# "pkg[,pkg...]|description|category" - the installer shows one checklist per category
BA_EXTRA_CHOICES=(
    "firefox|Firefox web browser|Internet"
    "chromium|Chromium web browser|Internet"
    "thunderbird|Thunderbird mail|Internet"
    "discord|Discord|Internet"
    "telegram-desktop|Telegram|Internet"
    "qbittorrent|qBittorrent|Internet"
    "mpv|mpv video player|Multimedia"
    "vlc,vlc-plugins-all|VLC media player|Multimedia"
    "audacity|Audacity audio editor|Multimedia"
    "gimp|GIMP image editor|Graphics"
    "inkscape|Inkscape vector graphics|Graphics"
    "krita|Krita painting|Graphics"
    "btop,htop,nvtop|System monitors (btop, htop, nvtop)|System tools"
    "gparted|GParted partition editor|System tools"
    "p7zip,unrar,unzip,zip|Archive tools|System tools"
    "keepassxc|KeePassXC password manager|System tools"
    "openssh|OpenSSH client/server|System tools"
    "flatpak|Flatpak|Containers & compatibility"
    "distrobox,podman|Distrobox + podman|Containers & compatibility"
    "wine,winetricks|Wine|Containers & compatibility"
    "aircrack-ng|aircrack-ng (Wi-Fi auditing suite)|blackcat"
    "hashcat|hashcat (GPU password recovery)|blackcat"
    "hcxdumptool|hcxdumptool (capture Wi-Fi handshakes / PMKID)|blackcat"
    "hcxtools|hcxtools (convert captures for hashcat)|blackcat"
    "crunch|crunch (wordlist generator)|blackcat"
)

# description / category of a catalogue entry (drivers have no category field: "Graphics drivers")
ba_choice_desc() { local r=${1#*|}; echo "${r%%|*}"; }
ba_choice_cat()  { local r=${1#*|}; [[ $r == *"|"* ]] && echo "${r#*|}" || echo "Graphics drivers"; }

# all packages of the catalogues above
ba_choice_pkgs() { local e; for e in "$@"; do tr ',' '\n' <<<"${e%%|*}"; done; }

# third-party repositories: keyrings + mirrorlists (installed by revolt-install's repo phase) and their packages
BA_REPO_KEYRING_PKGS=(chaotic-keyring chaotic-mirrorlist blackarch-keyring blackarch-mirrorlist revolt-keyring)
BA_REPO_PKGS=(paru)   # chaotic-aur

# Optional graphical stack (revolt-install: "Graphical stuff", on by default).
# sddm-slice is a Qt6 theme: needs qt6-5compat (Qt5Compat.GraphicalEffects) + qt6-virtualkeyboard.
BA_GUI_PKGS=(
    sddm sddm-dinit qt6-5compat qt6-virtualkeyboard ttf-roboto xorg-server
    hyprland hyprpm ninja xdg-desktop-portal-hyprland hyprlock hypridle qt5-wayland qt6-wayland qt6-svg
    # hyprpm (headers + plugins are prebuilt in the ISO, rebuilt after a Hyprland upgrade): hyprpm's own list
    # (cmake cpio hyprwayland-scanner pkg-config g++ gcc git) + Hyprland's optional deps for plugins
    # (glaze hyprland-protocols meson) + ninja xorgproto; lua/pango/libinput/... for the plugins themselves
    cmake cpio meson glaze hyprland-protocols hyprwayland-scanner xorgproto gcc make pkgconf git python lua sudo
    wl-clipboard playerctl brightnessctl swaybg
    # dark theme: GTK (Adwaita-dark), Qt6 + KDE apps (plasma-integration reads kdeglobals = BreezeDark), dconf default
    gnome-themes-extra adwaita-icon-theme plasma-integration breeze breeze-icons
    dconf gsettings-desktop-schemas xdg-desktop-portal-gtk
    # image formats for dolphin thumbnails / Qt apps
    libheif libavif kimageformats
    # fonts named in the dots' illogical-impulse config.json: JetBrains Mono NF, Space Grotesk, Readex Pro come with ii's
    # own dependency list; Google Sans Flex and Patrick Hand are bundled by build-iso (/usr/share/revolt-os/fonts).
    fontconfig
    stow tmux jq
    # apps
    kitty dolphin brave-bin
)

# per-user dinit services enabled for every new user (see revolt-install / live skel)
BA_USER_SERVICES=(pipewire pipewire-pulse wireplumber)

# illogical-impulse: written by build-iso (ii-packages.sh):
#   BA_II_BUILT=1  its meta packages (incl. quickshell, microtex and AUR dependencies) were built for this ISO
#   BA_II_PKGS     what revolt-install installs before running ii's own installer with --skip-alldeps
BA_II_BUILT=0; BA_II_PKGS=()
BA_LIB_DIR=$(dirname "${BASH_SOURCE[0]}")
# shellcheck disable=SC1091
[[ -r $BA_LIB_DIR/ii-packages.sh ]] && . "$BA_LIB_DIR/ii-packages.sh"

ba_kernel_pkgs() { local k; for k in "${BA_KERNELS[@]}"; do printf '%s\n' "$k" "$k-headers"; done; }

# the essential part of the offline repo (build-iso fails if one of these does not exist)
ba_core_offline_pkgs() {
    printf '%s\n' "${BA_BASE_PKGS[@]}" "${BA_TOOLS_PKGS[@]}" "${BA_GUI_PKGS[@]}" "${BA_II_PKGS[@]}" \
        "${BA_REPO_KEYRING_PKGS[@]}" "${BA_REPO_PKGS[@]}" "${BA_FIREWALL_PKGS[@]}"
    ba_kernel_pkgs
}
# the optional part: catalogue packages (a renamed/removed one is only a warning)
ba_optional_offline_pkgs() { ba_choice_pkgs "${BA_DRIVER_CHOICES[@]}" "${BA_EXTRA_CHOICES[@]}"; }
# everything that goes into the offline repo (dependencies are resolved by build-iso)
ba_all_offline_pkgs() { ba_core_offline_pkgs; ba_optional_offline_pkgs; }
