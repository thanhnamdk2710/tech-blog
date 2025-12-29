-- Tạo dãy số từ 1 đến 10
WITH RECURSIVE
    numbers AS (
        SELECT
            1 as n
        UNION ALL
        SELECT
            n + 1
        FROM
            numbers
        WHERE
            n < 10
    )
SELECT
    *
FROM
    numbers;

-- Tạo date range
WITH RECURSIVE
    dates AS (
        SELECT
            DATE '2025-01-01' as d
        UNION ALL
        SELECT
            (d + INTERVAL '1 day')::DATE
        FROM
            dates
        WHERE
            d < DATE '2025-01-31'
    )
SELECT
    d::DATE as date
FROM
    dates;

-- Fibonacci sequence
WITH RECURSIVE
    fib AS (
        SELECT
            1 as n,
            0::BIGINT as fib_n,
            1::BIGINT as fib_next
        UNION ALL
        SELECT
            n + 1,
            fib_next,
            fib_n + fib_next
        FROM
            fib
        WHERE
            n < 20
    )
SELECT
    n,
    fib_n as fibonacci
FROM
    fib;
