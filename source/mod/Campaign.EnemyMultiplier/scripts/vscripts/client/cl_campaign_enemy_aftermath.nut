global function CampaignEnemyMultiplier_ClientAftermathInit
global function ServerCallback_CampaignBTBoardingPrompt
global function ServerCallback_CampaignArmoryOpen
global function CampaignArmory_IsOpen

const int CAMPAIGN_RAGDOLL_MAX_COUNT = 16
const int CAMPAIGN_IMPORTANT_RAGDOLL_MAX_COUNT = 4
const float CAMPAIGN_RAGDOLL_FORCE_FADE_SECONDS = 20.0

struct
{
	array<var> boardingPromptRuis
	int boardingPromptGeneration = 0
	bool boardingPromptArmed = false
	// Armory carousel (2026-11-17)
	bool armoryButtonsReady = false
	bool armoryOpen = false
	entity armoryCrate
	bool armorySecondary = false
	int armoryIndex = 0
	int armoryStage = 0 // 0 weapons, 1 attachments
	int armoryRow = 0
	array<int> armoryPicks
	int armoryLaidOutStage = -1
	float armoryBob = 0.0
	bool armoryPanelRelayout = false
	bool armoryViewBehind = false // the viewer is behind the panel: every element is drawn on its mirrored plane
	entity armoryBulbLight // small cyan light over the emitter bulb while the panel is up
	table<string, string> armoryMutedJumpKeys // console key name -> binding it had before the box opened
	table<entity, array<var> > armoryGleamRuis // closed box -> latch gleam elements
	table<entity, array<var> > armoryGleamTopos
	array<var> armoryRuis
	bool armoryWorldPanel = false
	entity armoryHumCrate
	float armoryPanelYaw = 0.0
	float armoryCaseTop = 40.0
	int armoryPanelGeneration = 0
	table<string, var> armoryPanelRuis
	array<var> armoryPanelTopos
	table<string, var> armoryPanelTopoByKey
	table<string, array<float> > armoryPanelLayout
	table<string, float> armoryPanelAlpha
} file

void function CampaignEnemyMultiplier_ClientAftermathInit()
{
	// Preserve a visible but bounded aftermath. Removal remains enabled so old
	// corpses still retire rather than accumulating for the entire mission.
	SetConVarInt( "cl_ragdoll_maxcount", CAMPAIGN_RAGDOLL_MAX_COUNT )
	SetConVarInt( "g_ragdoll_important_maxcount", CAMPAIGN_IMPORTANT_RAGDOLL_MAX_COUNT )
	SetConVarFloat( "cl_ragdoll_force_fade_time", CAMPAIGN_RAGDOLL_FORCE_FADE_SECONDS )

	printt(
		"[CampaignEnemyMultiplier] aftermath limits: ragdolls =",
		GetConVarInt( "cl_ragdoll_maxcount" ),
		"important =",
		GetConVarInt( "g_ragdoll_important_maxcount" ),
		"forced fade seconds =",
		GetConVarFloat( "cl_ragdoll_force_fade_time" )
	)
	if ( !file.armoryButtonsReady )
	{
		file.armoryButtonsReady = true
		RegisterButtonPressedCallback( BUTTON_DPAD_LEFT, CampaignArmory_Prev )
		RegisterButtonPressedCallback( BUTTON_DPAD_RIGHT, CampaignArmory_Next )
		RegisterButtonPressedCallback( BUTTON_DPAD_DOWN, CampaignArmory_Down )
		RegisterButtonPressedCallback( BUTTON_DPAD_UP, CampaignArmory_Up ) // attachment rows; LB+Up placement is ignored while open
		RegisterButtonPressedCallback( BUTTON_A, CampaignArmory_Take ) // DS4 X
		RegisterButtonPressedCallback( BUTTON_B, CampaignArmory_Back ) // DS4 O
		RegisterButtonPressedCallback( KEY_LEFT, CampaignArmory_Prev )
		RegisterButtonPressedCallback( KEY_RIGHT, CampaignArmory_Next )
		RegisterButtonPressedCallback( KEY_DOWN, CampaignArmory_Down )
		RegisterButtonPressedCallback( KEY_UP, CampaignArmory_Up )
		RegisterButtonPressedCallback( KEY_ENTER, CampaignArmory_Take )
		RegisterButtonPressedCallback( KEY_BACKSPACE, CampaignArmory_Back )
	}
	thread CampaignArmory_RecoverJumpKeys()
	thread CampaignArmory_GleamThink()
}

// ===== Armory carousel (user design, 2026-11-17) =====
// "on screen carousel with weapon icon, and press down to pick secondaries carousel".
// Revised after play: the server opens the box and hides its prompt; this client draws a large
// hologram panel attached to the open case (weapon icons, names, controls, light cone, opening
// expand and flicker) and forwards input. Left/Right browse, Up/Down
// switches primary/secondary, X (A) takes, O (B) backs out ("taking should be ds4 x ...
// o ... to back out"). Walking away also closes it (server side).
// KEEP IN SYNC with CampaignArmory_Weapons / CampaignArmory_ModelOnMap on the server.
array<string> function CampaignArmory_ClientWeapons( bool secondary )
{
	array<string> names = [ "mp_weapon_g2", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_vinson", "mp_weapon_car", "mp_weapon_r97", "mp_weapon_alternator_smg",
		"mp_weapon_hemlok_smg", "mp_weapon_lmg", "mp_weapon_esaw", "mp_weapon_shotgun", "mp_weapon_mastiff",
		"mp_weapon_doubletake", "mp_weapon_dmr", "mp_weapon_sniper" ]
	if ( secondary )
		names = [ "mp_weapon_semipistol", "mp_weapon_autopistol", "mp_weapon_wingman", "mp_weapon_wingman_n", "mp_weapon_shotgun_pistol" ]
	string map = GetMapName()
	array<string> result = []
	foreach ( string name in names )
		if ( CampaignArmory_ClientModelOnMap( name, map ) )
			result.append( name )
	return result
}

// Kept as the single place to exclude a weapon from a level if one ever misbehaves there.
bool function CampaignArmory_ClientModelOnMap( string weapon, string map )
{
	// Every curated weapon's definition and models ship with this mod (Deploy nativeAssetPaths,
	// reviews/armory-shipped-weapons.json), so all are available on every level.
	return true
}

string function CampaignArmory_Name( string weapon )
{
	string label = weapon
	try
	{
		// Full names ("G2A5", not the short "G2", which the user could not find in the box).
		label = Localize( expect string( GetWeaponInfoFileKeyField_Global( weapon, "printname" ) ) )
	}
	catch ( nameError ) {}
	// Shipped weapons whose names may not be in this level's localisation.
	if ( label.find( "#" ) == 0 || label == weapon )
	{
		if ( weapon == "mp_weapon_g2" ) label = "G2A5"
		else if ( weapon == "mp_weapon_wingman_n" ) label = "Wingman Elite"
		else if ( weapon == "mp_weapon_alternator_smg" ) label = "Alternator"
		else if ( weapon == "mp_weapon_dmr" ) label = "Longbow DMR"
		else if ( weapon == "mp_weapon_wingman" ) label = "Wingman B3"
		else if ( weapon == "mp_weapon_semipistol" ) label = "P2016"
	}
	return label
}

// ----- Attachments: KEEP IN SYNC with the server copies in campaign_enemy_multiplier.nut -----
array<string> function CampaignArmory_OpticCatalog()
{
	array<string> optics = [ "iron_sights", "hcog", "holosight", "redline_sight", "aog", "threat_scope", "scope_4x" ]
	return optics
}

array<string> function CampaignArmory_ModCatalog()
{
	array<string> mods = [ "", "extended_ammo", "pas_fast_reload", "pas_fast_ads", "pas_fast_swap", "pas_run_and_gun", "stabilizer", "ricochet" ]
	return mods
}

string function CampaignArmory_ModSpec( string weapon )
{
	switch ( weapon )
	{
		case "mp_weapon_rspn101":
		case "mp_weapon_hemlok":
		case "mp_weapon_vinson":
		case "mp_weapon_g2":
			return " iron_sights hcog redline_sight threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
		case "mp_weapon_car":
		case "mp_weapon_r97":
		case "mp_weapon_hemlok_smg":
		case "mp_weapon_shotgun":
		case "mp_weapon_mastiff":
			return " iron_sights holosight redline_sight threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
		case "mp_weapon_alternator_smg":
			return " iron_sights hcog holosight redline_sight threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
		case "mp_weapon_lmg":
			return " iron_sights holosight redline_sight aog threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
		case "mp_weapon_esaw": // its holosight only changes zoom (no sight), 2026-11-18
			return " iron_sights redline_sight aog threat_scope extended_ammo pas_fast_ads pas_fast_swap pas_run_and_gun "
		case "mp_weapon_doubletake":
			return " iron_sights threat_scope scope_4x extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap stabilizer ricochet "
		case "mp_weapon_dmr":
			return " iron_sights threat_scope scope_4x extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap stabilizer "
		case "mp_weapon_sniper":
			return " iron_sights threat_scope scope_4x extended_ammo pas_fast_ads pas_fast_swap stabilizer ricochet "
		case "mp_weapon_semipistol":
		case "mp_weapon_autopistol":
			return " extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
		// Pistols, 2026-11-18 ("i want scopes to work"): their view models carry the HCOG Ranger and Threat
		// Scope screens, and the shipped weapon files now define those reticles. No HCOG Classic mesh.
		case "mp_weapon_wingman":
			return " iron_sights redline_sight threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
		case "mp_weapon_wingman_n":
			return " iron_sights redline_sight threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun ricochet "
		case "mp_weapon_shotgun_pistol":
			return " iron_sights threat_scope extended_ammo pas_fast_reload pas_fast_ads pas_fast_swap pas_run_and_gun "
	}
	return ""
}

