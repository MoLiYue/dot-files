#!/bin/bash
set -euo pipefail

# Resolve the repo root (where this script lives)
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Helper: create symlink, skip if already correct
link() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        return
    fi
    ln -sfT -- "$src" "$dst" || return
    echo "  $dst → $src"
}

install_tmux_plugins() (
    local tpm_dir="$HOME/.tmux/plugins/tpm"
    local socket_dir socket

    if [[ ! -x "$tpm_dir/bin/install_plugins" ]]; then
        mkdir -p "$(dirname "$tpm_dir")" || return 1
        GIT_TERMINAL_PROMPT=0 git clone --depth 1 https://github.com/tmux-plugins/tpm "$tpm_dir" || return 1
    fi

    # TPM needs a running server. Use a private socket even when already inside tmux.
    unset TMUX
    socket_dir="$(mktemp -d /tmp/dotfiles-tmux.XXXXXXXX)" || return 1
    socket="$socket_dir/server"
    trap '
        tmux -S "$socket" kill-server 2>/dev/null || true
        rm -f -- "$socket"
        rmdir -- "$socket_dir"
    ' EXIT

    tmux -S "$socket" -f "$TMUX_CONFIG" new-session -d 'exec sleep infinity' || return 1
    TMUX="$socket,0,0" "$tpm_dir/bin/install_plugins"
)

install_rustdesk() (
    local version=1.5.4
    local architecture package checksum temp_dir
    local -a installer

    source /etc/os-release
    architecture="$(uname -m)"
    case "${ID:-}:$architecture" in
        arch:x86_64)
            if pacman -Q rustdesk >/dev/null 2>&1; then
                echo "RustDesk is already installed."
                return
            fi
            package="rustdesk-${version}-0-x86_64.pkg.tar.zst"
            checksum=2eeb5de59aa63cc00e82fd030cd35e2a304a4ee35c612f36781722726caf3723
            installer=(pacman -U)
            ;;
        ubuntu:x86_64|ubuntu:aarch64)
            if [[ "$(dpkg-query -W -f='${db:Status-Status}' rustdesk 2>/dev/null)" == installed ]]; then
                echo "RustDesk is already installed."
                return
            fi
            case "$architecture" in
                x86_64)
                    package="rustdesk-${version}-x86_64.deb"
                    checksum=a211bbc1bc90c613fc337d3d93030f0e922a37bb6c53126f3a36a3c678f0a696
                    ;;
                aarch64)
                    package="rustdesk-${version}-aarch64.deb"
                    checksum=501fe586cddfc6333c371ab16a91502f3607d11f5fe776110b82fe70b188d3ef
                    ;;
            esac
            installer=(apt-get install)
            ;;
        *)
            echo "RustDesk installer supports Arch Linux (x86_64) and Ubuntu (x86_64, ARM64)." >&2
            return 1
            ;;
    esac

    temp_dir="$(mktemp -d)"
    trap 'rm -f -- "$temp_dir/$package"; rmdir -- "$temp_dir"' EXIT
    curl --fail --location --silent --show-error --retry 2 --connect-timeout 15 --max-time 300 \
        --output "$temp_dir/$package" \
        "https://github.com/rustdesk/rustdesk/releases/download/$version/$package"
    printf '%s  %s\n' "$checksum" "$temp_dir/$package" | sha256sum --check
    if (( EUID != 0 )); then
        installer=(sudo "${installer[@]}")
    fi
    "${installer[@]}" "$temp_dir/$package"
)

usage() {
    echo '用法：./install.sh [--arch | --ubuntu | --rustdesk | --help]'
    echo '无参数时仅执行通用配置部署。--arch 和 --ubuntu 还会安装对应系统的依赖。'
}

if (( $# > 1 )); then
    usage >&2
    exit 2
fi
case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    --rustdesk) install_rustdesk; exit ;;
    --arch|--ubuntu)
        source /etc/os-release
        if [[ "${ID:-}" != "${1#--}" || $EUID == 0 ]]; then
            echo "请在 ${1#--} 上以普通用户运行 $1 安装。" >&2
            exit 1
        fi
        bash "$DOTFILES/scripts/install-${ID}.sh"
        if [[ -x /usr/bin/python3 ]] && /usr/bin/python3 -c 'import ensurepip, venv' 2>/dev/null; then
            bash "$DOTFILES/scripts/install-calcure.sh"
        else
            echo '缺少 Python 虚拟环境支持，补齐依赖后请重新运行安装命令。' >&2
        fi
        ;;
    '') ;;
    *) usage >&2; exit 2 ;;
