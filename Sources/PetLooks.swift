import SwiftUI

// Extra layers for the creature: outfits, weather gear, evolved forms, reactions and trick effects.
// All coordinates are body pixels: row 0 is the top of the head, cols 0...15 are the body's width.

private let gold = rgb(1, 0.82, 0.2)
private let goldDark = rgb(0.8, 0.55, 0.1)
private let rain = rgb(0.45, 0.65, 1)

extension PetView {

    // MARK: Behind the body

    func drawBack(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        if pet.state.outfit == .cape {
            let red = rgb(0.85, 0.15, 0.2), dark = rgb(0.55, 0.08, 0.12)
            let wave = Int(t * 3) % 2
            for r in 5...15 {
                let flare = r > 10 ? wave + (r - 10) / 3 : 0
                g.fill(r...r, (-1 - flare)...0, r == 15 ? dark : red)
                g.fill(r...r, 15...(16 + flare), r == 15 ? dark : red)
            }
        }
        if pet.isEvolved && pet.dominantTrait == .chaotic {
            // Dragon wings that flap, and a tail
            let flap = Int(t * 4) % 2
            let wing = ["O....", "OO...", "OSO..", "OSSO.", "OSSSO", ".OOOO"]
            for (i, line) in wing.enumerated() {
                for (j, ch) in line.enumerated() {
                    let color: Color? = ch == "O" ? p.outline : (ch == "S" ? p.shade : nil)
                    guard let color else { continue }
                    g.b(1 + i + flap, -5 + j, color)          // left wing
                    g.b(1 + i + flap, 20 - j, color)          // right wing (mirrored)
                }
            }
            for (r, c) in [(11, -1), (12, -2), (12, -3), (11, -4)] { g.b(r, c, p.base) }
            g.b(10, -4, p.outline); g.b(10, -5, p.outline); g.b(13, -2, p.outline); g.b(13, -3, p.outline)
        }
    }

    // MARK: Legs hanging over a window edge

    func drawDanglingLegs(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        let swing = Int(t * 2.5) % 2
        for (i, lc) in [4, 10].enumerated() {
            let off = i == 0 ? swing : 1 - swing
            for r in 14...(15 + off) {
                g.b(r, lc - 1, p.outline); g.b(r, lc + 2, p.outline)
                g.b(r, lc, p.shade); g.b(r, lc + 1, p.shade)
            }
            g.fill((16 + off)...(16 + off), (lc - 1)...(lc + 2), p.outline)
        }
    }

    // MARK: Outfits

    func drawOutfit(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        guard let outfit = pet.state.outfit else { return }
        switch outfit {
        case .partyHat:
            let pink = rgb(1, 0.45, 0.7), blue = rgb(0.35, 0.65, 1)
            let rows: [(Int, ClosedRange<Int>)] = [(-1, 5...10), (-2, 6...9), (-3, 6...9), (-4, 7...8), (-5, 7...8)]
            for (i, (r, cols)) in rows.enumerated() { g.fill(r...r, cols, i % 2 == 0 ? pink : blue) }
            g.fill((-7)...(-6), 7...8, gold)
        case .bow:
            let red = rgb(0.95, 0.2, 0.35)
            for (r, c) in [(-2, 10), (-2, 11), (-2, 13), (-2, 14), (0, 10), (0, 11), (0, 13), (0, 14)] { g.b(r, c, red) }
            g.fill((-1)...(-1), 10...14, red)
            g.b(-1, 12, rgb(0.6, 0.08, 0.2))
        case .shades:
            drawShades(&g)
        case .scarf:
            drawScarf(&g, t: t, color: rgb(0.9, 0.2, 0.25))
        case .cape:
            g.fill(10...10, 7...8, gold)
        case .crown:
            g.fill((-1)...(-1), 4...11, goldDark)
            g.fill((-2)...(-2), 4...11, gold)
            for c in [4, 5, 7, 8, 10, 11] { g.b(-3, c, gold) }
            for c in [4, 7, 8, 11] { g.b(-4, c, gold) }
            g.b(-2, 6, rgb(1, 0.2, 0.3)); g.b(-2, 9, rgb(0.3, 0.6, 1))
            if Int(t * 2) % 3 == 0 { g.b(-5, 8, .white) }
        case .wizardHat:
            drawWizardHat(&g, color: rgb(0.35, 0.25, 0.75))
        case .topHat:
            let black = rgb(0.12, 0.12, 0.15)
            g.fill((-1)...(-1), 3...12, black)
            g.fill((-6)...(-2), 5...10, black)
            g.fill((-2)...(-2), 5...10, rgb(0.85, 0.15, 0.2))
            g.b(-5, 6, rgb(0.4, 0.4, 0.45))
        }
    }

