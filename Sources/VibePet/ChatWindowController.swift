import AppKit

final class ChatWindowController: NSWindowController, NSTextFieldDelegate {
    private let messageStack = NSStackView()
    private let scrollView = NSScrollView()
    private let inputField = NSTextField()
    private let sendButton = NSButton(title: "发送", target: nil, action: nil)
    private let statusLabel = NSTextField(labelWithString: "在线")
    private var conversation: [AIHubMixMessage] = []
    private var typewriterTimer: Timer?
    private var isRequesting = false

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

        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        let configButton = NSButton(title: "AI 配置", target: self, action: #selector(showConfiguration))
        configButton.bezelStyle = .inline
        configButton.font = .systemFont(ofSize: 12)
        configButton.translatesAutoresizingMaskIntoConstraints = false

        header.addSubview(avatarView)
        header.addSubview(nameLabel)
        header.addSubview(statusLabel)
        header.addSubview(configButton)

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

        sendButton.target = self
        sendButton.action = #selector(sendMessage)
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
            configButton.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -14),
            configButton.centerYAnchor.constraint(equalTo: header.centerYAnchor),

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
        guard !text.isEmpty, !isRequesting else { return }

        guard let config = AIHubMixConfigStore.load(), config.isComplete else {
            showMissingConfigurationAlert()
            return
        }

        inputField.stringValue = ""
        addMessage(text, fromUser: true)
        conversation.append(AIHubMixMessage(role: "user", content: text))
        setRequesting(true)

        let requestMessages = conversation
        Task { [weak self] in
            do {
                let reply = try await AIHubMixClient.send(
                    messages: requestMessages,
                    config: config
                )
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.conversation.append(AIHubMixMessage(role: "assistant", content: reply))
                    self.showTypewriterReply(reply)
                }
            } catch {
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.addMessage("请求失败：\(error.localizedDescription)", fromUser: false)
                    self.setRequesting(false)
                }
            }
        }
    }

    private func setRequesting(_ requesting: Bool) {
        isRequesting = requesting
        inputField.isEnabled = !requesting
        sendButton.isEnabled = !requesting
        statusLabel.stringValue = requesting ? "正在思考…" : "在线"
    }

    private func showTypewriterReply(_ reply: String) {
        typewriterTimer?.invalidate()
        let row = addMessage("", fromUser: false)
        let characters = Array(reply)
        var index = 0
        var displayedText = ""

        typewriterTimer = Timer.scheduledTimer(withTimeInterval: 0.025, repeats: true) { [weak self, weak row] timer in
            guard let self, let row else {
                timer.invalidate()
                return
            }
            guard index < characters.count else {
                timer.invalidate()
                self.typewriterTimer = nil
                self.setRequesting(false)
                return
            }
            displayedText.append(characters[index])
            index += 1
            row.updateText(displayedText)
            self.window?.contentView?.layoutSubtreeIfNeeded()
            self.scrollToBottom()
        }
    }

    @discardableResult
    private func addMessage(_ text: String, fromUser: Bool) -> MessageBubbleRow {
        let row = MessageBubbleRow(text: text, fromUser: fromUser)
        messageStack.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: messageStack.widthAnchor).isActive = true
        window?.contentView?.layoutSubtreeIfNeeded()
        scrollToBottom()
        return row
    }

    private func showMissingConfigurationAlert() {
        guard let window else { return }
        let alert = NSAlert()
        alert.messageText = "请先配置 AIHubMix"
        alert.informativeText = "发送消息前，需要填写 API Key、模型名称和接口地址。"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "去配置")
        alert.addButton(withTitle: "取消")
        alert.beginSheetModal(for: window) { [weak self] response in
            if response == .alertFirstButtonReturn {
                self?.showConfiguration()
            }
        }
    }

    @objc private func showConfiguration() {
        guard let window else { return }
        let existing = AIHubMixConfigStore.load()

        let apiKeyField = NSSecureTextField(frame: NSRect(x: 92, y: 76, width: 330, height: 24))
        apiKeyField.stringValue = existing?.apiKey ?? ""
        apiKeyField.placeholderString = "AIHubMix API Key"

        let modelField = NSTextField(frame: NSRect(x: 92, y: 42, width: 330, height: 24))
        modelField.stringValue = existing?.model ?? ""
        modelField.placeholderString = "例如：gpt-4o-mini"

        let endpointField = NSTextField(frame: NSRect(x: 92, y: 8, width: 330, height: 24))
        endpointField.stringValue = existing?.endpoint ?? "https://aihubmix.com/v1/chat/completions"

        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 422, height: 108))
        let labels = ["API Key", "模型名称", "接口地址"]
        let yPositions: [CGFloat] = [78, 44, 10]
        for (labelText, y) in zip(labels, yPositions) {
            let label = NSTextField(labelWithString: labelText)
            label.alignment = .right
            label.frame = NSRect(x: 0, y: y, width: 82, height: 20)
            accessory.addSubview(label)
        }
        accessory.addSubview(apiKeyField)
        accessory.addSubview(modelField)
        accessory.addSubview(endpointField)

        let alert = NSAlert()
        alert.messageText = "AIHubMix 配置"
        alert.informativeText = "配置仅保存在本机，不会提交到 Git。"
        alert.alertStyle = .informational
        alert.accessoryView = accessory
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")

        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn else { return }
            let config = AIHubMixConfig(
                apiKey: apiKeyField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines),
                model: modelField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines),
                endpoint: endpointField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            guard config.isComplete else {
                self?.showSimpleAlert(title: "配置不完整", message: "请填写 API Key、模型名称和接口地址。")
                return
            }
            do {
                try AIHubMixConfigStore.save(config)
                self?.statusLabel.stringValue = "AIHubMix 已配置"
            } catch {
                self?.showSimpleAlert(title: "保存失败", message: error.localizedDescription)
            }
        }
    }

    private func showSimpleAlert(title: String, message: String) {
        guard let window else { return }
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "好")
        alert.beginSheetModal(for: window)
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
    private let label: NSTextField

    init(text: String, fromUser: Bool) {
        self.label = NSTextField(wrappingLabelWithString: text)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let bubble = NSView()
        bubble.wantsLayer = true
        bubble.layer?.cornerRadius = 16
        bubble.layer?.backgroundColor = (
            fromUser ? NSColor.controlAccentColor : NSColor.controlBackgroundColor
        ).cgColor
        bubble.translatesAutoresizingMaskIntoConstraints = false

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

    func updateText(_ text: String) {
        label.stringValue = text
        label.invalidateIntrinsicContentSize()
        needsLayout = true
    }
}
