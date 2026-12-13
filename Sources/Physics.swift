import AppKit

/// Gravity, throwing, bouncing, walking, and climbing other apps' windows:
/// up the side of a window (and hanging there), or onto its top edge when there's room above it.
@MainActor
final class Physics {
    struct Platform {
        var windowID: CGWindowID?   // nil = the bottom of the screen
        var minX: CGFloat
        var maxX: CGFloat
        var y: CGFloat              // the surface, in screen points
    }

    /// A visible left or right edge of a window.
    struct Wall {
        var windowID: CGWindowID?
        var x: CGFloat
        var side: CGFloat           // where Blip hangs: -1 = left of the edge, +1 = right of it
        var outside: Bool           // hanging outside the window (vs. inside, holding its frame)
        var bottom: CGFloat
        var top: CGFloat
    }

    private enum Climb {
        case approaching(Wall)
        case climbing(Wall, targetFoot: CGFloat, mountTop: Bool)
        case hanging(Wall, until: Date)
    }

    private let pet: Pet
    private let mover: WindowMover
    weak var window: NSWindow?
    var canClimb = true
    /// When the playpen is up, walking is fenced in and there's no gravity.
    var penClamp: ((NSPoint) -> NSPoint)?

    private var vx: CGFloat = 0
    private var vy: CGFloat = 0
    private var platform: Platform?
    private var climb: Climb?
    private var hardHits = 0
    private var lastWindowCheck = Date.distantPast
    private var nextClimbCheck = Date().addingTimeInterval(3)
    private let gravity: CGFloat = 2400
    private let climbSpeed: CGFloat = 75

    init(pet: Pet, mover: WindowMover) {
        self.pet = pet
        self.mover = mover
    }

    private var px: CGFloat { pet.pixelSize }
    private var halfBody: CGFloat { 8.5 * px }
    /// Distance from the window's bottom edge to Blip's feet (more when legs dangle off a window).
    private var footOffset: CGFloat { pet.perched ? 3 * px : px }
    /// Highest Blip's feet can go and still keep his head (and hat) under the menu bar.
    private func maxFoot(_ screen: NSRect) -> CGFloat { screen.maxY - 24 * px }

    // MARK: Grabbing and throwing

    func grabbed() {
        stopClimbing()
        pet.airborne = false
        pet.perched = false
        platform = nil
        vx = 0; vy = 0
    }

    func released(velocity: CGVector) {
        guard !pet.penned else { return }
        vx = max(-3000, min(3000, velocity.dx))
        vy = max(-3000, min(3000, velocity.dy))
        hardHits = 0
        pet.airborne = true
        pet.perched = false
        platform = nil
        if hypot(vx, vy) > 1200 { pet.wasThrown() }
    }

    private func stopClimbing() {
        climb = nil
        pet.clingSide = nil
        pet.climbingUp = false
    }

    // MARK: Every frame

    func tick(dt: CGFloat) {
        guard let w = window, !mover.isDragging, let screen = (w.screen ?? NSScreen.main)?.visibleFrame else { return }
        var o = w.frame.origin
        let width = w.frame.width

        // Playpen: just walk between the fences
        if pet.penned, let clamp = penClamp {
            stopClimbing()
            guard pet.walkDirection != 0 else { return }
            o.x += pet.walkDirection * walkSpeed * dt
            let c = clamp(o)
            if abs(c.x - o.x) > 0.5 { pet.walkDirection *= -1; return }
            w.setFrameOrigin(c)
            return
        }

        if pet.airborne {
            fly(&o, width: width, screen: screen, dt: dt, previousFoot: w.frame.minY + px)
            w.setFrameOrigin(o)
            return
        }

        if climb != nil {
            stepClimb(&o, width: width, screen: screen, dt: dt)
            w.setFrameOrigin(o)
            return
        }

        // Standing on a window: follow it, or fall if it moved away / closed
        if var p = platform, let id = p.windowID {
            if Date().timeIntervalSince(lastWindowCheck) > 0.2 {
                lastWindowCheck = Date()
                if let now = Self.scan().platforms.first(where: { $0.windowID == id }),
                   abs(now.y - p.y) < 60 {
                    o.x += now.minX - p.minX
                    p = now
                    platform = p
                } else {
                    startFalling(); return
                }
            }
            o.y = p.y - footOffset
        } else {
            // On the floor. Snap to it, or fall if we're above it.
            let foot = o.y + px
            if foot > screen.minY + 3 { startFalling(); return }
            o.y = screen.minY - px
        }

        // Walking
        if pet.walkDirection != 0 {
            o.x += pet.walkDirection * walkSpeed * dt
            let mid = o.x + width / 2
            if let p = platform, p.windowID != nil {
                if mid < p.minX || mid > p.maxX {
                    // Walked off the edge of a window
                    pet.perched = false
                    platform = nil
                    pet.airborne = true
                    vx = pet.walkDirection * 140
                    vy = 120
                    pet.say(["whoa!", "wheee", "oops"].randomElement()!, for: 1.2)
                }
            } else if mid - halfBody < screen.minX || mid + halfBody > screen.maxX {
                pet.walkDirection *= -1
                return
            }
        }
        w.setFrameOrigin(o)

        if canClimb, Date() > nextClimbCheck {
            // Climb whenever there's a window side he can reach
            nextClimbCheck = Date().addingTimeInterval(Double.random(in: 2...4))
            _ = startClimb(from: o, width: width, screen: screen, forced: false)
        }
    }

