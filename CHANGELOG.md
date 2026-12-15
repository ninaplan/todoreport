# Changelog

## [2.4.0] - 2026-12-15

### 새 기능
- 잠금화면에서 블록 보기 (Pro): 진행 중인 타임블록과 남은 시간을 잠금화면·다이내믹 아일랜드·스탠바이에 보여 줍니다. 타임블록 ⋯ 「실시간 현황」으로 켜고 끕니다
- Time Blocks on Lock Screen (Pro): see your current time block and time left on the Lock Screen, Dynamic Island, and StandBy. Turn it on or off with Live Activities in the ⋯ menu on the Time Blocks tab
- 블록 지금 시작·끝내기 (Pro): 블록 팝업에서 「지금 시작」·「지금 끝내기」로 실제 시간에 맞춥니다. 늦게 끝나면 겹치는 뒤 블록이 그만큼 밀립니다
- Start or Finish Blocks Now (Pro): tap Start Now or Finish Now in a block to match the real time. If you finish late, overlapping blocks move back
- 블록 위에 머물러 묶기 (Pro): 블록을 다른 블록 위에 잠깐 두면 묶음 블록이 됩니다. 혼자 있는 블록에서도 「할 일 추가」로 묶을 수 있습니다
- Bundle blocks by holding (Pro): hold a block over another for a moment to make a bundle block. You can also add a to-do to a single block to bundle it
- 들여쓰기로 묶기: 할 일을 쓰다가 키보드 위 →를 누르면 바로 위 할 일과 묶이고, ←를 누르면 묶음에서 빠집니다
- Bundle with Indent: while typing a to-do, tap → above the keyboard to bundle it with the one above, or ← to take it out

### 개선
- 키보드 위 막대를 키보드에서 띄운 작은 막대로 바꾸고, 키보드 내리기 버튼을 넣었습니다
- The bar above the keyboard is now smaller and floats above it, with a Hide Keyboard button
- 노션에 만드는 할 일 아이콘이 할 일 DB 기본 템플릿 아이콘을 따릅니다
- To-dos created in Notion now use the default template icon of your To-Do database

### 버그 수정
- 묶음을 다른 날로 옮긴 뒤 할 일 줄이 남아 보이던 문제
- Fixed to-do rows that stayed visible after moving a bundle to another day
- 잠금화면에 블록 두 개가 겹쳐 보일 때 다음 블록이 위에 오도록 수정
- When two blocks show on the Lock Screen, the next block now appears on top

## [2.3.0] - 2026-12-08

### 새 기능
- 할 일 묶기: '외출할 때', '책상에서'처럼 한 번에 할 일을 한 줄로 묶어 접고 펼칩니다. 투두 탭 ⋯ 「할 일 묶기」. 묶음 이름은 자주 쓴 이름을 알약으로 제안하고, 접어 둔 묶음은 앱을 다시 켜도 접힌 채로 남습니다
- Bundle To-Dos: group to-dos you do together, like 'Heading Out' or 'At My Desk', into one line you can collapse. Tap ⋯ on the To-Do tab. Bundle names you use often are suggested, and collapsed bundles stay collapsed
- 묶음 블록 (Pro): 묶음째 타임블록에 넣고, 블록 안에서 할 일을 체크·추가·빼기
- Bundle blocks (Pro): add a whole bundle to your time blocks, then check off, add, or remove to-dos right in the block
- 묶음 날짜 옮기기: 묶음을 다른 날로 옮기면 안 한 할 일만 옮기고 완료한 할 일은 그날에 남깁니다
- Move a bundle to another day: only unfinished to-dos move; finished ones stay on their day
- 미완료 모아보기: 지난 날짜에 못 한 할 일을 한곳에서 보고 오늘로 옮기거나 한 번에 정리합니다 (투두 탭 ⋯ 맨 아래)
- Incomplete To-Dos: see unfinished to-dos from past days in one place, then move them to today or clear them at once (bottom of the ⋯ menu on the To-Do tab)
- 다가올 날 미리 계획하기: 「예정」 반복 할 일을 눌러 미리 만들고, 다가올 날의 타임블록도 미리 짭니다
- Plan Ahead: tap a Scheduled repeating to-do to create it early and plan time blocks for upcoming days
- 노션 다시 연결: 노션 연결이 끊기면 투두 탭 위에 알려 주고, 다시 연결하면 그동안 못 올린 변경을 노션에 다시 보냅니다
- Reconnect Notion: if the Notion connection breaks, a notice appears on the To-Do tab, and reconnecting sends any changes made in the meantime

