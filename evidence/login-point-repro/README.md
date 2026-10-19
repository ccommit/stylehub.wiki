# 로그인 포인트 유실 재현 (2026-10-19)

- 수정 전: e6cc383 (login() 이 같은 클래스의 @Transactional rewardLoginPoint() 를 바로 호출)
- 수정 후: 90b10bc (rewardLoginPoint 를 TransactionTemplate 으로 감쌈)
- 테스트: 90b10bc 의 LoginPointPersistenceTest.persistsPoint_whenRewardedThroughLogin 을 두 커밋에서 같은 설정으로 실행
- 설정: application.properties (H2 MySQL 모드, Redis 컨테이너, 더미 시크릿, Hibernate SQL / JpaTransactionManager DEBUG 로그)

## 결과
| | 수정 전 | 수정 후 |
|---|---|---|
| 테스트 | 실패 (expected 1000, but was 0) | 통과 |
| 적립 메서드의 findById | SimpleJpaRepository 자체 트랜잭션에서 실행되고 바로 커밋·종료 | TransactionTemplate 트랜잭션에 참여 (Participating in existing transaction) |
| UPDATE users | 없음 | 커밋 시점에 실행 |

로그 원본: before-sql-tx.log, after-sql-tx.log
