-- 재현용 카탈로그: 옵션 200개 중 66개는 정상 판매자, 134개는 존재하지 않는 판매자(user_id 900001~)를 가리킨다.
INSERT INTO users (name, email, password, role, grade, total_spent, point_balance, is_active, store_name, store_status, approved_at, created_at, updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n < 66)
SELECT CONCAT('store', n), CONCAT('repro_store_', n, '@perf.test'), 'x', 'STORE', 'BRONZE', 0, 0, true, CONCAT('store', n), 'APPROVED', NOW(), NOW(), NOW() FROM s;

SET FOREIGN_KEY_CHECKS = 0;
INSERT INTO products (name, main_category, sub_category, description, price, image_url, like_count, user_id, created_at, updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n < 200)
SELECT CONCAT('repro_p', n), 'TOP', 'T_SHIRT', 'repro', 10000, 'http://img', 0,
       CASE WHEN n <= 66 THEN (SELECT MIN(user_id) FROM users WHERE email LIKE 'repro_store_%') + n - 1
            ELSE 900000 + n END,
       NOW(), NOW()
FROM s;
SET FOREIGN_KEY_CHECKS = 1;

INSERT INTO products_options (product_id, color, size, stock_quantity, max_point_amount)
SELECT product_id, 'BLACK', 'M', CASE WHEN name = 'repro_p1' THEN 1000000 ELSE 100000 END, 0
FROM products WHERE name LIKE 'repro_p%';

SELECT COUNT(*) AS options,
       SUM(CASE WHEN u.user_id IS NULL THEN 1 ELSE 0 END) AS dangling
FROM products_options po JOIN products p ON p.product_id = po.product_id
LEFT JOIN users u ON u.user_id = p.user_id;