bool function CampaignArmory_Supports( string weapon, string mod )
{
	return mod == "" || CampaignArmory_ModSpec( weapon ).find( " " + mod + " " ) != null
}

bool function CampaignArmory_RowAvailable( string weapon, int row )
{
	int count = 0
	if ( row == 0 )
	{
		foreach ( string optic in CampaignArmory_OpticCatalog() )
			if ( optic != "iron_sights" && CampaignArmory_Supports( weapon, optic ) )
				count++
		return count > 0
	}
	foreach ( string mod in CampaignArmory_ModCatalog() )
		if ( mod != "" && CampaignArmory_Supports( weapon, mod ) )
			count++
	return count >= row
}

// Player-facing names (Titanfall 2 multiplayer loadout names).
string function CampaignArmory_ModName( string mod, string weapon )
{
	bool scoped = weapon == "mp_weapon_sniper" || weapon == "mp_weapon_dmr" || weapon == "mp_weapon_doubletake"
	switch ( mod )
	{
		case "iron_sights": return scoped ? "Standard Scope" : "Iron Sights"
		case "hcog": return "HCOG Classic"
		case "holosight": return "Holo"
		case "redline_sight": return "HCOG Ranger"
		case "aog": return "AOG 2x-4x"
		case "threat_scope": return "Threat Scope"
		case "scope_4x": return "Variable Zoom"
		case "extended_ammo": return "Extended Mag"
		case "pas_fast_reload": return "Speedloader"
		case "pas_fast_ads": return "Gun Ready"
		case "pas_fast_swap": return "Quickswap"
		case "pas_run_and_gun": return "Gunrunner"
		case "stabilizer": return "Stabilizer"
		case "ricochet": return "Ricochet"
	}
	return "None"
}

bool function CampaignArmory_IsOpen()
{
	return file.armoryOpen
}

// SERVER -> CLIENT: box state after open and after every input; crateHandle -1 closes.
// state: bit 0 secondary, bit 1 attachment stage, bits 2-3 row, then 4 bits per optic/mod/mod pick.
void function ServerCallback_CampaignArmoryOpen( int crateHandle, int state, int index, int yaw, int caseTop )
{
	if ( crateHandle == -1 )
	{
		CampaignArmory_Close()
		return
	}
	entity crate = GetEntityFromEncodedEHandle( crateHandle )
	if ( !IsValid( crate ) )
		return
	bool opening = !file.armoryOpen || file.armoryCrate != crate
	if ( opening )
		CampaignArmory_Close()
	file.armoryCrate = crate
	file.armoryOpen = true
	file.armorySecondary = ( state & 1 ) == 1
	file.armoryStage = ( state >> 1 ) & 1
	file.armoryRow = ( state >> 2 ) & 3
	file.armoryPicks = [ ( state >> 4 ) & 15, ( state >> 8 ) & 15, ( state >> 12 ) & 15 ]
	file.armoryIndex = index
	file.armoryPanelYaw = float( yaw )
	file.armoryCaseTop = float( caseTop )
	if ( opening )
	{
		CampaignArmory_MuteJumpKeys()
		CampaignArmory_ClearGleams() // frees their topologies before the panel takes 54
		CampaignArmory_BuildPanel()
	}
	CampaignArmory_Refresh()
}

void function CampaignArmory_Close()
{
	CampaignArmory_RestoreJumpKeys()
	if ( IsValid( file.armoryHumCrate ) )
		StopSoundOnEntity( file.armoryHumCrate, ARMORY_SOUND_HUM )
	file.armoryHumCrate = null
	file.armoryOpen = false
	file.armoryStage = 0
	file.armoryLaidOutStage = -1
	file.armoryPanelGeneration++
	foreach ( var rui in file.armoryRuis )
		RuiDestroy( rui )
	file.armoryRuis.clear()
	CampaignArmory_DestroyPanel()
}

void function CampaignArmory_DestroyPanel()
{
	foreach ( string key, var rui in file.armoryPanelRuis )
		RuiDestroy( rui )
	file.armoryPanelRuis.clear()
	foreach ( var topo in file.armoryPanelTopos )
		RuiTopology_Destroy( topo )
	file.armoryPanelTopos.clear()
	file.armoryPanelTopoByKey.clear()
	file.armoryPanelLayout.clear()
	file.armoryPanelAlpha.clear()
	file.armoryWorldPanel = false
	file.armoryViewBehind = false
	if ( IsValid( file.armoryBulbLight ) )
		file.armoryBulbLight.Destroy()
	file.armoryBulbLight = null
}

// ----- Latch gleam on closed boxes -----
// 2026-11-19 "add the light gleam on closed box" (preview A, reviews/armory-preview/latch-gleam.png): a thin
// bright line along the lid seam between the two latches with a soft cyan glow, breathing slowly, so an
// armory reads as different from ordinary cases. Closed case model space: front +y, latches at x +-8,
// z 23-28; the seam is z ~26 and a centre plate stands out to y 17.15, so the gleam sits just in front of
// it. Three planes per box (two glow bands, one line), nearest ARMORY_GLEAM_BOXES within range only, and
// none while a panel is open (64 client topologies in all).
const float ARMORY_GLEAM_RANGE = 1500.0
const int ARMORY_GLEAM_BOXES = 3

var function CampaignArmory_GleamPlane( entity crate, float halfWidth, float zTop, float zBottom, float depth )
{
	vector angles = crate.GetAngles()
	vector forward = AnglesToForward( angles )
	vector left = AnglesToRight( angles ) * -1.0 // model +y, the case front
	vector up = AnglesToUp( angles )
	// Seen from the front: right runs toward model -x, down toward -z (down x right = the front normal).
	vector org = crate.GetOrigin() + forward * halfWidth + left * depth + up * zTop
	return RuiTopology_CreatePlane( org, forward * ( -2.0 * halfWidth ), up * ( zBottom - zTop ), true )
}

void function CampaignArmory_UpdateGleam( entity crate )
{
	if ( !( crate in file.armoryGleamTopos ) )
		return
	vector angles = crate.GetAngles()
	vector forward = AnglesToForward( angles )
	vector left = AnglesToRight( angles ) * -1.0
	vector up = AnglesToUp( angles )
	vector crateOrigin = crate.GetOrigin()
	array< array<float> > parts = [ [ 6.5, 27.0, 25.1, 17.22, 0.24 ], [ 5.8, 26.5, 25.6, 17.24, 0.46 ], [ 5.2, 26.18, 25.88, 17.26, 1.0 ] ]
	array<var> topos = file.armoryGleamTopos[crate]
	foreach ( int index, array<float> part in parts )
	{
		if ( index >= topos.len() )
			break
		vector org = crateOrigin + forward * part[0] + left * part[3] + up * part[1]
		RuiTopology_UpdatePos( topos[index], org, forward * ( -2.0 * part[0] ), up * ( part[2] - part[1] ) )
	}
}

void function CampaignArmory_AddGleam( entity crate )
{
	array<var> topos = []
	array<var> ruis = []
	// [ half width, top, bottom, depth, alpha ]; colour: the line is bright, the bands cyan
	// 2026-11-19 "make gleam more intense light": stronger bands, a thicker line, a shallower breath.
	array< array<float> > parts = [ [ 6.5, 27.0, 25.1, 17.22, 0.24 ], [ 5.8, 26.5, 25.6, 17.24, 0.46 ], [ 5.2, 26.18, 25.88, 17.26, 1.0 ] ]
	foreach ( int index, array<float> part in parts )
	{
		var topo = CampaignArmory_GleamPlane( crate, part[0], part[1], part[2], part[3] )
		var rui = RuiCreate( $"ui/basic_image.rpak", topo, RUI_DRAW_WORLD, 0 )
		RuiSetImage( rui, "basicImage", $"white" )
		vector color = < 0.45, 0.88, 1.0 > // ARMORY_CYAN (declared further down)
		if ( index == 2 )
			color = < 0.80, 0.98, 1.0 > // ARMORY_BRIGHT
		RuiSetFloat3( rui, "basicImageColor", color )
		RuiSetFloat( rui, "basicImageAlpha", part[4] )
		topos.append( topo )
		ruis.append( rui )
	}
	file.armoryGleamTopos[crate] <- topos
	file.armoryGleamRuis[crate] <- ruis
}

