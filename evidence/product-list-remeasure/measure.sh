#!/bin/zsh
# 사용: measure.sh <이름> <users> — 앱은 이미 떠 있어야 한다
W=${0:a:h}; N=$1; U=$2; O=$W/out/$N; mkdir -p $O
st(){ docker exec stylehub-paging-bench-mysql mysql -uroot -proot -N -e "SHOW GLOBAL STATUS WHERE Variable_name IN ('Com_select','Questions','Innodb_rows_read','Bytes_sent','Handler_read_rnd_next','Created_tmp_tables','Sort_rows')" 2>/dev/null; }
rinfo(){ docker exec stylehub-paging-bench-redis redis-cli INFO stats | grep -E '^keyspace_(hits|misses)' | tr -d '\r'; }
PID=$(pgrep -f "remeasure/.*/stylehub-0.0.1-SNAPSHOT.jar" | head -1)
st > $O/mysql_before.txt; rinfo > $O/redis_before.txt
( while :; do r=$(docker exec stylehub-paging-bench-mysql mysql -uroot -proot -N -e "SHOW GLOBAL STATUS LIKE 'Threads_running'" 2>/dev/null | awk '{print $2}'); c=$(ps -o %cpu= -p $PID); echo "$(date +%s) $r $c"; sleep 1; done ) > $O/samples.txt &
SP=$!
locust -f $W/locustfile_product.py --host=http://127.0.0.1:8080 --headless -u $U -r 100 -t 2m --processes 4 --csv=$O/locust --html=$O/report.html --only-summary > $O/locust.log 2>&1
kill $SP; st > $O/mysql_after.txt; rinfo > $O/redis_after.txt
echo done $N
