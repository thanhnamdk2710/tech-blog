# Window Functions, CTEs và Recursive Queries

> Nắm vững 3 kỹ thuật query nâng cao giúp bạn xử lý dữ liệu phức tạp một cách tinh tế và hiệu quả

## Mở đầu

Khi làm việc với PostgreSQL trong các hệ thống production, bạn sẽ gặp những bài toán mà các câu query đơn giản không thể giải quyết được: tính running total, xếp hạng trong từng nhóm, duyệt cây phân cấp, hay xử lý dữ liệu theo chuỗi thời gian.

Bài viết này sẽ đi sâu vào 3 kỹ thuật quan trọng:

1. **Window Functions** - Tính toán trên tập dữ liệu mà không làm mất chi tiết từng row
2. **CTEs (Common Table Expressions)** - Chia nhỏ query phức tạp thành các bước logic
3. **Recursive Queries** - Xử lý dữ liệu có cấu trúc phân cấp (tree, graph)

---

## Phần 1: Window Functions

### 1.1 Window Functions là gì?

Window Functions thực hiện tính toán trên một "cửa sổ" (window) các rows liên quan đến row hiện tại, nhưng **không gộp các rows lại** như GROUP BY.

**Sự khác biệt với Aggregate Functions:**

```sql
-- Aggregate: Gộp nhiều rows thành 1
SELECT department, AVG(salary)
FROM employees
GROUP BY department;
-- Kết quả: 1 row cho mỗi department

-- Window: Giữ nguyên tất cả rows, thêm cột tính toán
SELECT
    employee_name,
    department,
    salary,
    AVG(salary) OVER (PARTITION BY department) as dept_avg
FROM employees;
-- Kết quả: Tất cả employees, mỗi row có thêm avg của department
```

### 1.2 Cú pháp Window Functions

```sql
function_name(arguments) OVER (
    [PARTITION BY partition_expression]
    [ORDER BY sort_expression [ASC|DESC]]
    [frame_clause]
)
```

- **PARTITION BY**: Chia dữ liệu thành các nhóm (tương tự GROUP BY nhưng không gộp)
- **ORDER BY**: Sắp xếp rows trong mỗi partition
- **Frame clause**: Định nghĩa phạm vi rows được tính toán

### 1.3 Các loại Window Functions

#### Ranking Functions

```sql
-- Sample data
CREATE TABLE sales (
    id SERIAL PRIMARY KEY,
    salesperson VARCHAR(50),
    region VARCHAR(20),
    amount DECIMAL(10,2),
    sale_date DATE
);

INSERT INTO sales (salesperson, region, amount, sale_date) VALUES
('Nam', 'North', 1500.00, '2024-01-15'),
('Lan', 'North', 2300.00, '2024-01-16'),
('Minh', 'South', 1800.00, '2024-01-15'),
('Hoa', 'South', 2100.00, '2024-01-17'),
('Nam', 'North', 1900.00, '2024-01-20'),
('Lan', 'North', 1700.00, '2024-01-22'),
('Minh', 'South', 2500.00, '2024-01-25'),
('Hoa', 'South', 1600.00, '2024-01-28');
```

```sql
SELECT
    salesperson,
    region,
    amount,

    -- ROW_NUMBER: Số thứ tự duy nhất (1, 2, 3, 4...)
    ROW_NUMBER() OVER (PARTITION BY region ORDER BY amount DESC) as row_num,

    -- RANK: Cùng giá trị = cùng rank, có gap (1, 2, 2, 4)
    RANK() OVER (PARTITION BY region ORDER BY amount DESC) as rank,

    -- DENSE_RANK: Cùng giá trị = cùng rank, không gap (1, 2, 2, 3)
    DENSE_RANK() OVER (PARTITION BY region ORDER BY amount DESC) as dense_rank,

    -- NTILE: Chia thành N nhóm bằng nhau
    NTILE(2) OVER (PARTITION BY region ORDER BY amount DESC) as quartile

FROM sales;
```

**Kết quả:**

