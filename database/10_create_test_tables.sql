-- Select the database created by 09_create_test_database.sql.
USE library_management_system_test;

-- Role definitions are separated from staff to avoid repeating role descriptions.
CREATE TABLE IF NOT EXISTS Roles (
    role_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_name VARCHAR(50) NOT NULL,
    description VARCHAR(250) NULL,
    PRIMARY KEY (role_id),
    CONSTRAINT uq_roles_role_name UNIQUE (role_name)
) ENGINE=InnoDB;

-- Staff accounts are assigned one normalized role.
CREATE TABLE IF NOT EXISTS Staff (
    staff_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    staff_no VARCHAR(20) NOT NULL,
    first_name VARCHAR(80) NOT NULL,
    last_name VARCHAR(80) NOT NULL,
    email VARCHAR(254) NULL,
    role_id BIGINT UNSIGNED NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    PRIMARY KEY (staff_id),
    CONSTRAINT uq_staff_staff_no UNIQUE (staff_no),
    CONSTRAINT uq_staff_email UNIQUE (email),
    CONSTRAINT chk_staff_status CHECK (status IN ('active', 'disabled')),
    CONSTRAINT fk_staff_role FOREIGN KEY (role_id)
        REFERENCES Roles (role_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Member contact and membership details.
CREATE TABLE IF NOT EXISTS Members (
    member_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    membership_no VARCHAR(20) NOT NULL,
    first_name VARCHAR(80) NOT NULL,
    last_name VARCHAR(80) NOT NULL,
    email VARCHAR(254) NULL,
    phone VARCHAR(30) NULL,
    address_line VARCHAR(200) NULL,
    city VARCHAR(100) NULL,
    joined_on DATE NOT NULL,
    expires_on DATE NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (member_id),
    CONSTRAINT uq_members_membership_no UNIQUE (membership_no),
    CONSTRAINT uq_members_email UNIQUE (email),
    CONSTRAINT chk_members_status CHECK (status IN ('active', 'suspended', 'inactive')),
    CONSTRAINT chk_members_dates CHECK (expires_on IS NULL OR expires_on >= joined_on)
) ENGINE=InnoDB;

-- Categories may be arranged in a hierarchy through parent_category_id.
CREATE TABLE IF NOT EXISTS Categories (
    category_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    category_name VARCHAR(100) NOT NULL,
    description VARCHAR(500) NULL,
    parent_category_id BIGINT UNSIGNED NULL,
    PRIMARY KEY (category_id),
    CONSTRAINT fk_categories_parent FOREIGN KEY (parent_category_id)
        REFERENCES Categories (category_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Publisher facts are stored once and referenced by book records.
CREATE TABLE IF NOT EXISTS Publishers (
    publisher_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    publisher_name VARCHAR(200) NOT NULL,
    city VARCHAR(100) NULL,
    country_code CHAR(2) NULL,
    PRIMARY KEY (publisher_id),
    CONSTRAINT uq_publishers_name UNIQUE (publisher_name)
) ENGINE=InnoDB;

-- Author names are stored once in a canonical display form.
CREATE TABLE IF NOT EXISTS Authors (
    author_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    author_name VARCHAR(200) NOT NULL,
    birth_date DATE NULL,
    PRIMARY KEY (author_id)
) ENGINE=InnoDB;

-- A Books row represents a bibliographic title/edition, not an individual copy.
CREATE TABLE IF NOT EXISTS Books (
    book_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    isbn VARCHAR(17) NULL,
    title VARCHAR(255) NOT NULL,
    edition VARCHAR(50) NULL,
    publication_year SMALLINT UNSIGNED NULL,
    language_code VARCHAR(10) NULL,
    description TEXT NULL,
    publisher_id BIGINT UNSIGNED NULL,
    category_id BIGINT UNSIGNED NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (book_id),
    CONSTRAINT uq_books_isbn UNIQUE (isbn),
    CONSTRAINT chk_books_status CHECK (status IN ('active', 'withdrawn')),
    CONSTRAINT chk_books_publication_year CHECK (publication_year IS NULL OR publication_year BETWEEN 1000 AND 9999),
    CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id)
        REFERENCES Publishers (publisher_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_books_category FOREIGN KEY (category_id)
        REFERENCES Categories (category_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Associative table resolving the many-to-many Books–Authors relationship.
CREATE TABLE IF NOT EXISTS BookAuthors (
    book_id BIGINT UNSIGNED NOT NULL,
    author_id BIGINT UNSIGNED NOT NULL,
    author_order SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT uq_bookauthors_order UNIQUE (book_id, author_order),
    CONSTRAINT fk_bookauthors_book FOREIGN KEY (book_id)
        REFERENCES Books (book_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_bookauthors_author FOREIGN KEY (author_id)
        REFERENCES Authors (author_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Each row represents one physical copy; current availability is derived from open loans.
CREATE TABLE IF NOT EXISTS BookCopies (
    copy_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    book_id BIGINT UNSIGNED NOT NULL,
    barcode VARCHAR(50) NOT NULL,
    acquired_on DATE NULL,
    shelf_location VARCHAR(100) NULL,
    lifecycle_status VARCHAR(20) NOT NULL DEFAULT 'in_service',
    PRIMARY KEY (copy_id),
    CONSTRAINT uq_bookcopies_barcode UNIQUE (barcode),
    -- The composite unique key supports a reservation FK that validates the allocated title.
    CONSTRAINT uq_bookcopies_copy_book UNIQUE (copy_id, book_id),
    CONSTRAINT chk_bookcopies_lifecycle CHECK (lifecycle_status IN ('in_service', 'repair', 'lost', 'withdrawn')),
    CONSTRAINT fk_bookcopies_book FOREIGN KEY (book_id)
        REFERENCES Books (book_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Versioned rules preserve the exact circulation policy applied to each loan.
-- Currency is explicitly set to TRY in the sample data; change it to the library's currency if needed.
CREATE TABLE IF NOT EXISTS CirculationPolicies (
    policy_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    policy_code VARCHAR(30) NOT NULL,
    version_no SMALLINT UNSIGNED NOT NULL,
    policy_name VARCHAR(100) NOT NULL,
    loan_period_days SMALLINT UNSIGNED NOT NULL,
    max_renewals TINYINT UNSIGNED NOT NULL,
    max_reservations SMALLINT UNSIGNED NOT NULL,
    daily_fine_rate DECIMAL(8,2) NOT NULL,
    currency_code CHAR(3) NOT NULL,
    effective_from DATE NOT NULL,
    effective_to DATE NULL,
    PRIMARY KEY (policy_id),
    CONSTRAINT uq_policy_code_version UNIQUE (policy_code, version_no),
    CONSTRAINT chk_policy_period CHECK (loan_period_days > 0),
    CONSTRAINT chk_policy_fine_rate CHECK (daily_fine_rate >= 0),
    CONSTRAINT chk_policy_dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
) ENGINE=InnoDB;

-- A generated nullable key allows multiple historical loans but only one open loan per copy.
CREATE TABLE IF NOT EXISTS Loans (
    loan_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    member_id BIGINT UNSIGNED NOT NULL,
    copy_id BIGINT UNSIGNED NOT NULL,
    policy_id BIGINT UNSIGNED NOT NULL,
    checked_out_by_staff_id BIGINT UNSIGNED NOT NULL,
    returned_to_staff_id BIGINT UNSIGNED NULL,
    checked_out_at DATETIME NOT NULL,
    due_at DATETIME NOT NULL,
    returned_at DATETIME NULL,
    renewal_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'open',
    open_copy_id BIGINT UNSIGNED GENERATED ALWAYS AS
        (CASE WHEN status = 'open' THEN copy_id ELSE NULL END) STORED,
    PRIMARY KEY (loan_id),
    CONSTRAINT uq_loans_one_open_per_copy UNIQUE (open_copy_id),
    CONSTRAINT chk_loans_status CHECK (status IN ('open', 'returned', 'lost')),
    CONSTRAINT chk_loans_dates CHECK (
        due_at >= checked_out_at
        AND (returned_at IS NULL OR returned_at >= checked_out_at)
    ),
    CONSTRAINT chk_loans_return_state CHECK (
        (status = 'returned' AND returned_at IS NOT NULL)
        OR (status IN ('open', 'lost') AND returned_at IS NULL)
    ),
    CONSTRAINT fk_loans_member FOREIGN KEY (member_id)
        REFERENCES Members (member_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_loans_copy FOREIGN KEY (copy_id)
        REFERENCES BookCopies (copy_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_loans_policy FOREIGN KEY (policy_id)
        REFERENCES CirculationPolicies (policy_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_loans_checkout_staff FOREIGN KEY (checked_out_by_staff_id)
        REFERENCES Staff (staff_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_loans_return_staff FOREIGN KEY (returned_to_staff_id)
        REFERENCES Staff (staff_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Reservations refer to a title; an optional composite FK ensures an allocated copy is for that title.
CREATE TABLE IF NOT EXISTS Reservations (
    reservation_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    member_id BIGINT UNSIGNED NOT NULL,
    book_id BIGINT UNSIGNED NOT NULL,
    placed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL DEFAULT 'queued',
    allocated_copy_id BIGINT UNSIGNED NULL,
    expires_at DATETIME NULL,
    fulfilled_at DATETIME NULL,
    cancelled_at DATETIME NULL,
    PRIMARY KEY (reservation_id),
    CONSTRAINT chk_reservations_status CHECK (status IN ('queued', 'ready', 'fulfilled', 'cancelled', 'expired')),
    CONSTRAINT fk_reservations_member FOREIGN KEY (member_id)
        REFERENCES Members (member_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_reservations_book FOREIGN KEY (book_id)
        REFERENCES Books (book_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_reservations_allocated_copy_title FOREIGN KEY (allocated_copy_id, book_id)
        REFERENCES BookCopies (copy_id, book_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- One fine record per assessed loan; payment state is derived from payments and waiver data.
CREATE TABLE IF NOT EXISTS Fines (
    fine_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    loan_id BIGINT UNSIGNED NOT NULL,
    assessed_amount DECIMAL(10,2) NOT NULL,
    assessed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    waived_at DATETIME NULL,
    waiver_reason VARCHAR(500) NULL,
    PRIMARY KEY (fine_id),
    CONSTRAINT uq_fines_loan UNIQUE (loan_id),
    CONSTRAINT chk_fines_amount CHECK (assessed_amount > 0),
    CONSTRAINT chk_fines_waiver CHECK (
        (waived_at IS NULL AND waiver_reason IS NULL)
        OR (waived_at IS NOT NULL AND waiver_reason IS NOT NULL)
    ),
    CONSTRAINT fk_fines_loan FOREIGN KEY (loan_id)
        REFERENCES Loans (loan_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Each payment installment is stored as its own row to preserve payment history.
CREATE TABLE IF NOT EXISTS FinePayments (
    payment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    fine_id BIGINT UNSIGNED NOT NULL,
    received_by_staff_id BIGINT UNSIGNED NULL,
    paid_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(30) NULL,
    reference_code VARCHAR(100) NULL,
    PRIMARY KEY (payment_id),
    CONSTRAINT chk_finepayments_amount CHECK (amount > 0),
    CONSTRAINT fk_finepayments_fine FOREIGN KEY (fine_id)
        REFERENCES Fines (fine_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_finepayments_staff FOREIGN KEY (received_by_staff_id)
        REFERENCES Staff (staff_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;
