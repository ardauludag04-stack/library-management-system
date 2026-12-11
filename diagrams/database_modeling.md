# Database Modeling — Library Management System

## Scope and modeling decisions

This design models the nine proposed entities and adds supporting entities required by the approved requirements: `BookCopies` (physical items), `Staff` and `Roles` (transaction accountability and shared role definitions), `FinePayments` (installments), and `CirculationPolicies` (versioned historical rules). SQL DDL and seed scripts are in `database/`; they have not been executed and no database has been created.

A `Books` row represents a bibliographic title/edition, while `BookCopies` represents each physical item. Loans reference copies; reservations reference titles because a member reserves a title rather than a particular copy. Author/title is many-to-many and is resolved by `BookAuthors`. A book is assigned one primary category and one publisher in this version; the model can be extended if the library requires multiple categories or publishers per title.

## Entity definitions

Types below are proposed MySQL column types. `PK` marks a primary key, `FK` a foreign key, and `UQ` a uniqueness constraint. Unless marked nullable, fields are required. Status values and integrity constraints are documented in the SQL DDL; review them before execution.

### Members

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| member_id | BIGINT UNSIGNED | PK | Internal member identifier. |
| membership_no | VARCHAR(20) | UQ, required | Human-readable membership number. |
| first_name | VARCHAR(80) | required | Member given name. |
| last_name | VARCHAR(80) | required | Member family name. |
| email | VARCHAR(254) | UQ, nullable | Email contact; unique when supplied. |
| phone | VARCHAR(30) | nullable | Telephone contact. |
| address_line | VARCHAR(200) | nullable | Street address. |
| city | VARCHAR(100) | nullable | City or locality. |
| joined_on | DATE | required | Membership start date. |
| expires_on | DATE | nullable | Expiration date, if membership expires. |
| status | VARCHAR(20) | required | Membership state, such as active, suspended, or inactive. |
| created_at | DATETIME | required | Record creation time. |
| updated_at | DATETIME | required | Last record update time. |

**Relationships:** One member may have many loans, reservations, and fines (through loans); each loan and reservation belongs to one member.

### Books

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| book_id | BIGINT UNSIGNED | PK | Internal bibliographic-record identifier. |
| isbn | VARCHAR(17) | UQ, nullable | ISBN-10 or ISBN-13, optionally including hyphens. |
| title | VARCHAR(255) | required | Book title. |
| edition | VARCHAR(50) | nullable | Edition statement. |
| publication_year | SMALLINT UNSIGNED | nullable | Publication year. |
| language_code | VARCHAR(10) | nullable | Language tag, for example `en` or `tr-TR`. |
| description | TEXT | nullable | Catalog description. |
| publisher_id | BIGINT UNSIGNED | FK, nullable | Publisher reference. |
| category_id | BIGINT UNSIGNED | FK, nullable | Primary category reference. |
| status | VARCHAR(20) | required | Catalog state, such as active or withdrawn. |
| created_at | DATETIME | required | Record creation time. |
| updated_at | DATETIME | required | Last record update time. |

**Relationships:** A book may have many physical copies, authors through `BookAuthors`, and reservations. Each book has zero or one publisher and zero or one primary category in this version.

### Authors

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| author_id | BIGINT UNSIGNED | PK | Internal author identifier. |
| author_name | VARCHAR(200) | required | Canonical catalog display name, stored once. |
| birth_date | DATE | nullable | Author birth date, when known and required by cataloging. |

**Relationships:** Authors and books have an N-N relationship resolved by `BookAuthors`.
### Categories

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| category_id | BIGINT UNSIGNED | PK | Internal category identifier. |
| category_name | VARCHAR(100) | required | Category label. |
| description | VARCHAR(500) | nullable | Category description. |
| parent_category_id | BIGINT UNSIGNED | FK, nullable | Optional parent category for a hierarchy; references `Categories.category_id`. |

**Relationships:** One category may classify many books and may have many child categories; each book has at most one primary category in this version. Category names should be unique within the same parent category.

