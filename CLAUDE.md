# 투두리포트 (TodoReport) — Claude Code 컨텍스트

## 현재 상황 (2026-12-15 기준)

2026-09-27 기분 기능을 bca59ff 시점으로 되돌림. 작업은 mood-wip 브랜치에 보관. 같이 사라진 작업 목록은 프로젝트 문서 mood-rollback-list.md 참고.

### 앱 상태
- v1.0.4 App Store 제출 완료
- v1.0.5 App Store 제출 완료 (빌드 11)
- v1.0.6 App Store 제출 완료
- v1.0.7 제출 예정
- v1.08 재제출 (2026-07-23)
- v1.09 제출 예정 (빌드 17, main 반영)
- v1.10 제출 완료 (빌드 19, 2026-08-30)
- v1.13 TestFlight 테스트 중 (빌드 25, 2026-09-09) — 아직 App Store 제출 아님
- v1.14 제출 예정 (투두탭 UI 미세 조정·FAB 유리 스타일·하단 탭 무반응·인박스 행 여백/액션 문구·위젯 숨김 카테고리. 마케팅 버전·빌드 번호는 Xcode에서만)
- v1.15 제출 완료 (2026-09-21, 반복 투두·카테고리 필터 peek·카테고리 아이콘 보기·WhatsNew 팝업·페이월 체험 배지. 마케팅 버전·빌드 번호는 Xcode에서만)
- v1.16 제출 완료 (2026-09-22, 리포트 목록→투두 이동·반복 할일 수집함 보내기·하루 리포트 카드 완료율 전체 기준. 마케팅 버전·빌드 번호는 Xcode에서만)
- v1.17 제출 완료 (2026-09-27. 할 일 알림 문구·직접 입력 키패드·앱 사용 중 배너·필터 기억하기)
- v1.18 (빌드 34) 2026-11-24 제출 후 **취소** (출시 안 됨)
- **v2.0.0 출시 완료 (2026-11-25 제출, 빌드 35, App Store 배포됨 · nock.kr 업데이트 내역·개인정보처리방침·이용약관·사용설명서 반영 2026-11-26).** 1.18 내용 + 타임블록 추가 작업(일과 시간·핀치 확대·블록 팝업 편집·일찍 끝내기·할 일까지 삭제) + 카테고리 꾸미기(아이콘 페이지·검색, 색 세트·커스텀) + 리포트 순서·「완료율」 통일. WhatsNew 2.0.0 팝업 4개(타임블록·집중한 시간·카테고리 꾸미기·포인트 컬러). 제출 문구·심사 메모: 프로젝트 문서 `claude/release-1.18-copy.md`(2.0.0 내용으로 갱신됨)
- **v2.1.0 제출 완료 (빌드 36, 2026-11-30 출시 확인).** main 기준(`cbfb1c9`)으로 빌드. 아래 2.1.0 섹션들 내용. ⚠️ 2.1.0/36 버전 변경을 main에 커밋하지 않아 다른 브랜치로 따라갔었음 → 제출 직후 버전 변경은 main에 바로 커밋할 것
- **v2.2.0 (빌드 37) 2026-12-04 제출 완료, 브랜치 `release/2.2.0` → main 병합(fast-forward)**: 미룬 할 일 통계·리포트 색 고르기·리포트 정리·블록 글자 맞춤·하루 한눈에 보기·카테고리·반복/루틴/달력·블록 알림 수정(아래 전용 섹션). **타임트래커는 빠짐**(`feature/timetracker-v2`). WhatsNew 2.2.0 팝업(3항목, 팝업 아이콘 `nockOrange.opacity(0.6)` — 모든 버전 팝업 공통). 제출 문구: 프로젝트 문서 `claude/release-2.2.0-copy.md`
- **v2.3.0 (빌드 39) 출시 완료 (2026-12-10 확인)** — 할 일 묶기·미완료 모아보기·다가올 날 미리 계획하기
- **v2.4.0 (빌드 40) 제출 준비 (2026-12-15), 브랜치 `release/2.4.0` → main 병합**: 묶음 잔상 수정·들여쓰기로 묶기·블록 머물러 묶기(아래 2026-12-10) + 타임블록 실시간 현황(Live Activity)·지금 시작/끝내기 + 키보드 위 막대(아래 2026-12-11~15). WhatsNew 2.4.0 팝업 3항목. 서버 `f679ad5`(노션 할 일 아이콘) 같이. 제출 문구: 프로젝트 문서 `claude/release-2.4.0-copy.md`
- **v2.2.1 (빌드 38) 2026-12-06 제출 완료, 브랜치 `release/2.2.1` → main 병합**: 영어 사용자 대응(아래 2.2.1 섹션). 서버 같이 배포됨(`todoreport-backend` `6451aec`). WhatsNew 팝업 없음
- (지난 기록) **v2.1.0 개발 중 (브랜치 `feature/undo` → 그 위에 `feature/timeblock-suggest`, 둘 다 main 미병합):** 실행 취소(빠른 삭제는 확인 창 없이 + 「실행 취소」 배너, 흔들어서 되돌리기) + 할 일 순서 바꾸기(⋯ 「순서 바꾸기」) + FAB 그라데이션 + 위젯 완료 원 연하게 + **타임블록 제안 블록·⋯ 메뉴 정리**(아래 전용 섹션). 2026-11-26 실기기 테스트 완료. 투두 탭·수집함 스와이프 삭제 확인 창이 없어진 건 릴리스 노트에 꼭 적기
  - 그 위에 **`feature/report-revamp`** (2026-11-28~29, main 미병합): 월간·주간 리포트 개편 + 리포트 내보내기 + 루틴 + 말투 통일(아래 전용 섹션). **2.1.0 제출은 이 브랜치 기준.** 제출 문구: 프로젝트 문서 `claude/release-2.1.0-copy.md`, CHANGELOG [2.1.0] 초안
  - 그 아래 **`feature/rating-label`** (2026-11-27~28, main 미병합): 별점 이름 바꾸기 + 플래너 설정 정리 + 타임블록 잠금 카드 깜빡임 수정 + 리포트 탭 정리(아래 전용 섹션). 실기기 테스트 완료
- **버전 규칙 (2.0.0부터):** 세 자리. 버그만 고치면 2.0.1, 기능 추가면 2.1.0. WhatsNew `id`도 같은 문자열. 앱·위젯 두 타깃 마케팅 버전이 같아야 함 (2.0.0 때 위젯이 2.0.2로 잘못 들어갔던 적 있음). 마케팅 버전·빌드 번호는 Xcode에서만

### 타임블록 실시간 현황·키보드 위 막대 (2026-12-11~15, 브랜치 `feature/block-live-activity` → `release/2.4.0`, 실기기 확인)

- **실시간 현황 (Live Activity, Pro):** `Features/TimeBlock/LiveActivity/` + 위젯 타깃 `TimeBlockLiveActivity.swift`. 가장 가까운 블록 2개(진행 중 + 다음)만, 앞으로 12시간 안. iOS 26 예약 시작 + 0.5초 무음(`TimeBlockSilence.wav`)으로 조용히 뜸. 알림과 따로 — ⋯ 「블록 알림」 섹션의 「실시간 현황」 스위치만 봄(기본 켜짐). 끝내기·고치기·예약은 한 줄로 차례대로(자리 모자람 방지). 두 개 겹치면 다음 블록이 위(`relevanceScore`)
- **디자인:** 왼쪽 앱 아이콘, 블록 이름·시간 범위, 아래 채워지는 바 + 오른쪽 남은 시간, 끝나면 블록 길이 ✓. 아일랜드 작은 모양도 남은 시간(`TimeBlockCompactRemainingTimer`), 점 모양은 주황 고리. 끝난 표시는 탭해서 앱에 들어오거나 다음 블록이 시작하면 내림
- ⚠️ **타이머 글자(`Text(timerInterval:)`)에 `.fixedSize()` 금지** — 위젯이 레이아웃 계산에서 멈춤(잠금화면 미표시). 폭은 `.frame(width:)`로
- **지금 시작·끝내기:** 블록 편집 팝업 「지금」 알약. 시작 = 길이 유지·겹치는 뒤 블록 5분 단위로 밂(`startBlockNow`), 끝 = 「지금으로 바꾸기」와 같음. 끝난 뒤 3시간 안 체크 → 끝을 늘리고 뒤 블록 밀기(`TimeBlockService+Push`). 흔들어 되돌리기
- **블록 알림:** 메뉴 「블록 알림」(전체) + 블록별 체크 둘 다 켜져야 울림
- **키보드 위 막대 (`Shared/Components/KeyboardAccessoryBar.swift`, 2026-12-15):** 기본 `UIToolbar`는 키보드에 붙고 크기를 못 바꿔서 직접 만듦. `UIGlassEffect` 알약 높이 48, 키보드와 8pt, 양옆 16, 숫자는 파일 맨 위 `Layout`. [→][←] 회색 아이콘 … 「자세히」(기본 글자색) | 키보드 내리기(빈 곳 탭과 같음 → 저장). 들여쓰기 없는 곳(수집함)은 알약이 내용만큼 짧고 오른쪽에 붙음
- 투두 탭 키보드 위 흰 띠: 회색 배경 `.ignoresSafeArea()`(`638cf3c`)

### 2026-12-10 작업 (브랜치 `fix/bundle-move-ghost` → `feature/bundle-indent` → `feature/bundle-drag` → 2.4.0에 포함)

- **묶음 미루기 잔상 수정 (`72d4cf6`, 실기기 확인):** 묶음 내일하기·날짜 변경 뒤 할 일 줄이 남던 문제. `TodoListDiff.merged`가 최근 고친(30초)·노션 미연결 할 일은 다시 불러올 때 빠져도 남겨 둠 → 옮긴 할 일을 다시 불러오기 **전에** 목록에서 먼저 뺌(`TodoViewModel.removeFromListBeforeReload`, 할 일 하나 `moveToTomorrow`와 같은 순서). 되돌리기는 원래 날이 아닌 화면일 때만 먼저 뺌
- **들여쓰기로 묶기 (`200c89c`, 실기기 확인, 영어는 니나 나중에 확인):** 키보드 위 [→][←] (`Shared/Components/KeyboardIndentControls.swift`, `AutoFocusTextField.indentControls`). 「투두 추가」 중 → = 바로 위 안 끝난 할 일·묶음과 묶기, 이어 쓰는 할 일도 같은 묶음(빨리 쳐도 `indentAddTask`로 순서대로). 제목 고치는 중 → / ← = 제목 먼저 저장 후 묶기·빼기, 0.35초 뒤 옮겨진 줄에서 고치기 이어 감(키보드 잠깐 내려감). `TodoViewModel+Indent.swift`(`TodoIndentTarget`). 「새 투두」 안내 글자 번역 안 되던 것도 고침
- **타임블록 머물러 묶기 (`deba0b7`, 실기기 확인):** 블록을 끌다 다른 블록 안에 0.5초 → 테두리·진동 → 놓으면 대상 자리에 묶음 블록, 끌던 블록 삭제(`TimeBlockService.mergeBlocks`), 배너·흔들기 되돌림(`undoMerge` — 그날 묶음·블록 스냅샷 복원). 빨리 지나가면 예전처럼 겹침 → 제자리. 공용: `TodoBundle/DragDwellTracker.swift`, `TodoBundleService.merge/snapshots/restore`(`TodoBundleMergeTarget`)
- **혼자 있는 블록에 할 일 추가해 묶기 (`deba0b7`):** 일반 블록 편집 팝업 메모 아래 「＋ 할 일 추가」 → 고르거나 새로 쓰면 그 자리에서 묶음 블록(`addTodoToSingleBlock`·`addNewTodoToSingleBlock`, 블록 할 일이 투두 탭 다른 묶음에 있었으면 거기서 빠지고 새 묶음). 고치던 내용 먼저 저장(`applyPendingEdit`), 팝업은 `.id(+"#bundle")`로 새로 그림·추가 목록 펼친 채(`editorShowsBundleAdd`). 할 일 체크·추가·빼기 후 ✓ 진하게(`didChangeTodos`). 「할 일 추가」 목록에서 그날 다른 블록에 넣은 할 일은 아래·0.45(`placedTodoIds`)
- **투두 탭 끌어서 묶기는 폐기 (니나: 원래대로, 더 써 보고 아이디어 찾기):** SwiftUI `List` 줄의 `onDrop`은 iOS에서 불리지 않음 / 목록 위 놓기 판은 끌기가 놓지 않고 끝나면 남아 화면이 굳음 / 「옮기기」 모드 직접 끌기도 어색. 자세한 기록 V2-IDEAS 「투두 탭 끌어서 묶기·순서」
- **노션 할 일 아이콘 = DB 기본 템플릿 아이콘 (백엔드 `f679ad5`, 미리보기 확인, 실제 배포는 니나 터미널):** ✔️ 고정 제거. `lib/notion-default-template-icon.ts` — DB → 데이터 소스 → 기본 템플릿 → 아이콘 (이 두 읽기만 Notion-Version 2025-09-03), DB별 10분 기억, 실패하면 아이콘 없이. 이모지·외부 주소·노션 기본 아이콘(`https://www.notion.so/icons/이름_색.svg`로 넣음). 노션이 아이콘 거절(400)하면 아이콘 없이 다시 만듦. 응답 그대로(제2원칙). nock's 「To-do」 기본 템플릿 = 연회색 ○, 「My To-do」 = ✔️(그래서 예전과 같아 보임)
- **메모 링크:** 조사 후 보류 → V2-IDEAS
- **블록 시작~끝 잠금화면(Live Activity):** 2026-12-11~14 구현(위 섹션). **블록 메뉴에서 내일하기 등:** 기획만 (프로젝트 문서 `claude/bundle-easy-liveactivity-plan.md`)

### 노션 연결 끊김·다시 연결 (2026-12-08, 브랜치 `feature/bundle-move`, 실기기 확인 완료)

- **사건:** 2026-12-07 22:15 시뮬레이터에서 같은 워크스페이스를 다시 연결 → 노션이 폰 열쇠를 무효로 만듦(401 "API token is invalid"). 앱은 안내 없이 동기화만 멈췄고, 실패 기록은 앱을 켤 때 지워져 어제 만든 할 일·삭제·날짜 변경이 노션에 안 올라감. 다른 플래너(캡쳐용·영어)도 같은 이유로 끊겨 있었음
- **`Core/Notion/NotionConnectionHealth.swift`:** `APIClient`가 `/api/notion/` 401이면 `NotionAuthFailureNotice`(열쇠 문자열) → 그 열쇠를 쓰는 플래너 찾기 → 열쇠 새로 받기(`/api/auth/notion/refresh`) 1번(실행당) → 실패면 「끊김」 표시(UserDefaults `notionBrokenConnectionKeys`, 키 = 워크스페이스 연결 id 또는 "planner:"+id)
- **「다시 연결」:** 노션 로그인만 다시 → `upsertNotionWorkspaceConnection`으로 열쇠만 바꿈(할 일·리포트의 페이지 연결 그대로 — 「노션 연결 해제」는 연결을 지워서 중복이 생김). 다른 워크스페이스를 고르면 막음(그 워크스페이스를 쓰는 다른 플래너가 있으면 새 열쇠 저장). 연결 기록 없는 예전 플래너는 이때 워크스페이스 연결로 옮김
- **화면:** 투두 탭 맨 위 안내 줄 `NotionReconnectBanner`(끊긴 플래너가 있으면, 지금 플래너가 아니면 「'이름' 플래너의 노션 연결이 끊겼어요」), 설정 → 플래너 → 노션 설정 「노션 다시 연결」(+ 「연결 끊김」 표시·설명). 결과 안내 `notionReconnectResultAlert()`
- **SyncQueue:** 끊긴 플래너 기록은 보내지 않고 기다림(재시도 안 셈, 끊긴 것만 남으면 반복 안 함). **실패 기록을 앱 켤 때 지우지 않음**(`clearFailedItems` 삭제, 7일 뒤 `clearOldItems`). 다시 연결·열쇠 새로 받기 성공 → `recoverAfterReconnect`: failed → pending, 노션 페이지 없는 할 일 → 만들기(만들기 기록 있으면 건너뜀), `localModifiedAt > notionLastEditedTime + 1분`(최근 30일) → 업데이트 → 투두 탭 노션에서 다시 받기(`NotionAuthFailureNotice.didRestore`)
- 끊긴 동안 앱에서 지운 할 일은 기록이 이미 사라졌으면 다시 연결 후 받아오기로 **앱에 다시 생김** → 아래 「노션에서 지운 할 일」로 정리됨 (노션에서 먼저 지우고 다시 연결하는 게 순서였음)

### 노션에서 지운 할 일 정리 + 서버 수정 (2026-12-08, 백엔드 `26b9a58` 실제 배포 완료)

- **`Core/Notion/NotionDeletionCheck.swift`:** 날짜·수집함 받아오기 뒤, 노션 목록에 없던 할 일만 `POST /api/notion/todo/status`로 물어봄 → **trashed만** 앱에서 삭제(큐 정리·알림 취소·`TodoChangeNotice`). not_found(권한 문제일 수 있음)·오류는 그대로. 최근 1분 안에 고쳤거나 큐에 기록이 남은 할 일은 묻지 않음, active는 10분 동안 다시 안 물음. 「목록에 없으면 지움」(v1.0.7에서 뺀 방식)이 아니라 확인 후 지움
- **Processor:** 410 → `handleTodoNotFoundOnNotion`(앱에서 삭제)
- **백엔드 (모두 추가·구분만, 제2원칙):**
  - PATCH/DELETE `[pageId]`: 휴지통이면 410(고치기)·성공(지우기). 다른 단계(리포트 DB 조회 등)에서 먼저 오류가 나도 페이지를 직접 확인(`isPageTrashed`). 열쇠 거절 401 그대로. **노션 404는 예전처럼 500**(구버전 앱은 404면 로컬 할 일을 지움 — 권한 문제로 지워지지 않게)
  - POST(일반·수집함): 401만 그대로, 나머지 예전처럼 500
  - `POST /api/notion/todo/status` 새로: pageIds(최대 50) → active/trashed/not_found/error
  - **GET `/api/notion/todo` 시간대 버그 수정:** 노션 날짜 필터는 시간 있는 날짜를 UTC로 비교 → 한국 오전 0~9시 할 일(예: 07:00 = UTC 전날 22:00)이 받아오기에서 빠졌음(다른 기기·재설치·반복 중복 확인에서 누락). 앞뒤 하루 넓게 조회 후 한국 날짜로 다시 고름(하루 조회도 페이지네이션). `normalizeCacheDate`도 시간 있는 날짜를 한국 날짜로
- 휴지통 페이지 2개(`42885b47…`, 11/29 캡쳐용·영어 플래너)의 500 무한 재시도 해결 확인

### 묶음 날짜 옮기기 (2026-12-08, 브랜치 `feature/bundle-move`)

- 투두 탭 묶음 줄: 왼쪽 밀기 「날짜 변경·내일하기」(아이콘, 삭제 없음), 길게 누르기 메뉴에도. 다 완료한 묶음은 밀기 없음·메뉴 흐림. 날짜 창은 `TodoDateChangeSheet`
- **안 한 할 일만 옮김(니나 결정):** 완료가 없으면 묶음째(같은 묶음, `TodoBundleItem.day`만) / 완료가 있으면 나눔 — 원래 날 = 완료한 할 일(1개면 묶음 풀림 → 블록은 그 할 일 블록), 새 날 = 옮긴 할 일 묶음(2개 이상일 때, 이름·카테고리·고정 그대로, 1개면 할 일만)
- `TodoBundleService.moveIncompleteTodos`/`undoMove`, 옮기는 동안 `movingBundleIds`로 정리 검사(`cleanedTodos`)에서 뺌(할 일을 하나씩 옮기는 사이 알림 정리가 묶음을 읽어 풀어 버리는 것 방지). 할 일 날짜는 `TodoService.updateTodo` 평소 경로
- 되돌리기(흔들기·배너 「할 일 N개를 12월 10일로 옮겼어요.」): 새 날 묶음 삭제, 원래 묶음 같은 id로 되살림, 풀렸던 블록은 `TodoBundleNotice.didRestore` → `handleBundleRestored`로 다시 묶음 블록(같은 날 그 할 일의 다른 블록도 바뀔 수 있음 — 드묾, 그대로 둠)
- 타임블록: 묶음째 다른 날로 간 블록은 숨김 → 5분 뒤 삭제(`reconcileMovedBlocks`가 묶음 블록도 봄), 알림 끔(`syncBundleAlarm` 날짜 확인), 겹침 검사 제외. 통계: 일부만 완료한 묶음 블록은 0분(모두 완료여야 완료) → 안 한 것을 옮기면 남은 묶음이 모두 완료라 블록 시간 전체가 집중 시간 — 니나 「우선 그대로」

### 묶음 이름 제안·접힘 기억·타임블록 고르기 (2026-12-08, 브랜치 `feature/bundle-move`, 실기기 확인 완료)

백엔드 변경 없음 (iOS만, 기기 전용 저장).

- **묶음 이름 팝업 (`TodoBundle/TodoBundleNamePopup.swift`):** 이름 알림창(`.alert`)을 알림창 모양 팝업으로 바꿈 — iOS 알림창 안엔 알약을 못 넣어서. 입력칸 아래 가로 알약(누르면 입력칸에 채움, 고쳐 쓰고 저장). 바깥 탭으로 안 닫힘. 「묶기」·「이름 바꾸기」 공용(`bundleNamePrompt`·`confirmBundleName` 그대로). 색: 고른 알약 = 포인트 컬러 0.18 바탕 + 기본 글자, 「취소」 기본 글자색, 「묶기/저장」 포인트 컬러 굵게 (다른 창과 일관성은 나중에 한꺼번에 — V2-IDEAS)
- **이름 기록 (`TodoBundleNameHistory.swift`):** 직접 쓴 이름만 기록(비움·기본 이름 「첫 할 일 외 N개」 제외), UserDefaults `todoBundleNameHistory.v1`, 최대 20개(오래 안 쓴 것부터 삭제), 플래너 공통. 순서 = 많이 쓴 순 → 최근 순, 남는 자리 기본 이름, 알약 최대 7개. 처음 한 번 남은 묶음 이름으로 채움(`todoBundleNameHistorySeededV1`, `TodoBundleStore.fetchAll`)
- **기본 이름 7개 (니나 결정, 이 순서):** 아침 루틴 / 외출 / 책상에서 / 컴퓨터 잡무 / 자기 전 / 연락하기 / 점심시간 (en: Morning Routine / Heading Out / At My Desk / Computer Tasks / Before Bed / Get in Touch / Lunch Break)
- **접힘 기억 (`TodoBundleCollapseStore.swift`):** 접은 묶음 id를 UserDefaults `todoBundleCollapsedIds`에 저장 → 앱을 새로 켜도 접힌 그대로(예전엔 `@State`만이라 콜드스타트 때 모두 펼침). 저장은 `TodoView`의 `onChange(of: collapsedBundleIds)` 한 곳. 불러올 때 없는 묶음 id는 정리
- **묶음 블록 편집 팝업 「할 일 추가」 (`TimeBlockEditPopup`):** 펼쳐도 목록 높이가 안 늘어나(`fixedSize`) 새 줄이 스크롤 아래에 숨었음 → 높이를 줄 수 × 36pt(최대 260)로 직접 계산 + 펼치면 「할 일 추가」 줄을 맨 위로 스크롤. 묶음 할 일 체크·추가·빼기는 바로 저장이라 ✓가 안 진해지는 건 그대로 둠(니나: A ✓ 진하게 / B 안내 한 줄 둘 다 보류)
- **고르기 창 이미 넣은 줄:** 그날 블록에 넣은 묶음도 할 일처럼 아래로(안 넣은 할 일 → 넣은 묶음 → 넣은 할 일) + 블록 시간 합계 태그, 넣은 줄(할 일·묶음) 모두 연하게 0.45(다시 넣기는 가능). 합계 `TimeBlockService.placedMinutesByBundle`, 글자 규칙 `TimeBlockTodoOption.durationText`
- **영어 용어 통일 (`1f433fa`):** Todo·task → 문장 to-do(s) / 제목·버튼 To-Do(s), 노션 To-Do DB, 오류 신고 메일 제목 TodoReport. 예외: 일반 영어 「hard tasks」(리포트 코칭 2개), 묶음 기본 이름 「Computer Tasks」. 앱스토어 영어 설명·스크린샷은 제출 때
- **타임블록 할 일 고르기 (`TimeBlockTodoPickerPopup`):** 묶음에 든 할 일은 일반 목록에서 뺌 — 맨 위 묶음 줄로만(같은 할 일이 묶음 블록·혼자 블록에 겹치지 않게). ⚠️ 두 모드(일반/묶음 만들기)가 같은 할 일 id를 써서 `LazyVStack`이 예전 줄(원)을 남겼음 → `.id(isBundleMode)`로 모드 바뀌면 새로 그림

### 미완료 모아보기 (2026-12-07, 브랜치 `feature/overdue-today` ← `feature/future-recurring`, 무료)

백엔드 변경 없음 (iOS만). 독립 모듈 `Features/Overdue/` (수집함 코드 안 건드림 — 줄 모양은 따로 만듦).

