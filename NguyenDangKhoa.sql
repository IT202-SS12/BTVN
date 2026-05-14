
-- Xóa database cũ nếu có
DROP DATABASE IF EXISTS SocialNetwork;

-- Tạo database mới
CREATE DATABASE SocialNetwork;
USE SocialNetwork;

-- USERS
CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- POSTS
CREATE TABLE posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NOT NULL,

    content TEXT NOT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    -- Soft Delete
    is_deleted BOOLEAN DEFAULT FALSE,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);

-- LIKES
CREATE TABLE likes (
    like_id INT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NOT NULL,
    post_id INT NOT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE,

    FOREIGN KEY (post_id)
        REFERENCES posts(post_id)
        ON DELETE CASCADE
);

-- COMMENTS
CREATE TABLE comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NOT NULL,
    post_id INT NOT NULL,

    comment_text TEXT NOT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE,

    FOREIGN KEY (post_id)
        REFERENCES posts(post_id)
        ON DELETE CASCADE
);

-- FRIENDS
CREATE TABLE friends (
    friend_id INT AUTO_INCREMENT PRIMARY KEY,

    user_id INT NOT NULL,
    friend_user_id INT NOT NULL,

    status ENUM('pending', 'accepted', 'blocked')
    DEFAULT 'pending',

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE,

    FOREIGN KEY (friend_user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);


CREATE INDEX idx_posts_created_at
ON posts(created_at);


-- USERS
INSERT INTO users(username, password, email)
VALUES
('alice', '123456', 'alice@gmail.com'),
('bob', '123456', 'bob@gmail.com'),
('charlie', '123456', 'charlie@gmail.com');

-- POSTS
INSERT INTO posts(user_id, content)
VALUES
(1, 'Xin chào mọi người'),
(2, 'Hôm nay trời đẹp'),
(3, 'Đang học MySQL');

-- LIKES
INSERT INTO likes(user_id, post_id)
VALUES
(1, 2),
(2, 1),
(3, 1);

-- COMMENTS
INSERT INTO comments(user_id, post_id, comment_text)
VALUES
(2, 1, 'Bài viết hay'),
(3, 1, 'Chào bạn'),
(1, 3, 'Cố gắng học tốt nhé');

-- FRIENDS
INSERT INTO friends(user_id, friend_user_id, status)
VALUES
(1, 2, 'accepted'),
(1, 3, 'accepted'),
(2, 3, 'pending');


-- VIEW 1: USER INFO
CREATE VIEW view_user_info AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

-- VIEW 2: POST STATISTICS
CREATE VIEW view_post_statistics AS
SELECT
    p.post_id,
    u.username,
    p.content,

    COUNT(DISTINCT l.like_id) AS total_likes,

    COUNT(DISTINCT c.comment_id) AS total_comments,

    p.created_at

FROM posts p

JOIN users u
ON p.user_id = u.user_id

LEFT JOIN likes l
ON p.post_id = l.post_id

LEFT JOIN comments c
ON p.post_id = c.post_id

WHERE p.is_deleted = FALSE

GROUP BY
    p.post_id,
    u.username,
    p.content,
    p.created_at;


DELIMITER //

-- PROCEDURE 1: ADD USER
CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    DECLARE email_count INT;

    SELECT COUNT(*)
    INTO email_count
    FROM users
    WHERE email = p_email;

    IF email_count > 0 THEN

        SELECT 'Email đã được sử dụng' AS message;

    ELSE

        INSERT INTO users(username, password, email)
        VALUES(p_username, p_password, p_email);

        SELECT 'Đăng ký thành công' AS message;

    END IF;

END //

-- PROCEDURE 2: CREATE POST
CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN

    INSERT INTO posts(user_id, content)
    VALUES(p_user_id, p_content);

    SET p_new_post_id = LAST_INSERT_ID();

END //

-- PROCEDURE 3: GET FRIENDS
CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN

    SELECT
        u.user_id,
        u.username,
        u.email

    FROM friends f

    JOIN users u
    ON f.friend_user_id = u.user_id

    WHERE f.user_id = p_user_id
    AND f.status = 'accepted'

    LIMIT p_limit
    OFFSET p_offset;

END //

DELIMITER ;


-- TEST VIEW USER INFO
SELECT * FROM view_user_info;

-- TEST VIEW POST STATISTICS
SELECT * FROM view_post_statistics;

-- TEST PROCEDURE ADD USER
CALL sp_add_user(
    'david',
    '123456',
    'david@gmail.com'
);

-- TEST EMAIL DUPLICATE
CALL sp_add_user(
    'alice2',
    '123456',
    'alice@gmail.com'
);

-- TEST CREATE POST
SET @new_post_id = 0;

CALL sp_create_post(
    1,
    'Bài viết mới từ Alice',
    @new_post_id
);

SELECT @new_post_id AS new_post_id;

-- TEST GET FRIENDS
CALL sp_get_friends(1, 10, 0);


-- Xóa mềm bài viết
UPDATE posts
SET is_deleted = TRUE
WHERE post_id = 1;

-- Kiểm tra thống kê
SELECT * FROM view_post_statistics;