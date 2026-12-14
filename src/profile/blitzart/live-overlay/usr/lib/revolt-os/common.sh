# shellcheck shell=bash
# Revolt - shared shell helpers. ONE source for every Revolt script:
#   build-iso               inlined by tools/bundle.sh
#   revolt, hyprpm-setup     inlined by build-iso when the ISO is staged
#   revolt-install            sourced from /usr/lib/revolt-os/common.sh on the live system
# Safe under `set -euo pipefail`. Nothing here exits unless asked to (die).

[[ -n ${BA_COMMON_LOADED:-} ]] && return 0
BA_COMMON_LOADED=1

# ---- colours: only on a terminal (or BA_FORCE_COLOR=1), never with NO_COLOR
if [[ -z ${NO_COLOR:-} ]] && { [[ -t 1 ]] || [[ -n ${BA_FORCE_COLOR:-} ]]; }; then
    B=$'\e[1m'; D=$'\e[2m'; R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; C=$'\e[36m'; N=$'\e[0m'
    A=$'\e[1;35m'   # Revolt accent (bold magenta)
else
    B=""; D=""; R=""; G=""; Y=""; C=""; N=""; A=""
fi

# ---- messages (pacman/makepkg style)
#   msg   a step            ==> Installing base system
#   info  a detail            -> 312 packages
#   ok    a success           ok sddm enabled
#   warn  a problem, goes on  ==> WARNING: ...      (also counted in $BA_WARN_LOG, if set)
#   die   fatal               ==> ERROR: ...        (exit 1)
msg()  { printf '%s==>%s %s%s%s\n' "$G" "$N" "$B" "$*" "$N"; }
info() { printf '%s  ->%s %s\n' "$C" "$N" "$*"; }
ok()   { printf '%s  ok%s %s\n' "$G" "$N" "$*"; }
warn() {
    printf '%s==> WARNING:%s %s\n' "$Y" "$N" "$*" >&2
    [[ -n ${BA_WARN_LOG:-} ]] && printf '%s\n' "$*" >>"$BA_WARN_LOG" 2>/dev/null
    return 0
}
die()  { printf '%s==> ERROR:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# ba_ask "question" -> 0 for y/yes. Reads the terminal, so it also works inside pipelines.
ba_ask() {
    local a src=/dev/stdin
    [[ -r /dev/tty ]] && ( : </dev/tty ) 2>/dev/null && src=/dev/tty
    read -r -p "$1 [y/N] " a <"$src" || return 1
    [[ $a =~ ^[Yy]([Ee][Ss])?$ ]]
}

# ---- look
ba_rule() { local w=${COLUMNS:-78}; ((w > 100)) && w=100; ((w < 40)) && w=40; printf '%s%*s%s\n' "$D" "$w" '' "$N" | tr ' ' '-'; }

# ba_step <n> <total> <title>: a phase header with a progress bar
#   ---------------------------------------------------------------
#    Revolt  [#######.............]  4/12  Configuring the system
#   ---------------------------------------------------------------
ba_step() {
    local n=$1 total=$2 title=$3 width=20 fill bar
    ((total > 0)) || total=1
    fill=$((n * width / total))
    printf -v bar '%*s' "$fill" ''; bar=${bar// /#}
    printf -v bar '%s%*s' "$bar" $((width - fill)) ''; bar=${bar// /.}
    echo
    ba_rule
    printf ' %sRevolt%s  [%s%s%s]  %s%d/%d%s  %s%s%s\n' "$A" "$N" "$C" "$bar" "$N" "$B" "$n" "$total" "$N" "$B" "$title" "$N"
    ba_rule
}

ba_banner() {
    printf '%s' "$A"
    cat <<'EOF'
 ____  _ _ _          _         _     ____                 _ _
| __ )| (_) |_ ____  / \   _ __| |_  |  _ \ _____   _____ | | |_
|  _ \| | | __|_  / / _ \ | '__| __| | |_) / _ \ \ / / _ \| | __|
| |_) | | | |_ / / / ___ \| |  | |_  |  _ <  __/\ V / (_) | | |_
|____/|_|_|\__/___/_/   \_\_|   \__| |_| \_\___| \_/ \___/|_|\__|
EOF
    printf '%s' "$N"
}

# ---- warnings summary: count/list what warn() collected in $BA_WARN_LOG
ba_warn_count() { [[ -n ${BA_WARN_LOG:-} && -s $BA_WARN_LOG ]] && wc -l <"$BA_WARN_LOG" || echo 0; }

# Secure Boot (revolt secureboot, installer): GRUB under Secure Boot is locked down and cannot load modules from
# /boot/grub, so every module it may need is built into grubx64.efi (and it is installed with --disable-shim-lock:
# the firmware checks grubx64.efi and the kernels against the keys of sbctl). Prints the modules that exist in $1.
ba_sb_grub_modules() {
    local dir=${1:-/usr/lib/grub/x86_64-efi} m out=()
    for m in all_video boot btrfs cat chain configfile cpuid cryptodisk echo efifwsetup efinet ext2 fat font \
             gcry_rijndael gcry_sha1 gcry_sha256 gcry_sha512 gettext gfxmenu gfxterm gfxterm_background gzio halt help \
             iso9660 jpeg keystatus linux loadenv loopback ls lsefi luks luks2 lvm memdisk minicmd normal ntfs \
             part_gpt part_msdos password_pbkdf2 pbkdf2 png probe reboot regexp search search_fs_file search_fs_uuid \
             search_label serial sleep smbios squash4 test tpm true video zstd; do
        [[ -f $dir/$m.mod ]] && out+=("$m")
    done
    printf '%s\n' "${out[*]}"
}
