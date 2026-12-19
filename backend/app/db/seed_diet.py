from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.uzbek import normalize_uzbek_latin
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
    ("peptic_ulcer", "Oshqozon yoki 12 barmoq ichak yarasi", "gastro", 1, 95, "Yara va shilliq qavat shikastlanishida mexanik va kimyoviy yumshoq parhez."),
    ("gastritis_high_acid", "Gastrit (kislotalilik yuqori)", "gastro", 1, 92, "Yuqori kislotalilikda kislotani kamaytiruvchi yumshoq ovqatlanish."),
    ("gastritis_low_acid", "Gastrit (kislotalilik past)", "gastro", 2, 78, "Hazm bezlarini yumshoq qo'zg'atuvchi qaynatilgan va dimlangan taomlar."),
    ("chronic_colitis", "Surunkali kolit / enterit", "gastro", 2, 76, "Ichak shilliq qavatini asraydigan muvozanatli ratsion."),
    ("constipation", "Surunkali ich qotishi", "gastro", 3, 70, "O'simlik tolasiga boy va ichak harakatini qo'llab-quvvatlovchi ratsion."),
    ("diarrhea_colitis", "Ich ketishi / o'tkir enterokolit", "gastro", 4, 86, "Ichakni tinchlantiruvchi, kam tolali va yumshoq taomlar."),
    ("liver_gallbladder", "Jigar va o't pufagi kasalligi", "hepatobiliar", 5, 85, "Jigar va o't yo'llariga yukni kamaytiruvchi kam yog'li ratsion."),
    ("pancreatitis_chronic", "Surunkali pankreatit", "hepatobiliar", 5, 90, "Oshqozon osti bezini asraydigan, qovurilmagan parhez."),
    ("cholecystitis_chronic", "Surunkali xoletsistit", "hepatobiliar", 5, 86, "O't dimlanishini kamaytiruvchi iliq va bo'lib-bo'lib ovqatlanish."),
    ("gout_uric_acid", "Podagra / siydik kislotasi yuqori", "metabolik", 6, 85, "Purin moddalari kamaytirilgan va suyuqlikka boy ratsion."),
    ("kidney_stones_urate", "Uratli buyrak toshlari", "nefrologiya", 6, 84, "Siydikni ishqorlashtiruvchi sabzavot va sutli ratsion."),
    ("kidney_disease", "Surunkali buyrak kasalligi / nefrit", "nefrologiya", 7, 90, "Tuz va ortiqcha oqsilni nazorat qiluvchi buyrak parhezi."),
    ("kidney_failure_mild", "Surunkali buyrak yetishmovchiligi (erta bosqich)", "nefrologiya", 7, 95, "Qattiq tuz va oqsil nazoratini talab qiluvchi klinik parhez."),
    ("obesity", "Semizlik / vazn ortiqcha", "metabolik", 8, 58, "Kaloriya tanqisligi va to'yimli oqsil/tola muvozanati."),
    ("diabetes", "Qandli diabet / insulin qarshiligi", "endokrin", 9, 94, "Tez uglevodlarsiz, past glikemik indeksli ratsion."),
    ("diabetes_type_1", "Qandli diabet 1-tur", "endokrin", 9, 96, "Insulin rejimi va uglevod hisobi bilan uyg'unlashtirilgan ratsion."),
    ("diabetes_type_2", "Qandli diabet 2-tur", "endokrin", 9, 94, "Qon glyukozasini barqaror ushlovchi uglevod nazorati."),
    ("prediabetes", "Prediabet / glyukoza tolerantligi buzilishi", "endokrin", 9, 88, "Shakar va oq undan voz kechuvchi profilaktik ratsion."),
    ("gestational_diabetes", "Homiladorlik (gestatsion) diabeti", "endokrin", 9, 97, "Homiladorlik davrida shakar nazorati — shifokor kuzatuvi shart."),
    ("cardiovascular", "Yurak-qon tomir kasalligi", "kardio", 10, 90, "Natriy va to'yingan yog' cheklangan kardioprotektiv ratsion."),
    ("hypertension", "Arterial gipertoniya (qon bosimi)", "kardio", 10, 91, "Tuz (natriy) cheklangan va kaliy-magniyga boy ratsion."),
    ("coronary_heart_disease", "Yurak ishemik kasalligi / ateroskleroz", "kardio", 10, 93, "Xolesterin va hayvon yog'larini kamaytiruvchi parhez."),
    ("underweight_recovery", "Kam vazn, tuberkulyoz yoki operatsiyadan tiklanish", "tiklanish", 11, 84, "Oqsil va energiya qiymati oshirilgan tiklanish parhezi."),
    ("iron_deficiency_anemia", "Temir tanqisligi anemiyasi", "tiklanish", 11, 82, "Gem temir va oqsilga boy quvvatlantiruvchi ratsion."),
    ("nervous_system", "Asab tizimi funksional buzilishi / stress", "nevrologiya", 12, 68, "Kofein cheklangan, magniy va B guruh vitaminlariga boy ratsion."),
    ("acute_infection", "O'tkir infeksion / isitmali kasallik", "infeksiya", 13, 88, "Yengil hazm bo'ladigan, suyuqlik va vitaminlarga boy ratsion."),
    ("phosphaturia", "Fosfaturiya / ishqoriy siydik toshlari", "nefrologiya", 14, 80, "Siydik muhitini muvozanatlashtiruvchi maxsus ratsion."),
    ("none", "Hech qanday kasallik yo'q", "umumiy", 15, 5, "Maxsus cheklovlarsiz sog'lom ovqatlanish."),
]

