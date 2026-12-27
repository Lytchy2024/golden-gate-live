import Cocoa
import AVFoundation
import CoreGraphics
import QuartzCore
import ServiceManagement

struct GoldenGateScene {
    let key: String
    let id: String
    let titleDE: String
    let titleEN: String
    let remoteURL: String

    var isGerman: Bool {
        Locale.preferredLanguages.first?.hasPrefix("de") ?? false
    }

    var localizedTitle: String {
        isGerman ? titleDE : titleEN
    }

    var localSystemPath: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/com.apple.wallpaper/aerials/videos/\(id).mov")
    }

    var localAppCachePath: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/GoldenGateLive/\(id).mov")
    }

    var existingFileURL: URL? {
        if FileManager.default.fileExists(atPath: localSystemPath.path) {
            return localSystemPath
        }
        if FileManager.default.fileExists(atPath: localAppCachePath.path) {
            return localAppCachePath
        }
        return nil
    }
}

struct SolarLocation {
    let cityName: String
    let flag: String
    let latitude: Double
    let longitude: Double
    let timeZone: TimeZone

    static func detectCurrent() -> SolarLocation {
        let tz = TimeZone.current
        let id = tz.identifier

        let known: [String: (String, String, Double, Double)] = [
            "Europe/Luxembourg": ("Luxemburg", "🇱🇺", 49.6116, 6.1319),
            "Europe/Berlin": ("Berlin", "🇩🇪", 52.5200, 13.4050),
            "Europe/Vienna": ("Wien", "🇦🇹", 48.2082, 16.3738),
            "Europe/Zurich": ("Zürich", "🇨🇭", 47.3769, 8.5417),
            "Europe/Paris": ("Paris", "🇫🇷", 48.8566, 2.3522),
            "Europe/Brussels": ("Brüssel", "🇧🇪", 50.8503, 4.3517),
            "Europe/Amsterdam": ("Amsterdam", "🇳🇱", 52.3676, 4.9041),
            "Europe/London": ("London", "🇬🇧", 51.5072, -0.1276),
            "Europe/Madrid": ("Madrid", "🇪🇸", 40.4168, -3.7038),
            "Europe/Rome": ("Rom", "🇮🇹", 41.9028, 12.4964),
            "Europe/Lisbon": ("Lissabon", "🇵🇹", 38.7223, -9.1393),
            "Europe/Warsaw": ("Warschau", "🇵🇱", 52.2297, 21.0122),
            "Europe/Stockholm": ("Stockholm", "🇸🇪", 59.3293, 18.0686),
            "America/New_York": ("New York", "🇺🇸", 40.7128, -74.0060),
            "America/Chicago": ("Chicago", "🇺🇸", 41.8781, -87.6298),
            "America/Denver": ("Denver", "🇺🇸", 39.7392, -104.9903),
            "America/Los_Angeles": ("San Francisco", "🇺🇸", 37.7749, -122.4194),
            "America/Toronto": ("Toronto", "🇨🇦", 43.6532, -79.3832),
            "Asia/Tokyo": ("Tokyo", "🇯🇵", 35.6762, 139.6503),
            "Asia/Seoul": ("Seoul", "🇰🇷", 37.5665, 126.9780),
            "Asia/Singapore": ("Singapore", "🇸🇬", 1.3521, 103.8198),
            "Australia/Sydney": ("Sydney", "🇦🇺", -33.8688, 151.2093)
        ]

        if let entry = known[id] {
            return SolarLocation(cityName: entry.0, flag: entry.1, latitude: entry.2, longitude: entry.3, timeZone: tz)
        }

        // Fallback: derive city label & approximate longitude from system timezone
        let city = id.split(separator: "/").last?.replacingOccurrences(of: "_", with: " ") ?? id
        let tzHours = Double(tz.secondsFromGMT()) / 3600.0
        let approxLon = max(-180.0, min(180.0, tzHours * 15.0))
        let approxLat: Double = id.hasPrefix("Australia") || id.hasPrefix("America/Argentina") || id.hasPrefix("America/Sao_Paulo") ? -30.0 : 45.0
        return SolarLocation(cityName: city, flag: "🌍", latitude: approxLat, longitude: approxLon, timeZone: tz)
    }
}

