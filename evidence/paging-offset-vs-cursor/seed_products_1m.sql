SET SESSION cte_max_recursion_depth = 2000000;
INSERT INTO users (name, email, password, role, grade, total_spent, point_balance, is_active, store_name, store_like_count, store_status, approved_at, created_at, updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n < 100)
SELECT CONCAT('store', n), CONCAT('store', n, '@bench.local'), 'x', 'STORE', 'BRONZE', 0, 0, true, CONCAT('스토어', n), 0, 'APPROVED', NOW(), NOW(), NOW() FROM s;
INSERT INTO products (user_id, name, main_category, sub_category, description, price, image_url, like_count, created_at, updated_at)
WITH RECURSIVE p(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM p WHERE n < 1000000)
SELECT (SELECT MIN(user_id) FROM users) + (n % 100),
       CONCAT('상품', n),
       ELT(1 + (n % 12) DIV 3, 'SHOES','TOP','BOTTOM','ACCESSORY'),
       ELT(1 + (n % 12), 'SNEAKERS','DRESS_SHOES','RUNNING_SHOES','JACKET','SWEATSHIRT','T_SHIRT','DENIM_PANTS','SKIRT','SHORT_PANTS','NECKLACE','RING','GLASSES'),
       REPEAT('상품 설명 ', 20), 10000 + (n % 90) * 1000, CONCAT('https://img.example.com/p/', n, '.jpg'), 0, NOW(), NOW()
FROM p;
ANALYZE TABLE products, users;
SELECT COUNT(*), MIN(product_id), MAX(product_id) FROM products;
