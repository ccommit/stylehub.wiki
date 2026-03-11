# 📌 목차
- [컨벤션을 정한 이유](#0.-컨벤션을-정한-이유)
- [1.Issue Convention](#1.-issue-convention)
- [2. PR 컨벤션 (Pull Request Convention)](#2.-pr-컨벤션-pull-request-convention)
- [3. 커밋 메시지 컨벤션 (Commit Convention)](#3.-커밋-메시지-컨벤션-commit-convention)
- [4. Branch Convention (Git Flow)](#4.-branch-convention-git-flow)
- [5. Code Convention (코드 스타일 규칙)](5.-#code-convention-코드-스타일-규칙)



# 0. 컨벤션을 정한 이유
본 프로젝트는 1인 개발이지만, 실제 협업 환경을 경험하고 유지보수성과 확장성을 고려한 개발을 위해 컨벤션을 도입했습니다.

- Commit: 변경 이력을 명확히 관리하고, 기능 단위로 커밋을 나누어 추적과 코드 리뷰를 용이하게 하기 위해

- Branch & Git Flow: 기능 개발과 배포 브랜치를 분리하고, 체계적인 통합·배포 흐름을 경험하기 위해

- Code Convention: 네이밍과 계층 구조를 통일하고, 책임과 역할을 명확히 분리하여 구조적 설계와 확장성을 확보하기 위해

>단순 기능 구현을 넘어, 협업 가능성과 구조적 사고를 갖춘 개발 역량을 기르는 것이 목표입니다.

---

(#issue-convention)

# 1. Issue Convention
## 1. 목적
이슈는 작업 단위를 정의하고 작업의 배경과 목표를 명확히 하기 위해 작성한다.
모든 개발 작업은 이슈를 기반으로 진행하는 것을 원칙으로 한다. 

## 2. 이슈 작성 원칙

- 개발 전 항상 Issue를 등록하고(목표 설정, 설계) 개발을 진행한다.
- feat branch에서 dev branch로 merge 할때는 무조건 PR을 통하여 Merge한다.
- PR 신청 시 항상 작업 Commit들은 Squash merge 후 진행한다.
- PR 진행 시 Approve가 없다면 Merge를 할 수 없다.
- Merge 후 작업한 branch는 삭제한다.

---

# 2. PR 컨벤션 (Pull Request Convention)
## 1. 목적
PR은 코드 변경 사항을 리뷰받고, 변경의도를 명확히 하기 위해 작성한다.

---
## 2. PR 제목 규칙
[타입] 작업 요약 (#이슈번호)

예시:
[Feat] 로그인 기능 구현 (#12)

---

# 커밋 메시지 컨벤션 (Commit Convention)
## 본 프로젝트에서는 변경이력을 명확하게 관리하고, 협업 효율을 높이기 위해 커밋 메세지 컨벤션을 사용한다.

- 변경의도를 한눈에 파악하기 위함
- 코드 리뷰 및 디버깅을 쉽게 하기 위함
- 일관된 히스토리 관리를 위함

기본 형식 : 

|태그|설명|
|:--|:--|
|feat|새로운 기능을 추가할 경우|
|fix|버그를 고친 경우|
|style|코드 포맷 변경, 세미 콜론 누락, 코드 수정이 없는 경우|
|refactor|코드 리팩토링|
|comment|필요한 주석 추가 및 변경|
|docs|문서를 수정한 경우|
|test|테스트 추가, 테스트 리팩토링|
|chore|빌드 테스트 업데이트, 패키지 매니저를 설정하는 경우 - (Gradle 설정)|
|rename|파일 혹은 폴더명을 수정하거나 옮기는 작업만인 경우|
|remove|파일 혹은 폴더를 삭제하는 작업만 수행한 경우|

> subject tag: content
>
> body
>
> footer

- 제목(Subject), 본문(body), 꼬리말(Footer) 3가지 파트로 나누고 각 파트는 빈줄로 두어서 구분한다.
- 파일 명, 클레스 명, 메소드 명, 변수 명을 제외한 모든 영어 단어는 `소문자, 한글`로만 적는다.
- `.-\/` 특수문자만 허용한다.
- Subject은 최대 50글자 넘지 않도록 하고 마침표 찍지 않는다.
- Subject에서 단번에 인식 가능하도록 메시지를 작성하도록 하되, 설명이 부족하다 느끼면 Body에서 무엇을 왜 했는지 작성한다.
- Body는 긴 설명이 필요한 경우에 작성한다(어떻게 했는지가 아니라, 무엇을 왜 했는지를 작성함, 최대 75자를 넘기지 않도록 함).
- Footer는 이슈 ID를 작성한다

---

# 3. Branch Convention((Git Flow))
## 본 프로젝트는 작업 단위를 명확히 분리하고, 협업 흐름을 정리하기 위해 브랜치 컨벤션을 사용한다.

- Git Flow는 Vincent driessen이 그의 블로그에 2010년에 올린 A successful Git branching model 이라는 글이 인기를 끌며 대중적으로 사용되게된 브랜치 전략이다.

### 🔹 주요 브랜치

- `main`  
  - 실제 배포가 이루어지는 브랜치
  - 항상 안정적인 상태를 유지한다

- `develop`  
  - 개발 통합 브랜치
  - 모든 기능 브랜치는 develop으로 Merge 한다

---

### 🔹 보조 브랜치

- `feat/*` : 기능 개발  
- `fix/*` : 버그 수정  
- `refact/*` : 리팩토링  
- `docs/*` : 문서 작업  
- `release/*` : 배포 준비  
- `hotfix/*` : 운영 중 긴급 수정  

---

### 🔹 브랜치 생성 규칙

이슈번호-타입-작업요약

예시:
- 12-feat/login
- 23-fix-cart-error

---

### 운영 원칙
- 모든 Branch에는 항상 동작하는 코드만 Push 한다.
- 이번 프로젝트에서는 `main, dev, feat(feature)`만 사용한다.
- 최종 완성본은 main branch에서 관리하고, source code merge를 위한 dev branch를 내린다.
- feat 브랜치에서는 가능한 한 작고 명확한 하나의 기능을 개발 목표로 설정한다.
- Issue 등록 후 개발 시 `feat/[이슈 번호]-[간단한 문장]`으로 feat branch를 생성한다.
- 띄어쓰기(공백)은 `-(하이폰)`으로 대체한다.

---
# 4. Code Convention (코드 스타일 규칙)
## 일관된 코드 스타일을 유지하여 가독성을 높이고,   유지보수성과 협업 효율을 향상시키기 위해 코드 컨벤션을 도입한다.

### 1. 생성자 및 Lombok 사용 규칙
#### 1.1 생성자 주입
- 의존성 주입은 `@RequiredArgsConstructor`를 사용한다.
- 필드 주입(`@Autowired`)은 사용하지 않는다.

---

#### 1.2 1.2 DTO 생성 방식
- DTO는 record파일로 생성한다
- DTO 생성 시 Lombok의 `@Builder`를 사용한다.
- Builder 체이닝은 가독성을 위해 개행하여 작성한다.
- `ClassName.builder()` 이후 체이닝은 한 줄씩 작성한다.

##### 예시

```java
@Builder
public record GuidelineResponse(
    String title,
    String contents,
    String imgUrl
) {

    public static GuidelineResponse create(Guideline guideline) {
        return GuidelineResponse.builder()
            .title(guideline.getTitle())
            .contents(guideline.getContents())
            .imgUrl(guideline.getImageUrl())
            .build();
    }
}
```

---
### 2. DTO 규칙
#### 2.1 네이밍 규칙
Request / Response 파일명에는 DTO를 포함하지 않는다.

예: SignUpRequest, SignUpResponse

엔티티 전용 DTO는 파일명 끝에 DTO를 포함한다.

예: UserDTO

---
#### record 사용 원칙
- Request / Response는 record를 기본으로 사용한다.
- 확장 가능성이 있거나 변환 로직이 필요한 경우 class 형태로 작성한다.
- DTO는 기본적으로 불변 객체로 설계한다.

---
#### 2.3 변환 메서드 통일
- Entity → DTO : from() 또는 toDto()
- DTO → Entity : toEntity()
- 객체 생성 메서드 : create()

예시
```java
public record AccountRecord(
    Long userId,
    String accountNumber,
    Long balance,
    AccountType accountType,
    AccountStatus accountStatus,
    LocalDateTime unregisteredAt
) {

    public static AccountRecord from(Account account) {
        return new AccountRecord(
            account.getUser().getId(),
            account.getAccountNumber(),
            account.getBalance(),
            account.getAccountType(),
            account.getAccountStatus(),
            account.getUnregisteredAt()
        );
    }
}
```
---

### 3. Entity 규칙
- Lombok의 @Getter만을 추가시키고, Setter의 경우, 필요한 것들에 대해서만 별도의 메서드로 구성한다.

---
### 4. Controller 규칙
- Controller에 비즈니스 로직 작성 금지
- 요청/응답은 반드시 DTO 사용 (Entity 직접 사용 금지)
- 클래스 상단에 @RequestMapping으로 공통 경로 지정
- 모든 응답은 ResponseEntity<T>로 통일
- 파라미터가 여러 개일 경우 개행하여 작성
- HTTP 상태 코드와 Body를 명확히 구분

예시
``` java
@GetMapping("/cities")
public ResponseEntity<List<CityDto>> getAllCities() {
    List<CityDto> response = service.getAllCities();
    return ResponseEntity.status(HttpStatus.OK).body(response);
}

@PostMapping
public ResponseEntity<Void> createGathering(
    @AuthenticationPrincipal CustomUserDetails userDetails,
    @RequestBody CreateGatheringRequest request
) {
    gatheringService.createGathering(userDetails.getId(), request);
    return ResponseEntity.status(HttpStatus.CREATED).build();
}
```

---
### 5. Service 규칙
- @Transactional은 필요한 메서드에만 사용한다
- 중복 로직은 private 메서드로 분리하고 클래스 하단에 배치한다
- 메서드명은 동사 + 목적어 형태로 작성한다. 


### 공통 코드 스타일
- 클래스명: PascalCase
- 메서드/변수명: camelCase
- 메서드 간 한 줄 개행
- 들여쓰기: 4 spaces
- System.out.println 사용 금지

---

### 주석 규칙
-  java doc 방식으로의 사용을 지양한다.
  예시
```java
// TODO: 아직 완료되지 않았거나 나중에 구현해야하는 부분
// FIXME: 잘못되었거나 수정이 필요한 부분
// HACK: 임시방편으로 해결한 부분
// XXX: 위험하거나 잠재적으로 문제를 가지고 있는 부분
```

-모든 비즈니스 로직에서 발생하는 예외는 RuntimeException을 상속한 CustomException을 사용한다
