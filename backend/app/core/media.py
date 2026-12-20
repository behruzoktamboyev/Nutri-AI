import re


def ingredient_image_slug(name_normalized: str) -> str:
    """Return a URL-safe ASCII filename stem for a normalized Uzbek ingredient name."""
    cleaned = re.sub(r"[^a-z0-9]+", "-", name_normalized.lower()).strip("-")
    return cleaned or "ingredient"


def dish_image_url(slug: str, public_base_url: str) -> str:
    """Return the absolute raster JPEG URL for a seeded dish."""
    base = public_base_url.rstrip("/")
    return f"{base}/static/images/dishes/{slug}.jpg"


def ingredient_image_url(name_normalized: str, public_base_url: str) -> str:
    """Return the absolute raster JPEG URL for a seeded ingredient."""
    base = public_base_url.rstrip("/")
    return f"{base}/static/images/ingredients/{ingredient_image_slug(name_normalized)}.jpg"
