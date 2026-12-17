#!/usr/bin/env bash
# Best-effort live refresh for tmux servers and Neovim instances.

set -u

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
THEME_LINK="$CONFIG_HOME/theme-current"

# tmux -N never creates a server merely to apply a theme.
if command -v tmux >/dev/null 2>&1 && tmux -N has-session 2>/dev/null; then
    tmux -N source-file "$CONFIG_HOME/tmux/colors.conf" 2>/dev/null || true
    while IFS= read -r client; do
        [[ -n "$client" ]] || continue
        tmux -N refresh-client -S -t "$client" 2>/dev/null || true
    done < <(tmux -N list-clients -F '#{client_name}' 2>/dev/null)
fi

command -v nvim >/dev/null 2>&1 || exit 0

# Default Neovim sockets live directly in the runtime directory. Also cover
# the documented temporary-directory layout used without XDG_RUNTIME_DIR.
runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
tmpdir="${TMPDIR:-/tmp}"
[[ "$tmpdir" == */ ]] || tmpdir+="/"
tmp_nvim_dir="${tmpdir}nvim.${USER:-$(id -un)}"

shopt -s nullglob
for socket in "$runtime_dir"/nvim.* "$tmp_nvim_dir"/*/nvim.*; do
    [[ -S "$socket" ]] || continue
    timeout 3s nvim --server "$socket" --remote-expr \
        "exists(':MLYThemeReload') == 2 ? execute('MLYThemeReload') : ''" \
        >/dev/null 2>&1 || true
done
