# SQL Queries Guide

## 1. Overview

The SQL collection demonstrates catalog search, circulation reporting, reservation and fine summaries, and database-integrity checks for the Library Management System. It contains the project’s regular query examples and a separate set of implementation tests. The regular queries include read-only reports as well as a small number of statements that modify records. The test scripts inspect schema metadata and sample data, exercise joins and aggregations, and test selected constraints.

The scripts target MySQL 8.x. The main query and test files select `library_management_system`; the isolated constraint-test file selects `library_management_system_test`. Check the active Workbench connection and schema before running any statement that can change data.

## 2. Query Organization

The `Q` identifiers label the 24 examples in `database/04_queries.sql`, in source order. The `T` identifiers label the 11 checks in `database/05_test_queries.sql`, also in source order. These identifiers are retained below so a guide entry can be matched directly to its SQL comment.

The first 21 regular queries are `SELECT` statements. The remaining regular queries are an `UPDATE`, an `INSERT ... SELECT`, and a `DELETE`, respectively. The first nine tests are read-only `SELECT` checks. The last two tests use stored procedures and attempt inserts so the database can report whether the relevant constraint rejects them.

### SQL file roles

| File | Role and target |
|---|---|
| `database/01_create_database.sql` | Creates and selects the main `library_management_system` schema. |
| `database/02_create_tables.sql` | Creates the 14 main-schema tables and their keys and constraints. |
| `database/03_insert_data.sql` | Inserts the supplied sample rows into the main schema inside a transaction and commits them. It uses fixed IDs and is intended for a fresh schema. |
| `database/04_queries.sql` | Contains the Q01-Q24 report and data-change examples; it selects the main schema. |
| `database/05_test_queries.sql` | Contains T01-T11 and selects the main schema. T01-T09 are `SELECT` checks; T10-T11 use procedures and attempted inserts. |
| `database/06_read_only_tests.sql` | Contains the Q01-Q21 `SELECT` collection and selects the main schema. Its comments include a note about observed versus clean-seed Q01 row counts. |
| `database/07_read_only_validation.sql` | Despite its filename, creates `library_management_system_test` if needed and selects it; it is not a read-only validation script. |
| `database/08_constraint_tests.sql` | Provides preflight checks, isolated T10/T11 constraint tests, and post-test checks in `library_management_system_test`. |
| `database/09_create_test_database.sql` | Creates and selects the isolated test schema. |
| `database/10_create_test_tables.sql` | Creates the 14 tables in the isolated test schema; it does not load sample rows. |
| `database/11_insert_test_data.sql` | Contains an alternate T11 missing-copy foreign-key test, not a general test-data loader. |

### SQL constructs used

The regular query collection uses `INNER JOIN` and `LEFT JOIN`, including a left-join anti-join; `GROUP BY` and `HAVING`; `ORDER BY`; aggregate functions such as `COUNT`, `SUM`, and `AVG`; `CASE`; `COALESCE`; `CURRENT_TIMESTAMP`; and `TIMESTAMPDIFF`. It also uses scalar and correlated subqueries, `EXISTS`, and `NOT EXISTS`. Q22-Q24 demonstrate a targeted `UPDATE`, a conditional `INSERT ... SELECT`, and a retention-filtered `DELETE`, respectively. The constraint tests use stored procedures, condition handlers, attempted `INSERT` statements, and conditional cleanup `DELETE` statements.

## 3. Query Reference

The table below follows the titles and order in `database/04_queries.sql`. Table names refer to the project tables unless the metadata table `information_schema` is named explicitly.

