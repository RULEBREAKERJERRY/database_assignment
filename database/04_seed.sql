SET NAMES utf8mb4;
USE short_video;

-- 1. 预置 8 个视频分类
INSERT INTO video_categories(name, sort_order) VALUES
('生活', 10), ('美食', 20), ('旅行', 30), ('知识', 40),
('科技', 50), ('音乐', 60), ('运动', 70), ('其他', 99)
ON DUPLICATE KEY UPDATE sort_order = VALUES(sort_order);

-- 2. 测试账号与演示创作者（密码均为 password，仅供本地课程演示）
INSERT INTO users(username, password_hash, nickname, bio, role) VALUES
('admin',        '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', '平台管理员', '课程设计管理员账号',                 'ADMIN'),
('Tom',          '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', 'Tom',        '喜欢旅行和摄影',                     'USER'),
('Jerry',        '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', 'Jerry',      '科技区创作者',                       'USER'),
('preview_lin',  '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', '林岚',       '演示作者 · 记录花园里的光线与颜色', 'USER'),
('preview_song', '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', '宋野',       '演示作者 · 用短片写下旅途观察',     'USER'),
('preview_su',   '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', '苏黎',       '演示作者 · 分享微距观察和影像笔记', 'USER'),
('preview_gu',   '$2a$10$Fl.ir1bX0.4hVtSFwXSkhuwzrK0EZQdI5dud1MpEwpDz6SFpmHRCi', '顾舟',       '演示作者 · 研究对焦与画面构图',     'USER')
ON DUPLICATE KEY UPDATE nickname = VALUES(nickname), bio = VALUES(bio), role = VALUES(role);

SET @tom_id   = (SELECT id FROM users WHERE username = 'Tom');
SET @jerry_id = (SELECT id FROM users WHERE username = 'Jerry');
SET @lin_id   = (SELECT id FROM users WHERE username = 'preview_lin');
SET @song_id  = (SELECT id FROM users WHERE username = 'preview_song');
SET @su_id    = (SELECT id FROM users WHERE username = 'preview_su');
SET @gu_id    = (SELECT id FROM users WHERE username = 'preview_gu');

SET @cat_life      = (SELECT id FROM video_categories WHERE name = '生活');
SET @cat_food      = (SELECT id FROM video_categories WHERE name = '美食');
SET @cat_travel    = (SELECT id FROM video_categories WHERE name = '旅行');
SET @cat_knowledge = (SELECT id FROM video_categories WHERE name = '知识');
SET @cat_tech      = (SELECT id FROM video_categories WHERE name = '科技');
SET @cat_music     = (SELECT id FROM video_categories WHERE name = '音乐');
SET @cat_sports    = (SELECT id FROM video_categories WHERE name = '运动');
SET @cat_other     = (SELECT id FROM video_categories WHERE name = '其他');

-- 3. 核心验收样例视频（支持旧版 sample-demo.mp4 数据卷平滑升级）
SET @sample_video_id  = (SELECT video_id FROM play_records WHERE request_id = 'seed-play-1');
SET @deleted_video_id = (SELECT video_id FROM play_records WHERE request_id = 'seed-deleted-play-1');

UPDATE videos
SET title = '马德里街角的猫咪喝水',
    description = '街头猫咪低头喝水的一段生活短片。',
    file_path = '/media/videos/life-drinking-cat.webm',
    category_id = @cat_life
WHERE file_path = '/media/videos/sample-demo.mp4' AND status = 'PUBLISHED';

UPDATE videos
SET title = '茶壶与毛球的定格动画（删除样例）',
    description = '以茶壶和毛球制作的定格动画。',
    file_path = '/media/videos/other-teapot-stop-motion.webm',
    category_id = @cat_other
WHERE file_path = '/media/videos/sample-demo.mp4' AND status = 'DELETED';

INSERT INTO videos(author_id, category_id, title, description, file_path, published_at)
SELECT @tom_id, @cat_life, '马德里街角的猫咪喝水',
       '街头猫咪低头喝水的一段生活短片。', '/media/videos/life-drinking-cat.webm',
       DATE_SUB(NOW(3), INTERVAL 5 DAY)
WHERE @sample_video_id IS NULL AND NOT EXISTS (
  SELECT 1 FROM videos WHERE file_path = '/media/videos/life-drinking-cat.webm'
);