- **진입:** 투두 탭 ⋯ 맨 아래 「미완료 모아보기」 → 시트. 오늘 화면에 「밀린 할 일 N개」 줄은 넣지 않음(심적 부담, 니나 결정)
- **대상 (`OverdueService`):** 오늘 전 날짜 + 미완료 + **반복 제외**(오늘 것과 2개가 됨) + 지금 플래너 + 숨긴 카테고리 제외. 이 기기에 있는 할 일만(검색과 같은 한계)
- **칸 (`OverdueAgeBucket`):** 최근 7일(헤더 없음, 펼침) / 7일 이전 / 30일 이전(접힘). 칸 안은 최근 날짜 위, 같은 날은 `listSortKey`
- **줄:** 완료 = 동그라미, 고르기 = 파란 네모(수집함과 같은 규칙). 오른쪽 밀기 오늘하기(full swipe), 왼쪽 밀기 삭제·날짜 변경, 길게 누르기 편집/오늘하기/날짜 변경/수집함으로 보내기/삭제, 제목 탭 편집. 완료 체크는 0.7초 보여 주고 사라짐 + 흔들어 되돌리기
- **고르기:** 「편집」 → 위에 고정 바(`safeAreaBar`) — 왼쪽 전체 선택·「N개 선택됨」, 하나라도 고르면 오른쪽에 알약 하나 안 아이콘 3개(오늘하기·완료·삭제). 전체 선택은 **펼친 칸만**(`visibleTodos`), 칸을 접으면 그 칸 선택 해제. 여러 개 오늘하기·완료는 되돌리기 한 번에(배너 「할 일 N개를 오늘로 옮겼어요.」). 여러 개 삭제는 확인 창만, 되돌리기 없음
- 저장은 전부 `TodoService.updateTodo`/`deleteTodo` 평소 경로 → 노션·알림·위젯·미룬 기록(`trackPostpone`) 같음. 실행 취소 배너 자리 `UndoBannerScope.overdue`
- 빈 화면: 전부 비면 「지난 할 일을 모두 완료하셨어요.」 / 최근 7일만 비면 맨 위 작은 줄 「최근 7일 할 일을 모두 완료하셨어요.」 + 「밀린 일 없이 가볍게 시작해 봐요!」
- **검토 중:** 여러 개 고르기에 내일하기·날짜 변경·수집함으로(⋯ 메뉴로 묶기 제안), 여러 개 삭제 되돌리기는 노션 미연동 플래너만(연동은 되돌리면 노션에 새 페이지 N개 — 노션에서 쓴 본문·속성 유실, 리포트 relation 14일·10개 한도로 일부 끊김, 생성 일시 바뀜, 노션 자동화 N번)

### 완료한 블록은 기록으로 남기기 (2026-12-07, `feature/overdue-today`)

- 할 일이 다른 날·수집함으로 가면 블록을 5분 뒤 지웠는데, 체크한 블록까지 지워져 그날 「집중한 시간」이 사라졌음(내일하기도 같음)
- `TimeBlockService.isKeptRecord`: 체크한 블록 중 **오늘·지난 날** 것은 안 지움(`reconcileMovedBlocks`에서 건너뜀). 그날 타임블록 화면에도 보이고(`fetchEntries`가 할 일을 id로 따로 찾음 — `clearStaleBlockCompletion`에는 안 넣음, 넣으면 체크가 풀림) 겹침 검사에서도 자리 차지(`isTodoOnBlockDay`). 미래 블록·체크 안 한 블록은 예전대로. 남은 블록의 체크를 풀면 보통 블록이 되어 5분 뒤 삭제

### 미래 반복 할 일 미리 만들기 (2026-12-07, 브랜치 `feature/future-recurring` ← `feature/timeblock-bundle`)

백엔드 변경 없음 (iOS만). 실기기 확인 완료(다음 날 중복 없음 확인 2026-12-08).

- **왜:** 반복 할 일은 그날에만 생겨서 전날 타임블록을 잡을 수 없었음
- **`RecurringTodoManager.createFutureOccurrence(seriesId:on:)`:** 미래 날짜 **하나만** 만듦. `lastMaterializedThrough`는 안 건드림 → 사이 날짜는 「예정」 그대로, 그날이 오면 `materialize`가 이미 있는 날로 건너뜀. 이미 있으면 그 할 일 반환. 저장은 `saveOccurrence`(같은 제목 할 일 연결 포함)
- ⚠️ `materializeAll(through:)`에 미래 날짜를 넘기면 사이 날짜가 전부 생김. 지금 밖에서 부르는 길은 전부 오늘까지라 안전장치(오늘로 줄이기)는 넣지 않음 — 문제 생기면 추가 (니나 결정)
- **투두 탭:** 「예정」 줄 탭 → 「이 반복 할 일을 미리 만들까요?」(취소 / 만들기). 창 닫힘(`dismissRecurringPreviewCreateAlert`)과 취소를 나눔 — 버튼 동작과 닫힘 순서가 정해져 있지 않아서
- **타임블록:** 미래 제안 블록 탭 → 확인 없이 할 일 만들고 블록 생성 (`createFutureBlock`). 예전 안내 창 삭제
- 달력 시트 예정 줄은 그대로(그 날짜로 이동)
- 문자열: 「이 반복 할 일을 미리 만들까요?」(Create This Repeating To-Do Early?), 「미리 만들면 지금 완료하거나 수정할 수 있어요.」, 「만들기」(Create) 추가. 옛 안내 3개 삭제

### 2.2.1 영어 사용자 대응 (2026-12-06, 브랜치 `release/2.2.1`)
- 목표: 영어 사용자가 다운받고 쓰는 데 걸림 없게
- **노션에 쓰는 글자도 앱 언어를 따름.** 기준은 `NotionContentLanguage` (`APIClient.swift`) = `Locale.current` 언어 코드가 ko면 "ko", 아니면 "en". 앱 날짜 표시(`AppDateFormat`)·설정 「언어」와 같은 기준. ⚠️ `Bundle.main.preferredLocalizations`로 바꾸지 말 것(처음에 그걸 썼다가 영어 앱인데 주간 제목이 한국어로 저장됨)
- 모든 서버 요청에 `X-Content-Language: ko|en` 헤더 (`APIClient.buildRequest`). 일간 리포트 제목·주간 리뷰 날짜·주간/월간 본문 소제목은 서버가 이 헤더로 만듦
- 주간·월간 제목은 앱이 만듦 (`ReportViewModel.notionTitle`): en `Weekly Report (Nov 30 - Dec 6)` / `Monthly Report (December 2026)`, ko는 예전 그대로. 일간 en은 `Mon, Dec 7 Daily Report`
- 기존 리포트는 제목이 아니라 날짜 속성으로 찾음(끝 날짜 있으면 기간 리포트) → 제목 언어가 바뀌어도 중복 생성 없음. 앱은 「리포트 유형」 속성을 안 채움
- 저장 때 로그 1줄: `노션 제목=… lang=… locale=… bundle=…` (`ReportViewModel.preparePendingSave`) — 언어 문제 추적용
- 영어 속성 이름 자동 연결 (`NotionPropDefaultNames`, `TodoPropsMappingAutoFill.swift`): Done, Date, Notes/Memo, Category, Daily Report, Daily Review/Review, Rating, Period Rate, important. 한국어 이름은 그대로 인식
- 「기간완료율」 속성 이름은 그대로 (니나 결정 2026-12-06). 영어 앱이 자동으로 만들 땐 `Period Rate`. 템플릿에도 같은 이름이어야 칸이 두 개로 안 생김(서버 add-property는 같은 이름이 있으면 그걸 씀)
- 영어로 바뀐 문구: 노션 저장 오류(`APIError`), 오류 신고·피드백 메일(`SupportMailKind`·`SupportMailView`), 위젯 미리보기 예시 할 일. 앱 화면 문구 871개는 원래 전부 번역돼 있었음
- 노션 템플릿(니나 적용): 주간/월간 뷰 필터는 이름에 「주간 OR Weekly」「월간 OR Monthly」, 완료율 안내 수식은 제목에 "Report" 있으면 영어 문구
- 서버만 미리 확인하는 법: 서버 폴더에서 `npx vercel`(`--prod` 없이) → Preview 주소 → Vercel Deployment Protection의 Vercel Authentication 잠깐 끄기 → 디버그 빌드 설정 → 개발자 옵션 → 백엔드 URL 적용. 끝나면 「프로덕션으로 초기화」·보호 다시 켜기

### 2.2.0 (2026-11-30~12-01, 브랜치 `release/2.2.0`)

백엔드 변경 없음 (iOS만). `fix/timeblock-card-text` → `fix/timeblock-fit-state`(← `fix/timeblock-fit-height`) → `fix/category-delete` 순서로 병합, 충돌 없음. 셋 다 실기기 확인 완료.

- **블록 카드 글자 맞춤 (`TimeBlockCardView`·`TimeBlockSuggestionCardView`):** 숫자 높이 기준(15·40·54pt 등) 없앰 → `ViewThatFits(in: .vertical)`로 들어가는 첫 모양: 메모 3→2→1줄 / 제목+길이 줄 / 제목 / 작은 제목 / 색만. 진행 중 표시는 가로로 「진행 중 · N분 남음」 → 「N분 남음」 → 전체 길이 빼기. 정렬은 메모가 실제로 보이면 위쪽, 아니면 세로 가운데(`TimeBlockCardMemoShownKey`, 0.25초 이동) — 니나 OK. 미리보기 `TimeBlockCardPreviews.swift`(DEBUG). 새 문구 「%@ 남음」
- **제안 블록 글자 (2026-12-02, `9dc4538`):** 제안 블록 제목 body → subheadline(진짜 블록과 같음), 반복 아이콘 caption·`baselineOffset` 없앰(줄 높이가 커서 진짜 블록보다 먼저 글자가 사라졌음), 작은 모양은 반복 아이콘 빼기, 점선 원 16/11pt(같은 크기면 더 커 보임), 원 자리 폭은 진짜 블록 체크 칸(20/14/12)과 같게. 두 카드 모두 「아주 작은 모양」(caption2, 원 12) 추가. 진짜 블록 체크 원 누르는 칸 최소 높이 22. 제안 블록이 조금 작고 흐려 보이는 건 니나 OK
- **하루 한눈에 보기:** 높이 계산이 날짜 바·탭 바를 두 번 빼던 버그(`ScrollGeometry.containerSize`는 이미 뺀 값), 최솟값 0.3. 상태 기억 `fitsDay`(`timeBlockFitsDay`) — 켜진 동안 일과 시간·플래너·화면 높이 바뀌면 다시 맞춤, 핀치·「기본 크기로」면 풀림
- **카테고리 편집 시트 「영구 삭제」:** 확인 창이 떴다 사라지고 시트가 닫히던 문제. 목록 화면과 시트가 같은 `showDeleteAlert`에 창을 붙여 iOS가 시트를 닫았음 → 목록 쪽 삭제·오프라인 창은 `isSheetPresented`일 때 안 띄움(`deleteAlertBinding`·`offlineAlertBinding`, `dismissDeleteAlert()`)
- **노션에서 지운 카테고리 → 앱에서도 삭제:** 남겨 두면 그 카테고리 할 일 push 때 노션이 옵션을 다시 만듦. `CategoryNotionSync.removeCategoriesDeletedInNotion` — 연결된 활성 카테고리만, 할 일은 미분류(`deleteCategory(removeNotionOption: false)`). 안전장치: 옵션 조회 실패·빈 목록이면 안 함, 연결 2개 이상이 전부 없으면 건너뜀, **앱에서 연결한 지 5분 안이면 건너뜀**(`recentlyLinkedAt`, 메모리) — 옵션 추가 직후 백엔드 캐시가 옛 목록을 줘서 방금 만든 카테고리를 지웠던 문제
- **리포트 날짜 영어 월 이름 줄임:** 리포트 탭 주간 기간 `dateTemplate = "yMMMd"`, 내보내기 헤더 `.month(.abbreviated)`
- **미룬 할 일 통계에 포함 (2026-12-02, 브랜치 `feature/postpone-stats` → `release/2.2.0`, 무료):** 플래너별 스위치 `PostponeStatsSetting`(UserDefaults `postponeStatsIncludedPlannerIds`, 기본 꺼짐) — 투두 탭 ⋯(통계 칸 따로)·설정 → 플래너 기본 칸 두 곳, 같은 값. 기록 `PostponeRecord`(Common/Models, 스키마 두 곳, 로컬 전용) = 미루기 전 날짜 1건. `TodoService.trackPostpone` → `PostponeStatsService.recordDateChange`: 새 날짜와 그 뒤 기록 삭제(되돌리기) + 뒤로 옮기면 원래 날 기록. 반복·수집함 제외. 기록은 스위치와 상관없이 늘 남김. 지운 할 일 기록은 앱 켤 때 `purgeOrphans`(실행 취소로 돌아오면 같이 살게). 읽을 때 지금 그날에 있는 할 일은 뺌. 반영: 투두 하루 카드·노션 완료율_앱(`TodoViewModel.totalCount`), 리포트(`ReportService.makeStatItems` → `ReportStatItem`, 완료율·한 달 한눈에·카테고리·가장 빛난 날·내보내기), 나의 패턴. 목록 줄 `ReportTodoEntry.postponedTodoId/postponedTo` — 흐리게 「12월 3일로 미룸」, 탭 → 지금 날짜(수집함이면 수집함). 위젯·끝낸 할 일 수·드디어 해낸 일은 그대로
- **블록 알림이 할 일 변경을 따라가게 (2026-12-02):** 투두 탭에서 미룬·완료·삭제한 할 일의 블록 알림이 그대로 울렸음(블록 알림은 타임블록 화면에서 바꿀 때만 맞췄음). `TodoService`가 수정·삭제·되살리기·반복 이후 삭제 뒤 `TodoChangeNotice.post`(`.todosDidChange`, 신호만) → `TimeBlockAlarmRefresher`가 그 할 일의 오늘 이후 블록 알림을 `resyncAlarms`. 앱 켤 때·다시 앞으로 올 때 `resyncAllUpcomingAlarms`(노션 pull 등 놓친 것). `sync` 규칙에 「할 일 날짜 = 블록 날짜」 추가 — 블록은 남기고 알림만 끔, 돌아오면 다시 걸림
- **안 하기로 / 나중에:** 앱 전용 카테고리(V2-IDEAS)
- **반복·루틴·달력 수정 (2026-12-03, `fix/routine-continuity` → `release/2.2.0`, 실기기 확인 완료):**
  - **루틴 한 줄로 잇기:** 「이후 모두」 주기 변경은 새 반복(새 id)을 만듦 → 리포트가 반복 id 단위라 두 줄이었음. `RecurringSeries.previousSeriesId`(새 칸, 로컬 전용, iCloud 백업 포함) + 루틴 스위치 이어받기(`adoptExistingTodoAsSeriesOrigin(_:continuing:)`). `RoutineStatsService`가 이어진 반복을 묶음(`RoutineChain`: 꺼진 반복 제외, 그날을 포함하는 반복의 규칙, 연속 기록 이어짐, 고리·50개 상한, 줄 순서는 첫 반복 기준). 이미 갈라진 두 줄은 그대로(이번 주·12월 지나면 사라짐) — 이어 붙이기 (나)는 「다음 할 일」
  - **중복 정리는 기간이 겹칠 때만 (`overlappingClusters`):** 매일 → 평일 → 매일이면 끝난 첫 매일과 새 매일이 같은 키라 새 반복이 꺼지고 이후 할 일이 안 생겼음. 이미 꺼진 반복은 종료일을 없애면 앞 반복이 다시 돎
  - **달력 목록 예정 줄:** 점은 `previewCategoryDots`(예정 포함), 목록은 진짜 할 일만이라 미래 날짜가 「할일 없음」이었음(2.0.0부터) → `previewOccurrences`를 흐린 예정 줄로 추가, 필터 적용, 누르면 그 날짜로
  - **지난 할 일 반복 주기 변경·해제 막기:** 「이후 모두」가 그 뒤 할 일을 지우고(완료 포함) 다시 만들며 노션과 어긋났음(니나 테스트: 앱에만 남은 수·목 → 노션 휴지통 페이지 500). 반복은 원래대로 두고 안내, 확인 뒤 다른 수정만 저장(`pendingPastRecurrenceKeptEdit`, 두 alert 겹침 방지). 지난 할 일에 반복을 새로 켜는 건 막지 않음(과거 할 일이 체크 안 된 채 만들어짐 — 기록은 안 지움)
  - **인라인 제목 → 「자세히」:** 반복 할 일은 제목을 먼저 저장하면 범위 선택 창과 편집 시트가 동시에 떠서 시트가 안 열리고 이후 편집이 막혔음(원래 버그) → 반복 할 일은 시트 저장 때 한 번에
  - 문자열: 「지난 할 일은 반복 주기를 바꿀 수 없어요」 / 「오늘 이후 할 일에서 바꿔 주세요.」 / 「반복 주기는 그대로 두고, 다른 수정만 저장할게요.」(en 포함)
- **타임트래커 1단계 되돌림 (2026-12-04):** 정할 것이 많고 시간이 오래 걸려 2.2.0에서 뺌. 병합 `cb11411`·밀기 색 `e7a7f21`을 git revert, `e60073e`(미룬 할 일 블록 정리)는 겹침 수정만 남기고 측정 부분 제거. 타임블록은 2.1.0과 같음(편집 팝업 예전 디자인, 일찍 끝내기 「지금으로 바꾸기 / 그대로 두기」 되살림). `FocusSessionItem`은 스키마에서 빠짐(2.2.0 미출시라 사용자 영향 없음). 되돌리기 전 상태는 **`feature/timetracker-v2`**(`30d3543`, GitHub에도 있음) — 다시 할 때 여기서 이어 감. 2.1.0 제출 상태는 `main`(`cbfb1c9`)
- **미룬 할 일의 블록 정리 (2026-12-03, `fix/timeblock-moved-blocks` → `release/2.2.0`):** 할 일을 다른 날·수집함으로 옮기면 블록은 숨겼다가 **5분 뒤 블록·알림 삭제**(`TimeBlockService.reconcileMovedBlocks`, 숨긴 시각은 메모리 `movedHiddenSince` — SwiftData 칸 추가 안 함). 5분 안에 되돌리면 블록도 돌아옴(그 자리를 새 블록이 차지했으면 새 블록 우선, 돌아온 블록 삭제). 앱 새로 켤 때는 바로 삭제(`deleteUntrackedNow`). 정리 시점: `todosDidChange`·포그라운드·타임블록 화면 로드(노션 변경 포함). 겹침 검사(`validate`)는 보이는 블록만 — 숨은 블록 때문에 「다른 블록과 시간이 겹쳐요」가 뜨던 버그. 5분인 이유: 흔들어 되돌리기는 시간 제한이 없어 1분이면 할 일만 돌아오는 경우가 생김. (측정 기록 삭제·「측정한 시간이 있어요」 확인 창은 타임트래커와 함께 2026-12-04 뺌)

### 리포트 개편·내보내기·루틴 (2.1.0 예정, 2026-11-28~29, 브랜치 `feature/report-revamp`)

백엔드 변경 없음 (iOS만). 기획: 프로젝트 문서 `claude/monthly-report-plan.md`, `claude/report-export-plan.md`, `claude/routine-plan.md`.

- **카드 배치:** `ReportCardID` + `ReportCardLayout`(fixedTop / movableDefault / hiddenByDefault / fixedBottom) + `ReportCardLayoutStore`(UserDefaults `reportCardOrder.weekly|monthly`, `reportCardHiddenOverrides.*` — 새 카드는 기본 앞 카드 뒤에 끼움). 리포트 맨 아래 「편집」 시트(`ReportCardEditSheet`, ≡ 손잡이 끌기 + 스위치). 예전 카드(요약·완료율·카테고리별 완료율 막대·집중한 시간·별점·하루 리뷰)는 월간에서 **꺼진 채 목록에 남김**. 이번 달 다짐은 고정 아님
- **월간 새 카드:** 이번 달 다짐(`Features/MonthlyPledge/`, 빈 곳 탭 저장 `.tapToDismissKeyboard()`) / 한 달 한눈에 보기(`MoodCalendarCard`, 완료율 고리가 첫 칸·기본, 별점 색은 accent를 흰/검 섞어 6단계, 스와이프 전환, 별점 이름 따라감) / 이달에 해낸 것(`MonthlyDoneCard`, 「모아보기 ›」 .large 시트, 가장 빛난 날 `pickBestDay`: 완료율 ≥80% 우선 → 할 일 3개 이상 → 별점 20일 이상 매긴 달만 별점 → 많이 끝낸 날, 드디어 해낸 일 = 2번 이상 미룬 뒤 완료) / 나의 패턴(`Features/Pattern/`, 요일·별점 높은/낮은 날 무료, 집중 시간대 Pro, 「○○ 지수 높은 날」 `RatingLabel.indexTitle`, 월별 요약 `MonthlyInsightSnapshot`) / 카테고리(`CategoryCard`, 완료율 | 시간 전환, 주간·월간 공통, 시간은 Pro)
- **루틴 (Pro):** 반복 설정 「루틴으로 기록」(`RoutineFlagService`, `RecurringSeries.isRoutine`) → 주간 「이번 주 루틴」(이름×요일 표) / 월간 「나의 루틴」(줄 탭 → 바로 아래 달력, 스와이프, 칭찬·응원 문장 `RoutineNotePicker`). 계산 `RoutineStatsService`(kept/missed/rest/pending/upcoming/off)
- **미룬 횟수:** `TodoItem.postponeCount`·`firstScheduledDate`·`lastPostponedFrom` — 날짜가 있는 할 일을 뒤로 옮길 때만 셈(수집함 기다린 시간은 안 셈)
- **리포트 내보내기 (`Features/ReportExport/`):** 리포트 맨 아래 단색 오렌지 「리포트 내보내기」 → 시트. 4:5(360×450 × scale 3 = 1080×1350) 이미지. 옆으로 넘기는 3장(`TabView .page` + 검정 계열 점): ① 한 장 하이라이트(무료, 월간 고리 달력 / 주간 요일 고리 + 카테고리 막대) ② 요약 리포트(Pro, 무료는 흐리게 + 자물쇠) ③ 곧 추가돼요(Pro 예고). 카드 오른쪽 아래 파란 체크 원으로 여러 장 한꺼번에 저장. 헤더 = 로고·투두x리포트·MONTHLY/WEEKLY | 기간(주간 「2026년 11월 4주」, ISO식 4일 규칙) + 「○월 ○일 기준」. 요약 리포트는 `ViewThatFits`로 「다음 주·달엔」 → 항목 줄(뒤부터) 순으로 뺌, **루틴은 절대 안 뺌**(최대 5개 + 「외 N개 · 전체 k/n일」). 「다음 주·달엔」 제안은 할 일·기록·완료율이 낮으면 그것부터. 한 줄 리뷰는 이미지 + 노션 리뷰 둘 다(`savePeriodReviewLocally`), 노션 저장(Pro)도 이 시트에서. 사진 저장 권한 `NSPhotoLibraryAddUsageDescription`. 데이터 `ReportSummary`/`ReportSummaryBuilder`
- **무료 화면:** 리포트 잠금 안내는 `ProLockedHint`(🔒 + 설명 + 「Pro ›」, 회색·검정) 하나로. 설정·메뉴의 「Pro 기능」 표시는 `ProBadge`(왕관) 그대로. 루틴·타임블록 흐린 예시는 실제 화면과 같은 배치(타임블록 예시도 `safeAreaBar` 주간 줄·레일·지금 점·노션 색). DEBUG 개발자 옵션 「무료로 보기」(`SubscriptionManager.debugForceFree`, 켜면 플래너 2개 이상일 때 다운그레이드 창이 뜸)
- **말투 (확정):** 앱 안내 해요체 / 리포트가 하는 말 반말 (아래 「로컬라이제이션 > 문체」)
- **버튼:** 앱 버튼 그라데이션 없음(FAB 포함 단색). 그라데이션은 타임블록 진행 중 블록·별점 아이콘에만
- **버그:** 계정 삭제 시 `TimeBlockItem` 안 지우던 것 수정 + `TimeBlockNotificationManager.cancelAll()`
- **안 하기로 / 다음 버전:** 다이어리 크기(A5/A4)·PDF·카드 골라 담기·디자인 고르기(예고만), 다짐 노션 저장(백엔드 필요, 제2원칙), 결과 알림 명사형(「저장 완료」) — 니나가 지금 문장 유지로 결정

### 별점 이름·리포트 정리 (2.1.0 예정, 2026-11-27~28, 브랜치 `feature/rating-label`)

백엔드 변경 없음 (iOS만). 리포트 내보내기(PDF·이미지) 구상 중에 보인 것들을 먼저 고침. 기획: 프로젝트 문서 `claude/report-export-plan.md`, 월간 개편은 `claude/monthly-report-plan.md`.

- **별점 이름 바꾸기 (무료, `854e188`):** `PlannerItem.ratingLabel`(플래너별, nil = 기본 「별점」, `Planner.ratingLabel`은 `PlannerService.setRatingLabel`로만 바꿈 — `update(from:)`에서 덮어쓰지 않음). 최대 5글자, 사용자가 쓴 그대로 표시(언어 무관), 기본만 번역(별점/Rating). 문구는 `Shared/Components/RatingLabel.swift` 한 곳(`title`/`averageTitle`「%@ 평균」/`emptyText`). 편집 `Features/RatingLabel/`(입력 칸 안 연한 예시 「예: 기분, 에너지, 집중력」, 「기본으로 되돌리기」). 진입: 설정 → 플래너 → 「별점」 줄 / 하루 리포트 카드 「별점」 글자 탭(첫 펼침 1회 popover, `hasSeenRatingLabelHint`). **노션 속성명 「별점」은 그대로.** 아이콘(⭐)은 그대로 — 아이콘·색 고르기는 보류
- **플래너 설정 (`02d3410`):** 이름·카테고리 관리·별점을 제목 없는 한 섹션으로. 노션 설정 섹션은 그대로. 「일과 시간」 줄은 넣지 않기로 함(니나 결정)
- **잠금 카드 깜빡임 (`a4879c4`):** 앱 시작·언어 전환 직후 구독 기록을 읽는 동안 `isPro`가 잠깐 false라 Pro 사용자에게 타임블록 잠금 카드가 깜빡였음. `SubscriptionManager.proDisplayState`(.pro/.free/.checking) — 확인 전에는 지난번 상태(`subscriptionLastKnownPro`)를 보여 주고 기억이 없으면 빈 화면. **화면 표시 전용, 기능 판단은 `isPro` 그대로.** 타임블록 본문·⋯ 메뉴, 리포트 집중 시간 칸·집중한 시간 카드에 적용
- **리포트 목록 날짜 (`fedfc83`):** `ReportTodoRow(showsDate:)` — 카테고리 목록은 항상, 완료율 막대 목록은 여러 날(월간)일 때만. 반복 할 일 구분용
- **카테고리별 완료율 (`b127171`):** 막대/원형 전환(제목 오른쪽 작은 아이콘 두 개, 기본 막대, `reportCategoryStatsStyle` 앱 전체). 원형 `Features/Report/CategoryRingGrid.swift`(한 줄 3개 왼쪽 정렬, 빈칸 비움, 링 탭 → 그 줄 바로 아래 목록·나머지 흐리게, 숫자는 `Layout`에 모음). 순서 = 카테고리 설정 순서(미분류 맨 뒤, 완료율 순 정렬 없앰). 기록 없는 카테고리도 회색 「–」(`CategoryStat.hasRecords`). **노션 저장용 통계는 예전 그대로**(기록 있는 것만·완료율 순, `ReportViewModel.notionCategoryStats`). 미분류 회색 `#8E8E93` → `#AEAEB2`(리포트·집중한 시간)
- **집중한 시간 (`b127171`·`af8a25f`):** 주간 시간표 아래 요일별 시간 사선(-35°)·연하게·단위(h·m) 9pt 보통 굵기(`footerDurationText`, 각도·높이 `footerLabelAngle`/`footerLabelHeight`). 카테고리 요약은 Grid로 시간 두 칸 오른쪽 정렬, 굵기 낮춤. 영어 시간은 `.narrow`(12h 9m), 「계획 %@」 영어 「Plan %@」
- **버그: 리포트 요일 (`b127171`):** `ReportService` 주간 요일이 「월~일」 고정 배열이라 한 주 시작 일요일이면 한 칸씩 밀리고 영어에서도 한국어였음 → 실제 날짜로 `.weekday(.abbreviated)`. 완료율·집중한 시간·별점 그래프가 같은 값을 씀

