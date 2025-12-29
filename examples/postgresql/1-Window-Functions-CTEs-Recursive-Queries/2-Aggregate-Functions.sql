SELECT
    salesperson,
    region,
    amount,
    sale_date,
    -- Tổng theo region
    SUM(amount) OVER (
        PARTITION BY
            region
    ) as region_total,
    -- Trung bình theo region
    AVG(amount) OVER (
        PARTITION BY
            region
    ) as region_avg,
    -- % đóng góp vào region
    ROUND(
        amount * 100.0 / SUM(amount) OVER (
            PARTITION BY
                region
        ),
        2
    ) as pct_of_region,
    -- Running total (cộng dồn theo thời gian)
    SUM(amount) OVER (
        PARTITION BY
            region
        ORDER By
            sale_date ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
    ) as running_total
FROM
    sales
ORDER BY
    region,
    sale_date