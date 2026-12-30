# Titanfall 2 Campaign Mod — v1

A full-campaign single-player overhaul for **Titanfall 2**, built on a custom **Icepick** runtime.

**[Download v1 (Latest Release)](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1)**

---

## Features

### 3D Holographic Weapon Armory Cases
- Interactive Pelican weapon cases placed throughout every mission (including moving-ship tracking on *The Ark / Malta*).
- Animated open lids, emitter light cones, and a 3D hologram carousel that never locks your camera.
- Swap between **16 curated weapons**, working **optics**, **dual mods**, and **ammo refills** on any level.

### Full-Campaign Encounter Overhaul
- Hand-authored enemy additions, active runners, flanking waves, and reworked pacing across the whole campaign.
- Covers *Crash Site*, *Blood and Rust*, *Into the Abyss*, *Effect and Cause*, *The Beacon*, *The Ark*, and *The Fold Weapon*.
- Smarter drone waves (approach, waiting, wallrun, and top-tower plasma drones) plus a new mid-climb checkpoint on *The Beacon*'s Climb Dish tower.

### Quality-of-Life & Weapons
- **Quick Pistol Cycling:** Hold `2` or `3` (or controller `Y` / `Triangle`) for `0.75s` to cycle carried supported pistols.
- **Wingman Elite** carries over cleanly between chapters, with working optic reticles.
- Walking over dropped weapons resupplies ammo across weapon types.

### Clean & Reversible Install
- Installs into its own isolated folder alongside Titanfall 2 with a custom red Pilot-helmet Desktop shortcut.
- Never modifies base game files, campaign saves, key bindings, multiplayer, or Northstar.

---

## Install (3 Steps)

1. Close **Titanfall 2** and **Icepick**.

2. Download and **extract** `Titanfall2-Campaign-Mod-v1.zip` from the [v1 Release page](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1).

3. Double-click **`INSTALL.bat`** *(extract first — don't run from inside the zip preview)*.

The installer auto-detects Steam, EA App/Origin, and standalone installs, verifies all `172` files, creates a Desktop shortcut, and opens Icepick automatically. Click **Campaign** inside Icepick to play.

- **Verify files:** `Files\VERIFY.bat`
- **Uninstall cleanly:** `Files\UNINSTALL.bat`

---

## Controls

- **Armory Cases:** Press **Use** on a glowing case to open the hologram menu. Browse left/right, select to pick optics/mods or equip, and back out to close.

- **Pistol Cycling:** Short press `1` / `2` for normal weapon switching. Hold `2` or `3` (or `Y` / `Triangle`) for `0.75s` to cycle supported sidearms.

---

## FAQ

**Does this touch multiplayer or Northstar?**
No — strictly single-player campaign only. It installs in a separate folder (`Titanfall 2\tools\CampaignEnemyMultiplier-Playtest\Icepick`) and leaves base files, saves, multiplayer, and Northstar completely untouched.

**Steam & EA App supported?**
Yes — supports Steam, EA App/Origin, and standalone installs.

**Why did Windows SmartScreen / Defender warn me?**
Like standard **Icepick** releases, this injects `TTF2SDK.dll` into `Titanfall2.exe` for single-player scripts and uses an unsigned `.bat` installer, which commonly triggers false-positive warnings. You can verify the exact SHA-256 checksum below.

**Upgrading from an older beta?**
`INSTALL.bat` backs up any previous install automatically. If upgrading mid-chapter, use **Mission Select** if `Continue` behaves unexpectedly.

---

## Checksum (`v1`)

| File | Size | SHA-256 |
| --- | --- | --- |
| `Titanfall2-Campaign-Mod-v1.zip` | 30.6 MB | `4723c32001a2f3a8cac4dec533993f8c0a132ec09de43758a1cb139cfe748367` |

```powershell
Get-FileHash .\Titanfall2-Campaign-Mod-v1.zip -Algorithm SHA256
```

---

## Credits

Built on the open-source **Titanfall 2 Icepick** / **TTF2SDK** framework (see `Files\THIRD_PARTY_NOTICES.txt` inside the package). Requires a legitimately owned PC copy of Titanfall 2.