### 타임블록 제안 블록·메뉴 정리 (2.1.0 예정, 2026-11-26, 브랜치 `feature/timeblock-suggest`)

백엔드 변경 없음. 노션에 올라가는 것 없음. 실기기 테스트 완료.

- **제안 블록:** 시간(`scheduledTime`)이 있는 **반복 할 일**을 그 시각에 점선·흐린 블록으로 보여 줌(저장 안 함). 길이 = 블록 단위(스냅). `TimeBlockSuggestion`(모델) + `TimeBlockSuggestionCardView`(카드, 작은 모양은 진짜 블록처럼 caption) + `TimeBlockService.fetchSuggestions`(후보) + `TimeBlockViewModel.visibleSuggestions`(거르기)
- **후보:** 오늘·지난 날 = 그날 반복 할 일 중 미완료·그날 블록에 안 넣은 것. 미래 = 투두 탭과 같은 `previewOccurrences`(예정) 중 시간 있는 것
- **숨김 규칙 (화면에서 매번 계산 → 블록 단위 바꾸거나 블록 옮기면 바로 반영):** 일과 시간 밖 / 진짜 블록과 조금이라도 겹침 / 그 할 일을 이미 블록에 넣음 / **제안끼리 겹치면 앞의 것(시각 → 이름 순)만**
- **탭:** 오늘·지난 날 → `createBlock`으로 진짜 블록(알림은 새 블록 기본값, 추가라 실행 취소 대상 아님). 미래 → 안내 alert 「반복 할 일은 그날 만들어집니다.」 / 「그날이 되면 탭해서 블록으로 넣을 수 있습니다.」(투두 탭 예정 안내와 같은 제목, `cancel/confirmSuggestionPreviewInfo`)
- **⋯ 메뉴 순서:** 하루 한눈에 보기(기본 크기로) / 카테고리 색상 보기·**제안 블록 보기**(`timeBlockShowsSuggestions`, 기본 켜짐) / 블록 단위 ▸ · 일과 시간 / 새 블록 기본 알림 시작·종료. 블록 단위·일과 시간은 메뉴 라벨 둘째 `Text`로 지금 값을 작은 글씨로 표시 — **iOS 26 메뉴 안 `Picker(.menu)`는 지금 값을 안 보여 줌 → `Menu { Picker(.inline) } label: { Text; Text }`**
- **용어:** 「일과 시간」 영어 Day Hours → **Day Span** (한국어 그대로). 안 쓰게 된 키 「일과 시간 · %@」 삭제
- **안 하기로 함:** 블록 시작 시각을 할 일 시간에 넣기(니나 결정 — 할 일 시간은 타임블록 안 쓰는 사람용, 둘을 묶지 않음)
- **보류:** 블록 겹침 시 뒤 블록 시작 시각만 밀기(V2-IDEAS). 빈 칸 탭 블록은 원래대로 기본 60분(`defaultDurationMinutes`) — 제안 블록(블록 단위)과 길이가 다름, 그대로 둠

### 할 일 순서 바꾸기 (2.1.0 예정, 2026-11-26)

백엔드 변경 없음. 로컬 전용(노션에 안 올림 — 다른 기기·재설치 후엔 만든 순서).

- **조작:** ⋯ 「순서 바꾸기」 → 편집 모드(`environment(\.editMode)`) 줄 오른쪽 손잡이로 끌기 → 오른쪽 위 「완료」. 이 동안 체크·제목 고치기·길게 누르기 메뉴·스와이프·FAB 꺼짐, 다른 탭 가면 자동 종료. `onMove`는 순서 바꾸기 중에만(평소 켜 두면 길게 누르기 메뉴와 부딪힘 — A안 「길게 눌러 끌기」는 실기기에서 메뉴/끌기가 누르는 속도에 따라 갈려 폐기)
- **저장:** `TodoItem.manualSortOrder: Double?`(새 칸). 값은 「만든 시각(기준일부터 초)」과 같은 척도 → 안 바꾼 할 일과 섞여도 맞고 백필 불필요. `Todo.listSortKey` = manualSortOrder ?? 만든 시각. 옮긴 1개만 위아래 이웃 가운데 값(끝이면 ±60) — `TodoViewModel.moveTodos`, `TodoService.setManualSortOrder`. `update(from:)`은 덮어쓰지 않음
- **규칙:** 고정·일반 묶음 안에서만, 완료는 `moveDisabled`. 묶음 밖으로 끌면 그 묶음 맨 앞/뒤. 위젯(`WidgetStoreReader`)도 같은 키로 정렬
- **위젯 빈 화면 사건:** 새 칸 추가 후 위젯(읽기 전용)이 앱보다 먼저 저장소를 열면 실패 → `static let container`가 실패를 기억해 계속 「첫 번째 할 일을…」·플래너 이름 없음. `cachedContainer`로 성공만 기억하게 수정. **SwiftData 모델에 칸을 추가할 때마다 주의**

### FAB·위젯 (2.1.0 예정, 2026-11-26)

- **FAB:** 단색 accent 원 + `.glassEffect(.regular.interactive(), in: .circle)`. 크기 같게 padding 7. (2.1.0 개발 중 그라데이션을 넣었다가 2026-11-29 앱 버튼 그라데이션 전부 제거)
- **위젯 완료 원:** 앱과 같게 노크 오렌지 0.55 (Medium·Large). 리포트 그래프 탭 목록(`ReportTodoRow`) 완료 체크도 accent 0.55
- **폐기:** 리포트 막대 그래프 그라데이션(시험 후 되돌림)

### 실행 취소 (2.1.0 예정, 2026-11-26, 브랜치 `feature/undo`, 실기기 테스트 완료)

백엔드 변경 없음 (iOS만). 원칙은 아래 「알려진 패턴 / 삭제·되돌리기 원칙」.

- **모듈:** `Features/Undo/` — `AppUndoCenter`(직전 작업 **1개만**, 다음 작업·플래너 전환·앱 종료 전까지 유지. 흔들기 확인 창 + 배너), `ShakeDetector`(UIWindow `motionEnded` 메서드 교환, 원래 구현 호출), `UndoRecord`, `UndoBanner`/`UndoBannerScope`(.todo/.inbox/.timeBlock), `UndoBannerView`(유리 캡슐, 4초, 아래로 쓸면 닫힘), `.undoBannerHost(scope:)`. 기능은 `register(actionName:bannerMessage:bannerScope:undo:)`만 부르고 되돌리는 방법은 자기 서비스 함수로 넘긴다
- **입력 중 흔들기:** 시스템 「입력 실행 취소」 창이 뜨며 포커스가 빠져 쓰던 글이 자동 저장됨 — 위험하지 않아 그대로 두기로 함(니나 결정). 오프라인 삭제→되돌리기 시 노션에서 사라졌다 다시 생기는 것도 A안 정상 동작, 큐 취소 방식은 필요할 때
- **흔들기:** 시스템 `UndoManager`는 SwiftUI에 첫 응답자가 없어 반응 안 함(실기기 확인) → `ShakeDetector`가 `.appDeviceDidShake` 알림 → `MainTabView.onReceive` → `handleShake()`가 맨 위 화면에 UIAlertController — 제목 한 줄 「'할 일 이름' 삭제를 되돌릴까요?」(이후 반복 삭제 / 블록 삭제 / 날짜를 원래대로 / 위치를 원래대로), 버튼 「취소 / 되돌리기」(`register(confirmTitle:)`). 설정 「흔들어서 실행 취소」(`UIAccessibility.isShakeToUndoEnabled`) 따름, 글자 입력 중이면 시스템 「입력 실행 취소」에 양보
- **연결:** 탭 바꾸면 배너만 닫힘, 플래너 바꾸면 기록 비움(`clear`), 다른 플래너 기록은 실행 안 함
- **삭제 복원 (A안):** `TodoService.restoreDeletedTodo` — 같은 id로 다시 넣고 노션 연결을 끊어 **새 페이지**로 create(날짜 없으면 createInbox). 원래 create가 큐에 남아 있으면(`hasPendingCreate`) 새로 만들지 않음(그 큐가 끝나면 페이지가 붙음). 노션 휴지통에 옛 페이지가 남는 건 의도
- **배너 + 흔들기 (확인 없이 바로 삭제):** 투두 탭 일반 할 일 스와이프·메뉴 삭제(확인 창 `showSingleDeleteAlert` 삭제), 수집함 스와이프·메뉴 삭제(`deleteWithUndo`), 타임블록 「블록만 삭제」·「할 일까지 삭제/이 할 일만 삭제」(`restoreBlocks`, `TimeBlockService.restoreDeletedTodo` — 할 일 먼저, 블록은 같은 id·완료·알림 그대로, 겹치면 건너뜀)
- **반복 할 일 삭제 (고르는 창 뒤, 배너 + 흔들기):** 「이 항목만」·「이후 모두」 둘 다. 이후 모두는 `RecurringTodoManager.capSnapshot`(끝 날짜·활성·지워질 할 일) → `restoreCap`, 타임블록은 그 할 일들 블록도 (`restoreSeriesDelete`)
- **흔들기만:** 타임블록 크기 조절·이동(「'이름' 블록 시간을 원래대로 되돌릴까요?」), 편집 화면 확인 후 삭제, 내일하기, 수집함으로 보내기(일반), 수집함 오늘하기·위로 올리기·지금 보기로
- **되돌리지 않음:** 반복 할 일 수집함으로 보내기(반복 해제), 여러 개 선택 삭제, 완료·고정·추가

### 타임블록 (v2.0.0, 2026-11-25)

백엔드 변경 없음 (iOS만). **Pro 전용**, 탭 이름 「타임블록」(아이콘 `clock`, 투두와 리포트 사이). 코드·키 이름은 `timeline`/`TimeBlock` 그대로(탭 enum `.timeline`, `timelineReselectToken`). 처음 이름은 「타임라인」이었다가 출시 전 「타임블록」으로 바꿈.

- **저장:** `Common/Models/TimeBlockItem.swift` — 로컬 전용(노션 X). `plannerId`·`todoId`·`day`(0시)·`startMinute`/`endMinute`·`alarmEnabled`(기본 true)·`endAlarmEnabled`(기본 true). 할 일과는 `todoId`로만 연결. 스키마는 `AppGroupStore`·`PersistenceController` 두 곳. 플래너 삭제 시 블록·알림도 삭제
- **모듈:** `Features/TimeBlock/` 독립. 할 일 읽기·완료·생성은 `TodoService.shared`만 호출 → 노션 동기화·알림·위젯 경로가 투두 탭과 같음
- **블록 정리:** 할 일이 다른 날로 가면 숨김, 할 일이 삭제되면 블록·알림 삭제(`fetchEntries`)
- **크기 손잡이:** 잡는 영역 40×26 유지(줄이기는 니나가 거절), 시작 거리 4→10pt (2026-11-26, 스크롤 중 실수로 크기가 바뀌던 문제)
- **조작:** 빈 칸 탭 → 할 일 고르기 **팝업**(안 넣은 할 일 먼저, 넣은 할 일은 아래에 시간 태그, 새 할 일 입력). 블록 탭 → 편집 팝업(✕ / 제목 / ✓ 저장 — 바뀐 게 있을 때만 포인트 컬러, 시작·종료 시각, 「알림」 시작☐ 종료☐, 블록 삭제). 오른쪽 아래 모서리 손잡이 → 길이. 길게 누른 뒤 드래그 → 이동(겹치면 원위치+진동). 완료는 제목 앞 체크 원
- **규칙:** 겹침 금지. 한 할 일을 여러 블록에 넣을 수 있음(블록마다 완료, 그날 블록을 다 체크하면 할 일 완료). 스냅 15/30/60분(⋯, 기본 30). 이어지는 블록 사이 1pt 틈(`TimeBlockLayout.blockGap`, 시각 계산은 그대로)
- **일과 시간 (`TimeBlockDayRange`):** 플래너별, 기본 06~24시, 1시간 단위, 다음 날 새벽까지. ⋯ 「일과 시간」(아래 작은 글씨 06–24, 2.1.0부터) → `TimeBlockDayRangePopup`. 영어 「Day Span」. 범위 밖 블록은 아래 작은 안내
- **확대·축소:** 핀치(`MagnifyGesture`), 1분 0.4~2.2pt(기본 1.1), `timeBlockPointsPerMinute` 저장. ⋯ 「하루 한눈에 보기」/「기본 크기로」. 핀치·드래그가 취소되면 상태가 남아 스크롤이 막혔음 → `@GestureState isPinching`, `cancelBlockDrags()`
- **블록 카드 (`TimeBlockCardView`):** `.frame(minHeight: 0)` 필수(30~40분 블록 내용이 넘쳐 틈을 덮었음). 40pt 미만 한 줄. 둘째 줄 소요 시간(진행 중이면 캡슐 + 전체 길이), 남는 높이에 메모 최대 3줄(탭 → 팝업 메모 칸 포커스, 블록 안에서는 입력 안 함)
- **편집 팝업 (B안, `TimeBlockEditPopup`):** 이름 TextField, `TimeBlockTimePill` [종 | 시각] — 시각 탭 → 아래 휠(높이 자르면 숨은 윗부분이 터치를 가로채 시각이 바뀜 → 자르지 말 것), 밖 탭하면 휠 닫힘. 카테고리 칩, 메모, 맨 아래 작은 「삭제」 → `confirmationDialog`(iOS 26은 말풍선이라 취소 버튼 없음·글자 크기 못 바꿈 — 니나 OK). 블록만 / 할 일까지(`TimeBlockTodoDeleteScope` .single / .allFuture → `TimeBlockService.deleteTodo`: 할 일 블록 전부 삭제 + `TodoService.deleteTodo` 또는 `capSeriesEndDate`)
- **일찍 끝내기:** 진행 중 블록 완료 체크 → 「지금으로 바꾸기 / 그대로 두기」. `finishBlockEarly`, 원래 종료는 `TimeBlockItem.plannedEndMinute`(체크 해제 시 복원). 리포트 「계획」도 줄어든 길이 — 계획만큼 못 한 게 아니라서 니나 결정으로 그대로
- **할 일 고르기 팝업:** 넣은 할 일은 블록 시간 합계(`placedTotalText`). 할 일 설정 시각은 표시 안 함(니나 결정)
- **위쪽:** 작은 날짜 + 큰 제목(오늘/어제/내일/요일) + 「오늘」 태그 + ‹ › + 주간 7칸. 주간 줄은 **가로 페이징 ScrollView**(앞뒤 520주, `scrollPosition(id:)`, 손으로 넘겨 멈췄을 때만 날짜 이동 — `onScrollPhaseChange` interacting/decelerating→idle). 경계는 `.scrollEdgeEffectStyle(.hard)`(타임블록만, 투두·리포트는 soft)
- **날짜 이동:** 화면 가장자리 스와이프(투두·리포트와 같은 `edgeSwipeNavigation`), 본문은 `DaySlide` 슬라이드(아래 「날짜 슬라이드」)
- **색:** 기본 흰 블록. ⋯ 「카테고리 색상 보기」 켜면 연한 카테고리 틴트, 진행 중 블록은 카테고리 색(없으면 포인트 컬러) 그라데이션
- **레일·지금:** 세로 레일(연한 포인트 컬러) + 블록 시작 시각에 빈 원. 진행 중 블록의 점은 시작 자리에서 빠지고 **지금 점**이 되어 시각을 따라 내려감(안쪽 9pt + 테두리 8pt). 블록이 끝나면 다시 빈 원. 진행 중 블록이 없으면 작은 지금 점(8pt). 가로 시각선·시각 글씨 없음. 지금 점은 숨쉬기(`TimeBlockNowDot`, `phaseAnimator` 2초 — 진한 점 0.85↔1.25배 + 테두리 1↔1.6배·옅어짐. 테두리만 움직이면 눈에 안 띔. 동작 줄이기면 정지)
- **알림:** `TimeBlockNotificationManager` — 시작(`timeblock-<id>`), 종료(`timeblock-end-<id>`). **블록별 체크만** 따른다. ⋯ 「새 블록 기본 알림」 시작·종료는 새 블록 기본값(예전 전체 토글 → `migrateAlarmFlagsIfNeeded` 1회, 키 `timeBlockAlarmFlagsMigratedV1`). 할 일 자체 알림과 같은 시각이면 시작 알림 생략. 꺼진 쪽은 알약 안 종에 사선
- **무료:** 예시 블록 흐리게 + 잠금 카드 「Pro 시작하기」→ `PaywallView`
- **시작 화면:** 설정 「시작 화면」 투두/타임블록(`launchTab`). Pro 아니면 투두로
- **리포트:** 요약 카드 「연속 달성」 자리에 「집중 시간」(Pro, 아니면 자물쇠, `11h48m` — 단위는 작게). 「집중한 시간」 카드(주간 시간표 / 월간 주별 막대 + 카테고리별 완료/계획 시간). 스트릭 계산은 끔(`let streak = 0`). 하루 리포트 카드에도 그날 집중 시간(`TimeBlockService.completedMinutes(on:)`, Pro·기록 있을 때만)
- **리포트 카드 순서 (2026-11-25):** 요약 → 완료율 → 카테고리별 완료율 → 집중한 시간 → 별점 → 하루 리뷰 → 노션 저장. 「달성률」은 모두 「완료율」로 통일

### 카테고리 꾸미기 (v2.0.0, 2026-11-25)

백엔드 변경 없음. 무료.

- **아이콘:** `CategoryIconPagePicker` — 분야별 페이지(`CategoryIconGroup`) 가로 넘김 + 점, 채움/라인 세그먼트(`CategoryIconName`, 카테고리마다 저장된 이름으로 판단), 영어 검색(`SFSymbolCatalog.swift` + `SFSymbolCatalog.json` 4159개, Mac CoreGlyphs에서 추출). 새 카테고리는 이름으로 아이콘 추정(`CategoryIconGuesser`, 가장 긴 낱말 일치. 노션에서 가져올 때도)
- **색 세트:** `CategoryColorSet` 노션 · 클래식(구 「기본」, iOS 시스템 색) · 모던 · 파스텔 · 커스텀, 세트마다 12색. 플래너당 1세트 `PlannerItem.categoryPaletteSetId`(새 플래너 `notion`, 예전 `basic`·모르는 값은 `migrateCategoryColorSetDefaultIfNeeded` 1회 `notion`, 키 `categoryColorSetDefaultMigratedV1`). 다른 세트 색을 고르고 저장 → 450ms 뒤 「이 플래너 카테고리 색을 모두 이 세트로 바꿀까요?」(바꾸기 / 이 카테고리만, `recolorCategories` 같은 순번 매핑)
- **커스텀:** `CategoryCustomColorStore`(앱 공통, `categoryCustomColors`, 최대 11). 맨 끝 「＋」 → `CategoryColorPickerSheet`(UIKit `UIColorPickerViewController` — SwiftUI `ColorPicker`는 닫힘 신호가 없음). 고르는 동안 첫 칸 점선 미리보기, 닫을 때 1개 저장, 카테고리 색은 안 바뀜. 「편집」 → ⊖ 빼기. **Form/List 안 `contextMenu`는 줄 전체에 하나만 붙어 엉뚱한 칩이 빠짐 → 쓰지 말 것.** 세트에 없는 현재 색은 커스텀 첫 칸 임시 표시·저장 시 추가, 이번 편집에서 뺀 색(`removedCustomHexes`)은 제외

### 반복 할 일 보존·중복 (v2.0.0, 2026-11-24)

- **원인:** `RecurringSeries`는 기기 전용이라 앱 삭제·재설치 시 규칙이 사라져 「반복 안 함」. 또 예전엔 미래 날짜를 넘겨 보면 발생분을 미리 만들어 노션에도 올라감 → 재설치·복원 때 시리즈가 2개가 되어 날마다 2개씩
- **iCloud 백업:** `RecurringSeriesBackupStore`(NSUbiquitousKeyValueStore, 키 `recurringSeriesBackup.v1`) — 노션 플래너 시리즈만, `notionTodoDBId`로 플래너 매칭, 카테고리는 노션 옵션 id → 이름 순. 재설치 시 `restoreMissing()`. iCloud가 늦게 내려오면 `didChangeExternallyNotification`에서 다시 materialize. entitlements에 iCloud 키값 저장 추가
- **중복 정리:** `mergeDuplicateSeries()` — 같은 플래너·제목·규칙이면 가장 먼저 만든 것만 남기고 나머지 비활성, 할 일을 옮기고 같은 날 겹치는 건 삭제. 발생분 만들기 전 같은 제목·같은 날 할 일이 있으면 그걸 채택(`adoptUnlinkedTodo`). 선택된 노션 플래너는 만들기 전에 해당 범위를 노션에서 먼저 받음
- **미래 날짜:** 진짜 할 일은 **오늘까지만** 생성. 미래는 「예정」 미리보기(`RecurringOccurrencePreview`, 점선 원·흐린 글자·순환 화살표, 탭하면 안내 alert만)
- **아이콘:** 반복 할 일 제목 끝에 `arrow.triangle.2.circlepath`(footnote, tertiaryLabel, baselineOffset 1)
- **참고:** 2026-11-24 이전 빌드가 미리 만든 12월 초까지의 할 일은 진짜 할 일로 남아 있음(정상)

### 날짜 슬라이드 (v2.0.0)

- `Shared/Components/DaySlide.swift` + `DaySlideModifier.swift`. 날짜·기간이 바뀌면 본문이 방향대로 48pt 옆에서 밀려 들어옴
- 투두: 하루 리포트 카드 Section + **할 일 줄마다 직접**(Section에 붙이면 ForEach 줄까지 안 닿음). 신호는 `TodoViewModel.selectedDate` didSet에서(목록이 캐시된 다른 날 할 일을 바로 보여 주므로). 날짜 바뀐 직후 0.3초는 목록 페이드 `.animation` 끔. 카테고리 칩·날짜 줄은 고정
- 타임블록: `entriesDay`(불러온 날짜) 바뀔 때 본문 전체(시간 눈금 포함). 리포트: `loadedPeriodOffset` 바뀔 때 본문

### 탭·설정 (v2.0.0)

- 탭 다시 탭 → 현재로: 투두 오늘+맨 위, 타임블록 오늘+지금, 리포트 이번 기간, 설정 첫 화면 (`MainTabCoordinator.select`, reselect 토큰)
- 설정 「연속 달성 기준」 삭제, 「포인트 컬러」 추가(`AppTheme.accentHex`, 12색 + 직접 고르기). 달력 두 곳·탭바가 따라감. 페이월·위젯은 오렌지 고정
- 카테고리 새로 만들 때·노션에서 가져올 때 아이콘 무작위(플래너 안에서 겹치지 않게)
- 페이월 Pro 목록: 타임블록(맨 위), 집중한 시간 리포트 추가, 집중 타이머·노션 프로젝트 DB 연동은 예정. 무료 칩에 포인트 컬러 설정

### 인박스 진행 (2026-09-11)
- **완료:** `TodoItem`/`Todo.date` 옵셔널화 + 위젯 Predicate(`ed99bdf`·`aeed0c4`). 백엔드 `GET/POST /api/notion/todo/inbox` 배포(`todoreport-backend` `486bbce`). 편집 화면 「날짜 제거」→ 노션 date 속성 비움(`bb4992d` SyncQueue·AnyEncodable + 백엔드 PATCH). `+`에서 날짜 없이 저장 → 인박스 생성 UI 연결(`f6de244`, POST `/api/notion/todo/inbox`)
- **완료 (목록 UI, 2026-09-11):** 투두 탭 tray 시트 `InboxView` — 지금/미뤄둠/완료됨 세그먼트, 날짜 버킷 4단계(최근·7일 이전·30일 이전·그 이전), 미뤄둠 만료 시 최근 취급 복귀, 스와이프·버킷 헤더 스타일, 툴바 뱃지 잘림 수정
- **근본 원인 해결:** 날짜 제거가 로컬만 반영되던 문제 — 백엔드 PATCH 인코더 · `SyncQueueManager`(update payload `date: null`) · `NotionAPIClient.AnyEncodable`(NSNull) 3곳
- **되돌림(폐기):** FAB 롱프레스 / 시스템 alert 방식 인박스 빠른입력 UI. 투두 탭 우상단 tray·ellipsis에 `.buttonStyle(.glass)` / `ToolbarSpacer` 분리 시도 → Liquid Glass 캡슐이 어색해 롤백(기본 툴바 스타일 유지, 뱃지만 프레임 안 수납으로 잘림 수정)
- **완료 (위젯·삭제 부활, `a21adc8`):** DELETE에 `plannerId`를 넘겨 GET 캐시 무효화 scope를 맞추고, 위젯은 `#Predicate` `flatMap` 대신 Swift 날짜 필터로 인박스(`date == nil`)를 제외 — 삭제된 투두·인박스 항목이 pull/위젯에 되살아나지 않도록 수정

