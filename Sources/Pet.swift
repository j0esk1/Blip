import AppKit
import Combine
import IOKit.ps

// MARK: - What you're doing right now (decides the prop Blip holds)

enum Doing: String {
    case music, gaming, coding, art, chatting, calling, watching, writing

    var reaction: String {
        switch self {
        case .music: return "ooh i love this song 🎧"
        case .gaming: return "what are we playing?? 🎮"
        case .coding: return "time to code! 💻"
        case .art: return "let's make art 🎨"
        case .chatting: return "who's that? 📱"
        case .calling: return "hiii 👋"
        case .watching: return "popcorn time 🍿"
        case .writing: return "dear diary... ✏️"
        }
    }

    // Checked in this order, so Roblox Studio counts as coding, not gaming.
    private static let keywords: [(Doing, [String])] = [
        (.coding, ["robloxstudio", "com.apple.dt.xcode", "vscode", "cursor", "com.apple.terminal", "iterm", "replit", "opencode", "devin", "anthropic", "jetbrains", "ghostty", "dev.warp", "dev.zed", "sublime", "github"]),
        (.calling, ["facetime", "zoom", "teams", "com.apple.mobilephone"]),
        (.gaming, ["steam", "roblox", "minecraft", "curseforge", "crossyroad", "cookierun", "xbox", "chess", "epicgames", "game", "battle.net", "riot"]),
        (.music, ["spotify", "com.apple.music", "yt music", "youtube music", "djay", "soundtrap", "radiogarden"]),
        (.watching, ["youtube", "com.apple.tv", "netflix", "vlc", "quicktime", "tiktok", "iina", "plex", "disney"]),
        (.art, ["canva", "figma", "adobe", "pixelmator", "blender", "garageband", "capcut", "imovie", "obs", "freeform", "procreate", "krita", "aseprite", "image playground", "photo booth"]),
        (.chatting, ["discord", "mobilesms", "whatsapp", "telegram", "slack", "signal", "messenger", "instagram"]),
        (.writing, ["pages", "com.apple.notes", "google docs", "goodnotes", "textedit", "word", "keep", "journal", "obsidian", "notion"]),
    ]

    static func from(bundleID: String, name: String) -> Doing? {
        let hay = (bundleID + " " + name).lowercased()
        for (doing, words) in keywords where words.contains(where: { hay.contains($0) }) {
            return doing
        }
        return nil
    }
}

// MARK: - Personality

enum Trait: String, Codable, CaseIterable {
    case nerdy, chaotic, artsy, social, chill

    var title: String {
        switch self {
        case .nerdy: return "Nerdy 🤓"
        case .chaotic: return "Chaotic 😈"
        case .artsy: return "Artsy 🎨"
        case .social: return "Social 💬"
        case .chill: return "Chill 🎧"
        }
    }

    var discovery: String {
        switch self {
        case .nerdy: return "i feel... smarter? 🤓"
        case .chaotic: return "i feel CHAOTIC 😈"
        case .artsy: return "i feel... artistic 🎨"
        case .social: return "i wanna talk to everyone!! 💬"
        case .chill: return "i feel so chill rn 🎧"
        }
    }

    var chatter: [String] {
        switch self {
        case .nerdy: return ["is that a bug?", "01101000 01101001", "have you tried turning it off and on?", "nice code (i think)", "compiling... jk"]
        case .chaotic: return ["LET'S GOOO", "one more game!!", "AAAAAAA", "i wanna break something", "speedrun time"]
        case .artsy: return ["ooh pretty colors", "needs more purple", "i'm a masterpiece", "art is food too"]
        case .social: return ["who are you texting??", "tell them i said hi", "gossip pls", "i love people"]
        case .chill: return ["vibing", "nice tunes", "just chillin", "no thoughts, just vibes"]
        }
    }

