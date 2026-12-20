"""Fetch real-world open-source food photography (Wikimedia Commons + Openverse)
for all seeded Uzbek dishes (53) and ingredients (51). Zero AI images."""

from __future__ import annotations

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

import httpx

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.core.media import ingredient_image_slug
from app.core.uzbek import normalize_uzbek_latin
from app.db.seed_data import SEED_DISHES, SEED_INGREDIENTS

HEADERS = {
    "User-Agent": "NutriAI-FoodCatalog/1.0 (https://github.com/behruzoktamboyev/Nutri-AI; contact@nutriai.uz)"
}

DISH_QUERIES: dict[str, list[str]] = {
    "choyxona-palov": ["Uzbek plov rice pilaf", "pilaf plov central asia"],
    "tovuq-palov-yengil": ["chicken pilaf rice", "chicken biryani pilaf"],
    "samarqand-zigir-osh": ["Samarkand plov", "uzbek pilaf carrots rice"],
    "goshtli-manti": ["Manti dumplings", "Steamed manti central asia"],
    "qovoqli-manti": ["Pumpkin manti dumplings", "steamed dumplings"],
    "dimlama": ["Dimlama Uzbek stew", "meat vegetable stew"],
    "qozon-kabob": ["Kazan kabob", "fried lamb potatoes"],
    "tovuq-shashlik": ["Chicken shashlik", "chicken skewers grilled"],
    "mol-goshtli-shashlik": ["Beef shashlik", "shashlik kebab skewers"],
    "qiyma-shashlik": ["Lula kebab", "Adana kebab", "kofta kebab"],
    "norin": ["Naryn", "noodle meat salad"],
    "xonim": ["Orama", "steamed meat roll", "manti"],
    "qaynatma-chuchvara": ["Chuchvara", "Pelmeni"],
    "tuxum-barak-xorazm": ["Vareniki", "boiled dumplings"],
    "shivit-oshi-xorazm": ["Shivit oshi", "green pasta herbs", "spinach noodles"],
    "gumma-xorazm": ["Pirozhki", "fried meat pastry"],
    "ijjan-xorazm": ["Steak tartare", "minced beef"],
    "beshbarmoq": ["Beshbarmak", "noodles meat platter"],
    "tok-dolma": ["Dolma", "stuffed grape leaves"],
    "qovurilgan-amudaryo-baliq": ["Zander fish", "grilled fish fillet"],
    "grechka-tovuq-kokrak": ["Buckwheat chicken", "kasha buckwheat"],
    "guruch-bugda-kotlet": ["Cutlet rice", "meatballs rice"],
    "qoy-goshtli-shorva": ["Shorpa", "lamb vegetable soup"],
    "tovuq-shorva": ["Chicken soup", "chicken noodle broth"],
    "mastava": ["Mastava", "rice vegetable soup"],
    "moshxorda": ["Mung bean soup", "lentil soup"],
    "suyuq-lagmon": ["Laghman", "noodle beef soup"],
    "qovurma-lagmon": ["Lagman", "stir fried noodles beef"],
    "ugra-osh": ["Chicken noodle soup", "homemade noodle soup"],
    "chuchvara-shorva": ["Pelmeni soup", "dumpling soup"],
    "koza-shorva": ["Piti soup", "chickpea stew"],
    "achichuk": ["Achichuk", "tomato onion salad"],
    "baqlajonli-salat": ["Eggplant salad", "aubergine salad"],
    "sabzili-salat-yogsiz": ["Carrot salad", "grated carrot"],
    "bodring-pomidor-suzma": ["Cucumber tomato salad", "tzatziki salad"],
    "karam-bodring-salat": ["Cabbage salad", "cole slaw salad"],
    "sutli-guruch-botqa": ["Rice pudding", "milk rice porridge"],
    "suli-yormasi-botqasi": ["Oatmeal porridge", "oatmeal bowl"],
    "qaynatma-tuxum-kokat": ["Boiled egg", "hard boiled eggs"],
    "sabzavotli-omlet": ["Omelette", "vegetable omelet"],
    "tvorog-va-asal": ["Tvorog", "cottage cheese honey"],
    "suzma-kokat": ["Labneh", "strained yogurt"],
    "uy-qatigi": ["Yogurt bowl", "kefir"],
    "tandir-somsa": ["Samsa", "samosa pastry"],
    "kok-somsa": ["Spanakopita", "spinach pastry"],
    "obi-non": ["Tandyr nan", "uzbek bread"],
    "xorazm-patir-non": ["Patir", "flatbread nan"],
    "ayron-sovuq": ["Ayran", "yogurt drink"],
    "yong-oq-orik-gazak": ["Dried apricot walnuts", "walnuts"],
    "sabzavotli-parhez-shorva": ["Vegetable soup", "minestrone soup"],
    "tovuq-va-qovoq-pyure": ["Pumpkin soup", "pumpkin puree"],
    "tvorog-va-pishirilgan-olma": ["Baked apple", "cottage cheese"],
    "goshtli-qaynatma-bulon": ["Beef broth", "bouillon soup"],
}

