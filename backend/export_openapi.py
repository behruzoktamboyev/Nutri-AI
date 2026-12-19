"""Export live FastAPI OpenAPI 3.x schema directly to contracts/openapi.yaml."""

from pathlib import Path
import sys

import yaml

BACKEND_DIR = Path(__file__).resolve().parent
REPO_ROOT = BACKEND_DIR.parent

if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.main import app  # noqa: E402


def export_openapi_schema(output_path: Path | None = None) -> Path:
    """Generate OpenAPI schema from the live FastAPI app and write YAML."""
    target = output_path or (REPO_ROOT / "contracts" / "openapi.yaml")
    target.parent.mkdir(parents=True, exist_ok=True)
    schema = app.openapi()
    yaml_text = yaml.safe_dump(schema, sort_keys=False, allow_unicode=True)
    target.write_text(yaml_text, encoding="utf-8")
    return target


if __name__ == "__main__":
    written = export_openapi_schema()
    print(f"Exported OpenAPI schema to {written}")
