from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.diet import (
    DietTable,
    DietTableSlotRule,
    MedicalConditionCatalog,
    OnboardingProfile,
)
from app.db.models.dish import Dish, Ingredient
from app.db.models.profile import UserProfile

CONDITIONS = [
    ("peptic_ulcer", "Oshqozon yoki 12 barmoq ichak yarasi", "gastro", 1, 95),
    ("gastritis_high_acid", "Gastrit (kislotalilik yuqori)", "gastro", 1, 92),
    ("gastritis_low_acid", "Gastrit (kislotalilik past)", "gastro", 2, 78),
    ("chronic_colitis", "Surunkali kolit / enterit", "gastro", 2, 76),
    ("constipation", "Surunkali ich qotishi", "gastro", 3, 70),
    ("diarrhea_colitis", "Ich ketishi / o'tkir enterokolit", "gastro", 4, 86),
    ("liver_gallbladder", "Jigar, o't pufagi yoki oshqozon osti bezi kasalligi", "hepatobiliar", 5, 85),
    ("gout_uric_acid", "Podagra / siydik kislotasi yuqori", "metabolik", 6, 85),
    ("kidney_stones_urate", "Uratli buyrak toshlari", "nefrologiya", 6, 84),
    ("kidney_disease", "Surunkali buyrak kasalligi / nefrit", "nefrologiya", 7, 90),
    ("obesity", "Semizlik / vazn ortiqcha", "metabolik", 8, 58),
    ("diabetes", "Qandli diabet / prediabet", "endokrin", 9, 94),
    ("cardiovascular", "Yurak-qon tomir kasalligi / gipertoniya", "kardio", 10, 90),
    ("underweight_recovery", "Kam vazn, tuberkulyoz yoki operatsiyadan tiklanish", "tiklanish", 11, 84),
    ("nervous_system", "Asab tizimi funksional buzilishi / stress", "nevrologiya", 12, 68),
    ("acute_infection", "O'tkir infeksion / isitmali kasallik", "infeksiya", 13, 88),
    ("phosphaturia", "Fosfaturiya / ishqoriy siydik toshlari", "nefrologiya", 14, 80),
    ("none", "Hech qanday kasallik yo'q", "umumiy", 15, 5),
]

