<p align="center">
  <img src="assets/hero-banner.png" alt="Golden Gate Live for macOS" width="100%" />
</p>

<h1 align="center">Golden Gate Live for macOS 🌊🌉</h1>

<p align="center">
  <a href="https://github.com/Lytchy2024/golden-gate-live/releases/latest"><img src="https://img.shields.io/github/v/release/Lytchy2024/golden-gate-live?style=flat-square&color=E04826" alt="Latest Release" /></a>
  <img src="https://img.shields.io/badge/macOS-14.0%2B-0A84FF?style=flat-square&logo=apple" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Installer-Drag--to--Applications%20.dmg-8E5CE6?style=flat-square" alt="DMG Installer" />
  <img src="https://img.shields.io/badge/Binary-Universal%20(Apple%20Silicon%20%26%20Intel)-30D158?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/SwiftUI-Menu%20Bar%20Panel-F05138?style=flat-square&logo=swift&logoColor=white" alt="Native SwiftUI" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-gray?style=flat-square" alt="MIT License" /></a>
</p>

<p align="center">
  Keep Apple's official <b>4K 240 FPS Golden Gate wave &amp; bridge animations</b> flowing smoothly on your <b>unlocked macOS Desktop</b> — complete with a native <b>SwiftUI Menu Bar Control Panel</b>, automatic local sunrise &amp; sunset transitions, and <b>0% CPU/GPU auto-pause</b> during fullscreen apps and gaming.
</p>

---

## 🚀 Install

### Option A — macOS `.dmg` Installer (Drag to Applications)
1. Download **`Golden-Gate-Live-v1.1.0.dmg`** from [**GitHub Releases**](https://github.com/Lytchy2024/golden-gate-live/releases/latest).
2. Double-click the `.dmg` and **drag `Golden Gate Live.app` into `Applications`**.
3. Open **`Golden Gate Live`** from Applications (right-click → *Open* on first launch) — click the **`🌊` wave icon** in your menu bar to open the control panel!

### Option B — Homebrew Cask
```bash
brew tap lytchy2024/tap && brew trust lytchy2024/tap
brew install --cask --no-quarantine lytchy2024/tap/golden-gate-live
```

---

## ✨ Features

- **Modern SwiftUI Menu Bar Panel (`🌊`):** Native macOS popover panel with visual 2×2 scene cards (*Day*, *Sunset*, *Evening*, *Night*), live 4K download progress, today's local solar phase timeline, segmented wave speed picker, and quick pause/resume controls.
- **True Desktop Layer (`kCGDesktopWindowLevel + 1`):** Renders smoothly *above* your static wallpaper and *underneath* all Finder desktop icons, Stacks, widgets, and windows across all Spaces and monitors.
- **Offline Astronomical Solar Tracking:** Computes exact daily sunrise & sunset times locally via the NOAA solar equations for your system timezone (zero location permission popups, automatic winter/summer DST):
  - 🌅 **Dawn** (`sunrise - 30m` → `sunrise + 25m`): *Golden Gate – Sunset / Golden Hour*
  - ☀️ **Day** (`sunrise + 25m` → `sunset - 45m`): *Golden Gate – Day*
  - 🌇 **Sunset** (`sunset - 45m` → `sunset + 20m`): *Golden Gate – Sunset*
  - 🌆 **Evening / Blue Hour** (`sunset + 20m` → `sunset + 85m`): *Golden Gate – Evening*
  - 🌙 **Night** (`sunset + 85m` → `sunrise - 30m`): *Golden Gate – Night*
- **Zero-Lag Smart Auto-Pause (`0.0%` CPU / GPU):** Automatically pauses video decoding whenever any window is fullscreen (`≥ 97%` screen coverage), your display sleeps, or a game/streaming client (*Asobi*, *PS Remote Play*, *Chiaki*, *Moonlight*, *GeForce NOW*, *Roblox*) is running.
- **Single-Instance & Move-to-Applications Guard:** Prevents duplicate menu bar icons and offers a 1-click install prompt if launched directly from Downloads or a disk image.

---

## 🛠 Build App or `.dmg` from Source

Requires macOS 14+ with Xcode or Xcode Command Line Tools:

```bash
git clone https://github.com/Lytchy2024/golden-gate-live.git
cd golden-gate-live
chmod +x build.sh scripts/build-dmg.sh

# Build & install app locally:
./build.sh

# Or build the Universal Drag-to-Applications .dmg installer:
./scripts/build-dmg.sh 1.1.0
```

---

## 🇩🇪 Kurzbeschreibung (Deutsch)

**Golden Gate Live** bringt Apples originale **4K-240-FPS-Wellenanimationen der Golden Gate Bridge** dauerhaft auf den **entsperrten macOS-Schreibtisch** – gesteuert über ein modernes **SwiftUI-Menüleisten-Panel (`🌊`)** und verpackt als sauberer **`.dmg`-Installer (einfach in `Programme` ziehen)**:

- **Automatischer Sonnenstands-Wechsel:** Berechnet offline den exakten täglichen Sonnenaufgang und Sonnenuntergang für deine Zeitzone (z. B. Luxemburg, Berlin, Wien, Zürich) und blendet weich zwischen **Tag**, **Sonnenuntergang**, **Abend (Blaue Stunde)** und **Nacht** über.
- **0 % Last beim Zocken & im Vollbild:** Pausiert vollautomatisch auf `0,0 %` CPU/GPU, sobald ein Vollbild-Fenster oder ein Spiel/Stream (*Asobi*, *PS Remote Play*, *Moonlight*, *Roblox* usw.) läuft.

---

## 📄 License

MIT License — built by [Lytchy2024](https://github.com/Lytchy2024).
*(Note: No Apple video files are hosted in this repository; videos are streamed/cached directly from Apple's official macOS Aerial wallpaper servers on your Mac.)*