    private static let keywords: [(Trait, [String])] = [
        (.chaotic, ["steam", "roblox", "minecraft", "mojang", "epicgames", "blizzard", "riot", "chess", "game", "openemu", "itch", "battle.net", "league"]),
        (.nerdy, ["com.apple.dt.xcode", "vscode", "com.apple.terminal", "iterm", "cursor", "jetbrains", "sublime", "dev.zed", "ghostty", "dev.warp", "anthropic", "github", "playgrounds", "nova"]),
        (.artsy, ["figma", "adobe", "pixelmator", "blender", "affinity", "sketch", "garageband", "logic", "ableton", "canva", "krita", "aseprite", "procreate", "freeform"]),
        (.social, ["discord", "slack", "mobilesms", "whatsapp", "telegram", "facetime", "zoom", "teams", "signal", "messenger", "instagram"]),
        (.chill, ["spotify", "com.apple.music", "com.apple.tv", "netflix", "youtube", "safari", "chrome", "firefox", "thebrowser", "podcasts", "books", "brave"]),
    ]

    static func from(bundleID: String, name: String) -> Trait? {
        let hay = (bundleID + " " + name).lowercased()
        for (trait, words) in keywords where words.contains(where: { hay.contains($0) }) {
            return trait
        }
        return nil
    }
}

enum Mood { case eating, loved, dizzy, sleeping, hungry, lonely, content }

let evolveLevel = 10

// MARK: - The pet

@MainActor
final class Pet: ObservableObject {
    @Published var state: PetState { didSet { save() } }
    @Published var bubble: String?
    @Published var foodHovering = false { didSet { if foodHovering && !oldValue { wake(); say("gimme gimme!", for: 2) } } }
    @Published var walkDirection: Double = 0
    @Published var isSleeping = false

    // What's going on around Blip
    @Published var doing: Doing?
    @Published var musicPlaying = false
    @Published var lowBattery = false
    @Published var penned = false
    @Published var holdStart: Date?
    @Published var menuOpen = false
    var onTogglePen: (() -> Void)?

    // Newer reactions
    @Published var trick: Trick?
    private(set) var trickStart = Date.distantPast
    @Published var perched = false          // sitting on top of a window
    @Published var airborne = false         // flying after a throw / falling
    @Published var clingSide: Double?       // hugging a window's side: +1 wall on his right, -1 on his left
    @Published var climbingUp = false
    var facingOverride: Double?             // for moonwalking
    private(set) var landedAt = Date.distantPast
    private(set) var spicyUntil = Date.distantPast
    private(set) var hyperUntil = Date.distantPast
    private(set) var earsCoveredUntil = Date.distantPast
    private(set) var posingUntil = Date.distantPast
    private(set) var startledUntil = Date.distantPast
    private(set) var scratchingUntil = Date.distantPast
    private(set) var evolvingUntil = Date.distantPast
    @Published var weather: WeatherKind?
    @Published var micLevel: Double = 0     // 0...1 when the mic sense is on
    @Published var away = false             // visiting a friend
    @Published var inNotch = false          // living in Brimly's notch
    let isVisitor: Bool

    var isHyper: Bool { Date() < hyperUntil }
    var isEvolved: Bool { level >= evolveLevel && dominantTrait != nil }
    var evolvedTitle: String? {
        guard isEvolved, let t = dominantTrait else { return nil }
        switch t {
        case .nerdy: return "Wizard"
        case .chaotic: return "Dragon"
        case .chill: return "DJ"
        case .artsy: return "Painter"
        case .social: return "Pop Star"
        }
    }

    private var spotifyPlaying = false
    private var musicAppPlaying = false
    private var lastReaction = Date.distantPast
    private var wasCharging: Bool?
    private(set) var dizzyUntil = Date.distantPast

    var dancing: Bool { (musicPlaying || doing == .music) && !isSleeping }
    var wearingHeadphones: Bool { musicPlaying || doing == .music }
    var isNight: Bool {
        let h = Calendar.current.component(.hour, from: Date())
        return h >= 23 || h < 5
    }
    /// Size of one pixel on screen; grows with level.
    var pixelSize: CGFloat { CGFloat(max(4, Int((5.2 * scale).rounded()))) }

