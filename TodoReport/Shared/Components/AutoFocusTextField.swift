import SwiftUI
import UIKit

/// UIKit 기반 텍스트 필드. 등장 시 자동 포커스, Return 키 동작을 콜백으로 제어.
struct AutoFocusTextField: View {
    @Binding var text: String
    let placeholder: String
    /// 설정 시 Dynamic Type에 맞춰 스케일 (SwiftUI `.font(.body)` 등과 동일 계열).
    var textStyle: UIFont.TextStyle? = nil
    /// textStyle 미지정 시에만 사용. 고정 pt — Dynamic Type 미반영.
    var font: UIFont? = nil
    var returnKeyType: UIReturnKeyType = .done
    var contentVerticalAlignment: UITextField.ContentVerticalAlignment = .center
    /// false로 설정하면 등장 시 자동 포커스 없음 (편집 시트 등 기존 내용 수정 시 사용).
    var autoFocus: Bool = true
    var axis: Axis = .horizontal
    /// Return 키 눌림 시 호출. true 반환 → firstResponder 유지 + 텍스트 clear, false 반환 → resign.
    var onReturn: (() -> Bool)? = nil
    /// 포커스를 잃는 모든 경우에 호출 (Return으로 resign + 외부 탭).
    var onDismiss: (() -> Void)? = nil
    /// true면 UIViewRepresentable dismantle 시에도 onDismiss를 호출한다.
    /// List 셀 재구성이 잦은 화면(투두 탭)은 기본 false. 시트/셀 제거 시 저장이 필요한 수집함만 opt-in.
    var flushDismissOnDismantle: Bool = false
    /// 키보드 액세서리 버튼 제목. nil이면 액세서리 없음.
    var keyboardAccessoryTitle: String? = nil
    var onKeyboardAccessory: (() -> Void)? = nil
    /// 키보드 위 들여쓰기·내어쓰기 버튼 (한 줄 입력칸만). nil이면 없음
    var indentControls: KeyboardIndentControls? = nil

    var body: some View {
        switch axis {
        case .vertical:
            AutoFocusMultilineTextFieldRepresentable(
                text: $text,
                placeholder: placeholder,
                textStyle: textStyle,
                font: font,
                autoFocus: autoFocus,
                onDismiss: onDismiss,
                flushDismissOnDismantle: flushDismissOnDismantle
            )
        default:
            AutoFocusSingleLineTextFieldRepresentable(
                text: $text,
                placeholder: placeholder,
                textStyle: textStyle,
                font: font,
                returnKeyType: returnKeyType,
                contentVerticalAlignment: contentVerticalAlignment,
                autoFocus: autoFocus,
                onReturn: onReturn,
                onDismiss: onDismiss,
                flushDismissOnDismantle: flushDismissOnDismantle,
                keyboardAccessoryTitle: keyboardAccessoryTitle,
                onKeyboardAccessory: onKeyboardAccessory,
                indentControls: indentControls
            )
        }
    }
}

// MARK: - Auto focus retry

/// List 삽입·키보드 dismiss 직후 becomeFirstResponder가 실패할 수 있어 짧게 재시도.
/// 뷰가 window에서 떨어지면 시퀀스를 즉시 취소한다. 상한 ≈2초(거부 창 커버).
private final class AutoFocusRetrySession {
    private(set) var isCancelled = false

    func cancel() {
        isCancelled = true
    }
}

private enum AutoFocusRetry {
    private static let interval: TimeInterval = 0.03
    private static let maxAttempts = 67

    /// 즉시 시도 실패 후에만 호출. 다음 런루프부터 재시도.
    static func schedule(on view: UIView, session: AutoFocusRetrySession) {
        DispatchQueue.main.async { [weak view] in
            guard let view else { return }
            attempt(view: view, session: session, remaining: maxAttempts)
        }
    }

    private static func attempt(view: UIView, session: AutoFocusRetrySession, remaining: Int) {
        guard !session.isCancelled, remaining > 0 else { return }
        guard view.window != nil else {
            session.cancel()
            return
        }

        if view.becomeFirstResponder() || view.isFirstResponder {
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + interval) { [weak view] in
            guard !session.isCancelled, let view else { return }
            attempt(view: view, session: session, remaining: remaining - 1)
        }
    }
}

// MARK: - Single line (UITextField)

