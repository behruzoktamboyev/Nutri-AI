from datetime import date
import json
from unittest.mock import MagicMock, patch

from fastapi.testclient import TestClient

from app.adapters import (
    DeepSeekLLMPlannerProvider,
    DeepSeekVLMPhotoProvider,
    get_llm_planner,
    get_vlm_provider,
)
from app.adapters.llm import MealCandidateInput, MealPlanGenerationRequest
from app.adapters.vlm import PhotoCatalogDish
from app.core.config import Settings
from app.db.models.dish import Dish
from app.db.session import SessionLocal
from app.main import app
from app.services.food_log_service import DeliveredOrderLogItem, auto_log_delivered_order


def _login_demo_free(client: TestClient) -> dict[str, str]:
    res = client.post(
        "/api/v1/auth/login",
        json={"phone_e164": "+998900000002", "password": "NutriDemo123!"},
    )
    assert res.status_code == 200
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def _login_demo_premium(client: TestClient) -> dict[str, str]:
    res = client.post(
        "/api/v1/auth/login",
        json={"phone_e164": "+998900000003", "password": "NutriDemo123!"},
    )
    assert res.status_code == 200
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def _seed_profile(client: TestClient, headers: dict[str, str], target_weight: float = 72.0) -> int:
    res = client.put(
        "/api/v1/profile",
        headers=headers,
        json={
            "age": 27,
            "gender": "male",
            "height_cm": 176.0,
            "current_weight_kg": 78.0,
            "target_weight_kg": target_weight,
            "activity_level": "moderate",
            "goal": "lose",
            "meals_per_day": 4,
            "dietary_restrictions": ["halol"],
            "allergies": [],
            "disliked_foods": [],
            "home_cooking_habit": "balanced",
            "budget_level": "standard",
            "household_size": 1,
        },
    )
    assert res.status_code == 200
    return res.json()["effective_target_kcal"]


