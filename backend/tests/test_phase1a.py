import re

from fastapi.testclient import TestClient

from app.main import app


def _login_demo_admin(client: TestClient) -> dict[str, str]:
    res = client.post(
        "/api/v1/auth/login",
        json={"phone_e164": "+998900000001", "password": "NutriDemo123!"},
    )
    assert res.status_code == 200
    token = res.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_auth_otp_session_logout_and_pilot_invite_gate() -> None:
    with TestClient(app) as client:
        # 1. Request & verify OTP for a new B2C phone user (pilot gate initially off)
        otp_req = client.post(
            "/api/v1/auth/otp/request",
            json={"phone_e164": "901234567"},
        )
        assert otp_req.status_code == 200
        req_data = otp_req.json()
        assert req_data["identifier"] == "+998901234567"
        assert req_data["dev_code"] is not None

        verify_res = client.post(
            "/api/v1/auth/otp/verify",
            json={
                "phone_e164": "+998901234567",
                "code": req_data["dev_code"],
                "full_name": "Dilshod Urganch",
            },
        )
        assert verify_res.status_code == 200
        verify_data = verify_res.json()
        assert verify_data["is_new_user"] is True
        assert verify_data["user"]["role"] == "b2c"
        assert verify_data["user"]["subscription_tier"] == "free"
        headers = {"Authorization": f"Bearer {verify_data['access_token']}"}

        # 2. /auth/me works, non-admin blocked from admin pilot-mode
        me_res = client.get("/api/v1/auth/me", headers=headers)
        assert me_res.status_code == 200
        assert me_res.json()["phone_e164"] == "+998901234567"

        forbidden = client.patch(
            "/api/v1/admin/pilot-mode",
            json={"pilot_invite_only": True},
            headers=headers,
        )
        assert forbidden.status_code == 403
        assert forbidden.json()["error_code"] == "FORBIDDEN_ROLE"

        # 3. Logout revokes token
        logout_res = client.post("/api/v1/auth/logout", headers=headers)
        assert logout_res.status_code == 200
        after_logout = client.get("/api/v1/auth/me", headers=headers)
        assert after_logout.status_code == 401
        assert after_logout.json()["error_code"] == "UNAUTHORIZED"

        # 4. Admin enables Urganch closed-beta pilot gate
        admin_headers = _login_demo_admin(client)
        toggle_on = client.patch(
            "/api/v1/admin/pilot-mode",
            json={"pilot_invite_only": True},
            headers=admin_headers,
        )
        assert toggle_on.status_code == 200
        assert toggle_on.json()["pilot_invite_only"] is True

        # New registration without invite code is blocked with INVITE_REQUIRED
        blocked = client.post(
            "/api/v1/auth/register",
            json={
                "phone_e164": "+998917776655",
                "password": "StrongPassword1",
                "full_name": "Madina",
            },
        )
        assert blocked.status_code == 403
        assert blocked.json()["error_code"] == "INVITE_REQUIRED"

        # Waitlist works
        waitlist = client.post(
            "/api/v1/auth/waitlist",
            json={"phone_e164": "+998917776655", "full_name": "Madina"},
        )
        assert waitlist.status_code == 201
        assert waitlist.json()["city"] == "Urganch"

        # New registration with seeded invite code succeeds
        allowed = client.post(
            "/api/v1/auth/register",
            json={
                "phone_e164": "+998917776655",
                "password": "StrongPassword1",
                "full_name": "Madina",
                "invite_code": "URGANCH-PILOT-01",
            },
        )
        assert allowed.status_code == 201
        assert allowed.json()["user"]["invite_code_used"] == "URGANCH-PILOT-01"

        # Restore pilot mode off
        client.patch(
            "/api/v1/admin/pilot-mode",
            json={"pilot_invite_only": False},
            headers=admin_headers,
        )


def test_login_with_identifier_and_validation_error_never_returns_500() -> None:
    with TestClient(app) as client:
        # 1. Generic identifier login succeeds (phone & email)
        login_phone = client.post(
            "/api/v1/auth/login",
            json={"identifier": "+998900000003", "password": "NutriDemo123!"},
        )
        assert login_phone.status_code == 200
        token = login_phone.json()["access_token"]

        # Meal plan generate succeeds immediately after identifier login
        plan_res = client.post(
            "/api/v1/meal-plans/generate",
            headers={"Authorization": f"Bearer {token}"},
            json={"days": 7},
        )
        assert plan_res.status_code == 201

        login_email = client.post(
            "/api/v1/auth/login",
            json={"identifier": "premium@nutriai.uz", "password": "NutriDemo123!"},
        )
        assert login_email.status_code == 200

        # 2. Missing/invalid fields return clean 422 VALIDATION_ERROR (never 500)
        bad_login = client.post(
            "/api/v1/auth/login",
            json={"password": "NutriDemo123!"},
        )
        assert bad_login.status_code == 422
        assert bad_login.json()["error_code"] == "VALIDATION_ERROR"


