global function CampaignPistol_Init
#if SERVER
global function CampaignPistol_ServerEnsureReady
#endif

const string CAMPAIGN_PISTOL_STANDARD = "mp_weapon_semipistol"
const string CAMPAIGN_PISTOL_ELITE = "mp_weapon_wingman_n"
const string CAMPAIGN_PISTOL_WINGMAN = "mp_weapon_wingman"
const string CAMPAIGN_PISTOL_NATIVE = "mp_weapon_autopistol"

struct
{
	// Keep this declaration unconditional: the SP client compiler rejects
	// the conditional member layout at the closing brace. Each VM has its
	// own file state; unused members do not share state across client/server.
	bool initialized = false
	int bootstrapGeneration = 0
	int availabilityGeneration = 0
	bool serverReady = false
	bool standardReady = false
	bool wingmanReady = false
	bool serverInitializing = false
	float lastSetupAttempt = -10.0
	bool cycleHeld = false
	int cycleButton = -1
	array<int> cycleButtonsDown
	int holdGeneration = 0
	float lastSwitchTime = -10.0
	entity statePlayer = null
	int standardClip = -1
	int standardReserve = -1
	int eliteClip = -1
	int eliteReserve = -1
	int wingmanClip = -1
	int wingmanReserve = -1
	array<string> standardMods
	array<string> eliteMods
	array<string> wingmanMods
} file

void function CampaignPistol_Init()
{
	if ( GetMapName().find( "sp_" ) != 0 )
		return
#if SERVER
	CampaignPistol_ServerEnsureReady()
#endif
#if CLIENT
	if ( !file.initialized )
	{
		file.initialized = true
		RegisterButtonPressedCallback( BUTTON_Y, CampaignPistol_Pressed )
		RegisterButtonReleasedCallback( BUTTON_Y, CampaignPistol_Released )
		RegisterButtonPressedCallback( KEY_2, CampaignPistol_Key2Pressed )
		RegisterButtonReleasedCallback( KEY_2, CampaignPistol_Key2Released )
		RegisterButtonPressedCallback( KEY_3, CampaignPistol_Key3Pressed )
		RegisterButtonReleasedCallback( KEY_3, CampaignPistol_Key3Released )
	}
	// Clients must never precache an optional weapon: an old save can restore
	// a server which has not run this mod's normal initialization callback.
	file.cycleHeld = false
	file.cycleButton = -1
	file.cycleButtonsDown.clear()
	file.holdGeneration++
	file.availabilityGeneration++
	thread CampaignPistol_RequestServerSetup()
#endif
}

#if CLIENT
void function CampaignPistol_RequestServerSetup()
{
	int generation = file.availabilityGeneration
	// Supply self-contained server code: a restored VM can lack this script's
	// exports entirely, so calling its setup function by name cannot repair it.
	for ( int attempt = 0; attempt < 40; attempt++ )
	{
		wait 0.25
		if ( generation != file.availabilityGeneration )
			return
		if ( GetMapName().find( "sp_" ) != 0 )
			return
		entity player = GetLocalClientPlayer()
		if ( !IsValid( player ) )
			continue
		CampaignPistol_BootstrapServer( player )
		return
	}
	printt( "[CampaignPistolSelector] setup request skipped: no campaign player available" )
}

void function CampaignPistol_Pressed( entity player )
{
	CampaignPistol_InputPressed( player, BUTTON_Y )
}

void function CampaignPistol_Released( entity player )
{
	CampaignPistol_InputReleased( BUTTON_Y )
}

void function CampaignPistol_Key2Pressed( entity player )
{
	CampaignPistol_InputPressed( player, KEY_2 )
}

void function CampaignPistol_Key2Released( entity player )
{
	CampaignPistol_InputReleased( KEY_2 )
}

void function CampaignPistol_Key3Pressed( entity player )
{
	CampaignPistol_InputPressed( player, KEY_3 )
}

void function CampaignPistol_Key3Released( entity player )
{
	CampaignPistol_InputReleased( KEY_3 )
}

void function CampaignPistol_InputPressed( entity player, int button )
{
	// Track physical presses, not key-repeat events. Only the first held input
	// owns the timer; another key's release must not cancel that timer.
	if ( file.cycleButtonsDown.contains( button ) )
		return
	file.cycleButtonsDown.append( button )
	if ( file.cycleHeld || !IsValid( player ) || !IsAlive( player ) || player.IsTitan() || player.IsWeaponDisabled() )
		return
	file.cycleHeld = true
	file.cycleButton = button
	file.holdGeneration++
	thread CampaignPistol_Hold( player, file.holdGeneration )
}

void function CampaignPistol_InputReleased( int button )
{
	if ( file.cycleButtonsDown.contains( button ) )
		file.cycleButtonsDown.fastremovebyvalue( button )
	if ( file.cycleButton != button )
		return
	file.cycleHeld = false
	file.cycleButton = -1
	file.holdGeneration++
}

