# shellcheck shell=bash
# BlitzArt - shared shell helpers. ONE source for every BlitzArt script:
#   build-iso               inlined by tools/bundle.sh
#   blitz, hyprpm-setup     inlined by build-iso when the ISO is staged
#   blitzinstall            sourced from /usr/lib/blitzart/common.sh on the live system
# Safe under `set -euo pipefail`. Nothing here exits unless asked to (die).

[[ -n ${BA_COMMON_LOADED:-} ]] && return 0
BA_COMMON_LOADED=1

# ---- colours: only on a terminal (or BA_FORCE_COLOR=1), never with NO_COLOR
if [[ -z ${NO_COLOR:-} ]] && { [[ -t 1 ]] || [[ -n ${BA_FORCE_COLOR:-} ]]; }; then
    B=$'\e[1m'; D=$'\e[2m'; R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; C=$'\e[36m'; N=$'\e[0m'
    A=$'\e[1;35m'   # BlitzArt accent (bold magenta)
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
#    BlitzArt  [#######.............]  4/12  Configuring the system
#   ---------------------------------------------------------------
ba_step() {
    local n=$1 total=$2 title=$3 width=20 fill bar
    ((total > 0)) || total=1
    fill=$((n * width / total))
    printf -v bar '%*s' "$fill" ''; bar=${bar// /#}
    printf -v bar '%s%*s' "$bar" $((width - fill)) ''; bar=${bar// /.}
    echo
    ba_rule
    printf ' %sBlitzArt%s  [%s%s%s]  %s%d/%d%s  %s%s%s\n' "$A" "$N" "$C" "$bar" "$N" "$B" "$n" "$total" "$N" "$B" "$title" "$N"
    ba_rule
}

ba_banner() {
    printf '%s' "$A"
    cat <<'EOF'
    ____  ___ __        ___         __
   / __ )/ (_) /_____  /   |  _____/ /_
  / __  / / / __/_  / / /| | / ___/ __/
 / /_/ / / / /_  / /_/ ___ |/ /  / /_
/_____/_/_/\__/ /___/_/  |_/_/   \__/
EOF
    printf '%s' "$N"
}

# ---- warnings summary: count/list what warn() collected in $BA_WARN_LOG
ba_warn_count() { [[ -n ${BA_WARN_LOG:-} && -s $BA_WARN_LOG ]] && wc -l <"$BA_WARN_LOG" || echo 0; }
