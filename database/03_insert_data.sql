-- Sample data for every table. Execute after 01_create_database.sql and 02_create_tables.sql.
-- The sample monetary values use TRY as the policy currency. These INSERT statements use fixed IDs
-- for readable FK references and are intended to be loaded once into an empty project database.
USE library_management_system;
SET NAMES utf8mb4;
START TRANSACTION;

INSERT INTO Roles (role_id, role_name, description) VALUES
(1, 'Administrator', 'Manages catalog, members, staff, and system settings.'),
(2, 'Librarian', 'Manages circulation, reservations, and fines.'),
(3, 'Assistant', 'Performs permitted front-desk circulation tasks.');

INSERT INTO Staff (staff_id, staff_no, first_name, last_name, email, role_id, status) VALUES
(1, 'STF-001', 'Aylin', 'Demir', 'aylin.demir@library.example', 1, 'active'),
(2, 'STF-002', 'Mert', 'Yılmaz', 'mert.yilmaz@library.example', 2, 'active'),
(3, 'STF-003', 'Selin', 'Kaya', 'selin.kaya@library.example', 3, 'active');

INSERT INTO Members
(member_id, membership_no, first_name, last_name, email, phone, address_line, city, joined_on, expires_on, status)
VALUES
(1, 'MEM-0001', 'Deniz', 'Arslan', 'deniz.arslan@example.test', '+90-532-000-0001', 'Atatürk Caddesi 12', 'İstanbul', '2024-01-10', '2027-01-10', 'active'),
(2, 'MEM-0002', 'Ece', 'Yıldız', 'ece.yildiz@example.test', '+90-532-000-0002', 'Cumhuriyet Sokak 8', 'Ankara', '2024-02-12', '2027-02-12', 'active'),
(3, 'MEM-0003', 'Can', 'Öztürk', 'can.ozturk@example.test', '+90-532-000-0003', 'Lale Caddesi 4', 'İzmir', '2024-03-15', '2027-03-15', 'active'),
(4, 'MEM-0004', 'Elif', 'Şahin', 'elif.sahin@example.test', '+90-532-000-0004', 'Barış Mahallesi 21', 'Bursa', '2024-04-18', '2027-04-18', 'active'),
(5, 'MEM-0005', 'Bora', 'Aydın', 'bora.aydin@example.test', '+90-532-000-0005', 'Güneş Sokak 3', 'Antalya', '2024-05-20', '2027-05-20', 'active'),
(6, 'MEM-0006', 'Zeynep', 'Çelik', 'zeynep.celik@example.test', '+90-532-000-0006', 'İnönü Caddesi 19', 'Eskişehir', '2024-06-22', '2027-06-22', 'active'),
(7, 'MEM-0007', 'Emre', 'Koç', 'emre.koc@example.test', '+90-532-000-0007', 'Papatya Sokak 6', 'İstanbul', '2024-07-24', '2027-07-24', 'active'),
(8, 'MEM-0008', 'Mina', 'Kurt', 'mina.kurt@example.test', '+90-532-000-0008', 'Deniz Caddesi 10', 'İzmir', '2024-08-26', '2027-08-26', 'active'),
(9, 'MEM-0009', 'Kerem', 'Aslan', 'kerem.aslan@example.test', '+90-532-000-0009', 'Çınar Sokak 15', 'Ankara', '2024-09-28', '2027-09-28', 'active'),
(10, 'MEM-0010', 'Ada', 'Polat', 'ada.polat@example.test', '+90-532-000-0010', 'Kültür Mahallesi 7', 'Bursa', '2024-10-30', '2027-10-30', 'active'),
(11, 'MEM-0011', 'Arda', 'Güneş', 'arda.gunes@example.test', '+90-532-000-0011', 'Mavi Sokak 2', 'Antalya', '2024-11-02', '2027-11-02', 'active'),
(12, 'MEM-0012', 'İrem', 'Aksoy', 'irem.aksoy@example.test', '+90-532-000-0012', 'Yıldırım Caddesi 31', 'İstanbul', '2024-11-05', '2027-11-05', 'active'),
(13, 'MEM-0013', 'Kaan', 'Eren', 'kaan.eren@example.test', '+90-532-000-0013', 'Meşe Sokak 9', 'Eskişehir', '2024-11-08', '2027-11-08', 'active'),
(14, 'MEM-0014', 'Duru', 'Taş', 'duru.tas@example.test', '+90-532-000-0014', 'Yenişehir Caddesi 14', 'İzmir', '2024-11-11', '2027-11-11', 'active'),
(15, 'MEM-0015', 'Eren', 'Bulut', 'eren.bulut@example.test', '+90-532-000-0015', 'Gül Sokak 18', 'Ankara', '2024-11-14', '2027-11-14', 'active');

