# Library Management System: Database Design and Implementation Report

## Abstract

This report presents the requirements, relational data model, normalization analysis, SQL implementation artifacts, and information-retrieval queries for a Library Management System (LMS) designed for MySQL 8.x. The model covers members, book records, authors, categories, publishers, physical copies, loans, reservations, fines, payments, staff roles, and circulation-policy versions. It resolves the many-to-many book-author relationship with an associative relation, distinguishes bibliographic titles from physical copies, and preserves historical transactions through foreign keys and restrictive deletion behavior. The design is analyzed against First, Second, and Third Normal Form. SQL artifacts define the database and 14 tables, provide sample data, and include 24 retrieval and data-manipulation examples. A test script has also been prepared. **The scripts have not been executed against a MySQL server**, so this report makes no runtime pass/fail claims. A MySQL client and running server were unavailable when the test plan was prepared.

## Introduction

Libraries manage connected information: a member borrows a physical copy of a cataloged title; a title can have multiple authors and copies; a reservation is placed against a title; and a late loan may generate a fine with one or more payments. Duplicating these records across disconnected files can cause inconsistencies and make reporting difficult.

The core objective is to design a relational database that supports cataloging, membership, circulation, reservations, and fines. The repository now also includes a small, optional, read-only Flask interface for presenting the database project. It does not change the database-centered scope or the design that separates a bibliographic title (`Books`) from each inventory item (`BookCopies`), since loans apply to copies while reservations apply to titles.

This report follows the requested academic section order. Detailed requirements are in [`requirements.md`](requirements.md); field definitions are in [`../diagrams/database_modeling.md`](../diagrams/database_modeling.md); the full normalization review is in [`../diagrams/normalization.md`](../diagrams/normalization.md).

## Used Technologies

| Technology         | Use                                                                           |
| ------------------ | ----------------------------------------------------------------------------- |
| MySQL 8.x          | Target relational DBMS; tables use InnoDB.                                    |
| SQL                | DDL, integrity constraints, sample data, retrieval queries, and test queries. |
| Visual Studio Code | Editing environment for project files.                                        |
| Mermaid            | Text-based ER and relational relationship diagrams.                           |

