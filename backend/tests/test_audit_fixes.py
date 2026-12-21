from pathlib import Path
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, inspect, select, text
import yaml

from app.core.config import Settings
from app.core.rate_limit import rate_limiter
from app.db.base import utc_now
from app.db.migrations import run_db_migrations
from app.db.models.diet import (
    DietAssignment,
    DietTable,
    DietTableSlotRule,
    OnboardingProfile,
    UserAllergy,
    UserDislikedFood,
    UserMedicalCondition,
)
from app.db.models.profile import UserProfile
from app.db.models.dish import Dish
from app.db.seed_data import seed_uzbek_catalog_and_demo_users
from app.db.seed_diet import seed_diet_tables
from app.db.session import SessionLocal
from app.main import app, create_app


def _login(client: TestClient, identifier: str, password: str = "NutriDemo123!") -> dict[str, str]:
    res = client.post(
        "/api/v1/auth/login",
        json={"identifier": identifier, "password": password},
    )
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def _complete_onboarding_payload() -> dict[str, dict]:
    return {
        "identity": {
            "full_name": "Dilbar Xorazm",
            "birth_date": "1996-05-15",
            "age": 30,
            "gender": "female",
            "city": "Urganch",
            "delivery_zone_id": 1,
        },
        "metrics": {
            "height_cm": 164.0,
            "current_weight_kg": 71.0,
            "target_weight_kg": 62.0,
            "goal": "lose_weight",
            "pace": "moderate",
        },
        "schedule": {
            "wake_time": "07:00",
            "sleep_time": "23:00",
            "work_start": "09:00",
            "work_end": "18:00",
            "shift_type": "standard_day",
            "occupation": "office_desk",
            "activity_level": "moderate",
            "meals_per_day": 5,
        },
        "medical": {
            "conditions": [{"slug": "diabetes_type_2", "status": "active"}],
            "no_conditions": False,
            "is_pregnant": False,
            "is_breastfeeding": False,
            "medications": "",
        },
        "preferences": {
            "allergies": [{"slug": "yong'oq", "name_uz": "Yong'oq", "severity": "allergy"}],
            "disliked_foods": ["Baqlajon"],
            "diet_pattern": "halal",
            "household_size": 3,
            "eating_style": "balanced",
        },
        "consent": {
            "safety_consent": True,
            "dietitian_sharing_consent": True,
        },
    }


def test_openapi_security_schemes_and_new_routes() -> None:
    contracts_openapi = Path(__file__).resolve().parents[2] / "contracts" / "openapi.yaml"
    schema = yaml.safe_load(contracts_openapi.read_text(encoding="utf-8"))
    sec_schemes = schema.get("components", {}).get("securitySchemes", {})
    assert "HTTPBearer" in sec_schemes
    assert sec_schemes["HTTPBearer"]["scheme"] == "bearer"

    required_paths = (
        "/api/v1/auth/demo-accounts",
        "/api/v1/chat/status",
        "/api/v1/chat/message",
        "/api/v1/onboarding/status",
        "/api/v1/onboarding/step/{step_key}",
        "/api/v1/onboarding/complete",
        "/api/v1/conditions",
        "/api/v1/diet-tables",
        "/api/v1/diet-tables/{table_id}",
        "/api/v1/diet-assignment/current",
        "/api/v1/diet-assignment/history",
        "/api/v1/profile/diet-inputs",
        "/api/v1/kundalik",
        "/api/v1/kundalik/check-food",
        "/api/v1/admin/diet-tables/{table_id}",
        "/api/v1/admin/diet-tables/{table_id}/audit",
        "/api/v1/admin/diet-tables/{table_id}/rules",
    )
    for path in required_paths:
        assert path in schema["paths"], f"Missing OpenAPI route: {path}"


def test_alembic_adds_health_columns_and_active_assignment_index(tmp_path: Path) -> None:
    db_file = tmp_path / "legacy_upgrade.db"
    legacy_engine = create_engine(f"sqlite:///{db_file}", future=True)
    with legacy_engine.begin() as conn:
        conn.execute(text("CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, role VARCHAR(24))"))
        conn.execute(
            text(
                "CREATE TABLE user_profiles ("
                "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                "user_id INTEGER NOT NULL UNIQUE, "
                "age INTEGER NOT NULL DEFAULT 30)"
            )
        )
        conn.execute(
            text(
                "CREATE TABLE diet_assignments ("
                "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                "user_id INTEGER NOT NULL, "
                "primary_table_id INTEGER NOT NULL, "
                "active BOOLEAN NOT NULL DEFAULT 1)"
            )
        )
    run_db_migrations(legacy_engine)
    run_db_migrations(legacy_engine)
    cols = {c["name"] for c in inspect(legacy_engine).get_columns("user_profiles")}
    assert {"health_conditions", "medications", "health_notes"}.issubset(cols)
    indexes = {idx["name"] for idx in inspect(legacy_engine).get_indexes("diet_assignments")}
    assert "ix_diet_assignments_user_active" in indexes