### 인박스·투두 행 정리 (2026-09-12)
- **행 여백 통일 (9pt 고정):** 투두탭 `TodoRow`·인박스 `InboxTodoRow` 모두 `listRowInsets` top/bottom 3 + `.padding(.vertical, 6)` → 한 쪽 9pt. 인박스 List 구분선 제거(`.listRowSeparator(.hidden)`). 커밋 `21209eb`
- **인박스 뱃지–트레이 아이콘 겹침:** 근본 원인 미확정(iOS 26 툴바 히트 영역 추정). `frame(width: 44, height: 36)` + overlay `offset(x: 1, y: -1)`만 조정. 근본 수정은 후속. 커밋 `21209eb`
- **「위로 올리기」(구 「최신으로 올리기」):** 지금 탭 컨텍스트 메뉴. 최신 버킷에서도 사용 가능(제한 해제). `bumpToRecent` — `snoozedUntil = now - 1초`. 커밋 `9534055` · 문구 `062e754`
- **투두탭 「내일하기」(구 「내일로」):** 스와이프·컨텍스트 메뉴. 커밋 `062e754`
- **투두탭 「인박스로 보내기」:** 컨텍스트 메뉴만(`sendToInbox`). 날짜·알림 제거, 인박스 최근 구역으로. 일반 할일은 바로 보냄. **반복 할일(v1.16):** 이 할일만 보내기 / 이후 반복 모두 해제하고 보내기. 커밋 `b55a6d3` · `d7d13df`
- **신규 인박스 문자열 영어 번역** (`Localizable.xcstrings`). 커밋 `062e754`
- **위젯 숨긴 카테고리:** `WidgetStoreReader.loadTodaySnapshot()`이 plannerId로 `CategoryItem`을 조회해 `isHidden` 할일을 목록·완료율에서 제외. 앱 `excludingHiddenCategoryTodos`와 동일 의미. 커밋 `41c5081`

### 할일 검색 (2026-09-12, 하루 리뷰 2026-09-18)
- **완료:** iOS 26 `Tab(role: .search)` 검색 탭. `Features/Search/` 독립 모듈. 로컬 SwiftData만 (전 플래너·완료 포함, Notion API 없음)
- **검색 대상:** 할일 `title`/`memo` + 하루 리뷰 `DailyReportItem.review` (`endDate == nil`만 — 주간/월간 저장 기록 제외). 결과 타입 `SearchResultItem` (`.todo` / `.review`), 날짜 내림차순
- 결과 탭: `plannerId`가 다르면 `PlannerService.selectPlanner` 후 이동. 할일 날짜 있으면 `MainTabCoordinator.openTodo(on:highlightTodoId:)` → 투두 탭 해당 날짜 + 스크롤·하이라이트. 인박스(`date == nil`)면 `openInbox(highlightTodoId:)` → 투두 탭 + 인박스 시트 + 세그먼트/버킷 펼침·`loadMore` 후 스크롤·하이라이트. **리뷰**면 `openTodo(on:expandDailyReport: true)` → 해당 날짜 + `DailyReportCard` 자동 펼침 (`expandDailyReportToken`)
- 안내: 「노션에 연결된 할일은 이 기기에 동기화된 기간만 검색됩니다.」 빈 상태: 「제목, 메모, 하루 리뷰에서 찾습니다.」
- **다음 세션:** 음성인식 입력 등 (아래 「다음 할 일」)

### 투두탭 필터·위젯·알림 (2026-09-18)

백엔드 변경 없음 (iOS만).

- **위젯 자정 전환 (`c8fc2e5`):** `getTimeline`이 오늘 엔트리 + 내일 00:00 엔트리(해당 날짜 스냅샷)를 미리 넣음. iOS가 자정에 위젯을 다시 호출하지 않아도 날짜가 바뀜. `WidgetStoreReader.loadTodaySnapshot(for:)`가 기준 날짜를 받음.
- **알림 subtitle (`95c9b5b`):** 당시 리마인더에 예정 시각. **2026-09-23에 body 규칙으로 교체** (아래 「할 일 알림」).
- **카테고리 필터 (`57e73c6`):** 칩 탭 = 단일선택. 맨 앞 필터 아이콘 메뉴 = 전체/카테고리/미분류 다중선택. 2개 이상은 Pro (`showCategoryFilterPaywall`). 미분류 id는 `TodoViewModel.uncategorizedFilterId`. 새 할일 자동 카테고리는 필터가 실제 카테고리 1개일 때만. **2026-09-21:** 칩 탭은 peek로 바뀜 (아래 「카테고리 필터 peek 재설계」).
- **카테고리 칩 아이콘 보기:** ⋯ 「카테고리 아이콘으로 보기」(`todoShowCategoryChipIcon`, 기본 꺼짐). 켜면 칩이 이름 대신 `category.icon`(미분류는 `tag.slash`). VoiceOver는 이름 유지. 필터 아이콘·달력 범례는 대상 아님.
- **정리 (`d1bd9f8`):** 미사용 「전체 칩 색상」(`AllChipColorStore` + 카테고리 관리 UI) 제거.

### 할 일 알림 (2026-09-23)

백엔드 변경 없음 (iOS만). 커밋 `9da5043` · `e8f19e4` · `7d1fa1a`.

- **문구:** 제목은 할 일 이름. body는 `TodoNotificationManager.scheduleTimeText`. 울리는 날(`fireDate`)과 예정일의 날짜 차이로 「오늘 / 내일 / 모레 + 시각」. `Date.now`와 비교하지 않는다. 차이가 그 밖이면 `M월 d일 (요일) 시각`. 메모는 넣지 않는다.
- **취소:** `alarmOffset == nil`이면 기존 알림을 취소한다. `scheduledTime == nil`이면 기존 알림은 유지한다.
- **직접 입력:** 메뉴 「직접 입력」. 행의 「없음」/「완료」. 숫자 키패드 1~999, 단위 휠(분·시간·일·주·개월). 프리셋이 아닌 값은 메뉴에 표시된다. 다시 열면 저장된 값에서 시작한다.
- **앱 사용 중 배너:** `AppNotificationDelegate.willPresent`가 할 일 알림(identifier = `todo.id`)도 `.banner` · `.sound` · `.list`로 표시한다. 리포트 리마인더(`report-save-reminder`)와 탭 동작은 그대로다.

### 투두탭 UI 미세 조정 (2026-09-12, v1.14 예정)

기능 변경 없음. 레이아웃·문구만. 커밋 `723d407`(카테고리 시트·목록 간격·체크–제목·메모 크기) + `7926ba5`(플래너 상태 문구 「기기에 저장」).

#### 1. 카테고리 관리 시트 — 편집 버튼 위치

사용자가 보는 화면:
- 투두 탭 **오른쪽 위 `⋯`** → 메뉴 두 번째 섹션 **「카테고리 설정」** → 아래에서 올라오는 large 시트. 내비게이션 제목은 **「카테고리 관리」**. 시트라 왼쪽 `<` 뒤로가기는 없음.
- **변경 전:** 내비게이션 바 **오른쪽**에 「편집」과 「+」(추가)가 붙어 있음. 왼쪽은 비어 있어 버튼이 한쪽으로 몰려 보임.
- **변경 후:** **왼쪽 「편집」**, **오른쪽 「+」만**. 「완료」(편집 모드일 때 편집 버튼이 바뀌는 시스템 동작)도 왼쪽.
- **설정 → 플래너 → 「카테고리 관리」** (네비게이션 push): 왼쪽은 시스템 `<` 뒤로가기, 오른쪽은 예전처럼 「편집」+「+」. **이 화면은 손대지 않음.**
- 이유: 시트만 leading이 비어 레이아웃이 어색했기 때문. 설정 화면은 이미 `<`가 왼쪽을 채움.
- 구현: 시트만 `CategoryView(presentsAsSheet: true)`. 기본값 `false` → `PlannerDetailView`의 `NavigationLink { CategoryView(plannerId:) }` 무변경.

#### 2. 할일 목록 — 위 여백 / 행 간격

사용자가 보는 화면 (위에서 아래):
날짜행(40pt) → 하루 리포트 카드 → (카테고리가 있으면) 칩 가로 스크롤 → **첫 할일** → 다음 할일… → 「투두 추가」.

- **첫 할일 위:** 칩 하단~첫 행 콘텐츠까지 **12pt → 16pt** (칩 섹션 `listRowInsets.bottom` 0→8, 행 inset·padding 재계산). 칩이 없으면 리포트 카드~첫 할일은 약 24pt 유지(카드 bottom 12→16으로 행을 줄인 만큼 보정).
- **할일↔할일:** `listRowInsets` top/bottom **4 → 2 → 최종 3**. 행 안 `.padding(.vertical)` **8 → 6**. 이전보다 행이 조금 더 붙어 보이되 겹치지는 않음.
- 「투두 추가」행(`AddTodoRow`)도 같은 insets·세로 padding.
- 이유: 목록 맨 위는 답답하고, 항목 사이는 넓어 밀도가 낮아 보였음.

#### 3. 체크 원 ↔ 할일 이름

- 완료 원(`○` / 채워진 체크)과 제목 사이 **12pt → 8pt**.
- 「투두 추가」행의 `+` 원·빈 원과 「투두 추가」/입력 필드 사이도 **12 → 8**.
- 이유: 행 간격을 줄인 폭만큼 가로도 맞춰, 원과 글자가 한 덩어리로 읽히게.

#### 4. 투두탭 메모 글씨

- `⋯` → **「할일 메모 보기」**를 켜면, 메모가 있는 할일만 제목 아래 최대 2줄·secondary 색.
- **변경 전:** `.caption` (약 12pt).
- 중간: `.footnote` (13pt) — 체감이 부족해 폐기.
- **변경 후:** **14pt regular**, secondary. 제목(`.body` 약 17pt)보다 작고 caption보다는 읽기 쉬움.
- **적용 범위 (당시):** `TodoView` 안 `TodoRow`만. 이후 인박스 `InboxTodoRow` 메모도 같은 14pt로 맞춤 (`b45ad6f`). 리포트 탭 리뷰/타임라인은 기존 크기 유지.
- 이유: 투두 목록에서 메모가 보조 정보인데 너무 작아 잘 안 보임.

#### 5. 플래너 선택 시트 — 상태 문구

사용자가 보는 화면:
- 투두 탭 **왼쪽 위** 플래너 아이콘 + 이름 + ▾ 탭 → medium detent 시트. 제목 **「플래너」**, 오른쪽 **「완료」**.
- 카드 한 장: 왼쪽 48pt 아이콘, 가운데 이름(본문 bold) + **그 아래 상태 한 줄**, 선택된 카드만 오른쪽 체크(accent). 맨 아래 **「플래너 추가」** (무료면 Pro 배지).
- **상태 문구:**
  - 노션 연동: **「노션에 연결됨」** (유지)
  - 노션 미연동: **「로컬 저장」→「기기에 저장」**
  - 구독 만료로 잠김: **「읽기 전용」** (유지, 카드 dim)
- **상태 글씨:** caption → 할일 메모와 같은 **14pt regular + secondary**.
- 설정 → 플래너 상세 헤더의 같은 라벨도 「로컬 저장」→「기기에 저장」(거기는 글씨 크기 변경 없음, caption 유지). 영어는 기존 키 「기기에 저장」= `Save to Device`. 「로컬 저장」/Local Storage 키 삭제.
- 이유: 상태 줄이 메모와 크기·톤이 달라 보였고, 「로컬 저장」이 개발 용어처럼 들림. 플래너 추가 화면 버튼 「기기에 저장」과 맞춤.

### v1.15 변경 내용 (제출 예정, 2026-09-20)

백엔드 변경 없음 (iOS만). 마케팅 버전·빌드 번호는 Xcode에서만.

- **반복 투두 (`eff1661`):** `RecurringSeries`가 규칙의 유일한 진실 공급원 (`RecurrenceRule` — 매일/평일/주말/매주/격주/매월/매년). 발생분은 필요할 때 생성 (`materializeDue` — 앱 기동·포그라운드). 위젯은 읽기 전용 미리보기라 앱을 안 열어도 오늘 반복 항목이 보임. 편집·삭제는 「이 항목만」/「이후 모두」(`RecurringTodoEditHandler` — 카테고리·시간·제목·반복 해제·주기 변경 구분, 이후 모두는 이미 만들어진 미래 항목에도 반영). **Pro 전용** — `RecurrenceSettingsSection` 페이월, `RecurringTodoManager.createSeries`/`adoptExistingTodoAsSeriesOrigin` `isPro` 가드. 시리즈 규칙은 로컬 전용(노션에 안 올림). 그날 생긴 할일은 일반 할일과 같이 SyncQueue.
- **카테고리 필터 (`57e73c6`, peek 2026-09-21):** 메뉴 = 지속 필터. 칩 탭 = peek. 2개 이상은 Pro. 자동 카테고리는 peek 우선.
- **카테고리 아이콘으로 보기 (`5e59441`):** ⋯ 「카테고리 아이콘으로 보기」(`todoShowCategoryChipIcon`, 기본 꺼짐). 켜면 칩이 이름 대신 `category.icon`(미분류는 `tag.slash`). VoiceOver는 이름 유지. 필터 아이콘·달력 범례는 대상 아님.

### 카테고리 필터 peek 재설계 (2026-09-21)

백엔드 변경 없음 (iOS만).

- 메뉴 기반 **필터**(`selectedCategoryFilter`)는 지속. 칩 탭은 **peek**(`peekCategoryId`) — 필터 값을 바꾸지 않는 임시 보기
- 필터 인 상태 주황 점은 캡슐 밖이 아니라 아이콘/텍스트 쪽에 붙임
- `defaultCategoryIdForNewTodo`: ① peek가 실제 카테고리면 그 id ② peek가 없거나 미분류면 `effectiveCategoryFilter`가 실제 카테고리 1개일 때만. 미분류 peek는 자동 지정 안 함

### 왓츠뉴 1.15 (2026-09-21)

- 팝업 제목 「새로 추가된 기능」. 제목은 상단 고정, 항목은 위부터 채움 (세로 가운데 정렬 아님)
- 항목: 할 일 반복 설정 / 카테고리 필터 / 카테고리를 아이콘으로 보기. 미리보기 `WhatsNewRecurringPreview` · `WhatsNewCategoryIconPreview` (이미지셋 누락이 빈 칸으로 보이던 문제 — 해결)
- 카테고리 필터 항목은 미리보기 없음

### 페이월 7일 무료체험 (2026-09-21)

- 연간 카드 배지·CTA는 `yearlyIntroOfferText` 동적 사용 (숫자 하드코딩 금지). ASC 연간 트라이얼은 실사용자 기준 정상
- Pro 카드 제목: 「할 일 반복 설정」·「원하는 카테고리만 모아보기」. 무료 칩에 수집함·할 일 검색·카테고리 필터·카테고리 아이콘 보기
- DEBUG 설정 「페이월 미리보기」— `isPro`와 무관하게 `PaywallView` 시트

### v1.16 변경 내용 (제출 완료, 2026-09-22)

백엔드 변경 없음 (iOS만). 마케팅 버전·빌드 번호는 Xcode에서만. WhatsNew 팝업 없음 (`WhatsNewData.swift` 미추가).

- **리포트 목록 → 투두 이동:** 완료율 그래프 막대를 눌러 펼친 할일 목록과 카테고리별 달성률 펼친 목록에서 행을 탭하면 투두 탭 해당 날짜로 이동하고 그 할일을 하이라이트한다. `ReportView.openTodoFromRow` → `MainTabCoordinator.openTodo(on:highlightTodoId:)`. `TodoViewModel.navigationRevealTodoId` 덕분에 완료 숨김·카테고리 필터·peek 상태에서도 대상 할일이 목록에 노출된다. 월간은 바가 7일 범위라 목록에 날짜가 섞이지만, 이동은 바 대표일이 아니라 **탭한 행의 `entry.date`**. 하루 리뷰 타임라인 날짜 탭(`openTodo(on:)` highlight 없음)은 그대로.
- **반복 할일 수집함 보내기 (`d7d13df`):** 컨텍스트 메뉴 「인박스로 보내기」가 반복 할일도 받는다. 알럿에서 이 할일만 보내기 / 이후 반복 모두 해제하고 보내기.
- **하루 리포트 카드 완료율 (`d7d13df`):** 카테고리 필터·peek과 무관하게 항상 그날 전체 기준. 목록 필터와 카드 숫자를 분리.

### v1.13 변경 내용 (TestFlight 테스트 중)
- 리포트 탭 카테고리별 달성률에 「미분류」(`#8E8E93`) 통계 추가, 활성 카테고리 정렬 후 맨 뒤 고정, % 텍스트는 카테고리색 대신 `Color.primary.opacity(0.62)`
- 인라인 입력(할일 제목 수정 / 새 투두 추가 / 하루 리뷰) 중 화면 빈 공간 탭 시 저장·종료 — `TapToDismissKeyboardModifier.swift` 신설. hitTest에서 window의 first responder(`UITextField`/`UITextView`만 인정, List의 `CellHostingView` 등 컨테이너는 제외)를 직접 판단해 자동으로 모든 입력창에 적용. 포커스된 뷰 자체는 통과시켜 커서 유지
- 새 투두 추가 중 포커스 이탈 시(빈 공간 탭 등) 리턴키와 동일하게 글자 있으면 자동 추가되도록 개선
- TodoRow 여백 조정(당시): 메모 없을 때 세로 padding 4(있을 때 8), 체크박스–텍스트 간격 12→8 시도. **실제 잔존 값은 padding 8·spacing 12였고, v1.14(2026-09-12)에서 padding 6·spacing 8·insets 3으로 확정** (위 「투두탭 UI 미세 조정」)
- 보류: 메모 인라인 수정(스코프 미정), 할일 드래그 정렬(미착수)

### v1.10 변경 내용 (제출 완료)
- 위젯이 App Group 공유 컨테이너의 SwiftData를 직접 읽도록 구조 변경 — 기존엔 앱이 UserDefaults 스냅샷을 미리 저장해둬야만 위젯이 갱신됐고, 앱을 안 열면 위젯이 날짜가 지나도 절대 안 바뀌던 근본 문제였음. 이번에 해결.
- SwiftData 저장 위치를 앱 전용 컨테이너 → App Group 공유 컨테이너로 안전 마이그레이션 (`AppGroupStore.swift` — 기존 파일 있으면 그대로, 없으면 복사, 실패 시 폴백)
- TodoItem/PlannerItem 등 SwiftData 모델을 `Common/Models/`로 분리해서 위젯 타겟도 같은 모델 공유 (도메인 매핑은 `*+Mapping.swift`로 앱 전용 분리 유지)
- `selectedPlannerId`, `hideCompleted` 설정을 `AppGroupUserDefaults`로 앱-위젯 간 동기화
- 위젯의 자정 강제 빈 화면(placeholder) 로직 제거 — 매 타임라인 갱신마다 실제 데이터 기반으로 조회
- 미디엄 위젯 콘텐츠 쏠림 수정
- 앱 내 업데이트 내역(WhatsNew) 버전 표기를 실제 앱스토어 버전(두 자리, 예: "1.10")에 맞춰 통일 — 기존엔 "1.0.9"처럼 세 자리로 따로 표기해서 실제 버전이랑 안 맞았음. 아이콘도 전부 `rectangle.stack`으로 통일.

### v1.09 변경 내용 (제출 예정)
- 날짜행(`DateNavigationRow`)을 ZStack 오버레이가 아니라 List/ScrollView의 `.safeAreaBar(edge: .top)` 상단 바로 배치 (투두·리포트 공통, 바 높이 40)
- iOS 26 네이티브 `.scrollEdgeEffectStyle(.soft, for: .top)`로 날짜행 뒤 프로그레시브 블러 — 커스텀 반투명/마스크 방식 폐기
  - **핵심:** `safeAreaInset`은 스크롤 엣지 블러를 못 받음 → `safeAreaBar`를 써야 함 (iOS 26)
- 화살표: 원형 배경 제거, 아이콘 전용, `.system(size: 14, weight: .regular)` + 미세 그림자
- `TodoRow` 제목–메모 간격 6
- 스크롤 추적 코드 제거 (`arrowBgOpacity` / `scrollOffset` / `ScrollOffsetPreferenceKey` / `coordinateSpace` / `onPreferenceChange`)
- 엣지 스와이프(`EdgeSwipeNavigationModifier`): `safeAreaBar` 도입 후 List 스크롤과 충돌 → `UIGestureRecognizerDelegate` 동시 인식 허용 + `cancelsTouchesInView`/`delaysTouchesBegan`=false. 시작 시점 속도 판단은 제거, `UIScreenEdgePanGestureRecognizer`의 「화면 끝에서 안쪽」 네이티브 필터에 의존(스크롤 우선)
- 투두 ⋯ 보기 옵션: 네이티브 `Menu` — Section① Toggle 3개(완료된 할일 보기 / 할일 메모 보기 / 설정 시간 보기, 시스템 체크마크) + Section② 카테고리 설정 Button(`tag`). `hideCompleted`는 View에서 뒤집어 「체크 = 보인다」로 통일. `showScheduledTime` 기본 true(키 없을 때)
- 인라인/FAB 키보드 자동 포커스 개선: 고정 0.35초 딜레이 제거, `focusEpoch`로 인스턴스당 1회 포커스, 실패 시 ~2초 재시도(window 이탈 시 취소), 앱 시작 ~2.5초 후 `KeyboardPrewarmer` 프리웜, 탭 이탈 시 인라인 입력·first responder 정리
- 투두 행 UI 개편 — 「중요」 태그(`ImportantTodoTag`) 제거, 고정은 제목 옆 `pin.fill`(accent). `ImportantTodoTag.swift` 삭제
- 시간 표시를 행 오른쪽 끝 태그로 (시계 + 시각 + 종 `bell`, 배경 `secondarySystemGroupedBackground`, `primary.opacity(0.62)`). 색은 `TodoScheduledTimeTagStyle` 한곳에서 관리
- 완료 체크박스 `accent.opacity(0.55)` 채움
- 제목 탭 → 인라인 수정 (`TodoInlineTitleEditor`, 생성 시 초기 제목 주입). 키보드 툴바 「자세히」로 편집 화면 진입
- 롱프레스 컨텍스트 메뉴 신설 (편집 / 고정 / 내일로 / 날짜 변경 / 삭제). 스와이프와 항목 중복은 의도된 설계
- 스와이프·메뉴 액션을 `TodoRowAction.swift` 공용 카탈로그로 분리 — 새 액션은 배열에만 추가. 사용자 커스텀 UI는 미구현(구조만 준비)
- 세로 정렬 — 기준선(`firstTextBaseline`) 정렬 폐기, `defaultMinListRowHeight = 0` + 본문 폰트 줄 높이 기준. 줄 수와 무관하게 여백 일정
- 접근성 라벨에 「고정됨 / 완료됨 / 시각」 추가
- 스와이프 라벨: 「내일하기」→「내일로」, 「날짜변경」→「날짜 변경」
- 카테고리 색상 직접 선택 — 편집 시트 `Category.baseColors` 12색 + `ColorPicker` (1.08 팔레트 세트 9종 대체). `categoryPaletteSetId` 필드는 마이그레이션용으로만 유지
- What's New v1.0.9 (5항목) + notice(위젯 재추가 안내) + 팝업 할일 행 미리보기(`WhatsNewTodoRowPreview`) + 인라인 수정 1회 말풍선(`hasSeenInlineEditHint`)
- 업데이트 팝업: 항목 체크는 무채색·확인 버튼만 primary 대비. 미리보기는 제목 아래. 카드 배경 `secondarySystemFill`+separator
- 안내 말풍선: 투두 탭 선택·업데이트 팝업 미표시일 때만 표시·`hasSeen*` 기록. DEBUG 「업데이트 팝업·안내 다시 보기」로 키 일괄 초기화

**v1.09 버그 수정:**
- 날짜 변경 시 `scheduledTime`이 옛 날짜에 남아 노션 반영·알림이 어긋나던 문제 — `TodoScheduledTime` 헬퍼. 시:분 유지·연월일만 이동. 경로: 내일로 / 날짜 변경 / 편집 시트 / 편집 폼 날짜 피커 / `performSaveTodoEdit`
- 숨긴 카테고리 할일이 저장·완료 직후 다시 나타나던 문제 — `loadTodosFromStore` 단일 진입점, `excludingHiddenCategoryTodos`
- 인라인 편집 진입 시 제목이 비던 문제 — `focusEpoch` 이중 갱신으로 필드가 즉시 교체되던 것
- Return 시 저장이 두 번 실행되던 문제 — `didCommit` 가드

### v1.08 변경 내용 (재제출)
- 투두 날짜 선택: iOS graphical DatePicker → 커스텀 `MonthCalendarView` (캘린더 탭 재사용 염두의 독립 컴포넌트, `Shared/Components/`)
  - 날짜별 카테고리 색 점(최대 3 + "+N", 미분류 회색), 미선택 시작 → 탭 시 선택+하단 목록, 체크/목록 탭으로 이동, X는 닫기만
  - 카테고리 범례 필터: 그리드 아래 가로 스크롤(점+이름, 선택 시 테두리). 전체/활성 카테고리/미분류 — View 레벨만(`filteredDotColors`/`filteredDayTodos`), 시트 닫으면 `.all`
  - 시트 제목 「달력 보기」, large detent. 기본은 로컬 SwiftData(`fetchCategoryDots` / `fetchTodos`)
  - 노션 플래너 전용 「불러오기」(아이콘, nockOrange): `syncTodosFromNotionRange` → 백엔드 `startDate`~`endDate`. 범위 upsert 시 `enqueueRelationLinks: false`
- pull stale 가드: `incoming < existing`만 스킵(동일 `lastEditedTime`도 반영) — 노션 수동 편집 미반영 개선
- `AppCalendar.localized` 헬퍼 추가 — `startWeekday` 규칙 공유 (TodoView·TodoEditFormView·MonthCalendarView)
- 투두 탭 날짜 제목 아래 「탭하면 달력을 볼 수 있어요」 1회 말풍선 (`hasSeenCalendarOpenHint`)
- 달력 첫 날짜 선택 시 「선택한 날짜로 이동해요」 1회 말풍선 (`hasSeenCalendarMoveHint`)
- 위젯 미사용 Pro 잠금 죽은 코드 정리 (`ProLockedWidgetView`, `isPro` App Group 배관)
- `NetworkMonitor` Swift 6 동시성 경고 제거 (`handleConnectivityChange` MainActor 분리)
- 카테고리 색 팔레트 세트 9종 (`CategoryPaletteSet`) — v1.08 추가 후 **2026-07-30 UI 제거**(`docs/archive/` 보관). v1.09에서 **직접 선택(`ColorPicker`)**으로 대체. `PlannerItem.categoryPaletteSetId`만 경량 마이그레이션용으로 유지
- 카테고리 색 대비 헬퍼 (`Common/Colors.swift`: `readableForeground` / `readableText(on:)`) — 칩 선택 글자·미선택 색글자·리포트 % 가독성

