-- DevFolio: migrasi tautan bukti per log. Simpan sebagai database/migrations/003_tautan_bukti.sql
-- Jalankan SEKALI pada database yang sudah ada (phpMyAdmin tab SQL, atau mysql CLI).
-- Instalasi baru cukup memakai schema.sql terbaru.

USE devfolio_db;

ALTER TABLE logs
  ADD COLUMN evidence_url VARCHAR(255) NULL AFTER reflection;