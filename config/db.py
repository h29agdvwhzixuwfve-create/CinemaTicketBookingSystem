"""MySQL connection and query helpers."""
from contextlib import contextmanager
from pathlib import Path
import os

from dotenv import load_dotenv
import mysql.connector
from mysql.connector import Error

ROOT_DIR = Path(__file__).resolve().parents[1]
load_dotenv(ROOT_DIR / ".env")


def connection_config() -> dict:
    # Reload the local settings on every connection attempt so changes to
    # .env take effect without requiring a full Streamlit process restart.
    load_dotenv(ROOT_DIR / ".env", override=True)
    return {
        "host": os.getenv("DB_HOST", "127.0.0.1"),
        "port": int(os.getenv("DB_PORT", "3306")),
        "database": os.getenv("DB_NAME", "cinema_ticket_booking"),
        "user": os.getenv("DB_USER", "root"),
        "password": os.getenv("DB_PASSWORD", ""),
    }


@contextmanager
def get_connection():
    connection = None
    try:
        connection = mysql.connector.connect(**connection_config())
        yield connection
    finally:
        if connection and connection.is_connected():
            connection.close()


def fetch_all(sql: str, params: tuple = ()) -> list[dict]:
    with get_connection() as connection:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(sql, params)
        rows = cursor.fetchall()
        cursor.close()
        return rows


def fetch_one(sql: str, params: tuple = ()) -> dict | None:
    rows = fetch_all(sql, params)
    return rows[0] if rows else None


def execute(sql: str, params: tuple = ()) -> int:
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.execute(sql, params)
        connection.commit()
        last_id = cursor.lastrowid
        cursor.close()
        return last_id


def call_procedure(name: str, args: tuple = ()) -> None:
    with get_connection() as connection:
        cursor = connection.cursor()
        cursor.callproc(name, args)
        # Procedures return diagnostic result sets (including lock-release
        # statements); drain them before closing the connection.
        for result in cursor.stored_results():
            result.fetchall()
        connection.commit()
        cursor.close()


def connection_error_message(error: Exception) -> str:
    if isinstance(error, Error):
        return f"Database connection failed: {error.msg}"
    return f"Database operation failed: {error}"

