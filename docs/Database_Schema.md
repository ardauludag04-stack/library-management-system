# Database Schema — Library Management System

## 1. Database Overview

The schema is defined in [`database/02_create_tables.sql`](../database/02_create_tables.sql) for the `library_management_system` database. It uses InnoDB tables and models a library catalog, physical copies, members, staff, circulation policies, loans, reservations, fines, and payments.

The DDL declares **14 tables and 100 columns**. It defines **18 foreign-key constraints**, covering **19 foreign-key column references** because the reservation allocation constraint is composite. Column names, SQL types, nullability, keys, defaults, generated expressions, and constraints below follow the DDL.

## 2. Database Design

- A `Books` row describes a bibliographic title or edition; `BookCopies` rows describe physical inventory items.
- Authors are stored separately from books. `BookAuthors` associates them and records an author order.
- Member, staff, publisher, category, and circulation-policy facts are kept in their respective tables and referenced by transactions.
- `Loans`, `Reservations`, `Fines`, and `FinePayments` represent separate transaction records.
- Availability is not stored as a loan-status value in `BookCopies`; loan state and copy lifecycle are separate. `Loans.open_copy_id` is generated from an open loan and is unique.
- All declared foreign keys use `ON UPDATE RESTRICT ON DELETE RESTRICT`.

The table-count breakdown is:

| Table | Columns |
|---|---:|
| `Roles` | 3 |
| `Staff` | 7 |
| `Members` | 13 |
| `Categories` | 4 |
| `Publishers` | 4 |
| `Authors` | 3 |
| `Books` | 12 |
| `BookAuthors` | 3 |
| `BookCopies` | 6 |
| `CirculationPolicies` | 11 |
| `Loans` | 12 |
| `Reservations` | 9 |
| `Fines` | 6 |
| `FinePayments` | 7 |
| **Total** | **100** |

## 3. Table Descriptions

`NULL` in the Null column means the DDL explicitly permits a null value; `NOT NULL` means a value is required. A default or generated expression is shown separately. `UQ` denotes a unique constraint.

### 3.1 `Roles` — staff role definitions (3 columns)

Stores reusable role names and descriptions.

**Primary key:** `role_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `role_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `role_name` | `VARCHAR(50)` | NOT NULL | UQ: `uq_roles_role_name` |
| `description` | `VARCHAR(250)` | NULL | — |

### 3.2 `Staff` — staff records (7 columns)

Stores staff identity, contact, status, and assigned role.

**Primary key:** `staff_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `staff_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `staff_no` | `VARCHAR(20)` | NOT NULL | UQ: `uq_staff_staff_no` |
| `first_name` | `VARCHAR(80)` | NOT NULL | — |
| `last_name` | `VARCHAR(80)` | NOT NULL | — |
| `email` | `VARCHAR(254)` | NULL | UQ: `uq_staff_email` |
| `role_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Roles.role_id` |
| `status` | `VARCHAR(20)` | NOT NULL | Default: `'active'` |

### 3.3 `Members` — member records (13 columns)

Stores membership, contact, and membership-period details.

**Primary key:** `member_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `member_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `membership_no` | `VARCHAR(20)` | NOT NULL | UQ: `uq_members_membership_no` |
| `first_name` | `VARCHAR(80)` | NOT NULL | — |
| `last_name` | `VARCHAR(80)` | NOT NULL | — |
| `email` | `VARCHAR(254)` | NULL | UQ: `uq_members_email` |
| `phone` | `VARCHAR(30)` | NULL | — |
| `address_line` | `VARCHAR(200)` | NULL | — |
| `city` | `VARCHAR(100)` | NULL | — |
| `joined_on` | `DATE` | NOT NULL | — |
| `expires_on` | `DATE` | NULL | — |
| `status` | `VARCHAR(20)` | NOT NULL | Default: `'active'` |
| `created_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP` |
| `updated_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP`; updates to `CURRENT_TIMESTAMP` on row update |

