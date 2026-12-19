from datetime import date
import re

from fastapi.testclient import TestClient

from app.db.models.marketplace import KitchenMenuItem, PartnerKitchen
from app.db.session import SessionLocal
from app.main import app


def _login(client: TestClient, phone: str) -> dict[str, str]:
    res = client.post(
        "/api/v1/auth/login",
        json={"phone_e164": phone, "password": "NutriDemo123!"},
    )
    assert res.status_code == 200
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def test_urganch_kitchens_portion_validation_and_fits_remaining_macros() -> None:
    with TestClient(app) as client:
        # 1. Verify 5 Urganch kitchens seeded with 6-10 standardized menu items & zero Cyrillic
        kitchens_res = client.get("/api/v1/marketplace/kitchens")
        assert kitchens_res.status_code == 200
        kitchens = kitchens_res.json()
        assert len(kitchens) == 5
        assert all(k["city"] == "Urganch" for k in kitchens)
        assert not re.search(r"[\u0400-\u04FF]", kitchens_res.text)

        for k in kitchens:
            detail = client.get(f"/api/v1/marketplace/kitchens/{k['id']}")
            assert detail.status_code == 200
            items = detail.json()["menu_items"]
            assert 6 <= len(items) <= 10
            assert not re.search(r"[\u0400-\u04FF]", detail.text)
            for item in items:
                assert item["weight_g"] > 0
                assert item["kcal"] > 0
                assert item["price_uzs"] > 0
                assert len(item["ingredients_uz"]) >= 1

        # 2. Strict portion-standard validation blocks incomplete published menu item
        kitchen_h = _login(client, "+998900000004")
        first_kitchen_id = kitchens[0]["id"]
        bad_item = client.post(
            f"/api/v1/marketplace/kitchens/{first_kitchen_id}/menu-items",
            headers=kitchen_h,
            json={
                "title_uz": "To'liq bo'lmagan taom",
                "price_uzs": 25000,
                "is_published": True,
            },
        )
        assert bad_item.status_code == 422
        assert bad_item.json()["error_code"] == "VALIDATION_ERROR"
        assert "weight_g (> 0)" in bad_item.json()["details"]["missing_or_invalid"]

        # 3. fits_remaining_macros=true filters by remaining daily kcal
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "macro_filter@nutriai.uz", "password": "Password123"},
        )
        user_h = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        prof = client.put(
            "/api/v1/profile",
            headers=user_h,
            json={
                "age": 30,
                "gender": "female",
                "height_cm": 165.0,
                "current_weight_kg": 62.0,
                "target_weight_kg": 58.0,
                "activity_level": "light",
                "goal": "lose",
                "meals_per_day": 3,
            },
        )
        target_kcal = prof.json()["effective_target_kcal"]
        # Consume most of today's calories so only ~250 kcal remain
        client.post(
            "/api/v1/logs/manual",
            headers=user_h,
            json={
                "meal_slot": "tushlik",
                "title_uz": "Katta tushlik",
                "weight_g": 500,
                "kcal": target_kcal - 250,
                "protein_g": 40,
                "fat_g": 20,
                "carbs_g": 120,
            },
        )
        fitting = client.get(
            "/api/v1/marketplace/menu-items",
            params={"fits_remaining_macros": "true"},
            headers=user_h,
        )
        assert fitting.status_code == 200
        fitted_items = fitting.json()
        assert len(fitted_items) >= 1
        assert all(i["kcal"] <= 250 for i in fitted_items)

        # 4. Meal-plan-to-order bridge (±10% kcal match & bundle checkout)
        plan = client.post(
            "/api/v1/meal-plans/generate",
            headers=user_h,
            json={"days": 1},
        ).json()
        plan_item = plan["days"][0]["items"][0]
        matches_res = client.get(
            f"/api/v1/marketplace/meal-plan-matches/{plan_item['id']}",
            headers=user_h,
        )
        assert matches_res.status_code == 200
        for match in matches_res.json():
            assert match["kcal_diff_pct"] <= 10.0


