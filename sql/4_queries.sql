\echo 'Q1'
SELECT title, published_year, genre
FROM book
WHERE genre = 'Fantasy Romance' AND published_year >= 2023
ORDER BY published_year DESC, title;

\echo 'Q2'
SELECT title, published_year
FROM book
WHERE title ILIKE '%court%'
ORDER BY title;

\echo 'Q3'
SELECT first_name, last_name
FROM author
WHERE birth_year IS NULL
ORDER BY last_name;

\echo 'Q4'
SELECT first_name || ' ' || last_name AS author,
       COALESCE(birth_year::text, 'Unknown') AS birth_year
FROM author
ORDER BY last_name;

\echo 'Q5'
SELECT status, COUNT(*) AS copies
FROM copy
GROUP BY status
ORDER BY copies DESC;

\echo 'Q6'
SELECT a.first_name, a.last_name, COUNT(*) AS books
FROM author a
JOIN book_author ba ON ba.author_id = a.author_id
GROUP BY a.author_id, a.first_name, a.last_name
HAVING COUNT(*) >= 3
ORDER BY books DESC, a.last_name;

\echo 'Q7'
SELECT b.title, c.barcode,
       m.first_name || ' ' || m.last_name AS member,
       l.loan_date, l.due_date
FROM loan l
JOIN copy c ON c.copy_id = l.copy_id
JOIN book b ON b.book_id = c.book_id
JOIN member m ON m.member_id = l.member_id
WHERE l.returned_date IS NULL
ORDER BY l.due_date;

\echo 'Q8'
SELECT b.title,
       m.first_name || ' ' || m.last_name AS member,
       m.email,
       l.due_date,
       CURRENT_DATE - l.due_date AS days_overdue
FROM loan l
JOIN copy c ON c.copy_id = l.copy_id
JOIN book b ON b.book_id = c.book_id
JOIN member m ON m.member_id = l.member_id
WHERE l.returned_date IS NULL AND l.due_date < CURRENT_DATE
ORDER BY days_overdue DESC;

\echo 'Q9'
SELECT b.title, COUNT(*) AS times_borrowed
FROM loan l
JOIN copy c ON c.copy_id = l.copy_id
JOIN book b ON b.book_id = c.book_id
GROUP BY b.book_id, b.title
ORDER BY times_borrowed DESC, b.title
LIMIT 10;

\echo 'Q10'
SELECT m.member_id, m.first_name, m.last_name, m.email
FROM member m
WHERE NOT EXISTS (
    SELECT 1 FROM loan l WHERE l.member_id = m.member_id
)
ORDER BY m.member_id;

\echo 'Q11'
SELECT b.title, COUNT(*) AS copies
FROM book b
JOIN copy c ON c.book_id = b.book_id
GROUP BY b.book_id, b.title
HAVING COUNT(*) > (
    SELECT AVG(n)
    FROM (SELECT COUNT(*) AS n FROM copy GROUP BY book_id) per_book
)
ORDER BY copies DESC, b.title;

\echo 'Q12'
SELECT b.genre,
       COUNT(*) AS returned_loans,
       ROUND(AVG(l.returned_date - l.loan_date), 1) AS avg_days_borrowed
FROM loan l
JOIN copy c ON c.copy_id = l.copy_id
JOIN book b ON b.book_id = c.book_id
WHERE l.returned_date IS NOT NULL
GROUP BY b.genre
ORDER BY avg_days_borrowed DESC;

\echo 'Q13'
SELECT b.title
FROM book b
LEFT JOIN copy c ON c.book_id = b.book_id
LEFT JOIN loan l ON l.copy_id = c.copy_id
GROUP BY b.book_id, b.title
HAVING COUNT(l.loan_id) = 0
ORDER BY b.title;

\echo 'Q14'
SELECT b.title, COUNT(*) AS waiting
FROM reservation r
JOIN book b ON b.book_id = r.book_id
WHERE r.status = 'waiting'
GROUP BY b.book_id, b.title
ORDER BY waiting DESC, b.title;

\echo 'Q15'
SELECT m.member_id, m.first_name, m.last_name, COUNT(*) AS late_returns
FROM loan l
JOIN member m ON m.member_id = l.member_id
WHERE l.returned_date > l.due_date
GROUP BY m.member_id, m.first_name, m.last_name
HAVING COUNT(*) >= 3
ORDER BY late_returns DESC, m.last_name;

\echo 'Q16'
BEGIN;
INSERT INTO member (first_name, last_name, email)
VALUES ('Test', 'Person', 'test.person@example.com')
RETURNING member_id, first_name, last_name, joined_date, active;
ROLLBACK;

\echo 'Q17'
BEGIN;
UPDATE loan
SET returned_date = CURRENT_DATE
WHERE loan_id = (SELECT MIN(loan_id) FROM loan WHERE returned_date IS NULL)
RETURNING loan_id, copy_id, returned_date;
UPDATE copy
SET status = 'available'
WHERE status = 'on_loan'
  AND copy_id IN (SELECT copy_id FROM loan WHERE returned_date = CURRENT_DATE)
RETURNING copy_id, status;
ROLLBACK;

\echo 'Q18'
BEGIN;
DELETE FROM reservation
WHERE status = 'cancelled'
RETURNING reservation_id, book_id, member_id;
ROLLBACK;