INSERT INTO videos(author_id, category_id, title, description, file_path, status, published_at, deleted_at)
SELECT @tom_id, @cat_other, '茶壶与毛球的定格动画（删除样例）',
       '以茶壶和毛球制作的定格动画。', '/media/videos/other-teapot-stop-motion.webm',
       'DELETED', DATE_SUB(NOW(3), INTERVAL 5 DAY), DATE_SUB(NOW(3), INTERVAL 5 DAY)
WHERE @deleted_video_id IS NULL AND NOT EXISTS (
  SELECT 1 FROM videos WHERE file_path = '/media/videos/other-teapot-stop-motion.webm'
);

SET @sample_video_id = COALESCE(@sample_video_id, (
  SELECT id FROM videos WHERE file_path = '/media/videos/life-drinking-cat.webm' LIMIT 1
));
SET @deleted_video_id = COALESCE(@deleted_video_id, (
  SELECT id FROM videos WHERE file_path = '/media/videos/other-teapot-stop-motion.webm' LIMIT 1
));

-- 4. 覆盖全部 8 个分类与 6 位创作者的多视频演示集（共 18 条公开作品 + 2 条逻辑删除样例）
CREATE TEMPORARY TABLE IF NOT EXISTS seed_gallery_spec (
    slot         INT PRIMARY KEY,
    author_id    BIGINT UNSIGNED NOT NULL,
    category_id  BIGINT UNSIGNED NOT NULL,
    title        VARCHAR(120) NOT NULL,
    description  VARCHAR(1000) NOT NULL,
    file_path    VARCHAR(500) NOT NULL,
    status       VARCHAR(16) NOT NULL,
    hours_ago    INT NOT NULL
) CHARACTER SET utf8mb4;
TRUNCATE TABLE seed_gallery_spec;

INSERT INTO seed_gallery_spec(slot, author_id, category_id, title, description, file_path, status, hours_ago) VALUES
( 3, @lin_id,   @cat_food,      '翻炒米饭的锅边特写',         '近距离记录米饭在锅中翻炒的过程。',                                 '/media/videos/food-fried-rice.webm',                'PUBLISHED', 84),
( 4, @song_id,  @cat_travel,    '罗得岛的阴天海滩',           '阴天里观察罗得岛海滩的海浪与天空。',                               '/media/videos/travel-cloudy-beach.webm',            'PUBLISHED', 86),
( 5, @su_id,    @cat_knowledge, '慢动作看受限摆的能量转换',   '用慢动作观察摆线遇到挡杆前后的摆动。',                             '/media/videos/knowledge-blocked-pendulum.webm',     'PUBLISHED', 88),
( 6, @gu_id,    @cat_tech,      'NASA Crew-1 火箭升空',       'NASA 记录的 Crew-1 任务升空画面。',                                '/media/videos/tech-nasa-crew1.webm',                'PUBLISHED', 90),
( 7, @lin_id,   @cat_food,      '捷克炖菜制作片段',           '捷克风味炖菜 Segedínský guláš 的制作片段。',                       '/media/videos/food-czech-goulash.webm',             'PUBLISHED', 92),
( 8, @song_id,  @cat_travel,    '赫尔辛基街头的有轨电车',     '赫尔辛基街头行驶的有轨电车。',                                     '/media/videos/travel-helsinki-tram.webm',           'PUBLISHED', 94),
( 9, @su_id,    @cat_knowledge, '牛顿摆的慢动作观察',         '慢动作展示五球牛顿摆中间三个球的运动。',                           '/media/videos/knowledge-newtons-cradle.webm',       'PUBLISHED', 96),
(10, @gu_id,    @cat_tech,      '机械手高速接球',             '东京日本科学未来馆展出的机械手接球演示。',                         '/media/videos/tech-robot-catching.webm',            'PUBLISHED', 98),
(11, @lin_id,   @cat_music,     '洞穴里的长笛与回声',         '听一段长笛演奏在洞穴中的自然混响。',                               '/media/videos/music-cave-flute.webm',               'PUBLISHED', 100),
(12, @song_id,  @cat_sports,    '校园羽毛球练习',             '一段校园羽毛球练习记录。',                                         '/media/videos/sports-badminton.webm',               'PUBLISHED', 102),
(13, @su_id,    @cat_other,     '旋转的折纸二十面体',         '从不同角度观察折纸二十面体的结构。',                               '/media/videos/other-origami-icosahedron.webm',      'PUBLISHED', 104),
(14, @gu_id,    @cat_sports,    '乒乓球对打片段',             '一段乒乓球对打记录。',                                             '/media/videos/sports-table-tennis.webm',            'PUBLISHED', 106),
(15, @jerry_id, @cat_other,     '橡皮擦的定格动画',           '用逐帧拍摄给橡皮擦编了一段小故事。',                               '/media/videos/other-eraser-stop-motion.webm',       'PUBLISHED', 6),
(16, @tom_id,   @cat_other,     '转盘上的手工陶罐',           '跟着镜头看陶土如何在旋转的轮盘上被拉出器形。',                     '/media/videos/other-pottery-wheel.webm',            'PUBLISHED', 5),
(18, @tom_id,   @cat_knowledge, '石墨中的电子衍射',           '观察电子穿过多晶石墨后，在荧光屏上形成的衍射环。',                 '/media/videos/knowledge-electron-diffraction.webm', 'DELETED',   4),
(19, @jerry_id, @cat_music,     '电子手碟 The Oval 演奏',     'Geert Bevin 用电子手碟演奏原创旋律，节拍和音色随着敲击变化。',     '/media/videos/music-digital-handpan.webm',          'PUBLISHED', 3),
(20, @tom_id,   @cat_other,     '台阶上的多米诺接力',         '第一块骨牌被轻轻推倒，碰撞沿着台阶一路向下传递。',                 '/media/videos/other-domino-stairs.webm',            'PUBLISHED', 2),
(21, @tom_id,   @cat_life,      '雨夜窗边的城市灯光',         '隔着布满雨滴的窗玻璃，看拉斯帕尔马斯的夜色和街灯。',               '/media/videos/life-rainy-window.webm',              'PUBLISHED', 1);

