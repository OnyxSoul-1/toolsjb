# toolsjb — Legacy iOS 9 (32-bit) tweak pack

A small pack of jailbreak tweaks and an HTML widget, built for **legacy iOS 9
on 32-bit devices** — specifically an **iPad mini 1 (MD531LL/A, Apple A5)**,
which tops out at **iOS 9.3.5 / 9.3.6** and cannot run 64-bit / iOS 11+ tweaks.

That is why Cydia "can't" install modern Xen HTML, Noctis, Eclipse, etc. on your
device: those need iOS 11+ and a 64-bit chip. The source lives on GitHub — and
GitHub is also where we **compile** it, so you don't need a Mac.

## What's inside

| Tool | What it does | Folder |
|------|-------------|--------|
| **LegacyHTML** | A Xen HTML–style widget engine for iOS 9 (32-bit). Shows HTML/JS widgets (like `locktimeX`) on the **Lock Screen** (and optionally Home Screen). | `tweaks/LegacyHTML` |
| **HideMyApps** | Hides apps from the Home Screen. Configure a comma-separated list of bundle IDs in Settings. | `tweaks/HideMyApps` |
| **DarkMode** | System-wide dark mode for all apps (iOS 9 has none). Best-effort: darkens backgrounds, lightens text. | `tweaks/DarkMode` |
| **locktimeX** | A transparent lockscreen clock widget (HTML/CSS/JS). Ships inside LegacyHTML so it just works. | `widgets/locktimeX` |

All three are **Theos tweak projects** targeting `armv7`/`armv7s` (32-bit)
with deployment target **iOS 9.3**.

## Get the .deb files (no Mac needed)

The repo has a GitHub Actions workflow (`.github/workflows/build.yml`) that
compiles all three tweaks in the cloud using Theos on a Linux runner (no Mac
needed) and uploads the `.deb` packages as **downloadable artifacts**.

1. Make sure this repo is pushed to GitHub (`OnyxSoul-1/toolsjb`). The workflow
   runs automatically on push to this branch, or you can trigger it manually:
   **Actions → "Build Legacy iOS Tweaks" → Run workflow**.
2. When the run finishes, open the run and download the
   **`legacy-ios-tweaks-debs`** artifact (a zip with three `.deb` files).
3. Put the `.deb` files on your device (AirDrop / Dropbox / SSH) and install
   them with **Filza** or **iFile** (tap the `.deb` → Install). A respring is
   required after installing.

> Building locally (if you do have a Mac + Theos): `cd tweaks/LegacyHTML &&
> make package && make install` (set `THEOS_DEVICE_IP` first).

## How to use

### locktimeX on the Lock Screen (LegacyHTML)
- After install + respring, go to **Settings → LegacyHTML**.
- It's enabled by default and shows the bundled `locktimeX` clock on your
  Lock Screen.
- To add your own widgets: copy any HTML widget folder to
  `/var/mobile/Library/LegacyHTML/<name>/` (must contain `index.html`), then
  type `<name>` in **Widget Folder** in Settings.
- Your downloaded `locktimeX` is exactly this kind of HTML widget — drop it in
  that folder and LegacyHTML will display it.

### Hide apps (HideMyApps)
- **Settings → HideMyApps → Apps to hide**, e.g.
  `com.apple.tips,com.apple.mobilemail`.
- Respring to apply. Toggle **Enable** off to bring everything back.

### Dark mode (DarkMode)
- **Settings → DarkMode → Enable**. Respring to apply everywhere.
- iOS 9 has no native dark mode, so this is heuristic — most system UI and many
  apps go dark, but a few apps that paint their own colors may not be fully
  covered.

## Tuning / troubleshooting

- **HideMyApps is the most experimental piece.** iOS 9's icon model is private
  and its exact method names differ slightly between 9.0 and 9.3.6. The hooks
  use the common iOS 9 selectors (`addIcon:`, `importIcon:`,
  `applicationIconForDisplayIdentifier:`, `visibleIconIdentifiers`). If an app
  still shows after a respring, check those names in
  `tweaks/HideMyApps/Headers/SBIconModel.h` and adjust to match your exact
  firmware (a `class-dump` of `/System/Library/CoreServices/SpringBoard.app`
  tells you the real selectors).
- **DarkMode** covers backgrounds + text via public UIKit. For deeper theming
  (e.g. in-app webviews, canvas-drawn UI) you'd need per-app work.
- **LegacyHTML** uses a transparent `UIWebView` overlay. If the clock sits
  behind the native lock-clock, change the window level in `Tweak.xm`
  (`UIWindowLevelStatusBar + 1`).

## Existing alternatives (work right now on iOS 9, 32-bit)

If you want something already finished before compiling these:
- **LockHTML / Cydget** — older widget engines that do run on 32-bit iOS 9 and
  can display HTML lockscreen widgets (Cydget is by Saurik).
- **Springtomize 2/3** — has a built-in hide-apps feature for iOS 9.
- **Eclipse (iOS 9 version) / Nightmode9** — dark-mode tweaks for iOS 9.

These repos are **starting points + a working build pipeline** so you (and
anyone with a Mac) can compile, tweak, and improve them for your exact device.

## License

Source code here is provided as-is for learning and personal use on your own
jailbroken device.
