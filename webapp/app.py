"""Read-only Flask demo for the Library Management System database."""

from pathlib import Path
import os

from flask import Flask, render_template, request
import mysql.connector
from mysql.connector import Error as MySQLError


PROJECT_ROOT = Path(__file__).resolve().parents[1]


def load_env_file(path: Path) -> None:
    """Load simple KEY=VALUE pairs without requiring another dependency."""
    if not path.is_file():
        return

    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
            value = value[1:-1]
        if key:
            os.environ.setdefault(key, value)


load_env_file(PROJECT_ROOT / ".env")

app = Flask(__name__, template_folder="templates", static_folder="static")


class DatabaseConfigurationError(Exception):
    """Raised when the required connection settings are missing or invalid."""


def connect_to_database():
    user = os.getenv("DB_USER", "").strip()
    database = os.getenv("DB_NAME", "").strip()
    if not user or not database:
        raise DatabaseConfigurationError(
            "Set DB_USER and DB_NAME in the project-root .env file."
        )

    try:
        port = int(os.getenv("DB_PORT", "3306"))
    except ValueError as exc:
        raise DatabaseConfigurationError("DB_PORT must be a number.") from exc

    return mysql.connector.connect(
        host=os.getenv("DB_HOST", "127.0.0.1").strip(),
        port=port,
        user=user,
        password=os.getenv("DB_PASSWORD", ""),
        database=database,
        connection_timeout=5,
        charset="utf8mb4",
        use_unicode=True,
    )


def database_message(error: MySQLError) -> str:
    """Return actionable, non-sensitive text for common connection failures."""
    if error.errno == 1045:
        return "MySQL rejected the configured credentials. Check DB_USER and DB_PASSWORD in .env."
    if error.errno == 1049:
        return "The configured database was not found. Check DB_NAME and confirm the schema exists."
    if error.errno in (2002, 2003, 2005):
        return "The app could not reach MySQL. Check that MySQL Server is running and DB_HOST/DB_PORT are correct."
    return "The app could not read the database. Check the MySQL connection, table schema, and read permissions."


def read_from_database(loader):
    """Run a page's SELECT-only loader and always close its cursor/connection."""
    connection = None
    cursor = None
    try:
        connection = connect_to_database()
        cursor = connection.cursor(dictionary=True)
        return loader(cursor), None
    except DatabaseConfigurationError as error:
        return None, str(error)
    except MySQLError as error:
        app.logger.warning("Read-only database request failed: %s", error)
        return None, database_message(error)
    finally:
        if cursor is not None:
            cursor.close()
        if connection is not None and connection.is_connected():
            connection.close()


def search_text() -> str:
    return request.args.get("q", "").strip()[:100]


@app.get("/")
def dashboard():
    def load(cursor):
        counts = {}
        count_queries = {
            "books": "SELECT COUNT(*) AS total FROM Books",
            "members": "SELECT COUNT(*) AS total FROM Members",
            "loans": "SELECT COUNT(*) AS total FROM Loans",
            "open_loans": "SELECT COUNT(*) AS total FROM Loans WHERE status = %s",
            "active_reservations": (
                "SELECT COUNT(*) AS total FROM Reservations "
                "WHERE status IN (%s, %s)"
            ),
        }
        for key, sql in count_queries.items():
            if key == "open_loans":
                cursor.execute(sql, ("open",))
            elif key == "active_reservations":
                cursor.execute(sql, ("queued", "ready"))
            else:
                cursor.execute(sql)
            counts[key] = cursor.fetchone()["total"]

        cursor.execute(
            """
            SELECT cp.currency_code,
                   SUM(
                       CASE WHEN f.waived_at IS NOT NULL THEN 0
                            ELSE GREATEST(f.assessed_amount - COALESCE(p.total_paid, 0), 0)
                       END
                   ) AS outstanding_amount
            FROM Fines AS f
            INNER JOIN Loans AS l ON l.loan_id = f.loan_id
            INNER JOIN CirculationPolicies AS cp ON cp.policy_id = l.policy_id
            LEFT JOIN (
                SELECT fine_id, SUM(amount) AS total_paid
                FROM FinePayments
                GROUP BY fine_id
            ) AS p ON p.fine_id = f.fine_id
            GROUP BY cp.currency_code
            ORDER BY cp.currency_code
            """
        )
        fine_totals = cursor.fetchall()

        cursor.execute(
            """
            SELECT l.loan_id, m.membership_no,
                   CONCAT(m.first_name, ' ', m.last_name) AS member_name,
                   b.title, l.status,
                   CASE WHEN l.status = 'open' AND l.due_at < CURRENT_TIMESTAMP
                        THEN 'overdue' ELSE l.status END AS display_status,
                   l.due_at
            FROM Loans AS l
            INNER JOIN Members AS m ON m.member_id = l.member_id
            INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
            INNER JOIN Books AS b ON b.book_id = bc.book_id
            ORDER BY l.checked_out_at DESC
            LIMIT 6
            """
        )
        recent_loans = cursor.fetchall()
        return {"counts": counts, "fine_totals": fine_totals, "recent_loans": recent_loans}

    data, error = read_from_database(load)
    data = data or {"counts": {}, "fine_totals": [], "recent_loans": []}
    return render_template("dashboard.html", page_title="Dashboard", active="dashboard", data=data, db_error=error)


