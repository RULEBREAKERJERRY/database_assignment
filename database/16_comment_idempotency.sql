USE short_video;

-- Add the nullable key for existing installations. Existing rows keep their IDs.
SET @comment_request_migration = IF(
    EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = DATABASE() AND table_name = 'comments' AND column_name = 'request_id'
    ),
    'SELECT 1',
    'ALTER TABLE comments
        ADD COLUMN request_id VARCHAR(64) COLLATE utf8mb4_bin NULL AFTER content,
        ADD UNIQUE KEY uk_comment_request (user_id, video_id, request_id)'
);
PREPARE comment_request_statement FROM @comment_request_migration;
EXECUTE comment_request_statement;
DEALLOCATE PREPARE comment_request_statement;