### v1.0.7 변경 내용 (제출 예정)
- 노션 pull 삭제-재생성 레이스로 할일이 3~4개 중복되던 문제 수정 (`upsertFromNotion` — 부재를 삭제로 해석하지 않음, pageId 재확인, plannerId 필터, 60초·pending 보호)
- 날짜 이동 시 자동 노션 재조회 제거 (local-only 원칙 복원)
- 포그라운드 복귀 노션 pull을 5분 이상 백그라운드일 때만 실행
- 위젯 3종(Small/Medium/Large)을 사이즈별 분기하는 단일 위젯으로 통합 (kind는 기존 Small 값 유지 → 기존 Small 배치 사용자 보존, Medium/Large 배치자는 재추가 필요). 앱아이콘 롱프레스 빠른 선택창에서 S만 활성화되던 문제 해결
- 위젯에 지난 날짜 할일이 남던 문제 수정: refreshTodayFromStore()가 정의만 되고 호출되지 않던 것을 앱 활성화(scenePhase .active) 시 호출하도록 연결 (v1.10에서 App Group SwiftData 직접 읽기로 근본 해결 — 앱 미실행 시에도 자정 이후 갱신)
- 업데이트 안내 팝업 자동 표시 완성: showsPopup 플래그가 소비되지 않던 것을 연결 (WhatsNewPopupView 신설, MainTabView 분기 sheet, lastSeenWhatsNewVersion로 1회 표시, 온보딩 완료 시 선저장으로 신규 설치자 제외)

### v1.0.6 변경 내용 (제출 완료)
- 플래너 순서 변경·삭제 관리 화면 추가 (설정 → 플래너 → 플래너 관리)
- Pro 구독 만료 시 멀티 플래너 자동 다운그레이드 수정 (`evaluateSubscriptionState`)
- 재구독 시 플래너 잠금 즉시 해제 (`restoreAllPlanners` 직접 호출)
- 노션 연결 해제 시 로컬 투두·리포트 보존 (`resetNotionConnection` 필드만 초기화)
- 같은 노션 워크스페이스 멀티 플래너 연동 시 기존 플래너 연동 끊김 수정 (NotionWorkspaceConnection)
- "연동 초기화" → "노션 연결 해제" 명칭 변경
- 구독 만료 플래너 선택 안내: "읽기 전용" → "비활성화" (선택하지 않은 플래너는 재구독 전까지 사용 불가)

### v1.0.5 변경 내용
- Notion 동기화 안정성 개선 — 날짜 이동 후 할일이 이전 상태로 되돌아가거나 사라지던 문제 수정 (Version Guard, push 큐 대기)
- 오프라인에서 편집한 내용이 Notion에 반영되지 않던 문제 수정 (NetworkMonitor, 큐 손실·고아 항목 복구)

### v1.0.4 변경 내용
- 다크/라이트 모드 선택 기능
- 투두/리포트 날짜 이동 제한 전면 해제
- 위젯 Pro 잠금 버그 수정
- 페이월 전면 재설계
  - 다크 고정 (.preferredColorScheme(.dark))
  - NavigationStack + CloseButton 표준화
  - 기능 카드 + 무료 제공 목록
  - 하단 가격 카드 + CTA 고정
- 리포트 탭 최초 진입 시 빈 화면으로 오래 대기하던 문제 수정
  - 원인: calculateStreak()가 365일치를 동기 조회하며 MainActor를 막아 첫 프레임 렌더링 자체가 지연됨
  - 조치: fetchReport()에 Task.yield() 추가해 로딩 상태를 최소 1프레임 먼저 그리도록 함 (임시 완화, 근본 원인인 스트릭 계산 범위 축소는 별도 예정)
- 투두 탭 날짜(달력) 클릭 시 날짜 이동 제한을 해제했는데도 페이월이 뜨던 버그 수정
  - 원인: requestDatePicker()에 예전 Pro 가드가 남아있었음
  - 조치: 가드 및 showDatePaywall/datePaywallMessage/dismissDatePaywall() 관련 코드 전체 제거

### 다음 할 일
- **다음 세션 (2026-12-10 니나):** ① 블록 편집 팝업에서 투두 탭 기능(내일하기·날짜 변경·수집함·묶음 풀기·묶음에서 빼기 — 블록 길게 누르기는 이동이라 팝업 ⋯ 메뉴로) ② 블록 시작 알림·잠금화면 진행 표시(Live Activity, iOS 26 예약 시작, +5/10/15분 = 늦게 시작·겹치는 뒤 블록만 밀기, 끝! = 그 시각으로 끝·늦으면 겹치는 뒤 블록 밀기, 일찍 시작 = 끝 시각 유지, 5분 전 「곧 시작」) — 기획 `claude/bundle-easy-liveactivity-plan.md`. 투두 탭 묶기·순서는 니나가 써 보며 아이디어 찾기
- **push 필요(니나 터미널):** 앱 `fix/bundle-move-ghost`·`feature/bundle-indent`·`feature/bundle-drag`(쌓인 순서, main 미병합), 백엔드 `main`(`f679ad5`) + `npx vercel --prod`
- **다음 세션 (제출 전 수정, 2026-12-08 니나):** ~~① 콜드스타트 묶음 펼쳐짐~~ ~~② 타임블록 고르기 창 묶음 할 일~~ (둘 다 2026-12-08 완료, + 묶음 이름 제안 추가) — 니나가 며칠 써 보고 문제 없으면 제출 준비. 남은 것 ③(이번엔 안 함 — 니나: 용어 통일만 하고 제출, 2026-12-08 ④ 완료. 제출은 며칠 더 써 보고) 여러 개 삭제 되돌리기(노션 연동 플래너는 되돌리면 새 페이지 — 방식 먼저 정하기) ④ 앱 안 Todo/to-do/task 용어 통일(영어 스크린샷 작업과 함께)
- **`feature/bundle-move` push 필요(니나 터미널):** `git push -u origin feature/bundle-move`. 브랜치 쌓임: `feature/timeblock-bundle` → `future-recurring` → `overdue-today` → `bundle-move` (모두 main 미병합)
- **다음 제출 때 릴리스 노트:** 노션 다시 연결·끊김 안내, 노션에서 지운 할 일 앱에서도 정리, 묶음 날짜 옮기기 (서버 수정은 이미 모든 사용자에 적용)
- **다음 버전(2.2.0 바로 뒤, 곧 제출 예정): 앱스토어 영어 스크린샷** — 지금까지 영어 스크린샷 없음(영어 사용자도 한국어 화면을 봄). 2026-12-04 핀터레스트 영어 핀 시작이라 필요. 같은 버전 후보: V2-IDEAS 「다음에 바로 이어갈 세부 수정」
- **미완료 모아보기 다음 단계 (니나: 다음에):** 여러 개 고르기에 내일하기·날짜 변경·수집함으로(⋯ 메뉴), 여러 개 삭제 되돌리기는 노션 미연동 플래너만 — V2-IDEAS 「미완료 모아보기 다음 단계」
- ~~미래 반복 할 일 실기기 7번 테스트~~ — 2026-12-08 통과(미리 만든 날이 와도 2개 안 생김)
- **영어 용어 to-do로 통일 (다음 버전 영어 스크린샷 작업과 함께, 2026-12-07 니나 결정):** 지금 영어 문구에 Todo(45)·to-do(44)·task(36)가 섞여 있음. 문장 속 to-do/to-dos, 제목·버튼 To-Do/To-Dos. 「Todo」 표기는 없앰. 약 60개 문구 + 앱스토어 영어 설명·스크린샷·nock.kr 영어 문구도 같이. 노션 속성 이름(Done, Daily Report 등)은 그대로
- ~~노션 휴지통 페이지 500 무한 재시도~~ — 2026-12-08 백엔드 수정·배포 (위 「노션에서 지운 할 일 정리」)
- **이미 갈라진 루틴 이어 붙이기 ((나), 새 브랜치에서 시험 후 병합):** 앱 켤 때마다 같은 플래너·같은 제목이고 앞 반복이 끝난 다음 날 새 반복이 시작된 경우 `previousSeriesId` 채우기. 조건 맞는 후보가 2개 이상이면 건너뜀, 고리 막기. 끊긴 연속 기록 복원은 필요 없음(니나) — 이 작업은 필요할 때만
- ~~월간 리포트 개편~~ — 2026-11-29 `feature/report-revamp`로 구현 (위 「리포트 개편·내보내기·루틴」)
- ~~2.1.0 제출~~ — 2026-11-30 완료
- ~~2.2.0 제출~~ — 2026-12-04 완료, main 병합. 남은 것: nock.kr 업데이트 내역·사용설명서(미룬 할 일 통계, 리포트 색 고르기)
- 타임블록 「하루 한눈에 보기」 왼쪽 막대 + 오른쪽 이름표 보기 — 설계만 (2026-11-30 「블록 글 잘림 문제」 대화)
- **리포트 내보내기 다음 단계:** 다이어리 크기(A5/A4)·PDF·카드 골라 담기·디자인 고르기·다짐 노션 저장 (`claude/report-export-plan.md`). 이미지 2종(하이라이트·요약)은 2.1.0에서 완료
- 보류: **별점 아이콘·색 고르기**(SF 아이콘 + 아이콘별 기본색 + 그라데이션, 하루 리포트 카드·요약표 ⭐ 자리만), **플래너별 포인트 컬러**(설정 홈 = 앱 기본, 플래너에서 덮어쓰기). 정한 내용은 `claude/report-export-plan.md`
- **다다음 작업쯤: 인터랙티브 위젯** — 위젯에서 바로 완료 체크, 완료하면 사라지고 아래 줄이 올라옴(TickTick 방식), 위젯은 완료 항목 항상 숨김 추천. 노션 동기화가 관건: A. `ForegroundContinuableIntent`로 앱 쪽에서 실행(시험 필요) / B. 위젯이 완료 + SyncQueue만 남기고 앱이 열릴 때 처리. 위젯 저장소를 쓰기 가능으로 바꿔야 함 (V2-IDEAS.md)
- **2027년 4월 전 Xcode 27(iOS 27 SDK)로 빌드** — 2.0.0 업로드 때 App Store Connect 경고. 4월부터 iOS 26 SDK 빌드는 업로드 불가
- 「어느 세트에도 없는 예전 색」 카테고리 편집 화면 확인 (2.0.0 테스트 중 보류한 항목)
- **앱스토어 맞춤형 헤더 이미지** — App Store Connect 「헤더 및 검색 결과」 탭(새 마케팅 기능). 다음 제출 때 제작
- **iPhone Duo 대응** — 펼친 화면 레이아웃 + Duo 스크린샷(올리면 제품 페이지에 최적화 배지). 필수 시점은 공식 문서로 확인
- 앱스토어 스크린샷: Figma 프레임 1206×2622(중형, 필수), 내보내기 시 채우기 「내보내기에서 표시」 체크 필수. Face ID 대형 칸 예전 8장은 정리 필요 여부 확인
- **로컬(노션 미연결) 사용자 iCloud 백업·복원** — 백업 파일 + 「백업에서 복원」 방식(B안). `RecurringSeriesBackup` 형식 재사용. 다음 큰 작업
- 타임블록 3일 보기, 집중 타이머
- **음성인식 입력** — 할일 추가·인라인 입력 등에 음성 입력
- 탭 반응 지연 3건 — 완료 체크 `withAnimation(0.3)` 래핑, `pinTodo`의 `Task.sleep(200ms)`, 인라인 편집 진입 시 키보드 첫 표시 비용
- 카테고리 칩 보기/숨기기 토글 (더보기 메뉴)
- 카테고리 숨기기 시 해당 할일도 숨길지 사용자 선택 — 기본값은 「할일은 계속 보이기」. 기존 동작 변경이라 릴리스 노트 필요
- 할일마다 카테고리 색·아이콘 표시 (사용자 요청)
- ~~알림 메시지에 설정 시각 표시~~ — 완료. 2026-09-23부터 body에 「오늘/내일/모레 + 시각」(`fireDate` 기준). 아래 「할 일 알림」
- 노션 자료 미수신 빈 화면 / 오프라인 안내 메시지 — 이전 세션에 시도했다 되돌린 건, 이력 확인 필요
- 인박스 뱃지–트레이 아이콘 겹침 근본 원인 — 현재는 frame/offset 절충만 (`21209eb`)
- 필터 칩 점+이름 — 투두 탭 `FilterChip`과 달력 범례(`categoryLegendChip`) 공통 컴포넌트화 검토
- ~~할일 시간·알림 목록 표시~~ — TodoRow trailing 시간 태그 + 더보기 「설정 시간 보기」토글 완료. A/C 실험 브랜치 폐기
- ~~앱 전체 안내문 문체 통일~~ — 2026-11-29 완료 (앱 안내 해요체 / 리포트 반말, 아래 「로컬라이제이션」 문체)
- 로컬 저장 사용자 iCloud 백업 + alarmOffset 복원·재예약 (V2-IDEAS.md)
- 하루 리뷰·인라인 편집 시 불필요 밀어올림 + soft 블러 침범 — 원인: List 기본 키보드 회피. 하단 `safeAreaInset` 100은 2026-09-12에 제거(iOS 26 스크롤 가장자리 흡수 영역을 키워 할일 줄 탭이 먹통이 됨 → List 빈 행으로 교체). soft 페이드 높이 공식 API 없음. 조건부 `.ignoresSafeArea(.keyboard)`는 조사만·미적용
- 달력 UX 미세조정 — 월 이동 시 선택 해제, 폰트·말풍선 위치 (V2-IDEAS.md)
- 노션 업로드 마이그레이션 버그 수정 — `PlannerMigrationViewModel.uploadToNotion()`에서 `plannerId`가 nil인 기존 투두가 `SyncQueueManager`의 `isPlannerNotionConnected(nil)` 가드에 걸려 조용히 스킵됨 (설계만 완료, 미적용)
- 노션 연결 시작 전 안내 팝업 추가 — 기존 "같은 워크스페이스" 인라인 문구를 조건부 alert("페이지 선택 시 주의해주세요")로 교체 (설계만 완료, 미적용)
- 구독 상태 카드 (설정 화면) 페이월 스타일 통일
- ~~리포트 스트릭 계산 범위 축소/캐싱~~ — v2.0.0에서 연속 달성 표시를 없애고 계산도 끔
- 노션에서 삭제한 할일 앱 반영 — 웹훅 + tombstone (V2-IDEAS.md, v1.0.7 의도된 트레이드오프)

### 최근 완료 작업
- **별점 이름·리포트 정리 (2026-11-27~28, v2.1.0 예정, `feature/rating-label`):** 위 전용 섹션. 커밋 `854e188`~`af8a25f`. 백엔드 변경 없음
- **실행 취소 (2026-11-26, v2.1.0 예정, `feature/undo`):** `Features/Undo/` 모듈 — 직전 1개, 배너 + 흔들기(`ShakeDetector`, 확인 창 「'이름' 삭제를 되돌릴까요?」). 삭제 복원은 같은 id로 다시 넣고 노션 새 페이지(A안). 반복 「이후 모두 삭제」도 끝 날짜·할 일·블록까지 되돌림. 흔들기 첫 구현(메서드 교환 후 Swift로 교환 메서드 호출)은 `UIWindowScene ... unrecognized selector`로 크래시 → 원래 구현을 함수 포인터로 원래 selector와 함께 호출하도록 수정. 백엔드 변경 없음
- **v2.0.0 제출 (2026-11-25, 빌드 35):** 타임블록 추가 작업·카테고리 꾸미기·리포트 순서/완료율 통일·WhatsNew 2.0.0. 커밋 `feb7e07`~`76795d4` (feature/timeblock-day-range → main)
- v1.18 제출 준비 (2026-11-24, 이후 제출 취소): 타임블록 탭·반복 백업/중복 정리/미래 미리보기·날짜 슬라이드·탭 다시 탭·시작 화면·포인트 컬러·페이월·WhatsNew 1.18 팝업. 커밋 `b8e3869`~`dcff78b` (feature/timeline → main)
- 필터 기억하기 (2026-09-23): 필터 메뉴 「필터 기억하기」(기본 꺼짐, 앱 공통). 켜면 플래너별 필터를 `UserDefaults.standard`에 저장·복원 (`todoKeepCategoryFilter`, `todoCategoryFilterByPlanner`). 무료 다중 제한은 `effectiveCategoryFilter`에서만 적용하고 저장값은 비우지 않음. peek·월간 달력 필터는 저장하지 않음. 커밋 `6f7608b`. 백엔드 변경 없음
- 할 일 알림 (2026-09-23): body에 「오늘/내일/모레 + 시각」(`fireDate` 기준, 메모 제외). `alarmOffset`이 nil이면 기존 알림 취소. 직접 입력은 숫자 키패드(1~999), 다시 열면 기존 값. 앱 사용 중에도 배너·목록·소리. 커밋 `9da5043` · `e8f19e4` · `7d1fa1a`. 백엔드 변경 없음
- v1.16 제출 (2026-09-22): 리포트 그래프·카테고리 목록 행 탭 → 투두 탭 날짜 이동·하이라이트 (`openTodoFromRow` → `MainTabCoordinator`, `navigationRevealTodoId`). 반복 할일 수집함 보내기. 하루 리포트 카드 완료율은 필터·peek과 무관하게 그날 전체. 커밋 `d7d13df` · `80dc94b`. WhatsNew 팝업 없음
- 카테고리 필터 peek · WhatsNew 1.15 팝업 · 페이월 체험 배지 (2026-09-21): 칩 탭은 임시 peek, 메뉴만 지속 필터. 새 투두는 peek 카테고리 우선. 왓츠뉴 미리보기 이미지셋 추가. 연간 카드 `yearlyIntroOfferText` 배지, DEBUG 페이월 미리보기, 로컬 StoreKit 연간 7일 트라이얼
- v1.15 제출 준비 (2026-09-20): 반복 투두·카테고리 필터·카테고리 아이콘 보기 문서·WhatsNew. 커밋 `eff1661` · `57e73c6` · `5e59441`
- 할일 검색 하루 리뷰 (2026-09-18): `DailyReportItem.review`(`endDate == nil`) 검색 + `SearchResultItem`. 리뷰 탭 시 해당 날짜 이동·데일리 리포트 카드 자동 펼침 (`expandDailyReportToken`). 커밋 `a2d0e92`
- 투두탭 필터·위젯·알림 (2026-09-18): 위젯 자정 타임라인 엔트리, 알림 subtitle, 카테고리 단일/다중 필터+미분류, 칩 아이콘 보기, 미사용 전체 칩 색상 제거. 상세는 위 전용 섹션. 커밋 `c8fc2e5` · `95c9b5b` · `57e73c6` · `d1bd9f8`
- 인박스·투두 행 정리 (2026-09-12): 여백 9pt 통일·인박스 구분선 제거, 뱃지 offset 절충, 「위로 올리기」/「내일하기」/「인박스로 보내기」, 인박스 영어 번역, 위젯 숨긴 카테고리 필터. 상세는 위 전용 섹션. 커밋 `21209eb` · `b55a6d3` · `9534055` · `062e754` · `41c5081`
- 투두탭 UI 미세 조정 (2026-09-12, v1.14): 카테고리 시트 편집 leading / 목록 여백·행간 / 체크–제목 8pt / 메모 14pt / 플래너 상태 「기기에 저장」. 상세는 위 전용 섹션. 커밋 `723d407` · `7926ba5`
- 투두 탭 하단 할일 줄 탭 무반응 + FAB 유리 스타일 (2026-09-12): `safeAreaInset(bottom)`이 iOS 26 스크롤 가장자리 흡수 영역을 키우던 것 — List 콘텐츠 안 120pt 빈 행으로 교체. FAB는 `.glassProminent` 원형(52pt, + 26 heavy, tint accent). 설정 「업데이트 내역」은 `https://www.nock.kr/changelog` 외부 링크
- 할일 검색 (2026-09-12, 리뷰 2026-09-18): `Tab(role: .search)` + 로컬 SwiftData 제목·메모·하루 리뷰. 결과 탭 시 플래너 전환 + 날짜면 투두 탭 하이라이트, 인박스면 시트 하이라이트, 리뷰면 날짜 이동·카드 펼침 (`openTodo`/`openInbox`/`expandDailyReportToken`)
- 삭제된 투두·인박스가 pull/위젯에 되살아나던 문제 (`a21adc8`): DELETE `plannerId`로 GET 캐시 무효화, 위젯은 Swift 날짜 필터로 인박스 제외
- 인박스 목록 UI (2026-09-11): 날짜 버킷 4단계·미뤄둠 복귀·스와이프·헤더 스타일·뱃지 잘림 수정. 툴바 glass/Spacer 시도 후 롤백
- 인박스 UI·동기화 (2026-09-10): 편집 「날짜 제거」→ 노션 date 비움, `+` 날짜 없이 저장 → 인박스 생성. SyncQueue update `date:null` + AnyEncodable NSNull + 백엔드 PATCH
- 인박스 기반 작업 (2026-09-10 전반): `TodoItem.date` 옵셔널화 + 위젯 Predicate. 백엔드 inbox 라우트·iOS SyncQueue 배관. FAB 롱프레스 빠른입력 UI 폐기
- v1.13 TestFlight (빌드 25, 2026-09-09): 리포트 미분류 통계 + 인라인 입력 빈 공간 탭 종료(`TapToDismissKeyboardModifier`) + 새 투두 포커스 이탈 시 자동 추가 + TodoRow 여백 조정. CHANGELOG는 App Store 제출 때 몰아서
- v1.10 위젯 App Group SwiftData 직접 읽기·앱 미실행 시 자동 갱신 + WhatsNew 버전 표기 통일 (2026-08-30)
- 투두 행 UI·인라인 수정·컨텍스트 메뉴 + scheduledTime/숨김 카테고리 버그 + What's New v1.0.9 (2026-08-01)
- 더보기 Menu + 키보드 자동 포커스 개선 (2026-07-24): ⋯ `.popover`→`Menu`; AutoFocus 0.35s 딜레이 제거·epoch 1회 포커스·재시도(~2초)·window 이탈 취소; `KeyboardPrewarmer`(런치+2.5s); 탭 이탈 시 인라인 입력 정리
- 날짜행 safeAreaBar 네이티브 soft 블러 + 화살표 원 제거·두께 + TodoRow 제목–메모 간격 6 + 스크롤 추적 코드 제거 (2026-07-24): 투두·리포트 공통 `.safeAreaBar`+`.scrollEdgeEffectStyle(.soft)`. 엣지 스와이프 동시 인식으로 List 스크롤 공존 (커밋 9df4661 → ba45920 → b350462)
- 스와이프 버튼 아이콘 전용화 + 내일로(해돋이) 아이콘 (2026-07-24, 라벨은 v1.09에서 「내일로」로 변경): `.trailing` 3개 `Label`+`.labelStyle(.iconOnly)`(title은 접근성용), `sunrise`. 원형 커스텀 스와이프는 V2
- 일반 할일 삭제 확인 팝업 (2026-07-24): `showSingleDeleteAlert` — 스와이프/풀스와이프 삭제 전 「이 할 일을 삭제할까요?」. 반복 할일은 기존 `showDeleteAlert` 유지
- 데일리 리포트 카드 접기/펼치기 (2026-07-24): `DailyReportCard` 기본 접힘(제목+chevron), 펼치면 완료율·별점·리뷰. height reveal + chevron 회전, 측정용 TextField는 `.focused` 분리
- 달력 월 범위 노션 불러오기 + 범례 가로 스크롤·헤더 polish + stale 가드 개선 (2026-07-23, v1.08 재제출): `syncTodosFromNotionRange`, `enqueueRelationLinks`, `MonthCalendarView` 범례/불러오기, pull `incoming < existing`
- 커스텀 월간 달력 + 카테고리 필터 + 안내 말풍선 (2026-07-22, v1.08): `MonthCalendarView`, `AppCalendar`, `DatePickerSheet` 교체, 위젯 Pro 죽은 코드·NetworkMonitor Swift 6 정리
- 카테고리 팔레트 세트 9종 + 색 대비 (2026-07-23, v1.08) → 세트 UI 제거(2026-07-30) → **v1.09 직접 선택(`ColorPicker`)**으로 대체. 색 대비 `readableForeground`/`readableText`는 유지
- 플래너 관리 화면 신설 + 구독 다운그레이드 버그 수정 (2026-07-11, 커밋 ab6021c → 56fb69a): 상세 내용은 아래 "구독 만료 감지" / "플래너 관리" / "노션 연결 해제" 섹션 참고
- NotionWorkspaceConnection 1·2단계 (2026-07-10, 커밋 15c9a98): 워크스페이스 단위 토큰 공유 + revoke 안전장치(마지막 참조 플래너가 아니면 revoke 스킵)
- Notion 동기화 Version Guard (2026-07-08): notionLastEditedTime 필드, push 성공 시 저장, pull upsert Version Guard, debounce pull 큐 대기. V2 Tombstone은 미해결(유령 항목 부활 케이스).
- 오프라인 동기화 큐 손실 버그 완전 해결 (2026-07-07): NetworkMonitor.swift 신규 생성(NWPathMonitor 기반 재연결 자동 감지), SyncQueueProcessor.swift에 네트워크 에러 전용 분기 추가(retryCount 미증가, 오프라인 중 무한 재귀 방지), SyncQueueManager.swift에 recoverStuckProcessingItems() 추가(processing 고아 상태 앱 시작 시 자동 복구). 개발자 옵션에 동기화 큐 상태(pending/processing/failed 개수) 디버그 UI 추가.
- [해결 확인됨, 2026-07-07 실기기 테스트 완료] AutoFocusTextField가 @FocusState 없이 UIViewRepresentable로 UITextField/UITextView를 직접 감싸고 becomeFirstResponder()를 수동 호출하는 방식으로 구조 변경되어 있음을 확인. markedTextRange == nil 체크로 IME 조합 중 텍스트 동기화를 막아 문제 해결됨. 실기기 한글 입력 테스트 완료.
- [해결 완료, 2026-07-07] 원인이 두 가지였음: 1) 네트워크 에러와 API 에러를 구분 안 하고 동일하게 retryCount를 증가시켜 오프라인 중 재시도 예산이 소진되면 clearFailedItems()가 데이터를 삭제 2) processing 상태에서 앱 종료 등으로 중단되면 영구 고아 상태가 되어 어떤 재시도 로직에도 안 걸림. 해결: NetworkMonitor.swift(NWPathMonitor) 신규 생성으로 재연결 자동 감지, SyncQueueProcessor.swift에 isNetworkUnavailable() 판별 추가로 네트워크 에러는 retryCount 미증가, SyncQueueManager.swift init()에 recoverStuckProcessingItems() 추가로 앱 시작 시 processing 고아 항목을 pending으로 자동 복구. 실기기 비행모드 테스트로 검증 완료.

