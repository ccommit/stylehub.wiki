-- 본 측정 전에 추가한 구매자 10만 명
SET SESSION cte_max_recursion_depth=200000;
INSERT INTO users (name,email,password,role,grade,total_spent,point_balance,is_active,created_at,updated_at)
WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM s WHERE n<100000)
SELECT CONCAT('u',n), CONCAT('u',n,'@bench.local'),'x','USER','BRONZE',0,0,true,NOW(),NOW() FROM s;
ANALYZE TABLE users, products;