```
salesperson | region | amount  | row_num | rank | dense_rank | quartile
------------+--------+---------+---------+------+------------+---------
Lan         | North  | 2300.00 |    1    |  1   |     1      |    1
Nam         | North  | 1900.00 |    2    |  2   |     2      |    1
Lan         | North  | 1700.00 |    3    |  3   |     3      |    2
Nam         | North  | 1500.00 |    4    |  4   |     4      |    2
Minh        | South  | 2500.00 |    1    |  1   |     1      |    1
Hoa         | South  | 2100.00 |    2    |  2   |     2      |    1
Minh        | South  | 1800.00 |    3    |  3   |     3      |    2
Hoa         | South  | 1600.00 |    4    |  4   |     4      |    2
```

#### Aggregate Window Functions

```sql
SELECT
    salesperson,
    region,
    amount,
    sale_date,

    -- Tổng theo region
    SUM(amount) OVER (PARTITION BY region) as region_total,

    -- Trung bình theo region
    AVG(amount) OVER (PARTITION BY region) as region_avg,

    -- % đóng góp vào region
    ROUND(amount * 100.0 / SUM(amount) OVER (PARTITION BY region), 2) as pct_of_region,

    -- Running total (cộng dồn theo thời gian)
    SUM(amount) OVER (
        PARTITION BY region
        ORDER BY sale_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) as running_total

FROM sales
ORDER BY region, sale_date;
```

**Kết quả:**

```
salesperson | region | amount  | sale_date  | region_total | region_avg | pct_of_region | running_total
------------+--------+---------+------------+--------------+------------+---------------+--------------
Nam         | North  | 1500.00 | 2024-01-15 |    7400.00   |  1850.00   |     20.27     |    1500.00
Lan         | North  | 2300.00 | 2024-01-16 |    7400.00   |  1850.00   |     31.08     |    3800.00
Nam         | North  | 1900.00 | 2024-01-20 |    7400.00   |  1850.00   |     25.68     |    5700.00
Lan         | North  | 1700.00 | 2024-01-22 |    7400.00   |  1850.00   |     22.97     |    7400.00
```

#### Navigation Functions

```sql
SELECT
    salesperson,
    sale_date,
    amount,

    -- LAG: Giá trị của row trước
    LAG(amount) OVER (PARTITION BY salesperson ORDER BY sale_date) as prev_sale,

    -- LEAD: Giá trị của row sau
    LEAD(amount) OVER (PARTITION BY salesperson ORDER BY sale_date) as next_sale,

    -- Tính % thay đổi so với lần trước
    ROUND(
        (amount - LAG(amount) OVER (PARTITION BY salesperson ORDER BY sale_date))
        * 100.0 / NULLIF(LAG(amount) OVER (PARTITION BY salesperson ORDER BY sale_date), 0),
        2
    ) as pct_change,

    -- FIRST_VALUE: Giá trị đầu tiên trong partition
    FIRST_VALUE(amount) OVER (
        PARTITION BY salesperson
        ORDER BY sale_date
    ) as first_sale,

    -- LAST_VALUE: Giá trị cuối cùng (cần frame clause đúng)
    LAST_VALUE(amount) OVER (
        PARTITION BY salesperson
        ORDER BY sale_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) as last_sale

FROM sales
ORDER BY salesperson, sale_date;
```

### 1.4 Frame Clause - Kiểm soát phạm vi tính toán

Frame clause định nghĩa chính xác rows nào được đưa vào tính toán:

```sql
ROWS BETWEEN frame_start AND frame_end
-- hoặc
RANGE BETWEEN frame_start AND frame_end
```

**Các giá trị frame:**

- `UNBOUNDED PRECEDING` - Từ đầu partition
- `N PRECEDING` - N rows trước current row
- `CURRENT ROW` - Row hiện tại
- `N FOLLOWING` - N rows sau current row
- `UNBOUNDED FOLLOWING` - Đến cuối partition

```sql
-- Ví dụ: Moving Average 3 ngày
SELECT
    sale_date,
    amount,

    -- Trung bình 3 ngày gần nhất (current + 2 ngày trước)
    ROUND(AVG(amount) OVER (
        ORDER BY sale_date
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) as moving_avg_3d,

    -- Trung bình centered (1 trước + current + 1 sau)
    ROUND(AVG(amount) OVER (
        ORDER BY sale_date
        ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING
    ), 2) as centered_avg

FROM sales
ORDER BY sale_date;
```

