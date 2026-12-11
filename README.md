# Library Management System

**Live demo:** _(add the Vercel link here)_

![Library Management System dashboard](screenshot.png)

> The live demo is a static snapshot of the Flask dashboard, generated from the MySQL sample data with `tools/export_static.py`. Search and status filters work in the browser. To run the real Flask + MySQL app, follow the installation steps below.

## 1. Project Title

**Library Management System**

## 2. Project Overview

This project is a database-first Library Management System implemented with MySQL, with a small read-only Flask web demo for presentation. It provides a relational data model for a library's catalog, physical book copies, members, staff, circulation, reservations, fines, and fine payments. The repository contains SQL schema and sample-data scripts, reporting queries, validation scripts, design documentation, ER diagrams, and a lightweight browser interface that reads the existing database.

## 3. Project Objectives

- Model the main catalog and circulation data as related relational tables.
- Preserve data integrity through primary keys, foreign keys, unique constraints, and check constraints.
- Separate bibliographic titles from physical copies and separate reusable reference data from transaction records.
- Resolve the Books–Authors many-to-many relationship with an associative table.
- Keep circulation policy versions and financial transaction history traceable.
- Provide SQL examples for retrieving, aggregating, and maintaining library data.
- Document the model and its normalization rationale for academic review.

## 4. Main Features

- Book catalog with authors, publishers, and hierarchical categories.
- Physical-copy inventory with unique barcodes and shelf locations.
- Member, staff, and staff-role records.
- Loan history tied to a member, physical copy, policy version, and staff members.
- Reservations for titles, with optional allocation to a matching physical copy.
- Fine assessment and installment payment records.
- Data-integrity rules, including a generated unique key that prevents more than one open loan per copy.
- Twenty-four example queries covering read operations and selected data changes.
- Eleven database validation tests, including metadata, sample-data, join, aggregation, UNIQUE, and foreign-key checks.
- A responsive, read-only dashboard for books, members, loans, reservations, fines, and payments, backed by parameterized MySQL queries.

## 5. Technologies Used

- **MySQL Server 8.0.16 or later** — target relational database. Version 8.0.16+ is required for enforced `CHECK` constraints.
- **SQL / InnoDB** — schema, sample data, queries, and integrity rules.
- **MySQL Workbench** — GUI option used for reported query and test execution.
- **Mermaid** — source ER diagram format.
- **Python 3.10+ / Flask** — small server-rendered web demo.
- **MySQL Connector/Python** — database driver used by the web demo.

## 6. Database Structure

The schema contains 14 tables:

| Table | Purpose |
|---|---|
| `Roles` | Reusable role definitions assigned to staff members. |
| `Staff` | Library employees who record checkout, return, and payment activity. |
| `Members` | Library members and their membership/contact details. |
| `Categories` | Book categories, including an optional parent category for a hierarchy. |
| `Publishers` | Publisher reference information. |
| `Authors` | Canonical author records. |
| `Books` | Bibliographic title or edition records, separate from physical copies. |
| `BookAuthors` | Associative table linking books and authors and storing author order. |
| `BookCopies` | Physical inventory items, including barcode, location, and lifecycle state. |
| `CirculationPolicies` | Versioned loan, renewal, reservation, and fine rules. |
| `Loans` | Checkout and return history for members and physical copies. |
| `Reservations` | Member requests for titles and optional copy allocations. |
| `Fines` | Fine assessments associated with loans. |
| `FinePayments` | Payment installments associated with fines. |

For column-level definitions, key details, and constraints, see the [database schema guide](docs/Database_Schema.md). The full ER diagram is included below and is also available as [Mermaid source](docs/ER_Diagram.mmd) and a [PNG image](docs/ER_Diagram.png). The comparison notes are in [ER_Diagram_Review.md](docs/ER_Diagram_Review.md).

![Library Management System Entity Relationship Diagram](docs/ER_Diagram.png)

## 7. Project Structure

