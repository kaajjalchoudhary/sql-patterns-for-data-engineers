"""Run a SQL pattern against its sample data in an in-memory DuckDB.

python run.py --list
python run.py sessionization
python run.py sessionization --csv > patterns/sessionization/expected.csv
python run.py --check
"""

from __future__ import annotations

import argparse
import csv
import sys
from pathlib import Path

import duckdb

PATTERNS = Path(__file__).resolve().parent / "patterns"


def list_patterns() -> list[str]:
    return sorted(p.name for p in PATTERNS.iterdir() if (p / "query.sql").exists())


def split_statements(sql: str) -> list[str]:
    """Split a script on semicolons that are not inside strings or -- comments."""
    statements, current, in_string = [], [], False
    i = 0
    while i < len(sql):
        ch = sql[i]
        if not in_string and sql.startswith("--", i):
            end = sql.find("\n", i)
            i = len(sql) if end == -1 else end
            continue
        if ch == "'":
            in_string = not in_string
        if ch == ";" and not in_string:
            statements.append("".join(current))
            current = []
        else:
            current.append(ch)
        i += 1
    statements.append("".join(current))
    return [s.strip() for s in statements if s.strip()]


def run(name: str) -> tuple[list[str], list[tuple]]:
    folder = PATTERNS / name
    with duckdb.connect() as con:
        for statement in split_statements((folder / "setup.sql").read_text()):
            con.execute(statement)
        result = con.execute((folder / "query.sql").read_text())
        columns = [d[0] for d in result.description]
        return columns, result.fetchall()


def same(actual, expected: str) -> bool:
    """Compare a DuckDB value with a CSV cell, tolerant of number and boolean formatting."""
    if actual is None:
        return expected == ""
    if isinstance(actual, bool):
        return str(actual).lower() == expected.lower()
    try:
        return abs(float(actual) - float(expected)) < 1e-9
    except (TypeError, ValueError):
        return str(actual) == expected


def compare(columns: list[str], rows: list[tuple], expected: list[list[str]]) -> list[str]:
    """Return a list of differences between a query result and expected CSV rows."""
    if not expected:
        return ["expected.csv is empty"]
    problems = []
    if columns != expected[0]:
        problems.append(f"columns {columns} != expected {expected[0]}")
    if len(rows) != len(expected) - 1:
        problems.append(f"{len(rows)} rows != expected {len(expected) - 1}")
    for n, (got, want) in enumerate(zip(rows, expected[1:]), start=1):
        if len(got) != len(want) or not all(same(a, e) for a, e in zip(got, want)):
            problems.append(f"row {n}: got {list(got)}, want {want}")
    return problems


def check(name: str) -> list[str]:
    """Run a pattern and compare it with its expected.csv."""
    expected_file = PATTERNS / name / "expected.csv"
    if not expected_file.exists():
        return ["missing expected.csv"]
    with open(expected_file, newline="") as fh:
        expected = list(csv.reader(fh))
    try:
        columns, rows = run(name)
    except duckdb.Error as exc:
        return [f"query failed: {exc}"]
    return compare(columns, rows, expected)


def format_cell(value) -> str:
    if value is None:
        return ""
    if isinstance(value, bool):
        return str(value).lower()
    if isinstance(value, float) and value.is_integer():
        return str(int(value))
    return str(value)


def print_table(columns: list[str], rows: list[tuple]) -> None:
    cells = [columns] + [[format_cell(v) for v in row] for row in rows]
    widths = [max(len(r[i]) for r in cells) for i in range(len(columns))]
    for i, row in enumerate(cells):
        print("  ".join(v.ljust(w) for v, w in zip(row, widths)).rstrip())
        if i == 0:
            print("  ".join("-" * w for w in widths))


def print_csv(columns: list[str], rows: list[tuple]) -> None:
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(columns)
    writer.writerows([format_cell(v) for v in row] for row in rows)


def check_all(names: list[str]) -> int:
    failed = 0
    for name in names:
        problems = check(name)
        print(f"{'FAIL' if problems else 'ok  '}  {name}")
        for problem in problems:
            print(f"      {problem}")
        failed += bool(problems)
    print(f"\n{len(names) - failed} passed, {failed} failed")
    return 1 if failed else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("pattern", nargs="?", help="pattern folder name")
    parser.add_argument("--list", action="store_true", help="list available patterns")
    parser.add_argument("--csv", action="store_true", help="print the result as CSV")
    parser.add_argument(
        "--check",
        action="store_true",
        help="compare the result with expected.csv (all patterns if none is given)",
    )
    args = parser.parse_args(argv)

    if args.pattern and args.pattern not in list_patterns():
        print(f"Unknown pattern {args.pattern!r}. Try --list.", file=sys.stderr)
        return 2
    if args.check:
        return check_all([args.pattern] if args.pattern else list_patterns())
    if args.list or not args.pattern:
        print("\n".join(list_patterns()))
        return 0

    columns, rows = run(args.pattern)
    (print_csv if args.csv else print_table)(columns, rows)
    return 0


if __name__ == "__main__":
    sys.exit(main())