INSERT INTO videos(author_id, category_id, title, description, file_path, status, published_at, deleted_at)
SELECT s.author_id, s.category_id, s.title, s.description, s.file_path, s.status,
       DATE_SUB(NOW(3), INTERVAL s.hours_ago HOUR),
       IF(s.status = 'DELETED', DATE_SUB(NOW(3), INTERVAL (s.hours_ago - 1) HOUR), NULL)
FROM seed_gallery_spec s
WHERE NOT EXISTS (
  SELECT 1 FROM videos v WHERE v.file_path = s.file_path
)
ORDER BY s.slot;

CREATE TEMPORARY TABLE IF NOT EXISTS seed_slot_video (
    slot     INT PRIMARY KEY,
    video_id BIGINT UNSIGNED NOT NULL
);
TRUNCATE TABLE seed_slot_video;

INSERT INTO seed_slot_video(slot, video_id)
SELECT s.slot, v.id
FROM seed_gallery_spec s
JOIN videos v ON v.file_path = s.file_path;

-- 5. 基础人工核验互动历史与社交关注图谱（支撑共同关注 CTE 与二度关注 WITH RECURSIVE 演示）
CREATE TEMPORARY TABLE IF NOT EXISTS seed_follow_spec (
    req_key     VARCHAR(64) PRIMARY KEY,
    follower_id BIGINT UNSIGNED NOT NULL,
    followed_id BIGINT UNSIGNED NOT NULL,
    mins_ago    INT NOT NULL
);
TRUNCATE TABLE seed_follow_spec;

INSERT INTO seed_follow_spec(req_key, follower_id, followed_id, mins_ago) VALUES
('seed-follow-1',  @jerry_id, @tom_id,  10),
('seed-follow-2',  @jerry_id, @lin_id,  25),
('seed-follow-3',  @tom_id,   @lin_id,  90),
('seed-follow-4',  @tom_id,   @song_id, 85),
('seed-follow-5',  @tom_id,   @su_id,   80),
('seed-follow-6',  @lin_id,   @song_id, 75),
('seed-follow-7',  @lin_id,   @gu_id,   70),
('seed-follow-8',  @song_id,  @su_id,   65),
('seed-follow-9',  @song_id,  @gu_id,   60),
('seed-follow-10', @su_id,    @tom_id,  55),
('seed-follow-11', @su_id,    @lin_id,  50),
('seed-follow-12', @gu_id,    @tom_id,  45),
('seed-follow-13', @gu_id,    @song_id, 40);

