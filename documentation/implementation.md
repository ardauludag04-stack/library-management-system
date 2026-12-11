# Implementation and Test Report â€” Library Management System

## Scope

This report records the implementation test plan for the MySQL 8.x schema and seed data. The test SQL is in [`../database/05_test_queries.sql`](../database/05_test_queries.sql). The schema and sample-data scripts are `01_create_database.sql`, `02_create_tables.sql`, and `03_insert_data.sql`.

## Execution status

**Live database tests were not run.** At the time of review, the environment did not provide the `mysql`, `mysqlsh`, or `mariadb` command-line clients, Docker/Podman, or a running MySQL Windows service. No MySQL server connection was available. Therefore, no test is reported as passed or failed based on execution, and no database was created during this test attempt.

A static review of the SQL files found the expected 14 table definitions and the required sample-data INSERT groups. This is a source inspection only; it does not prove that the SQL executes successfully in a MySQL server.

## Test matrix

| Test | Check | Expected result | Status |
|---|---|---|---|
| T01 | Expected project tables in `information_schema.tables` | 14 tables | Not executed â€” MySQL unavailable |
| T02 | Primary-key metadata for each project table | 14 tables with a PK | Not executed â€” MySQL unavailable |
| T03 | Foreign-key metadata and referenced columns | 18 FK constraints listed | Not executed â€” MySQL unavailable |
| T04 | Required sample counts | At least 20 books, 15 members, 10 authors, 5 categories, 5 publishers, and 20 loans | Not executed â€” MySQL unavailable |
| T05 | Catalog `INNER JOIN` across books, publishers, and categories | Matching rows with valid linked labels | Not executed â€” MySQL unavailable |
| T06 | `LEFT JOIN` of copies to open loans | Copies returned with availability derived from open-loan presence | Not executed â€” MySQL unavailable |
| T07â€“T08 | `GROUP BY` and `HAVING` for members with at least two loans | Six matching members in the supplied sample set | Not executed â€” MySQL unavailable |
| T09 | Loan foreign-key metadata | Member and copy references present | Not executed â€” MySQL unavailable |
| T10 | Insert a second member using an existing non-null email | Unique constraint rejects the duplicate (MySQL error 1062) | Not executed â€” MySQL unavailable |
| T11 | Insert a loan referencing a nonexistent copy | Foreign key rejects the row (MySQL error 1452) | Not executed â€” MySQL unavailable |

The test procedures in T10 and T11 catch the expected constraint error and print `PASS`. If the constraint does not reject the test row, the procedure removes that temporary row and prints `FAIL`.

## Static review findings and corrections

- The project schema defines 14 tables. The creation order follows FK dependencies: roles before staff; reference/catalog entities before copies and transactions; loans before fines; fines before payments.
- The loan table references `Members`, `BookCopies`, `CirculationPolicies`, and `Staff`. A loan identifies a physical copy, so the â€œnonexistent bookâ€ test is represented as an attempt to borrow a nonexistent copy. A valid book title with no copy cannot be loaned because `Loans` has no `book_id` field and requires a `copy_id` FK.
- The reservation allocation FK references `(copy_id, book_id)` on `BookCopies`, so an allocated physical copy must belong to the title being reserved.
- A unique generated key limits each physical copy to one open loan while allowing multiple historical returned loans.
- A duplicate non-null member email should be rejected by `uq_members_email`; multiple `NULL` emails remain allowed by MySQL UNIQUE semantics.
- `CHECK` constraints are used for statuses, amounts, and date relationships. MySQL enforced `CHECK` constraints beginning in 8.0.16; earlier MySQL 8.0 releases parse but ignore them. Use MySQL 8.0.16 or later for the intended integrity behavior. See the [MySQL 8.0 CHECK Constraints documentation](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html).

No confirmed runtime defect could be reproduced because no server/client was available. The test script is prepared but must be run against MySQL before implementation can be marked verified. No changes were made to the schema DDL or seed data as part of this test attempt.

## Run sequence when MySQL is available

1. Create the schema with `database/01_create_database.sql`.
2. Create tables with `database/02_create_tables.sql`.
3. Load examples with `database/03_insert_data.sql`.
4. Run `database/05_test_queries.sql` in MySQL Workbench or the MySQL client.
5. Record actual result sets and any errors here; only mark the test matrix after execution.

The SQL files were not executed in this environment.