The schema uses numeric, character, date/time, and fixed-point decimal types. Monetary fields use `DECIMAL`. MySQL documents its type families in the [MySQL 8.0 Data Types reference](https://dev.mysql.com/doc/refman/8.0/en/data-types.html). DDL `CHECK` constraints are enforced beginning with MySQL 8.0.16; earlier 8.0 releases parse but ignore them ([CHECK Constraints](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html)).

## Requirements

### Data Requirements

DR-001 through DR-013 in [`requirements.md`](requirements.md) specify storage for:

- Member identifiers, membership numbers, names, contact details, start/expiry dates, and status.
- Staff identity, contact/login identifier, account status, and role.
- Book title, ISBN where available, edition, publication year, language, description, publisher, and primary category.
- Author records and book-author associations, including author order per title.
- Categories and their optional hierarchy; publisher details.
- Physical-copy barcode, title reference, acquisition date, shelf location, and lifecycle state.
- Loan member, copy, policy version, checkout/return staff, dates, renewal count, and status.
- Reservation member, requested title, placement time, status, allocated copy, expiry, fulfilment, and cancellation data.
- Assessed fines and dates; payment installments, amounts, methods, references, and staff; waiver details.
- Versioned circulation-policy values, including loan duration, renewal/reservation limits, fine rate, currency, and effective dates.

### Functional Requirements

FR-001 through FR-014 require authorized staff to register and maintain members; add titles and copies; retire catalog items without breaking transaction history; search by title, author, ISBN, category, and availability; check out, return, and renew copies; place, fulfil, and cancel reservations; assess overdue fines using the applicable policy; record full or partial payments; and review current and historical records.

These requirements do not imply that a user interface, notification service, authentication workflow, or application service has been implemented.

## Database Modeling

### ER Diagram and Relationships

The design has 14 relations: the nine initially proposed tables plus `BookCopies`, `Staff`, `Roles`, `CirculationPolicies`, and `FinePayments`. Supporting entities capture physical inventory, transaction accountability, shared roles, policy history, and multiple fine installments.

`Books` represents a bibliographic title/edition; `BookCopies` represents each physical item. One title can have many copies; each copy belongs to one title. Loans refer to copies and members, while reservations refer to titles and members. The book-author relationship is many-to-many: `BookAuthors` resolves it into two one-to-many relationships and records author display order.

This version assigns each title at most one primary category and zero or one publisher. A category can have many books and may have an optional parent. A member can have many loans and reservations. A copy can have many historical loans, while only one open loan per copy is intended. A loan may have zero or one fine; a fine may have multiple payments. Each staff member has one role and can record transactions. Each loan references the precise circulation-policy version used.

The following Mermaid ER diagram is also available as [`../diagrams/er_diagram.mmd`](../diagrams/er_diagram.mmd).

```mermaid
erDiagram
    MEMBERS {
        BIGINT member_id PK
        VARCHAR membership_no UK
        VARCHAR first_name
        VARCHAR last_name
        VARCHAR email UK
        VARCHAR phone
        DATE joined_on
        DATE expires_on
        VARCHAR status
    }
    BOOKS {
        BIGINT book_id PK
        VARCHAR isbn UK
        VARCHAR title
        VARCHAR edition
        SMALLINT publication_year
        VARCHAR language_code
        BIGINT publisher_id FK
        BIGINT category_id FK
        VARCHAR status
    }
    AUTHORS {
        BIGINT author_id PK
        VARCHAR author_name
        DATE birth_date
    }
    CATEGORIES {
        BIGINT category_id PK
        VARCHAR category_name
        BIGINT parent_category_id FK
    }
    PUBLISHERS {
        BIGINT publisher_id PK
        VARCHAR publisher_name UK
    }
    BOOK_AUTHORS {
        BIGINT book_id PK, FK
        BIGINT author_id PK, FK
        SMALLINT author_order
    }
    BOOK_COPIES {
        BIGINT copy_id PK
        BIGINT book_id FK
        VARCHAR barcode UK
        VARCHAR shelf_location
        VARCHAR lifecycle_status
    }
    STAFF {
        BIGINT staff_id PK
        VARCHAR staff_no UK
        BIGINT role_id FK
        VARCHAR status
    }
    ROLES {
        BIGINT role_id PK
        VARCHAR role_name UK
    }
    CIRCULATION_POLICIES {
        BIGINT policy_id PK
        VARCHAR policy_code
        SMALLINT version_no
        DECIMAL daily_fine_rate
        CHAR currency_code
    }
    LOANS {
        BIGINT loan_id PK
        BIGINT member_id FK
        BIGINT copy_id FK
        BIGINT policy_id FK
        BIGINT checked_out_by_staff_id FK
        BIGINT returned_to_staff_id FK
        DATETIME checked_out_at
        DATETIME due_at
        DATETIME returned_at
        VARCHAR status
    }
    RESERVATIONS {
        BIGINT reservation_id PK
        BIGINT member_id FK
        BIGINT book_id FK
        BIGINT allocated_copy_id FK
        DATETIME placed_at
        VARCHAR status
    }
    FINES {
        BIGINT fine_id PK
        BIGINT loan_id FK, UK
        DECIMAL assessed_amount
        DATETIME assessed_at
        DATETIME waived_at
    }
    FINE_PAYMENTS {
        BIGINT payment_id PK
        BIGINT fine_id FK
        BIGINT received_by_staff_id FK
        DECIMAL amount
        DATETIME paid_at
    }

    MEMBERS ||--o{ LOANS : borrows
    BOOK_COPIES ||--o{ LOANS : is_loaned_in
    CIRCULATION_POLICIES ||--o{ LOANS : governs
    STAFF ||--o{ LOANS : checks_out
    STAFF o|--o{ LOANS : records_return
    BOOKS ||--o{ BOOK_COPIES : has_copies
    PUBLISHERS o|--o{ BOOKS : publishes
    CATEGORIES o|--o{ BOOKS : classifies
    BOOKS ||--o{ BOOK_AUTHORS : has_author_link
    AUTHORS ||--o{ BOOK_AUTHORS : has_book_link
    CATEGORIES o|--o{ CATEGORIES : parent_of
    ROLES ||--o{ STAFF : assigns
    MEMBERS ||--o{ RESERVATIONS : places
    BOOKS ||--o{ RESERVATIONS : is_requested
    BOOK_COPIES o|--o{ RESERVATIONS : allocated_to
    LOANS ||--o| FINES : may_generate
    FINES ||--o{ FINE_PAYMENTS : receives
    STAFF o|--o{ FINE_PAYMENTS : records
```

### ER Cardinalities

| Relationship               | Cardinality and interpretation                                                                   |
| -------------------------- | ------------------------------------------------------------------------------------------------ |
| Books–BookCopies           | One title to zero or many copies; each copy belongs to one title.                                |
| Books–Authors              | Many-to-many through BookAuthors; each bridge row links one book and one author.                 |
| Categories–Books           | One category to many books; each book has at most one primary category in this version.          |
| Publishers–Books           | One publisher to many books; each book has at most one publisher in this version.                |
| Members–Loans              | One member to many loans; each loan identifies one member.                                       |
| BookCopies–Loans           | One copy to many historical loans; each loan refers to one copy. At most one open loan per copy. |
| Members/Books–Reservations | Each member and title may have many reservations; each reservation refers to one of each.        |
| Loans–Fines                | A loan may have zero or one fine; each fine belongs to one loan.                                 |
| Fines–FinePayments         | One fine may have multiple installments; each payment belongs to one fine.                       |
| Roles–Staff                | One role can be assigned to many staff; each staff member has one role.                          |

### Relational Schema

The relational schema maps each entity and association to a relation. `PK` is a primary key, `FK` a foreign key, and `UQ` a unique constraint. The complete field/type definitions are in [`../diagrams/database_modeling.md`](../diagrams/database_modeling.md); the relationship map is in [`../diagrams/relational_schema.mmd`](../diagrams/relational_schema.mmd).

- `Members(member_id PK, membership_no UQ, first_name, last_name, email UQ, phone, address_line, city, joined_on, expires_on, status, created_at, updated_at)`
- `Books(book_id PK, isbn UQ, title, edition, publication_year, language_code, description, publisher_id FK → Publishers.publisher_id, category_id FK → Categories.category_id, status, created_at, updated_at)`
- `Authors(author_id PK, author_name, birth_date)`
- `Categories(category_id PK, category_name, description, parent_category_id FK → Categories.category_id)`
- `Publishers(publisher_id PK, publisher_name UQ, city, country_code)`
- `BookAuthors(book_id PK/FK → Books.book_id, author_id PK/FK → Authors.author_id, author_order; UQ(book_id, author_order))`
- `BookCopies(copy_id PK, book_id FK → Books.book_id, barcode UQ, acquired_on, shelf_location, lifecycle_status)`
- `Roles(role_id PK, role_name UQ, description)`
- `Staff(staff_id PK, staff_no UQ, first_name, last_name, email UQ, role_id FK → Roles.role_id, status)`
- `CirculationPolicies(policy_id PK, policy_code, version_no, policy_name, loan_period_days, max_renewals, max_reservations, daily_fine_rate, currency_code, effective_from, effective_to; UQ(policy_code, version_no))`
- `Loans(loan_id PK, member_id FK → Members.member_id, copy_id FK → BookCopies.copy_id, policy_id FK → CirculationPolicies.policy_id, checked_out_by_staff_id FK → Staff.staff_id, returned_to_staff_id FK → Staff.staff_id, checked_out_at, due_at, returned_at, renewal_count, status)`
- `Reservations(reservation_id PK, member_id FK → Members.member_id, book_id FK → Books.book_id, placed_at, status, allocated_copy_id FK → BookCopies.copy_id, expires_at, fulfilled_at, cancelled_at)`
- `Fines(fine_id PK, loan_id FK/UQ → Loans.loan_id, assessed_amount, assessed_at, waived_at, waiver_reason)`
- `FinePayments(payment_id PK, fine_id FK → Fines.fine_id, received_by_staff_id FK → Staff.staff_id, paid_at, amount, payment_method, reference_code)`

The DDL adds the implementation-level generated column `Loans.open_copy_id` with a unique index. It contains a copy ID for open loans and `NULL` for closed loans, enforcing at most one open loan per copy while allowing multiple historical loans. MySQL supports indexes on generated columns ([generated-column documentation](https://dev.mysql.com/doc/refman/8.0/en/create-table-generated-columns.html)).

### Normalization

The detailed table-by-table analysis is in [`../diagrams/normalization.md`](../diagrams/normalization.md).

#### First Normal Form (1NF)

Each row represents one entity or association and each column stores one value at the chosen level of detail. Authors are not stored as comma-separated strings; each book-author pair has a `BookAuthors` row. Physical items are separate `BookCopies` rows, and each fine installment has its own `FinePayments` row. Under these assumptions, all 14 relations satisfy 1NF.

#### Second Normal Form (2NF)

2NF requires 1NF and no non-key attribute that depends on only part of a composite candidate key. Most tables use a single-column primary key, so partial dependency does not apply to them. `BookAuthors` is the composite-key relation: (`book_id`, `author_id`). Its `author_order` records the position of that author for that book and depends on the complete association. Book attributes remain in `Books`; author attributes remain in `Authors`. Thus, the reviewed relations satisfy 2NF.

#### Third Normal Form (3NF)

3NF requires 2NF and no non-key attribute that depends transitively on a key through another non-key attribute. Publisher and category descriptions are stored in their own relations; staff role labels/descriptions are stored in `Roles`; policy values are stored in `CirculationPolicies`. Transactions retain foreign keys and event facts rather than copying descriptive details.

Fine liability is obtained through `Fines → Loans → Members`, so `Fines` does not duplicate `member_id`. Payments are separate rows and paid-to-date is derived. `assessed_amount` and `due_at` are intentional historical snapshots: they record the amount and deadline applied at the time, even if policy changes later.

The model was refined to avoid update anomalies: `Authors` has one canonical `author_name`; copy availability is derived from lifecycle state and open loans; fine payment state is derived from assessed amount, payments, and waiver data; roles are normalized into `Roles`; and policies are versioned by (`policy_code`, `version_no`).

#### Dependency and Anomaly Analysis

- **Partial dependency:** None remains. In `BookAuthors`, `author_order` depends on the full (`book_id`, `author_id`) association. Title and author attributes are stored in their respective relations.
- **Transitive dependency:** Publisher, category, staff-role, member, and author descriptions are not copied into dependent book or transaction rows. For example, `staff_id → role_id → role_name` is split across `Staff` and `Roles`.
- **Data redundancy:** Descriptive facts and payment totals are not duplicated. `assessed_amount` and `due_at` remain as transaction snapshots, not accidental duplicate current values.
- **Update anomaly:** Publisher, author, and role descriptions are updated once in their owning relations. Availability and fine payment states are derived instead of maintained in duplicate fields.
- **Insert anomaly:** Authors, categories, publishers, books, roles, members, and policy versions can be created before transactions exist. A fine may exist before its first payment. Associations require their parent records.
- **Delete anomaly:** Deleting a `BookAuthors` link does not delete either entity. Removing a payment does not delete its fine. Restrictive foreign keys preserve referenced circulation history; catalog records should normally be retired rather than physically deleted once referenced.

These conclusions depend on current scope assumptions, particularly one primary category and at most one publisher per title. Multiple classifications or contact values would require child/associative relations rather than repeating columns.

## Database Implementation

### DDL and Data Scripts

Implementation artifacts are organized in `database/`:

1. [`01_create_database.sql`](../database/01_create_database.sql) creates `library_management_system` with `utf8mb4` defaults.
2. [`02_create_tables.sql`](../database/02_create_tables.sql) defines 14 InnoDB tables, keys, unique constraints, foreign keys, and checks. Creation order follows FK dependencies.
3. [`03_insert_data.sql`](../database/03_insert_data.sql) inserts sample rows in parent-before-child order and wraps inserts in a transaction.
4. [`04_queries.sql`](../database/04_queries.sql) contains retrieval and data-manipulation examples.
5. [`05_test_queries.sql`](../database/05_test_queries.sql) contains metadata, seed-count, join, aggregation, duplicate-email, and foreign-key test steps.

The seed script is written to include at least 20 books, 15 members, 10 authors, five categories, five publishers, and 20 loans. It also includes physical copies, staff and roles, policy versions, author links, reservations, fines, and payment installments. These are script contents; insertion into a live MySQL server has not been confirmed.

### Keys and Integrity Constraints

Each of the 14 tables has a primary key. Foreign keys connect books to publishers/categories, author links to both parent entities, copies to titles, staff to roles, loans to members/copies/policies/staff, reservations to members/titles and optional allocated copies, fines to loans, and payments to fines/staff. The `BookAuthors` composite key prevents duplicate links; a unique (`book_id`, `author_order`) constraint prevents repeated author positions. Unique membership numbers, optional member emails, ISBNs, copy barcodes, staff numbers, and role names provide candidate keys.

The schema constrains states, date order, and positive monetary amounts; prevents more than one open loan per copy; and ensures an allocated reservation copy belongs to the requested title. Restrictive foreign-key behavior protects history. Currency is stored on policy versions; seed examples assume TRY and must be changed if the library uses another currency.

### Implementation and Test Status

**Database implementation tests were not executed.** No `mysql`, `mysqlsh`, or `mariadb` client, Docker/Podman runtime, or running MySQL service was available when the test plan was prepared. Therefore, this report does not claim that tables were successfully created, sample inserts succeeded, or queries passed at runtime. [`implementation.md`](implementation.md) lists the checks as not executed.

The prepared test plan checks the 14 expected tables and PKs, lists 18 expected FK constraints, counts required seed rows, exercises `INNER JOIN`, `LEFT JOIN`, `GROUP BY` and `HAVING`, and attempts duplicate-email and nonexistent-copy loan inserts. These checks remain pending. Use MySQL 8.0.16 or later for enforced `CHECK` constraints ([official documentation](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html)).

## Information Retrieval Queries

The project contains 24 numbered examples in [`04_queries.sql`](../database/04_queries.sql), with explanations in [`query_explanations.md`](query_explanations.md). MySQL `SELECT` supports clauses such as `WHERE`, `GROUP BY`, `HAVING`, and `ORDER BY`; `HAVING` filters aggregate groups ([SELECT Statement](https://dev.mysql.com/doc/refman/8.0/en/select.html)). `INNER JOIN` and outer joins combine related records while differing in how unmatched rows are retained ([JOIN Clause](https://dev.mysql.com/doc/refman/8.0/en/join.html)). `COUNT`, `SUM`, and `AVG` summarize sets of values and are commonly used with grouping ([Aggregate Functions](https://dev.mysql.com/doc/refman/8.0/en/aggregate-functions.html)). A subquery is a `SELECT` nested in another statement and may be scalar, correlated, or used with `EXISTS` ([Subqueries](https://dev.mysql.com/doc/refman/8.0/en/subqueries.html)).

| IDs     | SQL concepts                               | Purpose                                                               |
| ------- | ------------------------------------------ | --------------------------------------------------------------------- |
| Q01–Q02 | `SELECT`, `WHERE`, `ORDER BY`, `LIKE`      | List active titles and search by keyword.                             |
| Q03–Q04 | `INNER JOIN`                               | Show publisher/category labels and author credits through the bridge. |
| Q05     | `LEFT JOIN`, `CASE`                        | Derive copy availability from open-loan presence.                     |
| Q06     | `INNER JOIN`, filter, sort                 | Retrieve one member's loan history with title and copy data.          |
| Q07     | `LEFT JOIN` anti-join                      | Find members without loan records.                                    |
| Q08     | Filter/date comparison                     | Find open loans past due at execution time.                           |
| Q09–Q11 | `COUNT`, `GROUP BY`, `HAVING`, `LEFT JOIN` | Count loans, copies, and titles by member, book, and category.        |
| Q12–Q13 | `SUM`, `COALESCE`, `LEFT JOIN`             | Summarize assessed fines and payment installments/balances.           |
| Q14     | `AVG`, `TIMESTAMPDIFF`                     | Calculate average elapsed duration for returned loans.                |
| Q15–Q16 | Scalar and `EXISTS` subqueries             | Compare publication years with an average and find late returns.      |
| Q17–Q19 | `COUNT`, `GROUP BY`, joins                 | Summarize reservation states, staff checkouts, and authors per title. |
| Q20–Q21 | Correlated subqueries, `MAX`, `COUNT`      | Select the latest policy version and titles with open loans.          |
| Q22     | `UPDATE`                                   | Change one barcode-selected copy's shelf location.                    |
| Q23     | `INSERT ... SELECT`, `NOT EXISTS`          | Insert a reservation only if no queued/ready duplicate exists.        |
| Q24     | `DELETE`, date filter                      | Remove only cancelled/expired reservations older than one year.       |

**Join example:** connect a title to its publisher and primary category. Inner joins return titles with both referenced records.

```sql
SELECT b.book_id, b.title, p.publisher_name, c.category_name
FROM Books AS b
INNER JOIN Publishers AS p ON p.publisher_id = b.publisher_id
INNER JOIN Categories AS c ON c.category_id = b.category_id
ORDER BY c.category_name, b.title;
```

**Aggregation example:** count loans per member, then use `HAVING` to retain groups with at least two loans.

```sql
SELECT m.member_id, m.membership_no, COUNT(l.loan_id) AS loan_count
FROM Members AS m
INNER JOIN Loans AS l ON l.member_id = m.member_id
GROUP BY m.member_id, m.membership_no
HAVING COUNT(l.loan_id) >= 2
ORDER BY loan_count DESC;
```

**Subquery example:** find books published later than the average non-null publication year.

```sql
SELECT book_id, title, publication_year
FROM Books
WHERE publication_year > (
    SELECT AVG(publication_year)
    FROM Books
    WHERE publication_year IS NOT NULL
);
```

The data-changing examples have narrow filters. Q22 targets a unique barcode. Q23 uses `NOT EXISTS` to avoid a queued/ready duplicate. Q24 limits deletion to cancelled or expired reservations older than the retention period. These are examples, not executed operations; review business rules and affected rows before use.

## Application Modeling (Optional)

The optional interface is a presentation demo rather than a full application design: it provides a UI over read-only database queries, but no application component diagram or service API has been designed. It does not implement authentication or authorization workflows; the database requirements identify staff roles, but application-level access control remains outside the demo's scope.

## Application Implementation (Optional)

The repository includes database design documents, SQL scripts, query examples, a test plan, and a lightweight read-only Flask demo. The demo is an optional presentation layer: it reads existing records and does not add or alter database tables or perform data-changing operations.

## References

### Official Technical Documentation

1. Oracle. _MySQL 8.0 Reference Manual: Data Types_. <https://dev.mysql.com/doc/refman/8.0/en/data-types.html>. Accessed 18 November 2026.
2. Oracle. _MySQL 8.0 Reference Manual: CHECK Constraints_. <https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html>. Accessed 18 November 2026.
3. Oracle. _MySQL 8.0 Reference Manual: FOREIGN KEY Constraints_. <https://dev.mysql.com/doc/refman/8.0/en/create-table-foreign-keys.html>. Accessed 18 November 2026.
4. Oracle. _MySQL 8.0 Reference Manual: CREATE TABLE Statement_. <https://dev.mysql.com/doc/refman/8.0/en/create-table.html>. Accessed 18 November 2026.
5. Oracle. _MySQL 8.0 Reference Manual: CREATE TABLE and Generated Columns_. <https://dev.mysql.com/doc/refman/8.0/en/create-table-generated-columns.html>. Accessed 18 November 2026.
6. Oracle. _MySQL 8.0 Reference Manual: SELECT Statement_. <https://dev.mysql.com/doc/refman/8.0/en/select.html>. Accessed 18 November 2026.
7. Oracle. _MySQL 8.0 Reference Manual: JOIN Clause_. <https://dev.mysql.com/doc/refman/8.0/en/join.html>. Accessed 18 November 2026.
8. Oracle. _MySQL 8.0 Reference Manual: Aggregate Function Descriptions_. <https://dev.mysql.com/doc/refman/8.0/en/aggregate-functions.html>. Accessed 18 November 2026.
9. Oracle. _MySQL 8.0 Reference Manual: Subqueries_. <https://dev.mysql.com/doc/refman/8.0/en/subqueries.html>. Accessed 18 November 2026.

### Project Artifacts

- Requirements: [`requirements.md`](requirements.md).
- Database model and fields: [`../diagrams/database_modeling.md`](../diagrams/database_modeling.md).
- Normalization review: [`../diagrams/normalization.md`](../diagrams/normalization.md).
- DDL, seed data, queries, and test plan: [`../database/`](../database/).
