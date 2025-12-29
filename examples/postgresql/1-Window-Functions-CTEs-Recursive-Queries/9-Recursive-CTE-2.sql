-- Query: Lấy toàn bộ org chart với level và path
WITH RECURSIVE
    team_salary AS (
        -- Base case: Mỗi manager với salary của chính họ
        SELECT
            id,
            name,
            manager_id,
            salary,
            salary::NUMERIC as team_total,
            ARRAY[id] as team_members
        FROM
            employees_hierarchy
        UNION ALL
        -- Recursive: Cộng salary của direct reports vào manager
        SELECT
            ts.id,
            ts.name,
            ts.manager_id,
            ts.salary,
            ts.team_total + e.salary,
            ts.team_members || e.id
        FROM
            team_salary ts
            INNER JOIN employees_hierarchy e ON e.manager_id = ts.id
        WHERE
            NOT (e.id = ANY (ts.team_members)) -- Tránh cycle
    )
    -- Lấy tổng cuối cùng cho mỗi người (max team_total)
SELECT
    name,
    salary as own_salary,
    MAX(team_total) as team_total_salary,
    MAX(team_total) - salary as direct_reports_salary
FROM
    team_salary
GROUP BY
    id,
    name,
    salary
ORDER BY
    MAX(team_total) DESC;
