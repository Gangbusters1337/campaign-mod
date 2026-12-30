# Titanfall 2: Campaign Combat Overhaul (v1)

A singleplayer campaign mod for Titanfall 2 built on Icepick, turning the campaign into almost non-stop action from start to finish with glowing weapon armory boxes across every mission.

**[Download v1 (Latest Release)](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1)**

![Armory Box Hologram](assets/armory-hologram.jpg)

## What it adds

### Almost non-stop action across every mission
- Way more enemies across the entire campaign (Crash Site through The Fold Weapon), with hand-placed reinforcements, more active runners/flanking, ambush groups, and extra waves filling in quiet stretches.
- Added new drone waves on wallruns, waiting sections, and 4 plasma drones at the top of the dish tower in The Beacon.
- Tuned mission by mission through full playthroughs so checkpoints, triggers, scripted sequences, and doors don't break.
- Added a mid-climb checkpoint halfway up the Climb Dish tower in The Beacon and fixes for a few vanilla bugs/softlocks.

### Weapon armory boxes across the campaign
- Glowing Pelican cases placed throughout every mission (including on the Malta ship in The Ark, moving with the ship).
- Opening a box pops up a 3D hologram menu without locking your camera (controller and keyboard/mouse supported).
- Pick from 16 weapons, working optics (including reticles on Wingman / Wingman Elite), 2 mods, and ammo refills on any level.

### Weapon tweaks
- Hold `2` or `3` (or `Y` / `Triangle` on controller) for `0.75s` to cycle your pistols.
- Walking over dropped weapons refills ammo across weapon types.

## Install (3 steps)

1. Close **Titanfall 2** and **Icepick**.
2. Download and **extract** `Titanfall2-Campaign-Mod-v1.zip` from the [v1 Release page](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1).
3. Double-click **`INSTALL.bat`** (extract first, don't run from inside the zip preview).

The installer auto-detects Steam, EA App/Origin, and standalone installs, verifies all 172 files, creates a red Pilot helmet Desktop shortcut (`Titanfall 2 - Campaign Playtest`), and opens Icepick automatically. Click **Campaign** inside Icepick to play.

- **Verify files:** `Files\VERIFY.bat`
- **Uninstall:** `Files\UNINSTALL.bat`

## Controls

- **Armory boxes:** Walk up to a glowing case and press **Use** to open the 3D hologram menu. Browse left/right, select to pick optics/mods or equip, and back out to close.
- **Pistol cycling:** Short press `1` / `2` for normal weapon switching (your custom keybinds are preserved). Hold `2` or `3` (or `Y` / `Triangle`) for `0.75s` to cycle carried pistols.

## FAQ

**Does this touch multiplayer or Northstar?**
No. Singleplayer campaign only. It installs into its own separate folder (`Titanfall 2\tools\CampaignEnemyMultiplier-Playtest\Icepick`) and never touches base game files, saves, keybinds, multiplayer, or Northstar.

**Does it work on Steam and EA App?**
Yes. Supports Steam, EA App/Origin, and standalone installs.

**Why did Windows SmartScreen / Defender warn me?**
This mod uses Icepick (`TTF2SDK.dll`) to load singleplayer scripts into `Titanfall2.exe` plus an unsigned `.bat` installer, which commonly triggers false positives just like normal Icepick builds. You can check the SHA-256 hash below.

**Upgrading from an older beta?**
`INSTALL.bat` backs up any previous install automatically. If upgrading mid-chapter, use **Mission Select** if `Continue` acts weird.

## SHA-256 Checksum (`v1`)

| File | Size | SHA-256 |
| --- | --- | --- |
| `Titanfall2-Campaign-Mod-v1.zip` | 30.6 MB | `4723c32001a2f3a8cac4dec533993f8c0a132ec09de43758a1cb139cfe748367` |

```powershell
Get-FileHash .\Titanfall2-Campaign-Mod-v1.zip -Algorithm SHA256
```

## Credits

Built on the open-source **Titanfall 2 Icepick** / **TTF2SDK** framework (see `Files\THIRD_PARTY_NOTICES.txt` inside the package). Requires an owned PC copy of Titanfall 2.
