import AppKit

private final class PixelArtView: NSView {
    private var images: [NSImage]
    private var bitmapFrames: [NSBitmapImageRep]
    private var frameIndex = 0
    private var isMirrored = false
    private var isAnimationPaused = false
    private var animationTimer: Timer?
    private var dragStartMouseLocation = NSPoint.zero
    private var dragStartWindowOrigin = NSPoint.zero
    private(set) var isDragging = false
    var onDragBegan: (() -> Void)?
    var onDragEnded: (() -> Void)?
    var onContextMenuRequested: ((NSEvent) -> Void)?

    init(frame: NSRect, images: [NSImage]) {
        self.images = images
        self.bitmapFrames = images.compactMap(Self.bitmapRepresentation)
        super.init(frame: frame)

        animationTimer = Timer.scheduledTimer(
            withTimeInterval: 0.14,
            repeats: true
        ) { [weak self] _ in
            guard let self else { return }
            guard !self.isAnimationPaused else { return }
            self.frameIndex = (self.frameIndex + 1) % self.images.count
            self.needsDisplay = true
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func play(images: [NSImage], mirrored: Bool = false) {
        self.images = images
        bitmapFrames = images.compactMap(Self.bitmapRepresentation)
        self.isMirrored = mirrored
        frameIndex = 0
        needsDisplay = true
    }

    func setAnimationPaused(_ paused: Bool) {
        isAnimationPaused = paused
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current else { return }
        let image = images[frameIndex]
        context.imageInterpolation = .none
        context.cgContext.interpolationQuality = .none

        context.saveGraphicsState()
        if isMirrored {
            context.cgContext.translateBy(x: bounds.width, y: 0)
            context.cgContext.scaleBy(x: -1, y: 1)
        }
        image.draw(
            in: bounds,
            from: NSRect(origin: .zero, size: image.size),
            operation: .sourceOver,
            fraction: 1
        )
        context.restoreGraphicsState()
    }

    func containsVisiblePixel(at point: NSPoint) -> Bool {
        guard bounds.contains(point), frameIndex < bitmapFrames.count else { return false }
        let bitmap = bitmapFrames[frameIndex]
        var normalizedX = point.x / bounds.width
        if isMirrored { normalizedX = 1 - normalizedX }
        let normalizedY = point.y / bounds.height
        let pixelX = min(max(Int(normalizedX * CGFloat(bitmap.pixelsWide)), 0), bitmap.pixelsWide - 1)
        let pixelY = min(max(Int(normalizedY * CGFloat(bitmap.pixelsHigh)), 0), bitmap.pixelsHigh - 1)
        return (bitmap.colorAt(x: pixelX, y: pixelY)?.alphaComponent ?? 0) > 0.05
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard containsVisiblePixel(at: point), let window else { return }
        isDragging = true
        dragStartMouseLocation = NSEvent.mouseLocation
        dragStartWindowOrigin = window.frame.origin
        onDragBegan?()
    }

    override func mouseDragged(with event: NSEvent) {
        guard isDragging, let window else { return }
        let mouseLocation = NSEvent.mouseLocation
        window.setFrameOrigin(NSPoint(
            x: dragStartWindowOrigin.x + mouseLocation.x - dragStartMouseLocation.x,
            y: dragStartWindowOrigin.y + mouseLocation.y - dragStartMouseLocation.y
        ))
    }

    override func mouseUp(with event: NSEvent) {
        guard isDragging else { return }
        isDragging = false
        onDragEnded?()
    }

    override func rightMouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard containsVisiblePixel(at: point) else { return }
        onContextMenuRequested?(event)
    }

    private static func bitmapRepresentation(for image: NSImage) -> NSBitmapImageRep? {
        guard let data = image.tiffRepresentation else { return nil }
        return NSBitmapImageRep(data: data)
    }
}

private final class AppDelegate: NSObject, NSApplicationDelegate {
    private enum MovementState {
        case idle
        case walkingOut
        case walkingBack
    }

    private var window: NSWindow?
    private var petView: PixelArtView?
    private var idleImages: [NSImage] = []
    private var walkImages: [NSImage] = []
    private var idleTimer: Timer?
    private var movementTimer: Timer?
    private var mousePassThroughTimer: Timer?
    private var greetingTimer: Timer?
    private var greetingWindow: NSPanel?
    private var chatWindowController: ChatWindowController?
    private var movementState = MovementState.idle
    private var isPaused = false
    private var homeX: CGFloat = 0
    private var targetX: CGFloat = 0
    private var outwardDirection: CGFloat = 1

