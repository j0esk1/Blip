import AppKit
import SwiftUI

private func roomFont(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .monospaced) }

// MARK: - Blip's room

struct RoomView: View {
    @ObservedObject var pet: Pet
    let mover: WindowMover
    let close: () -> Void

    static let cell: CGFloat = 5
    static let cols = 80, rows = 60

    var body: some View {
        VStack(spacing: 0) {
            // Title bar (drag the room around by it)
            HStack {
                Text("\(pet.state.name.uppercased())'S ROOM")
                    .font(roomFont(14))
                    .foregroundStyle(ink)
                Spacer()
                Text("🪙 \(pet.state.coins)")
                    .font(roomFont(13))
                    .foregroundStyle(ink)
                Button(action: close) {
                    PixelIcon(rows: Icons.close, colors: Icons.k, px: 1.5)
                        .padding(4)
                        .background(Rectangle().fill(.white.opacity(0.6)))
                        .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(Rectangle().fill(pixelPalette(for: pet.dominantTrait).base))
            .overlay(alignment: .bottom) { Rectangle().fill(ink).frame(height: 3) }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 1).onChanged { _ in mover.drag() }.onEnded { _ in mover.endDrag() })

            HStack(spacing: 0) {
                TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { ctx in
                    roomCanvas(t: ctx.date.timeIntervalSinceReferenceDate, now: ctx.date)
                }
                .frame(width: CGFloat(Self.cols) * Self.cell, height: CGFloat(Self.rows) * Self.cell)
                .overlay(alignment: .trailing) { Rectangle().fill(ink).frame(width: 3) }

                shop
            }
        }
        .background(Rectangle().fill(Color(red: 1, green: 0.97, blue: 0.88)))
        .overlay(Rectangle().strokeBorder(ink, lineWidth: 3))
        .background(Rectangle().fill(ink.opacity(0.35)).offset(x: 5, y: 5))
        .padding(.trailing, 6)
        .padding(.bottom, 6)
    }

    // MARK: Shop

