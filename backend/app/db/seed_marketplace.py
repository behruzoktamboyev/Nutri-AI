from datetime import date, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.money import calculate_order_financials
from app.core.security import SubscriptionTier, UserRole, hash_secret_value, verify_secret_value
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.dish import Dish
from app.db.models.marketplace import (
    KitchenMenuItem,
    Order,
    OrderItem,
    PartnerKitchen,
    PaymentTransaction,
)
from app.db.models.platform import DeliveryZone
from app.db.models.subscription import PromoCode
from app.services.food_log_service import DeliveredOrderLogItem, auto_log_delivered_order


def _m(
    slug: str,
    title_uz: str,
    category: str,
    meal_slot: str,
    weight_g: int,
    kcal: int,
    p: float,
    f: float,
    c: float,
    price_uzs: int,
    ingredients_uz: list[str],
    *,
    tags: list[str] | None = None,
    allergens: list[str] | None = None,
    stock: int = 25,
) -> dict[str, object]:
    return {
        "dish_slug": slug,
        "title_uz": title_uz,
        "category": category,
        "meal_slot": meal_slot,
        "weight_g": weight_g,
        "kcal": kcal,
        "protein_g": p,
        "fat_g": f,
        "carbs_g": c,
        "price_uzs": price_uzs,
        "ingredients_uz": ingredients_uz,
        "dietary_tags": tags or ["halol", "balanced"],
        "allergens": allergens or [],
        "daily_stock_qty": stock,
    }


