-- Library Management System implementation checks (MySQL 8.0.16+).
-- Run only after 01_create_database.sql, 02_create_tables.sql, and 03_insert_data.sql.
-- This script checks metadata/data, runs read-only JOIN/aggregation checks, and uses
-- handled test inserts that clean themselves up if a required constraint is missing.
USE library_management_system;

-- T01: Confirm that all 14 expected tables exist.
SELECT COUNT(*) AS existing_table_count,
       CASE WHEN COUNT(*) = 14 THEN 'PASS' ELSE 'FAIL' END AS result
FROM information_schema.tables
WHERE table_schema = DATABASE()
  AND table_name IN (
      'Members', 'Books', 'Authors', 'Categories', 'Publishers', 'BookAuthors',
      'BookCopies', 'Staff', 'Roles', 'CirculationPolicies', 'Loans',
      'Reservations', 'Fines', 'FinePayments'
  );

-- T02: Confirm that every project table has a primary key (expected: 14).
SELECT COUNT(DISTINCT table_name) AS tables_with_primary_key,
       CASE WHEN COUNT(DISTINCT table_name) = 14 THEN 'PASS' ELSE 'FAIL' END AS result
FROM information_schema.table_constraints
WHERE constraint_schema = DATABASE()
  AND constraint_type = 'PRIMARY KEY'
  AND table_name IN (
      'Members', 'Books', 'Authors', 'Categories', 'Publishers', 'BookAuthors',
      'BookCopies', 'Staff', 'Roles', 'CirculationPolicies', 'Loans',
      'Reservations', 'Fines', 'FinePayments'
  );

-- T03: List all foreign-key constraints and their referenced columns (expected: 18 constraints).
SELECT table_name, constraint_name, column_name,
       referenced_table_name, referenced_column_name
FROM information_schema.key_column_usage
WHERE constraint_schema = DATABASE()
  AND referenced_table_name IS NOT NULL
ORDER BY table_name, constraint_name, ordinal_position;

-- T04: Count the supplied sample records required by the project brief.
SELECT 'Books' AS table_name, COUNT(*) AS row_count FROM Books
UNION ALL SELECT 'Members', COUNT(*) FROM Members
UNION ALL SELECT 'Authors', COUNT(*) FROM Authors
UNION ALL SELECT 'Categories', COUNT(*) FROM Categories
UNION ALL SELECT 'Publishers', COUNT(*) FROM Publishers
UNION ALL SELECT 'Loans', COUNT(*) FROM Loans
ORDER BY table_name;

-- T05: Exercise the catalog INNER JOIN used to display publisher and category names.
SELECT b.book_id, b.title, p.publisher_name, c.category_name
FROM Books AS b
INNER JOIN Publishers AS p ON p.publisher_id = b.publisher_id
INNER JOIN Categories AS c ON c.category_id = b.category_id
ORDER BY b.book_id
LIMIT 5;

-- T06: Exercise the copy/loan LEFT JOIN; availability is derived from open loans.
SELECT bc.copy_id, bc.barcode,
       CASE WHEN l.loan_id IS NULL THEN 'available' ELSE 'on_loan' END AS availability
FROM BookCopies AS bc
LEFT JOIN Loans AS l ON l.copy_id = bc.copy_id AND l.status = 'open'
ORDER BY bc.copy_id
LIMIT 10;

-- T07: GROUP BY/HAVING should return members with two or more loans (six in the sample set).
SELECT m.member_id, m.membership_no, COUNT(l.loan_id) AS loan_count
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
GROUP BY m.member_id, m.membership_no
HAVING COUNT(l.loan_id) >= 2
ORDER BY m.member_id;

-- T08: Scalar assertion for the expected number of members returned by T07.
SELECT COUNT(*) AS members_with_at_least_two_loans,
       CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END AS result
FROM (
    SELECT m.member_id
    FROM Members AS m
    INNER JOIN Loans AS l ON l.member_id = m.member_id
    GROUP BY m.member_id
    HAVING COUNT(l.loan_id) >= 2
) AS grouped_loan_counts;

-- T09: Check that FK metadata includes the loan-to-copy and loan-to-member relationships.
SELECT COUNT(*) AS expected_loan_foreign_keys,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS result
FROM information_schema.key_column_usage
WHERE constraint_schema = DATABASE()
  AND table_name = 'Loans'
  AND referenced_table_name IN ('Members', 'BookCopies')
  AND ((column_name = 'member_id' AND referenced_table_name = 'Members')
    OR (column_name = 'copy_id' AND referenced_table_name = 'BookCopies'));

-- T10: Attempt to assign an existing member's email to a second member.
-- A correct UNIQUE constraint raises error 1062, which is caught and reported as PASS.
DROP PROCEDURE IF EXISTS test_duplicate_member_email;
DELIMITER $$
CREATE PROCEDURE test_duplicate_member_email()
BEGIN
    DECLARE v_email VARCHAR(254);
    DECLARE v_membership_no VARCHAR(20);
    DECLARE v_duplicate_rejected BOOLEAN DEFAULT FALSE;
    DECLARE CONTINUE HANDLER FOR 1062 SET v_duplicate_rejected = TRUE;

    SELECT email INTO v_email FROM Members WHERE member_id = 1;
    SET v_membership_no = CONCAT('T', LEFT(REPLACE(UUID(), '-', ''), 19));

    INSERT INTO Members
        (membership_no, first_name, last_name, email, joined_on, status)
    VALUES
        (v_membership_no, 'Unique Test', 'Member', v_email, CURRENT_DATE, 'active');

    IF v_duplicate_rejected THEN
        SELECT 'T10 duplicate email rejection' AS test_name, 'PASS' AS result;
    ELSE
        DELETE FROM Members WHERE membership_no = v_membership_no;
        SELECT 'T10 duplicate email rejection' AS test_name, 'FAIL' AS result;
    END IF;
END$$
DELIMITER ;
CALL test_duplicate_member_email();
DROP PROCEDURE IF EXISTS test_duplicate_member_email;

-- T11: Attempt to create an open loan for a physical copy that does not exist.
-- The missing copy FK must raise error 1452. If it does not, the test row is deleted.
DROP PROCEDURE IF EXISTS test_missing_copy_loan_rejected;
DELIMITER $$
CREATE PROCEDURE test_missing_copy_loan_rejected()
BEGIN
    DECLARE v_fk_rejected BOOLEAN DEFAULT FALSE;
    DECLARE v_test_loan_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR 1452 SET v_fk_rejected = TRUE;

    INSERT INTO Loans
        (member_id, copy_id, policy_id, checked_out_by_staff_id,
         checked_out_at, due_at, renewal_count, status)
    VALUES
        (1, 999999, 1, 1, '2026-11-18 09:00:00', '2026-12-02 23:59:00', 0, 'open');

    SET v_test_loan_id = LAST_INSERT_ID();

    IF v_fk_rejected THEN
        SELECT 'T11 missing-copy loan rejected by FK' AS test_name, 'PASS' AS result;
    ELSE
        DELETE FROM Loans WHERE loan_id = v_test_loan_id;
        SELECT 'T11 missing-copy loan rejected by FK' AS test_name, 'FAIL' AS result;
    END IF;
END$$
DELIMITER ;
CALL test_missing_copy_loan_rejected();
DROP PROCEDURE IF EXISTS test_missing_copy_loan_rejected;