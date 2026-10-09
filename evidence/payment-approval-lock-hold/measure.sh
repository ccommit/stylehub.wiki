#!/bin/zsh
# 사용: measure.sh before|after 회차 — 앱이 떠 있어야 한다. 2분 부하 동안 1초마다 HikariCP 사용량을 기록한다.
V=$1; RUN=$2; SP=${0:A:h}; O=$SP/runs/$V-$RUN; mkdir -p $O
docker exec pgbench-mysql mysql -uroot -proot sh_$V -N -e "select concat('\"',u.email,'\":',a.address_id) from addresses a join users u on u.user_id=a.user_id" 2>/dev/null | paste -sd, - | sed 's/^/{/;s/$/}/' > $O/addr.json
docker exec pgbench-mysql mysql -uroot -proot sh_$V -N -e "select product_option_id from products_options" 2>/dev/null | paste -sd, - | sed 's/^/[/;s/$/]/' > $O/options.json
curl -s -X POST localhost:9900/reset >/dev/null
( for i in $(seq 1 140); do
    a=$(curl -s localhost:9181/actuator/metrics/hikaricp.connections.active | python3 -c 'import sys,json;print(int(json.load(sys.stdin)["measurements"][0]["value"]))' 2>/dev/null)
    p=$(curl -s localhost:9181/actuator/metrics/hikaricp.connections.pending | python3 -c 'import sys,json;print(int(json.load(sys.stdin)["measurements"][0]["value"]))' 2>/dev/null)
    echo "$(date +%s) $a $p"; sleep 1; done > $O/hikari.txt ) &
SAMPLER=$!
ADDR_FILE=$O/addr.json OPTION_FILE=$O/options.json locust -f $SP/locustfile.py --host=http://127.0.0.1:8181 --headless -u 250 -r 50 -t 2m \
  --csv=$O/locust --html=$O/report.html --only-summary > $O/locust.log 2>&1
wait $SAMPLER
curl -s localhost:9900/stats > $O/pg.json