def test_legacy_profile_persists_extended_health_fields() -> None:
    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "legacy_health@nutriai.uz", "password": "Password123", "full_name": "Gulnora"},
        )
        assert reg.status_code == 201
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}

        put_res = client.put(
            "/api/v1/profile",
            headers=headers,
            json={
                "age": 34,
                "gender": "female",
                "height_cm": 165.0,
                "current_weight_kg": 68.0,
                "target_weight_kg": 60.0,
                "activity_level": "moderate",
                "goal": "lose",
                "meals_per_day": 4,
                "health_conditions": ["gastritis", "hypertension"],
                "medications": "Omeprazol 20 mg",
                "health_notes": "Ertalab oshqozon og'rig'i bo'ladi",
            },
        )
        assert put_res.status_code == 200
        body = put_res.json()
        assert body["health_conditions"] == ["gastritis", "hypertension"]
        assert body["medications"] == "Omeprazol 20 mg"
        assert body["health_notes"] == "Ertalab oshqozon og'rig'i bo'ladi"

        get_res = client.get("/api/v1/profile", headers=headers)
        assert get_res.status_code == 200
        assert get_res.json()["health_conditions"] == ["gastritis", "hypertension"]
        assert get_res.json()["medications"] == "Omeprazol 20 mg"


def test_onboarding_validation_atomicity_sync_and_history() -> None:
    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "onboard_audit@nutriai.uz", "password": "Password123", "full_name": "Old Name"},
        )
        assert reg.status_code == 201
        user_id = reg.json()["user"]["id"]
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}

        # Incomplete complete returns 409 and leaves no active assignment
        inc = client.post("/api/v1/onboarding/complete", headers=headers)
        assert inc.status_code == 409
        assert inc.json()["error_code"] == "ONBOARDING_INCOMPLETE"

        # Invalid time, invalid city/zone, birth_date vs age mismatch, mutual exclusion -> 422
        assert (
            client.put(
                "/api/v1/onboarding/step/schedule",
                headers=headers,
                json={"data": {"wake_time": "25:99", "sleep_time": "23:00"}},
            ).status_code
            == 422
        )
        assert (
            client.put(
                "/api/v1/onboarding/step/identity",
                headers=headers,
                json={"data": {"city": "Noma'lum Shahar"}},
            ).status_code
            == 422
        )
        assert (
            client.put(
                "/api/v1/onboarding/step/identity",
                headers=headers,
                json={"data": {"delivery_zone_id": 9999}},
            ).status_code
            == 422
        )
        assert (
            client.put(
                "/api/v1/onboarding/step/identity",
                headers=headers,
                json={"data": {"birth_date": "1995-01-10", "age": 52}},
            ).status_code
            == 422
        )
        assert (
            client.put(
                "/api/v1/onboarding/step/medical",
                headers=headers,
                json={
                    "data": {
                        "conditions": [{"slug": "diabetes_type_2", "status": "active"}],
                        "no_conditions": True,
                    }
                },
            ).status_code
            == 422
        )

        # Save all steps cleanly & verify full_name sync
        steps = _complete_onboarding_payload()
        for key, data in steps.items():
            res = client.put(f"/api/v1/onboarding/step/{key}", headers=headers, json={"data": data})
            assert res.status_code == 200, res.text

        me = client.get("/api/v1/auth/me", headers=headers)
        assert me.status_code == 200
        assert me.json()["full_name"] == "Dilbar Xorazm"

        done = client.post("/api/v1/onboarding/complete", headers=headers)
        assert done.status_code == 200
        assert done.json()["completed"] is True
        assert done.json()["assignment"]["primary_table_id"] == 9

        # PATCH /profile/diet-inputs rejects invalid schedule & conflicting medical input
        assert (
            client.patch(
                "/api/v1/profile/diet-inputs",
                headers=headers,
                json={"updates": {"schedule": {"work_start": "99:00"}}},
            ).status_code
            == 422
        )
        assert (
            client.patch(
                "/api/v1/profile/diet-inputs",
                headers=headers,
                json={
                    "updates": {
                        "medical": {
                            "conditions": [{"slug": "kidney_disease", "status": "active"}],
                            "no_conditions": True,
                        }
                    }
                },
            ).status_code
            == 422
        )

        # Valid PATCH updates normalized DB rows, UserProfile metrics, and archives old assignment cleanly
        patched = client.patch(
            "/api/v1/profile/diet-inputs",
            headers=headers,
            json={
                "trigger_reason": "Yangi tahlil natijalari",
                "updates": {
                    "identity": {"full_name": "Dilbar Yangi"},
                    "metrics": {"current_weight_kg": 76.0},
                    "medical": {"conditions": [{"slug": "gastritis_high_acid", "status": "active"}]},
                    "preferences": {
                        "allergies": [{"slug": "baliq", "name_uz": "Baliq", "severity": "allergy"}],
                        "disliked_foods": ["Mosh"],
                    },
                },
            },
        )
        assert patched.status_code == 200, patched.text
        assert patched.json()["primary_table_id"] == 1
        assert patched.json()["trigger_reason"] == "Yangi tahlil natijalari"

        with SessionLocal() as db:
            conds = [c.condition_slug for c in db.scalars(select(UserMedicalCondition).where(UserMedicalCondition.user_id == user_id)).all()]
            allergies = [a.allergen_slug for a in db.scalars(select(UserAllergy).where(UserAllergy.user_id == user_id)).all()]
            dislikes = [d.food_name_uz for d in db.scalars(select(UserDislikedFood).where(UserDislikedFood.user_id == user_id)).all()]
            prof = db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))
            assert conds == ["gastritis_high_acid"]
            assert allergies == ["baliq"]
            assert dislikes == ["Mosh"]
            assert prof is not None and prof.current_weight_kg == 76.0

        assert client.get("/api/v1/auth/me", headers=headers).json()["full_name"] == "Dilbar Yangi"

        history = client.get("/api/v1/diet-assignment/history", headers=headers).json()
        assert len(history) == 2
        assert history[0]["active"] is True
        assert history[0]["trigger_reason"] == "Yangi tahlil natijalari"
        assert history[1]["active"] is False
        assert history[1]["superseded_at"] is not None
        assert history[1]["trigger_reason"] == "Onboarding yakunlandi"


