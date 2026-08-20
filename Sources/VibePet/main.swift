import AppKit

private final class PixelArtView: NSView {
    private let images: [NSImage]
    private var frameIndex = 0
    private var animationTimer: Timer?

    init(frame: NSRect, images: [NSImage]) {
        self.images = images
        super.init(frame: frame)

        animationTimer = Timer.scheduledTimer(
            withTimeInterval: 0.14,
            repeats: true
        ) { [weak self] _ in
            guard let self else { return }
            self.frameIndex = (self.frameIndex + 1) % self.images.count
            self.needsDisplay = true
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current else { return }
        let image = images[frameIndex]
        context.imageInterpolation = .none
        image.draw(
            in: bounds,
            from: NSRect(origin: .zero, size: image.size),
            operation: .sourceOver,
            fraction: 1
        )
    }
}

private final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let images = (1...6).compactMap { frameNumber -> NSImage? in
            let filename = String(format: "%02d", frameNumber)
            guard let imageURL = Bundle.main.url(
                forResource: filename,
                withExtension: "png",
                subdirectory: "scratch"
            ) else { return nil }
            return NSImage(contentsOf: imageURL)
        }

        guard images.count == 6 else {
            NSApp.terminate(nil)
            return
        }

        let size = NSSize(width: 140, height: 140)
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
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = PixelArtView(
            frame: NSRect(origin: .zero, size: size),
            images: images
        )

        if let visibleFrame = NSScreen.main?.visibleFrame {
            let margin: CGFloat = 24
            window.setFrameOrigin(NSPoint(
                x: visibleFrame.maxX - size.width - margin,
                y: visibleFrame.minY + margin
            ))
        } else {
            window.center()
        }

        window.orderFrontRegardless()
        self.window = window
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