SEED_KITCHENS: tuple[dict[str, object], ...] = (
    {
        "slug": "xorazm-fit-oshxona",
        "name_uz": "Xorazm Fit Oshxona",
        "description_uz": "Urganch markazida har bir grammi o'lchangan parhez o'zbek taomlari.",
        "address_uz": "Urganch sh., Al-Xorazmiy ko'chasi 18",
        "zone_slugs": ["urganch-markaz", "al-xorazmiy"],
        "working_hours": "08:30-22:00",
        "avg_prep_minutes": 25,
        "rating": 4.9,
        "ratings_count": 42,
        "portion_accuracy_pct": 99.0,
        "commission_rate_bps": 1200,
        "items": [
            _m("tovuq-palov-yengil", "Tovuq palov (standart 320g)", "asosiy_taom", "tushlik", 320, 530, 30.1, 14.7, 69.8, 32000, ["Lazer guruch", "Tovuq ko'kragi", "Sariq sabzi", "Zaytun/paxta yog'i"], tags=["halol", "balanced", "high_protein"]),
            _m("tovuq-shashlik", "Gril tovuq shashlik va sabzavotlar", "asosiy_taom", "kechki_ovqat", 260, 355, 43.0, 10.4, 14.5, 34000, ["Tovuq ko'kragi", "Pomidor", "Bodring", "Piyoz"], tags=["halol", "lose", "high_protein"]),
            _m("grechka-tovuq-kokrak", "Grechka va bug'langan tovuq", "asosiy_taom", "tushlik", 320, 454, 44.2, 8.3, 50.6, 28000, ["Grechka", "Tovuq ko'kragi", "Ko'katlar"], tags=["halol", "lose", "high_protein"]),
            _m("suli-yormasi-botqasi", "Suli yormasi bo'tqasi va o'rik", "nonushta", "nonushta", 280, 330, 12.3, 7.3, 53.8, 18000, ["Suli yormasi", "Sut 2.5%", "Quritilgan o'rik"], tags=["halol", "lose"], allergens=["gluten", "sut"]),
            _m("tovuq-shorva", "Yog'siz tovuq sho'rva", "shorva", "kechki_ovqat", 400, 264, 27.2, 8.0, 20.8, 24000, ["Tovuq soni", "Kartoshka", "Sabzi", "Shivit"], tags=["halol", "lose"]),
            _m("bodring-pomidor-suzma", "Bodring, pomidor va suzma salati", "salat", "tamaddi", 200, 92, 6.8, 3.0, 9.2, 14000, ["Bodring", "Pomidor", "Suzma"], tags=["halol", "lose"], allergens=["sut"]),
            _m("tvorog-va-asal", "Tvorog, o'rik va asal boks", "nonushta", "nonushta", 180, 230, 22.7, 6.5, 20.2, 19000, ["Tvorog 5%", "O'rik", "Asal"], tags=["halol", "high_protein"], allergens=["sut"]),
        ],
    },
    {
        "slug": "al-xorazmiy-parhez",
        "name_uz": "Al-Xorazmiy Parhez Taomlar",
        "description_uz": "An'anaviy Xorazm taomlarining muvozanatli va yengil porsiyalari.",
        "address_uz": "Urganch sh., Al-Xorazmiy shaharchasi 4-bino",
        "zone_slugs": ["al-xorazmiy", "urdu-hududi"],
        "working_hours": "09:00-21:30",
        "avg_prep_minutes": 30,
        "rating": 4.8,
        "ratings_count": 31,
        "portion_accuracy_pct": 97.5,
        "commission_rate_bps": 1300,
        "items": [
            _m("shivit-oshi-xorazm", "Shivit oshi (Xorazmcha 340g)", "asosiy_taom", "tushlik", 340, 558, 25.8, 17.7, 74.1, 33000, ["Shivitli xamir", "Mol go'shti", "Kartoshka", "Qatiq"], tags=["halol", "balanced"], allergens=["gluten", "sut"]),
            _m("tuxum-barak-xorazm", "Tuxum barak (standart 260g)", "asosiy_taom", "tushlik", 260, 473, 23.1, 16.1, 58.8, 27000, ["Bug'doy uni", "Tuxum", "Sut"], tags=["halol", "balanced"], allergens=["gluten", "tuxum", "sut"]),
            _m("qovoqli-manti", "Bug'da pishirilgan qovoqli manti", "asosiy_taom", "kechki_ovqat", 280, 454, 12.9, 10.6, 76.2, 26000, ["Bug'doy uni", "Qovoq", "Piyoz"], tags=["halol", "lose"], allergens=["gluten"]),
            _m("mastava", "Mastava (o'lchangan kosa 400g)", "shorva", "kechki_ovqat", 400, 416, 20.8, 13.6, 52.0, 26000, ["Mol go'shti", "Guruch", "Sabzi", "Pomidor", "Qatiq"], tags=["halol", "balanced"]),
            _m("qaynatma-tuxum-kokat", "Qaynatma tuxum va ko'katli nonushta", "nonushta", "nonushta", 180, 202, 17.3, 13.7, 3.2, 15000, ["Tuxum", "Bodring", "Ko'katlar"], tags=["halol", "lose", "high_protein"], allergens=["tuxum"]),
            _m("suzma-kokat", "Suzma va ko'katlar tamaddisi", "tamaddi", "tamaddi", 150, 138, 15.9, 5.4, 6.3, 12000, ["Suzma", "Shivit"], tags=["halol", "lose", "high_protein"], allergens=["sut"]),
        ],
    },
    {
        "slug": "urdu-soglom-tushlik",
        "name_uz": "UrDU Sog'lom Tushlik",
        "description_uz": "Talabalar va mutaxassislar uchun hamyonbop standart porsiyali tushliklar.",
        "address_uz": "Urganch sh., Hamid Olimjon ko'chasi 14",
        "zone_slugs": ["urdu-hududi", "urganch-markaz"],
        "working_hours": "08:00-21:00",
        "avg_prep_minutes": 20,
        "rating": 4.7,
        "ratings_count": 28,
        "portion_accuracy_pct": 96.8,
        "commission_rate_bps": 1250,
        "items": [
            _m("guruch-bugda-kotlet", "Guruch va bug'langan mol kotleti", "asosiy_taom", "tushlik", 320, 486, 36.5, 13.4, 55.0, 29000, ["Guruch", "Mol go'shti", "Sabzi", "Piyoz"], tags=["halol", "balanced", "high_protein"]),
            _m("moshxorda", "Moshxo'rda (oqsilga boy kosa)", "shorva", "tushlik", 400, 448, 25.6, 12.0, 59.2, 25000, ["Mosh", "Guruch", "Mol go'shti", "Sabzi"], tags=["halol", "balanced"]),
            _m("xonim", "Sabzavot va go'shtli xonim", "asosiy_taom", "kechki_ovqat", 300, 474, 15.6, 12.0, 75.0, 25000, ["Bug'doy uni", "Kartoshka", "Mol go'shti"], tags=["halol", "balanced"], allergens=["gluten"]),
            _m("sutli-guruch-botqa", "Shirguruch (sutli guruch bo'tqa)", "nonushta", "nonushta", 280, 297, 9.0, 6.2, 51.0, 15000, ["Guruch", "Sut 2.5%", "Asal"], tags=["halol", "gain"], allergens=["sut"]),
            _m("kok-somsa", "Ko'k somsa (2 dona, pechda)", "pishiriq", "tamaddi", 140, 274, 8.1, 7.6, 42.7, 14000, ["Bug'doy uni", "Ismaloq va ko'katlar"], tags=["halol", "lose"], allergens=["gluten"]),
            _m("achichuk", "Achichuk salati (180g)", "salat", "tamaddi", 180, 43, 1.8, 0.4, 8.6, 10000, ["Pomidor", "Piyoz", "Shivit"], tags=["halol", "lose"]),
        ],
    },
    {
        "slug": "jayhun-gril-balans",
        "name_uz": "Jayhun Gril va Balans",
        "description_uz": "Amudaryo balig'i, yog'siz gril go'shtlar va yuqori oqsilli parhez taomlar.",
        "address_uz": "Urganch sh., Pahlavon Mahmud ko'chasi 52",
        "zone_slugs": ["urganch-markaz", "gaybu-janubiy"],
        "working_hours": "10:00-23:00",
        "avg_prep_minutes": 35,
        "rating": 4.9,
        "ratings_count": 53,
        "portion_accuracy_pct": 98.5,
        "commission_rate_bps": 1400,
        "items": [
            _m("qovurilgan-amudaryo-baliq", "Amudaryo balig'i (gril 240g)", "asosiy_taom", "kechki_ovqat", 240, 322, 47.0, 13.0, 4.3, 45000, ["Amudaryo sudak balig'i", "Limon", "Zaytun yog'i"], tags=["halol", "lose", "high_protein"], allergens=["baliq"]),
            _m("mol-goshtli-shashlik", "Yog'siz mol go'shtli shashlik", "asosiy_taom", "tushlik", 200, 392, 40.0, 24.4, 3.0, 39000, ["Mol go'shti", "Piyoz", "Ko'katlar"], tags=["halol", "high_protein"]),
            _m("ijjan-xorazm", "Ijjan (Xorazmcha mol go'shti 220g)", "asosiy_taom", "tushlik", 220, 405, 39.2, 23.3, 8.4, 42000, ["Mol go'shti", "Piyoz", "Pomidor"], tags=["halol", "high_protein"]),
            _m("dimlama", "Mol go'shtli sabzavotli dimlama", "asosiy_taom", "kechki_ovqat", 380, 448, 25.8, 18.2, 45.6, 36000, ["Mol go'shti", "Kartoshka", "Karam", "Sabzi"], tags=["halol", "balanced"]),
            _m("sabzavotli-omlet", "Sabzavotli omlet va ko'katlar", "nonushta", "nonushta", 200, 236, 17.6, 15.2, 6.4, 18000, ["Tuxum", "Pomidor", "Bulg'or qalampiri"], tags=["halol", "lose", "high_protein"], allergens=["tuxum", "sut"]),
            _m("baqlajonli-salat", "Pishirilgan baqlajonli salat", "salat", "tamaddi", 200, 136, 3.6, 7.2, 14.4, 17000, ["Baqlajon", "Pomidor", "Bulg'or qalampiri"], tags=["halol", "lose"]),
            _m("ayron-sovuq", "Sovuq ko'katli ayron (250ml)", "ichimlik", "tamaddi", 250, 85, 5.0, 3.8, 7.5, 8000, ["Qatiq", "Shivit"], tags=["halol", "lose"], allergens=["sut"]),
        ],
    },
    {
        "slug": "xiva-darvoza-milliy-parhez",
        "name_uz": "Xiva Darvoza Milliy Parhez",
        "description_uz": "Janubiy Urganch va G'aybu hududi uchun kaloriyasi nazorat qilingan milliy taomlar.",
        "address_uz": "Urganch sh., Xiva ko'chasi 88",
        "zone_slugs": ["gaybu-janubiy", "al-xorazmiy", "urganch-markaz"],
        "working_hours": "09:00-22:00",
        "avg_prep_minutes": 35,
        "rating": 4.6,
        "ratings_count": 19,
        "portion_accuracy_pct": 97.0,
        "commission_rate_bps": 1500,
        "items": [
            _m("choyxona-palov", "Choyxona palov (nazoratli 350g)", "asosiy_taom", "tushlik", 350, 728, 25.2, 34.3, 78.4, 38000, ["Alanga guruch", "Mol go'shti", "Sariq sabzi", "Piyoz"], tags=["halol", "gain"]),
            _m("samarqand-zigir-osh", "Zig'ir yog'li palov (340g)", "asosiy_taom", "tushlik", 340, 673, 23.8, 31.3, 73.1, 39000, ["Lazer guruch", "Mol go'shti", "Zig'ir yog'i", "Noxat"], tags=["halol", "gain"]),
            _m("goshtli-manti", "Mol go'shtli manti (4 dona / 280g)", "asosiy_taom", "kechki_ovqat", 280, 602, 25.8, 22.4, 72.8, 32000, ["Bug'doy uni", "Mol go'shti", "Piyoz"], tags=["halol", "balanced"], allergens=["gluten"]),
            _m("qoy-goshtli-shorva", "Qo'y go'shtli sho'rva (400g)", "shorva", "kechki_ovqat", 400, 352, 24.8, 17.6, 23.2, 33000, ["Qo'y go'shti", "Kartoshka", "Sabzi", "Piyoz"], tags=["halol", "balanced"]),
            _m("suyuq-lagmon", "Cho'zma lag'mon (420g)", "shorva", "tushlik", 420, 512, 26.9, 16.0, 65.5, 31000, ["Bug'doy uni", "Mol go'shti", "Bulg'or qalampiri", "Pomidor"], tags=["halol", "balanced"], allergens=["gluten"]),
            _m("tok-dolma", "Tok bargidan do'lma (280g)", "asosiy_taom", "kechki_ovqat", 280, 431, 24.6, 17.4, 43.7, 32000, ["Tok bargi", "Mol go'shti", "Guruch", "Qatiq"], tags=["halol", "balanced"]),
        ],
    },
)


