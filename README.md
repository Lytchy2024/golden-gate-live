# Golden Gate Live for macOS 🌊🌉

Keep Apple's official **4K 240 FPS Golden Gate wave & bridge animations** flowing smoothly on your **unlocked macOS Desktop** — automatically synchronized to your real local sunrise, daylight, sunset, twilight, and night schedule, with **0% CPU/GPU auto-pause** during fullscreen apps and gaming.

> **No subscriptions. No third-party bloat. 100% native Swift & Apple Silicon hardware HEVC decoding (`AVPlayerLooper`).**

---

## ✨ Features

- **Continuous Unlocked Desktop Animation:** macOS normally freezes its Aerial / Golden Gate wave wallpaper 2 seconds after unlocking. *Golden Gate Live* renders the genuine Apple 4K HEVC video layer right at `kCGDesktopWindowLevel + 1` — above your static wallpaper and **underneath** all Finder desktop icons, widgets, and windows across all Spaces and displays.
- **Automatic Astronomical Sun Tracking (Day / Sunset / Evening / Night):**
  Computes exact daily sunrise & sunset times offline via the NOAA solar equations for your system timezone & coordinates (zero location permission prompts, automatic winter/summer DST handling):
  - 🌅 **Dawn** (`sunrise - 30m` → `sunrise + 25m`): *Golden Gate – Sunset / Golden Hour*
  - ☀️ **Day** (`sunrise + 25m` → `sunset - 45m`): *Golden Gate – Day*
  - 🌇 **Sunset** (`sunset - 45m` → `sunset + 20m`): *Golden Gate – Sunset*
  - 🌆 **Evening / Blue Hour** (`sunset + 20m` → `sunset + 85m`): *Golden Gate – Evening*
  - 🌙 **Night** (`sunset + 85m` → `sunrise - 30m`): *Golden Gate – Night*
- **On-Demand Official Apple 4K Asset Fetching:** Reuses any Golden Gate aerials already cached by macOS in `~/Library/Application Support/com.apple.wallpaper/aerials/videos/` and fetches missing time-of-day variants directly from Apple's official `sylvan.apple.com` CDN.
- **Zero-Lag Smart Auto-Pause (`0.0%` CPU / GPU):** Automatically pauses video decoding whenever:
  - Any window is maximized / fullscreen (`≥ 97%` screen coverage)
  - A game or low-latency game-streaming client (*Asobi*, *PS Remote Play*, *Chiaki*, *Moonlight*, *GeForce NOW*, *Roblox*) is running
  - Your display goes to sleep
- **Lightweight Menu Bar Control (`🌊`):** Switch scenes manually, adjust wave playback speed (`0.5×`, `0.65× Apple Flow`, `1.0×`), toggle Auto-Pause, or enable Launch at Login via native `SMAppService`. Supports **English** and **German** automatically.

---

## 🚀 Quick Install

### Option A — Download Prebuilt App (macOS 14 Sonoma or newer)
1. Download **`Golden-Gate-Live-v1.0.0-macOS.zip`** from the [**Releases**](../../releases) page.
2. Unzip and move **`Golden Gate Live.app`** into `/Applications` or `~/Applications`.
3. Right-click **`Golden Gate Live.app` → Open** on first launch (ad-hoc signed open-source build).
4. Look for the **`🌊` wave icon** in your macOS menu bar!

### Option B — Build from Source (1 Command, Zero Dependencies)
Requires only macOS 14+ with Xcode or Xcode Command Line Tools (`xcode-select --install`):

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
- **100 % nativ in Swift:** Keine Abos, keine Drittanbieter-Frameworks, unter 60 MB RAM über Apples dedizierte Hardware-HEVC-Media-Engine.

---

## 📄 License

MIT License — built by [Lytchy2024](https://github.com/Lytchy2024) / SoftSwirl Studio.
*(Note: No Apple video files are hosted in this repository; videos are streamed/cached directly from Apple's official macOS Aerial wallpaper servers on your Mac.)*
