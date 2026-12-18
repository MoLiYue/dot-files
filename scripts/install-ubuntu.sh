#!/usr/bin/env bash
set -euo pipefail

source /etc/os-release
if [[ "${ID:-}" != ubuntu || $EUID == 0 ]]; then
    echo '请在 Ubuntu 上以普通用户运行。' >&2
    exit 1
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
packages=(
    git curl ca-certificates fontconfig gtk-update-icon-cache unzip xz-utils
    python3 python3-venv python3-dbus wl-clipboard jq playerctl poppler-utils tmux zsh
)
missing=()
for package in "${packages[@]}"; do
    if [[ "$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null)" != installed ]]; then
        missing+=("$package")
    fi
done
if (( ${#missing[@]} )); then
    if [[ -t 0 ]]; then
        sudo apt-get install "${missing[@]}"
    else
        printf '请在交互式 SSH 终端运行 sudo apt-get install %s\n' "${missing[*]}" >&2
        for tool in curl dpkg-deb tar unzip xz sha256sum fc-cache fc-match gtk-update-icon-cache; do
            if ! command -v "$tool" >/dev/null; then
                echo '字体工具缺失，补齐依赖后请重新运行安装命令。' >&2
                exit 0
            fi
        done
    fi
fi

bash "$root/ubuntu/install-fonts-icons.sh"
bash "$root/ubuntu/verify-fonts-icons.sh"