### Publishers

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| publisher_id | BIGINT UNSIGNED | PK | Internal publisher identifier. |
| publisher_name | VARCHAR(200) | UQ, required | Publisher name. |
| city | VARCHAR(100) | nullable | Publisher city. |
| country_code | CHAR(2) | nullable | ISO 3166-1 alpha-2 country code, when known. |

**Relationships:** One publisher may publish many books; a book references at most one publisher in this version.

### BookAuthors

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| book_id | BIGINT UNSIGNED | PK, FK | References `Books.book_id`. |
| author_id | BIGINT UNSIGNED | PK, FK | References `Authors.author_id`. |
| author_order | SMALLINT UNSIGNED | required | Author display order within a book. |

**Primary key:** (`book_id`, `author_id`). Add a unique constraint on (`book_id`, `author_order`) so author positions cannot repeat within one book. **Relationships:** This associative table resolves the N-N relationship between books and authors. `author_order` is specific to an author-book association.

### BookCopies *(supporting table)*

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| copy_id | BIGINT UNSIGNED | PK | Internal physical-copy identifier. |
| book_id | BIGINT UNSIGNED | FK, required | Bibliographic title to which this copy belongs. |
| barcode | VARCHAR(50) | UQ, required | Unique physical-copy barcode or inventory code. |
| acquired_on | DATE | nullable | Acquisition date, if known. |
| shelf_location | VARCHAR(100) | nullable | Current shelf or storage location. |
| lifecycle_status | VARCHAR(20) | required | Physical lifecycle state, such as in_service, repair, lost, or withdrawn. Availability/on-loan state is derived from the existence of an open loan. |

**Relationships:** One book has zero or many copies. Each loan references one physical copy; a copy has a history of loans over time. A copy may be available only when it is in service and has no open loan.

### Staff *(supporting table)*

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| staff_id | BIGINT UNSIGNED | PK | Internal staff identifier. |
| staff_no | VARCHAR(20) | UQ, required | Unique staff number. |
| first_name | VARCHAR(80) | required | Staff given name. |
| last_name | VARCHAR(80) | required | Staff family name. |
| email | VARCHAR(254) | UQ, nullable | Staff contact/login email, if used. |
| role_id | BIGINT UNSIGNED | FK, required | Assigned role reference. |
| status | VARCHAR(20) | required | Account state, such as active or disabled. |

**Relationships:** Each staff member has one role. A role may be assigned to many staff members. A staff member may record many loans and fine payments. Loan checkout staff is required; return staff is optional until a return is recorded.

### Roles *(supporting table)*

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| role_id | BIGINT UNSIGNED | PK | Internal role identifier. |
| role_name | VARCHAR(50) | UQ, required | Stable role name, such as librarian or administrator. |
| description | VARCHAR(250) | nullable | Human-readable role description. |

**Relationships:** One role may be assigned to many staff members. If the project later stores individual permissions per role, those permissions should be modeled as separate rows and a role-permission associative table rather than a multivalued field.
### CirculationPolicies *(supporting table)*

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| policy_id | BIGINT UNSIGNED | PK | Internal policy identifier. |
| policy_code | VARCHAR(30) | required | Stable policy family identifier. |
| version_no | SMALLINT UNSIGNED | required | Version number within the policy family; unique with policy_code. |
| policy_name | VARCHAR(100) | required | Human-readable name for this policy version. |
| loan_period_days | SMALLINT UNSIGNED | required | Standard loan duration. |
| max_renewals | TINYINT UNSIGNED | required | Maximum permitted renewals. |
| max_reservations | SMALLINT UNSIGNED | required | Reservation limit under this policy. |
| daily_fine_rate | DECIMAL(8,2) | required | Fine rate per overdue day. |
| currency_code | CHAR(3) | required | ISO currency code used for the fine rate and associated fine/payment amounts. |
| effective_from | DATE | required | Policy start date. |
| effective_to | DATE | nullable | Policy end date; null means no scheduled end. |

