import UIKit

/// 키보드 위에 떠 있는 유리 알약 막대 (노션·메모 앱처럼 키보드와 띄움, 니나 2026-12-15).
/// 기본 `UIToolbar`는 키보드에 붙고 버튼마다 큰 알약이 생겨 크기·간격을 못 바꿔서 직접 만든다.
/// [→][←] (들여쓰기 있을 때) … [자세히] | [키보드 내리기]
final class KeyboardAccessoryBar: UIView {
    private enum Layout {
        static let barHeight: CGFloat = 48
        static let gapAboveKeyboard: CGFloat = 8
        static let sideInset: CGFloat = 16
        static let innerInset: CGFloat = 8
        static let iconPointSize: CGFloat = 18
        static let titlePointSize: CGFloat = 15
        static let buttonSize: CGFloat = 44
        static let dividerHeight: CGFloat = 20
    }

    private(set) var indentButton: UIButton?
    private(set) var outdentButton: UIButton?

    init(
        showsIndent: Bool,
        title: String?,
        target: AnyObject,
        indentAction: Selector,
        outdentAction: Selector,
        titleAction: Selector,
        dismissAction: Selector
    ) {
        let height = Layout.barHeight + Layout.gapAboveKeyboard
        super.init(frame: CGRect(x: 0, y: 0, width: 0, height: height))
        autoresizingMask = .flexibleWidth
        backgroundColor = .clear

        let glass = UIVisualEffectView(effect: UIGlassEffect())
        glass.cornerConfiguration = .capsule()
        glass.translatesAutoresizingMaskIntoConstraints = false
        addSubview(glass)

        let left = UIStackView()
        left.axis = .horizontal
        left.spacing = 0
        if showsIndent {
            let indent = Self.iconButton("increase.indent", label: String(localized: "들여쓰기"), target: target, action: indentAction)
            let outdent = Self.iconButton("decrease.indent", label: String(localized: "내어쓰기"), target: target, action: outdentAction)
            left.addArrangedSubview(indent)
            left.addArrangedSubview(outdent)
            indentButton = indent
            outdentButton = outdent
        }

        let right = UIStackView()
        right.axis = .horizontal
        right.alignment = .center
        right.spacing = 4
        if let title {
            var config = UIButton.Configuration.plain()
            config.attributedTitle = AttributedString(
                title,
                attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: Layout.titlePointSize)])
            )
            config.baseForegroundColor = .label
            config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10)
            let titleButton = UIButton(configuration: config)
            titleButton.addTarget(target, action: titleAction, for: .touchUpInside)
            titleButton.heightAnchor.constraint(equalToConstant: Layout.buttonSize).isActive = true
            right.addArrangedSubview(titleButton)

            let divider = UIView()
            divider.backgroundColor = .separator
            divider.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                divider.widthAnchor.constraint(equalToConstant: 1),
                divider.heightAnchor.constraint(equalToConstant: Layout.dividerHeight),
            ])
            right.addArrangedSubview(divider)
        }
        right.addArrangedSubview(
            Self.iconButton("keyboard.chevron.compact.down", label: String(localized: "키보드 내리기"), target: target, action: dismissAction)
        )

        [left, right].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            glass.contentView.addSubview($0)
        }

        // 들여쓰기 버튼이 없으면 (수집함 등) 알약을 내용만큼만 — 오른쪽에 붙여 왼쪽이 비어 보이지 않게
        let glassLeading = showsIndent
            ? glass.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Layout.sideInset)
            : glass.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: Layout.sideInset)
        let rightLeading = showsIndent
            ? right.leadingAnchor.constraint(greaterThanOrEqualTo: left.trailingAnchor, constant: 8)
            : right.leadingAnchor.constraint(equalTo: glass.contentView.leadingAnchor, constant: Layout.innerInset)
        NSLayoutConstraint.activate([
            glassLeading,
            rightLeading,
            glass.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Layout.sideInset),
            glass.topAnchor.constraint(equalTo: topAnchor),
            glass.heightAnchor.constraint(equalToConstant: Layout.barHeight),
            left.leadingAnchor.constraint(equalTo: glass.contentView.leadingAnchor, constant: Layout.innerInset),
            left.centerYAnchor.constraint(equalTo: glass.contentView.centerYAnchor),
            right.trailingAnchor.constraint(equalTo: glass.contentView.trailingAnchor, constant: -Layout.innerInset),
            right.centerYAnchor.constraint(equalTo: glass.contentView.centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: Layout.barHeight + Layout.gapAboveKeyboard)
    }

    /// 회색 아이콘 버튼. 누를 수 없으면 시스템이 더 흐리게 그린다
    private static func iconButton(_ symbol: String, label: String, target: AnyObject, action: Selector) -> UIButton {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: symbol)
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: Layout.iconPointSize, weight: .regular)
        config.baseForegroundColor = .secondaryLabel
        let button = UIButton(configuration: config)
        button.accessibilityLabel = label
        button.addTarget(target, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: Layout.buttonSize),
            button.heightAnchor.constraint(equalToConstant: Layout.buttonSize),
        ])
        return button
    }
}
