from datetime import date, datetime
from zoneinfo import ZoneInfo

CAIRO = ZoneInfo("Africa/Cairo")


def cairo_today() -> date:
    return datetime.now(CAIRO).date()