struct SolarSchedule {
    let location: SolarLocation
    let sunriseMinutes: Double
    let sunsetMinutes: Double
    let dawnStart: Double
    let dayStart: Double
    let sunsetStart: Double
    let eveningStart: Double
    let nightStart: Double
    let activeSceneKey: String
    let phaseIndex: Int

    static func compute(for date: Date = Date(), location: SolarLocation = .detectCurrent()) -> SolarSchedule {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = location.timeZone

        let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)
        let comps = cal.dateComponents([.hour, .minute, .second], from: date)
        let nowMin = Double(comps.hour ?? 0) * 60.0 + Double(comps.minute ?? 0) + Double(comps.second ?? 0) / 60.0
        let tzHours = Double(location.timeZone.secondsFromGMT(for: date)) / 3600.0

        // NOAA Solar Calculator equations
        let gamma = (2.0 * Double.pi / 365.0) * (dayOfYear - 1.0)
        let eqTime = 229.18 * (
            0.000075
            + 0.001868 * cos(gamma)
            - 0.032077 * sin(gamma)
            - 0.014615 * cos(2.0 * gamma)
            - 0.040849 * sin(2.0 * gamma)
        )
        let decl = 0.006918
            - 0.399912 * cos(gamma)
            + 0.070257 * sin(gamma)
            - 0.006758 * cos(2.0 * gamma)
            + 0.000907 * sin(2.0 * gamma)
            - 0.002697 * cos(3.0 * gamma)
            + 0.001480 * sin(3.0 * gamma)

        let latRad = location.latitude * Double.pi / 180.0
        let zenithRad = 90.833 * Double.pi / 180.0
        let cosHA = min(1.0, max(-1.0, (cos(zenithRad) / (cos(latRad) * cos(decl))) - tan(latRad) * tan(decl)))
        let haDeg = acos(cosHA) * 180.0 / Double.pi

        let sunrise = 720.0 - 4.0 * (location.longitude + haDeg) - eqTime + tzHours * 60.0
        let sunset  = 720.0 - 4.0 * (location.longitude - haDeg) - eqTime + tzHours * 60.0

        let dawnStart    = sunrise - 30.0
        let dayStart     = sunrise + 25.0
        let sunsetStart  = sunset  - 45.0
        let eveningStart = sunset  + 20.0
        let nightStart   = sunset  + 85.0

        let key: String
        let idx: Int
        if nowMin >= dawnStart && nowMin < dayStart {
            key = "sunset"
            idx = 0
        } else if nowMin >= dayStart && nowMin < sunsetStart {
            key = "day"
            idx = 1
        } else if nowMin >= sunsetStart && nowMin < eveningStart {
            key = "sunset"
            idx = 2
        } else if nowMin >= eveningStart && nowMin < nightStart {
            key = "evening"
            idx = 3
        } else {
            key = "night"
            idx = 4
        }

        return SolarSchedule(
            location: location,
            sunriseMinutes: sunrise,
            sunsetMinutes: sunset,
            dawnStart: dawnStart,
            dayStart: dayStart,
            sunsetStart: sunsetStart,
            eveningStart: eveningStart,
            nightStart: nightStart,
            activeSceneKey: key,
            phaseIndex: idx
        )
    }

    static func formatTime(_ minutes: Double) -> String {
        var m = Int(minutes.rounded()) % 1440
        if m < 0 { m += 1440 }
        return String(format: "%02d:%02d", m / 60, m % 60)
    }
}

