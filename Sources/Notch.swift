import AppKit
import SwiftUI

/// Sends Blip up into Brimly's notch, where he lives as a live activity.
/// The two apps talk with distributed notifications (they stay on this Mac):
/// Blip sends a little picture of himself ~8 times a second, plus whatever he's saying.
@MainActor
final class NotchLink {
    private enum Name {
        static let enter = Notification.Name("local.blip.notch.enter")
        static let frame = Notification.Name("local.blip.notch.frame")
        static let leave = Notification.Name("local.blip.notch.leave")
        static let ack = Notification.Name("local.blip.notch.ack")
        static let comeBack = Notification.Name("local.blip.notch.comeBack")
        static let hello = Notification.Name("local.blip.notch.hello")
        static let gone = Notification.Name("local.blip.notch.gone")
    }

    private let pet: Pet
    private let mover: WindowMover
    private let dnc = DistributedNotificationCenter.default()
    private var waiting: ((Bool) -> Void)?
    private var frameTimer: Timer?

    /// Brimly sent him back down (the 🐾 button), or Brimly quit.
    var onComeBack: (() -> Void)?
    /// Brimly started while Blip lives in the notch: move back in.
    var onBrimlyStarted: (() -> Void)?

    init(pet: Pet, mover: WindowMover) {
        self.pet = pet
        self.mover = mover
        dnc.addObserver(forName: Name.ack, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let done = self.waiting else { return }
                self.waiting = nil
                done(true)
            }
        }
        for name in [Name.comeBack, Name.gone] {
            dnc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.pet.inNotch else { return }
                    self.onComeBack?()
                }
            }
        }
        dnc.addObserver(forName: Name.hello, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.onBrimlyStarted?() }
        }
    }

    /// Ask Brimly to take Blip. Calls back with false if Brimly isn't running.
    func knock(_ done: @escaping (Bool) -> Void) {
        waiting = done
        dnc.postNotificationName(Name.enter, object: nil, userInfo: ["name": pet.state.name], deliverImmediately: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, let done = self.waiting else { return }
            self.waiting = nil
            done(false)
        }
    }

    func startStreaming() {
        frameTimer?.invalidate()
        frameTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 8.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sendFrame() }
        }
        sendFrame()
    }

    func stopStreaming(tellBrimly: Bool) {
        frameTimer?.invalidate()
        frameTimer = nil
        if tellBrimly {
            dnc.postNotificationName(Name.leave, object: nil, userInfo: nil, deliverImmediately: true)
        }
    }

    private func sendFrame() {
        guard let png = Self.picture(of: pet, mover: mover) else { return }
        var info: [String: String] = ["png": png.base64EncodedString(), "name": pet.state.name]
        if let b = pet.bubble { info["bubble"] = b }
        dnc.postNotificationName(Name.frame, object: nil, userInfo: info, deliverImmediately: true)
    }

    /// Blip's pixels right now, cropped to him and scaled up 4× with hard edges, as a PNG.
    static func picture(of pet: Pet, mover: WindowMover) -> Data? {
        let now = Date()
        let view = PetView(pet: pet, mover: mover, press: PressTracker(pet: pet, mover: mover))
        let grid = view.buildGrid(t: now.timeIntervalSinceReferenceDate, now: now, mood: pet.mood(at: now))
        // A fixed crop (not a tight one) so he doesn't jiggle as hats and props come and go
        let cols = 2...23, rows = 4...28
        let scale = 4
        let w = cols.count * scale, h = rows.count * scale
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        for (k, color) in grid.cells {
            let r = k / Grid.cols, c = k % Grid.cols
            guard rows.contains(r), cols.contains(c) else { continue }
            ctx.setFillColor(NSColor(color).cgColor)
            // CoreGraphics counts rows from the bottom
            ctx.fill(CGRect(x: (c - cols.lowerBound) * scale, y: h - (r - rows.lowerBound + 1) * scale,
                            width: scale, height: scale))
        }
        guard let img = ctx.makeImage() else { return nil }
        return NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
    }
}