### 3.4 `Categories` — hierarchical book categories (4 columns)

Stores category names, descriptions, and an optional parent category.

**Primary key:** `category_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `category_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `category_name` | `VARCHAR(100)` | NOT NULL | — |
| `description` | `VARCHAR(500)` | NULL | — |
| `parent_category_id` | `BIGINT UNSIGNED` | NULL | FK → `Categories.category_id` |

The DDL does not declare a `UNIQUE` constraint on `category_name`.

### 3.5 `Publishers` — publisher records (4 columns)

Stores publisher information referenced by books.

**Primary key:** `publisher_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `publisher_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `publisher_name` | `VARCHAR(200)` | NOT NULL | UQ: `uq_publishers_name` |
| `city` | `VARCHAR(100)` | NULL | — |
| `country_code` | `CHAR(2)` | NULL | — |

### 3.6 `Authors` — author records (3 columns)

Stores a canonical author name and optional birth date.

**Primary key:** `author_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `author_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `author_name` | `VARCHAR(200)` | NOT NULL | — |
| `birth_date` | `DATE` | NULL | — |

### 3.7 `Books` — bibliographic titles and editions (12 columns)

Stores title-level catalog data. Physical items are stored in `BookCopies`.

**Primary key:** `book_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `book_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `isbn` | `VARCHAR(17)` | NULL | UQ: `uq_books_isbn` |
| `title` | `VARCHAR(255)` | NOT NULL | — |
| `edition` | `VARCHAR(50)` | NULL | — |
| `publication_year` | `SMALLINT UNSIGNED` | NULL | — |
| `language_code` | `VARCHAR(10)` | NULL | — |
| `description` | `TEXT` | NULL | — |
| `publisher_id` | `BIGINT UNSIGNED` | NULL | FK → `Publishers.publisher_id` |
| `category_id` | `BIGINT UNSIGNED` | NULL | FK → `Categories.category_id` |
| `status` | `VARCHAR(20)` | NOT NULL | Default: `'active'` |
| `created_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP` |
| `updated_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP`; updates to `CURRENT_TIMESTAMP` on row update |

### 3.8 `BookAuthors` — book/author association (3 columns)

Associates books and authors and records the author's order for a book.

**Composite primary key:** (`book_id`, `author_id`)

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `book_id` | `BIGINT UNSIGNED` | NOT NULL | PK component; FK → `Books.book_id` |
| `author_id` | `BIGINT UNSIGNED` | NOT NULL | PK component; FK → `Authors.author_id` |
| `author_order` | `SMALLINT UNSIGNED` | NOT NULL | UQ component with `book_id`: `uq_bookauthors_order` |

The unique constraint is `UNIQUE (book_id, author_order)`.

### 3.9 `BookCopies` — physical book copies (6 columns)

Stores each physical item, its barcode, location, acquisition date, and lifecycle state.

