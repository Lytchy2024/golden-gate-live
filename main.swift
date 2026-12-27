import Cocoa
import SwiftUI
import AVFoundation
import CoreGraphics
import QuartzCore
import ServiceManagement

// MARK: - Data Models

struct GoldenGateScene: Identifiable {
    let key: String
    let id: String
    let titleDE: String
    let titleEN: String
    let shortDE: String
    let shortEN: String
    let symbol: String
    let gradientColors: [Color]
    let remoteURL: String

    var isGerman: Bool {
        Locale.preferredLanguages.first?.hasPrefix("de") ?? false
    }

    var localizedTitle: String { isGerman ? titleDE : titleEN }
    var localizedShort: String { isGerman ? shortDE : shortEN }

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

        let city = id.split(separator: "/").last?.replacingOccurrences(of: "_", with: " ") ?? id
        let tzHours = Double(tz.secondsFromGMT()) / 3600.0
        let approxLon = max(-180.0, min(180.0, tzHours * 15.0))
        let approxLat: Double = id.hasPrefix("Australia") || id.hasPrefix("America/Argentina") || id.hasPrefix("America/Sao_Paulo") ? -30.0 : 45.0
        return SolarLocation(cityName: city, flag: "🌍", latitude: approxLat, longitude: approxLon, timeZone: tz)
    }
}

