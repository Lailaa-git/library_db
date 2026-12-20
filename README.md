# library_db

For the project assigment i choose to make a database for a library. The database would store data about books, authors, physical book copies, memebers, loans and reservation using the application PostgreSQL. I also added a Python command line application.

## Project description

Often lilbraries have a lot of data to keep track of, many maístakes can happen and often these library need a complicated big system to keep track of everything. Often small libraries lack such systems, and therefore they lack a clear oveerview of which books are available or which are not returned or overdue. This project models that issue with a relational database with a python backend.
Users:

- **Librarians** register members, lend out and returns , and reservations.
- **Readers** search for books.

## Database overview

The database has seven tables. The ER diagram (Crow's Foot notation) is in `LibraryLendingData.png`, with the Mermaid source in `LibraryLendingData.mmd`.

| Table | Purpose |
|---|---|
| `author` | Authors. `birth_year` can be NULL if unknown. |
| `book` | A title (not a physical object): title, ISBN, year, genre. |
| `book_author` | Links books and authors. Resolves the many-to-many relationship. |
| `copy` | A physical copy of a book, with barcode and status (`available`, `on_loan`, `lost`). |
| `member` | Library members. |
| `loan` | A member borrows one copy. `returned_date` is NULL while the copy is on loan. |
| `reservation` | A member reserves a book (status `waiting`, `fulfilled`, `cancelled`). |

Relationships:

- book 1 : N copy
- member 1 : N loan
- copy 1 : N loan
- book N : M author (through "book_author")
- member 1 : N reservation
- book 1 : N reservation

Test data: 520 rows in total with 22 authors, 54 books, 54 book author links, 70 members, 130 copies, 160 loans, 30 reservations. It has active and overdue loans, returned books, late returns, lost books, inactive members, members without loans and authors with unknown birth year.

## Repository structure


sql/
  01_schema.sql     tables and constraints
  02_roles.sql      roles and permissions
  03_data.sql       test data
  04_queries.sql    query portfolio (18 queries)
  05_indexes.sql    index and EXPLAIN ANALYZE demonstration
backend/
  app.py            command line menu
  repository.py     all database access (SQL)
  db.py             connection handling
  requirements.txt  Python dependencies
  .env.example      configuration template
LibraryLendingData.mmd / .png   ER diagram


## Setup instructions

### Requirements

- PostgreSQL 
- Python 
- Git

### Creating and populating the database

Run these commands from the root of the repository. Then use "psql", the PostgreSQL command line tool.

1. Create the database:

psql -d postgres -c "CREATE DATABASE library_db;"


2. Run the scripts in order:

psql -d library_db -f sql/1_schema.sql
psql -d library_db -f sql/2_roles.sql
psql -d library_db -f sql/3_data.sql


"1_schema.sql" drops and recreates all tables, so it can be run again to reset the database. "3_data.sql" starts with "TRUNCATE", so it can also be run again without creating duplicates.

3. Create the login user for the Python application. Here you can choose your own password:

psql -d library_db -c "CREATE ROLE library_app LOGIN PASSWORD "choose_a_password" IN ROLE librarian;"
If your PostgreSQL requires a user, add "-U your_postgres_user" to the commands.

### Running the backend

1. Go to the backend folder:

cd backend
python3 -m venv venv
source venv/bin/activate
 

2. Install dependencies:


pip install -r requirements.txt


3. Create your configuration file by copying the template, then fill in your password:

cp .env.example .env

4. Start the application:


python3 app.py


### Configuration

The backend reads these settings from "backend/.env":

| Variable | Meaning | Example |
|---|---|---|
| "DB_HOST" | Database host | "localhost" |
| "DB_PORT" | Database port | "5432" |
| "DB_NAME" | Database name | "library_db" |
| "DB_USER" | Login user for the app | "library_app" |
| "DB_PASSWORD" | Password for that user | your own password |

The ".env" file is listed in ".gitignore" but it would never be committed.

## Backend operations
The menu in "app.py" offers 11 operations:

| Menu | Operation | Type |
|---|---|---|
| 1 | Search books by title or author (joins book, book_author, author, copy) | Read |
| 2 | Show available copies of a book | Read |
| 3 | Register a new member | Create |
| 4 | Change a member's email | Update |
| 5 | Check out a copy | Create + update, transaction |
| 6 | Return a copy | Update, transaction |
| 7 | Show overdue loans (joins loan, copy, book, member) | Read |
| 8 | Show a member's loan history | Read |
| 9 | Reserve a book | Create |
| 10 | Cancel a reservation | Update |
| 11 | Delete a cancelled reservation | Delete |

All SQL uses parameterized queries ("%s" placeholders), so user input is never inserted directly into SQL text. Database access is separated from the menu: "app.py" handles input and output, and "repository.py" contains all SQL. Errors are handled in two layers: "LibraryError" is raised for rule violations and shown as a readable message, while database errors and connection failures are caught in the menu loop so the application does not crash.

## Query portfolio
"sql/04_queries.sql" contains 18 queries. Each prints a label ("Q1", "Q2", etc) before its result. Q16 to Q18 change data inside "BEGIN ROLLBACK", so the file can be run repeatedly without altering the data.

| Query | Question | Concepts |
|---|---|---|
| Q1 | Which Fantasy Romance books were published in 2023 or later? | SELECT, WHERE, ORDER BY |
| Q2 | Which titles contain the word "court"? | ILIKE search |
| Q3 | Which authors have an unknown birth year? | NULL handling (IS NULL) |
| Q4 | List all authors, showing "Unknown" when birth year is missing | NULL handling (COALESCE) |
| Q5 | How many copies have each status? | Aggregate function COUNT, GROUP BY |
| Q6 | Which authors have three or more books in the library? | JOIN, GROUP BY, HAVING |
| Q7 | Which copies are on loan right now, and to whom? | JOIN of four tables |
| Q8 | Which loans are overdue, and for how many days? | JOIN of four tables, date arithmetic |
| Q9 | Which ten books are borrowed most often? | JOIN, GROUP BY, ORDER BY, LIMIT |
| Q10 | Which members have never borrowed anything? | Subquery (NOT EXISTS) |
| Q11 | Which books have more copies than the average book? | Subquery in HAVING |
| Q12 | What is the average loan length per genre? | AVG, NULL excluded from the average |
| Q13 | Which books have never been borrowed? | LEFT JOIN, HAVING |
| Q14 | Which books have the most waiting reservations? | JOIN, WHERE, GROUP BY |
| Q15 | Which members return books late most often? | GROUP BY, HAVING |
| Q16 | Register a new member | INSERT with RETURNING |
| Q17 | Return a loan and mark the copy as available | UPDATE (two statements) |
| Q18 | Remove cancelled reservations | DELETE with RETURNING |

## Important design decisions

### Modelling

- Reservations refer to a book, not a copy. A reader wants the book, not a specific physical copy.
- Loans refer to a copy, not a book. This shows exactly which physical copy is lent out.
- "copy.status" is stored even though it can be derived from "loan". This is a deliberate trade-off: a small amount of duplication in exchange for fast and simple availability checks. The risk is that the two can get out of sync, which is why lending and returning are done in a transaction.
- Foreign keys use "ON DELETE RESTRICT" for loans, copies and authors, so history cannot be lost by accident. Reservations are deleted together with their book or member ("CASCADE"), and "book_author" rows are deleted with their book.
- CHECK constraints protect the data: "due_date" > "loan_date", "returned_dat" >= "loan_date", valid status values, and sensible year ranges.

### Security

- Two roles with the principle of least privilege ("sql/02_roles.sql"):
  - "reader" can only read "author", "book", "book_author" and "copy".
  - "Librarian" can read all tables, insert and update members and loans, insert, update and delete reservations, and update only the "status" column of "copy". It cannot delete loans or members, change books, or alter the schema.
- The application connects as "library_app", a login user that is a member of "librarian". It does not use an administrator account. This was tested: deleting loans, updating books, inserting books and dropping tables are all refused with "InsufficientPrivilege".
- Credentials are read from environment variables (".env"), never written in code, and ".env" is excluded from Git.
- All queries are parameterized, which protects against SQL injection.

### Transactions

Lending a copy runs several statements in one transaction:
1. check that the member exists and is active,
2. set the copy to "on_loan", but only if it is currently "available",
3. insert the loan.
This has to be a transaction because the copy status and the loan record describe the same fact. Without a transaction, a failure after step 2 could leave a copy marked as lent out with no loan, or the opposite. With a transaction, either everything is saved or nothing is. This was tested by trying to lend a copy with an invalid due date where the database rejected the loan with a violation check, and the copy was still "available" afterwards. Step 2 uses a conditional update ("WHERE" status = "available"), so two librarians cannot lend the same copy at the same time. Returning a copy ("return_copy") works the same way: the loan is closed and the copy is set to "available" in one transaction.

### Optimization

"sql/05_indexes.sql" compares the same query before and after an index. The real tables are small, so the test uses a temporary table with 200,000 generated loans using :

sql
SELECT * FROM loan_perf WHERE member_id = 1234;


Plan | Execution time 

Before index | Seq Scan (read all 200,000 rows, discarded 199,960) | 7.3 ms |
After "CREATE INDEX ... (member_id)" | Bitmap Index Scan (went directly to the 40 matching rows) | 0.56 ms |
The index made the query about 13 times faster, because the database no longer has to read the whole table. The cost is extra storage and slightly slower inserts. The index is clearly worth it for a column that is searched often and has many different values. The script also creates six indexes on the real tables: on the foreign keys "copy.book_id", "loan.copy_id", "loan.member_id", "reservation.book_id" and "reservation.member_id", and a partial index on "loan.due_date" for open loans only. With only a few hundred rows the database may still choose to read the whole table, which is correct behaviour for small tables, but the indexes will matter as the data grows.

