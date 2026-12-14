-- ============================================================================
-- CivicSense - Unified Multi-Channel Civic Intelligence Platform
-- Unified Database Schema (MySQL 8.0+ / MariaDB 10.6+)
-- Unifies:
--   1. Web Command Center (Admin / Staff / Leadership / Volunteers)
--   2. Mobile Visual AI App (Gemini 2.5 Flash structured visual intelligence)
--   3. WhatsApp AI Bot (5W+1H informal NLP extraction)
--   4. Privacy Face-Blurring Pipeline & Operator AI Analytics Chatbot
-- ============================================================================

SET NAMES utf8mb4;
SET time_zone = '+07:00';
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------------
-- 1. Operator & Staff Users (`tb_user`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tb_user` (
  `id_user` VARCHAR(20) NOT NULL,
  `nama_user` VARCHAR(100) NOT NULL,
  `level` ENUM('Admin', 'Staf', 'Pimpinan') NOT NULL DEFAULT 'Staf',
  `email` VARCHAR(120) NOT NULL,
  `telepon` VARCHAR(25) DEFAULT NULL,
  `username` VARCHAR(50) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `status` ENUM('Aktif', 'Tidak Aktif') NOT NULL DEFAULT 'Aktif',
  `keterangan` TEXT DEFAULT NULL,
  `last_login` DATETIME DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_user`),
  UNIQUE KEY `uq_user_username` (`username`),
  UNIQUE KEY `uq_user_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Citizen Volunteers / Field Reporters (`tb_relawan`)
-- Fixes legacy issues: NIK stored as VARCHAR(16), bcrypt password_hash, unified columns
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tb_relawan` (
  `id_relawan` VARCHAR(20) NOT NULL,
  `nik` VARCHAR(16) DEFAULT NULL,
  `nama_relawan` VARCHAR(100) NOT NULL,
  `tanggal_lahir` DATE DEFAULT NULL,
  `jenis_kelamin` ENUM('Laki-laki', 'Perempuan', 'Lainnya') DEFAULT NULL,
  `alamat` TEXT DEFAULT NULL,
  `no_telepon` VARCHAR(25) DEFAULT NULL,
  `email` VARCHAR(120) DEFAULT NULL,
  `username` VARCHAR(50) DEFAULT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `profile_image` VARCHAR(255) DEFAULT NULL,
  `role` VARCHAR(30) NOT NULL DEFAULT 'volunteer',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `is_verified` TINYINT(1) NOT NULL DEFAULT 0,
  `keterangan` TEXT DEFAULT NULL,
  `last_login` DATETIME DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_relawan`),
  UNIQUE KEY `uq_relawan_username` (`username`),
  UNIQUE KEY `uq_relawan_email` (`email`),
  KEY `idx_relawan_active` (`is_active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Incident / Semantic Report Clusters (`tb_report_groups`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tb_report_groups` (
  `id_group` INT NOT NULL AUTO_INCREMENT,
  `group_name` VARCHAR(150) NOT NULL,
  `kategori` VARCHAR(80) DEFAULT NULL,
  `description` TEXT DEFAULT NULL,
  `status` ENUM('Open', 'In Progress', 'Resolved') NOT NULL DEFAULT 'Open',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_group`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Unified Citizen & Visual AI Reports (`tb_laporan`)
-- Supports reports from:
--   - mobile_visual_ai (CivicSense Flutter App with Gemini Visual AI JSON)
--   - mobile_app       (Classic 5W+1H mobile report)
--   - whatsapp_webhook (Fonnte / external WhatsApp AI Bot)
--   - web_portal       (Operator / Volunteer web submission)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tb_laporan` (
  `id_laporan` INT NOT NULL AUTO_INCREMENT,
  `client_analysis_id` VARCHAR(64) DEFAULT NULL COMMENT 'UUID from CivicSense Mobile App for idempotent sync',
  `group_id` INT DEFAULT NULL,
  `id_relawan` VARCHAR(20) DEFAULT NULL,
  `tanggal` DATE NOT NULL,
  `jam` TIME NOT NULL,
  `kategori` VARCHAR(80) NOT NULL DEFAULT 'Umum',
  `what` TEXT NOT NULL,
  `where` TEXT NOT NULL,
  `when` VARCHAR(255) DEFAULT NULL,
  `who` TEXT DEFAULT NULL,
  `why` TEXT DEFAULT NULL,
  `how` TEXT DEFAULT NULL,
  `latitude` DECIMAL(10, 7) DEFAULT NULL,
  `longitude` DECIMAL(10, 7) DEFAULT NULL,
  `media_type` ENUM('none', 'image', 'video') NOT NULL DEFAULT 'none',
  `media_path` VARCHAR(255) DEFAULT NULL,
  `thumbnail_path` VARCHAR(255) DEFAULT NULL,
  `media_size` BIGINT UNSIGNED DEFAULT NULL,
  `processed_media_path` VARCHAR(255) DEFAULT NULL COMMENT 'Face-blurred image produced by privacy worker',
  `face_detection_status` ENUM('not_applicable', 'pending', 'processing', 'no_faces', 'faces_blurred', 'error') NOT NULL DEFAULT 'not_applicable',
  `visual_analysis_json` LONGTEXT DEFAULT NULL COMMENT 'Structured Visual AI JSON (objects, persons, technical, historical, relationships)',
  `user_notes` TEXT DEFAULT NULL COMMENT 'Field notes attached by mobile reporter or investigator',
  `device_info` VARCHAR(120) DEFAULT NULL,
  `language` VARCHAR(10) NOT NULL DEFAULT 'id',
  `reporter_type` VARCHAR(40) NOT NULL DEFAULT 'citizen',
  `urgency_level` ENUM('Rendah', 'Menengah', 'Tinggi', 'Kritis') NOT NULL DEFAULT 'Menengah',
  `verification_status` ENUM('Unverified', 'Verified', 'Rejected') NOT NULL DEFAULT 'Unverified',
  `source` ENUM('mobile_visual_ai', 'mobile_app', 'whatsapp_webhook', 'web_portal') NOT NULL DEFAULT 'web_portal',
  `status` ENUM('Proses', 'Ditindaklanjuti', 'Selesai', 'Ditolak') NOT NULL DEFAULT 'Proses',
  `keterangan` TEXT DEFAULT NULL,
  `is_public` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_laporan`),
  UNIQUE KEY `uq_laporan_client_id` (`client_analysis_id`),
  KEY `idx_laporan_tanggal` (`tanggal`),
  KEY `idx_laporan_status` (`status`),
  KEY `idx_laporan_source` (`source`),
  KEY `idx_laporan_kategori` (`kategori`),
  KEY `idx_laporan_face_status` (`face_detection_status`),
  KEY `idx_laporan_privacy_queue` (`media_type`, `face_detection_status`, `id_laporan`),
  KEY `idx_laporan_relawan_id` (`id_relawan`, `id_laporan`),
  KEY `idx_laporan_status_source_id` (`status`, `source`, `id_laporan`),
  FULLTEXT KEY `ft_laporan_search` (`what`, `where`, `kategori`),
  CONSTRAINT `fk_laporan_relawan` FOREIGN KEY (`id_relawan`) REFERENCES `tb_relawan` (`id_relawan`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_laporan_group` FOREIGN KEY (`group_id`) REFERENCES `tb_report_groups` (`id_group`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Follow-up Actions (`tb_tindakan`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tb_tindakan` (
  `id_tindakan` INT NOT NULL AUTO_INCREMENT,
  `id_laporan` INT NOT NULL,
  `id_user` VARCHAR(20) DEFAULT NULL,
  `tanggal_tindakan` DATE NOT NULL,
  `jam_tindakan` TIME NOT NULL,
  `jenis_tindakan` ENUM('Follow Up', 'Verifikasi', 'Penolakan', 'Penyelesaian', 'Eskalasi') NOT NULL DEFAULT 'Follow Up',
  `priority` ENUM('Low', 'Medium', 'High', 'Critical') NOT NULL DEFAULT 'Medium',
  `deskripsi_tindakan` TEXT NOT NULL,
  `status_tindakan` VARCHAR(50) NOT NULL DEFAULT 'Proses',
  `pesan_tindakan` TEXT DEFAULT NULL,
  `attachment_path` VARCHAR(255) DEFAULT NULL,
  `attachment_type` VARCHAR(40) DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_tindakan`),
  KEY `idx_tindakan_laporan` (`id_laporan`),
  CONSTRAINT `fk_tindakan_laporan` FOREIGN KEY (`id_laporan`) REFERENCES `tb_laporan` (`id_laporan`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_tindakan_user` FOREIGN KEY (`id_user`) REFERENCES `tb_user` (`id_user`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 6. WhatsApp Incoming Message Log (`tb_wa`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tb_wa` (
  `id_wa` INT NOT NULL AUTO_INCREMENT,
  `external_message_id` VARCHAR(128) DEFAULT NULL COMMENT 'Idempotency key for WhatsApp webhook deduplication',
  `id_laporan` INT DEFAULT NULL,
  `id_relawan` VARCHAR(20) DEFAULT NULL,
  `tanggal` DATE NOT NULL,
  `jam` TIME NOT NULL,
  `nama_wa` VARCHAR(100) DEFAULT NULL,
  `no_hp` VARCHAR(30) NOT NULL,
  `pesan_type` VARCHAR(30) NOT NULL DEFAULT 'text',
  `pesan` TEXT NOT NULL,
  `media_path` VARCHAR(255) DEFAULT NULL,
  `status` ENUM('Pending', 'Valid', 'Invalid', 'Spam', 'Diproses') NOT NULL DEFAULT 'Pending',
  `keterangan` TEXT DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_wa`),
  UNIQUE KEY `uq_wa_external_msg` (`external_message_id`),
  KEY `idx_wa_laporan` (`id_laporan`),
  KEY `idx_wa_no_hp` (`no_hp`),
  CONSTRAINT `fk_wa_laporan` FOREIGN KEY (`id_laporan`) REFERENCES `tb_laporan` (`id_laporan`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_wa_relawan` FOREIGN KEY (`id_relawan`) REFERENCES `tb_relawan` (`id_relawan`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 7. Security & Audit Activity Logs (`activity_logs`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `activity_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` VARCHAR(25) DEFAULT NULL,
  `action` VARCHAR(80) NOT NULL,
  `description` TEXT DEFAULT NULL,
  `ip_address` VARCHAR(45) DEFAULT NULL,
  `user_agent` VARCHAR(255) DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_activity_user` (`user_id`),
  KEY `idx_activity_action` (`action`),
  KEY `idx_activity_created` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;