def test_plan_generation_scaling_swaps_grocery_family_and_premium_gate() -> None:
    with TestClient(app) as client:
        free_h = _login_demo_free(client)
        prem_h = _login_demo_premium(client)

        free_target = _seed_profile(client, free_h)
        prem_target = _seed_profile(client, prem_h)

        # Free user blocked from 7-day plan & family scaling
        blocked_7d = client.post(
            "/api/v1/meal-plans/generate",
            headers=free_h,
            json={"days": 7},
        )
        assert blocked_7d.status_code == 403
        assert blocked_7d.json()["error_code"] == "PREMIUM_REQUIRED"

        blocked_family = client.post(
            "/api/v1/meal-plans/generate",
            headers=free_h,
            json={"days": 1, "household_multiplier": 3.0},
        )
        assert blocked_family.status_code == 403
        assert blocked_family.json()["error_code"] == "PREMIUM_REQUIRED"

        # Free user can generate 1-day plan within ±5%
        free_plan_res = client.post(
            "/api/v1/meal-plans/generate",
            headers=free_h,
            json={"days": 1},
        )
        assert free_plan_res.status_code == 201
        free_plan = free_plan_res.json()
        assert free_plan["days_count"] == 1
        day1_kcal = free_plan["days"][0]["total_kcal"]
        assert abs(day1_kcal - free_target) <= free_target * 0.05

        # Free user gets 1 free swap, 2nd swap returns 403 PREMIUM_REQUIRED
        first_item_id = free_plan["days"][0]["items"][0]["id"]
        swap1 = client.post(
            f"/api/v1/meal-plans/{free_plan['id']}/items/{first_item_id}/swap",
            headers=free_h,
        )
        assert swap1.status_code == 200
        swapped_kcal = swap1.json()["days"][0]["total_kcal"]
        assert abs(swapped_kcal - free_target) <= free_target * 0.05

        swap2 = client.post(
            f"/api/v1/meal-plans/{free_plan['id']}/items/{first_item_id}/swap",
            headers=free_h,
        )
        assert swap2.status_code == 403
        assert swap2.json()["error_code"] == "PREMIUM_REQUIRED"

        # Free user blocked from grocery list & family-mode endpoints
        assert (
            client.get(f"/api/v1/meal-plans/{free_plan['id']}/grocery-list", headers=free_h)
            .json()["error_code"]
            == "PREMIUM_REQUIRED"
        )
        assert (
            client.patch(
                f"/api/v1/meal-plans/{free_plan['id']}/family-mode",
                headers=free_h,
                json={"household_multiplier": 2.0},
            ).json()["error_code"]
            == "PREMIUM_REQUIRED"
        )

        # Premium user generates 7-day plan; every day hits ±5% of target_kcal
        prem_res = client.post(
            "/api/v1/meal-plans/generate",
            headers=prem_h,
            json={"days": 7, "household_multiplier": 1.0},
        )
        assert prem_res.status_code == 201
        prem_plan = prem_res.json()
        assert prem_plan["days_count"] == 7
        assert len(prem_plan["days"]) == 7
        for day in prem_plan["days"]:
            assert abs(day["total_kcal"] - prem_target) <= prem_target * 0.05
            assert len(day["items"]) == 4

        # Full-day regenerate preserves ±5% target
        regen_res = client.post(
            f"/api/v1/meal-plans/{prem_plan['id']}/days/2/regenerate",
            headers=prem_h,
        )
        assert regen_res.status_code == 200
        day2_kcal = regen_res.json()["days"][1]["total_kcal"]
        assert abs(day2_kcal - prem_target) <= prem_target * 0.05

        # Toggle meal mode to partner_order & back, verify grocery list updates & check-off persists
        grocery_before = client.get(
            f"/api/v1/meal-plans/{prem_plan['id']}/grocery-list",
            headers=prem_h,
        ).json()
        assert len(grocery_before) > 0
        first_grocery_id = grocery_before[0]["id"]
        checked_res = client.patch(
            f"/api/v1/meal-plans/{prem_plan['id']}/grocery-list/{first_grocery_id}",
            headers=prem_h,
            json={"is_checked": True},
        )
        assert checked_res.status_code == 200
        assert checked_res.json()["is_checked"] is True

        # Family mode scaling (3x) scales grocery quantities
        target_item_id = prem_plan["days"][0]["items"][1]["id"]
        toggled_order = client.patch(
            f"/api/v1/meal-plans/{prem_plan['id']}/items/{target_item_id}/mode",
            headers=prem_h,
            json={"fulfillment_mode": "partner_order"},
        )
        assert toggled_order.status_code == 200
        assert toggled_order.json()["days"][0]["items"][1]["fulfillment_mode"] == "partner_order"

        fam_res = client.patch(
            f"/api/v1/meal-plans/{prem_plan['id']}/family-mode",
            headers=prem_h,
            json={"household_multiplier": 3.0},
        )
        assert fam_res.status_code == 200
        fam_data = fam_res.json()
        assert fam_data["household_multiplier"] == 3.0
        # Scaled ingredients in home_cook items are 3x single portion
        home_item = fam_data["days"][0]["items"][0]
        assert len(home_item["scaled_ingredients"]) > 0
        ing0 = home_item["scaled_ingredients"][0]
        assert abs(ing0["family_scaled_weight_g"] - round(ing0["single_portion_weight_g"] * 3.0, 1)) <= 0.2


