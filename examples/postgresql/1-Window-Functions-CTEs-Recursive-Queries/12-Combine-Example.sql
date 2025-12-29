-- Bài toán phức tạp:
-- 1. Lấy org hierarchy
-- 2. Tính sales metrics cho mỗi người
-- 3. Roll up sales theo hierarchy
-- 4. Xếp hạng performance
WITH RECURSIVE
    -- Bước 1: Build org tree
    org_tree AS (
        SELECT
            id,
            name,
            title,
            manager_id,
            salary,
            1 as level,
            ARRAY[id] as path_ids,
            ARRAY[name]::VARCHAR[] as path_names
        FROM
            employees_hierarchy
        WHERE
            manager_id IS NULL
        UNION ALL
        SELECT
            e.id,
            e.name,
            e.title,
            e.manager_id,
            e.salary,
            ot.level + 1,
            ot.path_ids || e.id,
            ot.path_names || e.name
        FROM
            employees_hierarchy e
            JOIN org_tree ot ON e.manager_id = ot.id
    ),
    -- Bước 2: Giả sử mỗi employee có sales (fake data for demo)
    employee_sales AS (
        SELECT
            ot.*,
            -- Fake sales data: senior = more sales
            (RANDOM() * 10000 + ot.salary * 2)::DECIMAL(10, 2) as personal_sales
        FROM
            org_tree ot
    ),
    -- Bước 3: Calculate team sales (sum của bản thân + all reports)
    team_sales AS (
        SELECT
            es.id,
            es.name,
            es.level,
            es.personal_sales,
            -- Tính tổng sales của tất cả người trong path có chứa employee này
            (
                SELECT
                    COALESCE(SUM(es2.personal_sales), 0)
                FROM
                    employee_sales es2
                WHERE
                    es.id = ANY (es2.path_ids)
            ) as team_total_sales
        FROM
            employee_sales es
    ),
    -- Bước 4: Rank và calculate metrics
    final_metrics AS (
        SELECT
            ts.*,
            -- Rank trong cùng level
            RANK() OVER (
                PARTITION BY
                    level
                ORDER BY
                    team_total_sales DESC
            ) as level_rank,
            -- % of company total
            ROUND(
                team_total_sales * 100.0 / SUM(team_total_sales) OVER (),
                2
            ) as pct_of_total,
            -- Comparison với avg của level
            ROUND(
                team_total_sales - AVG(team_total_sales) OVER (
                    PARTITION BY
                        level
                ),
                2
            ) as vs_level_avg
        FROM
            team_sales ts
    )
SELECT
    REPEAT('  ', level - 1) || name as employee,
    level,
    personal_sales,
    team_total_sales,
    level_rank,
    pct_of_total || '%' as "% Total",
    CASE
        WHEN vs_level_avg > 0 THEN '+' || vs_level_avg::TEXT
        ELSE vs_level_avg::TEXT
    END as "vs Level Avg"
FROM
    final_metrics
ORDER BY
    team_total_sales DESC;