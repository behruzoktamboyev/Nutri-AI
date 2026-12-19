import re

APOSTROPHE_VARIANTS = (
    "'",
    "‘",
    "’",
    "`",
    "ʻ",  # U+02BB modifier letter turned comma (standard Uzbek oʻ/gʻ)
    "ʼ",  # U+02BC modifier letter apostrophe
    "′",
    "´",
)

_APOSTROPHE_PATTERN = re.compile("[" + "".join(re.escape(c) for c in APOSTROPHE_VARIANTS) + "]")
_WHITESPACE_PATTERN = re.compile(r"\s+")
_PUNCT_PATTERN = re.compile(r"[^\w\s]", flags=re.UNICODE)
_UZ_PHONE_DIGITS_PATTERN = re.compile(r"^998\d{9}$")

# Canonical Uzbek dish synonym groups (normalized keys without apostrophes)
UZBEK_SYNONYM_GROUPS: tuple[frozenset[str], ...] = (
    frozenset({"osh", "palov"}),
    frozenset({"somsa", "samsa"}),
    frozenset({"achichuk", "shakarob"}),
    frozenset({"shashlik", "kabob"}),
    frozenset({"chuchvara", "barak"}),
)

_SYNONYM_MAP: dict[str, frozenset[str]] = {
    term: group for group in UZBEK_SYNONYM_GROUPS for term in group
}


def normalize_uzbek_latin(text: str) -> str:
    """Normalize Uzbek Latin text for search by stripping all apostrophe variants and collapsing spaces."""
    lowered = text.strip().lower()
    without_apostrophes = _APOSTROPHE_PATTERN.sub("", lowered)
    without_punct = _PUNCT_PATTERN.sub(" ", without_apostrophes)
    return _WHITESPACE_PATTERN.sub(" ", without_punct).strip()


def expand_uzbek_search_terms(query: str) -> list[str]:
    """Return normalized search query plus known Uzbek Latin synonym expansions."""
    normalized = normalize_uzbek_latin(query)
    if not normalized:
        return []

    variants: list[str] = [normalized]
    tokens = normalized.split(" ")
    for idx, token in enumerate(tokens):
        synonyms = _SYNONYM_MAP.get(token)
        if not synonyms:
            continue
        for synonym in sorted(synonyms):
            if synonym == token:
                continue
            replaced = tokens.copy()
            replaced[idx] = synonym
            candidate = " ".join(replaced)
            if candidate not in variants:
                variants.append(candidate)
    return variants


def normalize_uzbek_phone(raw_phone: str) -> str:
    """Normalize an Uzbekistan phone number to E.164 format (+998XXXXXXXXX)."""
    digits = re.sub(r"\D", "", raw_phone.strip())
    if len(digits) == 9:
        digits = f"998{digits}"
    if not _UZ_PHONE_DIGITS_PATTERN.match(digits):
        raise ValueError(
            "Telefon raqami O'zbekiston formatida bo'lishi kerak (masalan: +998901234567)"
        )
    return f"+{digits}"