void function CampaignArmory_RemoveGleam( entity crate )
{
	if ( crate in file.armoryGleamRuis )
	{
		foreach ( var rui in file.armoryGleamRuis[crate] )
			RuiDestroy( rui )
		delete file.armoryGleamRuis[crate]
	}
	if ( crate in file.armoryGleamTopos )
	{
		foreach ( var topo in file.armoryGleamTopos[crate] )
			RuiTopology_Destroy( topo )
		delete file.armoryGleamTopos[crate]
	}
}

void function CampaignArmory_ClearGleams()
{
	array<entity> crates = []
	foreach ( entity crate, array<var> ruis in file.armoryGleamRuis )
		crates.append( crate )
	foreach ( entity crate in crates )
		CampaignArmory_RemoveGleam( crate )
}

void function CampaignArmory_GleamThink()
{
	float nextScan = 0.0
	table<entity, vector> gleamOrigins = {}
	while ( true )
	{
		WaitFrame()
		if ( Time() >= nextScan )
		{
			nextScan = Time() + 0.5
			array<entity> wanted = []
			entity viewer = GetLocalViewPlayer()
			if ( !file.armoryOpen && IsValid( viewer ) )
			{
				array<entity> candidates = []
				foreach ( entity box in GetEntArrayByScriptName( "campaign_armory_box" ) )
					if ( IsValid( box ) && Distance( box.GetOrigin(), viewer.GetOrigin() ) < ARMORY_GLEAM_RANGE )
						candidates.append( box )
				while ( candidates.len() > 0 && wanted.len() < ARMORY_GLEAM_BOXES )
				{
					int nearest = 0
					for ( int index = 1; index < candidates.len(); index++ )
						if ( Distance( candidates[index].GetOrigin(), viewer.GetOrigin() ) < Distance( candidates[nearest].GetOrigin(), viewer.GetOrigin() ) )
							nearest = index
					wanted.append( candidates[nearest] )
					candidates.remove( nearest )
				}
			}
			array<entity> stale = []
			foreach ( entity crate, array<var> ruis in file.armoryGleamRuis )
				if ( !IsValid( crate ) || !wanted.contains( crate ) )
					stale.append( crate )
			foreach ( entity crate in stale )
			{
				CampaignArmory_RemoveGleam( crate )
				if ( crate in gleamOrigins )
					delete gleamOrigins[crate]
			}
			foreach ( entity crate in wanted )
			{
				if ( crate in file.armoryGleamRuis )
					continue
				try
				{
					CampaignArmory_AddGleam( crate )
					gleamOrigins[crate] <- crate.GetOrigin()
				}
				catch ( gleamError )
				{
					printt( "[CampaignArmory] latch gleam unavailable", gleamError )
					CampaignArmory_RemoveGleam( crate )
					if ( crate in gleamOrigins )
						delete gleamOrigins[crate]
					nextScan = Time() + 10.0
					break
				}
			}
		}
		// Keep gleam locked to moving crates (e.g. sp_s2s Malta deck); zero extra work on static crates.
		foreach ( entity crate, array<var> topos in file.armoryGleamTopos )
		{
			if ( !IsValid( crate ) )
				continue
			vector curOrigin = crate.GetOrigin()
			if ( !( crate in gleamOrigins ) || Distance( curOrigin, gleamOrigins[crate] ) > 0.01 )
			{
				gleamOrigins[crate] <- curOrigin
				CampaignArmory_UpdateGleam( crate )
			}
		}
		// Slow breathing glow.
		float breath = 0.82 + 0.18 * sin( Time() * 1.8 )
		array<float> baseAlpha = [ 0.24, 0.46, 1.0 ]
		foreach ( entity crate, array<var> ruis in file.armoryGleamRuis )
			foreach ( int index, var rui in ruis )
				RuiSetFloat( rui, "basicImageAlpha", baseAlpha[index] * breath )
	}
}

// ----- Hologram panel attached to the open case -----
// User: "attatch to crate open so its large and not angled based on player but correct to box
// angle", "maybe even larger and could have hologram light cone effect from bottom", "animated
// light maybe so some slight flicker, and a openin flick or holograph size expan".
// Squared to the case's own angle (its front faces where the Pilot stood when placing it), lifted
// above the case with a widening light cone below. World inches.
const float ARMORY_PANEL_WIDTH = 80.0 // 2026-11-18 "downsize screen so it about lid size" (was 120 x 64)
const float ARMORY_PANEL_HEIGHT = 43.0
const float ARMORY_DETAIL = 0.67 // fixed-size details (edges, arrow) scale with the panel
const float ARMORY_PANEL_LIFT = 14.0 // "more of a light cone underneath it" (3, then 9); preview B/C picked // light-cone gap between the panel base and the panel (26, then 14, then 6)
const float ARMORY_PANEL_DROP = 2.1 // cone source = the emitter bulb's lens (30.3 in), matching INSERT_Z 28.7
// 2026-11-19 the client has 64 world RUI topologies in all ("Couldn't allocate a client RUI topology; 64
// already exist"): 49 cone rays + 18 specks + 30 panel elements, each with a back twin, was 194. Now one set
// (mirrored when seen from behind) and a cone of 20 sheared strips (preview H2, user: "20 strips"): flat top
// edges tile the panel's bottom edge with no gaps, overlapping toward the bulb. 30 + 20 + 6 = 56.
const int ARMORY_CONE_STRIPS = 20
const float ARMORY_CONE_ALPHA = 0.13
const float ARMORY_OPEN_LINE_TIME = 0.12 // thin bright line snaps out sideways
const float ARMORY_OPEN_EXPAND_TIME = 0.30 // then expands to full height
const vector ARMORY_CYAN = < 0.45, 0.88, 1.0 >
const vector ARMORY_BRIGHT = < 0.80, 0.98, 1.0 >
const vector ARMORY_WHITE = < 1.0, 1.0, 1.0 > // selected attachment row
const vector ARMORY_BACKING = < 0.02, 0.07, 0.12 > // dark navy glass for contrast
const float ARMORY_GLASS_ALPHA = 0.86 // was 0.62; busy backgrounds (a blue window) showed through half the panel
// Sweep line and its distortion removed 2026-11-19 ("okey good i think we can remove scan line").
// Lens glow over the emitter bulb: two flat squares (an octagon) lying on the lens, facing up. Its lit
// material does not show on every level (2026-11-19 "light is not lit on this level").
const float ARMORY_LENS_SIZE = 5.6
const int ARMORY_MOTES = 6 // light specks rising through the cone, then over and around the screen (18 before the topology budget)
// Sounds chosen from the global bank (r2/sound/general.mbnk, names checked 2026-11-17).
const string ARMORY_SOUND_APPEAR = "dataknife_hologram_appear"
const string ARMORY_SOUND_GLITCH = "Boomtown_ScreenGlitch_Short"
const string ARMORY_SOUND_HUM = "PathHologram_Sustain_Loop_3P"
const string ARMORY_SOUND_BROWSE = "UI_PlayerDialogue_Selection"
const string ARMORY_SOUND_BACK = "menu_back"

// [ right, up, width, height, anchor ]: anchor 0 = offsets from the panel centre (the panel
// expands about its centre); anchor 1 = cone strip, offsets from the case top.
array<float> function CampaignArmory_Layout( float right, float up, float width, float height, float anchor )
{
	array<float> layout = [ right, up, width, height, anchor ]
	return layout
}

// Panel element rotated in the panel plane (degrees, counter-clockwise seen from the front);
// bob 1 makes it drift down and back each frame (the "press down" chevron).
array<float> function CampaignArmory_LayoutRotated( float right, float up, float width, float height, float degrees, float bob )
{
	array<float> layout = [ right, up, width, height, 0.0, degrees, bob ]
	return layout
}

// Light speck: cone-anchored, unrotated, drawn 0.8 in in front of the glass so it never z-fights with it.
array<float> function CampaignArmory_LayoutMote()
{
	array<float> layout = [ 0.0, 0.0, 0.5 * ARMORY_DETAIL, 0.5 * ARMORY_DETAIL, 1.0, 0.0, 0.0, 0.8 ]
	return layout
}

// Cone strip (anchor 2): a parallelogram whose bottom edge (width w) is centred on the bulb and whose top
// edge (also w) sits on the panel's bottom edge centred at topX.
array<float> function CampaignArmory_LayoutConeStrip( float topX, float w )
{
	array<float> layout = [ topX, 0.0, w, 0.0, 2.0 ]
	return layout
}

// Lens square (anchor 3): flat on the bulb lens, facing up, turned by degrees about the vertical.
array<float> function CampaignArmory_LayoutLens( float size, float degrees )
{
	array<float> layout = [ 0.0, 0.0, size, size, 3.0, degrees ]
	return layout
}

// Per-frame elements: the sweep line and the rising light specks.
bool function CampaignArmory_IsAnimatedKey( string key )
{
	return key.find( "mote" ) == 0
}

