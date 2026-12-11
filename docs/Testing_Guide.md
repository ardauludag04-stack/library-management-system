# Testing Guide

## 1. Testing Overview

The project’s database tests check that the schema objects and constraints are present, that sample data supports the expected joins and aggregates, and that selected integrity constraints reject invalid records. These are SQL checks rather than an application test suite. The read-only Flask demo's automated and live database checks are summarized in [Web Demo Verification](#8-web-demo-verification).

The main test script combines read-only metadata and data checks with two stored-procedure tests that attempt inserts. Separate scripts provide an isolated schema for the constraint tests. The SQL test scripts are described as written and were not executed for this guide. The Flask demo's separate automated checks and actual local verification are recorded in [Web Demo Verification](#8-web-demo-verification).

## 2. Test Environment

The main project schema is `library_management_system`. The isolated schema is `library_management_system_test`, created by `database/09_create_test_database.sql`. `database/10_create_test_tables.sql` selects that schema and defines the project’s 14 tables and their constraints there. It is a separate schema on the MySQL server, so tests that select it do not write to the main schema.

The test schema does not have a general sample-data loader. The project README explicitly says not to use `database/03_insert_data.sql` for this purpose because that script selects the main schema. Before running isolated constraint tests, the needed reference records must already exist in the test schema. The preflight checks require member 1 with a non-NULL email, policy 1, staff 1, and no copy 999999, as well as free procedure names and empty temporary-record baselines.

The scripts target different schemas:

| File | Schema selected or addressed | Role |
|---|---|---|
| `database/05_test_queries.sql` | `library_management_system` | Contains all tests; its first nine are read-only, while its final two create procedures and attempt data-changing inserts. |
| `database/08_constraint_tests.sql` | `library_management_system_test` | Provides preflight checks, isolated UNIQUE and FOREIGN KEY rejection tests, and post-test cleanup checks. It says to run preflight checks first and not to execute the whole file at once. |
| `database/09_create_test_database.sql` | Creates and selects `library_management_system_test` | Creates the isolated test schema if it does not exist. |
| `database/10_create_test_tables.sql` | `library_management_system_test` | Creates the 14-table test schema. It does not insert general seed data. |
| `database/11_insert_test_data.sql` | `library_management_system_test` | Despite its filename, it is an alternate missing-copy FOREIGN KEY test with preflight and post-test checks, not a general seed-data loader. |

## 3. Test Cases

The cases below follow the order and intent of the comments in `database/05_test_queries.sql`. “Successful outcome” describes the result expected by the test SQL; informational queries that do not emit a pass/fail value are identified as such.

