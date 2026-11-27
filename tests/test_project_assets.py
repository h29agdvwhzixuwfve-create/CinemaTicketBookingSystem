from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


def test_required_files_exist():
    expected = [
        "app.py",
        "requirements.txt",
        ".env.example",
        "database/install.sql",
        "database/schema.sql",
        "database/triggers.sql",
        "database/procedures.sql",
        "database/views.sql",
    ]
    assert all((ROOT / path).exists() for path in expected)


def test_no_end_time_column_is_stored():
    schema = read("database/schema.sql").lower()
    assert "endtime" not in schema
    assert "end_time" not in schema


def test_double_booking_constraint_exists():
    assert "uq_tickets_showtime_seat unique (showtimeid, seatnumber)" in read("database/schema.sql").lower()


def test_overlap_logic_allows_consecutive_shows():
    triggers = read("database/triggers.sql")
    assert "< TIMESTAMPADD" in triggers
    assert "> TIMESTAMP(" in triggers


def test_python_uses_parameterized_queries():
    db = read("config/db.py")
    assert "cursor.execute(sql, params)" in db

