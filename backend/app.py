import psycopg2
import repository
from repository import LibraryError

MENU = """
=== Library ===
 1. Search books
 2. Show available copies of a book
 3. Register new member
 4. Change a member's email
 5. Check out a copy
 6. Return a copy
 7. Show overdue loans
 8. Show a member's loans
 9. Reserve a book
10. Cancel a reservation
11. Delete a cancelled reservation
 0. Exit
"""

def read_text(prompt):
    while True:
        value = input(prompt).strip()
        if value:
            return value
        print("Please enter a value.")

def read_int(prompt):
    while True:
        value = input(prompt).strip()
        if value.isdigit() and int(value) > 0:
            return int(value)
        print("Please enter a positive whole number.")

def read_email(prompt):
    while True:
        value = read_text(prompt)
        if "@" in value and "." in value.split("@")[-1]:
            return value
        print("Please enter a valid email address.")

def print_rows(rows, columns):
    if not rows:
        print("No results.")
        return
    widths = [max(len(col), *(len(str(row[col])) for row in rows)) for col in columns]
    print("  ".join(col.ljust(w) for col, w in zip(columns, widths)))
    print("  ".join("-" * w for w in widths))
    for row in rows:
        print("  ".join(str(row[col]).ljust(w) for col, w in zip(columns, widths)))
    print(str(len(rows)) + " row(s)")

def do_search():
    term = read_text("Title or author: ")
    rows = repository.search_books(term)
    print_rows(rows, ["book_id", "title", "authors", "published_year", "available_copies"])

def do_available_copies():
    book_id = read_int("Book id: ")
    rows = repository.get_available_copies(book_id)
    print_rows(rows, ["copy_id", "barcode", "title"])

def do_add_member():
    first = read_text("First name: ")
    last = read_text("Last name: ")
    email = read_email("Email: ")
    row = repository.add_member(first, last, email)
    print("Registered member " + str(row["member_id"]) + ": " + row["first_name"] + " " + row["last_name"])

def do_update_email():
    member_id = read_int("Member id: ")
    email = read_email("New email: ")
    row = repository.update_member_email(member_id, email)
    print("Updated email for " + row["first_name"] + " " + row["last_name"] + " to " + row["email"])

def do_checkout():
    copy_id = read_int("Copy id: ")
    member_id = read_int("Member id: ")
    loan = repository.checkout_copy(copy_id, member_id)
    print("Loan " + str(loan["loan_id"]) + " registered. Due date: " + str(loan["due_date"]))

def do_return():
    copy_id = read_int("Copy id: ")
    loan = repository.return_copy(copy_id)
    message = "Loan " + str(loan["loan_id"]) + " returned."
    if loan["was_late"]:
        message += " The copy was returned late."
    print(message)

def do_overdue():
    rows = repository.list_overdue_loans()
    print_rows(rows, ["loan_id", "title", "member", "email", "due_date", "days_overdue"])

def do_member_loans():
    member_id = read_int("Member id: ")
    rows = repository.get_member_loans(member_id)
    print_rows(rows, ["loan_id", "title", "copy_id", "loan_date", "due_date", "returned"])

def do_reserve():
    book_id = read_int("Book id: ")
    member_id = read_int("Member id: ")
    row = repository.create_reservation(book_id, member_id)
    print("Reservation " + str(row["reservation_id"]) + " created.")

def do_cancel():
    reservation_id = read_int("Reservation id: ")
    row = repository.cancel_reservation(reservation_id)
    print("Reservation " + str(row["reservation_id"]) + " is now " + row["status"] + ".")

def do_delete():
    reservation_id = read_int("Reservation id: ")
    row = repository.delete_cancelled_reservation(reservation_id)
    print("Reservation " + str(row["reservation_id"]) + " deleted.")


ACTIONS = {
    "1": do_search,
    "2": do_available_copies,
    "3": do_add_member,
    "4": do_update_email,
    "5": do_checkout,
    "6": do_return,
    "7": do_overdue,
    "8": do_member_loans,
    "9": do_reserve,
    "10": do_cancel,
    "11": do_delete,
}

def main():
    while True:
        print(MENU)
        choice = input("Choose: ").strip()
        if choice == "0":
            print("Goodbye.")
            return
        action = ACTIONS.get(choice)
        if action is None:
            print("Unknown choice.")
            continue
        try:
            action()
        except LibraryError as error:
            print("Could not complete: " + str(error))
        except psycopg2.OperationalError:
            print("Could not connect to the database. Check that PostgreSQL is running and .env is correct.")
        except psycopg2.Error as error:
            print("Database error: " + error.__class__.__name__)
        except RuntimeError as error:
            print(error)
        except (KeyboardInterrupt, EOFError):
            print("\nGoodbye.")
            return


if __name__ == "__main__":
    main()