// Tabs and chevron (fractions of the panel from its centre) and the attachment row centres
// (fractions from the top, matching the text plane). The tabs stack vertically at the top right
// ("primary secondary tab is confusing as its horizontal and selection is up down").
const float ARMORY_TAB_X = 0.40
const float ARMORY_TAB_UP0 = 0.40
const float ARMORY_TAB_UP1 = 0.27
const float ARMORY_CHEVRON_X = 0.285
const float ARMORY_CHEVRON_UP = 0.335 // between the two tabs

float function CampaignArmory_RowY( int row )
{
	return 0.30 + 0.15 * float( row )
}

array<vector> function CampaignArmory_PlaneVectors( entity crate, array<float> layout, float gx, float gy )
{
	vector angles = < 0.0, file.armoryPanelYaw, 0.0 > // from the server, not the replicated angles
	vector forward = AnglesToForward( angles )
	vector viewRight = AnglesToRight( angles ) * -1.0 // as seen from the front
	vector up = < 0.0, 0.0, 1.0 >
	bool parented = IsValid( crate.GetParent() )
	if ( parented )
	{
		// Parented ship crates (sp_s2s Malta) pitch and roll with the hull; derive the full 3D
		// basis from crate.GetAngles() so the hologram and cone stay locked to the tilting deck.
		vector crateAngles = crate.GetAngles()
		forward = AnglesToRight( crateAngles ) * -1.0
		viewRight = AnglesToForward( crateAngles ) * -1.0
		up = AnglesToUp( crateAngles )
	}
	vector tilt = Normalize( up - forward * 0.2 ) // top leans back over the lid
	float caseTop = file.armoryCaseTop // from the server: the closed case top (32.4); the open lid stands behind
	if ( caseTop < 16.0 || caseTop > 72.0 )
		caseTop = 40.0
	vector base = crate.GetOrigin() + < 0.0, 0.0, caseTop - ARMORY_PANEL_DROP > // centred on the emitter bulb
	if ( parented )
		base = crate.GetOrigin() + up * ( caseTop - ARMORY_PANEL_DROP )
	if ( layout[4] > 2.5 )
	{
		// down x right must point up for the face to show from above: right = viewRight, down = forward.
		float lensRadians = layout[5] * PI / 180.0
		vector lensRight = viewRight * cos( lensRadians ) + forward * sin( lensRadians )
		vector lensDown = forward * cos( lensRadians ) - viewRight * sin( lensRadians )
		float lensSize = layout[2] * gx
		vector lensOrg = base + up * 0.05 - lensRight * ( lensSize * 0.5 ) - lensDown * ( lensSize * 0.5 )
		array<vector> lens = [ lensOrg, lensRight * lensSize, lensDown * lensSize ]
		return lens
	}
	if ( layout[4] > 1.5 )
	{
		// Sheared cone strip. The panel expands about its centre while opening, so its bottom edge (where
		// the strips land) rises toward the centre until gy reaches 1; the strips spread sideways with gx.
		float topY = ARMORY_PANEL_LIFT + ARMORY_PANEL_HEIGHT * 0.5 * ( 1.0 - gy )
		float stripX = layout[0] * gx
		float stripW = layout[2] * gx
		vector stripOrg = base + viewRight * ( stripX - stripW * 0.5 ) + tilt * topY
		array<vector> strip = [ stripOrg, viewRight * stripW, viewRight * ( -stripX ) - tilt * topY ]
		return file.armoryViewBehind ? CampaignArmory_BackPlane( strip ) : strip
	}
	float width = layout[2] * gx
	float height = layout[3] * gy
	vector centre = base
	if ( layout[4] < 0.5 )
		centre = base + tilt * ( ARMORY_PANEL_LIFT + ARMORY_PANEL_HEIGHT * 0.5 ) + viewRight * ( layout[0] * gx ) + tilt * ( layout[1] * gy )
	else
		centre = base + viewRight * layout[0] + tilt * ( layout[1] * gy )
	vector axisRight = viewRight
	vector axisUp = tilt
	if ( layout.len() > 6 )
	{
		float radians = layout[5] * PI / 180.0
		axisRight = viewRight * cos( radians ) + tilt * sin( radians )
		axisUp = tilt * cos( radians ) - viewRight * sin( radians )
		if ( layout[6] > 0.5 )
			centre = centre - tilt * file.armoryBob // pointing down
		else if ( layout[6] < -0.5 )
			centre = centre + tilt * file.armoryBob // pointing up
		if ( layout.len() > 7 )
			centre = centre + forward * layout[7] // depth toward the viewer (light specks)
	}
	vector org = centre - axisRight * ( width * 0.5 ) + axisUp * ( height * 0.5 )
	array<vector> result = [ org, axisRight * width, axisUp * ( -height ) ]
	return file.armoryViewBehind ? CampaignArmory_BackPlane( result ) : result
}

// 2026-11-18 "if i walk around and look at it from behind screen disappears": world RUI planes draw
// one side only. 2026-11-19: instead of a back twin per element (which broke the 64-topology limit), the
// one set is moved onto its mirrored plane while the viewer is behind the panel (AnimatePanel watches the
// side), so it reads the right way round from either side.
array<vector> function CampaignArmory_BackPlane( array<vector> plane )
{
	array<vector> back = [ plane[0] + plane[1], plane[1] * -1.0, plane[2] ]
	return back
}

void function CampaignArmory_UpdateTopos( string key, array<vector> plane )
{
	RuiTopology_UpdatePos( file.armoryPanelTopoByKey[key], plane[0], plane[1], plane[2] )
}

var function CampaignArmory_PanelTopo( string key, array<float> layout )
{
	array<vector> plane = CampaignArmory_PlaneVectors( file.armoryCrate, layout, 0.01, 0.01 )
	var topo = RuiTopology_CreatePlane( plane[0], plane[1], plane[2], true )
	file.armoryPanelTopos.append( topo )
	file.armoryPanelLayout[key] <- layout
	file.armoryPanelTopoByKey[key] <- topo
	return topo
}

void function CampaignArmory_SetText( string key, string text )
{
	if ( key in file.armoryPanelRuis )
		RuiSetString( file.armoryPanelRuis[key], "msgText", text )
}

void function CampaignArmory_SetTextColor( string key, vector color )
{
	if ( key in file.armoryPanelRuis )
		RuiSetFloat3( file.armoryPanelRuis[key], "msgColor", color )
}

void function CampaignArmory_SetTextPos( string key, vector pos )
{
	if ( key in file.armoryPanelRuis )
		RuiSetFloat2( file.armoryPanelRuis[key], "msgPos", pos )
}

// The text element only aligns left, so the right side name starts where its estimated width ends at
// ARMORY_SIDE_RIGHT_EDGE. Width per character ~0.62 of the font size on the 1920-wide RUI canvas (capitals
// are widest), so long names stay inside the panel; never further left than the panel centre.
const float ARMORY_SIDE_Y = 0.58
const float ARMORY_SIDE_SIZE = 46.0
const float ARMORY_SIDE_RIGHT_EDGE = 0.95
const float ARMORY_NAME_Y = 0.66
const float ARMORY_NAME_SIZE = 140.0
float function CampaignArmory_RightAlignedX( string text, float size )
{
	float width = float( text.len() ) * size * 0.62 / 1920.0
	return max( 0.5, ARMORY_SIDE_RIGHT_EDGE - width )
}

float function CampaignArmory_CenteredX( string text, float size )
{
	float width = float( text.len() ) * size * 0.62 / 1920.0
	return max( 0.04, 0.5 - width * 0.5 )
}

void function CampaignArmory_SetImage( string key, asset image )
{
	if ( key in file.armoryPanelRuis )
		RuiSetImage( file.armoryPanelRuis[key], "basicImage", image )
}

var function CampaignArmory_PanelImage( string key, array<float> layout, asset image, vector color, float alpha )
{
	var rui = RuiCreate( $"ui/basic_image.rpak", CampaignArmory_PanelTopo( key, layout ), RUI_DRAW_WORLD, 0 )
	RuiSetImage( rui, "basicImage", image )
	RuiSetFloat3( rui, "basicImageColor", color )
	RuiSetFloat( rui, "basicImageAlpha", alpha )
	file.armoryPanelRuis[key] <- rui
	file.armoryPanelAlpha[key] <- alpha
	return rui
}

var function CampaignArmory_PanelText( string key, var topo, vector pos, float size, vector color )
{
	var rui = RuiCreate( $"ui/cockpit_console_text_top_left.rpak", topo, RUI_DRAW_WORLD, 1 )
	RuiSetInt( rui, "maxLines", 1 )
	RuiSetInt( rui, "lineNum", 1 )
	RuiSetFloat2( rui, "msgPos", pos )
	RuiSetFloat( rui, "msgFontSize", size )
	RuiSetFloat( rui, "msgAlpha", 1.0 )
	RuiSetFloat( rui, "thicken", 0.35 ) // bolder strokes hold up against bright sky
	RuiSetFloat3( rui, "msgColor", color )
	file.armoryPanelRuis[key] <- rui
	file.armoryPanelAlpha[key] <- -1.0 // text: msgAlpha
	return rui
}

