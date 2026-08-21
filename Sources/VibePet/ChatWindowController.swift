import AppKit

final class ChatWindowController: NSWindowController, NSTextFieldDelegate {
    private let messageStack = NSStackView()
    private let scrollView = NSScrollView()
    private let inputField = NSTextField()

    init(avatar: NSImage?) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "和皮卡丘聊天"
        window.minSize = NSSize(width: 360, height: 460)
        window.center()
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        super.init(window: window)
        buildInterface(avatar: avatar)
        addMessage("嗨，有什么想和我说的吗？", fromUser: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildInterface(avatar: NSImage?) {
        guard let window else { return }

        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        window.contentView = root

        let header = NSVisualEffectView()
        header.material = .headerView
        header.blendingMode = .withinWindow
        header.state = .active
        header.translatesAutoresizingMaskIntoConstraints = false

        let avatarView = NSImageView()
        avatarView.image = avatar
        avatarView.imageScaling = .scaleProportionallyUpOrDown
        avatarView.wantsLayer = true
        avatarView.layer?.cornerRadius = 20
        avatarView.layer?.masksToBounds = true
        avatarView.translatesAutoresizingMaskIntoConstraints = false

        let nameLabel = NSTextField(labelWithString: "皮卡丘")
        nameLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        nameLabel.translatesAutoresizingMaskIntoConstraints = false

        let statusLabel = NSTextField(labelWithString: "在线")
        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        header.addSubview(avatarView)
        header.addSubview(nameLabel)
        header.addSubview(statusLabel)

        let inputBar = NSVisualEffectView()
        inputBar.material = .contentBackground
        inputBar.blendingMode = .withinWindow
        inputBar.state = .active
        inputBar.translatesAutoresizingMaskIntoConstraints = false

        inputField.placeholderString = "输入消息…"
        inputField.font = .systemFont(ofSize: 14)
        inputField.focusRingType = .none
        inputField.bezelStyle = .roundedBezel
        inputField.wantsLayer = true
        inputField.layer?.shadowOpacity = 0
        inputField.layer?.shadowColor = NSColor.clear.cgColor
        inputField.target = self
        inputField.action = #selector(sendMessage)
        inputField.delegate = self
        inputField.translatesAutoresizingMaskIntoConstraints = false

        let sendButton = NSButton(title: "发送", target: self, action: #selector(sendMessage))
        sendButton.bezelStyle = .rounded
        sendButton.controlSize = .large
        sendButton.contentTintColor = .controlAccentColor
        sendButton.wantsLayer = true
        sendButton.layer?.shadowOpacity = 0
        sendButton.layer?.shadowColor = NSColor.clear.cgColor
        sendButton.translatesAutoresizingMaskIntoConstraints = false

        inputBar.addSubview(inputField)
        inputBar.addSubview(sendButton)

        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let documentView = FlippedView()
        documentView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = documentView

        messageStack.orientation = .vertical
        messageStack.alignment = .leading
        messageStack.spacing = 12
        messageStack.edgeInsets = NSEdgeInsets(top: 18, left: 16, bottom: 18, right: 16)
        messageStack.translatesAutoresizingMaskIntoConstraints = false
        documentView.addSubview(messageStack)

        root.addSubview(header)
        root.addSubview(scrollView)
        root.addSubview(inputBar)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 72),

            avatarView.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 14),
            avatarView.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 40),
            avatarView.heightAnchor.constraint(equalToConstant: 40),
            nameLabel.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 12),
            nameLabel.bottomAnchor.constraint(equalTo: avatarView.centerYAnchor, constant: 1),
            statusLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            statusLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 2),

            inputBar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            inputBar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            inputBar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            inputBar.heightAnchor.constraint(equalToConstant: 66),
            inputField.leadingAnchor.constraint(equalTo: inputBar.leadingAnchor, constant: 14),
            inputField.centerYAnchor.constraint(equalTo: inputBar.centerYAnchor),
            inputField.heightAnchor.constraint(equalToConstant: 34),
            sendButton.leadingAnchor.constraint(equalTo: inputField.trailingAnchor, constant: 10),
            sendButton.trailingAnchor.constraint(equalTo: inputBar.trailingAnchor, constant: -14),
            sendButton.centerYAnchor.constraint(equalTo: inputField.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 64),

            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: inputBar.topAnchor),

            documentView.leadingAnchor.constraint(equalTo: scrollView.contentView.leadingAnchor),
            documentView.trailingAnchor.constraint(equalTo: scrollView.contentView.trailingAnchor),
            documentView.topAnchor.constraint(equalTo: scrollView.contentView.topAnchor),
            documentView.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor),

            messageStack.topAnchor.constraint(equalTo: documentView.topAnchor),
            messageStack.leadingAnchor.constraint(equalTo: documentView.leadingAnchor),
            messageStack.trailingAnchor.constraint(equalTo: documentView.trailingAnchor),
            messageStack.bottomAnchor.constraint(equalTo: documentView.bottomAnchor)
        ])
    }

    @objc private func sendMessage() {
        let text = inputField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        inputField.stringValue = ""
        addMessage(text, fromUser: true)

        Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            self?.addMessage("我收到啦", fromUser: false)
        }
    }

    private func addMessage(_ text: String, fromUser: Bool) {
        let row = MessageBubbleRow(text: text, fromUser: fromUser)
        messageStack.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: messageStack.widthAnchor).isActive = true
        window?.contentView?.layoutSubtreeIfNeeded()
        scrollToBottom()
    }

    private func scrollToBottom() {
        guard let documentView = scrollView.documentView else { return }
        let bottom = NSPoint(x: 0, y: max(documentView.bounds.height - scrollView.contentSize.height, 0))
        scrollView.contentView.scroll(to: bottom)
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }
}

private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class MessageBubbleRow: NSView {
    init(text: String, fromUser: Bool) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let bubble = NSView()
        bubble.wantsLayer = true
        bubble.layer?.cornerRadius = 16
        bubble.layer?.backgroundColor = (
            fromUser ? NSColor.controlAccentColor : NSColor.controlBackgroundColor
        ).cgColor
        bubble.translatesAutoresizingMaskIntoConstraints = false

        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 14)
        label.textColor = fromUser ? .white : .labelColor
        label.maximumNumberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false

        addSubview(bubble)
        bubble.addSubview(label)

        let sideConstraint = fromUser
            ? bubble.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16)
            : bubble.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16)

        NSLayoutConstraint.activate([
            sideConstraint,
            bubble.topAnchor.constraint(equalTo: topAnchor),
            bubble.bottomAnchor.constraint(equalTo: bottomAnchor),
            bubble.widthAnchor.constraint(lessThanOrEqualToConstant: 286),
            label.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 9),
            label.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -9),
            label.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 13),
            label.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -13)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