    private var walkSpeed: CGFloat {
        if pet.isHyper { return 150 }
        return pet.dominantTrait == .chaotic ? 130 : 66
    }

    private func startFalling() {
        stopClimbing()
        pet.perched = false
        platform = nil
        pet.airborne = true
        vx = 0; vy = 0
        hardHits = 0
    }

    // MARK: Flying

    private func fly(_ o: inout NSPoint, width: CGFloat, screen: NSRect, dt: CGFloat, previousFoot: CGFloat) {
        vy -= gravity * dt
        o.x += vx * dt
        o.y += vy * dt
        var mid = o.x + width / 2

        // Bounce off the sides and the top
        if mid - halfBody < screen.minX {
            if abs(vx) > 900 { hardHits += 1 }
            o.x = screen.minX + halfBody - width / 2
            vx = abs(vx) * 0.55
        } else if mid + halfBody > screen.maxX {
            if abs(vx) > 900 { hardHits += 1 }
            o.x = screen.maxX - halfBody - width / 2
            vx = -abs(vx) * 0.55
        }
        let headTop = o.y + px + 20 * px
        if headTop > screen.maxY {
            o.y = screen.maxY - px - 20 * px
            if abs(vy) > 900 { hardHits += 1 }
            vy = -abs(vy) * 0.5
        }
        mid = o.x + width / 2

        // Land on the highest surface we passed through on the way down
        guard vy <= 0 else { return }
        let newFoot = o.y + px
        var best: Platform?
        if canClimb {
            for p in Self.scan().platforms where mid >= p.minX && mid <= p.maxX && previousFoot >= p.y - 1 && newFoot <= p.y {
                if p.y > (best?.y ?? -.infinity) { best = p }
            }
        }
        if best == nil && newFoot <= screen.minY {
            best = Platform(windowID: nil, minX: screen.minX, maxX: screen.maxX, y: screen.minY)
        }
        guard let land = best else { return }

        let impact = -vy
        if impact > 700 {
            // Bounce
            o.y = land.y - px
            vy = impact * 0.35
            vx *= 0.7
            if impact > 1700 { hardHits += 1 }
            pet.landed(hard: false)
            return
        }
        pet.airborne = false
        platform = land
        pet.perched = land.windowID != nil
        o.y = land.y - footOffset
        vx = 0; vy = 0
        pet.landed(hard: hardHits >= 2)
        hardHits = 0
        if pet.perched {
            pet.say(["nice view up here", "comfy spot", "i'm on your window!"].randomElement()!, for: 2.5)
        }
    }

    // MARK: Climbing

    /// Pick something to climb: the top of a short window, or the side of any window.
    /// Returns false if there's nothing climbable.
    @discardableResult
    func climbNow() -> Bool {
        guard let w = window, let screen = (w.screen ?? NSScreen.main)?.visibleFrame,
              !pet.penned, !pet.airborne, climb == nil else { return false }
        return startClimb(from: w.frame.origin, width: w.frame.width, screen: screen, forced: true)
    }

