import SwiftUI

/// 묶음 이름. 기본 이름(「첫 할 일 외 N개」)이 길면 첫 할 일 이름만 줄이고 「외 N개」는 항상 보이게 한다.
/// 글꼴·색·줄긋기는 바깥에서 준다
struct TodoBundleTitleText: View {
    let bundle: TodoBundleInfo

    var body: some View {
        if let rest = bundle.defaultTitleRestCount, let first = bundle.todos.first {
            HStack(spacing: 4) {
                Text(first.title)
                    .lineLimit(1)
                Text("외 \(rest)개")
                    .lineLimit(1)
                    .fixedSize()
            }
        } else {
            Text(bundle.displayTitle)
                .lineLimit(1)
        }
    }
}
