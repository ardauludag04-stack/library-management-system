# Normalization Review — Library Management System

## Review scope and result

This review covers every relation in the current logical design, including its four supporting tables and the `Roles` lookup added by this review. It checks 1NF, 2NF, and 3NF, then evaluates partial and transitive dependencies, redundancy, and insertion, update, and deletion anomalies. This is a relational-design review. SQL files now exist under `database/`, but have not been executed and no database has been created.

The core decomposition is sound: authors are separated from books, physical copies from titles, payments from fines, and policy values from loans. The original draft nevertheless had avoidable duplicated or ambiguous state. Corrections have been applied to `database_modeling.md`, `er_diagram.mmd`, and `relational_schema.mmd`.

## Findings and corrections

| Finding | Risk | Correction |
|---|---|---|
| `Authors` stored `first_name`, `last_name`, and `display_name`. | `display_name` can repeat or disagree with the component names, causing update anomalies. | Store one canonical `author_name` plus independent attributes such as `birth_date`. If structured names become a requirement, choose structured components and derive the display form rather than storing both. |
| `BookCopies.status` included `available` and `on_loan`, while an open loan also represented that fact. | The same availability fact could diverge across two rows/tables. | Store only copy lifecycle state (`in_service`, `repair`, `lost`, `withdrawn`). Derive availability from lifecycle state and whether an open loan exists. |
| `Fines.status` included unpaid, partially paid, and paid, while payments are separately recorded. | A status could disagree with the sum of payment rows; paid-to-date would be redundant if also stored. | Remove the fine payment status field. Derive balance/payment state from `assessed_amount`, `FinePayments`, and `waived_at`. Keep `assessed_amount` as the historical assessed charge. |
| `CirculationPolicies.policy_name` was unique, although a policy can have successive versions. | Versioning the same named policy would be blocked or encourage overwriting historical rules. | Add `policy_code` and `version_no`; use their pair as a candidate key. Keep `policy_id` as the referenced surrogate key, and have each loan point to the exact version used. |
| `Staff.role_name` repeated role labels across staff records. | Role renaming or role metadata changes could require many staff-row updates. | Add `Roles(role_id, role_name, description)` and store `Staff.role_id`. If per-permission grants are later required, add normalized `Permissions` and `RolePermissions` relations. |
| `BookAuthors` used a composite primary key but did not state that author positions are unique within a book. | Two authors could accidentally receive the same display order. | Keep PK (`book_id`, `author_id`) and add candidate key UQ (`book_id`, `author_order`). `author_order` remains dependent on the complete book-author association. |

## Normal form assessment by table

“Pass” below applies to the corrected model. Where a value is intentionally derived, the assessment says so explicitly. All identifiers are single-valued keys, and repeating values such as authors, copies, reservations, loans, and payments are represented as rows rather than repeated columns.

| Table | 1NF | 2NF and partial dependency | 3NF and transitive dependency | Anomaly assessment / action |
|---|---|---|---|---|
| `Members` | Pass: each name, contact, date, and status field is scalar. | Pass: single-column PK; no partial dependency. | Pass: member attributes depend on `member_id`; no member details are copied into transactions. | No structural anomaly after decomposition. Keep one email/phone per row by scope; if multiple contacts are required, add a child relation rather than numbered columns. |
| `Books` | Pass: one title record per row; language, ISBN, and descriptive fields are scalar. | Pass: single-column PK; no partial dependency. | Pass: publisher and category descriptions are stored in their own relations; `Books` stores only their FKs. | No title-level publisher/category update anomaly. Multiple categories per title would require a `BookCategories` bridge, not a second category column. |
| `Authors` | Pass after correction: `author_name` is one canonical scalar value. | Pass: single-column PK; no partial dependency. | Pass after correction: no duplicated display name derived from first/last name. | Original version risked update anomaly when components and display name diverged; corrected by storing one canonical name. |
| `Categories` | Pass: one category and one optional parent per row. | Pass: single-column PK; no partial dependency. | Pass: parent category is represented by a self-FK; parent name/description are not copied into children. | Category rename is made once. A uniqueness rule should scope names to parent; nullable root-parent uniqueness needs deliberate MySQL handling at DDL time. |
| `Publishers` | Pass: publisher name, city, and country code are scalar. | Pass: single-column PK; no partial dependency. | Pass: publisher facts are stored once and referenced by books. | No publisher update anomaly from book rows. Do not copy publisher name into `Books`. |
| `BookAuthors` | Pass: one book-author association per row. | Pass: for composite PK (`book_id`, `author_id`), `author_order` describes that pair and depends on the whole key, not on either FK alone. Add UQ (`book_id`, `author_order`). | Pass: no author or book descriptive attributes are stored here. | Removing a link does not remove either entity; this avoids delete anomalies. The order uniqueness constraint prevents inconsistent display ordering. |
| `BookCopies` | Pass: one physical item per row. | Pass: single-column PK; all copy details describe that copy. | Pass after correction: `lifecycle_status` is independent of loan history; availability is derived from open loans rather than duplicated as `available`/`on_loan`. | Original status overlapped with loan state and could cause update anomaly. Corrected lifecycle status avoids storing the same current-loan fact twice. |
| `Staff` | Pass: one staff member per row and scalar contact/status data. | Pass: single-column PK; no partial dependency. | Pass after correction: role attributes are moved to `Roles`; `Staff` stores `role_id`. | Original repeated role strings could cause mass-update inconsistency. The normalized role relation allows role maintenance without rewriting each staff record. |
| `Roles` | Pass: one role definition per row. | Pass: single-column PK; no partial dependency. | Pass: role name/description depend on `role_id`; staff details remain in `Staff`. | A role may be inserted before staff are assigned to it; deleting a role in use should be restricted or deactivated. |
| `CirculationPolicies` | Pass: one policy version per row; no repeating rule groups. | Pass: single-column PK; no partial dependency. | Pass after correction: policy attributes depend on `policy_id`; versions share a `policy_code` and are distinguished by `version_no`. | Original unique policy name could block version history. Versioning prevents overwriting a policy used by past loans and reduces update anomalies. |
| `Loans` | Pass: one checkout transaction per row; timestamps and renewal count are scalar. | Pass: single-column PK; no partial dependency. | Pass: member, copy, policy, and staff descriptive data are held in their own tables and referenced by FKs. | Do not copy member name, book title, or fine amount into a loan. Open-loan uniqueness per copy is a cross-row integrity rule, not a normalization rule. |
| `Reservations` | Pass: one reservation per row; queue order is determined by `placed_at` plus `reservation_id`, not repeated in a list. | Pass: single-column PK; all fields describe that reservation. | Pass: member and book descriptions are referenced, not copied. | Avoid a stored queue position that must be renumbered after cancellation; compute order from timestamps/identifier. Keep status and event timestamps consistent through state-transition rules. |
| `Fines` | Pass: one assessed fine per row. | Pass: single-column PK; no partial dependency. | Pass after correction: member identity is obtained through `Loans`; payment rows are separate; payment status is derived. | Original `status` duplicated payment aggregate state. Removing it prevents paid/unpaid status update anomalies. `waived_at` and reason represent waiver event data; assessed amount remains a historical fact. |
| `FinePayments` | Pass: one installment per row; multiple payments are multiple rows. | Pass: single-column PK; every payment attribute describes that payment. | Pass: fine and staff attributes are referenced rather than copied. | Enables payment history and prevents repeated payment columns. Sum is derived; validate positive installments and prevent overpayment transactionally. |