    private func startClimb(from o: NSPoint, width: CGFloat, screen: NSRect, forced: Bool) -> Bool {
        if !forced {
            guard pet.walkDirection == 0, pet.trick == nil, !pet.menuOpen, !pet.dancing, !pet.isSleeping,
                  pet.mood(at: Date()) == .content else { return false }
        }
        let mid = o.x + width / 2
        let foot = o.y + footOffset

        // Already up on a window: hop back down
        if platform?.windowID != nil {
            pet.perched = false
            platform = nil
            pet.airborne = true
            vx = Bool.random() ? 220 : -220
            vy = 420
            pet.say("hup!", for: 1)
            return true
        }

        let found = Self.scan()
        // Window tops with room for Blip's head below the menu bar: jump straight up
        let tops = found.platforms.filter {
            $0.maxX - $0.minX > halfBody * 2 + 30 && $0.y > foot + 120 && $0.y <= maxFoot(screen) &&
            abs(($0.minX + $0.maxX) / 2 - mid) < 700
        }
        // Window sides with room to hang next to them
        let walls = found.walls.filter { wall in
            let fits = wall.side < 0 ? wall.x - 2 * halfBody > screen.minX + 4 : wall.x + 2 * halfBody < screen.maxX - 4
            return fits && wall.bottom <= screen.minY + 80 && min(wall.top, maxFoot(screen)) - screen.minY > 150 &&
                abs(wall.x - mid) < (forced ? 2000 : 800)
        }

        if let target = tops.randomElement(), walls.isEmpty || Bool.random() {
            let landX = min(max(mid, target.minX + halfBody + 10), target.maxX - halfBody - 10)
            let h = target.y - foot
            let v0 = (2 * gravity * (h + 70)).squareRoot()
            let t = (v0 + (v0 * v0 - 2 * gravity * h).squareRoot()) / gravity
            vx = (landX - mid) / t
            vy = v0
            pet.airborne = true
            pet.say(["hup!", "i'm going up there", "big jump!"].randomElement()!, for: 1.5)
            return true
        }
        let nearest = walls.sorted { abs($0.x - mid) < abs($1.x - mid) }.prefix(2)
        guard let wall = nearest.randomElement() else {
            if forced { pet.say("no windows to climb right now 🤔", for: 3) }
            return false
        }
        climb = .approaching(wall)
        pet.say(["ooh, a wall!", "i'm gonna climb that", "climb time 🧗"].randomElement()!, for: 2)
        return true
    }

    /// Where Blip's middle goes when he's hugging this wall.
    private func clingMid(_ wall: Wall) -> CGFloat {
        wall.side < 0 ? wall.x - halfBody + px : wall.x + halfBody - px
    }

