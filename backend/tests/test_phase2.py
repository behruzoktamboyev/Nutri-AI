from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.main import app


def _login(client: TestClient, phone: str) -> dict[str, str]:
    res = client.post(
        "/api/v1/auth/login",
        json={"phone_e164": phone, "password": "NutriDemo123!"},
    )
    assert res.status_code == 200
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def test_kitchen_portal_clone_packing_label_ledger_and_rbac() -> None:
    with TestClient(app) as client:
        kitchen_h = _login(client, "+998900000004")
        free_h = _login(client, "+998900000002")

        # Cross-role RBAC: B2C user blocked from kitchen portal
        blocked = client.get("/api/v1/kitchen/profile", headers=free_h)
        assert blocked.status_code == 403
        assert blocked.json()["error_code"] == "FORBIDDEN_ROLE"

        # View & update kitchen profile
        prof = client.get("/api/v1/kitchen/profile", headers=kitchen_h).json()
        assert prof["city"] == "Urganch"
        assert prof["commission_rate_bps"] == 1200

        # Clone canonical Uzbek dish template to kitchen menu
        dish = client.get("/api/v1/dishes?q=manti").json()["items"][0]
        cloned = client.post(
            f"/api/v1/kitchen/menu-items/from-dish/{dish['id']}",
            headers=kitchen_h,
            json={"weight_g": 280, "price_uzs": 31000, "daily_stock_qty": 15},
        )
        assert cloned.status_code == 201
        cloned_item = cloned.json()
        assert cloned_item["weight_g"] == 280
        assert cloned_item["kcal"] > 0

        # Strict validation blocks incomplete menu item publish
        bad = client.post(
            "/api/v1/kitchen/menu-items",
            headers=kitchen_h,
            json={"title_uz": "Yarim taom", "is_published": True},
        )
        assert bad.status_code == 422
        assert bad.json()["error_code"] == "VALIDATION_ERROR"

        # Place new order for this kitchen, accept -> pack -> deliver, check packing label & ledger
        zones = client.get("/api/v1/meta").json()["delivery_zones"]
        order_res = client.post(
            "/api/v1/orders/checkout",
            headers=free_h,
            json={
                "delivery_zone_id": zones[0]["id"],
                "delivery_address_uz": "Urganch sh., Navoiy ko'chasi 3",
                "delivery_slot": "lunch",
                "meal_slot": "tushlik",
                "payment_method": "payme",
                "direct_items": [{"menu_item_id": cloned_item["id"], "quantity": 2}],
            },
        )
        assert order_res.status_code == 201
        order_id = order_res.json()["id"]

        queue = client.get("/api/v1/kitchen/orders", headers=kitchen_h).json()
        assert any(o["id"] == order_id for o in queue)

        for st in ("confirmed", "preparing", "ready"):
            assert (
                client.patch(
                    f"/api/v1/kitchen/orders/{order_id}/status",
                    headers=kitchen_h,
                    json={"status": st},
                ).status_code
                == 200
            )

        label = client.get(
            f"/api/v1/kitchen/orders/{order_id}/packing-label",
            headers=kitchen_h,
        )
        assert label.status_code == 200
        label_data = label.json()
        assert label_data["items"][0]["weight_g"] == 560
        assert label_data["total_kcal"] == cloned_item["kcal"] * 2

        for st in ("out_for_delivery", "delivered"):
            assert (
                client.patch(
                    f"/api/v1/kitchen/orders/{order_id}/status",
                    headers=kitchen_h,
                    json={"status": st},
                ).status_code
                == 200
            )

        ledger = client.get("/api/v1/kitchen/ledger", headers=kitchen_h).json()
        assert ledger["completed_orders_count"] >= 2
        assert ledger["gross_revenue_uzs"] == (
            ledger["total_commission_uzs"] + ledger["net_payout_uzs"]
        )


