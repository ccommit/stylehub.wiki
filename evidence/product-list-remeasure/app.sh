#!/bin/zsh
# 사용: app.sh start <before|after> [추가 인자...] | app.sh stop
W=${0:a:h}; J=java
if [ "$1" = stop ]; then pkill -f "remeasure/.*/stylehub-0.0.1-SNAPSHOT.jar"; sleep 3; exit 0; fi
V=$2; shift 2
if [ $V = before ]; then
  $J -Xms1g -Xmx1g -jar $W/before/build/libs/stylehub-0.0.1-SNAPSHOT.jar \
    --spring.datasource.url='jdbc:mysql://127.0.0.1:3316/stylehub?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Seoul&characterEncoding=UTF-8' \
    --spring.datasource.username=root --spring.datasource.password=root \
    --spring.data.redis.host=127.0.0.1 --spring.data.redis.port=6390 \
    --spring.jpa.hibernate.ddl-auto=none \
    --google.client-id=dummy --google.client-secret=dummy --google.redirect-uri=http://localhost \
    --google.auth-url=http://x --google.token-url=http://x --google.userinfo-url=http://x \
    --toss.payments.secret-key=dummy --toss.payments.confirm-url=http://x --toss.payments.cancel-url=http://x --toss.payments.find-by-order-id-url=http://x \
    "$@" > $W/out/app-before.log 2>&1 &
else
  SPRING_PROFILES_ACTIVE=prod DB_HOST=127.0.0.1 DB_PORT=3316 DB_NAME=stylehub DB_USERNAME=root DB_PASSWORD=root \
  REDIS_HOST=127.0.0.1 REDIS_PORT=6390 JPA_DDL_AUTO=validate GOOGLE_CLIENT_ID=dummy GOOGLE_CLIENT_SECRET=dummy TOSS_SECRET_KEY=dummy \
  $J -Xms1g -Xmx1g -jar $W/after/build/libs/stylehub-0.0.1-SNAPSHOT.jar "$@" > $W/out/app-after.log 2>&1 &
fi
for i in {1..90}; do c=$(curl -s -o /dev/null -w '%{http_code}' 'http://127.0.0.1:8080/api/v1/products?pageSize=1'); [ "$c" = 200 ] && { echo "UP $V"; exit 0; }; sleep 2; done
echo "FAIL $V"; tail -30 $W/out/app-$V.log; exit 1
