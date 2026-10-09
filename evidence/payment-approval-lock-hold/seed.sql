-- 구매자 500명(비밀번호 Test1234!, 기본 배송지 1개), 승인된 스토어 20곳, 상품·옵션 200개(재고 넉넉)
SET SESSION cte_max_recursion_depth = 10000;
INSERT INTO users (name, email, password, role, grade, total_spent, point_balance, is_active, created_at, updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n < 500)
SELECT CONCAT('buyer', n), CONCAT('pg_buyer_', n, '@perf.test'), '$2y$10$IaHd2MOHqgjP4HhXBijo4uJ00fPrcZLNX7hMTkUVJHhPygbJSYUpO', 'USER', 'BRONZE', 0, 0, true, NOW(), NOW() FROM s;
INSERT INTO addresses (user_id, is_default, label, recipient_name, phone, zip_code, street_address, detail_address, created_at, updated_at)
SELECT user_id, true, 'home', 'buyer', '010-0000-0000', '12345', 'Seoul', '101', NOW(), NOW() FROM users WHERE email LIKE 'pg_buyer_%';
INSERT INTO users (name, email, password, role, grade, total_spent, point_balance, is_active, store_name, store_status, approved_at, created_at, updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n < 20)
SELECT CONCAT('store', n), CONCAT('pg_store_', n, '@perf.test'), 'x', 'STORE', 'BRONZE', 0, 0, true, CONCAT('store', n), 'APPROVED', NOW(), NOW(), NOW() FROM s;
INSERT INTO products (name, main_category, sub_category, description, price, image_url, like_count, user_id, created_at, updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n < 200)
SELECT CONCAT('pg_p', n), 'TOP', 'T_SHIRT', 'bench', 10000, 'http://img', 0,
       (SELECT MIN(user_id) FROM users WHERE email LIKE 'pg_store_%') + (n % 20), NOW(), NOW() FROM s;
INSERT INTO products_options (product_id, color, size, stock_quantity, max_point_amount)
SELECT product_id, 'BLACK', 'M', 1000000, 0 FROM products WHERE name LIKE 'pg_p%';
SELECT (SELECT COUNT(*) FROM users WHERE role='USER') buyers, (SELECT COUNT(*) FROM addresses) addrs, (SELECT COUNT(*) FROM products_options) options;