    private(set) var eatingAt = Date.distantPast
    private(set) var lovedAt = Date.distantPast
    private var walkUntil = Date.distantPast
    private var bubbleToken = 0
    private var recentPets: [Date] = []

    // Trash watching (needs Full Disk Access; drag-to-feed works without it)
    private let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
    private var lastTrash: Set<String>?
    private var ownTrashed: Set<String> = []
    private(set) var canSeeTrash = false

    private static let key = "blip.state.v1"

    init() {
        isVisitor = false
        if let d = UserDefaults.standard.data(forKey: Self.key),
           let s = try? JSONDecoder().decode(PetState.self, from: d) {
            state = s
        } else {
            state = PetState()
        }
        catchUpOnTimeAway()
        listenForMusic()
    }

    /// A friend's Blip visiting from another Mac. Never saved.
    init(visitor: VisitorInfo) {
        isVisitor = true
        var s = PetState()
        s.name = visitor.name
        s.xp = visitor.xp
        s.outfit = visitor.outfit
        s.fullness = 80
        s.happiness = 90
        if let t = visitor.trait { s.traitPoints = [t: 100] }
        state = s
    }

    var visitorInfo: VisitorInfo {
        VisitorInfo(name: state.name, trait: dominantTrait?.rawValue, xp: state.xp, outfit: state.outfit,
                    owner: Host.current().localizedName ?? "a Mac")
    }

    /// Spotify and Apple Music announce play/pause to the whole system; no permission needed.
    private func listenForMusic() {
        let center = DistributedNotificationCenter.default()
        center.addObserver(forName: Notification.Name("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main) { [weak self] n in
            let playing = (n.userInfo?["Player State"] as? String) == "Playing"
            MainActor.assumeIsolated { self?.spotifyPlaying = playing; self?.updateMusic() }
        }
        center.addObserver(forName: Notification.Name("com.apple.Music.playerInfo"), object: nil, queue: .main) { [weak self] n in
            let playing = (n.userInfo?["Player State"] as? String) == "Playing"
            MainActor.assumeIsolated { self?.musicAppPlaying = playing; self?.updateMusic() }
        }
    }

    private func updateMusic() {
        let now = spotifyPlaying || musicAppPlaying
        if now && !musicPlaying {
            wake()
            say(["ooh i love this song 🎧", "this song slaps 🎶", "dance time!! 🕺"].randomElement()!)
        } else if !now && musicPlaying {
            say("aww, music stopped", for: 2.5)
        }
        musicPlaying = now
    }

    func getDizzy() {
        guard Date() > dizzyUntil else { return }
        wake()
        unlock(.dizzy)
        dizzyUntil = Date().addingTimeInterval(3)
        say("wheeee @_@", for: 2)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            self?.say("i'm so dizzy...", for: 2.5)
        }
    }

    private func checkBattery() {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let cap = d[kIOPSCurrentCapacityKey] as? Int,
                  let maxCap = d[kIOPSMaxCapacityKey] as? Int, maxCap > 0 else { continue }
            let charging = (d[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
            let low = cap * 100 / maxCap <= 20 && !charging
            if low && !lowBattery { say("my battery's low too 😰", for: 4) }
            if let was = wasCharging, charging && !was { say("⚡ yum, electricity", for: 3) }
            lowBattery = low
            wasCharging = charging
            return
        }
    }

    private func updateDoing() {
        guard let app = NSWorkspace.shared.frontmostApplication else { return }
        let now = Doing.from(bundleID: app.bundleIdentifier ?? "", name: app.localizedName ?? "")
        guard now != doing else { return }
        doing = now
        if let now, !isSleeping, Date().timeIntervalSince(lastReaction) > 20 {
            lastReaction = Date()
            say(now.reaction, for: 3)
        }
    }

    private func save() {
        guard !isVisitor else { return }
        if let d = try? JSONEncoder().encode(state) { UserDefaults.standard.set(d, forKey: Self.key) }
    }

    // MARK: Derived

    var level: Int { 1 + Int((state.xp / 15).squareRoot()) }

    var stage: String {
        switch level {
        case 1...2: return "Baby"
        case 3...5: return "Kid"
        case 6...9: return "Teen"
        default: return evolvedTitle ?? "Grown-up"
        }
    }

    var dominantTrait: Trait? {
        let total = state.traitPoints.values.reduce(0, +)
        guard total >= 10, let best = state.traitPoints.max(by: { $0.value < $1.value }) else { return nil }
        return Trait(rawValue: best.key)
    }

    /// Body size grows with level.
    var scale: CGFloat { min(1.35, 0.75 + CGFloat(level - 1) * 0.07) }

    func mood(at now: Date) -> Mood {
        if now.timeIntervalSince(eatingAt) < 1.6 { return .eating }
        if now.timeIntervalSince(lovedAt) < 1.8 { return .loved }
        if now < dizzyUntil { return .dizzy }
        if isSleeping { return .sleeping }
        if state.fullness < 20 { return .hungry }
        if state.happiness < 20 { return .lonely }
        return .content
    }

    // MARK: Talking

    func say(_ text: String, for seconds: Double = 3.5) {
        bubbleToken += 1
        let token = bubbleToken
        bubble = text
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard let self, self.bubbleToken == token else { return }
            self.bubble = nil
        }
    }