**Primary key:** `copy_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `copy_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT`; also part of UQ (`copy_id`, `book_id`) |
| `book_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Books.book_id`; also part of UQ (`copy_id`, `book_id`) |
| `barcode` | `VARCHAR(50)` | NOT NULL | UQ: `uq_bookcopies_barcode` |
| `acquired_on` | `DATE` | NULL | — |
| `shelf_location` | `VARCHAR(100)` | NULL | — |
| `lifecycle_status` | `VARCHAR(20)` | NOT NULL | Default: `'in_service'` |

`uq_bookcopies_copy_book` declares `UNIQUE (copy_id, book_id)`. It supports the composite foreign key in `Reservations`.

### 3.10 `CirculationPolicies` — versioned circulation rules (11 columns)

Stores each policy version, including loan, renewal, reservation, and fine parameters.

**Primary key:** `policy_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `policy_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `policy_code` | `VARCHAR(30)` | NOT NULL | UQ component with `version_no`: `uq_policy_code_version` |
| `version_no` | `SMALLINT UNSIGNED` | NOT NULL | UQ component with `policy_code`: `uq_policy_code_version` |
| `policy_name` | `VARCHAR(100)` | NOT NULL | — |
| `loan_period_days` | `SMALLINT UNSIGNED` | NOT NULL | — |
| `max_renewals` | `TINYINT UNSIGNED` | NOT NULL | — |
| `max_reservations` | `SMALLINT UNSIGNED` | NOT NULL | — |
| `daily_fine_rate` | `DECIMAL(8,2)` | NOT NULL | — |
| `currency_code` | `CHAR(3)` | NOT NULL | — |
| `effective_from` | `DATE` | NOT NULL | — |
| `effective_to` | `DATE` | NULL | — |

The unique constraint is `UNIQUE (policy_code, version_no)`.

### 3.11 `Loans` — checkout and return transactions (12 columns)

Stores a member's loan of a physical copy, the policy version applied, and staff references for checkout and return.

**Primary key:** `loan_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `loan_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `member_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Members.member_id` |
| `copy_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `BookCopies.copy_id` |
| `policy_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `CirculationPolicies.policy_id` |
| `checked_out_by_staff_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Staff.staff_id` |
| `returned_to_staff_id` | `BIGINT UNSIGNED` | NULL | FK → `Staff.staff_id` |
| `checked_out_at` | `DATETIME` | NOT NULL | — |
| `due_at` | `DATETIME` | NOT NULL | — |
| `returned_at` | `DATETIME` | NULL | — |
| `renewal_count` | `TINYINT UNSIGNED` | NOT NULL | Default: `0` |
| `status` | `VARCHAR(20)` | NOT NULL | Default: `'open'` |
| `open_copy_id` | `BIGINT UNSIGNED` | Generated; expression may return NULL | Stored generated column; UQ: `uq_loans_one_open_per_copy`; value is `copy_id` when `status = 'open'`, otherwise `NULL` |

The unique generated key permits historical non-open loans for a copy while restricting a copy to at most one open loan.

### 3.12 `Reservations` — member title reservations (9 columns)

Stores a member's request for a book and, optionally, an allocated physical copy.

**Primary key:** `reservation_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `reservation_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `member_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Members.member_id` |
| `book_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Books.book_id`; also component of the composite allocation FK |
| `placed_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP` |
| `status` | `VARCHAR(20)` | NOT NULL | Default: `'queued'` |
| `allocated_copy_id` | `BIGINT UNSIGNED` | NULL | Component of FK (`allocated_copy_id`, `book_id`) → `BookCopies` (`copy_id`, `book_id`) |
| `expires_at` | `DATETIME` | NULL | — |
| `fulfilled_at` | `DATETIME` | NULL | — |
| `cancelled_at` | `DATETIME` | NULL | — |

### 3.13 `Fines` — assessed fines (6 columns)

Stores an assessed fine for a loan and optional waiver details.

**Primary key:** `fine_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `fine_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `loan_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Loans.loan_id`; UQ: `uq_fines_loan` |
| `assessed_amount` | `DECIMAL(10,2)` | NOT NULL | — |
| `assessed_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP` |
| `waived_at` | `DATETIME` | NULL | — |
| `waiver_reason` | `VARCHAR(500)` | NULL | — |

### 3.14 `FinePayments` — fine payment installments (7 columns)

Stores each payment installment as a separate row, preserving payment history.

**Primary key:** `payment_id`

| Column | SQL type | Null | Key / additional definition |
|---|---|---|---|
| `payment_id` | `BIGINT UNSIGNED` | NOT NULL | PK; `AUTO_INCREMENT` |
| `fine_id` | `BIGINT UNSIGNED` | NOT NULL | FK → `Fines.fine_id` |
| `received_by_staff_id` | `BIGINT UNSIGNED` | NULL | FK → `Staff.staff_id` |
| `paid_at` | `DATETIME` | NOT NULL | Default: `CURRENT_TIMESTAMP` |
| `amount` | `DECIMAL(10,2)` | NOT NULL | — |
| `payment_method` | `VARCHAR(30)` | NULL | — |
| `reference_code` | `VARCHAR(100)` | NULL | — |

## 4. Relationships

### One-to-one

- **`Loans` to `Fines`:** a loan may have zero or one fine. Each fine belongs to exactly one loan. This follows from `Fines.loan_id` being both `NOT NULL` and `UNIQUE` and referencing `Loans.loan_id`.

### One-to-many

| Parent | Child | Cardinality and constraint |
|---|---|---|
| `Roles` | `Staff` | Each staff row references one required role; a role can be referenced by many staff rows. |
| `Members` | `Loans` | Each loan references one required member; a member can have many loans. |
| `BookCopies` | `Loans` | Each loan references one required copy; a copy can have loan history. |
| `CirculationPolicies` | `Loans` | Each loan references one required policy version; a policy version can be referenced by many loans. |
| `Staff` | `Loans` (checkout) | Each loan requires one checkout staff member; a staff member can check out many loans. |
| `Staff` | `Loans` (return) | The return staff reference is optional on a loan; a staff member can record many returns. |
| `Publishers` | `Books` | A book may reference zero or one publisher; a publisher can be referenced by many books. |
| `Categories` | `Books` | A book may reference zero or one category; a category can classify many books. |
| `Categories` | `Categories` | A category may reference zero or one parent; a parent may have many child categories. |
| `Books` | `BookCopies` | Each copy references one required book; a book can have many copies. |
| `Books` | `BookAuthors` | Each association row references one book; a book can have many association rows. |
| `Authors` | `BookAuthors` | Each association row references one author; an author can have many association rows. |
| `Members` | `Reservations` | Each reservation references one required member; a member can place many reservations. |
| `Books` | `Reservations` | Each reservation references one required book; a book can have many reservations. |
| `BookCopies` | `Reservations` | A reservation may have no allocated copy or an allocated copy; a copy can be referenced by reservation history. The allocation uses a composite FK. |
| `Fines` | `FinePayments` | Each payment references one required fine; a fine can have many payment rows. |
| `Staff` | `FinePayments` | A payment may reference zero or one receiving staff member; a staff member can be referenced by many payments. |

### Many-to-many

`Books` and `Authors` have a logical many-to-many relationship implemented through `BookAuthors`. Each `BookAuthors` row references exactly one book and one author. Its primary key is (`book_id`, `author_id`); there is no direct foreign key between `Books` and `Authors`.

### Composite foreign key

`Reservations` declares:

```sql
FOREIGN KEY (allocated_copy_id, book_id)
    REFERENCES BookCopies (copy_id, book_id)