**Candidate key:** (`policy_code`, `version_no`). **Relationships:** One policy version may be referenced by many loans; each loan records the exact version used so later policy changes do not rewrite transaction context.

### Loans

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| loan_id | BIGINT UNSIGNED | PK | Internal loan-transaction identifier. |
| member_id | BIGINT UNSIGNED | FK, required | Member borrowing the copy. |
| copy_id | BIGINT UNSIGNED | FK, required | Physical copy being borrowed. |
| policy_id | BIGINT UNSIGNED | FK, required | Circulation policy applied to this loan. |
| checked_out_by_staff_id | BIGINT UNSIGNED | FK, required | Staff member recording checkout. |
| returned_to_staff_id | BIGINT UNSIGNED | FK, nullable | Staff member recording the return. |
| checked_out_at | DATETIME | required | Checkout date and time. |
| due_at | DATETIME | required | Due date and time. |
| returned_at | DATETIME | nullable | Actual return date and time. |
| renewal_count | TINYINT UNSIGNED | required | Number of renewals already applied. |
| status | VARCHAR(20) | required | Loan state, such as open, returned, or lost. |

**Relationships:** Each loan belongs to one member, one copy, one policy, and one checkout staff member. A loan may have zero or one fine; a copy and member may each have many loans over time.

### Reservations

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| reservation_id | BIGINT UNSIGNED | PK | Internal reservation identifier. |
| member_id | BIGINT UNSIGNED | FK, required | Member making the reservation. |
| book_id | BIGINT UNSIGNED | FK, required | Requested title. |
| placed_at | DATETIME | required | Reservation creation time; used with reservation_id to order the queue. |
| status | VARCHAR(20) | required | Reservation state, such as queued, ready, fulfilled, cancelled, or expired. |
| allocated_copy_id | BIGINT UNSIGNED | FK, nullable | Copy allocated when the reservation becomes ready. |
| expires_at | DATETIME | nullable | Collection deadline when a copy is allocated. |
| fulfilled_at | DATETIME | nullable | Time the reservation was fulfilled. |
| cancelled_at | DATETIME | nullable | Time the reservation was cancelled. |

**Relationships:** A member may place many reservations and a book may have many reservations. A reservation may be allocated one copy. Queue order is derived from `placed_at` and `reservation_id`, avoiding a stored position that would need repeated updates.

### Fines

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| fine_id | BIGINT UNSIGNED | PK | Internal fine identifier. |
| loan_id | BIGINT UNSIGNED | FK, UQ, required | Overdue loan assessed; uniqueness models at most one fine record per loan. |
| assessed_amount | DECIMAL(10,2) | required | Amount assessed and retained as the historical charge. |
| assessed_at | DATETIME | required | Assessment date and time. |
| waived_at | DATETIME | nullable | Time a fine was waived, if applicable. |
| waiver_reason | VARCHAR(500) | nullable | Reason for waiver, if applicable. |

**Relationships:** Each fine belongs to one loan. A loan has at most one fine record; a fine may have multiple payment records. The member liable for a fine is determined through `Loans.member_id`, avoiding duplicate storage. Waiver state is represented by `waived_at`; payment state and balance are derived from the assessed amount and payment rows, rather than duplicated in a status field.
### FinePayments *(supporting table)*

| Field | Type | Key / nullability | Purpose |
|---|---|---|---|
| payment_id | BIGINT UNSIGNED | PK | Internal payment identifier. |
| fine_id | BIGINT UNSIGNED | FK, required | Fine to which this payment is applied. |
| received_by_staff_id | BIGINT UNSIGNED | FK, nullable | Staff member recording receipt. |
| paid_at | DATETIME | required | Payment date and time. |
| amount | DECIMAL(10,2) | required | Amount received in this installment. |
| payment_method | VARCHAR(30) | nullable | Payment method, if recorded. |
| reference_code | VARCHAR(100) | nullable | External receipt or transaction reference. |

