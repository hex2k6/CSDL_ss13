USE social_network;

DROP TABLE IF EXISTS likes;

CREATE TABLE likes (
    like_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    liked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

DELIMITER //

CREATE TRIGGER before_insert_like
BEFORE INSERT ON likes
FOR EACH ROW
BEGIN
    DECLARE post_owner INT;
    SELECT user_id INTO post_owner FROM posts WHERE post_id = NEW.post_id;
    IF NEW.user_id = post_owner THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Cannot like your own post';
    END IF;
END; //

CREATE TRIGGER after_insert_like
AFTER INSERT ON likes
FOR EACH ROW
BEGIN
    UPDATE posts SET like_count = like_count + 1 WHERE post_id = NEW.post_id;
    UPDATE user_statistics SET total_likes_given = total_likes_given + 1 WHERE user_id = NEW.user_id;
END; //

CREATE TRIGGER after_delete_like
AFTER DELETE ON likes
FOR EACH ROW
BEGIN
    UPDATE posts SET like_count = like_count - 1 WHERE post_id = OLD.post_id;
    UPDATE user_statistics SET total_likes_given = total_likes_given - 1 WHERE user_id = OLD.user_id;
END; //

CREATE TRIGGER after_update_like
AFTER UPDATE ON likes
FOR EACH ROW
BEGIN
    IF OLD.post_id <> NEW.post_id THEN
        UPDATE posts SET like_count = like_count - 1 WHERE post_id = OLD.post_id;
        UPDATE posts SET like_count = like_count + 1 WHERE post_id = NEW.post_id;
    END IF;
END; //

DELIMITER ;

INSERT INTO likes (user_id, post_id) VALUES (2, 1);
UPDATE likes SET post_id = 2 WHERE user_id = 2 AND post_id = 1;
DELETE FROM likes WHERE user_id = 2 AND post_id = 2;

SELECT * FROM posts;
SELECT * FROM user_statistics;