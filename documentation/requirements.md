# Library Management System Requirements

## 1. Data Requirements

This section specifies the information that the Library Management System (LMS) shall store. Each requirement has a unique identifier. The data model should avoid unnecessary duplication and support consistent identification of entities and their relationships.

| ID | Requirement |
|---|---|
| DR-001 | The system shall store a unique identifier for each library member, together with the member's full name, contact details, membership start date, membership expiry date where applicable, and membership status. |
| DR-002 | The system shall store a unique identifier for each staff account and the staff member's name, login identifier, account status, and role or permission level needed to record and manage library transactions. Authentication secrets, if stored, shall be protected using an appropriate secure mechanism. |
| DR-003 | The system shall store a unique bibliographic record for each book title, including its title, ISBN where available, edition, publication year, language, and descriptive information where maintained by the library. |
| DR-004 | The system shall store author information and associate each book title with one or more authors. It shall support authors being associated with multiple titles. |
| DR-005 | The system shall store publisher information where available and associate each book title with its publisher. |
| DR-006 | The system shall store book classification information, including category or subject classification, and associate each book title with the applicable classification values. |
| DR-007 | The system shall store a separate record for each physical copy of a book, including a unique copy identifier or barcode, its associated book title, acquisition date where known, shelf or location information, and availability or lifecycle status. |
| DR-008 | The system shall store loan transaction information, including the member, the physical copy, the staff member recording the transaction where applicable, the checkout date, the due date, the return date when returned, and the loan status. |
| DR-009 | The system shall store reservation information, including the member, the requested book title, the reservation date, the queue position or equivalent ordering information, the reservation status, and relevant fulfilment or cancellation dates. |
| DR-010 | The system shall store fine information associated with the relevant member and overdue loan, including the assessed amount, assessment date, payment status, and payment date and amount when a payment is recorded. |
| DR-011 | The system shall store the applicable circulation and fine policy values used by the system, such as loan duration, renewal limits, reservation limits, and the overdue fine rate, when these values are configurable by the library. Policy values shall be recorded with sufficient context to determine which rule applied to a transaction. |
| DR-012 | The system shall retain the dates and statuses necessary to distinguish current records from expired, returned, cancelled, paid, or otherwise inactive records without losing transaction history required for administration and reporting. |
| DR-013 | The system shall store timestamps or dates for creation and relevant updates to member, catalog, copy, loan, reservation, and fine records where needed for traceability. |

## 2. Functional Requirements

This section defines the operations that the LMS shall provide to authorized users. Access to administrative operations shall be limited according to staff roles and permissions.

| ID | Requirement |
|---|---|
| FR-001 | The system shall allow authorized staff to register a new member by recording the required identity and contact information, assigning a unique member identifier, and setting the membership dates and status. |
| FR-002 | The system shall allow authorized staff to view, update, renew, suspend, and deactivate a member's record while preserving associated loan, reservation, and fine history. |
| FR-003 | The system shall allow authorized staff to add a book title to the catalog and record its bibliographic details, authors, publisher, and classification information. |
| FR-004 | The system shall allow authorized staff to register one or more physical copies for a catalog title, assign each copy a unique identifier, and record its location and initial status. |
| FR-005 | The system shall allow authorized staff to remove a book title or copy from active circulation. The system shall prevent removal that would break the integrity of existing loan, reservation, or fine history; where historical references exist, the record shall be made inactive or retired rather than physically erased. |
| FR-006 | The system shall allow users to search the catalog by supported attributes, including title, author, ISBN, category, and copy availability. Search results shall provide sufficient bibliographic and availability information to identify a requested book. |
| FR-007 | The system shall allow authorized staff to check out an available copy to an eligible member, record the loan transaction and due date, and update the copy's availability status. The system shall enforce applicable membership, copy-availability, and circulation policies. |
| FR-008 | The system shall allow authorized staff to record the return of a loaned copy, capture the return date, update the loan status, and make the copy available or otherwise update its status according to any outstanding reservation or copy condition. |
| FR-009 | The system shall allow an eligible member or authorized staff to place a reservation for a book title when no suitable copy is available, and shall maintain reservation order according to the library's policy. |
| FR-010 | The system shall allow authorized staff to fulfil or cancel a reservation and shall update its status and the associated member notification or collection period information when such information is managed by the library. |
| FR-011 | The system shall identify loans returned after their due dates and calculate an overdue fine using the applicable stored fine policy and the overdue duration. The system shall record the assessed fine against the relevant loan and member. |
| FR-012 | The system shall allow authorized staff to review fines, record full or partial payments where permitted by policy, and update the payment status and remaining balance. |
| FR-013 | The system shall allow authorized staff to renew a loan when renewal is permitted by policy, updating the due date and renewal information while preventing renewal when a disqualifying condition applies, such as a pending reservation. |
| FR-014 | The system shall provide authorized users with access to current and historical information about members, catalog records, copies, loans, reservations, and fines for routine library administration. |