def test_food_diary_from_plan_manual_adherence_and_order_autolog() -> None:
    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "diary_user@nutriai.uz", "password": "Password123"},
        )
        assert reg.status_code == 201
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        user_id = reg.json()["user"]["id"]
        target_kcal = _seed_profile(client, headers)

        # Generate 1-day plan & log first planned meal with one tap
        plan = client.post(
            "/api/v1/meal-plans/generate",
            headers=headers,
            json={"days": 1},
        ).json()
        plan_item = plan["days"][0]["items"][0]
        today_str = date.today().isoformat()

        from_plan = client.post(
            f"/api/v1/logs/from-plan/{plan_item['id']}",
            headers=headers,
            json={"logged_date": today_str},
        )
        assert from_plan.status_code == 201
        assert from_plan.json()["source_type"] == "planned"

        # Duplicate one-tap log returns 409 CONFLICT
        dup = client.post(
            f"/api/v1/logs/from-plan/{plan_item['id']}",
            headers=headers,
        )
        assert dup.status_code == 409
        assert dup.json()["error_code"] == "CONFLICT"

        # Quick manual log with 1.5x portion preset & quick custom macros
        dish = client.get("/api/v1/dishes?q=palov").json()["items"][0]
        manual_dish = client.post(
            "/api/v1/logs/manual",
            headers=headers,
            json={
                "meal_slot": "tushlik",
                "dish_id": dish["id"],
                "portion_multiplier": 1.5,
            },
        )
        assert manual_dish.status_code == 201
        log_id = manual_dish.json()["id"]

        # Favorite toggle
        fav = client.post(f"/api/v1/logs/{log_id}/favorite", headers=headers)
        assert fav.status_code == 200
        assert fav.json()["is_favorite"] is True
        rec_fav = client.get("/api/v1/logs/recents-favorites", headers=headers).json()
        assert len(rec_fav["favorites"]) == 1

        # Custom macro log
        custom_log = client.post(
            "/api/v1/logs/manual",
            headers=headers,
            json={
                "meal_slot": "tamaddi",
                "title_uz": "Bodring va yong'oq",
                "weight_g": 80,
                "kcal": 250,
                "protein_g": 6.0,
                "fat_g": 18.0,
                "carbs_g": 12.0,
            },
        )
        assert custom_log.status_code == 201

        # Daily dashboard sums accurately
        daily = client.get("/api/v1/logs/daily", headers=headers).json()
        expected_kcal = (
            from_plan.json()["kcal"]
            + manual_dish.json()["kcal"]
            + custom_log.json()["kcal"]
        )
        assert daily["consumed_kcal"] == expected_kcal
        assert daily["remaining_kcal"] == target_kcal - expected_kcal
        assert len(daily["slots"]) == 4

        # Calendar & weekly adherence
        cal = client.get("/api/v1/logs/calendar", headers=headers).json()
        assert len(cal["days"]) >= 28
        adh = client.get("/api/v1/logs/adherence?period=week", headers=headers).json()
        assert adh["days_logged"] >= 1
        assert adh["avg_kcal"] == expected_kcal

        # Internal auto-log helper for Phase 1C delivered orders (idempotent)
        with SessionLocal() as db:
            logged1 = auto_log_delivered_order(
                db,
                user_id=user_id,
                order_id=9901,
                logged_date=date.today(),
                meal_slot="kechki_ovqat",
                items=[
                    DeliveredOrderLogItem(
                        title_uz="Tovuq palov (standart)",
                        weight_g=320.0,
                        kcal=531,
                        protein_g=30.1,
                        fat_g=14.7,
                        carbs_g=69.8,
                        dish_id=dish["id"],
                    )
                ],
            )
            logged2 = auto_log_delivered_order(
                db,
                user_id=user_id,
                order_id=9901,
                logged_date=date.today(),
                meal_slot="kechki_ovqat",
                items=[],
            )
            db.commit()
            assert len(logged1) == 1
            assert len(logged2) == 1
            assert logged1[0].id == logged2[0].id


def test_photo_analysis_premium_gate_and_confirm_edit_flow() -> None:
    with TestClient(app) as client:
        free_h = _login_demo_free(client)
        prem_h = _login_demo_premium(client)

        fake_jpeg = b"\xff\xd8\xff\xe0\x00\x10JFIF" + b"0" * 128

        # Free user blocked with 403 PREMIUM_REQUIRED
        free_res = client.post(
            "/api/v1/photo-analyses/analyze",
            headers=free_h,
            files={"file": ("palov.jpg", fake_jpeg, "image/jpeg")},
        )
        assert free_res.status_code == 403
        assert free_res.json()["error_code"] == "PREMIUM_REQUIRED"

        # Invalid MIME type rejected
        bad_mime = client.post(
            "/api/v1/photo-analyses/analyze",
            headers=prem_h,
            files={"file": ("notes.txt", b"hello", "text/plain")},
        )
        assert bad_mime.status_code == 422
        assert bad_mime.json()["error_code"] == "VALIDATION_ERROR"

        # Premium user uploads photo -> draft created, NOT yet saved to food_logs
        before_logs = len(
            client.get("/api/v1/logs/daily", headers=prem_h).json()["slots"][1]["entries"]
        )
        analyze_res = client.post(
            "/api/v1/photo-analyses/analyze",
            headers=prem_h,
            files={"file": ("manti.jpg", fake_jpeg, "image/jpeg")},
            data={"hint_uz": "Go'shtli manti"},
        )
        assert analyze_res.status_code == 201
        draft = analyze_res.json()
        assert draft["status"] == "draft"
        assert draft["primary_candidate"]["matched_dish_id"] is not None
        assert draft["primary_candidate"]["confidence"] > 0.5
        assert len(draft["available_addons"]) >= 3

        after_draft_logs = len(
            client.get("/api/v1/logs/daily", headers=prem_h).json()["slots"][1]["entries"]
        )
        assert after_draft_logs == before_logs

        # User adjusts grams and toggles add-ons (extra_yog + non) during mandatory confirm step
        confirm_res = client.post(
            f"/api/v1/photo-analyses/{draft['id']}/confirm",
            headers=prem_h,
            json={
                "dish_id": draft["primary_candidate"]["matched_dish_id"],
                "weight_g": 350,
                "addons": ["extra_yog", "non"],
                "meal_slot": "tushlik",
            },
        )
        assert confirm_res.status_code == 200
        confirmed = confirm_res.json()
        assert confirmed["analysis"]["status"] == "confirmed"
        assert confirmed["analysis"]["was_corrected"] is True
        assert (
            confirmed["analysis"]["primary_candidate"]["estimated_weight_g"]
            == draft["primary_candidate"]["estimated_weight_g"]
        )
        assert confirmed["analysis"]["final_weight_g"] == 350 + 15 + 80
        assert confirmed["food_log"]["source_type"] == "photo_ai"
        assert confirmed["food_log"]["kcal"] == confirmed["analysis"]["final_kcal"]

        # Verify DB stores raw AI prediction AND final user-edited fields for correction tracking
        from app.db.models.photo import AIPhotoAnalysis

        with SessionLocal() as db:
            row = db.get(AIPhotoAnalysis, draft["id"])
            assert row is not None
            assert row.ai_weight_g == draft["primary_candidate"]["estimated_weight_g"]
            assert row.final_weight_g == 445
            assert row.was_corrected is True
            assert "primary" in row.raw_prediction_json

        # Re-confirming returns 409 CONFLICT
        dup_confirm = client.post(
            f"/api/v1/photo-analyses/{draft['id']}/confirm",
            headers=prem_h,
            json={"weight_g": 300, "meal_slot": "tushlik"},
        )
        assert dup_confirm.status_code == 409