### 개선
- 노션에서 휴지통에 넣은 할 일은 앱에서도 정리됩니다
- To-dos moved to the trash in Notion are now removed in the app too
- 체크한 지난 블록은 할 일을 다른 날로 옮겨도 집중한 시간 기록에 남습니다
- Checked time blocks from past days now stay in your focus time even if the to-do moves to another day
- 타임블록 할 일 고르기 창: 이미 넣은 할 일·묶음은 아래로 연하게 보이고, 묶음에 든 할 일은 묶음으로만 고릅니다
- Time block picker: to-dos and bundles already placed move down and appear faded, and bundled to-dos are picked as a bundle
- 영어 화면의 할 일 표기를 to-do로 통일했습니다
- English text now consistently says “to-do”

## [2.2.1] - 2026-12-06

### 개선
- 영어 사용자: 노션에 만드는 리포트 제목이 앱 언어를 따라갑니다 (예: "Mon, Dec 7 Daily Report", "Weekly Report (Nov 30 - Dec 6)", "Monthly Report (December 2026)"). 주간·월간 본문 소제목도 영어로 저장됩니다
- Notion report titles and weekly/monthly section headings now follow the app language (e.g. "Mon, Dec 7 Daily Report")
- 영어 템플릿 속성 이름(Done, Date, Notes, Category, Daily Report, Daily Review, Rating, Period Rate)도 자동 연결됩니다
- English Notion property names (Done, Date, Notes, Category, Daily Report, Daily Review, Rating, Period Rate) are now connected automatically
- 영어 앱에서 오류 알림, 오류 신고·피드백 메일, 위젯 미리보기가 영어로 보입니다
- Error alerts, bug report and feedback emails, and widget previews are now in English for English users

## [2.2.0] - 2026-12-04

### 새 기능
- 「미룬 할 일 통계에 포함」: 켜면 다른 날로 미룬 할 일을 원래 날의 못 한 일로 셉니다. 하루 리포트·주간·월간 리포트·노션 완료율에 반영되고, 리포트 목록에는 어디로 미뤘는지 함께 보입니다. 플래너마다 따로 설정합니다 (투두 탭 ⋯ 또는 설정 → 플래너)
- “Include Postponed in Stats”: when on, tasks moved to a later day count as not done on their original day — in the daily card, weekly and monthly reports, and the Notion completion rate. Set per planner (⋯ on the To-do tab, or Settings → Planner)
- 리포트 색 고르기: 완료율·기분·루틴 카드의 색을 플래너마다 고를 수 있습니다 (카드 범례 앞 「Tap」)
- Report colors: choose colors for the completion, mood, and routine cards per planner (tap “Tap” next to the legend)

### 개선
- 타임블록 블록 글자가 폰 크기·글자 크기 설정에 맞춰 잘리지 않게 보입니다
- 「하루 한눈에 보기」가 화면에 꼭 맞게 펼쳐지고, 일과 시간을 바꿔도 다시 맞춰집니다
- 노션에서 지운 카테고리는 앱에서도 정리됩니다
- 리포트 화면을 정리했습니다: 「가장 빛난 날」 달력 배지, 나의 패턴 요일을 주간 플래너 칸 모양으로, 루틴 표시 크기 조정
- 영어에서 리포트 기간의 월 이름을 짧게 표시합니다
- 타임블록 제안 블록 글자 크기를 진짜 블록과 맞추고, 많이 줄여도 작은 글씨로 이름이 보입니다
- Time block text now fits on every screen size and text size without being cut off
- Day at a Glance now fills the screen and refits when you change your day span
- Categories deleted in Notion are now removed in the app too
- Reports refreshed: a calendar badge for your best day, weekday patterns shown as planner cells, and resized routine views
- Month names in report periods are now abbreviated in English
- Suggested block text now matches regular blocks, and names stay visible in a smaller size when zoomed out

