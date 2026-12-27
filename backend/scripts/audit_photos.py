"""Audit exact aliases against the extracted place names without sending them anywhere."""
import csv
import sys
import unicodedata
from app.services.place_photos import catalog


def key(name):
    return "".join(
        c for c in name.lower() if not c.isspace()
        and not unicodedata.category(c).startswith("P") and not "\u064b" <= c <= "\u065f"
    )


def audit(rows):
    aliases = {}
    for item in catalog():
        for name in item["names"]:
            k = key(name)
            if k:
                aliases[k] = item["url"] if aliases.get(k, item["url"]) == item["url"] else None
    hits = [row for row in rows if aliases.get(key(row["place_name"]))]
    print(f"{len(catalog())} records, {len(aliases)} aliases, {len(hits)}/{len(rows)} matches")
    for row in hits:
        print(row["record_id"], row["place_name"])


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf8", newline="") as file:
        audit(list(csv.DictReader(file)))
