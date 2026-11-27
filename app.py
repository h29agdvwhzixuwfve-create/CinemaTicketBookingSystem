"""CinemaTicketBookingSystem Streamlit admin dashboard."""
from datetime import date, time, timedelta
from pathlib import Path

import pandas as pd
import streamlit as st
from dotenv import load_dotenv
from mysql.connector import Error

# Make edits to the local .env effective on the next Streamlit rerun.
load_dotenv(Path(__file__).resolve().with_name(".env"), override=True)

from components.charts import revenue_chart, sales_chart
from components.dashboard_cards import metric_card
from components.sidebar import render_sidebar
from config.db import connection_error_message
from modules import customers, movies, reports, showtimes, tickets

st.set_page_config(
    page_title="CinéRania | Cinema Dashboard",
    page_icon="🎬",
    layout="wide",
    initial_sidebar_state="expanded",
)

st.markdown("""
<style>
@import url('https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700&display=swap');
:root { --red:#e11d2e; --ink:#0b0d10; --panel:#15181d; --line:#292e36; --muted:#9aa3ad; }
.stApp { background: radial-gradient(circle at 80% 0%, #241117 0, #0b0d10 34%); color:#f5f7fa; font-family:'DM Sans', sans-serif; }
[data-testid='stSidebar'] { background:#0f1115; border-right:1px solid var(--line); }
.brand { font:700 1.35rem 'Space Grotesk'; letter-spacing:.08em; color:#fff; padding:.8rem 0 .2rem; }
.brand span { color:var(--red); }
h1,h2,h3 { font-family:'Space Grotesk', sans-serif; }
.page-title { font:700 2rem 'Space Grotesk'; margin:.5rem 0 0; }
.page-subtitle { color:var(--muted); margin-bottom:1.5rem; }
.metric-card { background:linear-gradient(145deg,#1b1f26,#111318); border:1px solid var(--line); border-radius:16px; padding:1.1rem 1.2rem; min-height:148px; box-shadow:0 12px 32px #0004; }
.metric-icon { font-size:1.3rem; float:right; background:#3b1219; padding:.4rem .55rem; border-radius:10px; }
.metric-label { color:var(--muted); font-size:.84rem; margin-top:.2rem; }
.metric-value { font:700 1.9rem 'Space Grotesk'; margin-top:.35rem; }
.metric-helper { color:#77818d; font-size:.78rem; margin-top:.25rem; }
section[data-testid='stForm'] { background:#15181d; border:1px solid var(--line); padding:1rem; border-radius:14px; }
.stButton > button, .stDownloadButton > button { border-radius:9px; border:1px solid #5f1721; background:#ad1524; color:#fff; font-weight:600; }
.stButton > button:hover { border-color:#ff5968; background:#d51c30; }
[data-testid='stDataFrame'] { border:1px solid var(--line); border-radius:12px; }
</style>
""", unsafe_allow_html=True)


def run_db(action, success_message: str):
    try:
        action()
        st.success(success_message)
        st.rerun()
    except Exception as exc:
        st.error(connection_error_message(exc))


def page_header(title: str, subtitle: str):
    st.markdown(
        f"<div class='page-title'>{title}</div><div class='page-subtitle'>{subtitle}</div>",
        unsafe_allow_html=True,
    )


def normalize_time(value) -> time:
    """Convert MySQL TIME values into the datetime.time Streamlit expects."""
    if isinstance(value, time):
        return value
    if isinstance(value, timedelta):
        total_seconds = int(value.total_seconds()) % (24 * 60 * 60)
        hours, remainder = divmod(total_seconds, 60 * 60)
        minutes, seconds = divmod(remainder, 60)
        return time(hours, minutes, seconds)
    return time.fromisoformat(str(value))


def show_table(rows: list[dict]):
    if rows:
        st.dataframe(pd.DataFrame(rows), use_container_width=True, hide_index=True)
    else:
        st.info("No records found.")