### 알려진 버그
- **(해결됨, 2026-12-08 백엔드 배포) 노션 휴지통 페이지 동기화 500 무한 재시도 (2026-12-03 발견):** 앱에 남은 할 일의 노션 페이지가 휴지통에 있으면, 그 할 일을 고치거나 지울 때 노션이 거절 → 백엔드가 **500**으로 돌려줌 → 앱은 일시 오류로 보고 앞으로 올 때마다 4번씩 다시 시도(`isFinalFailure:true` 뒤에도 retryCount가 1부터 다시 시작). 니나 기기에서 12/2 16:23부터 900번 넘게 실패. 변경은 노션에 영영 안 올라가고 사용자에게 안 보임. 데이터 손실은 없음
  - 생기는 길: ① 노션에서 지운 할 일이 앱에 남음(아래 웹훅 항목) → 앱에서 체크·수정 ② 지난 할 일에서 「이후 모두」 반복 주기 변경(지운 할 일이 노션 범위 조회로 다시 들어온 뒤 노션 삭제가 처리됨) — ②는 `fix/routine-continuity`에서 막음
  - 고칠 방향(설계 전): 백엔드는 노션 「archived」 거절을 500 대신 구분되는 상태(예: 410)로 (구버전 앱은 그대로 오류 처리 → 제2원칙 OK). 앱은 그 응답이면 삭제 = 성공 처리, 수정 = 노션 연결 끊고 로컬로 둘지/새로 만들지 결정 필요. 재시도 상한이 안 지켜지는 이유도 확인. **백엔드 폴더 연결 필요**
  - 확인 방법: 오류 신고 로그의 `HTTP 오류 - statusCode:500 url:/api/notion/todo/<pageId>` → `notion.so/<하이픈 뺀 id>`로 열면 휴지통 여부 확인. 로그는 PATCH/DELETE 구분 안 됨(쿼리 안 찍힘)
- **반복 주기 「이 항목만」 변경 (2026-12-03 발견, 미수정):** 오늘·미래 할 일에서 「이 항목만」으로 주기를 바꾸면 그 할 일로 새 반복이 시작되는데 기존 반복은 끝나지 않음 → 다음 날부터 할 일 2개·루틴 2줄 (코드로 확인, 실기기 미확인). 제안: 주기 변경은 항상 「이후 모두」(지난 할 일은 이미 막음)
- 투두 리스트 상단에서 다른 탭 갔다 복귀 직후 잠깐 스크롤이 안 되는 증상 (곧 회복). soft top edge(`.scrollEdgeEffectStyle`) 유력 — 실험으로 해당 modifier 제거 시 소실 확인, UI 유지 위해 원복. 후속 완화 검토
- 노션 업로드 마이그레이션 시 plannerId가 nil인 기존 투두가 노션에 안 올라감 (원인 파악됨, 수정 미적용 — 위 "다음 할 일" 참고)
- 콜드 스타트 시 Notion 동기화 로딩 인디케이터 미표시 (투두 탭)
- 투두 날짜 이동 후 목적지 날짜 미표시 (간헐적)
- (대부분 해결, 2026-12-08 앱 다음 버전) 노션에서 삭제한 할일이 앱에 남던 문제 — 받아온 날짜·수집함은 `NotionDeletionCheck`가 휴지통 확인 후 지움. 그날을 열지 않은 할 일은 그대로(웹훅은 여전히 V2)
- (해결됨, v1.08) 노션 수동 편집이 여러 번 refresh해야 반영되던 지연 — stale 가드(`incoming < existing`). relation pending 등 잔여는 V2-IDEAS.md
- (대부분 해결, 빌드22) v1.10 위젯 App Group 이관 시 로컬 데이터 화면 소실 — 아래 「v1.10 위젯 데이터 손실 사건」참고. Application Support 자체가 없는 기기는 앱으로 복구 불가

### v1.10 위젯 데이터 손실 사건 (2026-08-31 ~ 09-07, 빌드 19~24)

**증상**: v1.10 업데이트 후 일부 사용자의 로컬 투두·카테고리·리포트가 화면에서 전부 사라짐.

**근본 원인**: v1.10에서 위젯이 App Group 공유 SwiftData 스토어를 직접 읽도록 변경(`AppGroupStore`)하면서, 위젯이 앱보다 먼저 실행되면 위젯이 자기 자신의(앱과 분리된) 샌드박스에서 "legacy 스토어 있나?" 체크를 하게 됨 → 항상 없다고 판단 → 빈 공유 스토어를 위젯이 먼저 만들어버림. 이후 메인 앱이 실행되면 "공유 스토어 이미 있네" 하고 그 빈 스토어를 그대로 채택 → 기존 로컬 데이터 접근 경로 상실.

여기에 더해 `PlannerService.setup()`의 "플래너 없으면 기본 플래너 자동 생성" 로직이 겹치면서, 그 순간 이름 없는 새 빈 플래너(예: "일상 기록")가 자동 생성되고 `selectedPlannerId`가 그쪽으로 덮어써짐 — 이후 legacy 데이터를 되살려도 선택된 플래너가 계속 가짜 쪽을 가리켜 화면엔 안 보이는 2차 문제 발생.

**수정 내용 (`Common/AppGroupStore.swift`, `TodoReport/Core/Persistence/PersistenceController.swift`)**:
1. 위젯 전용 read-only 설정 분리 — 공유 스토어 파일이 **이미 있을 때만** 사용, 없으면 아무것도 만들지 않고 nil 반환.
2. 메인 앱 시작 시 legacy(`Application Support/default.store`) → shared(App Group) **id 기준 병합**(파일 복사 방식 아님). 엔티티별로 개별 save + 실패 시 rollback (한 엔티티 실패가 다른 엔티티까지 안 막게).
3. "가짜 플래너 정리": `legacy∩shared` 플래너 id 교집합으로 "진짜" 플래너를 판별(이번 실행에서 병합됐는지 여부와 무관, 매 실행 멱등) → 그 외 플래너에 딸린 todo/category/report/syncQueue를 진짜 플래너로 재할당 → `selectedPlannerId`를 진짜 플래너로 복구.
4. heal 관련 로그를 OSLog뿐 아니라 `AppLogger`에도 남겨서, 사용자가 설정 → 고객지원 → 오류신고만 보내도 heal 진행 상황을 확인할 수 있게 함 (빌드 23~24).

**미해결/참고 — 실사용자 케이스 하나는 위 수정으로도 복구 안 됨**:
사용자 1명("정혜윤" 테스트 케이스) 기기에서 오류신고 로그 확인 결과, `Application Support` 디렉토리 자체가 기기에 존재하지 않음(파일이 있는데 못 찾는 게 아니라 폴더 자체가 없음) — legacy 스토어를 애초에 열 수 없는 상태였음. 이건 앱 코드가 지운 게 아니라(코드상 legacy를 삭제하는 경로 없음, 복사만 함), iOS 차원에서 그 컨테이너가 유실된 것으로 추정(원인 불명 — 오프로드 관련 가능성 등, 확인 불가). **이 경우는 앱 코드로 복구 불가, 사용자의 아이클라우드 백업 복원만 유일한 방법.**
→ 앞으로 비슷한 "복구가 전혀 안 된다"는 신고가 오면, 오류신고 로그에서 `Application Support 내용물 조회 실패` 여부부터 확인할 것 (빌드 24부터 이 진단 로그가 항상 찍힘).

**버전 히스토리**: 1.10(빌드19, 버그 유입) → 1.11(빌드20, 1차 병합 fix, 미완성 — 이미 병합된 경우 정리 로직 스킵되는 버그 있었음) → 1.12(빌드21, 정리 로직 추가했으나 "이번 실행에 병합했을 때만" 조건이라 여전히 불완전) → 1.12(빌드22, **실질 수정 완료** — 조건을 legacy∩shared 매 실행 판별로 변경) → 1.12(빌드23~24, 진단 로그만 추가, 기능 변경 없음).

### 주요 파일
- SPEC.md — 앱 전체 스펙
- CLAUDE.md — 개발 원칙 및 진행 상태
- CHANGELOG.md — 버전별 수정 내역
- V2-IDEAS.md — v2 백로그

---

## 핵심 학습

### 노션 열쇠·날짜·Vercel (2026-12-08)

- **같은 워크스페이스를 다른 기기·시뮬레이터에서 다시 연결하면 앞 기기 열쇠가 무효**(401 token_invalid, 노션은 알리지 않음). 시뮬레이터·다른 기기 테스트는 **테스트용 워크스페이스**로. 여러 기기 지원은 V2-IDEAS(iCloud 키체인 A안)
- **노션 날짜 필터(`equals`·`on_or_after`)는 시간 있는 날짜를 UTC로 비교** → 한국 날짜로 조회할 땐 넓게 묻고 서버에서 한국 날짜로 거르기
- **Vercel Hobby는 커밋 작성자 이메일이 계정과 다르면 배포를 막음(Blocked)** — 백엔드 git 이메일 `womanistkim@gmail.com`(로컬 설정 완료). 막히면 올바른 이메일로 빈 커밋 → push
- 백엔드 `notionFetch`는 노션 오류를 던짐 → 라우트에서 안 잡으면 Next가 500. 구버전 앱은 404만 따로 처리(로컬 삭제)하므로 404를 그대로 내보내면 안 됨
- 미리보기 서버 시험: 디버그 빌드만 백엔드 URL 바꾸기가 먹고, `APIClient`가 시작할 때 주소를 읽으므로 앱 완전 종료 필요. 시뮬레이터도 따로 바꿔야 함


### 버전 변경·노션 옵션 캐시 (2026-12-01)

- Xcode에서 바꾼 버전·빌드 번호를 커밋하지 않고 브랜치를 옮기면 변경이 그대로 따라간다 → 제출 직후 main에 커밋
- 같은 SwiftUI 화면 아래·위(목록과 그 위 시트)에 같은 상태로 `.alert`를 붙이면, 아래 화면이 창을 띄우려 하며 iOS가 시트를 닫는다 → 아래 쪽은 시트가 떠 있을 때 띄우지 않게
- 백엔드 GET `/databases/{id}/properties`는 25초 메모리 캐시. 옵션 추가 시 무효화하지만 Edge 인스턴스가 여럿이라 다른 인스턴스는 옛 목록을 줄 수 있음 → 「목록에 없으면 지움」 판단은 방금 만든 것을 제외해야 함

### 앱 시작 직후 구독 상태 (2026-11-28)

- `Transaction.currentEntitlements`를 다 읽기 전에는 `purchasedProductIDs`가 비어 `isPro == false`. 이 값으로 화면을 그리면 Pro 사용자에게 잠금·페이월이 깜빡인다 → 화면은 `proDisplayState`(지난번 상태 기억), 기능 판단은 `isPro`
- 사용자에게 보이는 고정 문자열 배열(요일 등)을 `Text(String)`으로 그리면 번역이 안 된다. 요일은 날짜에서 포맷터로 만들 것. (`String(localized: String.LocalizationValue(key))`로 번역표를 거치는 곳은 괜찮음 — 반복 설정·리포트 알림 요일)

### 흔들기 감지 (2026-11-26)

- SwiftUI 화면은 키보드가 없으면 첫 응답자가 없어 **시스템 흔들어 되돌리기(UndoManager 등록)가 반응하지 않는다.** SwiftData `isUndoEnabled`도 같은 이유로 기대하면 안 됨
- 직접 감지는 `UIWindow.motionEnded` 교체(`ShakeDetector`). 교체할 때 **원래 구현을 원래 selector로** 불러야 한다. 교환한 이름으로 부르면 UIResponder 기본 구현이 그 이름을 다음 응답자(`UIWindowScene`)에 넘겨 `unrecognized selector` 크래시
- 글자 입력 중 흔들면 시스템 「입력 실행 취소」 창이 포커스를 빼앗아, 포커스 이탈 자동 저장(v1.13)이 쓰던 글을 저장한다 (그대로 두기로 함)

### SwiftUI 애니메이션·스크롤 (2026-11-24, 타임블록 작업)

- `keyframeAnimator(initialValue:trigger:)`는 애니메이션이 끝나면 **initialValue로 돌아간다.** initialValue를 0이 아닌 값으로 주면 끝난 뒤 그 자리에 멈춤. 새로 생긴 뷰를 옆에서 들어오게 하려면 `@State` 시작값 + onAppear `withAnimation`으로
- List에서 Section에 붙인 modifier가 ForEach 줄까지 안 닿을 수 있음 → 줄에 직접. 또 ForEach의 `.animation(value: ids)` 페이드가 슬라이드를 덮음
- `.safeAreaBar` 안의 가로 `ScrollView`는 세로로 끝없이 늘어나 화면을 덮고 세로 스크롤을 막음 → 보이지 않는 한 줄로 높이를 정하고 overlay로 얹기
- 페이징 ScrollView의 `scrollPosition(id:)`는 init에서 `State(initialValue:)`로 시작 위치를 줄 것(onAppear면 맨 앞에서 시작해 튐). 사용자 스크롤과 코드 이동 구분은 `onScrollPhaseChange`의 이전 단계(interacting/decelerating)
- ScrollView 자식의 SwiftUI `DragGesture`/`LongPressGesture`는 스크롤을 막음 → UIKit `UIGestureRecognizerRepresentable`(UILongPressGestureRecognizer). 드래그로 같이 움직이는 뷰는 `coordinateSpace: .global`
- `.safeAreaBar`·`.scrollEdgeEffectStyle`은 ScrollView에 바로 붙이고 다른 modifier는 그 뒤
- 반복 애니메이션은 `phaseAnimator`가 1분마다 다시 그려도(`TimelineView(.everyMinute)`) 끊기지 않음

### iOS 26 `safeAreaInset(edge: .bottom)`과 스크롤 가장자리 흡수 (2026-09-12)

- `.safeAreaInset(edge: .bottom)`으로 하단에 여백을 선언하면, iOS 26이 이를 고정 컨트롤 영역으로 인식해 자동 스크롤 가장자리 블러/흡수 효과 영역을 그 크기에 비례해서 같이 키운다. 코드에서 `.scrollEdgeEffectStyle`를 top만 지정해도 TabView가 bottom 효과를 붙인다. 버퍼를 키우면(100→200) 할일 줄 탭 먹통 영역도 같이 커졌다.
- `.allowsHitTesting(false)`는 inset 안의 clear 뷰에만 적용되고, 시스템 `ScrollEdgeEffectView` 흡수 레이어는 그대로다. FAB를 지워도 먹통은 남았다.
- 하단 스크롤 가장자리 블러는 유지하면서 목록 스크롤 여백이 필요할 땐 `safeAreaInset`이 아니라 List 콘텐츠 안의 평범한 빈 행(`Color.clear` + `listRowBackground` clear)으로 준다. 투두 탭은 마지막 섹션에 120pt 빈 행.

### 위젯 자정 전환은 타임라인 엔트리로 (2026-09-18)

- WidgetKit은 자정에 `getTimeline`을 다시 부르지 않을 수 있다. 오늘 스냅샷만 넣고 `.after(내일)`에 의존하면 날짜가 안 바뀐 채 남을 수 있음.
- 오늘 엔트리 + **내일 00:00** 엔트리(그 날짜로 `loadTodaySnapshot(for:)`)를 한 타임라인에 넣는다. 주기 갱신은 그 다음 정책.

---

## 프로젝트 개요
- **브랜드:** 노크(Nock / nock.kr)
- **앱명:** 투두리포트
- **플랫폼:** iOS 네이티브 (iOS 26+)
- **포인트 컬러:** `#FD6845`
- **핵심 철학:** "앱에서 기록하고, 노션에 쌓아가세요"
- **역할 분리:** iOS 앱 = UI/로컬 상태, Next.js 백엔드 = Notion API 처리

---

## 기술 스택

### iOS 앱
- **언어:** Swift
- **UI:** SwiftUI (Liquid Glass, iOS 26 디자인 언어)
- **아키텍처:** MVVM
- **로컬 저장소:** SwiftData
- **네트워크:** URLSession (Core/Network/APIClient.swift 단일 창구)
- **인증:** Notion OAuth (ASWebAuthenticationSession)
- **결제:** StoreKit 2 (Apple IAP)
- **폰트:** Nanum Square Round
- **디버그:** 설정 → 개발자 옵션 → 동기화 큐 상태에서 pending/processing/failed 개수 실시간 확인 가능 (#if DEBUG 전용)

### 백엔드 (별도 레포)
- Next.js 14 App Router + Vercel
- Notion API 서버사이드 전용 호출

---

## 절대 원칙 (위반 금지)

0. **기존 코드 무단 변경 금지** — 요청하지 않은 기존 UI·로직·코드 구조·아키텍처(Picker 스타일, 레이아웃, 컴포넌트 설계, 함수 구조 등 모든 것)를 임의로 바꾸지 않는다. 구현 방식 변경이 불가피한 경우 반드시 먼저 이유를 설명하고 사용자 승인을 받은 후 진행한다.

0. **모듈 독립성 제1원칙** — 기능별(UI/백엔드/StoreKit 등) 완전 독립 모듈로 구현.
   하나를 수정해도 다른 기능에 영향이 없어야 한다.
   유지보수 용이성이 모든 설계 결정의 최우선 기준.

0. **백엔드-iOS 버전 호환성 제2원칙** — 백엔드는 항상 먼저 배포되고, iOS 업데이트는 사용자별로 며칠~몇 주씩 지연될 수 있다. "구버전 앱이 영원히 신버전 백엔드를 쏠 수도 있다"고 가정하고 설계한다.
   → API 응답 구조 변경 시 기존 필드 삭제·이름변경 금지 (추가만 허용)
   → 응답 형식을 크게 바꿔야 하면 deprecation 기간을 두고 신/구 필드 병행 제공
   → 호환 안 되는 변경이 꼭 필요하면 단계적 출시(Phased Release) 또는 API 버전 분기 고려

1. **Notion API는 iOS 앱에서 직접 호출하지 않는다**
   → 반드시 Next.js 백엔드 APIClient 경유
2. **외부 API 호출은 캐싱 레이어 경유**
   → CacheManager.swift 사용
3. **모든 쓰기는 SwiftData 먼저 (Offline-First)**
   → SwiftData 저장 → 화면 업데이트 → SyncQueue → 백그라운드 Notion 전송
   → 앱 닫혀도 큐는 SwiftData에 유지, 재실행 시 자동 처리
4. **Force unwrapping 금지** (`!` 사용 금지)
   → Optional binding 또는 guard let 사용
5. **@ObservableObject 사용 금지**
   → iOS 26 기준 @Observable macro 사용
6. **View에서 ViewModel 프로퍼티 직접 수정 금지**
   → 모든 상태 변경은 ViewModel 메서드를 통할 것
   → 예) `viewModel.isPresented = false` ❌ → `viewModel.dismiss()` ✅
7. **alert 상태 프로퍼티는 cancel/confirm 메서드 쌍으로 구현**
   → `showXxxAlert`, `xxxItem` 프로퍼티가 있으면 반드시 `cancelXxx()` / `confirmXxx()` 메서드도 함께 정의
   → View에서 alert 상태 프로퍼티 직접 수정 금지
8. **버전 제출 시 번역은 사용자가 요청하지 않아도 항상 함께 갱신한다**
   → 새 문자열은 하드코딩 금지 — `String(localized:)`로 감싸고 `Localizable.xcstrings`에 영어 번역까지 바로 채워 넣을 것 (사용자가 "영어도 해줘"라고 다시 말하지 않아도 됨)
   → 사용자에게 확인 없이 진행 가능한 항목: What's New 문구 자체의 번역 추가. 단, 코드 로직 변경이 필요하면 기존 원칙대로 먼저 확인
   → 새 무료 기능이 나올 때마다 페이월의 무료 기능 목록(`freeFeaturesSection`)도 같이 갱신할 것
   → **WhatsNew 팝업:** 팝업을 띄울 버전에만 `WhatsNewData.swift` 항목을 추가한다. 팝업이 없는 버전은 항목을 추가하지 않고 `CHANGELOG.md`와 [nock.kr/changelog](https://www.nock.kr/changelog)로만 알린다. `showsPopup: false` 항목을 배열 맨 앞에 추가하면 검색 탭·인라인 편집 말풍선 표시 조건(`lastSeenWhatsNewVersion == whatsNewReleases.first?.id`)이 깨지므로 금지. 인앱 `WhatsNewView` 목록은 호출되지 않으며, 설정 > 업데이트 내역은 외부 링크다.

---

## 로컬라이제이션 (필수 체크)

사용자에게 보이는 문자열을 추가·수정한 작업에서는 커밋 전에 항상 확인할 것.

- 신규 문자열 → `Localizable.xcstrings`에 en 번역까지 함께 등록
- 기존 문구 수정 → 키가 바뀐 것이므로 en 번역을 새 키에 다시 등록하고, 더 이상 쓰이지 않는 옛 키는 삭제
- 한글 하드코딩 금지. 접근성 라벨(`accessibilityLabel`)도 예외 없음
- 날짜·시각·숫자·통화는 지역 설정 기반 포맷터 사용. 형식 문자열 하드코딩 금지
- 영어 문구는 iOS 표준 톤으로 간결하게. 같은 메뉴/화면 안에서는 길이와 어투를 맞출 것
- 작업 보고 시 추가·수정·삭제한 문자열 키 목록을 함께 알릴 것

**문체 (한국어, 2026-11-29 확정 — 두 갈래):**
- **앱 안내 = 해요체(가벼운 높임말):** 오류·확인창·설정·페이월·잠금 안내·토스트·업데이트 팝업·온보딩·내보내기 창 설명. 예) 「저장하지 못했어요. 다시 시도해 주세요.」 「이 할 일을 삭제할까요?」 「루틴 기록은 Pro 기능이에요」
- **리포트가 나에게 하는 말 = 반말:** 리포트 카드 안 문장·빈 상태 응원, 내보내기 이미지 내용, 다짐·한 줄 리뷰 입력칸 안내. 예) 「일요일이 가장 빛났어!」 「이번 달을 한 줄로 남겨 볼래?」
- 합쇼체(「~습니다」)는 새 문구에 쓰지 않음. 행동 요청은 「~해 주세요」(띄어 씀)
- 버튼·메뉴·제목 라벨은 명사형 또는 짧은 동사형 (문체 규칙 대상 아님)
- 영어는 기존대로 iOS 표준 톤, 간결하게

> String Catalog: `Localizable.xcstrings` (`sourceLanguage: ko`, 지원 `ko`/`en`). SwiftUI는 문자열 리터럴이 곧 키이므로, 한글 문구를 바꾸면 기존 en 번역이 끊기고 고아 키가 남는다.

---

## 프로젝트 구조

```
TodoReport/
├── Core/                          # 기반 레이어 (신중하게 수정)
│   ├── Network/
│   │   └── APIClient.swift        # 백엔드 호출 단일 창구
│   ├── Auth/
│   │   └── NotionAuth.swift       # OAuth 처리
│   ├── Repository/
│   │   ├── DataRepository.swift   # protocol 정의
│   │   ├── NotionRepository.swift # 노션 사용자
│   │   ├── LocalRepository.swift  # 로컬 모드 (SwiftData)
│   │   └── RepositoryFactory.swift
│   ├── Sync/
│   │   ├── SyncQueue.swift        # 미처리 작업 대기열 (SwiftData)
│   │   └── SyncManager.swift      # 큐 처리 / 재시도 / 상태 관리
│   ├── Cache/
│   │   └── CacheManager.swift     # SwiftData + TTL 캐싱
│   ├── Notion/
│   │   ├── CategoryNotionSync.swift   # 카테고리 select/status 옵션 동기화
│   │   └── TodoPropsMappingAutoFill.swift
│   └── Logging/
│       └── AppLogger.swift        # 파일 기반 로그 (Documents/app_logs.txt, 500KB 자동 트림)
│
├── Features/                      # 기능별 완전 독립 모듈
│   ├── Todo/                      # 투두 (무료)
│   ├── QuickCapture/              # 빠른 캡처 플로팅 시트 (무료)
│   ├── Search/                    # 할일 검색 (무료, 로컬 SwiftData)
│   ├── DailyReport/               # 데일리 리포트 (무료)
│   ├── WeeklyReport/              # 주간 리포트 (유료)
│   ├── MonthlyReport/             # 월간 리포트 (유료)
│   ├── Planner/                   # 멀티 플래너 (유료)
│   ├── RecurringTodo/             # 반복 투두 (유료)
│   ├── TimeBlock/                 # 타임블록 탭 (유료, 로컬 전용 TimeBlockItem)
│   ├── Subscription/              # 구독 관련 UI
│   │   ├── SubscriptionManager.swift     # StoreKit 2, isPro, 만료 감지
│   │   ├── PaywallView.swift             # 구독 유도 화면
│   │   ├── PlannerDowngradeView.swift    # 구독 만료 시 플래너 선택
│   │   └── PlannerDowngradeViewModel.swift
│   └── Category/                  # 카테고리 관리 (무료, SwiftData + 노션 옵션 동기화)
│
├── Widget/                        # 홈 화면 위젯 (별도 Extension Target)
│   ├── TodoWidgetBundle.swift     # 진입점
│   ├── SmallWidget.swift          # 완료율 + ＋ 버튼
│   ├── MediumWidget.swift         # 투두 목록 + 체크박스
│   ├── LargeWidget.swift          # 전체 목록
│   └── WidgetDataProvider.swift   # App Group으로 앱과 데이터 공유
│
├── Shared/                        # 공통 UI
│   ├── Components/
│   │   ├── NockButton.swift
│   │   ├── NockCard.swift
│   │   └── NockTextField.swift
│   └── Theme/
│       ├── Colors.swift           # Color.nockOrange = #FD6845
│       └── Typography.swift
│
└── App/
    └── TodoReportApp.swift
```

