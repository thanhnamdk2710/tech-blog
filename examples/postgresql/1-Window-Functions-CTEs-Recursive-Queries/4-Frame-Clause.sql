SELECT
    sale_date,
    amount,
    -- Trung bình 3 ngày gần nhất (current + 2 ngày trước)
    ROUND(
        AVG(amount) OVER (
            ORDER BY
                sale_date ROWS BETWEEN 2 PRECEDING
                AND CURRENT ROW
        ),
        2
    ) as moving_avg_3d,
    -- Trung bình centered (1 trước + current + 1 sau)
    ROUND(
        AVG(amount) OVER (
            ORDER BY
                sale_date ROWS BETWEEN 1 PRECEDING
                AND 1 FOLLOWING
        ),
        2
    ) as centered_avg
FROM
    sales
ORDER BY
    sale_date