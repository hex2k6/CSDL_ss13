USE social_network;

-- ==============================
-- TABLE: post_history
-- ==============================
DROP TABLE IF EXISTS post_history;

CREATE TABLE post_history (
    history_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    old_content TEXT,
    new_content TEXT,
    changed_at DATETIME,
    changed_by_user_id INT,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

-- ==============================
-- DROP OLD TRIGGERS
-- ==============================
DROP TRIGGER IF EXISTS before_insert_like;
DROP TRIGGER IF EXISTS after_insert_like;
DROP TRIGGER IF EXISTS after_delete_like;
DROP TRIGGER IF EXISTS after_update_like;
DROP TRIGGER IF EXISTS before_update_post_content;

-- ==============================
-- TRIGGER: BEFORE INSERT LIKE
-- Không cho like bài của chính mình
-- ==============================
DELIMITER $$

CREATE TRIGGER before_insert_like
BEFORE INSERT ON likes
FOR EACH ROW
BEGIN
    DECLARE post_owner INT;

    SELECT user_id INTO post_owner
    FROM posts
    WHERE post_id = NEW.post_id;

    IF NEW.user_id = post_owner THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'User không được like bài viết của chính mình';
    END IF;
END$$

DELIMITER ;

-- ==============================
-- TRIGGER: AFTER INSERT LIKE
-- ==============================
DELIMITER $$

CREATE TRIGGER after_insert_like
AFTER INSERT ON likes
FOR EACH ROW
BEGIN
    UPDATE posts
    SET like_count = like_count + 1
    WHERE post_id = NEW.post_id;
END$$

DELIMITER ;

-- ==============================
-- TRIGGER: AFTER DELETE LIKE
-- ==============================
DELIMITER $$

CREATE TRIGGER after_delete_like
AFTER DELETE ON likes
FOR EACH ROW
BEGIN
    UPDATE posts
    SET like_count = like_count - 1
    WHERE post_id = OLD.post_id;
END$$

DELIMITER ;

-- ==============================
-- TRIGGER: AFTER UPDATE LIKE
-- ==============================
DELIMITER $$

CREATE TRIGGER after_update_like
AFTER UPDATE ON likes
FOR EACH ROW
BEGIN
    IF OLD.post_id <> NEW.post_id THEN
        UPDATE posts
        SET like_count = like_count - 1
        WHERE post_id = OLD.post_id;

        UPDATE posts
        SET like_count = like_count + 1
        WHERE post_id = NEW.post_id;
    END IF;
END$$

DELIMITER ;

-- ==============================
-- TRIGGER: BEFORE UPDATE POST
-- Lưu lịch sử chỉnh sửa content
-- ==============================
DELIMITER $$

CREATE TRIGGER before_update_post_content
BEFORE UPDATE ON posts
FOR EACH ROW
BEGIN
    IF OLD.content <> NEW.content THEN
        INSERT INTO post_history (
            post_id,
            old_content,
            new_content,
            changed_at,
            changed_by_user_id
        )
        VALUES (
            OLD.post_id,
            OLD.content,
            NEW.content,
            NOW(),
            OLD.user_id
        );
    END IF;
END$$

DELIMITER ;

-- ==============================
-- VIEW: user_statistics
-- ==============================
DROP VIEW IF EXISTS user_statistics;

CREATE VIEW user_statistics AS
SELECT 
    u.user_id,
    u.username,
    COUNT(DISTINCT p.post_id) AS post_count,
    IFNULL(SUM(p.like_count), 0) AS total_likes
FROM users u
LEFT JOIN posts p ON u.user_id = p.user_id
GROUP BY u.user_id, u.username;
