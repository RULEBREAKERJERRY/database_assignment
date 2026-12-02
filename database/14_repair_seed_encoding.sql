-- 仅修复早期 Docker 初始化时以 latin1 会话读取的 04_seed.sql 演示数据。
-- 用种子原文重建错误字节并精确匹配，保留作品编号、互动记录及用户自行修改的内容。
SET NAMES utf8mb4;
USE short_video;

CREATE TEMPORARY TABLE seed_text (
    field_name VARCHAR(32) NOT NULL,
    original VARCHAR(255) NOT NULL,
    corrupt VARBINARY(1020),
    PRIMARY KEY (field_name, original)
) CHARACTER SET utf8mb4;

INSERT INTO seed_text(field_name, original) VALUES
('category', '生活'), ('category', '美食'), ('category', '旅行'), ('category', '知识'),
('category', '科技'), ('category', '音乐'), ('category', '运动'), ('category', '其他'),
('nickname', '平台管理员'),
('bio', '课程设计管理员账号'), ('bio', '喜欢旅行和摄影'), ('bio', '科技区创作者'),
('title', '三秒渐变演示视频'), ('title', '已删除作品样例'),
('description', '用于课程设计功能验收的本地示例视频'), ('description', '用于验证逻辑删除后历史仍保留'),
('comment', '示例评论：视频播放正常。'), ('comment', '示例评论：这条记录已逻辑删除。');

UPDATE seed_text
SET corrupt = CAST(CONVERT(CONVERT(CAST(original AS BINARY) USING latin1) USING utf8mb4) AS BINARY);

CREATE TEMPORARY TABLE seed_category_aliases (
    old_id BIGINT UNSIGNED PRIMARY KEY,
    new_id BIGINT UNSIGNED NOT NULL
) ENGINE=InnoDB;

START TRANSACTION;

-- 如果旧库后来又导入过正常种子，先将作品关联到正确的同名分类。
INSERT INTO seed_category_aliases(old_id, new_id)
SELECT broken.id, canonical.id
FROM video_categories broken
JOIN seed_text t ON t.field_name = 'category' AND CAST(broken.name AS BINARY) = t.corrupt
JOIN video_categories canonical ON canonical.name = t.original AND canonical.id <> broken.id;

UPDATE videos v
JOIN seed_category_aliases a ON v.category_id = a.old_id
SET v.category_id = a.new_id, v.updated_at = v.updated_at;

DELETE c FROM video_categories c
JOIN seed_category_aliases a ON c.id = a.old_id;

UPDATE video_categories c
JOIN seed_text t ON t.field_name = 'category' AND CAST(c.name AS BINARY) = t.corrupt
SET c.name = t.original;

UPDATE users u
JOIN seed_text t ON t.field_name = 'nickname' AND CAST(u.nickname AS BINARY) = t.corrupt
SET u.nickname = t.original, u.updated_at = u.updated_at
WHERE u.username = 'admin';

UPDATE users u
JOIN seed_text t ON t.field_name = 'bio' AND CAST(u.bio AS BINARY) = t.corrupt
SET u.bio = t.original, u.updated_at = u.updated_at
WHERE u.username IN ('admin', 'alice', 'bob', 'Tom', 'Jerry');

UPDATE videos v
JOIN users u ON v.author_id = u.id AND u.username IN ('alice', 'Tom')
JOIN seed_text t ON t.field_name = 'title' AND CAST(v.title AS BINARY) = t.corrupt
SET v.title = t.original, v.updated_at = v.updated_at
WHERE v.file_path = '/media/videos/sample-demo.mp4';

UPDATE videos v
JOIN users u ON v.author_id = u.id AND u.username IN ('alice', 'Tom')
JOIN seed_text t ON t.field_name = 'description' AND CAST(v.description AS BINARY) = t.corrupt
SET v.description = t.original, v.updated_at = v.updated_at
WHERE v.file_path = '/media/videos/sample-demo.mp4';

UPDATE comments c
JOIN users commenter ON c.user_id = commenter.id AND commenter.username IN ('bob', 'Jerry')
JOIN videos v ON c.video_id = v.id AND v.file_path = '/media/videos/sample-demo.mp4'
JOIN users author ON v.author_id = author.id AND author.username IN ('alice', 'Tom')
JOIN seed_text t ON t.field_name = 'comment' AND CAST(c.content AS BINARY) = t.corrupt
SET c.content = t.original;

COMMIT;
DROP TEMPORARY TABLE seed_category_aliases;
DROP TEMPORARY TABLE seed_text;
