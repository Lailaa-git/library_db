from psycopg2 import errors

from db import transaction

class LibraryError(Exception):
    pass

def search_books(term):
    pattern = "%" + term + "%"
    with transaction() as cur:
        cur.execute(
            """
            SELECT b.book_id,
                   b.title,
                   b.published_year,
                   b.genre,
                   (SELECT string_agg(a.first_name || ' ' || a.last_name, ', '
                                      ORDER BY a.last_name)
                    FROM book_author ba
                    JOIN author a ON a.author_id = ba.author_id
                    WHERE ba.book_id = b.book_id) AS authors,
                   (SELECT COUNT(*)
                    FROM copy c
                    WHERE c.book_id = b.book_id AND c.status = 'available') AS available_copies
            FROM book b
            WHERE b.title ILIKE %s
               OR EXISTS (
                    SELECT 1
                    FROM book_author ba2
                    JOIN author a2 ON a2.author_id = ba2.author_id
                    WHERE ba2.book_id = b.book_id
                      AND (a2.first_name || ' ' || a2.last_name) ILIKE %s)
            ORDER BY b.title
            """,
            (pattern, pattern),
        )
        return cur.fetchall()

def get_available_copies(book_id):
    with transaction() as cur:
        cur.execute(
            """
            SELECT c.copy_id, c.barcode, b.title
            FROM copy c
            JOIN book b ON b.book_id = c.book_id
            WHERE c.book_id = %s AND c.status = 'available'
            ORDER BY c.copy_id
            """,
            (book_id,),
        )
        return cur.fetchall()

def add_member(first_name, last_name, email):
    try:
        with transaction() as cur:
            cur.execute(
                """
                INSERT INTO member (first_name, last_name, email)
                VALUES (%s, %s, %s)
                RETURNING member_id, first_name, last_name, email, joined_date
                """,
                (first_name, last_name, email),
            )
            return cur.fetchone()
    except errors.UniqueViolation:
        raise LibraryError("A member with that email already exists.")

def update_member_email(member_id, new_email):
    try:
        with transaction() as cur:
            cur.execute(
                """
                UPDATE member
                SET email = %s
                WHERE member_id = %s
                RETURNING member_id, first_name, last_name, email
                """,
                (new_email, member_id),
            )
            row = cur.fetchone()
    except errors.UniqueViolation:
        raise LibraryError("That email is already used by another member.")
    if row is None:
        raise LibraryError("No member with id " + str(member_id) + ".")
    return row

def checkout_copy(copy_id, member_id, days=21):
    with transaction() as cur:
        cur.execute("SELECT active FROM member WHERE member_id = %s", (member_id,))
        member = cur.fetchone()
        if member is None:
            raise LibraryError("No member with id " + str(member_id) + ".")
        if not member["active"]:
            raise LibraryError("This member is not active and cannot borrow.")

        cur.execute(
            """
            UPDATE copy
            SET status = 'on_loan'
            WHERE copy_id = %s AND status = 'available'
            RETURNING copy_id
            """,
            (copy_id,),
        )
        if cur.fetchone() is None:
            raise LibraryError("Copy " + str(copy_id) + " does not exist or is not available.")

        cur.execute(
            """
            INSERT INTO loan (copy_id, member_id, due_date)
            VALUES (%s, %s, CURRENT_DATE + %s)
            RETURNING loan_id, copy_id, member_id, loan_date, due_date
            """,
            (copy_id, member_id, days),
        )
        return cur.fetchone()

def return_copy(copy_id):
    with transaction() as cur:
        cur.execute(
            """
            UPDATE loan
            SET returned_date = CURRENT_DATE
            WHERE copy_id = %s AND returned_date IS NULL
            RETURNING loan_id, member_id, due_date, returned_date
            """,
            (copy_id,),
        )
        loan = cur.fetchone()
        if loan is None:
            raise LibraryError("Copy " + str(copy_id) + " has no active loan.")

        cur.execute(
            "UPDATE copy SET status = 'available' WHERE copy_id = %s",
            (copy_id,),
        )
        loan["was_late"] = loan["returned_date"] > loan["due_date"]
        return loan

def list_overdue_loans():
    with transaction() as cur:
        cur.execute(
            """
            SELECT l.loan_id,
                   b.title,
                   m.first_name || ' ' || m.last_name AS member,
                   m.email,
                   l.due_date,
                   CURRENT_DATE - l.due_date AS days_overdue
            FROM loan l
            JOIN copy c ON c.copy_id = l.copy_id
            JOIN book b ON b.book_id = c.book_id
            JOIN member m ON m.member_id = l.member_id
            WHERE l.returned_date IS NULL AND l.due_date < CURRENT_DATE
            ORDER BY days_overdue DESC
            """
        )
        return cur.fetchall()

def get_member_loans(member_id):
    with transaction() as cur:
        cur.execute("SELECT 1 FROM member WHERE member_id = %s", (member_id,))
        if cur.fetchone() is None:
            raise LibraryError("No member with id " + str(member_id) + ".")
        cur.execute(
            """
            SELECT l.loan_id, b.title, c.copy_id, l.loan_date, l.due_date,
                   COALESCE(l.returned_date::text, 'not returned') AS returned
            FROM loan l
            JOIN copy c ON c.copy_id = l.copy_id
            JOIN book b ON b.book_id = c.book_id
            WHERE l.member_id = %s
            ORDER BY l.loan_date DESC
            """,
            (member_id,),
        )
        return cur.fetchall()

def create_reservation(book_id, member_id):
    with transaction() as cur:
        cur.execute("SELECT title FROM book WHERE book_id = %s", (book_id,))
        if cur.fetchone() is None:
            raise LibraryError("No book with id " + str(book_id) + ".")
        cur.execute("SELECT active FROM member WHERE member_id = %s", (member_id,))
        member = cur.fetchone()
        if member is None:
            raise LibraryError("No member with id " + str(member_id) + ".")
        if not member["active"]:
            raise LibraryError("This member is not active and cannot reserve.")
        cur.execute(
            """
            SELECT 1 FROM reservation
            WHERE book_id = %s AND member_id = %s AND status = 'waiting'
            """,
            (book_id, member_id),
        )
        if cur.fetchone() is not None:
            raise LibraryError("This member already has a waiting reservation for the book.")
        cur.execute(
            """
            INSERT INTO reservation (book_id, member_id)
            VALUES (%s, %s)
            RETURNING reservation_id, book_id, member_id, reserved_at, status
            """,
            (book_id, member_id),
        )
        return cur.fetchone()

def cancel_reservation(reservation_id):
    with transaction() as cur:
        cur.execute(
            """
            UPDATE reservation
            SET status = 'cancelled'
            WHERE reservation_id = %s AND status = 'waiting'
            RETURNING reservation_id, status
            """,
            (reservation_id,),
        )
        row = cur.fetchone()
    if row is None:
        raise LibraryError("No waiting reservation with id " + str(reservation_id) + ".")
    return row

def delete_cancelled_reservation(reservation_id):
    with transaction() as cur:
        cur.execute(
            """
            DELETE FROM reservation
            WHERE reservation_id = %s AND status = 'cancelled'
            RETURNING reservation_id
            """,
            (reservation_id,),
        )
        row = cur.fetchone()
    if row is None:
        raise LibraryError("No cancelled reservation with id " + str(reservation_id) + ".")
    return row
