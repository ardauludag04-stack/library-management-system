-- Library Management System query examples (MySQL 8.x)
-- These statements are examples only. Review UPDATE, INSERT, and DELETE effects before execution.
USE library_management_system;

-- Q01: List active books in title order.
SELECT book_id, title, isbn, publication_year, language_code
FROM Books
WHERE status = 'active'
ORDER BY title ASC;

-- Q02: Search titles by a keyword; change the pattern to search for another term.
SELECT book_id, title, publication_year
FROM Books
WHERE title LIKE '%SQL%'
ORDER BY publication_year DESC, title ASC;

-- Q03: Show each book with its publisher and primary category (INNER JOIN).
SELECT b.book_id, b.title, p.publisher_name, c.category_name
FROM Books AS b
INNER JOIN Publishers AS p ON p.publisher_id = b.publisher_id
INNER JOIN Categories AS c ON c.category_id = b.category_id
ORDER BY c.category_name, b.title;

-- Q04: List book titles with their authors through the N-N bridge table.
SELECT b.book_id, b.title, a.author_name, ba.author_order
FROM Books AS b
INNER JOIN BookAuthors AS ba ON ba.book_id = b.book_id
INNER JOIN Authors AS a ON a.author_id = ba.author_id
ORDER BY b.title, ba.author_order;

-- Q05: Show in-service copies of one title and derive current availability from open loans.
SELECT bc.copy_id, bc.barcode, bc.shelf_location,
       CASE WHEN l.loan_id IS NULL THEN 'available' ELSE 'on_loan' END AS availability
FROM BookCopies AS bc
LEFT JOIN Loans AS l
    ON l.copy_id = bc.copy_id AND l.status = 'open'
WHERE bc.book_id = 1
  AND bc.lifecycle_status = 'in_service'
ORDER BY bc.barcode;

-- Q06: Show one member's loan history with title and copy details (INNER JOIN).
SELECT m.membership_no, b.title, bc.barcode, l.checked_out_at, l.due_at,
       l.returned_at, l.status
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
INNER JOIN Books AS b ON b.book_id = bc.book_id
WHERE m.membership_no = 'MEM-0001'
ORDER BY l.checked_out_at DESC;

-- Q07: Find members who have never checked out a book (LEFT JOIN anti-join).
SELECT m.member_id, m.membership_no, m.first_name, m.last_name
FROM Members AS m
LEFT JOIN Loans AS l ON l.member_id = m.member_id
WHERE l.loan_id IS NULL
ORDER BY m.last_name, m.first_name;

-- Q08: List open loans whose due date has passed at query execution time.
SELECT l.loan_id, m.membership_no, b.title, l.due_at,
       TIMESTAMPDIFF(DAY, l.due_at, CURRENT_TIMESTAMP) AS days_past_due
FROM Loans AS l
INNER JOIN Members AS m ON m.member_id = l.member_id
INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
INNER JOIN Books AS b ON b.book_id = bc.book_id
WHERE l.status = 'open'
  AND l.due_at < CURRENT_TIMESTAMP
ORDER BY l.due_at ASC;

-- Q09: Count loans per member and return members with at least two loans (GROUP BY/HAVING).
SELECT m.member_id, m.membership_no, m.first_name, m.last_name,
       COUNT(l.loan_id) AS loan_count
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
GROUP BY m.member_id, m.membership_no, m.first_name, m.last_name
HAVING COUNT(l.loan_id) >= 2
ORDER BY loan_count DESC, m.last_name, m.first_name;

-- Q10: Count physical copies for every catalog title.
SELECT b.book_id, b.title, COUNT(bc.copy_id) AS copy_count
FROM Books AS b
LEFT JOIN BookCopies AS bc ON bc.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY copy_count DESC, b.title;

-- Q11: Find categories that contain at least four book titles (GROUP BY/HAVING).
SELECT c.category_id, c.category_name, COUNT(b.book_id) AS title_count
FROM Categories AS c
LEFT JOIN Books AS b ON b.category_id = c.category_id
GROUP BY c.category_id, c.category_name
HAVING COUNT(b.book_id) >= 4
ORDER BY title_count DESC, c.category_name;

-- Q12: Sum assessed fine amounts by member. Fine currency is inherited from the loan policy.
SELECT m.member_id, m.membership_no, m.first_name, m.last_name,
       SUM(f.assessed_amount) AS total_assessed_fines
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
INNER JOIN Fines AS f ON f.loan_id = l.loan_id
GROUP BY m.member_id, m.membership_no, m.first_name, m.last_name
ORDER BY total_assessed_fines DESC, m.membership_no;