| Test ID and name | What is being tested | Relevant tables and constraints | Expected successful outcome |
|---|---|---|---|
| **T01 — Confirm that all 14 expected tables exist.** | Counts the named project tables in the active schema’s metadata. | `information_schema.tables`; the 14 project tables are named in the query. | Returns `PASS` when the count is 14; otherwise returns `FAIL`. |
| **T02 — Confirm that every project table has a primary key.** | Counts distinct project tables with a primary-key constraint. | `information_schema.table_constraints`; primary keys on the 14 project tables. | Returns `PASS` when all 14 named tables have a primary key; otherwise returns `FAIL`. |
| **T03 — List all foreign-key constraints and their referenced columns.** | Lists the foreign-key definitions visible in the active schema. | `information_schema.key_column_usage`; project foreign keys and referenced columns. | Returns the metadata rows for review. The SQL comment expects 18 constraints, but this query does not itself emit a `PASS`/`FAIL` assertion. |
| **T04 — Count the supplied sample records required by the project brief.** | Counts rows in six selected sample-data tables. | `Books`, `Members`, `Authors`, `Categories`, `Publishers`, `Loans`. | Returns one row count for each table. The SQL does not assert fixed expected counts, so the results must be compared with the intended seed data. |
| **T05 — Exercise the catalog INNER JOIN used to display publisher and category names.** | Checks that book, publisher, and category rows can be joined for the report. | `Books`, `Publishers`, `Categories`; inner joins on publisher and category IDs. | Returns up to five matching books ordered by book ID. It has no explicit pass/fail column. |
| **T06 — Exercise the copy/loan LEFT JOIN; availability is derived from open loans.** | Checks copy rows and whether each has a matching open loan. | `BookCopies`, `Loans`; left join on copy ID with loan status `open`. | Returns up to ten copies labeled `available` or `on_loan`. It has no explicit pass/fail column. |
| **T07 — GROUP BY/HAVING should return members with two or more loans.** | Groups loans by member and filters to at least two loans. | `Members`, `Loans`. | Lists qualifying members and counts. The SQL comment expects six members in the supplied sample set. |
| **T08 — Scalar assertion for the expected number of members returned by the prior test.** | Counts the members meeting the same two-or-more-loans condition. | `Members`, `Loans`; grouped loan counts. | Returns `PASS` when the count is six and `FAIL` otherwise. |
| **T09 — Check that FK metadata includes the loan-to-copy and loan-to-member relationships.** | Counts the two specified foreign-key relationships from loans. | `Loans`, `Members`, `BookCopies`; `Loans.member_id` and `Loans.copy_id` foreign keys. | Returns `PASS` when both references are present and `FAIL` otherwise. |
| **T10 — Attempt to assign an existing member's email to a second member.** | Attempts to insert a second member with the email read from member ID 1. | `Members`; the unique email constraint. | Reports `PASS` when MySQL raises duplicate-key error 1062. The reference member must exist and have a non-NULL email; otherwise the attempt does not test duplicate non-NULL email rejection as intended. |
| **T11 — Attempt to create an open loan for a physical copy that does not exist.** | Attempts to insert a loan whose copy ID is 999999. | `Loans`, `BookCopies`; the loan-to-copy foreign key. The test also references member 1, policy 1, and staff 1. | Reports `PASS` when MySQL raises foreign-key error 1452 for the missing copy. The other referenced rows must exist so an unrelated missing reference does not trigger the same error. |

## 4. Constraint Testing

The duplicate-email test checks rejection by the unique email constraint. It reads the email of member ID 1, creates a temporary membership number, and attempts to insert another member with that email. A handler catches error 1062 and the procedure reports `PASS`. If the insert is accepted, the procedure explicitly deletes the inserted member and reports `FAIL`. A `NULL` email would not test duplicate non-NULL email rejection, which is why the isolated script checks that the reference email is present before proceeding.

The missing-copy test checks rejection by the foreign key from `Loans.copy_id` to `BookCopies.copy_id`. It attempts to create an open loan for copy ID 999999. A handler catches error 1452 and the procedure reports `PASS`. If the insert is accepted, the procedure explicitly deletes the inserted loan and reports `FAIL`. The isolated preflight checks that member, policy, and staff IDs used by the insert exist and that the specified copy ID is absent, helping ensure the intended foreign key is what rejects the record.

In both tests, an expected rejection is a successful test result. An accepted invalid insert is a test failure, even though the procedure contains a conditional cleanup `DELETE`. The scripts do not wrap these attempts in an explicit transaction or issue a rollback. The procedures are dropped after their calls. The main-schema test file begins by dropping a procedure if it already exists; the isolated script instead checks procedure-name availability and does not drop an existing routine before creation.

## 5. Execution Instructions

### Read-only checks

1. In MySQL Workbench, connect to the intended MySQL Server instance and confirm the connection.
2. For the main-schema checks, ensure the main schema has already been initialized using `database/01_create_database.sql`, `database/02_create_tables.sql`, and `database/03_insert_data.sql` in that order. The seed script uses fixed IDs and is intended to run once on an empty project schema.
3. Open `database/05_test_queries.sql`. It selects `library_management_system`. Run only the first nine `SELECT` test blocks when the goal is read-only validation; do not execute the entire file as a single batch because it continues into the two procedure-based insert tests.
4. Inspect the results. Some checks return `PASS`/`FAIL`; others return metadata, row counts, or joined records that require comparison with the stated expectation.

### Isolated constraint checks

