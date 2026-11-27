"""Showtime scheduling queries."""
from config.db import call_procedure, execute, fetch_all


def list_showtimes(upcoming_only: bool = False) -> list[dict]:
    clause = "WHERE ShowDate >= CURDATE()" if upcoming_only else ""
    return fetch_all(
        f"""SELECT ShowtimeID, MovieID, Title, ShowDate, StartTime, EndTime,
                   HallNumber, TicketPrice, TicketsSold
            FROM vw_showtime_schedule {clause}
            ORDER BY ShowDate, StartTime, HallNumber"""
    )


def add_showtime(show_date, start_time, hall_number: int, ticket_price: float, movie_id: int) -> None:
    call_procedure("sp_create_showtime", (show_date, start_time, hall_number, ticket_price, movie_id))


def update_showtime(showtime_id: int, show_date, start_time, hall_number: int, ticket_price: float, movie_id: int) -> None:
    call_procedure(
        "sp_update_showtime",
        (showtime_id, show_date, start_time, hall_number, ticket_price, movie_id),
    )


def delete_showtime(showtime_id: int) -> None:
    execute("DELETE FROM Showtimes WHERE ShowtimeID=%s", (showtime_id,))


def showtime_options() -> list[dict]:
    return fetch_all(
        """SELECT ShowtimeID, Title, ShowDate, StartTime, HallNumber, TicketPrice
           FROM vw_showtime_schedule WHERE ShowDate >= CURDATE()
           ORDER BY ShowDate, StartTime"""
    )