-- Q13: Sum installment payments for each fine, including fines with no payments (LEFT JOIN).
SELECT f.fine_id, f.assessed_amount,
       COALESCE(SUM(fp.amount), 0.00) AS total_paid,
       f.assessed_amount - COALESCE(SUM(fp.amount), 0.00) AS remaining_balance
FROM Fines AS f
LEFT JOIN FinePayments AS fp ON fp.fine_id = f.fine_id
GROUP BY f.fine_id, f.assessed_amount
ORDER BY f.fine_id;

-- Q14: Calculate the average elapsed loan duration in days for returned loans (AVG).
SELECT AVG(TIMESTAMPDIFF(HOUR, checked_out_at, returned_at) / 24.0) AS avg_loan_days
FROM Loans
WHERE status = 'returned'
  AND returned_at IS NOT NULL;

-- Q15: Find books published after the average publication year (scalar subquery).
SELECT book_id, title, publication_year
FROM Books
WHERE publication_year > (
    SELECT AVG(publication_year)
    FROM Books
    WHERE publication_year IS NOT NULL
)
ORDER BY publication_year, title;

-- Q16: Find members who have at least one returned loan that was late (EXISTS subquery).
SELECT m.member_id, m.membership_no, m.first_name, m.last_name
FROM Members AS m
WHERE EXISTS (
    SELECT 1
    FROM Loans AS l
    WHERE l.member_id = m.member_id
      AND l.status = 'returned'
      AND l.returned_at > l.due_at
)
ORDER BY m.last_name, m.first_name;

-- Q17: Count reservations by their current state.
SELECT status, COUNT(*) AS reservation_count
FROM Reservations
GROUP BY status
ORDER BY reservation_count DESC, status;

-- Q18: Count checkouts recorded by each staff member, retaining staff with zero checkouts.
SELECT s.staff_id, s.first_name, s.last_name, r.role_name,
       COUNT(l.loan_id) AS checkout_count
FROM Staff AS s
INNER JOIN Roles AS r ON r.role_id = s.role_id
LEFT JOIN Loans AS l ON l.checked_out_by_staff_id = s.staff_id
GROUP BY s.staff_id, s.first_name, s.last_name, r.role_name
ORDER BY checkout_count DESC, s.last_name, s.first_name;

-- Q19: Count authors for every title, including a title with no author link (LEFT JOIN).
SELECT b.book_id, b.title, COUNT(ba.author_id) AS author_count
FROM Books AS b
LEFT JOIN BookAuthors AS ba ON ba.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY author_count DESC, b.title;

-- Q20: Return the latest version of every circulation policy (correlated subquery).
SELECT cp.policy_code, cp.version_no, cp.policy_name, cp.loan_period_days,
       cp.daily_fine_rate, cp.currency_code, cp.effective_from, cp.effective_to
FROM CirculationPolicies AS cp
WHERE cp.version_no = (
    SELECT MAX(cp2.version_no)
    FROM CirculationPolicies AS cp2
    WHERE cp2.policy_code = cp.policy_code
)
ORDER BY cp.policy_code;

-- Q21: List titles that currently have at least one open loan (correlated COUNT subquery).
SELECT b.book_id, b.title,
       (SELECT COUNT(*)
        FROM BookCopies AS bc
        INNER JOIN Loans AS l ON l.copy_id = bc.copy_id
        WHERE bc.book_id = b.book_id
          AND l.status = 'open') AS open_loan_count
FROM Books AS b
WHERE (SELECT COUNT(*)
       FROM BookCopies AS bc
       INNER JOIN Loans AS l ON l.copy_id = bc.copy_id
       WHERE bc.book_id = b.book_id
         AND l.status = 'open') > 0
ORDER BY open_loan_count DESC, b.title;

-- Q22: Update one in-service copy's shelf location; the barcode makes the target specific.
UPDATE BookCopies
SET shelf_location = 'D-03-03'
WHERE barcode = 'BC-0008'
  AND lifecycle_status = 'in_service';

-- Q23: Add a queued reservation only if the same member does not already have an active one.
INSERT INTO Reservations (member_id, book_id, placed_at, status)
SELECT m.member_id, b.book_id, CURRENT_TIMESTAMP, 'queued'
FROM Members AS m
INNER JOIN Books AS b ON b.isbn = '9781000000020'
WHERE m.membership_no = 'MEM-0015'
  AND NOT EXISTS (
      SELECT 1
      FROM Reservations AS r
      WHERE r.member_id = m.member_id
        AND r.book_id = b.book_id
        AND r.status IN ('queued', 'ready')
  );

-- Q24: Delete only cancelled/expired reservations older than one year (retention cleanup).
DELETE FROM Reservations
WHERE status IN ('cancelled', 'expired')
  AND placed_at < CURRENT_TIMESTAMP - INTERVAL 365 DAY;