def test_profile_mifflin_st_jeor_overrides_weight_and_water_logs() -> None:
    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={
                "email": "profile_user@nutriai.uz",
                "password": "Password123",
                "full_name": "Jasur",
            },
        )
        assert reg.status_code == 201
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}

        # Get Urganch zone id from /api/v1/meta
        zones = client.get("/api/v1/meta").json()["delivery_zones"]
        zone_id = zones[0]["id"]

        # Mifflin-St Jeor for male, 28y, 178cm, 82kg:
        # BMR = 10*82 + 6.25*178 - 5*28 + 5 = 820 + 1112.5 - 140 + 5 = 1797.5 -> 1798
        # TDEE (moderate 1.55) = 1797.5 * 1.55 = 2786.125 -> 2786
        # Goal lose (-450) = 2336 kcal
        upsert = client.put(
            "/api/v1/profile",
            headers=headers,
            json={
                "age": 28,
                "gender": "male",
                "height_cm": 178.0,
                "current_weight_kg": 82.0,
                "target_weight_kg": 75.0,
                "activity_level": "moderate",
                "goal": "lose",
                "meals_per_day": 4,
                "dietary_restrictions": ["halol"],
                "allergies": ["yong'oq"],
                "disliked_foods": ["baqlajon"],
                "home_cooking_habit": "balanced",
                "budget_level": "standard",
                "household_size": 3,
                "delivery_zone_id": zone_id,
            },
        )
        assert upsert.status_code == 200
        prof = upsert.json()
        assert prof["bmr_kcal"] == 1798
        assert prof["tdee_kcal"] == 2786
        assert prof["calculated_target_kcal"] == 2336
        assert prof["effective_target_kcal"] == 2336
        assert prof["calculated_water_ml"] == 2850

        # Manual override & clear
        patched = client.patch(
            "/api/v1/profile/targets",
            headers=headers,
            json={"manual_target_kcal": 2100, "manual_water_ml": 3000},
        )
        assert patched.status_code == 200
        assert patched.json()["effective_target_kcal"] == 2100
        assert patched.json()["effective_water_ml"] == 3000

        # Log new weight & water
        w_res = client.post(
            "/api/v1/profile/weights",
            headers=headers,
            json={"weight_kg": 80.5, "note": "Haftalik o'lchov"},
        )
        assert w_res.status_code == 201

        water_res = client.post(
            "/api/v1/profile/water",
            headers=headers,
            json={"amount_ml": 500},
        )
        assert water_res.status_code == 201
        assert water_res.json()["total_ml"] == 500
        assert water_res.json()["remaining_ml"] == 2500

        progress = client.get("/api/v1/profile/progress", headers=headers)
        assert progress.status_code == 200
        prog = progress.json()
        assert prog["start_weight_kg"] == 82.0
        assert prog["current_weight_kg"] == 80.5
        assert prog["weight_change_kg"] == -1.5
        assert prog["remaining_to_goal_kg"] == 5.5
        assert prog["streak_days"] >= 1


