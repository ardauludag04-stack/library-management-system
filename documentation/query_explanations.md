# SQL Query Explanations — Library Management System

The examples below target the schema in `database/02_create_tables.sql` and sample data in `database/03_insert_data.sql`. Query IDs match `database/04_queries.sql`. `UPDATE`, `INSERT`, and `DELETE` are examples only; review their filters and effects before running them.

## Q01 — List active books

**Purpose:** Retrieve active catalog titles and sort them alphabetically.

**Expected result:** One row per active book, showing its identifier, title, ISBN, publication year, and language. Results are ordered by title.

**Tables used:** `Books`.

```sql
SELECT book_id, title, isbn, publication_year, language_code
FROM Books
WHERE status = 'active'
ORDER BY title ASC;
```

## Q02 — Search titles by keyword

**Purpose:** Find titles containing the text `SQL`.

**Expected result:** Matching titles with publication years, newest first, then title. With the supplied seed data, this includes the SQL-related titles.

**Tables used:** `Books`.

```sql
SELECT book_id, title, publication_year
FROM Books
WHERE title LIKE '%SQL%'
ORDER BY publication_year DESC, title ASC;
```

## Q03 — Join titles to publishers and categories

**Purpose:** Display catalog titles with their publisher and primary category using `INNER JOIN`.

**Expected result:** One row per book that has both a publisher and category; the sample data supplies both for every title.

**Tables used:** `Books`, `Publishers`, `Categories`.

```sql
SELECT b.book_id, b.title, p.publisher_name, c.category_name
FROM Books AS b
INNER JOIN Publishers AS p ON p.publisher_id = b.publisher_id
INNER JOIN Categories AS c ON c.category_id = b.category_id
ORDER BY c.category_name, b.title;
```

## Q04 — Show authors for each title

**Purpose:** Traverse `BookAuthors` to resolve the many-to-many relationship between books and authors.

**Expected result:** One row per book-author association, in each title's author order. Books with multiple authors appear in multiple rows.

**Tables used:** `Books`, `BookAuthors`, `Authors`.

```sql
SELECT b.book_id, b.title, a.author_name, ba.author_order
FROM Books AS b
INNER JOIN BookAuthors AS ba ON ba.book_id = b.book_id
INNER JOIN Authors AS a ON a.author_id = ba.author_id
ORDER BY b.title, ba.author_order;
```

## Q05 — Derive physical-copy availability

**Purpose:** Show in-service copies of book 1 and use a `LEFT JOIN` to detect whether each copy has an open loan.

**Expected result:** One row per in-service copy of book 1 with `available` or `on_loan`. Availability is derived; it is not stored as a duplicate copy status.

**Tables used:** `BookCopies`, `Loans`.

```sql
SELECT bc.copy_id, bc.barcode, bc.shelf_location,
       CASE WHEN l.loan_id IS NULL THEN 'available' ELSE 'on_loan' END AS availability
FROM BookCopies AS bc
LEFT JOIN Loans AS l
    ON l.copy_id = bc.copy_id AND l.status = 'open'
WHERE bc.book_id = 1
  AND bc.lifecycle_status = 'in_service'
ORDER BY bc.barcode;
```

## Q06 — Show a member's loan history

**Purpose:** Retrieve titles and copy identifiers borrowed by membership number `MEM-0001`.

**Expected result:** One row per loan for that member, newest checkout first. In the sample data, the member has historical and open loan records.

**Tables used:** `Members`, `Loans`, `BookCopies`, `Books`.

```sql
SELECT m.membership_no, b.title, bc.barcode, l.checked_out_at, l.due_at,
       l.returned_at, l.status
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
INNER JOIN Books AS b ON b.book_id = bc.book_id
WHERE m.membership_no = 'MEM-0001'
ORDER BY l.checked_out_at DESC;
```

## Q07 — Find members without loans

**Purpose:** Use a `LEFT JOIN` anti-join to find members with no loan record.

**Expected result:** One row per member who has never borrowed a copy; the seed data includes at least one such member.

**Tables used:** `Members`, `Loans`.

```sql
SELECT m.member_id, m.membership_no, m.first_name, m.last_name
FROM Members AS m
LEFT JOIN Loans AS l ON l.member_id = m.member_id
WHERE l.loan_id IS NULL
ORDER BY m.last_name, m.first_name;
```

## Q08 — Find overdue open loans

**Purpose:** Identify open loans whose due date has passed at execution time.

**Expected result:** One row per overdue open loan, including the number of full days past due. The result changes with the current date and time.

