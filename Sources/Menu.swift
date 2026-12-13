import AppKit
import SwiftUI

// MARK: - Pixel building blocks

private let menuInk = Color(red: 0.1, green: 0.08, blue: 0.12)
private let paper = Color(red: 1, green: 0.97, blue: 0.88)
private func pixelFont(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .monospaced) }

/// A tiny sprite drawn from strings, one character per pixel.
struct PixelIcon: View {
    let rows: [String]
    let colors: [Character: Color]
    var px: CGFloat = 2

    var body: some View {
        Canvas { g, _ in
            for (r, line) in rows.enumerated() {
                for (c, ch) in line.enumerated() {
                    if let color = colors[ch] {
                        g.fill(Path(CGRect(x: CGFloat(c) * px, y: CGFloat(r) * px, width: px, height: px)), with: .color(color))
                    }
                }
            }
        }
        .frame(width: CGFloat(rows.first?.count ?? 0) * px, height: CGFloat(rows.count) * px)
    }
}

enum Icons {
    static let k: [Character: Color] = [
        "K": menuInk, "R": Color(red: 0.95, green: 0.25, blue: 0.3), "G": Color(red: 0.3, green: 0.7, blue: 0.3),
        "W": .white, "Y": Color(red: 1, green: 0.8, blue: 0.2), "P": Color(red: 1, green: 0.6, blue: 0.7),
        "B": Color(red: 0.62, green: 0.4, blue: 0.2), "S": Color(red: 0.55, green: 0.6, blue: 0.7),
    ]
    static let apple = ["...G...", "..G....", ".RRRRR.", "RRWRRRR", "RRRRRRR", "RRRRRRR", ".RRRRR."]
    static let heart = [".RR.RR.", "RRRRRRR", "RWRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R..."]
    static let fence = ["B.B.B.B", "B.B.B.B", "BBBBBBB", "B.B.B.B", "B.B.B.B", "BBBBBBB", "B.B.B.B"]
    static let pencil = [".....PP", "....YPP", "...YYY.", "..YYY..", ".YYY...", "KYY....", "KK....."]
    static let home = ["...R...", "..RRR..", ".RRRRR.", "RRRRRRR", ".BWWWB.", ".BWBWB.", ".BBBBB."]
    static let power = ["...K...", ".K.K.K.", "K..K..K", "K.....K", "K.....K", ".K...K.", "..KKK.."]
    static let trash = ["..SSS..", "SSSSSSS", ".S.S.S.", ".S.S.S.", ".S.S.S.", ".S.S.S.", ".SSSSS."]
    static let notch = ["KKKKKKK", ".KKKKK.", "...Y...", "..YYY..", ".YYYYY.", "...Y...", "...Y..."]
    static let sofa = ["P.....P", "PPPPPPP", "PWPPPWP", "PPPPPPP", "PPPPPPP", "B.....B", "B.....B"]
    static let close = ["K.....K", ".K...K.", "..K.K..", "...K...", "..K.K..", ".K...K.", "K.....K"]
}

/// Chunky button: hard border, drop shadow that squishes when pressed.
struct PixelButtonStyle: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(pixelFont(11))
            .foregroundStyle(menuInk)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(Rectangle().fill(configuration.isPressed ? color.opacity(0.75) : color))
            .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 2))
            .background(Rectangle().fill(menuInk).offset(y: configuration.isPressed ? 0 : 3))
            .offset(y: configuration.isPressed ? 3 : 0)
    }
}

/// A 10-segment bar like ▰▰▰▱▱ but in pixels.
struct PixelBar: View {
    let value: Double   // 0...100
    let color: Color
    var body: some View {
        let filled = Int((value / 10).rounded())
        HStack(spacing: 2) {
            ForEach(0..<10, id: \.self) { i in
                Rectangle()
                    .fill(i < filled ? color : Color.white)
                    .frame(width: 10, height: 10)
            }
        }
        .padding(2)
        .background(Rectangle().fill(menuInk))
    }
}

// MARK: - Menu state and actions

enum MenuTab: String, CaseIterable {
    case home = "HOME", fits = "FITS", tricks = "TRICK", badges = "BADGE", senses = "SENSE", snacks = "SNACK"
    /// Tabs shown in the tab bar (the snack picker opens from FEED instead).
    static let bar: [MenuTab] = [.home, .fits, .tricks, .badges, .senses]
}

@MainActor
final class MenuModel: ObservableObject {
    @Published var tab: MenuTab = .home
    @Published var renaming = false
    @Published var draft = ""
    @Published var cityDraft = ""
}