def overview_page():
    page_header("Good evening, Rania 👋", "Your cinema at a glance, powered by live MySQL data.")
    try:
        metrics = reports.overview_metrics()
        columns = st.columns(5)
        items = [
            ("Total Movies", metrics.get("TotalMovies", 0), "In your catalog", "🎞️"),
            ("Customers", metrics.get("TotalCustomers", 0), "Registered guests", "👥"),
            ("Tickets Sold", metrics.get("TotalTicketsSold", 0), "All-time bookings", "🎟️"),
            ("Upcoming Shows", metrics.get("UpcomingShowtimes", 0), "From today onward", "🕒"),
            ("Revenue", f"EGP {float(metrics.get('TotalRevenue', 0)):,.2f}", "From sold tickets", "💰"),
        ]
        for column, item in zip(columns, items):
            with column:
                metric_card(*item)
        st.markdown("### Upcoming showtimes")
        show_table(showtimes.list_showtimes(True))
    except Exception as exc:
        st.error(connection_error_message(exc))


def movies_page():
    page_header("Movies", "Manage the catalog while keeping schedule integrity protected.")
    search = st.text_input("Search movies", placeholder="Title or genre")
    try:
        rows = movies.list_movies(search)
    except Exception as exc:
        st.error(connection_error_message(exc))
        rows = []

    with st.expander("Add a movie", expanded=False):
        with st.form("add_movie"):
            c1, c2, c3, c4 = st.columns(4)
            title = c1.text_input("Title")
            genre = c2.text_input("Genre")
            duration = c3.number_input("Duration (minutes)", 1, 600, 120)
            rating = c4.text_input("Rating", value="PG-13")
            if st.form_submit_button("Add movie"):
                run_db(lambda: movies.add_movie(title, genre, duration, rating), "Movie added.")
    show_table(rows)

    if rows:
        with st.expander("Edit or delete a movie"):
            selected = st.selectbox(
                "Movie", rows, format_func=lambda row: f"{row['Title']} (ID {row['MovieID']})"
            )
            with st.form("edit_movie"):
                c1, c2, c3, c4 = st.columns(4)
                title = c1.text_input("Title", selected["Title"])
                genre = c2.text_input("Genre", selected["Genre"])
                duration = c3.number_input("Duration (minutes)", 1, 600, int(selected["Duration"]))
                rating = c4.text_input("Rating", selected["Rating"])
                a, b = st.columns(2)
                if a.form_submit_button("Save changes"):
                    run_db(
                        lambda: movies.update_movie(
                            selected["MovieID"], title, genre, duration, rating
                        ),
                        "Movie updated.",
                    )
                if b.form_submit_button("Delete movie"):
                    run_db(lambda: movies.delete_movie(selected["MovieID"]), "Movie deleted.")


def showtimes_page():
    page_header("Showtimes", "Conflicts are rejected automatically; end times are calculated live.")
    try:
        movie_options = movies.movie_options()
        rows = showtimes.list_showtimes()
    except Exception as exc:
        st.error(connection_error_message(exc))
        movie_options, rows = [], []

    with st.expander("Add a showtime", expanded=False):
        if not movie_options:
            st.info("Add a movie before scheduling a showtime.")
        else:
            with st.form("add_showtime"):
                c1, c2, c3, c4, c5 = st.columns(5)
                movie = c1.selectbox("Movie", movie_options, format_func=lambda row: row["Title"])
                show_date = c2.date_input("Date", date.today())
                start = c3.time_input("Start time", time(18, 0))
                hall = c4.number_input("Hall", 1, 99, 1)
                price = c5.number_input("Price (EGP)", 1.0, 10000.0, 150.0)
                if st.form_submit_button("Schedule showtime"):
                    run_db(
                        lambda: showtimes.add_showtime(
                            show_date, start, hall, price, movie["MovieID"]
                        ),
                        "Showtime scheduled.",
                    )
    show_table(rows)

    if rows and movie_options:
        with st.expander("Edit a showtime"):
            selected = st.selectbox(
                "Showtime", rows,
                format_func=lambda row: f"{row['Title']} | {row['ShowDate']} {row['StartTime']}",
            )
            with st.form("edit_showtime"):
                c1, c2, c3, c4, c5 = st.columns(5)
                movie = c1.selectbox(
                    "Movie", movie_options,
                    index=next((i for i, x in enumerate(movie_options) if x["MovieID"] == selected["MovieID"]), 0),
                    format_func=lambda row: row["Title"],
                )
                show_date = c2.date_input("Date", selected["ShowDate"])
                start = c3.time_input("Start time", normalize_time(selected["StartTime"]))
                hall = c4.number_input("Hall", 1, 99, int(selected["HallNumber"]))
                price = c5.number_input("Price (EGP)", 1.0, 10000.0, float(selected["TicketPrice"]))
                if st.form_submit_button("Save showtime"):
                    run_db(
                        lambda: showtimes.update_showtime(
                            selected["ShowtimeID"], show_date, start, hall, price, movie["MovieID"]
                        ),
                        "Showtime updated.",
                    )