FOOD_REASON_MAP: dict[tuple[str, str], str] = {
    # Specific avoid explanations (rule_type="avoid")
    ("avoid", "Qovurma lag'mon"): "Qovurilgan va yog'li xamir taomi — me'da hamda oshqozon osti beziga ortiqcha yuk tushiradi.",
    ("avoid", "Choyxona palov"): "Ko'p yog'li qovurilgan palov — hazmni og'irlashtiradi va kaloriyani oshiradi.",
    ("avoid", "Qozon kabob"): "Yog'da qovurilgan qo'y go'shti — oshqozon kislotasini va xolesterinni oshiradi.",
    ("avoid", "Gumma (Xorazmcha)"): "Yog'da qovurilgan xamir mahsuloti — kislotalilikni oshirib, hazmni sekinlashtiradi.",
    ("avoid", "Tandir somsa (mol go'shtli)"): "Yuqori yog'li qatlama xamir — oshqozon shilliq qavatini tirnaydi va glikemiyani ko'taradi.",
    ("avoid", "Qiyma shashlik"): "Yog'li qo'y qiymasi va tutunli pishirish — purin hamda to'yingan yog' miqdori yuqori.",
    ("avoid", "Yog'li go'sht qaynatmasi (bulyon)"): "Ekstraktiv moddalar va puringa boy bulyon — oshqozon shirasini va siydik kislotasini keskin oshiradi.",
    ("avoid", "Obi non"): "Tozalangan oq bug'doy unidan — qondagi shakarni tez ko'taradi va tolasi kam.",
    ("avoid", "Xorazmcha patir non"): "Yog' va oq undan tayyorlangan og'ir non — kaloriya hamda tez uglevod manbai.",
    ("avoid", "Kuchli qora choy"): "Kofein va tanin moddalari oshqozon kislotasini oshiradi va asab tizimini qo'zg'atadi.",
    ("avoid", "Qahva"): "Kofein me'da shirasini rag'batlantiradi, qon bosimi va uyquga salbiy ta'sir qiladi.",
    ("avoid", "Gazlangan shirin ichimliklar"): "Gaz va qo'shilgan shakar qondagi glyukozani tez oshirib, oshqozonni damlaydi.",
    ("avoid", "Energetik ichimliklar"): "Yuqori kofein va shakar yurak urishini tezlatadi hamda uyquni buzadi.",
    ("avoid", "Shirinliklar va shakar"): "Oddiy shakar glyukoza sakrashiga, vazn ortishiga va ichak bijg'ishiga olib keladi.",
    ("avoid", "Achchiq ziravorlar"): "Qalampir va o'tkir ziravorlar oshqozon hamda ichak shilliq qavatini yallig'lantiradi.",
    ("avoid", "Dudlangan go'sht"): "Tuz, tutun va konservantlar buyrak, jigar va yurak-qon tomir tizimiga zararli.",
    ("avoid", "Jigar va buyrak"): "Ichki a'zolar purin va xolesteringa haddan tashqari boy — modda almashinuvini zo'riqtiradi.",
    ("avoid", "Konservalangan mahsulotlar"): "Yashirin tuz va sirka kislotasi shish va qon bosimini oshiradi.",
    ("avoid", "Sho'r tuzlamalar"): "Yuqori natriy suyuqlik ushlab qoladi va qon bosimi hamda buyrakka yuk beradi.",
    ("avoid", "Ishqoriy mineral suv"): "Ishqoriy minerallar fosfaturiya sharoitida tosh hosil bo'lishini kuchaytirishi mumkin.",
    ("avoid", "Alkogolli ichimliklar"): "Jigar, me'da, asab tizimi va modda almashinuviga bevosita zaharli ta'sir ko'rsatadi.",
    ("avoid", "Sut (2.5%)"): "O'tkir ichak buzilishida yoki fosfaturiyada sut qandining hazmi va kalsiy yukini cheklash zarur.",
    ("avoid", "Pishirilgan baqlajonli salat"): "O'simlik tolasi va po'stlog'i o'tkir oshqozon/ichak yallig'lanishida qo'pol ta'sir qiladi.",
    ("avoid", "Achichuk salati"): "Xom pomidor va piyoz kislotalilikni oshirib, nozik ichakni bezovta qiladi.",
    ("avoid", "Yong'oq"): "Yuqori allergen va yog'li yong'oq allergik reaktsiya hamda o't pufagiga yuk xavfini tug'diradi.",
    ("avoid", "Asal"): "Tez so'riluvchi qand moddasi bo'lgani uchun diabet va qattiq shakar cheklovida taqiqlanadi.",
    ("avoid", "Sariyog'"): "To'yingan sut yog'i yuqori — ateroskleroz va xoletsistitda cheklanadi.",
    ("avoid", "Yeryong'oq"): "Kuchli allergen (dukkakli yong'oq) — allergik sezuvchanlikda qat'iyan man etiladi.",
}


def _reason_for(rule_type: str, food_name: str, table_title: str, focus_note: str) -> str:
    specific = FOOD_REASON_MAP.get((rule_type, food_name))
    if specific:
        return specific
    if rule_type == "avoid":
        return f"{food_name} — {focus_note}."
    if rule_type == "limit":
        return f"{food_name} — {table_title} sharoitida kichik o'lchovli porsiyada cheklangan."
    return f"{food_name} — {focus_note}."


