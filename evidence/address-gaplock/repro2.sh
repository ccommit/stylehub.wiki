#!/bin/bash
# 2026-09-29 재현(address-gaplock-repro)을 넓힌다. 같은 테이블 구조(address: PK + user_id 일반 인덱스 + FK)에서
#  1) 갭 락이 실제로 어떤 인덱스·범위에 걸리는지 performance_schema.data_locks 로 찍고
#  2) 같은 장면을 READ COMMITTED 에서 다시 돌리고
#  3) 서로 다른 회원(1, 2)이 동시에 첫 배송지를 등록할 때 배송지 행 잠금이 서로를 엮는지 보고
#  4) 회원 행 잠금(프로젝트 방식)을 두 격리 수준에서 같은 조건으로 돌린다.
# 준비: docker run -d --rm --name gaplock-repro2 -e MYSQL_ROOT_PASSWORD=repro -e MYSQL_DATABASE=t mysql:8.0
C=gaplock-repro2
M() { docker exec -i $C mysql -uroot -prepro -t t "$@" 2>&1 | grep -v "Using a password"; }

reset() { M <<EOF
DROP TABLE IF EXISTS address; DROP TABLE IF EXISTS users;
CREATE TABLE users(user_id BIGINT PRIMARY KEY);
CREATE TABLE address(address_id BIGINT AUTO_INCREMENT PRIMARY KEY, user_id BIGINT NOT NULL, label VARCHAR(20),
  KEY idx_user(user_id), CONSTRAINT fk_u FOREIGN KEY(user_id) REFERENCES users(user_id));
INSERT INTO users VALUES (1),(2),(3);
INSERT INTO address(user_id,label) VALUES (3,'x'),(3,'y');
EOF
}

# tx 이름 시작지연 격리수준 잠금방식(address|user) 대상회원
tx() { local name=$1 delay=$2 iso=$3 mode=$4 uid=$5 lockq
  if [ "$mode" = user ]; then lockq="SELECT user_id FROM users WHERE user_id=$uid FOR UPDATE; SELECT NOW(3) t, COUNT(*) cnt_seen FROM address WHERE user_id=$uid;"
  else lockq="SELECT NOW(3) t, COUNT(*) cnt_seen FROM address WHERE user_id=$uid FOR UPDATE;"; fi
  M <<EOF | sed "s/^/[$name] /"
SELECT SLEEP($delay) INTO @d;
SET SESSION TRANSACTION ISOLATION LEVEL $iso;
SELECT CONNECTION_ID() conn, @@transaction_isolation iso;
BEGIN;
$lockq
SELECT SLEEP(2) INTO @d;
INSERT INTO address(user_id,label) VALUES ($uid,'$name');
SELECT NOW(3) t, 'inserted' msg;
COMMIT;
EOF
}

locks() { echo "--- data_locks @ $1 (address 테이블, 다른 세션에서 조회)"; M -e "
SELECT t.PROCESSLIST_ID conn, l.OBJECT_NAME tbl, l.INDEX_NAME idx, l.LOCK_TYPE type, l.LOCK_MODE mode, l.LOCK_STATUS status, l.LOCK_DATA data
FROM performance_schema.data_locks l JOIN performance_schema.threads t ON t.THREAD_ID = l.THREAD_ID
WHERE l.OBJECT_NAME IN ('address','users') ORDER BY conn, tbl, idx, mode;"; }

scenario() { local title=$1 iso=$2 mode=$3 ua=$4 ub=$5
  echo; echo "=================== $title"; reset
  tx A 0 "$iso" $mode $ua > /tmp/g2_a.txt & tx B 0.5 "$iso" $mode $ub > /tmp/g2_b.txt &
  sleep 1.2; locks "1.2s (두 세션 모두 조회를 마친 뒤, 저장 전)"
  sleep 1.2; locks "2.4s (A 가 저장을 시도한 뒤)"
  wait; cat /tmp/g2_a.txt /tmp/g2_b.txt
  echo "--- 최종 배송지 수"; M -e "SELECT user_id, COUNT(*) cnt FROM address WHERE user_id IN ($ua,$ub) GROUP BY user_id;"
  M -e "SHOW ENGINE INNODB STATUS\G" | awk '/LATEST DETECTED DEADLOCK/{f=1} /^TRANSACTIONS$/{f=0} f' > /tmp/g2_dl.txt
  if grep -q "$title" /tmp/g2_dl_seen 2>/dev/null; then :; fi
}

M -e "SELECT @@version ver, @@transaction_isolation default_iso"
scenario "S1 배송지 행 잠금 · REPEATABLE READ · 같은 회원(2) 0개" "REPEATABLE READ" address 2 2
echo "--- 마지막 데드락 정보 (SHOW ENGINE INNODB STATUS)"; M -e "SHOW ENGINE INNODB STATUS\G" | awk '/LATEST DETECTED DEADLOCK/{f=1} /^TRANSACTIONS$/{f=0} f' | grep -E "TRANSACTION|lock_mode|lock mode|WAITING|HOLDS|index|WE ROLL" 
scenario "S2 배송지 행 잠금 · READ COMMITTED · 같은 회원(2) 0개" "READ COMMITTED" address 2 2
scenario "S3 배송지 행 잠금 · REPEATABLE READ · 다른 회원(1, 2) 각자 0개" "REPEATABLE READ" address 1 2
scenario "S4 회원 행 잠금 · REPEATABLE READ · 같은 회원(2) 0개" "REPEATABLE READ" user 2 2
scenario "S5 회원 행 잠금 · READ COMMITTED · 같은 회원(2) 0개" "READ COMMITTED" user 2 2
scenario "S6 회원 행 잠금 · REPEATABLE READ · 다른 회원(1, 2) 각자 0개" "REPEATABLE READ" user 1 2
