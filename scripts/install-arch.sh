#!/usr/bin/env bash
set -euo pipefail

if [[ ! -f /etc/arch-release || $EUID == 0 ]]; then
    echo '请在 Arch Linux 上以普通用户运行。' >&2
    exit 1
fi

packages=(
    git curl python python-dbus wl-clipboard jq playerctl
    kitty tmux neovim lazygit tree-sitter-cli zsh starship yazi zoxide fzf poppler
    matugen awww waybar rofi swaync fcitx5 fcitx5-chinese-addons fcitx5-qt
    ttf-jetbrains-mono
    ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols otf-font-awesome noto-fonts papirus-icon-theme
)
for font in ttf-maplemono-nf-cn ttf-lxgw-wenkai-mono; do
    if pacman -Si "$font" >/dev/null 2>&1; then
        packages+=("$font")
    else
        printf '当前软件源缺少 %s，可通过 archlinuxcn 安装。\n' "$font" >&2
    fi
done

mapfile -t missing < <(pacman -T "${packages[@]}")
if (( ${#missing[@]} )); then
    if [[ -t 0 ]]; then
        sudo pacman -S --needed "${missing[@]}"
    else
        printf '请在交互式 SSH 终端运行 sudo pacman -S --needed %s\n' "${missing[*]}" >&2
    fi
fi
