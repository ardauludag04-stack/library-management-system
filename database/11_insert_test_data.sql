USE library_management_system_test;

-- Ön kontrol: diğer FK başvuruları mevcut, copy_id 999999 yok,
-- Loans.copy_id -> BookCopies.copy_id FK'si mevcut ve etkin.
SELECT
    'T11 prerequisites and target FK' AS check_name,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM library_management_system_test.Members
            WHERE member_id = 1
        )
        AND EXISTS (
            SELECT 1
            FROM library_management_system_test.CirculationPolicies
            WHERE policy_id = 1
        )
        AND EXISTS (
            SELECT 1
            FROM library_management_system_test.Staff
            WHERE staff_id = 1
        )
        AND NOT EXISTS (
            SELECT 1
            FROM library_management_system_test.BookCopies
            WHERE copy_id = 999999
        )
        AND EXISTS (
            SELECT 1
            FROM information_schema.key_column_usage
            WHERE constraint_schema = 'library_management_system_test'
              AND table_name = 'Loans'
              AND column_name = 'copy_id'
              AND referenced_table_name = 'BookCopies'
              AND referenced_column_name = 'copy_id'
        )
        AND @@SESSION.foreign_key_checks = 1
        THEN 'PASS'
        ELSE 'STOP'
    END AS result;

-- Ön kontrol: yordam adı boşta olmalı.
SELECT
    'T11 procedure name availability' AS check_name,
    CASE
        WHEN NOT EXISTS (
            SELECT 1
            FROM information_schema.routines
            WHERE routine_schema = 'library_management_system_test'
              AND routine_name = 'test_missing_copy_loan_rejected'
              AND routine_type = 'PROCEDURE'
        ) THEN 'PASS'
        ELSE 'STOP'
    END AS result;

-- Ön kontrol: önceki denemeden copy_id 999999 ile ödünç kaydı kalmamış olmalı.
SELECT
    'T11 temporary loan baseline' AS check_name,
    CASE
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'STOP'
    END AS result
FROM library_management_system_test.Loans
WHERE copy_id = 999999;


-- T11: Beklenen sonuç PASS; olmayan kopya FK nedeniyle reddedilir.
-- Yalnızca tüm ön kontroller PASS verdiyse çalıştırın.
DELIMITER $$

CREATE PROCEDURE library_management_system_test.test_missing_copy_loan_rejected()
BEGIN
    DECLARE v_fk_rejected BOOLEAN DEFAULT FALSE;
    DECLARE v_test_loan_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR 1452 SET v_fk_rejected = TRUE;

    INSERT INTO library_management_system_test.Loans
        (member_id, copy_id, policy_id, checked_out_by_staff_id,
         checked_out_at, due_at, renewal_count, status)
    VALUES
        (1, 999999, 1, 1, '2026-11-18 09:00:00', '2026-12-02 23:59:00', 0, 'open');

    SET v_test_loan_id = LAST_INSERT_ID();

    IF v_fk_rejected THEN
        SELECT 'T11 missing-copy loan rejected by FK' AS test_name, 'PASS' AS result;
    ELSE
        DELETE FROM library_management_system_test.Loans
        WHERE loan_id = v_test_loan_id;

        SELECT 'T11 missing-copy loan rejected by FK' AS test_name, 'FAIL' AS result;
    END IF;
END$$

DELIMITER ;

CALL library_management_system_test.test_missing_copy_loan_rejected();

DROP PROCEDURE library_management_system_test.test_missing_copy_loan_rejected;


-- Son kontroller: her iki sonuç da PASS olmalı.
SELECT
    'T11 procedure cleanup' AS check_name,
    CASE
        WHEN NOT EXISTS (
            SELECT 1
            FROM information_schema.routines
            WHERE routine_schema = 'library_management_system_test'
              AND routine_name = 'test_missing_copy_loan_rejected'
              AND routine_type = 'PROCEDURE'
        ) THEN 'PASS'
        ELSE 'FAIL'
    END AS result;

SELECT
    'T11 temporary loan cleanup' AS check_name,
    CASE
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS result
FROM library_management_system_test.Loans
WHERE copy_id = 999999;