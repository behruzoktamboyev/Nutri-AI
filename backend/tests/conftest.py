import os
from pathlib import Path
import shutil
import tempfile
from typing import Iterator

import pytest

_TEST_DB = Path(tempfile.gettempdir()) / f"nutri_ai_pytest_{os.getpid()}.db"
_TEST_UPLOADS = Path(tempfile.gettempdir()) / f"nutri_ai_uploads_{os.getpid()}"
if _TEST_DB.exists():
    _TEST_DB.unlink()

os.environ["DATABASE_URL"] = f"sqlite:///{_TEST_DB}"
os.environ["UPLOAD_DIR"] = str(_TEST_UPLOADS)


@pytest.fixture(scope="session", autouse=True)
def cleanup_test_artifacts() -> Iterator[None]:
    """Ensure isolated SQLite test DB and upload directory are cleaned up after pytest."""
    yield
    if _TEST_DB.exists():
        _TEST_DB.unlink()
    if _TEST_UPLOADS.exists():
        shutil.rmtree(_TEST_UPLOADS, ignore_errors=True)
