-- ============================================================================
-- Migration 002: Phase 3 Query Performance Indexes
-- Adds composite filter index and FULLTEXT search index on tb_laporan.
-- ============================================================================

CREATE INDEX `idx_laporan_status_source_id`
  ON `tb_laporan` (`status`, `source`, `id_laporan`);

ALTER TABLE `tb_laporan`
  ADD FULLTEXT KEY `ft_laporan_search` (`what`, `where`, `kategori`);
