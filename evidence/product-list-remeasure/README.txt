# 상품 조회 재측정 (2026-09-24)

- 환경: 맥 한 대(앱·MySQL 8.0·Redis 7·Locust), 상품 100만·옵션 300만·구매자 10만·스토어 100
- 개선 전 코드 = 2ff80cb (fetch join 32컬럼, 캐시 없음, 풀 10, OSIV 기본값), 카테고리 인덱스 INVISIBLE
- 현재 코드 = develop 1603d44, prod 설정(풀 100, 톰캣 400, OSIV off), 인덱스 VISIBLE, 측정 전 Redis FLUSHALL
- Locust: locustfile_product.py(38e7e8d 판), 2분, spawn 100/s, --processes 4
- runs/M1-before{,-b,-c}, M2-after{,-b,-c}: 1,000명 3회씩, MySQL SHOW GLOBAL STATUS 전후, Redis INFO stats 전후, 1초 샘플(Threads_running, 앱 CPU)
- runs/R1~R7: 50·1,000·2,000명 단발 회차. R8(캐시 끔)은 무효 — RedisConfig가 CacheManager를 직접 등록해 spring.cache.type=none이 무시됨
