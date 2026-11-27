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

