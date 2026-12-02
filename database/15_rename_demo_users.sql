-- 已有库原地升级：改演示账号的登录名和昵称，关联数据通过用户 ID 保留。
-- 通过固定种子事件或演示密码哈希识别旧种子账号。
-- 如果目标用户名已被占用，唯一键会使整条更新失败。
USE short_video;

UPDATE users u
JOIN (
    SELECT 'alice' AS old_username, 'Tom' AS new_username
    UNION ALL
    SELECT 'bob', 'Jerry'
) names ON u.username = names.old_username
LEFT JOIN follow_events seed ON seed.request_id = 'seed-follow-1'
SET u.username = names.new_username,
    u.nickname = names.new_username
WHERE u.role = 'USER'
  AND (
      (u.username = 'alice' AND u.id = seed.followed_id)
      OR (u.username = 'bob' AND u.id = seed.follower_id)
      OR BINARY u.password_hash = '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi'
  );
