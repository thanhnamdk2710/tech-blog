CREATE TABLE categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    parent_id INTEGER REFERENCES categories (id),
    slug VARCHAR(100)
);

INSERT INTO
    categories (name, parent_id, slug)
VALUES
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

-- Query: Tạo breadcrumb cho mỗi category
WITH RECURSIVE
    category_path AS (
        -- Base case: Root categories
        SELECT
            id,
            name,
            parent_id,
            slug,
            1 as depth,
            ARRAY[name]::VARCHAR[] as breadcrumb,
            slug::VARCHAR as full_path
        FROM
            categories
        WHERE
            parent_id IS NULL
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
        FROM
            categories c
            INNER JOIN category_path cp ON c.parent_id = cp.id
    )
SELECT
    id,
    name,
    depth,
    ARRAY_TO_STRING(breadcrumb, ' > ') as breadcrumb,
    '/' || full_path as url_path
FROM
    category_path
ORDER BY
    full_path