```

The referenced pair is supported by `BookCopies` constraint `UNIQUE (copy_id, book_id)`. `Reservations.book_id` also has a separate foreign key to `Books.book_id`. Together, these constraints ensure that a non-null allocated copy belongs to the book requested by that reservation. Because `allocated_copy_id` is nullable, a reservation may remain unallocated.

## 5. Constraints and Data Integrity

### Primary keys and unique constraints

- Every table has a primary key. `BookAuthors` uses the composite primary key (`book_id`, `author_id`); the other 13 tables use a single-column primary key.
- Unique constraints are declared on `Roles.role_name`; `Staff.staff_no` and `Staff.email`; `Members.membership_no` and `Members.email`; `Publishers.publisher_name`; `Books.isbn`; `BookAuthors(book_id, author_order)`; `BookCopies.barcode` and `BookCopies(copy_id, book_id)`; `CirculationPolicies(policy_code, version_no)`; `Loans.open_copy_id`; and `Fines.loan_id`.
- Nullable unique columns such as the member and staff email fields may contain `NULL`; uniqueness applies to non-null values under MySQL unique-key semantics.

### Foreign keys

The DDL defines **18 FK constraints**. They are:

1. `Staff.role_id` → `Roles.role_id`
2. `Categories.parent_category_id` → `Categories.category_id`
3. `Books.publisher_id` → `Publishers.publisher_id`
4. `Books.category_id` → `Categories.category_id`
5. `BookAuthors.book_id` → `Books.book_id`
6. `BookAuthors.author_id` → `Authors.author_id`
7. `BookCopies.book_id` → `Books.book_id`
8. `Loans.member_id` → `Members.member_id`
9. `Loans.copy_id` → `BookCopies.copy_id`
10. `Loans.policy_id` → `CirculationPolicies.policy_id`
11. `Loans.checked_out_by_staff_id` → `Staff.staff_id`
12. `Loans.returned_to_staff_id` → `Staff.staff_id`
13. `Reservations.member_id` → `Members.member_id`
14. `Reservations.book_id` → `Books.book_id`
15. `Reservations(allocated_copy_id, book_id)` → `BookCopies(copy_id, book_id)` — composite FK
16. `Fines.loan_id` → `Loans.loan_id`
17. `FinePayments.fine_id` → `Fines.fine_id`
18. `FinePayments.received_by_staff_id` → `Staff.staff_id`

The composite FK has two local column references, so the 18 constraints contain 19 FK column references in total. Every FK declares restrictive update and delete actions.

### Check constraints

The DDL declares these `CHECK` rules:

- `Staff.status`: `active` or `disabled`.
- `Members.status`: `active`, `suspended`, or `inactive`; `expires_on` must be null or on/after `joined_on`.
- `Books.status`: `active` or `withdrawn`; `publication_year` must be null or between 1000 and 9999.
- `BookCopies.lifecycle_status`: `in_service`, `repair`, `lost`, or `withdrawn`.
- `CirculationPolicies.loan_period_days` must be positive, `daily_fine_rate` non-negative, and `effective_to` null or on/after `effective_from`.
- `Loans.status`: `open`, `returned`, or `lost`; due/return timestamps cannot precede checkout, and `returned_at` must agree with the declared return state.
- `Reservations.status`: `queued`, `ready`, `fulfilled`, `cancelled`, or `expired`.
- `Fines.assessed_amount` must be positive; `waived_at` and `waiver_reason` must either both be null or both be non-null.
- `FinePayments.amount` must be positive.

MySQL enforces `CHECK` constraints beginning with version 8.0.16; use MySQL 8.0.16 or later for the declared checks to be enforced.

### Defaults and generated values

- Auto-increment identifiers are used for each table's surrogate key, except the composite key in `BookAuthors` (which has no generated identifier).
- Defaults are declared for member/staff/book status values where shown above, `BookCopies.lifecycle_status`, `Loans.renewal_count` and `Loans.status`, and creation/recording timestamps in `Members`, `Books`, `Reservations`, `Fines`, and `FinePayments`.
- `Loans.open_copy_id` is a stored generated column: it equals `copy_id` when the loan status is `open`, otherwise it is `NULL`. Its unique key enforces at most one open loan per physical copy.

## 6. Normalization Overview

The companion [`diagrams/normalization.md`](../diagrams/normalization.md) contains the project's dependency and anomaly review. It assesses the corrected relational design against 1NF, 2NF, and 3NF. The structures visible in the DDL that support that review include:

- one row per entity or transaction, with repeating authors, copies, loans, reservations, and payment installments represented as related rows;
- descriptive data separated into reference tables such as `Authors`, `Publishers`, `Categories`, and `Roles`;
- `BookAuthors` resolving the Books–Authors many-to-many association;
- `BookCopies` separating physical inventory from title-level `Books` data;
- `FinePayments` storing installments separately from `Fines`; and
- `CirculationPolicies` retaining policy versions referenced by loans.

These are documented design choices, not a new independent proof of every functional dependency. The normalization review is the source for the project's formal 1NF/2NF/3NF assessment; the DDL is the source for the implemented columns and constraints.