INSERT INTO Categories (category_id, category_name, description, parent_category_id) VALUES
(1, 'Literature', 'Fiction, novels, poetry, and literary works.', NULL),
(2, 'Science', 'Natural sciences and popular science.', NULL),
(3, 'History', 'Historical studies and reference works.', NULL),
(4, 'Computing', 'Computers, programming, and information systems.', NULL),
(5, 'Children', 'Books intended primarily for young readers.', NULL);

INSERT INTO Publishers (publisher_id, publisher_name, city, country_code) VALUES
(1, 'North Star Press', 'Istanbul', 'TR'),
(2, 'Blue Harbor Publishing', 'Ankara', 'TR'),
(3, 'Cedar House', 'Izmir', 'TR'),
(4, 'Open Page Books', 'Bursa', 'TR'),
(5, 'Bright Path Press', 'Antalya', 'TR');

INSERT INTO Authors (author_id, author_name, birth_date) VALUES
(1, 'Mira Sel', '1978-04-12'),
(2, 'Jonas Reed', '1982-09-23'),
(3, 'Leyla Demir', '1970-02-05'),
(4, 'Owen Hart', '1985-06-17'),
(5, 'Suna Akın', '1990-11-08'),
(6, 'Ravi Sen', '1975-01-30'),
(7, 'Nora Wells', '1988-03-14'),
(8, 'Tomas Vale', '1969-12-02'),
(9, 'Ada Rowan', '1984-07-19'),
(10, 'Emil Frost', '1992-05-26');

-- At least 20 bibliographic title records.
INSERT INTO Books
(book_id, isbn, title, edition, publication_year, language_code, description, publisher_id, category_id, status)
VALUES
(1, '9781000000001', 'The Silent Library', '1st', 2019, 'en', 'A novel about memory and a small town library.', 1, 1, 'active'),
(2, '9781000000002', 'Journey to Mars', '1st', 2021, 'en', 'An accessible introduction to planetary exploration.', 2, 2, 'active'),
(3, '9781000000003', 'Ottoman Chronicles', '2nd', 2018, 'tr', 'A survey of social life across several centuries.', 3, 3, 'active'),
(4, '9781000000004', 'Practical SQL', '3rd', 2023, 'en', 'Relational database concepts and query examples.', 4, 4, 'active'),
(5, '9781000000005', 'The Paper Dragon', '1st', 2020, 'en', 'An illustrated adventure for young readers.', 5, 5, 'active'),
(6, '9781000000006', 'Deep Ocean', '1st', 2017, 'en', 'Marine ecosystems and ocean exploration.', 1, 2, 'active'),
(7, '9781000000007', 'Anatolian Tales', '1st', 2016, 'tr', 'Folktales collected from across Anatolia.', 2, 1, 'active'),
(8, '9781000000008', 'World History Atlas', '2nd', 2022, 'en', 'Maps and timelines for world history.', 3, 3, 'active'),
(9, '9781000000009', 'Data Modeling Basics', '1st', 2024, 'en', 'A guide to entities, keys, and normalization.', 4, 4, 'active'),
(10, '9781000000010', 'Moon Garden', '1st', 2021, 'en', 'A gentle story about a night garden.', 5, 5, 'active'),
(11, '9781000000011', 'The Last Bookmark', '1st', 2015, 'en', 'A literary mystery centered on a rare book.', 3, 1, 'active'),
(12, '9781000000012', 'Stars and Science', '1st', 2020, 'en', 'Observing the night sky and understanding stars.', 4, 2, 'active'),
(13, '9781000000013', 'The Silk Road', '1st', 2014, 'en', 'Trade, travel, and exchange across Asia.', 5, 3, 'active'),
(14, '9781000000014', 'Database Design with MySQL', '2nd', 2025, 'en', 'Relational design principles using MySQL examples.', 1, 4, 'active'),
(15, '9781000000015', 'The Blue Kite', '1st', 2018, 'en', 'A friendship story for young readers.', 2, 5, 'active'),
(16, '9781000000016', 'Forest Ecology', '1st', 2019, 'en', 'An introduction to forest habitats and biodiversity.', 3, 2, 'active'),
(17, '9781000000017', 'City of Stories', '1st', 2022, 'tr', 'Interconnected stories set in a coastal city.', 4, 1, 'active'),
(18, '9781000000018', 'Ancient Civilizations', '1st', 2017, 'en', 'A comparative history of early civilizations.', 5, 3, 'active'),
(19, '9781000000019', 'SQL Queries in Practice', '1st', 2024, 'en', 'Practical SQL patterns for data retrieval.', 1, 4, 'active'),
(20, '9781000000020', 'The Secret Lighthouse', '1st', 2023, 'en', 'A coastal adventure for young readers.', 2, 5, 'active');

