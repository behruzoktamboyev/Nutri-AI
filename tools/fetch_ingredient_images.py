#!/usr/bin/env python3
"""One-off ingredient image audit/fetch/verify tool for Nutri AI.

Lives outside lib/ and is never bundled in the APK.

Sources:
  - TheMealDB ingredient CDN for canonical ingredient photos (primary).
  - Wikimedia Commons explicit file titles for foods not in TheMealDB.
  - Visually reviewed legacy bundled JPGs, converted to WebP.

Usage:
  python3 tools/fetch_ingredient_images.py audit
  python3 tools/fetch_ingredient_images.py fetch
  python3 tools/fetch_ingredient_images.py fetch --only sarimsoq,anor
  python3 tools/fetch_ingredient_images.py verify
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import re
import sys
import time
from pathlib import Path
from urllib.parse import quote

import requests
from PIL import Image, ImageOps, UnidentifiedImageError

ROOT = Path(__file__).resolve().parent.parent
MOBILE = ROOT / "mobile"
CATALOG = MOBILE / "lib/features/ingredients/domain/ingredient_catalog.dart"
MANIFEST = MOBILE / "lib/features/ingredients/domain/ingredient_image_assets.dart"
ASSETS = MOBILE / "assets/images/ingredients"
PROVENANCE = ROOT / "tools/ingredient_image_sources.json"
MANUAL = ROOT / "tools/ingredient_image_manual_review.json"

COMMONS_API = "https://commons.wikimedia.org/w/api.php"
THEMEALDB_IMAGE = "https://www.themealdb.com/images/ingredients/{name}.png"
USER_AGENT = "NutriAI-IngredientImageTool/1.0 (local development tool)"
TARGET_SIZE = 300
WEBP_QUALITY = 80
MIN_SOURCE_SIDE = 250
MIN_SOURCE_BYTES = 4_000

# Canonical TheMealDB ingredient names.
THEMEALDB: dict[str, str] = {
    "mol-goshti-yogsiz": "Beef",
    "qoy-goshti": "Lamb",
    "baliq-sudak-laqqa": "White Fish Fillets",
    "tovuq-soni-terisiz": "Chicken Thighs",
    "noxat": "Chickpeas",
    "kartoshka": "Potatoes",
    "bodring": "Cucumber",
    "baqlajon": "Aubergine",
    "qovoq": "Pumpkin",
    "shivit-ukrop-kokati": "Dill",
    "ismaloq-va-kokatlar": "Spinach",
    "osimlik-yogi-kungaboqar-paxta": "Sunflower Oil",
    "orik-quritilgan-yangi": "Dried Apricots",
    "tok-bargi": "Grape leaves",
    "shirinliklar-va-shakar": "Granulated Sugar",
    "konservalangan-mahsulotlar": "Canned Tomatoes",
    "shor-tuzlamalar": "Dill Pickles",
    "sarimsoq": "Garlic",
    "yashil-piyoz": "Spring Onions",
    "rayhon": "Basil",
    "yalpiz": "Mint",
    "qovoqcha": "Zucchini",
    "lavlagi": "Beetroot",
    "rediska": "Radish",
    "brokkoli": "Broccoli",
    "yashil-noxat": "Peas",
    "makaron": "Penne Pasta",
    "non": "Naan Bread",
    "banan": "Banana",
    "anor": "Pomegranate",
    "kurka-kokragi": "Turkey",
    "pishloq": "Cheese",
    "bodom": "Almonds",
    "zaytun-yogi": "Olive Oil",
    "tomat-pastasi": "Tomato Puree",
}

# Existing locally bundled photos that passed visual review and only need
# explicit mapping + optimized WebP conversion.
LEGACY_KEEP = {
    "tuxum",
    "bugdoy-uni",
    "suli-yormasi",
    "grechka-qora-bugdoy",
    "mosh",
    "sariq-sabzi",
    "piyoz",
    "pomidor",
    "bulgor-qalampiri",
    "karam",
    "qatiq-2-5",
    "suzma-yogsizroq",
    "tvorog-5",
    "sut-2-5",
    "asal",
    "limon",
    "yongoq",
    "yeryongoq",
    "olma-pishirilgan-yangi",
    "kuchli-qora-choy",
    "qahva",
    "gazlangan-shirin-ichimliklar",
    "achchiq-ziravorlar",
    "dudlangan-gosht",
    "ishqoriy-mineral-suv",
    "sariyog",
    "alkogolli-ichimliklar",
    "tovuq-kokragi",
}

# Explicit Commons files for foods not represented cleanly in TheMealDB.
COMMONS_FILES: dict[str, str] = {
    "alanga-guruch": "File:Uncooked ST25 rice on bamboo surface.jpg",
    "lazer-guruch": "File:Long grain white rice.jpg",
    "qizil-sabzi": "File:Purple Haze.jpg",
    "yassimcha": "File:3 types of lentil.jpg",
    "bulgur": "File:Bulgur.jpg",
    "zigir-yogi": "File:2023 Olej lniany LenVitol.jpg",
    "energetik-ichimliklar": "File:Energy Drink Battery Cans.jpg",
    "gulkaram": "File:Chou-fleur 02.jpg",
    "qizil-loviya": "File:Chitra Rajma.jpg",
    "uzum": "File:Pinot Grigio-20201027-RM-114053.jpg",
    "tarvuz": "File:Watermelon yellow 2024 G1.jpg",
    "qovun": "File:Meloen vrucht met bloem.jpg",
    "kefir": "File:Kefir in a glass.JPG",
}

# Composite cards that combine two TheMealDB photos side by side.
COMPOSITES: dict[str, tuple[str, str]] = {
    "jigar-va-buyrak": ("Chicken Liver", "Beef Kidney"),
    "petrushka-kinza": ("Parsley", "Coriander Leaves"),
}


def load_catalog_slugs() -> list[str]:
    body = CATALOG.read_text(encoding="utf-8").split("return [", 1)[1]
    slugs = re.findall(r"\be\(\s*(?:\d+|null)\s*,\s*'([a-z0-9-]+)'", body)
    slugs += re.findall(r'\be\(\s*(?:\d+|null)\s*,\s*"([a-z0-9-]+)"', body)
    return sorted(set(slugs))


def load_manifest_ids() -> dict[str, str]:
    if not MANIFEST.exists():
        return {}
    text = MANIFEST.read_text(encoding="utf-8")
    return dict(re.findall(r"'([a-z0-9-]+)'\s*:\s*'([^']+)'", text))


def asset_path(slug: str) -> Path:
    return ASSETS / f"{slug}.webp"


def valid_webp_file(path: Path) -> tuple[bool, str]:
    if not path.exists():
        return False, "missing file"
    if path.stat().st_size < 2048:
        return False, f"too small ({path.stat().st_size} bytes)"
    try:
        raw = path.read_bytes()
        if not (raw[:4] == b"RIFF" and raw[8:12] == b"WEBP"):
            return False, "invalid WebP header"
        with Image.open(io.BytesIO(raw)) as image:
            image.load()
            if image.format != "WEBP":
                return False, f"unexpected format {image.format}"
            if image.size != (TARGET_SIZE, TARGET_SIZE):
                return False, f"unexpected dimensions {image.size}"
    except Exception as exc:  # noqa: BLE001
        return False, f"decode failed: {exc}"
    return True, "ok"


def audit() -> int:
    slugs = load_catalog_slugs()
    manifest = load_manifest_ids()
    missing = [s for s in slugs if not asset_path(s).exists()]
    invalid = []
    for slug in slugs:
        if asset_path(slug).exists():
            ok, reason = valid_webp_file(asset_path(slug))
            if not ok:
                invalid.append((slug, reason))
    print(
        f"catalog={len(slugs)} webp={len(list(ASSETS.glob('*.webp')))} "
        f"legacy_jpg={len(list(ASSETS.glob('*.jpg')))} manifest={len(manifest)}"
    )
    print(f"missing_webp={len(missing)} invalid_webp={len(invalid)}")
    if missing:
        print("missing:", ", ".join(missing))
    for slug, reason in invalid:
        print(f"invalid: {slug}: {reason}")
    return 0 if not missing and not invalid else 1


def save_webp(image: Image.Image, destination: Path) -> None:
    processed = ImageOps.fit(
        image.convert("RGB"),
        (TARGET_SIZE, TARGET_SIZE),
        method=Image.Resampling.LANCZOS,
        centering=(0.5, 0.5),
    )
    destination.parent.mkdir(parents=True, exist_ok=True)
    processed.save(
        destination,
        format="WEBP",
        quality=WEBP_QUALITY,
        method=6,
    )


def decode_bytes(raw: bytes) -> Image.Image:
    try:
        with Image.open(io.BytesIO(raw)) as image:
            image.load()
            if image.format not in {"JPEG", "PNG", "WEBP"}:
                raise RuntimeError(f"unsupported format {image.format}")
            if min(image.size) < MIN_SOURCE_SIDE:
                raise RuntimeError(f"source dimensions too small {image.size}")
            return image.copy()
    except (UnidentifiedImageError, OSError) as exc:
        raise RuntimeError(f"corrupt image: {exc}") from exc


def download_checked(url: str) -> tuple[bytes, str]:
    response = None
    for attempt in range(4):
        try:
            response = requests.get(
                url,
                headers={"User-Agent": USER_AGENT},
                timeout=45,
            )
            if response.status_code == 200:
                break
            if response.status_code not in {429, 500, 502, 503, 504}:
                break
        except requests.RequestException:
            if attempt == 3:
                raise
        time.sleep(1.5 + attempt)
    if response is None or response.status_code != 200:
        status = response.status_code if response is not None else "no response"
        raise RuntimeError(f"HTTP {status} for {url}")
    content_type = response.headers.get("content-type", "")
    if not content_type.lower().startswith("image/"):
        raise RuntimeError(f"unexpected content-type {content_type!r}")
    if len(response.content) < MIN_SOURCE_BYTES:
        raise RuntimeError(f"source too small ({len(response.content)} bytes)")
    return response.content, content_type


def themealdb_image(name: str) -> tuple[Image.Image, str]:
    url = THEMEALDB_IMAGE.format(name=quote(name))
    raw, _ = download_checked(url)
    image = decode_bytes(raw)
    # PNG ingredients use transparency; flatten onto a clean white card.
    if image.mode in {"RGBA", "LA"} or "transparency" in image.info:
        rgba = image.convert("RGBA")
        canvas = Image.new("RGBA", rgba.size, "white")
        canvas.alpha_composite(rgba)
        image = canvas.convert("RGB")
    return image, url


def fetch_themealdb(slug: str, name: str, provenance: dict) -> None:
    image, url = themealdb_image(name)
    destination = asset_path(slug)
    save_webp(image, destination)
    digest = hashlib.sha256(destination.read_bytes()).hexdigest()
    provenance[slug] = {
        "source": "TheMealDB ingredient image",
        "query": name,
        "title": name,
        "page_url": "https://www.themealdb.com/",
        "original_url": url,
        "license": "TheMealDB free ingredient image endpoint",
        "artist": None,
        "output_bytes": destination.stat().st_size,
        "sha256": digest,
    }


def fetch_composite(slug: str, names: tuple[str, str], provenance: dict) -> None:
    left, left_url = themealdb_image(names[0])
    right, right_url = themealdb_image(names[1])
    canvas = Image.new("RGB", (700, 700), "white")
    for index, image in enumerate((left, right)):
        fitted = ImageOps.contain(image.convert("RGB"), (330, 620))
        x = index * 350 + (350 - fitted.width) // 2
        y = (700 - fitted.height) // 2
        canvas.paste(fitted, (x, y))
    destination = asset_path(slug)
    save_webp(canvas, destination)
    digest = hashlib.sha256(destination.read_bytes()).hexdigest()
    provenance[slug] = {
        "source": "TheMealDB ingredient images (composite)",
        "query": f"{names[0]} + {names[1]}",
        "title": f"{names[0]} + {names[1]}",
        "page_url": "https://www.themealdb.com/",
        "original_url": f"{left_url} | {right_url}",
        "license": "TheMealDB free ingredient image endpoint",
        "artist": None,
        "output_bytes": destination.stat().st_size,
        "sha256": digest,
    }


def fetch_commons(slug: str, title: str, provenance: dict) -> None:
    params = {
        "action": "query",
        "titles": title,
        "prop": "imageinfo",
        "iiprop": "url|mime|size|extmetadata",
        "iiurlwidth": "900",
        "format": "json",
    }
    response = None
    for attempt in range(4):
        response = requests.get(
            COMMONS_API,
            params=params,
            headers={"User-Agent": USER_AGENT},
            timeout=30,
        )
        if response.status_code == 200:
            break
        time.sleep(2 + attempt)
    if response is None or response.status_code != 200:
        raise RuntimeError(f"Commons API HTTP {response.status_code if response else 0}")
    pages = response.json().get("query", {}).get("pages", {})
    page = next(iter(pages.values()), None)
    if not page or "imageinfo" not in page:
        raise RuntimeError(f"Commons title not found: {title}")
    info = page["imageinfo"][0]
    thumb_url = info.get("thumburl") or info.get("url")
    if not thumb_url:
        raise RuntimeError("Commons file has no URL")
    raw, _ = download_checked(thumb_url)
    image = decode_bytes(raw)
    destination = asset_path(slug)
    save_webp(image, destination)
    meta = info.get("extmetadata") or {}
    license_name = re.sub(
        r"<[^>]+>", "", (meta.get("LicenseShortName") or {}).get("value", "")
    ).strip()
    artist = re.sub(
        r"<[^>]+>", "", (meta.get("Artist") or {}).get("value", "")
    ).strip()
    digest = hashlib.sha256(destination.read_bytes()).hexdigest()
    provenance[slug] = {
        "source": "Wikimedia Commons",
        "query": None,
        "title": page.get("title", title),
        "page_url": info.get("descriptionurl"),
        "original_url": info.get("url"),
        "license": license_name,
        "artist": artist or None,
        "output_bytes": destination.stat().st_size,
        "sha256": digest,
    }


def fetch_legacy(slug: str, provenance: dict) -> None:
    legacy = ASSETS / f"{slug}.jpg"
    if not legacy.exists():
        # Legacy JPGs are deleted after the reviewed WebP conversion; reruns
        # preserve the already verified WebP and its provenance.
        if asset_path(slug).exists() and slug in provenance:
            return
        raise RuntimeError(f"legacy JPG missing for {slug}")
    with Image.open(legacy) as image:
        image.load()
        save_webp(image.copy(), asset_path(slug))
    destination = asset_path(slug)
    digest = hashlib.sha256(destination.read_bytes()).hexdigest()
    provenance[slug] = {
        "source": "Legacy bundled JPG (visually reviewed)",
        "query": None,
        "title": None,
        "page_url": None,
        "original_url": None,
        "license": None,
        "artist": None,
        "output_bytes": destination.stat().st_size,
        "sha256": digest,
    }


def load_provenance() -> dict:
    if PROVENANCE.exists():
        return json.loads(PROVENANCE.read_text(encoding="utf-8"))
    return {}


def save_provenance(data: dict) -> None:
    PROVENANCE.write_text(
        json.dumps(dict(sorted(data.items())), indent=2, ensure_ascii=False)
        + "\n",
        encoding="utf-8",
    )


def fetch(only: set[str] | None = None) -> int:
    slugs = load_catalog_slugs()
    if only is not None:
        unknown = only - set(slugs)
        if unknown:
            print("unknown slugs:", ", ".join(sorted(unknown)))
            return 2
        targets = [slug for slug in slugs if slug in only]
    else:
        targets = slugs

    source_slugs = set(THEMEALDB) | set(LEGACY_KEEP) | set(COMMONS_FILES) | set(COMPOSITES)
    uncovered = sorted(set(slugs) - source_slugs)
    if uncovered:
        print("no curated source for:", ", ".join(uncovered))
        return 1

    provenance = load_provenance()
    failed: list[tuple[str, str]] = []
    for slug in targets:
        try:
            if slug in COMMONS_FILES:
                fetch_commons(slug, COMMONS_FILES[slug], provenance)
                print(f"OK commons {slug}")
            elif slug in THEMEALDB:
                fetch_themealdb(slug, THEMEALDB[slug], provenance)
                print(f"OK themealdb {slug} ({THEMEALDB[slug]})")
            elif slug in COMPOSITES:
                fetch_composite(slug, COMPOSITES[slug], provenance)
                print(f"OK composite {slug}")
            elif slug in LEGACY_KEEP:
                fetch_legacy(slug, provenance)
                print(f"OK legacy {slug}")
            else:
                raise RuntimeError("no source mapping")
            ok, reason = valid_webp_file(asset_path(slug))
            if not ok:
                raise RuntimeError(f"output validation failed: {reason}")
        except Exception as exc:  # noqa: BLE001
            failed.append((slug, str(exc)))
            print(f"FAIL {slug}: {exc}")
        save_provenance(provenance)

    if failed:
        MANUAL.write_text(
            json.dumps(
                [{"id": slug, "reason": reason} for slug, reason in failed],
                indent=2,
                ensure_ascii=False,
            )
            + "\n",
            encoding="utf-8",
        )
        print(f"{len(failed)} ingredients need manual review.")
        return 1
    if MANUAL.exists():
        MANUAL.unlink()
    return 0


def verify() -> int:
    slugs = load_catalog_slugs()
    manifest = load_manifest_ids()
    problems: list[str] = []
    if set(slugs) != set(manifest):
        missing_map = sorted(set(slugs) - set(manifest))
        extra_map = sorted(set(manifest) - set(slugs))
        if missing_map:
            problems.append(f"map missing ids: {', '.join(missing_map)}")
        if extra_map:
            problems.append(f"map has extra ids: {', '.join(extra_map)}")

    provenance = load_provenance()
    hashes: dict[str, list[str]] = {}
    total_size = 0
    for slug in slugs:
        expected = f"assets/images/ingredients/{slug}.webp"
        if manifest.get(slug) != expected:
            problems.append(f"{slug}: manifest path mismatch")
        path = asset_path(slug)
        ok, reason = valid_webp_file(path)
        if not ok:
            problems.append(f"{slug}: {reason}")
            continue
        total_size += path.stat().st_size
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        hashes.setdefault(digest, []).append(slug)
        if slug not in provenance:
            problems.append(f"{slug}: missing provenance")
        elif provenance[slug].get("sha256") != digest:
            problems.append(f"{slug}: provenance sha256 mismatch")
    duplicates = [items for items in hashes.values() if len(items) > 1]
    if duplicates:
        problems.append(
            "duplicate asset hashes: "
            + "; ".join(",".join(items) for items in duplicates)
        )
    if problems:
        print(f"VERIFY FAILED ({len(problems)} problems)")
        for problem in problems:
            print(" -", problem)
        return 1
    print(
        f"VERIFY OK: {len(slugs)}/{len(slugs)} mapped, decodable WebP assets "
        f"({total_size / 1024:.1f} KiB)"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("audit")
    fetch_parser = sub.add_parser("fetch")
    fetch_parser.add_argument("--only", default="")
    sub.add_parser("verify")
    args = parser.parse_args()

    if args.command == "audit":
        return audit()
    if args.command == "fetch":
        only = {item.strip() for item in args.only.split(",") if item.strip()} or None
        return fetch(only)
    if args.command == "verify":
        return verify()
    return 2


if __name__ == "__main__":
    sys.exit(main())