def test_dietitian_consultations_consent_gate_and_plan_push() -> None:
    with TestClient(app) as client:
        diet_h = _login(client, "+998900000005")
        b2c_reg = client.post(
            "/api/v1/auth/register",
            json={"email": "diet_client@nutriai.uz", "password": "Password123", "full_name": "Malika"},
        )
        client_h = {"Authorization": f"Bearer {b2c_reg.json()['access_token']}"}
        client_user_id = b2c_reg.json()["user"]["id"]

        # Create biometric profile for client
        client.put(
            "/api/v1/profile",
            headers=client_h,
            json={
                "age": 26,
                "gender": "female",
                "height_cm": 164.0,
                "current_weight_kg": 64.0,
                "target_weight_kg": 57.0,
                "activity_level": "light",
                "goal": "lose",
                "meals_per_day": 3,
            },
        )

        # Browse 2 verified dietitians & book 1-on-1 paid consultation
        dietitians = client.get("/api/v1/dietitians").json()
        assert len(dietitians) == 2
        d_id = dietitians[0]["id"]

        booking = client.post(
            "/api/v1/consultations",
            headers=client_h,
            json={
                "dietitian_id": d_id,
                "scheduled_at": (datetime.now(timezone.utc) + timedelta(days=1)).isoformat(),
                "topic_uz": "Vazn tashlash bo'yicha shaxsiy maslahat",
                "payment_method": "click",
            },
        )
        assert booking.status_code == 201
        assert booking.json()["transaction"]["status"] == "paid"

        # Strictly consent-gated: dietitian blocked (403) before consent granted
        denied = client.get(
            f"/api/v1/dietitian/clients/{client_user_id}/summary",
            headers=diet_h,
        )
        assert denied.status_code == 403
        assert denied.json()["error_code"] == "FORBIDDEN_ROLE"

        # Client grants consent -> dietitian can read summary, push targets & push meal plan
        grant = client.post(
            f"/api/v1/dietitians/{d_id}/consent",
            headers=client_h,
            json={"share_biometrics": True, "share_food_logs": True, "share_weight_logs": True},
        )
        assert grant.status_code == 201

        summary = client.get(
            f"/api/v1/dietitian/clients/{client_user_id}/summary",
            headers=diet_h,
        )
        assert summary.status_code == 200
        assert summary.json()["profile"]["age"] == 26

        pushed_targets = client.patch(
            f"/api/v1/dietitian/clients/{client_user_id}/targets",
            headers=diet_h,
            json={"target_kcal": 1750, "protein_g": 115, "fat_g": 52, "carbs_g": 205},
        )
        assert pushed_targets.status_code == 200

        dish = client.get("/api/v1/dishes?q=shorva").json()["items"][0]
        pushed_plan = client.post(
            f"/api/v1/dietitian/clients/{client_user_id}/meal-plan",
            headers=diet_h,
            json={
                "title_uz": "Dietolog tavsiya etgan 1 kunlik reja",
                "days_count": 1,
                "items": [{"day_index": 1, "meal_slot": "tushlik", "dish_id": dish["id"], "weight_g": 400}],
            },
        )
        assert pushed_plan.status_code == 201
        assert pushed_plan.json()["source"] == "dietitian"

        # Client sees dietitian plan as active
        active_plan = client.get("/api/v1/meal-plans/active", headers=client_h).json()
        assert active_plan["id"] == pushed_plan.json()["id"]

        # Revoke consent -> dietitian blocked again (403)
        rev = client.delete(f"/api/v1/dietitians/{d_id}/consent", headers=client_h)
        assert rev.status_code == 204
        assert (
            client.get(
                f"/api/v1/dietitian/clients/{client_user_id}/summary",
                headers=diet_h,
            ).status_code
            == 403
        )


