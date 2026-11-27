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

