USE devfolio_db;

ALTER TABLE users
  ADD COLUMN bio VARCHAR(280) NULL AFTER display_name,
  ADD COLUMN github_url VARCHAR(255) NULL AFTER bio,
  ADD COLUMN linkedin_url VARCHAR(255) NULL AFTER github_url,
  ADD COLUMN open_to_internship TINYINT(1) NOT NULL DEFAULT 0 AFTER linkedin_url;