### 버그 수정
- 카테고리 편집 화면에서 「영구 삭제」를 누르면 확인 창이 바로 사라지던 문제
- Fixed the delete confirmation disappearing in the category editor
- 투두 탭에서 할 일을 미루거나 완료·삭제해도 그 할 일의 타임블록 알림이 울리던 문제
- 할 일을 미룬 뒤 비워진 시간에 새 블록을 넣으면 「다른 블록과 시간이 겹쳐요」가 뜨던 문제
- Fixed time block alerts still firing after the task was postponed, completed, or deleted on the To-do tab
- Fixed an overlap error when adding a block where a postponed task's block used to be
- 반복 주기를 바꾸면 루틴 리포트에 같은 루틴이 두 줄로 나뉘던 문제 — 이제 한 줄로 이어서 셉니다
- 반복 주기를 바꿨다가 원래대로 돌리면 이후 반복 할 일이 생기지 않던 문제
- 달력에서 미래 날짜에 점은 있는데 목록에 반복 할 일이 안 보이던 문제
- 반복 할 일 제목을 바로 고친 뒤 「자세히」를 누르면 편집 화면이 열리지 않던 문제
- 지난 할 일에서는 반복 주기를 바꾸거나 해제할 수 없게 했습니다 (기록이 사라지거나 노션과 어긋나던 문제)
- Fixed a routine splitting into two rows in reports after changing its repeat
- Fixed repeating tasks no longer appearing after changing the repeat and changing it back
- Fixed upcoming repeating tasks missing from the calendar list even though dots were shown
- Fixed the edit screen not opening after editing a repeating task's title inline and tapping More
- The repeat of a past task can no longer be changed or stopped, which could remove records or get out of sync with Notion

## [2.1.0] - 2026-11-30 (출시 확인일, 제출일 기록 없음)

### 새 기능
- 월간 리포트가 새로워졌습니다: 이번 달 다짐, 한 달 한눈에 보기(완료율 고리·별점 색 달력), 이달에 해낸 것(끝낸 할 일 모아보기·가장 빛난 날·드디어 해낸 일), 나의 패턴(잘 되는 요일·별점 높은/낮은 날)
- 리포트 카드의 순서를 바꾸고 켜고 끌 수 있습니다 (리포트 맨 아래 「편집」)
- 리포트를 인스타그램·스레드 크기(4:5) 이미지로 저장하고 공유할 수 있습니다. 한 장 하이라이트는 무료, 루틴·집중·패턴까지 담은 요약 리포트는 Pro입니다. 여러 장을 한 번에 저장할 수 있습니다
- 반복 할 일을 「루틴」으로 기록하면 주간·월간 리포트에서 지킨 날을 볼 수 있습니다 (Pro)
- 집중이 잘 되는 시간대를 나의 패턴에서 알려 줍니다 (Pro)
- 실행 취소: 삭제 직후 「실행 취소」 배너를 누르거나 기기를 흔들어 되돌릴 수 있습니다
- 할 일 순서를 바꿀 수 있습니다 (더보기 ⋯ → 순서 바꾸기)
- 별점 이름을 기분·에너지처럼 바꾸고, 별점 아이콘과 색을 고를 수 있습니다
- 타임블록에 시간이 정해진 반복 할 일이 흐린 「제안 블록」으로 보이고, 탭하면 블록으로 넣을 수 있습니다 (Pro)
- Monthly reports have been redesigned: Pledge for the Month, Month at a Glance, Completed Tasks and My Patterns
- Reorder report cards and turn them on or off (Edit at the bottom of Reports)
- Save and share your report as a 4:5 image for Instagram and Threads. The Highlight is free; the Summary Report with routines, focus time and patterns is Pro
- Track repeating tasks as routines and see the days you kept them in your reports (Pro)
- Undo deletions from the banner or by shaking your device
- Reorder tasks from the More (⋯) menu
- Rename your rating (e.g. Mood, Energy) and choose its icon and color
- Repeating tasks with a time now appear as suggested blocks in Time Blocks (Pro)