---

## 각 Feature 모듈 구조 패턴

모든 Feature는 아래 3파일 패턴을 따른다:

```
FeatureName/
├── FeatureNameView.swift       # SwiftUI View (UI만)
├── FeatureNameViewModel.swift  # @Observable, 상태 관리
└── FeatureNameService.swift    # APIClient 호출, 데이터 처리
```

**예시 (Todo):**
```swift
// TodoViewModel.swift
@Observable
final class TodoViewModel {
    var todos: [Todo] = []
    var isLoading = false

    private let service = TodoService()

    func fetchTodos(for date: Date) async {
        isLoading = true
        defer { isLoading = false }
        todos = await service.fetchTodos(for: date)
    }
}
```

---

## 데이터 모델

### Todo
```swift
struct Todo: Identifiable, Codable {
    let id: String
    var title: String
    var memo: String?              // 투두 메모 (Notion 페이지 텍스트 블록)
    var isCompleted: Bool
    var date: Date
    var categoryId: String?
    var notionPageId: String
}
```

### DailyReport
```swift
struct DailyReport: Identifiable, Codable {
    let id: String
    let date: Date
    var review: String             // 하루 리뷰
    var completionRate: Double     // 로컬 계산값
    var dayRating: DayRating?      // 별점
    var photoURLs: [String]        // v2 대비 (항상 [] 반환)
    var notionPageId: String
}

enum DayRating: String, CaseIterable, Codable {
    case one   = "⭐"
    case two   = "⭐⭐"
    case three = "⭐⭐⭐"
    case four  = "⭐⭐⭐⭐"
    case five  = "⭐⭐⭐⭐⭐"
}
```

### Category
```swift
struct Category: Identifiable, Codable {
    let id: String
    var name: String
    var colorHex: String       // 기본 #FD6845
    var icon: String           // 기본 tag.fill
    var status: CategoryStatus // active / archived / completed(v2)
    var plannerId: String?
    var notionOptionId: String?
    var notionOptionName: String?
}
```

**노션 연동 플래너:** `CategoryNotionSync`가 투두 DB select/status 옵션과 동기화.
- 이름 일치 → 병합, 노션 전용 신규 옵션 → 앱 카테고리 자동 추가
- **삭제** → 노션 옵션도 삭제 (`remove-select-option`)
- **노션에서 옵션 삭제** → 앱 카테고리도 삭제, 할 일은 미분류 (2.2.0. 앱에서 연결한 지 5분 안·연결 2개 이상 전부 없음이면 건너뜀)
- **보관** → 앱만 숨김, 노션 유지, 재실행 후 자동 활성화 없음

**색상 (로컬):** 기본값은 `Category.baseColors` 12색에서 미사용 우선 랜덤. 편집 시 12색 그리드 + `ColorPicker`로 직접 선택(v1.09). 대비는 `readableForeground` / `readableText(on:)` (`Common/Colors.swift`). (옛 팔레트 세트는 제거·`docs/archive/` 보관)

---

## 데이터 레이어 — Repository 패턴

ViewModel은 저장 위치를 몰라도 된다. DataRepository 프로토콜만 바라본다.

```swift
// protocol 정의
protocol DataRepository {
    func fetchTodos(for date: Date) async throws -> [Todo]
    func saveTodo(_ todo: Todo) async throws
    func fetchDailyReport(for date: Date) async throws -> DailyReport?
    func saveDailyReport(_ report: DailyReport) async throws
}

// 노션 연결 사용자
final class NotionRepository: DataRepository { ... }

// 로컬 모드 사용자 (SwiftData)
final class LocalRepository: DataRepository { ... }
```

**ViewModel에서 사용:**
```swift
@Observable
final class TodoViewModel {
    private let repository: DataRepository  // 어떤 구현인지 모름

    init(repository: DataRepository = RepositoryFactory.current) {
        self.repository = repository
    }
}
```

**Repository 전환:**
```swift
// RepositoryFactory.swift
final class RepositoryFactory {
    static var current: DataRepository {
        UserDefaults.standard.bool(forKey: "notionConnected")
            ? NotionRepository()
            : LocalRepository()
    }
}
```

---

## 계정 구조

| 사용자 유형 | 인증 | 데이터 저장 |
|---|---|---|
| 노션 사용자 | Notion OAuth | Notion DB |
| 로컬 사용자 | 없음 (앱만 사용) | SwiftData (기기) |

> 별도 앱 계정 로그인(Sign in with Apple 등) 없음. Notion OAuth는 노션 연결 선택 시에만 필요.
> Apple IAP 구독이 Apple ID에 묶임 → 기기 변경 후 구독 복원 가능.

---



```swift
// Core/Network/APIClient.swift 의 단일 창구만 사용
// 직접 URLSession 호출 금지

let todos = try await APIClient.shared.get("/api/notion/todo", params: ["date": date])
let _ = try await APIClient.shared.patch("/api/notion/todo/\(id)", body: ["완료": true])
```

---

## SyncQueue 사용 패턴 (Offline-First)

```swift
// 모든 쓰기는 이 패턴을 따른다

// ❌ 금지: Notion 응답 기다리며 화면 블로킹
let result = try await notionAPI.createTodo(todo)
todos.append(result)

// ✅ 올바른 방법: 로컬 먼저, 백그라운드 동기화
// 1. SwiftData 즉시 저장
context.insert(todo)
try context.save()

// 2. UI 즉시 업데이트
todos.append(todo)

// 3. SyncQueue 백그라운드 처리
SyncManager.shared.enqueue(.createTodo(todo))
// → 인터넷 있으면 즉시 전송 시도
// → 없거나 실패하면 SwiftData 큐에 보관
// → 앱 재실행 or 인터넷 연결 시 자동 재처리
```

---

## SyncQueue 아키텍처 원칙

**원칙 1: 동기화 작업은 selectedPlanner(UI 상태)에 절대 의존하지 않는다**

SyncQueue는 백그라운드·포그라운드 전환, 앱 재실행 시 처리되므로 실행 시점에 selectedPlanner가 달라져 있을 수 있다.
→ 반드시 `todo.plannerId` 기준으로 `PlannerService.shared.store`에서 해당 플래너를 직접 조회한다.

```swift
// ❌ 금지: UI 상태에서 읽기
let token = PlannerService.shared.selectedPlanner?.resolvedNotionToken

// ✅ 올바른 방법: 큐 항목의 plannerId 기준 조회
guard let planner = PlannerService.shared.store.first(where: { $0.id == item.plannerId }),
      let token = planner.resolvedNotionToken else { return }
```

**원칙 2: `TodoItem.update(from:)`은 사용자 편집 가능 필드만 업데이트한다**

다음 필드는 각 담당 로직이 단독 관리하므로 `update(from:)`에서 절대 덮어쓰지 않는다:
- `notionPageId` — SyncQueueProcessor.updateNotionPageId()가 세팅
- `notionRelationLinked` — NotionRelationLinker / updateTodo(dateChanged) 관리
- `notionCreatedAt` — Notion에서 내려온 값만 신뢰 (upsertFromNotion에서 직접 세팅)
- `plannerId` — 생성 시 고정, 플래너 이동 기능 구현 시 별도 메서드로 처리

**원칙 3: 로컬(Notion 미연결) 플래너 할일은 SyncQueue에 enqueue하지 않는다**

- `SyncQueueManager.isPlannerNotionConnected(_:)` — `plannerId` nil / store 미존재 / `!isNotionConnected` → false
- `private enqueue()` 진입 시 미연동이면 **enqueue 스킵** (로컬 전용 플래너는 Notion push 불필요)
- Processor 플래너 스킵 시 `retryCount` 상한(3회) 후 queue item 삭제 — 무한 루프 방지
- init 시 `clearUnprocessableQueueItems()` — 미연동 플래너 orphan pending 정리

---

## Notion sync 원칙 (투두 탭)

**날짜 이동 (`selectedDate` 변경):** 로컬 SwiftData만 조회 — **Notion sync 없음**
→ `TodoViewModel.fetchLocalTodos(for:)`

**Notion → 앱 pull 실행 시점:**
- 콜드 스타트 (`onAppear` — 당일 로컬 비어 있으면 즉시, 있으면 `onAppear` 디바운스 sync 유지)
- **5분 이상** 백그라운드 후 포그라운드 복귀 (`AppForegroundCoordinator` → `handleForegroundRefresh`)
- pull-to-refresh (명시적)
- 플래너 전환 (`switchPlanner`)

→ `TodoViewModel.syncFromNotion(for:)` → `TodoService.syncTodosFromNotion(for:)`

**pull 반영 원칙 (`upsertFromNotion`, v1.0.7~):**
- Notion 응답에 **없다는 이유만으로 로컬 삭제하지 않음** (부재 ≠ 삭제; 노션 웹 삭제 정리는 웹훅 후속)
- insert 직전 `notionPageId` 재확인 → 있으면 기존 레코드 갱신 (새 UUID 생성 금지)
- pending 큐·최근 60초 `localModifiedAt` 항목은 pull이 덮어쓰지 않음
- 매칭·insert·relation enqueue는 **대상 `plannerId`만** 처리

**앱 → Notion push:** 기존과 동일 — 쓰기 즉시 SwiftData 저장 후 SyncQueue 백그라운드 전송

**Notion 날짜 변경 반영:**
- `upsertFromNotion` — pageId 매칭 시 `applyNotionDate`로 로컬 date 갱신
- B일 화면에서 refresh 시 해당 항목 pull·반영

---

## TodoViewModel fetch 구조

| API | 용도 |
|---|---|
| `fetchLocalTodos(for:)` | 로컬 DB만 조회 — **날짜 이동** 시 사용 |
| `syncFromNotion(for:)` | local fetch + Notion pull — **위 pull 시점**에만 |

~~`performFetchTodos` / `fetchTodos`~~ — **제거됨** (v1.0.1)

- `localFetchTask` — 날짜 연타 시 cancel 후 재시작
- `notionSyncTask` — sync 중 cancel·stale date guard (`selectedDate` 일치 확인)

---

## 유료 기능 게이팅 패턴

```swift
// 유료 기능 진입 전 항상 체크
guard SubscriptionManager.shared.isPro else {
    // 구독 유도 화면 표시
    showProPaywall = true
    return
}
```

**유료 기능 목록:**
- 노션에 리포트 저장하기 (주간/월간)
- 멀티 플래너 (2개 이상)
- 카테고리 필터 2개 이상 선택
- 반복 투두
- 타임블록 탭 전체 + 리포트 집중 시간·집중한 시간 카드 (v2.0.0)

---

## 네비게이션 바 구조

```
투두 탭:
좌측: 플래너 이름 ▼ (탭 → 플래너 전환)
우측: ⋯ (탭 → 네이티브 Menu 보기 옵션)

보기 옵션 (Menu):
  Section 1 — Toggle 4개 (시스템 체크마크, 「체크 = 보인다」통일)
  - ✓ 완료된 할일 보기   ← hideCompleted를 View에서 뒤집어 바인딩
  - ✓ 할일 메모 보기     ← showMemo
  - ✓ 설정 시간 보기     ← showScheduledTime (기본 true, UserDefaults 키 없을 때)
  - ✓ 카테고리 아이콘으로 보기 ← showCategoryChipIcon (기본 꺼짐, `todoShowCategoryChipIcon`)
  Section 2
  - 카테고리 설정        ← Button, systemImage "tag" (시트)
```

**카테고리 관리 진입 두 곳 (툴바 배치가 다름, 2026-09-12):**
- 투두탭 ⋯ → 「카테고리 설정」시트: `CategoryView(presentsAsSheet: true)` — **왼쪽 「편집」, 오른쪽 「+」**. 뒤로가기 없음.
- 설정 → 플래너 → 「카테고리 관리」push: `CategoryView(plannerId:)` 기본값 — **왼쪽 `<`, 오른쪽 「편집」+「+」**. 시트 플래그를 넘기지 않음.

**보기 옵션 규칙:** 앞으로 보기 on/off는 `Toggle`로만 추가한다. 아이콘+동작 문구 `Button`은 시도 후 되돌림 — iOS 메뉴 아이콘 슬롯이 1개라 체크마크와 충돌하고, 문구가 「동작」인지 「상태」인지 헷갈림.

**카테고리 필터 바 (2026-09-21 peek, 2026-09-23 기억하기):** 칩 가로 스크롤 — 맨 앞 `line.3.horizontal.decrease` 메뉴가 **지속 필터**(`selectedCategoryFilter`, 전체/카테고리/미분류 토글, 2개 이상은 Pro). 칩 탭은 **peek**(`peekCategoryId`)라 필터를 바꾸지 않음. 필터 인 주황 점은 캡슐 안 아이콘/텍스트 쪽. 칩이 아이콘 모드여도 필터 메뉴 버튼은 그대로. 달력 범례(`categoryLegendChip`)는 별개. 새 할일 자동 카테고리는 peek 실제 카테고리 우선, 없으면 화면 필터가 실제 카테고리 1개일 때만. 메뉴 맨 아래 「필터 기억하기」는 기본 꺼짐·앱 공통. 켜면 플래너별 원본만 `UserDefaults.standard`에 남긴다. peek는 저장하지 않는다.

**화면 표시용 필터는 `effectiveCategoryFilter`만 읽을 것. `selectedCategoryFilter`를 화면에서 직접 읽으면 무료 제한이 뚫림.** 구독 확인 후 Pro가 아니고 원본이 2개 이상이면 `effectiveCategoryFilter`는 전체다. 저장·복원·삭제·보관·숨김 정리는 원본(`selectedCategoryFilter`)만 다룬다.

**TodoRow 레이아웃 (2026-09-12 확정, 인박스와 통일):** 체크 원–제목 `HStack` spacing 8, 행 `.padding(.vertical, 6)`, `listRowInsets` top/bottom 3·leading/trailing 24 → **한 쪽 9pt**. 메모는 제목 아래 14pt regular·secondary·최대 2줄 — `TodoRow`와 인박스 `InboxTodoRow` 동일. 인박스 List는 `.listRowSeparator(.hidden)`.

**TodoRow 설정 시간:** `showScheduledTime`이 켜지고 `scheduledTime`이 있을 때 행 trailing에 시간 태그(`[시계] [시각] [종(bell, alarmOffset 있을 때만)]`) 표시. 배경 `secondarySystemGroupedBackground`, 글자 `primary.opacity(0.62)` — `TodoScheduledTimeTagStyle`. 고정은 제목 옆 `pin.fill`(accent). 시각은 지역 설정 포맷(`.dateTime.hour().minute()`).

**플래너 선택 시트 (`PlannerSelectionSheet`, 투두탭 왼쪽 이름 탭):** 제목 「플래너」, trailing 「완료」, medium detent. 카드 이름 아래 상태: 「노션에 연결됨」/「기기에 저장」/잠기면 「읽기 전용」. 상태 글씨는 메모와 같이 14pt regular·secondary. 설정 플래너 상세 헤더도 문구만 「기기에 저장」(caption 유지).

---

## 날짜 이동 (투두 탭)

```
날짜 좌측 화살표/공간 탭 → 이전 날
날짜 우측 화살표/공간 탭 → 다음 날
날짜 텍스트 탭           → 달력 피커
화면 가장자리 엣지 스와이프 → 이전/다음 날 (`edgeSwipeNavigation`, 스크롤 우선)
```

날짜가 바뀌면 할 일 줄·리포트 카드가 방향대로 슬라이드(`DaySlide`, v2.0.0). 타임블록·리포트 탭도 같은 방식.

`DateNavigationRow`는 List/ScrollView `.safeAreaBar(edge: .top)` 높이 40 + `.scrollEdgeEffectStyle(.soft, for: .top)` (리포트 탭 동일). `safeAreaInset`은 스크롤 엣지 블러를 못 받음. **하단 스크롤 여백은 `safeAreaInset(edge: .bottom)` 금지** — iOS 26이 흡수 영역을 같이 키워 할일 줄 탭이 먹통이 됨. List 콘텐츠 안 빈 행으로 준다 (「핵심 학습」).

---

## 투두 아이템 제스처

```
탭 (체크박스 영역)          → 완료/미완료 토글
탭 (제목)                   → 인라인 제목 수정 (`TodoInlineTitleEditor`)
우로 스와이프 (풀스와이프)   → 고정(isPinned 토글)
좌로 스와이프               → [내일하기(sunrise)] [날짜 변경] [삭제] — Label+`.labelStyle(.iconOnly)` (화면 아이콘만, title은 접근성)
  (일반: 삭제 확인 alert / 반복: 반복 삭제 alert)
길게 누르기                 → 컨텍스트 메뉴 (편집 / 고정 / 내일하기 / 날짜 변경 / 인박스로 보내기 / 삭제) — `TodoRowAction` 카탈로그. 「인박스로 보내기」는 메뉴만. 반복 할일은 이 할일만 / 이후 반복 모두 해제하고 보내기 (`d7d13df`)
```

---

## 완료율 계산 원칙

```
// 로컬에서 즉시 계산 (Notion 응답 기다리지 않음)
var completionRate: Double {
    guard !todos.isEmpty else { return 0 }
    return Double(todos.filter(\.isCompleted).count) / Double(todos.count)
}
// 이후 백그라운드에서 Notion 비동기 저장
```

---

## Notion 속성 매핑

속성명 변경 시 이 목록만 수정 (iOS 코드 변경 불필요):

| 앱 내부 키 | Notion 속성명 |
|---|---|
| review | 하루 리뷰 |
| dayRating | 별점 |
| photoURLs | 사진URL (v2) |
| completionRateApp | 완료율_앱 |

> Notion 속성명은 언어 설정과 무관하게 한국어 고정.
> (속성명 변경 시 기존 사용자 데이터 연결 끊김)

---

## 코딩 컨벤션

- **접근 제어:** 모든 프로퍼티/메서드에 명시 (private, internal, public)
- **비동기:** async/await 사용 (completion handler 금지)
- **에러 처리:** throws + do-catch (fatalError 금지)
- **주석:** 복잡한 로직에만 한국어 주석
- **파일당 타입:** 1파일 1타입 원칙
- **MVVM:** View에 비즈니스 로직 작성 금지 → ViewModel로 이동

---

## 자주 실수하는 것들

```swift
// ❌ 금지
@StateObject var viewModel = TodoViewModel()  // ObservableObject 구 방식
let result = try! service.fetch()             // Force try
let value = optional!                         // Force unwrap

// ✅ 올바른 방법
@State var viewModel = TodoViewModel()        // @Observable 새 방식
guard let result = try? service.fetch() else { return }
guard let value = optional else { return }
```

---

## 알려진 패턴 / 주의사항

**삭제·되돌리기 원칙 (2026-11-26)**

- 모든 삭제에는 **확인 창 또는 「실행 취소」 중 최소 하나**가 있어야 한다
- **빠른 삭제**(스와이프·메뉴 한 번)는 확인 창 없이 바로 지우고 「실행 취소」 배너 + 흔들기로 되돌린다
- 「무엇을 지울지」 고르는 창(반복 할 일 범위)은 확인이 아니라 선택이라 유지한다
- **무거운 삭제**(여러 개, 반복 이후 모두, 카테고리·플래너)와 편집 화면 안 삭제는 확인 창을 유지한다
- 되돌리기는 직전 1개만. 되돌릴 때도 각 기능의 평소 서비스 함수를 거쳐 노션·알림·위젯이 같은 경로를 탄다

**Form 한 행에 버튼이 2개 이상**

한 행에 버튼이 2개 이상이면 탭 한 번에 전부 실행된다. 각 버튼에 `.buttonStyle(.borderless)`나 `.plain`을 붙인다. 알림 직접 입력 행의 「없음」/「완료」에서 확인 (2026-09-23).

**로컬 StoreKit 트라이얼 (Xcode Run)**

- Scheme LaunchAction은 `노션품은 투두x리포트.storekit`을 StoreKit Configuration으로 씀. 연간(`kr.nock.todoreport.pro.yearly`)에 7일 무료(`paymentMode: free`, `P7D`)가 들어 있음. 월간은 없음
- Xcode로 실기기/시뮬레이터에 설치하면 이 파일을 본다. TestFlight·App Store는 Scheme을 무시하고 ASC 실상품을 본다 (ASC 연간 트라이얼은 이미 승인·작동)
- 로컬 파일에 intro가 비어 있으면 `introductoryOffer == nil` → CTA 「구독 시작하기」. 코드 버그가 아니라 테스트 설정 누락으로 보면 된다

**외관 모드 설정 (`appColorScheme`)**

- `@AppStorage("appColorScheme") private var appColorScheme: String = "system"`
- 값: `"system"` / `"light"` / `"dark"`
- 루트 `Group`에 `.preferredColorScheme()` 적용
- `PaywallView`는 이 설정과 무관하게 항상 `.preferredColorScheme(.dark)` 고정

**Notion OAuth (`NotionAuthManager`)**

- `ASWebAuthenticationSession` + `prefersEphemeralWebBrowserSession = true` — 매 연결마다 ephemeral 브라우저 세션 (계정 삭제·연동 초기화 후 Notion 로그인 화면부터 시작).
- `callbackURLScheme: todoreport` — 백엔드 callback HTTP 302 → `todoreport://auth/callback` / `auth/error`.
- completion handler → `handleCallback` → `secondaryOAuthCompletion(token)`. `TodoReportApp.onOpenURL` fallback 유지.
- 사용자 취소: `ASWebAuthenticationSessionError.canceledLogin` → `oAuthCancelledCompletion?()`.
- 마지막 Notion 연동 플래너 삭제/연동 초기화·계정 삭제 시 `revoke` + `signOut()` (다른 연동 플래너 있으면 signOut 생략). ~~`clearWebCookies`~~ — ephemeral 세션으로 불필요.
- ~~재인증 시 이전 토큰 자동 무효화~~
- → **정정 (2026-07-10):** 재인증 자체는 안전함 (Notion 동의 화면에서 기존 페이지 체크를 유지한 경우). 실제 문제는 두 가지였음:
  (1) 앱의 "연동초기화"가 명시적으로 revoke API를 호출하면 워크스페이스 공유 권한 전체가 끊김 (Notion이 사용자+Integration당 권한 상태를 하나만 관리하기 때문)
  (2) Notion OAuth 재동의 화면에서 기존에 체크돼 있던 페이지를 사용자가 직접 해제하면 그 페이지 접근이 즉시 빠짐 (앱 코드가 관여 못 하는 영역, Notion 자체 동작)
  NotionWorkspaceConnection 구조(1단계+2단계, 2026-07-10 커밋 15c9a98)는 (1)을 막는 안전장치로 여전히 유효함 — 마지막 참조 플래너가 아니면 revoke 자체를 스킵함. (2)는 코드로 방지 불가, OAuth 진입 전 안내 문구로만 완화 가능.
  멀티플래너 UI는 아직 숨김 상태 유지 (복원은 다음 세션 예정). 상세: `V2-IDEAS.md` §Notion 토큰 끊김.

**멀티 플래너 — 플래너마다 독립 Notion DB 세트**

- 플래너 1개 = **투두 DB 1 + 리포트 DB 1 + Notion 워크스페이스 연결(`NotionWorkspaceConnection`, 동일 워크스페이스는 플래너 간 공유)** 묶음. `PlannerService`·`SyncQueue`·리포트 저장은 **항상 `todo.plannerId` / `selectedPlanner` 기준**.
- **같은 Notion 워크스페이스**에 DB가 여러 개여도, 플래너 B를 **다른 DB 세트**에 연결하는 것은 지원 시나리오. 다만 사용자가 **플래너 전환·DB 선택을 혼동**하면 다른 플래너에서 저장/동기화 실패(404 등)·설정 화면 DB 이름 미표시처럼 보일 수 있음.
- **원칙:** DB 세트(투두+리포트)당 플래너 1개. 두 플래너에 동일 DB 중복 연결 비권장.
- **운영 Q&A (사용자 가이드):** `SPEC.md` §6 멀티 플래너 — 「멀티 플래너 + 노션 DB (Q&A · 가이드)」 참고.
- **개발 시:** `isNotionConnected`만으로 리포트 저장 가능 여부 판단하지 말 것 — `notionReportDBId`·`resolvedNotionToken` 유효성도 필요 (향후 UX 개선 후보).

**AutoFocusTextField — Dynamic Type + 한글 IME + 자동 포커스**

투두 인라인 입력 등 한글 조합이 필요한 곳은 SwiftUI `TextField` 대신 `AutoFocusTextField`(UIKit)를 쓴다.
고정 `UIFont.systemFont(ofSize:)`를 쓰면 인접 SwiftUI `Text(.body)`보다 작아 보이므로, 본문 입력은 `textStyle: .body`로 맞춘다.

```swift
// ❌ 고정 pt — 시스템 글자 크기 변경 시 투두 행과 불일치
AutoFocusTextField(text: $title, placeholder: "새 투두", font: .systemFont(ofSize: 17))

// ✅ SwiftUI .body와 동일 스케일 (Dynamic Type 연동)
AutoFocusTextField(text: $title, placeholder: "새 투두", textStyle: .body)
```

편집 시트 제목 등 본문보다 큰 필드는 `textStyle: .title3` 등으로 지정한다 (`TodoEditFormView` 제목). `autoFocus: false`면 등장 시 자동 포커스 없음.

**자동 포커스 동작 (2026-07-24):**
- 인스턴스당 1회: `didMoveToWindow`에서 즉시 `becomeFirstResponder`, 실패 시 ~2초(0.03s×67) 재시도. window 이탈·deinit 시 재시도 취소.
- 인라인 「투두 추가」는 `focusEpoch`(UUID) + `.id(epoch)`로 추가마다 fresh 인스턴스 — 탭 전환 재부착만으로는 자동 포커스 안 함.
- 콜드 스타트: `KeyboardPrewarmer.scheduleAfterLaunch()`(루트 onAppear, ~2.5초 뒤)로 키보드 세션 프리웜. 즉시 프리웜은 메인 스레드 ~1초 블로킹으로 시작 직후 스크롤 먹통을 유발해 지연 실행.
- 탭 이탈(`selectedTab != .todo`): `isAdding` 해제 + `resignFirstResponder`로 first responder 잔류 방지.

**할일 검색 — `MainTabCoordinator` pending 확장**

