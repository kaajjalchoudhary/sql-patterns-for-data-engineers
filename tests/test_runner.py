import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

import run  # noqa: E402
from run import compare, format_cell, same, split_statements  # noqa: E402


def test_split_statements_skips_line_comments():
    sql = "-- don't split here; it's a comment\nSELECT 1; -- trailing; note\nSELECT 2"
    assert split_statements(sql) == ["SELECT 1", "SELECT 2"]


def test_split_statements_keeps_dashes_inside_strings():
    assert split_statements("SELECT '--not a comment;'; SELECT 3") == [
        "SELECT '--not a comment;'",
        "SELECT 3",
    ]


def test_split_statements_handles_escaped_quotes():
    assert split_statements("SELECT 'it''s; fine'; SELECT 4") == ["SELECT 'it''s; fine'", "SELECT 4"]


def test_same_tolerates_number_bool_and_null_formatting():
    assert same(10.0, "10")
    assert same(True, "true")
    assert same(None, "")
    assert not same(None, "0")
    assert same("2024-01-01", "2024-01-01")


def test_compare_reports_each_kind_of_difference():
    expected = [["a", "b"], ["1", "x"], ["2", "y"]]
    assert compare(["a", "b"], [(1, "x"), (2, "y")], expected) == []
    problems = compare(["a", "c"], [(1, "x"), (3, "y")], expected)
    assert problems[0].startswith("columns")
    assert problems[1].startswith("row 2")
    assert compare(["a", "b"], [(1, "x")], expected) == ["1 rows != expected 2"]


def test_format_cell_matches_expected_csv_style():
    assert [format_cell(v) for v in (None, True, 10.0, 10.5, "x")] == ["", "true", "10", "10.5", "x"]


def test_csv_output_round_trips_through_check(tmp_path, monkeypatch, capsys):
    folder = tmp_path / "demo"
    folder.mkdir()
    (folder / "setup.sql").write_text("SELECT 1;")
    (folder / "query.sql").write_text("SELECT 1")
    monkeypatch.setattr(run, "PATTERNS", tmp_path)
    monkeypatch.setattr(run, "run", lambda name: (["n", "flag"], [(1.0, False), (None, True)]))

    assert run.main(["demo", "--csv"]) == 0
    (folder / "expected.csv").write_text(capsys.readouterr().out)
    assert (folder / "expected.csv").read_text() == "n,flag\n1,false\n,true\n"
    assert run.main(["demo", "--check"]) == 0
    assert "1 passed, 0 failed" in capsys.readouterr().out


def test_check_flags_a_wrong_expected_file(tmp_path, monkeypatch, capsys):
    folder = tmp_path / "demo"
    folder.mkdir()
    (folder / "query.sql").write_text("SELECT 1")
    (folder / "expected.csv").write_text("n\n2\n")
    monkeypatch.setattr(run, "PATTERNS", tmp_path)
    monkeypatch.setattr(run, "run", lambda name: (["n"], [(1,)]))

    assert run.main(["--check"]) == 1
    out = capsys.readouterr().out
    assert "FAIL  demo" in out and "0 passed, 1 failed" in out


def test_unknown_pattern_is_rejected(tmp_path, monkeypatch, capsys):
    monkeypatch.setattr(run, "PATTERNS", tmp_path)
    assert run.main(["nope"]) == 2
    assert "Unknown pattern" in capsys.readouterr().err