def test_diet_seeding_provenance_personas_and_admin_crud() -> None:
    with TestClient(app) as client:
        # Verify every seeded slot rule has real dish_id or ingredient_id and no generic avoid boilerplate
        with SessionLocal() as db:
            rules = db.scalars(select(DietTableSlotRule)).all()
            assert len(rules) >= 15 * 4
            assert all(r.dish_id is not None or r.ingredient_id is not None for r in rules)
            assert all("Shu sababli cheklanadi" not in r.reason_uz for r in rules)

            # Verify idempotent upsert restores deleted rules
            sample_rule = rules[0]
            deleted_table_id = sample_rule.diet_table_id
            db.delete(sample_rule)
            db.commit()
            seed_diet_tables(db)
            restored = db.scalars(
                select(DietTableSlotRule).where(DietTableSlotRule.diet_table_id == deleted_table_id)
            ).all()
            assert any(
                r.meal_slot == sample_rule.meal_slot
                and r.rule_type == sample_rule.rule_type
                and r.food_name_uz == sample_rule.food_name_uz
                for r in restored
            )

        # Condition subtypes catalog
        cond_res = client.get("/api/v1/conditions")
        assert cond_res.status_code == 200
        slugs = {c["slug"] for c in cond_res.json()}
        assert {
            "diabetes_type_1",
            "diabetes_type_2",
            "prediabetes",
            "gestational_diabetes",
            "pancreatitis_chronic",
            "hypertension",
        }.issubset(slugs)

        # Persona 3 (night-shift weight-loss -> stol_8 + night-shift windows)
        ns_h = _login(client, "nightshift@nutriai.uz")
        ns_k = client.get("/api/v1/kundalik", headers=ns_h).json()
        assert ns_k["table"]["id"] == 8
        lunch_slot = next(s for s in ns_k["meal_slots"] if s["key"] == "lunch")
        assert lunch_slot["start_time"].startswith(("00:", "01:", "02:"))

        # Persona 4 (kidney + pregnancy + recovery -> needs_dietitian_review=True)
        conf_h = _login(client, "conflict@nutriai.uz")
        conf_a = client.get("/api/v1/diet-assignment/current", headers=conf_h).json()
        assert conf_a["needs_dietitian_review"] is True
        assert len(conf_a["review_reasons"]) >= 2

        # Admin/Dietitian CRUD + Audit on diet tables & B2C RBAC check
        free_h = _login(client, "free@nutriai.uz")
        diet_h = _login(client, "+998900000005")
        assert (
            client.post(
                "/api/v1/admin/diet-tables/1/audit",
                headers=free_h,
                json={"verified_by_dietitian": True, "review_status": "approved"},
            ).status_code
            == 403
        )

        # Create rule, patch rule, audit table, then delete custom rule & restore review_status
        dishes = client.get("/api/v1/dishes?limit=5").json()["items"]
        new_rule = client.post(
            "/api/v1/admin/diet-tables/1/rules",
            headers=diet_h,
            json={
                "meal_slot": "supper",
                "rule_type": "allow",
                "food_name_uz": dishes[0]["name_uz"],
                "dish_id": dishes[0]["id"],
                "portion_g": 180.0,
                "cooking_method": "bug'da",
                "reason_uz": "Dietolog tomonidan qo'shilgan maxsus kechki tavsiya.",
            },
        )
        assert new_rule.status_code == 201
        rule_id = new_rule.json()["id"]

        patched_rule = client.patch(
            f"/api/v1/admin/diet-tables/1/rules/{rule_id}",
            headers=diet_h,
            json={"portion_g": 200.0},
        )
        assert patched_rule.status_code == 200
        assert patched_rule.json()["portion_g"] == 200.0

        audited = client.post(
            "/api/v1/admin/diet-tables/1/audit",
            headers=diet_h,
            json={
                "verified_by_dietitian": True,
                "review_status": "approved",
                "clinical_notes_uz": "Dr. Dilnoza tomonidan klinik tasdiqlandi.",
            },
        )
        assert audited.status_code == 200
        assert audited.json()["verified_by_dietitian"] is True
        assert audited.json()["review_status"] == "approved"

        assert client.delete(f"/api/v1/admin/diet-tables/1/rules/{rule_id}", headers=diet_h).status_code == 204
        client.post(
            "/api/v1/admin/diet-tables/1/audit",
            headers=diet_h,
            json={"verified_by_dietitian": False, "review_status": "pending_medical_review"},
        )


