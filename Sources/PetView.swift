import SwiftUI
import UniformTypeIdentifiers

// MARK: - Pixel palettes per personality

struct PixelPalette {
    let base: Color, light: Color, shade: Color, outline: Color, accent: Color, accentLight: Color
}

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

func pixelPalette(for trait: Trait?) -> PixelPalette {
    switch trait {
    case .nerdy:
        return PixelPalette(base: rgb(0.45, 0.7, 1), light: rgb(0.72, 0.88, 1), shade: rgb(0.28, 0.5, 0.88), outline: rgb(0.1, 0.17, 0.38), accent: rgb(0.12, 0.13, 0.2), accentLight: rgb(0.6, 0.85, 1))
    case .chaotic:
        return PixelPalette(base: rgb(1, 0.42, 0.34), light: rgb(1, 0.66, 0.52), shade: rgb(0.8, 0.2, 0.22), outline: rgb(0.36, 0.05, 0.08), accent: rgb(0.98, 0.9, 0.72), accentLight: rgb(1, 1, 0.9))
    case .artsy:
        return PixelPalette(base: rgb(0.72, 0.56, 0.98), light: rgb(0.87, 0.77, 1), shade: rgb(0.54, 0.38, 0.85), outline: rgb(0.24, 0.1, 0.42), accent: rgb(0.86, 0.18, 0.3), accentLight: rgb(1, 0.45, 0.5))
    case .social:
        return PixelPalette(base: rgb(1, 0.62, 0.8), light: rgb(1, 0.82, 0.91), shade: rgb(0.9, 0.42, 0.63), outline: rgb(0.45, 0.1, 0.28), accent: rgb(0.95, 0.15, 0.35), accentLight: rgb(1, 0.55, 0.65))
    case .chill:
        return PixelPalette(base: rgb(0.5, 0.88, 0.62), light: rgb(0.76, 0.97, 0.8), shade: rgb(0.3, 0.7, 0.48), outline: rgb(0.1, 0.3, 0.2), accent: rgb(0.2, 0.22, 0.3), accentLight: rgb(0.45, 0.5, 0.62))
    case nil:
        return PixelPalette(base: rgb(1, 0.85, 0.45), light: rgb(1, 0.95, 0.72), shade: rgb(0.9, 0.66, 0.3), outline: rgb(0.42, 0.26, 0.12), accent: rgb(0.25, 0.55, 0.25), accentLight: rgb(0.5, 0.82, 0.4))
    }
}

let ink = rgb(0.1, 0.08, 0.12)
let mouthRed = rgb(0.45, 0.1, 0.15)
let tongue = rgb(1, 0.5, 0.6)
let blush = rgb(1, 0.5, 0.62)

// MARK: - Pixel grid

/// A grid of colored squares. Body coordinates: row 0 is the top of the body, col 0 its left edge.
struct Grid {
    static let cols = 26, rows = 29
    static let bodyRow = 12, bodyCol = 5
    var cells: [Int: Color] = [:]
    var ox = 0, oy = 0   // whole-body nudge for hops, bobs and twitches

    mutating func set(_ r: Int, _ c: Int, _ color: Color) {
        guard r >= 0, r < Grid.rows, c >= 0, c < Grid.cols else { return }
        cells[r * Grid.cols + c] = color
    }

    /// Set a pixel in body coordinates.
    mutating func b(_ r: Int, _ c: Int, _ color: Color) {
        set(r + Grid.bodyRow + oy, c + Grid.bodyCol + ox, color)
    }

    /// Mirror the picture around the middle of the body (for spins and flips).
    mutating func transform(flipX: Bool, flipY: Bool) {
        guard flipX || flipY else { return }
        var out: [Int: Color] = [:]
        for (k, color) in cells {
            var r = k / Grid.cols, c = k % Grid.cols
            if flipY { r = 2 * (Grid.bodyRow + oy) + 15 - r }
            if flipX { c = 2 * (Grid.bodyCol + ox) + 15 - c }
            guard r >= 0, r < Grid.rows, c >= 0, c < Grid.cols else { continue }
            out[r * Grid.cols + c] = color
        }
        cells = out
    }