    private var shop: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SHOP").font(roomFont(13)).foregroundStyle(ink)
            Text("earn coins by feeding me,\nhanging out, and badges")
                .font(roomFont(8))
                .foregroundStyle(ink.opacity(0.55))
            ForEach(Furniture.allCases, id: \.self) { item in
                HStack(spacing: 6) {
                    Text(item.title).font(roomFont(10)).foregroundStyle(ink)
                    Spacer(minLength: 0)
                    if pet.state.furniture.contains(item) {
                        Text("✓ OWNED").font(roomFont(9)).foregroundStyle(rgb(0.2, 0.6, 0.3))
                    } else {
                        let affordable = pet.state.coins >= item.price
                        Button {
                            if pet.buy(item) {
                                pet.say(["ooh new \(item.title.lowercased())!", "i love it!! 🥹", "home sweet home"].randomElement()!, for: 3)
                            } else {
                                pet.say("we need \(item.price - pet.state.coins) more coins", for: 2.5)
                            }
                        } label: {
                            Text("🪙\(item.price)")
                                .font(roomFont(9))
                                .foregroundStyle(ink.opacity(affordable ? 1 : 0.45))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Rectangle().fill(affordable ? rgb(1, 0.88, 0.5) : rgb(0.9, 0.9, 0.9)))
                                .overlay(Rectangle().strokeBorder(ink, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(width: 190, height: CGFloat(Self.rows) * Self.cell, alignment: .top)
    }

    // MARK: The room picture

    private func roomCanvas(t: Double, now: Date) -> some View {
        let owned = Set(pet.state.furniture)
        let hour = Calendar.current.component(.hour, from: now)
        let night = hour >= 19 || hour < 7
        let blip = PetView(pet: pet, mover: mover, press: PressTracker(pet: pet, mover: mover))
            .buildGrid(t: t, now: now, mood: pet.mood(at: now))

        return Canvas { g, _ in
            let px = Self.cell
            func fill(_ c: Int, _ r: Int, _ color: Color) {
                g.fill(Path(CGRect(x: CGFloat(c) * px, y: CGFloat(r) * px, width: px, height: px)), with: .color(color))
            }
            func rect(_ cs: ClosedRange<Int>, _ rs: ClosedRange<Int>, _ color: Color) {
                g.fill(Path(CGRect(x: CGFloat(cs.lowerBound) * px, y: CGFloat(rs.lowerBound) * px,
                                   width: CGFloat(cs.count) * px, height: CGFloat(rs.count) * px)), with: .color(color))
            }
            let wood = rgb(0.62, 0.4, 0.22), woodDark = rgb(0.42, 0.26, 0.14)

            // Wall, baseboard, floor
            rect(0...79, 0...38, rgb(0.96, 0.89, 0.78))
            for c in stride(from: 0, to: 80, by: 8) { rect(c...(c + 1), 0...38, rgb(0.99, 0.94, 0.85)) }
            rect(0...79, 39...40, woodDark)
            for r in 41...59 {
                let band = (r - 41) / 3
                rect(0...79, r...r, band % 2 == 0 ? rgb(0.78, 0.57, 0.36) : rgb(0.72, 0.52, 0.32))
                if (r - 41) % 3 == 0 { for c in stride(from: band % 2 == 0 ? 6 : 14, to: 80, by: 16) { fill(c, r, rgb(0.55, 0.38, 0.22)) } }
            }

            // Window (always there): day sky or night sky
            rect(34...47, 6...19, .white)
            rect(35...46, 7...18, night ? rgb(0.1, 0.12, 0.3) : rgb(0.55, 0.8, 1))
            if night {
                for (c, r) in [(37, 9), (44, 8), (42, 15), (36, 16)] where Int(t * 2 + Double(c)) % 3 != 0 { fill(c, r, .white) }
                rect(43...44, 10...11, rgb(1, 0.95, 0.7))
            } else {
                rect(36...39, 9...10, .white); rect(37...40, 8...8, .white)
            }
            rect(40...41, 7...18, .white); rect(35...46, 12...12, .white)

            if owned.contains(.poster) {
                rect(4...15, 6...19, ink)
                rect(5...14, 7...18, rgb(1, 0.55, 0.7))
                let star: [(Int, Int)] = [(9, 9), (10, 9), (8, 11), (9, 11), (10, 11), (11, 11), (9, 10), (10, 10), (9, 12), (10, 12), (8, 13), (11, 13)]
                for (c, r) in star { fill(c, r, rgb(1, 0.9, 0.3)) }
            }
            if owned.contains(.lamp) {
                rect(3...3, 22...38, woodDark)
                rect(1...5, 18...22, rgb(1, 0.9, 0.5))
                rect(2...4, 38...38, woodDark)
                if night { rect(0...6, 23...24, rgb(1, 0.95, 0.6).opacity(0.35)) }
            }
            if owned.contains(.plant) {
                rect(9...13, 35...38, rgb(0.8, 0.42, 0.25))
                rect(8...14, 34...34, rgb(0.65, 0.32, 0.18))
                let sway = Int(t * 1.5) % 2
                for (c, r) in [(11, 33), (11, 32), (10, 31), (12, 31), (9, 30), (13, 30), (11, 30), (10, 29), (12, 29), (11, 28)] {
                    fill(c + (r < 31 ? sway : 0), r, rgb(0.3, 0.7, 0.3))
                }
            }
            if owned.contains(.bookshelf) {
                rect(17...28, 16...38, wood)
                rect(18...27, 17...37, woodDark)
                let books = [rgb(1, 0.4, 0.4), rgb(0.4, 0.6, 1), rgb(1, 0.85, 0.3), rgb(0.5, 0.85, 0.5), rgb(0.8, 0.5, 1)]
                for (i, shelfTop) in [17, 24, 31].enumerated() {
                    rect(17...28, (shelfTop + 6)...(shelfTop + 6), wood)
                    for (j, c) in stride(from: 18, through: 26, by: 2).enumerated() {
                        rect(c...c, (shelfTop + 1 + (j + i) % 2)...(shelfTop + 5), books[(i + j) % books.count])
                    }
                }
            }
            if owned.contains(.arcade) {
                rect(30...37, 22...38, rgb(0.3, 0.2, 0.55))
                rect(31...36, 24...29, rgb(0.1, 0.1, 0.15))
                let blink = Int(t * 4) % 3
                fill(32 + blink, 26, rgb(0.3, 1, 0.5)); fill(34, 27 - blink % 2, rgb(1, 0.3, 0.5))
                rect(31...36, 31...32, rgb(0.45, 0.35, 0.7))
                fill(32, 31, rgb(1, 0.3, 0.3)); fill(35, 31, rgb(1, 0.85, 0.2))
            }
            if owned.contains(.tv) {
                rect(52...59, 34...38, wood)
                rect(49...62, 24...33, ink)
                let shows = [rgb(0.4, 0.7, 1), rgb(1, 0.6, 0.4), rgb(0.6, 1, 0.6), rgb(1, 0.5, 0.9)]
                rect(50...61, 25...32, shows[Int(t * 0.7) % shows.count])
                rect(52...55, 27...29, .white.opacity(0.5))
            }
            if owned.contains(.aquarium) {
                rect(65...78, 37...38, woodDark)
                rect(65...78, 28...36, ink)
                rect(66...77, 29...36, rgb(0.4, 0.75, 1))
                rect(66...77, 36...36, rgb(0.9, 0.8, 0.55))
                let fx = 67 + Int(t * 3) % 10
                rect(fx...(fx + 1), 32...32, rgb(1, 0.55, 0.2)); fill(fx + 2, 32, rgb(1, 0.75, 0.3))
                if Int(t * 2) % 2 == 0 { fill(74, 31 - Int(t * 2) % 3, .white) }
            }
            if owned.contains(.rug) {
                rect(22...57, 48...56, rgb(0.95, 0.5, 0.55))
                rect(24...55, 49...55, rgb(1, 0.75, 0.6))
                for c in stride(from: 26, to: 55, by: 4) { rect(c...c, 51...53, rgb(0.95, 0.5, 0.55)) }
            }
            if owned.contains(.beanbag) {
                rect(62...72, 49...54, rgb(0.55, 0.4, 0.85))
                rect(63...71, 47...48, rgb(0.55, 0.4, 0.85))
                rect(64...67, 48...49, rgb(0.7, 0.58, 0.95))
            }

            // Blip, standing in the middle of the room
            let r0 = 55 - (Grid.bodyRow + 16), c0 = 40 - (Grid.bodyCol + 8)
            for (key, color) in blip.cells {
                let r = key / Grid.cols + r0, c = key % Grid.cols + c0
                guard r >= 0, r < Self.rows, c >= 0, c < Self.cols else { continue }
                fill(c, r, color)
            }

            if owned.contains(.discoBall) {
                rect(60...60, 0...3, rgb(0.6, 0.6, 0.65))
                rect(58...62, 4...8, rgb(0.8, 0.82, 0.88))
                fill(59 + Int(t * 4) % 3, 5 + Int(t * 3) % 3, .white)
                let lights = [rgb(1, 0.4, 0.6), rgb(0.4, 0.8, 1), rgb(1, 0.9, 0.3), rgb(0.5, 1, 0.5)]
                for i in 0..<8 {
                    let c = (Int(t * 6) + i * 11) % 80, r = (i * 7 + Int(t * 2)) % 38
                    fill(c, r, lights[i % lights.count].opacity(0.7))
                }
            }

        }
    }
}

// MARK: - The room's window

@MainActor
final class RoomController {
    private(set) var panel: PetPanel?
    private let mover = WindowMover()
    var isOpen: Bool { panel != nil }

    func open(pet: Pet) {
        guard panel == nil else { panel?.orderFrontRegardless(); return }
        let host = NSHostingView(rootView: RoomView(pet: pet, mover: mover, close: { [weak self] in self?.close() }))
        let size = host.fittingSize
        let screen = NSScreen.main?.visibleFrame ?? .zero
        let p = PetPanel(contentRect: NSRect(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2,
                                             width: size.width, height: size.height),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.hidesOnDeactivate = false
        host.frame = NSRect(origin: .zero, size: size)
        p.contentView = host
        mover.window = p
        panel = p
        p.orderFrontRegardless()
        if pet.state.furniture.isEmpty {
            pet.say("my room is so empty... let's buy stuff!", for: 4)
        }
    }

    func close() {
        panel?.orderOut(nil)
        panel = nil
    }
}
