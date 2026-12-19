from pathlib import Path
import re

from fastapi.testclient import TestClient
import pytest
import yaml

from app.adapters import (
    get_llm_planner,
    get_otp_provider,
    get_payment_provider,
    get_vlm_provider,
)
from app.adapters.llm import MealCandidateInput, MealPlanGenerationRequest
from app.adapters.payments import PaymentMethod, PaymentStatus
from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.core.money import calculate_order_financials, format_uzs
from app.core.security import (
    AuthenticatedActor,
    SubscriptionTier,
    UserRole,
    create_access_token,
    decode_access_token,
    require_premium,
    require_roles,
)
from app.core.uzbek import expand_uzbek_search_terms, normalize_uzbek_latin
from app.db.session import create_db_engine, normalize_database_url
from app.main import app, create_app


def test_health_and_meta_endpoints() -> None:
    with TestClient(app) as client:
        health_res = client.get("/health")
        assert health_res.status_code == 200
        assert health_res.json()["status"] == "ok"

        meta_res = client.get("/api/v1/meta")
        assert meta_res.status_code == 200
        meta = meta_res.json()
        assert meta["currency"] == "UZS"
        assert meta["language"] == "uz-Latn"
        assert meta["metric_units"] == ["g", "kg", "ml", "cm", "kcal"]
        assert meta["default_city"] == "Urganch"
        assert meta["premium_price_uzs"] == 39000
        assert meta["premium_price_formatted"] == "39 000 so'm"
        assert 1200 <= meta["default_commission_bps"] <= 1500
        assert len(meta["delivery_zones"]) >= 1
        assert all(z["city"] == "Urganch" for z in meta["delivery_zones"])
        # Ensure no Cyrillic / Russian characters appear in API metadata
        assert not re.search(r"[\u0400-\u04FF]", meta_res.text)


def test_error_envelope_on_unknown_route() -> None:
    with TestClient(app) as client:
        res = client.get("/api/v1/does-not-exist")
        assert res.status_code == 404
        body = res.json()
        assert body["error_code"] == "NOT_FOUND"
        assert "message" in body


def test_integer_uzs_commission_arithmetic_and_float_rejection() -> None:
    snap = calculate_order_financials(
        subtotal_uzs=100000,
        delivery_fee_uzs=10000,
        commission_rate_bps=1350,
    )
    assert snap.commission_uzs == 13500
    assert snap.kitchen_payout_uzs == 86500
    assert snap.total_uzs == 110000
    assert format_uzs(39000) == "39 000 so'm"

    with pytest.raises(ValueError):
        calculate_order_financials(10000.5, 5000, 1300)  # type: ignore[arg-type]

    with pytest.raises(ValueError):
        calculate_order_financials(-100, 5000, 1300)


def test_uzbek_apostrophe_and_synonym_normalization() -> None:
    variants = ["sho'rva", "sho‘rva", "sho’rva", "sho`rva", "shoʻrva", "shorva"]
    normalized = {normalize_uzbek_latin(v) for v in variants}
    assert normalized == {"shorva"}

    osh_terms = expand_uzbek_search_terms("Tovuq osh")
    assert "tovuq osh" in osh_terms
    assert "tovuq palov" in osh_terms


def test_rbac_and_premium_entitlement_guards() -> None:
    free_b2c = AuthenticatedActor(
        user_id=10,
        role=UserRole.B2C,
        subscription_tier=SubscriptionTier.FREE,
    )
    token = create_access_token(free_b2c)
    decoded = decode_access_token(token)
    assert decoded.user_id == 10
    assert decoded.role == UserRole.B2C
    assert decoded.subscription_tier == SubscriptionTier.FREE

    kitchen_only = require_roles(UserRole.KITCHEN)
    with pytest.raises(AppError) as role_exc:
        kitchen_only(free_b2c)
    assert role_exc.value.error_code == ErrorCode.FORBIDDEN_ROLE
    assert role_exc.value.status_code == 403

    with pytest.raises(AppError) as prem_exc:
        require_premium(free_b2c)
    assert prem_exc.value.error_code == ErrorCode.PREMIUM_REQUIRED
    assert prem_exc.value.status_code == 403


