#!/usr/bin/env python3
"""Generate an ICS calendar of China's adjusted working days for Calcure."""

import sys
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import holidays
from holidays.countries.china import ChinaStaticHolidays


# Official supplement for schedules not yet included in python-holidays.
# Source: https://www.gov.cn/zhengce/content/202611/content_7085101.htm
OFFICIAL_2027_WORKDAYS = {
    date(2027, 1, 31),
    date(2027, 2, 14),
    date(2027, 5, 8),
    date(2027, 9, 26),
    date(2027, 10, 9),
}

OFFICIAL_2027_DAYS_OFF = {
    date(2027, 1, 2): "元旦假期",
    date(2027, 1, 3): "元旦假期",
    date(2027, 2, 11): "春节假期",
    date(2027, 2, 12): "春节假期",
    date(2027, 2, 13): "春节假期",
    date(2027, 4, 3): "清明节假期",
    date(2027, 4, 4): "清明节假期",
    date(2027, 5, 5): "劳动节假期",
    date(2027, 10, 6): "国庆节假期",
    date(2027, 10, 7): "国庆节假期",
}


def adjusted_workdays():
    """Return adjusted work dates and their corresponding days off."""
    workdays = {}
    for off_year, entries in ChinaStaticHolidays.special_public_holidays.items():
        for entry in entries:
            if len(entry) < 4 or not all(isinstance(value, int) for value in entry[:4]):
                continue

            off_month, off_day, work_month, work_day = entry[:4]
            work_year = entry[4] if len(entry) > 4 and isinstance(entry[4], int) else off_year
            work_date = date(work_year, work_month, work_day)
            off_date = date(off_year, off_month, off_day)
            workdays.setdefault(work_date, set()).add(off_date)

    for work_date in OFFICIAL_2027_WORKDAYS:
        workdays.setdefault(work_date, set())

    return workdays


def add_all_day_event(lines, uid, summary, event_date, timestamp):
    end_date = event_date + timedelta(days=1)
    lines.extend([
        "BEGIN:VEVENT",
        f"UID:{uid}-{event_date.isoformat()}@dot-files.local",
        f"DTSTAMP:{timestamp}",
        f"DTSTART;VALUE=DATE:{event_date.strftime('%Y%m%d')}",
        f"DTEND;VALUE=DATE:{end_date.strftime('%Y%m%d')}",
        f"SUMMARY:{summary}",
        "TRANSP:TRANSPARENT",
        "END:VEVENT",
    ])


def generate_ics(output_path):
    lines = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//dot-files//China Holidays And Adjusted Workdays//ZH",
        "CALSCALE:GREGORIAN",
        "METHOD:PUBLISH",
        "X-WR-CALNAME:中国节假日与调休",
    ]
    timestamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")

    for work_date in sorted(adjusted_workdays()):
        add_all_day_event(lines, "china-workday", "调休上班", work_date, timestamp)

    # Only add dates still missing upstream, so a future holidays update is safe.
    upstream_days_off = set(holidays.China(years=2027))
    for off_date, summary in sorted(OFFICIAL_2027_DAYS_OFF.items()):
        if off_date not in upstream_days_off:
            add_all_day_event(lines, "china-day-off", summary, off_date, timestamp)

    lines.append("END:VCALENDAR")
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text("\r\n".join(lines) + "\r\n", encoding="utf-8")


if __name__ == "__main__":
    default_path = Path.home() / ".config" / "calcure" / "china-workdays.ics"
    output = Path(sys.argv[1]).expanduser() if len(sys.argv) > 1 else default_path
    generate_ics(output)
