"""Ticket booking queries with stored-procedure transaction protection."""
from config.db import call_procedure, fetch_all


def list_tickets() -> list[dict]:
    return fetch_all(
        """SELECT TicketID, CustomerID, CustomerName, ShowtimeID, Title, ShowDate,
                   StartTime, HallNumber, SeatNumber, TicketPrice, BookingDate
           FROM vw_ticket_details ORDER BY BookingDate DESC, TicketID DESC"""
    )


def book_ticket(customer_id: int, showtime_id: int, seat_number: str) -> None:
    call_procedure("sp_book_ticket", (customer_id, showtime_id, seat_number.strip().upper()))


def booked_seats(showtime_id: int) -> list[dict]:
    return fetch_all(
        """SELECT SeatNumber, CustomerName, BookingDate
           FROM vw_ticket_details WHERE ShowtimeID=%s ORDER BY SeatNumber""",
        (showtime_id,),
    )

