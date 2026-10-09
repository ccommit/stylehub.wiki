#!/bin/zsh
# DB·API 전 구간을 회차별 원본으로 남기며 측정한다. 워밍업 3 + 측정 30.
cd ${0:a:h}; R=report/raw
my(){ docker exec stylehub-paging-bench-mysql mysql --default-character-set=utf8mb4 -uroot -proot stylehub "$@" 2>/dev/null; }
COLS="p1_0.product_id,u1_0.user_id,u1_0.store_name,p1_0.name,p1_0.main_category,p1_0.sub_category,p1_0.price,p1_0.image_url"
J="select $COLS from products p1_0 join users u1_0 on u1_0.user_id=p1_0.user_id where u1_0.store_status='APPROVED'"
S="select product_id,user_id,name,main_category,sub_category,price,image_url from products"
db(){ # name sql
  { echo "SET profiling_history_size=100; SET profiling=1;"; for i in {1..33}; do echo "$2;"; done; echo "SHOW PROFILES;"; } \
   | docker exec -i stylehub-paging-bench-mysql mysql --default-character-set=utf8mb4 -uroot -proot stylehub -N 2>/dev/null \
   | awk -F'\t' 'NF==3 && $1 ~ /^[0-9]+$/ {printf "%.3f\n", $2*1000}' | tail -n 30 > $R/db_$1.txt
  echo "$2" > $R/db_$1.sql
}
api(){ # name url [flush]
  : > $R/api_$1.txt
  for i in {1..33}; do
    [ -n "$3" ] && docker exec stylehub-paging-bench-redis redis-cli FLUSHALL >/dev/null
    t=$(curl -s -o /dev/null -w '%{http_code} %{time_total}' "$2")
    [ ${t%% *} = 200 ] || { echo "HTTP ${t%% *} $1" >> $R/errors.txt; }
    [ $i -gt 3 ] && awk -v v=${t##* } 'BEGIN{printf "%.3f\n", v*1000}' >> $R/api_$1.txt
  done
  echo "$2" > $R/api_$1.url
}
{ echo "== EXPLAIN offset @999980"; my -e "EXPLAIN $J order by p1_0.product_id desc limit 999980,21"
  echo "== EXPLAIN cursor <21"; my -e "EXPLAIN $J and p1_0.product_id<21 order by p1_0.product_id desc limit 21"
  echo "== EXPLAIN offset-single @999980"; my -e "EXPLAIN $S order by product_id desc limit 999980,21"
  echo "== EXPLAIN ANALYZE offset @999980"; my -e "EXPLAIN ANALYZE $J order by p1_0.product_id desc limit 999980,21"
  echo "== EXPLAIN ANALYZE cursor <21"; my -e "EXPLAIN ANALYZE $J and p1_0.product_id<21 order by p1_0.product_id desc limit 21"
} > $R/explain.txt
for p in 0 499980 999980; do db offset_join_$p "$J order by p1_0.product_id desc limit $p,21"; done
for p in 0 499980 999980; do db offset_single_$p "$S order by product_id desc limit $p,21"; done
db cursor_first "$J order by p1_0.product_id desc limit 21"
db cursor_499980 "$J and p1_0.product_id<500021 order by p1_0.product_id desc limit 21"
db cursor_999980 "$J and p1_0.product_id<21 order by p1_0.product_id desc limit 21"
H=localhost:8095/api/v1/products
for p in 0 499980 999980; do api offset_$p "$H/bench-offset?offset=$p"; done
api cursor_first_miss "$H" flush
api cursor_first_hit "$H"
api cursor_499980 "$H?cursor=500021"
api cursor_999980 "$H?cursor=21"
echo DONE