def test_cart_checkout_commission_snapshot_lifecycle_autolog_and_review() -> None:
    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "buyer_urganch@nutriai.uz", "password": "Password123"},
        )
        assert reg.status_code == 201
        user_h = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        kitchen_h = _login(client, "+998900000004")

        zones = client.get("/api/v1/meta").json()["delivery_zones"]
        zone = zones[0]

        kitchens = client.get(
            "/api/v1/marketplace/kitchens",
            params={"delivery_zone_id": zone["id"]},
        ).json()
        kitchen1 = kitchens[0]
        k1_detail = client.get(f"/api/v1/marketplace/kitchens/{kitchen1['id']}").json()
        menu_item = k1_detail["menu_items"][0]
        initial_stock = menu_item["daily_stock_qty"]

        # Add to cart
        cart_res = client.post(
            "/api/v1/cart/items",
            headers=user_h,
            json={"menu_item_id": menu_item["id"], "quantity": 2},
        )
        assert cart_res.status_code == 201
        assert cart_res.json()["subtotal_uzs"] == menu_item["price_uzs"] * 2

        # Mixing kitchens in cart blocked unless replace_cart=true
        other_kitchen = next(k for k in kitchens if k["id"] != kitchen1["id"])
        other_item = client.get(f"/api/v1/marketplace/kitchens/{other_kitchen['id']}").json()[
            "menu_items"
        ][0]
        conflict = client.post(
            "/api/v1/cart/items",
            headers=user_h,
            json={"menu_item_id": other_item["id"], "quantity": 1},
        )
        assert conflict.status_code == 409
        assert conflict.json()["error_code"] == "CONFLICT"

        # Checkout with Payme
        checkout = client.post(
            "/api/v1/orders/checkout",
            headers=user_h,
            json={
                "delivery_zone_id": zone["id"],
                "delivery_address_uz": "Urganch sh., Al-Xorazmiy 15",
                "delivery_slot": "lunch",
                "meal_slot": "tushlik",
                "payment_method": "payme",
                "notes": "Darvoza oldida qo'ng'iroq qiling",
            },
        )
        assert checkout.status_code == 201
        order = checkout.json()
        order_id = order["id"]

        expected_subtotal = menu_item["price_uzs"] * 2
        expected_fee = zone["delivery_fee_uzs"]
        bps = order["commission_rate_bps"]
        expected_comm = (expected_subtotal * bps + 5000) // 10000
        expected_payout = expected_subtotal - expected_comm

        assert isinstance(order["subtotal_uzs"], int)
        assert order["subtotal_uzs"] == expected_subtotal
        assert order["delivery_fee_uzs"] == expected_fee
        assert order["total_uzs"] == expected_subtotal + expected_fee
        assert 1200 <= bps <= 1500
        assert order["commission_uzs"] == expected_comm
        assert order["kitchen_payout_uzs"] == expected_payout
        assert order["payment"]["method"] == "payme"
        assert order["payment"]["status"] == "paid"

        # Verify stock decremented
        after_stock = client.get(f"/api/v1/marketplace/kitchens/{kitchen1['id']}").json()[
            "menu_items"
        ][0]["daily_stock_qty"]
        assert after_stock == initial_stock - 2

        # Mutate menu item price & kitchen commission in DB and verify historical order stays immutable
        with SessionLocal() as db:
            db_item = db.get(KitchenMenuItem, menu_item["id"])
            db_kitchen = db.get(PartnerKitchen, kitchen1["id"])
            assert db_item is not None and db_kitchen is not None
            orig_price = db_item.price_uzs
            orig_bps = db_kitchen.commission_rate_bps
            db_item.price_uzs = orig_price + 20000
            db_kitchen.commission_rate_bps = 1500
            db.commit()

        fetched = client.get(f"/api/v1/orders/{order_id}", headers=user_h).json()
        assert fetched["subtotal_uzs"] == expected_subtotal
        assert fetched["commission_rate_bps"] == bps
        assert fetched["items"][0]["unit_price_uzs"] == orig_price

        # Restore DB price/bps
        with SessionLocal() as db:
            db_item = db.get(KitchenMenuItem, menu_item["id"])
            db_kitchen = db.get(PartnerKitchen, kitchen1["id"])
            assert db_item is not None and db_kitchen is not None
            db_item.price_uzs = orig_price
            db_kitchen.commission_rate_bps = orig_bps
            db.commit()

        # Cannot review before delivery
        early_rev = client.post(
            f"/api/v1/orders/{order_id}/review",
            headers=user_h,
            json={"rating": 5, "portion_accurate": True},
        )
        assert early_rev.status_code == 409

        # Advance order through full lifecycle via kitchen & demo-advance -> delivered auto-logs!
        for next_st in ("confirmed", "preparing", "ready", "out_for_delivery"):
            st_res = client.patch(
                f"/api/v1/orders/{order_id}/status",
                headers=kitchen_h,
                json={"status": next_st},
            )
            assert st_res.status_code == 200
            assert st_res.json()["status"] == next_st

        # Final transition to delivered triggers auto_log_delivered_order immediately
        deliv_res = client.post(f"/api/v1/orders/{order_id}/demo-advance", headers=user_h)
        assert deliv_res.status_code == 200
        deliv_order = deliv_res.json()
        assert deliv_order["status"] == "delivered"
        assert deliv_order["delivered_at"] is not None
        assert deliv_order["auto_logged_at"] is not None

        daily = client.get(
            "/api/v1/logs/daily",
            params={"date": date.today().isoformat()},
            headers=user_h,
        ).json()
        tushlik_entries = daily["slots"][1]["entries"]
        order_logs = [e for e in tushlik_entries if e["order_id"] == order_id]
        assert len(order_logs) == 1
        assert order_logs[0]["source_type"] == "partner_order"
        assert order_logs[0]["kcal"] == menu_item["kcal"] * 2
        assert order_logs[0]["weight_g"] == float(menu_item["weight_g"] * 2)

        # Post-delivery review with portion_accurate=True
        rev_res = client.post(
            f"/api/v1/orders/{order_id}/review",
            headers=user_h,
            json={"rating": 5, "portion_accurate": True, "comment_uz": "Porsiya aniq!"},
        )
        assert rev_res.status_code == 201
        assert rev_res.json()["portion_accurate"] is True


