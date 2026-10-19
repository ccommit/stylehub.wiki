# 근거: 로그인 포인트 유실과 OSIV 커넥션 점유

포트폴리오 "로그인 포인트" 항목의 근거입니다. 일반 로그인에서만 하루 첫 로그인 포인트가 저장되지 않던 원인과 수정 과정을 코드와 테스트로 정리했습니다. 같은 흐름에서 찾은 OSIV 커넥션 점유를 확인한 테스트 조건과 결과도 함께 담았습니다.

![OSIV 켜짐·꺼짐 테스트 로그](images/login-osiv/osiv-connection-log.png)

## 원인: 같은 클래스 안에서 부른 @Transactional

| | 커밋 | 코드 |
|---|---|---|
| 일반 로그인 | [e6cc383](https://github.com/ccommit/stylehub/blob/e6cc383/src/main/java/ccommit/stylehub/user/service/UserService.java#L111-L128) | `login()` 이 같은 클래스의 `rewardLoginPoint()` 를 바로 부름 |
| 적립 메서드 | [e6cc383](https://github.com/ccommit/stylehub/blob/e6cc383/src/main/java/ccommit/stylehub/user/service/UserService.java#L256-L271) | `@Transactional` 이 붙어 있고 엔티티에 포인트를 더해 변경 감지로 저장 |
| 구글 로그인 | [1ba1a9f](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/main/java/ccommit/stylehub/user/service/OAuthService.java#L109-L113) | `OAuthService` 가 `userService.rewardLoginPoint()` 로 다른 빈을 거쳐 부름 |

`@Transactional` 은 프록시가 호출을 가로챌 때만 적용됩니다. 일반 로그인은 프록시를 건너뛰어 트랜잭션이 열리지 않았습니다. 내부 호출만으로 적립이 사라지지는 않습니다. 두 조건이 더 겹쳤습니다. `login()` 자체에도 트랜잭션이 없었습니다. 회원 조회만 `transactionTemplate` 으로 짧게 감싸고 끝냈기 때문에 합류할 바깥 트랜잭션이 없었습니다. 적립은 `save()` 없이 엔티티 값만 바꾸는 변경 감지에 기댔습니다. 그래서 변경을 DB로 내보낼 커밋 시점이 없어 UPDATE가 나가지 않았습니다. 예외와 로그는 남지 않았습니다. 구글 로그인은 다른 클래스에서 부르므로 정상이었습니다([PR #64](https://github.com/ccommit/stylehub/pull/64) 요약).

### 수정 전후 재현 (2026-10-19)

코드 분석만으로 끝내지 않으려고 수정 전 커밋과 수정 커밋에서 같은 테스트를 SQL 로그와 트랜잭션 로그를 켜고 다시 돌렸습니다.

| 항목 | 값 |
|---|---|
| 수정 전 | [e6cc383](https://github.com/ccommit/stylehub/tree/e6cc383). 이 커밋에는 회귀 테스트가 없어서 90b10bc 의 테스트 파일을 그대로 넣어 실행 |
| 수정 후 | [90b10bc](https://github.com/ccommit/stylehub/tree/90b10bc) (적립을 `TransactionTemplate` 으로 감싼 첫 수정) |
| 테스트 | [LoginPointPersistenceTest L50-L67](https://github.com/ccommit/stylehub/blob/90b10bc/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L50-L67) "일반 로그인(같은 클래스 내부 호출)으로 적립한 포인트가 DB에 반영된다" |
| 설정 | H2(MySQL 모드), Redis 컨테이너, 더미 시크릿, `org.hibernate.SQL`·`JpaTransactionManager` DEBUG ([application.properties](evidence/login-point-repro/application.properties)) |

| | 수정 전 (e6cc383) | 수정 후 (90b10bc) |
|---|---|---|
| 테스트 결과 | 실패 (expected: 1000, but was: 0) | 통과 |
| 적립 메서드 안의 `findById` | 리포지토리 자체의 읽기 전용 트랜잭션에서 실행되고 바로 커밋·종료 | 적립 트랜잭션에 참여 (`Participating in existing transaction`) |
| `UPDATE users` | 없음 | 적립 트랜잭션 커밋 때 실행 |

수정 전 로그입니다(SELECT 컬럼은 줄임). `login()` 의 회원 조회 트랜잭션이 끝난 뒤 적립 메서드의 조회는 `SimpleJpaRepository.findById` 의 읽기 전용 트랜잭션에서 따로 끝납니다. 그 뒤 엔티티 값을 바꿔도 내보낼 트랜잭션이 없어 UPDATE가 없습니다.

```
TX  Creating new transaction with name [null]: PROPAGATION_REQUIRED,ISOLATION_DEFAULT      ← login() 회원 조회
SQL select ... from users u1_0 where u1_0.email=?
TX  Committing JPA transaction on EntityManager
TX  Creating new transaction with name [...SimpleJpaRepository.findById]: ...,readOnly       ← rewardLoginPoint() 의 조회
SQL select ... from users u1_0 where u1_0.user_id=?
TX  Committing JPA transaction on EntityManager                                            ← UPDATE 없이 종료
```

수정 후 로그입니다. 적립 블록이 트랜잭션을 열고 조회가 거기에 참여해 커밋 때 UPDATE가 나갑니다.

```
TX  Creating new transaction with name [null]: PROPAGATION_REQUIRED,ISOLATION_DEFAULT      ← 적립 트랜잭션
TX  Participating in existing transaction
SQL select ... from users u1_0 where u1_0.user_id=?
TX  Committing JPA transaction on EntityManager
SQL update users set ...,last_login_date=?,...,point_balance=?,... where user_id=?
```

전체 로그: [before-sql-tx.log](evidence/login-point-repro/before-sql-tx.log) · [after-sql-tx.log](evidence/login-point-repro/after-sql-tx.log)

## 수정 과정

| 단계 | 커밋 | 내용 |
|---|---|---|
| 1차 | [90b10bc](https://github.com/ccommit/stylehub/blob/90b10bc/src/main/java/ccommit/stylehub/user/service/UserService.java#L268-L284) | 적립 코드를 `TransactionTemplate.executeWithoutResult` 로 감싸 블록 자체를 트랜잭션 경계로 만듦 |
| 2차 | [1ba1a9f](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/main/java/ccommit/stylehub/user/service/UserService.java#L274-L278) | 포인트 변경을 별도 빈 `PointService` 에 위임해 항상 프록시를 거침 |
| 적립 판단 | [1ba1a9f](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/main/java/ccommit/stylehub/user/service/PointService.java#L55-L80) | 조회 결과로 어느 UPDATE를 실행할지만 고르고 적립 여부는 조건부 UPDATE가 확정 |
| 조건부 UPDATE | [1ba1a9f](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/main/java/ccommit/stylehub/user/repository/UserRepository.java#L73-L85) | 첫 로그인은 `lastLoginDate IS NULL`, 하루 1회는 `lastLoginDate < :today` 일 때만 더함 |
| 로그인 트랜잭션 분리 | [1ba1a9f](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/main/java/ccommit/stylehub/user/service/UserService.java#L118-L141) | 회원 조회와 포인트 적립은 각각 짧은 트랜잭션입니다. 그 사이 BCrypt 검증은 트랜잭션 밖에서 합니다 |

1차 수정 때는 별도 클래스를 만들지 않았습니다. 트랜잭션 경계만을 위해 클래스를 나누는 것이라고 판단했기 때문입니다([PR #64](https://github.com/ccommit/stylehub/pull/64) 설계 결정 1). 이후 주문에서 포인트를 쓰는 기능을 만들었습니다. 이때 엔티티 값에 더해 저장하는 적립이 그 사이 커밋된 주문 포인트 차감을 덮어쓸 수 있다는 것을 발견했습니다. 그래서 조건부 원자 UPDATE로 바꾸고 포인트 변경을 `PointService` 로 옮겼습니다([PR #140](https://github.com/ccommit/stylehub/pull/140)).

## OSIV 커넥션 점유 확인

로그인은 회원 조회 트랜잭션을 먼저 끝내고 BCrypt를 검증합니다. 검증하는 동안 DB 연결을 돌려놓기 위해서입니다. OSIV가 켜져 있으면 트랜잭션이 끝나도 요청이 끝날 때까지 연결이 풀로 돌아가지 않습니다. 이를 실제 HTTP 요청으로 확인했습니다.

| 항목 | 값 |
|---|---|
| 테스트 | [LoginConnectionHoldingTestSupport](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginConnectionHoldingTestSupport.java#L55-L63)를 상속한 [OsivOnTest](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginConnectionHoldingOsivOnTest.java#L16-L18) / [OsivOffTest](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginConnectionHoldingOsivOffTest.java#L16-L18) |
| 서버 | `@SpringBootTest(RANDOM_PORT)` 로 앱을 띄우고 `HttpClient` 로 회원가입·로그인 요청 |
| 커넥션 풀 | `maximum-pool-size=2`, `connection-timeout=250` (ms) |
| 차이 | 두 클래스는 `spring.jpa.open-in-view` 값만 다름 |
| 시나리오 | 로그인 2건을 BCrypt 검증 구간에서 멈춰 둔 채 다른 요청이 `dataSource.getConnection()` 으로 연결을 얻는지 확인 ([L132-L161](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginConnectionHoldingTestSupport.java#L132-L161)) |

## 결과 (테스트 로그)

| | OSIV 켜짐 | OSIV 꺼짐 |
|---|---|---|
| 로그인 2건이 BCrypt 구간에 있을 때 활성 커넥션 | 2/2 | 0/2 |
| 다른 요청의 커넥션 획득 | 실패 (250ms 타임아웃) | 성공 |
| 로그인 BCrypt 검증 중 요청 스레드의 커넥션 보유 | true | false |
| 회원가입 BCrypt 해싱 중 요청 스레드의 커넥션 보유 | false | false |

회원가입은 해싱이 DB 접근보다 먼저 실행됩니다. 그래서 OSIV 설정과 관계없이 연결을 쥐지 않습니다. 테스트는 결과를 단언하므로 위 표와 다르게 동작하면 실패합니다.

OSIV는 운영 프로파일에서 껐습니다([application-prod.properties L48-L53](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/main/resources/application-prod.properties#L48-L53)). 끄기 전에 응답 DTO를 만드는 경로에 트랜잭션 밖 지연 로딩이 없는지 점검했습니다([PR #125](https://github.com/ccommit/stylehub/pull/125) 설계 결정 1).

## 테스트

코드는 [1ba1a9f](https://github.com/ccommit/stylehub/tree/1ba1a9f) 기준입니다.

| 확인한 것 | 테스트 |
|---|---|
| 일반 로그인(같은 클래스 내부 호출)으로 적립한 포인트가 DB에 반영된다 | [LoginPointPersistenceTest L83-L104](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L83-L104) |
| 외부에서 적립 메서드를 직접 호출해도 DB에 반영된다 (소셜 로그인과 동일한 경로) | [LoginPointPersistenceTest L106-L120](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L106-L120) |
| 같은 회원의 첫 로그인이 동시에 여러 건 들어와도 웰컴 포인트는 한 번만 적립되고 이력도 1건이다 | [LoginPointPersistenceTest L162-L177](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L162-L177) |
| 어제 적립받은 회원의 오늘 로그인이 동시에 여러 건 들어와도 일일 포인트는 한 번만 적립되고 이력도 1건 늘어난다 | [LoginPointPersistenceTest L179-L196](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L179-L196) |
| 마지막 적립일보다 이전 날짜로 호출되면 적립하지 않고 날짜도 되돌리지 않는다 | [LoginPointPersistenceTest L198-L213](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L198-L213) |
| 풀 크기만큼의 로그인이 BCrypt 구간에 머무는 동안 다른 요청이 커넥션을 얻을 수 있는지 확인한다 | [LoginConnectionHoldingOsivOnTest](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginConnectionHoldingOsivOnTest.java) · [LoginConnectionHoldingOsivOffTest](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginConnectionHoldingOsivOffTest.java) |
| 운영 프로파일은 OSIV 를 끈다 (켜져 있으면 트랜잭션이 끝난 뒤에도 요청이 끝날 때까지 DB 커넥션을 쥔다) | [ProdProfilePropertiesTest L147-L158](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/config/ProdProfilePropertiesTest.java#L147-L158) |

동시 적립 테스트 두 개는 10개 스레드가 같은 회원의 적립 메서드(`rewardLoginPoint`)를 동시에 부릅니다([L245-L268](https://github.com/ccommit/stylehub/blob/1ba1a9f/src/test/java/ccommit/stylehub/user/service/LoginPointPersistenceTest.java#L245-L268)). 로그인 API 전체를 동시에 부르지는 않습니다.

`ProdProfilePropertiesTest` 의 OSIV 테스트는 두 가지를 봅니다. 운영 프로파일 값이 `false` 인지 확인합니다. 그리고 `spring.jpa.open-in-view` 가 Boot 설정 메타데이터에 폐기되지 않은 이름으로 있는지 확인합니다. 이름이 바뀌면 값이 조용히 무시되기 때문입니다.

![LoginPointPersistenceTest 7개 통과](images/login-osiv/login-point-tests-pass.png)

## 관련 PR

| PR | 내용 |
|---|---|
| [#64](https://github.com/ccommit/stylehub/pull/64) | self-invocation으로 적용되지 않던 적립 트랜잭션을 TransactionTemplate으로 수정, LoginPointPersistenceTest 추가 |
| [#125](https://github.com/ccommit/stylehub/pull/125) | 운영 OSIV 비활성화, OSIV 켜짐·꺼짐 비교 테스트와 ProdProfilePropertiesTest 보강 |
| [#140](https://github.com/ccommit/stylehub/pull/140) | 포인트 변경을 PointService 조건부 원자 UPDATE로 이동, 동시 적립 테스트 추가 |
