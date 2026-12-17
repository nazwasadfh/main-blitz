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
    sbctl libnotify gawk   # Secure Boot (revolt secureboot); revolt guard (notifications, its watchers)
    networkmanager networkmanager-dinit acpid-dinit cronie-dinit
    sudo nano neovim curl wget rsync man-db man-pages
    pacman-contrib reflector
    chrony chrony-dinit
    pipewire pipewire-pulse wireplumber
    pipewire-dinit pipewire-pulse-dinit wireplumber-dinit
)

# firewall (installer option "Firewall", on by default): nftables with Revolt's ruleset, started by dinit
BA_FIREWALL_PKGS=(nftables nftables-dinit)
# DMA protection: bolt = Thunderbolt/USB4 device authorization (boltctl), started by D-Bus when needed
BA_DMA_PKGS=(bolt)
# kernel parameters of the DMA protection: the IOMMU on and strict (devices can only reach the memory the kernel maps
# for them), no passthrough, every device isolated (AMD), and no bus mastering in the window before the IOMMU is up
BA_DMA_CMDLINE="intel_iommu=on amd_iommu=force_isolation iommu=force iommu.passthrough=0 iommu.strict=1 efi=disable_early_pci_dma"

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
    # (the installer turns nvidia-open-dkms into the prebuilt nvidia-open / nvidia-open-lts for linux / linux-lts,
    #  so nothing is compiled; DKMS stays only for linux-zen / linux-hardened)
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
# SDDM with Revolt's own theme (plain QtQuick, Qt 6 greeter); qt6-5compat is also used by the shell (illogical-impulse).
BA_GUI_PKGS=(
    sddm sddm-dinit qt6-5compat qt6-virtualkeyboard ttf-roboto xorg-server
    cava   # wall-hunt: the eye of the live wallpaper moves on the beat of the music
    hyprland hyprpm ninja xdg-desktop-portal-hyprland hyprlock hypridle qt5-wayland qt6-wayland qt6-svg
    # hyprpm (headers + plugins are prebuilt in the ISO, rebuilt after a Hyprland upgrade): hyprpm's own list
    # (cmake cpio hyprwayland-scanner pkg-config g++ gcc git) + Hyprland's optional deps for plugins
    # (glaze hyprland-protocols meson) + ninja xorgproto; lua/pango/libinput/... for the plugins themselves.
    # lua54: hyprflow links Lua 5.4 (pkg-config lua5.4 -> liblua5.4.so.5.4); Arch's `lua` is a newer Lua, 5.4 is lua54.
    # Without it Hyprland refuses hyprflow at login ("liblua5.4.so.5.4: cannot open shared object file").
    cmake cpio meson glaze hyprland-protocols hyprwayland-scanner xorgproto gcc make pkgconf git python lua lua54 sudo
    # polkit: pkexec - the shell's own polkit agent asks for the password (e.g. firewall ports in ReVolt options)
    polkit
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
#   BA_II_FAILED   meta packages that could not be built (the installer installs their dependencies instead)
#   BA_II_FAILED_DEPS  their dependencies (cached in the offline repo where they exist)
BA_II_BUILT=0; BA_II_PKGS=(); BA_II_FAILED=(); BA_II_FAILED_DEPS=()
BA_LIB_DIR=$(dirname "${BASH_SOURCE[0]}")
# shellcheck disable=SC1091
[[ -r $BA_LIB_DIR/ii-packages.sh ]] && . "$BA_LIB_DIR/ii-packages.sh"

ba_kernel_pkgs() { local k; for k in "${BA_KERNELS[@]}"; do printf '%s\n' "$k" "$k-headers"; done; }

# Hardware support: revolt-install installs (and enables) only what the computer has - see hw_detect there.
# "key|packages" (comma separated); all cached in the ISO, so an offline install gets them too.
BA_HW_CHOICES=(
    "laptop|power-profiles-daemon,power-profiles-daemon-dinit"
    "intel-laptop|thermald,thermald-dinit"
    "bluetooth|bluez,bluez-utils,bluez-dinit"
    "sof|sof-firmware,alsa-ucm-conf"
    "fingerprint|fprintd"
    "broadcom-wl|broadcom-wl-dkms"
    "nouveau|mesa,lib32-mesa,vulkan-nouveau,vulkan-icd-loader"
    "intel-legacy-va|libva-intel-driver"
    "vm-qemu|qemu-guest-agent,qemu-guest-agent-dinit,spice-vdagent"
    "vm-vbox|virtualbox-guest-utils"
    "vm-vmware|open-vm-tools"
    "smart|smartmontools"
    "fwupd|fwupd"
)
ba_hw_pkgs() { local k=$1 e; for e in "${BA_HW_CHOICES[@]}"; do [[ ${e%%|*} == "$k" ]] && tr ',' '\n' <<<"${e#*|}"; done; return 0; }

# the essential part of the offline repo (build-iso fails if one of these does not exist)
ba_core_offline_pkgs() {
    printf '%s\n' "${BA_BASE_PKGS[@]}" "${BA_TOOLS_PKGS[@]}" "${BA_GUI_PKGS[@]}" "${BA_II_PKGS[@]}" "${BA_II_FAILED_DEPS[@]}" \
        "${BA_REPO_KEYRING_PKGS[@]}" "${BA_REPO_PKGS[@]}" "${BA_FIREWALL_PKGS[@]}" "${BA_DMA_PKGS[@]}"
    ba_kernel_pkgs
}
# the optional part: catalogue packages (a renamed/removed one is only a warning)
ba_optional_offline_pkgs() {
    ba_choice_pkgs "${BA_DRIVER_CHOICES[@]}" "${BA_EXTRA_CHOICES[@]}"
    echo nvidia-open; echo nvidia-open-lts   # the prebuilt modules the installer uses instead of nvidia-open-dkms
    local e; for e in "${BA_HW_CHOICES[@]}"; do tr ',' '\n' <<<"${e#*|}"; done
}
# everything that goes into the offline repo (dependencies are resolved by build-iso)
ba_all_offline_pkgs() { ba_core_offline_pkgs; ba_optional_offline_pkgs; }