void function CampaignPistol_Hold( entity player, int generation )
{
	// Native short-press weapon switching is never intercepted or rebound.
	wait 0.75
	if ( generation != file.holdGeneration || !file.cycleHeld )
		return
	if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan() || player.IsWeaponDisabled() )
	{
		file.cycleHeld = false
		file.cycleButton = -1
		file.holdGeneration++
		return
	}
	player.ClientCommand( "campaign_pistol next" )
}
#endif

#if SERVER
bool function CampaignPistol_ServerEnsureReady()
{
	if ( !IsSingleplayer() || GetMapName().find( "sp_" ) != 0 )
		return false
	// Inspect actual restored registrations, not a saved initialized boolean.
	if ( !( "campaign_pistol" in svGlobal.clientCommandCallbacks ) )
		AddClientCommandCallback( "campaign_pistol", CampaignPistol_Command )
	else
		svGlobal.clientCommandCallbacks["campaign_pistol"] = CampaignPistol_Command
	if ( !svGlobalSP.onLoadSaveGameCallbacks.contains( CampaignPistol_OnLoadSaveGame ) )
		AddCallback_OnLoadSaveGame( CampaignPistol_OnLoadSaveGame )
	if ( file.serverReady && file.wingmanReady )
		return true
	if ( file.serverInitializing || Time() - file.lastSetupAttempt < 2.0 )
		return false
	file.serverInitializing = true
	file.lastSetupAttempt = Time()
	try
	{
		PrecacheWeapon( CAMPAIGN_PISTOL_STANDARD )
		file.standardReady = true
		PrecacheWeapon( CAMPAIGN_PISTOL_ELITE )
		// Require a usable definition before enabling any inventory replacement.
		int clipSize = expect int( GetWeaponInfoFileKeyField_GlobalNotNull( CAMPAIGN_PISTOL_ELITE, "ammo_clip_size" ) )
		file.serverReady = clipSize > 0
	}
	catch ( error )
	{
		file.serverReady = false
		printt( "[CampaignPistolSelector] Elite unavailable; inventory unchanged:", error )
	}
	try
	{
		PrecacheWeapon( CAMPAIGN_PISTOL_WINGMAN )
		int clipSize = expect int( GetWeaponInfoFileKeyField_GlobalNotNull( CAMPAIGN_PISTOL_WINGMAN, "ammo_clip_size" ) )
		file.wingmanReady = clipSize > 0
	}
	catch ( wingmanError )
	{
		file.wingmanReady = false
		printt( "[CampaignPistolSelector] Wingman unavailable; inventory unchanged:", wingmanError )
	}
	file.serverInitializing = false
	if ( file.serverReady )
		printt( "[CampaignPistolSelector] server ready on", GetMapName(), "; Wingman ready =", file.wingmanReady, "; campaign_pistol <next|wingman|elite|p2016|status>" )
	return file.serverReady
}

void function CampaignPistol_OnLoadSaveGame( entity player )
{
	file.serverReady = false
	file.standardReady = false
	file.wingmanReady = false
	file.serverInitializing = false
	file.lastSetupAttempt = -10.0
	file.lastSwitchTime = -10.0
	CampaignPistol_ServerEnsureReady()
}

entity function CampaignPistol_FindOwned( entity player, string classname )
{
	array<entity> weapons = player.GetMainWeapons()
	foreach ( entity weapon in weapons )
	{
		if ( IsValid( weapon ) && weapon.GetWeaponClassName() == classname )
			return weapon
	}
	return null
}

bool function CampaignPistol_EnsureAvailable( entity player )
{
	// Compatibility with old CLIENT ensure requests: never alter a natural
	// loadout, even if a previous save still has an availability timer running.
	if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan() || player.IsWeaponDisabled() )
		return false
	return IsValid( CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_STANDARD ) ) || IsValid( CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_WINGMAN ) ) || IsValid( CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_ELITE ) )
}