@app.get("/books")
def books():
    query = search_text()

    def load(cursor):
        pattern = f"%{query}%"
        cursor.execute(
            """
            SELECT b.book_id, b.title, b.isbn, b.publication_year,
                   b.language_code, b.status, p.publisher_name, c.category_name,
                   (SELECT GROUP_CONCAT(a.author_name ORDER BY ba.author_order SEPARATOR ', ')
                    FROM BookAuthors AS ba
                    INNER JOIN Authors AS a ON a.author_id = ba.author_id
                    WHERE ba.book_id = b.book_id) AS authors,
                   (SELECT COUNT(*) FROM BookCopies AS bc
                    WHERE bc.book_id = b.book_id) AS copy_count,
                   (SELECT COUNT(*) FROM BookCopies AS bc
                    WHERE bc.book_id = b.book_id
                      AND bc.lifecycle_status = %s) AS in_service_copies
            FROM Books AS b
            LEFT JOIN Publishers AS p ON p.publisher_id = b.publisher_id
            LEFT JOIN Categories AS c ON c.category_id = b.category_id
            WHERE (%s = '' OR b.title LIKE %s)
            ORDER BY b.title
            LIMIT 250
            """,
            ("in_service", query, pattern),
        )
        return cursor.fetchall()

    rows, error = read_from_database(load)
    return render_template(
        "books.html", page_title="Books", active="books", books=rows or [], query=query, db_error=error
    )


@app.get("/members")
def members():
    query = search_text()

    def load(cursor):
        pattern = f"%{query}%"
        cursor.execute(
            """
            SELECT member_id, membership_no, first_name, last_name, email,
                   phone, city, joined_on, expires_on, status
            FROM Members
            WHERE (%s = '' OR first_name LIKE %s OR last_name LIKE %s
                   OR CONCAT(first_name, ' ', last_name) LIKE %s OR email LIKE %s)
            ORDER BY last_name, first_name
            LIMIT 250
            """,
            (query, pattern, pattern, pattern, pattern),
        )
        return cursor.fetchall()

    rows, error = read_from_database(load)
    return render_template(
        "members.html", page_title="Members", active="members", members=rows or [], query=query, db_error=error
    )


@app.get("/loans")
def loans():
    query = search_text()
    status = request.args.get("status", "all")
    if status not in {"all", "open", "returned", "lost"}:
        status = "all"

    def load(cursor):
        pattern = f"%{query}%"
        cursor.execute(
            """
            SELECT l.loan_id, m.membership_no,
                   CONCAT(m.first_name, ' ', m.last_name) AS member_name,
                   b.title, bc.barcode, l.status, l.checked_out_at, l.due_at,
                   l.returned_at,
                   CASE WHEN l.status = 'open' AND l.due_at < CURRENT_TIMESTAMP
                        THEN 'overdue' ELSE l.status END AS display_status
            FROM Loans AS l
            INNER JOIN Members AS m ON m.member_id = l.member_id
            INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
            INNER JOIN Books AS b ON b.book_id = bc.book_id
            WHERE (%s = 'all' OR l.status = %s)
              AND (%s = '' OR m.membership_no LIKE %s
                   OR CONCAT(m.first_name, ' ', m.last_name) LIKE %s
                   OR b.title LIKE %s)
            ORDER BY l.checked_out_at DESC
            LIMIT 250
            """,
            (status, status, query, pattern, pattern, pattern),
        )
        return cursor.fetchall()

    rows, error = read_from_database(load)
    return render_template(
        "loans.html", page_title="Loans", active="loans", loans=rows or [], query=query,
        selected_status=status, db_error=error
    )