### 변경
- 투두 탭·수집함에서 스와이프·메뉴로 삭제할 때 확인 창이 뜨지 않고 바로 삭제됩니다. 「실행 취소」로 되돌릴 수 있습니다
- 리포트의 완료율을 「끝낸 할 일 ÷ 전체 할 일」로 통일했습니다
- 카테고리별 완료율과 카테고리별 시간을 「카테고리」 카드 하나로 합쳤습니다
- 앱 안내 문구의 말투를 통일했습니다
- Swipe and menu deletes in To-Do and Inbox no longer ask for confirmation. Use Undo to bring a task back
- Completion rate in reports is now completed tasks ÷ all tasks

### 버그 수정
- 리포트 요일이 한 주 시작 요일과 언어 설정을 따르지 않던 문제를 수정했습니다
- 앱을 켤 때 Pro 사용자에게 타임블록 잠금 화면이 잠깐 보이던 문제를 수정했습니다
- 할 일 추가 화면의 카테고리 목록에 다른 플래너의 카테고리가 섞이던 문제를 수정했습니다
- 계정을 삭제해도 타임블록 기록이 남던 문제를 수정했습니다

## [2.0.0] - 2026-11-25

### 새 기능
- 할 일을 시간 블록에 넣어 하루를 계획하는 「타임블록」 탭이 생겼습니다 (Pro). 블록이 시작하고 끝날 때 알림을 받을 수 있습니다
- 주간·월간 리포트와 하루 리포트 카드에서 타임블록으로 완료한 시간을 카테고리별로 볼 수 있습니다 (Pro)
- 분야별 아이콘을 검색해서 고르고, 색 세트와 나만의 커스텀 색으로 카테고리를 꾸밀 수 있습니다
- 설정에서 앱의 포인트 컬러를 원하는 색으로 바꿀 수 있습니다
- 앱을 열 때 처음 보일 화면을 투두와 타임블록 중에서 고를 수 있습니다
- Added Time Blocks: plan your day by placing to-dos into time blocks, with start and end alerts (Pro)
- Weekly and monthly reports and the daily report card now show the time you completed in Time Blocks, by category (Pro)
- Customize categories with icons by topic and search, color sets, and your own custom colors
- You can change the app's accent color in Settings
- You can choose whether the app opens to To-Do or Time Blocks

### 개선
- 아래 탭을 다시 누르면 오늘(이번 기간)이나 맨 처음 화면으로 돌아갑니다
- 날짜를 넘기면 목록이 넘기는 방향으로 부드럽게 바뀝니다
- 반복 할 일 이름 옆에 반복 아이콘이 표시됩니다
- 앞으로의 날짜에는 반복 할 일이 「예정」으로 미리 보이고, 진짜 할 일은 그날 만들어집니다
- 새 카테고리에 서로 다른 아이콘이 자동으로 정해집니다
- 리포트 요약의 「연속 달성」 대신 집중 시간이 표시됩니다

### 버그 수정
- 앱을 다시 설치하면 반복 설정이 「반복 안 함」으로 바뀌던 문제를 수정했습니다 (노션 연결 플래너, iCloud에 반복 설정을 보관)
- 반복 할 일이 같은 날 두 개씩 생기던 문제를 수정했습니다

## [1.17] - 2026-09-27

### 새 기능
- 카테고리 필터를 앱을 다시 열어도 유지하는 「필터 기억하기」 옵션 추가
- Added "Remember Filter" option to keep your category filter after reopening the app

### 개선
- 할 일 알림에 「오늘 / 내일 / 모레」와 시각이 표시됩니다
- 알림에서 할 일 제목과 시각이 구분되어 보입니다
- 알림 「직접 입력」에 완료 버튼을 넣었고, 입력한 값(예: 45분 전)이 메뉴에 표시됩니다
- 알림 직접 입력을 숫자 키패드로 입력할 수 있습니다
- 앱을 사용하는 중에도 할 일 알림이 표시됩니다
- 노션 선택 속성에 연결된 카테고리는 오프라인일 때 추가하거나 삭제할 수 없습니다
- 오프라인에서 저장한 하루 리뷰는 노션의 이전 내용으로 바뀌지 않고, 연결이 돌아오면 다시 보냅니다