def test_subscription_free_to_premium_upgrade_unlocks_gated_endpoints() -> None:
    with TestClient(app) as client:
        # Register fresh Free user
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "upgrade_me@nutriai.uz", "password": "Password123"},
        )
        assert reg.status_code == 201
        # Keep the SAME JWT issued when user was Free to prove live DB entitlement check!
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}

        plans = client.get("/api/v1/subscriptions/plans").json()["plans"]
        prem_plan = next(p for p in plans if p["tier"] == "premium")
        assert prem_plan["price_uzs"] == 39000

        # Blocked on PLAN-01 7-day & PHOTO-01 while Free
        assert (
            client.post("/api/v1/meal-plans/generate", headers=headers, json={"days": 7}).json()[
                "error_code"
            ]
            == "PREMIUM_REQUIRED"
        )
        assert (
            client.post(
                "/api/v1/photo-analyses/analyze",
                headers=headers,
                files={"file": ("palov.jpg", b"\xff\xd8\xff\xe0" + b"0" * 64, "image/jpeg")},
            ).json()["error_code"]
            == "PREMIUM_REQUIRED"
        )

        # Upgrade to Premium with URGANCH30 promo code (30% off 39000 -> 27300 UZS) via Click
        upg = client.post(
            "/api/v1/subscriptions/upgrade",
            headers=headers,
            json={"payment_method": "click", "promo_code": "URGANCH30"},
        )
        assert upg.status_code == 201
        upg_data = upg.json()
        assert upg_data["subscription"]["tier"] == "premium"
        assert upg_data["subscription"]["price_uzs"] == 27300
        assert upg_data["transaction"]["amount_uzs"] == 27300
        assert upg_data["transaction"]["status"] == "paid"

        # Billing history shows the integer UZS charge
        history = client.get("/api/v1/subscriptions/billing-history", headers=headers).json()
        assert len(history) == 1
        assert history[0]["amount_uzs"] == 27300

        # Existing token now immediately unlocks 7-day plans and photo analysis!
        plan_7d = client.post(
            "/api/v1/meal-plans/generate",
            headers=headers,
            json={"days": 7},
        )
        assert plan_7d.status_code == 201
        assert plan_7d.json()["days_count"] == 7

        photo_res = client.post(
            "/api/v1/photo-analyses/analyze",
            headers=headers,
            files={"file": ("palov.jpg", b"\xff\xd8\xff\xe0" + b"0" * 64, "image/jpeg")},
        )
        assert photo_res.status_code == 201

        # Immediate cancel reverts to Free and re-blocks gated endpoints
        cancel = client.post(
            "/api/v1/subscriptions/cancel",
            headers=headers,
            json={"immediate": True},
        )
        assert cancel.status_code == 200
        assert cancel.json()["tier"] == "free"
        assert (
            client.post("/api/v1/meal-plans/generate", headers=headers, json={"days": 7})
            .status_code
            == 403
        )
