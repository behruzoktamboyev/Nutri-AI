from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.media import dish_image_url, ingredient_image_url
from app.core.security import SubscriptionTier, UserRole, hash_secret_value, verify_secret_value
from app.core.uzbek import normalize_uzbek_latin
from app.db.models.auth import InviteCode, User
from app.db.models.dish import Dish, DishIngredient, DishVariant, Ingredient

SEED_INGREDIENTS: tuple[dict[str, object], ...] = (
    {"name_uz": "Mol go'shti (yog'siz)", "kcal": 187, "p": 21.0, "f": 11.0, "c": 0.0, "fib": 0.0, "price": 98000},
    {"name_uz": "Qo'y go'shti", "kcal": 258, "p": 17.5, "f": 20.5, "c": 0.0, "fib": 0.0, "price": 105000},
    {"name_uz": "Tovuq ko'kragi", "kcal": 115, "p": 23.0, "f": 2.0, "c": 0.0, "fib": 0.0, "price": 52000},
    {"name_uz": "Tovuq soni (terisiz)", "kcal": 165, "p": 19.5, "f": 9.2, "c": 0.0, "fib": 0.0, "price": 46000},
    {"name_uz": "Baliq (sudak/laqqa)", "kcal": 108, "p": 19.0, "f": 3.0, "c": 0.0, "fib": 0.0, "allergen": "baliq", "price": 68000},
    {"name_uz": "Tuxum", "kcal": 155, "p": 12.6, "f": 10.6, "c": 1.1, "fib": 0.0, "allergen": "tuxum", "price": 24000},
    {"name_uz": "Alanga guruch", "kcal": 355, "p": 7.0, "f": 0.8, "c": 78.0, "fib": 1.4, "price": 22000},
    {"name_uz": "Lazer guruch", "kcal": 350, "p": 7.2, "f": 0.7, "c": 77.5, "fib": 1.3, "price": 28000},
    {"name_uz": "Bug'doy uni", "kcal": 342, "p": 10.3, "f": 1.1, "c": 71.0, "fib": 3.5, "allergen": "gluten", "price": 8000},
    {"name_uz": "Suli yormasi", "kcal": 368, "p": 13.0, "f": 6.5, "c": 62.0, "fib": 9.0, "allergen": "gluten", "price": 18000},
    {"name_uz": "Grechka (qora bug'doy)", "kcal": 343, "p": 13.2, "f": 3.4, "c": 68.0, "fib": 10.0, "price": 19000},
    {"name_uz": "Mosh", "kcal": 328, "p": 23.5, "f": 1.2, "c": 54.0, "fib": 14.0, "price": 18000},
    {"name_uz": "Noxat", "kcal": 348, "p": 20.0, "f": 5.5, "c": 55.0, "fib": 12.0, "price": 20000},
    {"name_uz": "Sariq sabzi", "kcal": 41, "p": 1.0, "f": 0.2, "c": 9.5, "fib": 2.8, "price": 6000},
    {"name_uz": "Qizil sabzi", "kcal": 40, "p": 1.0, "f": 0.2, "c": 9.2, "fib": 2.8, "price": 5500},
    {"name_uz": "Piyoz", "kcal": 40, "p": 1.1, "f": 0.1, "c": 9.3, "fib": 1.7, "price": 4500},
    {"name_uz": "Kartoshka", "kcal": 77, "p": 2.0, "f": 0.1, "c": 17.5, "fib": 2.2, "price": 6000},
    {"name_uz": "Pomidor", "kcal": 18, "p": 0.9, "f": 0.2, "c": 3.9, "fib": 1.2, "seasonality": "bahor_yoz", "price": 12000},
    {"name_uz": "Bodring", "kcal": 15, "p": 0.7, "f": 0.1, "c": 3.6, "fib": 0.7, "seasonality": "bahor_yoz", "price": 11000},
    {"name_uz": "Baqlajon", "kcal": 25, "p": 1.0, "f": 0.2, "c": 5.9, "fib": 3.0, "seasonality": "bahor_yoz", "price": 9000},
    {"name_uz": "Bulg'or qalampiri", "kcal": 27, "p": 1.0, "f": 0.3, "c": 6.0, "fib": 2.1, "price": 14000},
    {"name_uz": "Qovoq", "kcal": 26, "p": 1.0, "f": 0.1, "c": 6.5, "fib": 1.5, "seasonality": "kuz_qish", "price": 5000},
    {"name_uz": "Karam", "kcal": 25, "p": 1.3, "f": 0.1, "c": 5.8, "fib": 2.5, "price": 5000},
    {"name_uz": "Shivit (ukrop ko'kati)", "kcal": 43, "p": 3.5, "f": 1.1, "c": 7.0, "fib": 2.1, "price": 16000},
    {"name_uz": "Ismaloq va ko'katlar", "kcal": 23, "p": 2.9, "f": 0.4, "c": 3.6, "fib": 2.2, "seasonality": "bahor_yoz", "price": 15000},
    {"name_uz": "Qatiq (2.5%)", "kcal": 55, "p": 3.1, "f": 2.5, "c": 4.8, "fib": 0.0, "allergen": "sut", "price": 12000},
    {"name_uz": "Suzma (yog'sizroq)", "kcal": 98, "p": 11.5, "f": 4.0, "c": 4.0, "fib": 0.0, "allergen": "sut", "price": 24000},
    {"name_uz": "Tvorog (5%)", "kcal": 121, "p": 17.2, "f": 5.0, "c": 1.8, "fib": 0.0, "allergen": "sut", "price": 34000},
    {"name_uz": "Sut (2.5%)", "kcal": 52, "p": 2.9, "f": 2.5, "c": 4.7, "fib": 0.0, "allergen": "sut", "price": 11000},
    {"name_uz": "O'simlik yog'i (kungaboqar/paxta)", "kcal": 884, "p": 0.0, "f": 99.9, "c": 0.0, "fib": 0.0, "price": 21000},
    {"name_uz": "Zig'ir yog'i", "kcal": 884, "p": 0.0, "f": 99.8, "c": 0.0, "fib": 0.0, "price": 36000},
    {"name_uz": "Asal", "kcal": 304, "p": 0.3, "f": 0.0, "c": 82.0, "fib": 0.2, "price": 65000},
    {"name_uz": "O'rik (quritilgan/yangi)", "kcal": 48, "p": 1.4, "f": 0.4, "c": 11.0, "fib": 2.0, "seasonality": "bahor_yoz", "price": 22000},
    {"name_uz": "Limon", "kcal": 29, "p": 1.1, "f": 0.3, "c": 9.3, "fib": 2.8, "price": 24000},
    {"name_uz": "Tok bargi", "kcal": 93, "p": 5.6, "f": 2.1, "c": 17.3, "fib": 11.0, "seasonality": "bahor_yoz", "price": 18000},
    {"name_uz": "Yong'oq", "kcal": 654, "p": 15.2, "f": 65.2, "c": 13.7, "fib": 6.7, "allergen": "yong'oq", "price": 90000},
    {"name_uz": "Yeryong'oq", "kcal": 567, "p": 25.8, "f": 49.2, "c": 16.1, "fib": 8.5, "allergen": "yong'oq", "price": 45000},
    {"name_uz": "Olma (pishirilgan/yangi)", "kcal": 52, "p": 0.3, "f": 0.2, "c": 13.8, "fib": 2.4, "price": 12000},
    {"name_uz": "Kuchli qora choy", "kcal": 1, "p": 0.0, "f": 0.0, "c": 0.3, "fib": 0.0, "price": 60000},
    {"name_uz": "Qahva", "kcal": 2, "p": 0.1, "f": 0.0, "c": 0.0, "fib": 0.0, "price": 120000},
    {"name_uz": "Gazlangan shirin ichimliklar", "kcal": 42, "p": 0.0, "f": 0.0, "c": 10.6, "fib": 0.0, "price": 10000},
    {"name_uz": "Energetik ichimliklar", "kcal": 45, "p": 0.0, "f": 0.0, "c": 11.0, "fib": 0.0, "price": 14000},
    {"name_uz": "Shirinliklar va shakar", "kcal": 398, "p": 0.0, "f": 0.0, "c": 99.5, "fib": 0.0, "price": 18000},
    {"name_uz": "Achchiq ziravorlar", "kcal": 251, "p": 10.0, "f": 3.3, "c": 63.9, "fib": 25.3, "price": 55000},
    {"name_uz": "Dudlangan go'sht", "kcal": 320, "p": 18.0, "f": 27.0, "c": 1.0, "fib": 0.0, "price": 120000},
    {"name_uz": "Jigar va buyrak", "kcal": 135, "p": 20.0, "f": 3.6, "c": 3.9, "fib": 0.0, "price": 65000},
    {"name_uz": "Konservalangan mahsulotlar", "kcal": 140, "p": 12.0, "f": 8.0, "c": 4.0, "fib": 0.5, "price": 45000},
    {"name_uz": "Sho'r tuzlamalar", "kcal": 22, "p": 0.8, "f": 0.2, "c": 4.8, "fib": 1.5, "price": 16000},
    {"name_uz": "Ishqoriy mineral suv", "kcal": 0, "p": 0.0, "f": 0.0, "c": 0.0, "fib": 0.0, "price": 4000},
    {"name_uz": "Sariyog'", "kcal": 717, "p": 0.8, "f": 81.1, "c": 0.1, "fib": 0.0, "allergen": "sut", "price": 95000},
    {"name_uz": "Alkogolli ichimliklar", "kcal": 231, "p": 0.0, "f": 0.0, "c": 0.0, "fib": 0.0, "price": 75000},
)


