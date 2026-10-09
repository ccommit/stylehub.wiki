#!/bin/zsh
# 사용: app.sh before|after  — 두 버전을 같은 설정(prod 프로필, 풀 100, OSIV 꺼짐, 가짜 PG)으로 띄운다
V=$1; SP=${0:A:h}
export SPRING_PROFILES_ACTIVE=prod DB_HOST=127.0.0.1 DB_PORT=3346 DB_NAME=sh_$V DB_USERNAME=root DB_PASSWORD=root \
  REDIS_HOST=127.0.0.1 REDIS_PORT=6397 JPA_DDL_AUTO=update TOSS_SECRET_KEY=test_sk_dummy \
  GOOGLE_CLIENT_ID=dummy GOOGLE_CLIENT_SECRET=dummy LOG_DIR=$SP/logs-$V
JAVA=java
exec $JAVA -Xms1g -Xmx1g -jar $SP/$V/build/libs/stylehub-0.0.1-SNAPSHOT.jar \
  --server.port=8181 --management.server.port=9181 --spring.jpa.open-in-view=false \
  --toss.payments.confirm-url=http://127.0.0.1:9900/v1/payments/confirm \
  --toss.payments.cancel-url=http://127.0.0.1:9900/v1/payments \
  --toss.payments.find-by-order-id-url=http://127.0.0.1:9900/v1/payments/orders
