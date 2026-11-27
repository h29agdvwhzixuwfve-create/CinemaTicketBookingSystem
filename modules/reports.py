"""Live reporting queries."""
from config.db import fetch_all, fetch_one


def overview_metrics() -> dict:
    return fetch_one("SELECT * FROM vw_dashboard_metrics") or {}


def ticket_sales_by_movie() -> list[dict]:
    return fetch_all("SELECT * FROM vw_ticket_sales_by_movie ORDER BY TicketsSold DESC, Title")


def revenue_by_movie() -> list[dict]:
    return fetch_all("SELECT * FROM vw_revenue_by_movie ORDER BY Revenue DESC, Title")