TABLES = [
    {
        "id": 1, "code": "stol_1", "title_uz": "Oshqozon yarasi va yuqori kislotali gastrit",
        "summary_uz": "Oshqozon shilliq qavatini himoya qiluvchi yumshoq, iliq va kam tirnaydigan ratsion.",
        "indications_uz": "Oshqozon yoki 12 barmoq ichak yarasi, kislotalilik yuqori gastrit.",
        "allowed_uz": "Suyuq bo'tqalar, bug'da pishirilgan tovuq va baliq, tuxum oqi, sabzavot pyuresi, kam yog'li sut mahsulotlari.",
        "avoid_uz": "Achchiq, qovurilgan, dudlangan taomlar, kuchli choy, qahva, gazli ichimliklar, xom sabzavot.",
        "sample_menu_uz": "Nonushta: sutli guruch bo'tqasi. Tushlik: bug'da tovuq va qovoq pyuresi. Kechki: bug'da baliq va sabzavotli sho'rva.",
        "allowed_methods": ["qaynatilgan", "bug'da", "pyure", "dimlangan"],
        "banned_methods": ["qovurilgan", "dudlangan", "gril"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 25, "fiber_target_g": 18, "meal_count": 5,
        "allow_note": "yumshoq, iliq va shilliq qavatni tirnamaydigan tarkib",
        "slots": {
            "breakfast": {
                "allow": ["Sutli guruch bo'tqa", "Suli yormasi bo'tqasi", "Qaynatma tuxum va ko'katlar", "Tvorog va pishirilgan olma"],
                "limit": ["Obi non"],
                "avoid": ["Qahva", "Kuchli qora choy", "Tandir somsa (mol go'shtli)"],
            },
            "lunch": {
                "allow": ["Bug'langan tovuq va qovoq pyuresi", "Sabzavotli parhez sho'rva", "Tovuq sho'rva", "Guruch va bug'langan mol kotleti"],
                "limit": ["Tovuq palov (yengil)"],
                "avoid": ["Choyxona palov", "Qovurma lag'mon", "Achchiq ziravorlar", "Achichuk salati"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Bug'langan tovuq va qovoq pyuresi", "Sabzavotli parhez sho'rva", "Qovoqli manti"],
                "limit": ["Suli yormasi"],
                "avoid": ["Dudlangan go'sht", "Qozon kabob", "Qiyma shashlik"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Suzma va ko'katlar", "Tvorog va pishirilgan olma"],
                "limit": ["Asal", "O'rik (quritilgan/yangi)"],
                "avoid": ["Gazlangan shirin ichimliklar", "Yong'oq", "Gumma (Xorazmcha)", "Shirinliklar va shakar"],
            },
        },
    },
    {
        "id": 2, "code": "stol_2", "title_uz": "Past kislotali gastrit va surunkali kolit",
        "summary_uz": "Oshqozon shirasini yumshoq rag'batlantiradigan, hazm qilishni yengillashtiruvchi ratsion.",
        "indications_uz": "Kislotalilik pasaygan gastrit, surunkali kolit/enterit.",
        "allowed_uz": "Qaynatilgan go'sht va baliq, sabzavotli sho'rvalar, tvorog, kefir, tuxum, yumshoq pishloq.",
        "avoid_uz": "Juda yog'li va qovurilgan taomlar, dudlangan mahsulotlar, achchiq ziravorlar, yangi pishiriqlar.",
        "sample_menu_uz": "Nonushta: tvorog va olma. Tushlik: sabzavotli sho'rva va qaynatilgan tovuq. Kechki: bug'da baliq va grechka.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan"],
        "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 30, "fiber_target_g": 22, "meal_count": 5,
        "allow_note": "oshqozon shirasini me'yorida rag'batlantirib, oson hazm bo'ladi",
        "slots": {
            "breakfast": {
                "allow": ["Tvorog va pishirilgan olma", "Sabzavotli omlet", "Sutli guruch bo'tqa"],
                "limit": ["Obi non"],
                "avoid": ["Tandir somsa (mol go'shtli)", "Qahva"],
            },
            "lunch": {
                "allow": ["Sabzavotli parhez sho'rva", "Tovuq sho'rva", "Grechka va tovuq ko'kragi", "Ugra osh (uy lag'moni)"],
                "limit": ["Tovuq palov (yengil)"],
                "avoid": ["Qovurma lag'mon", "Choyxona palov", "Achchiq ziravorlar"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Guruch va bug'langan mol kotleti", "Dimlama"],
                "limit": ["Sovuq ayron"],
                "avoid": ["Dudlangan go'sht", "Qozon kabob"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Suzma va ko'katlar"],
                "limit": ["Asal", "Sariyog'"],
                "avoid": ["Gazlangan shirin ichimliklar", "Gumma (Xorazmcha)", "Shirinliklar va shakar"],
            },
        },
    },
    {
        "id": 3, "code": "stol_3", "title_uz": "Surunkali ich qotishi",
        "summary_uz": "Tolaga boy, ichak harakatini yaxshilaydigan va ko'p suyuqlik talab qiladigan ratsion.",
        "indications_uz": "Surunkali ich qotishi, ichak harakati sustligi.",
        "allowed_uz": "Butun don mahsulotlari, grechka, suli, sabzavot va mevalar, o'rik, qatiq, o'simlik yog'i.",
        "avoid_uz": "Oq non, shirinliklar, qovurilgan va juda yog'li taomlar, kuchli choy.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi va o'rik. Tushlik: grechka, karam salati va tovuq. Kechki: qatiq va sabzavotli dimlama.",
        "allowed_methods": ["qaynatilgan", "bug'da", "xom sabzavot"],
        "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2200, "sugar_limit_g": 35, "fiber_target_g": 35, "meal_count": 4,
        "allow_note": "ichak peristaltikasini kuchaytiruvchi tabiiy o'simlik tolasi va suyuqlik manbai",
        "slots": {
            "breakfast": {
                "allow": ["Suli yormasi bo'tqasi", "Tvorog, asal va o'rik", "Qaynatma tuxum va ko'katlar"],
                "limit": ["Qahva"],
                "avoid": ["Obi non", "Tandir somsa (mol go'shtli)", "Kuchli qora choy"],
            },
            "lunch": {
                "allow": ["Grechka va tovuq ko'kragi", "Moshxo'rda", "Yangi karam va bodring salati", "Achichuk salati"],
                "limit": ["O'simlik yog'i (kungaboqar/paxta)"],
                "avoid": ["Choyxona palov", "Qovurma lag'mon"],
            },
            "supper": {
                "allow": ["Dimlama", "Pishirilgan baqlajonli salat", "Yangi sabzi va ko'katli salat", "Amudaryo balig'i (bug'da/grilda)"],
                "limit": ["Guruch va bug'langan mol kotleti"],
                "avoid": ["Dudlangan go'sht", "Qozon kabob"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "O'rik (quritilgan/yangi)", "Sovuq ayron"],
                "limit": ["Yong'oq va quritilgan o'rik gazagi"],
                "avoid": ["Shirinliklar va shakar", "Gazlangan shirin ichimliklar", "Gumma (Xorazmcha)"],
            },
        },
    },
    {
        "id": 4, "code": "stol_4", "title_uz": "Ich ketishi va o'tkir ichak kasalliklari",
        "summary_uz": "Ichakni tinchlantiruvchi, kam tolali va yumshoq taomlardan iborat ratsion.",
        "indications_uz": "O'tkir enterokolit, ich ketishi, ichak infeksiyasidan tiklanish.",
        "allowed_uz": "Suvda guruch bo'tqasi, suvda qaynatilgan tovuq, tuxum, pishirilgan olma, suzma.",
        "avoid_uz": "Yog'li, achchiq va qovurilgan taomlar, sut, xom sabzavot, meva sharbatlari, dudlangan mahsulotlar.",
        "sample_menu_uz": "Nonushta: suvda guruch va tuxum. Tushlik: qaynatilgan tovuq va guruch. Kechki: bug'da kotlet va suzma.",
        "allowed_methods": ["qaynatilgan", "bug'da", "pyure"],
        "banned_methods": ["qovurilgan", "dudlangan", "xom"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 20, "fiber_target_g": 12, "meal_count": 5,
        "allow_note": "ichak harakatini tinchlantirib, bijg'ishni kamaytiruvchi kam tolali taom",
        "slots": {
            "breakfast": {
                "allow": ["Qaynatma tuxum va ko'katlar", "Tvorog va pishirilgan olma", "Alanga guruch"],
                "limit": ["Obi non"],
                "avoid": ["Sut (2.5%)", "Suli yormasi bo'tqasi", "Qahva"],
            },
            "lunch": {
                "allow": ["Guruch va bug'langan mol kotleti", "Tovuq sho'rva", "Bug'langan tovuq va qovoq pyuresi"],
                "limit": ["Lazer guruch"],
                "avoid": ["Achichuk salati", "Choyxona palov", "Achchiq ziravorlar"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Tovuq ko'kragi", "Alanga guruch"],
                "limit": ["Sabzavotli parhez sho'rva"],
                "avoid": ["Pishirilgan baqlajonli salat", "Dudlangan go'sht", "Qozon kabob"],
            },
            "snack": {
                "allow": ["Suzma va ko'katlar", "Olma (pishirilgan/yangi)"],
                "limit": ["Qatiq (uy qatig'i)", "Asal"],
                "avoid": ["Gazlangan shirin ichimliklar", "Yong'oq", "O'rik (quritilgan/yangi)"],
            },
        },
    },
    {
        "id": 5, "code": "stol_5", "title_uz": "Jigar, o't pufagi va oshqozon osti bezi",
        "summary_uz": "Jigar va o't yo'llarini ortiqcha yuklamaydigan, kam yog'li va pishirilgan ratsion.",
        "indications_uz": "Surunkali gepatit, xoletsistit, o't pufagi kasalliklari, pankreatit (shifokor nazoratida).",
        "allowed_uz": "Sabzavotli sho'rvalar, yog'siz tovuq va baliq, tvorog, bo'tqalar, pishirilgan sabzavotlar.",
        "avoid_uz": "Qovurilgan, yog'li, achchiq taomlar, jigar va buyrak mahsulotlari, tuxum (cheklangan).",
        "sample_menu_uz": "Nonushta: suli bo'tqasi. Tushlik: sabzavotli sho'rva va tovuq. Kechki: bug'da baliq va grechka.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "pishirilgan"],
        "banned_methods": ["qovurilgan", "dudlangan", "gril"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 25, "fiber_target_g": 25, "meal_count": 5,
        "allow_note": "kam yog'li tarkibi tufayli jigar va o't yo'llariga yuk tushirmaydi",
        "slots": {
            "breakfast": {
                "allow": ["Suli yormasi bo'tqasi", "Tvorog va pishirilgan olma", "Sutli guruch bo'tqa"],
                "limit": ["Qaynatma tuxum va ko'katlar"],
                "avoid": ["Sariyog'", "Qahva", "Tandir somsa (mol go'shtli)"],
            },
            "lunch": {
                "allow": ["Sabzavotli parhez sho'rva", "Grechka va tovuq ko'kragi", "Bug'langan tovuq va qovoq pyuresi", "Mastava"],
                "limit": ["O'simlik yog'i (kungaboqar/paxta)"],
                "avoid": ["Jigar va buyrak", "Choyxona palov", "Qovurma lag'mon"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Guruch va bug'langan mol kotleti", "Qovoqli manti"],
                "limit": ["Yangi sabzi va ko'katli salat"],
                "avoid": ["Dudlangan go'sht", "Qozon kabob", "Achchiq ziravorlar"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Suzma va ko'katlar", "O'rik (quritilgan/yangi)"],
                "limit": ["Asal"],
                "avoid": ["Gazlangan shirin ichimliklar", "Yong'oq", "Alkogolli ichimliklar", "Gumma (Xorazmcha)"],
            },
        },
    },
    {
        "id": 6, "code": "stol_6", "title_uz": "Podagra va uratli buyrak toshlari",
        "summary_uz": "Purinni kamaytiruvchi, siydikni ishqorlashtiruvchi va ko'p suyuqlik talab qiladigan ratsion.",
        "indications_uz": "Podagra, siydik kislotasi yuqori, uratli buyrak toshlari.",
        "allowed_uz": "Sabzavotlar, mevalar, sut mahsulotlari, don mahsulotlari, ko'p suv (2–2,5 l).",
        "avoid_uz": "Go'sht qaynatmasi, jigar, buyrak, dudlangan va konservalangan mahsulotlar, achchiq ziravorlar, alkogol.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi va tvorog. Tushlik: sabzavotli sho'rva va xonim. Kechki: sutli bo'tqa va salat.",
        "allowed_methods": ["qaynatilgan", "bug'da", "xom sabzavot"],
        "banned_methods": ["qovurilgan", "dudlangan", "qaynatma"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 25, "fiber_target_g": 28, "meal_count": 5,
        "allow_note": "purinsiz ishqoriy tarkib siydik kislotasi chiqarilishini qo'llab-quvvatlaydi",
        "slots": {
            "breakfast": {
                "allow": ["Suli yormasi bo'tqasi", "Tvorog, asal va o'rik", "Qaynatma tuxum va ko'katlar"],
                "limit": ["Sutli guruch bo'tqa"],
                "avoid": ["Kuchli qora choy", "Qahva"],
            },
            "lunch": {
                "allow": ["Sabzavotli parhez sho'rva", "Xonim (bug'lama)", "Yangi karam va bodring salati"],
                "limit": ["Tovuq ko'kragi"],
                "avoid": ["Yog'li go'sht qaynatmasi (bulyon)", "Jigar va buyrak", "Qovurma lag'mon"],
            },
            "supper": {
                "allow": ["Qovoqli manti", "Bodring, pomidor va suzma salati", "Grechka (qora bug'doy)"],
                "limit": ["Amudaryo balig'i (bug'da/grilda)"],
                "avoid": ["Dudlangan go'sht", "Qiyma shashlik", "Konservalangan mahsulotlar"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Sovuq ayron", "Olma (pishirilgan/yangi)"],
                "limit": ["Limon"],
                "avoid": ["Alkogolli ichimliklar", "Gazlangan shirin ichimliklar", "Sho'r tuzlamalar"],
            },
        },
    },
    {
        "id": 7, "code": "stol_7", "title_uz": "Surunkali buyrak kasalligi",
        "summary_uz": "Buyrak faoliyatini qo'llab-quvvatlovchi, tuz va ortiqcha oqsilni cheklaydigan ratsion.",
        "indications_uz": "Surunkali nefrit, pielonefrit, buyrak kasalligi (yetishmovchiliksiz).",
        "allowed_uz": "Yog'siz go'sht va baliq (o'lchovli), sabzavot sho'rva, guruch, grechka, meva va sabzavotlar.",
        "avoid_uz": "Juda sho'r, dudlangan, konservalangan va achchiq taomlar, ko'p go'shtli bulyon, gazli ichimliklar.",
        "sample_menu_uz": "Nonushta: tvorog va olma. Tushlik: sabzavotli sho'rva va o'lchovli tovuq. Kechki: baliq va salat.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan"],
        "banned_methods": ["qovurilgan", "dudlangan", "sho'r"],
        "sodium_limit_mg": 1500, "sugar_limit_g": 25, "fiber_target_g": 22, "meal_count": 4,
        "allow_note": "kam natriyli va o'lchovli oqsil tarkibi buyrak filtratsiyasini asraydi",
        "slots": {
            "breakfast": {
                "allow": ["Sutli guruch bo'tqa", "Tvorog va pishirilgan olma"],
                "limit": ["Qaynatma tuxum va ko'katlar"],
                "avoid": ["Sho'r tuzlamalar", "Kuchli qora choy"],
            },
            "lunch": {
                "allow": ["Sabzavotli parhez sho'rva", "Xonim (bug'lama)", "Yangi sabzi va ko'katli salat"],
                "limit": ["Grechka va tovuq ko'kragi", "Tovuq palov (yengil)"],
                "avoid": ["Yog'li go'sht qaynatmasi (bulyon)", "Achchiq ziravorlar"],
            },
            "supper": {
                "allow": ["Qovoqli manti", "Yangi karam va bodring salati", "Kartoshka"],
                "limit": ["Amudaryo balig'i (bug'da/grilda)"],
                "avoid": ["Dudlangan go'sht", "Konservalangan mahsulotlar", "Qozon kabob"],
            },
            "snack": {
                "allow": ["Olma (pishirilgan/yangi)", "O'rik (quritilgan/yangi)"],
                "limit": ["Suzma va ko'katlar", "O'simlik yog'i (kungaboqar/paxta)"],
                "avoid": ["Gazlangan shirin ichimliklar", "Sho'r tuzlamalar", "Alkogolli ichimliklar"],
            },
        },
    },
    {
        "id": 8, "code": "stol_8", "title_uz": "Semizlik va vazn kamaytirish",
        "summary_uz": "Kaloriya kamaytirilgan, oqsil yetarli va tolaga boy ratsion.",
        "indications_uz": "Semizlik, ortiqcha vazn, vazn kamaytirish maqsadi.",
        "allowed_uz": "Yog'siz tovuq va baliq, tuxum, sabzavotli salatlar, grechka, suli, kam yog'li qatiq.",
        "avoid_uz": "Shirinliklar, gazli va shirin ichimliklar, qovurilgan taomlar, tez ovqat, oq non.",
        "sample_menu_uz": "Nonushta: omlet va ko'kat. Tushlik: grechka va tovuq ko'kragi. Kechki: baliq va karam salati.",
        "allowed_methods": ["qaynatilgan", "bug'da", "gril", "xom sabzavot"],
        "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 15, "fiber_target_g": 30, "meal_count": 4,
        "allow_note": "past kaloriya zichligi, yuqori oqsil va tolali to'yintiruvchi tarkib",
        "slots": {
            "breakfast": {
                "allow": ["Sabzavotli omlet", "Qaynatma tuxum va ko'katlar", "Suli yormasi bo'tqasi"],
                "limit": ["Ko'k somsa (parhez)"],
                "avoid": ["Xorazmcha patir non", "Tandir somsa (mol go'shtli)", "Shirinliklar va shakar"],
            },
            "lunch": {
                "allow": ["Grechka va tovuq ko'kragi", "Tovuq shashlik", "Moshxo'rda", "Achichuk salati"],
                "limit": ["Tovuq palov (yengil)"],
                "avoid": ["Choyxona palov", "Qovurma lag'mon", "Qozon kabob"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Bug'langan tovuq va qovoq pyuresi", "Yangi karam va bodring salati", "Bodring, pomidor va suzma salati"],
                "limit": ["Tovuq sho'rva"],
                "avoid": ["Qiyma shashlik", "Dudlangan go'sht", "Obi non"],
            },
            "snack": {
                "allow": ["Suzma va ko'katlar", "Qatiq (uy qatig'i)", "Sovuq ayron"],
                "limit": ["O'rik (quritilgan/yangi)", "Asal"],
                "avoid": ["Gazlangan shirin ichimliklar", "Gumma (Xorazmcha)", "Energetik ichimliklar", "Shirinliklar va shakar"],
            },
        },
    },
    {
        "id": 9, "code": "stol_9", "title_uz": "Qandli diabet va prediabet",
        "summary_uz": "Qondagi shakarni barqaror ushlab turuvchi, sekin hazm bo'ladigan uglevodlarga asoslangan ratsion.",
        "indications_uz": "1-tur va 2-tur qandli diabet, insulin qarshiligi, prediabet.",
        "allowed_uz": "Sabzavotlar, grechka, dukkaklilar, yog'siz tovuq va baliq, tuxum, tvorog.",
        "avoid_uz": "Shakar, asal, shirinliklar, shirin ichimliklar, oq non, pishiriqlar, qovurilgan taomlar.",
        "sample_menu_uz": "Nonushta: omlet va suli. Tushlik: moshxo'rda, grechka va tovuq. Kechki: baliq va achichuk salati.",
        "allowed_methods": ["qaynatilgan", "bug'da", "gril", "xom sabzavot"],
        "banned_methods": ["qovurilgan", "dudlangan", "shirin"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 10, "fiber_target_g": 30, "meal_count": 5,
        "allow_note": "past glikemik indeksli tarkib qondagi shakarni keskin ko'tarmaydi",
        "slots": {
            "breakfast": {
                "allow": ["Sabzavotli omlet", "Qaynatma tuxum va ko'katlar", "Suli yormasi bo'tqasi"],
                "limit": ["Tvorog va pishirilgan olma"],
                "avoid": ["Asal", "Obi non", "Xorazmcha patir non"],
            },
            "lunch": {
                "allow": ["Grechka va tovuq ko'kragi", "Moshxo'rda", "Ko'za sho'rva (noxatli)", "Achichuk salati"],
                "limit": ["Bug'langan tovuq va qovoq pyuresi"],
                "avoid": ["Choyxona palov", "Qovurma lag'mon", "Tandir somsa (mol go'shtli)"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Tovuq shashlik", "Yangi karam va bodring salati", "Bodring, pomidor va suzma salati"],
                "limit": ["Dimlama"],
                "avoid": ["Gumma (Xorazmcha)", "Qozon kabob", "Dudlangan go'sht"],
            },
            "snack": {
                "allow": ["Suzma va ko'katlar", "Qatiq (uy qatig'i)", "Sovuq ayron"],
                "limit": ["O'rik (quritilgan/yangi)"],
                "avoid": ["Shirinliklar va shakar", "Gazlangan shirin ichimliklar", "Asal"],
            },
        },
    },
    {
        "id": 10, "code": "stol_10", "title_uz": "Yurak-qon tomir kasalliklari va gipertoniya",
        "summary_uz": "Tuz, to'yingan yog' va xolesterinni kamaytiruvchi, yurak uchun foydali ratsion.",
        "indications_uz": "Gipertoniya, yurak ishemik kasalligi, ateroskleroz, yurak yetishmovchiligi.",
        "allowed_uz": "Sabzavot va mevalar, yog'siz baliq, tovuq, dukkaklilar, zig'ir yog'i, grechka, suli.",
        "avoid_uz": "Sho'r tuzlamalar, dudlangan va yog'li go'sht, sariyog', qovurilgan taomlar, shirinliklar.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi. Tushlik: baliq va zig'ir yog'li salat. Kechki: moshxo'rda va sabzavotlar.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "xom sabzavot"],
        "banned_methods": ["qovurilgan", "dudlangan", "sho'r"],
        "sodium_limit_mg": 1500, "sugar_limit_g": 20, "fiber_target_g": 30, "meal_count": 4,
        "allow_note": "kam natriyli va omega-3 / kaliyga boy tarkib qon tomirlarini qo'llab-quvvatlaydi",
        "slots": {
            "breakfast": {
                "allow": ["Suli yormasi bo'tqasi", "Tvorog va pishirilgan olma", "Ko'k somsa (parhez)"],
                "limit": ["Qaynatma tuxum va ko'katlar"],
                "avoid": ["Sariyog'", "Qahva", "Tandir somsa (mol go'shtli)"],
            },
            "lunch": {
                "allow": ["Moshxo'rda", "Sabzavotli parhez sho'rva", "Grechka va tovuq ko'kragi", "Zig'ir yog'i"],
                "limit": ["Samarqandcha zig'ir osh"],
                "avoid": ["Qozon kabob", "Choyxona palov", "Qovurma lag'mon"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Pishirilgan baqlajonli salat", "Achichuk salati", "Yangi karam va bodring salati"],
                "limit": ["Tok bargidan do'lma"],
                "avoid": ["Dudlangan go'sht", "Sho'r tuzlamalar", "Qiyma shashlik"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Sovuq ayron", "O'rik (quritilgan/yangi)"],
                "limit": ["Yong'oq va quritilgan o'rik gazagi"],
                "avoid": ["Gazlangan shirin ichimliklar", "Energetik ichimliklar", "Shirinliklar va shakar"],
            },
        },
    },
    {
        "id": 11, "code": "stol_11", "title_uz": "Kam vazn, tuberkulyoz va tiklanish davri",
        "summary_uz": "Energiya va oqsilga boy, to'yimli va yengil hazm bo'ladigan ratsion.",
        "indications_uz": "Kam vazn, anemiya, tuberkulyoz, og'ir kasallik yoki operatsiyadan tiklanish.",
        "allowed_uz": "Go'sht va baliq, tuxum, sut mahsulotlari, don mahsulotlari, pishirilgan sabzavotlar, mevalar.",
        "avoid_uz": "Juda yog'li tez ovqat, dudlangan mahsulotlar, gazli ichimliklar, achchiq ziravorlar.",
        "sample_menu_uz": "Nonushta: omlet va sutli bo'tqa. Tushlik: tovuq palov, manti va salat. Kechki: baliq va tvorog.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "pishirilgan"],
        "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2200, "sugar_limit_g": 35, "fiber_target_g": 25, "meal_count": 5,
        "allow_note": "to'liq oqsil, vitamin va tiklanish energiyasiga boy tarkib",
        "slots": {
            "breakfast": {
                "allow": ["Sabzavotli omlet", "Sutli guruch bo'tqa", "Tvorog, asal va o'rik"],
                "limit": ["Xorazmcha patir non"],
                "avoid": ["Qahva", "Energetik ichimliklar"],
            },
            "lunch": {
                "allow": ["Tovuq palov (yengil)", "Go'shtli manti", "Ko'za sho'rva (noxatli)", "Dimlama"],
                "limit": ["Choyxona palov"],
                "avoid": ["Achchiq ziravorlar", "Qovurma lag'mon"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Guruch va bug'langan mol kotleti", "Tuxum barak (Xorazmcha)"],
                "limit": ["Bodring, pomidor va suzma salati"],
                "avoid": ["Dudlangan go'sht", "Alkogolli ichimliklar"],
            },
            "snack": {
                "allow": ["Yong'oq va quritilgan o'rik gazagi", "Qatiq (uy qatig'i)", "Tvorog va pishirilgan olma"],
                "limit": ["Asal"],
                "avoid": ["Gazlangan shirin ichimliklar", "Gumma (Xorazmcha)"],
            },
        },
    },
    {
        "id": 12, "code": "stol_12", "title_uz": "Asab tizimi funksional buzilishlari",
        "summary_uz": "Magniyga boy, tinchlantiruvchi va uyquni yaxshilovchi ratsion.",
        "indications_uz": "Surunkali stress, asab tizimi kasalliklari, uyqu buzilishi.",
        "allowed_uz": "Grechka, suli, yong'oq (o'lchovli), sabzavotlar, sut mahsulotlari, baliq.",
        "avoid_uz": "Kuchli choy va qahva, energetik ichimliklar, alkogol, achchiq va qovurilgan taomlar.",
        "sample_menu_uz": "Nonushta: suli bo'tqasi. Tushlik: grechka va bug'da tovuq. Kechki: baliq va tvorog.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "pishirilgan"],
        "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 25, "fiber_target_g": 28, "meal_count": 4,
        "allow_note": "magniy va triptofanga boy bo'lib asab tizimi hamda uyquni tinchlantiradi",
        "slots": {
            "breakfast": {
                "allow": ["Suli yormasi bo'tqasi", "Tvorog va pishirilgan olma", "Sutli guruch bo'tqa"],
                "limit": ["Sabzavotli omlet"],
                "avoid": ["Qahva", "Kuchli qora choy"],
            },
            "lunch": {
                "allow": ["Grechka va tovuq ko'kragi", "Sabzavotli parhez sho'rva", "Tok bargidan do'lma"],
                "limit": ["Tovuq palov (yengil)"],
                "avoid": ["Qovurma lag'mon", "Achchiq ziravorlar", "Qozon kabob"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Bug'langan tovuq va qovoq pyuresi", "Bodring, pomidor va suzma salati"],
                "limit": ["Qaynatma chuchvara"],
                "avoid": ["Kuchli qora choy", "Qahva", "Dudlangan go'sht"],
            },
            "snack": {
                "allow": ["Yong'oq va quritilgan o'rik gazagi", "Qatiq (uy qatig'i)", "Suzma va ko'katlar"],
                "limit": ["Asal"],
                "avoid": ["Energetik ichimliklar", "Alkogolli ichimliklar", "Gazlangan shirin ichimliklar"],
            },
        },
    },
    {
        "id": 13, "code": "stol_13", "title_uz": "O'tkir infeksion va isitmali kasalliklar",
        "summary_uz": "Haroratni pasaytirish va tiklanishga yordam beruvchi, suyuqlik hamda yengil hazm taomlari ratsioni.",
        "indications_uz": "O'tkir infeksion kasalliklar, isitma, tiklanish davri.",
        "allowed_uz": "Suyuq bo'tqalar, tovuq sho'rva, sabzavot pyuresi, qaynatilgan tovuq, limon, qatiq.",
        "avoid_uz": "Yog'li, qovurilgan, dudlangan taomlar, achchiq ziravorlar, gazli ichimliklar, alkogol.",
        "sample_menu_uz": "Nonushta: guruch bo'tqasi. Tushlik: tovuq sho'rva va pyure. Kechki: bug'da baliq va qatiq.",
        "allowed_methods": ["qaynatilgan", "bug'da", "pyure", "suyuq"],
        "banned_methods": ["qovurilgan", "dudlangan", "yog'li"],
        "sodium_limit_mg": 1800, "sugar_limit_g": 25, "fiber_target_g": 18, "meal_count": 5,
        "allow_note": "yengil hazm bo'ladi va organizmga suv-mineral muvozanatini tiklashga yordam beradi",
        "slots": {
            "breakfast": {
                "allow": ["Sutli guruch bo'tqa", "Tvorog va pishirilgan olma", "Qaynatma tuxum va ko'katlar"],
                "limit": ["Asal"],
                "avoid": ["Tandir somsa (mol go'shtli)", "Qahva"],
            },
            "lunch": {
                "allow": ["Tovuq sho'rva", "Sabzavotli parhez sho'rva", "Bug'langan tovuq va qovoq pyuresi", "Mastava"],
                "limit": ["Ugra osh (uy lag'moni)"],
                "avoid": ["Choyxona palov", "Qozon kabob", "Achchiq ziravorlar"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Guruch va bug'langan mol kotleti", "Tovuq ko'kragi"],
                "limit": ["Yangi sabzi va ko'katli salat"],
                "avoid": ["Dudlangan go'sht", "Qovurma lag'mon", "Qiyma shashlik"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Sovuq ayron", "Limon", "O'rik (quritilgan/yangi)"],
                "limit": ["Suzma va ko'katlar"],
                "avoid": ["Gazlangan shirin ichimliklar", "Alkogolli ichimliklar", "Gumma (Xorazmcha)"],
            },
        },
    },
    {
        "id": 14, "code": "stol_14", "title_uz": "Fosfaturiya va ishqoriy siydik toshlari",
        "summary_uz": "Siydik muhitini muvozanatlovchi va ortiqcha kalsiy/ishqoriy mahsulotlarni cheklaydigan ratsion.",
        "indications_uz": "Fosfaturiya, ishqoriy siydik toshlari, siydik tarkibi buzilishi.",
        "allowed_uz": "Go'sht va baliq (o'lchovli), tuxum, don mahsulotlari, mevalar, toza suv (2–2,5 l).",
        "avoid_uz": "Sutni ko'p iste'mol qilish, sho'r va dudlangan taomlar, gazlangan va ishqoriy mineral suvlar.",
        "sample_menu_uz": "Nonushta: tuxum va suli bo'tqasi. Tushlik: grechka va tovuq. Kechki: baliq va guruch.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan"],
        "banned_methods": ["qovurilgan", "dudlangan", "sho'r"],
        "sodium_limit_mg": 2000, "sugar_limit_g": 25, "fiber_target_g": 24, "meal_count": 4,
        "allow_note": "fosfatli cho'kma hosil bo'lishini kamaytirishga qaratilgan ratsion",
        "slots": {
            "breakfast": {
                "allow": ["Qaynatma tuxum va ko'katlar", "Suli yormasi"],
                "limit": ["Tvorog (5%)", "Qatiq (2.5%)"],
                "avoid": ["Sut (2.5%)", "Sho'r tuzlamalar"],
            },
            "lunch": {
                "allow": ["Grechka va tovuq ko'kragi", "Tovuq palov (yengil)", "Guruch va bug'langan mol kotleti"],
                "limit": ["Sabzavotli parhez sho'rva"],
                "avoid": ["Qovurma lag'mon", "Konservalangan mahsulotlar"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Tovuq shashlik", "Alanga guruch"],
                "limit": ["Bodring"],
                "avoid": ["Dudlangan go'sht", "Qozon kabob"],
            },
            "snack": {
                "allow": ["Olma (pishirilgan/yangi)", "Limon"],
                "limit": ["Asal"],
                "avoid": ["Ishqoriy mineral suv", "Gazlangan shirin ichimliklar", "Alkogolli ichimliklar"],
            },
        },
    },
    {
        "id": 15, "code": "stol_15", "title_uz": "Umumiy sog'lom va muvozanatli ratsion",
        "summary_uz": "Maxsus cheklovlarsiz, sog'lom va muvozanatli ovqatlanish uchun umumiy ratsion.",
        "indications_uz": "Salomatlikni saqlash, sog'lom turmush tarzi, maxsus parhez talab qilinmagan holatlar.",
        "allowed_uz": "Sabzavot va mevalar, to'liq don mahsulotlari, yog'siz oqsil manbalari, sut mahsulotlari.",
        "avoid_uz": "Shirinliklar va gazli ichimliklarni haddan ortiq iste'mol qilish, tez ovqat, alkogol.",
        "sample_menu_uz": "Nonushta: omlet va ko'k somsa. Tushlik: tovuq palov va achichuk. Kechki: baliq va salat.",
        "allowed_methods": ["qaynatilgan", "bug'da", "dimlangan", "xom sabzavot", "gril"],
        "banned_methods": ["qovurilgan", "dudlangan"],
        "sodium_limit_mg": 2300, "sugar_limit_g": 35, "fiber_target_g": 28, "meal_count": 4,
        "allow_note": "muvozanatli oqsil, sekin uglevod va foydali yog'lar manbai",
        "slots": {
            "breakfast": {
                "allow": ["Sabzavotli omlet", "Suli yormasi bo'tqasi", "Tvorog, asal va o'rik", "Ko'k somsa (parhez)"],
                "limit": ["Xorazmcha patir non"],
                "avoid": ["Shirinliklar va shakar", "Energetik ichimliklar"],
            },
            "lunch": {
                "allow": ["Tovuq palov (yengil)", "Moshxo'rda", "Grechka va tovuq ko'kragi", "Achichuk salati"],
                "limit": ["Choyxona palov"],
                "avoid": ["Qovurma lag'mon"],
            },
            "supper": {
                "allow": ["Amudaryo balig'i (bug'da/grilda)", "Dimlama", "Bodring, pomidor va suzma salati", "Tok bargidan do'lma"],
                "limit": ["Qaynatma chuchvara"],
                "avoid": ["Dudlangan go'sht", "Sho'r tuzlamalar"],
            },
            "snack": {
                "allow": ["Qatiq (uy qatig'i)", "Sovuq ayron", "Yong'oq va quritilgan o'rik gazagi"],
                "limit": ["Asal"],
                "avoid": ["Gazlangan shirin ichimliklar", "Alkogolli ichimliklar", "Gumma (Xorazmcha)"],
            },
        },
    },
]

ALLERGEN_MAP = {
    "Sut": ["sut", "laktoza"],
    "Qatiq": ["sut", "laktoza"],
    "Tvorog": ["sut", "laktoza"],
    "Suzma": ["sut", "laktoza"],
    "Sariyog'": ["sut", "laktoza"],
    "Tuxum": ["tuxum"],
    "Bug'doy": ["gluten"],
    "Suli": ["gluten"],
    "Non": ["gluten"],
    "Somsa": ["gluten"],
    "Lag'mon": ["gluten"],
    "Manti": ["gluten"],
    "Chuchvara": ["gluten"],
    "Barak": ["gluten"],
    "Xonim": ["gluten"],
    "Ugra": ["gluten"],
    "Baliq": ["baliq"],
    "Noxat": ["dukkak"],
    "Mosh": ["dukkak"],
    "Asal": ["asal"],
    "Yong'oq": ["yong'oq"],
    "Yeryong'oq": ["yong'oq"],
}


def _tags_for(name: str) -> list[str]:
    tags: list[str] = []
    norm_name = normalize_uzbek_latin(name)
    for key, values in ALLERGEN_MAP.items():
        if normalize_uzbek_latin(key) in norm_name:
            for value in values:
                if value not in tags:
                    tags.append(value)
    return tags


def _portion_for(name: str, dish: Dish | None) -> float:
    if dish is not None and dish.default_portion_g:
        return float(dish.default_portion_g)
    lower = name.lower()
    if any(word in lower for word in ("yog'", "asal", "ziravor")):
        return 15.0
    if "yong'oq" in lower or "yeryong'oq" in lower:
        return 25.0
    if "tuxum" in lower or "o'rik" in lower:
        return 100.0 if "tuxum" in lower else 40.0
    if any(word in lower for word in ("go'sht", "tovuq", "baliq", "jigar")):
        return 150.0
    if any(word in lower for word in ("sut", "qatiq", "tvorog", "suzma", "choy", "qahva", "ichimlik", "suv")):
        return 200.0
    if any(word in lower for word in ("guruch", "grechka", "suli", "yorma")):
        return 150.0
    return 180.0


def _resolve_food_provenance(
    db: Session, name: str
) -> tuple[Dish | None, Ingredient | None]:
    norm = normalize_uzbek_latin(name)
    dish = db.scalar(select(Dish).where(Dish.name_normalized == norm))
    if dish is None:
        dish = db.scalar(select(Dish).where(Dish.name_uz == name))
    ingredient = db.scalar(select(Ingredient).where(Ingredient.name_normalized == norm))
    if ingredient is None:
        ingredient = db.scalar(select(Ingredient).where(Ingredient.name_uz == name))
    return dish, ingredient


def seed_diet_tables(db: Session) -> None:
    """Idempotently seed/upsert 15 Pevzner tables, detailed condition catalog, and meal-specific slot rules."""
    for slug, name_uz, category, table_id, weight, description_uz in CONDITIONS:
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
                    description_uz=description_uz,
                )
            )
        else:
            existing.name_uz = name_uz
            existing.category = category
            existing.default_diet_table_id = table_id
            existing.priority_weight = weight
            if not existing.description_uz:
                existing.description_uz = description_uz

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
        elif not table.verified_by_dietitian and table.review_status == "pending_medical_review":
            table.title_uz = config["title_uz"]
            table.summary_uz = config["summary_uz"]
            table.indications_uz = config["indications_uz"]
            table.allowed_uz = config["allowed_uz"]
            table.avoid_uz = config["avoid_uz"]
            table.sample_menu_uz = config["sample_menu_uz"]
            table.allowed_methods = config["allowed_methods"]
            table.banned_methods = config["banned_methods"]
            table.sodium_limit_mg = config["sodium_limit_mg"]
            table.sugar_limit_g = config["sugar_limit_g"]
            table.fiber_target_g = config["fiber_target_g"]
            table.recommended_meal_count = config["meal_count"]

        existing_rows = db.scalars(
            select(DietTableSlotRule).where(DietTableSlotRule.diet_table_id == config["id"])
        ).all()
        if not table.verified_by_dietitian:
            for orphan in existing_rows:
                if orphan.dish_id is None and orphan.ingredient_id is None:
                    db.delete(orphan)
            db.flush()
            existing_rows = [
                r for r in existing_rows if not (r.dish_id is None and r.ingredient_id is None)
            ]

        by_key: dict[tuple[str, str, str], DietTableSlotRule] = {
            (r.meal_slot, r.rule_type, normalize_uzbek_latin(r.food_name_uz)): r
            for r in existing_rows
        }

        curated_keys: set[tuple[str, str, str]] = set()
        slots_cfg: dict[str, dict[str, list[str]]] = config["slots"]  # type: ignore[assignment]
        for slot_name, buckets in slots_cfg.items():
            for rule_type in ("allow", "limit", "avoid"):
                for name in buckets.get(rule_type, []):
                    key = (slot_name, rule_type, normalize_uzbek_latin(name))
                    curated_keys.add(key)
                    dish, ingredient = _resolve_food_provenance(db, name)
                    portion = _portion_for(name, dish)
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
                        if ingredient.allergen_tag not in tags:
                            tags.append(ingredient.allergen_tag)
                    if dish is not None:
                        for allergen in dish.allergens:
                            if allergen not in tags:
                                tags.append(allergen)

                    method = (
                        (config["banned_methods"][0] if config["banned_methods"] else "qovurilgan")
                        if rule_type == "avoid"
                        else (
                            "o'lchovli"
                            if rule_type == "limit"
                            else (config["allowed_methods"][0] if config["allowed_methods"] else "qaynatilgan")
                        )
                    )
                    if rule_type == "avoid" and "qovur" not in name.lower() and dish is not None:
                        if "dudlan" in name.lower():
                            method = "dudlangan"
                    reason_uz = _reason_for(
                        rule_type,
                        name,
                        str(config["title_uz"]),
                        str(config["allow_note"]),
                    )

                    existing_rule = by_key.get(key)
                    if existing_rule is None:
                        rule = DietTableSlotRule(
                            diet_table_id=config["id"],
                            meal_slot=slot_name,
                            rule_type=rule_type,
                            food_name_uz=name,
                            dish_id=dish.id if dish else None,
                            ingredient_id=ingredient.id if ingredient else None,
                            portion_g=portion,
                            portion_unit=dish.default_portion_unit if dish else "g",
                            kcal=kcal,
                            protein_g=protein,
                            fat_g=fat,
                            carbs_g=carbs,
                            cooking_method=method,
                            allergen_tags=sorted(set(tags)),
                            food_tags=[rule_type],
                            reason_uz=reason_uz,
                            priority=100 if rule_type == "avoid" else (60 if rule_type == "limit" else 50),
                        )
                        db.add(rule)
                        by_key[key] = rule
                    else:
                        if existing_rule.dish_id is None and dish is not None:
                            existing_rule.dish_id = dish.id
                        if existing_rule.ingredient_id is None and ingredient is not None:
                            existing_rule.ingredient_id = ingredient.id
                        if "Shu sababli cheklanadi" in existing_rule.reason_uz or not existing_rule.reason_uz:
                            existing_rule.reason_uz = reason_uz
                        if not existing_rule.allergen_tags and tags:
                            existing_rule.allergen_tags = sorted(set(tags))

        # Remove old unverified broad-slot duplicates that are not in the curated meal-specific matrix
        if not table.verified_by_dietitian and table.review_status == "pending_medical_review":
            for old_key, old_rule in list(by_key.items()):
                if old_key not in curated_keys and old_rule.id is not None:
                    db.delete(old_rule)

    db.commit()


def seed_demo_onboarding(db: Session) -> None:
    """Seed completed onboarding, structured rows, and deterministic assignments for demo B2C personas."""
    from app.services.diet_engine import (
        evaluate_assignment,
        get_active_assignment,
        sync_user_and_profile_from_onboarding,
    )

    demo_configs = {
        "free@nutriai.uz": {
            "conditions": [{"slug": "gastritis_high_acid", "status": "active"}],
            "allergies": [{"slug": "yong'oq", "name_uz": "Yong'oq", "severity": "allergy"}],
            "goal": "lose_weight",
            "wake_time": "07:00",
            "work_start": "09:00",
            "work_end": "18:00",
            "sleep_time": "23:00",
            "shift_type": "standard_day",
            "occupation": "office_desk",
            "meals_per_day": 5,
            "water_baseline_ml": 1500,
            "is_pregnant": False,
            "medications": "",
        },
        "premium@nutriai.uz": {
            "conditions": [{"slug": "diabetes_type_2", "status": "active"}],
            "allergies": [],
            "goal": "maintain",
            "wake_time": "06:30",
            "work_start": "08:30",
            "work_end": "17:30",
            "sleep_time": "22:30",
            "shift_type": "standard_day",
            "occupation": "office_desk",
            "meals_per_day": 5,
            "water_baseline_ml": 2000,
            "is_pregnant": False,
            "medications": "",
        },
        "nightshift@nutriai.uz": {
            "conditions": [{"slug": "obesity", "status": "active"}],
            "allergies": [],
            "goal": "lose_weight",
            "wake_time": "15:00",
            "work_start": "21:00",
            "work_end": "06:00",
            "sleep_time": "08:00",
            "shift_type": "night_shift",
            "occupation": "night_operations",
            "meals_per_day": 4,
            "water_baseline_ml": 2200,
            "is_pregnant": False,
            "medications": "",
        },
        "conflict@nutriai.uz": {
            "conditions": [
                {"slug": "kidney_disease", "status": "active"},
                {"slug": "underweight_recovery", "status": "active"},
            ],
            "allergies": [],
            "goal": "gain_weight",
            "wake_time": "07:30",
            "work_start": "09:00",
            "work_end": "17:00",
            "sleep_time": "22:30",
            "shift_type": "standard_day",
            "occupation": "healthcare",
            "meals_per_day": 5,
            "water_baseline_ml": 1800,
            "is_pregnant": True,
            "medications": "",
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
                "gender": profile.gender if profile else ("male" if email == "nightshift@nutriai.uz" else "female"),
                "age": profile.age if profile else 28,
                "city": "Urganch",
                "delivery_zone_id": 1,
            },
            "metrics": {
                "height_cm": profile.height_cm if profile else (178.0 if email == "nightshift@nutriai.uz" else 165.0),
                "current_weight_kg": profile.current_weight_kg if profile else (96.0 if email == "nightshift@nutriai.uz" else (52.0 if email == "conflict@nutriai.uz" else 72.4)),
                "target_weight_kg": profile.target_weight_kg if profile else (80.0 if email == "nightshift@nutriai.uz" else (58.0 if email == "conflict@nutriai.uz" else 65.0)),
                "goal": config["goal"],
                "pace": "moderate",
            },
            "schedule": {
                "wake_time": config["wake_time"],
                "sleep_time": config["sleep_time"],
                "work_start": config["work_start"],
                "work_end": config["work_end"],
                "shift_type": config["shift_type"],
                "occupation": config["occupation"],
                "activity_level": profile.activity_level if profile else "moderate",
                "meals_per_day": config["meals_per_day"],
                "eating_style": "balanced",
                "water_baseline_ml": config["water_baseline_ml"],
            },
            "medical": {
                "conditions": config["conditions"],
                "no_conditions": False,
                "is_pregnant": config["is_pregnant"],
                "is_breastfeeding": False,
                "medications": config["medications"],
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
        sync_user_and_profile_from_onboarding(db, user, row)
        db.flush()
        evaluate_assignment(db, user, trigger_reason="Demo profili seed qilindi", commit=False)
        db.commit()