1. Run `database/09_create_test_database.sql`, then `database/10_create_test_tables.sql`, on the intended MySQL Server connection.
2. Ensure the isolated schema contains the reference rows required by the preflight checks. No general seed loader is provided. Do not use the main-schema seed script as the test-schema loader.
3. Open `database/08_constraint_tests.sql` and confirm its `USE` statement selects `library_management_system_test`. Run only its initial preflight `SELECT` statements first. Continue only if every preflight result is `PASS`; stop if any result is `STOP`.
4. After the preflight passes, run the duplicate-email procedure block, then the missing-copy procedure block. Review each result and run the final cleanup checks, which should report zero temporary rows and no remaining procedures.
5. `database/11_insert_test_data.sql` is an alternate isolated missing-copy test with its own preflight and cleanup checks. Treat it as an alternative test script, not as a seed step, and do not run it redundantly alongside the corresponding test block without first checking the baseline and procedure-name preconditions.

In Workbench, open the desired SQL file, select the intended connection, and execute selected statements or reviewed blocks. The procedure definitions use `DELIMITER` directives, so execute the complete procedure block as a script in Workbench rather than running only a fragment of its definition. Check the active schema before every data-changing block. The isolated test schema protects the main schema only when the connection and statements actually target the isolated schema.

## 6. Test Results

The project README reports that all tests completed with `PASS`: the first nine were reported as passed, and the duplicate-email and missing-copy rejection checks were reported as passed against the isolated test schema. This is the execution status recorded in the README; this guide did not rerun SQL, inspect a separate server log, or verify the database’s current state. The test scripts define expected outcomes, but their presence alone is not evidence that a run passed.

## 7. Safety Notes

- The first nine tests in the main test file are `SELECT` statements and read metadata or data. They do not contain table-row `INSERT`, `UPDATE`, or `DELETE` statements.
- The two constraint tests create and drop stored procedures and attempt `INSERT` operations. If an expected constraint rejects an insert, no test row is added by that attempt. If the insert unexpectedly succeeds, the procedure’s explicit fallback issues a `DELETE` for that row and reports `FAIL`. This is cleanup logic, not a rollback guarantee.
- No test in the inspected files performs an `UPDATE`.
- The main test file selects `library_management_system`; its constraint tests therefore do not automatically use the isolated schema. Use the dedicated isolated script for constraint testing when the main data must be protected.
- Before isolated tests, verify the active schema, reference rows, missing-copy condition, routine-name availability, and temporary-row baselines. Do not remove or overwrite a procedure merely to make a test run.
- The setup scripts create the test schema and its tables but do not populate all constraint-test prerequisites. The alternate missing-copy file is itself a test and must not be mistaken for a data loader.

## 8. Web Demo Verification

The repository also contains `webapp/test_app.py`, a standard-library `unittest` suite for the Flask presentation interface. It uses a mocked database cursor and does not execute SQL against MySQL.

On the 2026-12-01 verification run, the application authenticated to `library_management_system` on MySQL Server 8.0.46. All direct database checks below used `SELECT` statements only.

- **4/4 automated tests passed**: all six pages rendered sample rows, search and status values were passed as SQL parameters, missing configuration displayed a setup message, and an authentication error was sanitized for the page.
- **Dashboard matched MySQL counts**: 20 books, 15 members, 20 loans, 6 open loans, and 2 active reservations. Outstanding fine total matched **TRY 8.00**.
- Loan pages derive an `Overdue` display badge for open rows whose `due_at` is earlier than MySQL `CURRENT_TIMESTAMP`. At verification time all 6 open loans met this condition; the stored `Loans.status` values were not changed. Dashboard Recent circulation showed the latest 6 loans in database checkout order with matching derived statuses.
- **All six live HTTP routes returned 200**: `/`, `/books`, `/members`, `/loans`, `/reservations`, and `/fines`. Rendered row counts matched MySQL: 20 books, 15 members, 20 loans, 4 reservations, 3 fines, and 2 payments.
- Live searches found existing book and member records. Loan filters matched open 6, returned 14, and lost 0; reservation filters matched one each for queued, ready, fulfilled, and cancelled. All 3 displayed fine balances and both payment amounts matched read-only database results.
- The route checks used local HTTP and parsed rendered HTML; a graphical browser viewport check was not completed. No desktop/mobile screenshots were produced, so visual responsive behavior remains unverified.
- No database records or schema objects were changed. The live checks used `SELECT` only.

Run the automated interface checks from the project root with:

```powershell
.\.venv\Scripts\python.exe -m unittest webapp.test_app -v
```
