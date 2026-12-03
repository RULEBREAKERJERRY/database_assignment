USE short_video;

SET @cover_migration = IF(
    EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = DATABASE() AND table_name = 'videos' AND column_name = 'cover_path'
    ),
    'SELECT 1',
    'ALTER TABLE videos ADD COLUMN cover_path VARCHAR(500) NULL AFTER file_path'
);
PREPARE cover_statement FROM @cover_migration;
EXECUTE cover_statement;
DEALLOCATE PREPARE cover_statement;