TABLES = [
    {
        "id": 1, "code": "stol_1", "title_uz": "Oshqozon yarasi va yuqori kislotali gastrit",
        "summary_uz": "Oshqozon shilliq qavatini himoya qiluvchi yumshoq, iliq va kam tirnaydigan ratsion.",
        "indications_uz": "Oshqozon yoki 12 barmoq ichak yarasi, kislotalilik yuqori gastrit.",
        "allowed_uz": "Suyuq bo'tqalar, bug'da pishirilgan tovuq va baliq, tuxum oqi, sabzavot pyuresi, kam yog'li sut mahsulotlari.",
        "avoid_uz": "Achchiq, qovurilgan, dudlangan taomlar, kuchli choy, qahva, gazli ichimliklar, xom sabzavot.",
        "sample_menu_uz": "Nonushta: sutli guruch bo'tqasi. Tushlik: bug'da tovuq va sabzavot pyuresi. Kechki: bug'da baliq va kartoshka pyuresi.",
        "allowed_methods": ["qaynatilgan", "bug'da", "pyure", "dimlangan"], "banned_methods": ["qovurilgan", "dudlangan", "gril"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 25, "fiber_target_g": 18, "meal_count": 5,
        "allow": ["Sut (2.5%)", "Suli yormasi", "Alanga guruch", "Tuxum", "Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Kartoshka", "Qovoq", "Qatiq (2.5%)", "Suzma (yog'sizroq)"],
        "avoid": ["Qovurilgan taomlar", "Achchiq ziravorlar", "Kuchli choy", "Qahva", "Gazlangan shirin ichimliklar", "Dudlangan go'sht"],
        "limit": ["Asal", "O'simlik yog'i (kungaboqar/paxta)"],
    },
    {
        "id": 2, "code": "stol_2", "title_uz": "Past kislotali gastrit va surunkali kolit",
        "summary_uz": "Oshqozon shirasini yumshoq rag'batlantiradigan, hazm qilishni yengillashtiruvchi ratsion.",
        "indications_uz": "Kislotalilik pasaygan gastrit, surunkali kolit/enterit.",
        "allowed_uz": "Qaynatilgan go'sht va baliq, sabzavotli sho'rvalar, tvorog, kefir, tuxum, yumshoq pishloq.",
        "avoid_uz": "Juda yog'li va qovurilgan taomlar, dudlangan mahsulotlar, achchiq ziravorlar, yangi pishiriqlar.",
        "sample_menu_uz": "Nonushta: tvorog va banan. Tushlik: sabzavotli sho'rva va qaynatilgan tovuq. Kechki: bug'da baliq va grechka.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan"], "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 30, "fiber_target_g": 22, "meal_count": 5,
        "allow": ["Tvorog (5%)", "Qatiq (2.5%)", "Tuxum", "Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Grechka (qora bug'doy)", "Kartoshka", "Qovoq", "Sariq sabzi", "Sut (2.5%)"],
        "avoid": ["Qovurilgan taomlar", "Dudlangan go'sht", "Achchiq ziravorlar", "Kuchli choy", "Gazlangan shirin ichimliklar"],
        "limit": ["Asal", "O'simlik yog'i (kungaboqar/paxta)"],
    },
    {
        "id": 3, "code": "stol_3", "title_uz": "Surunkali ich qotishi",
        "summary_uz": "Tolaga boy, ichak harakatini yaxshilaydigan va ko'p suyuqlik talab qiladigan ratsion.",
        "indications_uz": "Surunkali ich qotishi, ichak harakati sustligi.",
        "allowed_uz": "Butun don non, grechka, suli, sabzavot va mevalar, o'rik, olxo'ri, kefir, o'simlik yog'i.",
        "avoid_uz": "Oq non, shirinliklar, qovurilgan va juda yog'li taomlar, kam suyuqlik.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi va olma. Tushlik: grechka, sabzavotli salat va qaynatilgan go'sht. Kechki: qatiq va sabzavot.",
        "allowed_methods": ["qaynatilgan", "bug'da", "xom sabzavot"], "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2200, "sugar_limit_g": 35, "fiber_target_g": 35, "meal_count": 4,
        "allow": ["Suli yormasi", "Grechka (qora bug'doy)", "Qatiq (2.5%)", "Tvorog (5%)", "O'rik (quritilgan/yangi)", "Pomidor", "Bodring", "Karam", "Qovoq", "Mosh", "Limon", "O'simlik yog'i (kungaboqar/paxta)"],
        "avoid": ["Shirinliklar", "Qovurilgan taomlar", "Oq non va pishiriqlar", "Gazlangan shirin ichimliklar"],
        "limit": ["Asal", "Qahva"],
    },
    {
        "id": 4, "code": "stol_4", "title_uz": "Ich ketishi va o'tkir ichak kasalliklari",
        "summary_uz": "Ichakni tinchlantiruvchi, kam tolali va yumshoq taomlardan iborat ratsion.",
        "indications_uz": "O'tkir enterokolit, ich ketishi, ichak infeksiyasidan tiklanish.",
        "allowed_uz": "Guruch bo'tqasi, suvda qaynatilgan tovuq, tuxum, oq non, pishirilgan olma, kam yog'li qatiq.",
        "avoid_uz": "Yog'li, achchiq va qovurilgan taomlar, sut, xom sabzavot, meva sharbatlari, dudlangan mahsulotlar.",
        "sample_menu_uz": "Nonushta: guruch bo'tqasi. Tushlik: suvda tovuq va oq non. Kechki: pishirilgan olma va qatiq.",
        "allowed_methods": ["qaynatilgan", "bug'da", "pyure"], "banned_methods": ["qovurilgan", "dudlangan", "xom"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 20, "fiber_target_g": 12, "meal_count": 5,
        "allow": ["Alanga guruch", "Lazer guruch", "Tovuq ko'kragi", "Tuxum", "Qatiq (2.5%)", "Suzma (yog'sizroq)", "Kartoshka", "Sariq sabzi", "Qovoq"],
        "avoid": ["Yog'li taomlar", "Achchiq ziravorlar", "Qovurilgan taomlar", "Sut (2.5%)", "Xom sabzavot", "Gazlangan shirin ichimliklar"],
        "limit": ["Asal"],
    },
    {
        "id": 5, "code": "stol_5", "title_uz": "Jigar, o't pufagi va oshqozon osti bezi",
        "summary_uz": "Jigar va o't yo'llarini ortiqcha yuklamaydigan, kam yog'li va pishirilgan ratsion.",
        "indications_uz": "Surunkali gepatit, xoletsistit, o't pufagi kasalliklari, pankreatit (shifokor nazoratida).",
        "allowed_uz": "Sabzavotli sho'rvalar, yog'siz go'sht va baliq, tvorog, sutli bo'tqalar, pishirilgan sabzavotlar.",
        "avoid_uz": "Qovurilgan, yog'li, achchiq taomlar, jigar va buyrak mahsulotlari, tuxum sarig'i (cheklangan).",
        "sample_menu_uz": "Nonushta: sutli grechka. Tushlik: sabzavotli sho'rva va bug'da tovuq. Kechki: tvorog va pishirilgan olma.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "pishirilgan"], "banned_methods": ["qovurilgan", "dudlangan", "gril"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 25, "fiber_target_g": 25, "meal_count": 5,
        "allow": ["Grechka (qora bug'doy)", "Suli yormasi", "Tvorog (5%)", "Suzma (yog'sizroq)", "Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Kartoshka", "Qovoq", "Sariq sabzi", "Qizil sabzi", "Karam"],
        "avoid": ["Qovurilgan taomlar", "Yog'li go'sht", "Achchiq ziravorlar", "Dudlangan mahsulotlar", "Alkogol", "Gazlangan shirin ichimliklar"],
        "limit": ["Tuxum", "O'simlik yog'i (kungaboqar/paxta)"],
    },
    {
        "id": 6, "code": "stol_6", "title_uz": "Podagra va uratli buyrak toshlari",
        "summary_uz": "Purinni kamaytiruvchi, siydikni ishqorlashtiruvchi va ko'p suyuqlik talab qiladigan ratsion.",
        "indications_uz": "Podagra, siydik kislotasi yuqori, uratli buyrak toshlari.",
        "allowed_uz": "Sabzavotlar, mevalar, sut mahsulotlari, don mahsulotlari, ko'p suv (2–2,5 l).",
        "avoid_uz": "Go'sht qaynatmasi, jigar, buyrak, dudlangan va konservalangan mahsulotlar, achchiq ziravorlar, alkogol.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi va sut. Tushlik: sabzavotli sho'rva va kartoshka. Kechki: tvorog va mevalar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "xom sabzavot"], "banned_methods": ["qovurilgan", "dudlangan", "qaynatma"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 25, "fiber_target_g": 28, "meal_count": 5,
        "allow": ["Suli yormasi", "Grechka (qora bug'doy)", "Sut (2.5%)", "Qatiq (2.5%)", "Tvorog (5%)", "Kartoshka", "Pomidor", "Bodring", "Qovoq", "Karam", "Limon"],
        "avoid": ["Go'sht qaynatmasi", "Jigar va buyrak", "Dudlangan mahsulotlar", "Konservalangan mahsulotlar", "Alkogol", "Gazlangan shirin ichimliklar"],
        "limit": ["Tovuq ko'kragi", "Baliq (sudak/laqqa)"],
    },
    {
        "id": 7, "code": "stol_7", "title_uz": "Surunkali buyrak kasalligi",
        "summary_uz": "Buyrak faoliyatini qo'llab-quvvatlovchi, tuzni cheklaydigan yumshoq ratsion.",
        "indications_uz": "Surunkali nefrit, pielonefrit, buyrak kasalligi (yetishmovchiliksiz).",
        "allowed_uz": "Yog'siz go'sht va baliq (o'lchovli), tvorog, sabzavot va mevalar, guruch, grechka, kam tuzli non.",
        "avoid_uz": "Juda sho'r, dudlangan, konservalangan va achchiq taomlar, ko'p miqdorda go'sht, gazli ichimliklar.",
        "sample_menu_uz": "Nonushta: tvorog va pishirilgan olma. Tushlik: grechka va qaynatilgan tovuq. Kechki: sabzavotli salat va baliq.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan"], "banned_methods": ["qovurilgan", "dudlangan", "sho'r"],
        "sodium_limit_mg": 1500, "sugar_limit_g": 25, "fiber_target_g": 22, "meal_count": 4,
        "allow": ["Alanga guruch", "Grechka (qora bug'doy)", "Tvorog (5%)", "Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Kartoshka", "Qovoq", "Karam", "Sariq sabzi", "Limon"],
        "avoid": ["Juda sho'r taomlar", "Dudlangan mahsulotlar", "Konservalangan mahsulotlar", "Achchiq ziravorlar", "Gazlangan ichimliklar"],
        "limit": ["Tuxum", "O'simlik yog'i (kungaboqar/paxta)", "Tvorog (5%)"],
    },
    {
        "id": 8, "code": "stol_8", "title_uz": "Semizlik va vazn kamaytirish",
        "summary_uz": "Kaloriya kamaytirilgan, oqsil yetarli va tolaga boy ratsion.",
        "indications_uz": "Semizlik, ortiqcha vazn, vazn kamaytirish maqsadi.",
        "allowed_uz": "Yog'siz go'sht va baliq, tuxum, sabzavotlar, ko'k mevalar, butun don mahsulotlari, kam yog'li sut mahsulotlari.",
        "avoid_uz": "Shirinliklar, gazli va shirin ichimliklar, qovurilgan taomlar, tez ovqat, oq non.",
        "sample_menu_uz": "Nonushta: tuxum va sabzavotli salat. Tushlik: bug'da tovuq va grechka. Kechki: baliq va bug'langan sabzavotlar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "gril", "xom sabzavot"], "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 15, "fiber_target_g": 30, "meal_count": 4,
        "allow": ["Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Tuxum", "Tvorog (5%)", "Qatiq (2.5%)", "Grechka (qora bug'doy)", "Suli yormasi", "Pomidor", "Bodring", "Karam", "Bulg'or qalampiri", "Qovoq", "Bodring"],
        "avoid": ["Shirinliklar", "Gazlangan shirin ichimliklar", "Qovurilgan taomlar", "Tez ovqat", "Oq non va pishiriqlar"],
        "limit": ["O'simlik yog'i (kungaboqar/paxta)", "Asal", "O'rik (quritilgan/yangi)"],
    },
    {
        "id": 9, "code": "stol_9", "title_uz": "Qandli diabet va prediabet",
        "summary_uz": "Qondagi shakarni barqaror ushlab turuvchi, sekin hazm bo'ladigan uglevodlarga asoslangan ratsion.",
        "indications_uz": "2-tur qandli diabet, insulin qarshiligi, prediabet.",
        "allowed_uz": "Sabzavotlar, butun don mahsulotlari, yog'siz go'sht va baliq, tuxum, kam shirin mevalar.",
        "avoid_uz": "Shakar, shirinliklar, shirin ichimliklar, oq non, pishiriqlar, qovurilgan taomlar.",
        "sample_menu_uz": "Nonushta: tvorog va kam shirin meva. Tushlik: bug'da tovuq, grechka va salat. Kechki: baliq va sabzavotlar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "gril", "xom sabzavot"], "banned_methods": ["qovurilgan", "dudlangan", "shirin"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 10, "fiber_target_g": 30, "meal_count": 5,
        "allow": ["Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Tuxum", "Tvorog (5%)", "Qatiq (2.5%)", "Grechka (qora bug'doy)", "Suli yormasi", "Mosh", "Pomidor", "Bodring", "Karam", "Qovoq", "Limon"],
        "avoid": ["Shakar va shirinliklar", "Shirin ichimliklar", "Oq non va pishiriqlar", "Qovurilgan taomlar", "Asal"],
        "limit": ["O'rik (quritilgan/yangi)", "Kartoshka"],
    },
    {
        "id": 10, "code": "stol_10", "title_uz": "Yurak-qon tomir kasalliklari va gipertoniya",
        "summary_uz": "Tuz, to'yingan yog' va xolesterinni kamaytiruvchi, yurak uchun foydali ratsion.",
        "indications_uz": "Gipertoniya, yurak ishemik kasalligi, ateroskleroz, yurak yetishmovchiligi.",
        "allowed_uz": "Sabzavot va mevalar, yog'siz baliq, tovuq, dukkaklilar, o'simlik yog'i, butun don mahsulotlari.",
        "avoid_uz": "Tuz, dudlangan va yog'li go'sht, sariyog', qovurilgan taomlar, shirinliklar.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi va olma. Tushlik: bug'da baliq va sabzavotli salat. Kechki: dukkakli sho'rva.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "xom sabzavot"], "banned_methods": ["qovurilgan", "dudlangan", "sho'r"],
        "sodium_limit_mg": 1500, "sugar_limit_g": 20, "fiber_target_g": 30, "meal_count": 4,
        "allow": ["Suli yormasi", "Grechka (qora bug'doy)", "Mosh", "Noxat", "Baliq (sudak/laqqa)", "Tovuq ko'kragi", "Pomidor", "Bodring", "Karam", "Qovoq", "Bulg'or qalampiri", "Zig'ir yog'i"],
        "avoid": ["Juda sho'r taomlar", "Dudlangan va yog'li go'sht", "Qovurilgan taomlar", "Shirinliklar", "Gazlangan shirin ichimliklar"],
        "limit": ["Tuxum", "O'rik (quritilgan/yangi)"],
    },
    {
        "id": 11, "code": "stol_11", "title_uz": "Kam vazn, tuberkulyoz va tiklanish davri",
        "summary_uz": "Energiya va oqsilga boy, to'yimli va yengil hazm bo'ladigan ratsion.",
        "indications_uz": "Kam vazn, tuberkulyoz, og'ir kasallik yoki operatsiyadan tiklanish.",
        "allowed_uz": "Yog'siz go'sht va baliq, tuxum, sut mahsulotlari, don mahsulotlari, pishirilgan sabzavotlar, mevalar.",
        "avoid_uz": "Juda yog'li va qovurilgan taomlar, gazli ichimliklar, achchiq ziravorlar.",
        "sample_menu_uz": "Nonushta: tuxum va sutli bo'tqa. Tushlik: tovuq, grechka va sabzavot. Kechki: tvorog va meva.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "pishirilgan"], "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2200, "sugar_limit_g": 35, "fiber_target_g": 25, "meal_count": 5,
        "allow": ["Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Tuxum", "Sut (2.5%)", "Tvorog (5%)", "Qatiq (2.5%)", "Grechka (qora bug'doy)", "Suli yormasi", "Kartoshka", "Qovoq", "Sariq sabzi", "O'rik (quritilgan/yangi)"],
        "avoid": ["Juda yog'li taomlar", "Qovurilgan taomlar", "Gazlangan shirin ichimliklar", "Achchiq ziravorlar"],
        "limit": ["Asal", "O'simlik yog'i (kungaboqar/paxta)"],
    },
    {
        "id": 12, "code": "stol_12", "title_uz": "Asab tizimi funksional buzilishlari",
        "summary_uz": "Magniyga boy, tinchlantiruvchi va uyquni yaxshilovchi ratsion.",
        "indications_uz": "Surunkali stress, asab tizimi kasalliklari, uyqu buzilishi.",
        "allowed_uz": "Grechka, suli, yong'oq (o'lchovli), banan, sabzavotlar, sut mahsulotlari, baliq.",
        "avoid_uz": "Kuchli choy va qahva, energetik ichimliklar, alkogol, achchiq va qovurilgan taomlar.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi va sut. Tushlik: grechka va bug'da baliq. Kechki: tvorog va sabzavotlar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "pishirilgan"], "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 25, "fiber_target_g": 28, "meal_count": 4,
        "allow": ["Grechka (qora bug'doy)", "Suli yormasi", "Sut (2.5%)", "Qatiq (2.5%)", "Tvorog (5%)", "Baliq (sudak/laqqa)", "Tovuq ko'kragi", "Kartoshka", "Qovoq", "Karam", "O'rik (quritilgan/yangi)"],
        "avoid": ["Kuchli choy", "Qahva", "Energetik ichimliklar", "Alkogol", "Achchiq va qovurilgan taomlar", "Shirinliklar"],
        "limit": ["Asal", "Tuxum"],
    },
    {
        "id": 13, "code": "stol_13", "title_uz": "O'tkir infeksion va isitmali kasalliklar",
        "summary_uz": "Istmani tushiruvchi, suyuqlik va yengil hazm bo'ladigan oziq-ovqatga boy ratsion.",
        "indications_uz": "O'tkir infeksion kasalliklar, isitma, tiklanish davri.",
        "allowed_uz": "Suyuq bo'tqalar, sabzavotli sho'rvalar, qaynatilgan tovuq, kompot, meva pyuresi, ko'p suv.",
        "avoid_uz": "Yog'li, qovurilgan, dudlangan taomlar, achchiq ziravorlar, gazli ichimliklar, alkogol.",
        "sample_menu_uz": "Nonushta: guruch bo'tqasi. Tushlik: tovuqli sabzavotli sho'rva. Kechki: sabzavot pyuresi va kompot.",
        "allowed_methods": ["qaynatilgan", "bug'da", "pyure", "suyuq"], "banned_methods": ["qovurilgan", "dudlangan", "yog'li"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 25, "fiber_target_g": 18, "meal_count": 5,
        "allow": ["Alanga guruch", "Lazer guruch", "Tovuq ko'kragi", "Kartoshka", "Sariq sabzi", "Qovoq", "Qatiq (2.5%)", "Suzma (yog'sizroq)", "O'rik (quritilgan/yangi)", "Limon"],
        "avoid": ["Yog'li taomlar", "Qovurilgan taomlar", "Dudlangan taomlar", "Achchiq ziravorlar", "Gazlangan ichimliklar", "Alkogol"],
        "limit": ["Asal", "Sut (2.5%)"],
    },
    {
        "id": 14, "code": "stol_14", "title_uz": "Fosfaturiya va ishqoriy siydik toshlari",
        "summary_uz": "Siydik tarkibini yaxshilaydigan, ko'p suyuqlik talab qiladigan va tosh hosil qiluvchi mahsulotlarni cheklaydigan ratsion.",
        "indications_uz": "Fosfaturiya, ishqoriy siydik toshlari, siydik tarkibi buzilishi.",
        "allowed_uz": "Go'sht va baliq (o'lchovli), tuxum, don mahsulotlari, qatiq, mevalar, ko'p suv (2–2,5 l).",
        "avoid_uz": "Sutni ko'p iste'mol qilish, sho'r va dudlangan taomlar, gazlangan suv, ishqoriy mineral suvlar.",
        "sample_menu_uz": "Nonushta: tuxum va grechka. Tushlik: qaynatilgan tovuq va guruch. Kechki: baliq va sabzavotlar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan"], "banned_methods": ["qovurilgan", "dudlangan", "sho'r"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 25, "fiber_target_g": 24, "meal_count": 4,
        "allow": ["Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Tuxum", "Grechka (qora bug'doy)", "Alanga guruch", "Suli yormasi", "Qatiq (2.5%)", "Pomidor", "Bodring", "Kartoshka", "Qovoq", "Limon"],
        "avoid": ["Juda sho'r taomlar", "Dudlangan mahsulotlar", "Gazlangan ichimliklar", "Mineral suvlar", "Qovurilgan taomlar"],
        "limit": ["Sut (2.5%)", "Tvorog (5%)"],
    },
    {
        "id": 15, "code": "stol_15", "title_uz": "Umumiy sog'lom va muvozanatli ratsion",
        "summary_uz": "Maxsus cheklovlarsiz, sog'lom va muvozanatli ovqatlanish uchun umumiy ratsion.",
        "indications_uz": "Salomatlikni saqlash, sog'lom turmush tarzi, maxsus parhez talab qilinmagan holatlar.",
        "allowed_uz": "Sabzavot va mevalar, to'liq don mahsulotlari, yog'siz oqsil manbalari, sut mahsulotlari, sog'lom yog'lar.",
        "avoid_uz": "Shirinliklar va gazli ichimliklarni haddan ortiq iste'mol qilish, qovurilgan taomlar, alkogol.",
        "sample_menu_uz": "Nonushta: tvorog va meva. Tushlik: tovuq, grechka va salat. Kechki: baliq va bug'langan sabzavotlar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "xom sabzavot", "gril"], "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2300, "sugar_limit_g": 35, "fiber_target_g": 28, "meal_count": 4,
        "allow": ["Suli yormasi", "Grechka (qora bug'doy)", "Tovuq ko'kragi", "Baliq (sudak/laqqa)", "Tuxum", "Tvorog (5%)", "Qatiq (2.5%)", "Pomidor", "Bodring", "Karam", "Qovoq", "Kartoshka", "Mosh", "O'rik (quritilgan/yangi)", "Limon"],
        "avoid": ["Shirinliklar", "Gazlangan shirin ichimliklar", "Qovurilgan taomlar", "Alkogol", "Dudlangan mahsulotlar"],
        "limit": ["Asal", "O'simlik yog'i (kungaboqar/paxta)"],
    },
]

ALLERGEN_MAP = {
    "Sut": ["sut", "laktoza"], "Qatiq": ["sut", "laktoza"], "Tvorog": ["sut", "laktoza"], "Suzma": ["sut", "laktoza"],
    "Tuxum": ["tuxum"], "Bug'doy": ["gluten"], "Suli": ["gluten"], "Baliq": ["baliq"], "Noxat": ["dukkak"], "Mosh": ["dukkak"], "Asal": ["asal"],
}


def _tags_for(name: str) -> list[str]:
    tags: list[str] = []
    for key, values in ALLERGEN_MAP.items():
        if key.lower() in name.lower():
            for value in values:
                if value not in tags:
                    tags.append(value)
    return tags


def _portion_for(name: str) -> float:
    lower = name.lower()
    if any(word in lower for word in ("yog'", "asal")):
        return 15.0
    if "tuxum" in lower or "o'rik" in lower:
        return 100.0 if "tuxum" in lower else 40.0
    if any(word in lower for word in ("go'sht", "tovuq", "baliq")):
        return 150.0
    if any(word in lower for word in ("sut", "qatiq", "tvorog", "suzma")):
        return 200.0
    if any(word in lower for word in ("guruch", "grechka", "suli", "yorma")):
        return 150.0
    return 200.0


def _slots_for(name: str, avoid: bool = False) -> list[str]:
    if avoid:
        return ["breakfast", "lunch", "supper", "snack"]
    lower = name.lower()
    if any(word in lower for word in ("sut", "qatiq", "tvorog", "suzma", "tuxum", "suli", "yorma", "asal", "o'rik")):
        return ["breakfast", "snack"]
    if any(word in lower for word in ("go'sht", "tovuq", "baliq", "guruch", "grechka", "kartoshka", "qovoq", "sabzi", "karam", "mosh", "noxat")):
        return ["lunch", "supper"]
    return ["lunch", "supper", "snack"]


def seed_diet_tables(db: Session) -> None:
    """Idempotently seed 15 Pevzner tables, condition catalog and slot rules."""
    for slug, name_uz, category, table_id, weight in CONDITIONS:
        existing = db.scalar(
            select(MedicalConditionCatalog).where(MedicalConditionCatalog.slug == slug)
        )
        if existing is None:
            db.add(
                MedicalConditionCatalog(
                    slug=slug,
                    name_uz=name_uz,
                    category=category,
                    default_diet_table_id=table_id,
                    priority_weight=weight,
                )
            )

    for config in TABLES:
        table = db.get(DietTable, config["id"])
        if table is None:
            table = DietTable(
                id=config["id"],
                code=config["code"],
                title_uz=config["title_uz"],
                summary_uz=config["summary_uz"],
                indications_uz=config["indications_uz"],
                allowed_uz=config["allowed_uz"],
                avoid_uz=config["avoid_uz"],
                sample_menu_uz=config["sample_menu_uz"],
                allowed_methods=config["allowed_methods"],
                banned_methods=config["banned_methods"],
                sodium_limit_mg=config["sodium_limit_mg"],
                sugar_limit_g=config["sugar_limit_g"],
                fiber_target_g=config["fiber_target_g"],
                recommended_meal_count=config["meal_count"],
                clinical_notes_uz="Klinik tekshiruv kutilmoqda. Individual holatda shifokor tavsiyasi ustuvor.",
                verified_by_dietitian=False,
                review_status="pending_medical_review",
            )
            db.add(table)
            db.flush()
        existing_rules = db.scalar(
            select(DietTableSlotRule.id)
            .where(DietTableSlotRule.diet_table_id == config["id"])
            .limit(1)
        )
        if existing_rules is not None:
            continue

        def add_rule(
            name: str,
            rule_type: str,
            meal_slots: list[str],
            reason_uz: str,
            method: str | None = None,
        ) -> None:
            dish = db.scalar(select(Dish).where(Dish.name_uz == name))
            ingredient = db.scalar(select(Ingredient).where(Ingredient.name_uz == name))
            portion = _portion_for(name)
            kcal = protein = fat = carbs = 0.0
            if dish is not None:
                factor = portion / 100.0
                kcal = round(dish.kcal_per_100g * factor, 1)
                protein = round(dish.protein_g_per_100g * factor, 1)
                fat = round(dish.fat_g_per_100g * factor, 1)
                carbs = round(dish.carbs_g_per_100g * factor, 1)
            elif ingredient is not None:
                factor = portion / 100.0
                kcal = round(ingredient.kcal_per_100g * factor, 1)
                protein = round(ingredient.protein_per_100g * factor, 1)
                fat = round(ingredient.fat_per_100g * factor, 1)
                carbs = round(ingredient.carbs_per_100g * factor, 1)
            tags = _tags_for(name)
            if ingredient is not None and ingredient.allergen_tag:
                tags.append(ingredient.allergen_tag)
            if dish is not None:
                for allergen in dish.allergens:
                    if allergen not in tags:
                        tags.append(allergen)
            for slot in meal_slots:
                db.add(
                    DietTableSlotRule(
                        diet_table_id=config["id"],
                        meal_slot=slot,
                        rule_type=rule_type,
                        food_name_uz=name,
                        dish_id=dish.id if dish else None,
                        ingredient_id=ingredient.id if ingredient else None,
                        portion_g=portion,
                        portion_unit="g",
                        kcal=kcal,
                        protein_g=protein,
                        fat_g=fat,
                        carbs_g=carbs,
                        cooking_method=method
                        or ("qovurilgan" if rule_type == "avoid" and "qovurilgan" in name.lower() else "qaynatilgan"),
                        allergen_tags=sorted(set(tags)),
                        food_tags=[rule_type],
                        reason_uz=reason_uz,
                        priority=100 if rule_type == "avoid" else 50,
                    )
                )

        for name in config["allow"]:
            add_rule(
                name,
                "allow",
                _slots_for(name),
                f"Parhez stoli №{config['id']}: ruxsat etilgan taom ({config['title_uz']}).",
                method=config["allowed_methods"][0] if config["allowed_methods"] else "qaynatilgan",
            )
        for name in config.get("limit", []):
            add_rule(
                name,
                "limit",
                _slots_for(name),
                f"Parhez stoli №{config['id']}: me'yor bilan cheklangan mahsulot.",
                method="o'lchovli",
            )
        for name in config["avoid"]:
            add_rule(
                name,
                "avoid",
                ["breakfast", "lunch", "supper", "snack"],
                f"Parhez stoli №{config['id']}: {config['summary_uz']} Shu sababli cheklanadi.",
                method=config["banned_methods"][0] if config["banned_methods"] else "qovurilgan",
            )
    db.commit()


def seed_demo_onboarding(db: Session) -> None:
    """Seed completed onboarding + assignments for demo B2C accounts (personas 1 & 2)."""
    from app.services.diet_engine import evaluate_assignment, get_active_assignment

    demo_configs = {
        "free@nutriai.uz": {
            "conditions": [{"slug": "gastritis_high_acid", "status": "active"}],
            "allergies": [{"slug": "yong'oq", "name_uz": "Yong'oq", "severity": "allergy"}],
            "goal": "lose_weight",
            "wake_time": "07:00",
            "sleep_time": "23:00",
            "meals_per_day": 5,
            "water_baseline_ml": 1500,
        },
        "premium@nutriai.uz": {
            "conditions": [{"slug": "diabetes", "status": "active"}],
            "allergies": [],
            "goal": "maintain",
            "wake_time": "06:30",
            "sleep_time": "22:30",
            "meals_per_day": 5,
            "water_baseline_ml": 2000,
        },
    }
    for email, config in demo_configs.items():
        user = db.scalar(select(User).where(User.email == email))
        if user is None:
            continue
        profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
        row = db.scalar(select(OnboardingProfile).where(OnboardingProfile.user_id == user.id))
        if row is None:
            row = OnboardingProfile(user_id=user.id, completed_steps=[], data={})
            db.add(row)
            db.flush()
        if row.completed_at is not None and get_active_assignment(db, user.id) is not None:
            continue
        row.completed_steps = [
            "identity",
            "metrics",
            "schedule",
            "medical",
            "preferences",
            "consent",
        ]
        row.safety_consent = True
        row.dietitian_sharing_consent = False
        row.completed_at = utc_now()
        row.data = {
            "identity": {
                "full_name": user.full_name,
                "gender": profile.gender if profile else "female",
                "age": profile.age if profile else 28,
                "city": "Urganch",
                "delivery_zone_id": 1,
            },
            "metrics": {
                "height_cm": profile.height_cm if profile else 165,
                "current_weight_kg": profile.current_weight_kg if profile else 72.4,
                "target_weight_kg": profile.target_weight_kg if profile else 65,
                "goal": config["goal"],
                "pace": "moderate",
            },
            "schedule": {
                "wake_time": config["wake_time"],
                "sleep_time": config["sleep_time"],
                "work_start": "09:00",
                "work_end": "18:00",
                "shift_type": "standard_day",
                "occupation": "office_desk",
                "activity_level": profile.activity_level if profile else "moderate",
                "meals_per_day": config["meals_per_day"],
                "eating_style": "balanced",
                "water_baseline_ml": config["water_baseline_ml"],
            },
            "medical": {
                "conditions": config["conditions"],
                "is_pregnant": False,
                "is_breastfeeding": False,
                "medications": "",
                "other_conditions": "",
            },
            "preferences": {
                "allergies": config["allergies"],
                "disliked_foods": [],
                "diet_pattern": "halal",
                "household_size": profile.household_size if profile else 2,
                "cooking_access": "full",
                "budget_level": profile.budget_level if profile else "standard",
                "budget_uzs": 1500000,
            },
            "consent": {"safety_consent": True, "dietitian_sharing_consent": False},
        }
        db.commit()
        evaluate_assignment(db, user, trigger_reason="Demo profili seed qilindi")