```text
LibraryManagementSystem/
├── .env.example
├── .gitignore
├── README.md
├── screenshot.png
├── requirements.txt
├── database/
│   ├── 01_create_database.sql
│   ├── 02_create_tables.sql
│   ├── 03_insert_data.sql
│   ├── 04_queries.sql
│   ├── 05_test_queries.sql
│   ├── 06_read_only_tests.sql
│   ├── 07_read_only_validation.sql
│   ├── 08_constraint_tests.sql
│   ├── 09_create_test_database.sql
│   ├── 10_create_test_tables.sql
│   └── 11_insert_test_data.sql
├── diagrams/
│   ├── database_modeling.md
│   ├── er_diagram.mmd
│   ├── normalization.md
│   └── relational_schema.mmd
├── docs/
│   ├── Database_Schema.md
│   ├── ER_Diagram.mmd
│   ├── ER_Diagram.png
│   ├── ER_Diagram_Review.md
│   ├── Installation_Guide.md
│   ├── library_management_system.png
│   ├── library_management_system2.png
│   ├── SQL_Queries_Guide.md
│   └── Testing_Guide.md
├── documentation/
│   ├── academic_report.md
│   ├── implementation.md
│   ├── query_explanations.md
│   └── requirements.md
├── presentation/
│   └── outline.md
├── static_site/          # generated static snapshot (live demo)
├── tools/
│   └── export_static.py
└── webapp/
    ├── app.py
    ├── test_app.py
    ├── static/
    │   └── style.css
    └── templates/
        ├── base.html
        ├── books.html
        ├── dashboard.html
        ├── fines.html
        ├── loans.html
        ├── members.html
        └── reservations.html
```

The SQL scripts used by this project are in `database/`.

## 8. Installation and Setup

### Requirements

- MySQL Server **8.0.16 or later**.
- MySQL Workbench is optional but provides a graphical way to connect and run the scripts.
- A MySQL account permitted to create the schema and tables and insert the sample data.
- Running the optional constraint tests also requires permission to create, call, and drop their stored procedures and to perform their attempted inserts and conditional cleanup deletes.
- Python 3.10 or later is needed to run the web demo. Install its Python packages from `requirements.txt`.
- The web demo account only needs read access to the tables it displays; the application issues `SELECT` statements only.

### Main project database

Run these scripts in order, using the same MySQL server connection:

1. `database/01_create_database.sql` — creates `library_management_system` if it does not already exist and selects it.
2. `database/02_create_tables.sql` — creates the 14 project tables and their keys and constraints.
3. `database/03_insert_data.sql` — loads the sample records. It uses fixed IDs and is intended to be loaded once into an empty project schema; do not rerun it over an already seeded database.

In MySQL Workbench, open each file and execute it as a script in the order above. The scripts contain their own `USE` statements. Alternatively, from a MySQL client, run each file with the client, for example:

```bash
mysql -u <username> -p < database/01_create_database.sql
mysql -u <username> -p < database/02_create_tables.sql
mysql -u <username> -p < database/03_insert_data.sql
```

The SQL files target the main schema by name. Review the active connection and selected schema before executing any data-changing script.

### Read-only web demo (Windows)

The web interface connects to the existing `library_management_system` schema. It does not create or alter tables and does not insert, update, or delete records.

1. Install Python 3.10 or later if it is not already available, then open PowerShell in the project root.
2. Create a virtual environment and install the app dependencies:

```powershell
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

3. Create a local configuration file and edit it with your MySQL connection details:

```powershell
Copy-Item .env.example .env
notepad .env
```

Set `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD`. Use `library_management_system` for `DB_NAME`. The `.env` file is ignored by Git; never commit real credentials.

4. Start the local demo:

```powershell
.\.venv\Scripts\python.exe webapp/app.py
```

5. Open `http://127.0.0.1:5000` in a browser. The app binds to localhost by default. Stop it with **Ctrl+C** in the PowerShell window.

Search text and status filters are passed as SQL parameters. The list pages show at most 250 rows per table. If the database cannot be reached, the interface displays a setup-oriented error message and keeps the page available.

### Separate test schema

The isolated test schema is named `library_management_system_test`. Its available setup scripts are:

1. `database/09_create_test_database.sql` — creates and selects the test schema.
2. `database/10_create_test_tables.sql` — creates the 14-table test schema.

**The repository currently has no general sample-data loader for this test schema.** `database/03_insert_data.sql` explicitly selects the main `library_management_system` schema and must not be used as a test-schema seed script. Despite its filename, `database/11_insert_test_data.sql` contains a T11 missing-copy foreign-key test, not a general seed-data load. T10/T11 require reference rows in the test schema before they can pass their precondition checks.