### 1.5 Named Window - Tái sử dụng window definition

```sql
SELECT
    salesperson,
    region,
    amount,
    ROW_NUMBER() OVER w as row_num,
    RANK() OVER w as rank,
    SUM(amount) OVER w as running_total
FROM sales
WINDOW w AS (PARTITION BY region ORDER BY amount DESC)
ORDER BY region, amount DESC;
```

---

## Phần 2: Common Table Expressions (CTEs)

### 2.1 CTEs là gì?

CTE là một "temporary named result set" tồn tại trong phạm vi một query. Nó giúp chia query phức tạp thành các bước logic, dễ đọc và maintain.

```sql
WITH cte_name AS (
    -- Query định nghĩa CTE
    SELECT ...
)
-- Query chính sử dụng CTE
SELECT * FROM cte_name;
```

### 2.2 Tại sao dùng CTEs?

1. **Readability** - Chia query dài thành các bước có tên rõ ràng
2. **Reusability** - Sử dụng cùng một kết quả nhiều lần trong query
3. **Recursion** - Xử lý dữ liệu hierarchical
4. **Modularity** - Dễ debug và test từng phần

### 2.3 Ví dụ thực tế

#### Phân tích Sales Performance

```sql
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
    FROM sales
    GROUP BY salesperson, region
),

-- Bước 2: Tính thống kê theo region
region_stats AS (
    SELECT
        region,
        AVG(total_sales) as region_avg_total,
        MAX(total_sales) as region_max_total
    FROM salesperson_totals
    GROUP BY region
),

-- Bước 3: Xếp hạng trong từng region
ranked_salespeople AS (
    SELECT
        st.*,
        rs.region_avg_total,
        rs.region_max_total,
        RANK() OVER (PARTITION BY st.region ORDER BY st.total_sales DESC) as region_rank,
        ROUND((st.total_sales - rs.region_avg_total) / rs.region_avg_total * 100, 2) as pct_vs_avg
    FROM salesperson_totals st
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
FROM ranked_salespeople
ORDER BY region, region_rank;
```

#### Multiple CTEs với Dependencies

```sql
-- Bài toán: Phân tích cohort theo tháng đầu tiên mua hàng

WITH
-- CTE 1: Xác định tháng đầu tiên của mỗi customer
customer_first_month AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(order_date)) as cohort_month
    FROM orders
    GROUP BY customer_id
),

-- CTE 2: Join với orders để có cohort info cho mỗi order
orders_with_cohort AS (
    SELECT
        o.*,
        cfm.cohort_month,
        DATE_TRUNC('month', o.order_date) as order_month,
        -- Số tháng từ khi join
        EXTRACT(YEAR FROM AGE(DATE_TRUNC('month', o.order_date), cfm.cohort_month)) * 12 +
        EXTRACT(MONTH FROM AGE(DATE_TRUNC('month', o.order_date), cfm.cohort_month)) as months_since_first
    FROM orders o
    JOIN customer_first_month cfm ON o.customer_id = cfm.customer_id
),

-- CTE 3: Aggregate theo cohort và month number
cohort_data AS (
    SELECT
        cohort_month,
        months_since_first,
        COUNT(DISTINCT customer_id) as customers,
        SUM(amount) as revenue
    FROM orders_with_cohort
    GROUP BY cohort_month, months_since_first
),

-- CTE 4: Lấy size của mỗi cohort (tháng 0)
cohort_sizes AS (
    SELECT cohort_month, customers as cohort_size
    FROM cohort_data
    WHERE months_since_first = 0
)

-- Final: Tính retention rate
SELECT
    TO_CHAR(cd.cohort_month, 'YYYY-MM') as cohort,
    cd.months_since_first as month_n,
    cd.customers,
    cs.cohort_size,
    ROUND(cd.customers * 100.0 / cs.cohort_size, 2) as retention_pct,
    cd.revenue
FROM cohort_data cd
JOIN cohort_sizes cs ON cd.cohort_month = cs.cohort_month
ORDER BY cd.cohort_month, cd.months_since_first;
```

### 2.4 CTE vs Subquery vs Temp Table