    mutating func fill(_ rows: ClosedRange<Int>, _ cols: ClosedRange<Int>, _ color: Color) {
        for r in rows { for c in cols { b(r, c, color) } }
    }

    mutating func stamp(_ rows: [String], r: Int, c: Int, _ map: [Character: Color]) {
        for (i, line) in rows.enumerated() {
            for (j, ch) in line.enumerated() {
                if let color = map[ch] { b(r + i, c + j, color) }
            }
        }
    }
}

private let bodySprite = [
    "....OOOOOOOO....",
    "..OOBBBBBBBBOO..",
    ".OBLLBBBBBBBBBO.",
    ".OBLBBBBBBBBBBO.",
    "OBBBBBBBBBBBBBBO",
    "OBBBBBBBBBBBBBBO",
    "OBBBBBBBBBBBBBBO",
    "OBBBBBBBBBBBBBBO",
    "OBBBBBBBBBBBBBBO",
    "OBBBBBLLLLBBBBBO",
    ".OBBBLLLLLLBBBO.",
    ".OSBBBBBBBBBBSO.",
    "..OOSSSSSSSSOO..",
    "....OOOOOOOO....",
]
private let feetStanding = ["...OSSO..OSSO...", "...OOOO..OOOO..."]
private let feetStepping = ["..OSSO....OSSO..", "..OOOO....OOOO.."]
private let zSprite = ["WWWW", "..W.", ".W..", "WWWW"]
private let heartSprite = [".P.P.", "PPPPP", "PPPPP", ".PPP.", "..P.."]

// MARK: - Speech bubble

struct PixelBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .monospaced))
            .foregroundStyle(ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                Rectangle().fill(.white)
                    .overlay(Rectangle().stroke(ink, lineWidth: 3))
                    .background(Rectangle().fill(ink.opacity(0.35)).offset(x: 3, y: 3))
            )
            .frame(maxWidth: 210)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct RectShape: Shape {
    let rect: CGRect
    func path(in _: CGRect) -> Path { Path(rect) }
}

// MARK: - The creature

