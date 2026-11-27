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

