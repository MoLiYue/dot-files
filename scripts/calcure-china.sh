#!/usr/bin/env bash
# Refresh China's adjusted workdays before launching Calcure.

set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
CALCURE_VENV="${CALCURE_VENV:-$HOME/.local/share/calcure-venv}"

"$CALCURE_VENV/bin/python" "$SCRIPT_DIR/calcure-china-workdays.py" \
    "$CONFIG_HOME/calcure/china-workdays.ics"
exec "$CALCURE_VENV/bin/calcure" --config "$CONFIG_HOME/calcure/config.ini" "$@"
