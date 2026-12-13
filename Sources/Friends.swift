import AppKit
import Network
import SwiftUI

/// Finds other Blips on the same Wi-Fi (Bonjour) and sends/receives visits. Nothing goes over the internet.
@MainActor
final class FriendsController: ObservableObject {
    struct Friend: Identifiable, Equatable {
        let id: String          // Bonjour service name
        let display: String
        let endpoint: NWEndpoint
    }

    @Published private(set) var nearby: [Friend] = []
    @Published private(set) var running = false

    var onVisitor: ((VisitorInfo) -> Void)?

    private static let type = "_blipvisit._tcp"
    private var listener: NWListener?
    private var browser: NWBrowser?
    private var myService = ""

    func start(pet: Pet) {
        guard !running else { return }
        running = true
        let host = Host.current().localizedName ?? "Mac"
        myService = "\(pet.state.name) on \(host) #\(Int.random(in: 1000...9999))"

        // Listen for visitors
        if let l = try? NWListener(using: .tcp) {
            l.service = NWListener.Service(name: myService, type: Self.type)
            l.newConnectionHandler = { [weak self] conn in
                MainActor.assumeIsolated { self?.receive(on: conn) }
            }
            l.start(queue: .main)
            listener = l
        }

        // Look for friends
        let b = NWBrowser(for: .bonjour(type: Self.type, domain: nil), using: .tcp)
        b.browseResultsChangedHandler = { [weak self] results, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.nearby = results.compactMap { r in
                    guard case let .service(name, _, _, _) = r.endpoint, name != self.myService else { return nil }
                    let display = name.components(separatedBy: " #").first ?? name
                    return Friend(id: name, display: display, endpoint: r.endpoint)
                }.sorted { $0.display < $1.display }
            }
        }
        b.start(queue: .main)
        browser = b
    }

    func stop() {
        listener?.cancel(); listener = nil
        browser?.cancel(); browser = nil
        nearby = []
        running = false
    }

    /// Send your Blip to visit a friend's screen.
    func visit(_ friend: Friend, as info: VisitorInfo, done: @escaping (Bool) -> Void) {
        guard let data = try? JSONEncoder().encode(info) else { done(false); return }
        let conn = NWConnection(to: friend.endpoint, using: .tcp)
        var finished = false
        func finish(_ ok: Bool) {
            guard !finished else { return }
            finished = true
            conn.cancel()
            done(ok)
        }
        conn.stateUpdateHandler = { state in
            MainActor.assumeIsolated {
                switch state {
                case .ready:
                    conn.send(content: data, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { error in
                        MainActor.assumeIsolated { finish(error == nil) }
                    })
                case .failed, .cancelled:
                    finish(false)
                default:
                    break
                }
            }
        }
        conn.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { finish(false) }
    }

    private func receive(on conn: NWConnection) {
        var buffer = Data()
        func read() {
            conn.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
                MainActor.assumeIsolated {
                    if let data { buffer.append(data) }
                    if isComplete || error != nil || buffer.count > 60 * 1024 {
                        conn.cancel()
                        if let info = try? JSONDecoder().decode(VisitorInfo.self, from: buffer) {
                            self?.onVisitor?(info)
                        }
                    } else {
                        read()
                    }
                }
            }
        }
        conn.start(queue: .main)
        read()
    }
}

/// A friend's Blip walking around on your screen for a minute.
@MainActor
final class VisitorController {
    let pet: Pet
    let mover = WindowMover()
    private(set) var panel: PetPanel!
    private lazy var press = PressTracker(pet: pet, mover: mover)
    private lazy var physics = Physics(pet: pet, mover: mover)

    init(info: VisitorInfo, near host: NSWindow) {
        pet = Pet(visitor: info)
        let size = host.frame.size
        let screen = host.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero
        let x = host.frame.minX > screen.midX ? host.frame.minX - 160 : host.frame.minX + 160
        panel = PetPanel(contentRect: NSRect(x: x, y: screen.minY + 200, width: size.width, height: size.height),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        let hostView = NSHostingView(rootView: PetView(pet: pet, mover: mover, press: press))
        hostView.frame = NSRect(origin: .zero, size: size)
        panel.contentView = hostView
        mover.window = panel
        physics.window = panel
        physics.canClimb = false
        mover.onGrab = { [weak self] in self?.physics.grabbed() }
        mover.onRelease = { [weak self] v in self?.physics.released(velocity: v) }
        panel.orderFrontRegardless()
        pet.airborne = true   // drops in from above
        pet.say("hi!! i'm \(info.name) from \(info.owner) 👋", for: 4)
    }

    func frame() { physics.tick(dt: 1.0 / 60.0) }
    func tick() { pet.fastTick() }

    func leave(then done: @escaping () -> Void) {
        pet.say("bye bye! thanks for having me 💖", for: 2.5)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.panel.orderOut(nil)
            done()
        }
    }
}