INGREDIENT_QUERIES: dict[str, list[str]] = {
    "mol-goshti-yogsiz": ["raw lean beef meat", "beef steak raw"],
    "qoy-goshti": ["raw lamb chops", "raw mutton meat"],
    "tovuq-kokragi": ["raw chicken breast", "chicken breast fillet"],
    "tovuq-soni-terisiz": ["raw chicken thighs", "chicken thigh meat"],
    "baliq-sudak-laqqa": ["zander pikeperch fish", "fresh fish fillet"],
    "tuxum": ["chicken eggs brown white", "fresh farm eggs"],
    "alanga-guruch": ["white rice grains", "uncooked rice"],
    "lazer-guruch": ["long grain white rice", "basmati rice grains"],
    "bugdoy-uni": ["wheat flour bowl", "white wheat flour"],
    "suli-yormasi": ["rolled oats flakes", "oat flakes bowl"],
    "grechka-qora-bugdoy": ["buckwheat groats", "roasted buckwheat"],
    "mosh": ["mung beans green", "dried mung beans"],
    "noxat": ["chickpeas garbanzo beans", "dried chickpeas"],
    "sariq-sabzi": ["yellow carrots", "golden yellow carrot"],
    "qizil-sabzi": ["fresh orange carrots", "carrots bunch"],
    "piyoz": ["yellow onions bulbs", "fresh onions"],
    "kartoshka": ["fresh potatoes", "raw potato tubers"],
    "pomidor": ["ripe red tomatoes", "fresh tomatoes"],
    "bodring": ["fresh green cucumbers", "sliced cucumber"],
    "baqlajon": ["fresh purple eggplant", "aubergine eggplants"],
    "bulgor-qalampiri": ["bell peppers colorful", "sweet bell pepper"],
    "qovoq": ["orange pumpkin squash", "butternut pumpkin"],
    "karam": ["green white cabbage", "fresh cabbage head"],
    "shivit-ukrop-kokati": ["fresh dill herb bunch", "dill greens"],
    "ismaloq-va-kokatlar": ["fresh spinach leaves", "spinach herbs greens"],
    "qatiq-2-5": ["plain yogurt glass jar", "natural yogurt"],
    "suzma-yogsizroq": ["strained yogurt labneh", "greek yogurt bowl"],
    "tvorog-5": ["curd cottage cheese tvorog", "fresh quark tvorog"],
    "sut-2-5": ["fresh milk glass bottle", "milk pouring glass"],
    "osimlik-yogi-kungaboqar-paxta": ["sunflower cooking oil bottle", "vegetable oil glass"],
    "zigir-yogi": ["flaxseed linseed oil bottle", "linseed oil"],
    "asal": ["golden honey jar spoon", "natural honey"],
    "orik-quritilgan-yangi": ["fresh dried apricots", "apricots fruit"],
    "limon": ["fresh yellow lemons", "sliced lemon"],
    "tok-bargi": ["grapevine leaves", "grape leaves green"],
    "yongoq": ["shelled walnuts", "walnut kernels halves"],
    "yeryongoq": ["roasted peanuts shelled", "peanuts kernels"],
    "olma-pishirilgan-yangi": ["fresh red green apples", "apples fruit"],
    "kuchli-qora-choy": ["black tea cup", "glass of black tea"],
    "qahva": ["espresso black coffee cup", "coffee beans cup"],
    "gazlangan-shirin-ichimliklar": ["soda glass ice cola", "carbonated soft drink"],
    "energetik-ichimliklar": ["energy drink can ice", "canned energy drink"],
    "shirinliklar-va-shakar": ["sugar cubes sweets bowl", "white sugar pastry"],
    "achchiq-ziravorlar": ["chili peppers spices bowl", "red chili spices"],
    "dudlangan-gosht": ["smoked sausage meat", "smoked beef slices"],
    "jigar-va-buyrak": ["raw beef liver", "fresh liver meat"],
    "konservalangan-mahsulotlar": ["canned food jars tin", "pickled canned jar"],
    "shor-tuzlamalar": ["pickled cucumbers vegetables jar", "fermented pickles"],
    "ishqoriy-mineral-suv": ["mineral water glass bottle", "sparkling water glass"],
    "sariyog": ["yellow butter block", "fresh dairy butter"],
    "alkogolli-ichimliklar": ["wine beer glasses", "alcoholic beverage bottle"],
}