def _d(
    slug: str,
    name_uz: str,
    category: str,
    meal_slots: list[str],
    prep_min: int,
    kcal: float,
    p: float,
    f: float,
    c: float,
    fib: float,
    unit: str,
    portion_g: int,
    cost_uzs: int,
    *,
    synonyms: list[str] | None = None,
    allergens: list[str] | None = None,
    seasonality: str = "yil_boyi",
    meat: str = "beef",
    ingredients: list[tuple[str, float]] | None = None,
    steps: list[str] | None = None,
    home_factor: float = 0.88,
    rest_factor: float = 1.12,
) -> dict[str, object]:
    """Compact helper to define canonical Uzbek dishes with home & restaurant variants."""
    return {
        "slug": slug,
        "name_uz": name_uz,
        "category": category,
        "meal_slots": meal_slots,
        "prep_time_min": prep_min,
        "kcal_per_100g": kcal,
        "protein_g_per_100g": p,
        "fat_g_per_100g": f,
        "carbs_g_per_100g": c,
        "fiber_g_per_100g": fib,
        "default_portion_unit": unit,
        "default_portion_g": portion_g,
        "estimated_cost_uzs": cost_uzs,
        "synonyms": synonyms or [],
        "allergens": allergens or [],
        "seasonality_tag": seasonality,
        "meat": meat,
        "ingredients": ingredients or [("Asosiy masalliqlar", float(portion_g))],
        "steps": steps or ["Masalliqlarni tayyorlang.", "Me'yoriy haroratda pishiring."],
        "home_factor": home_factor,
        "rest_factor": rest_factor,
    }


