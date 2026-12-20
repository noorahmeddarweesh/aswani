from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

CAIRO = ZoneInfo("Africa/Cairo")


def cairo_today() -> date:
    return datetime.now(CAIRO).date()


def _midnight_utc(d: date) -> datetime:
    return datetime.combine(d, time.min, tzinfo=CAIRO).astimezone(timezone.utc)


def day_end(now: datetime) -> datetime:
    return _midnight_utc(now.astimezone(CAIRO).date() + timedelta(days=1))


def week_start(now: datetime) -> datetime:
    local = now.astimezone(CAIRO).date()
    return _midnight_utc(local - timedelta(days=local.weekday()))


def week_end(now: datetime) -> datetime:
    local = now.astimezone(CAIRO).date()
    return _midnight_utc(local - timedelta(days=local.weekday()) + timedelta(days=7))


def month_start(now: datetime) -> datetime:
    return _midnight_utc(now.astimezone(CAIRO).date().replace(day=1))