@app.get("/reservations")
def reservations():
    query = search_text()
    status = request.args.get("status", "all")
    allowed_statuses = {"all", "queued", "ready", "fulfilled", "cancelled", "expired"}
    if status not in allowed_statuses:
        status = "all"

    def load(cursor):
        pattern = f"%{query}%"
        cursor.execute(
            """
            SELECT r.reservation_id, r.status, r.placed_at, r.expires_at,
                   r.fulfilled_at, r.cancelled_at, m.membership_no,
                   CONCAT(m.first_name, ' ', m.last_name) AS member_name,
                   b.title, bc.barcode
            FROM Reservations AS r
            INNER JOIN Members AS m ON m.member_id = r.member_id
            INNER JOIN Books AS b ON b.book_id = r.book_id
            LEFT JOIN BookCopies AS bc
              ON bc.copy_id = r.allocated_copy_id AND bc.book_id = r.book_id
            WHERE (%s = 'all' OR r.status = %s)
              AND (%s = '' OR m.membership_no LIKE %s
                   OR CONCAT(m.first_name, ' ', m.last_name) LIKE %s
                   OR b.title LIKE %s)
            ORDER BY r.placed_at DESC
            LIMIT 250
            """,
            (status, status, query, pattern, pattern, pattern),
        )
        return cursor.fetchall()

    rows, error = read_from_database(load)
    return render_template(
        "reservations.html", page_title="Reservations", active="reservations",
        reservations=rows or [], query=query, selected_status=status, db_error=error
    )


@app.get("/fines")
def fines():
    query = search_text()

    def load(cursor):
        pattern = f"%{query}%"
        cursor.execute(
            """
            SELECT f.fine_id, f.assessed_amount, f.assessed_at, f.waived_at,
                   f.waiver_reason, COALESCE(p.total_paid, 0) AS total_paid,
                   CASE WHEN f.waived_at IS NOT NULL THEN 0
                        ELSE GREATEST(f.assessed_amount - COALESCE(p.total_paid, 0), 0)
                   END AS outstanding_amount,
                   cp.currency_code, l.loan_id, m.membership_no,
                   CONCAT(m.first_name, ' ', m.last_name) AS member_name,
                   b.title
            FROM Fines AS f
            INNER JOIN Loans AS l ON l.loan_id = f.loan_id
            INNER JOIN Members AS m ON m.member_id = l.member_id
            INNER JOIN BookCopies AS bc ON bc.copy_id = l.copy_id
            INNER JOIN Books AS b ON b.book_id = bc.book_id
            INNER JOIN CirculationPolicies AS cp ON cp.policy_id = l.policy_id
            LEFT JOIN (
                SELECT fine_id, SUM(amount) AS total_paid
                FROM FinePayments
                GROUP BY fine_id
            ) AS p ON p.fine_id = f.fine_id
            WHERE (%s = '' OR CONCAT(m.first_name, ' ', m.last_name) LIKE %s
                   OR m.membership_no LIKE %s OR b.title LIKE %s)
            ORDER BY f.assessed_at DESC
            LIMIT 250
            """,
            (query, pattern, pattern, pattern),
        )
        fine_rows = cursor.fetchall()

        cursor.execute(
            """
            SELECT fp.payment_id, fp.fine_id, fp.paid_at, fp.amount,
                   fp.payment_method, fp.reference_code, cp.currency_code,
                   CONCAT(m.first_name, ' ', m.last_name) AS member_name,
                   s.first_name AS staff_first_name, s.last_name AS staff_last_name
            FROM FinePayments AS fp
            INNER JOIN Fines AS f ON f.fine_id = fp.fine_id
            INNER JOIN Loans AS l ON l.loan_id = f.loan_id
            INNER JOIN Members AS m ON m.member_id = l.member_id
            INNER JOIN CirculationPolicies AS cp ON cp.policy_id = l.policy_id
            LEFT JOIN Staff AS s ON s.staff_id = fp.received_by_staff_id
            WHERE (%s = '' OR CONCAT(m.first_name, ' ', m.last_name) LIKE %s
                   OR m.membership_no LIKE %s)
            ORDER BY fp.paid_at DESC
            LIMIT 250
            """,
            (query, pattern, pattern),
        )
        return {"fines": fine_rows, "payments": cursor.fetchall()}

    data, error = read_from_database(load)
    data = data or {"fines": [], "payments": []}
    return render_template(
        "fines.html", page_title="Fines & Payments", active="fines",
        fines=data["fines"], payments=data["payments"], query=query, db_error=error
    )


if __name__ == "__main__":
    host = os.getenv("APP_HOST", "127.0.0.1")
    port = int(os.getenv("APP_PORT", "5000"))
    app.run(host=host, port=port, debug=False, use_reloader=False)