### 버그 수정
- 메모가 노션의 다른 속성 값으로 바뀌던 문제를 수정했습니다
- 할 일 시간을 바꾸면 알림 설정이 풀리던 문제를 수정했습니다
- 알림을 「없음」으로 바꾼 뒤에도 이전 알림이 울릴 수 있던 문제를 수정했습니다
- 반복을 끝내면 아직 오지 않은 할 일이 기기에 남던 문제를 수정했습니다
- 별점 「앱에만 저장」이 풀리거나 노션 저장·불러오기에 별점이 포함되던 문제를 수정했습니다

## [1.16] - 2026-09-22

### 새 기능
- 반복되는 할 일도 수집함으로 보낼 수 있습니다. 이 할 일만 보낼지, 이후 반복을 모두 해제하고 보낼지 고를 수 있습니다

### 개선
- 리포트에서 할 일을 탭하면 그 날짜의 할 일 목록으로 바로 이동합니다. 그래프 막대를 눌러 펼친 목록과 카테고리별 목록 모두에서 사용할 수 있습니다

### 버그 수정
- 카테고리 필터를 켜면 하루 리포트 카드의 완료율이 함께 바뀌던 문제를 수정했습니다. 완료율은 이제 항상 그날 전체를 기준으로 표시됩니다

## [1.15] - 2026-09-21

### 새 기능
- 매일·평일·매주 등으로 반복되는 할 일을 만들 수 있습니다. 한 번만 바꿀지 이후 전체를 바꿀지도 고를 수 있습니다
- 카테고리 필터로 원하는 목록만 볼 수 있습니다. 미분류만 따로 모아볼 수도 있습니다
- 할 일 목록의 카테고리를 이름 대신 아이콘으로 볼 수 있습니다. 더보기(⋯)에서 켜고 끌 수 있습니다

## [1.14] - 제출 예정

### 개선
- + 버튼(FAB) 디자인을 iOS 26 네이티브 글래스 스타일로 변경했어요
- 투두 탭 ⋯에서 여는 카테고리 관리 시트는 왼쪽이 「편집」, 오른쪽이 「+」로 나뉘어요
- 할일 목록 위 여백과 행 간격, 체크 원과 제목 사이 간격을 다듬었어요
- 할일 메모 글씨를 조금 키웠어요
- 플래너 선택 화면의 「로컬 저장」을 「기기에 저장」으로 바꾸고, 안내 글씨 크기를 할일 메모와 맞췄어요

### 버그 수정
- 투두 목록 하단에서 할일을 탭해도 반응하지 않던 문제를 수정했어요

## [1.10] - 2026-08-30

### 개선
- 위젯이 앱을 열지 않아도 자동으로 오늘 할 일을 보여주도록 개선했어요

### 버그 수정
- 미디엄 위젯에서 할일 이름이 짧을 때 콘텐츠가 가운데로 쏠리던 문제를 수정했어요

## [1.09] - 2026-08-02

### 새 기능
- 할일 제목을 탭하면 바로 수정할 수 있어요. 길게 누르면 편집·고정·날짜·삭제 메뉴가 열려요
- 카테고리 색상을 원하는 색으로 직접 고를 수 있어요 (기존 팔레트 세트 9종을 대체)
- 고정한 할일은 핀으로, 설정 시간과 알림은 오른쪽 태그로 보여 줘요
- 데일리 리포트 카드를 접고 펼 수 있어요

### 개선
- 투두 탭 ⋯ 보기 옵션이 탭 즉시 뜨도록 네이티브 메뉴로 바꿨어요
- 할일 추가·빠른 캡처 때 키보드가 더 빨리 뜨도록 입력 반응을 개선했어요
- 할일 목록에서 설정한 시간과 알림(종)을 볼 수 있어요. 더보기에서 「설정 시간 보기」로 켜고 끌 수 있어요
- 더보기 보기 옵션의 켜짐/꺼짐이 체크마크로 더 분명하게 보여요
- 할일 행 여백·정렬과 완료 체크 표시를 다듬었어요
- 설정 시간이 있을 때 제목이 태그 앞까지 폭을 쓰도록 맞춤

### 버그 수정
- 날짜를 옮길 때 설정 시간과 알림이 옛 날짜에 남던 문제를 고쳤어요
- 숨긴 카테고리의 할일이 저장·완료 직후 다시 보이던 문제를 고쳤어요
- 할일 제목이 두 줄일 때 핀이 글자 옆에 붙지 않던 문제를 고쳤어요
- 인라인 제목 수정 시 제목이 비거나 저장이 두 번 되던 문제를 고쳤어요