**Relationships:** One fine may have many payments; each payment belongs to one fine. The amount paid to date is derived from the sum of its payment rows, so it is not duplicated in `Fines`.

## ER diagram

The full Mermaid ER diagram is in [`er_diagram.mmd`](er_diagram.mmd). It shows 1-N relationships and the N-N Books–Authors relationship resolved by `BookAuthors`.

## Relational schema

The Mermaid relationship map is in [`relational_schema.mmd`](relational_schema.mmd). Relational notation, with primary keys underlined conceptually and foreign keys marked `FK`, is:

- `Members(member_id PK, membership_no UQ, first_name, last_name, email UQ, phone, address_line, city, joined_on, expires_on, status, created_at, updated_at)`
- `Books(book_id PK, isbn UQ, title, edition, publication_year, language_code, description, publisher_id FK → Publishers.publisher_id, category_id FK → Categories.category_id, status, created_at, updated_at)`
- `Authors(author_id PK, author_name, birth_date)`
- `Categories(category_id PK, category_name, description, parent_category_id FK → Categories.category_id)`
- `Publishers(publisher_id PK, publisher_name UQ, city, country_code)`
- `BookAuthors(book_id PK/FK → Books.book_id, author_id PK/FK → Authors.author_id, author_order; UQ(book_id, author_order))`
- `BookCopies(copy_id PK, book_id FK → Books.book_id, barcode UQ, acquired_on, shelf_location, lifecycle_status)`
- `Staff(staff_id PK, staff_no UQ, first_name, last_name, email UQ, role_id FK → Roles.role_id, status)`
- `Roles(role_id PK, role_name UQ, description)`
- `CirculationPolicies(policy_id PK, policy_code, version_no, policy_name, loan_period_days, max_renewals, max_reservations, daily_fine_rate, effective_from, effective_to; UQ(policy_code, version_no))`
- `Loans(loan_id PK, member_id FK → Members.member_id, copy_id FK → BookCopies.copy_id, policy_id FK → CirculationPolicies.policy_id, checked_out_by_staff_id FK → Staff.staff_id, returned_to_staff_id FK → Staff.staff_id, checked_out_at, due_at, returned_at, renewal_count, status)`
- `Reservations(reservation_id PK, member_id FK → Members.member_id, book_id FK → Books.book_id, placed_at, status, allocated_copy_id FK → BookCopies.copy_id, expires_at, fulfilled_at, cancelled_at)`
- `Fines(fine_id PK, loan_id FK/UQ → Loans.loan_id, assessed_amount, assessed_at, waived_at, waiver_reason)`
- `FinePayments(payment_id PK, fine_id FK → Fines.fine_id, received_by_staff_id FK → Staff.staff_id, paid_at, amount, payment_method, reference_code)`

## Normalization and review status

The normalization review, anomaly analysis, and corrections are documented in [`normalization.md`](normalization.md). The field definitions and diagrams in this folder reflect those corrections. Key safeguards include deriving copy availability from open loans, deriving fine payment state from payment rows, storing author names once, separating staff roles, and versioning circulation policies.

## Integrity rules to carry into later DDL

- Each physical copy has one unique barcode; a copy must not have more than one open loan at a time.
- A copy is available only when its lifecycle state permits circulation and no open loan exists.
- An allocated reservation copy must belong to the reserved book; enforce this cross-table rule when assigning a copy.
- Fine payments must be positive, and their cumulative amount must not exceed the assessed fine unless the library explicitly supports credit balances.
- Return time cannot precede checkout time; due time cannot precede checkout time; policy effective dates and versions must be valid and non-overlapping where required.
- Preserve loan, fine, and payment history. Retire catalog records instead of deleting rows referenced by historical transactions.
- The sample implementation uses TRY as the policy currency; confirm the library currency and rounding rule before production use.

## Approval checkpoint

The SQL files implement this logical design but have not been executed. No database has been created. Review the DDL and sample data before execution.





