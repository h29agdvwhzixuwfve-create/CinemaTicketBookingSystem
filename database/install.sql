-- CinemaTicketBookingSystem Workbench installer
-- Run this complete file in MySQL Workbench.

-- ===== schema.sql =====
CREATE DATABASE IF NOT EXISTS cinema_ticket_booking
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE cinema_ticket_booking;

CREATE TABLE IF NOT EXISTS Movies (
    MovieID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    Title VARCHAR(200) NOT NULL,
    Genre VARCHAR(80) NOT NULL,
    Duration SMALLINT UNSIGNED NOT NULL,
    Rating VARCHAR(10) NOT NULL,
    CONSTRAINT chk_movies_duration CHECK (Duration BETWEEN 1 AND 600),
    CONSTRAINT chk_movies_title_nonempty CHECK (CHAR_LENGTH(TRIM(Title)) > 0),
    CONSTRAINT uq_movies_title UNIQUE (Title)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Showtimes (
    ShowtimeID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ShowDate DATE NOT NULL,
    StartTime TIME NOT NULL,
    HallNumber SMALLINT UNSIGNED NOT NULL,
    TicketPrice DECIMAL(10,2) NOT NULL,
    MovieID INT UNSIGNED NOT NULL,
    CONSTRAINT fk_showtimes_movie FOREIGN KEY (MovieID) REFERENCES Movies(MovieID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_showtimes_hall CHECK (HallNumber > 0),
    CONSTRAINT chk_showtimes_price CHECK (TicketPrice > 0),
    INDEX ix_showtimes_schedule (ShowDate, HallNumber, StartTime),
    INDEX ix_showtimes_movie (MovieID)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Customers (
    CustomerID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(160) NOT NULL,
    Phone VARCHAR(40) NOT NULL,
    CONSTRAINT chk_customers_name_nonempty CHECK (CHAR_LENGTH(TRIM(Name)) > 0),
    CONSTRAINT uq_customers_phone UNIQUE (Phone),
    INDEX ix_customers_name (Name)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Tickets (
    TicketID BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    CustomerID INT UNSIGNED NOT NULL,
    ShowtimeID INT UNSIGNED NOT NULL,
    SeatNumber VARCHAR(12) NOT NULL,
    BookingDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tickets_customer FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_tickets_showtime FOREIGN KEY (ShowtimeID) REFERENCES Showtimes(ShowtimeID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_tickets_seat_nonempty CHECK (CHAR_LENGTH(TRIM(SeatNumber)) > 0),
    CONSTRAINT uq_tickets_showtime_seat UNIQUE (ShowtimeID, SeatNumber),
    INDEX ix_tickets_customer (CustomerID),
    INDEX ix_tickets_showtime (ShowtimeID)
) ENGINE=InnoDB;

-- ===== constraints.sql =====
USE cinema_ticket_booking;

-- All primary keys, foreign keys, UNIQUE constraints, CHECK constraints, and
-- supporting indexes are declared in schema.sql so installation is idempotent.
-- This file is kept as a separately documented constraints phase.

-- ===== triggers.sql =====
USE cinema_ticket_booking;
DELIMITER $$

DROP TRIGGER IF EXISTS trg_showtimes_before_insert$$
CREATE TRIGGER trg_showtimes_before_insert
BEFORE INSERT ON Showtimes
FOR EACH ROW
BEGIN
    DECLARE v_duration SMALLINT;
    SELECT Duration INTO v_duration FROM Movies WHERE MovieID = NEW.MovieID;
    IF v_duration IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The selected movie does not exist.';
    END IF;
    IF EXISTS (
        SELECT 1
        FROM Showtimes s JOIN Movies m ON m.MovieID = s.MovieID
        WHERE s.ShowDate = NEW.ShowDate
          AND s.HallNumber = NEW.HallNumber
          AND TIMESTAMP(NEW.ShowDate, NEW.StartTime) < TIMESTAMPADD(MINUTE, m.Duration, TIMESTAMP(s.ShowDate, s.StartTime))
          AND TIMESTAMPADD(MINUTE, v_duration, TIMESTAMP(NEW.ShowDate, NEW.StartTime)) > TIMESTAMP(s.ShowDate, s.StartTime)
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Showtime overlaps another show in this hall.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_showtimes_before_update$$
CREATE TRIGGER trg_showtimes_before_update
BEFORE UPDATE ON Showtimes
FOR EACH ROW
BEGIN
    DECLARE v_duration SMALLINT;
    SELECT Duration INTO v_duration FROM Movies WHERE MovieID = NEW.MovieID;
    IF EXISTS (
        SELECT 1
        FROM Showtimes s JOIN Movies m ON m.MovieID = s.MovieID
        WHERE s.ShowtimeID <> NEW.ShowtimeID
          AND s.ShowDate = NEW.ShowDate
          AND s.HallNumber = NEW.HallNumber
          AND TIMESTAMP(NEW.ShowDate, NEW.StartTime) < TIMESTAMPADD(MINUTE, m.Duration, TIMESTAMP(s.ShowDate, s.StartTime))
          AND TIMESTAMPADD(MINUTE, v_duration, TIMESTAMP(NEW.ShowDate, NEW.StartTime)) > TIMESTAMP(s.ShowDate, s.StartTime)
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Showtime overlaps another show in this hall.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_movies_before_update$$
CREATE TRIGGER trg_movies_before_update
BEFORE UPDATE ON Movies
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1
        FROM Showtimes a
        JOIN Showtimes b ON b.ShowtimeID > a.ShowtimeID
          AND b.ShowDate = a.ShowDate AND b.HallNumber = a.HallNumber
        JOIN Movies ma ON ma.MovieID = a.MovieID
        JOIN Movies mb ON mb.MovieID = b.MovieID
        WHERE (a.MovieID = NEW.MovieID OR b.MovieID = NEW.MovieID)
          AND TIMESTAMP(a.ShowDate, a.StartTime) < TIMESTAMPADD(MINUTE, CASE WHEN a.MovieID = NEW.MovieID THEN NEW.Duration ELSE ma.Duration END, TIMESTAMP(a.ShowDate, a.StartTime))
          AND TIMESTAMP(b.ShowDate, b.StartTime) < TIMESTAMPADD(MINUTE, CASE WHEN b.MovieID = NEW.MovieID THEN NEW.Duration ELSE mb.Duration END, TIMESTAMP(b.ShowDate, b.StartTime))
          AND TIMESTAMP(a.ShowDate, a.StartTime) < TIMESTAMPADD(MINUTE, CASE WHEN b.MovieID = NEW.MovieID THEN NEW.Duration ELSE mb.Duration END, TIMESTAMP(b.ShowDate, b.StartTime))
          AND TIMESTAMP(b.ShowDate, b.StartTime) < TIMESTAMPADD(MINUTE, CASE WHEN a.MovieID = NEW.MovieID THEN NEW.Duration ELSE ma.Duration END, TIMESTAMP(a.ShowDate, a.StartTime))
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This duration update would create overlapping showtimes.';
    END IF;
END$$
DELIMITER ;

-- ===== procedures.sql =====
USE cinema_ticket_booking;
DELIMITER $$

DROP PROCEDURE IF EXISTS sp_create_showtime$$
CREATE PROCEDURE sp_create_showtime(
    IN p_show_date DATE, IN p_start_time TIME, IN p_hall_number SMALLINT,
    IN p_ticket_price DECIMAL(10,2), IN p_movie_id INT UNSIGNED
)
BEGIN
    DECLARE v_lock_name VARCHAR(128);
    DECLARE v_lock_ok INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        IF v_lock_ok = 1 THEN SELECT RELEASE_LOCK(v_lock_name); END IF;
        RESIGNAL;
    END;
    SET v_lock_name = CONCAT('cinema-hall-', p_hall_number, '-', DATE_FORMAT(p_show_date, '%Y%m%d'));
    SELECT GET_LOCK(v_lock_name, 10) INTO v_lock_ok;
    IF v_lock_ok <> 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Could not lock this hall schedule. Try again.'; END IF;
    START TRANSACTION;
    SELECT MovieID FROM Movies WHERE MovieID = p_movie_id FOR SHARE;
    INSERT INTO Showtimes (ShowDate, StartTime, HallNumber, TicketPrice, MovieID)
    VALUES (p_show_date, p_start_time, p_hall_number, p_ticket_price, p_movie_id);
    COMMIT;
    SELECT RELEASE_LOCK(v_lock_name);
END$$

DROP PROCEDURE IF EXISTS sp_update_showtime$$
CREATE PROCEDURE sp_update_showtime(
    IN p_showtime_id INT UNSIGNED, IN p_show_date DATE, IN p_start_time TIME,
    IN p_hall_number SMALLINT, IN p_ticket_price DECIMAL(10,2), IN p_movie_id INT UNSIGNED
)
BEGIN
    DECLARE v_lock_name VARCHAR(128);
    DECLARE v_lock_ok INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        IF v_lock_ok = 1 THEN SELECT RELEASE_LOCK(v_lock_name); END IF;
        RESIGNAL;
    END;
    SET v_lock_name = CONCAT('cinema-hall-', p_hall_number, '-', DATE_FORMAT(p_show_date, '%Y%m%d'));
    SELECT GET_LOCK(v_lock_name, 10) INTO v_lock_ok;
    IF v_lock_ok <> 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Could not lock this hall schedule. Try again.'; END IF;
    START TRANSACTION;
    SELECT MovieID FROM Movies WHERE MovieID = p_movie_id FOR SHARE;
    UPDATE Showtimes SET ShowDate=p_show_date, StartTime=p_start_time,
      HallNumber=p_hall_number, TicketPrice=p_ticket_price, MovieID=p_movie_id
      WHERE ShowtimeID=p_showtime_id;
    COMMIT;
    SELECT RELEASE_LOCK(v_lock_name);
END$$

DROP PROCEDURE IF EXISTS sp_book_ticket$$
CREATE PROCEDURE sp_book_ticket(
    IN p_customer_id INT UNSIGNED, IN p_showtime_id INT UNSIGNED, IN p_seat_number VARCHAR(12)
)
BEGIN
    DECLARE v_showtime_id INT UNSIGNED;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    SELECT ShowtimeID INTO v_showtime_id FROM Showtimes WHERE ShowtimeID=p_showtime_id FOR UPDATE;
    IF v_showtime_id IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The selected showtime does not exist.'; END IF;
    INSERT INTO Tickets (CustomerID, ShowtimeID, SeatNumber)
    VALUES (p_customer_id, p_showtime_id, UPPER(TRIM(p_seat_number)));
    COMMIT;
END$$
DELIMITER ;

-- ===== views.sql =====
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

-- ===== sample_data.sql =====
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

