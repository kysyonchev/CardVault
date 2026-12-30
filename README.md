<div align="center">

<!-- LOGO: add docs/images/logo.png -->
<img src="img/icon.png" alt="CardVault logo" width="128">

# CardVault

**Camera card backups with verification, right from your Mac’s menu bar.**

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange?logo=swift&logoColor=white)
![Status](https://img.shields.io/badge/status-beta-yellow)
![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Privacy](https://img.shields.io/badge/data%20collected-none-brightgreen)

[Download](https://github.com/YOUR-USERNAME/CardVault/releases) · [Report a bug](https://github.com/YOUR-USERNAME/CardVault/issues)

<!-- HERO: add a screenshot or GIF of a backup running -->
<img src="img/Backing_up.gif" alt="CardVault backing up a card" width="720">

</div>

## Why CardVault?

I take photos, and I wanted a simple way to get a card safely onto my drives before formatting it.

## Features

- 💾 **Multiple drives:** back up to every drive you switch on, and CardVault remembers them.
- ✅ **Verification:** each new copy is read back and compared using SHA-256.
- 🛡️ **Careful by design:** it only reads your card and never overwrites existing files.
- 🗂️ **Your folders:** name them with `{date}`, `{project}` and `{card}`.
- ⚡ **Automation:** optional auto-backup and eject.
- 🖼️ **Viewer:** browse thumbnails from cards and past backups.
- 🔒 **Private:** no accounts, tracking or network connections.

Hidden files are not copied.

## Screenshots

| Menu | Viewer | Settings |
|:---:|:---:|:---:|
| <img src="img/Insert.png" alt="Menu" width="240"> | <img src="img/Viewer.png" alt="Viewer" width="240"> | <img src="img/Settings.png" alt="Settings" width="240"> |
||Pictures in Viewer photo are copyright free and are not mine.

## Install

1. Download the `.dmg` from [Releases](https://github.com/YOUR-USERNAME/CardVault/releases).
2. Drag **CardVault** to **Applications** and open it.
3. This beta is not notarized. If macOS blocks it, go to **System Settings → Privacy & Security** and choose **Open Anyway**.

## Use

1. Plug in your backup drives and switch them on.
2. Insert a card and name the project.
3. Press **Back up now** and wait for the green result.

## Build from source

```sh
xcode-select --install
git clone https://github.com/YOUR-USERNAME/CardVault.git
cd CardVault
./build.sh
```

## Disclaimer

CardVault is a not official software, provided without warranty. Keep your card until you have checked your copies.

---

<div align="center">
Made by Yani · 📷 <a href="https://instagram.com/YOUR-HANDLE">Follow my photography @con.tru_lens</a>
</div>
