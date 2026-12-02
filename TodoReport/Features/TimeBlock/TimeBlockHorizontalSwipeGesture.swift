import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// 블록 가로 밀기 — UIKit 제스처.
/// 처음 움직임이 세로면 바로 실패해서 세로 스크롤·길게 눌러 이동이 그대로 동작한다.
/// 다른 제스처(스크롤·화면 끝 날짜 넘기기)와 함께 인식되게 둔다 (막지 않음).
struct TimeBlockHorizontalSwipeGesture: UIGestureRecognizerRepresentable {
    var isEnabled: Bool = true
    /// 시작 지점부터 가로로 움직인 거리
    var onChanged: (CGFloat) -> Void
    /// 손을 뗀 순간의 가로 거리 (취소면 0)
    var onEnded: (CGFloat) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> HorizontalPanGestureRecognizer {
        let recognizer = HorizontalPanGestureRecognizer()
        recognizer.isEnabled = isEnabled
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: HorizontalPanGestureRecognizer, context: Context) {
        recognizer.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ recognizer: HorizontalPanGestureRecognizer, context: Context) {
        let dx = recognizer.translation(in: recognizer.view).x
        switch recognizer.state {
        case .began, .changed:
            onChanged(dx)
        case .ended:
            onEnded(dx)
        case .cancelled, .failed:
            onEnded(0)
        default:
            break
        }
    }
}

/// 가로로 분명하게 움직일 때만 시작하는 팬 제스처
final class HorizontalPanGestureRecognizer: UIPanGestureRecognizer {
    /// 이만큼 움직일 때까지 방향을 정하지 않는다
    private static let decisionDistance: CGFloat = 8
    private var startPoint: CGPoint = .zero
    private var decided = false

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        startPoint = touches.first?.location(in: view?.window) ?? .zero
        decided = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        if !decided, let point = touches.first?.location(in: view?.window) {
            let dx = abs(point.x - startPoint.x)
            let dy = abs(point.y - startPoint.y)
            if max(dx, dy) >= Self.decisionDistance {
                decided = true
                // 세로가 더 크면(또는 비슷하면) 스크롤에 양보
                if dy * 1.2 >= dx {
                    state = .failed
                    return
                }
            }
        }
        super.touchesMoved(touches, with: event)
    }

    override func reset() {
        super.reset()
        decided = false
    }
}