// True while the local viewer's eye is behind the panel (on the far side from the case front).
bool function CampaignArmory_ViewerBehind()
{
	entity viewer = GetLocalViewPlayer()
	if ( !IsValid( viewer ) || !IsValid( file.armoryCrate ) )
		return false
	vector forward = IsValid( file.armoryCrate.GetParent() )
		? AnglesToRight( file.armoryCrate.GetAngles() ) * -1.0
		: AnglesToForward( < 0.0, file.armoryPanelYaw, 0.0 > )
	return DotProduct( viewer.EyePosition() - file.armoryCrate.GetOrigin(), forward ) < 0.0
}

void function CampaignArmory_ClearCone()
{
	array<string> coneKeys = []
	foreach ( string key, var rui in file.armoryPanelRuis )
	{
		if ( key.find( "cone" ) == 0 )
			coneKeys.append( key )
	}
	if ( coneKeys.len() == 0 )
		return
	array<var> removedTopos = []
	foreach ( string key in coneKeys )
	{
		RuiDestroy( file.armoryPanelRuis[key] )
		delete file.armoryPanelRuis[key]
		if ( key in file.armoryPanelTopoByKey )
		{
			var topo = file.armoryPanelTopoByKey[key]
			removedTopos.append( topo )
			RuiTopology_Destroy( topo )
			delete file.armoryPanelTopoByKey[key]
		}
		if ( key in file.armoryPanelLayout )
			delete file.armoryPanelLayout[key]
		if ( key in file.armoryPanelAlpha )
			delete file.armoryPanelAlpha[key]
	}
	array<var> keptTopos = []
	foreach ( var topo in file.armoryPanelTopos )
	{
		if ( !removedTopos.contains( topo ) )
			keptTopos.append( topo )
	}
	file.armoryPanelTopos = keptTopos
}

// 2026-12-06: build sheared light cone after the core screen; if the 64-topology client cap is
// hit during busy combat, step down cleanly (20 -> 12 -> 6 -> 0) instead of losing the hologram.
int function CampaignArmory_BuildCone( float w )
{
	array<int> tiers = [ ARMORY_CONE_STRIPS, 12, 6 ]
	foreach ( int stripCount in tiers )
	{
		try
		{
			float stripWidth = w / float( stripCount )
			float baseAlpha = stripCount >= 20 ? ARMORY_CONE_ALPHA : ( stripCount >= 12 ? 0.17 : 0.22 )
			for ( int strip = 0; strip < stripCount; strip++ )
			{
				float t = float( strip ) / float( stripCount - 1 )
				float topX = -w * 0.5 + stripWidth * ( float( strip ) + 0.5 )
				CampaignArmory_PanelImage( "cone" + strip, CampaignArmory_LayoutConeStrip( topX, stripWidth ),
					$"white", ARMORY_CYAN, baseAlpha * ( 1.0 - 0.15 * fabs( 2.0 * t - 1.0 ) ) )
			}
			return stripCount
		}
		catch ( coneError )
		{
			printt( "[CampaignArmory] cone tier", stripCount, "unavailable; stepping down", coneError )
			CampaignArmory_ClearCone()
		}
	}
	return 0
}

void function CampaignArmory_BuildPanel()
{
	file.armoryWorldPanel = false
	int coneStripsBuilt = 0
	try
	{
		float w = ARMORY_PANEL_WIDTH
		float h = ARMORY_PANEL_HEIGHT
		file.armoryViewBehind = CampaignArmory_ViewerBehind()
		// Core hologram screen, lens, and motes built first (34 topologies) so the screen stays up
		// even if the 64-topology client cap forces the light cone to step down.
		CampaignArmory_PanelImage( "lens0", CampaignArmory_LayoutLens( ARMORY_LENS_SIZE, 0.0 ), $"white", ARMORY_BRIGHT, 0.85 )
		CampaignArmory_PanelImage( "lens1", CampaignArmory_LayoutLens( ARMORY_LENS_SIZE, 45.0 ), $"white", ARMORY_BRIGHT, 0.85 )
		// No hard edge rays ("te long hard outline on the sides of cone is not great").
		for ( int mote = 0; mote < ARMORY_MOTES; mote++ )
			CampaignArmory_PanelImage( "mote" + mote, CampaignArmory_LayoutMote(), $"white", ARMORY_BRIGHT, 0.0 )
		// Soft halo just outside the glass and bright corner brackets.
		CampaignArmory_PanelImage( "halo", CampaignArmory_Layout( 0.0, 0.0, w + 2.4 * ARMORY_DETAIL, h + 2.4 * ARMORY_DETAIL, 0.0 ), $"white", ARMORY_CYAN, 0.10 )
		// Glass, frame lines and icons. Note 20470 ("needv more contrast ... blue sky and bright area
		// makes it fade"): a dark backing behind bright, full-strength icons and text.
		// 2026-11-18 Loading Dock: "the transparency and the blue window behind it look odd on half of it":
		// a real blue window behind half the panel showed through the 0.62 glass. More solid glass.
		CampaignArmory_PanelImage( "glass", CampaignArmory_Layout( 0.0, 0.0, w, h, 0.0 ), $"white", ARMORY_BACKING, ARMORY_GLASS_ALPHA )
		// Fixed horizontal scanlines removed 2026-11-18; the vertical sweep line removed 2026-11-19.
		float bracket = w * 0.08
		float bracketGap = 1.2 * ARMORY_DETAIL
		for ( int corner = 0; corner < 4; corner++ )
		{
			float sx = corner % 2 == 0 ? -1.0 : 1.0
			float sy = corner < 2 ? 1.0 : -1.0
			CampaignArmory_PanelImage( "bracketH" + corner, CampaignArmory_Layout( sx * ( w * 0.5 - bracket * 0.5 + bracketGap ), sy * ( h * 0.5 + bracketGap ), bracket, 0.5 * ARMORY_DETAIL, 0.0 ), $"white", ARMORY_BRIGHT, 0.9 )
			CampaignArmory_PanelImage( "bracketV" + corner, CampaignArmory_Layout( sx * ( w * 0.5 + bracketGap ), sy * ( h * 0.5 - bracket * 0.5 + bracketGap ), 0.5 * ARMORY_DETAIL, bracket, 0.0 ), $"white", ARMORY_BRIGHT, 0.9 )
		}
		CampaignArmory_PanelImage( "edgeTop", CampaignArmory_Layout( 0.0, h * 0.5, w, 1.0 * ARMORY_DETAIL, 0.0 ), $"white", ARMORY_BRIGHT, 1.0 )
		CampaignArmory_PanelImage( "edgeBottom", CampaignArmory_Layout( 0.0, -h * 0.5, w, 1.0 * ARMORY_DETAIL, 0.0 ), $"white", ARMORY_BRIGHT, 1.0 )
		CampaignArmory_PanelImage( "edgeLeft", CampaignArmory_Layout( -w * 0.5, 0.0, 0.6 * ARMORY_DETAIL, h, 0.0 ), $"white", ARMORY_CYAN, 0.8 )
		CampaignArmory_PanelImage( "edgeRight", CampaignArmory_Layout( w * 0.5, 0.0, 0.6 * ARMORY_DETAIL, h, 0.0 ), $"white", ARMORY_CYAN, 0.8 )
		CampaignArmory_PanelImage( "rule", CampaignArmory_Layout( -w * 0.15, h * 0.33, w * 0.62, 0.4, 0.0 ), $"white", ARMORY_CYAN, 0.7 ) // stops short of the tabs
		CampaignArmory_PanelImage( "icon", CampaignArmory_Layout( 0.0, h * 0.06, w * 0.42, w * 0.21, 0.0 ), $"white", ARMORY_BRIGHT, 1.0 )
		CampaignArmory_PanelImage( "prev", CampaignArmory_Layout( -w * 0.36, h * 0.08, w * 0.2, w * 0.1, 0.0 ), $"white", ARMORY_CYAN, 0.6 )
		CampaignArmory_PanelImage( "next", CampaignArmory_Layout( w * 0.36, h * 0.08, w * 0.2, w * 0.1, 0.0 ), $"white", ARMORY_CYAN, 0.6 )
		// "make it clearer that you can press down": PRIMARY above SECONDARY with the active one lit,
		// and a bobbing chevron beside them pointing at the other one (down from PRIMARY, up from
		// SECONDARY); Refresh flips it.
		CampaignArmory_PanelImage( "tab0", CampaignArmory_Layout( ARMORY_TAB_X * w, ARMORY_TAB_UP0 * h, w * 0.17, h * 0.10, 0.0 ), $"white", ARMORY_CYAN, 0.9 )
		CampaignArmory_PanelImage( "tab1", CampaignArmory_Layout( ARMORY_TAB_X * w, ARMORY_TAB_UP1 * h, w * 0.17, h * 0.10, 0.0 ), $"white", ARMORY_CYAN, 0.15 )
		CampaignArmory_PanelImage( "chevL", CampaignArmory_LayoutRotated( ARMORY_CHEVRON_X * w - 1.3 * ARMORY_DETAIL, ARMORY_CHEVRON_UP * h, 4.2 * ARMORY_DETAIL, 0.9 * ARMORY_DETAIL, -45.0, 1.0 ), $"white", ARMORY_BRIGHT, 1.0 )
		CampaignArmory_PanelImage( "chevR", CampaignArmory_LayoutRotated( ARMORY_CHEVRON_X * w + 1.3 * ARMORY_DETAIL, ARMORY_CHEVRON_UP * h, 4.2 * ARMORY_DETAIL, 0.9 * ARMORY_DETAIL, 45.0, 1.0 ), $"white", ARMORY_BRIGHT, 1.0 )
		// Attachment rows (stage 1): a lit bar marks the selected row.
		for ( int row = 0; row < 3; row++ )
			CampaignArmory_PanelImage( "rowBar" + row, CampaignArmory_Layout( w * 0.205, h * ( 0.5 - CampaignArmory_RowY( row ) ), w * 0.53, h * 0.13, 0.0 ), $"white", ARMORY_CYAN, 0.0 )
		var textTopo = CampaignArmory_PanelTopo( "text", CampaignArmory_Layout( 0.0, 0.0, w, h, 0.0 ) )
		CampaignArmory_PanelText( "header", textTopo, < 0.04, 0.04, 0.0 >, 64.0, ARMORY_BRIGHT )
		CampaignArmory_PanelText( "tabText0", textTopo, < 0.862, 0.082, 0.0 >, 40.0, ARMORY_BACKING )
		CampaignArmory_PanelText( "tabText1", textTopo, < 0.852, 0.212, 0.0 >, 40.0, ARMORY_CYAN )
		// 2026-11-19 "names of weapons on carousel on right side dont fit": one left and one right text
		// (both on the shared text plane) instead of one padded line; the right one is right-aligned.
		CampaignArmory_PanelText( "sideL", textTopo, < 0.05, ARMORY_SIDE_Y, 0.0 >, ARMORY_SIDE_SIZE, < 0.55, 0.85, 1.0 > )
		CampaignArmory_PanelText( "sideR", textTopo, < 0.60, ARMORY_SIDE_Y, 0.0 >, ARMORY_SIDE_SIZE, < 0.55, 0.85, 1.0 > )
		CampaignArmory_PanelText( "name", textTopo, < 0.33, ARMORY_NAME_Y, 0.0 >, ARMORY_NAME_SIZE, < 1.0, 1.0, 1.0 > )
		for ( int row = 0; row < 3; row++ )
			CampaignArmory_PanelText( "row" + row, textTopo, < 0.46, CampaignArmory_RowY( row ) - 0.025, 0.0 >, 50.0, ARMORY_CYAN )
		// Controls explainer line removed 2026-11-19 ("we dont need left right explainer etc").
		file.armoryWorldPanel = true
		coneStripsBuilt = CampaignArmory_BuildCone( w )
		// Glow at the bulb (2026-11-19: its lit material does not show on every level). Optional.
		try
		{
			float lightZ = file.armoryCaseTop
			if ( lightZ < 16.0 || lightZ > 72.0 )
				lightZ = 40.0
			lightZ = lightZ - ARMORY_PANEL_DROP + 2.0
			vector bulbUp = IsValid( file.armoryCrate.GetParent() ) ? AnglesToUp( file.armoryCrate.GetAngles() ) : < 0.0, 0.0, 1.0 >
			vector bulbTop = file.armoryCrate.GetOrigin() + bulbUp * lightZ
			file.armoryBulbLight = CreateClientSideDynamicLight( bulbTop, < 0.0, 0.0, 0.0 >, < 0.30, 0.80, 1.0 >, 48.0 )
		}
		catch ( lightError )
		{
			printt( "[CampaignArmory] bulb light unavailable", lightError )
		}
	}
	catch ( panelError )
	{
		// The in-world image element is not confirmed in single player; keep the screen readout.
		printt( "[CampaignArmory] world panel unavailable; screen readout", panelError )
		CampaignArmory_DestroyPanel()
	}
	printt( "[CampaignArmory] panel", file.armoryWorldPanel ? "world" : "screen", "elements", file.armoryPanelRuis.len(), "cone_strips", coneStripsBuilt, "yaw", file.armoryPanelYaw,
		"crate_angles", file.armoryCrate.GetAngles(), "case_top", file.armoryCrate.GetBoundingMaxs().z, "origin", file.armoryCrate.GetOrigin() )
	if ( file.armoryWorldPanel )
	{
		file.armoryPanelGeneration++
		thread CampaignArmory_AnimatePanel( file.armoryPanelGeneration )
	}
	EmitSoundOnEntity( file.armoryCrate, ARMORY_SOUND_APPEAR )
	EmitSoundOnEntity( file.armoryCrate, ARMORY_SOUND_GLITCH )
	EmitSoundOnEntity( file.armoryCrate, ARMORY_SOUND_HUM )
	file.armoryHumCrate = file.armoryCrate
}