/// 인스턴스당 자동 포커스 1회. 재추가는 SwiftUI `.id(epoch)`로 새 인스턴스를 만든다.
private final class AutoFocusUITextField: UITextField {
    var shouldAutoFocus = false
    private var didAttemptAutoFocus = false
    private var retrySession: AutoFocusRetrySession?

    deinit {
        retrySession?.cancel()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            retrySession?.cancel()
            retrySession = nil
            if isFirstResponder {
                resignFirstResponder()
            }
            return
        }
        guard shouldAutoFocus, !didAttemptAutoFocus else { return }
        didAttemptAutoFocus = true

        // 첫 시도는 async 없이 즉시 — 실패할 때만 재시도 시퀀스.
        if becomeFirstResponder() || isFirstResponder {
            return
        }
        let session = AutoFocusRetrySession()
        retrySession = session
        AutoFocusRetry.schedule(on: self, session: session)
    }
}

private struct AutoFocusSingleLineTextFieldRepresentable: UIViewRepresentable {
    @Binding var text: String
    let placeholder: String
    var textStyle: UIFont.TextStyle? = nil
    var font: UIFont? = nil
    var returnKeyType: UIReturnKeyType = .done
    var contentVerticalAlignment: UITextField.ContentVerticalAlignment = .center
    var autoFocus: Bool = true
    var onReturn: (() -> Bool)? = nil
    var onDismiss: (() -> Void)? = nil
    var flushDismissOnDismantle: Bool = false
    var keyboardAccessoryTitle: String? = nil
    var onKeyboardAccessory: (() -> Void)? = nil
    var indentControls: KeyboardIndentControls? = nil

