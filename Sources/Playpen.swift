import AppKit
import SwiftUI

// MARK: - The pen's look (pixel wooden fence + checkered rug)

/// The ball's position, in pen points (x from the left, h = height above the floor).
@MainActor
final class PenToys: ObservableObject {
    @Published var ballX: CGFloat = 300
    @Published var ballH: CGFloat = 0
    var vx: CGFloat = 0
    var vh: CGFloat = 0
    static let bedX: CGFloat = 70        // middle of the bed
    static let postX: CGFloat = 385      // middle of the scratching post
    static let floorY: CGFloat = 24      // pen floor, from the bottom
}

struct BallView: View {
    @ObservedObject var toys: PenToys
    var body: some View {
        let spin = Int(toys.ballX / 12) % 2 == 0
        PixelIcon(rows: [".OOO.", "ORRWO", spin ? "OWRRO" : "ORWRO", "ORRRO", ".OOO."],
                  colors: ["O": ink, "R": rgb(1, 0.35, 0.35), "W": .white], px: 4)
            .position(x: toys.ballX, y: PenView.size.height - PenToys.floorY - 10 - toys.ballH)
    }
}

struct PenView: View {
    let mover: WindowMover
    @ObservedObject var toys: PenToys
    static var size: CGSize { CGSize(width: CGFloat(cols) * cell, height: CGFloat(rows) * cell) }

    static let cell: CGFloat = 5
    static let cols = 88, rows = 46

    var body: some View {
        Canvas { g, _ in
            let px = PenView.cell
            func fill(_ c: Int, _ r: Int, _ color: Color) {
                g.fill(Path(CGRect(x: CGFloat(c) * px, y: CGFloat(r) * px, width: px, height: px)), with: .color(color))
            }
            let wood = Color(red: 0.8, green: 0.56, blue: 0.32)
            let woodLight = Color(red: 0.93, green: 0.73, blue: 0.47)
            let woodDark = Color(red: 0.48, green: 0.3, blue: 0.16)
            let rugA = Color(red: 1, green: 0.86, blue: 0.9)
            let rugB = Color(red: 1, green: 0.95, blue: 0.82)
            let cols = PenView.cols, rows = PenView.rows

            // Faint glass so the whole pen can be grabbed and dragged
            g.fill(Path(CGRect(x: 0, y: 0, width: CGFloat(cols) * px, height: CGFloat(rows) * px)),
                   with: .color(.white.opacity(0.04)))

            // Rug
            for r in 35...41 {
                for c in 4..<(cols - 4) {
                    fill(c, r, ((c / 3) + (r / 3)) % 2 == 0 ? rugA : rugB)
                }
            }

            // Back pickets
            for c in stride(from: 10, to: cols - 8, by: 9) {
                for r in 3...41 {
                    fill(c, r, woodDark.opacity(0.9))
                    fill(c + 1, r, wood.opacity(0.9))
                    fill(c + 2, r, woodDark.opacity(0.9))
                }
                fill(c + 1, 2, woodLight)
            }

            // Top and bottom rails
            for c in 0..<cols {
                for r in 0...2 { fill(c, r, r == 0 ? woodDark : (r == 1 ? woodLight : wood)) }
                for r in 42...45 { fill(c, r, r == 45 ? woodDark : (r == 42 ? woodLight : wood)) }
            }

            // Bed (left): wooden frame, pillow, blanket
            let blanket = Color(red: 0.4, green: 0.55, blue: 0.95), blanketLight = Color(red: 0.6, green: 0.72, blue: 1)
            for c in 6...22 { fill(c, 36, woodDark); fill(c, 41, woodDark) }
            for r in 33...41 { fill(5, r, woodDark); fill(23, r, woodDark) }
            for r in 37...40 { for c in 6...22 { fill(c, r, (c + r) % 4 == 0 ? blanketLight : blanket) } }
            for r in 37...38 { for c in 7...10 { fill(c, r, .white) } }

            // Scratching post (right): base, rope column, little platform
            let rope = Color(red: 0.88, green: 0.78, blue: 0.55), ropeDark = Color(red: 0.72, green: 0.6, blue: 0.38)
            for r in 40...41 { for c in 72...81 { fill(c, r, woodDark) } }
            for r in 22...39 { for c in 75...78 { fill(c, r, r % 2 == 0 ? rope : ropeDark) } }
            for r in 20...21 { for c in 73...80 { fill(c, r, wood) } }
            fill(80, 22, Color(red: 1, green: 0.4, blue: 0.5)); fill(80, 23, Color(red: 1, green: 0.4, blue: 0.5))

            // Corner posts with knobs
            for c in [0, cols - 4] {
                for r in 0..<rows {
                    fill(c, r, woodDark)
                    fill(c + 1, r, woodLight)
                    fill(c + 2, r, wood)
                    fill(c + 3, r, woodDark)
                }
            }
        }
        .frame(width: CGFloat(PenView.cols) * PenView.cell, height: CGFloat(PenView.rows) * PenView.cell)
        .overlay(alignment: .topLeading) { BallView(toys: toys) }
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { _ in mover.drag() }
                .onEnded { _ in mover.endDrag() }
        )
    }
}