struct PetView: View {
    @ObservedObject var pet: Pet
    let mover: WindowMover
    let press: PressTracker

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let mood = pet.mood(at: ctx.date)
            let px = CGFloat(max(4, Int((5.2 * pet.scale).rounded())))
            let grid = buildGrid(t: t, now: ctx.date, mood: mood)
            let hit = CGRect(x: CGFloat(Grid.bodyCol - 1) * px, y: CGFloat(Grid.bodyRow - 5) * px,
                             width: 18 * px, height: 22 * px)

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if let text = pet.bubble {
                    PixelBubble(text: text)
                        .padding(.bottom, -CGFloat(Grid.bodyRow - 9) * px)
                        .zIndex(1)
                }
                Canvas { g, _ in
                    for (key, color) in grid.cells {
                        let r = key / Grid.cols, c = key % Grid.cols
                        g.fill(Path(CGRect(x: CGFloat(c) * px, y: CGFloat(r) * px, width: px, height: px)),
                               with: .color(color))
                    }
                }
                .frame(width: CGFloat(Grid.cols) * px, height: CGFloat(Grid.rows) * px)
                .saturation(mood == .hungry ? 0.4 : 1)
                .contentShape(RectShape(rect: hit))
                .gesture(
                    // One gesture does it all: tap = pet, drag = move, hold 3s = playpen
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in press.changed(translation: v.translation) }
                        .onEnded { _ in press.ended() }
                )
            }
            .frame(width: 240, height: 300, alignment: .bottom)
        }
        .onDrop(of: [UTType.fileURL, UTType.plainText, UTType.utf8PlainText, UTType.image], isTargeted: $pet.foodHovering) { providers in
            for provider in providers {
                if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                    // Files get eaten (moved to the Trash)
                    _ = provider.loadObject(ofClass: URL.self) { url, _ in
                        guard let url else { return }
                        DispatchQueue.main.async { pet.feed(url: url) }
                    }
                } else if provider.canLoadObject(ofClass: NSString.self) {
                    // Text or emoji is a treat
                    _ = provider.loadObject(ofClass: NSString.self) { obj, _ in
                        guard let text = obj as? String else { return }
                        DispatchQueue.main.async { pet.treat(text: text) }
                    }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                    // A picture dragged from a web page (not a file)
                    DispatchQueue.main.async { pet.treatPicture() }
                }
            }
            return true
        }
    }

    /// Which way the eyes point: one pixel toward the mouse, or the way it's walking.
    private func look() -> (dx: Int, dy: Int) {
        if let f = pet.facingOverride { return (f > 0 ? 1 : -1, 0) }
        if let side = pet.clingSide { return (side > 0 ? 1 : -1, -1) }   // look at the wall and up
        if pet.walkDirection != 0 { return (pet.walkDirection > 0 ? 1 : -1, 0) }
        guard let f = mover.window?.frame else { return (0, 0) }
        let m = NSEvent.mouseLocation
        let dx = m.x - f.midX, dy = m.y - (f.minY + 80)
        return (dx > 40 ? 1 : (dx < -40 ? -1 : 0), dy > 70 ? -1 : 0)
    }

    func buildGrid(t: Double, now: Date, mood: Mood) -> Grid {
        var g = Grid()
        let trait = pet.dominantTrait
        let p = pixelPalette(for: trait)
        let walking = pet.walkDirection != 0
        let step = Int(t * 7) % 2 == 0
        let map: [Character: Color] = ["O": p.outline, "B": p.base, "L": p.light, "S": p.shade]
        let trick = pet.trick
        let tp = trick.map { min(1, now.timeIntervalSince(pet.trickStart) / $0.duration) } ?? 0
        var faceHidden = false
        var flipX = false, flipY = false

        // Motion
        if let trick {
            switch trick {
            case .jump:
                g.oy = -Int((sin(tp * .pi) * 6).rounded())
            case .backflip:
                g.oy = -Int((sin(tp * .pi) * 8).rounded())
                flipY = tp > 0.3 && tp < 0.7
                flipX = flipY
            case .spin:
                g.oy = -1
                faceHidden = Int(tp * 8) % 2 == 1
                flipX = Int(tp * 8) % 4 >= 2
            case .breakdance:
                flipY = tp > 0.12 && tp < 0.88
                flipX = Int(t * 10) % 2 == 0
                g.ox = Int(t * 10) % 2 == 0 ? 1 : -1
            case .wave, .moonwalk:
                g.oy = walking && step ? -1 : 0
            }
        } else if pet.squishing {
            g.oy = 1
        } else if pet.airborne {
            g.oy = 0
        } else if pet.isEvolving || pet.isHyper || pet.scratching {
            g.ox = Int(t * 25) % 2 == 0 ? 1 : -1
        } else if pet.startled {
            g.oy = Int(t * 8) % 2 == 0 ? -1 : 0
        } else if pet.dancing && mood != .dizzy {
            // Wiggle to the beat (~120 bpm); louder music = bigger moves
            let beat = Int(t * 4) % 4
            let big = pet.micLevel > 0.5 ? 2 : 1
            g.ox = [0, big, 0, -big][beat]
            g.oy = beat % 2 == 0 ? -big : 0
        } else if mood == .dizzy {
            g.ox = Int(t * 6) % 2 == 0 ? 1 : -1
        } else if let start = pet.holdStart, now.timeIntervalSince(start) > 0.4 {
            g.ox = Int(t * 20) % 2   // trembles while you hold
        } else if walking {
            g.oy = step ? -1 : 0
        } else if mood == .sleeping {
            g.oy = 0
        } else {
            g.oy = t.truncatingRemainder(dividingBy: 2.4) < 0.4 ? -1 : 0
        }
        if trait == .chaotic && mood == .content && trick == nil && Int(t * 10) % 23 == 0 { g.ox = 1 }

        // Things behind the body (cape, dragon wings and tail)
        drawBack(&g, t: t, palette: p)

        // Body and feet
        g.stamp(bodySprite, r: 0, c: 0, map)
        if pet.perched {
            drawDanglingLegs(&g, t: t, palette: p)
        } else {
            let climbStep = pet.climbingUp && step
            g.stamp((walking && step) || pet.squishing || pet.airborne || climbStep ? feetStepping : feetStanding, r: 14, c: 0, map)
        }

        if !faceHidden {
            // Blush (bright red when spicy)
            if pet.spicy {
                for c in 1...14 { g.b(7, c, rgb(1, 0.3, 0.25).opacity(0.5)); g.b(8, c, rgb(1, 0.3, 0.25).opacity(0.5)) }
            } else if trait == .social || mood == .loved || mood == .eating {
                for c in [2, 3, 12, 13] { g.b(8, c, blush) }
            }

            // Glasses go under the eyes so the eyes stay visible
            if trait == .nerdy {
                for (l, r) in [(3, 6), (9, 12)] {
                    for c in l...r { g.b(3, c, p.accent); g.b(7, c, p.accent) }
                    for row in 3...7 { g.b(row, l, p.accent); g.b(row, r, p.accent) }
                    for row in 4...6 { for c in (l + 1)...(r - 1) { g.b(row, c, p.accentLight.opacity(0.35)) } }
                }
                g.b(4, 7, p.accent); g.b(4, 8, p.accent)
                g.b(4, 1, p.accent); g.b(4, 2, p.accent); g.b(4, 13, p.accent); g.b(4, 14, p.accent)
            }

            drawEyes(&g, t: t, mood: mood, trait: trait, palette: p)
            drawMouth(&g, t: t, mood: mood)
        }
        drawAccessory(&g, t: t, trait: trait, palette: p)
        drawOutfit(&g, t: t, palette: p)
        drawWeather(&g, t: t, palette: p)
        drawEvolution(&g, t: t, palette: p)
        drawExtras(&g, t: t, now: now, mood: mood, trait: trait, palette: p)
        if trick == nil && !pet.airborne && !pet.earsCovered && !pet.posing {
            drawProp(&g, t: t, mood: mood, palette: p)
        }
        drawReactions(&g, t: t, palette: p)
        drawClinging(&g, t: t, palette: p)
        if let trick { drawTrickExtras(&g, trick: trick, t: t, progress: tp, palette: p) }
        drawEffects(&g, t: t, now: now, mood: mood)

        g.transform(flipX: flipX, flipY: flipY)

        // Shadow stays on the floor (drawn after flips so it never ends up on his head)
        if !pet.airborne && !pet.perched && pet.clingSide == nil {
            for c in 3...12 {
                let k = (Grid.bodyRow + 16) * Grid.cols + Grid.bodyCol + c
                if g.cells[k] == nil { g.set(Grid.bodyRow + 16, Grid.bodyCol + c, .black.opacity(0.2)) }
            }
        }

        // Evolving: flash white
        if pet.isEvolving && Int(t * 7) % 2 == 0 {
            for k in g.cells.keys { g.cells[k] = .white }
        }
        drawHoldBar(&g, now: now)
        return g
    }

    private func drawEyes(_ g: inout Grid, t: Double, mood: Mood, trait: Trait?, palette p: PixelPalette) {
        let blinking = t.truncatingRemainder(dividingBy: 4.3) < 0.13
        let (dx, dy) = look()
        for side in 0..<2 {
            let l = side == 0 ? 4 : 10          // left column of a 2-wide eye
            let w3 = side == 0 ? 3 : 10         // left column of a 3-wide eye
            if pet.earsCovered {
                let a = side == 0 ? w3 : w3 + 2, m = w3 + 1
                g.b(4, a, ink); g.b(5, m, ink); g.b(6, a, ink)
                continue
            }
            if pet.posing && side == 1 {
                g.b(6, w3, ink); g.b(5, w3 + 1, ink); g.b(6, w3 + 2, ink)
                continue
            }
            if (pet.airborne || pet.startled) && mood != .dizzy {
                for r in 3...6 { g.b(r, l - 1 + 1, ink); g.b(r, l + 1, ink) }
                g.b(3, l, .white); g.b(4, l, .white)
                continue
            }
            switch mood {
            case .sleeping:
                for c in w3...(w3 + 2) { g.b(6, c, ink) }
            case .loved, .eating:
                g.b(6, w3, ink); g.b(5, w3 + 1, ink); g.b(6, w3 + 2, ink)
            case .dizzy:
                // X eyes
                g.b(4, w3, ink); g.b(4, w3 + 2, ink); g.b(5, w3 + 1, ink); g.b(6, w3, ink); g.b(6, w3 + 2, ink)
            default:
                if blinking {
                    g.b(6, l, ink); g.b(6, l + 1, ink)
                } else if trait == .chill {
                    g.b(5, l + dx, p.shade); g.b(5, l + 1 + dx, p.shade)
                    g.b(6, l + dx, ink); g.b(6, l + 1 + dx, ink)
                } else {
                    for r in 4...6 {
                        g.b(r + dy, l + dx, ink)
                        g.b(r + dy, l + 1 + dx, ink)
                    }
                    g.b(4 + dy, l + dx, .white)
                }
            }
            // Eyebrows
            if mood == .hungry || mood == .lonely {
                if side == 0 { g.b(2, l + 1, ink); g.b(3, l, ink) } else { g.b(2, l, ink); g.b(3, l + 1, ink) }
            } else if trait == .chaotic && mood == .content {
                if side == 0 { g.b(2, l, ink); g.b(3, l + 1, ink) } else { g.b(2, l + 1, ink); g.b(3, l, ink) }
            }
        }
    }

    private func drawMouth(_ g: inout Grid, t: Double, mood: Mood) {
        if pet.spicy || pet.airborne || pet.startled {
            g.fill(8...9, 7...8, mouthRed)
            return
        }
        if pet.posing || pet.trick != nil {
            g.b(8, 5, ink); g.b(9, 6, ink); g.b(9, 7, ink); g.b(9, 8, ink); g.b(9, 9, ink); g.b(8, 10, ink)
            return
        }
        if pet.foodHovering {
            for r in 8...10 { for c in 6...9 { g.b(r, c, mouthRed) } }
            g.b(10, 7, tongue); g.b(10, 8, tongue)
            return
        }
        switch mood {
        case .eating:
            if Int(t * 8) % 2 == 0 {
                for r in 8...9 { for c in 6...9 { g.b(r, c, mouthRed) } }
            } else {
                for c in 6...9 { g.b(9, c, ink) }
            }
        case .sleeping:
            g.b(9, 7, ink); g.b(9, 8, ink)
        case .dizzy:
            g.b(9, 5, ink); g.b(8, 6, ink); g.b(9, 7, ink); g.b(8, 8, ink); g.b(9, 9, ink); g.b(8, 10, ink)
        case .hungry, .lonely:
            g.b(9, 6, ink); g.b(8, 7, ink); g.b(8, 8, ink); g.b(9, 9, ink)
        case .loved:
            g.b(8, 5, ink); g.b(9, 6, ink); g.b(9, 7, ink); g.b(9, 8, ink); g.b(9, 9, ink); g.b(8, 10, ink)
        case .content:
            g.b(8, 6, ink); g.b(9, 7, ink); g.b(9, 8, ink); g.b(8, 9, ink)
        }
    }

    private func drawAccessory(_ g: inout Grid, t: Double, trait: Trait?, palette p: PixelPalette) {
        switch trait {
        case nil:
            // Baby sprout that sways
            let sway = Int(t * 1.5) % 2 == 0 ? 0 : 1
            g.b(-1, 7, p.accent); g.b(-2, 7, p.accent)
            g.b(-3, 5 + sway, p.accentLight); g.b(-3, 6 + sway, p.accentLight); g.b(-4, 5 + sway, p.accentLight)
            g.b(-3, 8 + sway, p.accentLight); g.b(-3, 9 + sway, p.accentLight); g.b(-4, 9 + sway, p.accentLight)
        case .chaotic:
            for (r, c) in [(-1, 4), (-1, 5), (-2, 4), (-3, 3), (-1, 10), (-1, 11), (-2, 11), (-3, 12)] {
                g.b(r, c, p.accent)
            }
            g.b(-2, 5, p.outline); g.b(-2, 10, p.outline)
        case .artsy:
            for c in 6...11 { g.b(-2, c, p.accent) }
            for c in 3...13 { g.b(-1, c, p.accent) }
            for c in 3...12 { g.b(0, c, p.accent) }
            g.b(-1, 6, p.accentLight); g.b(-1, 7, p.accentLight)
            g.b(-3, 9, p.accent)
        case .social:
            let bob = Int(t * 3) % 2
            for r in -3...(-1) { g.b(r, 7, p.outline) }
            let heart: [(Int, [Int])] = [(-8, [5, 6, 8, 9]), (-7, Array(4...10)), (-6, Array(4...10)), (-5, Array(5...9)), (-4, Array(6...8))]
            for (r, cols) in heart { for c in cols { g.b(r - bob, c, p.accent) } }
            g.b(-7 - bob, 5, p.accentLight)
        case .chill:
            drawHeadphones(&g, t: t, color: p.accent, light: p.accentLight)
        case .nerdy:
            break // glasses are drawn with the eyes
        }
    }

    func drawHeadphones(_ g: inout Grid, t: Double, color: Color, light: Color) {
        for c in 4...11 { g.b(-2, c, color) }
        for (r, c) in [(-1, 2), (-1, 3), (-1, 12), (-1, 13), (0, 1), (0, 14), (1, 0), (1, 15), (2, 0), (2, 15), (3, 0), (3, 15)] {
            g.b(r, c, color)
        }
        for r in 4...8 {
            for c in [-1, 0, 15, 16] { g.b(r, c, color) }
        }
        g.b(5, -1, light); g.b(5, 16, light)
        // Music notes float out
        for i in 0..<2 {
            let n = (t * 0.6 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
            guard n < 0.7 else { continue }
            let r = 2 - Int(n * 10)
            let c = i == 0 ? 17 + Int(n * 4) : -3 - Int(n * 4)
            g.b(r, c, ink); g.b(r + 1, c, ink); g.b(r + 2, c, ink); g.b(r + 2, c - 1, ink); g.b(r, c + 1, ink)
        }
    }

    /// Headphones for music, nightcap at night, sweat on low battery, stars when dizzy, typing dots.
    private func drawExtras(_ g: inout Grid, t: Double, now: Date, mood: Mood, trait: Trait?, palette p: PixelPalette) {
        if pet.wearingHeadphones && trait != .chill {
            drawHeadphones(&g, t: t, color: rgb(0.15, 0.15, 0.2), light: rgb(1, 0.35, 0.45))
        }
        if mood == .sleeping && pet.isNight {
            let cap = rgb(0.28, 0.32, 0.65)
            for c in 4...11 { g.b(0, c, .white) }
            for c in 5...11 { g.b(-1, c, cap) }
            for c in 7...12 { g.b(-2, c, cap) }
            for c in 10...13 { g.b(-3, c, cap) }
            for c in 13...14 { g.b(-2, c, cap) }
            for (r, c) in [(-1, 15), (-1, 16), (0, 15), (0, 16)] { g.b(r, c, .white) }
        }
        if pet.lowBattery && mood != .sleeping {
            // Sweat drop + tiny empty battery
            let drip = Int(t * 2) % 3
            let sweat = rgb(0.55, 0.85, 1)
            g.b(1 + drip, 16, sweat); g.b(2 + drip, 16, sweat); g.b(2 + drip, 17, sweat)
            g.stamp(["OOOOO.", "ORWWOO", "OOOOO."], r: -5, c: -2, ["O": ink, "R": rgb(1, 0.25, 0.25), "W": .white])
        }
        if mood == .dizzy {
            for i in 0..<3 {
                let a = t * 5 + Double(i) * 2.1
                let r = -2 + Int((sin(a) * 1.5).rounded())
                let c = 7 + Int((cos(a) * 8).rounded())
                g.b(r, c, rgb(1, 0.85, 0.2)); g.b(r - 1, c, rgb(1, 0.95, 0.6))
            }
        }
        if pet.doing == .chatting && mood == .content {
            // "..." typing bubble
            g.stamp([".OOOOOOO.", "OWWWWWWWO", ".OOOOOOO."], r: -6, c: 9, ["O": ink, "W": .white])
            let dots = Int(t * 3) % 4
            for i in 0..<3 where i < dots { g.b(-5, 11 + i * 2, ink) }
            g.b(-3, 10, ink)
        }
    }

    /// Something to hold, depending on which app you're in.
    private func drawProp(_ g: inout Grid, t: Double, mood: Mood, palette p: PixelPalette) {
        guard let doing = pet.doing, !pet.foodHovering,
              mood != .eating, mood != .sleeping, mood != .dizzy else { return }
        let hand = p.shade
        let tick = Int(t * 6) % 2 == 0
        switch doing {
        case .gaming:
            let flash = Int(t * 7) % 4
            g.stamp([".OOOOOOOOOO.",
                     "OGGKGGGGGRGO",
                     "OGKKKGGGYGBO",
                     "OGGKGGGGGEGO",
                     "OGGOOOOOOGGO",
                     ".OO......OO."], r: 10, c: 2,
                    ["O": ink, "G": rgb(0.36, 0.36, 0.44), "K": ink,
                     "R": flash == 0 ? .white : rgb(1, 0.3, 0.3), "Y": flash == 1 ? .white : rgb(1, 0.85, 0.2),
                     "B": flash == 2 ? .white : rgb(0.3, 0.6, 1), "E": flash == 3 ? .white : rgb(0.3, 0.85, 0.4)])
            for r in 12...13 { g.b(r, 1, hand); g.b(r, 14, hand) }
        case .coding:
            g.stamp(["OOOOOOOOOO",
                     "OSSSSSSSSO",
                     "OSSSSSSSSO",
                     "OSSSPPSSSO",
                     "OSSSSSSSSO",
                     "OOOOOOOOOO"], r: 10, c: 3,
                    ["O": ink, "S": rgb(0.78, 0.8, 0.85), "P": rgb(1, 0.55, 0.3)])
            // Typing hands
            g.b(tick ? 14 : 15, 2, hand); g.b(tick ? 15 : 14, 13, hand)
            // Screen glow on the face
            if Int(t * 2) % 3 != 0 { g.b(9, 4, rgb(0.6, 0.9, 1).opacity(0.6)); g.b(9, 11, rgb(0.6, 0.9, 1).opacity(0.6)) }
        case .art:
            g.stamp([".OOOOOO.",
                     "OTRTYTBO",
                     "OTTTTTTO",
                     ".OOOOOO."], r: 11, c: 0,
                    ["O": ink, "T": rgb(0.85, 0.65, 0.4), "R": rgb(1, 0.3, 0.3), "Y": rgb(1, 0.85, 0.2), "B": rgb(0.3, 0.6, 1)])
            let tips = [rgb(1, 0.3, 0.3), rgb(1, 0.85, 0.2), rgb(0.3, 0.6, 1), rgb(0.3, 0.85, 0.4)]
            let wave = tick ? 0 : 1
            for (r, c) in [(13, 12), (12, 13), (11, 14)] { g.b(r - wave, c, rgb(0.5, 0.3, 0.15)) }
            g.b(10 - wave, 15, tips[Int(t * 1.5) % 4]); g.b(9 - wave, 15, tips[Int(t * 1.5) % 4])
            g.b(13, 11, hand); g.b(12, 0, hand)
        case .chatting:
            g.stamp(["OOOO", "OCCO", "OCCO", "OCCO", "OOOO"], r: 7, c: 11,
                    ["O": ink, "C": rgb(0.6, 0.9, 1)])
            g.b(11, 10, hand); g.b(12, 11, hand)
        case .calling:
            // Waving arm
            // Waving arm: an outlined little paw that swings left and right
            let hc = tick ? 16 : 15
            for (r, c) in [(7, 15), (6, 15), (5, hc), (6, 16)] { g.b(r, c, p.outline) }
            for r in 1...4 { for c in (hc - 1)...(hc + 2) { g.b(r, c, p.outline) } }
            for r in 2...3 { for c in hc...(hc + 1) { g.b(r, c, p.base) } }
            g.b(4, hc, p.base); g.b(5, hc + 1, p.base); g.b(6, hc + (tick ? 1 : 0), p.base)
        case .watching:
            g.stamp([".YWYWY.",
                     "YWYWYWY",
                     "ORWRWRO",
                     "ORWRWRO",
                     ".RWRWR.",
                     ".OOOOO."], r: 10, c: 4,
                    ["O": ink, "Y": rgb(1, 0.88, 0.4), "W": .white, "R": rgb(0.9, 0.2, 0.25)])
            g.b(13, 3, hand); g.b(13, 11, hand)
            // A kernel hops up now and then
            let k = (t * 0.8).truncatingRemainder(dividingBy: 1)
            if k < 0.4 { g.b(9 - Int(k * 10), 7, rgb(1, 0.95, 0.7)) }
        case .writing:
            let lines = Int(t * 1.5) % 6
            g.stamp(["OOOOOOOO",
                     "OWWWWWWO",
                     "OWWWWWWO",
                     "OWWWWWWO",
                     "OWWWWWWO",
                     "OOOOOOOO"], r: 10, c: 2,
                    ["O": ink, "W": .white])
            for i in 0..<min(lines, 5) { g.b(11 + (i / 3) * 2, 3 + (i % 3) * 2, rgb(0.3, 0.4, 0.8)); g.b(11 + (i / 3) * 2, 4 + (i % 3) * 2, rgb(0.3, 0.4, 0.8)) }
            let pc = 9 + (tick ? 0 : 1)
            g.b(13, pc, ink); g.b(12, pc + 1, rgb(1, 0.8, 0.2)); g.b(11, pc + 2, rgb(1, 0.8, 0.2)); g.b(10, pc + 3, rgb(1, 0.6, 0.7))
            g.b(13, pc + 1, hand)
        case .music:
            break // headphones + dancing
        }
    }

    /// Fills up while you hold Blip; at 3 seconds the playpen appears (or goes away).
    private func drawHoldBar(_ g: inout Grid, now: Date) {
        guard let start = pet.holdStart else { return }
        let elapsed = now.timeIntervalSince(start)
        guard elapsed > 0.4 else { return }
        let frac = min(1, (elapsed - 0.4) / 2.6)
        let r = -11
        for c in 1...14 { g.b(r, c, ink); g.b(r + 3, c, ink) }
        g.b(r + 1, 0, ink); g.b(r + 2, 0, ink); g.b(r + 1, 15, ink); g.b(r + 2, 15, ink)
        let filled = Int(frac * 14)
        for c in 1...14 {
            let color: Color = c <= filled ? (pet.penned ? rgb(1, 0.5, 0.4) : rgb(0.4, 0.85, 0.45)) : .white
            g.b(r + 1, c, color); g.b(r + 2, c, color)
        }
    }

    private func drawEffects(_ g: inout Grid, t: Double, now: Date, mood: Mood) {
        switch mood {
        case .sleeping:
            for i in 0..<3 {
                let prog = (t * 0.35 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                guard prog < 0.85 else { continue }
                let r = -1 - Int(prog * 9), c = 13 + Int(prog * 4)
                g.stamp(zSprite, r: r + 1, c: c + 1, ["W": ink.opacity(0.5 * (1 - prog))])
                g.stamp(zSprite, r: r, c: c, ["W": Color.white.opacity(1 - prog)])
            }
        case .loved:
            let prog = min(1, now.timeIntervalSince(pet.lovedAt) / 1.8)
            for i in 0..<3 {
                let r = -4 - Int(prog * 9) - (i % 2) * 2
                let c = 0 + i * 6
                g.stamp(heartSprite, r: r, c: c, ["P": blush.opacity(1 - prog)])
            }
        case .eating:
            let prog = min(1, now.timeIntervalSince(pet.eatingAt) / 1.6)
            for i in 0..<6 {
                let a = Double(i) * 1.05 + 0.3
                let r = 8 + Int(sin(a) * 3 * prog + prog * 6)
                let c = 7 + Int(cos(a) * 9 * prog)
                g.b(r, c, rgb(0.6, 0.42, 0.25).opacity(1 - prog))
            }
        default:
            break
        }
    }
}