| Aspect                      | CTE                  | Subquery             | Temp Table   |
| --------------------------- | -------------------- | -------------------- | ------------ |
| **Scope**                   | Single query         | Single query         | Session      |
| **Reusability trong query** | Có                   | Không                | Có           |
| **Recursion**               | Có                   | Không                | Không        |
| **Performance**             | Query planner tối ưu | Query planner tối ưu | Materialized |
| **Readability**             | Cao                  | Thấp (nested)        | Trung bình   |
| **Index support**           | Không                | Không                | Có           |

**Khi nào dùng gì:**

```sql
-- CTE: Query phức tạp, cần reuse, cần recursion
WITH stats AS (SELECT ...)
SELECT * FROM stats s1 JOIN stats s2 ON ...;

-- Subquery: Đơn giản, dùng 1 lần
SELECT * FROM orders WHERE customer_id IN (SELECT id FROM vip_customers);

-- Temp Table: Cần reuse across queries, cần index, data lớn
CREATE TEMP TABLE temp_stats AS SELECT ...;
CREATE INDEX ON temp_stats(column);
SELECT * FROM temp_stats WHERE ...;
```

---

## Phần 3: Recursive Queries

### 3.1 Recursive CTEs là gì?

Recursive CTE cho phép một CTE tự tham chiếu đến chính nó, enabling việc xử lý dữ liệu hierarchical như:

- Cây tổ chức (org chart)
- Categories/subcategories
- Bill of Materials
- Graph traversal

### 3.2 Cấu trúc Recursive CTE

```sql
WITH RECURSIVE cte_name AS (
    -- Base case (anchor member): Điểm bắt đầu
    SELECT ...

    UNION [ALL]

    -- Recursive case: Tham chiếu đến cte_name
    SELECT ...
    FROM cte_name
    WHERE termination_condition
)
SELECT * FROM cte_name;
```

**Cách hoạt động:**

1. Thực thi base case → Working Table
2. Thực thi recursive case với Working Table → Kết quả mới
3. Append kết quả mới vào final result
4. Kết quả mới trở thành Working Table mới
5. Lặp lại bước 2-4 cho đến khi không có rows mới

### 3.3 Ví dụ 1: Organizational Hierarchy

```sql
-- Tạo bảng employees với manager relationship
CREATE TABLE employees_hierarchy (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    title VARCHAR(100),
    manager_id INTEGER REFERENCES employees_hierarchy(id),
    salary DECIMAL(10,2)
);

INSERT INTO employees_hierarchy (name, title, manager_id, salary) VALUES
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
```

```sql
-- Query: Lấy toàn bộ org chart với level và path
WITH RECURSIVE org_tree AS (
    -- Base case: CEO (không có manager)
    SELECT
        id,
        name,
        title,
        manager_id,
        salary,
        1 as level,
        ARRAY[name] as path,
        name as path_string
    FROM employees_hierarchy
    WHERE manager_id IS NULL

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
    FROM employees_hierarchy e
    INNER JOIN org_tree ot ON e.manager_id = ot.id
)
SELECT
    REPEAT('  ', level - 1) || name as org_chart,
    title,
    level,
    path_string,
    salary
FROM org_tree
ORDER BY path;
```

**Kết quả:**

```
org_chart           | title               | level | path_string                              | salary
--------------------+---------------------+-------+------------------------------------------+--------
CEO Nguyen          | CEO                 |   1   | CEO Nguyen                               | 50000
  VP Tran           | VP Engineering      |   2   | CEO Nguyen > VP Tran                     | 35000
    Director Pham   | Director Backend    |   3   | CEO Nguyen > VP Tran > Director Pham     | 25000
      Dev Bui       | Senior Developer    |   4   | CEO Nguyen > VP Tran > ... > Dev Bui     | 15000
      Dev Ngo       | Junior Developer    |   4   | CEO Nguyen > VP Tran > ... > Dev Ngo     | 10000
    Director Hoang  | Director Frontend   |   3   | CEO Nguyen > VP Tran > Director Hoang    | 25000
      Dev Do        | Senior Developer    |   4   | CEO Nguyen > VP Tran > ... > Dev Do      | 15000
  VP Le             | VP Sales            |   2   | CEO Nguyen > VP Le                       | 35000
    Manager Vo      | Sales Manager North |   3   | CEO Nguyen > VP Le > Manager Vo          | 20000
    Manager Dang    | Sales Manager South |   3   | CEO Nguyen > VP Le > Manager Dang        | 20000
```