def test_uzbek_dishes_seeded_search_variants_and_custom_recipes() -> None:
    with TestClient(app) as client:
        # 1. Verify 40-60 authentic Uzbek dishes seeded & zero Cyrillic strings
        all_dishes = client.get("/api/v1/dishes?limit=100")
        assert all_dishes.status_code == 200
        data = all_dishes.json()
        assert 40 <= data["total"] <= 60
        assert not re.search(r"[\u0400-\u04FF]", all_dishes.text)

        # 2. Apostrophe-normalized search: shorva / sho'rva / sho‘rva / shoʻrva
        for query in ("shorva", "sho'rva", "sho‘rva", "shoʻrva"):
            res = client.get("/api/v1/dishes", params={"q": query})
            assert res.status_code == 200
            names = [d["name_uz"] for d in res.json()["items"]]
            assert any("sho'rva" in n.lower() for n in names), f"Missing sho'rva for {query}"

        # 3. Synonym search: osh <-> palov
        osh_res = client.get("/api/v1/dishes", params={"q": "osh"})
        palov_res = client.get("/api/v1/dishes", params={"q": "palov"})
        osh_slugs = {d["slug"] for d in osh_res.json()["items"]}
        palov_slugs = {d["slug"] for d in palov_res.json()["items"]}
        assert "choyxona-palov" in osh_slugs
        assert "choyxona-palov" in palov_slugs

        # 4. Dish detail returns home & restaurant variants + ingredients in grams
        palov_id = next(
            d["id"] for d in palov_res.json()["items"] if d["slug"] == "choyxona-palov"
        )
        detail = client.get(f"/api/v1/dishes/{palov_id}")
        assert detail.status_code == 200
        detail_json = detail.json()
        contexts = {v["context_type"] for v in detail_json["variants"]}
        assert contexts == {"home", "restaurant"}
        assert len(detail_json["ingredients"]) >= 3

        # 5. Custom recipe live macro preview & creation
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "chef@nutriai.uz", "password": "Password123"},
        )
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        ings = client.get("/api/v1/ingredients").json()
        chicken = next(i for i in ings if "Tovuq ko'kragi" in i["name_uz"])
        rice = next(i for i in ings if "Alanga guruch" in i["name_uz"])

        preview = client.post(
            "/api/v1/recipes/preview-nutrition",
            headers=headers,
            json={
                "servings_count": 2,
                "ingredients": [
                    {"ingredient_id": chicken["id"], "weight_g": 200},
                    {"ingredient_id": rice["id"], "weight_g": 100},
                ],
            },
        )
        assert preview.status_code == 200
        prev_data = preview.json()
        assert prev_data["total_weight_g"] == 300.0
        assert prev_data["per_serving_weight_g"] == 150.0
        # 200g chicken (230 kcal) + 100g rice (355 kcal) = 585 kcal total -> 292.5 per serving
        assert prev_data["per_serving_kcal"] == 292.5

        created = client.post(
            "/api/v1/recipes",
            headers=headers,
            json={
                "name_uz": "Mening parhez tovuq guruchim",
                "portion_unit": "porsiya",
                "servings_count": 2,
                "ingredients": [
                    {"ingredient_id": chicken["id"], "weight_g": 200},
                    {"ingredient_id": rice["id"], "weight_g": 100},
                ],
                "recipe_steps_uz": ["Tovuqni bug'lang", "Guruch bilan torting"],
            },
        )
        assert created.status_code == 201
        recipe_id = created.json()["id"]
        assert len(client.get("/api/v1/recipes", headers=headers).json()) == 1

        # Archive custom recipe
        del_res = client.delete(f"/api/v1/recipes/{recipe_id}", headers=headers)
        assert del_res.status_code == 204
        assert len(client.get("/api/v1/recipes", headers=headers).json()) == 0

        # 6. Admin dish create, update, bulk import, and CSV export
        admin_headers = _login_demo_admin(client)
        created_dish = client.post(
            "/api/v1/admin/dishes",
            headers=admin_headers,
            json={
                "slug": "xorazm-qovurma-baliq-test",
                "name_uz": "Xorazmcha qovurma baliq",
                "synonyms": ["baliq qovurma"],
                "category": "asosiy_taom",
                "meal_slots": ["tushlik"],
                "kcal_per_100g": 165,
                "protein_g_per_100g": 18.0,
                "fat_g_per_100g": 8.0,
                "carbs_g_per_100g": 4.0,
                "default_portion_unit": "porsiya",
                "default_portion_g": 250,
                "estimated_cost_uzs": 36000,
                "verified_by_dietitian": False,
            },
        )
        assert created_dish.status_code == 201
        new_dish_id = created_dish.json()["id"]

        patched_dish = client.patch(
            f"/api/v1/admin/dishes/{new_dish_id}",
            headers=admin_headers,
            json={"verified_by_dietitian": True},
        )
        assert patched_dish.status_code == 200
        assert patched_dish.json()["verified_by_dietitian"] is True

        csv_res = client.get(
            "/api/v1/admin/dishes/export",
            params={"export_format": "csv"},
            headers=admin_headers,
        )
        assert csv_res.status_code == 200
        assert "xorazm-qovurma-baliq-test" in csv_res.text

        # Archive the test-created dish so count stays clean
        client.patch(
            f"/api/v1/admin/dishes/{new_dish_id}",
            headers=admin_headers,
            json={"is_archived": True},
        )