struct MenuActions {
    var feed: () -> Void
    var snack: (String) -> Void
    var pet: () -> Void
    var togglePen: () -> Void
    var rename: (String) -> Void
    var startRename: () -> Void
    var bringHere: () -> Void
    var notch: () -> Void
    var openRoom: () -> Void
    var trashAccess: () -> Void
    var trick: (Trick) -> Void
    var outfit: (Outfit?) -> Void
    var senses: (Senses) -> Void
    var visit: (FriendsController.Friend) -> Void
    var focusTyping: () -> Void
    var quit: () -> Void
    var close: () -> Void
}

// MARK: - The menu

struct PetMenuView: View {
    @ObservedObject var pet: Pet
    @ObservedObject var model: MenuModel
    @ObservedObject var friends: FriendsController
    let actions: MenuActions

    static let bodyHeight: CGFloat = 330
    /// Previews can't draw scroll views, so the preview renderer turns this off.
    nonisolated(unsafe) static var scrollBadges = true

    var body: some View {
        let s = pet.state
        let colors = pixelPalette(for: pet.dominantTrait)

        VStack(spacing: 0) {
            // Title bar in Blip's color
            HStack(spacing: 6) {
                if model.renaming {
                    TextField("", text: $model.draft)
                        .textFieldStyle(.plain)
                        .font(pixelFont(13))
                        .foregroundStyle(menuInk)
                        .padding(.horizontal, 4)
                        .background(Rectangle().fill(.white))
                        .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 2))
                        .onSubmit { actions.rename(model.draft) }
                    Button("OK") { actions.rename(model.draft) }
                        .buttonStyle(.plain)
                        .font(pixelFont(11))
                        .foregroundStyle(menuInk)
                } else {
                    Text(s.name.uppercased())
                        .font(pixelFont(14))
                        .foregroundStyle(menuInk)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text("🪙\(s.coins)")
                        .font(pixelFont(11))
                        .foregroundStyle(menuInk)
                    Text("LV\(pet.level)")
                        .font(pixelFont(11))
                        .foregroundStyle(menuInk.opacity(0.75))
                }
                Button(action: actions.close) {
                    PixelIcon(rows: Icons.close, colors: Icons.k, px: 1.5)
                        .padding(4)
                        .background(Rectangle().fill(.white.opacity(0.6)))
                        .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(Rectangle().fill(colors.base))
            .overlay(alignment: .bottom) { Rectangle().fill(menuInk).frame(height: 3) }

            // Tabs
            HStack(spacing: 0) {
                ForEach(MenuTab.bar, id: \.self) { tab in
                    Button {
                        model.tab = tab
                        if tab == .senses {
                            model.cityDraft = pet.state.senses.city
                            actions.focusTyping()
                        }
                    } label: {
                        Text(tab.rawValue)
                            .font(pixelFont(9))
                            .foregroundStyle(menuInk.opacity(model.tab == tab ? 1 : 0.55))
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .background(Rectangle().fill(model.tab == tab ? paper : colors.light.opacity(0.6)))
                            .overlay(alignment: .trailing) { Rectangle().fill(menuInk).frame(width: 2) }
                            .overlay(alignment: .bottom) { Rectangle().fill(menuInk).frame(height: model.tab == tab ? 0 : 2) }
                    }
                    .buttonStyle(.plain)
                }
            }

            Group {
                switch model.tab {
                case .home: home
                case .snacks: snacks
                case .fits: fits
                case .tricks: tricks
                case .badges: badges
                case .senses: senses
                }
            }
            .padding(12)
            .frame(width: 280, height: Self.bodyHeight, alignment: .top)
        }
        .frame(width: 280)
        .background(Rectangle().fill(paper))
        .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 3))
        .background(Rectangle().fill(menuInk.opacity(0.35)).offset(x: 5, y: 5))
        .padding(.trailing, 6)
        .padding(.bottom, 6)
    }

    // MARK: HOME

    private var home: some View {
        let s = pet.state
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(pet.stage.uppercased())
                Spacer()
                Text(pet.dominantTrait?.title.uppercased() ?? "🌱 ???")
            }
            .font(pixelFont(10))
            .foregroundStyle(menuInk.opacity(0.8))

            statRow("FOOD", value: s.fullness, color: Color(red: 1, green: 0.55, blue: 0.3))
            statRow("JOY ", value: s.happiness, color: Color(red: 1, green: 0.4, blue: 0.6))
            statRow("XP  ", value: xpProgress, color: Color(red: 0.4, green: 0.75, blue: 1))

            Text(statusLine)
                .font(pixelFont(10))
                .foregroundStyle(menuInk.opacity(0.7))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 9) {
                HStack(spacing: 8) {
                    iconButton("FEED", Icons.apple, Color(red: 1, green: 0.85, blue: 0.6)) { model.tab = .snacks }
                    iconButton("PET", Icons.heart, Color(red: 1, green: 0.8, blue: 0.88), actions.pet)
                }
                HStack(spacing: 8) {
                    iconButton(pet.penned ? "UNPEN" : "PEN", Icons.fence, Color(red: 0.95, green: 0.82, blue: 0.62), actions.togglePen)
                    iconButton("NAME", Icons.pencil, Color(red: 0.85, green: 0.9, blue: 1), actions.startRename)
                }
                HStack(spacing: 8) {
                    iconButton("ROOM", Icons.sofa, Color(red: 1, green: 0.88, blue: 0.95), actions.openRoom)
                    iconButton("HERE", Icons.home, Color(red: 0.8, green: 0.95, blue: 0.82), actions.bringHere)
                }
                HStack(spacing: 8) {
                    iconButton("NOTCH", Icons.notch, Color(red: 1, green: 0.95, blue: 0.7), actions.notch)
                    iconButton("QUIT", Icons.power, Color(red: 0.88, green: 0.88, blue: 0.9), actions.quit)
                }
                if !pet.canSeeTrash {
                    iconButton("TRASH SNACKS", Icons.trash, Color(red: 0.92, green: 0.92, blue: 0.95), actions.trashAccess)
                }
            }
            .padding(.top, 2)
        }
    }

    // MARK: SNACKS (feeding without files)

    static let snackList: [(String, String)] = [
        ("🍕", "PIZZA"), ("🍔", "BURGER"), ("🍟", "FRIES"), ("🌮", "TACO"),
        ("🍣", "SUSHI"), ("🍜", "RAMEN"), ("🍩", "DONUT"), ("🍪", "COOKIE"),
        ("🍰", "CAKE"), ("🍦", "ICE CREAM"), ("🍎", "APPLE"), ("🍓", "BERRY"),
        ("🥕", "CARROT"), ("🥦", "BROCCOLI"), ("🌶", "CHILI"), ("☕", "COFFEE"),
    ]

    private var snacks: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("◀ BACK") { model.tab = .home }
                    .buttonStyle(.plain)
                    .font(pixelFont(10))
                    .foregroundStyle(menuInk)
                Spacer()
                Text("SNACK TIME").font(pixelFont(12)).foregroundStyle(menuInk)
            }
            HStack(spacing: 8) {
                Text("FOOD").font(pixelFont(11)).foregroundStyle(menuInk)
                PixelBar(value: pet.state.fullness, color: Color(red: 1, green: 0.55, blue: 0.3))
            }
            let list = Self.snackList
            VStack(spacing: 6) {
                ForEach(0..<(list.count / 4), id: \.self) { r in
                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { c in
                            let (emoji, name) = list[r * 4 + c]
                            Button { actions.snack(emoji) } label: {
                                VStack(spacing: 1) {
                                    Text(emoji).font(.system(size: 20))
                                    Text(name).font(pixelFont(6.5)).foregroundStyle(menuInk).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Rectangle().fill(emoji == "🍕" ? Color(red: 1, green: 0.9, blue: 0.7) : .white))
                                .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 2))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            iconButton("FEED A FILE", Icons.apple, Color(red: 0.92, green: 0.92, blue: 0.95), actions.feed)
        }
    }

    // MARK: FITS (outfits)

    private var fits: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CLOSET").font(pixelFont(12)).foregroundStyle(menuInk)
            Text("new outfits unlock as i level up").font(pixelFont(9)).foregroundStyle(menuInk.opacity(0.55))
            let all: [Outfit?] = [nil] + Outfit.allCases.map { Optional($0) }
            let rows = stride(from: 0, to: all.count, by: 2).map { Array(all[$0..<min($0 + 2, all.count)]) }
            ForEach(0..<rows.count, id: \.self) { i in
                HStack(spacing: 8) {
                    ForEach(0..<rows[i].count, id: \.self) { j in
                        outfitButton(rows[i][j])
                    }
                    if rows[i].count == 1 { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                }
            }
        }
    }

    private func outfitButton(_ outfit: Outfit?) -> some View {
        let locked = (outfit?.unlockLevel ?? 0) > pet.level
        let wearing = pet.state.outfit == outfit
        let title = outfit?.title ?? "NONE"
        return Button {
            if !locked { actions.outfit(outfit) }
        } label: {
            Text(locked ? "🔒 LV\(outfit!.unlockLevel)" : (wearing ? "✓ \(title)" : title))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .buttonStyle(PixelButtonStyle(color: locked ? Color(white: 0.85) : (wearing ? Color(red: 0.75, green: 0.95, blue: 0.75) : Color(red: 1, green: 0.92, blue: 0.75))))
        .opacity(locked ? 0.7 : 1)
    }

    // MARK: TRICKS

    private var tricks: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("TRICKS").font(pixelFont(12)).foregroundStyle(menuInk)
            Text("i learn new tricks as i level up!").font(pixelFont(9)).foregroundStyle(menuInk.opacity(0.55))
            let all = Trick.allCases
            ForEach(0..<(all.count / 2), id: \.self) { i in
                HStack(spacing: 8) {
                    trickButton(all[i * 2])
                    trickButton(all[i * 2 + 1])
                }
            }
            Text("tricks done: \(Int(pet.state.counters["tricks"] ?? 0))")
                .font(pixelFont(9))
                .foregroundStyle(menuInk.opacity(0.55))
                .padding(.top, 4)
        }
    }

    private func trickButton(_ trick: Trick) -> some View {
        let locked = trick.unlockLevel > pet.level
        return Button {
            if !locked { actions.trick(trick) }
        } label: {
            Text(locked ? "🔒 LV\(trick.unlockLevel)" : trick.title)
        }
        .buttonStyle(PixelButtonStyle(color: locked ? Color(white: 0.85) : Color(red: 0.85, green: 0.92, blue: 1)))
        .opacity(locked ? 0.7 : 1)
    }

    // MARK: BADGES

    private var badges: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("BADGES \(pet.state.badges.count)/\(Badge.allCases.count)").font(pixelFont(12)).foregroundStyle(menuInk)
            let grid = Group {
                let all = Badge.allCases
                let rows = stride(from: 0, to: all.count, by: 3).map { Array(all[$0..<min($0 + 3, all.count)]) }
                VStack(spacing: 6) {
                    ForEach(0..<rows.count, id: \.self) { i in
                        HStack(spacing: 6) {
                            ForEach(rows[i], id: \.self) { badgeTile($0) }
                            ForEach(0..<(3 - rows[i].count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                        }
                    }
                }
                .padding(.trailing, 4)
            }
            if Self.scrollBadges { ScrollView { grid } } else { grid }
        }
    }

    private func badgeTile(_ badge: Badge) -> some View {
        let got = pet.state.badges.contains(badge)
        return VStack(spacing: 2) {
            Text(badge.icon)
                .font(.system(size: 20))
                .grayscale(got ? 0 : 1)
                .opacity(got ? 1 : 0.3)
            Text(got ? badge.title : badge.how)
                .font(pixelFont(7.5))
                .foregroundStyle(menuInk.opacity(got ? 1 : 0.5))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .background(Rectangle().fill(got ? Color(red: 1, green: 0.93, blue: 0.7) : Color.white))
        .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 2))
    }

    // MARK: SENSES

    private var senses: some View {
        let s = pet.state.senses
        return VStack(alignment: .leading, spacing: 9) {
            Text("SENSES").font(pixelFont(12)).foregroundStyle(menuInk)
            toggleRow("MIC", "cover ears when it's loud", s.mic) { var n = s; n.mic.toggle(); actions.senses(n) }
            toggleRow("SCREENSHOTS", "pose for screenshots", s.screenshots) { var n = s; n.screenshots.toggle(); actions.senses(n) }
            toggleRow("NOTIFICATIONS", "jump at banners (beta)", s.notifications) { var n = s; n.notifications.toggle(); actions.senses(n) }
            toggleRow("WEATHER", "dress for your city's weather", s.weather) { var n = s; n.weather.toggle(); actions.senses(n) }
            if s.weather {
                HStack(spacing: 6) {
                    TextField("city", text: $model.cityDraft)
                        .textFieldStyle(.plain)
                        .font(pixelFont(11))
                        .foregroundStyle(menuInk)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(Rectangle().fill(.white))
                        .overlay(Rectangle().strokeBorder(menuInk, lineWidth: 2))
                        .onSubmit { var n = s; n.city = model.cityDraft; actions.senses(n) }
                    Button("SET") { var n = s; n.city = model.cityDraft; actions.senses(n) }
                        .buttonStyle(PixelButtonStyle(color: Color(red: 0.85, green: 0.92, blue: 1)))
                        .frame(width: 54)
                }
                .padding(.leading, 22)
            }
            toggleRow("FRIENDS", "visit Blips on your Wi-Fi", s.friends) { var n = s; n.friends.toggle(); actions.senses(n) }
            if s.friends {
                VStack(alignment: .leading, spacing: 5) {
                    if friends.nearby.isEmpty {
                        Text("looking for friends nearby…").font(pixelFont(9)).foregroundStyle(menuInk.opacity(0.55))
                    }
                    ForEach(friends.nearby.prefix(3)) { friend in
                        HStack {
                            Text(friend.display.uppercased()).font(pixelFont(9)).foregroundStyle(menuInk).lineLimit(1)
                            Spacer(minLength: 4)
                            Button("VISIT") { actions.visit(friend) }
                                .buttonStyle(PixelButtonStyle(color: Color(red: 0.8, green: 0.95, blue: 0.82)))
                                .frame(width: 62)
                        }
                    }
                }
                .padding(.leading, 22)
            }
        }
    }

    private func toggleRow(_ title: String, _ detail: String, _ on: Bool, _ toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            HStack(alignment: .top, spacing: 8) {
                ZStack {
                    Rectangle().fill(on ? Color(red: 0.45, green: 0.85, blue: 0.5) : .white)
                    Rectangle().strokeBorder(menuInk, lineWidth: 2)
                    if on { Text("✓").font(pixelFont(10)).foregroundStyle(menuInk) }
                }
                .frame(width: 16, height: 16)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(pixelFont(10)).foregroundStyle(menuInk)
                    Text(detail).font(pixelFont(8)).foregroundStyle(menuInk.opacity(0.55))
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Helpers

    private var xpProgress: Double {
        // Progress from this level to the next: level = 1 + sqrt(xp / 15)
        let lv = Double(pet.level)
        let lo = pow(lv - 1, 2) * 15, hi = pow(lv, 2) * 15
        return max(0, min(100, (pet.state.xp - lo) / (hi - lo) * 100))
    }

    private var statusLine: String {
        var parts = ["ATE \(pet.state.filesEaten)"]
        if pet.isSleeping { parts.append("💤 SLEEPING") }
        else if let d = pet.doing { parts.append("NOW: \(d.rawValue.uppercased())") }
        if pet.musicPlaying { parts.append("🎧") }
        if let w = pet.weather { parts.append(["rain": "☔", "snow": "❄️", "sunny": "😎", "cold": "🧣"][w.rawValue] ?? "") }
        return parts.joined(separator: " · ")
    }

    private func statRow(_ label: String, value: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(label).font(pixelFont(11)).foregroundStyle(menuInk)
            PixelBar(value: value, color: color)
        }
    }

    private func iconButton(_ title: String, _ icon: [String], _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                PixelIcon(rows: icon, colors: Icons.k, px: 2)
                Text(title)
            }
        }
        .buttonStyle(PixelButtonStyle(color: color))
    }
}