`database/07_read_only_validation.sql` is also not read-only as its filename suggests: its current contents include `CREATE DATABASE IF NOT EXISTS library_management_system_test` and `USE library_management_system_test`. `database/09_create_test_database.sql` is the clearly named test-schema creation script; there is no need to run both schema-creation files.

### Regenerating the static demo

After the database is loaded and `.env` is configured:

```bash
python tools/export_static.py
```

This renders every dashboard page into `static_site/`, which can be published on Vercel, Netlify or GitHub Pages (set the root directory to `static_site`).

## 9. SQL Queries

`database/04_queries.sql` contains the complete **Q01–Q24** query collection. This describes the contents of the file; it does not mean every execution attempt succeeded. Q01–Q21 are `SELECT` reports and retrieval examples, including joins, anti-joins, aggregations, and subqueries. Q22–Q24 change data:

- **Q22** updates the shelf location for a specifically identified in-service copy.
- **Q23** conditionally inserts a queued reservation if an active reservation for that member and title does not already exist.
- **Q24** deletes cancelled or expired reservations older than the retention interval. The recorded initial batch attempt returned Safe Update Mode error 1175. Existing project records do not document a later successful Q24 execution against the isolated test database, so no successful Q24 result is claimed.

For read-only execution of Q01–Q21, use `database/06_read_only_tests.sql`. It contains the original SELECT queries and targets the main schema. Do not execute `04_queries.sql` as an undifferentiated batch if data must be preserved.

## 10. Testing

### Test coverage

`database/05_test_queries.sql` defines T01–T11:

| Test | What it checks |
|---|---|
| T01 | Presence of the 14 expected tables. |
| T02 | Primary-key metadata for all 14 tables. |
| T03 | Foreign-key metadata and referenced columns. |
| T04 | Sample-record counts for selected tables. |
| T05 | Catalog join across books, publishers, and categories. |
| T06 | Copy/loan join used to derive availability from open loans. |
| T07 | Members with at least two loans. |
| T08 | Expected count of members returned by T07. |
| T09 | Loan foreign-key references to members and copies. |
| T10 | Rejection of a duplicate non-NULL member email by the UNIQUE constraint. |
| T11 | Rejection of a loan that references a nonexistent physical copy by the foreign key. |

T01–T09 are read-only checks. T10 and T11 in `05_test_queries.sql` create/drop stored procedures and attempt data-changing inserts; that file selects the **main** schema. For isolated constraint testing, `database/08_constraint_tests.sql` contains T10 and T11 scoped to `library_management_system_test`, with precondition and cleanup checks. It still performs temporary inserts and creates/drops procedures, so run it only after the test schema and reference-data preconditions are ready. `database/11_insert_test_data.sql` is an alternate T11-oriented test script and also performs a temporary loan insert attempt.

### Execution status

The following status reflects the MySQL Workbench execution results recorded for the project:

- **Q01–Q21:** all 21 read-only queries completed successfully.
- **Q22:** the update test succeeded and the original value was restored afterward.
- **Q23:** the insert succeeded and `reservation_id = 5` was reported as created. The current database state has not been rechecked for this README.
- **Q24:** the initial recorded batch attempt returned Safe Update Mode error 1175. No later successful execution against the isolated test database is documented. This query execution status is separate from the T01–T11 test results below.
- **T01–T09:** PASS.
- **T10:** PASS — the duplicate email was rejected by the UNIQUE constraint.
- **T11:** PASS — the loan referencing a missing copy was rejected by the Foreign Key constraint.

**All tests T01–T11 passed.** T10 and T11 were executed against the isolated test schema as constraint-rejection tests.

`documentation/implementation.md` contains an earlier status snapshot stating that live tests had not been run. The results above reflect later Workbench outcomes reported during project work; reconcile that report with the final execution record before submission.

### Web demo verification (2026-12-01)

