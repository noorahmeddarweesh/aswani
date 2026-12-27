"""Build an offline index of freely licensed photos near Aswan."""
import html
import json
import re
import time
from pathlib import Path
from urllib.parse import quote

import httpx

OUTPUT = Path(__file__).resolve().parents[1] / "app" / "place_photos.json"


def query(client, lang, **params):
    for delay in (0, 2, 6):
        time.sleep(delay)
        try:
            return request_pages(client, lang, **params)
        except (ValueError, httpx.HTTPError) as error:
            print(lang, params.get("ggscoord", "files"), str(error)[:90], flush=True)
    raise RuntimeError("Incomplete catalog. Retry when Wikimedia is available.")


def request_pages(client, lang, **params):
    time.sleep(0.6)
    response = client.get(f"https://{lang}.wikipedia.org/w/api.php" if lang != "commons"
                          else "https://commons.wikimedia.org/w/api.php",
                          params={"action": "query", "format": "json", "formatversion": 2, **params})
    response.raise_for_status()
    data = response.json()
    if "error" in data:
        raise ValueError(data["error"]["code"])
    return data["query"]["pages"]


def plain(value):
    return " ".join(html.unescape(re.sub("<[^>]*>", "", value)).split())


def build(client):
    names = {}
    for lang in ("en", "ar"):
        for lat, lon in [(24.088, 32.899), (23.97, 32.89), (22.337, 31.626)]:
            pages = query(client, lang, generator="geosearch", ggscoord=f"{lat}|{lon}",
                          ggsradius=10000, ggslimit=100, prop="pageimages|redirects",
                          pilimit="max", piprop="name", pilicense="free", rdlimit="max", rdnamespace=0)
            for page in pages:
                file = page.get("pageimage", "").replace("_", " ")
                if not file.lower().endswith((".jpeg", ".jpg", ".png", ".webp")):
                    continue
                labels = names.setdefault(file, set())
                labels.add(page["title"])
                labels.update(r["title"] for r in page.get("redirects", []))
    # Additional file titles from reviewed Commons search results. The names
    # are editorial metadata. Images, credit and licensing come from the API.
    reviewed = Path(__file__).with_name("reviewed_commons.json")
    for file, labels in json.loads(reviewed.read_text(encoding="utf8")).items():
        names.setdefault(file, set()).update(labels)
    return metadata(client, names)


def metadata(client, names):
    records = []
    for i in range(0, len(names), 10):
        files = list(names)[i:i+10]
        pages = query(client, "commons", titles="|".join("File:" + f for f in files),
                      prop="imageinfo", iiprop="url|extmetadata", iiurlwidth=800,
                      iiextmetadatafilter="Artist|LicenseShortName|LicenseUrl")
        for page in pages:
            title = page["title"]
            file = title.removeprefix("File:").replace("_", " ")
            if not page.get("imageinfo") or file not in names:
                continue
            info = page["imageinfo"][0]
            meta = info.get("extmetadata", {})
            license_name = meta.get("LicenseShortName", {}).get("value", "")
            author = plain(meta.get("Artist", {}).get("value", ""))
            url = info.get("thumburl", "")
            if not (url.startswith(("https://upload.wikimedia.org/", "https://thumb.wikimedia.org/")) and author and
                    re.fullmatch(r"CC BY(-SA)? [1-4]\.0|CC0|Public domain", license_name)):
                continue
            records.append(dict(names=sorted(names[file]), url=url, author=author,
                                license=license_name, source="https://commons.wikimedia.org/wiki/" +
                                quote(title.replace(" ", "_"), safe=":")))
    return records


if __name__ == "__main__":
    with httpx.Client(timeout=30, follow_redirects=True, headers={
        "User-Agent": "AswaniTravel/1.0 (https://github.com/noorahmeddarweesh/aswani)"
    }) as client:
        result = build(client)
    if not result:
        raise RuntimeError("No verified photos returned. Existing catalog left untouched.")
    OUTPUT.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf8")
    print(len(result), "photo records")
