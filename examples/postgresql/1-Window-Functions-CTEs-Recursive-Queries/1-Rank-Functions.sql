-- Sample data
CREATE TABLE sales (
    id SERIAL PRIMARY KEY,
    salesperson VARCHAR(50),
    region VARCHAR(20),
    amount DECIMAL(10, 2),
    sale_date DATE
);

INSERT INTO
    sales (salesperson, region, amount, sale_date)
VALUES
    ('Nam', 'North', 1500.00, '2024-01-15'),
    ('Lan', 'North', 2300.00, '2024-01-16'),
    ('Minh', 'South', 1800.00, '2024-01-15'),
    ('Hoa', 'South', 2100.00, '2024-01-17'),
    ('Nam', 'North', 1900.00, '2024-01-20'),
    ('Lan', 'North', 1700.00, '2024-01-22'),
    ('Minh', 'South', 2500.00, '2024-01-25'),
    ('Hoa', 'South', 1600.00, '2024-01-28');

-- Rank Functions
SELECT
    salesperson,
    region,
    amount,
    -- ROW_NUMBER: Số thứ tự duy nhất (1, 2, 3, 4...)
    ROW_NUMBER() OVER (
        PARTITION BY
            region
        ORDER BY
            amount DESC
    ) as row_num,
    -- RANk: Cùng giá trị = cùng rank, có gap (1, 2, 2, 4)
    RANK() OVER (
        PARTITION BY
            region
        ORDER BY
            amount DESC
    ) as rank,
    -- DENSE_RANK: Cùng giá trị = cùng rank, không gap (1, 2, 2, 3)
    DENSE_RANK() OVER (
        PARTITION BY
            region
        ORDER BY
            amount DESC
    ) as dense_rank,
    -- NTILE: Chia thành N nhóm bằng nhau
    NTILE (2) OVER (
        PARTITION BY
            region
        ORDER By
            amount DESC
    ) as quartile
FROM
    sales;