**Tables used:** `Loans`, `Members`, `BookCopies`, `Books`.

```sql
SELECT l.loan_id, m.membership_no, b.title, l.due_at,
       TIMESTAMPDIFF(DAY, l.due_at, CURRENT_TIMESTAMP) AS days_past_due
FROM Loans AS l
INNER JOIN Members AS m ON m.member_id = l.member_id
INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
INNER JOIN Books AS b ON b.book_id = bc.book_id
WHERE l.status = 'open'
  AND l.due_at < CURRENT_TIMESTAMP
ORDER BY l.due_at ASC;
```

## Q09 — Count loans by member with HAVING

**Purpose:** Count each member's loans and filter aggregate groups with `HAVING`.

**Expected result:** One row per member with at least two loan records, ordered from highest loan count to lowest.

**Tables used:** `Members`, `Loans`.

```sql
SELECT m.member_id, m.membership_no, m.first_name, m.last_name,
       COUNT(l.loan_id) AS loan_count
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
GROUP BY m.member_id, m.membership_no, m.first_name, m.last_name
HAVING COUNT(l.loan_id) >= 2
ORDER BY loan_count DESC, m.last_name, m.first_name;
```

## Q10 — Count physical copies per title

**Purpose:** Count registered physical copies for each catalog title.

**Expected result:** One row per book. Titles with multiple copies have a higher `copy_count`; titles with no copies remain visible with a count of zero.

**Tables used:** `Books`, `BookCopies`.

```sql
SELECT b.book_id, b.title, COUNT(bc.copy_id) AS copy_count
FROM Books AS b
LEFT JOIN BookCopies AS bc ON bc.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY copy_count DESC, b.title;
```

## Q11 — Filter categories by title count

**Purpose:** Count titles per category and return categories containing at least four titles.

**Expected result:** One row per qualifying category. The supplied seed data assigns four titles to each of its five categories.

**Tables used:** `Categories`, `Books`.

```sql
SELECT c.category_id, c.category_name, COUNT(b.book_id) AS title_count
FROM Categories AS c
LEFT JOIN Books AS b ON b.category_id = c.category_id
GROUP BY c.category_id, c.category_name
HAVING COUNT(b.book_id) >= 4
ORDER BY title_count DESC, c.category_name;
```

## Q12 — Sum assessed fines by member

**Purpose:** Calculate the sum of assessed fine amounts for each member.

**Expected result:** One row per member who has at least one fine, sorted by total assessed amount. In the seed data, the assessed totals are TRY 4.00, TRY 4.00, and TRY 6.00 for the affected members.

**Tables used:** `Members`, `Loans`, `Fines`.

```sql
SELECT m.member_id, m.membership_no, m.first_name, m.last_name,
       SUM(f.assessed_amount) AS total_assessed_fines
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
INNER JOIN Fines AS f ON f.loan_id = l.loan_id
GROUP BY m.member_id, m.membership_no, m.first_name, m.last_name
ORDER BY total_assessed_fines DESC, m.membership_no;
```

## Q13 — Sum fine payments and calculate balances

**Purpose:** Aggregate payment installments and calculate the remaining balance for every fine.

**Expected result:** One row per fine, including fines with no payments. Seed fine 1 is partially paid, fine 2 is fully paid, and fine 3 has no payment.

**Tables used:** `Fines`, `FinePayments`.

```sql
SELECT f.fine_id, f.assessed_amount,
       COALESCE(SUM(fp.amount), 0.00) AS total_paid,
       f.assessed_amount - COALESCE(SUM(fp.amount), 0.00) AS remaining_balance
FROM Fines AS f
LEFT JOIN FinePayments AS fp ON fp.fine_id = f.fine_id
GROUP BY f.fine_id, f.assessed_amount
ORDER BY f.fine_id;
```

## Q14 — Calculate average loan duration

**Purpose:** Use `AVG` to calculate mean elapsed days for returned loans.

**Expected result:** One scalar average, expressed in days with fractional precision. Open and lost loans are excluded.

**Tables used:** `Loans`.

```sql
SELECT AVG(TIMESTAMPDIFF(HOUR, checked_out_at, returned_at) / 24.0) AS avg_loan_days
FROM Loans
WHERE status = 'returned'
  AND returned_at IS NOT NULL;
```

## Q15 — Compare publication years to the average

**Purpose:** Use a scalar subquery to find books newer than the catalog's average publication year.

**Expected result:** One row per book whose publication year is greater than the average of non-null publication years.

**Tables used:** `Books`.