| ID and title | SQL type | Main tables | Purpose and expected result or effect |
|---|---|---|---|
| **Q01 — List active books in title order.** | `SELECT` | `Books` | Returns the ID, title, ISBN, publication year, and language code for books whose status is `active`, sorted by title ascending. A clean load of `database/03_insert_data.sql` contains 20 active books, so this query returns 20 rows on that seed data. Eight active books were previously observed in Workbench against a different current database state. Results depend on the contents of `Books`. |
| **Q02 — Search titles by a keyword; change the pattern to search for another term.** | `SELECT` | `Books` | Finds titles matching the fixed pattern `%SQL%`, returning their ID, title, and publication year. Results are ordered by publication year descending and title ascending. |
| **Q03 — Show each book with its publisher and primary category (INNER JOIN).** | `SELECT` | `Books`, `Publishers`, `Categories` | Returns book titles with publisher and category names. Because both joins are inner joins, a book without a matching publisher or category is omitted. |
| **Q04 — List book titles with their authors through the N-N bridge table.** | `SELECT` | `Books`, `BookAuthors`, `Authors` | Returns title-author pairs and `author_order`, ordered by title and author order. Only books with an author association appear. |
| **Q05 — Show in-service copies of one title and derive current availability from open loans.** | `SELECT` | `BookCopies`, `Loans` | For `book_id = 1`, lists copies whose lifecycle status is `in_service`. A copy is labeled `on_loan` when an open loan is joined to it; otherwise it is labeled `available`. |
| **Q06 — Show one member's loan history with title and copy details (INNER JOIN).** | `SELECT` | `Members`, `Loans`, `BookCopies`, `Books` | Returns loan and copy details for membership number `MEM-0001`, newest checkout first. The inner joins mean only loans with matching member, copy, and book rows appear. |
| **Q07 — Find members who have never checked out a book (LEFT JOIN anti-join).** | `SELECT` | `Members`, `Loans` | Returns members for whom no loan row is found, ordered by last and first name. |
| **Q08 — List open loans whose due date has passed at query execution time.** | `SELECT` | `Loans`, `Members`, `BookCopies`, `Books` | Returns open loans with `due_at` earlier than the current timestamp and calculates elapsed days past due. The result changes as time and loan data change. |
| **Q09 — Count loans per member and return members with at least two loans (GROUP BY/HAVING).** | `SELECT` | `Members`, `Loans` | Groups loan rows by member and returns members with at least two loans, including their loan count. |
| **Q10 — Count physical copies for every catalog title.** | `SELECT` | `Books`, `BookCopies` | Returns every book and its copy count. The left join preserves books with no copy rows, for which the count is zero. |
| **Q11 — Find categories that contain at least four book titles (GROUP BY/HAVING).** | `SELECT` | `Categories`, `Books` | Returns categories with at least four associated books and their title counts. The left join includes categories in the grouping, but the `HAVING` threshold excludes those with fewer than four. |
| **Q12 — Sum assessed fine amounts by member. Fine currency is inherited from the loan policy.** | `SELECT` | `Members`, `Loans`, `Fines` | Sums assessed fine amounts for each member with a fine and sorts the totals descending. Members without a matching fine are omitted by the inner joins. |
| **Q13 — Sum installment payments for each fine, including fines with no payments (LEFT JOIN).** | `SELECT` | `Fines`, `FinePayments` | Returns each fine, amount assessed, total paid, and remaining balance. `COALESCE` makes the total paid zero when no payment rows exist. |
| **Q14 — Calculate the average elapsed loan duration in days for returned loans (AVG).** | `SELECT` | `Loans` | Returns one aggregate value: the average elapsed time between checkout and return, converted from hours to days. It includes returned loans with a non-NULL return timestamp. |
| **Q15 — Find books published after the average publication year (scalar subquery).** | `SELECT` | `Books` | Returns books whose publication year is greater than the average non-NULL publication year in the same table. |
| **Q16 — Find members who have at least one returned loan that was late (EXISTS subquery).** | `SELECT` | `Members`, `Loans` | Returns each member with at least one returned loan whose return timestamp is later than its due timestamp. |
| **Q17 — Count reservations by their current state.** | `SELECT` | `Reservations` | Returns one row per reservation status with the number of reservations in that state. |
| **Q18 — Count checkouts recorded by each staff member, retaining staff with zero checkouts.** | `SELECT` | `Staff`, `Roles`, `Loans` | Returns each staff member with a matching role and counts loans checked out by that staff ID. The left join preserves staff with no matching checkout rows, reported with a count of zero. |
| **Q19 — Count authors for every title, including a title with no author link (LEFT JOIN).** | `SELECT` | `Books`, `BookAuthors` | Returns every title and its linked-author count. Books without author associations remain in the result with a count of zero. |
| **Q20 — Return the latest version of every circulation policy (correlated subquery).** | `SELECT` | `CirculationPolicies` | Returns policy details for rows whose `version_no` equals the maximum version for that policy code. “Latest” here means greatest version number, not latest effective date. |
| **Q21 — List titles that currently have at least one open loan (correlated COUNT subquery).** | `SELECT` | `Books`, `BookCopies`, `Loans` | Returns books with at least one open loan on one of their copies, together with the open-loan count, sorted by that count descending. |
| **Q22 — Update one in-service copy's shelf location; the barcode makes the target specific.** | `UPDATE` | `BookCopies` | Sets `shelf_location` to `D-03-03` for the in-service copy with barcode `BC-0008`. It changes a row if that predicate matches; it does not save or restore the former location. |
| **Q23 — Add a queued reservation only if the same member does not already have an active one.** | `INSERT ... SELECT` | `Members`, `Books`, `Reservations` | Attempts to insert a queued reservation for membership number `MEM-0015` and ISBN `9781000000020`, using the current timestamp. The `NOT EXISTS` condition skips insertion if that member already has a reservation for that book in `queued` or `ready` status. It may insert zero rows if either reference is absent or the active reservation already exists. |
| **Q24 — Delete only cancelled/expired reservations older than one year (retention cleanup).** | `DELETE` | `Reservations` | Deletes reservation rows whose status is `cancelled` or `expired` and whose `placed_at` is more than 365 days before the current timestamp. No other statuses are targeted. |

