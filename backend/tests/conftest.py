import os
from pathlib import Path
import tempfile
from typing import Iterator

import pytest

_TEST_DB = Path(tempfile.gettempdir()) / f"nutri_ai_pytest_{os.getpid()}.db"
if _TEST_DB.exists():
    _TEST_DB.unlink()

os.environ["DATABASE_URL"] = f"sqlite:///{_TEST_DB}"


@pytest.fixture(scope="session", autouse=True)
def cleanup_test_db() -> Iterator[None]:
    """Ensure isolated SQLite test database is removed after pytest finishes."""
    yield
    if _TEST_DB.exists():
        _TEST_DB.unlink()
