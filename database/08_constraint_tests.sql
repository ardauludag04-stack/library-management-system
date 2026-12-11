USE library_management_system_test;

-- SAFETY: Run only the preflight SELECT statements below first. Continue to the
-- test blocks only if every check says PASS. Do not run the entire file at once.
-- These checks are scoped to library_management_system_test by DATABASE().

-- T10 prerequisite: member 1 exists and has a non-NULL email for the duplicate test.
SELECT 'T10 reference member/email' AS check_name,
       CASE WHEN COUNT(*) = 1 AND MAX(email IS NOT NULL) = 1 THEN 'PASS' ELSE 'STOP' END AS result
FROM Members
WHERE member_id = 1;

-- T11 prerequisites: all non-copy references exist and copy 999999 is absent.
SELECT 'T11 reference records / missing copy' AS check_name,
       CASE WHEN EXISTS (SELECT 1 FROM Members WHERE member_id = 1)
              AND EXISTS (SELECT 1 FROM CirculationPolicies WHERE policy_id = 1)
              AND EXISTS (SELECT 1 FROM Staff WHERE staff_id = 1)
              AND NOT EXISTS (SELECT 1 FROM BookCopies WHERE copy_id = 999999)
            THEN 'PASS' ELSE 'STOP' END AS result;

-- Do not proceed if either procedure name already exists in this test schema.
SELECT 'T10/T11 procedure name availability' AS check_name,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'STOP' END AS result
FROM information_schema.routines
WHERE routine_schema = DATABASE()
  AND routine_name IN ('test_duplicate_member_email', 'test_missing_copy_loan_rejected');

-- Baseline checks make post-test cleanup verifiable in this isolated seed database.
SELECT 'T10 temporary member baseline' AS check_name,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'STOP' END AS result
FROM Members
WHERE first_name = 'Unique Test' AND last_name = 'Member';

SELECT 'T11 temporary loan baseline' AS check_name,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'STOP' END AS result
FROM Loans
WHERE copy_id = 999999;

-- T10: Duplicate member email test. Expected: PASS; duplicate email is rejected with 1062.
-- Run this block only after all preflight checks pass and test_duplicate_member_email is absent.

-- Original T10 procedure logic follows; the initial destructive DROP IF EXISTS was omitted.
-- A correct UNIQUE constraint raises error 1062, which is caught and reported as PASS.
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
DROP PROCEDURE test_duplicate_member_email;

-- T11: Missing-copy foreign-key test. Expected: PASS; FK rejects the loan with 1452.
-- Run this block only after T10 cleanup and after all preflight checks pass.
-- Original T11 procedure logic follows; the initial destructive DROP IF EXISTS was omitted.
-- The missing copy FK must raise error 1452. If it does not, the test row is deleted.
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
DROP PROCEDURE test_missing_copy_loan_rejected;
-- Post-test checks: each result should be PASS (zero leftover rows/routines).
SELECT 'T10 temporary member cleanup' AS check_name,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM Members
WHERE first_name = 'Unique Test' AND last_name = 'Member';

SELECT 'T11 temporary loan cleanup' AS check_name,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM Loans
WHERE copy_id = 999999;

SELECT 'T10/T11 procedure cleanup' AS check_name,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS result
FROM information_schema.routines
WHERE routine_schema = DATABASE()
  AND routine_name IN ('test_duplicate_member_email', 'test_missing_copy_loan_rejected');