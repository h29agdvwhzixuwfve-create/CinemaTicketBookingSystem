USE cinema_ticket_booking;

INSERT IGNORE INTO Movies (Title, Genre, Duration, Rating) VALUES
('The Last Horizon', 'Sci-Fi', 128, 'PG-13'),
('Nile Nights', 'Drama', 112, 'PG'),
('Laughing in Zamalek', 'Comedy', 98, 'PG-13'),
('The Red Corridor', 'Thriller', 105, 'R');

INSERT IGNORE INTO Customers (Name, Phone) VALUES
('Mariam Hassan', '01000000001'),
('Omar Adel', '01000000002'),
('Salma Nabil', '01000000003');

INSERT INTO Showtimes (ShowDate, StartTime, HallNumber, TicketPrice, MovieID)
SELECT DATE_ADD(CURDATE(), INTERVAL 1 DAY), '18:00:00', 1, 180.00, MovieID FROM Movies
WHERE Title='The Last Horizon' AND NOT EXISTS (
  SELECT 1 FROM Showtimes WHERE ShowDate=DATE_ADD(CURDATE(), INTERVAL 1 DAY)
    AND StartTime='18:00:00' AND HallNumber=1
);
INSERT INTO Showtimes (ShowDate, StartTime, HallNumber, TicketPrice, MovieID)
SELECT DATE_ADD(CURDATE(), INTERVAL 1 DAY), '20:15:00', 1, 160.00, MovieID FROM Movies
WHERE Title='Nile Nights' AND NOT EXISTS (
  SELECT 1 FROM Showtimes WHERE ShowDate=DATE_ADD(CURDATE(), INTERVAL 1 DAY)
    AND StartTime='20:15:00' AND HallNumber=1
);
INSERT INTO Showtimes (ShowDate, StartTime, HallNumber, TicketPrice, MovieID)
SELECT DATE_ADD(CURDATE(), INTERVAL 2 DAY), '19:00:00', 2, 140.00, MovieID FROM Movies
WHERE Title='Laughing in Zamalek' AND NOT EXISTS (
  SELECT 1 FROM Showtimes WHERE ShowDate=DATE_ADD(CURDATE(), INTERVAL 2 DAY)
    AND StartTime='19:00:00' AND HallNumber=2
);

INSERT IGNORE INTO Tickets (CustomerID, ShowtimeID, SeatNumber)
SELECT c.CustomerID, s.ShowtimeID, 'A01' FROM Customers c JOIN Showtimes s
WHERE c.Phone='01000000001' AND s.HallNumber=1 AND s.ShowDate=DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND s.StartTime='18:00:00';
INSERT IGNORE INTO Tickets (CustomerID, ShowtimeID, SeatNumber)
SELECT c.CustomerID, s.ShowtimeID, 'B04' FROM Customers c JOIN Showtimes s
WHERE c.Phone='01000000002' AND s.HallNumber=1 AND s.ShowDate=DATE_ADD(CURDATE(), INTERVAL 1 DAY) AND s.StartTime='18:00:00';

