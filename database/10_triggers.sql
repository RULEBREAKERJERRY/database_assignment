-- =============================================================================
-- 10_triggers.sql
-- 触发器与审计表（对应需求「选做：触发器」）
--
-- 设计要点：
--   1. video_audit 是一张只追加的旁路表，故意不加外键。若给它加
--      FOREIGN KEY ... ON DELETE RESTRICT，审计记录反而会阻止主表维护；
--      审计表的价值在于「主表怎么变它都记得」，不该被主表约束反向绑住。
--   2. 两个触发器分工不同：
--      - BEFORE UPDATE 负责「不许做什么」（逻辑删除不可逆）；
--      - AFTER  UPDATE 负责「发生了什么」（写入审计）。
--      顺序上 BEFORE 先执行，被它拦下的语句不会触发 AFTER，不会产生脏审计。
--   3. 触发器只在 videos 的 UPDATE 上，videos 的更新频率极低（上传、改标题、
--      删除），不会给播放/点赞这些高频路径增加任何开销。
--
-- 仅安装数据库对象，可在新库和已有库重复执行。
-- CREATE TRIGGER IF NOT EXISTS 需要 MySQL 8.0.29 或更新版本。
-- =============================================================================
SET NAMES utf8mb4;
USE short_video;

CREATE TABLE IF NOT EXISTS video_audit (
    id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    video_id       BIGINT UNSIGNED NOT NULL,
    action         VARCHAR(16) NOT NULL,
    old_status     VARCHAR(16) NOT NULL,
    new_status     VARCHAR(16) NOT NULL,
    old_deleted_at DATETIME(3) NULL,
    new_deleted_at DATETIME(3) NULL,
    changed_at     DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (id),
    KEY idx_audit_video_time (video_id, changed_at),
    KEY idx_audit_action_time (action, changed_at),
    CONSTRAINT ck_audit_action CHECK (action IN ('PUBLISH', 'DELETE'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$

-- 逻辑删除不可逆：CHECK 约束只能保证 status 与 deleted_at 自洽，
-- 无法比较更新前后的状态，交给触发器。
CREATE TRIGGER IF NOT EXISTS trg_videos_prevent_restore
BEFORE UPDATE ON videos
FOR EACH ROW
BEGIN
    IF OLD.status = 'DELETED' AND NEW.status = 'PUBLISHED' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '已逻辑删除的作品不允许恢复为发布状态';
    END IF;
END$$

-- 记录每一次状态迁移，供审计与并发实验取证。
CREATE TRIGGER IF NOT EXISTS trg_videos_audit_status
AFTER UPDATE ON videos
FOR EACH ROW
BEGIN
    IF NEW.status <> OLD.status THEN
        INSERT INTO video_audit(video_id, action, old_status, new_status, old_deleted_at, new_deleted_at)
        VALUES (NEW.id,
                CASE WHEN NEW.status = 'DELETED' THEN 'DELETE' ELSE 'PUBLISH' END,
                OLD.status, NEW.status, OLD.deleted_at, NEW.deleted_at);
    END IF;
END$$

DELIMITER ;

-- 为种子库中预置的逻辑删除样例补齐初始审计留痕（幂等，不影响运行期触发器行为）
INSERT INTO video_audit(video_id, action, old_status, new_status, old_deleted_at, new_deleted_at, changed_at)
SELECT v.id, 'DELETE', 'PUBLISHED', 'DELETED', NULL, v.deleted_at, v.deleted_at
FROM videos v
WHERE v.status = 'DELETED'
  AND v.deleted_at IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM video_audit va WHERE va.video_id = v.id);
