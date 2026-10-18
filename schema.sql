-- Database Initialization for Hostel Management System

CREATE DATABASE IF NOT EXISTS hostelmanagement;
USE hostelmanagement;

-- 1. Users Table
CREATE TABLE IF NOT EXISTS users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(100) NOT NULL,
    role VARCHAR(20) NOT NULL
);

-- 2. Rooms Table
CREATE TABLE IF NOT EXISTS rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    room_number VARCHAR(10) NOT NULL UNIQUE,
    capacity INT NOT NULL,
    status VARCHAR(20) DEFAULT 'available'
);

-- 3. Students Table
CREATE TABLE IF NOT EXISTS students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    room_id INT DEFAULT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE SET NULL
);

-- 4. Complaints Table
CREATE TABLE IF NOT EXISTS complaints (
    complaint_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    description TEXT NOT NULL,
    status VARCHAR(20) DEFAULT 'open',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE
);

-- 5. Fees Table
CREATE TABLE IF NOT EXISTS fees (
    fee_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    total_fee DOUBLE DEFAULT 5000.00,
    paid_amount DOUBLE DEFAULT 0.00,
    status VARCHAR(20) DEFAULT 'Unpaid',
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE
);

-- --- Seed Default Data ---

-- Seed default users (admin, warden, student)
INSERT IGNORE INTO users (user_id, username, password, role) VALUES 
(1, 'admin', 'admin', 'admin'),
(2, 'warden', 'warden', 'warden'),
(3, 'student', 'student', 'student');

-- Seed default student details
INSERT IGNORE INTO students (student_id, user_id, name, room_id) VALUES 
(1, 3, 'John Doe', NULL);

-- Seed default fee for the student
INSERT IGNORE INTO fees (student_id, total_fee, paid_amount, status) VALUES 
(1, 5000.00, 0.00, 'Unpaid');

-- Seed default rooms
INSERT IGNORE INTO rooms (room_number, capacity, status) VALUES 
('101', 2, 'available'),
('102', 2, 'available'),
('103', 4, 'available'),
('104', 1, 'available');
