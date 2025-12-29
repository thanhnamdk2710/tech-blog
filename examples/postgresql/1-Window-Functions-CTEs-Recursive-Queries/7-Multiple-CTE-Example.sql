-- Sample data
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,
    amount NUMERIC(12, 2) NOT NULL
);

INSERT INTO
    orders (customer_id, order_date, amount)
VALUES
    (1, '2023-01-05', 100),
    (1, '2023-02-10', 120),
    (1, '2023-03-15', 150),
    (2, '2023-01-20', 200),
    (2, '2023-02-25', 180),
    (3, '2023-01-28', 90),
    (4, '2023-02-03', 130),
    (4, '2023-03-08', 160),
    (4, '2023-04-10', 170),
    (5, '2023-02-14', 220),
    (5, '2023-03-20', 210),
    (6, '2023-03-02', 300),
    (6, '2023-04-05', 280),
    (6, '2023-05-06', 260),
    (7, '2023-03-18', 150),
    (8, '2023-04-01', 400),
    (8, '2023-05-02', 420),
    (9, '2023-04-15', 180),
    (10, '2023-05-10', 500);

-- Bài toán: Phân tích cohort theo tháng đầu tiên mua hàng
WITH
    -- CTE 1: Xác định tháng đầu tiên của mỗi customer
    customer_first_month AS (
        SELECT
            customer_id,
            DATE_TRUNC ('month', MIN(order_date)) as cohort_month
        FROM
            orders
        GROUP BY
            customer_id
    ),
    -- CTE 2: Join với orders để có cohort info cho mỗi order
    orders_with_cohort AS (
        SELECT
            o.*,
            cfm.cohort_month,
            DATE_TRUNC ('month', o.order_date) as order_month,
            -- Số tháng từ khi join
            EXTRACT(
                YEAR
                FROM
                    AGE (
                        DATE_TRUNC ('month', o.order_date),
                        cfm.cohort_month
                    )
            ) * 12 + EXTRACT(
                MONTH
                FROM
                    AGE (
                        DATE_TRUNC ('month', o.order_date),
                        cfm.cohort_month
                    )
            ) as months_since_first
        FROM
            orders o
            JOIN customer_first_month cfm ON o.customer_id = cfm.customer_id
    ),
    -- CTE 3: Aggregate theo cohort và month number
    cohort_data AS (
        SELECT
            cohort_month,
            months_since_first,
            COUNT(DISTINCT customer_id) as customers,
            SUM(amount) as revenue
        FROM
            orders_with_cohort
        GROUP BY
            cohort_month,
            months_since_first
    ),
    -- CTE 4: Lấy size của mỗi cohort (tháng 0)
    cohort_sizes AS (
        SELECT
            cohort_month,
            customers as cohort_size
        FROM
            cohort_data
        WHERE
            months_since_first = 0
    )
    -- Final: Tính retention rate
SELECT
    TO_CHAR (cd.cohort_month, 'YYYY-MM') as cohort,
    cd.months_since_first as month_n,
    cd.customers,
    cs.cohort_size,
    ROUND(cd.customers * 100.0 / cs.cohort_size, 2) as retention_pct,
    cd.revenue
FROM
    cohort_data cd
    JOIN cohort_sizes cs ON cd.cohort_month = cs.cohort_month
ORDER BY
    cd.cohort_month,
    cd.months_since_first;
