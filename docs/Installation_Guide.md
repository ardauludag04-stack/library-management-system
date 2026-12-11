# Installation Guide

## 1. Prerequisites

- **MySQL Server 8.0.16 or later** is the project’s documented database requirement. The schema declares `CHECK` constraints, which MySQL enforces beginning with version 8.0.16.
- **MySQL Workbench** is optional. The README describes it as a graphical option for connecting to MySQL Server and running the scripts.
- **Python 3.10 or later** is required only for the optional read-only Flask web demo. Its dependencies are listed in the project-root `requirements.txt` file.
- Use a MySQL account permitted to create the schema and tables and insert the sample rows.
- To run the optional constraint tests, the account must also be permitted to create, call, and drop the test procedures and to perform their attempted inserts and conditional cleanup deletes. The exact privileges depend on the server’s account configuration; this guide does not prescribe a grant configuration.

The project does not specify a MySQL Workbench version. The database can be installed and queried without the web demo; follow the README's web-demo setup only if you want to run the optional interface.

## 2. Project Setup

Obtain the project folder from the project distribution provided to you. The project documentation does not specify a repository URL. The project root includes `README.md` and the `database/` scripts.

Open the project root in your file browser or preferred text editor to read the README and documentation. In MySQL Workbench, open a SQL file through the SQL editor when you are ready to review or run it. Keep the `database/` folder structure intact so the documented script paths remain valid.

