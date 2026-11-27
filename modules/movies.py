"""Movie management queries."""
from config.db import execute, fetch_all


def list_movies(search: str = "") -> list[dict]:
    pattern = f"%{search.strip()}%"
    return fetch_all(
        """SELECT MovieID, Title, Genre, Duration, Rating, ShowtimeCount, TicketsSold
           FROM vw_movie_catalog
           WHERE Title LIKE %s OR Genre LIKE %s
           ORDER BY Title""",
        (pattern, pattern),
    )


def add_movie(title: str, genre: str, duration: int, rating: str) -> int:
    return execute(
        "INSERT INTO Movies (Title, Genre, Duration, Rating) VALUES (%s, %s, %s, %s)",
        (title.strip(), genre.strip(), duration, rating.strip()),
    )


def update_movie(movie_id: int, title: str, genre: str, duration: int, rating: str) -> None:
    execute(
        "UPDATE Movies SET Title=%s, Genre=%s, Duration=%s, Rating=%s WHERE MovieID=%s",
        (title.strip(), genre.strip(), duration, rating.strip(), movie_id),
    )


def delete_movie(movie_id: int) -> None:
    execute("DELETE FROM Movies WHERE MovieID=%s", (movie_id,))


def movie_options() -> list[dict]:
    return fetch_all("SELECT MovieID, Title, Duration FROM Movies ORDER BY Title")

