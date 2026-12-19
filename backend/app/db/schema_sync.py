from sqlalchemy import Engine, inspect, text


def ensure_schema_columns(engine: Engine) -> None:
    """Idempotently add new columns to existing PostgreSQL/SQLite tables after create_all()."""
    inspector = inspect(engine)
    if "user_profiles" not in inspector.get_table_names():
        return

    existing_cols = {col["name"] for col in inspector.get_columns("user_profiles")}
    is_pg = engine.dialect.name == "postgresql"

    statements: list[str] = []
    if "health_conditions" not in existing_cols:
        statements.append(
            "ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS health_conditions JSON NOT NULL DEFAULT '[]'"
            if is_pg
            else "ALTER TABLE user_profiles ADD COLUMN health_conditions JSON NOT NULL DEFAULT '[]'"
        )
    if "medications" not in existing_cols:
        statements.append(
            "ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS medications VARCHAR(500) NOT NULL DEFAULT ''"
            if is_pg
            else "ALTER TABLE user_profiles ADD COLUMN medications VARCHAR(500) NOT NULL DEFAULT ''"
        )
    if "health_notes" not in existing_cols:
        statements.append(
            "ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS health_notes TEXT NOT NULL DEFAULT ''"
            if is_pg
            else "ALTER TABLE user_profiles ADD COLUMN health_notes TEXT NOT NULL DEFAULT ''"
        )

    if not statements:
        return

    with engine.begin() as conn:
        for stmt in statements:
            conn.execute(text(stmt))
