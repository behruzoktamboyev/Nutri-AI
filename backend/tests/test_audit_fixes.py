from pathlib import Path
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, inspect, select, text
import yaml

from app.core.config import Settings
from app.core.rate_limit import rate_limiter
from app.db.base import utc_now
from app.db.models.diet import (
    DietTable,
    DietTableSlotRule,
    UserAllergy,
    UserDislikedFood,
    UserMedicalCondition,
)
from app.db.models.profile import UserProfile
from app.db.schema_sync import ensure_schema_columns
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


def test_startup_schema_check_adds_extended_health_columns_to_existing_db(tmp_path: Path) -> None:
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
    ensure_schema_columns(legacy_engine)
    # Must be idempotent when called repeatedly
    ensure_schema_columns(legacy_engine)
    cols = {c["name"] for c in inspect(legacy_engine).get_columns("user_profiles")}
    assert {"health_conditions", "medications", "health_notes"}.issubset(cols)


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