    private func stepClimb(_ o: inout NSPoint, width: CGFloat, screen: NSRect, dt: CGFloat) {
        guard var state = climb else { return }

        // Keep up with the window: follow it if it moves, let go if it's gone
        if Date().timeIntervalSince(lastWindowCheck) > 0.25 {
            lastWindowCheck = Date()
            let wall: Wall
            switch state {
            case .approaching(let w), .climbing(let w, _, _), .hanging(let w, _): wall = w
            }
            guard let now = Self.scan().walls.first(where: { $0.windowID == wall.windowID && $0.side == wall.side && $0.outside == wall.outside }),
                  abs(now.x - wall.x) < 80 else {
                if case .approaching = state { stopClimbing(); pet.walkDirection = 0 } else { letGo(away: wall.side) }
                return
            }
            if case .approaching = state {} else { o.x += now.x - wall.x }
            switch state {
            case .approaching: state = .approaching(now)
            case .climbing(_, let t, let m): state = .climbing(now, targetFoot: min(t, maxFoot(screen)), mountTop: m)
            case .hanging(_, let u): state = .hanging(now, until: u)
            }
            climb = state
        }

        switch state {
        case .approaching(let wall):
            // Walk along the floor to the bottom of the wall
            o.y = screen.minY - px
            let mid = o.x + width / 2
            let goal = clingMid(wall)
            let dir: CGFloat = goal > mid ? 1 : -1
            let step = walkSpeed * dt
            if abs(goal - mid) <= step {
                o.x = goal - width / 2
                pet.walkDirection = 0
                let roomOnTop = wall.outside && wall.top <= maxFoot(screen)
                let mount = roomOnTop && Bool.random()
                let highest = min(wall.top, maxFoot(screen))
                let target = mount ? wall.top : screen.minY + (highest - screen.minY) * CGFloat.random(in: 0.45...0.9)
                climb = .climbing(wall, targetFoot: target, mountTop: mount)
                pet.clingSide = -wall.side
                pet.climbingUp = true
            } else {
                o.x += dir * step
                pet.walkDirection = dir
            }

        case .climbing(let wall, let target, let mount):
            o.x = clingMid(wall) - width / 2
            o.y += climbSpeed * dt
            let foot = o.y + px
            guard foot >= target else { return }
            if mount {
                // Pull up onto the top of the window
                stopClimbing()
                pet.airborne = true
                vx = -wall.side * 160
                vy = 380
                pet.say("made it to the top!! 🏔️", for: 2.5)
            } else {
                pet.climbingUp = false
                climb = .hanging(wall, until: Date().addingTimeInterval(Double.random(in: 4...9)))
                pet.say(["look how high i am!", "don't look down...", "i'm a climber now 🧗"].randomElement()!, for: 3)
            }

        case .hanging(let wall, let until):
            o.x = clingMid(wall) - width / 2
            if Date() > until { letGo(away: wall.side) }
        }
    }

    /// Jump off the wall, away from the window.
    private func letGo(away side: CGFloat) {
        stopClimbing()
        pet.airborne = true
        vx = side * 180
        vy = 200
        pet.say(["wheee!", "cannonball!", "geronimo!"].randomElement()!, for: 1.5)
    }

    // MARK: Other apps' windows

    private static var cache: (Date, (platforms: [Platform], walls: [Wall])) = (.distantPast, ([], []))

    /// Visible window tops (to stand on) and window sides (to climb), from other apps only.
    static func scan() -> (platforms: [Platform], walls: [Wall]) {
        if Date().timeIntervalSince(cache.0) < 0.15 { return cache.1 }
        let fresh = readWindows()
        cache = (Date(), fresh)
        return fresh
    }

    private static func readWindows() -> (platforms: [Platform], walls: [Wall]) {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]],
              let primary = NSScreen.screens.first?.frame.height else { return ([], []) }
        let me = ProcessInfo.processInfo.processIdentifier
        var front: [CGRect] = []
        var platforms: [Platform] = []
        var walls: [Wall] = []
        for info in list {
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  let b = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = b["X"], let y = b["Y"], let w = b["Width"], let h = b["Height"] else { continue }
            let pid = info[kCGWindowOwnerPID as String] as? Int32
            let alpha = info[kCGWindowAlpha as String] as? CGFloat ?? 1
            guard pid != me, alpha > 0.1, w >= 160, h >= 80 else { continue }
            let rect = CGRect(x: x, y: y, width: w, height: h)
            let id = info[kCGWindowNumber as String] as? CGWindowID
            func visible(_ p: CGPoint) -> Bool { !front.contains(where: { $0.contains(p) }) }

            // Top edge (its middle must not be hidden behind a window in front)
            if visible(CGPoint(x: rect.midX, y: rect.minY + 2)) {
                platforms.append(Platform(windowID: id, minX: rect.minX + 8, maxX: rect.maxX - 8, y: primary - rect.minY))
            }
            // Left and right edges, from the outside only. Checked a bit below the middle,
            // where Blip would hang: the edge and the space next to it must both be uncovered.
            let probeY = rect.minY + rect.height * 0.6
            for (edgeX, side) in [(rect.minX, CGFloat(-1)), (rect.maxX, CGFloat(1))] {
                if visible(CGPoint(x: edgeX - side * 2, y: probeY)) && visible(CGPoint(x: edgeX + side * 20, y: probeY)) {
                    walls.append(Wall(windowID: id, x: edgeX, side: side, outside: true,
                                      bottom: primary - rect.maxY, top: primary - rect.minY))
                }
            }
            front.append(rect)
        }
        return (platforms, walls)
    }
}
