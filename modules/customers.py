"""Customer management and booking history queries."""
from config.db import execute, fetch_all


def list_customers(search: str = "") -> list[dict]:
    pattern = f"%{search.strip()}%"
    return fetch_all(
        """SELECT CustomerID, Name, Phone, TicketsBooked
           FROM vw_customer_summary
           WHERE Name LIKE %s OR Phone LIKE %s
           ORDER BY Name""",
        (pattern, pattern),
    )


def add_customer(name: str, phone: str) -> int:
    return execute("INSERT INTO Customers (Name, Phone) VALUES (%s, %s)", (name.strip(), phone.strip()))


def update_customer(customer_id: int, name: str, phone: str) -> None:
    execute("UPDATE Customers SET Name=%s, Phone=%s WHERE CustomerID=%s", (name.strip(), phone.strip(), customer_id))


def delete_customer(customer_id: int) -> None:
    execute("DELETE FROM Customers WHERE CustomerID=%s", (customer_id,))


def booking_history(customer_id: int) -> list[dict]:
    return fetch_all(
        """SELECT TicketID, Title, ShowDate, StartTime, HallNumber, SeatNumber,
                   TicketPrice, BookingDate
           FROM vw_ticket_details WHERE CustomerID=%s
           ORDER BY ShowDate DESC, StartTime DESC""",
        (customer_id,),
    )