INSERT IGNORE INTO follow_relations(follower_id, followed_id, followed_at)
SELECT follower_id, followed_id, DATE_SUB(NOW(3), INTERVAL mins_ago MINUTE)
FROM seed_follow_spec;

INSERT IGNORE INTO follow_events(follower_id, followed_id, event_type, occurred_at, request_id)
SELECT follower_id, followed_id, 'FOLLOW', DATE_SUB(NOW(3), INTERVAL mins_ago MINUTE), req_key
FROM seed_follow_spec;

DROP TEMPORARY TABLE IF EXISTS seed_follow_spec;

INSERT IGNORE INTO play_records(user_id, video_id, started_at, request_id) VALUES
(@jerry_id, @sample_video_id,  DATE_SUB(NOW(3), INTERVAL 9 MINUTE),  'seed-play-1'),
(@jerry_id, @sample_video_id,  DATE_SUB(NOW(3), INTERVAL 8 MINUTE),  'seed-play-2'),
(@jerry_id, @deleted_video_id, DATE_SUB(NOW(3), INTERVAL 20 MINUTE), 'seed-deleted-play-1');

INSERT IGNORE INTO video_likes(user_id, video_id) VALUES(@jerry_id, @sample_video_id);
INSERT IGNORE INTO like_events(user_id, video_id, event_type, occurred_at, request_id) VALUES
(@jerry_id, @sample_video_id, 'LIKE',   DATE_SUB(NOW(3), INTERVAL 7 MINUTE), 'seed-like-1'),
(@jerry_id, @sample_video_id, 'UNLIKE', DATE_SUB(NOW(3), INTERVAL 6 MINUTE), 'seed-unlike-1'),
(@jerry_id, @sample_video_id, 'LIKE',   DATE_SUB(NOW(3), INTERVAL 5 MINUTE), 'seed-relike-1');

INSERT IGNORE INTO video_favorites(user_id, video_id) VALUES(@jerry_id, @sample_video_id);
INSERT IGNORE INTO favorite_events(user_id, video_id, event_type, occurred_at, request_id) VALUES
(@jerry_id, @sample_video_id, 'FAVORITE', DATE_SUB(NOW(3), INTERVAL 4 MINUTE), 'seed-favorite-1');

INSERT IGNORE INTO share_records(user_id, video_id, shared_at, request_id) VALUES
(@jerry_id, @sample_video_id, DATE_SUB(NOW(3), INTERVAL 3 MINUTE), 'seed-share-1');

INSERT INTO comments(user_id, video_id, content, created_at)
SELECT @jerry_id, @sample_video_id, '猫咪低头喝水的样子太专注了。', DATE_SUB(NOW(3), INTERVAL 2 MINUTE)
WHERE NOT EXISTS (
  SELECT 1 FROM comments
  WHERE user_id = @jerry_id AND video_id = @sample_video_id AND is_deleted = FALSE
);

INSERT INTO comments(user_id, video_id, content, created_at, is_deleted, deleted_at)
SELECT @jerry_id, @sample_video_id, '示例评论：这条记录已逻辑删除。',
       DATE_SUB(NOW(3), INTERVAL 2 MINUTE), TRUE, DATE_SUB(NOW(3), INTERVAL 1 MINUTE)
WHERE NOT EXISTS (
  SELECT 1 FROM comments
  WHERE user_id = @jerry_id AND video_id = @sample_video_id
    AND content = '示例评论：这条记录已逻辑删除。'
);

-- 6. 多视频梯队播放、点赞、收藏、转发与评论样例（跨近 14 天自然分布，可重复执行）
INSERT IGNORE INTO play_records(user_id, video_id, started_at, request_id)
WITH RECURSIVE seq(k) AS (
    SELECT 1
    UNION ALL
    SELECT k + 1 FROM seq WHERE k < 37
)
SELECT CASE (sv.slot + seq.k - 2) % 4
           WHEN 0 THEN @lin_id
           WHEN 1 THEN @song_id
           WHEN 2 THEN @su_id
           ELSE @gu_id
       END AS user_id,
       sv.video_id,
       DATE_SUB(
           DATE_SUB(NOW(3), INTERVAL ((sv.slot * 3 + seq.k * 5) % 14) DAY),
           INTERVAL (seq.k * 7 + sv.slot) MINUTE
       ),
       CONCAT('ui-preview-play-', sv.slot, '-', seq.k)
