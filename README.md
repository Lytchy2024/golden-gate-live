<p align="center">
  <img src="assets/hero-banner.png" alt="Golden Gate Live for macOS" width="100%" />
</p>

<h1 align="center">Golden Gate Live for macOS 🌊🌉</h1>

<p align="center">
  <a href="https://github.com/Lytchy2024/golden-gate-live/releases/latest"><img src="https://img.shields.io/github/v/release/Lytchy2024/golden-gate-live?style=flat-square&color=E04826" alt="Latest Release" /></a>
  <img src="https://img.shields.io/badge/macOS-14.0%2B-0A84FF?style=flat-square&logo=apple" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Binary-Universal%20(Apple%20Silicon%20%26%20Intel)-30D158?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Swift-Native%20AppKit%20%2B%20AVFoundation-F05138?style=flat-square&logo=swift&logoColor=white" alt="Native Swift" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-gray?style=flat-square" alt="MIT License" /></a>
</p>

<p align="center">
  Keep Apple's official <b>4K 240 FPS Golden Gate wave &amp; bridge animations</b> flowing smoothly on your <b>unlocked macOS Desktop</b> — automatically synchronized to your real local sunrise, daylight, sunset, twilight, and night schedule, with <b>0% CPU/GPU auto-pause</b> during fullscreen apps and gaming.
</p>

---

## ⚡️ Install in 1 Line via Homebrew

```bash
brew tap lytchy2024/tap && brew trust lytchy2024/tap
brew install --cask --no-quarantine lytchy2024/tap/golden-gate-live
```

Or download **`Golden-Gate-Live-v1.0.1-macOS.zip`** directly from [**GitHub Releases**](https://github.com/Lytchy2024/golden-gate-live/releases/latest), move **`Golden Gate Live.app`** to `/Applications`, and right-click → **Open** on first launch.

---

## ✨ Why Golden Gate Live?

macOS plays gorgeous 4K slow-motion ocean wave & Golden Gate Bridge aerials on the Lock Screen — and then freezes them 2 seconds after you unlock your Mac. Third-party live wallpaper apps often charge monthly subscriptions, run heavy Electron wrappers, or keep decoding video behind fullscreen games.

**Golden Gate Live** solves all of that in a single **~100 KB native Swift binary**:

- **True Desktop Layer (`kCGDesktopWindowLevel + 1`):** Renders smoothly *above* your static wallpaper and *underneath* all Finder desktop icons, Stacks, widgets, and windows across all Spaces and monitors.
- **Offline Astronomical Solar Tracking (Day / Sunset / Evening / Night):** Computes exact daily sunrise & sunset times locally using the NOAA solar equations for your system timezone (zero location permission popups, automatic winter/summer DST):
  - 🌅 **Dawn** (`sunrise - 30m` → `sunrise + 25m`): *Golden Gate – Sunset / Golden Hour*
  - ☀️ **Day** (`sunrise + 25m` → `sunset - 45m`): *Golden Gate – Day*
  - 🌇 **Sunset** (`sunset - 45m` → `sunset + 20m`): *Golden Gate – Sunset*
  - 🌆 **Evening / Blue Hour** (`sunset + 20m` → `sunset + 85m`): *Golden Gate – Evening*
  - 🌙 **Night** (`sunset + 85m` → `sunrise - 30m`): *Golden Gate – Night*
- **Official Apple 4K HEVC Hardware Playback:** Reuses Golden Gate aerials already cached by macOS in `~/Library/Application Support/com.apple.wallpaper/aerials/videos/` and fetches missing time-of-day variants on demand directly from Apple's official `sylvan.apple.com` CDN.
- **Zero-Lag Smart Auto-Pause (`0.0%` CPU / GPU):** Automatically pauses video decoding whenever:
  - Any window is maximized or fullscreen (`≥ 97%` screen coverage)
  - A game or game-streaming client (*Asobi*, *PS Remote Play*, *Chiaki*, *Moonlight*, *GeForce NOW*, *Roblox*) is running
  - Your display goes to sleep
- **Menu Bar Control (`🌊`):** Preview or lock any scene manually, choose wave speed (`0.5× Gentle`, `0.65× Apple Flow`, `1.0× Original`), toggle Auto-Pause, or toggle Launch at Login via native `SMAppService`. Supports **English** and **German** automatically.

---

## 🛠 Build from Source (Zero Dependencies)

Requires macOS 14+ with Xcode or Xcode Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/Lytchy2024/golden-gate-live.git
cd golden-gate-live
chmod +x build.sh
./build.sh
open "$HOME/Applications/Golden Gate Live.app"
```

---

## 🇩🇪 Kurzbeschreibung (Deutsch)

**Golden Gate Live** bringt Apples originale **4K-240-FPS-Wellenanimationen der Golden Gate Bridge** dauerhaft auf den **entsperrten macOS-Schreibtisch** – hinter allen Schreibtisch-Icons und Fenstern:

- **Automatischer Sonnenstands-Wechsel:** Berechnet offline den exakten täglichen Sonnenaufgang und Sonnenuntergang für deine Zeitzone (z. B. Luxemburg, Berlin, Wien, Zürich) und blendet weich zwischen **Tag**, **Sonnenuntergang**, **Abend (Blaue Stunde)** und **Nacht** über.
- **0 % Last beim Zocken & im Vollbild:** Pausiert vollautomatisch auf `0,0 %` CPU/GPU, sobald ein Vollbild-Fenster oder ein Spiel/Stream (*Asobi*, *PS Remote Play*, *Moonlight*, *Roblox* usw.) läuft.
- **100 % nativ in Swift:** Keine Abos, kein Electron, unter 60 MB RAM über Apples dedizierte Hardware-HEVC-Media-Engine.

---

## 📄 License

MIT License — built by [Lytchy2024](https://github.com/Lytchy2024).
*(Note: No Apple video files are hosted in this repository; videos are streamed/cached directly from Apple's official macOS Aerial wallpaper servers on your Mac.)*
