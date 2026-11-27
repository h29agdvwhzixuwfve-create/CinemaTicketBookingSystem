USE cinema_ticket_booking;

CREATE OR REPLACE VIEW vw_showtime_schedule AS
SELECT s.ShowtimeID, s.MovieID, m.Title, s.ShowDate, s.StartTime,
       ADDTIME(s.StartTime, SEC_TO_TIME(m.Duration * 60)) AS EndTime,
       s.HallNumber, s.TicketPrice, COUNT(t.TicketID) AS TicketsSold
FROM Showtimes s JOIN Movies m ON m.MovieID=s.MovieID
LEFT JOIN Tickets t ON t.ShowtimeID=s.ShowtimeID
GROUP BY s.ShowtimeID, s.MovieID, m.Title, s.ShowDate, s.StartTime, m.Duration,
         s.HallNumber, s.TicketPrice;

CREATE OR REPLACE VIEW vw_ticket_details AS
SELECT t.TicketID, t.CustomerID, c.Name AS CustomerName, c.Phone,
       t.ShowtimeID, s.MovieID, m.Title, s.ShowDate, s.StartTime,
       ADDTIME(s.StartTime, SEC_TO_TIME(m.Duration * 60)) AS EndTime,
       s.HallNumber, s.TicketPrice, t.SeatNumber, t.BookingDate
FROM Tickets t JOIN Customers c ON c.CustomerID=t.CustomerID
JOIN Showtimes s ON s.ShowtimeID=t.ShowtimeID JOIN Movies m ON m.MovieID=s.MovieID;

CREATE OR REPLACE VIEW vw_movie_catalog AS
SELECT m.MovieID, m.Title, m.Genre, m.Duration, m.Rating,
       COUNT(DISTINCT s.ShowtimeID) AS ShowtimeCount,
       COUNT(t.TicketID) AS TicketsSold
FROM Movies m LEFT JOIN Showtimes s ON s.MovieID=m.MovieID
LEFT JOIN Tickets t ON t.ShowtimeID=s.ShowtimeID
GROUP BY m.MovieID, m.Title, m.Genre, m.Duration, m.Rating;

CREATE OR REPLACE VIEW vw_customer_summary AS
SELECT c.CustomerID, c.Name, c.Phone, COUNT(t.TicketID) AS TicketsBooked
FROM Customers c LEFT JOIN Tickets t ON t.CustomerID=c.CustomerID
GROUP BY c.CustomerID, c.Name, c.Phone;

CREATE OR REPLACE VIEW vw_ticket_sales_by_movie AS
SELECT m.MovieID, m.Title, COUNT(t.TicketID) AS TicketsSold
FROM Movies m LEFT JOIN Showtimes s ON s.MovieID=m.MovieID
LEFT JOIN Tickets t ON t.ShowtimeID=s.ShowtimeID
GROUP BY m.MovieID, m.Title;

CREATE OR REPLACE VIEW vw_revenue_by_movie AS
SELECT m.MovieID, m.Title, COUNT(t.TicketID) AS TicketsSold,
       COALESCE(SUM(CASE WHEN t.TicketID IS NOT NULL THEN s.TicketPrice ELSE 0 END), 0) AS Revenue
FROM Movies m LEFT JOIN Showtimes s ON s.MovieID=m.MovieID
LEFT JOIN Tickets t ON t.ShowtimeID=s.ShowtimeID
GROUP BY m.MovieID, m.Title;

CREATE OR REPLACE VIEW vw_dashboard_metrics AS
SELECT
  (SELECT COUNT(*) FROM Movies) AS TotalMovies,
  (SELECT COUNT(*) FROM Customers) AS TotalCustomers,
  (SELECT COUNT(*) FROM Tickets) AS TotalTicketsSold,
  (SELECT COUNT(*) FROM Showtimes WHERE ShowDate >= CURDATE()) AS UpcomingShowtimes,
  (SELECT COALESCE(SUM(s.TicketPrice), 0) FROM Tickets t JOIN Showtimes s ON s.ShowtimeID=t.ShowtimeID) AS TotalRevenue;