bool function CampaignPistol_Command( entity player, array<string> args )
{
	// Bootstrap refreshes precaching on each client load without replacing the
	// registered closure or losing its per-pistol ammo/mod state.
	if ( args.len() == 1 && args[0] == "setup" )
	{
		file.serverReady = false
		file.standardReady = false
		file.wingmanReady = false
		file.serverInitializing = false
		file.lastSetupAttempt = -10.0
		file.lastSwitchTime = -10.0
		CampaignPistol_ServerEnsureReady()
		return file.standardReady
	}
	if ( args.len() == 1 && args[0] == "ensure" )
		return CampaignPistol_EnsureAvailable( player )
	if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan() || player.IsWeaponDisabled() )
		return false
	if ( false )
		return false
	string mode = args.len() > 0 ? args[0] : "next"
	if ( args.len() > 1 || ( mode != "next" && mode != "elite" && mode != "wingman" && mode != "p2016" && mode != "status" ) )
	{
		printt( "[CampaignPistolSelector] usage: campaign_pistol <next|wingman|elite|p2016|status>" )
		return false
	}
	entity standard = CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_STANDARD )
	entity elite = CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_ELITE )
	entity wingman = CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_WINGMAN )
	entity nativePistol = CampaignPistol_FindOwned( player, CAMPAIGN_PISTOL_NATIVE )
	if ( mode == "status" )
	{
		printt( "[CampaignPistolSelector] Elite ready =", file.serverReady, "Wingman ready =", file.wingmanReady, "owned P2016/Wingman/Elite =", IsValid( standard ), IsValid( wingman ), IsValid( elite ) )
		return true
	}
	bool enteringCycle = !IsValid( standard ) && !IsValid( elite ) && !IsValid( wingman )
	if ( enteringCycle && !IsValid( nativePistol ) )
	{
		SendHudMessage( player, "Carry an RE45 or cycle pistol first. Your other guns are unchanged.", 0.20, 0.20, 255, 220, 100, 255, 0.05, 3.0, 0.2 )
		return false
	}
	if ( Time() - file.lastSwitchTime < 0.75 )
		return false
	file.lastSwitchTime = Time()
	if ( file.statePlayer != player )
	{
		file.statePlayer = player
		file.standardClip = -1
		file.standardReserve = -1
		file.eliteClip = -1
		file.eliteReserve = -1
		file.wingmanClip = -1
		file.wingmanReserve = -1
		file.standardMods = []
		file.eliteMods = []
		file.wingmanMods = []
	}
	string target = CAMPAIGN_PISTOL_ELITE
	if ( mode == "p2016" || ( mode == "next" && ( enteringCycle || IsValid( elite ) ) ) )
		target = CAMPAIGN_PISTOL_STANDARD
	else if ( mode == "wingman" || ( mode == "next" && IsValid( standard ) ) )
		target = CAMPAIGN_PISTOL_WINGMAN
	entity existingTarget = CampaignPistol_FindOwned( player, target )
	if ( IsValid( existingTarget ) )
	{
		player.SetActiveWeaponByName( target )
		return true
	}
	CampaignPistol_ServerEnsureReady()
	if ( ( target == CAMPAIGN_PISTOL_ELITE && !file.serverReady ) || ( target == CAMPAIGN_PISTOL_WINGMAN && !file.wingmanReady ) || ( target == CAMPAIGN_PISTOL_STANDARD && !file.standardReady ) )
	{
		SendHudMessage( player, "Pistol setup unavailable; your current weapons are unchanged.", 0.20, 0.20, 255, 220, 100, 255, 0.05, 3.0, 0.2 )
		return false
	}
	entity previous = enteringCycle ? nativePistol : ( IsValid( standard ) ? standard : ( IsValid( wingman ) ? wingman : elite ) )
	entity previousActive = player.GetActiveWeapon()
	string previousClass = previous.GetWeaponClassName()
	int previousClip = previous.GetWeaponPrimaryClipCount()
	int previousReserve = previous.GetWeaponPrimaryAmmoCount()
	array<string> previousMods = previous.GetMods()
	if ( previousClass == CAMPAIGN_PISTOL_STANDARD )
	{
		file.standardClip = previousClip
		file.standardReserve = previousReserve
		file.standardMods = previousMods
	}
	else if ( previousClass == CAMPAIGN_PISTOL_ELITE )
	{
		file.eliteClip = previousClip
		file.eliteReserve = previousReserve
		file.eliteMods = previousMods
	}
	else if ( previousClass == CAMPAIGN_PISTOL_WINGMAN )
	{
		file.wingmanClip = previousClip
		file.wingmanReserve = previousReserve
		file.wingmanMods = previousMods
	}
	// Only a positively identified pistol is removed. Never use latest primary.
	player.TakeWeaponNow( previousClass )
	array<string> targetMods = target == CAMPAIGN_PISTOL_STANDARD ? file.standardMods : ( target == CAMPAIGN_PISTOL_WINGMAN ? file.wingmanMods : file.eliteMods )
	try
	{
		player.GiveWeapon( target, targetMods )
	}
	catch ( grantError )
	{
		printt( "[CampaignPistolSelector] pistol grant failed", target, grantError )
	}
	entity replacement = CampaignPistol_FindOwned( player, target )
	if ( !IsValid( replacement ) )
	{
		try
		{
			player.GiveWeapon( previousClass, previousMods )
		}
		catch ( restoreError )
		{
			printt( "[CampaignPistolSelector] pistol restoration failed", previousClass, restoreError )
		}
		entity restored = CampaignPistol_FindOwned( player, previousClass )
		if ( IsValid( restored ) )
		{
			restored.SetWeaponPrimaryAmmoCount( previousReserve )
			restored.SetWeaponPrimaryClipCount( previousClip )
			player.SetActiveWeaponByName( previousClass )
		}
		if ( IsValid( previousActive ) && IsValid( CampaignPistol_FindOwned( player, previousActive.GetWeaponClassName() ) ) )
			player.SetActiveWeaponByName( previousActive.GetWeaponClassName() )
		printt( "[CampaignPistolSelector] equip failed; attempted restoration of previous pistol", target )
		return false
	}
	int savedClip = target == CAMPAIGN_PISTOL_STANDARD ? file.standardClip : ( target == CAMPAIGN_PISTOL_WINGMAN ? file.wingmanClip : file.eliteClip )
	int savedReserve = target == CAMPAIGN_PISTOL_STANDARD ? file.standardReserve : ( target == CAMPAIGN_PISTOL_WINGMAN ? file.wingmanReserve : file.eliteReserve )
	if ( savedClip >= 0 && savedReserve >= 0 )
	{
		replacement.SetWeaponPrimaryAmmoCount( savedReserve )
		replacement.SetWeaponPrimaryClipCount( savedClip )
	}
	player.SetActiveWeaponByName( target )
	string label = target == CAMPAIGN_PISTOL_ELITE ? "Wingman Elite" : ( target == CAMPAIGN_PISTOL_WINGMAN ? "Wingman" : "P2016" )
	SendHudMessage( player, label, 0.40, 0.20, 100, 230, 255, 255, 0.05, 2.0, 0.2 )
	printt( "[CampaignPistolSelector] equipped", target )
	return true
}
#endif