def _wikimedia_find_jpg(client: httpx.Client, query: str) -> str | None:
    search_url = "https://commons.wikimedia.org/w/api.php"
    r = client.get(
        search_url,
        params={
            "action": "query",
            "list": "search",
            "srsearch": query,
            "srnamespace": 6,
            "srlimit": 8,
            "format": "json",
        },
        headers=HEADERS,
        timeout=12.0,
    )
    if r.status_code != 200:
        return None
    hits = r.json().get("query", {}).get("search", [])
    titles = [
        h["title"]
        for h in hits
        if not any(
            bad in h["title"].lower()
            for bad in ("logo", "icon", "flag", "map", "diagram", "coat_of_arms", ".svg", "stamp", ".webm", ".ogv")
        )
    ]
    if not titles:
        return None
    info = client.get(
        search_url,
        params={
            "action": "query",
            "titles": "|".join(titles[:6]),
            "prop": "imageinfo",
            "iiprop": "url|mime|size",
            "iiurlwidth": 480,
            "format": "json",
        },
        headers=HEADERS,
        timeout=12.0,
    )
    if info.status_code != 200:
        return None
    pages = info.json().get("query", {}).get("pages", {}).values()
    for p in pages:
        ii = (p.get("imageinfo") or [None])[0]
        if not ii:
            continue
        mime = ii.get("mime", "")
        if mime not in ("image/jpeg", "image/png"):
            continue
        thumb = ii.get("thumburl") or ii.get("url")
        if thumb:
            return str(thumb)
    return None


def _wikipedia_pageimage(client: httpx.Client, query: str) -> str | None:
    r = client.get(
        "https://en.wikipedia.org/w/api.php",
        params={
            "action": "query",
            "generator": "search",
            "gsrsearch": query,
            "gsrlimit": 4,
            "prop": "pageimages",
            "pithumbsize": 480,
            "format": "json",
        },
        headers=HEADERS,
        timeout=12.0,
    )
    if r.status_code != 200:
        return None
    for page in r.json().get("query", {}).get("pages", {}).values():
        src = (page.get("thumbnail") or {}).get("source")
        if src:
            return str(src)
    return None


def _openverse_find_img(client: httpx.Client, query: str) -> str | None:
    r = client.get(
        "https://api.openverse.org/v1/images/",
        params={"q": query, "page_size": 5},
        headers=HEADERS,
        timeout=12.0,
    )
    if r.status_code != 200:
        return None
    for item in r.json().get("results", []):
        thumb = item.get("thumbnail") or item.get("url")
        if thumb:
            return str(thumb)
    return None


def _download_photo(client: httpx.Client, queries: list[str], out_base: Path) -> Path:
    target = out_base.with_suffix(".jpg")
    if target.exists() and target.stat().st_size > 2500:
        return target

    for q in queries:
        for finder in (_wikimedia_find_jpg, _wikipedia_pageimage, _openverse_find_img):
            url = finder(client, q)
            if not url:
                continue
            try:
                resp = client.get(url, headers=HEADERS, timeout=15.0, follow_redirects=True)
                if resp.status_code != 200 or len(resp.content) < 2000:
                    continue
                head = resp.content[:12]
                if head[:3] == b"\xff\xd8\xff":
                    target.write_bytes(resp.content)
                    return target
                if head[:8] == b"\x89PNG\r\n\x1a\n" or head[:4] == b"RIFF":
                    with tempfile.NamedTemporaryFile(suffix=".img", delete=False) as tmp:
                        tmp.write(resp.content)
                        tmp_path = tmp.name
                    try:
                        subprocess.run(
                            ["magick", tmp_path, "-resize", "480x480>", "-quality", "85", str(target)],
                            check=True,
                            stdout=subprocess.DEVNULL,
                            stderr=subprocess.DEVNULL,
                        )
                        if target.exists() and target.stat().st_size > 2000:
                            return target
                    finally:
                        if os.path.exists(tmp_path):
                            os.unlink(tmp_path)
            except Exception:
                continue
    raise RuntimeError(f"Failed to download real photo for {out_base.name} with {queries}")


def main() -> None:
    dishes_dir = BACKEND_ROOT / "static" / "images" / "dishes"
    ings_dir = BACKEND_ROOT / "static" / "images" / "ingredients"
    dishes_dir.mkdir(parents=True, exist_ok=True)
    ings_dir.mkdir(parents=True, exist_ok=True)

    # Clear old geometric placeholder PNGs before fetching real photos
    for folder in (dishes_dir, ings_dir):
        for old_file in folder.glob("*.png"):
            old_file.unlink()

    with httpx.Client() as client:
        for d in SEED_DISHES:
            slug = str(d["slug"])
            queries = DISH_QUERIES.get(slug, [str(d["name_uz"])])
            path = _download_photo(client, queries, dishes_dir / slug)
            print(f"dish {slug} -> {path.name} ({path.stat().st_size} bytes)")
            time.sleep(0.08)

        for ing in SEED_INGREDIENTS:
            norm = normalize_uzbek_latin(str(ing["name_uz"]))
            slug = ingredient_image_slug(norm)
            queries = INGREDIENT_QUERIES.get(slug, [str(ing["name_uz"])])
            path = _download_photo(client, queries, ings_dir / slug)
            print(f"ing  {slug} -> {path.name} ({path.stat().st_size} bytes)")
            time.sleep(0.08)

    print("Done fetching real stock photographs!")


if __name__ == "__main__":
    main()
