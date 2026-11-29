import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from run import PATTERNS, check, list_patterns, split_statements  # noqa: E402


def test_every_pattern_has_all_files():
    for name in list_patterns():
        for f in ("setup.sql", "query.sql", "expected.csv"):
            assert (PATTERNS / name / f).exists(), f"{name} is missing {f}"


@pytest.mark.parametrize("name", list_patterns())
def test_pattern_matches_expected(name):
    problems = check(name)
    assert not problems, f"{name}: " + "; ".join(problems)


def test_split_statements_ignores_semicolons_in_strings():
    assert split_statements("SELECT 'a;b'; SELECT 2;") == ["SELECT 'a;b'", "SELECT 2"]
