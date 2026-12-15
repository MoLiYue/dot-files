#!/usr/bin/env bash

show_brightness() {
    local current=$1 max=$2
    [[ $current =~ ^[0-9]+$ && $max =~ ^[1-9][0-9]*$ ]] || return 1

    local percent=$(( (100 * current + max / 2) / max ))
    printf '{"text":"%s%%","percentage":%s,"tooltip":"Display brightness: %s%%"}\n' \
        "$percent" "$percent" "$percent"
}

for device in /sys/class/backlight/*; do
    if read -r current 2>/dev/null < "$device/brightness" &&
        read -r max 2>/dev/null < "$device/max_brightness" &&
        show_brightness "$current" "$max"; then
        exit 0
    fi
done

if command -v ddcutil >/dev/null; then
    while read -r response feature type current max; do
        if [[ $response == VCP && $feature == 10 && $type == C ]] &&
            show_brightness "$current" "$max"; then
            break
        fi
    done < <(timeout 8s ddcutil --terse getvcp 10 2>/dev/null)
fi
