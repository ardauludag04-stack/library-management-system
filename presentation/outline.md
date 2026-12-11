# Library Management System — PowerPoint Outline

**Format:** 12-slide English academic presentation. This is a content-ready outline for PowerPoint, not a generated `.pptx` file.

## Slide 1 — Library Management System
- Relational database design and implementation plan
- Target platform: MySQL 8.x
- Course, instructor, student, and presentation date: fill in before submission
- Visual: simple book-to-database motif

## Slide 2 — Problem Context and Objective
- Libraries manage connected data about titles, copies, members, circulation, reservations, and fines.
- Duplicated or disconnected records can become inconsistent and hinder reporting.
- Objective: design a relational foundation for catalog and circulation operations.
- Database-first scope with an optional read-only Flask presentation demo.

## Slide 3 — Scope and Technology
- MySQL 8.x, InnoDB, SQL, Visual Studio Code, and Mermaid.
- Deliverables: requirements, normalized model, DDL, sample data, retrieval queries, and test plan.
- MySQL scripts have not been run against a live server.

## Slide 4 — Requirements Overview
- Data: members, staff/roles, titles, copies, authors, publishers, categories, loans, reservations, fines/payments, and policy versions.
- Operations: member and catalog maintenance, search, checkout, return, renewal, reservations, fine assessment, and payments.
- Preserve historical transactions when a record is retired.
- Requirements are numbered DR-001–DR-013 and FR-001–FR-014.

## Slide 5 — Entity Model at a Glance
- 14 relations: Members, Books, Authors, Categories, Publishers, BookAuthors, BookCopies, Staff, Roles, CirculationPolicies, Loans, Reservations, Fines, FinePayments.
- `Books` describes a title/edition; `BookCopies` records individual physical items.
- Loans reference copies; reservations reference titles.
- Supporting tables retain roles, policy versions, and payment installments.

## Slide 6 — ER Diagram and Cardinality
- Place the Mermaid ERD from `diagrams/er_diagram.mmd` on this slide.
- 1:N: Books–BookCopies, Members–Loans, Fines–FinePayments.
- N:N: Books–Authors, resolved by BookAuthors.
- Reservations link members to titles; allocated copies must belong to the reserved title.
- Explain optional and required ends using the crow's-foot notation.

## Slide 7 — Relational Schema and Keys
- Every relation has a primary key; foreign keys preserve references.
- `BookAuthors` uses PK (`book_id`, `author_id`) and UQ (`book_id`, `author_order`).
- Unique values include membership number, optional email, ISBN, copy barcode, staff number, and role name.
- Loans reference member, copy, exact policy version, and relevant staff.
- Use `diagrams/relational_schema.mmd` as the visual.

## Slide 8 — Normalization: 1NF to 3NF
- 1NF: scalar column values; authors, copies, and payment installments use rows.
- 2NF: no partial dependency; `author_order` depends on the full BookAuthors key.
- 3NF: publisher, category, author, role, policy, and member descriptions are stored separately.
- Copy availability and fine payment state are derived to avoid duplicate state.
- `due_at` and `assessed_amount` are intentional historical snapshots.

## Slide 9 — Database Implementation
- `01_create_database.sql`: database and character set.
- `02_create_tables.sql`: 14 InnoDB tables, PK/FK, UNIQUE and CHECK constraints.
- Generated unique loan key limits each copy to one open loan.
- Composite reservation FK validates allocated copy/title consistency.
- Use MySQL 8.0.16+ for enforced CHECK constraints.

## Slide 10 — Sample Data and Referential Integrity
- Seed script includes at least 20 books, 15 members, 10 authors, 5 categories, 5 publishers, and 20 loans.
- Additional rows demonstrate copies, co-authorship, reservations, policy versions, fines, and installments.
- Insert order follows FK dependencies; script contents have not been live-tested.
- Monetary examples assume TRY.

## Slide 11 — Information Retrieval Queries
- 24 examples cover search, sort, joins, aggregation, subqueries, and data changes.
- `INNER JOIN`: show titles with publisher/category labels.
- `LEFT JOIN`: retain unmatched copies or members.
- `GROUP BY` + `HAVING`: count loans and filter groups.
- `SUM`/`AVG`: summarize fines, payments, and loan duration.
- `UPDATE`, `INSERT ... NOT EXISTS`, `DELETE`: narrow examples; not executed.

## Slide 12 — Test Status, Limitations, and Conclusion
- Test plan covers tables, keys, seed counts, joins, grouping, duplicate email, and missing-copy loan rejection.
- Live tests were not run because no MySQL client/server was available.
- No test is reported as passed; execution and result recording remain pending.
- Next step: run the scripts on MySQL 8.0.16+ and record actual results.
- The model provides a normalized database foundation while application development remains out of scope.