### 기타
- 위젯이 이전 날짜에 멈춰 있으면 삭제 후 다시 추가해 달라는 안내를 업데이트 팝업에 넣었어요

## [1.08] - 2026-07-23 (재제출)

### 새 기능
- 투두 날짜 선택을 달력으로 개선 — 날짜별 할일을 카테고리 색 점으로 한눈에 보고, 그날 할일 목록을 바로 확인할 수 있어요
- 달력 카테고리 범례 필터 — 그리드 아래 가로 스크롤(점+이름). 전체·카테고리·미분류 중 하나로 점·목록을 걸러 봐요
- 노션 연동 플래너 달력에서 「불러오기」 — 보고 있는 달의 노션 할일을 월 단위로 가져와요 (아이콘만, 날짜 이동 시 자동 pull 없음)
- 달력·날짜 제목에 첫 안내 말풍선 — 처음 한 번만 보여 사용법을 알려 줘요
- 카테고리 색 팔레트 세트 9종(세트 선택 시 자동 배색, 플래너별 저장)
- 카테고리 색 대비 개선(라이트·다크)

### 버그 수정
- 노션에서 할일을 직접 편집한 뒤 앱 새로고침해도 반영이 안 되던 문제를 개선했어요 (같은 분 편집도 pull에 반영)
- 달력에서 한 달을 불러올 때 동기화 큐가 수백 개로 쌓이던 문제를 막았어요 (범위 pull 시 relation 대량 쓰기 제외)

## [1.0.7] - 2026-07-22 (제출 예정)

### 개선
- 위젯을 작은·중간·큰 크기 모두에서 사용할 수 있도록 통합했습니다 (중간·큰 크기 위젯이 비어 보이면 삭제 후 다시 추가해 주세요)

### 버그 수정
- 할일을 다른 날짜로 옮길 때 간혹 같은 할일이 여러 개 보이던 문제를 수정했습니다
- 노션에서 가져온 할일이 앱에서 사라졌다 나타나며 중복되던 동기화 문제를 개선했습니다
- 위젯에 지난 날짜의 할일이 남아 있던 문제를 수정했습니다

### 기타
- 날짜를 바꿀 때는 앱에 저장된 목록만 바로 보여 주고, 불필요한 노션 재조회를 줄였습니다
- 잠깐 앱을 나갔다 돌아올 때는 노션 동기화를 하지 않고, 5분 이상 백그라운드에 있었을 때만 자동으로 맞춥니다

## [1.0.6] - 2026-07-14 (제출 완료)

### 새 기능
- 플래너 순서 변경·삭제 관리 화면 추가 (설정 → 플래너 → 플래너 관리)

### 버그 수정
- Pro 구독 만료 시 멀티 플래너가 자동으로 다운그레이드되지 않던 문제 수정
- 재구독 시 플래너 잠금이 앱 재시작 없이 즉시 해제되도록 수정
- 노션 연결 해제 시 로컬에 저장된 투두·리포트가 함께 삭제되던 문제 수정 (이제 로컬 데이터는 유지됨)
- 같은 노션 워크스페이스에 여러 플래너를 연결할 때 기존 플래너의 연동이 끊기던 문제 수정

### 기타
- "연동 초기화" 명칭을 "노션 연결 해제"로 변경
- 구독 만료 플래너 선택 안내에서 "읽기 전용"을 "비활성화"로 수정 (선택하지 않은 플래너는 재구독 전까지 사용 불가)

## [1.0.5] - 2026-07-08
### 버그 수정
- Notion 동기화 안정성 개선 — 날짜 이동 후 할일이 이전 상태로 되돌아가거나 사라지던 문제 수정
- 오프라인에서 편집한 내용이 Notion에 반영되지 않던 문제 수정

## [1.0.4] - 2026-07-08
### 기능 개선
- 다크/라이트 모드 선택 기능 추가 (설정 > 화면 모드)
- 투두/리포트 탭 날짜 이동 제한 제거 (모든 플랜에서 자유롭게 이동 가능)
- 설정 화면 항목 순서 변경
- 빌드 번호 설정 화면에서 숨김 처리