검색 결과는 Feature 내부에서 날짜/시트를 직접 열지 않는다. `TodoSearchViewModel.openResult`가 플래너만 맞춘 뒤 코디네이터에 위임한다. 결과는 `SearchResultItem` (`.todo` / `.review`).

- `openTodo(on:highlightTodoId:expandDailyReport:)` — `pendingTodoDate` + `pendingHighlightTodoId` → 투두 탭이 `navigateToDate` 후 `scrollTo`·accent 하이라이트 (~1.2초). `TodoViewModel.navigationRevealTodoId`로 완료 숨김·카테고리 필터·peek 중이어도 대상 행을 목록에 노출. 리포트 그래프·카테고리 펼친 목록 행 탭은 `openTodoFromRow`가 `entry.date`/`entry.id`로 호출(v1.16). 리포트 타임라인 날짜 탭은 `openTodo(on:)`만 호출(highlight nil). `expandDailyReport: true`면 `expandDailyReportToken` 증가 → `DailyReportCard`가 1회 펼침(헤더 탭 접기/펼치기는 그대로)
- `openInbox(highlightTodoId:)` — `pendingInboxHighlightTodoId` → 투두 탭이 `showInboxSheet` + `InboxView(highlightTodoId:)`. tray는 highlight nil이라 기존과 동일
- 인박스 하이라이트: 세그먼트 전환 → 버킷 펼침 → `loadMore` 최대 40회 → `scrollTo`. `didConsumeHighlight`로 1회만

**SwiftUI View에서 live 데이터 읽기 — stale 스냅샷 주의**

`let planner: Planner`처럼 value type을 상수로 들고 있으면 저장 후 dismiss 없이는 UI가 갱신되지 않는다.
`@Observable` 서비스에서 매 render마다 조회하는 computed property 패턴을 사용한다.

```swift
// ❌ 금지: init 시점 스냅샷 — 노션 연결 완료 후에도 "연결하기" 버튼이 그대로 보임
private let planner: Planner

// ✅ 올바른 방법: PlannerService.shared는 @Observable, store 변경 시 자동 re-render
private var currentPlanner: Planner {
    PlannerService.shared.store.first(where: { $0.id == plannerId }) ?? initialPlanner
}
```

**ModelContainer 초기화 실패 — in-memory 폴백 금지**

`isStoredInMemoryOnly: true` 폴백은 데이터 소멸을 조용히 감추고, 사용자는 데이터가 사라진 줄 모른다.
→ DEBUG: `fatalError`로 즉시 크래시, Release: `PersistenceErrorView` 표시 후 정상 플로우 차단.

```swift
// ❌ 금지: 조용한 in-memory 폴백
} catch {
    container = try! ModelContainer(for: schema, configurations: inMemoryConfig)
}

// ✅ 올바른 방법
} catch {
    #if DEBUG
    fatalError("[Persistence] 초기화 실패: \(error)")
    #else
    initializationError = error  // → TodoReportApp에서 PersistenceErrorView 표시
    #endif
}
```

**구독 만료 감지 — 상태 기반 멱등 체크 (evaluateSubscriptionState)**

기존에는 `wasProBefore` 플래그로 "Pro→Free 전환 시점"을 감지했으나, 이 값이 메모리에만 존재해서 앱이 종료된 상태에서 구독이 만료되면 재실행 후 첫 체크에서 전환 자체가 감지되지 않는 버그가 있었음 (2026-07-11 발견·수정, 커밋 ab6021c).

`SubscriptionManager.updatePurchasedProducts()`는 이제 entitlement 상태 갱신만 책임지고 전환 감지 로직은 제거됨. 대신 `TodoReportApp.evaluateSubscriptionState()`가 앱 최초 실행 + `scenePhase == .active` 전환마다 호출되어 "지금 상태"만 보고 판단한다:

```swift
// TodoReportApp.evaluateSubscriptionState()
if SubscriptionManager.shared.isPro {
    PlannerService.shared.restoreAllPlanners()
    return
}
guard PlannerService.shared.activePlannerCount > 1 else { return }
ReportNotificationManager.shared.cancelAll()
showPlannerDowngrade = true
```

멱등적 구조라 몇 번을 다시 체크해도 같은 결과가 나옴 — 콜드 실행/포그라운드 복귀 어느 쪽이든 정확히 잡히고, 이미 다운그레이드된 상태에서 반복 팝업도 안 생김.

`PaywallViewModel.purchase()` / `restore()`도 성공 확인 직후 `PlannerService.shared.restoreAllPlanners()`를 직접 호출 — 재구독 시 앱 재시작 없이 즉시 복구됨.

**읽기 전용 플래너 — isReadOnly**

구독 만료 시 Pro 전용 플래너(2번째 이상)는 `isReadOnly = true`로 전환. 데이터는 보존, 편집만 차단.
- `PlannerItem.isReadOnly: Bool = false` (SwiftData lightweight 마이그레이션 자동 처리)
- `PlannerService.downgradeToFree(keepPlannerId:)` — 선택 플래너 외 전체 isReadOnly = true
- `PlannerService.restoreAllPlanners()` — 재구독 시 전체 isReadOnly = false
- `TodoViewModel`: `addTodo()`, `deleteTodo()`, `performSaveTodoEdit()` 진입 전 isReadOnly 체크 → `showReadOnlyAlert`
- `PlannerDetailView`: `List { ... }.disabled(currentPlanner.isReadOnly)` + 상단 잠금 배너. 이름/아이콘/노션설정 등 내용 수정만 차단.

**플래너 관리 화면 — PlannerManagementView (2026-07-11 신규, 커밋 56fb69a)**

설정 화면 플래너 섹션이 플래너 개수에 따라 분기됨:
- **1개**: 기존과 동일하게 그 플래너를 인라인 행으로 표시 + "+ 플래너 추가" 버튼
- **2개 이상**: `①` 현재 선택된 플래너 1행(탭하면 `PlannerDetailView`) + `②` 전체 플래너 아이콘을 겹쳐 쌓은 스택(최대 4개, 초과분은 "+N" 배지) + "플래너 관리" 텍스트 — 탭하면 `PlannerManagementView`로 이동. 이 경우 "+ 플래너 추가"는 관리화면 안으로 이동.

`PlannerManagementView` 구조:
- `PlannerItem.sortOrder: Double = 0` 필드로 정렬. `PlannerService.refreshStore()`는 `sortOrder` 오름차순 → 같으면 `createdAt` 오름차순(2차 정렬). 기존 플래너는 전부 sortOrder=0이라 createdAt 기준 기존 순서가 그대로 유지됨 — 백필 마이그레이션 불필요.
- `PlannerService.reorderPlanners(_ newOrder: [Planner])` — 드래그로 바뀐 순서를 0, 1, 2... 순차 재할당.
- `PlannerService.activePlannerCount` — `isReadOnly == false` 플래너 수 (다운그레이드 필요 여부 판단용).
- **비편집 상태**: 각 행은 순수 `NavigationLink`로 `PlannerDetailView` 이동 (표준 chevron). 읽기전용이면 disabled+dim. 선택된 플래너는 이름 옆에 작은 "사용중" 캡슐 태그로만 표시(인터랙션 없음, 순수 표시용) — 대표 플래너 전환은 이 화면에서 하지 않고 **홈 화면(투두 탭 상단 드롭다운)에서만** 가능.
- **편집 상태** (우상단 EditButton): 각 행 왼쪽에 커스텀 마이너스 원형 버튼(`.onDelete` 미사용, 탭 즉시 확인 alert — native reveal 2단계 문제 회피) + 오른쪽에 native `.onMove` 드래그 핸들.
- **스와이프 삭제**: 편집모드와 별개로 `.swipeActions`(휴지통 아이콘만)로 언제든 삭제 가능. 편집모드 마이너스 버튼과 공존(둘 다 같은 확인 alert·마지막 1개 가드 재사용).
- 삭제 확인 문구는 `Planner.deleteConfirmationMessage`(computed property, `PlannerDetailView`와 공용)로 노션연동/로컬 분기.
- `PlannerDetailView` 맨 아래에도 동일한 삭제 버튼 있음 (박스/카드 배경 없이 텍스트만 — `.listRowBackground(Color.clear)`). 두 군데서 삭제 가능하지만 확인 문구·로직은 공용.
- 신규 플래너 기본 이름은 온보딩과 동일한 풀 사용 (`PlannerService.defaultNamePool` — "내 플래너", "나의 할 일" 등 담백한 톤. 예전엔 "행복한 라마"류 형용사+동물 조합이라 온보딩과 톤이 안 맞았음). 아이콘 색 랜덤 배정은 시도했다가 되돌림 — 사용자가 사진으로 아이콘을 직접 선택하는 경우가 많아서 우선순위 낮다고 판단. **V2: 사용자가 색상 팔레트·아이콘을 직접 고르는 기능 검토 중** (현재 SF Symbol 아이콘 세트가 플래너와 무관한 것들이 많아 세트 자체 교체도 필요).

**노션 연결 해제 — resetNotionConnection (2026-07-11, 명칭·동작 변경, 커밋 56fb69a)**

- "연동 초기화" → **"노션 연결 해제"** 로 명칭 변경 (버튼/alert 타이틀/확인 버튼 전부).
- 예전엔 연동 해제 시 로컬 `TodoItem`/`DailyReportItem`을 전부 삭제했는데, 이제 **삭제하지 않고 노션 연결 필드만 초기화**함 — `notionPageId = ""`, `notionRelationLinked = false`, `notionLastEditedTime = nil`, `notionCreatedAt = nil`로 정리해서 "로컬 전용 투두"로 자연스럽게 전환 (`notionPageId == ""`가 코드 전반에서 로컬 전용 판별 기준).
- `SyncQueueItem` 삭제, 플래너 자체 연동 필드 초기화(`isNotionConnected = false`, 토큰/DB ID/매핑 nil)는 기존 그대로.
- alert 메시지도 실제 동작에 맞게 변경: "노션 연결이 끊어지며, 이 플래너는 로컬 플래너로 전환됩니다. 투두·리포트 데이터는 그대로 유지돼요."
- `deletePlanner()`(플래너 자체 삭제)는 이 변경과 무관 — 거기는 여전히 전체 삭제가 의도된 동작.

**⚠️ 발견된 버그 (미수정) — 노션 업로드 마이그레이션**

`PlannerMigrationViewModel.uploadToNotion()`이 `plannerId == nil`인 레거시 투두도 업로드 대상에 포함시키지만(`$0.plannerId == plannerId || $0.plannerId == nil`), `SyncQueueManager.enqueueTodoCreate()` 내부의 `isPlannerNotionConnected(_:)`가 `plannerId == nil`이면 무조건 `false`를 반환해서 큐에 안 들어가고 조용히 스킵됨. 리포트는 `DailyReportService.saveReport()`가 `selectedPlanner?.id`로 자동 보정해서 문제없음. 수정 방향: `uploadToNotion()`에서 `item.toTodo()` 호출 전에 nil `plannerId`를 마이그레이션 대상 플래너 ID로 채워주면 됨 (설계 완료, 다음 세션에 적용 예정).

**카테고리 노션 동기화 — CategoryNotionSync**

- 투두 DB `category`가 select/status로 매핑된 플래너만 동작 (`isSelectSyncEnabled`)
- `syncCategoriesByName`: 이름 일치 병합 + 노션 전용 신규 옵션 → 앱 카테고리 import
- **삭제** = SwiftData 삭제 + `onCategoryDeleted` → `remove-select-option`
- **보관** = `status = archived`만, 노션 옵션 유지, 보관 이름은 재병합·재import 제외
- 동기화 호출: 카테고리 관리 `fetchCategories`, 투두 `syncFromNotion` / 포그라운드·refresh, `TodoReportApp` 포그라운드
- 연결된 카테고리만 투두 Notion payload에 `categoryName` 포함 (`notionSyncName`)
- 1회 설정 시트·앱 사용 토글(`isEnabledInApp`)은 **사용하지 않음** (v1.5 폐기)

---

## 개발 우선순위 (MVP)

```
Phase 1 (핵심 기반)
  - Notion OAuth 연동
  - APIClient + Repository 패턴 구현
  - 온보딩 플로우 (웰컴 → 로컬/노션 선택)

Phase 2 (무료 핵심 기능)
  - 투두 기록 → Notion 저장
  - 빠른 캡처 (플로팅 ＋ 버튼)
  - 투두 메모
  - 데일리 리포트 (완료율 + 별점 + 리뷰)
  - 카테고리 관리

Phase 3 (위젯)
  - WidgetKit Extension 설정
  - App Group 데이터 공유
  - Small / Medium / Large 위젯
  - Interactive 체크박스

Phase 4 (유료 기능)
  - StoreKit 2 구독 (월간 + 연간)
  - 주간/월간 리포트 자동 생성
  - 멀티 플래너
  - 반복 투두
  - 다른 날 투두 확인

Phase 5 (출시)
  - App Store Connect 설정
  - Privacy Policy / Terms of Service
  - 심사 제출
```

- [x] Phase 1: Notion OAuth + APIClient + 온보딩
- [x] Phase 2: 투두 기록 + 빠른 캡처 + 데일리 리포트 + 카테고리 (무료)
- [x] Phase 3: 홈 화면 위젯 (WidgetKit + App Group)
- [ ] Phase 4: StoreKit 2 (유료) — 반복 투두는 v1.15 완료
- [ ] Phase 5: App Store 심사 제출

---

## 현재 진행 상태 (2026-06-13 기준)

**Phase 1 ✅ 완료**
- 온보딩 플로우 (노션/로컬 선택 → OAuth → DB선택 → 속성매핑) — 웰컴 소개 페이지 🔜
- MainTabView, Colors, APIClient 기반 세팅

**Phase 2 ✅ 완료**
- ✅ 투두 화면 (TodoView/ViewModel/Service) + 날짜이동/플래너전환/카테고리필터
- ✅ 퀵캡처 바텀시트 (QuickCaptureView/ViewModel)
- ✅ 데일리리포트 (DailyReportView/ViewModel/Service + Notion 동기화)
- ✅ 카테고리 관리 (CategoryView/ViewModel/Service)
- ✅ 설정 탭 + 플래너 관리 (Add/Detail/Migration/NotionSettings)
- ✅ SwiftData 실제 연동 (TodoItem, DailyReportItem, CategoryItem, PlannerItem, SyncQueueItem)
- ✅ SyncQueue Offline-First (SyncQueueManager + SyncQueueProcessor)
- ✅ Notion API 연동 (NotionAPIClient → 백엔드 → Notion)
- ✅ NotionAuthManager (ASWebAuthenticationSession OAuth, `prefersEphemeralWebBrowserSession`, planner별 토큰)
- ✅ PlannerService (SwiftData CRUD, 레거시 마이그레이션, plannerId backfill)

**Phase 3 ✅ 완료** 홈 화면 위젯
- ✅ WidgetDataProvider (App Group UserDefaults 공유, main app 타겟)
- ✅ TodoWidgetBundle / TodoWidgetProvider (widget extension 타겟: TodoReportWidget/)
- ✅ Small / Medium / Large 위젯 뷰 (SmallWidgetView, MediumWidgetView, LargeWidgetView)
- ✅ TodoViewModel.updateWidget() — 투두 fetch/toggle/add/delete 후 자동 갱신, `hideCompleted` 설정 변경 시 (`didSet`)
- ✅ 위젯 전체 무료 (Pro 게이팅 없음). v1.0.7에서 Small/Medium/Large를 단일 위젯으로 통합(kind=Small 유지), widgetFamily로 분기. v1.08에서 isPro 배관·ProLockedWidgetView 제거 완료
- ✅ `todoreport://todo` 딥링크, 설정 탭 NavigationStack 재진입 시 루트 초기화
- ✅ `refreshTodayFromStore()` — v1.0.7에서 앱 활성화(scenePhase .active) 시 호출 연결. v1.10에서 위젯이 App Group SwiftData를 직접 읽어 앱 미실행 시에도 자동 갱신 (이 경로는 보조 유지)
- ⚠️ App Groups capability: 두 타겟 모두 Xcode > Signing & Capabilities에서 수동 활성화 필요
 → App Group ID: group.kr.nock.TodoReport

**Phase 4 🔄 진행 중** (2026-06-06 기준)
- ✅ 주간/월간 리포트 (ReportView/ViewModel/Service + Charts)
- ✅ Pro 게이팅 (월간, 날짜이동, 이전기간 조회)
- ✅ 주간/월간 리포트 그래프 개선 (꺾은선 차트, 막대 탭 시 해당 날 투두 목록)
- ✅ 하루 리뷰 타임라인 (DailyReportView 개선)
- ✅ 리포트 탭 하루 리뷰 더보기/접기 (ReviewTimelineRow: GeometryReader 높이 비교로 잘림 감지)
- ✅ 하루 리뷰 탭 시 투두 목록(DayTodoDetailView) 이동 제거 (더보기와 충돌)
- ✅ 시간 지정 + 투두 알림 (TodoNotificationManager, TodoEditFormView) — 2026-09-18: 알림 subtitle에 시각(오늘 아니면 날짜+시각)
- ✅ 투두 탭 목록 시간·종 표시 (`TodoRow` trailing, `showScheduledTime` 토글)
- ✅ 위젯 자정 전환: 타임라인에 내일 00:00 엔트리 (`c8fc2e5`)
- ✅ 카테고리 필터 메뉴(지속)+칩 peek(임시)+미분류, 칩 아이콘 보기. 새 할일은 peek 카테고리 우선
- ✅ 반복 투두 (`RecurringSeries` + `RecurrenceRule`, `RecurringTodoManager`, `RecurrenceSettingsSection`) — v1.15, Pro
- ✅ Notion relation 자동 연결 개선 (NotionRelationLinker: 14일 윈도우, max 10개, 성공 후에만 linked 세팅)
- ✅ SyncQueueProcessor: create 완료 후 자동 relation enqueue
- ✅ TodoService: 날짜 변경 시 notionRelationLinked 리셋
- ✅ TodoViewModel.onForeground(): SyncQueue flush 대기 후 `syncFromNotion` (최대 5초)
- ✅ v1.0.1: 날짜 이동 local-only fetch (`fetchLocalTodos`), Notion pull 4시점 분리
- ✅ v1.0.1: Notion 날짜 변경 `applyNotionDate`, A일 refresh 즉시 삭제, SyncQueue 미연동 enqueue 차단
- ✅ 포그라운드 복귀 시 linkMissing() + processIfConnected() 호출 (TodoReportApp)
- ✅ TodoEditFormView 공통 편집 컴포넌트 (QuickCapture/TodoEdit 공유)
- ✅ 무료 사용자 날짜 범위: 어제·오늘·내일 3일 (±1일)
- ✅ 반복 설정 변경/해제 (`RecurringTodoEditHandler` — 이 항목만 / 이후 모두) — v1.15
- ✅ 언어 설정 연동 (시스템/한국어/영어, 재시작 후 적용 방식)
- ✅ PawRatingView (발바닥 아이콘 별점 입력), UI 라벨 '별점' 사용
- ✅ NotionDBPickerView 건너뛰기 버튼: .body 폰트, .primary 색상
- ✅ 백엔드 detectRelationProp() 로그 추가 (POST/PATCH 양쪽)
- ✅ SyncQueue selectedPlanner 의존 제거
  (encodedTodoPayload, enqueueTodoUpdate/Create/Delete, SyncQueueProcessor, DailyReportService, NotionRelationLinker 전체)
- ✅ TodoItem.update(from:) sync 필드 보호
  (notionPageId, notionRelationLinked, notionCreatedAt 덮어쓰기 방지)
- ✅ SyncQueue pending 항목 전체 보호 (early return, 삭제 필터 보호)
- ✅ SyncQueueItem requeueCount 추가 (무한루프 방지, 상한선 5회)
- ✅ PersistenceController 마이그레이션 실패 시 PersistenceErrorView 표시
- ✅ PlannerMigrationView UX 전면 개선
  (노션 연결 전 데이터 처리 방식 선택, 취소 방지, 실패 분기 처리)
- ✅ 퀵캡처/투두 추가 시 selectedDate 주입 (날짜 이동 후 추가 시 현재 날짜 적용)
- ✅ 데일리 리포트 페이지 제목 포맷 변경 (백엔드: `M월 d일 (요일) 리포트` — lib/format-title.ts)
- ✅ DateNavigationRow: 원형 배경 제거, 아이콘 전용 `.system(size: 14, weight: .regular)` + 미세 그림자; 투두·리포트 `.safeAreaBar`+`.scrollEdgeEffectStyle(.soft)` (2026-07-24)
- ✅ 기간 리포트 upsert 로직 수정 (백엔드: notionPageId → 날짜 범위 기반 검색으로 중복 생성·400 오류 해결)
- ✅ 기간 리포트 저장 시트 — 노션·로컬 기존 리뷰 로드 (`fetchSavedPeriodReview`, `prepareSave`, `NotionSaveEditorView.initialComment`)
- ✅ 기간 리포트 GET `endDate` 매칭 (백엔드 Vercel 배포) — 다른 주 리뷰 표시·수정 시 중복 페이지 생성 방지
- ✅ `ReportService.findPeriodReport` endDate 유연 매칭, `resolvedNotionPageId` (데일리 pageId 오용 방지)
- ✅ 노션 투두 페이지 아이콘 (✔️ 이모지 고정, 백엔드 POST route.ts)
- ✅ 구독 해지 시 플래너 선택 팝업 + 읽기 전용 처리 (PlannerDowngradeView, isReadOnly)
- ✅ 앱 내 로그 수집 + 오류 신고 메일 (AppLogger, SupportMailView)
- ✅ 노션 카테고리 옵션 동기화 (CategoryNotionSync — 이름 병합, 노션 신규 옵션 import, 삭제/보관 분리)
- ✅ 카테고리 삭제·보관 확인 팝업 (노션 연동 플래너)
- ✅ 백엔드 `remove-select-option` / `add-select-option` (select·status, Vercel 배포)
- 🔜 StoreKit 2 구독 결제 실연동 (현재 UI만 구현됨)

**Phase 5 🔄 진행 예정** 앱스토어 출시
- 🔜 StoreKit 2 실연동 완료 후 심사 제출
- 🔜 디자인 세부 수정

---

## v1.1 백로그

### 투두 탭 할일 시간 표시
**구현됨:** 더보기 「설정 시간 보기」+ TodoRow trailing 시각·종 표시 (C안). A/C 실험 브랜치 폐기.

---

## v2 백로그

### 반복 투두 — v1.15 완료 (`eff1661`)
`RecurringSeries` + `RecurrenceRule`로 재구현. 발생분 lazy materialize, 위젯 미리보기, 편집 「이 항목만」/「이후 모두」(`RecurringTodoEditHandler`). Pro 가드. 옛 v1 버그(시작일 경계·횟수·seriesId·SyncQueue·동적 생성)는 이 재구현으로 대체.

### 동적 속성 매핑
노션 속성 타입(text / select / relation 등)에 따라 앱 UI와 저장 방식이 달라지도록 구현.

- 현재: 속성명만 매핑 (고정 타입 가정)
- v2 목표: 속성 타입을 런타임에 읽어 UI를 동적으로 생성
  - `rich_text` → 텍스트 입력
  - `select` → 드롭다운 선택
  - `relation` → 연결된 DB 페이지 목록을 드롭다운으로 표시
  - `number`, `checkbox`, `date` 등도 타입에 맞는 입력 컴포넌트
- 사용자가 자신의 노션 DB 구조에 맞게 완전 커스텀 가능하도록

관련 파일:
- `Features/Onboarding/OnboardingViewModel.swift` — `TodoPropsMapping`, `ReportPropsMapping` 구조체
- `Features/Settings/PlannerNotionSettingsView.swift` — 속성 매핑 UI
- `Features/Settings/PlannerNotionSettingsViewModel.swift` — `autoMapTodoProps`, `autoMapReportProps`

### 노션 카테고리 DB (relation) — v2
v1.5는 투두 DB **select/status 옵션** 단위 동기화. 별도 카테고리 DB + relation 매핑은 v2 검토.

### 할일 보관 (인박스) — 길 A 목록 UI 완료
- **완료:** 로컬 `date` 옵셔널, 위젯 Predicate, 백엔드 inbox 라우트, 편집 「날짜 제거」→ 노션 date 비움, `+` 날짜 없이 저장 → 인박스 생성, 목록 UI(버킷·미뤄둠·스와이프)
- **완료:** 검색에서 인박스 항목 탭 → 시트 오픈 + 스크롤·하이라이트 (`openInbox`)
- **완료 (`a21adc8`):** 위젯이 인박스 항목을 오늘 목록에 넣지 않음 (Swift 날짜 필터). DELETE GET 캐시 무효화에 `plannerId`
- **완료 (2026-09-12):** 투두탭에서 「인박스로 보내기」, 인박스 「위로 올리기」(최신 버킷 포함), 행 여백 9pt·구분선 제거, 영어 번역
- **완료 (v1.16):** 반복 할일도 수집함으로 보내기 — 이 할일만 / 이후 반복 모두 해제하고 보내기 (`d7d13df`)
- **폐기:** FAB 롱프레스/alert 빠른입력 UI. 툴바 `.glass`/Spacer 분리 시도 후 롤백
카테고리 보관과 별개. 상세 → `V2-IDEAS.md`

---

## Widget Extension 설정 (Xcode 수동 작업 필요)

Widget Extension 타겟(`TodoReportWidget`)은 이미 생성되어 있음.
소스 파일도 `TodoReportWidget/`에 배치 완료 (PBXFileSystemSynchronizedRootGroup으로 자동 포함).

**남은 수동 작업: App Groups capability 활성화**
```
1. TodoReport 타겟 선택 → Signing & Capabilities → + App Groups
   → + 버튼 → group.kr.nock.TodoReport
2. TodoReportWidget 타겟 선택 → 동일하게 반복
3. 빌드 후 위젯 시뮬레이터에서 확인
```

**위젯 파일 구조:**
```
TodoReportWidget/         ← widget extension 타겟 (자동 포함)
├── TodoWidgetBundle.swift   # @main WidgetBundle
├── TodoWidgetProvider.swift # TimelineProvider + Widget declarations
├── SmallWidgetView.swift
├── MediumWidgetView.swift
└── LargeWidgetView.swift

TodoReport/Widget/        ← main app 타겟
└── WidgetDataProvider.swift # update() App Group에 씀 + reloadAllTimelines()
```