// Opening: a thin bright line snaps out sideways, then the panel expands to full height with a
// flash; afterwards the whole hologram keeps a slight flicker with an occasional dip.
void function CampaignArmory_AnimatePanel( int generation )
{
	float start = Time()
	float dipUntil = 0.0
	bool settled = false
	vector lastOrigin = IsValid( file.armoryCrate ) ? file.armoryCrate.GetOrigin() : < 0.0, 0.0, 0.0 >
	vector lastAngles = IsValid( file.armoryCrate ) ? file.armoryCrate.GetAngles() : < 0.0, 0.0, 0.0 >
	while ( file.armoryOpen && file.armoryPanelGeneration == generation && IsValid( file.armoryCrate ) )
	{
		vector crateOrigin = file.armoryCrate.GetOrigin()
		vector crateAngles = file.armoryCrate.GetAngles()
		bool parented = IsValid( file.armoryCrate.GetParent() )
		if ( parented || Distance( crateOrigin, lastOrigin ) > 0.01 || Distance( crateAngles, lastAngles ) > 0.01 )
		{
			lastOrigin = crateOrigin
			lastAngles = crateAngles
			file.armoryPanelRelayout = true
			if ( IsValid( file.armoryBulbLight ) )
			{
				float lightZ = file.armoryCaseTop
				if ( lightZ < 16.0 || lightZ > 72.0 )
					lightZ = 40.0
				lightZ = lightZ - ARMORY_PANEL_DROP + 2.0
				vector bulbUp = parented ? AnglesToUp( crateAngles ) : < 0.0, 0.0, 1.0 >
				file.armoryBulbLight.SetOrigin( crateOrigin + bulbUp * lightZ )
			}
		}
		float age = Time() - start
		float gx = 1.0
		float gy = 1.0
		float flash = 0.0
		if ( age < ARMORY_OPEN_LINE_TIME )
		{
			gx = age / ARMORY_OPEN_LINE_TIME
			gy = 0.04
			flash = 1.0
		}
		else if ( age < ARMORY_OPEN_LINE_TIME + ARMORY_OPEN_EXPAND_TIME )
		{
			float t = ( age - ARMORY_OPEN_LINE_TIME ) / ARMORY_OPEN_EXPAND_TIME
			gy = 0.04 + 0.96 * ( 1.0 - ( 1.0 - t ) * ( 1.0 - t ) )
			flash = 1.0 - t
		}
		file.armoryBob = 1.2 * ARMORY_DETAIL * ( 0.5 - 0.5 * cos( age * 5.0 ) ) // chevron drifts down 0-1.2 in
		// "light particles should follow cone area and can be around and on screen as well": specks
		// rise from the projector spreading with the cone, then keep drifting up over and just past the
		// screen's sides, fading out near its top.
		float climb = ARMORY_PANEL_LIFT + ARMORY_PANEL_HEIGHT * 0.9
		for ( int mote = 0; mote < ARMORY_MOTES; mote++ )
		{
			string moteKey = "mote" + mote
			if ( !( moteKey in file.armoryPanelLayout ) )
				break
			float cycle = age * 0.22 + float( mote ) / float( ARMORY_MOTES )
			float rise = cycle % 1.0
			float side = sin( float( mote ) * 12.9898 + floor( cycle ) * 4.1 )
			float height = climb * rise
			float coneFrac = height < ARMORY_PANEL_LIFT ? height / ARMORY_PANEL_LIFT : 1.0
			float spread = ARMORY_PANEL_WIDTH * ( 0.05 + ( 0.55 - 0.05 ) * coneFrac ) // to the cone edge, a little past the screen sides
			file.armoryPanelLayout[moteKey][0] = side * spread + sin( age * 1.3 + float( mote ) ) * 0.8 * coneFrac
			file.armoryPanelLayout[moteKey][1] = height
			float moteAlpha = height < ARMORY_PANEL_LIFT ? 0.65 * min( 1.0, rise / 0.06 ) : 0.35 * ( 1.0 - ( height - ARMORY_PANEL_LIFT ) / ( climb - ARMORY_PANEL_LIFT ) )
			file.armoryPanelAlpha[moteKey] = moteAlpha
		}
		// Seen from the other side: move every element onto its mirrored plane (one full relayout).
		bool behind = CampaignArmory_ViewerBehind()
		if ( behind != file.armoryViewBehind )
		{
			file.armoryViewBehind = behind
			file.armoryPanelRelayout = true
		}
		bool relayout = !settled || file.armoryPanelRelayout
		foreach ( string key, array<float> layout in file.armoryPanelLayout )
		{
			// After opening, only moved elements (stage change) and the bobbing chevron update.
			if ( !relayout && !( layout.len() > 6 && ( layout[6] > 0.5 || layout[6] < -0.5 ) ) && !CampaignArmory_IsAnimatedKey( key ) )
				continue
			array<vector> plane = CampaignArmory_PlaneVectors( file.armoryCrate, layout, gx < 0.01 ? 0.01 : gx, gy )
			CampaignArmory_UpdateTopos( key, plane )
		}
		if ( settled )
			file.armoryPanelRelayout = false
		settled = gx >= 1.0 && gy >= 1.0
		// Flicker: small constant shimmer plus a brief dip now and then; stronger while opening.
		float shimmer = ( 1.0 - RandomFloatRange( 0.0, 0.07 ) ) * ( 0.94 + 0.06 * sin( age * 2.3 ) ) // flicker plus a slow breathing pulse
		if ( Time() > dipUntil && RandomFloatRange( 0.0, 1.0 ) < 0.004 )
			dipUntil = Time() + RandomFloatRange( 0.04, 0.09 )
		if ( Time() < dipUntil )
			shimmer *= 0.45
		if ( flash > 0.0 )
			shimmer = RandomFloatRange( 0.5, 1.0 ) + flash * 0.6
		foreach ( string key, var rui in file.armoryPanelRuis )
		{
			float alpha = file.armoryPanelAlpha[key]
			if ( alpha < 0.0 )
				RuiSetFloat( rui, "msgAlpha", shimmer > 1.0 ? 1.0 : shimmer )
			else
				RuiSetFloat( rui, "basicImageAlpha", alpha * shimmer )
		}
		WaitFrame()
	}
}

