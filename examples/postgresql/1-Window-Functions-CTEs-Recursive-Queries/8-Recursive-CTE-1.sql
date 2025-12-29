-- Tạo bảng employees với manager relationship
CREATE TABLE employees_hierarchy (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    title VARCHAR(100),
    manager_id INTEGER REFERENCES employees_hierarchy (id),
    salary DECIMAL(10, 2)
);

INSERT INTO
    employees_hierarchy (name, title, manager_id, salary)
VALUES
    ('CEO Nguyen', 'CEO', NULL, 50000),
    ('VP Tran', 'VP Engineering', 1, 35000),
    ('VP Le', 'VP Sales', 1, 35000),
    ('Director Pham', 'Director Backend', 2, 25000),
    ('Director Hoang', 'Director Frontend', 2, 25000),
    ('Manager Vo', 'Sales Manager North', 3, 20000),
    ('Manager Dang', 'Sales Manager South', 3, 20000),
    ('Dev Bui', 'Senior Developer', 4, 15000),
    ('Dev Ngo', 'Junior Developer', 4, 10000),
    ('Dev Do', 'Senior Developer', 5, 15000);

-- Query: Lấy toàn bộ org chart với level và path
WITH RECURSIVE
    org_tree AS (
        -- Base case: CEO (không có manager)
        SELECT
            id,
            name,
            title,
            manager_id,
            salary,
            1 as level,
            ARRAY[name]::varchar[] AS path,
            name::varchar as path_string
        FROM
            employees_hierarchy
        WHERE
            manager_id IS NULL
        UNION ALL
        -- Recursive case: Employees có manager trong org_tree
        SELECT
            e.id,
            e.name,
            e.title,
            e.manager_id,
            e.salary,
            ot.level + 1,
            ot.path || e.name,
            ot.path_string || ' > ' || e.name
        FROM
            employees_hierarchy e
            INNER JOIN org_tree ot ON e.manager_id = ot.id
    )
SELECT
    REPEAT('    ', level - 1) || name as org_chart,
    title,
    level,
    path_string,
    salary
FROM
    org_tree
ORDER BY
    path;