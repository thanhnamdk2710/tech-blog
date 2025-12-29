-- Bài toán: Tìm top performers và so sánh với trung bình
WITH
    -- Bước 1: Tính tổng sales theo salesperson
    salesperson_totals AS (
        SELECT
            salesperson,
            region,
            SUM(amount) as total_sales,
            COUNT(*) as num_sales,
            AVG(amount) as avg_sale
        FROM
            sales
        GROUP BY
            salesperson,
            region
    ),
    -- Bước 2: Tính thống kê theo region
    region_stats AS (
        SELECT
            region,
            AVG(total_sales) as region_avg_total,
            MAX(total_sales) as region_max_total
        FROM
            salesperson_totals
        GROUP BY
            region
    ),
    -- Bước 3: Xếp hạng trong từng region
    ranked_salespeople AS (
        SELECT
            st.*,
            rs.region_avg_total,
            rs.region_max_total,
            RANK() OVER (
                PARTITION BY
                    st.region
                ORDER BY
                    st.total_sales DESC
            ) as region_rank,
            ROUND(
                (st.total_sales - rs.region_avg_total) / rs.region_avg_total * 100,
                2
            ) as pct_vs_avg
        FROM
            salesperson_totals st
            JOIN region_stats rs ON st.region = rs.region
    )
    -- Query cuối: Lấy kết quả với đầy đủ context
SELECT
    salesperson,
    region,
    total_sales,
    num_sales,
    ROUND(avg_sale, 2) as avg_sale,
    region_rank,
    pct_vs_avg as "% vs Region Avg",
    CASE
        WHEN pct_vs_avg > 8 THEN 'Top Performer'
        WHEN pct_vs_avg < -8 THEN 'Needs Improvement'
        ELSE 'On Track'
    END as performance_status
FROM
    ranked_salespeople
ORDER BY
    region,
    region_rank;
