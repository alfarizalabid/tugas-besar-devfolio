-- DevFolio: skema MySQL (XAMPP). Simpan sebagai database/schema.sql
-- Validasi (durasi 1-1440, tanggal maks. 30 hari ke belakang, refleksi maks. 2000 karakter,
-- maks. 5 tag per log) dijalankan di API.

CREATE DATABASE IF NOT EXISTS devfolio_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE devfolio_db;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  display_name VARCHAR(100) NOT NULL,
  bio VARCHAR(280) NULL,
  github_url VARCHAR(255) NULL,
  linkedin_url VARCHAR(255) NULL,
  open_to_internship TINYINT(1) NOT NULL DEFAULT 0,
  public_identifier VARCHAR(150) NOT NULL UNIQUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS logs (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  title VARCHAR(120) NOT NULL,
  reflection TEXT NULL,
  evidence_url VARCHAR(255) NULL,
  duration_minutes INT NOT NULL,
  log_date DATE NOT NULL,
  is_public TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_logs_user FOREIGN KEY (user_id) REFERENCES users(id),
  INDEX idx_logs_user_date (user_id, log_date)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS tags (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  name VARCHAR(50) NOT NULL,          -- bentuk ternormalisasi (huruf kecil)
  display_name VARCHAR(50) NOT NULL,  -- penulisan asli untuk tampilan
  CONSTRAINT fk_tags_user FOREIGN KEY (user_id) REFERENCES users(id),
  UNIQUE KEY uq_tags_user_name (user_id, name)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS log_tags (
  log_id INT NOT NULL,
  tag_id INT NOT NULL,
  PRIMARY KEY (log_id, tag_id),
  CONSTRAINT fk_logtags_log FOREIGN KEY (log_id) REFERENCES logs(id) ON DELETE CASCADE,
  CONSTRAINT fk_logtags_tag FOREIGN KEY (tag_id) REFERENCES tags(id)
) ENGINE=InnoDB;