"""Route and read-only query safety checks for the Flask demo."""

import unittest
from datetime import date, datetime
from decimal import Decimal
from unittest.mock import patch

from webapp import app as app_module


class FakeCursor:
    def __init__(self):
        self.statements = []
        self.last_statement = ""

    def execute(self, statement, params=None):
        self.last_statement = statement
        self.statements.append((statement, params))

    def fetchone(self):
        return {"total": 4}

    def fetchall(self):
        if "GROUP BY cp.currency_code" in self.last_statement:
            return [{"currency_code": "TRY", "outstanding_amount": Decimal("15.00")}]
        if "FROM Books AS b" in self.last_statement:
            return [{
                "book_id": 1, "title": "Database Systems", "isbn": "9780000000001",
                "publication_year": 2024, "language_code": "en", "status": "active",
                "publisher_name": "Academic Press", "category_name": "Technology",
                "authors": "Sam Author", "copy_count": 3, "in_service_copies": 2,
            }]
        if "FROM Members" in self.last_statement:
            return [{
                "member_id": 1, "membership_no": "MEM-0001", "first_name": "Riley",
                "last_name": "Reader", "email": "riley@example.test", "phone": None,
                "city": "Library City", "joined_on": date(2024, 1, 10),
                "expires_on": None, "status": "active",
            }]
        if "FROM Reservations AS r" in self.last_statement:
            return [{
                "reservation_id": 1, "status": "queued", "placed_at": datetime(2026, 1, 2),
                "expires_at": None, "fulfilled_at": None, "cancelled_at": None,
                "membership_no": "MEM-0001", "member_name": "Riley Reader",
                "title": "Database Systems", "barcode": None,
            }]
        if "FROM Fines AS f" in self.last_statement:
            return [{
                "fine_id": 1, "assessed_amount": Decimal("25.00"),
                "assessed_at": datetime(2026, 1, 1), "waived_at": None,
                "waiver_reason": None, "total_paid": Decimal("10.00"),
                "outstanding_amount": Decimal("15.00"), "currency_code": "TRY",
                "loan_id": 1, "membership_no": "MEM-0001", "member_name": "Riley Reader",
                "title": "Database Systems",
            }]
        if "FROM FinePayments AS fp" in self.last_statement:
            return [{
                "payment_id": 1, "fine_id": 1, "paid_at": datetime(2026, 1, 3),
                "amount": Decimal("10.00"), "payment_method": "cash",
                "reference_code": None, "currency_code": "TRY", "member_name": "Riley Reader",
                "staff_first_name": "Morgan", "staff_last_name": "Staff",
            }]
        if "FROM Loans AS l" in self.last_statement:
            return [{
                "loan_id": 1, "membership_no": "MEM-0001", "member_name": "Riley Reader",
                "title": "Database Systems", "barcode": "BC-0001", "status": "open",
                "checked_out_at": datetime(2026, 1, 1), "due_at": datetime(2026, 1, 15),
                "returned_at": None, "display_status": "overdue",
            }]
        return []

    def close(self):
        pass


class FakeConnection:
    def __init__(self):
        self.fake_cursor = FakeCursor()
        self.closed = False

    def cursor(self, dictionary=False):
        return self.fake_cursor

    def is_connected(self):
        return not self.closed

    def close(self):
        self.closed = True


class WebAppRouteTests(unittest.TestCase):
    def setUp(self):
        app_module.app.config.update(TESTING=True)
        self.client = app_module.app.test_client()

    def test_all_six_pages_render_with_database_rows_available(self):
        routes = {
            "/": "Dashboard",
            "/books": "Books",
            "/members": "Members",
            "/loans": "Loans",
            "/reservations": "Reservations",
            "/fines": "Fines &amp; Payments",
        }
        for route, heading in routes.items():
            with self.subTest(route=route):
                connection = FakeConnection()
                with patch.object(app_module, "connect_to_database", return_value=connection):
                    response = self.client.get(route)
                self.assertEqual(response.status_code, 200)
                self.assertIn(heading.encode(), response.data)
                self.assertNotIn(b"Database connection unavailable", response.data)
                self.assertTrue(connection.closed)
                self.assertTrue(all(sql.lstrip().upper().startswith("SELECT") for sql, _ in connection.fake_cursor.statements))
                if route in {"/", "/loans"}:
                    self.assertIn(b"Overdue", response.data)
                expected_record = {
                    "/": b"Recent circulation",
                    "/books": b"Database Systems",
                    "/members": b"riley@example.test",
                    "/loans": b"BC-0001",
                    "/reservations": b"Queued",
                    "/fines": b"TRY 15.00",
                }[route]
                self.assertIn(expected_record, response.data)

    def test_search_and_status_filters_are_bound_as_parameters(self):
        cases = [
            ("/books?q=%27%20OR%201%3D1--", "' OR 1=1--"),
            ("/members?q=reader%40example.com", "reader@example.com"),
            ("/loans?status=returned&q=reader", "reader"),
            ("/reservations?status=queued&q=reader", "reader"),
            ("/fines?q=reader", "reader"),
        ]
        for route, submitted_value in cases:
            with self.subTest(route=route):
                connection = FakeConnection()
                with patch.object(app_module, "connect_to_database", return_value=connection):
                    response = self.client.get(route)
                self.assertEqual(response.status_code, 200)
                self.assertTrue(connection.fake_cursor.statements)
                for sql, params in connection.fake_cursor.statements:
                    self.assertTrue(sql.lstrip().upper().startswith("SELECT"))
                    if params:
                        self.assertNotIn(submitted_value, sql)
                if "?q=" in route:
                    serialized_params = repr([params for _, params in connection.fake_cursor.statements])
                    self.assertIn(submitted_value, serialized_params)

    def test_missing_database_configuration_shows_actionable_error(self):
        with patch.object(
            app_module,
            "connect_to_database",
            side_effect=app_module.DatabaseConfigurationError(
                "Set DB_USER and DB_NAME in the project-root .env file."
            ),
        ):
            response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"Database connection unavailable", response.data)
        self.assertIn(b"Set DB_USER and DB_NAME", response.data)

    def test_mysql_authentication_error_is_sanitized(self):
        failure = app_module.MySQLError(msg="Access denied for the demo account", errno=1045)
        with patch.object(app_module, "connect_to_database", side_effect=failure):
            response = self.client.get("/books")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"MySQL rejected the configured credentials", response.data)
        self.assertNotIn(b"Access denied for the demo account", response.data)


if __name__ == "__main__":
    unittest.main()
