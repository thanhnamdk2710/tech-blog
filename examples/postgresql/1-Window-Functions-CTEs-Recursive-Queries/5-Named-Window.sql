SELECT
    salesperson,
    region,
    sale_date,
    amount,
    ROW_NUMBER() OVER w as row_num,
    RANK() OVER w as rank,
    SUM(amount) OVER w as running_total
FROM
    sales
WINDOW
    w AS (
        PARTITION BY
            region
        ORDER BY
            amount DESC
    )
ORDER BY
    region,
    amount DESC