// MARK: - The pen's window, which carries Blip along with it

@MainActor
final class PenController {
    private(set) var panel: PetPanel?
    let mover = WindowMover()
    let toys = PenToys()

    static let size = NSSize(width: CGFloat(PenView.cols) * PenView.cell, height: CGFloat(PenView.rows) * PenView.cell)
    var isShown: Bool { panel != nil }

    func show(around blip: NSWindow, pet: Pet) {
        guard panel == nil else { return }
        let size = Self.size
        let screen = blip.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero
        let x = min(max(blip.frame.midX - size.width / 2, screen.minX), screen.maxX - size.width)
        let y = min(max(blip.frame.minY - 22, screen.minY), screen.maxY - size.height)

        let p = PetPanel(contentRect: NSRect(origin: NSPoint(x: x, y: y), size: size),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true
        let host = NSHostingView(rootView: PenView(mover: mover, toys: toys))
        host.frame = NSRect(origin: .zero, size: size)
        p.contentView = host
        mover.window = p
        panel = p

        // Pop in with a quick fade
        p.alphaValue = 0
        p.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.25
            p.animator().alphaValue = 1
        }

        // Pop Blip onto the floor and attach it, so dragging the pen carries Blip too
        blip.setFrameOrigin(clamp(blip.frame.origin, blipSize: blip.frame.size, pet: pet))
        p.addChildWindow(blip, ordered: .above)
    }

    func hide(blip: NSWindow) {
        guard let p = panel else { return }
        p.removeChildWindow(blip)
        p.orderOut(nil)
        panel = nil
        mover.window = nil
    }

    // MARK: Toys

    /// Every frame: the ball bounces and rolls, and Blip kicks it when he bumps into it.
    func updateToys(dt: CGFloat, blip: NSWindow, pet: Pet) {
        guard let f = panel?.frame else { return }
        let t = toys
        t.vh -= 1500 * dt
        var h = t.ballH + t.vh * dt
        if h < 0 { h = 0; t.vh = abs(t.vh) > 90 ? -t.vh * 0.5 : 0 }
        var x = t.ballX + t.vx * dt
        t.vx *= h > 0 ? 0.995 : 0.97
        if abs(t.vx) < 4 { t.vx = 0 }
        let minX: CGFloat = 36, maxX = f.width - 36
        if x < minX { x = minX; t.vx = abs(t.vx) * 0.7 }
        if x > maxX { x = maxX; t.vx = -abs(t.vx) * 0.7 }

        let blipX = blip.frame.midX - f.minX
        let reach = 8.5 * pet.pixelSize + 10
        if abs(blipX - x) < reach && h < 20 && abs(t.vx) < 350 && !pet.isSleeping {
            let dir: CGFloat = x >= blipX ? 1 : -1
            t.vx = dir * CGFloat.random(in: 280...480)
            t.vh = CGFloat.random(in: 250...450)
            x = blipX + dir * (reach + 2)
            if Double.random(in: 0...1) < 0.3 { pet.say(["kick!", "goooal!", "boing!"].randomElement()!, for: 1.5) }
        }
        if t.ballX != x { t.ballX = x }
        if t.ballH != h { t.ballH = h }
    }

    /// Every couple of seconds: sleep in the bed, chase the ball, or scratch the post.
    func playTick(blip: NSWindow, pet: Pet) {
        guard let f = panel?.frame, pet.trick == nil, !pet.menuOpen else { return }
        let blipX = blip.frame.midX - f.minX
        if pet.isSleeping {
            if abs(blipX - PenToys.bedX) > 6 {
                blip.setFrameOrigin(clamp(NSPoint(x: f.minX + PenToys.bedX - blip.frame.width / 2, y: 0),
                                          blipSize: blip.frame.size, pet: pet))
            }
            return
        }
        guard pet.walkDirection == 0 else { return }
        let roll = Double.random(in: 0...1)
        if abs(blipX - PenToys.postX) < 50 && roll < 0.25 {
            pet.scratch()
        } else if roll < 0.3 {
            pet.walk(toys.ballX > blipX ? 1 : -1, for: 1.6)
        } else if roll < 0.38 {
            pet.walk(PenToys.postX > blipX ? 1 : -1, for: 2.5)
        }
    }

    /// Keeps Blip standing on the pen floor, between the two end posts.
    func clamp(_ origin: NSPoint, blipSize: NSSize, pet: Pet) -> NSPoint {
        guard let f = panel?.frame else { return origin }
        let half = 9.5 * pet.pixelSize
        let minMid = f.minX + 24 + half
        let maxMid = f.maxX - 24 - half
        let mid = min(max(origin.x + blipSize.width / 2, minMid), maxMid)
        return NSPoint(x: mid - blipSize.width / 2, y: f.minY + 24)
    }
}
