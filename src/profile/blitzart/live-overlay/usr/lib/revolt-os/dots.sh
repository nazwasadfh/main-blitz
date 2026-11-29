# shellcheck shell=bash
# revolt_apply_dots <home> [owner]
# Copies the Revolt dotfiles (fastfetch, kitty, starship.toml, .zshrc, oh-my-zsh)
# from /usr/share/revolt-os into <home>. Everything comes from the ISO (no network).
BA_DOTS=/usr/share/revolt-os/dots
BA_OMZ=/usr/share/revolt-os/oh-my-zsh
BA_NVIM=/usr/share/revolt-os/nvim

revolt_apply_dots() {
    local h=$1 owner=${2:-}
    [[ -d $h ]] || mkdir -p "$h"
    mkdir -p "$h/.config"
    [[ -d $BA_DOTS/fastfetch ]]    && { rm -rf "$h/.config/fastfetch"; cp -r "$BA_DOTS/fastfetch" "$h/.config/fastfetch"; }
    [[ -d $BA_DOTS/eza ]]          && { rm -rf "$h/.config/eza";       cp -r "$BA_DOTS/eza" "$h/.config/eza"; }
    [[ -d $BA_DOTS/kitty ]]        && { rm -rf "$h/.config/kitty";     cp -r "$BA_DOTS/kitty" "$h/.config/kitty"; }
    [[ -f $BA_DOTS/starship.toml ]] && cp "$BA_DOTS/starship.toml" "$h/.config/starship.toml"
    [[ -f $BA_DOTS/.zshrc ]]       && cp "$BA_DOTS/.zshrc" "$h/.zshrc"
    if [[ -d $BA_OMZ ]]; then
        rm -rf "$h/.oh-my-zsh"; cp -r "$BA_OMZ" "$h/.oh-my-zsh"
        mkdir -p "$h/.oh-my-zsh/custom/plugins"
        local p
        for p in zsh-syntax-highlighting zsh-autosuggestions zsh-history-substring-search; do
            ln -sfn "/usr/share/zsh/plugins/$p" "$h/.oh-my-zsh/custom/plugins/$p"
        done
    fi
    mkdir -p "$h/.config/mcfly"
    # what the dots' install.sh puts in place
    [[ -f $BA_DOTS/wall.jpg ]] && { mkdir -p "$h/Photos"; cp "$BA_DOTS/wall.jpg" "$h/Photos/wall.jpg"; }
    [[ -f $BA_DOTS/face.jpg ]] && { cp "$BA_DOTS/face.jpg" "$h/face.jpg"; cp "$BA_DOTS/face.jpg" "$h/.face"; }   # .face: SDDM avatar
    [[ -f $BA_DOTS/superduper.json ]] && install -Dm644 "$BA_DOTS/superduper.json" "$h/.local/share/easyeffects/output/superduper.json"
    [[ -d $BA_NVIM && ! -e $h/.config/nvim ]] && cp -r "$BA_NVIM" "$h/.config/nvim"
    [[ -n $owner ]] && chown -R "$owner" "$h/.config" "$h/.zshrc" "$h/.oh-my-zsh" "$h/Photos" "$h/face.jpg" "$h/.face" "$h/.local" 2>/dev/null
    return 0
}

# revolt_personalize <dir> <user> [home]
# The dots come from the user "imfl": every path /home/imfl (and the placeholder /home/USERNAME) becomes the new
# user's real home - which is not always /home/<user>, and config files cannot say "~" - and any other "imfl" the
# user name. Only text files of the dots in <dir> are touched. [home] = the home as the installed system sees it
# (default <dir>; the installer passes /home/<user> while the files are under /mnt).
BA_DOTS_USER=imfl
revolt_personalize() {
    local d=$1 u=$2 home=${3:-$1} t
    [[ -n $u && $u != "$BA_DOTS_USER" && -d $d ]] || return 0
    local -a targets=()
    for t in .zshrc .config/hypr .config/illogical-impulse .config/kitty .config/fastfetch .config/eza \
             .config/starship.toml .local/share/easyeffects/output/superduper.json; do
        [[ -e $d/$t ]] && targets+=("$d/$t")
    done
    ((${#targets[@]})) || return 0
    grep -rlIZ -e "$BA_DOTS_USER" -e /home/USERNAME "${targets[@]}" 2>/dev/null \
        | xargs -0 -r sed -i -e "s|/home/$BA_DOTS_USER\b|$home|g" -e "s|/home/USERNAME\b|$home|g" -e "s|\b$BA_DOTS_USER\b|$u|g"
    return 0
}

# revolt_apply_hypr <home> [owner]  - only used by the graphical option.
# MERGES the dots' hypr directory over ~/.config/hypr: the user's files win, files that only illogical-impulse
# ships (e.g. custom/scripts/__restore_video_wallpaper.sh, which the hypr config calls) are kept.
revolt_apply_hypr() {
    local h=$1 owner=${2:-}
    [[ -d $BA_DOTS/hypr ]] || return 0
    mkdir -p "$h/.config/hypr"
    cp -a "$BA_DOTS/hypr/." "$h/.config/hypr/"
    [[ -n $owner ]] && chown -R "$owner" "$h/.config/hypr" 2>/dev/null
    return 0
}

# revolt_apply_ii_config <home> [owner]  - only used by the graphical option.
# The dots' config.json is the illogical-impulse settings file: it goes to ~/.config/illogical-impulse/config.json.
# Applied AFTER ii's installer so that nothing overwrites it.
revolt_apply_ii_config() {
    local h=$1 owner=${2:-}
    [[ -f $BA_DOTS/config.json ]] || return 0
    mkdir -p "$h/.config/illogical-impulse"
    cp "$BA_DOTS/config.json" "$h/.config/illogical-impulse/config.json"
    # folders the config points to (wallpaper, wallpaper picker, screen recordings)
    mkdir -p "$h/Photos" "$h/Obrazy/Wallpapers" "$h/Wideo/rec"
    [[ -n $owner ]] && chown "$owner" "$h/Photos" "$h/Obrazy" "$h/Obrazy/Wallpapers" "$h/Wideo" "$h/Wideo/rec" 2>/dev/null
    [[ -n $owner ]] && chown -R "$owner" "$h/.config/illogical-impulse" 2>/dev/null
    return 0
}
