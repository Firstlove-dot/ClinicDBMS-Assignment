-- clinic_booking_system.sql
-- Relational Database Schema: Clinic Booking System
-- Author: Daniel Nduva Musembi
-- Date: 2025-09-21
-- MySQL InnoDB, utf8mb4

-- =======================================================
-- STEP 1: Create and select database
-- =======================================================
DROP DATABASE IF EXISTS clinic_booking;
CREATE DATABASE clinic_booking
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE clinic_booking;

-- =======================================================
-- STEP 2: Users table
-- Stores login details and roles
-- =======================================================
CREATE TABLE users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(64) NOT NULL UNIQUE,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('patient','professional','admin') NOT NULL DEFAULT 'patient',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_login TIMESTAMP NULL
) ENGINE=InnoDB;

-- =======================================================
-- STEP 3: Patients table
-- One-to-one with users
-- =======================================================
CREATE TABLE patients (
  patient_id INT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  national_id VARCHAR(50) UNIQUE,
  phone VARCHAR(30),
  date_of_birth DATE,
  gender ENUM('male','female','other') NULL,
  address TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_patient_user
    FOREIGN KEY (patient_id) REFERENCES users(user_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =======================================================
-- STEP 4: Professionals table
-- One-to-one with users
-- =======================================================
CREATE TABLE professionals (
  professional_id INT PRIMARY KEY,
  title VARCHAR(20),
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  license_number VARCHAR(100) UNIQUE,
  phone VARCHAR(30),
  bio TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_professional_user
    FOREIGN KEY (professional_id) REFERENCES users(user_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =======================================================
-- STEP 5: Specialties table
-- =======================================================
CREATE TABLE specialties (
  specialty_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT
) ENGINE=InnoDB;

-- Many-to-Many: Professionals <-> Specialties
CREATE TABLE professional_specialties (
  professional_id INT NOT NULL,
  specialty_id INT NOT NULL,
  PRIMARY KEY (professional_id, specialty_id),
  CONSTRAINT fk_ps_professional FOREIGN KEY (professional_id)
    REFERENCES professionals(professional_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ps_specialty FOREIGN KEY (specialty_id)
    REFERENCES specialties(specialty_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =======================================================
-- STEP 6: Clinics table
-- =======================================================
CREATE TABLE clinics (
  clinic_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  code VARCHAR(50) NOT NULL UNIQUE,
  address TEXT,
  county VARCHAR(100),
  phone VARCHAR(30),
  email VARCHAR(255),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Many-to-Many: Professionals <-> Clinics
CREATE TABLE clinic_professionals (
  clinic_id INT NOT NULL,
  professional_id INT NOT NULL,
  employment_type ENUM('permanent','locum','contract') DEFAULT 'locum',
  hourly_rate DECIMAL(10,2) NULL,
  PRIMARY KEY (clinic_id, professional_id),
  CONSTRAINT fk_cp_clinic FOREIGN KEY (clinic_id)
    REFERENCES clinics(clinic_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_cp_professional FOREIGN KEY (professional_id)
    REFERENCES professionals(professional_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =======================================================
-- STEP 7: Services table
-- =======================================================
CREATE TABLE services (
  service_id INT AUTO_INCREMENT PRIMARY KEY,
  clinic_id INT NOT NULL,
  name VARCHAR(150) NOT NULL,
  description TEXT,
  price DECIMAL(10,2) NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_service_clinic FOREIGN KEY (clinic_id)
    REFERENCES clinics(clinic_id) ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE (clinic_id, name)
) ENGINE=InnoDB;

-- =======================================================
-- STEP 8: Appointments table
-- One-to-Many: Patient -> Appointments
-- One-to-Many: Professional -> Appointments
-- =======================================================
CREATE TABLE appointments (
  appointment_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  professional_id INT NOT NULL,
  clinic_id INT NOT NULL,
  service_id INT NULL,
  appointment_date DATE NOT NULL,
  appointment_start_time TIME NOT NULL,
  appointment_end_time TIME NOT NULL,
  status ENUM('requested','confirmed','completed','cancelled','no_show') NOT NULL DEFAULT 'requested',
  notes TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_app_patient FOREIGN KEY (patient_id)
    REFERENCES patients(patient_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_app_professional FOREIGN KEY (professional_id)
    REFERENCES professionals(professional_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_app_clinic FOREIGN KEY (clinic_id)
    REFERENCES clinics(clinic_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_app_service FOREIGN KEY (service_id)
    REFERENCES services(service_id) ON DELETE SET NULL ON UPDATE CASCADE,
  UNIQUE KEY ux_prof_datetime (professional_id, appointment_date, appointment_start_time, appointment_end_time)
) ENGINE=InnoDB;

-- =======================================================
-- STEP 9: Professional availability table
-- =======================================================
CREATE TABLE professional_availability (
  availability_id INT AUTO_INCREMENT PRIMARY KEY,
  professional_id INT NOT NULL,
  clinic_id INT NULL,
  available_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  notes TEXT,
  CONSTRAINT fk_pa_professional FOREIGN KEY (professional_id)
    REFERENCES professionals(professional_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_pa_clinic FOREIGN KEY (clinic_id)
    REFERENCES clinics(clinic_id) ON DELETE SET NULL ON UPDATE CASCADE,
  CHECK (start_time < end_time)
) ENGINE=InnoDB;

-- =======================================================
-- STEP 10: Payments table
-- One-to-One with appointments
-- =======================================================
CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT NOT NULL UNIQUE,
  amount DECIMAL(10,2) NOT NULL,
  currency VARCHAR(10) NOT NULL DEFAULT 'KES',
  payment_method ENUM('mpesa','card','cash','wallet') NOT NULL DEFAULT 'mpesa',
  paid_at TIMESTAMP NULL,
  status ENUM('pending','completed','failed','refunded') NOT NULL DEFAULT 'pending',
  CONSTRAINT fk_payment_appointment FOREIGN KEY (appointment_id)
    REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =======================================================
-- STEP 11: Reviews table
-- =======================================================
CREATE TABLE reviews (
  review_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT NULL,
  patient_id INT NOT NULL,
  professional_id INT NULL,
  clinic_id INT NULL,
  rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rev_appointment FOREIGN KEY (appointment_id)
    REFERENCES appointments(appointment_id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_rev_patient FOREIGN KEY (patient_id)
    REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_rev_professional FOREIGN KEY (professional_id)
    REFERENCES professionals(professional_id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_rev_clinic FOREIGN KEY (clinic_id)
    REFERENCES clinics(clinic_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =======================================================
-- STEP 12: Indexes
-- =======================================================
CREATE INDEX idx_appointments_patient ON appointments (patient_id);
CREATE INDEX idx_appointments_professional ON appointments (professional_id);
CREATE INDEX idx_appointments_clinic_date ON appointments (clinic_id, appointment_date);

-- =======================================================
-- STEP 13: Sample Data Inserts
-- =======================================================

-- Admin user
INSERT INTO users (username, email, password_hash, role)
VALUES ('admin_user', 'admin@example.com', 'hashed_password_here', 'admin');

-- Patient
INSERT INTO users (username, email, password_hash, role)
VALUES ('john_doe', 'john.doe@example.com', 'hashed_password_here', 'patient');
INSERT INTO patients (patient_id, first_name, last_name, national_id, phone, date_of_birth, gender, address)
VALUES (LAST_INSERT_ID(), 'John', 'Doe', 'P12345678', '+254700111222', '1990-05-15', 'male', 'Nairobi, Kenya');

-- Professional
INSERT INTO users (username, email, password_hash, role)
VALUES ('dr_smith', 'dr.smith@example.com', 'hashed_password_here', 'professional');
INSERT INTO professionals (professional_id, title, first_name, last_name, license_number, phone, bio)
VALUES (LAST_INSERT_ID(), 'Dr', 'Jane', 'Smith', 'LIC98765', '+254711222333', 'General practitioner with 10 years of experience');

-- Specialty and link
INSERT INTO specialties (name, description)
VALUES ('General Practice', 'Primary healthcare services');
INSERT INTO professional_specialties (professional_id, specialty_id)
VALUES ((SELECT professional_id FROM professionals WHERE last_name='Smith'),
        (SELECT specialty_id FROM specialties WHERE name='General Practice'));

-- Clinic and assign professional
INSERT INTO clinics (name, code, address, county, phone, email)
VALUES ('Nairobi Family Clinic', 'NFC001', 'Moi Avenue, Nairobi', 'Nairobi', '+254799888777', 'info@nfc.co.ke');
INSERT INTO clinic_professionals (clinic_id, professional_id, employment_type, hourly_rate)
VALUES ((SELECT clinic_id FROM clinics WHERE code='NFC001'),
        (SELECT professional_id FROM professionals WHERE last_name='Smith'),
        'locum', 2500.00);

-- Service
INSERT INTO services (clinic_id, name, description, price)
VALUES ((SELECT clinic_id FROM clinics WHERE code='NFC001'),
        'Consultation', 'General health consultation', 1500.00);

-- Appointment
INSERT INTO appointments (patient_id, professional_id, clinic_id, service_id, appointment_date, appointment_start_time, appointment_end_time, status, notes)
VALUES (
  (SELECT patient_id FROM patients WHERE last_name='Doe'),
  (SELECT professional_id FROM professionals WHERE last_name='Smith'),
  (SELECT clinic_id FROM clinics WHERE code='NFC001'),
  (SELECT service_id FROM services WHERE name='Consultation'),
  '2025-09-25', '10:00:00', '10:30:00', 'confirmed', 'First-time consultation'
);

-- Payment
INSERT INTO payments (appointment_id, amount, currency, payment_method, paid_at, status)
VALUES (
  (SELECT appointment_id FROM appointments WHERE notes='First-time consultation'),
  1500.00, 'KES', 'mpesa', NOW(), 'completed'
);

-- Review
INSERT INTO reviews (appointment_id, patient_id, professional_id, clinic_id, rating, comment)
VALUES (
  (SELECT appointment_id FROM appointments WHERE notes='First-time consultation'),
  (SELECT patient_id FROM patients WHERE last_name='Doe'),
  (SELECT professional_id FROM professionals WHERE last_name='Smith'),
  (SELECT clinic_id FROM clinics WHERE code='NFC001'),
  5, 'Excellent consultation, very professional and caring'
);

-- End of schema
