import Foundation

/// 키보드 위 [→ 들여쓰기] [← 내어쓰기] 버튼 (`AutoFocusTextField` 한 줄 입력칸).
/// 노션의 Tab 들여쓰기처럼 — 투두 탭에서는 → = 바로 위 할 일과 묶기, ← = 묶음에서 빼기
struct KeyboardIndentControls {
    var canIndent: Bool
    var canOutdent: Bool
    var onIndent: () -> Void
    var onOutdent: () -> Void
}
