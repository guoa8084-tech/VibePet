import AppKit

private final class PixelArtView: NSView {
    private let image: NSImage

    init(frame: NSRect, image: NSImage) {
        self.image = image
        super.init(frame: frame)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current else { return }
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
        guard
            let imageURL = Bundle.main.url(
                forResource: "capvolt",
                withExtension: "png"
            ),
            let image = NSImage(contentsOf: imageURL)
        else {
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
            image: image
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
