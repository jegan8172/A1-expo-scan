-- A1 Expo Leads - MySQL 8 schema
CREATE DATABASE IF NOT EXISTS a1_expo_leads CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE a1_expo_leads;

CREATE TABLE IF NOT EXISTS users (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin','staff') NOT NULL DEFAULT 'staff',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS expos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  city VARCHAR(120) NULL,
  start_date DATE NULL,
  end_date DATE NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS leads (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  expo_id INT UNSIGNED NULL,
  company_name VARCHAR(200) NULL,
  contact_person VARCHAR(150) NULL,
  designation VARCHAR(120) NULL,
  phone VARCHAR(60) NULL,
  alt_phone VARCHAR(60) NULL,
  email VARCHAR(190) NULL,
  website VARCHAR(255) NULL,
  company_address TEXT NULL,
  city VARCHAR(120) NULL,
  industry VARCHAR(150) NULL,
  product_interest VARCHAR(255) NULL,
  rating ENUM('hot','warm','cold') NULL,
  notes TEXT NULL,
  source ENUM('qr','card','manual') NOT NULL DEFAULT 'manual',
  raw_text TEXT NULL,              -- original QR payload / OCR text, for checking later
  captured_by INT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_leads_expo FOREIGN KEY (expo_id) REFERENCES expos(id) ON DELETE SET NULL,
  CONSTRAINT fk_leads_user FOREIGN KEY (captured_by) REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_leads_expo (expo_id),
  INDEX idx_leads_industry (industry),
  INDEX idx_leads_created (created_at),
  INDEX idx_leads_phone (phone),
  INDEX idx_leads_email (email)
) ENGINE=InnoDB;