    func drawShades(_ g: inout Grid) {
        g.fill(4...6, 3...6, ink)
        g.fill(4...6, 9...12, ink)
        g.b(4, 7, ink); g.b(4, 8, ink)
        g.b(4, 4, .white.opacity(0.7)); g.b(4, 10, .white.opacity(0.7))
    }

    func drawScarf(_ g: inout Grid, t: Double, color: Color) {
        g.fill(10...11, 1...14, color)
        for c in [3, 7, 11] { g.fill(10...11, c...c, .white) }
        let flutter = Int(t * 3) % 2
        g.fill(12...14, (11 + flutter)...(12 + flutter), color)
        g.b(15, 11 + flutter, .white); g.b(15, 12 + flutter, color)
    }

    func drawWizardHat(_ g: inout Grid, color: Color) {
        let rows: [(Int, ClosedRange<Int>)] = [(-1, 2...13), (-2, 5...10), (-3, 5...10), (-4, 6...10),
                                               (-5, 6...9), (-6, 7...9), (-7, 8...9), (-8, 9...10), (-9, 10...10)]
        for (r, cols) in rows { g.fill(r...r, cols, color) }
        g.b(-4, 7, gold); g.b(-6, 8, gold); g.b(-2, 9, gold)
    }

    // MARK: Weather (when the weather sense is on)

    func drawWeather(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        guard let weather = pet.weather, !pet.isSleeping || weather == .snow else { return }
        switch weather {
        case .rain:
            let coat = rgb(1, 0.85, 0.2)
            g.fill((-1)...(-1), 4...11, coat)
            g.fill(0...0, 2...13, coat)
            g.fill(1...5, 1...2, coat); g.fill(1...5, 13...14, coat)
            for i in 0..<7 {
                let c = (i * 7) % 24 - 4
                let r = (Int(t * 18) + i * 5) % 26 - 10
                g.b(r, c, rain); g.b(r + 1, c, rain)
            }
        case .snow:
            if pet.state.outfit != .scarf { drawScarf(&g, t: t, color: rgb(0.3, 0.5, 0.95)) }
            for i in 0..<7 {
                let c = (i * 5 + Int(sin(t + Double(i)) * 1.5)) % 24 - 4
                let r = (Int(t * 4) + i * 4) % 26 - 10
                g.b(r, c, .white)
            }
        case .sunny:
            if pet.state.outfit != .shades { drawShades(&g) }
            if Int(t * 2) % 2 == 0 { g.b(-3, 0, gold); g.b(-4, 0, gold); g.b(-3, -1, gold); g.b(-3, 1, gold); g.b(-2, 0, gold) }
        case .cold:
            if pet.state.outfit != .scarf { drawScarf(&g, t: t, color: rgb(0.3, 0.5, 0.95)) }
            let puff = (t * 0.6).truncatingRemainder(dividingBy: 1)
            if puff < 0.5 {
                let c = 16 + Int(puff * 6)
                g.b(8, c, .white.opacity(1 - puff)); g.b(7, c + 1, .white.opacity(0.8 - puff))
            }
        }
    }

    // MARK: Evolved forms (level 10)

    func drawEvolution(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        guard pet.isEvolved, let trait = pet.dominantTrait else { return }
        switch trait {
        case .nerdy:
            // Wizard: hat and a staff with a glowing orb
            if pet.state.outfit == nil { drawWizardHat(&g, color: rgb(0.25, 0.35, 0.8)) }
            g.fill(0...15, 17...17, rgb(0.5, 0.3, 0.15))
            let orbs = [rgb(0.5, 0.95, 1), rgb(0.8, 0.5, 1), .white]
            g.fill((-2)...(-1), 16...18, orbs[Int(t * 3) % 3])
            if Int(t * 4) % 2 == 0 { g.b(-3, 19, .white); g.b(-4, 15, .white) }
        case .chaotic:
            // Dragon: wings and tail are drawn behind; sometimes breathes fire
            let fire = t.truncatingRemainder(dividingBy: 4)
            if fire < 0.6 {
                let len = Int(fire * 12)
                for i in 0..<len {
                    g.b(8 + (i % 2), 16 + i, i < 3 ? rgb(1, 0.85, 0.2) : rgb(1, 0.4, 0.15))
                }
            }
        case .chill:
            // DJ: golden headphones and a turntable
            drawHeadphones(&g, t: t, color: gold, light: .white)
            g.fill(11...14, 1...14, ink)
            g.fill(11...12, 3...8, rgb(0.25, 0.25, 0.3))
            let spin = Int(t * 8) % 4
            g.b(11 + spin / 2, 4 + (spin % 2) * 3, .white)
            g.b(12, 11, rgb(1, 0.3, 0.4)); g.b(12, 12, rgb(0.3, 0.9, 0.5))
        case .artsy:
            // Painter: rainbow halo and paint splats
            let rainbow = [rgb(1, 0.3, 0.3), rgb(1, 0.6, 0.2), rgb(1, 0.9, 0.2), rgb(0.3, 0.85, 0.4), rgb(0.3, 0.6, 1), rgb(0.7, 0.4, 1)]
            for (i, c) in (2...13).enumerated() {
                let r = -4 - (c >= 5 && c <= 10 ? 1 : 0)
                g.b(r, c, rainbow[(i / 2 + Int(t * 3)) % rainbow.count])
            }
            for (i, (r, c)) in [(2, -2), (12, 17), (6, 18), (13, -2)].enumerated() where Int(t * 2 + Double(i)) % 3 != 0 {
                g.b(r, c, rainbow[i]); g.b(r, c + 1, rainbow[i])
            }
        case .social:
            // Pop star: microphone and sparkles
            g.fill(6...7, 14...15, rgb(0.6, 0.6, 0.65))
            g.fill(8...12, 14...14, ink)
            g.b(10, 13, p.shade)
            for (i, (r, c)) in [(-3, 1), (-5, 13), (3, -2), (6, 18)].enumerated() where Int(t * 3 + Double(i)) % 2 == 0 {
                g.b(r, c, gold); g.b(r - 1, c, .white)
            }
        }
    }

