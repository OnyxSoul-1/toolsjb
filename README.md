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

## Install with Cydia (easiest)

This repo is also a **Cydia source** (apt repository), published with GitHub
Pages by the "Publish Cydia Repo" workflow (`.github/workflows/cydia-repo.yml`,
which builds the tweaks and generates `Packages`/`Release` with
`scripts/make_apt_repo.py`).

**Add this source in Cydia:**

```text
https://onyxsoul-1.github.io/toolsjb/
```

1. In Cydia go to **Sources → Edit → Add**, paste the URL above, tap
   **Add Source**, wait for it to finish, then tap **Return to Cydia**.
2. Search for **LegacyHTML**, **HideMyApps**, or **DarkMode** and install.
3. Respring after installing.

> This is a small unsigned repo, so Cydia may show a signature warning —
> that is normal and the packages still install.
>
> Maintainer one-time setup: in the GitHub repo go to
> **Settings → Pages → Build and deployment → Source: GitHub Actions**, then
> run **Actions → Publish Cydia Repo → Run workflow** once. After that the
> link above is live (and stays live: every push rebuilds and republishes it).

## Install with Filza (.deb files, no Cydia source needed)

The "Build Legacy iOS Tweaks" workflow (`.github/workflows/build.yml`)
compiles all three tweaks in the cloud using Theos and uploads the `.deb`
packages as **downloadable artifacts**.

1. Open the latest successful run:
   **Actions → "Build Legacy iOS Tweaks"** on GitHub.
2. Download the **`legacy-ios-tweaks-debs`** artifact (a zip with three
   `.deb` files) and unzip it.
3. Get the `.deb` files onto your iPad: **Dropbox**, AirDrop, iCloud Drive,
   USB, or Filza's own Wi-Fi file sharing.
4. In **Filza**, tap a `.deb` file → **Install** (top-right) → wait for it to
   finish → **Done**. Repeat for each tweak.
5. **Respring** (Cydia shows a "Restart SpringBoard" button after an
   install, or just reboot the iPad).

### Add LockTime26 (or any widget) with Filza

Widgets like LockTime26 are plain HTML folders, not `.deb` packages, so
Cydia can't install them — copy them with Filza:

1. Unzip the LockTime26 download in Filza (tap the `.zip` → **Extract**).
2. Open the inner widget folder — the one containing `index.html`
   (for LockTime26 from GitHub that is
   `LockTime26-main/var/mobile/Library/iWidgets/LockTime26/`).
3. Tap the folder's **•••** menu → **Copy**. Go to
   `/var/mobile/Library/LegacyHTML/` and **Paste**. (No folder there yet?
   Tap **+** in Filza to create `LockTime26` first and copy the *files*
   inside it instead.)
4. Check the final path is
   `/var/mobile/Library/LegacyHTML/LockTime26/index.html`, and that the
   font files (`.ttf` / `.otf`) came along too.
5. In **Settings → LegacyHTML**, set **Widget Folder** to `LockTime26`
   (exact name) and respring.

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