-- The bridge rows demonstrate the many-to-many relationship; author_order is unique per title.
INSERT INTO BookAuthors (book_id, author_id, author_order) VALUES
(1, 1, 1), (2, 2, 1), (3, 3, 1), (4, 4, 1), (5, 5, 1),
(6, 6, 1), (7, 7, 1), (8, 8, 1), (9, 9, 1), (10, 10, 1),
(11, 1, 1), (12, 2, 1), (13, 3, 1), (14, 4, 1), (15, 5, 1),
(16, 6, 1), (17, 7, 1), (18, 8, 1), (19, 9, 1), (20, 10, 1),
(4, 9, 2), (8, 3, 2), (14, 2, 2), (18, 10, 2);

-- 25 physical copies: two copies each for titles 1-5 and one each for titles 6-20.
INSERT INTO BookCopies (copy_id, book_id, barcode, acquired_on, shelf_location, lifecycle_status) VALUES
(1, 1, 'BC-0001', '2020-02-01', 'A-01-01', 'in_service'),
(2, 1, 'BC-0002', '2021-03-12', 'A-01-02', 'in_service'),
(3, 2, 'BC-0003', '2021-06-15', 'B-02-01', 'in_service'),
(4, 2, 'BC-0004', '2022-01-10', 'B-02-02', 'in_service'),
(5, 3, 'BC-0005', '2019-08-20', 'C-01-01', 'in_service'),
(6, 3, 'BC-0006', '2020-09-05', 'C-01-02', 'in_service'),
(7, 4, 'BC-0007', '2023-04-10', 'D-03-01', 'in_service'),
(8, 4, 'BC-0008', '2024-02-18', 'D-03-02', 'in_service'),
(9, 5, 'BC-0009', '2020-05-22', 'E-01-01', 'in_service'),
(10, 5, 'BC-0010', '2021-07-30', 'E-01-02', 'in_service'),
(11, 6, 'BC-0011', '2018-01-15', 'B-03-01', 'in_service'),
(12, 7, 'BC-0012', '2017-04-12', 'A-02-01', 'in_service'),
(13, 8, 'BC-0013', '2022-06-03', 'C-02-01', 'in_service'),
(14, 9, 'BC-0014', '2024-03-01', 'D-01-01', 'in_service'),
(15, 10, 'BC-0015', '2021-11-11', 'E-02-01', 'in_service'),
(16, 11, 'BC-0016', '2016-08-19', 'A-03-01', 'in_service'),
(17, 12, 'BC-0017', '2021-10-10', 'B-01-01', 'in_service'),
(18, 13, 'BC-0018', '2015-09-09', 'C-03-01', 'in_service'),
(19, 14, 'BC-0019', '2025-01-15', 'D-02-01', 'in_service'),
(20, 15, 'BC-0020', '2019-07-21', 'E-03-01', 'in_service'),
(21, 16, 'BC-0021', '2020-04-03', 'B-03-02', 'in_service'),
(22, 17, 'BC-0022', '2022-08-14', 'A-03-02', 'in_service'),
(23, 18, 'BC-0023', '2018-12-01', 'C-02-02', 'in_service'),
(24, 19, 'BC-0024', '2024-05-05', 'D-02-02', 'in_service'),
(25, 20, 'BC-0025', '2023-09-17', 'E-03-02', 'in_service');

INSERT INTO CirculationPolicies
(policy_id, policy_code, version_no, policy_name, loan_period_days, max_renewals, max_reservations, daily_fine_rate, currency_code, effective_from, effective_to)
VALUES
(1, 'STANDARD', 1, 'Standard circulation 2025', 14, 2, 3, 1.00, 'TRY', '2024-01-01', '2025-12-31'),
(2, 'STANDARD', 2, 'Standard circulation 2026', 14, 2, 3, 1.50, 'TRY', '2026-01-01', NULL);

