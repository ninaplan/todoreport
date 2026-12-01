import SwiftUI

/// 블록 카드가 고른 모양에 메모가 보이는지 (`TimeBlockCardView`가 정렬을 정할 때 씀).
/// ViewThatFits는 고른 모양만 그리므로, 메모 모양이 골라졌을 때만 true가 올라온다
struct TimeBlockCardMemoShownKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}