def test_b2b_corporate_roster_bulk_order_csv_and_fitness_consent() -> None:
    with TestClient(app) as client:
        b2b_h = _login(client, "+998900000007")
        free_h = _login(client, "+998900000002")

        # Cross-role RBAC check
        assert client.get("/api/v1/b2b/organization", headers=free_h).status_code == 403

        org = client.get("/api/v1/b2b/organization", headers=b2b_h).json()
        assert org["seats_limit"] == 20
        assert org["used_seats"] == 4

        # Add roster member
        added = client.post(
            "/api/v1/b2b/members",
            headers=b2b_h,
            json={
                "full_name": "Farrux Xudoyberganov",
                "phone_e164": "+998935554433",
                "daily_budget_uzs": 38000,
                "target_kcal": 2200,
            },
        )
        assert added.status_code == 201

        # Place bulk lunch order from Urganch partner kitchen
        zones = client.get("/api/v1/meta").json()["delivery_zones"]
        kitchen = client.get(
            "/api/v1/marketplace/kitchens", params={"delivery_zone_id": zones[0]["id"]}
        ).json()[0]
        item = client.get(f"/api/v1/marketplace/kitchens/{kitchen['id']}").json()["menu_items"][0]

        bulk_res = client.post(
            "/api/v1/b2b/bulk-orders",
            headers=b2b_h,
            json={
                "kitchen_id": kitchen["id"],
                "delivery_zone_id": zones[0]["id"],
                "delivery_address_uz": "Urganch sh., IT Park 1",
                "delivery_slot": "lunch",
                "schedule_frequency": "daily_weekdays",
                "headcount": 3,
                "menu_item_ids": [item["id"]],
            },
        )
        assert bulk_res.status_code == 201
        assert bulk_res.json()["subtotal_uzs"] == item["price_uzs"] * 3

        # CSV invoice export
        csv_res = client.get("/api/v1/b2b/invoices/export", headers=b2b_h)
        assert csv_res.status_code == 200
        assert bulk_res.json()["order_number"] in csv_res.text

        # Fitness club adherence strictly consent-gated
        free_me = client.get("/api/v1/auth/me", headers=free_h).json()
        assert (
            client.get(
                f"/api/v1/b2b/clients/{free_me['id']}/adherence", headers=b2b_h
            ).status_code
            == 403
        )
        assert (
            client.post(
                f"/api/v1/b2b/organizations/{org['id']}/consent",
                headers=free_h,
                json={"share_biometrics": True, "share_food_logs": True, "share_weight_logs": True},
            ).status_code
            == 201
        )
        adh = client.get(f"/api/v1/b2b/clients/{free_me['id']}/adherence", headers=b2b_h)
        assert adh.status_code == 200


def test_admin_console_settings_zones_audit_and_analytics() -> None:
    with TestClient(app) as client:
        admin_h = _login(client, "+998900000001")
        free_h = _login(client, "+998900000002")

        # Cross-role RBAC: non-admin blocked
        assert client.get("/api/v1/admin/analytics", headers=free_h).status_code == 403

        # Create new Urganch delivery zone & update commercial settings
        zone_res = client.post(
            "/api/v1/admin/delivery-zones",
            headers=admin_h,
            json={
                "city": "Urganch",
                "name": "Urganch Aeroport hududi",
                "slug": "urganch-aeroport",
                "delivery_fee_uzs": 14000,
                "estimated_minutes": 45,
            },
        )
        assert zone_res.status_code == 201

        # Override commission on kitchen 1 within 1200-1500 bps
        kitchens = client.get("/api/v1/admin/kitchens", headers=admin_h).json()
        k_upd = client.patch(
            f"/api/v1/admin/kitchens/{kitchens[0]['id']}",
            headers=admin_h,
            json={"commission_rate_bps": 1400},
        )
        assert k_upd.status_code == 200
        assert k_upd.json()["commission_rate_bps"] == 1400

        # Flag suspicious menu item macro label
        k_detail = client.get(f"/api/v1/marketplace/kitchens/{kitchens[1]['id']}").json()
        mi_id = k_detail["menu_items"][0]["id"]
        flag_res = client.patch(
            f"/api/v1/admin/menu-items/{mi_id}/audit",
            headers=admin_h,
            json={"macro_audit_status": "flagged", "macro_audit_note": "Kaloriya qayta tekshirilsin"},
        )
        assert flag_res.status_code == 200
        assert len(client.get("/api/v1/admin/menu-items/flagged", headers=admin_h).json()) >= 1
        # Unflag after test
        client.patch(
            f"/api/v1/admin/menu-items/{mi_id}/audit",
            headers=admin_h,
            json={"macro_audit_status": "ok"},
        )

        # Edit & restore Premium price
        set_upd = client.patch(
            "/api/v1/admin/settings",
            headers=admin_h,
            json={"premium_price_uzs": 45000},
        )
        assert set_upd.status_code == 200
        assert set_upd.json()["premium_price_uzs"] == 45000
        client.patch(
            "/api/v1/admin/settings",
            headers=admin_h,
            json={"premium_price_uzs": 39000},
        )

        # Admin analytics dashboard
        analytics = client.get("/api/v1/admin/analytics", headers=admin_h)
        assert analytics.status_code == 200
        data = analytics.json()
        assert data["registered_users"] >= 7
        assert data["mau"] >= 1
        assert data["active_premium_subscribers"] >= 1
        mrr = data["mrr_breakdown_uzs"]
        assert mrr["total_mrr_uzs"] == (
            mrr["subscriptions_uzs"]
            + mrr["order_commissions_uzs"]
            + mrr["b2b_packages_uzs"]
            + mrr["consultations_uzs"]
        )
        assert len(data["partner_portion_accuracy"]) == 5