SEED_DISHES: tuple[dict[str, object], ...] = (
    # --- Asosiy taomlar (1–22) ---
    _d(
        "choyxona-palov", "Choyxona palov", "asosiy_taom", ["tushlik"], 75,
        208, 7.2, 9.8, 22.4, 1.4, "porsiya", 350, 32000,
        synonyms=["osh", "palov", "choyxona oshi"], meat="beef",
        ingredients=[("Alanga guruch", 110), ("Mol go'shti (yog'siz)", 90), ("Sariq sabzi", 90), ("Piyoz", 35), ("O'simlik yog'i (kungaboqar/paxta)", 25)],
        steps=["Go'sht va piyozni qizdirilgan yog'da qovuring.", "Sabzini solib zirvak qaynating.", "Guruchni solib damlang."],
    ),
    _d(
        "tovuq-palov-yengil", "Tovuq palov (yengil)", "asosiy_taom", ["tushlik", "kechki_ovqat"], 55,
        166, 9.4, 4.6, 21.8, 1.5, "porsiya", 320, 26000,
        synonyms=["tovuq osh", "parhez palov"], meat="chicken",
        ingredients=[("Lazer guruch", 100), ("Tovuq ko'kragi", 100), ("Sariq sabzi", 85), ("Piyoz", 25), ("O'simlik yog'i (kungaboqar/paxta)", 10)],
        steps=["Tovuq ko'kragini oz yog'da qovuring.", "Sabzi va zirvak tayyorlang.", "Guruchni bug'da damlang."],
    ),
    _d(
        "samarqand-zigir-osh", "Samarqandcha zig'ir osh", "asosiy_taom", ["tushlik"], 80,
        198, 7.0, 9.2, 21.5, 1.6, "porsiya", 340, 34000,
        synonyms=["zigir osh", "samarqand palov"], meat="beef",
        ingredients=[("Lazer guruch", 105), ("Mol go'shti (yog'siz)", 85), ("Sariq sabzi", 95), ("Noxat", 25), ("Zig'ir yog'i", 20), ("Piyoz", 30)],
    ),
    _d(
        "goshtli-manti", "Go'shtli manti", "asosiy_taom", ["tushlik", "kechki_ovqat"], 50,
        215, 9.2, 8.0, 26.0, 1.5, "dona", 280, 28000,
        synonyms=["manti", "bug'da manti"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 100), ("Mol go'shti (yog'siz)", 110), ("Piyoz", 70)],
    ),
    _d(
        "qovoqli-manti", "Qovoqli manti", "asosiy_taom", ["tushlik", "kechki_ovqat"], 45,
        162, 4.6, 3.8, 27.2, 2.2, "dona", 280, 20000,
        synonyms=["qovoq manti", "parhez manti"], allergens=["gluten"], seasonality="kuz_qish", meat="none",
        ingredients=[("Bug'doy uni", 95), ("Qovoq", 145), ("Piyoz", 35), ("O'simlik yog'i (kungaboqar/paxta)", 5)],
    ),
    _d(
        "dimlama", "Dimlama", "asosiy_taom", ["tushlik", "kechki_ovqat"], 65,
        118, 6.8, 4.8, 12.0, 2.5, "porsiya", 380, 30000,
        synonyms=["sabzavotli dimlama"], meat="beef",
        ingredients=[("Mol go'shti (yog'siz)", 110), ("Kartoshka", 90), ("Karam", 80), ("Qizil sabzi", 50), ("Pomidor", 30), ("Piyoz", 20)],
    ),
    _d(
        "qozon-kabob", "Qozon kabob", "asosiy_taom", ["tushlik"], 60,
        228, 11.2, 13.5, 14.8, 1.6, "porsiya", 320, 38000,
        synonyms=["qozon kabob", "gosht kartoshka"], meat="lamb",
        ingredients=[("Qo'y go'shti", 150), ("Kartoshka", 130), ("Piyoz", 25), ("O'simlik yog'i (kungaboqar/paxta)", 15)],
    ),
    _d(
        "tovuq-shashlik", "Tovuq shashlik", "asosiy_taom", ["tushlik", "kechki_ovqat"], 30,
        142, 21.5, 5.2, 1.8, 0.2, "dona", 200, 24000,
        synonyms=["tovuq kabob", "parhez shashlik"], meat="chicken",
        ingredients=[("Tovuq ko'kragi", 180), ("Piyoz", 15), ("O'simlik yog'i (kungaboqar/paxta)", 5)],
    ),
    _d(
        "mol-goshtli-shashlik", "Mol go'shtli shashlik", "asosiy_taom", ["tushlik", "kechki_ovqat"], 35,
        196, 20.0, 12.2, 1.5, 0.2, "dona", 180, 30000,
        synonyms=["jaz shashlik", "kabob"], meat="beef",
        ingredients=[("Mol go'shti (yog'siz)", 165), ("Piyoz", 15)],
    ),
    _d(
        "qiyma-shashlik", "Qiyma shashlik", "asosiy_taom", ["tushlik", "kechki_ovqat"], 30,
        235, 16.5, 17.8, 2.0, 0.3, "dona", 180, 26000,
        synonyms=["lula kabob", "qiyma kabob"], meat="lamb",
        ingredients=[("Qo'y go'shti", 155), ("Piyoz", 25)],
    ),
    _d(
        "norin", "Norin", "asosiy_taom", ["tushlik"], 60,
        222, 11.4, 8.2, 25.6, 1.4, "porsiya", 280, 34000,
        synonyms=["naryn", "ot goshtli norin"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 110), ("Mol go'shti (yog'siz)", 125), ("Piyoz", 35), ("O'simlik yog'i (kungaboqar/paxta)", 10)],
    ),
    _d(
        "xonim", "Xonim (bug'lama)", "asosiy_taom", ["tushlik", "kechki_ovqat"], 45,
        158, 5.2, 4.0, 25.0, 2.1, "porsiya", 300, 22000,
        synonyms=["kartoshkali xonim"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 95), ("Kartoshka", 125), ("Mol go'shti (yog'siz)", 45), ("Piyoz", 30), ("O'simlik yog'i (kungaboqar/paxta)", 5)],
    ),
    _d(
        "qaynatma-chuchvara", "Qaynatma chuchvara", "asosiy_taom", ["tushlik", "kechki_ovqat"], 40,
        186, 8.8, 5.4, 25.2, 1.4, "porsiya", 260, 24000,
        synonyms=["chuchvara", "barak"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 100), ("Mol go'shti (yog'siz)", 105), ("Piyoz", 45), ("Qatiq (2.5%)", 10)],
    ),
    _d(
        "tuxum-barak-xorazm", "Tuxum barak (Xorazmcha)", "asosiy_taom", ["tushlik", "kechki_ovqat"], 35,
        182, 8.9, 6.2, 22.6, 1.2, "porsiya", 260, 20000,
        synonyms=["tuxum barak", "xorazm barak"], allergens=["gluten", "tuxum", "sut"], meat="none",
        ingredients=[("Bug'doy uni", 95), ("Tuxum", 95), ("Sut (2.5%)", 55), ("O'simlik yog'i (kungaboqar/paxta)", 15)],
    ),
    _d(
        "shivit-oshi-xorazm", "Shivit oshi (Xorazmcha)", "asosiy_taom", ["tushlik"], 50,
        164, 7.6, 5.2, 21.8, 2.1, "porsiya", 340, 26000,
        synonyms=["shivit osh", "yashil lagmon"], allergens=["gluten", "sut"], seasonality="bahor_yoz", meat="beef",
        ingredients=[("Bug'doy uni", 105), ("Shivit (ukrop ko'kati)", 45), ("Mol go'shti (yog'siz)", 85), ("Kartoshka", 45), ("Qatiq (2.5%)", 45), ("Piyoz", 15)],
    ),
    _d(
        "gumma-xorazm", "Gumma (Xorazmcha)", "asosiy_taom", ["tushlik", "tamaddi"], 40,
        242, 9.6, 10.4, 27.5, 1.4, "dona", 200, 18000,
        synonyms=["xorazm gumma"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 85), ("Mol go'shti (yog'siz)", 75), ("Piyoz", 25), ("O'simlik yog'i (kungaboqar/paxta)", 15)],
    ),
    _d(
        "ijjan-xorazm", "Ijjan (Xorazmcha qiyma)", "asosiy_taom", ["tushlik"], 25,
        184, 17.8, 10.6, 3.8, 0.7, "porsiya", 220, 32000,
        synonyms=["xorazm ijjan"], meat="beef",
        ingredients=[("Mol go'shti (yog'siz)", 175), ("Piyoz", 35), ("Pomidor", 10)],
    ),
    _d(
        "beshbarmoq", "Beshbarmoq", "asosiy_taom", ["tushlik"], 75,
        205, 11.8, 7.6, 22.2, 1.2, "porsiya", 350, 34000,
        synonyms=["besh barmoq"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 110), ("Mol go'shti (yog'siz)", 160), ("Piyoz", 60), ("Kartoshka", 20)],
    ),
    _d(
        "tok-dolma", "Tok bargidan do'lma", "asosiy_taom", ["tushlik", "kechki_ovqat"], 55,
        154, 8.8, 6.2, 15.6, 2.8, "porsiya", 280, 26000,
        synonyms=["dolma", "kovatok"], seasonality="bahor_yoz", meat="beef",
        ingredients=[("Mol go'shti (yog'siz)", 115), ("Alanga guruch", 45), ("Tok bargi", 65), ("Piyoz", 35), ("Qatiq (2.5%)", 20)],
    ),
    _d(
        "qovurilgan-amudaryo-baliq", "Amudaryo balig'i (bug'da/grilda)", "asosiy_taom", ["tushlik", "kechki_ovqat"], 30,
        134, 19.6, 5.4, 1.8, 0.4, "porsiya", 240, 35000,
        synonyms=["baliq", "sudak gril"], allergens=["baliq"], meat="none",
        ingredients=[("Baliq (sudak/laqqa)", 215), ("Limon", 15), ("O'simlik yog'i (kungaboqar/paxta)", 10)],
    ),
    _d(
        "grechka-tovuq-kokrak", "Grechka va tovuq ko'kragi", "asosiy_taom", ["tushlik", "kechki_ovqat"], 30,
        142, 13.8, 2.6, 15.8, 2.6, "porsiya", 320, 22000,
        synonyms=["parhez grechka tovuq"], meat="chicken",
        ingredients=[("Grechka (qora bug'doy)", 80), ("Tovuq ko'kragi", 150), ("Sabzavotlar", 85), ("O'simlik yog'i (kungaboqar/paxta)", 5)],
    ),
    _d(
        "guruch-bugda-kotlet", "Guruch va bug'langan mol kotleti", "asosiy_taom", ["tushlik", "kechki_ovqat"], 35,
        152, 11.4, 4.2, 17.2, 1.0, "porsiya", 320, 24000,
        synonyms=["parhez kotlet guruch"], meat="beef",
        ingredients=[("Alanga guruch", 80), ("Mol go'shti (yog'siz)", 150), ("Piyoz", 25), ("Qizil sabzi", 65)],
    ),

    # --- Sho'rvalar (23–31) ---
    _d(
        "qoy-goshtli-shorva", "Qo'y go'shtli sho'rva", "shorva", ["tushlik", "kechki_ovqat"], 70,
        88, 6.2, 4.4, 5.8, 1.1, "kosa", 400, 28000,
        synonyms=["shorva", "qaynatma sho'rva"], meat="lamb",
        ingredients=[("Qo'y go'shti", 110), ("Kartoshka", 110), ("Qizil sabzi", 55), ("Piyoz", 35), ("Pomidor", 30)],
    ),
    _d(
        "tovuq-shorva", "Tovuq sho'rva", "shorva", ["tushlik", "kechki_ovqat"], 45,
        66, 6.8, 2.0, 5.2, 0.9, "kosa", 400, 20000,
        synonyms=["tovuq qaynatma", "parhez sho'rva"], meat="chicken",
        ingredients=[("Tovuq soni (terisiz)", 120), ("Kartoshka", 90), ("Qizil sabzi", 50), ("Piyoz", 25), ("Shivit (ukrop ko'kati)", 10)],
    ),
    _d(
        "mastava", "Mastava", "shorva", ["tushlik", "kechki_ovqat"], 50,
        104, 5.2, 3.4, 13.0, 1.1, "kosa", 400, 22000,
        synonyms=["guruchli sho'rva"], meat="beef",
        ingredients=[("Mol go'shti (yog'siz)", 85), ("Alanga guruch", 55), ("Kartoshka", 70), ("Qizil sabzi", 45), ("Pomidor", 35), ("Qatiq (2.5%)", 20)],
    ),
    _d(
        "moshxorda", "Moshxo'rda", "shorva", ["tushlik", "kechki_ovqat"], 60,
        112, 6.4, 3.0, 14.8, 2.9, "kosa", 400, 22000,
        synonyms=["mosh shorva"], meat="beef",
        ingredients=[("Mosh", 55), ("Alanga guruch", 35), ("Mol go'shti (yog'siz)", 75), ("Qizil sabzi", 40), ("Piyoz", 30), ("Qatiq (2.5%)", 20)],
    ),
    _d(
        "suyuq-lagmon", "Lag'mon (suyuq)", "shorva", ["tushlik", "kechki_ovqat"], 55,
        122, 6.4, 3.8, 15.6, 1.6, "kosa", 420, 26000,
        synonyms=["lagmon", "cho'zma lag'mon"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 90), ("Mol go'shti (yog'siz)", 90), ("Bulg'or qalampiri", 45), ("Pomidor", 45), ("Piyoz", 30), ("Qizil sabzi", 30)],
    ),
    _d(
        "qovurma-lagmon", "Qovurma lag'mon", "asosiy_taom", ["tushlik", "kechki_ovqat"], 45,
        178, 8.2, 6.8, 21.0, 1.8, "porsiya", 340, 28000,
        synonyms=["qovurma lagmon"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 100), ("Mol go'shti (yog'siz)", 95), ("Bulg'or qalampiri", 50), ("Baqlajon", 40), ("Piyoz", 30), ("O'simlik yog'i (kungaboqar/paxta)", 15)],
    ),
    _d(
        "ugra-osh", "Ugra osh (uy lag'moni)", "shorva", ["tushlik", "kechki_ovqat"], 45,
        96, 5.4, 2.8, 12.2, 1.2, "kosa", 380, 18000,
        synonyms=["ugra", "kesma sho'rva"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 65), ("Mol go'shti (yog'siz)", 75), ("Qizil sabzi", 40), ("Piyoz", 25)],
    ),
    _d(
        "chuchvara-shorva", "Chuchvara sho'rva", "shorva", ["tushlik", "kechki_ovqat"], 45,
        118, 6.0, 3.6, 15.2, 1.1, "kosa", 380, 23000,
        synonyms=["barak sho'rva"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 65), ("Mol go'shti (yog'siz)", 80), ("Pomidor", 30), ("Piyoz", 30), ("Qatiq (2.5%)", 15)],
    ),
    _d(
        "koza-shorva", "Ko'za sho'rva (noxatli)", "shorva", ["tushlik"], 90,
        116, 7.2, 4.6, 11.4, 2.4, "kosa", 400, 30000,
        synonyms=["koza shorva", "noxat sho'rva"], meat="lamb",
        ingredients=[("Qo'y go'shti", 95), ("Noxat", 55), ("Kartoshka", 80), ("Qizil sabzi", 45), ("Piyoz", 30)],
    ),

    # --- Salatlar (32–36) ---
    _d(
        "achichuk", "Achichuk salati", "salat", ["tushlik", "kechki_ovqat"], 10,
        24, 1.0, 0.2, 4.8, 1.4, "porsiya", 180, 8000,
        synonyms=["shakarob", "pomidor piyoz salat"], seasonality="bahor_yoz", meat="none",
        ingredients=[("Pomidor", 140), ("Piyoz", 35), ("Shivit (ukrop ko'kati)", 5)],
    ),
    _d(
        "baqlajonli-salat", "Pishirilgan baqlajonli salat", "salat", ["tushlik", "kechki_ovqat"], 25,
        68, 1.8, 3.6, 7.2, 2.8, "porsiya", 200, 14000,
        synonyms=["baqlajon salat"], seasonality="bahor_yoz", meat="none",
        ingredients=[("Baqlajon", 110), ("Pomidor", 55), ("Bulg'or qalampiri", 25), ("O'simlik yog'i (kungaboqar/paxta)", 6), ("Shivit (ukrop ko'kati)", 4)],
    ),
    _d(
        "sabzili-salat-yogsiz", "Yangi sabzi va ko'katli salat", "salat", ["tushlik", "kechki_ovqat"], 10,
        58, 1.2, 2.4, 8.2, 2.6, "porsiya", 160, 7000,
        synonyms=["sabzi salat"], meat="none",
        ingredients=[("Qizil sabzi", 130), ("Shivit (ukrop ko'kati)", 15), ("Limon", 10), ("O'simlik yog'i (kungaboqar/paxta)", 4)],
    ),
    _d(
        "bodring-pomidor-suzma", "Bodring, pomidor va suzma salati", "salat", ["tushlik", "kechki_ovqat"], 10,
        46, 3.4, 1.5, 4.6, 1.2, "porsiya", 200, 11000,
        synonyms=["suzma salat", "yozgi salat"], allergens=["sut"], seasonality="bahor_yoz", meat="none",
        ingredients=[("Bodring", 85), ("Pomidor", 75), ("Suzma (yog'sizroq)", 35), ("Shivit (ukrop ko'kati)", 5)],
    ),
    _d(
        "karam-bodring-salat", "Yangi karam va bodring salati", "salat", ["tushlik", "kechki_ovqat"], 10,
        44, 1.1, 2.0, 5.4, 2.0, "porsiya", 160, 7000,
        synonyms=["karam salat"], meat="none",
        ingredients=[("Karam", 105), ("Bodring", 45), ("Shivit (ukrop ko'kati)", 7), ("O'simlik yog'i (kungaboqar/paxta)", 3)],
    ),

    # --- Nonushta va sut mahsulotlari (37–43) ---
    _d(
        "sutli-guruch-botqa", "Sutli guruch bo'tqa", "nonushta", ["nonushta"], 25,
        106, 3.2, 2.2, 18.2, 0.4, "kosa", 280, 12000,
        synonyms=["shirguruch", "guruch botqa"], allergens=["sut"], meat="none",
        ingredients=[("Alanga guruch", 55), ("Sut (2.5%)", 200), ("Asal", 10)],
    ),
    _d(
        "suli-yormasi-botqasi", "Suli yormasi bo'tqasi", "nonushta", ["nonushta"], 15,
        118, 4.4, 2.6, 19.2, 2.8, "kosa", 280, 12000,
        synonyms=["suli botqa", "sulili nonushta"], allergens=["gluten", "sut"], meat="none",
        ingredients=[("Suli yormasi", 55), ("Sut (2.5%)", 150), ("O'rik (quritilgan/yangi)", 30)],
    ),
    _d(
        "qaynatma-tuxum-kokat", "Qaynatma tuxum va ko'katlar", "nonushta", ["nonushta", "tamaddi"], 12,
        112, 9.6, 7.6, 1.8, 0.6, "porsiya", 160, 9000,
        synonyms=["tuxum nonushta"], allergens=["tuxum"], meat="none",
        ingredients=[("Tuxum", 110), ("Bodring", 35), ("Shivit (ukrop ko'kati)", 15)],
    ),
    _d(
        "sabzavotli-omlet", "Sabzavotli omlet", "nonushta", ["nonushta"], 15,
        118, 8.8, 7.6, 3.2, 0.8, "porsiya", 200, 13000,
        synonyms=["quymoq", "sabzavotli quymoq"], allergens=["tuxum", "sut"], meat="none",
        ingredients=[("Tuxum", 120), ("Sut (2.5%)", 35), ("Pomidor", 30), ("Bulg'or qalampiri", 15)],
    ),
    _d(
        "tvorog-va-asal", "Tvorog, asal va o'rik", "nonushta", ["nonushta", "tamaddi"], 5,
        128, 12.6, 3.6, 11.2, 0.8, "porsiya", 180, 15000,
        synonyms=["tvorog nonushta"], allergens=["sut"], meat="none",
        ingredients=[("Tvorog (5%)", 130), ("O'rik (quritilgan/yangi)", 35), ("Asal", 15)],
    ),
    _d(
        "suzma-kokat", "Suzma va ko'katlar", "tamaddi", ["nonushta", "tamaddi"], 5,
        92, 10.6, 3.6, 4.2, 0.4, "porsiya", 150, 9000,
        synonyms=["suzma"], allergens=["sut"], meat="none",
        ingredients=[("Suzma (yog'sizroq)", 135), ("Shivit (ukrop ko'kati)", 15)],
    ),
    _d(
        "uy-qatigi", "Qatiq (uy qatig'i)", "ichimlik", ["nonushta", "tamaddi"], 5,
        55, 3.1, 2.5, 4.8, 0.0, "kosa", 200, 6000,
        synonyms=["qatiq"], allergens=["sut"], meat="none",
        ingredients=[("Qatiq (2.5%)", 200)],
    ),

    # --- Pishiriq, non va ichimliklar (44–48) ---
    _d(
        "tandir-somsa", "Tandir somsa (mol go'shtli)", "pishiriq", ["tushlik", "tamaddi"], 45,
        282, 10.8, 14.5, 27.2, 1.4, "dona", 140, 12000,
        synonyms=["somsa", "samsa", "tandir samsa"], allergens=["gluten"], meat="beef",
        ingredients=[("Bug'doy uni", 55), ("Mol go'shti (yog'siz)", 55), ("Piyoz", 25), ("O'simlik yog'i (kungaboqar/paxta)", 5)],
    ),
    _d(
        "kok-somsa", "Ko'k somsa (parhez)", "pishiriq", ["nonushta", "tamaddi"], 35,
        196, 5.8, 5.4, 30.5, 2.6, "dona", 120, 8000,
        synonyms=["ko'kat somsa", "kok samsa"], allergens=["gluten"], seasonality="bahor_yoz", meat="none",
        ingredients=[("Bug'doy uni", 55), ("Ismaloq va ko'katlar", 55), ("Piyoz", 10)],
    ),
    _d(
        "obi-non", "Obi non", "pishiriq", ["nonushta", "tushlik", "kechki_ovqat"], 40,
        258, 7.8, 1.4, 53.5, 2.5, "bo'lak", 100, 4000,
        synonyms=["non", "tandir non"], allergens=["gluten"], meat="none",
        ingredients=[("Bug'doy uni", 95), ("O'simlik yog'i (kungaboqar/paxta)", 5)],
    ),
    _d(
        "xorazm-patir-non", "Xorazmcha patir non", "pishiriq", ["nonushta", "tushlik"], 50,
        296, 7.4, 6.2, 52.0, 2.2, "bo'lak", 120, 6000,
        synonyms=["patir", "xorazm patir"], allergens=["gluten", "sut"], meat="none",
        ingredients=[("Bug'doy uni", 95), ("Sut (2.5%)", 18), ("O'simlik yog'i (kungaboqar/paxta)", 7)],
    ),
    _d(
        "ayron-sovuq", "Sovuq ayron", "ichimlik", ["tushlik", "tamaddi"], 5,
        34, 2.0, 1.5, 3.0, 0.1, "ml", 250, 5000,
        synonyms=["ayron"], allergens=["sut"], seasonality="bahor_yoz", meat="none",
        ingredients=[("Qatiq (2.5%)", 150), ("Shivit (ukrop ko'kati)", 5)],
    ),
    _d(
        "yong-oq-orik-gazak", "Yong'oq va quritilgan o'rik gazagi", "tamaddi", ["tamaddi", "nonushta"], 5,
        315, 7.6, 27.5, 12.2, 4.1, "porsiya", 60, 10000,
        synonyms=["yongoq gazak", "yongoq orik"], allergens=["yong'oq"], meat="none",
        ingredients=[("Yong'oq", 25), ("O'rik (quritilgan/yangi)", 35)],
    ),
    _d(
        "sabzavotli-parhez-shorva", "Sabzavotli parhez sho'rva", "shorva", ["tushlik", "kechki_ovqat"], 35,
        42, 1.3, 0.3, 8.8, 2.0, "kosa", 360, 12000,
        synonyms=["parhez shorva", "sabzavotli shorva"], meat="none",
        ingredients=[("Kartoshka", 90), ("Qovoq", 90), ("Sariq sabzi", 60), ("Karam", 70)],
    ),
    _d(
        "tovuq-va-qovoq-pyure", "Bug'langan tovuq va qovoq pyuresi", "asosiy_taom", ["tushlik", "kechki_ovqat"], 30,
        92, 10.6, 1.2, 9.2, 1.5, "porsiya", 320, 20000,
        synonyms=["tovuq pyure", "parhez pyure"], meat="chicken",
        ingredients=[("Tovuq ko'kragi", 150), ("Qovoq", 140), ("Kartoshka", 70)],
    ),
    _d(
        "tvorog-va-pishirilgan-olma", "Tvorog va pishirilgan olma", "nonushta", ["nonushta", "tamaddi"], 15,
        90, 9.4, 2.8, 7.4, 1.1, "porsiya", 240, 14000,
        synonyms=["tvorog olma", "pishirilgan olma"], allergens=["sut"], meat="none",
        ingredients=[("Tvorog (5%)", 140), ("Olma (pishirilgan/yangi)", 120)],
    ),
    _d(
        "goshtli-qaynatma-bulon", "Yog'li go'sht qaynatmasi (bulyon)", "shorva", ["tushlik", "kechki_ovqat"], 90,
        126, 8.5, 9.2, 3.0, 0.4, "kosa", 350, 26000,
        synonyms=["gosht qaynatmasi", "bulyon"], meat="lamb",
        ingredients=[("Qo'y go'shti", 130), ("Kartoshka", 80), ("Piyoz", 25)],
    ),
)