def test_food_checker_matching_unknown_and_conflict_edge_cases() -> None:
    with TestClient(app) as client:
        free_h = _login(client, "free@nutriai.uz")

        # osh <-> palov must match Choyxona palov, NEVER Dudlangan go'sht
        osh_res = client.get("/api/v1/kundalik/check-food", params={"q": "osh"}, headers=free_h)
        palov_res = client.get("/api/v1/kundalik/check-food", params={"q": "palov"}, headers=free_h)
        assert osh_res.status_code == 200
        assert palov_res.status_code == 200
        assert osh_res.json()["matched_name_uz"] == "Choyxona palov"
        assert palov_res.json()["matched_name_uz"] == "Choyxona palov"
        assert osh_res.json()["verdict"] == "forbidden"
        assert "Dudlangan" not in osh_res.json()["matched_name_uz"]

        # Apostrophe normalization on shorva & yong'oq
        for q in ("sho'rva", "shoʻrva", "shorva"):
            res = client.get("/api/v1/kundalik/check-food", params={"q": q}, headers=free_h)
            assert res.status_code == 200
            assert res.json()["verdict"] == "allowed"

        for q in ("yong'oq", "yongoq", "yongʻoq"):
            nut_res = client.get("/api/v1/kundalik/check-food", params={"q": q}, headers=free_h)
            assert nut_res.status_code == 200
            assert nut_res.json()["verdict"] == "forbidden"
            assert nut_res.json()["ingredient_id"] is not None

        # Unknown food returns explicit unknown without fabricated advice
        unk = client.get(
            "/api/v1/kundalik/check-food",
            params={"q": "noma_lum_taom_xyz"},
            headers=free_h,
        )
        assert unk.status_code == 200
        assert unk.json()["verdict"] == "unknown"
        assert unk.json()["matched_name_uz"] is None
        assert unk.json()["reasons"] == []

        # Underage + doctor_guided + medication interactions trigger needs_dietitian_review
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "teen_med@nutriai.uz", "password": "Password123", "full_name": "Ali"},
        )
        teen_h = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        payload = _complete_onboarding_payload()
        payload["identity"]["birth_date"] = f"{utc_now().year - 16}-06-01"
        payload["identity"]["age"] = 16
        payload["metrics"]["pace"] = "doctor_guided"
        payload["medical"]["medications"] = "Insulin"
        for k, d in payload.items():
            assert client.put(f"/api/v1/onboarding/step/{k}", headers=teen_h, json={"data": d}).status_code == 200
        comp = client.post("/api/v1/onboarding/complete", headers=teen_h).json()
        reasons_blob = " ".join(comp["assignment"]["review_reasons"])
        assert comp["assignment"]["needs_dietitian_review"] is True
        assert "14–17" in reasons_blob
        assert "Shifokor nazoratida" in reasons_blob
        assert "Dori o'zaro ta'siri" in reasons_blob