final class WallpaperWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var isDE: Bool {
        Locale.preferredLanguages.first?.hasPrefix("de") ?? false
    }

    private let scenes: [GoldenGateScene] = [
        GoldenGateScene(
            key: "day",
            id: "6511D2B5-E185-4886-9505-B4004E920D27",
            titleDE: "Golden Gate – Tag",
            titleEN: "Golden Gate – Day",
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_DAY_Bluffs_C35_V25_24comp_HFR_16Mbps.mov"
        ),
        GoldenGateScene(
            key: "sunset",
            id: "4207734D-74FE-4F92-B5E1-6EC8DEE24A15",
            titleDE: "Golden Gate – Sonnenuntergang",
            titleEN: "Golden Gate – Sunset",
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_SUNSET_MarshallsBeach_c28_v7_24comp_HFR_16Mbps.mov"
        ),
        GoldenGateScene(
            key: "evening",
            id: "3FD9FD5C-6DC5-4362-9932-4087C942F1C5",
            titleDE: "Golden Gate – Abend",
            titleEN: "Golden Gate – Evening",
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_EVENING_TorpedoWharf_C35_v22_24comp_HFR_16Mbps.mov"
        ),
        GoldenGateScene(
            key: "night",
            id: "86E89C23-C39B-44C8-A985-E56EEA6456FE",
            titleDE: "Golden Gate – Nacht",
            titleEN: "Golden Gate – Night",
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_NIGHT_BatterySpencer_c9_v8_Final01_24comp_HFR_12Mbps.mov"
        )
    ]

    // Gaming / Remote Play bundle IDs that automatically trigger 0% CPU/GPU pause
    private let gameBundleIDs: Set<String> = [
        "com.insideinternet.Asobi",
        "com.playstation.RemotePlay",
        "com.chiaki.Chiaki",
        "com.moonlight-stream.Moonlight",
        "com.nvidia.gfnpc.mall",
        "com.roblox.RobloxPlayer"
    ]

    private var windows: [WallpaperWindow] = []
    private var playerLayers: [AVPlayerLayer] = []
    private let queuePlayer = AVQueuePlayer()
    private var playerLooper: AVPlayerLooper?
    private var currentLoadedSceneID: String?

    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var sunHeaderItem: NSMenuItem!
    private var sunDetailItems: [NSMenuItem] = []
    private var autoSolarItem: NSMenuItem!
    private var togglePauseItem: NSMenuItem!
    private var autoPauseItem: NSMenuItem!
    private var launchAtLoginItem: NSMenuItem!
    private var sceneItems: [NSMenuItem] = []
    private var speedItems: [NSMenuItem] = []

    private var autoSolarEnabled: Bool = {
        if UserDefaults.standard.object(forKey: "autoLuxembourgEnabled") == nil { return true }
        return UserDefaults.standard.bool(forKey: "autoLuxembourgEnabled")
    }()
    private var manualSceneID: String = UserDefaults.standard.string(forKey: "selectedSceneID") ?? "4207734D-74FE-4F92-B5E1-6EC8DEE24A15"
    private var playbackRate: Float = {
        let r = UserDefaults.standard.float(forKey: "playbackRate")
        return r > 0 ? r : 0.65
    }()
    private var autoPauseEnabled: Bool = {
        if UserDefaults.standard.object(forKey: "autoPauseEnabled") == nil { return true }
        return UserDefaults.standard.bool(forKey: "autoPauseEnabled")
    }()

    private var manualPause = false
    private var displaySleeping = false
    private var autoPausedReason: String? = nil
    private var monitorTimer: Timer?
    private var solarTimer: Timer?
    private var downloadTask: URLSessionDownloadTask?
    private var downloadingSceneID: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let bundleID = Bundle.main.bundleIdentifier {
            let myPID = ProcessInfo.processInfo.processIdentifier
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
                .filter { $0.processIdentifier != myPID }
            if !others.isEmpty {
                NSApp.terminate(nil)
                return
            }
        }
        NSApp.setActivationPolicy(.accessory)
        queuePlayer.isMuted = true
        queuePlayer.preventsDisplaySleepDuringVideoPlayback = false

        setupMenuBar()
        rebuildWindows()
        syncSceneWithMode()
        setupObservers()

        monitorTimer = Timer.scheduledTimer(withTimeInterval: 0.75, repeats: true) { [weak self] _ in
            self?.evaluatePlaybackState()
        }
        solarTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            self?.syncSceneWithMode()
        }
        evaluatePlaybackState()
    }

    private func targetScene() -> (scene: GoldenGateScene, schedule: SolarSchedule) {
        let sched = SolarSchedule.compute()
        if autoSolarEnabled, let sc = scenes.first(where: { $0.key == sched.activeSceneKey }) {
            return (sc, sched)
        }
        let manual = scenes.first(where: { $0.id == manualSceneID }) ?? scenes[1]
        return (manual, sched)
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = statusItem.button {
            if let img = NSImage(systemSymbolName: "water.waves", accessibilityDescription: "Golden Gate Live") {
                img.isTemplate = true
                btn.image = img
            } else {
                btn.title = "🌊"
            }
        }

        let loc = SolarLocation.detectCurrent()
        let menu = NSMenu()
        statusMenuItem = NSMenuItem(title: "Golden Gate Live", action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        togglePauseItem = NSMenuItem(
            title: isDE ? "Animation pausieren" : "Pause Animation",
            action: #selector(toggleManualPause),
            keyEquivalent: "p"
        )
        togglePauseItem.target = self
        menu.addItem(togglePauseItem)
        menu.addItem(.separator())

        let autoTitle = isDE
            ? "\(loc.flag) Automatisch nach Sonnenstand (\(loc.cityName))"
            : "\(loc.flag) Automatic by Sun Position (\(loc.cityName))"
        autoSolarItem = NSMenuItem(title: autoTitle, action: #selector(enableAutoSolar), keyEquivalent: "")
        autoSolarItem.target = self
        autoSolarItem.state = autoSolarEnabled ? .on : .off
        menu.addItem(autoSolarItem)

        sunHeaderItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        sunHeaderItem.isEnabled = false
        menu.addItem(sunHeaderItem)

        for _ in 0..<5 {
            let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
            item.isEnabled = false
            sunDetailItems.append(item)
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let sceneHeader = NSMenuItem(
            title: isDE ? "Szene manuell wählen" : "Select Scene Manually",
            action: nil,
            keyEquivalent: ""
        )
        sceneHeader.isEnabled = false
        menu.addItem(sceneHeader)

        for (idx, sc) in scenes.enumerated() {
            let item = NSMenuItem(title: sc.localizedTitle, action: #selector(selectScene(_:)), keyEquivalent: "")
            item.target = self
            item.tag = idx
            sceneItems.append(item)
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let speedHeader = NSMenuItem(
            title: isDE ? "Wellentempo" : "Wave Speed",
            action: nil,
            keyEquivalent: ""
        )
        speedHeader.isEnabled = false
        menu.addItem(speedHeader)

        let speeds: [(String, Float)] = isDE
            ? [("Sanft & ruhig (0.5×)", 0.5), ("Apple-Flow (0.65×)", 0.65), ("Original (1.0×)", 1.0)]
            : [("Gentle (0.5×)", 0.5), ("Apple Flow (0.65×)", 0.65), ("Original (1.0×)", 1.0)]
        for (idx, sp) in speeds.enumerated() {
            let item = NSMenuItem(title: sp.0, action: #selector(selectSpeed(_:)), keyEquivalent: "")
            item.target = self
            item.tag = idx
            item.representedObject = NSNumber(value: sp.1)
            item.state = abs(playbackRate - sp.1) < 0.05 ? .on : .off
            speedItems.append(item)
            menu.addItem(item)
        }

        menu.addItem(.separator())
        autoPauseItem = NSMenuItem(
            title: isDE ? "Auto-Pause bei Spielen & Vollbild" : "Auto-Pause on Games & Fullscreen",
            action: #selector(toggleAutoPause),
            keyEquivalent: ""
        )
        autoPauseItem.target = self
        autoPauseItem.state = autoPauseEnabled ? .on : .off
        menu.addItem(autoPauseItem)

        if SMAppService.mainApp.status != .enabled {
            try? SMAppService.mainApp.register()
        }
        launchAtLoginItem = NSMenuItem(
            title: isDE ? "Beim Mac-Start automatisch starten" : "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        launchAtLoginItem.target = self
        launchAtLoginItem.state = (SMAppService.mainApp.status == .enabled) ? .on : .off
        menu.addItem(launchAtLoginItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(
            title: isDE ? "Golden Gate Live beenden" : "Quit Golden Gate Live",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        refreshMenuLabels()
    }

    private func rebuildWindows() {
        for w in windows { w.orderOut(nil) }
        windows.removeAll()
        playerLayers.removeAll()

        let desktopLevel = Int(CGWindowLevelForKey(.desktopWindow)) + 1

        for screen in NSScreen.screens {
            let win = WallpaperWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            win.level = NSWindow.Level(rawValue: desktopLevel)
            win.backgroundColor = .black
            win.isOpaque = true
            win.hasShadow = false
            win.ignoresMouseEvents = true
            win.isReleasedWhenClosed = false
            win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

            let hostView = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
            hostView.wantsLayer = true

            let pLayer = AVPlayerLayer(player: queuePlayer)
            pLayer.frame = hostView.bounds
            pLayer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
            pLayer.videoGravity = .resizeAspectFill
            hostView.layer?.addSublayer(pLayer)

            win.contentView = hostView
            win.setFrame(screen.frame, display: true)
            win.orderFrontRegardless()

            windows.append(win)
            playerLayers.append(pLayer)
        }
    }

    private func syncSceneWithMode() {
        let (scene, _) = targetScene()
        refreshMenuLabels()

        if currentLoadedSceneID == scene.id {
            return
        }

        if let localURL = scene.existingFileURL {
            let hadPrevious = (currentLoadedSceneID != nil)
            currentLoadedSceneID = scene.id
            startLooping(url: localURL, crossfade: hadPrevious)
            refreshMenuLabels()
        } else {
            if currentLoadedSceneID == nil,
               let fallback = scenes.first(where: { $0.existingFileURL != nil }),
               let fbURL = fallback.existingFileURL {
                currentLoadedSceneID = fallback.id
                startLooping(url: fbURL, crossfade: false)
            }
            if downloadingSceneID != scene.id {
                downloadScene(scene)
            }
        }
    }

    private func startLooping(url: URL, crossfade: Bool) {
        if crossfade {
            for layer in playerLayers {
                let anim = CABasicAnimation(keyPath: "opacity")
                anim.fromValue = 0.25
                anim.toValue = 1.0
                anim.duration = 1.1
                anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                layer.add(anim, forKey: "fade")
            }
        }

        playerLooper?.disableLooping()
        playerLooper = nil
        queuePlayer.removeAllItems()

        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        playerLooper = AVPlayerLooper(player: queuePlayer, templateItem: item)
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    private func downloadScene(_ scene: GoldenGateScene) {
        guard let url = URL(string: scene.remoteURL) else { return }
        downloadTask?.cancel()
        downloadingSceneID = scene.id
        statusMenuItem.title = isDE
            ? "Lade \(scene.localizedTitle) (Apple 4K)…"
            : "Downloading \(scene.localizedTitle) (Apple 4K)…"

        let task = URLSession.shared.downloadTask(with: url) { [weak self] tempURL, _, err in
            guard let self = self else { return }
            guard let tempURL = tempURL, err == nil else {
                DispatchQueue.main.async {
                    self.downloadingSceneID = nil
                    self.statusMenuItem.title = self.isDE
                        ? "Download fehlgeschlagen – prüfe WLAN"
                        : "Download failed – check network"
                }
                return
            }
            let dest = scene.localAppCachePath
            do {
                try FileManager.default.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.moveItem(at: tempURL, to: dest)
                DispatchQueue.main.async {
                    self.downloadingSceneID = nil
                    self.syncSceneWithMode()
                }
            } catch {
                DispatchQueue.main.async {
                    self.downloadingSceneID = nil
                }
            }
        }
        downloadTask = task
        task.resume()
    }

    private func refreshMenuLabels() {
        let (activeTarget, sched) = targetScene()
        let loc = sched.location
        autoSolarItem.title = isDE
            ? "\(loc.flag) Automatisch nach Sonnenstand (\(loc.cityName))"
            : "\(loc.flag) Automatic by Sun Position (\(loc.cityName))"
        autoSolarItem.state = autoSolarEnabled ? .on : .off

        let sr = SolarSchedule.formatTime(sched.sunriseMinutes)
        let ss = SolarSchedule.formatTime(sched.sunsetMinutes)
        sunHeaderItem.title = isDE
            ? "Heute in \(loc.cityName) (☀️ \(sr) · 🌇 \(ss)):"
            : "Today in \(loc.cityName) (☀️ \(sr) · 🌇 \(ss)):"

        let fmt = SolarSchedule.formatTime
        let rows: [String] = isDE ? [
            "   🌅 Morgenrot: \(fmt(sched.dawnStart)) – \(fmt(sched.dayStart))",
            "   ☀️ Tag: \(fmt(sched.dayStart)) – \(fmt(sched.sunsetStart))",
            "   🌇 Sonnenuntergang: \(fmt(sched.sunsetStart)) – \(fmt(sched.eveningStart))",
            "   🌆 Abend: \(fmt(sched.eveningStart)) – \(fmt(sched.nightStart))",
            "   🌙 Nacht: \(fmt(sched.nightStart)) – \(fmt(sched.dawnStart))"
        ] : [
            "   🌅 Dawn: \(fmt(sched.dawnStart)) – \(fmt(sched.dayStart))",
            "   ☀️ Day: \(fmt(sched.dayStart)) – \(fmt(sched.sunsetStart))",
            "   🌇 Sunset: \(fmt(sched.sunsetStart)) – \(fmt(sched.eveningStart))",
            "   🌆 Evening: \(fmt(sched.eveningStart)) – \(fmt(sched.nightStart))",
            "   🌙 Night: \(fmt(sched.nightStart)) – \(fmt(sched.dawnStart))"
        ]
        let nowMarker = isDE ? "  ← jetzt" : "  ← now"
        for (i, row) in rows.enumerated() where i < sunDetailItems.count {
            let suffix = (autoSolarEnabled && sched.phaseIndex == i) ? nowMarker : ""
            sunDetailItems[i].title = row + suffix
        }

        let dlHint = isDE ? " (4K laden)" : " (Download 4K)"
        for (idx, sc) in scenes.enumerated() where idx < sceneItems.count {
            let suffix = sc.existingFileURL != nil ? "" : dlHint
            sceneItems[idx].title = sc.localizedTitle + suffix
            sceneItems[idx].state = (!autoSolarEnabled && sc.id == activeTarget.id) ? .on : .off
        }
    }

    private func setupObservers() {
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(onDisplaySleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        ws.addObserver(self, selector: #selector(onDisplayWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(onSpaceOrAppChange), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        ws.addObserver(self, selector: #selector(onSpaceOrAppChange), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(onScreensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(onClockChanged), name: .NSSystemClockDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(onClockChanged), name: .NSSystemTimeZoneDidChange, object: nil)
    }

    @objc private func onDisplaySleep() {
        displaySleeping = true
        evaluatePlaybackState()
    }

    @objc private func onDisplayWake() {
        displaySleeping = false
        syncSceneWithMode()
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    @objc private func onClockChanged() {
        syncSceneWithMode()
    }

    @objc private func onSpaceOrAppChange() {
        evaluatePlaybackState()
    }

    @objc private func onScreensChanged() {
        rebuildWindows()
    }

    private func detectAutoPauseReason() -> String? {
        guard autoPauseEnabled else { return nil }
        for app in NSWorkspace.shared.runningApplications {
            if let bid = app.bundleIdentifier, gameBundleIDs.contains(bid) {
                let name = app.localizedName ?? "Game"
                return isDE
                    ? "Pausiert (\(name) aktiv – 0 % Last)"
                    : "Paused (\(name) active – 0% load)"
            }
        }
        if isMainScreenFullyCovered() {
            return isDE
                ? "Pausiert (Vollbild aktiv – 0 % Last)"
                : "Paused (Fullscreen active – 0% load)"
        }
        return nil
    }

    private func isMainScreenFullyCovered() -> Bool {
        let mainBounds = CGDisplayBounds(CGMainDisplayID())
        let screenArea = mainBounds.width * mainBounds.height
        guard screenArea > 0 else { return false }

        guard let infoList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        let myPID = ProcessInfo.processInfo.processIdentifier
        for win in infoList {
            guard let layer = win[kCGWindowLayer as String] as? Int, layer == 0,
                  let pid = win[kCGWindowOwnerPID as String] as? Int32, pid != myPID else {
                continue
            }
            if let alpha = win[kCGWindowAlpha as String] as? Double, alpha < 0.9 {
                continue
            }
            let owner = (win[kCGWindowOwnerName as String] as? String) ?? ""
            if owner == "Dock" || owner == "Wallpaper" || owner == "WindowManager" || owner == "Finder" {
                continue
            }
            if let bDict = win[kCGWindowBounds as String] as? NSDictionary,
               let rect = CGRect(dictionaryRepresentation: bDict) {
                let inter = rect.intersection(mainBounds)
                if !inter.isNull && (inter.width * inter.height) >= screenArea * 0.97 {
                    return true
                }
            }
        }
        return false
    }

    private func evaluatePlaybackState(forcePlayUpdate: Bool = false) {
        if displaySleeping {
            if queuePlayer.rate != 0 { queuePlayer.pause() }
            statusMenuItem.title = isDE ? "Pausiert (Display schläft)" : "Paused (Display sleeping)"
            return
        }
        if manualPause {
            if queuePlayer.rate != 0 { queuePlayer.pause() }
            statusMenuItem.title = isDE ? "Golden Gate Live: Pausiert" : "Golden Gate Live: Paused"
            togglePauseItem.title = isDE ? "Animation fortsetzen" : "Resume Animation"
            return
        }
        togglePauseItem.title = isDE ? "Animation pausieren" : "Pause Animation"

        if let reason = detectAutoPauseReason() {
            autoPausedReason = reason
            if queuePlayer.rate != 0 { queuePlayer.pause() }
            statusMenuItem.title = reason
        } else {
            let wasPaused = (autoPausedReason != nil) || (queuePlayer.rate == 0)
            autoPausedReason = nil
            if wasPaused || forcePlayUpdate || abs(queuePlayer.rate - playbackRate) > 0.01 {
                queuePlayer.playImmediately(atRate: playbackRate)
            }
            if downloadingSceneID == nil {
                let (scene, sched) = targetScene()
                let modeTag = autoSolarEnabled ? " (\(sched.location.flag) Auto)" : ""
                let prefix = isDE ? "Aktiv" : "Active"
                statusMenuItem.title = "\(prefix): \(scene.localizedTitle)\(modeTag)"
            }
        }
    }

    @objc private func enableAutoSolar() {
        autoSolarEnabled = true
        UserDefaults.standard.set(true, forKey: "autoLuxembourgEnabled")
        syncSceneWithMode()
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    @objc private func toggleManualPause() {
        manualPause.toggle()
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    @objc private func selectScene(_ sender: NSMenuItem) {
        guard sender.tag >= 0 && sender.tag < scenes.count else { return }
        autoSolarEnabled = false
        UserDefaults.standard.set(false, forKey: "autoLuxembourgEnabled")
        manualSceneID = scenes[sender.tag].id
        UserDefaults.standard.set(manualSceneID, forKey: "selectedSceneID")
        syncSceneWithMode()
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    @objc private func selectSpeed(_ sender: NSMenuItem) {
        guard let num = sender.representedObject as? NSNumber else { return }
        playbackRate = num.floatValue
        UserDefaults.standard.set(playbackRate, forKey: "playbackRate")
        for item in speedItems {
            if let n = item.representedObject as? NSNumber {
                item.state = abs(n.floatValue - playbackRate) < 0.05 ? .on : .off
            }
        }
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    @objc private func toggleAutoPause() {
        autoPauseEnabled.toggle()
        UserDefaults.standard.set(autoPauseEnabled, forKey: "autoPauseEnabled")
        autoPauseItem.state = autoPauseEnabled ? .on : .off
        evaluatePlaybackState(forcePlayUpdate: true)
    }

    @objc private func toggleLaunchAtLogin() {
        if SMAppService.mainApp.status == .enabled {
            try? SMAppService.mainApp.unregister()
        } else {
            try? SMAppService.mainApp.register()
        }
        launchAtLoginItem.state = (SMAppService.mainApp.status == .enabled) ? .on : .off
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