    // MARK: Reactions

    func drawReactions(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        if pet.earsCovered {
            for (cols, outer) in [(-1...0, -1), (15...16, 16)] {
                g.fill(3...5, cols, p.base)
                for r in 3...5 { g.b(r, outer, p.outline) }
            }
        }
        if pet.posing {
            // Peace sign ✌️
            g.fill(5...6, 16...17, p.base)
            g.b(7, 15, p.base)
            for (r, c) in [(4, 16), (3, 16), (2, 15), (4, 17), (3, 18), (2, 18)] { g.b(r, c, p.outline) }
            if Int(t * 4) % 2 == 0 { g.b(1, 20, gold); g.b(0, 20, .white) }
        }
        if pet.startled {
            // "!" and pointing at the top corner
            let red = rgb(1, 0.3, 0.3)
            g.fill((-8)...(-5), 7...8, red)
            g.fill((-3)...(-3), 7...8, red)
            for (r, c) in [(6, 16), (5, 17), (4, 18), (3, 19)] { g.b(r, c, p.base) }
            g.b(2, 20, p.outline)
        }
    }

    // MARK: Climbing a window's side: paws gripping the edge

    func drawClinging(_ g: inout Grid, t: Double, palette p: PixelPalette) {
        guard let side = pet.clingSide else { return }
        let inner = side > 0 ? 15 : -1, outer = side > 0 ? 16 : -2
        let phase = pet.climbingUp ? Int(t * 6) % 2 : 0
        for top in [3 + phase, 9 - phase] {
            g.fill(top...(top + 1), min(inner, outer)...max(inner, outer), p.base)
            g.b(top, outer, p.outline); g.b(top + 1, outer, p.outline)
            g.b(top - 1, inner, p.outline); g.b(top + 2, inner, p.outline)
        }
        // A little effort sweat while climbing
        if pet.climbingUp && Int(t * 2) % 2 == 0 {
            let c = side > 0 ? -1 : 16
            g.b(1, c, rgb(0.55, 0.85, 1)); g.b(2, c, rgb(0.55, 0.85, 1))
        }
    }

    // MARK: Tricks

    func drawTrickExtras(_ g: inout Grid, trick: Trick, t: Double, progress: Double, palette p: PixelPalette) {
        switch trick {
        case .wave:
            let tick = Int(t * 6) % 2 == 0
            let hc = tick ? 16 : 15
            for (r, c) in [(7, 15), (6, 15), (5, hc), (6, 16)] { g.b(r, c, p.outline) }
            g.fill(1...4, (hc - 1)...(hc + 2), p.outline)
            g.fill(2...3, hc...(hc + 1), p.base)
        case .breakdance:
            for i in 0..<4 where Int(t * 8 + Double(i)) % 2 == 0 {
                let a = Double(i) * 1.6 + t * 3
                g.b(7 + Int(sin(a) * 9), 7 + Int(cos(a) * 11), gold)
            }
        case .jump, .backflip:
            if progress < 0.5 {
                for c in [3, 7, 11] { g.b(17, c, .white.opacity(0.7)); g.b(18, c, .white.opacity(0.4)) }
            }
        case .spin:
            for i in 0..<3 { g.b(7 + i * 2, Int(t * 20) % 2 == 0 ? -2 : 17, .white.opacity(0.7)) }
        case .moonwalk:
            if Int(t * 6) % 2 == 0 { g.b(16, pet.walkDirection > 0 ? -1 : 16, .white.opacity(0.6)) }
        }
    }
}