    private func resolvedFont(compatibleWith traitCollection: UITraitCollection) -> UIFont {
        if let textStyle {
            return UIFont.preferredFont(forTextStyle: textStyle, compatibleWith: traitCollection)
        }
        if let font {
            return font
        }
        return UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection)
    }

    func makeUIView(context: Context) -> AutoFocusUITextField {
        let tf = AutoFocusUITextField()
        tf.placeholder = placeholder
        tf.font = resolvedFont(compatibleWith: tf.traitCollection)
        tf.returnKeyType = returnKeyType
        tf.borderStyle = .none
        tf.contentVerticalAlignment = contentVerticalAlignment
        tf.delegate = context.coordinator
        tf.addTarget(context.coordinator, action: #selector(Coordinator.textChanged(_:)), for: .editingChanged)
        tf.shouldAutoFocus = autoFocus
        tf.text = text
        applyAccessory(to: tf, context: context)
        return tf
    }

    func updateUIView(_ tf: AutoFocusUITextField, context: Context) {
        if textStyle != nil {
            tf.font = resolvedFont(compatibleWith: tf.traitCollection)
        }
        tf.contentVerticalAlignment = contentVerticalAlignment
        if tf.placeholder != placeholder { tf.placeholder = placeholder }
        if tf.markedTextRange == nil, tf.text != text { tf.text = text }
        context.coordinator.onReturn = onReturn
        context.coordinator.onDismiss = onDismiss
        context.coordinator.flushDismissOnDismantle = flushDismissOnDismantle
        context.coordinator.onKeyboardAccessory = onKeyboardAccessory
        applyAccessory(to: tf, context: context)
    }

    /// 키보드 위 막대: 왼쪽 [→][←] (들여쓰기 있을 때) + 오른쪽 제목 버튼 (있을 때).
    /// 구성(제목·들여쓰기 유무)이 바뀔 때만 새로 만들고, 평소엔 버튼 켜짐·꺼짐만 바꾼다
    private func applyAccessory(to tf: AutoFocusUITextField, context: Context) {
        let coordinator = context.coordinator
        coordinator.indentControls = indentControls
        guard keyboardAccessoryTitle != nil || indentControls != nil else {
            tf.inputAccessoryView = nil
            coordinator.accessoryKey = nil
            coordinator.indentButton = nil
            coordinator.outdentButton = nil
            return
        }
        let key = "\(keyboardAccessoryTitle ?? "")|\(indentControls != nil)"
        if coordinator.accessoryKey != key || tf.inputAccessoryView == nil {
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            var items: [UIBarButtonItem] = []
            if indentControls != nil {
                let indent = UIBarButtonItem(
                    image: UIImage(systemName: "increase.indent"),
                    style: .plain,
                    target: coordinator,
                    action: #selector(Coordinator.indentTapped)
                )
                indent.accessibilityLabel = String(localized: "들여쓰기")
                let outdent = UIBarButtonItem(
                    image: UIImage(systemName: "decrease.indent"),
                    style: .plain,
                    target: coordinator,
                    action: #selector(Coordinator.outdentTapped)
                )
                outdent.accessibilityLabel = String(localized: "내어쓰기")
                items.append(contentsOf: [indent, outdent])
                coordinator.indentButton = indent
                coordinator.outdentButton = outdent
            } else {
                coordinator.indentButton = nil
                coordinator.outdentButton = nil
            }
            items.append(UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil))
            if let keyboardAccessoryTitle {
                items.append(UIBarButtonItem(
                    title: keyboardAccessoryTitle,
                    style: .plain,
                    target: coordinator,
                    action: #selector(Coordinator.accessoryTapped)
                ))
            }
            toolbar.items = items
            coordinator.accessoryKey = key
            tf.inputAccessoryView = toolbar
            if tf.isFirstResponder { tf.reloadInputViews() }
        }
        coordinator.indentButton?.isEnabled = indentControls?.canIndent ?? false
        coordinator.outdentButton?.isEnabled = indentControls?.canOutdent ?? false
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            text: $text,
            onReturn: onReturn,
            onDismiss: onDismiss,
            flushDismissOnDismantle: flushDismissOnDismantle,
            onKeyboardAccessory: onKeyboardAccessory
        )
    }

    static func dismantleUIView(_ uiView: AutoFocusUITextField, coordinator: Coordinator) {
        guard coordinator.flushDismissOnDismantle else { return }
        coordinator.flushDismiss(from: uiView)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String
        var onReturn: (() -> Bool)?
        var onDismiss: (() -> Void)?
        var flushDismissOnDismantle: Bool
        var onKeyboardAccessory: (() -> Void)?
        var indentControls: KeyboardIndentControls?
        /// 지금 키보드 위 막대 구성 (제목|들여쓰기 유무)
        var accessoryKey: String?
        weak var indentButton: UIBarButtonItem?
        weak var outdentButton: UIBarButtonItem?
        private var didDismiss = false

        init(
            text: Binding<String>,
            onReturn: (() -> Bool)?,
            onDismiss: (() -> Void)?,
            flushDismissOnDismantle: Bool,
            onKeyboardAccessory: (() -> Void)?
        ) {
            _text = text
            self.onReturn = onReturn
            self.onDismiss = onDismiss
            self.flushDismissOnDismantle = flushDismissOnDismantle
            self.onKeyboardAccessory = onKeyboardAccessory
        }

        @objc func textChanged(_ tf: UITextField) {
            if tf.markedTextRange == nil {
                text = tf.text ?? ""
            }
        }

        @objc func accessoryTapped() {
            onKeyboardAccessory?()
        }

        @objc func indentTapped() {
            guard let controls = indentControls, controls.canIndent else { return }
            controls.onIndent()
        }

        @objc func outdentTapped() {
            guard let controls = indentControls, controls.canOutdent else { return }
            controls.onOutdent()
        }

        func textFieldShouldReturn(_ tf: UITextField) -> Bool {
            if let handler = onReturn {
                if handler() {
                    tf.text = ""
                } else {
                    tf.resignFirstResponder()
                }
            } else {
                tf.resignFirstResponder()
            }
            return false
        }

        func textFieldDidEndEditing(_ tf: UITextField) {
            flushDismiss(from: tf)
        }

        /// List 셀 제거 등으로 window가 먼저 끊기면 didEndEditing이 빠질 수 있어 dismantle에서도 호출.
        func flushDismiss(from tf: UITextField) {
            guard !didDismiss else { return }
            didDismiss = true
            if tf.markedTextRange == nil {
                text = tf.text ?? ""
            } else {
                text = tf.text ?? text
            }
            onDismiss?()
        }
    }
}

// MARK: - Multiline (UITextView)

private final class GrowingTextView: UITextView {
    var minContentHeight: CGFloat = 36
    var shouldAutoFocus = false
    private var didAttemptAutoFocus = false
    private var retrySession: AutoFocusRetrySession?

    deinit {
        retrySession?.cancel()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            retrySession?.cancel()
            retrySession = nil
            if isFirstResponder {
                resignFirstResponder()
            }
            return
        }
        guard shouldAutoFocus, !didAttemptAutoFocus else { return }
        didAttemptAutoFocus = true

