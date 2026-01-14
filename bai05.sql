USE social_network;

DROP TRIGGER IF EXISTS before_insert_user_validate;
DROP PROCEDURE IF EXISTS add_user;

DELIMITER $$

CREATE TRIGGER before_insert_user_validate
BEFORE INSERT ON users
FOR EACH ROW
BEGIN
    -- Kiểm tra email có @ và .
    IF NEW.email NOT LIKE '%@%.%' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email không hợp lệ';
    END IF;

    -- Kiểm tra username chỉ gồm chữ, số, _
    IF NEW.username NOT REGEXP '^[A-Za-z0-9_]+$' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Username chứa ký tự không hợp lệ';
    END IF;
END$$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE add_user(
    IN p_username VARCHAR(50),
    IN p_email VARCHAR(100),
    IN p_created_at DATE
)
BEGIN
    INSERT INTO users (username, email, created_at)
    VALUES (p_username, p_email, p_created_at);
END$$

DELIMITER ;

CALL add_user('valid_user', 'valid_user@example.com', '2025-01-15');

CALL add_user('invalidemail', 'invalidemail', '2025-01-16');

CALL add_user('user@123', 'user123@example.com', '2025-01-17');

SELECT * FROM users;
