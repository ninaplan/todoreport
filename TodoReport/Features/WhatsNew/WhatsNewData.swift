import Foundation

let whatsNewReleases: [WhatsNewRelease] = [
    WhatsNewRelease(
        id: "2.4.0",
        symbolName: "lock.iphone",
        items: [
            String(localized: "잠금화면에서 진행 중인 블록 보기"),
            String(localized: "블록 지금 시작·끝내기"),
            String(localized: "타임블록 쉽게 묶기"),
            String(localized: "들여쓰기로 묶기")
        ],
        showsPopup: true,
        popupTitle: String(localized: "새로 추가된 기능"),
        popupSubtitle: String(localized: "잠금화면에서 블록을 확인해 보세요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "lock.iphone",
                title: String(localized: "잠금화면에서 진행 중인 블록 보기"),
                description: String(localized: "진행 중인 타임블록과 남은 시간을 잠금화면·다이내믹 아일랜드에서 바로 볼 수 있어요. 타임블록 ⋯(메뉴)의 「실시간 현황」에서 켜고 끌 수 있어요. (Pro)")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "play.circle",
                title: String(localized: "블록 지금 시작·끝내기"),
                description: String(localized: "블록을 눌러 「지금 시작」·「지금 끝내기」로 실제 시간에 맞춰요. 늦게 끝나면 겹치는 뒤 블록이 그만큼 밀려요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "square.stack",
                title: String(localized: "타임블록 쉽게 묶기"),
                description: String(localized: "블록을 다른 블록 위에 잠깐 두면 묶음이 돼요. 혼자 있는 블록도 눌러서 「할 일 추가」로 묶을 수 있어요. (Pro)")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "increase.indent",
                title: String(localized: "들여쓰기로 묶기"),
                description: String(localized: "할 일을 쓰다가 키보드 위 →를 누르면 바로 위 할 일과 묶여요. ←를 누르면 묶음에서 빠져요.")
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "2.3.0",
        symbolName: "square.stack",
        items: [
            String(localized: "할 일 묶기"),
            String(localized: "미완료 모아보기"),
            String(localized: "다가올 날 미리 계획하기")
        ],
        showsPopup: true,
        popupTitle: String(localized: "새로 추가된 기능"),
        popupSubtitle: String(localized: "한 번에 할 일을 묶어 보세요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "square.stack",
                title: String(localized: "할 일 묶기"),
                description: String(localized: "'외출할 때', '책상에서'처럼 한 번에 할 일을 한 줄로 묶어 접고 펼칠 수 있어요. 투두 탭 ⋯(메뉴)에서 「할 일 묶기」를 눌러 보세요. Pro는 묶음째 타임블록에 넣을 수 있어요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "calendar.badge.exclamationmark",
                title: String(localized: "미완료 모아보기"),
                description: String(localized: "지난 날짜에 못 한 할 일을 한곳에서 보고, 오늘로 옮기거나 한 번에 정리할 수 있어요. 투두 탭 ⋯(메뉴) 맨 아래에 있어요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "arrow.triangle.2.circlepath",
                title: String(localized: "다가올 날 미리 계획하기"),
                description: String(localized: "예전엔 미리 보기만 됐던 「예정」 반복 할 일을, 이제 눌러서 바로 만들 수 있어요. 덕분에 다가올 날의 타임블록도 미리 짤 수 있어요.")
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "2.2.0",
        symbolName: "calendar.badge.clock",
        items: [
            String(localized: "미룬 할 일 통계에 포함"),
            String(localized: "리포트 색 고르기"),
            String(localized: "반복·루틴 오류 수정")
        ],
        showsPopup: true,
        popupTitle: String(localized: "새로 추가된 기능"),
        popupSubtitle: String(localized: "미룬 할 일도 리포트에 셀 수 있어요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "calendar.badge.clock",
                title: String(localized: "미룬 할 일 통계에 포함"),
                description: String(localized: "다른 날로 미룬 할 일을 원래 날의 못 한 일에 포함시켜요. 투두 탭 ⋯(메뉴) 또는 플래너 설정에서 켜고 끌 수 있어요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "paintpalette",
                title: String(localized: "리포트 색 고르기"),
                description: String(localized: "완료율·기분·루틴 카드의 색을 플래너마다 고를 수 있어요. 카드의 「Tap」을 눌러 보세요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "repeat",
                title: String(localized: "반복·루틴 오류 수정"),
                description: String(localized: "반복 주기를 바꾸면 루틴이 하나 더 생기던 오류를 고쳤어요.")
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "2.1.0",
        symbolName: "chart.bar.doc.horizontal",
        items: [
            String(localized: "새로워진 리포트"),
            String(localized: "리포트 내보내기"),
            String(localized: "루틴 기록"),
            String(localized: "실행 취소")
        ],
        showsPopup: true,
        popupTitle: String(localized: "새로 추가된 기능"),
        popupSubtitle: String(localized: "한 달을 돌아보는 리포트가 새로워졌어요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "chart.bar.doc.horizontal",
                title: String(localized: "새로워진 리포트"),
                description: String(localized: "한 달 한눈에 보기, 끝낸 할 일, 나의 패턴, 이달의 다짐이 생겼어요. 「편집」에서 카드 순서를 바꾸고 켜고 끌 수 있어요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "square.and.arrow.up",
                title: String(localized: "리포트 내보내기"),
                description: String(localized: "리포트를 인스타그램·스레드 크기 이미지로 저장하고 공유해요. 루틴·패턴까지 담은 요약 리포트는 Pro예요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "checkmark.circle",
                title: String(localized: "루틴 기록"),
                description: String(localized: "반복 할 일을 루틴으로 기록하면 지킨 날을 리포트에서 한눈에 볼 수 있어요."),
                isPro: true
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "arrow.uturn.backward",
                title: String(localized: "실행 취소"),
                description: String(localized: "할 일은 확인 창 없이 바로 삭제되고, 「실행 취소」나 기기를 흔들어 되돌릴 수 있어요. 할 일 순서도 바꿀 수 있어요.")
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "2.0.0",
        symbolName: "clock",
        items: [
            String(localized: "타임블록"),
            String(localized: "집중한 시간 리포트"),
            String(localized: "카테고리 꾸미기"),
            String(localized: "포인트 컬러 설정")
        ],
        showsPopup: true,
        popupTitle: String(localized: "새로 추가된 기능"),
        popupSubtitle: String(localized: "하루를 시간으로 계획하는 타임블록이 생겼어요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "clock",
                title: String(localized: "타임블록"),
                description: String(localized: "할 일을 시간 블록에 넣어 하루를 계획해요. 블록이 시작하고 끝날 때 알림도 받을 수 있어요."),
                isPro: true
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "chart.bar",
                title: String(localized: "집중한 시간 리포트"),
                description: String(localized: "타임블록으로 완료한 시간이 주간·월간 리포트에 카테고리별로 쌓여요."),
                isPro: true
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "tag",
                title: String(localized: "카테고리 꾸미기"),
                description: String(localized: "분야별 아이콘을 검색해서 고르고, 색 세트와 나만의 커스텀 색으로 카테고리를 꾸밀 수 있어요.")
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "paintpalette",
                title: String(localized: "포인트 컬러 설정"),
                description: String(localized: "설정에서 앱의 포인트 컬러를 원하는 색으로 바꿀 수 있어요.")
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "1.15",
        symbolName: "repeat",
        items: [
            String(localized: "할 일 반복 설정"),
            String(localized: "카테고리 필터"),
            String(localized: "카테고리를 아이콘으로 보기")
        ],
        showsPopup: true,
        popupTitle: String(localized: "새로 추가된 기능"),
        popupSubtitle: String(localized: "반복 할 일, 카테고리 필터가 새로 생겼어요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "repeat",
                title: String(localized: "할 일 반복 설정"),
                description: String(localized: "반복되는 할 일을 한 번만 설정하면 날짜에 맞춰 자동으로 만들어져요."),
                previewImageName: "WhatsNewRecurringPreview",
                isPro: true
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "line.3.horizontal.decrease.circle",
                title: String(localized: "카테고리 필터"),
                description: String(localized: "보고 싶은 카테고리의 할 일만 골라서 볼 수 있어요."),
                isPro: true
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "tag",
                title: String(localized: "카테고리를 아이콘으로 보기"),
                description: String(localized: "할 일 목록의 카테고리를 이름 대신 아이콘으로 보여 줄 수 있어요. 더보기(⋯) 메뉴에서 켜고 끌 수 있어요."),
                previewImageName: "WhatsNewCategoryIconPreview"
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "1.14",
        symbolName: "tray",
        items: [
            String(localized: "수집함이 생겼어요"),
            String(localized: "할 일 검색")
        ],
        showsPopup: true,
        popupTitle: String(localized: "이번 업데이트 소식"),
        popupSubtitle: String(localized: "수집함과 검색, 새로 생겼어요"),
        popupItems: [
            WhatsNewRelease.PopupItem(
                symbolName: "tray",
                title: String(localized: "수집함이 생겼어요"),
                description: String(localized: "떠오르는 생각은 바로 수집함에 모아 두세요. 목록의 할 일을 수집함으로 보내거나 수집함의 항목을 오늘로 가져올 수도 있어요."),
                previewImageName: "WhatsNewInboxPreview"
            ),
            WhatsNewRelease.PopupItem(
                symbolName: "magnifyingglass",
                title: String(localized: "할 일 검색"),
                description: String(localized: "언제 무엇을 했는지 기억나지 않아도 이제 검색으로 찾을 수 있어요. 여러 플래너를 쓰고 있다면, 모든 플래너의 검색 결과를 한 번에 볼 수 있어요."),
                previewImageName: "WhatsNewSearchPreview"
            )
        ],
        popupButtonTitle: String(localized: "시작하기")
    ),
    WhatsNewRelease(
        id: "1.10",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "위젯 실시간 반영하도록 개선")
        ],
        showsPopup: false
    ),
    WhatsNewRelease(
        id: "1.09",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "할 일 이름을 탭해서 바로 수정, 길게 누르면 편집·고정·날짜·삭제 메뉴"),
            String(localized: "카테고리 색상을 원하는 색으로 직접 선택"),
            String(localized: "데일리 리포트 카드 접기·펼치기"),
            String(localized: "할 일 목록에 핀·설정 시간·알림 표시 (⋯ 메뉴에서 켜고 끄기)"),
            String(localized: "날짜를 옮길 때 설정 시간과 알림도 함께 이동하도록 수정")
        ],
        showsPopup: true,
        showsTodoRowPreview: true,
        notice: String(localized: "위젯이 이전 날짜에 멈춰 있다면 위젯을 삭제 후 다시 추가해 주세요")
    ),
    WhatsNewRelease(
        id: "1.08",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "투두 날짜 선택 화면을 새로운 달력 디자인으로 변경 (카테고리 색상 점·필터 지원)"),
            String(localized: "노션 플래너에서 원하는 달의 데이터만 다시 불러오기 가능"),
            String(localized: "카테고리 색상 팔레트 9종 추가"),
            String(localized: "노션에서 수정한 내용이 더 빠르게 반영되도록 동기화 개선")
        ],
        showsPopup: true
    ),
    WhatsNewRelease(
        id: "1.07",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "위젯을 개선해 모든 크기를 사용할 수 있도록 변경 (중간·큰 크기 위젯이 비어 보이면 삭제 후 다시 추가)"),
            String(localized: "할일을 다른 날짜로 옮길 때 중복 표시되던 문제 수정"),
            String(localized: "노션 동기화 안정성 개선"),
            String(localized: "날짜 이동 시 더 빠르게 목록 표시")
        ],
        showsPopup: true
    ),
    WhatsNewRelease(
        id: "1.06",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "플래너 관리 화면 추가 (순서 변경·삭제)"),
            String(localized: "구독 만료·재구독 시 플래너 잠금 처리 개선"),
            String(localized: "노션 연결 해제 시 로컬 데이터 유지"),
            String(localized: "같은 워크스페이스 멀티 플래너 연동 끊김 수정")
        ],
        showsPopup: true
    ),
    WhatsNewRelease(
        id: "1.05",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "노션 동기화 안정성 개선"),
            String(localized: "오프라인 편집 내용이 노션에 반영되지 않던 문제 수정")
        ],
        showsPopup: false
    ),
    WhatsNewRelease(
        id: "1.04",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "날짜 이동 제한 해제"),
            String(localized: "화면 모드 설정 추가"),
            String(localized: "위젯 무제한 사용")
        ],
        showsPopup: false
    ),
    WhatsNewRelease(
        id: "1.03",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "화면 가장자리 스와이프로 날짜·기간 이동 가능"),
            String(localized: "별점 다시 탭하면 선택 취소 가능"),
            String(localized: "고객 피드백을 앱 안에서 바로 작성 가능")
        ],
        showsPopup: false
    ),
    WhatsNewRelease(
        id: "1.02",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "할일 시간 동기화 오류 수정"),
            String(localized: "투두 목록 스크롤 시 버튼 가림 현상 수정")
        ],
        showsPopup: false
    ),
    WhatsNewRelease(
        id: "1.01",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "날짜 이동 속도 개선"),
            String(localized: "날짜·카테고리 동기화 오류 다수 수정")
        ],
        showsPopup: false
    ),
    WhatsNewRelease(
        id: "1.0",
        symbolName: "rectangle.stack",
        items: [
            String(localized: "투두x리포트 출시")
        ],
        showsPopup: false
    ),
]