    private func chatter() {
        guard bubble == nil, !isSleeping, Double.random(in: 0...1) < 0.35 else { return }
        let lines: [String]
        switch mood(at: Date()) {
        case .hungry: lines = ["i'm hungry...", "got any old files?", "drag me a snack 🥺", "*stomach rumbles*"]
        case .lonely: lines = ["pet me pls", "hellooo?", "notice me 🥺"]
        case _ where isNight && Double.random(in: 0...1) < 0.4:
            lines = ["it's late... sleep? 🌙", "*yawn*", "bedtime soon?"]
        case _ where penned && Double.random(in: 0...1) < 0.4:
            lines = ["cozy in here", "let me ouuut (jk)", "my little house 🏠"]
        default: lines = dominantTrait?.chatter ?? ["blep", "what's that?", "hi :)", "*wiggle*", "i'm small"]
        }
        say(lines.randomElement()!)
    }

    // MARK: Actions

    func feed(url: URL) {
        var result: NSURL?
        do {
            try FileManager.default.trashItem(at: url, resultingItemURL: &result)
            if let r = result as URL? { ownTrashed.insert(r.lastPathComponent) }
            eat(names: [url.lastPathComponent])
        } catch {
            say("i can't eat that 😣")
        }
    }

    func eat(names: [String]) {
        guard !names.isEmpty else { return }
        wake()
        let wasStuffed = state.fullness >= 100
        state.fullness = min(100, state.fullness + 8 * Double(names.count))
        state.happiness = min(100, state.happiness + 2 * Double(names.count))
        state.filesEaten += names.count
        state.coins += 5 * names.count
        eatingAt = Date()
        addXP(3 * Double(names.count))
        unlock(.firstSnack)
        if state.filesEaten >= 100 { unlock(.glutton) }
        if wasStuffed {
            say("i'm stuffed... but ok 🤤")
        } else if names.count > 1 {
            say("a feast!! \(names.count) files 😋")
        } else {
            say(Self.tasteComment(for: names[0]))
        }
    }

    func petMe() {
        wake()
        let now = Date()
        recentPets = recentPets.filter { now.timeIntervalSince($0) < 5 } + [now]
        lovedAt = now
        state.happiness = min(100, state.happiness + 6)
        addXP(0.5)
        if recentPets.count >= 6 {
            say("ok ok that's enough 😆")
        } else if Double.random(in: 0...1) < 0.5 {
            say(["hehe", "♥", "more pls", "*purrs*", "that tickles"].randomElement()!, for: 2)
        }
    }

    func wake() {
        if isSleeping {
            isSleeping = false
        }
    }

