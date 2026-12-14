-- ============================================================================
-- Migration 001: Security & Concurrency Hardening
-- Safe to run on existing CivicSense MySQL 8.0+ / MariaDB 10.6+ databases.
-- ============================================================================

-- 1. Add 'processing' state to face_detection_status for SKIP LOCKED worker claims
ALTER TABLE `tb_laporan`
  MODIFY COLUMN `face_detection_status`
    ENUM('not_applicable', 'pending', 'processing', 'no_faces', 'faces_blurred', 'error')
    NOT NULL DEFAULT 'not_applicable';

-- 2. Add composite indexes for privacy worker queue and volunteer report queries
CREATE INDEX `idx_laporan_privacy_queue`
  ON `tb_laporan` (`media_type`, `face_detection_status`, `id_laporan`);

CREATE INDEX `idx_laporan_relawan_id`
  ON `tb_laporan` (`id_relawan`, `id_laporan`);

-- 3. Add external_message_id idempotency key to tb_wa for WhatsApp webhook deduplication
ALTER TABLE `tb_wa`
  ADD COLUMN `external_message_id` VARCHAR(128) DEFAULT NULL
    COMMENT 'Idempotency key for WhatsApp webhook deduplication'
    AFTER `id_wa`,
  ADD UNIQUE KEY `uq_wa_external_msg` (`external_message_id`);