def customers_page():
    page_header("Customers", "Customer records and complete booking history.")
    search = st.text_input("Search customers", placeholder="Name or phone")
    try:
        rows = customers.list_customers(search)
    except Exception as exc:
        st.error(connection_error_message(exc))
        rows = []

    with st.expander("Add a customer", expanded=False):
        with st.form("add_customer"):
            name = st.text_input("Name")
            phone = st.text_input("Phone")
            if st.form_submit_button("Add customer"):
                run_db(lambda: customers.add_customer(name, phone), "Customer added.")
    show_table(rows)

    if rows:
        selected = st.selectbox(
            "View booking history", rows, format_func=lambda row: f"{row['Name']} — {row['Phone']}"
        )
        try:
            show_table(customers.booking_history(selected["CustomerID"]))
        except Exception as exc:
            st.error(connection_error_message(exc))


def tickets_page():
    page_header("Tickets", "Book seats safely and see every sold ticket in real time.")
    try:
        customer_options = customers.list_customers()
        showtime_options = showtimes.showtime_options()
        rows = tickets.list_tickets()
    except Exception as exc:
        st.error(connection_error_message(exc))
        customer_options, showtime_options, rows = [], [], []

    with st.expander("Book a ticket", expanded=False):
        if not customer_options or not showtime_options:
            st.info("Add a customer and a showtime before booking.")
        else:
            with st.form("book_ticket"):
                c1, c2, c3 = st.columns(3)
                customer = c1.selectbox(
                    "Customer", customer_options,
                    format_func=lambda row: f"{row['Name']} — {row['Phone']}",
                )
                showtime = c2.selectbox(
                    "Showtime", showtime_options,
                    format_func=lambda row: f"{row['Title']} | {row['ShowDate']} {row['StartTime']}",
                )
                seat = c3.text_input("Seat number", placeholder="A01")
                if st.form_submit_button("Book ticket"):
                    run_db(
                        lambda: tickets.book_ticket(
                            customer["CustomerID"], showtime["ShowtimeID"], seat
                        ),
                        "Ticket booked.",
                    )
    show_table(rows)

    if showtime_options:
        chosen = st.selectbox(
            "View booked seats", showtime_options,
            format_func=lambda row: f"{row['Title']} | Hall {row['HallNumber']} | {row['ShowDate']} {row['StartTime']}",
        )
        try:
            show_table(tickets.booked_seats(chosen["ShowtimeID"]))
        except Exception as exc:
            st.error(connection_error_message(exc))


def reports_page():
    page_header("Reports & Analytics", "Live performance reporting from MySQL views.")
    try:
        sales = reports.ticket_sales_by_movie()
        revenue = reports.revenue_by_movie()
        c1, c2 = st.columns(2)
        with c1:
            if sales:
                st.plotly_chart(sales_chart(sales), use_container_width=True)
            else:
                st.info("No movie sales data yet.")
        with c2:
            if revenue and any(float(row["Revenue"]) for row in revenue):
                st.plotly_chart(revenue_chart(revenue), use_container_width=True)
            else:
                st.info("No revenue data yet.")
        st.subheader("Sales by movie")
        show_table(sales)
        st.subheader("Revenue by movie")
        show_table(revenue)
    except Exception as exc:
        st.error(connection_error_message(exc))


page = render_sidebar()
try:
    {
        "Overview": overview_page,
        "Movies": movies_page,
        "Showtimes": showtimes_page,
        "Customers": customers_page,
        "Tickets": tickets_page,
        "Reports & Analytics": reports_page,
    }[page]()
except Error as exc:
    st.error(connection_error_message(exc))
    st.info("Create .env from .env.example, run database/install.sql in MySQL Workbench, then refresh this page.")