struct SolarPhaseRow: Identifiable {
    let id: Int
    let icon: String
    let label: String
    let timeRange: String
    let isCurrent: Bool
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
            key = "sunset"; idx = 0
        } else if nowMin >= dayStart && nowMin < sunsetStart {
            key = "day"; idx = 1
        } else if nowMin >= sunsetStart && nowMin < eveningStart {
            key = "sunset"; idx = 2
        } else if nowMin >= eveningStart && nowMin < nightStart {
            key = "evening"; idx = 3
        } else {
            key = "night"; idx = 4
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

// MARK: - Observable ViewModel & SwiftUI Control Panel

final class PanelViewModel: ObservableObject {
    let scenes: [GoldenGateScene]
    let isDE: Bool

    @Published var statusLine: String = "Aktiv"
    @Published var isPausedState: Bool = false
    @Published var manualPause: Bool = false
    @Published var autoSolar: Bool = true
    @Published var activeSceneID: String = ""
    @Published var downloadedIDs: Set<String> = []
    @Published var downloadingID: String? = nil
    @Published var downloadProgress: Double = 0.0
    @Published var speed: Float = 0.65
    @Published var autoPause: Bool = true
    @Published var launchAtLogin: Bool = true
    @Published var cityFlag: String = "🇱🇺"
    @Published var cityName: String = "Luxemburg"
    @Published var sunSummary: String = ""
    @Published var phases: [SolarPhaseRow] = []
    @Published var showMoveToApplicationsBanner: Bool = false

    var onTogglePause: (() -> Void)?
    var onSetAutoSolar: ((Bool) -> Void)?
    var onSelectScene: ((GoldenGateScene) -> Void)?
    var onSelectSpeed: ((Float) -> Void)?
    var onToggleAutoPause: ((Bool) -> Void)?
    var onToggleLaunchAtLogin: ((Bool) -> Void)?
    var onMoveToApplications: (() -> Void)?
    var onQuit: (() -> Void)?

    init(scenes: [GoldenGateScene], isDE: Bool) {
        self.scenes = scenes
        self.isDE = isDE
    }
}

struct ControlPanelView: View {
    @ObservedObject var vm: PanelViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Optional "Move to Applications" banner when launched from DMG or Downloads
            if vm.showMoveToApplicationsBanner {
                HStack(spacing: 10) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(vm.isDE ? "Noch nicht im Programme-Ordner" : "Not in Applications folder")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(vm.isDE ? "Für Autostart nach /Applications kopieren" : "Move to /Applications for Login Item support")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(vm.isDE ? "Installieren" : "Install") {
                        vm.onMoveToApplications?()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .tint(.orange)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.orange.opacity(0.14)))
            }

            // Header
            HStack(spacing: 11) {
                if let appIcon = NSApp.applicationIconImage {
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 38, height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Golden Gate Live")
                        .font(.system(size: 14.5, weight: .bold))
                    HStack(spacing: 5) {
                        Circle()
                            .fill(vm.isPausedState ? Color.orange : Color.green)
                            .frame(width: 7, height: 7)
                        Text(vm.statusLine)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Button {
                    vm.onTogglePause?()
                } label: {
                    Image(systemName: vm.manualPause ? "play.fill" : "pause.fill")
                        .font(.system(size: 12, weight: .bold))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .help(vm.manualPause ? (vm.isDE ? "Fortsetzen" : "Resume") : (vm.isDE ? "Pausieren" : "Pause"))
            }

            // Automatic Solar Schedule Card
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("\(vm.cityFlag) \(vm.isDE ? "Sonnenstand" : "Sun Sync") · \(vm.cityName)")
                        .font(.system(size: 12.5, weight: .semibold))
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { vm.autoSolar },
                        set: { vm.onSetAutoSolar?($0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                }

                Text(vm.sunSummary)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)

                if vm.autoSolar {
                    VStack(spacing: 4) {
                        ForEach(vm.phases) { ph in
                            HStack(spacing: 6) {
                                Text(ph.icon)
                                    .font(.system(size: 11))
                                Text(ph.label)
                                    .font(.system(size: 11, weight: ph.isCurrent ? .semibold : .regular))
                                Spacer()
                                Text(ph.timeRange)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(ph.isCurrent ? .primary : .secondary)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(ph.isCurrent ? Color.accentColor.opacity(0.20) : Color.clear)
                            )
                        }
                    }
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
            )

            // 2x2 Scene Grid
            VStack(alignment: .leading, spacing: 7) {
                Text(vm.isDE ? "4K-Szene" : "4K Scene")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: columns, spacing: 9) {
                    ForEach(vm.scenes) { sc in
                        let isSelected = (vm.activeSceneID == sc.id)
                        let isReady = vm.downloadedIDs.contains(sc.id)
                        let isDownloading = (vm.downloadingID == sc.id)

                        Button {
                            vm.onSelectScene?(sc)
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                LinearGradient(
                                    colors: sc.gradientColors,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                .frame(height: 62)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Image(systemName: sc.symbol)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        if isDownloading {
                                            Text("\(Int(vm.downloadProgress * 100))%")
                                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(Capsule().fill(Color.black.opacity(0.45)))
                                        } else if !isReady {
                                            Image(systemName: "arrow.down.circle.fill")
                                                .font(.system(size: 12))
                                                .foregroundStyle(.white.opacity(0.85))
                                        } else if isSelected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 13))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    Spacer()
                                    Text(sc.localizedShort)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .shadow(color: .black.opacity(0.35), radius: 2, x: 0, y: 1)
                                }
                                .padding(9)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isSelected ? Color.white : Color.white.opacity(0.14), lineWidth: isSelected ? 2.2 : 1.0)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Wave Speed Segmented Control
            VStack(alignment: .leading, spacing: 6) {
                Text(vm.isDE ? "Wellentempo" : "Wave Speed")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                Picker("", selection: Binding(
                    get: {
                        if abs(vm.speed - 0.5) < 0.05 { return 0 }
                        if abs(vm.speed - 1.0) < 0.05 { return 2 }
                        return 1
                    },
                    set: { idx in
                        let rates: [Float] = [0.5, 0.65, 1.0]
                        vm.onSelectSpeed?(rates[idx])
                    }
                )) {
                    Text(vm.isDE ? "Sanft 0.5×" : "Gentle 0.5×").tag(0)
                    Text("Flow 0.65×").tag(1)
                    Text("1.0×").tag(2)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            // Toggles
            VStack(spacing: 8) {
                HStack {
                    Label(vm.isDE ? "Auto-Pause (Vollbild & Spiele)" : "Auto-Pause (Fullscreen & Games)", systemImage: "gamecontroller.fill")
                        .font(.system(size: 12))
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { vm.autoPause },
                        set: { vm.onToggleAutoPause?($0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                }

                HStack {
                    Label(vm.isDE ? "Beim Mac-Start öffnen" : "Launch at Login", systemImage: "power")
                        .font(.system(size: 12))
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { vm.launchAtLogin },
                        set: { vm.onToggleLaunchAtLogin?($0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )

            Divider()

            // Footer
            HStack {
                Text("Golden Gate Live v1.1")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button {
                    vm.onQuit?()
                } label: {
                    Text(vm.isDE ? "Beenden" : "Quit")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(15)
        .frame(width: 336)
    }
}

// MARK: - AppKit Desktop Wallpaper Engine & Download Delegate

final class WallpaperWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate, URLSessionDownloadDelegate {
    private var isDE: Bool {
        Locale.preferredLanguages.first?.hasPrefix("de") ?? false
    }

    private lazy var scenes: [GoldenGateScene] = [
        GoldenGateScene(
            key: "day",
            id: "6511D2B5-E185-4886-9505-B4004E920D27",
            titleDE: "Golden Gate – Tag",
            titleEN: "Golden Gate – Day",
            shortDE: "Tag",
            shortEN: "Day",
            symbol: "sun.max.fill",
            gradientColors: [Color(red: 0.16, green: 0.56, blue: 0.90), Color(red: 0.06, green: 0.30, blue: 0.58)],
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_DAY_Bluffs_C35_V25_24comp_HFR_16Mbps.mov"
        ),
        GoldenGateScene(
            key: "sunset",
            id: "4207734D-74FE-4F92-B5E1-6EC8DEE24A15",
            titleDE: "Golden Gate – Sonnenuntergang",
            titleEN: "Golden Gate – Sunset",
            shortDE: "Sonnenuntergang",
            shortEN: "Sunset",
            symbol: "sunset.fill",
            gradientColors: [Color(red: 0.95, green: 0.52, blue: 0.24), Color(red: 0.58, green: 0.18, blue: 0.28)],
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_SUNSET_MarshallsBeach_c28_v7_24comp_HFR_16Mbps.mov"
        ),
        GoldenGateScene(
            key: "evening",
            id: "3FD9FD5C-6DC5-4362-9932-4087C942F1C5",
            titleDE: "Golden Gate – Abend",
            titleEN: "Golden Gate – Evening",
            shortDE: "Abend",
            shortEN: "Evening",
            symbol: "moon.haze.fill",
            gradientColors: [Color(red: 0.34, green: 0.28, blue: 0.65), Color(red: 0.11, green: 0.14, blue: 0.35)],
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_EVENING_TorpedoWharf_C35_v22_24comp_HFR_16Mbps.mov"
        ),
        GoldenGateScene(
            key: "night",
            id: "86E89C23-C39B-44C8-A985-E56EEA6456FE",
            titleDE: "Golden Gate – Nacht",
            titleEN: "Golden Gate – Night",
            shortDE: "Nacht",
            shortEN: "Night",
            symbol: "moon.stars.fill",
            gradientColors: [Color(red: 0.10, green: 0.16, blue: 0.34), Color(red: 0.03, green: 0.05, blue: 0.13)],
            remoteURL: "https://sylvan.apple.com/itunes-assets/Aerials116/v4/cb/5b/50/cb5b5035-6701-619f-9065-3d7d0e5fbef4/GG_A_NIGHT_BatterySpencer_c9_v8_Final01_24comp_HFR_12Mbps.mov"
        )
    ]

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
    private let popover = NSPopover()
    private var viewModel: PanelViewModel!
    private var outsideClickMonitor: Any?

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

    private lazy var downloadSession: URLSession = {
        URLSession(configuration: .default, delegate: self, delegateQueue: .main)
    }()
    private var downloadTask: URLSessionDownloadTask?
    private var downloadingScene: GoldenGateScene?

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

        setupPopoverAndMenuBar()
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

    private func isInstalledInApplicationsFolder() -> Bool {
        let bundlePath = Bundle.main.bundlePath
        let homeApps = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path
        return bundlePath.hasPrefix("/Applications/") || bundlePath.hasPrefix(homeApps + "/")
    }

    private func setupPopoverAndMenuBar() {
        viewModel = PanelViewModel(scenes: scenes, isDE: isDE)
        viewModel.autoSolar = autoSolarEnabled
        viewModel.speed = playbackRate
        viewModel.autoPause = autoPauseEnabled
        viewModel.showMoveToApplicationsBanner = !isInstalledInApplicationsFolder()

        if isInstalledInApplicationsFolder(), SMAppService.mainApp.status != .enabled {
            try? SMAppService.mainApp.register()
        }
        viewModel.launchAtLogin = (SMAppService.mainApp.status == .enabled)

        viewModel.onTogglePause = { [weak self] in
            guard let self = self else { return }
            self.manualPause.toggle()
            self.evaluatePlaybackState(forcePlayUpdate: true)
        }
        viewModel.onSetAutoSolar = { [weak self] enabled in
            guard let self = self else { return }
            self.autoSolarEnabled = enabled
            UserDefaults.standard.set(enabled, forKey: "autoLuxembourgEnabled")
            if !enabled {
                let (current, _) = self.targetScene()
                self.manualSceneID = current.id
                UserDefaults.standard.set(self.manualSceneID, forKey: "selectedSceneID")
            }
            self.syncSceneWithMode()
            self.evaluatePlaybackState(forcePlayUpdate: true)
        }
        viewModel.onSelectScene = { [weak self] scene in
            guard let self = self else { return }
            self.autoSolarEnabled = false
            self.manualSceneID = scene.id
            UserDefaults.standard.set(false, forKey: "autoLuxembourgEnabled")
            UserDefaults.standard.set(scene.id, forKey: "selectedSceneID")
            self.syncSceneWithMode()
            self.evaluatePlaybackState(forcePlayUpdate: true)
        }
        viewModel.onSelectSpeed = { [weak self] rate in
            guard let self = self else { return }
            self.playbackRate = rate
            UserDefaults.standard.set(rate, forKey: "playbackRate")
            self.viewModel.speed = rate
            self.evaluatePlaybackState(forcePlayUpdate: true)
        }
        viewModel.onToggleAutoPause = { [weak self] enabled in
            guard let self = self else { return }
            self.autoPauseEnabled = enabled
            UserDefaults.standard.set(enabled, forKey: "autoPauseEnabled")
            self.viewModel.autoPause = enabled
            self.evaluatePlaybackState(forcePlayUpdate: true)
        }
        viewModel.onToggleLaunchAtLogin = { [weak self] enabled in
            guard let self = self else { return }
            if enabled {
                try? SMAppService.mainApp.register()
            } else {
                try? SMAppService.mainApp.unregister()
            }
            self.viewModel.launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
        viewModel.onMoveToApplications = { [weak self] in
            self?.moveAppToApplicationsFolder()
        }
        viewModel.onQuit = {
            NSApp.terminate(nil)
        }

        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: ControlPanelView(vm: viewModel))

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = statusItem.button {
            if let img = NSImage(systemSymbolName: "water.waves", accessibilityDescription: "Golden Gate Live") {
                img.isTemplate = true
                btn.image = img
            } else {
                btn.title = "🌊"
            }
            btn.target = self
            btn.action = #selector(togglePopover(_:))
        }
        syncViewModel()
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            closePopover()
        } else if let btn = statusItem.button {
            syncViewModel()
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                self?.closePopover()
            }
        }
    }

    private func closePopover() {
        popover.performClose(nil)
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }

    private func moveAppToApplicationsFolder() {
        let fm = FileManager.default
        let srcURL = Bundle.main.bundleURL
        let destURL = URL(fileURLWithPath: "/Applications/Golden Gate Live.app")
        do {
            if fm.fileExists(atPath: destURL.path) {
                try fm.removeItem(at: destURL)
            }
            try fm.copyItem(at: srcURL, to: destURL)
            let config = NSWorkspace.OpenConfiguration()
            config.createsNewApplicationInstance = true
            NSWorkspace.shared.openApplication(at: destURL, configuration: config) { _, _ in
                DispatchQueue.main.async {
                    NSApp.terminate(nil)
                }
            }
        } catch {
            // Fallback to ~/Applications if user lacks write access to /Applications
            let userApps = fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Golden Gate Live.app")
            try? fm.createDirectory(at: userApps.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? fm.removeItem(at: userApps)
            if (try? fm.copyItem(at: srcURL, to: userApps)) != nil {
                let config = NSWorkspace.OpenConfiguration()
                config.createsNewApplicationInstance = true
                NSWorkspace.shared.openApplication(at: userApps, configuration: config) { _, _ in
                    DispatchQueue.main.async {
                        NSApp.terminate(nil)
                    }
                }
            }
        }
    }

    private func targetScene() -> (scene: GoldenGateScene, schedule: SolarSchedule) {
        let sched = SolarSchedule.compute()
        if autoSolarEnabled, let sc = scenes.first(where: { $0.key == sched.activeSceneKey }) {
            return (sc, sched)
        }
        let manual = scenes.first(where: { $0.id == manualSceneID }) ?? scenes[1]
        return (manual, sched)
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
        syncViewModel()

        if currentLoadedSceneID == scene.id {
            return
        }

        if let localURL = scene.existingFileURL {
            let hadPrevious = (currentLoadedSceneID != nil)
            currentLoadedSceneID = scene.id
            startLooping(url: localURL, crossfade: hadPrevious)
            syncViewModel()
        } else {
            if currentLoadedSceneID == nil,
               let fallback = scenes.first(where: { $0.existingFileURL != nil }),
               let fbURL = fallback.existingFileURL {
                currentLoadedSceneID = fallback.id
                startLooping(url: fbURL, crossfade: false)
            }
            if downloadingScene?.id != scene.id {
                startDownload(scene)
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

    private func startDownload(_ scene: GoldenGateScene) {
        guard let url = URL(string: scene.remoteURL) else { return }
        downloadTask?.cancel()
        downloadingScene = scene
        viewModel.downloadingID = scene.id
        viewModel.downloadProgress = 0.0
        viewModel.statusLine = isDE ? "Lade \(scene.localizedShort) (4K)…" : "Downloading \(scene.localizedShort) (4K)…"

        let task = downloadSession.downloadTask(with: url)
        downloadTask = task
        task.resume()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        viewModel.downloadProgress = min(1.0, max(0.0, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)))
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let scene = downloadingScene else { return }
        let dest = scene.localAppCachePath
        do {
            try FileManager.default.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.moveItem(at: location, to: dest)
        } catch {}
        downloadingScene = nil
        viewModel.downloadingID = nil
        syncSceneWithMode()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if error != nil {
            downloadingScene = nil
            viewModel.downloadingID = nil
            syncViewModel()
        }
    }

    private func syncViewModel() {
        let (activeTarget, sched) = targetScene()
        let loc = sched.location

        viewModel.autoSolar = autoSolarEnabled
        viewModel.activeSceneID = activeTarget.id
        viewModel.downloadedIDs = Set(scenes.filter { $0.existingFileURL != nil }.map { $0.id })
        viewModel.speed = playbackRate
        viewModel.autoPause = autoPauseEnabled
        viewModel.manualPause = manualPause
        viewModel.cityFlag = loc.flag
        viewModel.cityName = loc.cityName

        let sr = SolarSchedule.formatTime(sched.sunriseMinutes)
        let ss = SolarSchedule.formatTime(sched.sunsetMinutes)
        viewModel.sunSummary = isDE
            ? "Heute: Sonnenaufgang \(sr) · Sonnenuntergang \(ss)"
            : "Today: Sunrise \(sr) · Sunset \(ss)"

        let fmt = SolarSchedule.formatTime
        let labels = isDE
            ? ["Morgenrot", "Tag", "Sonnenuntergang", "Abend", "Nacht"]
            : ["Dawn", "Day", "Sunset", "Evening", "Night"]
        let icons = ["🌅", "☀️", "🌇", "🌆", "🌙"]
        let ranges = [
            "\(fmt(sched.dawnStart)) – \(fmt(sched.dayStart))",
            "\(fmt(sched.dayStart)) – \(fmt(sched.sunsetStart))",
            "\(fmt(sched.sunsetStart)) – \(fmt(sched.eveningStart))",
            "\(fmt(sched.eveningStart)) – \(fmt(sched.nightStart))",
            "\(fmt(sched.nightStart)) – \(fmt(sched.dawnStart))"
        ]
        viewModel.phases = (0..<5).map { idx in
            SolarPhaseRow(
                id: idx,
                icon: icons[idx],
                label: labels[idx],
                timeRange: ranges[idx],
                isCurrent: sched.phaseIndex == idx
            )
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
                return isDE ? "Pausiert (\(name) – 0 % Last)" : "Paused (\(name) – 0% load)"
            }
        }
        if isMainScreenFullyCovered() {
            return isDE ? "Pausiert (Vollbild – 0 % Last)" : "Paused (Fullscreen – 0% load)"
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
        viewModel.manualPause = manualPause

        if displaySleeping {
            if queuePlayer.rate != 0 { queuePlayer.pause() }
            viewModel.isPausedState = true
            viewModel.statusLine = isDE ? "Display im Ruhezustand" : "Display sleeping"
            return
        }
        if manualPause {
            if queuePlayer.rate != 0 { queuePlayer.pause() }
            viewModel.isPausedState = true
            viewModel.statusLine = isDE ? "Manuell pausiert" : "Manually paused"
            return
        }

        if let reason = detectAutoPauseReason() {
            autoPausedReason = reason
            if queuePlayer.rate != 0 { queuePlayer.pause() }
            viewModel.isPausedState = true
            viewModel.statusLine = reason
        } else {
            let wasPaused = (autoPausedReason != nil) || (queuePlayer.rate == 0)
            autoPausedReason = nil
            viewModel.isPausedState = false
            if wasPaused || forcePlayUpdate || abs(queuePlayer.rate - playbackRate) > 0.01 {
                queuePlayer.playImmediately(atRate: playbackRate)
            }
            if downloadingScene == nil {
                let (scene, sched) = targetScene()
                let tag = autoSolarEnabled ? " · \(sched.location.flag) Auto" : ""
                viewModel.statusLine = "\(scene.localizedShort)\(tag)"
            }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
