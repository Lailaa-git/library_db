
-- PRO2003 Project Assignment

DROP TABLE IF EXISTS reservation CASCADE;
DROP TABLE IF EXISTS loan CASCADE;
DROP TABLE IF EXISTS copy CASCADE;
DROP TABLE IF EXISTS book_author CASCADE;
DROP TABLE IF EXISTS member CASCADE;
DROP TABLE IF EXISTS book CASCADE;
DROP TABLE IF EXISTS author CASCADE;

CREATE TABLE author (
    author_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name  VARCHAR(100) NOT NULL,
    last_name   VARCHAR(100) NOT NULL,
    birth_year  SMALLINT,  -- may be NULL if unknown
    CONSTRAINT ck_author_birth_year
        CHECK (birth_year IS NULL OR birth_year BETWEEN 1000 AND 2100)
);


CREATE TABLE book (
    book_id         INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title           VARCHAR(255) NOT NULL,
    isbn            VARCHAR(17)  NOT NULL UNIQUE,
    published_year  SMALLINT     NOT NULL,
    genre           VARCHAR(50)  NOT NULL,
    CONSTRAINT ck_book_published_year
        CHECK (published_year BETWEEN 1400 AND 2100)
);


CREATE TABLE book_author (
    book_id    INTEGER NOT NULL,
    author_id  INTEGER NOT NULL,
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT fk_book_author_book
        FOREIGN KEY (book_id) REFERENCES book (book_id) ON DELETE CASCADE,
    CONSTRAINT fk_book_author_author
        FOREIGN KEY (author_id) REFERENCES author (author_id) ON DELETE RESTRICT
);


CREATE TABLE copy (
    copy_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    book_id        INTEGER     NOT NULL,
    barcode        VARCHAR(20) NOT NULL UNIQUE,
    status         VARCHAR(20) NOT NULL DEFAULT 'available',
    acquired_date  DATE        NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT fk_copy_book
        FOREIGN KEY (book_id) REFERENCES book (book_id) ON DELETE RESTRICT,
    CONSTRAINT ck_copy_status
        CHECK (status IN ('available', 'on_loan', 'lost'))
);


CREATE TABLE member (
    member_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name   VARCHAR(100) NOT NULL,
    last_name    VARCHAR(100) NOT NULL,
    email        VARCHAR(255) NOT NULL UNIQUE,
    joined_date  DATE         NOT NULL DEFAULT CURRENT_DATE,
    active       BOOLEAN      NOT NULL DEFAULT TRUE
);


CREATE TABLE loan (
    loan_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    copy_id        INTEGER NOT NULL,
    member_id      INTEGER NOT NULL,
    loan_date      DATE    NOT NULL DEFAULT CURRENT_DATE,
    due_date       DATE    NOT NULL,
    returned_date  DATE,
    CONSTRAINT fk_loan_copy
        FOREIGN KEY (copy_id) REFERENCES copy (copy_id) ON DELETE RESTRICT,
    CONSTRAINT fk_loan_member
        FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE RESTRICT,
    CONSTRAINT ck_loan_due_after_loan
        CHECK (due_date > loan_date),
    CONSTRAINT ck_loan_returned_after_loan
        CHECK (returned_date IS NULL OR returned_date >= loan_date)
);


CREATE TABLE reservation (
    reservation_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    book_id         INTEGER     NOT NULL,
    member_id       INTEGER     NOT NULL,
    reserved_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status          VARCHAR(20) NOT NULL DEFAULT 'waiting',
    CONSTRAINT fk_reservation_book
        FOREIGN KEY (book_id) REFERENCES book (book_id) ON DELETE CASCADE,
    CONSTRAINT fk_reservation_member
        FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE CASCADE,
    CONSTRAINT ck_reservation_status
        CHECK (status IN ('waiting', 'fulfilled', 'cancelled'))
);