FROM seed_slot_video sv
JOIN seq ON seq.k <= (43 - 2 * sv.slot)
WHERE sv.slot BETWEEN 3 AND 14;

-- 若已有库中的演示播放记录曾集中在同一天，平滑分散至近 14 天以支撑趋势图与活跃观众查询（总播放数不变）
SET @preview_play_days = (
    SELECT COUNT(DISTINCT DATE(started_at))
    FROM play_records
    WHERE request_id LIKE 'ui-preview-play-%'
);
UPDATE play_records
SET started_at = DATE_SUB(
    DATE_SUB(NOW(3), INTERVAL ((video_id * 3 + id * 5) % 14) DAY),
    INTERVAL ((id * 11) % 600) MINUTE
)
WHERE @preview_play_days <= 2
  AND request_id LIKE 'ui-preview-play-%';

CREATE TEMPORARY TABLE IF NOT EXISTS seed_like_spec (
    slot     INT NOT NULL,
    user_tag INT NOT NULL,
    user_id  BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (slot, user_tag)
);
TRUNCATE TABLE seed_like_spec;

INSERT INTO seed_like_spec(slot, user_tag, user_id) VALUES
( 3, 6, @su_id),   ( 3, 7, @gu_id),
( 4, 6, @su_id),   ( 4, 7, @gu_id),
( 5, 4, @lin_id),
( 6, 4, @lin_id),
( 7, 6, @su_id),   ( 7, 7, @gu_id),
( 9, 4, @lin_id),  ( 9, 5, @song_id),
(10, 4, @lin_id),  (10, 5, @song_id),
(11, 6, @su_id),
(12, 6, @su_id),
(13, 4, @lin_id),  (13, 5, @song_id);

INSERT IGNORE INTO video_likes(user_id, video_id)
SELECT ls.user_id, sv.video_id
FROM seed_like_spec ls
JOIN seed_slot_video sv ON sv.slot = ls.slot;

INSERT IGNORE INTO like_events(user_id, video_id, event_type, occurred_at, request_id)
SELECT ls.user_id, sv.video_id, 'LIKE',
       DATE_SUB(NOW(3), INTERVAL (ls.slot * 3 + ls.user_tag) MINUTE),
       CONCAT('ui-preview-like-', ls.slot, '-', ls.user_tag)
FROM seed_like_spec ls
JOIN seed_slot_video sv ON sv.slot = ls.slot;

CREATE TEMPORARY TABLE IF NOT EXISTS seed_fav_spec (
    slot     INT NOT NULL PRIMARY KEY,
    user_tag INT NOT NULL,
    user_id  BIGINT UNSIGNED NOT NULL
);
TRUNCATE TABLE seed_fav_spec;

INSERT INTO seed_fav_spec(slot, user_tag, user_id) VALUES
( 3, 5, @song_id),
( 4, 6, @su_id),
( 6, 4, @lin_id),
( 7, 5, @song_id),
( 9, 7, @gu_id),
(10, 4, @lin_id),
(12, 6, @su_id),
(13, 7, @gu_id);

INSERT IGNORE INTO video_favorites(user_id, video_id)
SELECT fs.user_id, sv.video_id
FROM seed_fav_spec fs
JOIN seed_slot_video sv ON sv.slot = fs.slot;

INSERT IGNORE INTO favorite_events(user_id, video_id, event_type, occurred_at, request_id)
SELECT fs.user_id, sv.video_id, 'FAVORITE',
       DATE_SUB(NOW(3), INTERVAL (fs.slot * 4) MINUTE),
       CONCAT('ui-preview-fav-', fs.slot, '-', fs.user_tag)
FROM seed_fav_spec fs
JOIN seed_slot_video sv ON sv.slot = fs.slot;

CREATE TEMPORARY TABLE IF NOT EXISTS seed_share_spec (
    slot    INT NOT NULL PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL
);
TRUNCATE TABLE seed_share_spec;

