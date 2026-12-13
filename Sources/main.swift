import AppKit
import SwiftUI

final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let pet = Pet()
    let mover = WindowMover()
    lazy var press = PressTracker(pet: pet, mover: mover)
    let pen = PenController()
    lazy var physics = Physics(pet: pet, mover: mover)
    lazy var senses = SensesController(pet: pet)
    let room = RoomController()
    let friends = FriendsController()
    private var visitors: [VisitorController] = []
    var panel: PetPanel!
    let menu = MenuController()
    lazy var notch = NotchLink(pet: pet, mover: mover)
    var timers: [Timer] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = NSSize(width: 240, height: 300)
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let origin = NSPoint(x: screen.maxX - size.width - 60, y: screen.minY)

        panel = PetPanel(contentRect: NSRect(origin: origin, size: size),
                         styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true

        let host = NSHostingView(rootView: PetView(pet: pet, mover: mover, press: press))
        host.frame = NSRect(origin: .zero, size: size)
        panel.contentView = host
        mover.window = panel
        panel.orderFrontRegardless()

        press.onDoubleTap = { [weak self] in self?.toggleMenu() }
        physics.window = panel
        mover.onGrab = { [weak self] in self?.physics.grabbed() }
        mover.onRelease = { [weak self] v in self?.physics.released(velocity: v) }
        pet.onTogglePen = { [weak self] in self?.togglePen() }
        mover.onShake = { [weak self] in self?.pet.getDizzy() }
        if UserDefaults.standard.bool(forKey: "blip.penned") { togglePen(quiet: true) }
        friends.onVisitor = { [weak self] info in self?.welcome(info) }
        applySenses()

        // Brimly's notch: Blip can live up there
        notch.onComeBack = { [weak self] in self?.comeDownFromNotch(tellBrimly: false) }
        notch.onBrimlyStarted = { [weak self] in
            guard let self, !self.pet.inNotch, UserDefaults.standard.bool(forKey: "blip.inNotch") else { return }
            self.goUpToNotch(quiet: true)
        }
        if UserDefaults.standard.bool(forKey: "blip.inNotch") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.goUpToNotch(quiet: true) }
        }

        timers.append(Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pet.slowTick() }
        })
        timers.append(Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.pet.fastTick()
                self.visitors.forEach { $0.tick() }
                if self.pet.penned { self.pen.playTick(blip: self.panel, pet: self.pet) }
            }
        })
        timers.append(Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.senses.tick() }
        })
        timers.append(Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.frame() }
        })
        pet.fastTick()

        if !UserDefaults.standard.bool(forKey: "blip.menuHint") {
            UserDefaults.standard.set(true, forKey: "blip.menuHint")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                self?.pet.say("psst! double-tap me for my menu ✨", for: 6)
            }
        }
    }

    /// Opening Blip.app again while it's running brings Blip back (handy if it wandered off).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if pet.inNotch { comeDownFromNotch(tellBrimly: true); return false }
        bringHere()
        if !menu.isOpen { openMenu() }
        return false
    }

    /// Runs 60 times a second: physics, walking, and the pen's toys.
    private func frame() {
        guard !pet.inNotch else { return }
        physics.tick(dt: 1.0 / 60.0)
        if pet.penned { pen.updateToys(dt: 1.0 / 60.0, blip: panel, pet: pet) }
        visitors.forEach { $0.frame() }
    }

    // MARK: Brimly's notch

    /// Blip moves up into Brimly's notch and lives there as a live activity.
    private func goUpToNotch(quiet: Bool) {
        guard !pet.inNotch, !pet.away else { return }
        notch.knock { [weak self] ok in
            guard let self else { return }
            guard ok else {
                UserDefaults.standard.set(false, forKey: "blip.inNotch")
                if !quiet { self.pet.say("i need Brimly open to go up there 🥺", for: 4) }
                return
            }
            if self.pet.penned { self.togglePen(quiet: true) }
            self.pet.stopWalking()
            self.physics.grabbed()
            UserDefaults.standard.set(true, forKey: "blip.inNotch")
            let moveIn = {
                self.pet.inNotch = true
                self.panel.orderOut(nil)
                self.notch.startStreaming()
            }
            if quiet {
                moveIn()
            } else {
                self.pet.say("to the notch!! 🚀", for: 1.2)
                // A big jump up, then he's gone
                self.physics.released(velocity: CGVector(dx: 0, dy: 2400))
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { moveIn() }
            }
        }
    }

    /// Back down to the desktop: he drops out of the notch and lands on the floor.
    private func comeDownFromNotch(tellBrimly: Bool) {
        guard pet.inNotch else { return }
        notch.stopStreaming(tellBrimly: tellBrimly)
        pet.inNotch = false
        UserDefaults.standard.set(false, forKey: "blip.inNotch")
        let screen = NSScreen.screens.first?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let visible = NSScreen.screens.first?.visibleFrame ?? screen
        panel.setFrameOrigin(NSPoint(x: screen.midX - panel.frame.width / 2,
                                     y: visible.maxY - panel.frame.height + 4 * pet.pixelSize))
        panel.orderFrontRegardless()
        physics.released(velocity: CGVector(dx: CGFloat.random(in: -150...150), dy: 0))
        pet.say(["wheee! i'm back 👋", "the notch was cozy!", "hi again!! 💛"].randomElement()!, for: 2.5)
    }

    // MARK: Playpen

    func togglePen(quiet: Bool = false) {
        if pen.isShown {
            pen.hide(blip: panel)
            mover.constrain = nil
            physics.penClamp = nil
            pet.penned = false
            if !quiet { pet.say(["freedom!! 🎉", "i'm free!!", "bye bye pen 👋"].randomElement()!) }
        } else {
            pet.stopWalking()
            pen.show(around: panel, pet: pet)
            mover.constrain = { [weak self] origin in
                guard let self else { return origin }
                return self.pen.clamp(origin, blipSize: self.panel.frame.size, pet: self.pet)
            }
            physics.grabbed()
            physics.penClamp = { [weak self] origin in
                guard let self else { return origin }
                return self.pen.clamp(origin, blipSize: self.panel.frame.size, pet: self.pet)
            }
            pet.penned = true
            if !quiet { pet.say(["hey! a playpen?? 🥺", "my own little house!! 🏠", "ooh cozy"].randomElement()!) }
        }
        UserDefaults.standard.set(pet.penned, forKey: "blip.penned")
    }

    // MARK: Blip's own menu (double-tap)

    private func toggleMenu() {
        if menu.isOpen { closeMenu() } else { openMenu() }
    }

    private func openMenu() {
        pet.stopWalking()
        pet.menuOpen = true
        menu.open(above: panel, pet: pet, friends: friends, actions: MenuActions(
            feed: { [weak self] in self?.closeMenu(); self?.feedFiles() },
            snack: { [weak self] food in self?.pet.treat(text: food) },
            pet: { [weak self] in self?.pet.petMe() },
            togglePen: { [weak self] in self?.closeMenu(); self?.togglePen() },
            rename: { [weak self] name in self?.finishRename(name) },
            startRename: { [weak self] in
                guard let self else { return }
                self.menu.model.draft = self.pet.state.name
                self.menu.model.renaming = true
                self.menu.focusForTyping()
            },
            bringHere: { [weak self] in self?.closeMenu(); self?.bringHere() },
            notch: { [weak self] in self?.closeMenu(); self?.goUpToNotch(quiet: false) },
            openRoom: { [weak self] in
                guard let self else { return }
                self.closeMenu()
                self.room.open(pet: self.pet)
            },
            trashAccess: { [weak self] in self?.closeMenu(); self?.openFullDiskAccess() },
            trick: { [weak self] trick in self?.closeMenu(); self?.pet.perform(trick) },
            outfit: { [weak self] outfit in self?.pet.setOutfit(outfit) },
            senses: { [weak self] new in
                guard let self else { return }
                self.pet.state.senses = new
                self.applySenses()
            },
            visit: { [weak self] friend in self?.sendVisit(friend) },
            focusTyping: { [weak self] in self?.menu.focusForTyping() },
            quit: { NSApp.terminate(nil) },
            close: { [weak self] in self?.closeMenu() }
        ))
    }

    // MARK: Senses and friends

    private func applySenses() {
        let wantFriends = pet.state.senses.friends
        if wantFriends && !friends.running { friends.start(pet: pet) }
        if !wantFriends && friends.running { friends.stop() }
    }

    /// Your Blip goes to a friend's screen for a minute.
    private func sendVisit(_ friend: FriendsController.Friend) {
        guard !pet.away, !pet.inNotch else { return }
        closeMenu()
        let who = friend.display.components(separatedBy: " on ").first ?? friend.display
        pet.say("packing my bags... 🧳", for: 2)
        friends.visit(friend, as: pet.visitorInfo) { [weak self] ok in
            guard let self else { return }
            guard ok else { self.pet.say("i couldn't reach their Mac 😢", for: 3); return }
            self.pet.say("bye! visiting \(who) 👋", for: 1.5)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.pet.away = true
                self.pet.stopWalking()
                self.panel.orderOut(nil)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 62) {
                self.panel.orderFrontRegardless()
                self.pet.away = false
                self.pet.state.coins += 10
                self.pet.unlock(.traveler)
                self.pet.say("i'm back!! \(who) says hi 💖", for: 4)
            }
        }
    }

    /// A friend's Blip arrives for a minute.
    private func welcome(_ info: VisitorInfo) {
        guard visitors.count < 3 else { return }
        let v = VisitorController(info: info, near: panel)
        visitors.append(v)
        pet.say("a friend!! hi \(info.name) 🥹", for: 3)
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
            v.leave { self?.visitors.removeAll { $0 === v } }
        }
    }

    private func closeMenu() {
        menu.close()
        pet.menuOpen = false
    }

    private func feedFiles() {
        NSApp.activate(ignoringOtherApps: true)
        let open = NSOpenPanel()
        open.allowsMultipleSelection = true
        open.canChooseDirectories = false
        open.message = "Pick files for \(pet.state.name) to eat. They go to the Trash, so you can still get them back."
        open.prompt = "Feed"
        if open.runModal() == .OK {
            for url in open.urls { pet.feed(url: url) }
        }
    }

    private func bringHere() {
        guard let screen = NSScreen.main?.visibleFrame else { return }
        if let penPanel = pen.panel {
            // Move the whole pen; Blip rides along inside
            penPanel.setFrameOrigin(NSPoint(x: screen.midX - penPanel.frame.width / 2, y: screen.minY))
        } else {
            panel.setFrameOrigin(NSPoint(x: screen.midX - panel.frame.width / 2, y: screen.minY))
        }
        pet.say("hi!! 👋", for: 2)
    }

    private func finishRename(_ raw: String) {
        let name = raw.trimmingCharacters(in: .whitespaces)
        menu.model.renaming = false
        guard !name.isEmpty, name != pet.state.name else { return }
        pet.state.name = String(name.prefix(16))
        pet.say("i'm \(pet.state.name)!! ✨")
    }

    private func openFullDiskAccess() {
        let alert = NSAlert()
        alert.messageText = "Let \(pet.state.name) eat from the Trash"
        alert.informativeText = "macOS keeps the Trash private. To let \(pet.state.name) snack on everything you delete, turn on Blip in Privacy & Security → Full Disk Access, then reopen Blip.\n\nYou don't need this: you can always drag files onto \(pet.state.name) to feed it."
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Not Now")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
