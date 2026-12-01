import SwiftUI

/// 리포트에서 사용자가 색을 고를 수 있는 곳
enum ReportColorKind: String, CaseIterable {
    /// 월간 「한 달 한눈에 보기」 완료율 고리
    case completion
    /// 월간 「한 달 한눈에 보기」 별점(기분) 칸
    case mood
    /// 주간·월간 루틴 지킨 날 (둘이 같은 색)
    case routine

    /// 색 고르기 창 제목
    var pickerTitle: String {
        switch self {
        case .completion:
            return String(localized: "완료율 색")
        case .mood:
            let name = RatingLabel.title(RatingLabel.current)
            return String(localized: "\(name) 색")
        case .routine:
            return String(localized: "루틴 색")
        }
    }
}