esac

echo "Installing dotfiles from $DOTFILES"

# User data directories. Top-level wallpaper directories matching a preset
# name keep that preset's colors; other wallpaper locations use Matugen.
mkdir -p "$HOME/Pictures/wallpapers"
for theme_path in "$DOTFILES/themes"/*; do
    [[ -f "$theme_path/colors.sh" ]] || continue
    mkdir -p "$HOME/Pictures/wallpapers/${theme_path##*/}"
done

# Hyprland WM
link "$DOTFILES/hypr"       "$HOME/.config/hypr"
link "$DOTFILES/waybar"     "$HOME/.config/waybar"
link "$DOTFILES/rofi"       "$HOME/.config/rofi"
link "$DOTFILES/swaync"     "$HOME/.config/swaync"
link "$DOTFILES/matugen"    "$HOME/.config/matugen"
link "$DOTFILES/mpd"        "$HOME/.config/mpd"
link "$DOTFILES/rmpc"       "$HOME/.config/rmpc"
link "$DOTFILES/themes"     "$HOME/.config/themes"
link "$DOTFILES/scripts"    "$HOME/.config/scripts"
link "$DOTFILES/kitty"      "$HOME/.config/kitty"
link "$DOTFILES/udiskie"    "$HOME/.config/udiskie"

# systemd user units
link "$DOTFILES/systemd/user/wallpaper-rotation.service" \
    "$HOME/.config/systemd/user/wallpaper-rotation.service"
link "$DOTFILES/systemd/user/wallpaper-rotation.timer" \
    "$HOME/.config/systemd/user/wallpaper-rotation.timer"

# General tools
link "$DOTFILES/fastfetch"  "$HOME/.config/fastfetch"
link "$DOTFILES/yazi"       "$HOME/.config/yazi"
link "$DOTFILES/nvim"       "$HOME/.config/nvim"
link "$DOTFILES/starship/starship.toml" "$HOME/.config/starship.toml"
TMUX_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf"
link "$DOTFILES/tmux/tmux.conf"         "$TMUX_CONFIG"
link "$DOTFILES/zshrc/.zshrc"           "$HOME/.zshrc"
link "$DOTFILES/vim/.vimrc"             "$HOME/.vimrc"

# Default theme. The link is replaced atomically by apply-theme.sh or
# wallpaper.sh when another fixed or wallpaper-derived theme is selected.
THEME_LINK="$HOME/.config/theme-current"
DEFAULT_THEME="$HOME/.config/themes/catppuccin-mocha/apps"
if [[ ! -r "$THEME_LINK/waybar.css" ]]; then
    theme_tmp="${THEME_LINK}.tmp.$$"
    rm -f -- "$theme_tmp"
    ln -s -- "$DEFAULT_THEME" "$theme_tmp"
    mv -fT -- "$theme_tmp" "$THEME_LINK"
fi
if [[ ! -s "$HOME/.config/current-theme" ]]; then
    printf '%s\n' catppuccin-mocha > "$HOME/.config/current-theme"
fi
"$HOME/.config/scripts/theme-adapters.sh"
if command -v fcitx5-remote >/dev/null 2>&1; then
    timeout 2s fcitx5-remote -r >/dev/null 2>&1 || true
fi

if ! bash "$DOTFILES/scripts/install-wallpapers.sh"; then
    echo "Wallpaper download failed. Re-run scripts/install-wallpapers.sh to retry." >&2
fi

if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    systemctl --user daemon-reload
    systemctl --user enable --now wallpaper-rotation.timer
else
    echo "systemd user session unavailable; wallpaper rotation was not enabled." >&2
fi

if ! command -v tmux >/dev/null; then
    echo "tmux is not installed. Run ./install.sh again after installing tmux." >&2
elif ! install_tmux_plugins; then
    echo "tmux plugin setup failed. Run ./install.sh again or use Ctrl+A, then Shift+I in tmux if TPM is installed." >&2
fi

echo "Done."
