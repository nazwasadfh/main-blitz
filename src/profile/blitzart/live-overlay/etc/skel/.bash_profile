# Revolt live session: start the installer on tty1.
[[ -f ~/.bashrc ]] && . ~/.bashrc
if [[ $(tty) == /dev/tty1 && -z ${REVOLT_NO_INSTALLER:-} ]]; then
    sudo revolt-install
    # installer finished/aborted: continue in zsh with the Revolt dots
    command -v zsh >/dev/null && exec zsh -l
fi