### 3.4 Ví dụ 2: Tính tổng salary của cả team (bao gồm reports)

```sql
WITH RECURSIVE team_salary AS (
    -- Base case: Mỗi manager với salary của chính họ
    SELECT
        id,
        name,
        manager_id,
        salary,
        salary as team_total,
        ARRAY[id] as team_members
    FROM employees_hierarchy

    UNION ALL

    -- Recursive: Cộng salary của direct reports vào manager
    SELECT
        ts.id,
        ts.name,
        ts.manager_id,
        ts.salary,
        ts.team_total + e.salary,
        ts.team_members || e.id
    FROM team_salary ts
    INNER JOIN employees_hierarchy e ON e.manager_id = ts.id
    WHERE NOT (e.id = ANY(ts.team_members))  -- Tránh cycle
)
-- Lấy tổng cuối cùng cho mỗi người (max team_total)
SELECT
    name,
    salary as own_salary,
    MAX(team_total) as team_total_salary,
    MAX(team_total) - salary as direct_reports_salary
FROM team_salary
GROUP BY id, name, salary
ORDER BY MAX(team_total) DESC;
```

### 3.5 Ví dụ 3: Category Tree (E-commerce)

```sql
CREATE TABLE categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    parent_id INTEGER REFERENCES categories(id),
    slug VARCHAR(100)
);

INSERT INTO categories (name, parent_id, slug) VALUES
('Electronics', NULL, 'electronics'),
('Computers', 1, 'computers'),
('Laptops', 2, 'laptops'),
('Gaming Laptops', 3, 'gaming-laptops'),
('Business Laptops', 3, 'business-laptops'),
('Desktops', 2, 'desktops'),
('Phones', 1, 'phones'),
('Smartphones', 7, 'smartphones'),
('Clothing', NULL, 'clothing'),
('Men', 9, 'men'),
('Shirts', 10, 'shirts');
```

```sql
-- Query: Tạo breadcrumb cho mỗi category
WITH RECURSIVE category_path AS (
    -- Base case: Root categories
    SELECT
        id,
        name,
        parent_id,
        slug,
        1 as depth,
        ARRAY[name] as breadcrumb,
        slug as full_path
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    -- Recursive: Child categories
    SELECT
        c.id,
        c.name,
        c.parent_id,
        c.slug,
        cp.depth + 1,
        cp.breadcrumb || c.name,
        cp.full_path || '/' || c.slug
    FROM categories c
    INNER JOIN category_path cp ON c.parent_id = cp.id
)
SELECT
    id,
    name,
    depth,
    ARRAY_TO_STRING(breadcrumb, ' > ') as breadcrumb,
    '/' || full_path as url_path
FROM category_path
ORDER BY full_path;
```

**Kết quả:**

```
id | name            | depth | breadcrumb                              | url_path
---+-----------------+-------+-----------------------------------------+--------------------------------
9  | Clothing        |   1   | Clothing                                | /clothing
10 | Men             |   2   | Clothing > Men                          | /clothing/men
11 | Shirts          |   3   | Clothing > Men > Shirts                 | /clothing/men/shirts
1  | Electronics     |   1   | Electronics                             | /electronics
2  | Computers       |   2   | Electronics > Computers                 | /electronics/computers
6  | Desktops        |   3   | Electronics > Computers > Desktops      | /electronics/computers/desktops
3  | Laptops         |   3   | Electronics > Computers > Laptops       | /electronics/computers/laptops
5  | Business Laptops|   4   | Electronics > ... > Business Laptops    | /electronics/.../business-laptops
4  | Gaming Laptops  |   4   | Electronics > ... > Gaming Laptops      | /electronics/.../gaming-laptops
7  | Phones          |   2   | Electronics > Phones                    | /electronics/phones
8  | Smartphones     |   3   | Electronics > Phones > Smartphones      | /electronics/phones/smartphones
```

### 3.6 Ví dụ 4: Generate Series (Number Sequence)

