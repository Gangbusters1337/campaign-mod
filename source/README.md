# Source Code Reference (Read-Only Mirror)

> [!IMPORTANT]
> **This folder is for reading and auditing the mod's source code — it is NOT an installer.**
> Do **not** click **Code → Download ZIP** on GitHub to install the mod. Download the packaged release (`Titanfall2-Campaign-Mod-v1.zip`) from the [v1 Release page](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1) instead.

All files in this folder are exact copies of the plain-text scripts shipped inside `Titanfall2-Campaign-Mod-v1.zip`, published here so anyone can inspect what the installer and mod do right in the browser before downloading.

## Folder Structure

### [`installer/`](installer/)
Plain-text Windows installer, verifier, and uninstaller scripts:
- [`Titanfall-Campaign-Installer.ps1`](installer/Titanfall-Campaign-Installer.ps1) — Main PowerShell script. Auto-detects Steam, EA App/Origin, or standalone `Titanfall2.exe`, copies files into `Titanfall 2\tools\CampaignEnemyMultiplier-Playtest\Icepick`, SHA-256 verifies every file against [`PAYLOAD_MANIFEST.json`](installer/PAYLOAD_MANIFEST.json), sets `HKCU:\SOFTWARE\TitanfallIcepick\InstallPath`, creates the Desktop shortcut, and launches Icepick. **Makes zero internet/network requests.**
- [`INSTALL.bat`](installer/INSTALL.bat), [`VERIFY.bat`](installer/VERIFY.bat), [`UNINSTALL.bat`](installer/UNINSTALL.bat) — 5-line batch wrappers that invoke `Titanfall-Campaign-Installer.ps1` with `-Action Install`, `-Action Verify`, or `-Action Uninstall`.
- [`PAYLOAD_MANIFEST.json`](installer/PAYLOAD_MANIFEST.json) — SHA-256 checksums for all 172 payload files installed by `INSTALL.bat`.
- [`BUILD_INFO.json`](installer/BUILD_INFO.json) — Build metadata and SHA-256 hashes for the bundled Icepick runtime files.
- [`THIRD_PARTY_NOTICES.txt`](installer/THIRD_PARTY_NOTICES.txt) — MIT license notices for Icepick and `Newtonsoft.Json`.

### [`mod/Campaign.EnemyMultiplier/`](mod/Campaign.EnemyMultiplier/)
Plain-text Titanfall 2 Squirrel scripts and weapon/impact configs for the campaign overhaul:
- [`mod.json`](mod/Campaign.EnemyMultiplier/mod.json) — Icepick mod manifest registering the client and server callbacks.
- [`scripts/vscripts/`](mod/Campaign.EnemyMultiplier/scripts/vscripts/) — Campaign encounter overhaul, armory box hologram UI, pistol cycling, and mission scripts (`.nut` / `.gnut`).
- [`scripts/weapons/`](mod/Campaign.EnemyMultiplier/scripts/weapons/) & [`scripts/impacts/`](mod/Campaign.EnemyMultiplier/scripts/impacts/) — Weapon and impact definition files (`.txt`).

## What Is Only in the Release Zip (and Why)

Binary files are intentionally kept out of git and distributed only in the [Release archive](https://github.com/Gangbusters1337/campaign-mod/releases/tag/v1). Every file in the zip can be hash-checked against [`PAYLOAD_MANIFEST.json`](installer/PAYLOAD_MANIFEST.json):

| File in Release Zip | Type | Purpose & Upstream Source | SHA-256 (`v1`) |
| --- | --- | --- | --- |
| `Titanfall-2-Icepick.exe` | `.exe` (only `.exe` in the zip) | Open-source **Titanfall 2 Icepick** singleplayer mod launcher ([Titanfall-Mods/Titanfall-2-Icepick](https://github.com/Titanfall-Mods/Titanfall-2-Icepick), MIT). Starts `Titanfall2.exe` and loads the modding SDK. | `f94288a80651ab0842490eb85b25ada122b09baee1996c86e6f28c35c2251c7d` |
| `TTF2SDK.dll` | `.dll` (C++ SDK) | Custom build of the open-source **TTF2SDK** modding DLL ([Titanfall-Mods/TTF2SDK](https://github.com/Titanfall-Mods/TTF2SDK), MIT) with campaign/armory model hooks. Injected into `Titanfall2.exe` by Icepick so the game can load custom singleplayer scripts. | `452cce9c189bc80da19880b06b57bdf35cf76dcc1c4fece090be6e845be24816` |
| `Newtonsoft.Json.dll` | `.dll` (.NET library) | Standard open-source JSON library ([JamesNK/Newtonsoft.Json](https://github.com/JamesNK/Newtonsoft.Json), MIT) used by Icepick to parse `mod.json` and settings. | `f58c374ffcaae4e36d740d90fbf7fe70d0abb7328cd9af3a0a7b70803e994ba4` |
| `Icepick.Framework/`, `models/`, `pakcache.dat`, `campaign-playtest.ico` | Framework scripts & binary assets | Upstream [Icepick-Core-Mods](https://github.com/Titanfall-Mods/Icepick-Core-Mods) framework, `.mdl` weapon/armory models, pak cache, and shortcut icon. | See [`PAYLOAD_MANIFEST.json`](installer/PAYLOAD_MANIFEST.json) |

## Why It Can Look Like "Multiple EXEs"

There is only **one `.exe`** (`Titanfall-2-Icepick.exe`) in the package. When you double-click `INSTALL.bat`, Windows runs a short chain of built-in tools:

1. `INSTALL.bat` (`cmd.exe`) calls `powershell.exe` on `Titanfall-Campaign-Installer.ps1`.
2. If Titanfall 2 is in `Program Files`, the script requests UAC elevation once (`powershell.exe -Verb RunAs`) so it can create `Titanfall 2\tools\CampaignEnemyMultiplier-Playtest\Icepick`.
3. Once verified, it launches `Titanfall-2-Icepick.exe`, which starts `Titanfall2.exe` and injects `TTF2SDK.dll` (the same mechanism used by standard Icepick and Northstar builds).
