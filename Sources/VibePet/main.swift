import AppKit

private final class PixelArtView: NSView {
    private var images: [NSImage]
    private var frameIndex = 0
    private var isMirrored = false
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

    func play(images: [NSImage], mirrored: Bool = false) {
        self.images = images
        self.isMirrored = mirrored
        frameIndex = 0
        needsDisplay = true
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
    private var movementState = MovementState.idle
    private var homeX: CGFloat = 0
    private var targetX: CGFloat = 0
    private var outwardDirection: CGFloat = 1

    func applicationDidFinishLaunching(_ notification: Notification) {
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
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = petView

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
        scheduleNextWalk()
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
        idleTimer = Timer.scheduledTimer(
            withTimeInterval: Double.random(in: 4...8),
            repeats: false
        ) { [weak self] _ in
            self?.startWalking()
        }
    }

    private func startWalking() {
        guard let window, let screenFrame = window.screen?.visibleFrame else {
            scheduleNextWalk()
            return
        }

        outwardDirection = Bool.random() ? 1 : -1
        let margin: CGFloat = 24
        let minimumX = screenFrame.minX + margin
        let maximumX = screenFrame.maxX - window.frame.width - margin
        let availableDistance = outwardDirection > 0
            ? maximumX - homeX
            : homeX - minimumX
        let distance = min(CGFloat.random(in: 140...260), availableDistance)

        targetX = homeX + outwardDirection * distance
        movementState = .walkingOut
        petView?.play(images: walkImages, mirrored: outwardDirection > 0)

        movementTimer?.invalidate()
        movementTimer = Timer.scheduledTimer(
            withTimeInterval: 1.0 / 60.0,
            repeats: true
        ) { [weak self] _ in
            self?.updateMovement()
        }
    }

    private func updateMovement() {
        guard let window else { return }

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