```sql
SELECT book_id, title, publication_year
FROM Books
WHERE publication_year > (
    SELECT AVG(publication_year)
    FROM Books
    WHERE publication_year IS NOT NULL
)
ORDER BY publication_year, title;
```

## Q16 — Find members with late returns

**Purpose:** Use a correlated `EXISTS` subquery to test whether a member has any returned loan after its due date.

**Expected result:** One row per member with at least one late return. The seed data includes three such members.

**Tables used:** `Members`, `Loans`.

```sql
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
```

## Q17 — Count reservations by state

**Purpose:** Summarize reservations using `GROUP BY` over their current state.

**Expected result:** One row per state present in the data, with its reservation count.

**Tables used:** `Reservations`.

```sql
SELECT status, COUNT(*) AS reservation_count
FROM Reservations
GROUP BY status
ORDER BY reservation_count DESC, status;
```

## Q18 — Count checkouts by staff member

**Purpose:** Count loans recorded at checkout by each staff member while retaining staff with no checkout records.

**Expected result:** One row per staff member, including role name and checkout count.

**Tables used:** `Staff`, `Roles`, `Loans`.

```sql
SELECT s.staff_id, s.first_name, s.last_name, r.role_name,
       COUNT(l.loan_id) AS checkout_count
FROM Staff AS s
INNER JOIN Roles AS r ON r.role_id = s.role_id
LEFT JOIN Loans AS l ON l.checked_out_by_staff_id = s.staff_id
GROUP BY s.staff_id, s.first_name, s.last_name, r.role_name
ORDER BY checkout_count DESC, s.last_name, s.first_name;
```

## Q19 — Count authors per title

**Purpose:** Count linked authors for each title using a `LEFT JOIN`.

**Expected result:** One row per book, including books that have no author association (count zero).

**Tables used:** `Books`, `BookAuthors`.

```sql
SELECT b.book_id, b.title, COUNT(ba.author_id) AS author_count
FROM Books AS b
LEFT JOIN BookAuthors AS ba ON ba.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY author_count DESC, b.title;
```

## Q20 — Select the latest policy version

**Purpose:** Use a correlated `MAX` subquery to return the greatest version number for each policy code.

**Expected result:** One row per policy family. The seed data returns the latest `STANDARD` policy version.

**Tables used:** `CirculationPolicies`.

```sql
SELECT cp.policy_code, cp.version_no, cp.policy_name, cp.loan_period_days,
       cp.daily_fine_rate, cp.currency_code, cp.effective_from, cp.effective_to
FROM CirculationPolicies AS cp
WHERE cp.version_no = (
    SELECT MAX(cp2.version_no)
    FROM CirculationPolicies AS cp2
    WHERE cp2.policy_code = cp.policy_code
)
ORDER BY cp.policy_code;
```

## Q21 — Find titles with open loans

**Purpose:** Use a correlated count subquery to return titles that currently have one or more open loans.

**Expected result:** One row per title with active circulation, together with its open-loan count.

**Tables used:** `Books`, `BookCopies`, `Loans`.

```sql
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
```

## Q22 — Update a copy's shelf location

**Purpose:** Change the location of one identified in-service copy.

**Expected result:** The row for barcode `BC-0008` is updated to shelf `D-03-03`; no other copy is affected. Review the barcode and execute only if this change is intended.

**Tables used:** `BookCopies`.

```sql
UPDATE BookCopies
SET shelf_location = 'D-03-03'
WHERE barcode = 'BC-0008'
  AND lifecycle_status = 'in_service';
```

## Q23 — Insert a reservation if one does not already exist

**Purpose:** Create a queued reservation for member `MEM-0015` and ISBN `9781000000020`, unless that member already has a queued or ready reservation for the title.

**Expected result:** One reservation row is inserted when both records exist and no active duplicate exists; otherwise zero rows are inserted. The `NOT EXISTS` condition makes the example safer to repeat.

**Tables used:** `Reservations`, `Members`, `Books`.

```sql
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
```

## Q24 — Delete stale inactive reservations

**Purpose:** Remove cancelled or expired reservations older than the one-year retention window.

**Expected result:** Deletes only rows meeting both the inactive-state and age conditions. The supplied sample data has no such old reservation at its seed date, so this normally deletes zero rows. Review retention requirements before running.

**Tables used:** `Reservations`.

```sql
DELETE FROM Reservations
WHERE status IN ('cancelled', 'expired')
  AND placed_at < CURRENT_TIMESTAMP - INTERVAL 365 DAY;
```