// BEGIN GENERATED PISTOL BOOTSTRAP
// GENERATED by tests/Build-PistolBootstrap.cjs. Do not hand-edit.
#if CLIENT
void function CampaignPistol_RequestEnsure(entity player)
{
    player.ClientCommand("run_server compilestring(\"if (\\\"campaign_pistol\\\" in svGlobal.clientCommandCallbacks) { array<entity> p=GetPlayerArray(); array<string> a=[\\\"ensure\\\"]; if(p.len()>0) svGlobal.clientCommandCallbacks[\\\"campaign_pistol\\\"](p[0],a); }\")()")
}

void function CampaignPistol_BootstrapServer(entity player)
{
    file.bootstrapGeneration++
    int generation = file.bootstrapGeneration
    array<string> commands = [
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] <- \"\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"2f2f2047454e4552415445442062792074657374732f4275696c642d506973746f6c426f6f7473747261702e636a732e20446f206e6f742068616e642d656469742e0a2f2f2054686973206973206120636f6e736f6c652d626f6479207061796c6f61642c206e6f742061206e6f726d616c207363726970742d6c6f6164696e67206d616e696665737420656e7472792e0a696620282021497353696e676c65706c617965722829207c\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"7c204765744d61704e616d6528292e66696e6428202273705f22202920213d203020290a2020202072657475726e0a69662028202243616d706169676e506973746f6c426f6f7473747261705265766973696f6e2220696e20676574726f6f747461626c6528292026262065787065637420696e7428676574726f6f747461626c6528295b2243616d706169676e506973746f6c426f6f7473747261705265766973696f6e225d29203d\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"3d2034202626202263616d706169676e5f706973746f6c2220696e207376476c6f62616c2e636c69656e74436f6d6d616e6443616c6c6261636b7320290a7b0a2020202061727261793c737472696e673e20736574757041726773203d205b227365747570225d0a2020202061727261793c656e746974793e20706c6179657273203d20476574506c61796572417272617928290a2020202069662028706c61796572732e6c656e2829\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"203e2030290a20202020202020207376476c6f62616c2e636c69656e74436f6d6d616e6443616c6c6261636b735b2263616d706169676e5f706973746f6c225d28706c61796572735b305d2c20736574757041726773290a202020207072696e74742820225b43616d706169676e506973746f6c426f6f7473747261705d2063757272656e742068616e646c6572207265667265736865643b20616d6d6f207374617465207265746169\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6e65642220290a2020202072657475726e0a7d0a61727261793c626f6f6c3e207265616479203d205b66616c73652c2066616c73652c2066616c73652c2066616c73655d0a61727261793c666c6f61743e2074696d696e67203d205b2d31302e302c202d31302e305d0a61727261793c656e746974793e206f776e6572203d205b6e756c6c5d0a61727261793c696e743e20616d6d6f203d205b2d312c202d312c202d312c202d312c20\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"2d312c202d315d0a61727261793c737472696e673e207374616e646172644d6f6473203d205b5d0a61727261793c737472696e673e20656c6974654d6f6473203d205b5d0a61727261793c737472696e673e2077696e676d616e4d6f6473203d205b5d0a61727261793c61727261793c737472696e673e203e206d6f6473203d205b5d0a6d6f64732e617070656e64287374616e646172644d6f6473290a6d6f64732e617070656e6428\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"656c6974654d6f6473290a6d6f64732e617070656e642877696e676d616e4d6f6473290a656e746974792066756e6374696f6e72656628656e746974792c20737472696e67292043616d706169676e506973746f6c5f46696e644f776e6564203d20656e746974792066756e6374696f6e28656e7469747920706c617965722c20737472696e6720636c6173736e616d65290a7b0a0961727261793c656e746974793e20776561706f6e\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"73203d20706c617965722e4765744d61696e576561706f6e7328290a09666f7265616368202820656e7469747920776561706f6e20696e20776561706f6e7320290a097b0a09096966202820497356616c69642820776561706f6e202920262620776561706f6e2e476574576561706f6e436c6173734e616d652829203d3d20636c6173736e616d6520290a09090972657475726e20776561706f6e0a097d0a0972657475726e206e75\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6c6c0a7d0a626f6f6c2066756e6374696f6e72656628292043616d706169676e506973746f6c5f536572766572456e737572655265616479203d20626f6f6c2066756e6374696f6e2829203a202872656164792c2074696d696e67290a7b0a09696620282021497353696e676c65706c617965722829207c7c204765744d61704e616d6528292e66696e6428202273705f22202920213d203020290a090972657475726e2066616c7365\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"0a09696620282072656164795b305d2026262072656164795b335d20290a090972657475726e20747275650a09696620282072656164795b325d207c7c2054696d652829202d2074696d696e675b305d203c20322e3020290a090972657475726e2066616c73650a0972656164795b325d203d20747275650a0974696d696e675b305d203d2054696d6528290a097472790a097b0a09095072656361636865576561706f6e2820226d70\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"5f776561706f6e5f73656d69706973746f6c2220290a090972656164795b315d203d20747275650a09095072656361636865576561706f6e2820226d705f776561706f6e5f77696e676d616e5f6e2220290a0909696e7420636c697053697a65203d2065787065637420696e742820476574576561706f6e496e666f46696c654b65794669656c645f476c6f62616c4e6f744e756c6c2820226d705f776561706f6e5f77696e676d616e\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"5f6e222c2022616d6d6f5f636c69705f73697a6522202920290a090972656164795b305d203d20636c697053697a65203e20300a097d0a0963617463682028206572726f7220290a097b0a090972656164795b305d203d2066616c73650a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d20456c69746520756e617661696c61626c653b20696e76656e746f727920756e6368616e6765643a22\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"2c206572726f7220290a097d0a097472790a097b0a09095072656361636865576561706f6e2820226d705f776561706f6e5f77696e676d616e2220290a0909696e7420636c697053697a65203d2065787065637420696e742820476574576561706f6e496e666f46696c654b65794669656c645f476c6f62616c4e6f744e756c6c2820226d705f776561706f6e5f77696e676d616e222c2022616d6d6f5f636c69705f73697a65222029\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"20290a090972656164795b335d203d20636c697053697a65203e20300a097d0a09636174636820282077696e676d616e4572726f7220290a097b0a090972656164795b335d203d2066616c73650a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d2057696e676d616e20756e617661696c61626c653b20696e76656e746f727920756e6368616e6765643a222c2077696e676d616e4572726f72\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"20290a097d0a0972656164795b325d203d2066616c73650a09696620282072656164795b305d20290a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d20736572766572207265616479206f6e222c204765744d61704e616d6528292c20223b2057696e676d616e207265616479203d222c2072656164795b335d2c20223b2063616d706169676e5f706973746f6c203c6e6578747c77696e676d\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"616e7c656c6974657c70323031367c7374617475733e2220290a0972657475726e2072656164795b305d0a7d0a626f6f6c2066756e6374696f6e72656628656e74697479292043616d706169676e506973746f6c5f456e73757265417661696c61626c65203d20626f6f6c2066756e6374696f6e28656e7469747920706c6179657229203a202872656164792c2043616d706169676e506973746f6c5f46696e644f776e65642c204361\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6d706169676e506973746f6c5f536572766572456e737572655265616479290a7b0a09696620282021497356616c69642820706c617965722029207c7c20214973416c6976652820706c617965722029207c7c20706c617965722e4973546974616e2829207c7c20706c617965722e4973576561706f6e44697361626c6564282920290a090972657475726e2066616c73650a0972657475726e20497356616c6964282043616d706169\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"676e506973746f6c5f46696e644f776e65642820706c617965722c20226d705f776561706f6e5f73656d69706973746f6c2220292029207c7c20497356616c6964282043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c20226d705f776561706f6e5f77696e676d616e2220292029207c7c20497356616c6964282043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"20226d705f776561706f6e5f77696e676d616e5f6e22202920290a7d0a626f6f6c2066756e6374696f6e72656628656e746974792c2061727261793c737472696e673e292043616d706169676e506973746f6c5f436f6d6d616e64203d20626f6f6c2066756e6374696f6e28656e7469747920706c617965722c2061727261793c737472696e673e206172677329203a202872656164792c2074696d696e672c206f776e65722c20616d\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6d6f2c206d6f64732c2043616d706169676e506973746f6c5f46696e644f776e65642c2043616d706169676e506973746f6c5f536572766572456e7375726552656164792c2043616d706169676e506973746f6c5f456e73757265417661696c61626c65290a7b0a096966202820617267732e6c656e2829203d3d203120262620617267735b305d203d3d202273657475702220290a097b0a090972656164795b305d203d2066616c73\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"650a090972656164795b315d203d2066616c73650a090972656164795b335d203d2066616c73650a090972656164795b325d203d2066616c73650a090974696d696e675b305d203d202d31302e300a090974696d696e675b315d203d202d31302e300a090943616d706169676e506973746f6c5f536572766572456e73757265526561647928290a090972657475726e2072656164795b315d0a097d0a096966202820617267732e6c65\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6e2829203d3d203120262620617267735b305d203d3d2022656e737572652220290a090972657475726e2043616d706169676e506973746f6c5f456e73757265417661696c61626c652820706c6179657220290a09696620282021497356616c69642820706c617965722029207c7c20214973416c6976652820706c617965722029207c7c20706c617965722e4973546974616e2829207c7c20706c617965722e4973576561706f6e44\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"697361626c6564282920290a090972657475726e2066616c73650a09696620282066616c736520290a090972657475726e2066616c73650a09737472696e67206d6f6465203d20617267732e6c656e2829203e2030203f20617267735b305d203a20226e657874220a096966202820617267732e6c656e2829203e2031207c7c2028206d6f646520213d20226e65787422202626206d6f646520213d2022656c69746522202626206d6f\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"646520213d202277696e676d616e22202626206d6f646520213d2022703230313622202626206d6f646520213d202273746174757322202920290a097b0a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d2075736167653a2063616d706169676e5f706973746f6c203c6e6578747c77696e676d616e7c656c6974657c70323031367c7374617475733e2220290a090972657475726e2066616c\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"73650a097d0a09656e74697479207374616e64617264203d2043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c20226d705f776561706f6e5f73656d69706973746f6c2220290a09656e7469747920656c697465203d2043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c20226d705f776561706f6e5f77696e676d616e5f6e2220290a09656e746974792077696e67\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6d616e203d2043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c20226d705f776561706f6e5f77696e676d616e2220290a09656e74697479206e6174697665506973746f6c203d2043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c20226d705f776561706f6e5f6175746f706973746f6c2220290a0969662028206d6f6465203d3d20227374617475732220290a09\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"7b0a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d20456c697465207265616479203d222c2072656164795b305d2c202257696e676d616e207265616479203d222c2072656164795b335d2c20226f776e65642050323031362f57696e676d616e2f456c697465203d222c20497356616c696428207374616e6461726420292c20497356616c6964282077696e676d616e20292c20497356616c\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"69642820656c697465202920290a090972657475726e20747275650a097d0a09626f6f6c20656e746572696e674379636c65203d2021497356616c696428207374616e6461726420292026262021497356616c69642820656c69746520292026262021497356616c6964282077696e676d616e20290a096966202820656e746572696e674379636c652026262021497356616c696428206e6174697665506973746f6c202920290a097b\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"0a090953656e644875644d6573736167652820706c617965722c2022436172727920616e2052453435206f72206379636c6520706973746f6c2066697273742e20596f7572206f746865722067756e732061726520756e6368616e6765642e222c20302e32302c20302e32302c203235352c203232302c203130302c203235352c20302e30352c20332e302c20302e3220290a090972657475726e2066616c73650a097d0a0969662028\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"2054696d652829202d2074696d696e675b315d203c20302e373520290a090972657475726e2066616c73650a0974696d696e675b315d203d2054696d6528290a0969662028206f776e65725b305d20213d20706c6179657220290a097b0a09096f776e65725b305d203d20706c617965720a0909616d6d6f5b305d203d202d310a0909616d6d6f5b315d203d202d310a0909616d6d6f5b325d203d202d310a0909616d6d6f5b335d203d\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"202d310a0909616d6d6f5b345d203d202d310a0909616d6d6f5b355d203d202d310a09096d6f64735b305d203d205b5d0a09096d6f64735b315d203d205b5d0a09096d6f64735b325d203d205b5d0a097d0a09737472696e6720746172676574203d20226d705f776561706f6e5f77696e676d616e5f6e220a0969662028206d6f6465203d3d2022703230313622207c7c2028206d6f6465203d3d20226e65787422202626202820656e\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"746572696e674379636c65207c7c20497356616c69642820656c69746520292029202920290a0909746172676574203d20226d705f776561706f6e5f73656d69706973746f6c220a09656c73652069662028206d6f6465203d3d202277696e676d616e22207c7c2028206d6f6465203d3d20226e6578742220262620497356616c696428207374616e646172642029202920290a0909746172676574203d20226d705f776561706f6e5f\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"77696e676d616e220a09656e74697479206578697374696e67546172676574203d2043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c2074617267657420290a096966202820497356616c696428206578697374696e67546172676574202920290a097b0a0909706c617965722e536574416374697665576561706f6e42794e616d65282074617267657420290a090972657475726e20747275650a09\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"7d0a0943616d706169676e506973746f6c5f536572766572456e73757265526561647928290a0969662028202820746172676574203d3d20226d705f776561706f6e5f77696e676d616e5f6e22202626202172656164795b305d2029207c7c202820746172676574203d3d20226d705f776561706f6e5f77696e676d616e22202626202172656164795b335d2029207c7c202820746172676574203d3d20226d705f776561706f6e5f73\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"656d69706973746f6c22202626202172656164795b315d202920290a097b0a090953656e644875644d6573736167652820706c617965722c2022506973746f6c20736574757020756e617661696c61626c653b20796f75722063757272656e7420776561706f6e732061726520756e6368616e6765642e222c20302e32302c20302e32302c203235352c203232302c203130302c203235352c20302e30352c20332e302c20302e322029\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"0a090972657475726e2066616c73650a097d0a09656e746974792070726576696f7573203d20656e746572696e674379636c65203f206e6174697665506973746f6c203a202820497356616c696428207374616e646172642029203f207374616e64617264203a202820497356616c6964282077696e676d616e2029203f2077696e676d616e203a20656c697465202920290a09656e746974792070726576696f757341637469766520\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"3d20706c617965722e476574416374697665576561706f6e28290a09737472696e672070726576696f7573436c617373203d2070726576696f75732e476574576561706f6e436c6173734e616d6528290a09696e742070726576696f7573436c6970203d2070726576696f75732e476574576561706f6e5072696d617279436c6970436f756e7428290a09696e742070726576696f757352657365727665203d2070726576696f75732e\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"476574576561706f6e5072696d617279416d6d6f436f756e7428290a0961727261793c737472696e673e2070726576696f75734d6f6473203d2070726576696f75732e4765744d6f647328290a09696620282070726576696f7573436c617373203d3d20226d705f776561706f6e5f73656d69706973746f6c2220290a097b0a0909616d6d6f5b305d203d2070726576696f7573436c69700a0909616d6d6f5b315d203d207072657669\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6f7573526573657276650a09096d6f64735b305d203d2070726576696f75734d6f64730a097d0a09656c736520696620282070726576696f7573436c617373203d3d20226d705f776561706f6e5f77696e676d616e5f6e2220290a097b0a0909616d6d6f5b325d203d2070726576696f7573436c69700a0909616d6d6f5b335d203d2070726576696f7573526573657276650a09096d6f64735b315d203d2070726576696f75734d6f64\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"730a097d0a09656c736520696620282070726576696f7573436c617373203d3d20226d705f776561706f6e5f77696e676d616e2220290a097b0a0909616d6d6f5b345d203d2070726576696f7573436c69700a0909616d6d6f5b355d203d2070726576696f7573526573657276650a09096d6f64735b325d203d2070726576696f75734d6f64730a097d0a09706c617965722e54616b65576561706f6e4e6f77282070726576696f7573\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"436c61737320290a0961727261793c737472696e673e207461726765744d6f6473203d20746172676574203d3d20226d705f776561706f6e5f73656d69706973746f6c22203f206d6f64735b305d203a202820746172676574203d3d20226d705f776561706f6e5f77696e676d616e22203f206d6f64735b325d203a206d6f64735b315d20290a097472790a097b0a0909706c617965722e47697665576561706f6e2820746172676574\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"2c207461726765744d6f647320290a097d0a0963617463682028206772616e744572726f7220290a097b0a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d20706973746f6c206772616e74206661696c6564222c207461726765742c206772616e744572726f7220290a097d0a09656e74697479207265706c6163656d656e74203d2043616d706169676e506973746f6c5f46696e644f776e65\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"642820706c617965722c2074617267657420290a09696620282021497356616c696428207265706c6163656d656e74202920290a097b0a09097472790a09097b0a090909706c617965722e47697665576561706f6e282070726576696f7573436c6173732c2070726576696f75734d6f647320290a09097d0a09096361746368202820726573746f72654572726f7220290a09097b0a0909097072696e74742820225b43616d70616967\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"6e506973746f6c53656c6563746f725d20706973746f6c20726573746f726174696f6e206661696c6564222c2070726576696f7573436c6173732c20726573746f72654572726f7220290a09097d0a0909656e7469747920726573746f726564203d2043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c2070726576696f7573436c61737320290a09096966202820497356616c69642820726573746f\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"726564202920290a09097b0a090909726573746f7265642e536574576561706f6e5072696d617279416d6d6f436f756e74282070726576696f75735265736572766520290a090909726573746f7265642e536574576561706f6e5072696d617279436c6970436f756e74282070726576696f7573436c697020290a090909706c617965722e536574416374697665576561706f6e42794e616d65282070726576696f7573436c61737320\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"290a09097d0a09096966202820497356616c6964282070726576696f7573416374697665202920262620497356616c6964282043616d706169676e506973746f6c5f46696e644f776e65642820706c617965722c2070726576696f75734163746976652e476574576561706f6e436c6173734e616d6528292029202920290a090909706c617965722e536574416374697665576561706f6e42794e616d65282070726576696f75734163\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"746976652e476574576561706f6e436c6173734e616d65282920290a09097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d206571756970206661696c65643b20617474656d7074656420726573746f726174696f6e206f662070726576696f757320706973746f6c222c2074617267657420290a090972657475726e2066616c73650a097d0a09696e74207361766564436c6970203d207461726765\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"74203d3d20226d705f776561706f6e5f73656d69706973746f6c22203f20616d6d6f5b305d203a202820746172676574203d3d20226d705f776561706f6e5f77696e676d616e22203f20616d6d6f5b345d203a20616d6d6f5b325d20290a09696e7420736176656452657365727665203d20746172676574203d3d20226d705f776561706f6e5f73656d69706973746f6c22203f20616d6d6f5b315d203a202820746172676574203d3d\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"20226d705f776561706f6e5f77696e676d616e22203f20616d6d6f5b355d203a20616d6d6f5b335d20290a0969662028207361766564436c6970203e3d203020262620736176656452657365727665203e3d203020290a097b0a09097265706c6163656d656e742e536574576561706f6e5072696d617279416d6d6f436f756e74282073617665645265736572766520290a09097265706c6163656d656e742e536574576561706f6e50\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"72696d617279436c6970436f756e7428207361766564436c697020290a097d0a09706c617965722e536574416374697665576561706f6e42794e616d65282074617267657420290a09737472696e67206c6162656c203d20746172676574203d3d20226d705f776561706f6e5f77696e676d616e5f6e22203f202257696e676d616e20456c69746522203a202820746172676574203d3d20226d705f776561706f6e5f77696e676d616e\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"22203f202257696e676d616e22203a202250323031362220290a0953656e644875644d6573736167652820706c617965722c206c6162656c2c20302e34302c20302e32302c203130302c203233302c203235352c203235352c20302e30352c20322e302c20302e3220290a097072696e74742820225b43616d706169676e506973746f6c53656c6563746f725d206571756970706564222c2074617267657420290a0972657475726e20\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"747275650a7d0a43616d706169676e506973746f6c5f536572766572456e73757265526561647928290a69662028202263616d706169676e5f706973746f6c2220696e207376476c6f62616c2e636c69656e74436f6d6d616e6443616c6c6261636b7320290a202020207376476c6f62616c2e636c69656e74436f6d6d616e6443616c6c6261636b735b2263616d706169676e5f706973746f6c225d203d2043616d706169676e506973\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"746f6c5f436f6d6d616e640a656c73650a20202020416464436c69656e74436f6d6d616e6443616c6c6261636b28202263616d706169676e5f706973746f6c222c2043616d706169676e506973746f6c5f436f6d6d616e6420290a676574726f6f747461626c6528295b2243616d706169676e506973746f6c426f6f7473747261705265766973696f6e225d203c2d20340a7072696e74742820225b43616d706169676e506973746f6c\"",
        "run_server getroottable()[\"CampaignPistolBootstrapHex\"] += \"426f6f7473747261705d2068616e646c657220696e7374616c6c65643b20656c697465207265616479203d222c2072656164795b305d2c20223b2057696e676d616e207265616479203d222c2072656164795b335d20290a\"",
        "run_server compilestring(\"{ string h = expect string(getroottable()[\\\"CampaignPistolBootstrapHex\\\"]); string s = \\\"\\\"; for(int i=0;i<h.len();i+=2){int a=expect int(h[i]);int b=expect int(h[i+1]);s+=format(\\\"%c\\\",(a<=57?a-48:a-87)*16+(b<=57?b-48:b-87));} delete getroottable()[\\\"CampaignPistolBootstrapHex\\\"]; try { compilestring(s)(); } catch(error) { printt(\\\"[CampaignPistolBootstrap] failed - inventory unchanged\\\",error); } }\")()"
    ]
    foreach (string command in commands)
    {
        if (generation != file.bootstrapGeneration || !IsValid(player) || GetMapName().find("sp_") != 0)
            return
        player.ClientCommand(command)
        wait 0.0
    }
    printt("[CampaignPistolBootstrap] server payload submitted; check server completion marker")
}
#endif
// END GENERATED PISTOL BOOTSTRAP
