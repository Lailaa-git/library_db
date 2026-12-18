DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'librarian') THEN
        DROP OWNED BY librarian;
        DROP ROLE librarian;
    END IF;
   IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'reader') THEN
        DROP OWNED BY reader;
        DROP ROLE reader;
    END IF;
END
$$;
CREATE ROLE reader NOLOGIN;
CREATE ROLE librarian NOLOGIN;

REVOKE CREATE ON SCHEMA public FROM PUBLIC;


GRANT USAGE ON SCHEMA public TO reader, librarian;
GRANT SELECT ON author, book, book_author, copy TO reader;
GRANT SELECT ON author, book, book_author, copy, member, loan, reservation TO librarian;
GRANT INSERT, UPDATE ON member TO librarian;
GRANT INSERT, UPDATE ON loan TO librarian;
GRANT INSERT, UPDATE, DELETE ON reservation TO librarian;
GRANT UPDATE (status) ON copy TO librarian;
