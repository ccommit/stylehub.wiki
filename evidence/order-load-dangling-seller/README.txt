# 주문 부하 테스트 실패율 재현 (2026-09-29)

2026-05-03 주문 API 100명 부하에서 난 5xx(당시 문서 기록 13.28%)의 원인이 "판매자가 없는 상품이 섞인 테스트 데이터"였다는 것을, 원본이 남도록 다시 재현한 기록.

## 조건
- 코드: 당시 커밋 fcb4011 (2026-05-03). 설정 파일은 당시 커밋에 없어 application.properties 를 새로 작성(비밀값은 더미, OSIV 켜짐, 커넥션 풀 기본값).
- DB/Redis: MySQL 8.0, Redis 7 측정 전용 Docker 컨테이너. 앱·DB·부하 도구가 한 맥에서 돈다.
- 데이터: 구매자 500명(seed-buyers.sql, 당시 커밋 파일 그대로), 옵션 200개. 이 중 134개(67.0%)는 존재하지 않는 판매자(user_id 900067~900200)를 가리키는 상품의 옵션. 지금 스키마는 외래 키가 있어 FOREIGN_KEY_CHECKS=0 으로 일부러 넣었다(당시 데이터가 생긴 경위는 기록이 없어 결함만 같은 형태로 재현).
- 부하: Locust 2.43.4, 100명, 초당 20명 생성, 2분, PERF_HOT_OPTION_RATIO=1.0 (hot 요청은 재고가 가장 많은 정상 옵션 하나에 집중).
- before: 당시 커밋의 locustfile_order.py 에서 옵션 풀 쿼리만 수정 전 형태(stock > 0 만 필터)로 되돌린 것. 수정 전 스크립트는 커밋된 적이 없어 문서에 남은 쿼리로 복원.
- after: 당시 커밋의 locustfile_order.py 그대로(JOIN users, role = 'STORE').

## 결과
| 스크립트 | 전체 | 실패 | hot | random |
|---|---|---|---|---|
| before | 10,789 | 1,472 (13.64%) | 8,585 / 실패 0 | 2,204 / 실패 1,472 (66.79%) |
| after | 11,147 | 0 | 8,921 / 실패 0 | 2,226 / 실패 0 |

- 실패 1,472건은 모두 500. 앱 로그 원인: `No row with the given identifier exists for entity [User with id '9001xx']` (존재하지 않는 판매자를 주문 응답에서 불러오다 난 예외). 로그에 나온 판매자 ID는 134개로, 판매자 없는 옵션 134개와 같다.
- random 실패율 66.79% ≈ 판매자 없는 옵션 비율 67.0%.
- 처리량 절대값은 당시(2분 44,359건)와 다르다. 설정·머신 상태가 달라 비교 대상이 아니다.

## 파일
report_before.html / report_after.html (Locust 원본), csv_*, locust_before.py / locust_after.py, seed-*.sql, application.properties, run_*.log, app-error-sample.log

## 수치 정정 (2026-10-09)
- 위 표는 csv_*_stats.csv 기준인데, CSV 는 종료 직전 마지막 몇 초가 빠진 중간 기록이다. 최종 집계(report_*.html, run_*.log 마지막 요약)는 다음과 같다.
  - before: 전체 10,839 / 실패 1,482 (13.67%), hot 8,622 / 실패 0, random 2,217 / 실패 1,482 (66.85%)
  - after: 전체 11,167 / 실패 0, hot 8,936, random 2,231
- 인용은 최종 집계를 쓴다. 결론(실패는 random 에서만, 실패율 ≈ 판매자 없는 옵션 비율 67.0%)은 같다.
- captures/report-before.png, report-after.png: HTML 리포트를 헤드리스 Chrome 으로 찍어 표 부분만 자른 것.