    func applicationDidFinishLaunching(_ notification: Notification) {
        installEditMenu()
        idleImages = loadImages(count: 6, subdirectory: "scratch")
        walkImages = loadImages(count: 8, subdirectory: "walk")

        guard idleImages.count == 6, walkImages.count == 8 else {
            NSApp.terminate(nil)
            return
        }

        let size = NSSize(width: 140, height: 140)
        let petView = PixelArtView(
            frame: NSRect(origin: .zero, size: size),
            images: idleImages
        )
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.level = .floating
        window.isMovable = false
        window.isMovableByWindowBackground = false
        window.acceptsMouseMovedEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = petView

        petView.onDragBegan = { [weak self] in
            self?.beginDragging()
        }
        petView.onDragEnded = { [weak self] in
            self?.finishDragging()
        }
        petView.onContextMenuRequested = { [weak self, weak petView] event in
            guard let self, let petView else { return }
            self.showContextMenu(for: event, in: petView)
        }

        if let visibleFrame = NSScreen.main?.visibleFrame {
            let margin: CGFloat = 24
            homeX = visibleFrame.midX - size.width / 2
            window.setFrameOrigin(NSPoint(
                x: homeX,
                y: visibleFrame.minY + margin
            ))
        } else {
            window.center()
            homeX = window.frame.minX
        }

        window.orderFrontRegardless()
        self.petView = petView
        self.window = window
        startMousePassThroughMonitoring()
        scheduleNextWalk()
    }

    private func installEditMenu() {
        let mainMenu = NSMenu()
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")

        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "复制", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)
        NSApp.mainMenu = mainMenu
    }

    private func loadImages(count: Int, subdirectory: String) -> [NSImage] {
        (1...count).compactMap { frameNumber -> NSImage? in
            let filename = String(format: "%02d", frameNumber)
            guard let imageURL = Bundle.main.url(
                forResource: filename,
                withExtension: "png",
                subdirectory: subdirectory
            ) else { return nil }
            return NSImage(contentsOf: imageURL)
        }
    }

    private func scheduleNextWalk() {
        movementState = .idle
        petView?.play(images: idleImages)
        idleTimer?.invalidate()
        idleTimer = nil
        guard !isPaused else { return }
        idleTimer = Timer.scheduledTimer(
            withTimeInterval: Double.random(in: 4...8),
            repeats: false
        ) { [weak self] _ in
            self?.startWalking()
        }
    }

    private func startWalking() {
        guard !isPaused else { return }
        guard let window, let screenFrame = window.screen?.visibleFrame else {
            scheduleNextWalk()
            return
        }

        let margin: CGFloat = 24
        let minimumX = screenFrame.minX + margin
        let maximumX = screenFrame.maxX - window.frame.width - margin
        let leftSpace = max(homeX - minimumX, 0)
        let rightSpace = max(maximumX - homeX, 0)

        if leftSpace < 40 && rightSpace < 40 {
            scheduleNextWalk()
            return
        } else if leftSpace < 40 {
            outwardDirection = 1
        } else if rightSpace < 40 {
            outwardDirection = -1
        } else {
            outwardDirection = Bool.random() ? 1 : -1
        }

        let availableDistance = outwardDirection > 0
            ? rightSpace
            : leftSpace
        let distance = min(CGFloat.random(in: 140...260), availableDistance)

        targetX = homeX + outwardDirection * distance
        movementState = .walkingOut
        petView?.play(images: walkImages, mirrored: outwardDirection > 0)

        startMovementTimer()
    }

    private func startMovementTimer() {
        movementTimer?.invalidate()
        movementTimer = Timer.scheduledTimer(
            withTimeInterval: 1.0 / 60.0,
            repeats: true
        ) { [weak self] _ in
            self?.updateMovement()
        }
    }

    private func updateMovement() {
        guard !isPaused, let window else { return }

        let step: CGFloat = 1.5
        var origin = window.frame.origin

        switch movementState {
        case .idle:
            return
        case .walkingOut:
            origin.x += outwardDirection * step
            if (outwardDirection > 0 && origin.x >= targetX) ||
                (outwardDirection < 0 && origin.x <= targetX) {
                origin.x = targetX
                movementState = .walkingBack
                petView?.play(images: walkImages, mirrored: outwardDirection < 0)
            }
        case .walkingBack:
            origin.x -= outwardDirection * step
            if (outwardDirection > 0 && origin.x <= homeX) ||
                (outwardDirection < 0 && origin.x >= homeX) {
                origin.x = homeX
                window.setFrameOrigin(origin)
                movementTimer?.invalidate()
                movementTimer = nil
                scheduleNextWalk()
                return
            }
        }

        window.setFrameOrigin(origin)
        positionGreetingWindow()
    }

