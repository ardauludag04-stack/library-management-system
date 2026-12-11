# ER Diagram Review

## Scope and method

The diagram in [`ER_Diagram.mmd`](ER_Diagram.mmd) was compared statically with:

- `database/01_create_database.sql`
- `database/02_create_tables.sql`
- `database/03_insert_data.sql`
- `database/04_queries.sql`

The DDL in `02_create_tables.sql` is the source of truth for entities, columns, data types, keys, constraints, and relationships. The seed and query files were used as supporting consistency checks. No SQL was executed and no source SQL file was changed.

## Table and column coverage

The ERD contains all 14 tables declared in the DDL:

`Roles`, `Staff`, `Members`, `Categories`, `Publishers`, `Authors`, `Books`, `BookAuthors`, `BookCopies`, `CirculationPolicies`, `Loans`, `Reservations`, `Fines`, and `FinePayments`.

All 100 declared columns are represented, including the generated stored column `Loans.open_copy_id`. The diagram marks primary keys, foreign keys, single-column unique keys, nullable fields, generated-column status, and the composite-key details that Mermaid cannot express as a column-level key marker.

Type labels use Mermaid-safe aliases where SQL types contain spaces or commas: `BIGINT_UNSIGNED` means `BIGINT UNSIGNED`, `SMALLINT_UNSIGNED` means `SMALLINT UNSIGNED`, `TINYINT_UNSIGNED` means `TINYINT UNSIGNED`, `DECIMAL_8_2` means `DECIMAL(8,2)`, and `DECIMAL_10_2` means `DECIMAL(10,2)`. These aliases preserve the SQL types without inventing types.

## Relationships and cardinalities

The diagram includes the 18 foreign-key constraints declared in the DDL. There are 19 FK column references because the reservation allocation FK is composite and contains two columns.

| Relationship | DDL meaning shown in the ERD |
|---|---|
| Roles–Staff | Each staff member has one required role; a role may be assigned to many staff members. |
| Members–Loans | Each loan has one required member; a member may have many loans. |
| BookCopies–Loans | Each loan references one required copy; a copy may have historical loans. A generated unique key allows at most one open loan per copy. |
| CirculationPolicies–Loans | Each loan references one required policy version; a version may govern many loans. |
| Staff–Loans (checkout) | Each loan has one required checkout staff member; a staff member may check out many loans. |
| Staff–Loans (return) | A loan may have zero or one return staff member; a staff member may record many returns. |
| Publishers–Books | A book may have zero or one publisher; a publisher may be referenced by many books. |
| Categories–Books | A book may have zero or one category; a category may classify many books. |
| Categories–Categories | A category may have zero or one parent; a parent may have many child categories. |
| Books–BookCopies | Each copy belongs to one required book; a book may have many copies. |
| Books/Authors–BookAuthors | Each association row links one book and one author. The logical many-to-many relation is resolved by `BookAuthors`. |
| Members–Reservations | Each reservation has one required member; a member may place many reservations. |
| Books–Reservations | Each reservation requests one required book; a book may have many reservations. |
| BookCopies–Reservations | A reservation may have no allocated copy or one allocated copy; a copy may appear in reservation history. The composite FK also ensures the allocated copy belongs to the requested book. |
| Loans–Fines | A fine belongs to exactly one loan; a loan may have zero or one fine because `Fines.loan_id` is `NOT NULL` and `UNIQUE`. |
| Fines–FinePayments | Each payment belongs to one required fine; a fine may have many payment installments. |
| Staff–FinePayments | A payment may have zero or one receiving staff member; a staff member may record many payments. |

## Consistency findings

- **No missing or incorrect FK relationship was found** when comparing the diagram against the DDL.
- All FK parents and referenced columns match the DDL, including the self-reference in `Categories` and the composite reservation allocation FK.
- The separate `Reservations.book_id` FK to `Books` and the composite `(allocated_copy_id, book_id)` FK to `BookCopies(copy_id, book_id)` are both shown. The repeated use of `book_id` in those two constraints is intentional.
- The DDL's many-to-many Books–Authors relationship is represented through `BookAuthors`; the ERD does not invent a direct Books–Authors FK.
- `Fines.loan_id` is correctly shown as unique, making the Loan–Fine relationship optional one-to-one from the loan side.
- The seed inserts reference the modeled tables and relationships. The 04 query joins are consistent with the same relationships (publisher/category, authors via `BookAuthors`, copies/loans, member loans, roles/staff, policies, fines, and payments).

## Notes

Mermaid's ER notation shows relationship cardinality, but it does not fully encode every SQL check constraint, `ON DELETE/UPDATE RESTRICT` action, default, or value-generation rule. The diagram retains the generated `open_copy_id` and calls out composite unique/FK constraints in comments, while the SQL DDL remains authoritative for those implementation details.

### Diagram limitations and presentation omissions

The following SQL details are not represented as full ER-diagram constraints and should be read from `database/02_create_tables.sql`:

- `CHECK` constraints and their exact expressions.
- `DEFAULT` values and automatic timestamp behavior.
- Exact generated-column expression and storage declaration for `Loans.open_copy_id`; the ERD only labels its generated/unique role.
- Referential actions such as `ON DELETE` and `ON UPDATE`.
- Composite unique constraints and the composite reservation allocation FK are described in comments rather than being fully encoded by Mermaid's column key markers.
- SQL data types containing spaces or precision punctuation use documented Mermaid-safe aliases in the diagram.

These are diagram notation/presentation limitations, not discovered schema mismatches. The column, PK, FK, and relationship comparison found no structural discrepancy against the DDL.

No structural discrepancy between this diagram and the reviewed SQL files was identified.
