# 실제 카탈로그 반영 스펙 (iOS)

> **이 문서의 목표:** 어떤 에이전트에게 주더라도, 작성자가 머릿속에 그린 것과 같은 결과물이 나오게 한다.
>
> **이 문서에 두지 않는 것:** 카탈로그 규칙(어떤 조합이 열리는지, 풀 크기 기준)은 서버 저장소 `docs/specs/real-catalog/`가 정한다. 이 문서는 서버가 만든 파일을 받아 그대로 쓰는 일만 다룬다.

- 상태: 확정
- 버전: v1.0
- 작성일: 2026-11-30
- 서버 기준: Earie-ws develop `199dbbeb5e7336035c396ff2f31fdac2a0cdcbb2` (PR #61 병합 커밋)

---

## 1. 목적

- 해결하려는 문제: 앱에는 가짜 곡 20개짜리 test-v1 카탈로그가 들어 있다. 서버는 이제 실제 카탈로그 `2026.11.1`로 떠 있어서, 지금 앱으로는 버전이 안 맞아 매칭이 전부 실패한다(INVALID_CRITERIA).
- 사용자가 얻어야 하는 경험: 앱을 켜고 로비에서 연대·성별·장르를 고르면 실제 서버에서 매칭되고, 실제 곡을 들으며 한 판을 끝까지 할 수 있다.
- 성공했다고 볼 모습: 같은 Apple ID로 로그인한 실기기 두 대가 EC2 서버에서 매칭되어 실제 곡으로 게임을 끝까지 하고 로비로 돌아온다.

## 2. 범위와 비범위

### 이번에 하는 것
- SCOPE-01: 앱 번들 카탈로그(`M_GAME/Resources/catalog-projection.json`)를 서버의 `2026.11.1` projection으로 바꾼다.
- SCOPE-02: 서버 계약 사본(`docs/specs/random-matchmaking/protocol.md`, `fixtures/`)을 서버 develop 기준으로 다시 복사하고 `SOURCE.md`를 갱신한다.
- SCOPE-03: 통합 테스트가 띄우는 서버의 고정 커밋(`fastlane/Fastfile`의 `INTEGRATION_SERVER_SHA`)을 서버 develop 기준으로 바꾼다.
- SCOPE-04: 로비에서 구성(솔로/그룹) 축을 보이지 않게 하고, 방 화면의 조건 표시에서도 구성 줄을 뺀다.
- SCOPE-05: 앱 번들 카탈로그를 검사하는 테스트를 새 파일에 맞게 바꾼다.
- SCOPE-06: 사람이 로컬 서버 주소를 EC2로 설정하고, 실기기 두 대로 실제 게임을 확인한다.

### 이번에 하지 않는 것
- OUT-01: 서버 코드·카탈로그 파일·카탈로그 규칙 변경
- OUT-02: 로비 후보 활성 판정, 선택 저장·복원, 매칭 흐름 등 `LobbyReducer`·`AppReducer`의 동작 변경
- OUT-03: `Models`의 `MatchCategory`에서 구성 축을 없애는 것. 서버 계약에는 구성 축이 그대로 있고, 앱은 계속 `any`를 보낸다.
- OUT-04: 도메인, TLS 인증서, `wss://`
- OUT-05: TestFlight·App Store 배포, 서로 다른 Apple ID로 하는 확인
- OUT-06: 디자인(화면 모양) 작업
- OUT-07: 서버 계약 사본의 내용 수정(서버 원본을 그대로 복사만 한다)
- OUT-08: App Transport Security 예외 변경. 지금처럼 모든 빌드에 두고, TLS(`wss://`)를 붙이는 작업에서 통째로 지운다

## 3. 용어 정의

| 용어 | 정의 | 아닌 것 |
|---|---|---|
| 번들 카탈로그 | 앱에 들어가는 `M_GAME/Resources/catalog-projection.json` | 테스트 fixture의 `catalog-projection.json`(test-v1) |
| 실제 카탈로그 | 서버가 만든 `2026.11.1` 파일 세트. 앱에는 그중 projection만 들어간다 | test-v1 |
| 서버 계약 사본 | `docs/specs/random-matchmaking/`의 `protocol.md`와 `fixtures/`. 서버 저장소에서 복사한 읽기 전용 파일 | 같은 폴더의 iOS 명세(requirements.md 등) |
| 서버 기준 커밋 | Earie-ws develop `199dbbeb5e7336035c396ff2f31fdac2a0cdcbb2` | 예전 고정 커밋 `38266529…`, `8a7587fc…` |
| 서버 주소 | Earie-ws PR #61 본문 "iOS 작업에 넘겨줄 것"의 서버 주소 | |

## 4. 맥락

- 관련된 기존 모듈/파일:
  - `M_GAME/Resources/catalog-projection.json`: 지금은 test-v1 fixture와 바이트가 같다.
  - `Clients/CatalogClient/Tests/CatalogClientLiveTests.swift`의 `test_앱_번들_카탈로그는_fixture와_바이트가_같다`: 번들 카탈로그가 fixture와 같아야 통과하는 테스트. 번들을 바꾸면 실패한다.
  - `Features/Lobby/Sources/LobbyView.swift` 32줄: `LobbyReducer.Axis.allCases`(연대·구성·성별·장르)를 모두 섹션으로 그린다.
  - `Features/Room/Sources/Room/RoomView.swift` 85줄: 방 조건 표시에 구성 줄이 있다.
  - `Project.swift` 388~390줄: `NSAppTransportSecurity.NSAllowsArbitraryLoads = true`가 Debug·Release 모두에 들어간다.
  - `Configs/Secrets.xcconfig`: `SERVER_HOST` 한 줄. gitignore 대상이다.
  - `fastlane/Fastfile` 8~10줄: 통합 테스트 서버 저장소와 고정 커밋 `38266529…`
  - `.github/workflows/ci.yml` 44~49줄: 통합 테스트용 Go 버전 `1.24.2`(서버 기준 커밋의 go.mod도 1.24.2라 바꾸지 않는다)
- 이 기능을 쓰는 쪽 / 이 기능이 쓰는 쪽: 앱 사용자 / EC2의 Earie-ws 서버
- 기존에 있는 규칙이나 관례 (재설계하지 않을 것): AGENTS.md 전체. 특히 `Secrets.xcconfig`를 커밋하지 않고 그 값을 문서·로그·커밋·응답에 쓰지 않는다는 규칙, 서버 계약 사본을 고치지 않는다는 규칙.

## 5. 제약

- 언어 / 런타임: Swift, Tuist, TCA (기존 그대로)
- 사용해야 하는 것 / 쓰면 안 되는 것: 새 서드파티 패키지 금지. SHA-256 계산은 Apple의 `CryptoKit`을 쓴다.
- 성능, 보안, 호환성 조건: 번들 카탈로그와 서버 카탈로그의 버전이 같아야 매칭된다. 서버 주소 값은 커밋하지 않는다.

## 6. 우선순위

1. 서버와 같은 파일 (번들 카탈로그·계약 사본이 서버 원본과 바이트 단위로 같음)
2. 기존 동작 유지 (로비·방 Reducer 동작과 기존 테스트)
3. 화면 정리 (구성 축 숨기기)

- 충돌 예시와 그때의 선택: 구성 축을 숨기려고 `LobbyReducer.Axis`에서 `artistType`을 빼면 Reducer와 저장·복원 로직이 바뀐다(2를 어김). 그래서 Reducer는 그대로 두고, 화면에 그릴 축 목록만 따로 둔다.

## 7. 규칙 (정상 동작)

### 번들 카탈로그
- REQ-01: `M_GAME/Resources/catalog-projection.json`은 EC2 `/opt/earie/catalog/2026.11.1/catalog-projection.json`과 바이트 단위로 같다. SHA-256은 `626464a3fe7692d2a1aceebba9eba720bee916eecd4b759479475fbbd7675173`이고 `version`은 `2026.11.1`이다.
- REQ-02: 파일은 Mac에서 `scp -i ~/Downloads/server-key.pem ubuntu@<서버 주소의 IP>:/opt/earie/catalog/2026.11.1/catalog-projection.json M_GAME/Resources/catalog-projection.json`으로 받는다. 받은 뒤 `shasum -a 256`이 REQ-01 값과 다르면 멈추고 보고한다. 내용을 손으로 고치거나 다시 포맷하지 않는다.

### 서버 계약 사본
- REQ-03: `docs/specs/random-matchmaking/protocol.md`와 `docs/specs/random-matchmaking/fixtures/` 아래 모든 파일을 서버 기준 커밋의 같은 경로 파일로 바꾼다. 결과는 서버 기준 커밋의 해당 경로와 바이트 단위로 같다. 같은 폴더의 `requirements.md`, `design.md`, `tasks.md`는 바꾸지 않는다.
- REQ-04: `docs/specs/random-matchmaking/SOURCE.md` 표를 아래 값으로 바꾼다. 표 아래 안내 문장은 그대로 둔다.

  | 항목 | 값 |
  |---|---|
  | 원본 저장소 | https://github.com/temp-pj/Earie-ws |
  | 원본 경로 | `docs/specs/random-matchmaking/protocol.md`, `docs/specs/random-matchmaking/fixtures/` |
  | 원본 브랜치 | `develop` |
  | 복사 기준 커밋 | `199dbbeb5e7336035c396ff2f31fdac2a0cdcbb2` |
  | protocol.md 계약 SHA | `ce9f280b34d40f4415a8efc618c84a2c08670ff5` (복사 기준 커밋까지 변경 없음) |
  | 계약 버전 | v1 (문서 v1.1) |
  | 복사일 | 작업한 날짜(YYYY-MM-DD) |

### 통합 테스트 서버
- REQ-05: `fastlane/Fastfile`의 `INTEGRATION_SERVER_SHA`를 `199dbbeb5e7336035c396ff2f31fdac2a0cdcbb2`로 바꾸고, 8줄 주석을 `# 통합 테스트가 붙는 서버 (tasks.md 9번). temp-pj/Earie-ws develop, real-catalog(#61) 병합 커밋.`으로 바꾼다.
  - 근거: 새 fixture의 manifest에는 mbid·startTime이 없다. 예전 고정 커밋의 서버는 이 두 필드가 필수라 새 fixture로는 뜨지 않는다.

### 번들 카탈로그 테스트
- REQ-06: `CatalogClientLiveTests`의 `test_앱_번들_카탈로그는_fixture와_바이트가_같다`를 지우고, 같은 자리에 `test_앱_번들_카탈로그는_실제_카탈로그_2026_11_1이다`를 둔다. 이 테스트는 같은 방식으로 찾은 `M_GAME/Resources/catalog-projection.json`에 대해 다음을 확인한다.
  - 파일의 SHA-256(CryptoKit `SHA256`)이 REQ-01 값과 같다
  - `CatalogClient.live(fileURL:)`로 읽으면 성공하고 `version`이 `2026.11.1`이다
  - 모든 `allowedRequests`의 `artistType`이 `any`다
- REQ-07: test-v1 fixture를 쓰는 다른 테스트는 바꾸지 않는다. fixture는 여전히 test-v1이다.

### 구성 축 숨기기
- REQ-08: `LobbyReducer.Axis`에 `public static let visible: [LobbyReducer.Axis] = [.decade, .gender, .genre]`를 추가한다. `LobbyView`는 `Axis.allCases` 대신 `Axis.visible`을 순서대로 섹션으로 그린다.
- REQ-09: `LobbyReducer`의 상태·액션·판정 로직은 바꾸지 않는다. 구성 선택값은 화면에 없으므로 항상 기본값 `any`로 남고, 매칭 요청에 그대로 `any`가 실린다.
- REQ-10: `RoomView`의 `CategoryView`는 연대·성별·장르 세 줄만 그린다. `RoomReducer.CategoryLabel`의 `artistType` 필드는 그대로 둔다.

### 연결 예외
- REQ-11: `Project.swift`의 `NSAppTransportSecurity`(`NSAllowsArbitraryLoads = true`)는 바꾸지 않는다.
  - 근거: iOS에서는 이 값을 빌드 설정별로 나누기 번거롭고, 지금은 Release 배포 계획이 없다. TLS를 붙일 때 통째로 지운다.

### 로컬 설정과 실기기 확인 (사람)
- REQ-12: 확인할 Mac의 `Configs/Secrets.xcconfig`를 `SERVER_HOST = <서버 주소의 host:port>` 한 줄로 바꾼다. 값은 커밋·PR·로그에 쓰지 않는다.
- REQ-13: 같은 Apple ID로 로그인하고 Apple Music을 구독 중인 실기기 두 대에 Debug 빌드를 설치해 14장 절차로 확인한다.
  - 근거: 같은 Apple ID라 두 기기의 재생이 번갈아 끊기는 것은 Apple Music 제한이고, 이번 확인에서는 감수하기로 했다.

## 8. 상태와 이벤트

화면마다 보이는 조건 축:

| 화면 \ 축 | 연대 | 구성 | 성별 | 장르 |
|---|---|---|---|---|
| 로비 조건 선택 | 보임 | 안 보임 | 보임 | 보임 |
| 방 대기·게임·결과의 조건 표시 | 보임 | 안 보임 | 보임 | 보임 |

- 칸에 쓴 값: 보임 / 안 보임

실기기 확인의 판정:

| 상황 \ 확인 항목 | 매칭 | 라운드 곡 재생 | 게임 끝까지 |
|---|---|---|---|
| 정상 | 두 기기가 같은 방에 들어감 | 라운드마다 두 기기 중 적어도 한 기기에서 그 라운드 곡이 들림 | 두 기기 모두 결과 화면이 뜨고 나가기로 로비에 돌아옴 |
| 같은 Apple ID 때문에 한 기기 재생이 끊김 | - | 통과로 본다(다른 기기에서 들리면) | - |
| GAME_ABORTED(곡 준비 실패) | - | - | 한 번 다시 해 본다. 또 나오면 EDGE-03 |
| 매칭 실패 알럿(INVALID_CRITERIA) | 실패: 번들 카탈로그 버전 확인 | - | - |
| 연결 끊김 알럿 | 실패: 서버 주소와 서버 상태 확인 | - | - |

## 9. 경계와 예외

- EDGE-01: 예전 test-v1 시절 저장된 조합(예: 구성 `solo`)이 있으면, 기존 규칙(random-matchmaking REQ-CAT-08)대로 허용 조합에 없으니 전부 상관없음으로 시작한다. 구성 축이 안 보여도 저장값이 `solo`로 남아 매칭이 막히는 일은 없다.
- EDGE-02: 받은 projection의 SHA-256이 REQ-01과 다르면 그 파일을 쓰지 않고 멈춘다.
- EDGE-03: 곡 준비 실패(GAME_ABORTED)가 두 번 연속 나오면, 같은 Apple ID 두 기기의 재생 충돌 때문인지 판단할 수 없으므로 확인을 멈추고 기록한다. 다른 Apple ID로 다시 할지는 사람이 정한다.
- EDGE-04: 서버 기준 커밋의 fixture와 사본을 비교했을 때 바뀐 파일이 `protocol.md`, `fixtures/README.md`, `fixtures/catalog-invalid.json`, `fixtures/manifest.json` 네 개가 아니면 멈추고 보고한다.

## 10. 예시

| 관련 규칙 | 입력 / 상황 | 기대 결과 |
|---|---|---|
| REQ-08, 09 | 로비 진입 | 연대·성별·장르 세 섹션만 보이고, 매칭을 누르면 MATCH_REQUEST의 `artistType`이 `any` |
| REQ-01, 7장 | 장르 힙합 선택 | 성별의 남성·여성이 비활성(서버가 힙합은 성별을 나누지 않음) |
| REQ-01, 7장 | 장르 팝송 + 연대 2020년대 선택 | 성별 여성이 비활성(300곡 미만 칸) |
| REQ-01 | 전부 상관없음으로 매칭 | 서버가 받아들여 매칭 대기로 넘어감(INVALID_CRITERIA 없음) |
| REQ-10 | 방 대기 화면 | 조건 표시가 연대·성별·장르 세 줄 |
| EDGE-01 | 예전에 구성 솔로를 저장해 둔 기기 | 로비가 전부 상관없음으로 시작 |

## 11. 완료 조건

| ID | 검증 내용 | 관련 항목 | 검증 방법 (단위 테스트 / 통합 테스트 / 수동) |
|---|---|---|---|
| DONE-01 | 번들 카탈로그가 실제 카탈로그와 같음 | REQ-01, 02, 06 | 단위 테스트 `test_앱_번들_카탈로그는_실제_카탈로그_2026_11_1이다` |
| DONE-02 | 계약 사본이 서버 기준 커밋과 같음 | REQ-03, EDGE-04 | 수동: 서버 기준 커밋을 받은 폴더와 `diff -r`(사본 파일 범위) 결과 없음 |
| DONE-03 | SOURCE.md 값 | REQ-04 | 수동: 표가 REQ-04와 같음 |
| DONE-04 | 통합 테스트가 새 서버로 통과 | REQ-05 | 통합 테스트 `bundle exec fastlane integration` |
| DONE-05 | 기존 단위 테스트 유지 | REQ-07, 09 | 단위 테스트 `bundle exec fastlane test` |
| DONE-06 | 보이는 축 목록 | REQ-08 | 단위 테스트: `LobbyReducer.Axis.visible == [.decade, .gender, .genre]` |
| DONE-07 | 화면에서 구성이 안 보임 | REQ-08, 10 | 수동: 시뮬레이터에서 로비와 방 대기 화면 스크린샷을 PR에 첨부 |
| DONE-08 | 린트·빌드 | 5장 | `swiftlint lint --strict`, `tuist install && tuist generate --no-open`, `bundle exec fastlane ci` |
| DONE-09 | 실기기 실제 게임 | REQ-12, 13, 8장 | 수동(사람): 14장 절차 결과를 PR 댓글로 기록 |

- 이번에 검증하지 않는 것 (명시): Release 빌드 동작, 서로 다른 Apple ID 두 개로 하는 동시 재생, 여러 방 동시 진행

## 12. 위임 범위

### 에이전트가 알아서 정해도 되는 것
- 새 테스트 안의 보조 함수 구조와 이름
- `RoomViewText.artistType`이 쓰이지 않게 되면 지울지 남길지

### 반드시 물어봐야 하는 것
- 이 문서에 적힌 파일 밖의 수정
- 서버 계약 사본 내용을 고치는 것(서버 원본과 달라지는 모든 변경)
- `LobbyReducer`·`RoomReducer`의 동작 변경
- `Project.swift`의 `NSAppTransportSecurity` 변경

## 13. 미결정 목록

없음.

- v1.0 결정 기록: App Transport Security 예외는 지금처럼 모든 빌드에 두고, TLS를 붙일 때 지운다(REQ-11, OUT-08).

## 14. 진행 순서

에이전트 작업 하나와 사람의 확인 하나로 나눈다.

### 에이전트 작업 (워크스페이스 하나, PR 하나)
1. Earie-iOS develop 최신 커밋에서 `<에이전트 이름>/real-catalog` 브랜치를 만든다.
2. Earie-iOS에 이슈 "[Feat] 실제 카탈로그 2026.11.1 반영"을 만들고, 본문에 이 문서 경로를 적는다.
3. REQ-01~10을 구현한다.
4. 11장 DONE-01~08을 확인한다.
5. PR을 연다. base: develop / 제목: `[Feat] 실제 카탈로그 2026.11.1 반영 (#<이슈 번호>)` / 본문: AGENTS.md PR 형식, DONE-07 스크린샷 포함.

검증 명령(저장소 루트):
```sh
swiftlint lint --strict
tuist install && tuist generate --no-open
bundle exec fastlane ci
bundle exec fastlane test
bundle exec fastlane integration
shasum -a 256 M_GAME/Resources/catalog-projection.json
```

### 사람의 확인 (PR 브랜치에서, 머지 전)
1. PR 브랜치를 받고 REQ-12대로 `Configs/Secrets.xcconfig`를 설정한다.
2. `tuist install && tuist generate`, Xcode에서 Debug로 두 실기기에 설치한다.
3. 두 기기 모두 로비에서 연대·성별·장르만 보이는지 확인한다. 10장의 힙합·팝송 예시도 한 번씩 눌러 본다.
4. 두 기기 모두 전부 상관없음으로 매칭 → 같은 방 → 방장이 시작 → 한 판을 끝까지 진행한다. 라운드마다 곡이 들리는지, 정답을 한 번 이상 맞혀 정답 처리가 되는지 본다.
5. 결과 화면에서 나가기로 로비에 돌아온다.
6. 8장 판정표에 따라 결과를 PR 댓글로 남긴다. 곡 제목은 적지 않는다.