The optional read-only browser demo is in `webapp/`. Its Windows setup steps, `.env` configuration, and run command are documented in the [README's Installation and Setup section](../README.md#8-installation-and-setup).

### Optional Flask web demo (Windows)

From PowerShell opened in the project root, create the virtual environment and install the dependencies listed by the project:

```powershell
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Create `.env` from `.env.example`, then enter the existing MySQL connection details locally:

```powershell
Copy-Item .env.example .env
notepad .env
```

Set `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD`; use `library_management_system` for `DB_NAME`. The `.env` file is ignored by Git and must not be committed. After configuring an existing MySQL account, start the demo with:

```powershell
.\.venv\Scripts\python.exe webapp\app.py
```

Open `http://127.0.0.1:5000` in a browser and stop the server with **Ctrl+C** in that PowerShell window. The app reads data with `SELECT` statements only. Restart it after changing `.env` so it reloads the configuration. Do not copy a real password into project source files or documentation.

## 3. MySQL Configuration

### Install MySQL Server on Windows

Install a MySQL Server version supported by the project: **8.0.16 or later**. The official MySQL 8.0 documentation describes using MySQL Installer on Windows: select a setup type that installs MySQL Server, then follow its configuration wizard to configure the server instance. Choose a setup type that also includes MySQL Workbench only if you want to install the optional GUI at the same time; Workbench can be installed separately. See the [MySQL Windows installation guide](https://dev.mysql.com/doc/refman/8.0/en/windows-installation.html).

During server configuration, set up the authentication credentials and service options requested by the installer. Keep the resulting host, port, and account details for the Workbench connection. The project does not prescribe fixed connection values, installation paths, or a MySQL account. Do not put a real password in project files.

### Connect with MySQL Workbench

1. Start MySQL Workbench and open an existing connection profile, or create one for the MySQL Server instance assigned to your project.
2. Enter the host, port, username, authentication method, and other connection details supplied for that server. These values are specific to your MySQL installation; this guide does not prescribe them.
3. Enter or retrieve the password through Workbench as appropriate for your local setup. Do not place a real password in this guide, a project SQL file, or a committed configuration file.
4. Use Workbench’s **Test Connection** control. If it succeeds, open the connection and use that same connection for each setup script.

Workbench’s **Test Connection** action checks the selected connection profile and reports its connection status; see the [MySQL Workbench connection documentation](https://dev.mysql.com/doc/workbench/en/wb-manage-server-connections.html).

The SQL files include their own `USE` statements. Before executing a script, verify both the connected server and the schema selected by the script.

For the optional web demo, create `.env` from `.env.example` in the project root and set `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD`. The demo expects `DB_NAME=library_management_system`. Keep `.env` local; it is covered by `.gitignore`. The web app performs only `SELECT` queries, so use a MySQL account with only the read privileges it needs when available. Do not put the password in source code or send it in chat.

## 4. Main Database Installation

Run the following scripts in order, using the same MySQL Server connection. Open each file in Workbench and execute it as a script before moving to the next file.

1. **`database/01_create_database.sql`** — creates `library_management_system` if it does not exist, using the character set and collation declared in the file, then selects it.
2. **`database/02_create_tables.sql`** — selects `library_management_system` and creates the project’s 14 tables, keys, and constraints.
3. **`database/03_insert_data.sql`** — selects the main schema, starts a transaction, inserts the sample data using fixed IDs, and commits.

The sample-data script is intended to run once on an empty project schema. Do not rerun it over data that has already been loaded; its fixed identifiers can conflict with existing primary or unique keys. Do not substitute the test-schema scripts for this main-database sequence.

## 5. Verification

After installation, refresh the **Schemas** list in Workbench. Expand `library_management_system` and its **Tables** node; the project schema should show the 14 tables defined by the DDL.

For a read-only SQL check, open `database/05_test_queries.sql` and execute only its first four `SELECT` test blocks individually:

- The table check should report `PASS` when all 14 named tables exist.
- The primary-key check should report `PASS` when all 14 named project tables have a primary key.
- The foreign-key query lists the schema’s foreign-key metadata for inspection; it does not return a pass/fail value.
- The sample-data query returns row counts for `Books`, `Members`, `Authors`, `Categories`, `Publishers`, and `Loans`. Compare them with the expected sample data; this query does not assert fixed counts.

The test file continues after those read-only checks with procedure-based insert tests. Do not use Workbench’s execute-entire-script control for verification if you intend to run only the read-only checks. Select and run the desired `SELECT` blocks only.

## 6. Optional SQL Queries

`database/04_queries.sql` contains the project’s regular query examples and selects `library_management_system`. The first 21 statements are `SELECT` queries. The final three modify data: one updates a copy’s shelf location, one may insert a reservation, and one deletes old cancelled or expired reservations.

For read-only query examples, use `database/06_read_only_tests.sql`, which the README identifies as the original read-only query collection for the main schema. If using `04_queries.sql`, review and run individual statements; do not execute the whole file as a batch when you intend to avoid data changes.

## 7. Test Database Setup

The test database is optional and separate from the main schema. Use these setup scripts, in order, on the intended MySQL Server connection:

1. **`database/09_create_test_database.sql`** — creates `library_management_system_test` if it does not exist and selects it.
2. **`database/10_create_test_tables.sql`** — selects the test schema and creates its 14 project tables and constraints.

These two files do not load general sample data. The project has no general seed-data script for the test schema. `database/03_insert_data.sql` explicitly selects `library_management_system` and must not be used to seed the isolated schema. Before running the isolated constraint tests, the test schema must have the reference rows their preflight checks require.

Specifically, the preflight checks in `database/08_constraint_tests.sql` require member ID 1 with a non-NULL email, member ID 1, policy ID 1, and staff ID 1 to exist, and copy ID 999999 to be absent. They also require both test procedure names to be available and the temporary-member and temporary-loan baseline checks to find no rows. The repository does not provide a general script for preparing these records; use a separately reviewed method scoped only to the test schema.

`database/08_constraint_tests.sql` selects `library_management_system_test`. Run its initial preflight `SELECT` checks first and proceed to its procedure blocks only when every preflight result is `PASS`. The script itself says not to execute the whole file at once. After the constraint checks, review its cleanup results.

`database/11_insert_test_data.sql` is not a seed-data step despite its filename. It is an alternate missing-copy foreign-key test that targets the isolated schema and contains its own preflight and post-test checks. Treat it as an alternative test script, not as step 3 of database installation.

## 8. Troubleshooting

### Documented requirements and general setup issues

- **MySQL version:** Use MySQL Server 8.0.16 or later. The README names this minimum because the schema relies on enforced `CHECK` constraints.
- **Seed script reports duplicate-key conflicts:** The sample inserts use fixed IDs and are intended to run once on an empty main schema. Stop and inspect the existing data rather than rerunning the seed script over a populated database.
- **Isolated-test preflight returns `STOP`:** The test schema may be missing a required reference row, may contain the copy ID reserved for the invalid-reference test, may already contain a temporary test row, or may already have a procedure with a test name. The project does not include a general seed-data loader for this schema.
- **A script targets an unexpected schema:** The setup and test files contain `USE` statements. Confirm the connection and the schema named in the current script before execution; the main and test databases are separate.

### Environment-specific Workbench behavior

The README records a MySQL Workbench Safe Update Mode error 1175 during the old-reservation cleanup statement in `04_queries.sql`. This is a recorded Workbench execution issue for that data-changing query, not a universal installation failure or a result reported for every MySQL environment. Review the query’s target conditions and the active Workbench settings before considering that cleanup operation.

## 9. Safety Notes

- Confirm the target server and the script’s `USE` statement before running any data-changing script.
- Run `03_insert_data.sql` only once on an empty main schema. It inserts sample rows with fixed IDs.
- Do not execute all of `04_queries.sql` when you only want reports: its final statements update, insert, and delete data.
- Do not execute all of `05_test_queries.sql` merely to verify installation. Its last two tests create and drop procedures and attempt inserts against the main schema; their fallback cleanup deletes a test row only if the expected constraint does not reject the insert.
- The constraint-test blocks in `05_test_queries.sql` use `DROP PROCEDURE IF EXISTS` before creating their procedures. Review this if a procedure with the same name may already exist. The isolated script checks procedure-name availability and stops in its preflight instead of dropping an existing routine.
- Use `08_constraint_tests.sql` or the alternate `11_insert_test_data.sql` only against the isolated test schema after their preconditions are satisfied. The test scripts contain temporary insert attempts and conditional cleanup; they do not promise an automatic rollback.
- Do not treat `database/11_insert_test_data.sql` as a general test-data loader. Do not use the main seed script as a substitute for one.