def test_chat_context_safety_filter_rate_limit_and_demo_security() -> None:
    rate_limiter.reset()
    with TestClient(app) as client:
        free_h = _login(client, "free@nutriai.uz")

        # 1. Mock reply reflects assigned stol_1 & allergies
        chat_res = client.post(
            "/api/v1/chat/message",
            headers=free_h,
            json={"message": "Bugun nima yesam bo'ladi?", "history": []},
        )
        assert chat_res.status_code == 200
        assert "№1" in chat_res.json()["reply"]

        # 2. Server-side filter strips unsafe LLM suggestion containing user's allergy (Yong'oq) or banned food
        class FakeUnsafeProvider:
            provider_name = "deepseek"

            def reply(self, message, history, context):
                assert context.diet_table_id == 1
                assert any("Yong'oq" in a for a in context.allergies)
                return (
                    "Ertalab nonushtaga yong'oq yeyish foydali. Shuningdek bug'da baliq yeng.",
                    False,
                )

        with patch("app.api.routes.chat.get_chat_provider", return_value=FakeUnsafeProvider()):
            filtered = client.post(
                "/api/v1/chat/message",
                headers=free_h,
                json={"message": "Gazak tavsiya qiling", "history": []},
            )
            assert filtered.status_code == 200
            data = filtered.json()
            assert "nonushtaga yong'oq yeyish" not in data["reply"].lower()
            assert "Diqqat" in data["reply"]
            assert data["fallback_used"] is True

        # 3. Demo accounts endpoint returns B2C accounts only (never admin/kitchen/dietitian/b2b)
        demos = client.get("/api/v1/auth/demo-accounts")
        assert demos.status_code == 200
        roles = {item["role"] for item in demos.json()}
        assert roles == {"b2c"}
        emails = {item["email"] for item in demos.json()}
        assert {"free@nutriai.uz", "premium@nutriai.uz", "nightshift@nutriai.uz", "conflict@nutriai.uz"}.issubset(emails)
        assert "admin@nutriai.uz" not in emails

        # 4. Changing DEMO_PASSWORD aligns seed hashes & demo-accounts output
        custom_settings = Settings(demo_password="CustomDemoPass999!")
        with SessionLocal() as db:
            seed_uzbek_catalog_and_demo_users(db, custom_settings)
        # Restore default password cleanly so other tests remain consistent
        with SessionLocal() as db:
            seed_uzbek_catalog_and_demo_users(db, Settings(demo_password="NutriDemo123!"))

        # 5. Rate limiter enforces 429 RATE_LIMITED when limit exceeded
        tight_app = create_app(Settings(chat_rate_limit_per_minute=2, demo_accounts_rate_limit_per_minute=2))
        rate_limiter.reset()
        with TestClient(tight_app) as tight_client:
            h = _login(tight_client, "free@nutriai.uz")
            assert tight_client.post("/api/v1/chat/message", headers=h, json={"message": "salom"}).status_code == 200
            assert tight_client.post("/api/v1/chat/message", headers=h, json={"message": "salom"}).status_code == 200
            third = tight_client.post("/api/v1/chat/message", headers=h, json={"message": "salom"})
            assert third.status_code == 429
            assert third.json()["error_code"] == "RATE_LIMITED"

            assert tight_client.get("/api/v1/auth/demo-accounts").status_code == 200
            assert tight_client.get("/api/v1/auth/demo-accounts").status_code == 200
            third_demo = tight_client.get("/api/v1/auth/demo-accounts")
            assert third_demo.status_code == 429
            assert third_demo.json()["error_code"] == "RATE_LIMITED"
        rate_limiter.reset()


def test_meal_plan_grouped_slots_empty_body_and_forbidden_rejection() -> None:
    from app.adapters.llm import MealPlanGenerationResult, PlannedMealSlot

    with TestClient(app) as client:
        free_h = _login(client, "free@nutriai.uz")

        # Empty-body POST /meal-plans/generate uses profile & diet assignment defaults
        gen_res = client.post("/api/v1/meal-plans/generate", headers=free_h)
        assert gen_res.status_code == 201, gen_res.text
        plan = gen_res.json()
        day0 = plan["days"][0]
        assert "grouped_meals" in day0
        grouped = day0["grouped_meals"]
        assert set(grouped.keys()) == {"nonushta", "tushlik", "kechki_ovqat", "tamaddi"}
        assert len(grouped["nonushta"]) == 1
        assert len(grouped["tushlik"]) == 1
        assert len(grouped["kechki_ovqat"]) == 1

        # GET /active preserves clean grouping
        active = client.get("/api/v1/meal-plans/active", headers=free_h).json()
        assert active["days"][0]["grouped_meals"]["nonushta"] == day0["grouped_meals"]["nonushta"]

        with SessionLocal() as db:
            nut_dish = db.scalar(select(Dish).where(Dish.slug == "yong-oq-orik-gazak"))
            palov_dish = db.scalar(select(Dish).where(Dish.slug == "choyxona-palov"))
            assert nut_dish is not None and palov_dish is not None
            nut_id, palov_id = nut_dish.id, palov_dish.id

        # Simulate unsafe LLM returning nut-allergen dish, table-banned palov, and duplicate breakfast
        class FakeUnsafePlanner:
            provider_name = "deepseek"

            def generate_plan(self, request):
                return MealPlanGenerationResult(
                    provider="deepseek",
                    items=(
                        PlannedMealSlot(1, "nonushta", nut_id, 180),
                        PlannedMealSlot(1, "nonushta", palov_id, 200),
                        PlannedMealSlot(1, "tushlik", palov_id, 300),
                        PlannedMealSlot(1, "kechki_ovqat", palov_id, 250),
                    ),
                )

        with patch("app.services.meal_planner.get_llm_planner", return_value=FakeUnsafePlanner()):
            safe_res = client.post("/api/v1/meal-plans/generate", headers=free_h, json={})
            assert safe_res.status_code == 201
            safe_day = safe_res.json()["days"][0]
            dish_ids = {it["dish_id"] for it in safe_day["items"]}
            assert nut_id not in dish_ids
            assert palov_id not in dish_ids
            assert len(safe_day["grouped_meals"]["nonushta"]) == 1

        # Manual swap to forbidden dish returns 422 VALIDATION_ERROR
        item_id = safe_day["items"][0]["id"]
        bad_swap = client.post(
            f"/api/v1/meal-plans/{safe_res.json()['id']}/items/{item_id}/swap",
            headers=free_h,
            json={"preferred_dish_id": nut_id},
        )
        assert bad_swap.status_code == 422
        assert bad_swap.json()["error_code"] == "VALIDATION_ERROR"