def test_mock_adapters_work_without_api_keys() -> None:
    otp_res = get_otp_provider().send_otp("+998901234567", "123456")
    assert otp_res.delivered is True
    assert otp_res.provider == "mock"

    plan_res = get_llm_planner().generate_plan(
        MealPlanGenerationRequest(
            days=1,
            meals_per_day=3,
            target_kcal=2100,
            tolerance_pct=5,
            candidates=(
                MealCandidateInput(1, "Qaynatma tuxum va non", "nonushta", 180, 200),
                MealCandidateInput(2, "Tovuq palov", "tushlik", 170, 320),
                MealCandidateInput(3, "Qo'y go'shtli sho'rva", "kechki_ovqat", 95, 400),
            ),
        )
    )
    assert plan_res.provider == "mock"
    assert len(plan_res.items) == 3

    vlm_res = get_vlm_provider().analyze_photo(b"fake-jpeg-bytes", "manti.jpg")
    assert vlm_res.provider == "mock"
    assert vlm_res.primary_candidate.estimated_weight_g > 0

    pay_res = get_payment_provider().create_payment("ORD-1", 45000, PaymentMethod.MOCK_CARD)
    assert pay_res.provider == "mock"
    assert pay_res.amount_uzs == 45000
    assert pay_res.status == PaymentStatus.PAID


def test_openapi_yaml_matches_live_app() -> None:
    contracts_openapi = Path(__file__).resolve().parents[2] / "contracts" / "openapi.yaml"
    assert contracts_openapi.exists()
    on_disk = yaml.safe_load(contracts_openapi.read_text(encoding="utf-8"))
    assert on_disk == app.openapi()


def test_postgres_url_normalization_and_engine_config() -> None:
    assert (
        normalize_database_url("postgres://user:pass@db.supabase.co:5432/postgres")
        == "postgresql+psycopg2://user:pass@db.supabase.co:5432/postgres"
    )
    assert (
        normalize_database_url("postgresql://user:pass@db.supabase.co:5432/postgres")
        == "postgresql+psycopg2://user:pass@db.supabase.co:5432/postgres"
    )
    pg_engine = create_db_engine("postgres://user:pass@localhost:5432/nutri_ai")
    assert pg_engine.dialect.name == "postgresql"
    assert pg_engine.pool._pre_ping is True


def test_headless_production_mode_and_client_key_enforcement() -> None:
    prod_settings = Settings(
        app_env="production",
        cors_origins="",
        app_client_key="apk-secret-key-2026",
    )
    assert prod_settings.cors_origin_list() == []
    prod_app = create_app(prod_settings)

    with TestClient(prod_app) as client:
        # /health is always allowed without X-App-Client-Key
        health = client.get("/health")
        assert health.status_code == 200

        # Requests without or with wrong X-App-Client-Key return 403 FORBIDDEN_CLIENT
        missing_hdr = client.get("/api/v1/meta")
        assert missing_hdr.status_code == 403
        assert missing_hdr.json()["error_code"] == "FORBIDDEN_CLIENT"

        wrong_hdr = client.get(
            "/api/v1/meta",
            headers={"X-App-Client-Key": "wrong-key"},
        )
        assert wrong_hdr.status_code == 403
        assert wrong_hdr.json()["error_code"] == "FORBIDDEN_CLIENT"

        # Matching X-App-Client-Key succeeds
        ok_hdr = client.get(
            "/api/v1/meta",
            headers={"X-App-Client-Key": "apk-secret-key-2026"},
        )
        assert ok_hdr.status_code == 200

        # Swagger/ReDoc/OpenAPI disabled in production even with valid client key
        for doc_path in ("/docs", "/redoc", "/openapi.json"):
            doc_res = client.get(
                doc_path,
                headers={"X-App-Client-Key": "apk-secret-key-2026"},
            )
            assert doc_res.status_code == 404
