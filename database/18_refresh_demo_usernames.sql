-- 原地更新初始演示账号的登录名与昵称，保留 ID、密码与关联记录。
-- 旧版 alice、bob 需先执行 15_rename_demo_users.sql。
SET NAMES utf8mb4;
USE short_video;

UPDATE users u
JOIN (
    SELECT 'admin' AS old_username, '图哔哩值班员' AS new_username, 'ADMIN' AS role
    UNION ALL SELECT '光流值班员', '图哔哩值班员', 'ADMIN'
    UNION ALL SELECT 'Tom', '今天也在拍', 'USER'
    UNION ALL SELECT 'Jerry', '像素罐头', 'USER'
    UNION ALL SELECT 'preview_lin', '林岚', 'USER'
    UNION ALL SELECT 'preview_song', '晚风散步', 'USER'
    UNION ALL SELECT 'preview_su', '好奇补给站', 'USER'
    UNION ALL SELECT 'preview_gu', '顾舟', 'USER'
) names ON u.username = names.old_username AND u.role = names.role
LEFT JOIN follow_events seed ON seed.request_id = 'seed-follow-1'
SET u.username = names.new_username,
    u.nickname = names.new_username
WHERE u.role = 'ADMIN'
   OR (names.old_username = 'Tom' AND u.id = seed.followed_id)
   OR (names.old_username = 'Jerry' AND u.id = seed.follower_id)
   OR BINARY u.password_hash = '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi';
