USE social_network;

-- 1. XÓA VÀ TẠO BẢNG FRIENDSHIPS
DROP TABLE IF EXISTS friendships;
CREATE TABLE friendships (
    follower_id INT,
    followee_id INT,
    status ENUM('pending', 'accepted') DEFAULT 'accepted',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (follower_id, followee_id),
    FOREIGN KEY (follower_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (followee_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- 2. HỆ THỐNG TRIGGER TỰ ĐỘNG CẬP NHẬT FOLLOWER_COUNT
DELIMITER //

CREATE TRIGGER after_insert_friendship
AFTER INSERT ON friendships
FOR EACH ROW
BEGIN
    IF NEW.status = 'accepted' THEN
        UPDATE users SET follower_count = follower_count + 1 WHERE user_id = NEW.followee_id;
    END IF;
END; //

CREATE TRIGGER after_delete_friendship
AFTER DELETE ON friendships
FOR EACH ROW
BEGIN
    IF OLD.status = 'accepted' THEN
        UPDATE users SET follower_count = follower_count - 1 WHERE user_id = OLD.followee_id;
    END IF;
END; //

CREATE TRIGGER after_update_friendship
AFTER UPDATE ON friendships
FOR EACH ROW
BEGIN
    -- Trường hợp chuyển từ pending sang accepted
    IF OLD.status = 'pending' AND NEW.status = 'accepted' THEN
        UPDATE users SET follower_count = follower_count + 1 WHERE user_id = NEW.followee_id;
    -- Trường hợp chuyển từ accepted sang pending
    ELSEIF OLD.status = 'accepted' AND NEW.status = 'pending' THEN
        UPDATE users SET follower_count = follower_count - 1 WHERE user_id = NEW.followee_id;
    END IF;
END; //

-- 3. PROCEDURE XỬ LÝ FOLLOW/UNFOLLOW PHỨC HỢP
CREATE PROCEDURE follow_user(
    IN p_follower_id INT, 
    IN p_followee_id INT, 
    IN p_status ENUM('pending', 'accepted')
)
BEGIN
    IF p_follower_id = p_followee_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Cannot follow yourself';
    END IF;

    INSERT INTO friendships (follower_id, followee_id, status)
    VALUES (p_follower_id, p_followee_id, p_status)
    ON DUPLICATE KEY UPDATE status = p_status;
END; //

DELIMITER ;

-- 4. VIEW HIỂN THỊ PROFILE CHI TIẾT
CREATE OR REPLACE VIEW user_profile AS
SELECT 
    u.user_id,
    u.username,
    u.follower_count,
    (SELECT COUNT(*) FROM posts WHERE user_id = u.user_id) AS post_count,
    (SELECT IFNULL(SUM(like_count), 0) FROM posts WHERE user_id = u.user_id) AS total_likes_received,
    (SELECT GROUP_CONCAT(content ORDER BY created_at DESC SEPARATOR ' | ') 
     FROM (SELECT user_id, content, created_at FROM posts ORDER BY created_at DESC LIMIT 3) AS recent 
     WHERE recent.user_id = u.user_id) AS recent_posts
FROM users u;

-- 5. TEST KỊCH BẢN
CALL follow_user(2, 1, 'accepted'); -- User 2 follow User 1
SELECT * FROM user_profile WHERE user_id = 1;

DELETE FROM friendships WHERE follower_id = 2 AND followee_id = 1; -- Unfollow
SELECT user_id, username, follower_count FROM users WHERE user_id = 1;