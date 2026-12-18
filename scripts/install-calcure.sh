#!/usr/bin/env bash
set -euo pipefail

venv="${CALCURE_VENV:-$HOME/.local/share/calcure-venv}"
if [[ ! -x "$venv/bin/python" ]]; then
    /usr/bin/python3 -m venv "$venv"
fi
"$venv/bin/python" -m pip install 'calcure==3.4' 'holidays==0.107'
calendar="${XDG_CONFIG_HOME:-$HOME/.config}/calcure"
"$venv/bin/python" "$(dirname "$0")/calcure-china-workdays.py" "$calendar/china-workdays.ics"
if [[ ! -e "$calendar/config.ini" && ! -L "$calendar/config.ini" ]]; then
    cat > "$calendar/config.ini" <<CONFIG
[Parameters]
ask_confirmation_to_quit = No
show_holidays = Yes
holiday_country = China
ics_event_files = $calendar/china-workdays.ics
CONFIG
fi
