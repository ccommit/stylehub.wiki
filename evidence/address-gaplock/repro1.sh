#!/bin/zsh
# MySQL 8.0 REPEATABLE READ 에서 "배송지 행을 FOR UPDATE 로 잠그고 개수 확인 후 저장"을 두 세션이 동시에 할 때 무슨 일이 나는지 재현한다.
# 준비: docker run -d --rm --name gaplock-repro -e MYSQL_ROOT_PASSWORD=repro -e MYSQL_DATABASE=t mysql:8.0
M() { docker exec -i gaplock-repro mysql -uroot -prepro -t t "$@"; }
reset() { M 2>/dev/null <<EOF
DROP TABLE IF EXISTS address; DROP TABLE IF EXISTS users;
CREATE TABLE users(user_id BIGINT PRIMARY KEY);
CREATE TABLE address(address_id BIGINT AUTO_INCREMENT PRIMARY KEY, user_id BIGINT NOT NULL, label VARCHAR(20), KEY idx_user(user_id), CONSTRAINT fk_u FOREIGN KEY(user_id) REFERENCES users(user_id));
INSERT INTO users VALUES (1),(2),(3);
INSERT INTO address(user_id,label) VALUES (3,'x'),(3,'y');
$1
EOF
}
tx() { M 2>&1 <<EOF | grep -v Warning | sed "s/^/[$1] /"
SELECT SLEEP($2) INTO @d;
BEGIN;
SELECT NOW(3) t, COUNT(*) AS cnt_seen FROM address WHERE user_id=2 FOR UPDATE;
SELECT SLEEP(2) INTO @d;
INSERT INTO address(user_id,label) VALUES (2,'$1');
SELECT NOW(3) t, 'inserted' msg;
COMMIT;
EOF
}
run() { tx A 0 > /tmp/gl_a.txt & tx B 0.5 > /tmp/gl_b.txt & wait; cat /tmp/gl_a.txt /tmp/gl_b.txt; M -e "SELECT COUNT(*) final_count FROM address WHERE user_id=2" 2>/dev/null; }
M -e "SELECT @@version, @@transaction_isolation" 2>/dev/null
echo "=== 시나리오1: user 2 배송지 0개"; reset ""; run
echo; echo "=== 시나리오2: user 2 배송지 4개"; reset "INSERT INTO address(user_id,label) VALUES (2,'a'),(2,'b'),(2,'c'),(2,'d');"; run