### 버그 수정
- Pro 구독 중인데도 위젯이 잠금 상태로 표시되던 문제 수정
- 투두 탭에서 날짜(달력) 클릭 시 여전히 페이월이 뜨던 문제 수정 (날짜 이동 무료 전환 시 가드 정리 누락)
- 리포트 탭 최초 진입 시 로딩 표시 없이 화면이 오래 멈춰 있던 문제 수정

### 페이월 개선
- 페이월 전면 재설계 (기능별 카드, 다크 고정, 하단 CTA 고정)
- 유료 기능 목록 업데이트 (예정 기능 포함)
- 무료 제공 기능 목록 추가
- 연간 플랜 기본 선택으로 변경

## [1.0.3] - 2026-06-29
### 기능 개선
- 할일/리포트 탭에서 화면 가장자리 스와이프로 날짜·기간 이동 가능 (iOS 기본 뒤로가기와 동일한 방식)
- 별점을 한 번 더 탭하면 선택 취소 가능
- 고객 피드백 보내기를 메일 앱 대신 앱 안에서 바로 작성하도록 개선

### 버그 수정
- 날짜 이동 시 저장된 별점이 있으면 불필요한 햅틱(딸깍)이 울리던 문제 수정
- 리포트 탭 "별점 평균"이 이모지 별 대신 회색 아이콘으로 표시되던 문제 수정
- 별점 표시 시 선택 여부에 따라 별 사이 간격이 미세하게 달라지던 문제 수정
- Notion 연결 초기화 시 일부 인증 정보가 남아있어 재연결이 불안정하던 문제 수정

## [1.0.2] - 2026-06-23
### 버그 수정
- Notion 날짜·시간 양방향 동기화 오류 수정
- Notion에서 시간 설정한 할일이 앱에 시간 미반영되던 문제 수정 (`parseNotionTodoDate`가 `startOfDay()`로 시간 정보를 버리던 문제)
- Notion에서 가져온 할일에 `scheduledTime`이 설정되지 않던 문제 수정 (`upsertFromNotion`)
- 앱에서 설정한 할일 시간이 Notion에 반영되지 않던 문제 수정 (백엔드 PATCH가 `scheduledTime`을 무시하던 문제)
- 투두 목록 스크롤 시 마지막 항목이 할일 추가(+) 버튼에 가려지는 문제 수정

## [1.0.1] - 2026-06-21
### 버그 수정
- 할일 날짜 변경 후 오늘 화면에 잠깐 표시되는 현상 수정
- Notion에서 날짜 변경 시 앱에 반영되지 않는 문제 수정
- Notion에서 날짜 변경된 항목이 기존 날짜 화면 새로고침 후 즉시 사라지지 않는 문제 수정
- 로컬 플래너 할일이 SyncQueue 무한 루프 발생하는 문제 수정
- 할일 편집 화면에서 긴 제목이 잘리는 문제 수정
- 투두 목록에서 긴 제목 2줄로 제한
- 앱에서 카테고리 생성 시 Notion에 select 옵션이 반영되지 않던 문제 수정
- 카테고리 저장 버튼 중복 클릭 시 카테고리가 두 번 생성되던 문제 수정
- 리포트 탭에서 기간 이동 시 빈 화면이 나오거나 이전 기간 데이터가 남아있던 문제 수정

### 기능 개선
- 날짜 이동 시 Notion 재조회 제거 → 즉시 전환
- isPinned 자동 매핑 alias 확장 (상단고정, 고정, pin, pinned)
- 노션 카테고리 옵션명 변경 시 앱 카테고리 이름 자동 갱신
- 노션에서 삭제된 카테고리 앱에서 보관 처리
- 구독 가격 조정 (월간 ₩6,600 → ₩4,900, 연간 ₩44,000 → ₩33,000)
- 연간 구독 페이월에 "7일 무료체험" 안내 표시 추가
- 페이월 버튼 디자인을 온보딩과 통일 (캡슐 형태)
- 설정 화면 구독 정보 표시 개선 (만료일 표시, 한 줄로 간결화)

## [1.0.0] - 2026-06-20
- 최초 출시
