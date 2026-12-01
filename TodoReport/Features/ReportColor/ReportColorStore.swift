import SwiftUI
import Observation

/// 리포트 색 (플래너별, 기기에만 저장 — 노션·백엔드와 무관).
/// 고르지 않았으면 포인트 컬러. SwiftData 모델에 칸을 늘리지 않으려고 UserDefaults에 둔다.
@Observable
final class ReportColorStore {
    static let shared = ReportColorStore()

    /// [plannerId: [kind: hex]]
    private(set) var colors: [String: [String: String]]

    private static let key = "reportColorsByPlanner"

    private init() {
        colors = UserDefaults.standard.dictionary(forKey: Self.key) as? [String: [String: String]] ?? [:]
    }

    private var plannerId: String {
        PlannerService.shared.selectedPlanner?.id ?? ""
    }

    /// 사용자가 고른 색 (없으면 nil)
    func customHex(_ kind: ReportColorKind) -> String? {
        colors[plannerId]?[kind.rawValue]
    }

    /// 칠할 색 hex (고른 색 → 포인트 컬러)
    func hex(_ kind: ReportColorKind) -> String {
        customHex(kind) ?? AppTheme.shared.accentHex
    }

    /// 칠할 색
    func color(_ kind: ReportColorKind) -> Color {
        Color(hex: hex(kind))
    }

    func set(_ hex: String, for kind: ReportColorKind) {
        var planner = colors[plannerId] ?? [:]
        planner[kind.rawValue] = hex
        colors[plannerId] = planner
        save()
    }

    /// 포인트 컬러로 되돌리기
    func reset(_ kind: ReportColorKind) {
        colors[plannerId]?[kind.rawValue] = nil
        save()
    }

    private func save() {
        UserDefaults.standard.set(colors, forKey: Self.key)
    }
}