INSERT INTO seed_share_spec(slot, user_id) VALUES
( 3, @su_id),
( 5, @lin_id),
( 7, @su_id),
( 9, @lin_id),
(11, @su_id),
(13, @lin_id);

INSERT IGNORE INTO share_records(user_id, video_id, shared_at, request_id)
SELECT ss.user_id, sv.video_id,
       DATE_SUB(NOW(3), INTERVAL (ss.slot * 5) MINUTE),
       CONCAT('ui-preview-share-', ss.slot)
FROM seed_share_spec ss
JOIN seed_slot_video sv ON sv.slot = ss.slot;

CREATE TEMPORARY TABLE IF NOT EXISTS seed_comment_spec (
    seq     INT PRIMARY KEY AUTO_INCREMENT,
    slot    INT NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    content VARCHAR(1000) NOT NULL
) CHARACTER SET utf8mb4;
TRUNCATE TABLE seed_comment_spec;

INSERT INTO seed_comment_spec(slot, user_id, content) VALUES
( 3, @gu_id,    '锅铲一翻就能看见米饭散开，看着很有食欲。'),
( 3, @song_id,  '这个近景把翻炒动作拍得清楚，短短几秒就看明白了。'),
( 4, @lin_id,   '阴天的海边颜色很柔和，喜欢看浪一层一层推过来。'),
( 5, @song_id,  '在慢动作里能看清摆线碰到挡杆后，摆动的半径变短了。'),
( 6, @su_id,    '火箭离开发射台时，尾焰把周围照得很亮。'),
( 6, @lin_id,   '点火到升空这段值得回放，烟雾往外扩散得特别明显。'),
( 7, @gu_id,    '第一次见这种捷克炖菜，四秒太短了，想看完整做法。'),
( 8, @lin_id,   '电车从赫尔辛基街头经过的这几秒，很有城市旅行的感觉。'),
( 9, @song_id,  '慢放后发现中间的几颗球也在动，平时一眼看不出来。'),
( 9, @gu_id,    '这个速度刚好能跟上小球碰撞，再看一遍就懂了。'),
(10, @su_id,    '球到跟前的一瞬间机械手就闭合了，反应真快。'),
(11, @gu_id,    '长笛的声音在洞里回荡，收尾那一下尤其明显。'),
(12, @lin_id,   '看两个人把球来回打过网，节奏挺舒服。'),
(12, @su_id,    '这个机位能看到接球之前的移动，想回看他们的脚步。'),
(13, @song_id,  '转着看才分得清这些折面是怎么连在一起的。'),
(14, @su_id,    '隔着球台连续对拉，球速一快视线都快跟不上了。'),
(15, @tom_id,   '把平时用的橡皮拍成定格动画，很有意思。'),
(16, @jerry_id, '陶轮一直转，两只手稍微一收，罐子的轮廓就出来了。'),
(18, @jerry_id, '荧光屏上的亮环很直观，电子的波动性原来可以这样看到。'),
(19, @tom_id,   '敲击的节奏很有层次，后面叠起来的音色也很好听。'),
(20, @jerry_id, '最有趣的是骨牌越过每一级台阶时，倒下的节奏会变一下。'),
(21, @jerry_id, '隔着窗上的雨滴看街灯，有种夜里坐车回家的感觉。');

INSERT INTO comments(user_id, video_id, content, created_at)
SELECT cs.user_id, sv.video_id, cs.content, DATE_SUB(NOW(3), INTERVAL cs.seq MINUTE)
FROM seed_comment_spec cs
JOIN seed_slot_video sv ON sv.slot = cs.slot
WHERE NOT EXISTS (
  SELECT 1 FROM comments c
  WHERE c.user_id = cs.user_id AND c.video_id = sv.video_id AND c.content = cs.content
);

DROP TEMPORARY TABLE IF EXISTS seed_comment_spec;
DROP TEMPORARY TABLE IF EXISTS seed_share_spec;
DROP TEMPORARY TABLE IF EXISTS seed_fav_spec;
DROP TEMPORARY TABLE IF EXISTS seed_like_spec;
DROP TEMPORARY TABLE IF EXISTS seed_slot_video;
DROP TEMPORARY TABLE IF EXISTS seed_gallery_spec;
