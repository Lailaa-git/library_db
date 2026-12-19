\echo 'Performance test: create 200000 test loans in a temporary table'
CREATE TEMP TABLE loan_perf AS
SELECT g AS loan_id,
       (random() * 4999)::int + 1 AS member_id,
       (random() * 1999)::int + 1 AS copy_id,
       DATE '2020-01-01' + (random() * 2500)::int AS loan_date
FROM generate_series(1, 200000) AS g;

ANALYZE loan_perf;
\echo 'Before index'
EXPLAIN ANALYZE
SELECT * FROM loan_perf WHERE member_id = 1234;

CREATE INDEX idx_loan_perf_member_id ON loan_perf (member_id);

ANALYZE loan_perf;
\echo 'After index'
EXPLAIN ANALYZE
SELECT * FROM loan_perf WHERE member_id = 1234;
\echo 'Indexes for the real tables'
CREATE INDEX IF NOT EXISTS idx_copy_book_id ON copy (book_id);
CREATE INDEX IF NOT EXISTS idx_loan_copy_id ON loan (copy_id);
CREATE INDEX IF NOT EXISTS idx_loan_member_id ON loan (member_id);
CREATE INDEX IF NOT EXISTS idx_reservation_book_id ON reservation (book_id);
CREATE INDEX IF NOT EXISTS idx_reservation_member_id ON reservation (member_id);
CREATE INDEX IF NOT EXISTS idx_loan_open_due_date ON loan (due_date) WHERE returned_date IS NULL;
\echo 'Index list'
SELECT tablename, indexname
FROM pg_indexes
WHERE schemaname = 'public' AND indexname LIKE 'idx_%'
ORDER BY tablename, indexname;
