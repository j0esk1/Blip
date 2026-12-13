import AppKit
import SwiftUI

/// Moves a borderless window while you drag it. Can be fenced in, and notices shaking.
@MainActor
final class WindowMover {
    weak var window: NSWindow?
    /// Adjusts a proposed window origin, e.g. to keep Blip inside the playpen.
    var constrain: ((NSPoint) -> NSPoint)?
    /// Called when the window is shaken back and forth quickly.
    var onShake: (() -> Void)?
    /// Called when a drag starts, and when it ends with the throw speed in points/second.
    var onGrab: (() -> Void)?
    var onRelease: ((CGVector) -> Void)?
    private var samples: [(Date, NSPoint)] = []

    private var startMouse: NSPoint?
    private var startOrigin: NSPoint = .zero
    private var lastX: CGFloat = 0
    private var lastDir: CGFloat = 0
    private var flips: [Date] = []

    var isDragging: Bool { startMouse != nil }

    func drag() {
        guard let w = window else { return }
        let m = NSEvent.mouseLocation
        if startMouse == nil {
            startMouse = m
            startOrigin = w.frame.origin
            lastX = m.x
            lastDir = 0
            flips = []
            samples = []
            onGrab?()
        }
        let now = Date()
        samples = samples.filter { now.timeIntervalSince($0.0) < 0.1 } + [(now, m)]
        guard let s = startMouse else { return }
        var origin = NSPoint(x: startOrigin.x + m.x - s.x, y: startOrigin.y + m.y - s.y)
        if let constrain { origin = constrain(origin) }
        w.setFrameOrigin(origin)

        // Shake detection: count quick left/right direction changes
        let dx = m.x - lastX
        if abs(dx) > 6 {
            let dir: CGFloat = dx > 0 ? 1 : -1
            if lastDir != 0 && dir != lastDir {
                let now = Date()
                flips = flips.filter { now.timeIntervalSince($0) < 1.2 } + [now]
                if flips.count >= 4 {
                    flips = []
                    onShake?()
                }
            }
            lastDir = dir
            lastX = m.x
        }
    }

    func endDrag() {
        guard startMouse != nil else { return }
        startMouse = nil
        var v = CGVector.zero
        if let first = samples.first, let last = samples.last {
            let dt = last.0.timeIntervalSince(first.0)
            if dt > 0.01 && Date().timeIntervalSince(last.0) < 0.08 {
                v = CGVector(dx: (last.1.x - first.1.x) / dt, dy: (last.1.y - first.1.y) / dt)
            }
        }
        samples = []
        onRelease?(v)
    }
}

/// Turns one press on Blip into a tap (pet), a double-tap (menu), a drag (move) or a 3-second hold (playpen).
@MainActor
final class PressTracker {
    private let pet: Pet
    private let mover: WindowMover
    private var start: Date?
    private var moved = false
    private var fired = false
    private var work: DispatchWorkItem?
    private var lastTap = Date.distantPast
    /// Called on a quick double-tap.
    var onDoubleTap: (() -> Void)?

    static let holdSeconds = 3.0

    init(pet: Pet, mover: WindowMover) {
        self.pet = pet
        self.mover = mover
    }

    func changed(translation: CGSize) {
        if start == nil {
            start = Date()
            moved = false
            fired = false
            pet.holdStart = Date()
            let item = DispatchWorkItem { [weak self] in
                MainActor.assumeIsolated { self?.fire() }
            }
            work = item
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.holdSeconds, execute: item)
        }
        if !moved && !fired && hypot(translation.width, translation.height) > 4 {
            moved = true
            cancelHold()
            pet.stopWalking()
        }
        if moved { mover.drag() }
    }

    func ended() {
        if let start, !moved, !fired, Date().timeIntervalSince(start) < 0.6 {
            if Date().timeIntervalSince(lastTap) < 0.35 {
                lastTap = .distantPast
                onDoubleTap?()
            } else {
                lastTap = Date()
                pet.petMe()
            }
        }
        cancelHold()
        mover.endDrag()
        start = nil
    }

    private func cancelHold() {
        work?.cancel()
        work = nil
        pet.holdStart = nil
    }

    private func fire() {
        fired = true
        work = nil
        pet.holdStart = nil
        pet.onTogglePen?()
    }
}