def test_deepseek_adapters_activation_json_and_fallback() -> None:
    cfg = Settings(
        deepseek_api_key="sk-test-key",
        deepseek_base_url="https://api.deepseek.com",
        deepseek_model="deepseek-flash",
    )
    llm = get_llm_planner(cfg)
    vlm = get_vlm_provider(cfg)
    assert isinstance(llm, DeepSeekLLMPlannerProvider)
    assert isinstance(vlm, DeepSeekVLMPhotoProvider)

    with SessionLocal() as db:
        first_dish = db.query(Dish).first()
        assert first_dish is not None
        dish_id = first_dish.id
        dish_name = first_dish.name_uz

    # Mock successful DeepSeek response for LLM
    mock_resp = MagicMock()
    mock_resp.raise_for_status.return_value = None
    mock_resp.json.return_value = {
        "choices": [
            {
                "message": {
                    "content": json.dumps(
                        {
                            "items": [
                                {"day_index": 1, "meal_slot": "nonushta", "dish_id": dish_id, "weight_g": 220},
                                {"day_index": 1, "meal_slot": "tushlik", "dish_id": dish_id, "weight_g": 340},
                                {"day_index": 1, "meal_slot": "kechki_ovqat", "dish_id": dish_id, "weight_g": 260},
                            ]
                        }
                    )
                }
            }
        ]
    }
    with patch("app.adapters.llm.httpx.Client.post", return_value=mock_resp) as post_mock:
        plan_res = llm.generate_plan(
            MealPlanGenerationRequest(
                days=1,
                meals_per_day=3,
                target_kcal=2000,
                tolerance_pct=5,
                candidates=(
                    MealCandidateInput(dish_id, dish_name, "nonushta", 180, 220),
                    MealCandidateInput(dish_id, dish_name, "tushlik", 180, 340),
                    MealCandidateInput(dish_id, dish_name, "kechki_ovqat", 180, 260),
                ),
            )
        )
        assert plan_res.provider == "deepseek"
        assert plan_res.fallback_used is False
        assert len(plan_res.items) == 3
        sent_json = post_mock.call_args.kwargs["json"]
        assert sent_json["model"] == "deepseek-flash"
        assert sent_json["response_format"] == {"type": "json_object"}
        assert sent_json["reasoning_effort"] == "none"

    # Mock DeepSeek failure -> automatic fallback to local mock
    with patch("app.adapters.vlm.httpx.Client.post", side_effect=RuntimeError("network down")):
        vlm_res = vlm.analyze_photo(
            b"\xff\xd8\xff\xe0",
            "osh.jpg",
            mime_type="image/jpeg",
            catalog_dishes=(
                PhotoCatalogDish(dish_id, dish_name, 200.0, 8.0, 9.0, 22.0, 320),
            ),
        )
        assert vlm_res.provider == "deepseek"
        assert vlm_res.fallback_used is True
        assert vlm_res.primary_candidate.estimated_weight_g > 0
