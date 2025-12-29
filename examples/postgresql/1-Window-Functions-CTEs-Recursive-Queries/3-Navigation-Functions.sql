SELECT
    salesperson,
    sale_date,
    amount,
    -- LAG: Giá trị của row trước
    LAG (amount) OVER (
        PARTITION BY
            salesperson
        ORDER BY
            sale_date
    ) as prev_sale,
    -- LEAD: Giá trị của row sau
    LEAD (amount) OVER (
        PARTITION BY
            salesperson
        ORDER BY
            sale_date
    ) as next_sale,
    -- Tính % thay đổi so với lần trước
    ROUND(
        (
            amount - LAG (amount) OVER (
                PARTITION BY
                    salesperson
                ORDER BY
                    sale_date
            )
        ) * 100.0 / NULLIF(
            LAG (amount) OVER (
                PARTITION BY
                    salesperson
                ORDER BY
                    sale_date
            ),
            0
        ),
        2
    ) as pct_change,
    -- FIRST_VALUE: Giá trị đầu tiên trong partition
    FIRST_VALUE (amount) OVER (
        PARTITION BY
            salesperson
        ORDER By
            sale_date
    ) as first_sale,
    -- LAST_VALUE: Giá trị cuối cùng (cần frame clause đúng)
    LAST_VALUE (amount) OVER (
        PARTITION BY
            salesperson
        ORDER By
            sale_date ROWS BETWEEN UNBOUNDED PRECEDING
            AND UNBOUNDED FOLLOWING
    ) as last_sale
FROM
    sales
ORDER BY
    region,
    sale_date