    private func addXP(_ amount: Double) {
        guard !isVisitor else { return }
        let before = level
        state.xp += amount
        if level > before {
            if level >= 5 { unlock(.level5) }
            if level >= evolveLevel && before < evolveLevel && dominantTrait != nil {
                evolvingUntil = Date().addingTimeInterval(2.5)
                say("i'm EVOLVING!! ✨✨", for: 3)
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                    guard let self else { return }
                    self.unlock(.evolved)
                    self.say("i'm a \(self.evolvedTitle ?? "legend") now!! 🌟", for: 4)
                }
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
                guard let self else { return }
                let newOutfits = Outfit.allCases.filter { $0.unlockLevel == self.level }
                let newTricks = Trick.allCases.filter { $0.unlockLevel == self.level }
                var line = "i grew!! ✨ level \(self.level)"
                if !newOutfits.isEmpty || !newTricks.isEmpty { line += " (new stuff unlocked!)" }
                self.say(line, for: 4)
            }
        }
    }

    var isEvolving: Bool { Date() < evolvingUntil }

    // MARK: Badges and coins

    func unlock(_ badge: Badge) {
        guard !isVisitor, !state.badges.contains(badge) else { return }
        state.badges.append(badge)
        state.coins += 20
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.say("🏆 badge: \(badge.title)! +20 coins", for: 4)
        }
    }

    @discardableResult
    func count(_ key: String, by amount: Double = 1) -> Double {
        state.counters[key, default: 0] += amount
        return state.counters[key]!
    }

    func setOutfit(_ outfit: Outfit?) {
        state.outfit = outfit
        if outfit != nil {
            unlock(.fashionista)
            say(["how do i look? ✨", "so fancy", "drip 💧"].randomElement()!, for: 2.5)
        }
    }

    func buy(_ item: Furniture) -> Bool {
        guard !state.furniture.contains(item), state.coins >= item.price else { return false }
        state.coins -= item.price
        state.furniture.append(item)
        unlock(.homeowner)
        if state.furniture.count == Furniture.allCases.count { unlock(.interiorDesigner) }
        return true
    }

    // MARK: Treats (emoji or text dropped on Blip; nothing gets deleted)

    func treat(text: String) {
        wake()
        let foods: [(String, String, Double)] = [
            ("🍕", "PIZZA!!! my favorite 😍", 3), ("🍔", "burger time 🍔", 1.5), ("🍟", "fries!! salty", 1),
            ("🌭", "hot dog yum", 1), ("🌮", "taco tuesday 🌮", 1.5), ("🍣", "fancy sushi", 1.5),
            ("🍜", "slurrrp 🍜", 1.5), ("🍩", "donut!!", 1), ("🍪", "cookie crumbs everywhere", 1),
            ("🍰", "cake!! is it my birthday?", 1.5), ("🎂", "a whole cake?!", 2), ("🍫", "chocolate 🤤", 1),
            ("🍬", "SUGAR RUSH", 1), ("🍭", "lollipop!", 1), ("🍦", "brain freeze 🥶", 1),
            ("🍎", "healthy crunch", 1), ("🍌", "banana!", 1), ("🍓", "strawberry 🍓", 1), ("🍉", "watermelon!", 1),
            ("🍇", "grapes", 1), ("🧀", "cheese 🧀", 1), ("🥕", "carrot. crunchy.", 1),
            ("🥦", "ew broccoli 🤢", -1), ("🌶", "SPICY 🔥🔥", 1), ("☕", "COFFEE!! i'm so awake", 1),
            ("🥤", "fizzy!", 1), ("🧃", "juice box!", 1),
        ]
        if state.fullness >= 99 {
            say(["i'm stuffed!! 😵", "no more... my tummy...", "maybe later 🫃"].randomElement()!)
            return
        }
        var reaction = "*munch* tastes like words"
        var power = 0.6
        if text.lowercased().contains(state.name.lowercased()) {
            reaction = "that's me!! 🥹"
        }
        for (emoji, line, p) in foods where text.contains(emoji) {
            reaction = line
            power = p
            if emoji == "🍕" { unlock(.pizzaLover); lovedAt = Date() }
            if emoji == "🌶" { spicyUntil = Date().addingTimeInterval(4) }
            if emoji == "☕" || emoji == "🍬" { hyperUntil = Date().addingTimeInterval(30) }
            break
        }
        eatingAt = Date()
        state.fullness = min(100, max(0, state.fullness + 5 * power))
        state.happiness = min(100, max(0, state.happiness + 5 * power))
        state.coins += 1
        addXP(1)
        say(reaction)
    }

    func treatPicture() {
        wake()
        eatingAt = Date()
        state.fullness = min(100, state.fullness + 4)
        state.coins += 1
        say(["a picture snack! crunchy 📸", "tastes like pixels", "mmm, art"].randomElement()!)
    }

    // MARK: Tricks

    func perform(_ trick: Trick) {
        guard level >= trick.unlockLevel, self.trick == nil, !away, !inNotch else {
            if level < trick.unlockLevel { say("i need level \(trick.unlockLevel) for that!", for: 2.5) }
            return
        }
        wake()
        stopWalking()
        self.trick = trick
        trickStart = Date()
        if trick == .moonwalk {
            let dir: Double = Bool.random() ? 1 : -1
            walkDirection = dir
            facingOverride = -dir
            walkUntil = Date().addingTimeInterval(trick.duration)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + trick.duration) { [weak self] in
            guard let self else { return }
            self.trick = nil
            self.facingOverride = nil
            if trick == .moonwalk { self.walkDirection = 0 }
            self.say(["ta-da! ✨", "nailed it", "*bows*", "did you see that??"].randomElement()!, for: 2.5)
            if self.count("tricks") >= 10 { self.unlock(.trickster) }
            self.state.happiness = min(100, self.state.happiness + 3)
        }
    }

    func randomTrick() {
        let open = Trick.allCases.filter { level >= $0.unlockLevel }
        if let t = open.randomElement() { perform(t) }
    }

    // MARK: Reactions from the senses and physics

    func landed(hard: Bool) {
        landedAt = Date()
        if hard { getDizzy() }
    }

    func wasThrown() {
        if count("thrown") >= 10 { unlock(.thrown) }
        say(["wheeeee!", "i'm flying!! 🕊️", "AAAAAA"].randomElement()!, for: 1.5)
    }

    var squishing: Bool { Date().timeIntervalSince(landedAt) < 0.25 }

    func coverEars() {
        guard Date() > earsCoveredUntil else { return }
        wake()
        earsCoveredUntil = Date().addingTimeInterval(2.5)
        say(["too loud!! 🙉", "my ears!!", "shhh 🤫"].randomElement()!, for: 2)
    }
    var earsCovered: Bool { Date() < earsCoveredUntil }

    func pose() {
        wake()
        posingUntil = Date().addingTimeInterval(2.5)
        say(["cheese! ✌️📸", "did you get my good side?", "*poses*"].randomElement()!, for: 2.5)
        if count("screenshots") >= 5 { unlock(.paparazzi) }
    }
    var posing: Bool { Date() < posingUntil }

    func startle() {
        wake()
        startledUntil = Date().addingTimeInterval(2.5)
        say(["ooh a notification! 👆", "you got something!", "ding ding!"].randomElement()!, for: 2.5)
    }
    var startled: Bool { Date() < startledUntil }

    func scratch() {
        scratchingUntil = Date().addingTimeInterval(2)
        say(["scritch scritch", "ahh that's the spot", "*scratches*"].randomElement()!, for: 2)
    }
    var scratching: Bool { Date() < scratchingUntil }
    var spicy: Bool { Date() < spicyUntil }

    /// Start walking in a direction for a while (used to chase the ball).
    func walk(_ direction: Double, for seconds: Double) {
        walkDirection = direction
        walkUntil = Date().addingTimeInterval(seconds)
    }

    // MARK: Ticks

    /// Every 30 seconds: get a bit hungrier, learn from the app you're using, maybe talk.
    func slowTick() {
        guard !isVisitor else { return }
        if !isSleeping && !away {
            state.coins += 1
            if state.coins >= 500 { unlock(.richie) }
        }
        if penned && count("pennedSeconds", by: 30) >= 600 { unlock(.penSurvivor) }
        if musicPlaying && count("musicSeconds", by: 30) >= 1800 { unlock(.dj) }
        let hour = Calendar.current.component(.hour, from: Date())
        if !isSleeping && hour >= 2 && hour < 5 { unlock(.nightOwl) }
        state.fullness = max(0, state.fullness - 0.2)
        state.happiness = max(0, state.happiness - 0.1)
        state.lastSeen = Date()

        if !isSleeping, let app = NSWorkspace.shared.frontmostApplication,
           let trait = Trait.from(bundleID: app.bundleIdentifier ?? "", name: app.localizedName ?? "") {
            let before = dominantTrait
            state.traitPoints[trait.rawValue, default: 0] += 1
            addXP(1)
            if let after = dominantTrait, after != before {
                say(after.discovery, for: 4.5)
                return
            }
        }
        chatter()
    }

    /// Every 2 seconds: sleep when you're away, wander, watch the Trash.
    func fastTick() {
        if isVisitor {
            if walkDirection != 0 { if Date() > walkUntil { walkDirection = 0 } }
            else if Double.random(in: 0...1) < 0.2 {
                walk(Bool.random() ? 1 : -1, for: Double.random(in: 1...3))
            }
            return
        }
        let anyInput = CGEventType(rawValue: ~0)!
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        if idle > 180, !isSleeping, !away {
            isSleeping = true
            walkDirection = 0
        } else if idle < 2, isSleeping {
            isSleeping = false
            say("*yawn* oh hi!", for: 2.5)
        }

        // Wandering
        if walkDirection != 0 {
            if Date() > walkUntil { walkDirection = 0 }
        } else if !isSleeping, !dancing, !menuOpen, trick == nil, !airborne, !away, !inNotch, clingSide == nil, mood(at: Date()) == .content, Double.random(in: 0...1) < 0.15 {
            walkDirection = Bool.random() ? 1 : -1
            walkUntil = Date().addingTimeInterval(Double.random(in: 1.5...4))
        }

        checkTrash()
        updateDoing()
        checkBattery()
    }

    func stopWalking() { walkDirection = 0 }

    private func checkTrash() {
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: trashURL.path) else {
            canSeeTrash = false
            return
        }
        canSeeTrash = true
        let now = Set(items.filter { $0 != ".DS_Store" })
        defer { lastTrash = now }
        guard let last = lastTrash else { return }
        let fresh = now.subtracting(last).subtracting(ownTrashed)
        ownTrashed.subtract(now.subtracting(last))
        if !fresh.isEmpty { eat(names: Array(fresh)) }
    }

    private func catchUpOnTimeAway() {
        let minutes = Date().timeIntervalSince(state.lastSeen) / 60
        guard minutes > 1 else { return }
        state.fullness = max(0, state.fullness - minutes * 0.4)
        state.happiness = max(0, state.happiness - minutes * 0.2)
        state.lastSeen = Date()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { return }
            if self.state.fullness <= 0 {
                self.say("you're back!! i'm SO hungry 🥺", for: 5)
            } else if minutes > 60 {
                self.say("you're back!! i missed you", for: 4)
            } else {
                self.say("hi again :)", for: 2.5)
            }
        }
    }

    static func tasteComment(for name: String) -> String {
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "png", "jpg", "jpeg", "heic", "gif", "webp": return "crunchy pixels 😋"
        case "pdf", "doc", "docx", "txt", "pages", "md": return "papery... nom"
        case "zip", "rar", "7z", "gz": return "chewy!! 🤤"
        case "mp3", "wav", "m4a", "aac": return "tastes like music 🎵"
        case "mov", "mp4", "mkv": return "a whole movie?? yum"
        case "swift", "py", "js", "ts", "lua", "c", "cpp", "rs", "java": return "spicy code 🌶️"
        case "dmg", "pkg", "iso": return "BIG snack 😳"
        case "app": return "an app?! crunchy"
        case "": return "mystery flavor 🤔"
        default:
            let short = name.count > 16 ? String(name.prefix(14)) + "…" : name
            return "mmm, \(short)"
        }
    }
}