// MARK: - The menu's window, floating above Blip's head

@MainActor
final class MenuController {
    private(set) var panel: PetPanel?
    let model = MenuModel()
    private var monitors: [Any] = []

    var isOpen: Bool { panel != nil }

    func open(above blip: NSWindow, pet: Pet, friends: FriendsController, actions: MenuActions) {
        guard panel == nil else { return }
        model.renaming = false
        model.tab = .home
        let host = NSHostingView(rootView: PetMenuView(pet: pet, model: model, friends: friends, actions: actions))
        let size = host.fittingSize

        // Just above the top of Blip's head (and its hat)
        let headTop = blip.frame.minY + CGFloat(Grid.rows - Grid.bodyRow + 9) * pet.pixelSize
        let screen = blip.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero
        let x = min(max(blip.frame.midX - size.width / 2, screen.minX + 4), screen.maxX - size.width - 4)
        let y = min(max(headTop, screen.minY), screen.maxY - size.height)

        let p = PetPanel(contentRect: NSRect(origin: NSPoint(x: x, y: y), size: size),
                         styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        p.hidesOnDeactivate = false
        host.frame = NSRect(origin: .zero, size: size)
        p.contentView = host
        panel = p

        p.alphaValue = 0
        p.orderFrontRegardless()
        blip.addChildWindow(p, ordered: .above)   // follows Blip around
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            p.animator().alphaValue = 1
        }

        // Close when you click anywhere else, or press Escape
        if let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { _ in
            MainActor.assumeIsolated { actions.close() }
        }) { monitors.append(m) }
        if let m = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { event in
            if event.keyCode == 53 {
                MainActor.assumeIsolated { actions.close() }
                return nil
            }
            return event
        }) { monitors.append(m) }
    }

    /// Typing a new name needs keyboard focus.
    func focusForTyping() {
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKey()
    }

    func close() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors = []
        guard let p = panel else { return }
        p.parent?.removeChildWindow(p)
        p.orderOut(nil)
        panel = nil
        model.renaming = false
    }
}