asset function CampaignArmory_Icon( string weapon )
{
	asset icon = $"white"
	try
	{
		icon = GetWeaponInfoFileKeyFieldAsset_Global( weapon, "hud_icon" )
	}
	catch ( iconError ) {}
	return icon
}

var function CampaignArmory_TextRui( vector pos, float size, vector color )
{
	var rui = RuiCreate( $"ui/cockpit_console_text_top_left.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, RUI_SORT_SCREENFADE + 90 )
	RuiSetInt( rui, "maxLines", 1 )
	RuiSetInt( rui, "lineNum", 1 )
	RuiSetFloat2( rui, "msgPos", pos )
	RuiSetFloat( rui, "msgFontSize", size )
	RuiSetFloat( rui, "msgAlpha", 1.0 )
	RuiSetFloat( rui, "thicken", 0.0 )
	RuiSetFloat3( rui, "msgColor", color )
	file.armoryRuis.append( rui )
	return rui
}

void function CampaignArmory_Refresh()
{
	array<string> options = CampaignArmory_ClientWeapons( file.armorySecondary )
	if ( options.len() == 0 )
		return
	int count = options.len()
	int index = ( file.armoryIndex % count + count ) % count
	string currentWeapon = options[index]
	string prevWeapon = options[( index + count - 1 ) % count]
	string nextWeapon = options[( index + 1 ) % count]
	bool attachments = file.armoryStage == 1
	string header = "ARMORY     " + ( index + 1 ) + " / " + count
	string sides = "<  " + CampaignArmory_Name( prevWeapon ) + "                                              " + CampaignArmory_Name( nextWeapon ) + "  >" // screen readout only
	string sideLeft = "<  " + CampaignArmory_Name( prevWeapon )
	string sideRight = CampaignArmory_Name( nextWeapon ) + "  >"
	string otherSet = file.armorySecondary ? "PRIMARIES" : "SECONDARIES"
	string controls = "LEFT/RIGHT  BROWSE      " + ( file.armorySecondary ? "UP  " : "DOWN  " ) + otherSet + "      X  SELECT      O  CLOSE"
	array<string> rows = [ "", "", "" ]
	if ( attachments )
	{
		header = "ATTACHMENTS  //  " + CampaignArmory_Name( currentWeapon )
		controls = "UP/DOWN  ROW      LEFT/RIGHT  CHANGE      X  EQUIP      O  BACK"
		array<string> labels = [ "OPTIC", "MOD", "MOD" ]
		for ( int row = 0; row < 3; row++ )
		{
			if ( !CampaignArmory_RowAvailable( currentWeapon, row ) )
				continue
			int pick = file.armoryPicks.len() > row ? file.armoryPicks[row] : 0
			array<string> catalog = CampaignArmory_ModCatalog()
			if ( row == 0 )
				catalog = CampaignArmory_OpticCatalog()
			string value = CampaignArmory_ModName( pick < catalog.len() ? catalog[pick] : "", currentWeapon )
			rows[row] = labels[row] + "        <  " + value + "  >"
		}
	}

	if ( file.armoryWorldPanel )
	{
		// Stage layout: the weapon carousel, or the picked weapon on the left with its rows.
		if ( file.armoryLaidOutStage != file.armoryStage )
		{
			float w = ARMORY_PANEL_WIDTH
			if ( attachments )
				file.armoryPanelLayout["icon"] = CampaignArmory_Layout( -w * 0.27, ARMORY_PANEL_HEIGHT * 0.06, w * 0.36, w * 0.18, 0.0 )
			else
				file.armoryPanelLayout["icon"] = CampaignArmory_Layout( 0.0, ARMORY_PANEL_HEIGHT * 0.06, w * 0.42, w * 0.21, 0.0 )
			file.armoryLaidOutStage = file.armoryStage
			file.armoryPanelRelayout = true
		}
		// The chevron points from the lit tab to the other one: a V down from PRIMARY, a ^ up from
		// SECONDARY (rotation and bob direction flip).
		float chevronTurn = file.armorySecondary ? -45.0 : 45.0
		float chevronBob = file.armorySecondary ? -1.0 : 1.0
		file.armoryPanelLayout["chevL"][5] = -chevronTurn
		file.armoryPanelLayout["chevR"][5] = chevronTurn
		file.armoryPanelLayout["chevL"][6] = chevronBob
		file.armoryPanelLayout["chevR"][6] = chevronBob
		CampaignArmory_SetBaseAlpha( "prev", attachments ? 0.0 : 0.6 )
		CampaignArmory_SetBaseAlpha( "next", attachments ? 0.0 : 0.6 )
		CampaignArmory_SetBaseAlpha( "tab0", attachments ? 0.0 : ( file.armorySecondary ? 0.15 : 0.9 ) )
		CampaignArmory_SetBaseAlpha( "tab1", attachments ? 0.0 : ( file.armorySecondary ? 0.9 : 0.15 ) )
		CampaignArmory_SetBaseAlpha( "chevL", attachments ? 0.0 : 1.0 )
		CampaignArmory_SetBaseAlpha( "chevR", attachments ? 0.0 : 1.0 )
		for ( int row = 0; row < 3; row++ )
		{
			bool selected = attachments && row == file.armoryRow
			CampaignArmory_SetBaseAlpha( "rowBar" + row, rows[row] == "" ? 0.0 : ( selected ? 0.45 : 0.10 ) )
			CampaignArmory_SetText( "row" + row, rows[row] )
			CampaignArmory_SetTextColor( "row" + row, selected ? ARMORY_WHITE : ARMORY_CYAN )
		}
		CampaignArmory_SetText( "tabText0", attachments ? "" : "PRIMARY" )
		CampaignArmory_SetText( "tabText1", attachments ? "" : "SECONDARY" )
		CampaignArmory_SetTextColor( "tabText0", file.armorySecondary ? ARMORY_CYAN : ARMORY_BACKING )
		CampaignArmory_SetTextColor( "tabText1", file.armorySecondary ? ARMORY_BACKING : ARMORY_CYAN )
		CampaignArmory_SetImage( "icon", CampaignArmory_Icon( currentWeapon ) )
		CampaignArmory_SetImage( "prev", CampaignArmory_Icon( prevWeapon ) )
		CampaignArmory_SetImage( "next", CampaignArmory_Icon( nextWeapon ) )
		CampaignArmory_SetText( "header", header )
		CampaignArmory_SetText( "sideL", attachments ? "" : sideLeft )
		CampaignArmory_SetText( "sideR", attachments ? "" : sideRight )
		float sideRightX = CampaignArmory_RightAlignedX( sideRight, ARMORY_SIDE_SIZE )
		CampaignArmory_SetTextPos( "sideR", < sideRightX, ARMORY_SIDE_Y, 0.0 > )
		string currentName = attachments ? "" : CampaignArmory_Name( currentWeapon )
		CampaignArmory_SetText( "name", currentName )
		float nameX = CampaignArmory_CenteredX( currentName, ARMORY_NAME_SIZE )
		CampaignArmory_SetTextPos( "name", < nameX, ARMORY_NAME_Y, 0.0 > )
		return
	}
	if ( attachments )
	{
		// Screen readout: the rows replace the side names.
		sides = rows[file.armoryRow]
		header = header + "     " + rows[0] + "   " + rows[1] + "   " + rows[2]
	}
	else
		header = ( file.armorySecondary ? "SECONDARY  " : "PRIMARY  " ) + header

	if ( file.armoryRuis.len() == 0 )
	{
		CampaignArmory_TextRui( <0.38,0.70,0>, 24.0, <0.55,0.85,1.0> )
		CampaignArmory_TextRui( <0.38,0.735,0>, 52.0, <0.75,0.95,1.0> )
		CampaignArmory_TextRui( <0.38,0.80,0>, 24.0, <0.55,0.85,1.0> )
		CampaignArmory_TextRui( <0.38,0.835,0>, 20.0, <0.70,0.75,0.80> )
	}
	RuiSetString( file.armoryRuis[0], "msgText", header )
	RuiSetString( file.armoryRuis[1], "msgText", CampaignArmory_Name( currentWeapon ) )
	RuiSetString( file.armoryRuis[2], "msgText", sides )
	RuiSetString( file.armoryRuis[3], "msgText", controls )
}

// Base alpha the flicker scales from (stage changes show or hide elements).
void function CampaignArmory_SetBaseAlpha( string key, float alpha )
{
	if ( !( key in file.armoryPanelRuis ) )
		return
	file.armoryPanelAlpha[key] = alpha
	RuiSetFloat( file.armoryPanelRuis[key], "basicImageAlpha", alpha )
}

void function CampaignArmory_Send( entity player, string action )
{
	if ( !file.armoryOpen || !IsValid( player ) )
		return
	if ( action == "close" )
		EmitSoundOnEntity( player, ARMORY_SOUND_BACK )
	else if ( action != "take" || file.armoryStage == 0 ) // the server confirms the final equip
		EmitSoundOnEntity( player, ARMORY_SOUND_BROWSE )
	player.ClientCommand( "campaign_armory_cmd " + action )
}

void function CampaignArmory_Prev( entity player )
{
	CampaignArmory_Send( player, "prev" )
}

void function CampaignArmory_Next( entity player )
{
	CampaignArmory_Send( player, "next" )
}

// Weapons: Up/Down switch primaries and secondaries. Attachments: Up/Down pick the row.
void function CampaignArmory_Down( entity player )
{
	CampaignArmory_Send( player, "down" )
}

void function CampaignArmory_Up( entity player )
{
	CampaignArmory_Send( player, "up" )
}

void function CampaignArmory_Take( entity player )
{
	CampaignArmory_Send( player, "take" )
}

// 2026-11-19 "map the key to no input" while using the box: the jump keys (live probe: BUTTON_A "A_BUTTON"
// and KEY_SPACE "SPACE", both "+ability 3") are unbound while the box is open and get back exactly the
// binding they had when it closes. X (A) still selects: the armory reads that button directly. Only keys
// bound to jump are touched.
const string ARMORY_JUMP_BINDING = "+ability 3"

void function CampaignArmory_MuteJumpKeys()
{
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) || file.armoryMutedJumpKeys.len() > 0 )
		return
	table<string, int> keys = { A_BUTTON = BUTTON_A, SPACE = KEY_SPACE }
	string commands = ""
	foreach ( string name, int code in keys )
	{
		string binding = GetKeyBinding( code )
		if ( binding != ARMORY_JUMP_BINDING )
			continue
		file.armoryMutedJumpKeys[name] <- binding
		commands += "unbind " + name + "; "
	}
	if ( commands != "" )
		player.ClientCommand( commands )
}

