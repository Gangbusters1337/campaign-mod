# Titanfall 2 Campaign Mod (v1)

A full-campaign single-player gameplay overhaul for **Titanfall 2** built on a custom **Icepick** runtime — featuring expanded enemy encounters across every mission, smarter combat pacing and drone waves, **3D Holographic Weapon Armory Cases** placed throughout the campaign, and quick pistol cycling.

> **Download latest (`v1`):** [Releases → `v1`](https://github.com/Gangbusters1337/campaign-mod/releases/latest)

---

## Highlights

- **Full-Campaign Encounter Overhaul:** Hand-authored enemy additions, improved unit variety, active runners, flanking waves, and tuned combat pacing across the entire single-player campaign (*Crash Site*, *Blood and Rust*, *Into the Abyss*, *Effect and Cause*, *The Beacon*, *The Ark / Malta*, and *The Fold Weapon*).
- **3D Holographic Weapon Armory Cases:** Interactive Pelican armory cases placed throughout every mission (including moving-ship tracking on *The Ark / Malta*) with animated open lids, emitter light cones, and a 3D hologram weapon carousel — swap between **16 curated weapons**, working **optics**, **dual mods**, and **ammo refills** on any level without locking your camera.
- **Smarter Drones & Pacing:** Added waiting/approach/wallrun/top-tower drone waves, drone pressure-yielding when close ground fights get intense, and a mid-climb checkpoint on *The Beacon*'s Climb Dish tower.
- **Quick Pistol Cycling & Resupply:** Hold `2` or `3` (or controller `Y` / `Triangle`) for `0.75s` to cycle supported sidearms (with Wingman Elite carry-over between levels and ammo resupply over dropped weapons).
- **Clean, Reversible Install:** Installs into its own isolated folder alongside Titanfall 2 with a custom red Pilot-helmet Desktop shortcut — never modifies base game files, campaign saves, or key bindings.

---

## Installation (3 Steps)

1. Close **Titanfall 2** and **Icepick** if running.
2. Download and **extract** `Titanfall2-Campaign-Mod-v1.zip` from the [v1 Release page](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1).
3. Double-click **`INSTALL.bat`** (do not run from inside the zip preview).

The installer auto-detects Steam, EA App/Origin, and standalone Titanfall 2 installs (or opens a file picker for `Titanfall2.exe`), SHA-256 verifies all `172` files, creates a Desktop shortcut, and launches Icepick automatically. Click **Campaign** inside Icepick to play.

> **Verify or Uninstall:** Run `Files\VERIFY.bat` to hash-check your installation, or `Files\UNINSTALL.bat` to cleanly remove it (moved to a recoverable backup).

---

## Controls

- **Armory Cases:** Walk up to a glowing Pelican case and press **Use** to open the 3D hologram selector. Browse left/right, select to pick optics/mods or equip, and back out to close.
- **Pistol Cycling:** Short press `1` / `2` for normal weapon switching (your custom bindings are preserved). Hold `2` or `3` (or controller `Y` / `Triangle`) for `0.75s` to cycle carried supported pistols.

---

## FAQ & Safety

- **Is this single-player only? Will it affect multiplayer or Northstar?**
  Strictly **single-player campaign only**. It installs in a completely separate folder (`Titanfall 2\tools\CampaignEnemyMultiplier-Playtest\Icepick`) and never touches base game files, saves, settings, multiplayer, or an existing Northstar install.
- **Does it work with Steam and EA App?**
  Yes — supports Steam, EA App/Origin, and standalone installations.
- **Why did Windows SmartScreen / Defender warn me?**
  This mod uses a custom **Titanfall 2 Icepick** launcher (`Titanfall-2-Icepick.exe` + `TTF2SDK.dll`) which injects the single-player script mod into `Titanfall2.exe` at launch, and `INSTALL.bat` is unsigned. Process injection + unsigned `.bat` installers commonly trigger false-positive SmartScreen/AV warnings (standard for Icepick mods). You can verify the exact SHA-256 checksum below against the release asset.
- **Upgrading from an older beta?**
  Running `INSTALL.bat` automatically backs up any previous install before replacing it. If upgrading mid-chapter, use **Mission Select** for your current chapter if `Continue` behaves unexpectedly.

---

## Checksum (`v1`)

| File | Size | SHA-256 |
| --- | --- | --- |
| `Titanfall2-Campaign-Mod-v1.zip` | 30.6 MB | `4723c32001a2f3a8cac4dec533993f8c0a132ec09de43758a1cb139cfe748367` |

Verify in PowerShell:
```powershell
Get-FileHash .\Titanfall2-Campaign-Mod-v1.zip -Algorithm SHA256
```

---

## Credits

Built on the open-source **Titanfall 2 Icepick** / **TTF2SDK** framework (see `Files\THIRD_PARTY_NOTICES.txt` inside the package). Requires a legitimately owned copy of Titanfall 2 on PC.