def seed_uzbek_catalog_and_demo_users(db: Session, settings: Settings | None = None) -> None:
    """Idempotently seed canonical Uzbek ingredients, 53 Uzbek dishes + variants, invites, and demo users."""
    cfg = settings or get_settings()
    # 1. Seed Ingredients
    existing_ingredients = {
        ing.name_normalized: ing for ing in db.scalars(select(Ingredient)).all()
    }
    for row in SEED_INGREDIENTS:
        norm = normalize_uzbek_latin(str(row["name_uz"]))
        img_url = ingredient_image_url(norm, cfg.public_base_url)
        if norm in existing_ingredients:
            existing_ing = existing_ingredients[norm]
            if not existing_ing.image_url or existing_ing.image_url.endswith(".png"):
                existing_ing.image_url = img_url
            continue
        ing = Ingredient(
            name_uz=str(row["name_uz"]),
            name_normalized=norm,
            kcal_per_100g=float(row["kcal"]),
            protein_per_100g=float(row["p"]),
            fat_per_100g=float(row["f"]),
            carbs_per_100g=float(row["c"]),
            fiber_per_100g=float(row["fib"]),
            allergen_tag=row.get("allergen"),  # type: ignore[arg-type]
            is_locally_available=True,
            seasonality_tag=str(row.get("seasonality", "yil_boyi")),
            estimated_price_per_kg_uzs=int(row["price"]),
            image_url=img_url,
        )
        db.add(ing)
        db.flush()
        existing_ingredients[norm] = ing

    # 2. Seed Dishes + Home/Restaurant Variants + DishIngredients
    existing_dishes = {d.slug: d for d in db.scalars(select(Dish)).all()}
    for item in SEED_DISHES:
        slug = str(item["slug"])
        d_img_url = dish_image_url(slug, cfg.public_base_url)
        if slug in existing_dishes:
            existing_dish = existing_dishes[slug]
            if not existing_dish.image_url or existing_dish.image_url.endswith(".png"):
                existing_dish.image_url = d_img_url
            continue
        name_uz = str(item["name_uz"])
        synonyms = list(item["synonyms"])  # type: ignore[arg-type]
        search_blob = " ".join([name_uz, *synonyms, str(item["category"])])

        kcal = float(item["kcal_per_100g"])
        p = float(item["protein_g_per_100g"])
        f = float(item["fat_g_per_100g"])
        c = float(item["carbs_g_per_100g"])
        fib = float(item["fiber_g_per_100g"])
        unit = str(item["default_portion_unit"])
        portion_g = int(item["default_portion_g"])
        cost_uzs = int(item["estimated_cost_uzs"])
        meat = str(item["meat"])

        dish = Dish(
            slug=slug,
            name_uz=name_uz,
            name_normalized=normalize_uzbek_latin(name_uz),
            synonyms=synonyms,
            search_text_normalized=normalize_uzbek_latin(search_blob),
            category=str(item["category"]),
            meal_slots=list(item["meal_slots"]),  # type: ignore[arg-type]
            prep_time_min=int(item["prep_time_min"]),
            description_uz=f"{name_uz} — an'anaviy o'zbek taomi (metrik standart).",
            kcal_per_100g=kcal,
            protein_g_per_100g=p,
            fat_g_per_100g=f,
            carbs_g_per_100g=c,
            fiber_g_per_100g=fib,
            default_portion_unit=unit,
            default_portion_g=portion_g,
            recipe_steps_uz=list(item["steps"]),  # type: ignore[arg-type]
            allergens=list(item["allergens"]),  # type: ignore[arg-type]
            seasonality_tag=str(item["seasonality_tag"]),
            local_availability="har_yerda",
            estimated_cost_uzs=cost_uzs,
            image_url=d_img_url,
            verified_by_dietitian=True,
        )
        db.add(dish)
        db.flush()

        # Home variant (leaner, home-cooked)
        home_f = float(item["home_factor"])
        db.add(
            DishVariant(
                dish_id=dish.id,
                name_uz=f"{name_uz} (uy sharoitida)",
                context_type="home",
                fat_profile="lean" if home_f < 0.95 else "standard",
                meat_type=meat,
                portion_unit=unit,
                portion_weight_g=portion_g,
                kcal_per_100g=round(kcal * home_f, 1),
                protein_g_per_100g=round(p, 1),
                fat_g_per_100g=round(f * max(0.6, home_f - 0.1), 1),
                carbs_g_per_100g=round(c, 1),
                fiber_g_per_100g=round(fib, 1),
                estimated_price_uzs=max(2000, int(cost_uzs * 0.75)),
            )
        )

        # Restaurant / choyxona variant
        rest_f = float(item["rest_factor"])
        db.add(
            DishVariant(
                dish_id=dish.id,
                name_uz=f"{name_uz} (restoran / choyxona)",
                context_type="restaurant",
                fat_profile="rich" if rest_f > 1.05 else "standard",
                meat_type=meat,
                portion_unit=unit,
                portion_weight_g=portion_g,
                kcal_per_100g=round(kcal * rest_f, 1),
                protein_g_per_100g=round(p, 1),
                fat_g_per_100g=round(f * rest_f, 1),
                carbs_g_per_100g=round(c, 1),
                fiber_g_per_100g=round(fib, 1),
                estimated_price_uzs=cost_uzs,
            )
        )

        for ing_name, weight_g in item["ingredients"]:  # type: ignore[attr-defined]
            ing_obj = existing_ingredients.get(normalize_uzbek_latin(ing_name))
            db.add(
                DishIngredient(
                    dish_id=dish.id,
                    ingredient_id=ing_obj.id if ing_obj else None,
                    ingredient_name_uz=ing_name,
                    weight_g=float(weight_g),
                )
            )

    # 3. Seed Pilot Invite Codes
    for code, max_uses, note in (
        ("URGANCH-PILOT-01", 400, "Urganch yopiq beta taklif kodi"),
        ("XORAZM-VIP", 100, "Xorazm hamkorlar uchun taklif kodi"),
    ):
        if db.scalar(select(InviteCode).where(InviteCode.code == code)) is None:
            db.add(InviteCode(code=code, max_uses=max_uses, is_active=True, note=note))

    # 4. Seed Demo Accounts (idempotent, aligned with settings.demo_password)
    demo_users = (
        ("+998900000001", "admin@nutriai.uz", "Nutri AI Admin", UserRole.ADMIN, SubscriptionTier.PREMIUM),
        ("+998900000002", "free@nutriai.uz", "Aziza Rahmonova", UserRole.B2C, SubscriptionTier.FREE),
        ("+998900000003", "premium@nutriai.uz", "Sardor Bekchanov", UserRole.B2C, SubscriptionTier.PREMIUM),
        ("+998900000008", "nightshift@nutriai.uz", "Timur (Tungi smena)", UserRole.B2C, SubscriptionTier.FREE),
        ("+998900000009", "conflict@nutriai.uz", "Madina (Shifokor ko'rigi)", UserRole.B2C, SubscriptionTier.FREE),
    )
    for phone, email, full_name, role, tier in demo_users:
        existing_user = db.scalar(select(User).where(User.phone_e164 == phone))
        if existing_user is None:
            db.add(
                User(
                    phone_e164=phone,
                    email=email,
                    full_name=full_name,
                    password_hash=hash_secret_value(cfg.demo_password),
                    role=role.value,
                    subscription_tier=tier.value,
                    is_active=True,
                )
            )
        else:
            if existing_user.full_name in {"Aziza (Bepul)", "Sardor (Premium)"}:
                existing_user.full_name = full_name
            if not existing_user.password_hash or not verify_secret_value(
                cfg.demo_password, existing_user.password_hash
            ):
                existing_user.password_hash = hash_secret_value(cfg.demo_password)

    db.commit()