## Dependency analysis

### Partial dependency

A partial dependency occurs when a non-key attribute depends on only part of a composite candidate key. The only relation with a composite primary key is `BookAuthors`:

- PK: (`book_id`, `author_id`)
- `author_order` depends on the position of that author within that book, so it depends on the association as a whole.
- Book attributes depend on `book_id` and remain in `Books`; author attributes depend on `author_id` and remain in `Authors`.

Therefore, no partial dependency remains. The additional unique key (`book_id`, `author_order`) expresses order uniqueness; it does not create a partial dependency in the declared primary-key analysis.

### Transitive dependency

No non-key attribute in the corrected relations is intended to determine another non-key attribute. Examples of dependencies deliberately moved out of transaction rows are:

- `book_id → publisher_id → publisher_name` is represented by `Books` referencing `Publishers`, so publisher name is not copied into each book.
- `staff_id → role_id → role_name/description` is represented by `Staff` referencing `Roles`.
- `loan_id → member_id → member_name` remains represented by `Loans` referencing `Members`.
- `fine_id → loan_id → member_id` remains represented by `Fines` referencing `Loans`; `member_id` is not duplicated in `Fines`.

### Redundancy and intentional snapshots

The corrected design avoids duplicated descriptive facts and derived aggregates. `Fines.assessed_amount` is intentionally stored even though it may be recalculated from the loan and the policy: it is the amount actually assessed at that time, and must remain stable if policies or later circumstances change. `Loans.due_at` similarly records the due date applied to that checkout; it is not replaced by recalculating from the current policy. These are transaction snapshots, not accidental duplication.

## Anomaly assessment

### Update anomaly

The original author name fields, copy availability status, fine payment status, policy naming, and repeated staff role labels could be updated inconsistently. The corrected model stores each such fact once or derives it. Historical transaction snapshots (`due_at`, `assessed_amount`) are retained deliberately so a later policy edit does not rewrite history.

### Insert anomaly

The corrected decomposition permits independent insertion of members, books, authors, categories, publishers, staff roles, policies, and staff without requiring a loan or other unrelated transaction. `BookAuthors` links can be added when both parent entities exist. Fine payments cannot exist without a fine, which is a valid dependency; a fine can exist before any payment is received.

### Delete anomaly

Deleting a book-author association does not delete the book or author. Deleting a staff member does not erase role definitions. Deleting the last book copy does not erase the bibliographic title. A fine payment should never be the only record of a fine, and deleting a payment must not delete its fine. For operational history, referenced books/copies, members, staff, loans, fines, and payments should be deactivated/retired or retained; cascading deletion would erase history and introduce a destructive delete anomaly.

## Rules to preserve during implementation

- Enforce PKs, FKs, the `BookAuthors` composite PK and UQ (`book_id`, `author_order`), and UQ (`policy_code`, `version_no`).
- Derive copy availability from `lifecycle_status` and the existence of an open loan; prevent concurrent open loans for one copy.
- Derive fine balance/payment state from assessed amount, payment rows, and waiver data. Validate payment sums transactionally.
- Ensure an allocated copy belongs to the reservation's book; the pairwise consistency is not guaranteed by the simple FKs alone.
- Define valid state transitions and cross-field checks for loans, reservations, policy effective dates, and fine waivers.
- Retain historical records. The sample schema stores a currency code on each circulation policy and uses TRY in seed data; confirm the library currency and rounding rules before production use.

## Updated design files

- [`database_modeling.md`](database_modeling.md) — corrected entity definitions and relational schema.
- [`er_diagram.mmd`](er_diagram.mmd) — corrected Mermaid ER diagram.
- [`relational_schema.mmd`](relational_schema.mmd) — updated Mermaid relationship map.

SQL DDL and sample data are available under `database/`; they have not been executed and no database has been created.


