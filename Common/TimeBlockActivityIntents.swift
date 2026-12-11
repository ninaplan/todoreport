import AppIntents
import Foundation

/// 실시간 현황(잠금화면) 버튼이 할 일을 앱이 등록하는 곳.
/// 버튼(`LiveActivityIntent`)은 위젯이 아니라 앱 프로세스에서 실행되므로, 앱이 켜질 때 `handler`를 넣는다
/// (`TodoReportApp.init`). 위젯 쪽에서는 비어 있어도 됨
@MainActor
protocol TimeBlockActivityActionHandling: AnyObject {
    func startBlock(blockId: String) async
    func finishBlock(blockId: String) async
}

@MainActor
enum TimeBlockActivityActions {
    static var handler: TimeBlockActivityActionHandling?
}

/// [시작]: 실제로 시작한 시각을 기록 — 블록 시작을 지금으로 (끝은 그대로)
struct TimeBlockStartIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "블록 시작"
    static let isDiscoverable = false

    @Parameter(title: "블록")
    var blockId: String

    init() {}

    init(blockId: String) {
        self.blockId = blockId
    }

    func perform() async throws -> some IntentResult {
        let blockId = blockId
        await TimeBlockActivityActions.handler?.startBlock(blockId: blockId)
        return .result()
    }
}

/// [끝]: 지금 끝낸 걸로 기록하고 완료 (늦게 끝났으면 겹치는 뒤 블록을 밂)
struct TimeBlockFinishIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "블록 끝내기"
    static let isDiscoverable = false

    @Parameter(title: "블록")
    var blockId: String

    init() {}

    init(blockId: String) {
        self.blockId = blockId
    }

    func perform() async throws -> some IntentResult {
        let blockId = blockId
        await TimeBlockActivityActions.handler?.finishBlock(blockId: blockId)
        return .result()
    }
}