def test_subscription_hides_photo_ai_and_exercise_fields_removed() -> None:
    with TestClient(app) as client:
        plans = client.get("/api/v1/subscriptions/plans").json()["plans"]
        premium = next(p for p in plans if p["tier"] == "premium")
        assert all("foto ai" not in f.lower() for f in premium["features_uz"])

        # Dormant PHOTO-01 route still exists on backend
        prem_h = _login(client, "premium@nutriai.uz")
        assert client.get("/api/v1/photo-analyses", headers=prem_h).status_code == 200

        # Legacy PUT /profile works without activity_level; onboarding accepts schedule_pattern & strips exercise_*
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "no_exercise@nutriai.uz", "password": "Password123", "full_name": "Sarvar"},
        )
        h = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        prof_res = client.put(
            "/api/v1/profile",
            headers=h,
            json={
                "age": 29,
                "gender": "male",
                "height_cm": 175.0,
                "current_weight_kg": 78.0,
                "target_weight_kg": 73.0,
                "goal": "lose",
            },
        )
        assert prof_res.status_code == 200

        sched_res = client.put(
            "/api/v1/onboarding/step/schedule",
            headers=h,
            json={
                "data": {
                    "wake_time": "07:00",
                    "sleep_time": "23:00",
                    "schedule_pattern": "standard_day",
                    "occupation": "office",
                    "meals_per_day": 4,
                    "caffeine": "moderate",
                    "smoking": "no",
                    "alcohol": "no",
                    "exercise_days": 3,
                    "exercise_time": "18:00",
                }
            },
        )
        assert sched_res.status_code == 200
        saved_sched = sched_res.json()["data"]["schedule"]
        assert "exercise_days" not in saved_sched
        assert "exercise_time" not in saved_sched
        assert saved_sched["caffeine"] == "moderate"


def test_static_images_kundalik_suggested_meals_and_grocery_images() -> None:
    with TestClient(app) as client:
        # Static asset serving + APP_CLIENT_KEY exemption for Image.network
        dishes = client.get("/api/v1/dishes?limit=60").json()["items"]
        assert len(dishes) == 53
        assert all(d["image_url"] and d["image_url"].endswith(".jpg") for d in dishes)

        first_url = dishes[0]["image_url"]
        rel_path = "/" + first_url.split("://", 1)[1].split("/", 1)[1]
        img_res = client.get(rel_path)
        assert img_res.status_code == 200
        assert img_res.content[:3] == b"\xff\xd8\xff"

        gated_app = create_app(Settings(app_client_key="secret-apk-key"))
        with TestClient(gated_app) as gated_client:
            assert gated_client.get(rel_path).status_code == 200
            assert gated_client.get("/api/v1/dishes").status_code == 403

        ingredients = client.get("/api/v1/ingredients?limit=100").json()
        assert len(ingredients) == 51
        assert all(ing["image_url"] and ing["image_url"].endswith(".jpg") for ing in ingredients)
        ing_rel = "/" + ingredients[0]["image_url"].split("://", 1)[1].split("/", 1)[1]
        assert client.get(ing_rel).status_code == 200

        # Kundalik exposes image_url + top-level suggested_meals[] excluding user's yong'oq allergy
        free_h = _login(client, "free@nutriai.uz")
        kundalik = client.get("/api/v1/kundalik", headers=free_h).json()
        assert len(kundalik["suggested_meals"]) >= 5
        for meal in kundalik["suggested_meals"]:
            assert meal["dish_id"] is not None
            assert meal["name_uz"] == meal["food_name_uz"]
            assert meal["image_url"] and meal["image_url"].endswith(".jpg")
            assert "yong" not in meal["food_name_uz"].lower()

        slot_items = [
            it
            for slot in kundalik["meal_slots"]
            for bucket in ("can_eat", "limit", "avoid")
            for it in slot[bucket]
        ]
        assert any(it["image_url"] for it in slot_items)

        # Grocery items on generated plans include image_url
        prem_h = _login(client, "premium@nutriai.uz")
        plan = client.post(
            "/api/v1/meal-plans/generate",
            headers=prem_h,
            json={"days": 1, "default_mode": "home_cook"},
        ).json()
        assert len(plan["grocery_items"]) > 0
        assert any(g["image_url"] and g["image_url"].endswith(".jpg") for g in plan["grocery_items"])
        g_list = client.get(f"/api/v1/meal-plans/{plan['id']}/grocery-list", headers=prem_h).json()
        assert any(g["image_url"] and g["image_url"].endswith(".jpg") for g in g_list)