```sql
-- Tạo dãy số từ 1 đến 10
WITH RECURSIVE numbers AS (
    SELECT 1 as n
    UNION ALL
    SELECT n + 1 FROM numbers WHERE n < 10
)
SELECT * FROM numbers;

-- Tạo date range
WITH RECURSIVE dates AS (
    SELECT DATE '2024-01-01' as d
    UNION ALL
    SELECT d + INTERVAL '1 day' FROM dates WHERE d < DATE '2024-01-31'
)
SELECT d::DATE as date FROM dates;

-- Fibonacci sequence
WITH RECURSIVE fib AS (
    SELECT 1 as n, 0::BIGINT as fib_n, 1::BIGINT as fib_next
    UNION ALL
    SELECT n + 1, fib_next, fib_n + fib_next
    FROM fib
    WHERE n < 20
)
SELECT n, fib_n as fibonacci FROM fib;
```

### 3.7 Preventing Infinite Loops

Recursive queries có thể chạy vô hạn nếu có cycle trong data hoặc missing termination condition:

```sql
-- Cách 1: Giới hạn depth
WITH RECURSIVE tree AS (
    SELECT id, parent_id, 1 as depth
    FROM nodes WHERE parent_id IS NULL
    UNION ALL
    SELECT n.id, n.parent_id, t.depth + 1
    FROM nodes n
    JOIN tree t ON n.parent_id = t.id
    WHERE t.depth < 100  -- Hard limit
)
SELECT * FROM tree;

-- Cách 2: Track visited nodes
WITH RECURSIVE tree AS (
    SELECT id, parent_id, ARRAY[id] as visited
    FROM nodes WHERE parent_id IS NULL
    UNION ALL
    SELECT n.id, n.parent_id, t.visited || n.id
    FROM nodes n
    JOIN tree t ON n.parent_id = t.id
    WHERE NOT (n.id = ANY(t.visited))  -- Skip nếu đã visit
)
SELECT * FROM tree;

-- Cách 3: CYCLE detection (PostgreSQL 14+)
WITH RECURSIVE tree AS (
    SELECT id, parent_id FROM nodes WHERE parent_id IS NULL
    UNION ALL
    SELECT n.id, n.parent_id FROM nodes n JOIN tree t ON n.parent_id = t.id
) CYCLE id SET is_cycle USING path
SELECT * FROM tree WHERE NOT is_cycle;
```

---

## Phần 4: Kết hợp Window Functions, CTEs và Recursive Queries

### Real-world Example: Sales Dashboard với Hierarchy

```sql
-- Bài toán phức tạp:
-- 1. Lấy org hierarchy
-- 2. Tính sales metrics cho mỗi người
-- 3. Roll up sales theo hierarchy
-- 4. Xếp hạng performance

WITH RECURSIVE
-- Bước 1: Build org tree
org_tree AS (
    SELECT
        id, name, title, manager_id, salary,
        1 as level,
        ARRAY[id] as path_ids,
        ARRAY[name] as path_names
    FROM employees_hierarchy
    WHERE manager_id IS NULL

    UNION ALL

    SELECT
        e.id, e.name, e.title, e.manager_id, e.salary,
        ot.level + 1,
        ot.path_ids || e.id,
        ot.path_names || e.name
    FROM employees_hierarchy e
    JOIN org_tree ot ON e.manager_id = ot.id
),

-- Bước 2: Giả sử mỗi employee có sales (fake data for demo)
employee_sales AS (
    SELECT
        ot.*,
        -- Fake sales data: senior = more sales
        (RANDOM() * 10000 + ot.salary * 2)::DECIMAL(10,2) as personal_sales
    FROM org_tree ot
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
            SELECT COALESCE(SUM(es2.personal_sales), 0)
            FROM employee_sales es2
            WHERE es.id = ANY(es2.path_ids)
        ) as team_total_sales
    FROM employee_sales es
),

-- Bước 4: Rank và calculate metrics
final_metrics AS (
    SELECT
        ts.*,
        -- Rank trong cùng level
        RANK() OVER (PARTITION BY level ORDER BY team_total_sales DESC) as level_rank,

        -- % of company total
        ROUND(team_total_sales * 100.0 / SUM(team_total_sales) OVER (), 2) as pct_of_total,

        -- Comparison với avg của level
        ROUND(team_total_sales - AVG(team_total_sales) OVER (PARTITION BY level), 2) as vs_level_avg
    FROM team_sales ts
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
FROM final_metrics
ORDER BY team_total_sales DESC;
```