- Python 3.14.9, Flask 3.1.3, and MySQL Connector/Python 9.7.0 were installed in the local `.venv` for this verification.
- `webapp/test_app.py`: **4/4 automated tests passed**. They cover rendering all six pages with sample cursor results, parameterized search/status filters, missing connection configuration, and sanitized authentication errors.
- The application authenticated to `library_management_system` on MySQL Server 8.0.46. The server is bound to `127.0.0.1:5000`.
- **6/6 live HTTP page routes returned HTTP 200**. Rendered row counts matched the database: Books 20, Members 15, Loans 20, Reservations 4, Fines 3, and FinePayments 2.
- Dashboard values matched read-only database counts: 20 books, 15 members, 20 loans, 6 open loans, and 2 active reservations. Outstanding fines matched **TRY 8.00**.
- Loan badges in Loans and Dashboard Recent circulation derive **Overdue** from `status = 'open'` and `due_at < CURRENT_TIMESTAMP` using MySQL's clock; the stored loan status is not changed. At verification time all 6 open loans were overdue, and the dashboard's latest 6 rows and statuses matched MySQL.
- Live search checks matched existing book and member records. Loan and reservation status filters matched database counts (Loans: open 6, returned 14, lost 0; Reservations: queued 1, ready 1, fulfilled 1, cancelled 1). Fine search, all 3 per-fine balances, and both payment amounts matched read-only database results.
- Database-backed routes were checked over local HTTP, and the dashboard was rendered in a desktop browser for the screenshot above.
- All database verification statements were `SELECT`; no records or schema objects were changed. Run the automated mock-based interface checks with:

```powershell
.\.venv\Scripts\python.exe -m unittest webapp.test_app -v
```

## 11. How to Use

1. Connect MySQL Workbench to the intended MySQL Server instance.
2. Initialize the main schema by running scripts `01`, `02`, and `03` in order, once.
3. Use `database/06_read_only_tests.sql` to run Q01–Q21 without changing data.
4. Review Q22–Q24 individually before running any of them; they update, insert, and delete records respectively.
5. Open `docs/ER_Diagram.png` for the rendered ER diagram, or `docs/ER_Diagram.mmd` for its Mermaid source.
6. Review the design and query notes in `diagrams/`, `documentation/`, and `docs/`.
7. For the read-only browser demo, configure `.env`, install the requirements in `.venv`, run `.venv\Scripts\python.exe webapp\app.py`, and open `http://127.0.0.1:5000`.
8. Use the sidebar to view dashboard metrics, search books and members, filter loans and reservations, and review fine/payment records.

## 12. Project Limitations

- The web interface is a small read-only presentation demo; it does not create or edit library records and has no user authentication.
- The demo requires a local Python environment and valid MySQL credentials in `.env`; it cannot show live records until the configured database is reachable.
- List pages are capped at 250 records and do not provide pagination.
- Test-schema creation and table DDL are present, but a general test-schema seed script is not. T10/T11 prerequisites therefore cannot be assumed to exist in that schema.
- The filenames `07_read_only_validation.sql` and `11_insert_test_data.sql` do not match their current contents, as described above.
- The initial recorded batch attempt of Q24 returned Safe Update Mode error 1175; retain this execution detail alongside the complete Q01–Q24 query collection. No later successful run against the isolated test database is documented.
- The existing implementation report contains an earlier test-status snapshot that needs reconciliation with later execution results.
- Contributor names, course details, and instructor details are not specified in the repository.

## 13. Future Improvements

- Add a deterministic seed-data script that explicitly targets `library_management_system_test`.
- Separate read-only validation from schema creation and give test scripts filenames that reflect their actual actions.
- Add a repeatable test runner that checks prerequisites, records outcomes, and confirms temporary-object cleanup.
- Revise Q24 to use a key-based, Safe Update Mode-compatible target after reviewing the intended retention policy.
- Keep the implementation report and README test-status records synchronized.
- Add contributor and course metadata before academic submission.

## 14. Authors / Contributors

No author or contributor names are specified in the current repository. Add the project team members here before publication or academic submission.

## Additional Documentation

- [Database schema](docs/Database_Schema.md)
- [Installation guide](docs/Installation_Guide.md)
- [SQL queries guide](docs/SQL_Queries_Guide.md)
- [Testing guide](docs/Testing_Guide.md)
- [Requirements](documentation/requirements.md)
- [Academic report](documentation/academic_report.md)
- [Implementation and test report](documentation/implementation.md)
- [Query explanations](documentation/query_explanations.md)
- [Normalization review](diagrams/normalization.md)
- [Database modeling notes](diagrams/database_modeling.md)
- [Relational schema diagram](diagrams/relational_schema.mmd)