## 4. Test Query Reference

The tests in `database/05_test_queries.sql` begin with read-only metadata and data checks. The constraint tests use procedures and attempted inserts; they are not read-only. For those tests, a `PASS` means the expected constraint rejected the attempted insert, not that a permanent test record was created.

| ID | What it checks | What successful execution means |
|---|---|---|
| **T01** | Counts the named project tables through `information_schema.tables`. | The result is `PASS` when all 14 expected tables are present in the selected schema. |
| **T02** | Counts distinct named project tables with a primary key through `information_schema.table_constraints`. | The result is `PASS` when all 14 project tables have a primary key. |
| **T03** | Lists foreign-key constraints and their referenced columns through `information_schema.key_column_usage`. | The result set should show the schema's foreign-key definitions; the query itself does not emit a `PASS`/`FAIL` assertion. The source comment states 18 expected constraints. |
| **T04** | Counts rows in `Books`, `Members`, `Authors`, `Categories`, `Publishers`, and `Loans`. | It returns one count row for each named table. The SQL does not compare those values with fixed thresholds, so compare them with the intended seed data rather than treating the query as a pass/fail assertion. |
| **T05** | Exercises the catalog inner joins between books, publishers, and categories. | It returns up to five matching books, ordered by book ID. Fewer than five rows can be returned if fewer matching rows exist. |
| **T06** | Exercises the copy-to-open-loan left join and derived availability label. | It returns up to ten copies with `available` or `on_loan` derived from matching open loan rows. |
| **T07** | Groups loans by member and selects members with at least two loans. | It should list the qualifying members. The SQL comment expects six members in the supplied sample set. |
| **T08** | Counts the members meeting the same two-or-more-loans rule as the preceding test. | Its result is `PASS` when that count is exactly six; otherwise it is `FAIL`. |
| **T09** | Checks the metadata for the loan foreign keys to `Members` and `BookCopies`. | Its result is `PASS` when both expected loan foreign-key references are present. |
| **T10** | Attempts to insert a second member with the email read from `Members.member_id = 1`. | Its procedure reports `PASS` when MySQL raises duplicate-key error 1062, as expected from the email `UNIQUE` constraint. The referenced member must exist and have a non-NULL email for this to test duplicate-email rejection. |
| **T11** | Attempts to insert an open loan referencing `copy_id = 999999`. | Its procedure reports `PASS` when MySQL raises foreign-key error 1452 for the missing copy. The member, circulation policy, and staff references must also exist so another missing reference does not produce the same error first. |

## 5. Execution Instructions

### Regular queries

1. Start MySQL Server and connect to the intended server instance in MySQL Workbench.
2. Initialize the main database, if it has not already been initialized, by running `database/01_create_database.sql`, `database/02_create_tables.sql`, and `database/03_insert_data.sql` in that order. The seed script uses fixed identifiers and is intended for an empty schema; do not rerun it over already loaded data.
3. Open `database/04_queries.sql` and confirm that its `USE` statement selects `library_management_system`.
4. Run read-only statements individually or use `database/06_read_only_tests.sql` for the Q-only read-only collection. Review the result grid and any filters before running a data-modifying statement.
5. Run a data-modifying statement by itself only after reviewing its target rows and intended effect. The full query file is ordered and includes write statements after the reports, so do not execute the whole file as a batch when only read-only results are needed.