    private func startMousePassThroughMonitoring() {
        mousePassThroughTimer?.invalidate()
        mousePassThroughTimer = Timer.scheduledTimer(
            withTimeInterval: 1.0 / 60.0,
            repeats: true
        ) { [weak self] _ in
            guard let self, let window = self.window, let petView = self.petView else { return }
            if petView.isDragging {
                window.ignoresMouseEvents = false
                return
            }

            let windowPoint = window.convertPoint(fromScreen: NSEvent.mouseLocation)
            let viewPoint = petView.convert(windowPoint, from: nil)
            window.ignoresMouseEvents = !petView.containsVisiblePixel(at: viewPoint)
            self.positionGreetingWindow()
        }
    }

    private func beginDragging() {
        idleTimer?.invalidate()
        idleTimer = nil
        movementTimer?.invalidate()
        movementTimer = nil
        movementState = .idle
        petView?.play(images: idleImages)
        window?.ignoresMouseEvents = false
    }

    private func finishDragging() {
        guard let window else { return }
        homeX = window.frame.minX
        scheduleNextWalk()
    }

    private func showContextMenu(for event: NSEvent, in view: NSView) {
        let menu = NSMenu()

        let greetingItem = NSMenuItem(
            title: "打招呼",
            action: #selector(sayHello),
            keyEquivalent: ""
        )
        greetingItem.target = self
        menu.addItem(greetingItem)

        let chatItem = NSMenuItem(
            title: "聊天",
            action: #selector(openChat),
            keyEquivalent: ""
        )
        chatItem.target = self
        menu.addItem(chatItem)

        let pauseItem = NSMenuItem(
            title: isPaused ? "继续" : "暂停",
            action: #selector(togglePause),
            keyEquivalent: ""
        )
        pauseItem.target = self
        menu.addItem(pauseItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "退出",
            action: #selector(quitApplication),
            keyEquivalent: ""
        )
        quitItem.target = self
        menu.addItem(quitItem)

        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }

    @objc private func sayHello() {
        if greetingWindow == nil {
            greetingWindow = makeGreetingWindow()
        }
        positionGreetingWindow()
        greetingWindow?.orderFrontRegardless()

        greetingTimer?.invalidate()
        greetingTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            self?.greetingWindow?.orderOut(nil)
        }
    }

    @objc private func togglePause() {
        isPaused.toggle()
        petView?.setAnimationPaused(isPaused)

        idleTimer?.invalidate()
        idleTimer = nil
        movementTimer?.invalidate()
        movementTimer = nil

        guard !isPaused else { return }
        if movementState == .idle {
            scheduleNextWalk()
        } else {
            startMovementTimer()
        }
    }

    @objc private func openChat() {
        if chatWindowController == nil {
            let avatar = idleImages.first
            chatWindowController = ChatWindowController(avatar: avatar)
        }
        NSApp.activate(ignoringOtherApps: true)
        chatWindowController?.showWindow(nil)
        chatWindowController?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func quitApplication() {
        NSApp.terminate(nil)
    }

    private func makeGreetingWindow() -> NSPanel {
        let bubbleSize = NSSize(width: 88, height: 38)
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: bubbleSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.level = .floating
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let background = NSVisualEffectView(frame: NSRect(origin: .zero, size: bubbleSize))
        background.material = .popover
        background.blendingMode = .withinWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 10

        let label = NSTextField(labelWithString: "你好呀")
        label.alignment = .center
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.frame = NSRect(x: 8, y: 9, width: bubbleSize.width - 16, height: 20)
        background.addSubview(label)
        panel.contentView = background
        return panel
    }

    private func positionGreetingWindow() {
        guard
            let petWindow = window,
            let greetingWindow
        else { return }

        let gap: CGFloat = 8
        let screenFrame = petWindow.screen?.visibleFrame
        var x = petWindow.frame.maxX + gap
        if let screenFrame, x + greetingWindow.frame.width > screenFrame.maxX {
            x = petWindow.frame.minX - greetingWindow.frame.width - gap
        }
        let y = petWindow.frame.midY - greetingWindow.frame.height / 2
        greetingWindow.setFrameOrigin(NSPoint(x: x, y: y))
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

let application = NSApplication.shared
private let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
