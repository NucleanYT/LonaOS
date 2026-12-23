[ -f ~/.bashrc ] && . ~/.bashrc
# the first screen goes straight into LoDE; Ctrl+Alt+F2 has a terminal
if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = /dev/tty1 ]; then
    mkdir -p ~/.local/state/lode
    exec lode-session > ~/.local/state/lode/session.log 2>&1
fi