void function CampaignArmory_RestoreJumpKeys()
{
	if ( file.armoryMutedJumpKeys.len() == 0 )
		return
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) )
		return
	string commands = ""
	foreach ( string name, string binding in file.armoryMutedJumpKeys )
		commands += "bind " + name + " \"" + binding + "\"; "
	player.ClientCommand( commands )
	file.armoryMutedJumpKeys.clear()
}

// Level load: if the game ended while a box was open, the jump keys are still empty; give them jump back.
// Only a key that is empty now is touched.
void function CampaignArmory_RecoverJumpKeys()
{
	float giveUp = Time() + 30.0
	while ( !IsValid( GetLocalClientPlayer() ) && Time() < giveUp )
		WaitFrame()
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) )
		return
	table<string, int> keys = { A_BUTTON = BUTTON_A, SPACE = KEY_SPACE }
	string commands = ""
	foreach ( string name, int code in keys )
		if ( GetKeyBinding( code ) == "" )
			commands += "bind " + name + " \"" + ARMORY_JUMP_BINDING + "\"; "
	if ( commands != "" )
	{
		printt( "[CampaignArmory] restoring jump keys left unbound:", commands )
		player.ClientCommand( commands )
	}
}

void function CampaignArmory_Back( entity player )
{
	CampaignArmory_Send( player, "close" )
}

// Native visor text on the screen HUD: independent of the cockpit entity.
array<var> function CampaignBT_CreatePromptRuis()
{
	array<string> lines = [ "TACTICAL ALERT", "ENTER BT", "ENGAGE ENEMY TITAN" ]
	array<float> sizes = [ 24.0, 64.0, 24.0 ]
	array<vector> positions = [ <0.455,0.10,0>, <0.434,0.10,0>, <0.443,0.205,0> ]
	array<var> ruis
	foreach ( int index, string text in lines )
	{
		var rui = RuiCreate( $"ui/cockpit_console_text_top_left.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, RUI_SORT_SCREENFADE + 100 )
		RuiSetInt( rui, "maxLines", 1 )
		RuiSetInt( rui, "lineNum", 1 )
		RuiSetFloat2( rui, "msgPos", positions[index] )
		RuiSetFloat( rui, "msgFontSize", sizes[index] )
		RuiSetFloat( rui, "msgAlpha", 1.0 )
		RuiSetFloat( rui, "thicken", 0.0 )
		RuiSetFloat3( rui, "msgColor", <0.22,1.0,0.90> )
		RuiSetString( rui, "msgText", text )
		ruis.append( rui )
	}
	return ruis
}

float function CampaignBT_PromptAlpha( float elapsed )
{
	// Two slow pulses, then steady text. Never continuously strobe the visor.
	if ( ( elapsed >= 0.35 && elapsed < 0.65 ) || ( elapsed >= 1.0 && elapsed < 1.3 ) )
		return 0.25
	return 1.0
}

void function ServerCallback_CampaignBTBoardingPrompt( bool active )
{
	entity player = GetLocalClientPlayer()
	if ( !active || !IsValid( player ) || !IsAlive( player ) || player.IsTitan() )
	{
		CampaignBT_ClearPrompt()
		return
	}
	if ( file.boardingPromptArmed )
		return
	file.boardingPromptArmed = true
	file.boardingPromptGeneration++
	thread CampaignBT_WaitForEngagement( file.boardingPromptGeneration, Time() )
}

bool function CampaignBT_IsNewEngagement( float singlePlayed, float pluralPlayed, float armedAt )
{
	return ( singlePlayed > 0.0 && singlePlayed >= armedAt ) || ( pluralPlayed > 0.0 && pluralPlayed >= armedAt )
}

void function CampaignBT_WaitForEngagement( int generation, float armedAt )
{
	while ( generation == file.boardingPromptGeneration )
	{
		entity player = GetLocalClientPlayer()
		if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan() )
		{
			CampaignBT_ClearPrompt()
			return
		}
		// Native playback stamps these only after the dialogue priority gate.
		// A requested-but-suppressed line must not display the boarding cue.
		if ( CampaignBT_IsNewEngagement( GetConversationLastPlayedTime( "autoEngageTitan" ),
			GetConversationLastPlayedTime( "autoEngageTitans" ), armedAt ) )
		{
			file.boardingPromptRuis = CampaignBT_CreatePromptRuis()
			printt( "[CampaignBTBoardingPrompt] native engagement playback", Time() )
			thread CampaignBT_AnimatePrompt( generation )
			return
		}
		wait 0.1
	}
}

void function CampaignBT_ClearPrompt( bool keepArmed = false )
{
	file.boardingPromptGeneration++
	// Expiry consumes this activation. Server heartbeats must not show it again.
	file.boardingPromptArmed = keepArmed
	foreach ( var rui in file.boardingPromptRuis )
		RuiDestroy( rui )
	file.boardingPromptRuis.clear()
}

void function CampaignBT_AnimatePrompt( int generation )
{
	float shownAt = Time()
	while ( generation == file.boardingPromptGeneration )
	{
		entity player = GetLocalClientPlayer()
		if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan() )
		{
			CampaignBT_ClearPrompt()
			return
		}
		float elapsed = Time() - shownAt
		if ( elapsed >= 5.0 )
		{
			CampaignBT_ClearPrompt( true )
			return
		}
		foreach ( var rui in file.boardingPromptRuis )
			RuiSetFloat( rui, "msgAlpha", CampaignBT_PromptAlpha( elapsed ) )
		wait 0.1
	}
}