---

## Phần 5: Performance Considerations

### 5.1 Window Functions Performance

```sql
-- Tốt: Reuse window definition
SELECT
    col1,
    SUM(col2) OVER w,
    AVG(col2) OVER w,
    COUNT(*) OVER w
FROM table
WINDOW w AS (PARTITION BY col1 ORDER BY col2);

-- Không tốt: Định nghĩa window nhiều lần
SELECT
    col1,
    SUM(col2) OVER (PARTITION BY col1 ORDER BY col2),
    AVG(col2) OVER (PARTITION BY col1 ORDER BY col2),
    COUNT(*) OVER (PARTITION BY col1 ORDER BY col2)
FROM table;
```

**Index cho Window Functions:**

```sql
-- Index cho PARTITION BY và ORDER BY
CREATE INDEX idx_sales_region_date ON sales(region, sale_date);

-- Cho query như:
SELECT *, SUM(amount) OVER (PARTITION BY region ORDER BY sale_date)
FROM sales;
```

### 5.2 CTE Performance

```sql
-- PostgreSQL 12+: CTEs có thể được inline (tối ưu hóa)
-- Nếu muốn force materialize (khi CTE được dùng nhiều lần):
WITH stats AS MATERIALIZED (
    SELECT expensive_calculation() ...
)
SELECT * FROM stats s1 JOIN stats s2 ON ...;

-- Nếu muốn force inline (cho phép push down predicates):
WITH stats AS NOT MATERIALIZED (
    SELECT * FROM large_table
)
SELECT * FROM stats WHERE id = 123;  -- WHERE có thể push xuống
```

### 5.3 Recursive Query Performance

```sql
-- Tối ưu: Chọn đúng starting point
-- Không tốt: Start từ tất cả nodes
WITH RECURSIVE bad AS (
    SELECT * FROM nodes
    UNION ALL
    SELECT n.* FROM nodes n JOIN bad b ON n.parent_id = b.id
)

-- Tốt: Start chỉ từ roots
WITH RECURSIVE good AS (
    SELECT * FROM nodes WHERE parent_id IS NULL  -- Chỉ roots
    UNION ALL
    SELECT n.* FROM nodes n JOIN good g ON n.parent_id = g.id
)

-- Index quan trọng cho recursive queries
CREATE INDEX idx_parent ON nodes(parent_id);
```

### 5.4 EXPLAIN ANALYZE

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
WITH RECURSIVE org AS (...)
SELECT * FROM org;

-- Chú ý các metrics:
-- - "CTE Scan" cost
-- - "Recursive Union" iterations
-- - Buffer hits vs reads
```

---

## Kết luận

### Tóm tắt khi nào dùng gì

| Kỹ thuật             | Use Case                                                | Ví dụ                                                     |
| -------------------- | ------------------------------------------------------- | --------------------------------------------------------- |
| **Window Functions** | Tính toán trên related rows mà không GROUP              | Running totals, rankings, moving averages, gaps & islands |
| **CTEs**             | Chia query phức tạp, reuse results, improve readability | Multi-step transformations, dashboard queries             |
| **Recursive CTEs**   | Hierarchical/graph data, generate series                | Org charts, category trees, BOM, path finding             |

### Best Practices

1. **Luôn test với EXPLAIN ANALYZE** trên data thực
2. **Đặt index phù hợp** cho PARTITION BY, ORDER BY, và parent/child columns
3. **Đặt termination conditions** cho recursive queries
4. **Sử dụng MATERIALIZED/NOT MATERIALIZED** hints khi cần
5. **Monitor memory usage** với large window frames

### Tài liệu tham khảo

- [PostgreSQL Window Functions Documentation](https://www.postgresql.org/docs/current/tutorial-window.html)
- [PostgreSQL WITH Queries (CTEs)](https://www.postgresql.org/docs/current/queries-with.html)
- [PostgreSQL Recursive Queries](https://www.postgresql.org/docs/current/queries-with.html#QUERIES-WITH-RECURSIVE)