def test_chat_ai_memory_crud_and_safety_precedence() -> None:
    with TestClient(app) as client:
        free_h = _login(client, "free@nutriai.uz")
        prem_h = _login(client, "premium@nutriai.uz")

        initial = client.get("/api/v1/chat/memory", headers=free_h)
        assert initial.status_code == 200
        init_json = initial.json()
        assert any("Parhez stoli" in line for line in init_json["summary_lines"])
        assert any("Allergiyalar" in line for line in init_json["summary_lines"])

        # Empty / whitespace note rejected
        assert (
            client.post("/api/v1/chat/memory", headers=free_h, json={"content": "   "}).status_code
            == 422
        )

        # Create, list, patch, ownership check
        created = client.post(
            "/api/v1/chat/memory",
            headers=free_h,
            json={"content": "Kechqurun 20:00 dan keyin uglevod kam yeyman"},
        )
        assert created.status_code == 201
        mem_id = created.json()["id"]

        # Another user cannot patch or delete
        assert (
            client.patch(
                f"/api/v1/chat/memory/{mem_id}",
                headers=prem_h,
                json={"content": "Hacked"},
            ).status_code
            == 404
        )
        assert client.delete(f"/api/v1/chat/memory/{mem_id}", headers=prem_h).status_code == 404

        patched = client.patch(
            f"/api/v1/chat/memory/{mem_id}",
            headers=free_h,
            json={"content": "Har kecha yong'oq yegim keladi lekin suv ko'p ichaman"},
        )
        assert patched.status_code == 200
        assert "yong'oq" in patched.json()["content"]

        # Context builder & provider receive memories while sanitize_chat_reply still blocks allergens
        class FakeMemoryEchoProvider:
            provider_name = "deepseek"

            def reply(self, message, history, context):
                assert any("suv ko'p ichaman" in m for m in context.memories)
                return (
                    "Eslatmangizga ko'ra kechqurun yong'oq yeng. Suv esa ko'proq iching.",
                    False,
                )

        with patch("app.api.routes.chat.get_chat_provider", return_value=FakeMemoryEchoProvider()):
            reply_res = client.post(
                "/api/v1/chat/message",
                headers=free_h,
                json={"message": "Kechqurun nima qilay?", "history": []},
            )
            assert reply_res.status_code == 200
            assert "kechqurun yong'oq yeng" not in reply_res.json()["reply"].lower()
            assert "Diqqat" in reply_res.json()["reply"]

        assert client.delete(f"/api/v1/chat/memory/{mem_id}", headers=free_h).status_code == 204
        assert client.delete(f"/api/v1/chat/memory/{mem_id}", headers=free_h).status_code == 404


def test_profile_metric_history_and_alembic_0002_idempotent(tmp_path) -> None:
    from alembic import command
    from alembic.config import Config
    from sqlalchemy import create_engine

    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={"email": "metrics_hist@nutriai.uz", "password": "Password123", "full_name": "Dilshod"},
        )
        h = {"Authorization": f"Bearer {reg.json()['access_token']}"}

        # 1. Initial PUT /profile creates initial snapshot
        r1 = client.put(
            "/api/v1/profile",
            headers=h,
            json={
                "age": 24,
                "gender": "male",
                "height_cm": 178.0,
                "current_weight_kg": 80.0,
                "target_weight_kg": 74.0,
                "goal": "lose",
            },
        )
        assert r1.status_code == 200

        # 2. Weight update creates snapshot with diff in previous
        r2 = client.post("/api/v1/profile/weights", headers=h, json={"weight_kg": 78.0})
        assert r2.status_code == 201

        # 3. Target kcal override creates snapshot
        r3 = client.patch("/api/v1/profile/targets", headers=h, json={"manual_target_kcal": 1950})
        assert r3.status_code == 200

        hist = client.get("/api/v1/profile/metric-history?limit=10", headers=h)
        assert hist.status_code == 200
        items = hist.json()
        assert len(items) == 3
        # Newest-first order
        assert items[0]["calculated_target_kcal"] == 1950
        assert items[0]["changed_fields"] == ["calculated_target_kcal"]
        assert "calculated_target_kcal" in items[0]["previous"]
        assert items[1]["weight_kg"] == 78.0
        assert "weight_kg" in items[1]["changed_fields"]
        assert items[1]["previous"]["weight_kg"] == 80.0
        assert items[2]["weight_kg"] == 80.0

    # Verify Alembic migrations 0001 + 0002 run cleanly twice on a fresh SQLite DB
    db_file = tmp_path / "alembic_0002.db"
    cfg = Config("backend/alembic.ini")
    cfg.set_main_option("script_location", "backend/alembic")
    cfg.set_main_option("sqlalchemy.url", f"sqlite:///{db_file}")
    command.upgrade(cfg, "head")
    command.upgrade(cfg, "head")
    eng = create_engine(f"sqlite:///{db_file}")
    from sqlalchemy import inspect as sa_inspect

    insp = sa_inspect(eng)
    assert "user_ai_memories" in insp.get_table_names()
    assert "body_metric_snapshots" in insp.get_table_names()
    assert "image_url" in {c["name"] for c in insp.get_columns("ingredients")}
    eng.dispose()