        if becomeFirstResponder() || isFirstResponder {
            return
        }
        let session = AutoFocusRetrySession()
        retrySession = session
        AutoFocusRetry.schedule(on: self, session: session)
    }

    override var intrinsicContentSize: CGSize {
        let width = bounds.width > 0 ? bounds.width : (superview?.bounds.width ?? 0)
        guard width > 0 else {
            return CGSize(width: UIView.noIntrinsicMetric, height: minContentHeight)
        }
        let fitted = sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: UIView.noIntrinsicMetric, height: max(minContentHeight, fitted.height))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        invalidateIntrinsicContentSize()
    }
}

private struct AutoFocusMultilineTextFieldRepresentable: UIViewRepresentable {
    @Binding var text: String
    let placeholder: String
    var textStyle: UIFont.TextStyle? = nil
    var font: UIFont? = nil
    var autoFocus: Bool = true
    var onDismiss: (() -> Void)? = nil
    var flushDismissOnDismantle: Bool = false

    private func resolvedFont(compatibleWith traitCollection: UITraitCollection) -> UIFont {
        if let textStyle {
            return UIFont.preferredFont(forTextStyle: textStyle, compatibleWith: traitCollection)
        }
        if let font {
            return font
        }
        return UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection)
    }

    func makeUIView(context: Context) -> GrowingTextView {
        let tv = GrowingTextView()
        tv.font = resolvedFont(compatibleWith: tv.traitCollection)
        tv.backgroundColor = .clear
        tv.textContainerInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.isScrollEnabled = false
        tv.delegate = context.coordinator
        tv.text = text
        tv.shouldAutoFocus = autoFocus

        let placeholderLabel = UILabel()
        placeholderLabel.text = placeholder
        placeholderLabel.font = tv.font
        placeholderLabel.textColor = .placeholderText
        placeholderLabel.numberOfLines = 0
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        placeholderLabel.isHidden = !text.isEmpty
        tv.addSubview(placeholderLabel)
        NSLayoutConstraint.activate([
            placeholderLabel.topAnchor.constraint(equalTo: tv.topAnchor, constant: 8),
            placeholderLabel.leadingAnchor.constraint(equalTo: tv.leadingAnchor),
            placeholderLabel.trailingAnchor.constraint(equalTo: tv.trailingAnchor)
        ])
        context.coordinator.placeholderLabel = placeholderLabel

        return tv
    }

    func updateUIView(_ tv: GrowingTextView, context: Context) {
        if textStyle != nil {
            tv.font = resolvedFont(compatibleWith: tv.traitCollection)
            context.coordinator.placeholderLabel?.font = tv.font
        }
        if tv.markedTextRange == nil, tv.text != text {
            tv.text = text
        }
        context.coordinator.placeholderLabel?.isHidden = !tv.text.isEmpty
        context.coordinator.onDismiss = onDismiss
        context.coordinator.flushDismissOnDismantle = flushDismissOnDismantle
        tv.invalidateIntrinsicContentSize()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: GrowingTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width > 0 else { return nil }
        let fitted = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: max(uiView.minContentHeight, fitted.height))
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            text: $text,
            onDismiss: onDismiss,
            flushDismissOnDismantle: flushDismissOnDismantle
        )
    }

    static func dismantleUIView(_ uiView: GrowingTextView, coordinator: Coordinator) {
        guard coordinator.flushDismissOnDismantle else { return }
        coordinator.flushDismiss(from: uiView)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        @Binding var text: String
        var onDismiss: (() -> Void)?
        var flushDismissOnDismantle: Bool
        weak var placeholderLabel: UILabel?
        private var didDismiss = false

        init(
            text: Binding<String>,
            onDismiss: (() -> Void)?,
            flushDismissOnDismantle: Bool
        ) {
            _text = text
            self.onDismiss = onDismiss
            self.flushDismissOnDismantle = flushDismissOnDismantle
        }

        func textViewDidChange(_ textView: UITextView) {
            placeholderLabel?.isHidden = !textView.text.isEmpty
            if textView.markedTextRange == nil {
                text = textView.text ?? ""
            }
            textView.invalidateIntrinsicContentSize()
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            flushDismiss(from: textView)
        }

        func flushDismiss(from textView: UITextView) {
            guard !didDismiss else { return }
            didDismiss = true
            if textView.markedTextRange == nil {
                text = textView.text ?? ""
            } else {
                text = textView.text ?? text
            }
            placeholderLabel?.isHidden = !textView.text.isEmpty
            textView.invalidateIntrinsicContentSize()
            onDismiss?()
        }
    }
}