In Workbench, open a script using **File → Open SQL Script**, select the intended connection, and use the execute-selection/current-statement control for an individual query or the execute-script control for a reviewed script. A `USE` statement changes the active schema for subsequent statements in that connection. Check it before execution.

### Validation tests

The first nine tests in `database/05_test_queries.sql` are read-only and select `library_management_system`. Its final two tests create and drop stored procedures and attempt inserts against that same main schema. Do not run those constraint-test blocks against the main schema when protecting its data is the priority.

For isolated constraint testing, the project provides `database/08_constraint_tests.sql`, which selects `library_management_system_test` and contains preflight checks, the two constraint-test blocks, and post-test cleanup checks. The test schema can be created with `database/09_create_test_database.sql` followed by `database/10_create_test_tables.sql`. There is no general seed-data loader for this schema, so first ensure the reference rows required by the preflight checks are present. In Workbench, run and inspect the preflight `SELECT` statements first; proceed only when they all return `PASS`. Then execute the test blocks in order and review the post-test checks. The file explicitly instructs users not to run it all at once.

The procedure scripts contain `DELIMITER` directives. Execute them as a script in a Workbench SQL editor that recognizes those directives, rather than selecting only part of a procedure definition. Do not remove the procedure-existence precondition by dropping an existing routine without review.

## 6. Important Notes

### Data-changing statements and repeat runs

- The update assigns a fixed shelf location to a row selected by barcode and lifecycle status. Repeating it leaves the same assigned value if the same row still matches, but does not recover the previous shelf location.
- The reservation insert is guarded against an already queued or ready reservation for the same member and book. A successful first run can create a persistent reservation; the source does not wrap the insert in a transaction or remove it afterward. A later run can insert again if the earlier reservation no longer has either guarded status.
- The cleanup statement permanently deletes matching old cancelled or expired reservations when it succeeds. The source does not provide an undo or rollback step.
- The constraint-test procedures attempt inserts and contain a conditional `DELETE` fallback only if the expected constraint rejection did not occur. That branch reports `FAIL`; it is explicit cleanup logic, not an automatic transaction rollback. The procedures are dropped after the calls in the source scripts.
- In `database/05_test_queries.sql`, the constraint-test blocks start by dropping a procedure if a routine of that name already exists. Review that behavior before running the file. The isolated script checks that the procedure names are free and does not drop an existing routine for the user.

### Schema targeting and recorded outcomes

The regular query file selects the main schema. The main test file also selects the main schema. Only the isolated constraint-test script scopes its checks and test procedures to `library_management_system_test`. The separate test-schema setup creates tables but does not load general sample data; the required reference records must be available before its constraint tests can pass their preconditions. The similarly named `database/11_insert_test_data.sql` is an alternate missing-copy constraint test, not a general seed loader.

The project README records successful Workbench results for the read-only regular queries and all 11 tests; it also records that the shelf-location update succeeded and was restored, and that the reservation insert reported `reservation_id = 5`. The README says the database state after that reservation insert was not rechecked. It records Safe Update Mode error 1175 for the cleanup query, so that attempt is not a successful execution.

## 7. Limitations

The following limitations are visible in the SQL itself:

- Several reports use fixed input values: a title keyword, a book ID, a membership number, an ISBN/member pair, status values, and a retention interval. They are examples, not parameterized routines.
- The overdue report uses `CURRENT_TIMESTAMP`, so its rows and day counts vary with execution time.
- The reservation insert uses a `NOT EXISTS` check for current `queued` and `ready` rows. The statement does not include an explicit transaction or a separate uniqueness rule for that active-reservation condition.
- The retention cleanup filters on reservation status and placement time rather than naming a primary-key target. The README records a Safe Update Mode error when this statement was run in Workbench.
- The test queries do not all assert success in the same way: some return raw metadata or counts for manual inspection, while others emit `PASS`/`FAIL`. In particular, the foreign-key listing and sample-row counts are informational queries, not standalone assertions.
- The isolated constraint tests depend on prepared reference rows, an absent `copy_id` of `999999`, available procedure names, and clean temporary-row baselines. The test-schema setup scripts alone do not supply all of those data preconditions.