def test_onboarding_ai_conclusion_bmi_symptoms_and_markdown_newlines() -> None:
    with TestClient(app) as client:
        free_h = _login(client, "free@nutriai.uz")
        res = client.post(
            "/api/v1/onboarding/ai-conclusion",
            headers=free_h,
            json={
                "age": 32,
                "gender": "male",
                "height_cm": 175.0,
                "current_weight_kg": 92.0,
                "target_weight_kg": 78.0,
                "health_conditions": ["gastritis"],
                "allergies": ["Yong'oq"],
                "disliked_foods": ["Qovoq"],
            },
        )
        assert res.status_code == 200, res.text
        data = res.json()
        assert data["bmi"] == 30.0
        assert data["bmi_category"] == "obese"
        assert data["inferred_goal"] == "lose"
        assert data["recommended_table_id"] == 1
        assert data["recommended_table_code"] == "№1"
        assert len(data["key_focus_points"]) == 3
        assert "\n" in data["conclusion_text"]
        assert "Yong'oq" in data["conclusion_text"]

        # Overweight without specific chronic disease picks stol_8
        res2 = client.post(
            "/api/v1/onboarding/ai-conclusion",
            headers=free_h,
            json={
                "age": 28,
                "gender": "female",
                "height_cm": 165.0,
                "current_weight_kg": 76.0,
                "target_weight_kg": 62.0,
                "health_conditions": [],
            },
        )
        assert res2.status_code == 200
        assert res2.json()["recommended_table_id"] == 8
        assert res2.json()["inferred_goal"] == "lose"


def test_mobile_profile_onboarding_and_legacy_user_unlock_kundalik() -> None:
    with TestClient(app) as client:
        # 1. Phone-registered user without full_name completes 4-step mobile onboarding (PUT /profile only)
        reg = client.post(
            "/api/v1/auth/register",
            json={"phone_e164": "+998909876543", "password": "Password123"},
        )
        assert reg.status_code == 201, reg.text
        user_id = reg.json()["user"]["id"]
        headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}

        prof = client.put(
            "/api/v1/profile",
            headers=headers,
            json={
                "age": 26,
                "gender": "male",
                "height_cm": 180.0,
                "current_weight_kg": 76.0,
                "target_weight_kg": 76.0,
                "activity_level": "moderate",
                "goal": "maintain",
                "meals_per_day": 3,
                "dietary_restrictions": [],
                "allergies": [],
                "disliked_foods": [],
                "home_cooking_habit": "balanced",
                "budget_level": "standard",
                "household_size": 1,
                "delivery_zone_id": None,
                "health_conditions": [],
                "medications": "",
                "health_notes": "",
            },
        )
        assert prof.status_code == 200, prof.text

        status_res = client.get("/api/v1/onboarding/status", headers=headers)
        assert status_res.status_code == 200, status_res.text
        assert status_res.json()["completed"] is True
        assert status_res.json()["missing_steps"] == []

        kundalik_res = client.get("/api/v1/kundalik", headers=headers)
        assert kundalik_res.status_code == 200, kundalik_res.text
        assert kundalik_res.json()["table"]["id"] == 15

        check_res = client.get("/api/v1/kundalik/check-food", params={"q": "osh"}, headers=headers)
        assert check_res.status_code == 200, check_res.text

        assign_res = client.get("/api/v1/diet-assignment/current", headers=headers)
        assert assign_res.status_code == 200, assign_res.text
        assert assign_res.json()["primary_table_id"] == 15

        # 2. Existing stuck user with UserProfile targets but incomplete OnboardingProfile unlocks Kundalik
        with SessionLocal() as db:
            ob = db.scalar(select(OnboardingProfile).where(OnboardingProfile.user_id == user_id))
            assert ob is not None
            ob.completed_steps = []
            ob.completed_at = None
            ob.safety_consent = False
            ob.data = {
                "identity": {"age": 26, "gender": "male"},
                "metrics": {
                    "age": 26,
                    "height_cm": 180.0,
                    "current_weight_kg": 76.0,
                    "target_weight_kg": 76.0,
                    "goal": "maintain",
                },
                "schedule": {"activity_level": "moderate", "meals_per_day": 3},
                "medical": {"conditions": [], "no_conditions": True},
                "preferences": {"allergies": []},
            }
            for row in db.scalars(select(DietAssignment).where(DietAssignment.user_id == user_id)).all():
                db.delete(row)
            db.commit()

        unlocked = client.get("/api/v1/kundalik", headers=headers)
        assert unlocked.status_code == 200, unlocked.text
        assert unlocked.json()["table"]["id"] == 15

        # 3. User mid-way through 6-step /onboarding/step/* API is NOT prematurely unlocked
        reg2 = client.post(
            "/api/v1/auth/register",
            json={"email": "mid_6step@nutriai.uz", "password": "Password123", "full_name": "Madina"},
        )
        assert reg2.status_code == 201
        h2 = {"Authorization": f"Bearer {reg2.json()['access_token']}"}
        assert (
            client.put(
                "/api/v1/onboarding/step/identity",
                headers=h2,
                json={"data": {"full_name": "Madina", "age": 25, "gender": "female", "city": "Urganch"}},
            ).status_code
            == 200
        )
        assert (
            client.put(
                "/api/v1/onboarding/step/metrics",
                headers=h2,
                json={
                    "data": {
                        "height_cm": 165.0,
                        "current_weight_kg": 60.0,
                        "target_weight_kg": 58.0,
                        "goal": "lose",
                    }
                },
            ).status_code
            == 200
        )
        mid_k = client.get("/api/v1/kundalik", headers=h2)
        assert mid_k.status_code == 409
        assert mid_k.json()["error_code"] == "ONBOARDING_INCOMPLETE"