-- At least 20 loans: first 14 are returned history; final 6 are currently open.
-- Policy 1 applies to 2025 checkouts; policy 2 applies to 2026 checkouts.
INSERT INTO Loans
(loan_id, member_id, copy_id, policy_id, checked_out_by_staff_id, returned_to_staff_id, checked_out_at, due_at, returned_at, renewal_count, status)
VALUES
(1, 1, 1, 1, 2, 2, '2025-01-01 10:00:00', '2025-01-15 23:59:00', '2025-01-14 16:30:00', 0, 'returned'),
(2, 2, 3, 1, 2, 3, '2025-01-02 11:00:00', '2025-01-16 23:59:00', '2025-01-20 12:15:00', 0, 'returned'),
(3, 3, 5, 1, 3, 2, '2025-01-03 09:30:00', '2025-01-17 23:59:00', '2025-01-17 15:00:00', 0, 'returned'),
(4, 4, 7, 1, 2, 2, '2025-02-01 10:10:00', '2025-02-15 23:59:00', '2025-02-19 13:20:00', 0, 'returned'),
(5, 5, 9, 1, 3, 3, '2025-02-02 14:00:00', '2025-02-16 23:59:00', '2025-02-16 17:45:00', 0, 'returned'),
(6, 6, 11, 1, 2, 2, '2025-03-01 09:00:00', '2025-03-15 23:59:00', '2025-03-21 11:05:00', 1, 'returned'),
(7, 7, 12, 1, 3, 2, '2025-04-01 12:00:00', '2025-04-15 23:59:00', '2025-04-14 10:25:00', 0, 'returned'),
(8, 8, 13, 1, 2, 3, '2025-05-01 10:30:00', '2025-05-15 23:59:00', '2025-05-15 16:00:00', 0, 'returned'),
(9, 9, 14, 1, 3, 2, '2025-06-01 11:15:00', '2025-06-15 23:59:00', '2025-06-15 14:00:00', 0, 'returned'),
(10, 10, 15, 1, 2, 2, '2025-07-01 09:45:00', '2025-07-15 23:59:00', '2025-07-15 17:00:00', 0, 'returned'),
(11, 11, 16, 1, 3, 3, '2025-08-01 13:00:00', '2025-08-15 23:59:00', '2025-08-14 11:30:00', 0, 'returned'),
(12, 12, 17, 1, 2, 2, '2025-09-01 10:20:00', '2025-09-15 23:59:00', '2025-09-15 15:10:00', 0, 'returned'),
(13, 13, 18, 1, 3, 2, '2025-10-01 09:50:00', '2025-10-15 23:59:00', '2025-10-15 12:40:00', 0, 'returned'),
(14, 14, 19, 1, 2, 3, '2025-11-01 14:15:00', '2025-11-15 23:59:00', '2025-11-15 16:20:00', 0, 'returned'),
(15, 1, 20, 2, 3, NULL, '2026-11-01 10:00:00', '2026-11-15 23:59:00', NULL, 0, 'open'),
(16, 2, 16, 2, 2, NULL, '2026-11-03 11:00:00', '2026-11-17 23:59:00', NULL, 0, 'open'),
(17, 3, 17, 2, 3, NULL, '2026-11-05 09:30:00', '2026-11-19 23:59:00', NULL, 0, 'open'),
(18, 4, 18, 2, 2, NULL, '2026-11-07 13:00:00', '2026-11-21 23:59:00', NULL, 0, 'open'),
(19, 5, 19, 2, 3, NULL, '2026-11-09 14:10:00', '2026-11-23 23:59:00', NULL, 0, 'open'),
(20, 6, 15, 2, 2, NULL, '2026-11-11 10:40:00', '2026-11-25 23:59:00', NULL, 0, 'open');

-- Queue, ready-for-pickup, cancelled, and fulfilled reservation examples.
INSERT INTO Reservations
(reservation_id, member_id, book_id, placed_at, status, allocated_copy_id, expires_at, fulfilled_at, cancelled_at)
VALUES
(1, 1, 1, '2026-11-12 10:00:00', 'queued', NULL, NULL, NULL, NULL),
(2, 2, 20, '2026-11-13 11:30:00', 'ready', 25, '2026-11-25 18:00:00', NULL, NULL),
(3, 3, 3, '2026-11-14 09:15:00', 'cancelled', NULL, NULL, NULL, '2026-11-15 10:00:00'),
(4, 4, 4, '2025-10-18 12:00:00', 'fulfilled', 7, '2025-10-25 18:00:00', '2025-10-20 14:00:00', NULL);

-- Late-return fines use the policy version attached to each loan; payment state is derived.
INSERT INTO Fines (fine_id, loan_id, assessed_amount, assessed_at, waived_at, waiver_reason) VALUES
(1, 2, 4.00, '2025-01-20 12:16:00', NULL, NULL),
(2, 4, 4.00, '2025-02-19 13:21:00', NULL, NULL),
(3, 6, 6.00, '2025-03-21 11:06:00', NULL, NULL);

INSERT INTO FinePayments
(payment_id, fine_id, received_by_staff_id, paid_at, amount, payment_method, reference_code)
VALUES
(1, 1, 2, '2025-01-20 12:30:00', 2.00, 'cash', 'RCPT-2025-0001'),
(2, 2, 3, '2025-02-19 13:40:00', 4.00, 'card', 'RCPT-2025-0002');

COMMIT;
