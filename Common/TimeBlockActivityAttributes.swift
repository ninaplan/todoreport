import ActivityKit
import Foundation

/// 타임블록 진행 표시(Live Activity) — 잠금화면·다이내믹 아일랜드·스탠바이.
/// 앱(예약·갱신)과 위젯(화면)이 같이 쓰는 데이터 모양. 블록 하나 = 표시 하나
/// (iOS 26 예약 시작은 기존 표시를 바꾸지 않고 새로 만들기 때문)
nonisolated struct TimeBlockActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        /// 할 일 이름 또는 묶음 이름
        var title: String
        var startDate: Date
        var endDate: Date
        var isBundle: Bool
    }

    /// `TimeBlockItem.id`
    var blockId: String
}
