import AppKit
import AVFoundation

/// Things Blip can notice about your Mac. Each one is off until you switch it on in the SENSES tab.
@MainActor
final class SensesController {
    private let pet: Pet

    // Mic
    private var engine: AVAudioEngine?
    private var loudSince: Date?

    // Screenshots
    private var knownShots: Set<String>?

    // Notifications
    private var bannerCount = 0

    // Weather
    private var lastWeatherFetch = Date.distantPast
    private var weatherCity = ""

    init(pet: Pet) {
        self.pet = pet
    }

    private var senses: Senses { pet.state.senses }

    /// Called every second.
    func tick() {
        guard !pet.isVisitor else { return }
        syncMic()
        if senses.screenshots { checkScreenshots() } else { knownShots = nil }
        if senses.notifications { checkNotifications() }
        syncWeather()
    }

    // MARK: Mic: covers ears when it's loud, dances harder to loud music

    private func syncMic() {
        if senses.mic && engine == nil { startMic() }
        if !senses.mic && engine != nil { stopMic() }
    }

    private func startMic() {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .notDetermined:
            pet.state.senses.mic = false   // flips back on once you allow it
            AVCaptureDevice.requestAccess(for: .audio) { ok in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        if ok { self.pet.state.senses.mic = true } else { self.pet.say("ok, no mic for me", for: 2.5) }
                    }
                }
            }
            return
        case .denied, .restricted:
            pet.state.senses.mic = false
            pet.say("i can't hear! (mic is blocked in System Settings)", for: 4)
            return
        default:
            break
        }
        let e = AVAudioEngine()
        let input = e.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0 else { pet.state.senses.mic = false; return }
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            guard let ch = buffer.floatChannelData?[0] else { return }
            let n = Int(buffer.frameLength)
            var sum: Float = 0
            for i in 0..<n { sum += ch[i] * ch[i] }
            let rms = (sum / Float(max(n, 1))).squareRoot()
            let db = 20 * log10(max(rms, 1e-7))
            let level = Double(max(0, min(1, (db + 60) / 50)))   // -60 dB → 0, -10 dB → 1
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self.heard(level) }
            }
        }
        do {
            try e.start()
            engine = e
            pet.say("i can hear you now 👂", for: 2.5)
        } catch {
            input.removeTap(onBus: 0)
            pet.state.senses.mic = false
        }
    }

    private func stopMic() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        pet.micLevel = 0
    }

    private func heard(_ level: Double) {
        pet.micLevel = pet.micLevel * 0.7 + level * 0.3
        if level > 0.85 {
            if loudSince == nil { loudSince = Date() }
            if let s = loudSince, Date().timeIntervalSince(s) > 0.4, !pet.dancing {
                pet.coverEars()
                loudSince = nil
            }
        } else {
            loudSince = nil
        }
    }

    // MARK: Screenshots: strikes a pose

    private func checkScreenshots() {
        let folder: URL = {
            if let loc = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location"), !loc.isEmpty {
                return URL(fileURLWithPath: (loc as NSString).expandingTildeInPath)
            }
            return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        }()
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return }
        let shots = Set(names.filter { $0.hasPrefix("Screenshot") || $0.hasPrefix("Screen Shot") || $0.hasPrefix("Screen Recording") })
        defer { knownShots = shots }
        guard let known = knownShots else { return }
        if !shots.subtracting(known).isEmpty { pet.pose() }
    }

    // MARK: Notifications: jumps and points (works by spotting the banner window appear)

    private func checkNotifications() {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return }
        let banners = list.filter { info in
            let owner = (info[kCGWindowOwnerName as String] as? String ?? "").lowercased().replacingOccurrences(of: " ", with: "")
            guard owner == "notificationcenter",
                  let b = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let w = b["Width"], let h = b["Height"] else { return false }
            return w >= 200 && w <= 700 && h >= 40 && h <= 400
        }.count
        if banners > bannerCount { pet.startle() }
        bannerCount = banners
    }

    // MARK: Weather: dresses for the weather in your city (uses Open-Meteo, no account needed)

    private func syncWeather() {
        guard senses.weather else {
            if pet.weather != nil { pet.weather = nil }
            return
        }
        let city = senses.city.trimmingCharacters(in: .whitespaces)
        guard !city.isEmpty else { return }
        guard city != weatherCity || Date().timeIntervalSince(lastWeatherFetch) > 30 * 60 else { return }
        weatherCity = city
        lastWeatherFetch = Date()
        Task { await fetchWeather(city: city) }
    }

    private func fetchWeather(city: String) async {
        do {
            var geo = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
            geo.queryItems = [URLQueryItem(name: "name", value: city), URLQueryItem(name: "count", value: "1")]
            let (gd, _) = try await URLSession.shared.data(from: geo.url!)
            guard let gj = try JSONSerialization.jsonObject(with: gd) as? [String: Any],
                  let first = (gj["results"] as? [[String: Any]])?.first,
                  let lat = first["latitude"] as? Double, let lon = first["longitude"] as? Double else {
                pet.say("hmm, i can't find \(city) on my map", for: 3)
                return
            }
            var fc = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
            fc.queryItems = [
                URLQueryItem(name: "latitude", value: String(format: "%.2f", lat)),
                URLQueryItem(name: "longitude", value: String(format: "%.2f", lon)),
                URLQueryItem(name: "current", value: "temperature_2m,weather_code,is_day"),
            ]
            let (wd, _) = try await URLSession.shared.data(from: fc.url!)
            guard let wj = try JSONSerialization.jsonObject(with: wd) as? [String: Any],
                  let cur = wj["current"] as? [String: Any],
                  let temp = cur["temperature_2m"] as? Double,
                  let code = cur["weather_code"] as? Int else { return }
            let isDay = (cur["is_day"] as? Int ?? 1) == 1
            let kind: WeatherKind?
            switch code {
            case 51...67, 80...82, 95...99: kind = .rain
            case 71...77, 85...86: kind = .snow
            case 0...1 where isDay && temp >= 16: kind = .sunny
            default: kind = temp < 8 ? .cold : nil
            }
            if kind != pet.weather {
                pet.weather = kind
                switch kind {
                case .rain: pet.say("it's raining in \(city)! raincoat on ☔", for: 3.5)
                case .snow: pet.say("SNOW in \(city)!! ❄️", for: 3.5)
                case .sunny: pet.say("sunny in \(city) 😎", for: 3.5)
                case .cold: pet.say("brr, \(Int(temp))° in \(city) 🧣", for: 3.5)
                case nil: pet.say("\(Int(temp))° in \(city), nice", for: 3)
                }
            }
        } catch {
            // Offline: try again later
        }
    }
}