def seed_marketplace_and_subscriptions(db: Session, settings: Settings | None = None) -> None:
    """Idempotently seed 5 Urganch kitchens (32 standardized menu items), promos, and sample orders."""
    cfg = settings or get_settings()
    # 1. Seed Kitchen owner demo user
    kitchen_user = db.scalar(select(User).where(User.phone_e164 == "+998900000004"))
    if kitchen_user is None:
        kitchen_user = User(
            phone_e164="+998900000004",
            email="kitchen@nutriai.uz",
            full_name="Xorazm Fit Oshxona Rahbari",
            password_hash=hash_secret_value(cfg.demo_password),
            role=UserRole.KITCHEN.value,
            subscription_tier=SubscriptionTier.FREE.value,
            is_active=True,
        )
        db.add(kitchen_user)
        db.flush()
    elif not kitchen_user.password_hash or not verify_secret_value(
        cfg.demo_password, kitchen_user.password_hash
    ):
        kitchen_user.password_hash = hash_secret_value(cfg.demo_password)

    zones = db.scalars(select(DeliveryZone)).all()
    zone_by_slug = {z.slug: z for z in zones}
    dishes = db.scalars(select(Dish)).all()
    dish_by_slug = {d.slug: d for d in dishes}

    # 2. Seed 5 Urganch Partner Kitchens + Standardized Menu Items
    existing_kitchen_slugs = set(db.scalars(select(PartnerKitchen.slug)).all())
    for idx, k_data in enumerate(SEED_KITCHENS):
        slug = str(k_data["slug"])
        if slug in existing_kitchen_slugs:
            continue
        served_ids = [
            zone_by_slug[z_slug].id
            for z_slug in k_data["zone_slugs"]  # type: ignore[attr-defined]
            if z_slug in zone_by_slug
        ]
        kitchen = PartnerKitchen(
            owner_user_id=kitchen_user.id if idx == 0 else None,
            slug=slug,
            name_uz=str(k_data["name_uz"]),
            description_uz=str(k_data["description_uz"]),
            address_uz=str(k_data["address_uz"]),
            city="Urganch",
            served_zone_ids=served_ids,
            working_hours=str(k_data["working_hours"]),
            avg_prep_minutes=int(k_data["avg_prep_minutes"]),
            rating=float(k_data["rating"]),
            ratings_count=int(k_data["ratings_count"]),
            portion_accuracy_pct=float(k_data["portion_accuracy_pct"]),
            commission_rate_bps=int(k_data["commission_rate_bps"]),
            approval_status="approved",
            is_active=True,
        )
        db.add(kitchen)
        db.flush()

        for item in k_data["items"]:  # type: ignore[attr-defined]
            dish = dish_by_slug.get(str(item["dish_slug"]))
            db.add(
                KitchenMenuItem(
                    kitchen_id=kitchen.id,
                    dish_id=dish.id if dish else None,
                    title_uz=str(item["title_uz"]),
                    description_uz=f"{item['title_uz']} — standartlashtirilgan porsiya ({item['weight_g']} g).",
                    category=str(item["category"]),
                    meal_slot=str(item["meal_slot"]),
                    dietary_tags=list(item["dietary_tags"]),
                    ingredients_uz=list(item["ingredients_uz"]),
                    allergens=list(item["allergens"]),
                    weight_g=int(item["weight_g"]),
                    kcal=int(item["kcal"]),
                    protein_g=float(item["protein_g"]),
                    fat_g=float(item["fat_g"]),
                    carbs_g=float(item["carbs_g"]),
                    price_uzs=int(item["price_uzs"]),
                    daily_stock_qty=int(item["daily_stock_qty"]),
                    image_url=dish.image_url if dish else None,
                    is_published=True,
                )
            )

    # Backfill missing image_url on existing menu items linked to a seeded dish
    dish_image_by_id = {d.id: d.image_url for d in dishes if d.image_url}
    if dish_image_by_id:
        for menu_item in db.scalars(
            select(KitchenMenuItem).where(
                KitchenMenuItem.dish_id.is_not(None),
            )
        ).all():
            target_url = dish_image_by_id.get(menu_item.dish_id)
            if target_url and (
                not menu_item.image_url or menu_item.image_url.endswith(".png")
            ):
                menu_item.image_url = target_url

    # 3. Seed Promo Codes
    for code, discount_pct, trial_days in (
        ("URGANCH30", 30, 0),
        ("XUSH50", 50, 0),
        ("PILOT7", 0, 7),
    ):
        if db.scalar(select(PromoCode).where(PromoCode.code == code)) is None:
            db.add(
                PromoCode(
                    code=code,
                    discount_pct=discount_pct,
                    trial_days=trial_days,
                    max_uses=500,
                    is_active=True,
                )
            )

    # 4. Seed Sample Orders across statuses for Demo B2C accounts
    if db.scalar(select(Order.id).limit(1)) is None:
        free_user = db.scalar(select(User).where(User.phone_e164 == "+998900000002"))
        prem_user = db.scalar(select(User).where(User.phone_e164 == "+998900000003"))
        first_kitchen = db.scalar(
            select(PartnerKitchen).where(PartnerKitchen.slug == "xorazm-fit-oshxona")
        )
        default_zone = zone_by_slug.get("urganch-markaz") or (zones[0] if zones else None)
        if free_user and prem_user and first_kitchen and default_zone:
            k_items = db.scalars(
                select(KitchenMenuItem).where(KitchenMenuItem.kitchen_id == first_kitchen.id)
            ).all()
            if len(k_items) >= 2:
                now = utc_now()
                # Delivered order for Premium user (auto-logged!)
                mi0 = k_items[0]
                snap1 = calculate_order_financials(
                    mi0.price_uzs, default_zone.delivery_fee_uzs, first_kitchen.commission_rate_bps or 1300
                )
                ord1 = Order(
                    order_number="NA-SEED-0001",
                    user_id=prem_user.id,
                    kitchen_id=first_kitchen.id,
                    delivery_zone_id=default_zone.id,
                    delivery_address_uz="Urganch sh., Al-Xorazmiy ko'chasi 22, 5-xonadon",
                    delivery_slot="lunch",
                    meal_slot="tushlik",
                    status="delivered",
                    subtotal_uzs=snap1.subtotal_uzs,
                    delivery_fee_uzs=snap1.delivery_fee_uzs,
                    total_uzs=snap1.total_uzs,
                    commission_rate_bps=snap1.commission_rate_bps,
                    commission_uzs=snap1.commission_uzs,
                    kitchen_payout_uzs=snap1.kitchen_payout_uzs,
                    confirmed_at=now - timedelta(hours=2),
                    preparing_at=now - timedelta(hours=1, minutes=45),
                    ready_at=now - timedelta(hours=1, minutes=20),
                    out_for_delivery_at=now - timedelta(hours=1),
                    delivered_at=now - timedelta(minutes=30),
                    auto_logged_at=now - timedelta(minutes=30),
                )
                db.add(ord1)
                db.flush()
                db.add(
                    OrderItem(
                        order_id=ord1.id,
                        menu_item_id=mi0.id,
                        dish_id=mi0.dish_id,
                        quantity=1,
                        title_uz=mi0.title_uz,
                        weight_g=mi0.weight_g,
                        kcal=mi0.kcal,
                        protein_g=mi0.protein_g,
                        fat_g=mi0.fat_g,
                        carbs_g=mi0.carbs_g,
                        unit_price_uzs=mi0.price_uzs,
                        line_total_uzs=mi0.price_uzs,
                    )
                )
                db.add(
                    PaymentTransaction(
                        user_id=prem_user.id,
                        order_id=ord1.id,
                        purpose="order",
                        provider="mock",
                        method="payme",
                        external_reference="mock-payme-NA-SEED-0001",
                        amount_uzs=snap1.total_uzs,
                        status="paid",
                        paid_at=now - timedelta(hours=2),
                    )
                )
                auto_log_delivered_order(
                    db,
                    user_id=prem_user.id,
                    order_id=ord1.id,
                    logged_date=date.today(),
                    meal_slot="tushlik",
                    items=[
                        DeliveredOrderLogItem(
                            title_uz=mi0.title_uz,
                            weight_g=float(mi0.weight_g),
                            kcal=mi0.kcal,
                            protein_g=mi0.protein_g,
                            fat_g=mi0.fat_g,
                            carbs_g=mi0.carbs_g,
                            dish_id=mi0.dish_id,
                        )
                    ],
                )

                # Preparing order for Free user
                mi1 = k_items[1]
                snap2 = calculate_order_financials(
                    mi1.price_uzs, default_zone.delivery_fee_uzs, first_kitchen.commission_rate_bps or 1300
                )
                ord2 = Order(
                    order_number="NA-SEED-0002",
                    user_id=free_user.id,
                    kitchen_id=first_kitchen.id,
                    delivery_zone_id=default_zone.id,
                    delivery_address_uz="Urganch sh., Mustaqillik ko'chasi 7",
                    delivery_slot="asap",
                    meal_slot="kechki_ovqat",
                    status="preparing",
                    subtotal_uzs=snap2.subtotal_uzs,
                    delivery_fee_uzs=snap2.delivery_fee_uzs,
                    total_uzs=snap2.total_uzs,
                    commission_rate_bps=snap2.commission_rate_bps,
                    commission_uzs=snap2.commission_uzs,
                    kitchen_payout_uzs=snap2.kitchen_payout_uzs,
                    confirmed_at=now - timedelta(minutes=15),
                    preparing_at=now - timedelta(minutes=5),
                )
                db.add(ord2)
                db.flush()
                db.add(
                    OrderItem(
                        order_id=ord2.id,
                        menu_item_id=mi1.id,
                        dish_id=mi1.dish_id,
                        quantity=1,
                        title_uz=mi1.title_uz,
                        weight_g=mi1.weight_g,
                        kcal=mi1.kcal,
                        protein_g=mi1.protein_g,
                        fat_g=mi1.fat_g,
                        carbs_g=mi1.carbs_g,
                        unit_price_uzs=mi1.price_uzs,
                        line_total_uzs=mi1.price_uzs,
                    )
                )
                db.add(
                    PaymentTransaction(
                        user_id=free_user.id,
                        order_id=ord2.id,
                        purpose="order",
                        provider="mock",
                        method="click",
                        external_reference="mock-click-NA-SEED-0002",
                        amount_uzs=snap2.total_uzs,
                        status="paid",
                        paid_at=now - timedelta(minutes=15),
                    )
                )

    db.commit()
