"""Fill missing Steam grid slots for one Faugus shortcut."""
import io
import json
import os
from pathlib import Path
import re
import sys
import tempfile
from urllib.parse import urlencode
from urllib.request import urlopen

from PIL import Image

LIMIT = 16 * 1024 * 1024
SLOTS = {
    "p": ("library_capsule_2x", "library_capsule"),
    "": ("library_header", "header_2x", "header"),
    "_hero": ("library_hero", "library_hero_2x"),
    "_logo": ("library_logo", "logo"),
}


def fetch(url):
    with urlopen(url, timeout=8) as response:
        data = response.read(LIMIT + 1)
    if len(data) > LIMIT:
        raise ValueError("Artwork response too large")
    return data


def search(title):
    query = urlencode(dict(term=title, l="english", cc="US"))
    results = json.loads(fetch("https://store.steampowered.com/api/storesearch/?" + query))
    return {int(i["id"]): i["name"] for i in results["items"] if i.get("type") == "app"}


def details(ids):
    request = dict(ids=[dict(appid=i) for i in ids],
                   context=dict(language="english", country_code="US"),
                   data_request=dict(include_assets=True, include_release=True))
    url = "https://api.steampowered.com/IStoreBrowseService/GetItems/v1/?"
    result = json.loads(fetch(url + urlencode(dict(input_json=json.dumps(request)))))
    return [i for i in result["response"].get("store_items", [])
            if i.get("id") in ids and i.get("name") and i.get("type", 0) == 0]


def lookup(title, appid):
    if not appid:
        matches = [i for i, name in search(title).items()
                   if name.strip().casefold() == title.strip().casefold()]
        if len(matches) != 1:
            return None
        appid = matches[0]
    for item in details([int(appid)]):
        return item["id"], item.get("assets", {})


def asset(appid, path):
    if not path or not re.fullmatch(r"(?:[a-f0-9]{40}/)?[\w.-]+\.(jpg|png|webp)", path):
        raise ValueError("Invalid Steam artwork path")
    return fetch(f"https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/{appid}/{path}")


def missing(grid, stem):
    return not any(grid.glob(stem + ".*"))


def install(grid, stem, data):
    with Image.open(io.BytesIO(data), formats=["JPEG", "PNG", "WEBP"]) as image:
        if image.width * image.height > 32_000_000:
            raise ValueError("Artwork dimensions too large")
        image.load()
        ext = {"JPEG": "jpg", "PNG": "png", "WEBP": "webp"}[image.format]
    # Publish a complete file without replacing art added during the download.
    with tempfile.NamedTemporaryFile(dir=grid) as tmp:
        tmp.write(data)
        tmp.flush()
        if missing(grid, stem):
            os.link(tmp.name, grid / f"{stem}.{ext}")


def main(grid, shortcut, title, cover, banner, appid=""):
    grid = Path(grid)
    shortcut = str(int(shortcut))
    for suffix, source in (("p", Path(cover)), ("_hero", Path(banner))):
        if missing(grid, shortcut + suffix) and source.is_file():
            try:
                install(grid, shortcut + suffix, source.read_bytes())
            except (OSError, ValueError, Image.DecompressionBombError) as error:
                print(f"Faugus artwork: {error}", file=sys.stderr)

    slots = [slot for slot in SLOTS if missing(grid, shortcut + slot)]
    if not slots or not title.strip():
        return
    match = lookup(title, appid)
    if not match:
        return
    appid, assets = match
    for slot in slots:
        paths = [assets.get(key) for key in SLOTS[slot]]
        if slot == "_logo":
            paths.append("logo.png")
        for path in paths:
            if not path:
                continue
            try:
                install(grid, shortcut + slot, asset(appid, path))
                break
            except (OSError, ValueError, Image.DecompressionBombError) as error:
                print(f"Steam artwork: {error}", file=sys.stderr)


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except (OSError, ValueError, TypeError, KeyError, IndexError) as error:
        print(f"Steam artwork lookup: {error}", file=sys.stderr)
