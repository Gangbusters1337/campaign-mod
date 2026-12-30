global function CampaignEnemyMultiplier_Init
global function CampaignArmory_SpawnBox
global function CampaignArmory_RemoveAimedBox
global function CampaignEnemyMultiplier_BeaconClimbGround
global function CampaignEnemyMultiplier_BeaconPilotFocus
global function CampaignEnemyMultiplier_EffectPilotCombat
global function CampaignEnemyMultiplier_BeaconArcPickupStarted

struct CampaignAbyssReplayMark
{
	int id
	int stage
	vector origin
	vector approach
	bool crouched
	bool support
	bool mobile
	bool repair
	float closestPlayerDistance = 999999.0
	string phase = ""
	string anchor = ""
	string weapon = "mp_weapon_rspn101"
	float releaseRadius = 700.0
	float releaseDelay = 0.0
}

struct CampaignAbyssReplayLifetime
{
	entity npc
	entity support
	bool admitted = false
}

struct CampaignAdvanceFront
{
	entity npc
	bool died = false
	bool ended = false
	int advances = 0
}

struct CampaignAdvanceState
{
	entity npc
	string phase
	bool enabled = false
	bool mobile = false
	bool nearest = false
	bool armed = false
	bool spent = false
	bool advanced = false
	bool moving = false
	float nextCheck = 0.0
	float deadline = 0.0
	float nextLog = 0.0
	float minimumRange = 360.0
	string lastReason = ""
	vector playerSample
	vector goal
	array<CampaignAdvanceFront> front
}

// Campaign action prototype scope: Crash Site, the three Into the Abyss maps,
// and the surveyed opening and spoke-2 portions of Effect and Cause. Only detached ordinary
// infantry, Spectres, wildlife, and explicitly
// surveyed platform shooters are added. Story actors, named bosses, vanilla
// arrays, and fixed-index dialogue actors are deliberately excluded.
const int CAMPAIGN_ENEMY_MULTIPLIER = 3
const int MAX_LIVE_EXTRA_ENEMIES = 60
const int MAX_SEWERS_FLOW_EXTRAS = 26
const int MAX_OPENING_EXTRAS = 120
const int MAX_LIVE_OPENING_COPY_EXTRAS = 6
const int MAX_PATH_EXTRAS = 96
const int MAX_CANYON_EXTRAS = 144
const int MAX_SNIPER_EXTRAS = 32
const int MAX_POST_CAVE_EXTRAS = 128
const int MAX_LIVE_CANYON_PRESSURE_EXTRAS = 4
const int MAX_LIVE_POST_HELMET_EXTRAS = 7
const int MAX_LIVE_BATTERY3_PATH_EXTRAS = 12
const int MAX_INTO_ABYSS_EXTRAS = 512
const int MAX_LIVE_INTO_ABYSS_TRAVERSAL_EXTRAS = 16
const int MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS = 20
const float INTO_ABYSS_PHASE_CAPACITY_TIMEOUT = 8.0
const float ANCHORED_SURFACE_SPAWN_LIFT = 72.0
const float BATTERY3_PATH_WAVE_WAIT_TIMEOUT = 30.0
const float BATTERY3_PATH_OPENING_WAVE_GAP = 6.0
const float BATTERY3_PATH_LATER_WAVE_GAP = 3.0
const int BATTERY3_PATH_CLEANUP_WAVE_SURVIVORS = 4
const float EXTRA_COPY_INITIAL_DELAY = 0.45
const float EXTRA_COPY_INTERVAL = 0.75
const float CANYON_WAVE_ORDINAL_DELAY = 1.75
const float MIN_SCRIPTED_SPAWN_PLAYER_SEPARATION = 600.0
const int CAMPAIGN_DROPPED_WEAPON_LIMIT = 16
// Standard campaign pistol only; reserve is replenished, never the magazine.
const int CAMPAIGN_STANDARD_PISTOL_RESERVE = 60
const float SPAWN_DIAGNOSTIC_BREADCRUMB_INTERVAL = 0.25
const float SPAWN_DIAGNOSTIC_BREADCRUMB_WINDOW = 15.0
const float SPAWN_DIAGNOSTIC_MIN_TRAVEL_DISTANCE = 96.0
const float SPAWN_DIAGNOSTIC_SEGMENT_DISTANCE = 1400.0
const float SPAWN_DIAGNOSTIC_SEGMENT_HEIGHT = 640.0
const float SPAWN_DIAGNOSTIC_TRAVERSED_RADIUS = 500.0
const float SPAWN_DIAGNOSTIC_BEHIND_DOT = -0.50
const float SPAWN_DIAGNOSTIC_VISIBLE_FOV_DOT = 0.25
const float SPAWN_DIAGNOSTIC_STRAGGLER_DISTANCE = 900.0
const float SPAWN_DIAGNOSTIC_STRAGGLER_TIME = 4.0
const float SPAWN_DIAGNOSTIC_RECENT_ATTACK_AGE = 6.0

// DEVELOPMENT ONLY. Customer/release packaging must set this false or strip
// the diagnostic block before building; gameplay spawns remain independent.
const bool CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED = false
// TEMPORARY graphics bisect (user request, October 23): true disables every mod
// spawn/controller on sp_hub_timeshift so Effect and Cause runs at vanilla density.
const bool CAMPAIGN_EFFECT_VANILLA_DENSITY_TEST = false
// Graphics-density budget: living mod-added hostiles on Effect and Cause (natives are
// logged but not counted; Security's 40+ racked native stalkers blocked every wave).
// Admission only; never delete native mission actors to enforce this budget.
// User request (October 24): uncapped run reached 41 added and distorted strongly;
// 15 and 20 ran clean.
const int CAMPAIGN_EFFECT_TOTAL_ENEMY_TEST_LIMIT = 20

// ISOLATED ARK NATIVE PASS: clean combat copies, never native spawner clones.
struct CampaignArkNativeSeed
{
	entity original
	entity mover
	string sourceName = ""
	int stage = -1
	int lane = 0
	vector localOrigin = <0,0,0>
	int copyCount = 0
}

struct CampaignEnemySpawnDiagnostic
{
	int spawnId = 0
	int entityIndex = -1
	string scriptName = ""
	string anchorId = ""
	string phase = ""
	vector requestedOrigin = <0, 0, 0>
	vector finalOrigin = <0, 0, 0>
	float spawnTime = 0.0
	float firstCombatGoalTime = -1.0
	bool cleanupRequested = false
	bool ordinary = true
	bool intentionalFlank = false
	bool prewarmedHeld = false
	bool stationarySniper = false
	bool diagnosticsEnabled = false
	bool movementConfident = false
	bool traversed = false
	bool behind = false
	bool inFOV = false
	bool hasLOS = false
	bool visiblePopin = false
	int startPoint = -1
	vector playerOrigin = <0, 0, 0>
	vector travelVector = <0, 0, 0>
	float travelDot = 0.0
	float viewDot = 0.0
	float playerDistance = 0.0
	float behindSince = -1.0
	bool stragglerLogged = false
	float lastRearAttackTime = -1.0
	bool rearBackSpawnLogged = false
}

struct CampaignEnemyPlayerBreadcrumb
{
	vector origin = <0, 0, 0>
	float time = 0.0
	int startPoint = -1
	int playerEntityIndex = -1
}

struct
{
	array<entity> armoryBoxes // 2026-11-17 armory boxes (placed or authored)
	entity armoryCrate // the open box (one at a time)
	entity armoryPlayer
	float armoryLastInput = 0.0
	int armoryGeneration = 0
	bool armorySecondary = false
	int armoryIndex = 0
	int armoryStage = 0 // 0 weapon carousel, 1 attachments for the picked weapon
	int armoryRow = 0 // attachments: 0 optic, 1 mod, 2 mod
	array<int> armoryPicks // attachments: optic, mod, mod (0 = iron sights / none); filled on open
	bool armoryEliteRestored = false // Wingman Elite carry-over runs once per level load
	float armoryJumpBlockUntil = 0.0 // X (A) on the box must not jump, even on the frame it closes the box
	table<entity, bool> armoryJumpHooked
	table<entity, vector> armoryBaseAngles // yaw that faces the Pilot (the open case faces it natively)
	table<entity, entity> armoryOpenCases // closed box -> its hidden open case
	table<entity, array<entity> > armoryEmitters // closed box -> emitter ring and bulb (shown with the open case)
	bool armoryEmittersReady = false
	array<CampaignAdvanceState> advanceStates
	table<entity, CampaignAdvanceFront> advanceFronts
	bool crashsiteControllerStarted = false
	bool sewersCorkscrewControllerStarted = false
	int sewersCorkscrewExtrasSpawned = 0
	bool sewersNoteControllerStarted = false
	int sewersNoteExtrasSpawned = 0
	bool sewersPassControllerStarted = false
	bool sewersPassExitEmbarked = false
	int sewersPassCorkSpawned = 0
	int sewersPassPipeSpawned = 0
	int sewersPassArenaSpawned = 0
	int sewersPassExitSpawned = 0
	bool sewersFlowControllerStarted = false
	int sewersFlowExtrasSpawned = 0
	int nextNpcIdentityId = 1
	bool pistolReserveControllerStarted = false
	bool boomtownStartControllerStarted = false
	bool abyssPassControllerStarted = false
	int abyssPassIntroSpawned = 0
	int abyssPassPropSpawned = 0
	int abyssPassHallSpawned = 0
	bool boomtownControllerStarted = false
	bool abyssDroneReady = false
	bool boomtownEndControllerStarted = false
	bool hubTimeshiftControllerStarted = false
	array<CampaignAbyssReplayMark> effectPreparedQueue
	int effectPreparedPending = 0
	float effectDensityNextLogTime = 0.0
	float deletionNextCapLog = 0.0
	int effectPreparedNextId = 200000
	float effectPressureNextSample = 0.0
	int effectPressureSample = 0
	table<string, int> effectRoleNextByPhase
	float effectDescentNextRelease = 0.0
	float effectEarlyLectureNextRelease = 0.0
	bool timeshiftSpoke02ControllerStarted = false
	bool beaconSpoke0ControllerStarted = false
	bool continuedControllerStarted = false
	bool arkNativeControllerStarted = false
	array<entity> arkNativeObserved
	table<string, int> arkNativeReserved
	table<int, int> arkNativeBorn
	table<int, float> arkNativeNextAt
	int beaconFirstTowerDeaths = 0
	bool beaconControlAmbushAlerted = false // 19685: shared alert for the control-room trio
	array<entity> beaconControlAmbushGuards // 20145: a guard killed outright also alerts the rest
	bool beaconLandingDronesStarted = false
	bool beaconArcPickupStarted = false
	int beaconLandingDronesSpawned = 0
	int beaconLandingDroneDeaths = 0
	float beaconLandingNextDroneAt = 0.0
	bool foldHillTitanCommitted = false
	bool creatingExtra = false
	bool firstWallrunCheckpointRecovered = false
	int openingExtrasSpawned = 0
	int pathExtrasSpawned = 0
	int canyonExtrasSpawned = 0
	int sniperExtrasSpawned = 0
	int postCaveExtrasSpawned = 0
	int intoAbyssExtrasSpawned = 0
	int sniperOriginalsSeen = 0
	int pathProwlerOriginalsSeen = 0
	int canyonLeftAnchorsReserved = 0
	int canyonRightAnchorsReserved = 0
	int battery3AnchorsReserved = 0
	int nextSpawnDiagnosticId = 1
	int breadcrumbPlayerEntityIndex = -1
	int breadcrumbStartPoint = -1
	array<CampaignEnemyPlayerBreadcrumb> breadcrumbs
	table<entity, CampaignEnemySpawnDiagnostic> spawnDiagnostics
	array<entity> processedEnemies
	array<entity> spawnedEnemies
	array<entity> openingEnemies
	array<entity> openingCopyEnemies
	array<entity> pathEnemies
	array<entity> canyonEnemies
	array<entity> sniperEnemies
	array<entity> postCaveEnemies
	array<entity> intoAbyssEnemies
	bool ashBoardingPromptStarted = false
	int abyssReplayPending = 0
} file

void function CampaignEnemyMultiplier_Init()
{
	CampaignArmory_Init()
	CampaignEnemyMultiplier_PrepareAbyssDroneAssets()
	// Keep more battlefield pickups around, but retain the engine's finite cap.
	// Crash Site's three deliberate BT-area cleanup calls remain untouched.
	SetConVarInt( "dropped_weapon_limit", CAMPAIGN_DROPPED_WEAPON_LIMIT )
	printt(
		"[CampaignEnemyMultiplier] dropped weapon limit =",
		GetConVarInt( "dropped_weapon_limit" )
	)

	// These callbacks are observers only. They never alter a vanilla NPC and
	// only accept the exact source names/groups listed below.
	AddSpawnCallback( "npc_soldier", CampaignEnemyMultiplier_OnNPCSpawned )
	AddSpawnCallback( "npc_spectre", CampaignEnemyMultiplier_OnNPCSpawned )
	AddSpawnCallback( "npc_prowler", CampaignEnemyMultiplier_OnNPCSpawned )
	AddSpawnCallback( "npc_drone", CampaignEnemyMultiplier_OnNPCSpawned )
	AddCallback_EntitiesDidLoad( CampaignEnemyMultiplier_EntitiesDidLoad )
	if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED )
	{
		AddCallback_OnPlayerRespawned( CampaignEnemyMultiplier_OnPlayerRespawned )
		AddDamageCallback( "player", CampaignEnemyMultiplier_OnPlayerDamaged )
	}
	printt( "[CampaignEnemyMultiplier] loaded; multiplier =", CAMPAIGN_ENEMY_MULTIPLIER )
}

void function CampaignEnemyMultiplier_EntitiesDidLoad()
{
	CampaignEnemyMultiplier_StartPistolReserve()
	string mapName = GetMapName()
	if ( file.abyssDroneReady && mapName == "sp_boomtown_end" )
	{
		thread CampaignEnemyMultiplier_ApproachDrones( "abyss3_towers", "21907", < -12470, -9470, -2890>, < -11696, -9430, -2510>,
			[ < -11420, -10557, -2120>, < -11220, -10420, -2120> ] )
		thread CampaignEnemyMultiplier_ApproachDrones( "abyss3_dome", "21922", < -9670, -9700, -1870>, < -9220, -9610, -1680>,
			[ < -8285, -9220, -1690>, < -8245, -9520, -1690> ] )
	}
	if ( file.abyssDroneReady && mapName == "sp_hub_timeshift" )
		thread CampaignEnemyMultiplier_ApproachDrones( "effect_window_drones", "21985", < -1705, -7412, 428>, < -1867, -6970, 555>,
			[ < -2020, -6320, 625>, < -1710, -6320, 625> ] )
	if ( mapName == "sp_sewers1" )
	{
		CampaignEnemyMultiplier_SewersCorkscrewEntitiesDidLoad()
		CampaignEnemyMultiplier_SewersNotesEntitiesDidLoad()
		CampaignEnemyMultiplier_SewersPassEntitiesDidLoad()
		CampaignEnemyMultiplier_SewersFlowEntitiesDidLoad()
		return
	}
	if ( mapName == "sp_crashsite" )
	{
		CampaignEnemyMultiplier_CrashSiteEntitiesDidLoad()
		return
	}
	if ( mapName == "sp_boomtown_start" )
	{
		CampaignEnemyMultiplier_BoomtownStartEntitiesDidLoad()
		return
	}
	if ( mapName == "sp_boomtown" )
	{
		CampaignEnemyMultiplier_BoomtownEntitiesDidLoad()
		return
	}
	if ( mapName == "sp_boomtown_end" )
	{
		CampaignEnemyMultiplier_BoomtownEndEntitiesDidLoad()
		thread CampaignEnemyMultiplier_AshBoardingPrompt()
		return
	}
	if ( mapName == "sp_hub_timeshift" )
	{
		CampaignEnemyMultiplier_HubTimeshiftEntitiesDidLoad()
		return
	}
	if ( mapName == "sp_timeshift_spoke02" )
		CampaignEnemyMultiplier_TimeshiftSpoke02EntitiesDidLoad()
	// The militia hub and its opening markers are deliberately NOT armed.
	if ( mapName == "sp_beacon_spoke0" )
		CampaignEnemyMultiplier_BeaconSpoke0EntitiesDidLoad()
	if ( mapName == "sp_skyway_v1" || mapName == "sp_beacon" || mapName == "sp_s2s" )
		CampaignEnemyMultiplier_ContinuedEntitiesDidLoad()
}

bool function CampaignEnemyMultiplier_ShouldArmAshBoardingPrompt( int stage, bool bossDefeated, bool alive, bool inTitan )
{
	return ( stage == 3 || stage == 4 ) && !bossDefeated && alive && !inTitan
}

void function CampaignEnemyMultiplier_AshBoardingPrompt()
{
	if ( file.ashBoardingPromptStarted || GetMapName() != "sp_boomtown_end" )
		return
	file.ashBoardingPromptStarted = true
	while ( GetMapName() == "sp_boomtown_end" )
	{
		bool defeated = Flag( "ashFight_ash_killed" )
		foreach ( entity player in GetPlayerArray() )
		{
			if ( !IsValid( player ) )
				continue
			// Arm only; the client shows the cue on accepted native BT playback.
			bool active = CampaignEnemyMultiplier_ShouldArmAshBoardingPrompt(
				GetCurrentStartPointIndex(), defeated, IsAlive( player ), player.IsTitan() )
			Remote_CallFunction_NonReplay( player, "ServerCallback_CampaignBTBoardingPrompt", active )
		}
		if ( defeated )
			return
		// Repeated active messages do not reset the playback baseline or pulses.
		wait 0.5
	}
}

void function CampaignEnemyMultiplier_StartPistolReserve()
{
	if ( !IsSingleplayer() || GetMapName().find( "sp_" ) != 0 || file.pistolReserveControllerStarted )
		return

	file.pistolReserveControllerStarted = true
	thread CampaignEnemyMultiplier_PistolReserveThink()
	printt( "[CampaignPistol] standard pistol reserve enabled; normal magazines and reloads retained." )
}

void function CampaignEnemyMultiplier_SewersCorkscrewEntitiesDidLoad()
{
	if ( file.sewersCorkscrewControllerStarted || GetCurrentStartPointIndex() > 3 )
		return
	file.sewersCorkscrewControllerStarted = true
	thread CampaignEnemyMultiplier_SewersCorkscrewMarkedEncounter()
	printt( "[CampaignEnemyMultiplier] Blood and Rust mark 11309 armed: one Spectre and two drones only" )
}

void function CampaignEnemyMultiplier_SewersCorkscrewMarkedEncounter()
{
	string phase = "sewers_corkscrew_11309"
	// Accepted manual mark 11309 / robot request 11310. Keep these three actors
	// separate from the human route additions; never copy story squads.
	vector robotOrigin = < -1066.38, 3693.67, 217.399>
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
			&& !players[0].IsTitan() && !players[0].IsWeaponDisabled()
			&& DistanceSqr( players[0].GetOrigin(), robotOrigin ) <= 2560000 )
			break
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		[robotOrigin], ["npc_spectre"], ["mp_weapon_rspn101"], phase,
		<32, 32, 48>, false, 112.0, 0.35, 0.65, "blood_mark_11309", false, false, -1, true, false
	)
	// Both positions passed a 128x128x80 static-world hull clearance test and
	// unobstructed traces to the pipe mark in the running sp_sewers1 map.
	array<vector> droneOrigins = [ < -700, 3500, 420>, < -600, 3300, 500> ]
	foreach ( vector origin in droneOrigins )
	{
		while ( false && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			wait 0.25
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			return
		TraceResults clearance = TraceHull( origin, origin + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>, null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( clearance.startSolid || clearance.fraction < 1.0 )
		{
			printt( "[CampaignEnemyMultiplier] blocked Blood and Rust drone seat", origin )
			continue
		}
		CampaignEnemyMultiplier_SpawnTraversalDrone( origin, phase )
		wait 0.65
	}
	printt( "[CampaignEnemyMultiplier] Blood and Rust marked encounter spawned", file.sewersCorkscrewExtrasSpawned, "of 3" )
}

// September 15 Corkscrew ADD marks, interpreted with their saved notes.
// Notes specify the class/count of nearby marks, not a second duplicate batch.
void function CampaignEnemyMultiplier_SewersNotesEntitiesDidLoad()
{
	if ( file.sewersNoteControllerStarted || GetCurrentStartPointIndex() > 3 )
		return
	file.sewersNoteControllerStarted = true
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_note_12344", <50, 1950, 160>, 2300.0,
		[ <125.521, 1884.18, 160.031>, <28.114, 1894.73, 160.031> ], "npc_spectre" )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_note_12346", < -505, 2262, 160>, 2100.0,
		[ < -505.823, 2262.08, 160.031> ], "npc_spectre" )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_note_12351", < -928, 1955, 160>, 2100.0,
		[ < -927.271, 1909.42, 160.031>, < -929.121, 2000.43, 160.031> ], "npc_spectre" )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_note_12352", < -1750, -750, 448>, 1800.0,
		[ < -2523.36, -883.508, 448.031>, < -2081.66, -692.713, 448.031>,
		  < -1960.57, -559.405, 448.031>, < -812.274, -814.856, 448.031>,
		  < -1728.65, -882.651, 448.031> ], "npc_soldier" )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_note_12359", < -3602, -1458, 700>, 1400.0,
		[ < -3602.72, -1458.72, 699.894> ], "npc_spectre", "sewers_corkscrew_notes", 3, true )
	thread CampaignEnemyMultiplier_SewersNoteDrones()
	// 12604: arm the upper pair while the player is still on the lower approach.
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_note_12363", < -3037, -2230, 700>, 1700.0,
		[ < -3032.85, -2169.2, 864.031>, < -3041.63, -2298.61, 864.031> ], "npc_soldier" )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12367_12368", < -650, -945, 864>, 1800.0,
		[ < -576.766, -920.806, 864.031>, < -716.222, -969.178, 864.031> ], "npc_soldier" )
	printt( "[CampaignBloodNotes] armed: six Spectres, nine humans, two drones; 17 finite slots" )
}

bool function CampaignEnemyMultiplier_WaitForSewersNote( vector center, float radius, string phase = "sewers_corkscrew_notes", int stage = 3 )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		bool exitReady = phase != "sewers_pass_exit" || GetCurrentStartPointIndex() >= 7 || Flag( "PilotArena_Combat_Done" )
		if ( exitReady && !false && GetCurrentStartPointIndex() == stage && players.len() > 0
			&& IsValid( players[0] ) && IsAlive( players[0] ) && !players[0].IsTitan()
			&& !players[0].IsWeaponDisabled() && Distance2D( players[0].GetOrigin(), center ) <= radius
			&& fabs( players[0].GetOrigin().z - center.z ) <= 280.0 )
			return true
		wait 0.25
	}
	return false
}

void function CampaignEnemyMultiplier_SewersNoteGround( string anchor, vector center, float radius, array<vector> origins, string classname,
	string phase = "sewers_corkscrew_notes", int stage = 3, bool anchored = false )
{
	bool earlyCorkscrewPair = anchor == "blood_note_12363"
	if ( !CampaignEnemyMultiplier_WaitForSewersNote( center, radius, phase, stage ) )
		return
	float deadline = Time() + 35.0
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		pending.append( index )
	while ( pending.len() > 0 && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( Distance2D( player.GetOrigin(), center ) > radius + 350.0 || player.IsTitan()
			|| fabs( player.GetOrigin().z - center.z ) > 408.0 )
			return
		if ( false || player.IsWeaponDisabled()
			|| ( !earlyCorkscrewPair && ( CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 8
			|| CampaignEnemyMultiplier_ContinuedHostiles( player, player.GetOrigin(), 1800.0 ) >= 14 ) ) )
		{
			wait 0.40
			continue
		}
		int next = pending[0]
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origins[next], true )
		float separation = anchored ? 64.0 : 80.0
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origins[next], separation ) || ( placement.inFOV && placement.hasLOS ) )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.40
			continue
		}
		if ( anchored )
		{
			// These two marks passed floor/settling checks but not a path to the
			// player. Keep human platform shooters; no forced robot or relocation.
			vector ornull ground = CampaignEnemyMultiplier_ContinuedGround( origins[next], player )
			if ( ground != null && CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			{
				vector origin = expect vector( ground )
				entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC( classname, TEAM_IMC, origin + <0, 0, 12>,
					<0, 0, 0>, "mp_weapon_rspn101", "", "", phase, anchor + "_" + next, origins[next], true )
				if ( IsValid( extra ) )
				{
					CampaignEnemyMultiplier_RecordExtra( extra, phase )
					if ( anchor == "blood_note_12359" )
						thread CampaignEnemyMultiplier_LocalFiringSeat( extra, origin, phase )
					else
						thread CampaignEnemyMultiplier_AnchoredPlatformHold( extra, origin, phase, false, true )
				}
			}
		}
		else
			CampaignEnemyMultiplier_SpawnPlacedGroundGroup( [origins[next]], [classname], ["mp_weapon_rspn101"], phase,
				<32, 32, 48>, false, 80.0, 0.35, 0.65, anchor + "_" + next, true, false, -1, true, false )
		pending.remove( 0 )
	}
}

void function CampaignEnemyMultiplier_SewersNoteDrones()
{
	const string phase = "sewers_corkscrew_notes"
	if ( !CampaignEnemyMultiplier_WaitForSewersNote( < -3343.67, -2084.4, 758.779>, 1600.0 ) )
		return
	// Note 12360 hit a wall. Offset into the room along its recorded normal,
	// separate the two seats along that face, then require clear drone hulls.
	// These aerial seats are derived from the note, not runtime-verified marks.
	array<vector> origins = [ < -3253.67, -1994.4, 854.779>, < -3413.67, -1834.4, 918.779> ]
	float deadline = Time() + 35.0
	int next = 0
	while ( next < origins.len() && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( player.IsTitan() || DistanceSqr( player.GetOrigin(), < -3343.67, -2084.4, 758.779> ) > 3802500.0 )
			return
		vector origin = origins[next]
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( false || player.IsWeaponDisabled() || CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 8
			|| CampaignEnemyMultiplier_ContinuedHostiles( player, player.GetOrigin(), 1800.0 ) >= 14
			|| !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 192.0 ) || ( placement.inFOV && placement.hasLOS ) )
		{
			wait 0.40
			continue
		}
		TraceResults clearance = TraceHull( origin, origin + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>, null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( !clearance.startSolid && clearance.fraction == 1.0 )
			CampaignEnemyMultiplier_SpawnTraversalDrone( origin, phase )
		else
			printt( "[CampaignBloodNotes] blocked drone seat for note 12360", origin )
		next++
		wait 0.65
	}
}

// Later September 15 pass, captures 12370-12410. Settled accepted positions;
// no text notes were submitted in this batch. Rejected 12383/12405/12408 excluded.
bool function CampaignEnemyMultiplier_IsSewersPassPhase( string phase )
{
	return phase == "sewers_pass_cork" || phase == "sewers_pass_pipe"
		|| phase == "sewers_pass_arena" || phase == "sewers_pass_exit"
}

bool function CampaignEnemyMultiplier_SewersPassPhaseCancelled( string phase )
{
	if ( GetMapName() != "sp_sewers1" )
		return true
	int stage = GetCurrentStartPointIndex()
	if ( phase == "sewers_pass_cork" )
		return stage > 3 || Flag( "CorkscrewRoomDone" )
	if ( phase == "sewers_pass_pipe" )
		return stage > 4 || Flag( "PipeRoomClimbDone" )
	if ( phase == "sewers_pass_arena" )
		return stage > 5 || Flag( "PilotArena_PumpSwitchActivated" )
	if ( phase == "sewers_pass_exit" )
	{
		if ( stage > 7 || Flag( "KaneArena_spawn_kane" ) )
			return true
		array<entity> players = GetPlayerArray()
		if ( stage >= 6 && ( stage >= 7 || Flag( "PilotArena_Combat_Done" ) )
			&& players.len() > 0 && IsValid( players[0] ) && players[0].IsTitan() )
			file.sewersPassExitEmbarked = true
		return file.sewersPassExitEmbarked
	}
	return true
}

void function CampaignEnemyMultiplier_SewersPassEntitiesDidLoad()
{
	if ( file.sewersPassControllerStarted )
		return
	file.sewersPassControllerStarted = true
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12370_12371", < -2000, -150, 994>, 1500.0,
		[ < -1805.66, -45.8993, 994.251>, < -2158.02, -277.703, 994.251> ], "npc_soldier", "sewers_pass_cork", 3 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12373_12374", < -2670, -610, 864>, 1500.0,
		[ < -2746.8, -575.711, 864.089>, < -2597.44, -639.816, 864.031> ], "npc_soldier", "sewers_pass_cork", 3 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12375_12376_12377", < -3000, 620, 864>, 1500.0,
		[ < -2902.22, 490.92, 864.031>, < -2855.1, 629.343, 864.031>, < -3289.38, 796.943, 864.031> ], "npc_soldier", "sewers_pass_pipe", 4 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_mark_12378", < -3903, 616, 864>, 1250.0,
		[ < -3903.24, 615.874, 864.031> ], "npc_soldier", "sewers_pass_pipe", 4 )
	// Replaces the older blood_pipe_middle single at mark 2425, 71 units away.
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12379_12380", < -4140, 1350, 1210>, 1100.0,
		[ < -4095.28, 1327.86, 1210.48>, < -4185.02, 1372.47, 1210.48> ], "npc_soldier", "sewers_pass_pipe", 4 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12381_12382", < -4240, 200, 1856>, 1500.0,
		[ < -4242.13, 170.057, 1856.03>, < -4236.88, 234.765, 1856.03> ], "npc_soldier", "sewers_pass_pipe", 4, true )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12384_12385_12386", < -5800, -250, 1984>, 1400.0,
		[ < -5917.43, -334.4, 1984.04>, < -6020.62, -250.739, 1984.04>, < -5504.99, -130.673, 1984.03> ], "npc_soldier", "sewers_pass_arena", 5 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12387_12388_12390", < -6100, 350, 1984>, 1400.0,
		[ < -6456.57, 340.197, 1984.04>, < -6326.86, 166.183, 1984.04>, < -5732.93, 552.35, 1984.04> ], "npc_soldier", "sewers_pass_arena", 5 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12391_12392_12393", < -5650, 1040, 1733>, 1400.0,
		[ < -5550.47, 1022.58, 1734.14>, < -5927.79, 895.799, 1732.05>, < -5446.05, 1215.58, 1732.91> ], "npc_soldier", "sewers_pass_arena", 5 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12394_12395_12398", < -6500, 900, 1730>, 1400.0,
		[ < -6292.31, 938.605, 1736.8>, < -6349.07, 867.046, 1736.88>, < -6964.18, 846.6, 1707.03> ], "npc_soldier", "sewers_pass_arena", 5 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12396_12397", < -7570, 930, 1673>, 1500.0,
		[ < -7407.08, 939.013, 1672.72>, < -7740.91, 919.502, 1672.49> ], "npc_soldier", "sewers_pass_arena", 5 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12399_12400", < -6950, 2660, 1928>, 1400.0,
		[ < -6890.78, 2672.47, 1928.04>, < -7005.59, 2649.92, 1928.04> ], "npc_soldier", "sewers_pass_arena", 5 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12402_12403_12404", < -7550, -600, 1906>, 1400.0,
		[ < -7377.45, -714.703, 1906.14>, < -7221.28, -472.723, 1906.14>, < -7874.54, -615.568, 1906.14> ], "npc_soldier", "sewers_pass_exit", 6 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12406_12407", < -9950, -480, 1674>, 1300.0,
		[ < -10011.5, -496.338, 1674.03>, < -9876.48, -457.72, 1674.03> ], "npc_soldier", "sewers_pass_exit", 6 )
	thread CampaignEnemyMultiplier_SewersNoteGround( "blood_marks_12409_12410", < -10600, -1300, 1674>, 1350.0,
		[ < -10535.2, -1423.83, 1674.03>, < -10673.3, -1208.83, 1674.03> ], "npc_soldier", "sewers_pass_exit", 7 )
	printt( "[CampaignBloodMarks] armed: 35 accepted human positions; 2 anchored; native pump defense and Kane excluded" )
}

// Blood and Rust only. Read native progression; never change its spawners,
// kill arrays, flags, dialogue actors, pump defense or Kane encounter.
bool function CampaignEnemyMultiplier_IsSewersFlowPhase( string phase )
{
	return phase == "sewers_split_flow" || phase == "sewers_sludge_flow"
		|| phase == "sewers_pipe_flow" || phase == "sewers_arena_flow"
}

bool function CampaignEnemyMultiplier_SewersFlowPhaseCancelled( string phase )
{
	if ( GetMapName() != "sp_sewers1" )
		return true
	int stage = GetCurrentStartPointIndex()
	if ( phase == "sewers_split_flow" )
		return stage > 1 || Flag( "SewerSplit_OpenGate_Done" ) || Flag( "SewerSplitDone" )
	if ( phase == "sewers_sludge_flow" )
		return stage > 2 || Flag( "SludgeFallsDone" )
	if ( phase == "sewers_pipe_flow" )
		return stage > 4 || Flag( "PipeRoomClimbDone" )
	if ( phase == "sewers_arena_flow" )
		return stage > 5 || Flag( "PilotArena_PumpSwitchActivated" )
	return true
}

void function CampaignEnemyMultiplier_SewersFlowEntitiesDidLoad()
{
	if ( file.sewersFlowControllerStarted || GetCurrentStartPointIndex() > 5 )
		return
	file.sewersFlowControllerStarted = true
	// Ground positions from native IMC spawners in sp_sewers1_script.ent.
	// The first Titan battle and BT's scripted suppressing squad are untouched.
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_split_flow", "blood_split_walkway", 1,
		<11000, 7800, 896>, 1500.0, 300.0,
		[ <10609.4, 7660.1, 895.997>, <11140.5, 7869.49, 895.997>, <11287, 8148.51, 896.004> ],
		8, 4, 0.0, "SewerSplit_TitansDead" )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_split_flow", "blood_split_followup", 1,
		<11100, 7900, 896>, 1500.0, 300.0,
		[ <10464.8, 8303.43, 895.998>, <11734.4, 8259.52, 895.994>, <12025.5, 8490.73, 896.115> ],
		8, 4, 14.0, "SewerSplit_TitansDead" )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_split_flow", "blood_split_control_route", 1,
		<12700, 8100, 896>, 1250.0, 300.0,
		[ <12809.6, 8291.57, 895.999>, <13015.3, 8091.98, 896>, <12933.1, 8035.34, 895.998> ],
		8, 4, 0.0, "SewerSplit_TitansDead" )

	// Accepted gallery marks 2291/2298/2311/2321 from the August 30 run.
	// Keep the late sniper/death cluster and the friendly Corkscrew arrival out.
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_sludge_flow", "blood_sludge_upper", 2,
		<8750, 8150, 720>, 1350.0, 300.0,
		[ <9145.77, 7662.9, 720.031>, <8559.56, 8571.08, 720.031> ], 6, 4 )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_sludge_flow", "blood_sludge_upper_followup", 2,
		<8750, 8150, 720>, 1350.0, 300.0,
		[ <9145.77, 7662.9, 720.031>, <8559.56, 8571.08, 720.031> ], 6, 4, 14.0 )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_sludge_flow", "blood_sludge_overlook", 2,
		<7400, 8550, 720>, 1150.0, 300.0,
		[ <7064.48, 8619.66, 718> ], 6, 4 )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_sludge_flow", "blood_sludge_lower", 2,
		<3650, 8300, -80>, 1650.0, 300.0,
		[ <4791.48, 8726.4, -111.969>, <2526.8, 7653.51, -49.2065> ], 6, 4 )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_sludge_flow", "blood_sludge_lower_followup", 2,
		<3650, 8300, -80>, 1650.0, 300.0,
		[ <4791.48, 8726.4, -111.969>, <2526.8, 7653.51, -49.2065> ], 6, 4, 14.0 )

	// Mark 2425's single was replaced by the newer pair 12379/12380.
	// Keep the separate upper mark 2429 and its finite follow-up.
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_pipe_flow", "blood_pipe_upper", 4,
		< -4600, 996, 1600>, 1100.0, 260.0,
		[ < -4600.13, 996.523, 1600.03> ], 4, 2 )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_pipe_flow", "blood_pipe_upper_followup", 4,
		< -4600, 996, 1600>, 1100.0, 260.0,
		[ < -4600.13, 996.523, 1600.03> ], 4, 2, 16.0 )

	// Native initial defenders' ground seats, never airborne dropship seats.
	// Finite relief squads only while clearing toward the switch. Cancel and
	// clean up our actors as soon as native pump defense begins.
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_arena_flow", "blood_arena_relief_west", 5,
		< -7400, 1800, 1880>, 1700.0, 450.0,
		[ < -8141.44, 2343.95, 1927.49>, < -7357, 2339.51, 1936.92>, < -6736, 2352, 1863.53> ], 8, 4, 10.0 )
	thread CampaignEnemyMultiplier_SewersFlowBeat( "sewers_arena_flow", "blood_arena_relief_east", 5,
		< -7400, 1800, 1880>, 1700.0, 450.0,
		[ < -6560, 1300, 1754.92>, < -7376, 2080, 1936.01>, < -8141.44, 2343.95, 1927.49> ], 8, 4, 24.0 )
	printt( "[CampaignBloodFlow] armed: 26 finite human slots; native defense and Kane unchanged" )
}

void function CampaignEnemyMultiplier_SewersFlowBeat(
	string phase, string anchorSet, int stage, vector center, float radius,
	float heightTolerance, array<vector> origins, int maximumNearby, int maximumLive,
	float delay = 0.0, string requiredFlag = ""
)
{
	vector entryOrigin = center
	bool armed = false
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
			&& GetCurrentStartPointIndex() == stage && !players[0].IsTitan() && !players[0].IsWeaponDisabled()
			&& Distance2D( players[0].GetOrigin(), center ) <= radius
			&& fabs( players[0].GetOrigin().z - center.z ) <= heightTolerance
			&& ( requiredFlag == "" || Flag( requiredFlag ) ) )
		{
			entryOrigin = players[0].GetOrigin()
			armed = true
			break
		}
		wait 0.25
	}
	if ( !armed )
		return
	float readyTime = Time() + delay
	float deadline = readyTime + 30.0
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		pending.append( index )
	int spawned = 0
	while ( pending.len() > 0 && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( player.IsTitan() || Distance2D( player.GetOrigin(), center ) > radius + 350.0
			|| fabs( player.GetOrigin().z - center.z ) > heightTolerance + 128.0 )
			break
		int nearby = CampaignEnemyMultiplier_ContinuedHostiles( player, player.GetOrigin(), 1800.0 )
		float lastDamage = GetLastDamageTime( player )
		bool underPressure = nearby >= maximumNearby - 2 && lastDamage >= 0.0 && Time() - lastDamage < 1.5
		if ( Time() < readyTime || false || player.IsWeaponDisabled()
			|| nearby >= maximumNearby || underPressure
			|| CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= maximumLive )
		{
			wait 0.40
			continue
		}
		int next = pending[0]
		vector requested = origins[next]
		vector ornull ground = CampaignEnemyMultiplier_ContinuedGround( requested, player )
		if ( ground == null )
		{
			pending.remove( 0 )
			continue
		}
		vector origin = expect vector( ground )
		// Never refill the floor behind a player who has already crossed it.
		vector travel = player.GetOrigin() - entryOrigin
		if ( DistanceSqr( player.GetOrigin(), entryOrigin ) > 65536.0
			&& DotProduct( travel, origin - player.GetOrigin() ) < 0.0 )
		{
			pending.remove( 0 )
			continue
		}
		bool nearAlly = false
		foreach ( entity npc in GetNPCArray() )
		{
			if ( IsValid( npc ) && IsAlive( npc ) && npc.GetTeam() == TEAM_MILITIA
				&& npc.GetClassName() == "npc_soldier" && DistanceSqr( npc.GetOrigin(), origin ) < 250000.0 )
				nearAlly = true
		}
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( nearAlly || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 160.0 )
			|| ( placement.inFOV && placement.hasLOS ) )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.40
			continue
		}
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			break
		// Both weapons are explicitly precached by sp_sewers1_autoprecache.nut.
		string weapon = next % 3 == 2 ? "mp_weapon_car" : "mp_weapon_rspn101"
		string anchor = anchorSet + "_" + next
		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_soldier", TEAM_IMC,
			origin + <0, 0, 4>, <0, 0, 0>, weapon, "", "", phase, anchor, requested, true )
		pending.remove( 0 )
		if ( IsValid( extra ) )
		{
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			thread CampaignEnemyMultiplier_ContinuedWatchGround( extra, anchor )
			// Mix mobile pressure with normal cover combat, not a forced rush by
			// every soldier. Pipe contacts retain their own navigable floor.
			if ( phase != "sewers_pipe_flow" && next % 3 == 0 )
				thread CampaignEnemyMultiplier_DynamicPressure( extra, phase )
			spawned++
		}
		wait 1.25
	}
	printt( "[CampaignBloodFlow] beat", anchorSet, "spawned", spawned, "requested", origins.len(), "expired", pending.len() )
}

void function CampaignEnemyMultiplier_PistolReserveThink()
{
	while ( true )
	{
		// Resolve current entities each pass: pickups, respawns and checkpoint
		// restoration can replace both the player and the owned weapon.
		wait 1.0
		array<entity> players = GetPlayerArray()
		foreach ( entity player in players )
			CampaignEnemyMultiplier_RefillPistolReserve( player )
	}
}

void function CampaignEnemyMultiplier_RefillPistolReserve( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan() || player.IsWeaponDisabled() )
		return

	array<entity> weapons = player.GetMainWeapons()
	foreach ( entity weapon in weapons )
	{
		if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != "mp_weapon_semipistol" )
			continue

		// Native _pickups.gnut uses this setter for off-clip ammo storage.
		// Do not change clip count, weapon identity, mods or active selection.
		if ( weapon.GetWeaponPrimaryAmmoCount() < CAMPAIGN_STANDARD_PISTOL_RESERVE )
			weapon.SetWeaponPrimaryAmmoCount( CAMPAIGN_STANDARD_PISTOL_RESERVE )
	}
}

void function CampaignEnemyMultiplier_CrashSiteEntitiesDidLoad()
{
	if ( file.crashsiteControllerStarted )
		return

	file.crashsiteControllerStarted = true
	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint > 8 )
		file.sniperOriginalsSeen = 3

	if ( startPoint > 13 )
	{
		printt( "[CampaignEnemyMultiplier] inactive: startpoint is outside sp_crashsite prototype scope" )
		return
	}

	if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED )
	{
		// Gameplay-side diagnostics are deliberately independent from the
		// screenshot recorder. Authored intro waves opt in per anchor, and this
		// entire block must be disabled/stripped in customer packaging.
		thread CampaignEnemyMultiplier_BreadcrumbThink()
		thread CampaignEnemyMultiplier_StragglerThink()
	}

	if ( startPoint == 0 )
		thread CampaignEnemyMultiplier_LatestOpeningMarks()
	if ( startPoint == 0 )
		thread CampaignEnemyMultiplier_OpeningController()

	if ( startPoint <= 7 )
	{
		thread CampaignEnemyMultiplier_PathScanner()
		thread CampaignEnemyMultiplier_FirstWallrunCheckpointRecovery()
		thread CampaignEnemyMultiplier_Battery2PathPatrol()
		thread CampaignEnemyMultiplier_LatestPathMarks()
	}

	// This short post-helmet contact belongs to the played-through introduction,
	// not the Battery2_Path checkpoint. Starting at Battery2_Path must not create
	// enemies behind the checkpoint spawn.
	if ( startPoint <= 6 )
		thread CampaignEnemyMultiplier_PostHelmetIntroduction()

	if ( startPoint <= 8 )
	{
		thread CampaignEnemyMultiplier_CanyonScanner()
		thread CampaignEnemyMultiplier_CanyonSurveyReinforcement()
		thread CampaignEnemyMultiplier_CanyonSurveyRightReinforcement()
		thread CampaignEnemyMultiplier_Battery2SniperGroundPressure()
	}

	thread CampaignEnemyMultiplier_PostCaveScanner()
	if ( startPoint <= 9 )
	{
		thread CampaignEnemyMultiplier_Battery2ShipPatrol()
		thread CampaignEnemyMultiplier_Battery2ReturnMixedAmbush()
	}

	if ( startPoint <= 12 )
	{
		thread CampaignEnemyMultiplier_Battery3ShipPatrol()
		thread CampaignEnemyMultiplier_Battery3ReturnPatrol()
	}

	if ( startPoint <= 10 )
	{
		thread CampaignEnemyMultiplier_Battery3PathPatrols()
		thread CampaignEnemyMultiplier_Battery3TraversalFill()
	}

	printt(
		"[CampaignEnemyMultiplier] armed for sp_crashsite; startpoint =",
		startPoint,
		"safe scope ends before Titan training"
	)
}

void function CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()
{
	if ( !CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED )
		return
	thread CampaignEnemyMultiplier_BreadcrumbThink()
	thread CampaignEnemyMultiplier_StragglerThink()
}

void function CampaignEnemyMultiplier_BoomtownStartEntitiesDidLoad()
{
	if ( file.boomtownStartControllerStarted )
		return
	file.boomtownStartControllerStarted = true
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()
	CampaignEnemyMultiplier_AbyssPassEntitiesDidLoad()

	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint <= 0 )
		thread CampaignEnemyMultiplier_Abyss1IntroController()
	if ( startPoint <= 1 )
		thread CampaignEnemyMultiplier_Abyss1PropHouseController()
	if ( startPoint <= 3 )
		thread CampaignEnemyMultiplier_Abyss1TitanArenaController()
	if ( startPoint <= 4 )
		thread CampaignEnemyMultiplier_Abyss1LoadingDockController()

	printt( "[CampaignEnemyMultiplier] armed for Into the Abyss part 1; startpoint =", startPoint )
}

void function CampaignEnemyMultiplier_BoomtownEntitiesDidLoad()
{
	if ( file.boomtownControllerStarted )
		return
	file.boomtownControllerStarted = true
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()

	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint <= 0 )
		thread CampaignEnemyMultiplier_Abyss2StartController()
	if ( startPoint <= 1 )
		thread CampaignEnemyMultiplier_Abyss2AssemblyStartController()
	if ( startPoint <= 2 )
		thread CampaignEnemyMultiplier_Abyss2AssemblyDirtController()
	if ( startPoint <= 3 )
		thread CampaignEnemyMultiplier_Abyss2AssemblyWallrunController()
	if ( startPoint <= 4 )
		thread CampaignEnemyMultiplier_Abyss2AssemblyFurnitureController()
	if ( startPoint <= 5 )
		thread CampaignEnemyMultiplier_Abyss2AssemblyWallsController()
	if ( startPoint <= 7 )
		thread CampaignEnemyMultiplier_Abyss2TownClimbController()
	if ( startPoint <= 8 )
	{
		thread CampaignEnemyMultiplier_Abyss2ReaperTownController()
		thread CampaignEnemyMultiplier_Abyss2ReaperTownExitController()
	}

	printt( "[CampaignEnemyMultiplier] armed for Into the Abyss part 2; startpoint =", startPoint )
}

void function CampaignEnemyMultiplier_BoomtownEndEntitiesDidLoad()
{
	if ( file.boomtownEndControllerStarted )
		return
	file.boomtownEndControllerStarted = true
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()

	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint <= 0 )
	{
		CampaignEnemyMultiplier_Abyss3IntroCavesSetup()
		thread CampaignEnemyMultiplier_Abyss3IntroCavesController()
	}
	if ( startPoint <= 1 )
		thread CampaignEnemyMultiplier_Abyss3ProwlerTowersController()
	if ( startPoint <= 2 )
	{
		CampaignEnemyMultiplier_Abyss3CaveEntranceSetup()
		thread CampaignEnemyMultiplier_Abyss3AboveDomeController()
	}
	if ( startPoint <= 3 )
		thread CampaignEnemyMultiplier_Abyss3PreAshController()
	thread CampaignEnemyMultiplier_AbyssReplayController()

	printt( "[CampaignEnemyMultiplier] armed for Into the Abyss part 3; startpoint =", startPoint, "authored replay SP0-4; native Ash logic unchanged" )
}

void function CampaignEnemyMultiplier_HubTimeshiftEntitiesDidLoad()
{
	if ( file.hubTimeshiftControllerStarted )
		return
	file.hubTimeshiftControllerStarted = true
	if ( CAMPAIGN_EFFECT_VANILLA_DENSITY_TEST )
	{
		printt( "[CampaignEnemyMultiplier] VANILLA DENSITY TEST: no Effect and Cause spawns or controllers armed" )
		return
	}
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()
	CampaignEnemyMultiplier_EffectOctoberMarks()
	thread CampaignEnemyMultiplier_EffectDialogueContacts()
	printt( "[CampaignEffectDensity] enabled total_enemy_limit", CAMPAIGN_EFFECT_TOTAL_ENEMY_TEST_LIMIT, "scope mod_added_only native_actors_untouched" )
	CampaignEnemyMultiplier_EffectOctoberFollowupMarks()
	CampaignEnemyMultiplier_EffectChecklistMarks()
	thread CampaignEnemyMultiplier_EffectPreparedController()

	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint <= 0 )
	{
		thread CampaignEnemyMultiplier_EffectLectureLabsController()
		thread CampaignEnemyMultiplier_EffectLectureExitController()
	}
	if ( startPoint <= 1 )
	{
		thread CampaignEnemyMultiplier_EffectCampusController()
		thread CampaignEnemyMultiplier_EffectCampusSurvey2Controller()
	}
	if ( startPoint <= 2 )
	{
		thread CampaignEnemyMultiplier_EffectCorpseSearchController()
		thread CampaignEnemyMultiplier_EffectCorpseSearchSurvey2Controller()
	}
	if ( startPoint <= 3 )
		thread CampaignEnemyMultiplier_EffectHelmetReturnController()
	if ( startPoint <= 4 )
		thread CampaignEnemyMultiplier_EffectZiplineController()
	if ( startPoint <= 5 )
	{
		thread CampaignEnemyMultiplier_EffectSecurityController()
		thread CampaignEnemyMultiplier_EffectSecuritySurvey2Controller()
	}
	if ( startPoint <= 6 )
		thread CampaignEnemyMultiplier_EffectSkybridgeController()
	if ( startPoint <= 7 )
		thread CampaignEnemyMultiplier_EffectPristineCampusController()
	if ( startPoint <= 8 )
	{
		thread CampaignEnemyMultiplier_EffectHubFightController()
		thread CampaignEnemyMultiplier_EffectBridgeControlSurveyController()
	}
	if ( startPoint <= 9 )
		thread CampaignEnemyMultiplier_EffectBridgeReturnSurveyController()
	if ( startPoint <= 10 )
		thread CampaignEnemyMultiplier_EffectReactorApproachSurveyController()

	printt( "[CampaignEnemyMultiplier] armed for Effect and Cause surveyed scope; startpoint =", startPoint, "combat ends before frozen reactor sequence" )
}

void function CampaignEnemyMultiplier_TimeshiftSpoke02EntitiesDidLoad()
{
	if ( file.timeshiftSpoke02ControllerStarted )
		return
	file.timeshiftSpoke02ControllerStarted = true
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()
	thread CampaignEnemyMultiplier_September19EffectMarks()
	thread CampaignEnemyMultiplier_EffectSphereFollowupWaves()

	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint <= 0 )
		thread CampaignEnemyMultiplier_EffectSpokeTimeshiftDeviceController()
	if ( startPoint <= 1 )
		thread CampaignEnemyMultiplier_EffectSpokeWildlifeController()
	if ( startPoint <= 2 )
		thread CampaignEnemyMultiplier_EffectSpokeFirstFightController()
	if ( startPoint <= 3 )
	{
		thread CampaignEnemyMultiplier_EffectSpokeElevatorController()
		thread CampaignEnemyMultiplier_EffectSpokeElevatorSurvey2Controller()
	}
	if ( startPoint <= 4 )
	{
		thread CampaignEnemyMultiplier_EffectSpokeHumanResearchController()
		thread CampaignEnemyMultiplier_EffectSpokeHumanResearchSurvey2Controller()
	}
	if ( startPoint <= 5 )
	{
		thread CampaignEnemyMultiplier_EffectSpokeSphereRoomController()
		thread CampaignEnemyMultiplier_EffectSpokeSphereSurvey2Controller()
	}
	if ( startPoint <= 6 )
		thread CampaignEnemyMultiplier_EffectSpokeHumanRoomController()
	if ( startPoint <= 7 )
		thread CampaignEnemyMultiplier_EffectSpokeCampusReturnController()
	if ( startPoint <= 8 )
		thread CampaignEnemyMultiplier_EffectSpokeFanDropController()
	if ( startPoint <= 9 )
		thread CampaignEnemyMultiplier_EffectSpokeFanDropEndController()

	printt( "[CampaignEnemyMultiplier] armed for Effect and Cause spoke 2 surveyed scope; startpoint =", startPoint, "scope ends at Fan Drop End" )
}

void function CampaignEnemyMultiplier_OnNPCSpawned( entity npc )
{
	if ( GetMapName() == "sp_s2s" )
	{
		CampaignEnemyMultiplier_ArkNativeObserve( npc )
		return
	}
	if ( GetMapName() != "sp_crashsite" || CAMPAIGN_ENEMY_MULTIPLIER <= 1 || !IsValid( npc ) )
		return
	if ( !file.crashsiteControllerStarted )
		return
	if ( file.creatingExtra )
		return

	if ( CampaignEnemyMultiplier_HasProcessed( npc ) )
		return

	int startPoint = GetCurrentStartPointIndex()
	if ( startPoint > 13 )
		return

	entity spawner = npc.GetSpawner()
	string sourceName = ""
	if ( IsValid( spawner ) )
		sourceName = spawner.GetScriptName()

	string group = CampaignEnemyMultiplier_GetScriptGroup( npc )
	string classname = npc.GetClassName()

	// The two ordinary opening waves. The synchronized melee Spectre and every
	// later cinematic Spectre have different sources and cannot enter here.
	if ( startPoint == 0 && classname == "npc_spectre" )
	{
		if ( sourceName == "levelstart_first_imc_spectre" || sourceName == "levelstart_imc_spectre" )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "opening_wave", group )
			return
		}

		// Each vanilla refill queues two human copies at the refill's own origin.
		// Human copies have their own live cap; vanilla counts only Spectres.
		if ( sourceName == "enemy_floodspawner" )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "opening_flood", group )
			return
		}

		if ( sourceName == "" && group == "" && CampaignEnemyMultiplier_IsInitialTriggerSpectre( npc ) )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "opening_wave", group )
			return
		}
	}

	// This nav-tight route only has room for one prowler. Keep the first ordinary
	// vanilla animal, remove later siblings, and never create multiplier copies.
	// Hint/retreat and cinematic prowlers remain excluded from this policy.
	if ( startPoint <= 7 && classname == "npc_prowler" )
	{
		if ( sourceName != "bat2_intro_prowler" && group == "prowler_group_2" && FlagExists( "first_wallrun_completed" ) && Flag( "first_wallrun_completed" ) && !Flag( "battery2_combat" ) )
		{
			file.processedEnemies.append( npc )
			file.pathProwlerOriginalsSeen++
			if ( file.pathProwlerOriginalsSeen > 1 )
			{
				thread CampaignEnemyMultiplier_DestroyAfterSpawn( npc, "tight path prowler cap" )
				return
			}
			printt( "[CampaignEnemyMultiplier] tight path prowler kept at vanilla count 1" )
			return
		}
	}

	// Ordinary canyon grunts only. The ledge_guy dialogue/melee actors have a
	// different group and remain at their vanilla count.
	if ( startPoint <= 8 && classname == "npc_soldier" && FlagExists( "battery2_combat" ) && Flag( "battery2_combat" ) )
	{
		if ( group == "combat_canyon_leftside_group" && !Flag( "battery2_combat_ravine_crossed" ) )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "canyon_left", group )
			return
		}

		if ( group == "combat_canyon_rightside_group" && !Flag( "battery2_combat_sniper_attack" ) )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "canyon_right", group )
			return
		}

		if ( sourceName == "battery2_combat_cave_guy" && group == "combat_cave_grunt_group" && !Flag( "battery2_combat_sniper_attack" ) )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "cave_grunt", group )
			return
		}
	}

	if ( startPoint <= 8 && classname == "npc_prowler" && FlagExists( "battery2_combat" ) && Flag( "battery2_combat" ) )
	{
		if ( sourceName == "battery2_combat_cave_prowler" && group == "combat_cave_prowler_group" && !Flag( "battery2_combat_sniper_attack" ) )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "cave_prowler", group )
			return
		}
	}

	if ( startPoint <= 8 && classname == "npc_drone" && FlagExists( "battery2_combat" ) && Flag( "battery2_combat" ) )
	{
		if ( sourceName == "" && group == "combat_cave_drone_group" && !Flag( "battery2_combat_sniper_attack" ) )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "cave_drone", group )
			return
		}
	}

	// Initial cave snipers only. Direct clones below carry no story flag, so
	// battery2_cave_dropdown_force remains owned by the vanilla sniper array.
	if ( startPoint <= 8 && sourceName == "battery2_cave_dropdown_sniper" && !Flag( "battery2ship_enter" ) )
	{
		CampaignEnemyMultiplier_QueueOriginal( npc, "cave_sniper", group )
		return
	}

	// This single return prowler is ordinary wildlife. Its clean copies do not
	// inherit bat2_return_prowler_dead, leaving vanilla progression untouched.
	if ( startPoint <= 9 && classname == "npc_prowler" && sourceName == "bat2_return_prowler" && !Flag( "battery2_crossed_river" ) )
	{
		CampaignEnemyMultiplier_QueueOriginal( npc, "battery2_return_prowler", group )
		return
	}

	// The four Battery 3 canyon enemies own dialogue/progression flags. Detached
	// copies are combat-only and are culled before Battery3_Combat begins.
	if ( startPoint <= 10 && sourceName == "path2_canyon_guy" && !Flag( "battery3_combat_start" ) )
	{
		CampaignEnemyMultiplier_QueueOriginal( npc, "battery3_path", group )
		return
	}

	// Ordinary Battery 3 combatants. Scripted early actors, the shield captain,
	// and the turret remain vanilla. The dedicated sniper is limited to 2x.
	if ( startPoint <= 11 && group == "battery3_combat_group" && !Flag( "forward_ship_upstairs" ) )
	{
		if ( sourceName == "battery3_combat_sniper" )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "battery3_sniper", group )
			return
		}

		if ( classname == "npc_drone" && sourceName == "battery3_combat_drone" )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "battery3_combat", group )
			return
		}

		if ( classname == "npc_soldier" && sourceName == "" && GetSpawnAISettings( npc ) != "npc_soldier_shield_captain" )
		{
			CampaignEnemyMultiplier_QueueOriginal( npc, "battery3_combat", group )
			return
		}
	}

	// These four Spectres gate the final battery insertion. Copies carry no kill
	// flag and are removed as soon as the vanilla group completes.
	if ( sourceName == "pilot_link_early_fight_spectre" && !Flag( "bt_ready_for_battery3" ) )
	{
		CampaignEnemyMultiplier_QueueOriginal( npc, "pilot_link_early", group )
		return
	}
}

bool function CampaignEnemyMultiplier_HasProcessed( entity npc )
{
	foreach ( entity processedNPC in file.processedEnemies )
	{
		if ( processedNPC == npc )
			return true
	}
	return false
}

bool function CampaignEnemyMultiplier_IsInitialTriggerSpectre( entity npc )
{
	vector origin = npc.GetOrigin()
	array<vector> knownOrigins = [
		< -315.961,-1328.62,-12234.3 >,
		<244.443,-1238.84,-12186.4>,
		<946.167,-1501.11,-12141.4>,
		<356.929,-1532.04,-12214.5>
	]

	foreach ( vector knownOrigin in knownOrigins )
	{
		if ( DistanceSqr( origin, knownOrigin ) <= 4096 )
			return true
	}
	return false
}

string function CampaignEnemyMultiplier_GetScriptGroup( entity npc )
{
	if ( !npc.HasKey( "script_group" ) )
		return ""
	return expect string( npc.kv.script_group )
}

string function CampaignEnemyMultiplier_GetWeaponName( entity npc )
{
	entity weapon = npc.GetActiveWeapon()
	if ( !IsValid( weapon ) )
		return ""
	return weapon.GetWeaponClassName()
}

void function CampaignEnemyMultiplier_QueueOriginal( entity npc, string phase, string group )
{
	file.processedEnemies.append( npc )

	string classname = npc.GetClassName()
	int team = npc.GetTeam()
	vector origin = npc.GetOrigin()
	vector angles = npc.GetAngles()
	if ( phase == "pilot_link_early" )
	{
		origin = CampaignEnemyMultiplier_GetPilotLinkLandingOrigin( origin )
		angles = <0, 90, 0>
	}
	string weaponName = CampaignEnemyMultiplier_GetWeaponName( npc )
	string aiSettings = GetSpawnAISettings( npc )
	int copyCount = CampaignEnemyMultiplier_GetCopyCount( phase, classname )
	if ( copyCount <= 0 )
	{
		printt( "[CampaignEnemyMultiplier] phase policy kept", phase, classname, "at vanilla count" )
		return
	}
	int distributionSeed = CampaignEnemyMultiplier_ReserveDistributionAnchors( phase, copyCount )
	string copyGroup = group
	if ( CampaignEnemyMultiplier_IsPressurePhase( phase ) )
		copyGroup = ""

	thread CampaignEnemyMultiplier_SpawnCopies(
		classname,
		team,
		origin,
		angles,
		weaponName,
		aiSettings,
		copyGroup,
		phase,
		copyCount,
		distributionSeed
	)
}

int function CampaignEnemyMultiplier_GetCopyCount( string phase, string classname )
{
	// Vanilla drones remain present, but automatic drone copies are disabled.
	// Hand-placed groups may still use one drone as occasional support.
	if ( classname == "npc_drone" )
		return 0

	// Wildlife remains elevated without reaching the infantry-heavy 3x count.
	if ( classname == "npc_prowler" )
		return 1

	// Elevated snipers already create enough long-range pressure. Keep every
	// sniper vanilla and spend the extra budget on mobile enemies below them.
	if ( phase == "cave_sniper" || phase == "battery3_sniper" )
		return 0

	// The fixed Battery 3 canyon group already occupies one compact shelf. The
	// latest four removal taps targeted that exact contact. Keep it above vanilla,
	// but use one copy per ordinary infantryman and spend the recovered density on
	// the longer traversal before and after it.
	if ( phase == "battery3_path" )
		return 1

	return CAMPAIGN_ENEMY_MULTIPLIER - 1
}

int function CampaignEnemyMultiplier_ReserveDistributionAnchors( string phase, int count )
{
	int seed = 0
	if ( phase == "canyon_left" )
	{
		seed = file.canyonLeftAnchorsReserved
		file.canyonLeftAnchorsReserved += count
	}
	else if ( phase == "canyon_right" )
	{
		seed = file.canyonRightAnchorsReserved
		file.canyonRightAnchorsReserved += count
	}
	else if ( phase == "battery3_combat" )
	{
		seed = file.battery3AnchorsReserved
		file.battery3AnchorsReserved += count
	}
	return seed
}

vector function CampaignEnemyMultiplier_GetPilotLinkLandingOrigin( vector sourceOrigin )
{
	array<vector> sourceOrigins = [
		<178.566, -1377.98, 672.062>,
		<610.306, -890.144, 777.924>,
		<86.6208, -1514.65, 724.91>,
		< -104.857, -1604.03, 855.855>
	]
	array<vector> landingOrigins = [
		<280.726, -1106.19, 123.662>,
		<347.108, 181.684, 588.816>,
		< -21.196, -1170.69, 149.027>,
		< -270.891, -1014.33, 62.1264>
	]

	int closestIndex = 0
	float closestDistance = DistanceSqr( sourceOrigin, sourceOrigins[0] )
	for ( int index = 1; index < sourceOrigins.len(); index++ )
	{
		float distance = DistanceSqr( sourceOrigin, sourceOrigins[index] )
		if ( distance < closestDistance )
		{
			closestDistance = distance
			closestIndex = index
		}
	}
	return landingOrigins[closestIndex]
}

string function CampaignEnemyMultiplier_VectorString( vector value )
{
	return format( "%.3f,%.3f,%.3f", value.x, value.y, value.z )
}

bool function CampaignEnemyMultiplier_IsDiagnosticMap( string mapName )
{
	return mapName == "sp_crashsite"
		|| mapName == "sp_boomtown_start"
		|| mapName == "sp_boomtown"
		|| mapName == "sp_boomtown_end"
		|| mapName == "sp_hub_timeshift"
		|| mapName == "sp_timeshift_spoke02"
		|| mapName == "sp_beacon_spoke0"
}

void function CampaignEnemyMultiplier_ResetBreadcrumbs( int playerEntityIndex = -1, int startPoint = -1 )
{
	file.breadcrumbs.clear()
	file.breadcrumbPlayerEntityIndex = playerEntityIndex
	file.breadcrumbStartPoint = startPoint
}

void function CampaignEnemyMultiplier_OnPlayerRespawned( entity player )
{
	if ( !CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED || !CampaignEnemyMultiplier_IsDiagnosticMap( GetMapName() ) )
		return
	CampaignEnemyMultiplier_ResetBreadcrumbs()
}

void function CampaignEnemyMultiplier_OnPlayerDamaged( entity player, var damageInfo )
{
	if ( !CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED || !CampaignEnemyMultiplier_IsDiagnosticMap( GetMapName() ) || !IsValid( player ) )
		return

	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) || !( attacker in file.spawnDiagnostics ) )
		return

	CampaignEnemySpawnDiagnostic diagnostic = file.spawnDiagnostics[attacker]
	if ( !diagnostic.diagnosticsEnabled )
		return

	vector ornull travelVector = CampaignEnemyMultiplier_GetRecentTravelVector()
	if ( travelVector == null )
		return

	vector horizontalToAttacker = attacker.GetOrigin() - player.GetOrigin()
	horizontalToAttacker.z = 0
	float distance = Distance2D( player.GetOrigin(), attacker.GetOrigin() )
	if ( distance <= 1.0 )
		return

	float rearDot = DotProduct( expect vector( travelVector ), Normalize( horizontalToAttacker ) )
	if ( rearDot > SPAWN_DIAGNOSTIC_BEHIND_DOT )
		return

	float age = Time() - diagnostic.spawnTime
	if ( diagnostic.lastRearAttackTime >= 0.0 && Time() - diagnostic.lastRearAttackTime < 0.25 )
		return

	diagnostic.lastRearAttackTime = Time()
	printt(
		"[CampaignSpawnEvidence] event=REAR_ATTACK spawn_id=" + diagnostic.spawnId
			+ " entity_index=" + diagnostic.entityIndex
			+ " anchor=" + diagnostic.anchorId
			+ " age=" + age
			+ " distance=" + distance
			+ " travel_dot=" + rearDot
			+ " damage=" + DamageInfo_GetDamage( damageInfo )
	)

	if ( !diagnostic.rearBackSpawnLogged
		&& age <= SPAWN_DIAGNOSTIC_RECENT_ATTACK_AGE
		&& diagnostic.movementConfident
		&& diagnostic.traversed
		&& diagnostic.behind )
	{
		diagnostic.rearBackSpawnLogged = true
		printt(
			"[CampaignSpawnEvidence] event=BACK_SPAWN evidence=rear_attack spawn_id=" + diagnostic.spawnId
				+ " entity_index=" + diagnostic.entityIndex
				+ " anchor=" + diagnostic.anchorId
				+ " age=" + age
				+ " distance=" + distance
				+ " travel_dot=" + rearDot
		)
	}
	file.spawnDiagnostics[attacker] = diagnostic
}

void function CampaignEnemyMultiplier_BreadcrumbThink()
{
	string armedMap = GetMapName()
	while ( GetMapName() == armedMap && CampaignEnemyMultiplier_IsDiagnosticMap( armedMap ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			CampaignEnemyMultiplier_ResetBreadcrumbs()
			wait SPAWN_DIAGNOSTIC_BREADCRUMB_INTERVAL
			continue
		}

		entity player = players[0]
		int playerEntityIndex = player.GetEntIndex()
		int startPoint = GetCurrentStartPointIndex()
		vector origin = player.GetOrigin()
		bool segmentChanged = playerEntityIndex != file.breadcrumbPlayerEntityIndex || startPoint != file.breadcrumbStartPoint

		if ( !segmentChanged && file.breadcrumbs.len() > 0 )
		{
			CampaignEnemyPlayerBreadcrumb latest = file.breadcrumbs[ file.breadcrumbs.len() - 1 ]
			segmentChanged = Distance2D( latest.origin, origin ) > SPAWN_DIAGNOSTIC_SEGMENT_DISTANCE
				|| fabs( latest.origin.z - origin.z ) > SPAWN_DIAGNOSTIC_SEGMENT_HEIGHT
		}

		if ( segmentChanged )
		{
			printt( "[CampaignSpawnBreadcrumb] event=segment_reset player_ent=" + playerEntityIndex + " startpoint=" + startPoint + " origin=" + CampaignEnemyMultiplier_VectorString( origin ) )
			CampaignEnemyMultiplier_ResetBreadcrumbs( playerEntityIndex, startPoint )
		}

		CampaignEnemyPlayerBreadcrumb breadcrumb
		breadcrumb.origin = origin
		breadcrumb.time = Time()
		breadcrumb.startPoint = startPoint
		breadcrumb.playerEntityIndex = playerEntityIndex
		file.breadcrumbs.append( breadcrumb )

		float oldestTime = Time() - SPAWN_DIAGNOSTIC_BREADCRUMB_WINDOW
		while ( file.breadcrumbs.len() > 0 && file.breadcrumbs[0].time < oldestTime )
			file.breadcrumbs.remove( 0 )

		wait SPAWN_DIAGNOSTIC_BREADCRUMB_INTERVAL
	}
}

vector ornull function CampaignEnemyMultiplier_GetRecentTravelVector()
{
	if ( file.breadcrumbs.len() < 2 )
		return null

	CampaignEnemyPlayerBreadcrumb latest = file.breadcrumbs[ file.breadcrumbs.len() - 1 ]
	for ( int index = file.breadcrumbs.len() - 2; index >= 0; index-- )
	{
		CampaignEnemyPlayerBreadcrumb earlier = file.breadcrumbs[index]
		if ( latest.time - earlier.time > 2.0 )
			break

		vector displacement = latest.origin - earlier.origin
		displacement.z = 0
		if ( Distance2D( latest.origin, earlier.origin ) >= SPAWN_DIAGNOSTIC_MIN_TRAVEL_DISTANCE )
			return Normalize( displacement )
	}
	return null
}

bool function CampaignEnemyMultiplier_WasAnchorPreviouslyTraversed( vector anchorOrigin )
{
	float cutoffTime = Time() - 2.0
	float radiusSqr = SPAWN_DIAGNOSTIC_TRAVERSED_RADIUS * SPAWN_DIAGNOSTIC_TRAVERSED_RADIUS
	foreach ( CampaignEnemyPlayerBreadcrumb breadcrumb in file.breadcrumbs )
	{
		if ( breadcrumb.time <= cutoffTime && Distance2DSqr( breadcrumb.origin, anchorOrigin ) <= radiusSqr )
			return true
	}
	return false
}

CampaignEnemySpawnDiagnostic function CampaignEnemyMultiplier_ClassifySpawnAnchor(
	entity player,
	vector anchorOrigin,
	bool diagnosticsEnabled,
	entity targetEntity = null
)
{
	CampaignEnemySpawnDiagnostic diagnostic
	diagnostic.diagnosticsEnabled = diagnosticsEnabled
	if ( !diagnosticsEnabled || !IsValid( player ) )
		return diagnostic

	diagnostic.playerDistance = Distance( player.GetOrigin(), anchorOrigin )
	diagnostic.startPoint = GetCurrentStartPointIndex()
	diagnostic.playerOrigin = player.GetOrigin()
	diagnostic.traversed = CampaignEnemyMultiplier_WasAnchorPreviouslyTraversed( anchorOrigin )

	vector ornull travelVector = CampaignEnemyMultiplier_GetRecentTravelVector()
	vector horizontalToAnchor = anchorOrigin - player.GetOrigin()
	horizontalToAnchor.z = 0
	if ( travelVector != null && Distance2D( player.GetOrigin(), anchorOrigin ) > 1.0 )
	{
		diagnostic.movementConfident = true
		diagnostic.travelVector = expect vector( travelVector )
		diagnostic.travelDot = DotProduct( diagnostic.travelVector, Normalize( horizontalToAnchor ) )
		diagnostic.behind = diagnostic.travelDot <= SPAWN_DIAGNOSTIC_BEHIND_DOT
	}

	vector target = anchorOrigin + <0, 0, 40>
	if ( IsValid( targetEntity ) )
		target = targetEntity.GetWorldSpaceCenter()
	vector toTarget = target - player.EyePosition()
	if ( Distance( player.EyePosition(), target ) > 1.0 )
		diagnostic.viewDot = DotProduct( player.GetViewVector(), Normalize( toTarget ) )
	diagnostic.inFOV = diagnostic.viewDot >= SPAWN_DIAGNOSTIC_VISIBLE_FOV_DOT

	TraceResults sightTrace = TraceLine(
		player.EyePosition(),
		target,
		player,
		TRACE_MASK_BLOCKLOS,
		TRACE_COLLISION_GROUP_NONE
	)
	diagnostic.hasLOS = sightTrace.fraction >= 0.98 || ( IsValid( targetEntity ) && sightTrace.hitEnt == targetEntity )
	diagnostic.visiblePopin = diagnostic.inFOV && diagnostic.hasLOS && diagnostic.playerDistance <= 1800.0
	return diagnostic
}

string function CampaignEnemyMultiplier_SpawnEvidenceFields( CampaignEnemySpawnDiagnostic diagnostic )
{
	string corridor = "unknown"
	if ( diagnostic.movementConfident )
	{
		if ( diagnostic.travelDot <= SPAWN_DIAGNOSTIC_BEHIND_DOT )
			corridor = "behind"
		else if ( diagnostic.travelDot >= 0.50 )
			corridor = "ahead"
		else
			corridor = "side"
	}
	return " movement_confident=" + diagnostic.movementConfident
		+ " startpoint=" + diagnostic.startPoint
		+ " player=" + CampaignEnemyMultiplier_VectorString( diagnostic.playerOrigin )
		+ " travel=" + CampaignEnemyMultiplier_VectorString( diagnostic.travelVector )
		+ " traversed=" + diagnostic.traversed
		+ " corridor=" + corridor
		+ " behind=" + diagnostic.behind
		+ " travel_dot=" + diagnostic.travelDot
		+ " fov=" + diagnostic.inFOV
		+ " view_dot=" + diagnostic.viewDot
		+ " los=" + diagnostic.hasLOS
		+ " visible_popin=" + diagnostic.visiblePopin
		+ " player_distance=" + diagnostic.playerDistance
}

bool function CampaignEnemyMultiplier_ShouldSkipStaleAnchor(
	string anchorId,
	string phase,
	vector anchorOrigin,
	bool ordinary,
	bool intentionalFlank,
	bool stationarySniper
)
{
	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) )
		return false

	CampaignEnemySpawnDiagnostic diagnostic = CampaignEnemyMultiplier_ClassifySpawnAnchor( players[0], anchorOrigin, true )
	bool highConfidenceStale = ordinary
		&& !intentionalFlank
		&& !stationarySniper
		&& diagnostic.movementConfident
		&& diagnostic.traversed
		&& diagnostic.behind
		&& diagnostic.visiblePopin

	string decision = highConfidenceStale ? "skip" : "allow"
	printt(
		"[CampaignSpawnDecision] event=STALE_ANCHOR_CHECK decision=" + decision
			+ " phase=" + phase
			+ " anchor=" + anchorId
			+ " origin=" + CampaignEnemyMultiplier_VectorString( anchorOrigin )
			+ " age=pre_spawn"
			+ CampaignEnemyMultiplier_SpawnEvidenceFields( diagnostic )
	)
	if ( highConfidenceStale )
	{
		printt( "[CampaignSpawnEvidence] event=BACK_SPAWN_PREVENTED evidence=visible_popin phase=" + phase + " anchor=" + anchorId )
		return true
	}
	return false
}

void function CampaignEnemyMultiplier_RegisterSpawnDiagnostic(
	entity npc,
	string phase,
	string authoredAnchorId,
	vector requestedOrigin,
	vector finalOrigin,
	bool diagnosticsEnabled,
	bool ordinary,
	bool intentionalFlank,
	bool prewarmedHeld,
	bool stationarySniper
)
{
	if ( !CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED || !diagnosticsEnabled || !IsValid( npc ) )
		return

	int spawnId = file.nextSpawnDiagnosticId++
	array<entity> players = GetPlayerArray()
	CampaignEnemySpawnDiagnostic diagnostic
	if ( players.len() > 0 && IsValid( players[0] ) )
		diagnostic = CampaignEnemyMultiplier_ClassifySpawnAnchor( players[0], finalOrigin, diagnosticsEnabled, npc )

	diagnostic.spawnId = spawnId
	diagnostic.entityIndex = npc.GetEntIndex()
	diagnostic.scriptName = npc.GetScriptName()
	diagnostic.anchorId = authoredAnchorId != "" ? authoredAnchorId : phase + "_auto_" + spawnId
	diagnostic.phase = phase
	diagnostic.requestedOrigin = requestedOrigin
	diagnostic.finalOrigin = finalOrigin
	diagnostic.spawnTime = Time()
	diagnostic.ordinary = ordinary
	diagnostic.intentionalFlank = intentionalFlank
	diagnostic.prewarmedHeld = prewarmedHeld
	diagnostic.stationarySniper = stationarySniper
	file.spawnDiagnostics[npc] <- diagnostic

	printt(
		"[CampaignSpawnRecord] event=spawn spawn_id=" + diagnostic.spawnId
			+ " entity_index=" + diagnostic.entityIndex
			+ " script_name=" + diagnostic.scriptName
			+ " anchor=" + diagnostic.anchorId
			+ " phase=" + diagnostic.phase
			+ " requested=" + CampaignEnemyMultiplier_VectorString( diagnostic.requestedOrigin )
			+ " final=" + CampaignEnemyMultiplier_VectorString( diagnostic.finalOrigin )
			+ " time=" + diagnostic.spawnTime
			+ " age=0.0"
			+ " ordinary=" + diagnostic.ordinary
			+ " intentional_flank=" + diagnostic.intentionalFlank
			+ " prewarmed_held=" + diagnostic.prewarmedHeld
			+ " stationary_sniper=" + diagnostic.stationarySniper
			+ CampaignEnemyMultiplier_SpawnEvidenceFields( diagnostic )
	)

	if ( diagnosticsEnabled
		&& diagnostic.ordinary
		&& !diagnostic.intentionalFlank
		&& !diagnostic.stationarySniper
		&& diagnostic.movementConfident
		&& diagnostic.traversed
		&& diagnostic.behind
		&& diagnostic.visiblePopin )
		printt( "[CampaignSpawnEvidence] event=BACK_SPAWN evidence=visible_popin spawn_id=" + diagnostic.spawnId + " entity_index=" + diagnostic.entityIndex + " anchor=" + diagnostic.anchorId )

	thread CampaignEnemyMultiplier_WatchSpawnDiagnosticLifecycle( npc )
}

void function CampaignEnemyMultiplier_MarkFirstCombatGoal( entity npc )
{
	if ( !( npc in file.spawnDiagnostics ) )
		return
	CampaignEnemySpawnDiagnostic diagnostic = file.spawnDiagnostics[npc]
	if ( diagnostic.firstCombatGoalTime >= 0.0 )
		return
	diagnostic.firstCombatGoalTime = Time()
	file.spawnDiagnostics[npc] = diagnostic
	printt( "[CampaignSpawnRecord] event=first_goal spawn_id=" + diagnostic.spawnId + " entity_index=" + diagnostic.entityIndex + " phase=" + diagnostic.phase + " time=" + diagnostic.firstCombatGoalTime + " age=" + ( diagnostic.firstCombatGoalTime - diagnostic.spawnTime ) )
}

void function CampaignEnemyMultiplier_WatchSpawnDiagnosticLifecycle( entity npc )
{
	table signalResult = WaitSignal( npc, "OnDeath", "OnDestroy" )
	if ( !( npc in file.spawnDiagnostics ) )
		return

	CampaignEnemySpawnDiagnostic diagnostic = file.spawnDiagnostics[npc]
	string endSignal = expect string( signalResult.signal )
	vector finalOrigin = diagnostic.finalOrigin
	if ( IsValid( npc ) )
		finalOrigin = npc.GetOrigin()
	printt(
		"[CampaignSpawnRecord] event=end spawn_id=" + diagnostic.spawnId
			+ " entity_index=" + diagnostic.entityIndex
			+ " phase=" + diagnostic.phase
			+ " signal=" + endSignal
			+ " cleanup=" + diagnostic.cleanupRequested
			+ " origin=" + CampaignEnemyMultiplier_VectorString( finalOrigin )
			+ " time=" + Time()
			+ " age=" + ( Time() - diagnostic.spawnTime )
	)
	delete file.spawnDiagnostics[npc]
}

void function CampaignEnemyMultiplier_MarkCleanupRequested( entity npc, string caller = "unspecified" )
{
	if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED && GetMapName() == "sp_timeshift_spoke02" && IsValid( npc ) )
		printt( "[CampaignDeletion] action=mod_cleanup_intent caller=" + caller,
			"entity=" + npc.GetEntIndex(), "script=" + npc.GetScriptName(),
			"origin=" + npc.GetOrigin(), "stage=" + GetCurrentStartPointIndex(), "time=" + Time() )
	if ( !( npc in file.spawnDiagnostics ) )
		return
	CampaignEnemySpawnDiagnostic diagnostic = file.spawnDiagnostics[npc]
	diagnostic.cleanupRequested = true
	file.spawnDiagnostics[npc] = diagnostic
}

void function CampaignEnemyMultiplier_StragglerThink()
{
	string armedMap = GetMapName()
	while ( GetMapName() == armedMap && CampaignEnemyMultiplier_IsDiagnosticMap( armedMap ) )
	{
		wait 1.0
		array<entity> players = GetPlayerArray()
		vector ornull travelVector = CampaignEnemyMultiplier_GetRecentTravelVector()
		if ( players.len() == 0 || !IsValid( players[0] ) || travelVector == null )
			continue

		entity player = players[0]
		foreach ( entity npc, CampaignEnemySpawnDiagnostic diagnostic in file.spawnDiagnostics )
		{
			if ( !diagnostic.diagnosticsEnabled || diagnostic.intentionalFlank || diagnostic.stationarySniper )
				continue
			if ( !IsValid( npc ) || !IsAlive( npc ) || CampaignEnemyMultiplier_ShouldCancelPhase( diagnostic.phase ) )
				continue

			vector horizontalToNPC = npc.GetOrigin() - player.GetOrigin()
			horizontalToNPC.z = 0
			float distance = Distance2D( player.GetOrigin(), npc.GetOrigin() )
			float travelDot = 0.0
			if ( distance > 1.0 )
				travelDot = DotProduct( expect vector( travelVector ), Normalize( horizontalToNPC ) )

			bool trailing = distance >= SPAWN_DIAGNOSTIC_STRAGGLER_DISTANCE && travelDot <= SPAWN_DIAGNOSTIC_BEHIND_DOT
			if ( !trailing )
			{
				diagnostic.behindSince = -1.0
				file.spawnDiagnostics[npc] = diagnostic
				continue
			}

			if ( diagnostic.behindSince < 0.0 )
				diagnostic.behindSince = Time()
			else if ( !diagnostic.stragglerLogged && Time() - diagnostic.behindSince >= SPAWN_DIAGNOSTIC_STRAGGLER_TIME )
			{
				diagnostic.stragglerLogged = true
				printt(
					"[CampaignSpawnEvidence] event=TRAILING_STRANDED spawn_id=" + diagnostic.spawnId
						+ " entity_index=" + diagnostic.entityIndex
						+ " anchor=" + diagnostic.anchorId
						+ " distance=" + distance
						+ " travel_dot=" + travelDot
						+ " sustained=" + ( Time() - diagnostic.behindSince )
				)
			}
			file.spawnDiagnostics[npc] = diagnostic
		}
	}
}

void function CampaignEnemyMultiplier_SpawnCopies(
	string classname,
	int team,
	vector origin,
	vector angles,
	string weaponName,
	string aiSettings,
	string group,
	string phase,
	int copyCount,
	int distributionSeed
)
{
	bool isCanyonWave = CampaignEnemyMultiplier_IsCanyonWavePhase( phase )
	bool humanOpeningCopy = phase == "opening_wave" || phase == "opening_flood"
	if ( humanOpeningCopy )
	{
		// Convert only detached additions, never their vanilla/story originals.
		classname = "npc_soldier"
		// Do not transfer robot-specific AI settings or scripted-group behavior.
		aiSettings = ""
		group = ""
	}
	if ( phase == "battery3_path" )
	{
		while ( svGlobalSP.gruntCombatState != eGruntCombatState.COMBAT && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			wait 0.25
	}

	if ( isCanyonWave )
		wait 1.0 + ( float( distributionSeed ) * CANYON_WAVE_ORDINAL_DELAY )
	else if ( CampaignEnemyMultiplier_IsPressurePhase( phase ) )
		wait RandomFloatRange( 0.35, 1.75 )
	else
		wait EXTRA_COPY_INITIAL_DELAY

	for ( int copy = 0; copy < copyCount; copy++ )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			return

		while ( humanOpeningCopy && CampaignEnemyMultiplier_GetLiveOpeningCopyCount() >= MAX_LIVE_OPENING_COPY_EXTRAS )
		{
			if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
				return
			wait 0.50
		}
		if ( humanOpeningCopy && CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			return

		// The vanilla canyon force supplies the opening line. Extras arrive as
		// reinforcements and wait for casualties instead of materializing in one
		// synchronized crowd on the same rock.
		while ( isCanyonWave && CampaignEnemyMultiplier_GetLiveCanyonPressureCount() >= MAX_LIVE_CANYON_PRESSURE_EXTRAS )
		{
			if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
				return
			wait 0.75
		}

		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			printt( "[CampaignEnemyMultiplier] safety cap blocked an extra", phase, "enemy" )
			return
		}

		vector spawnOrigin = origin
		if ( isCanyonWave && ( classname == "npc_soldier" || classname == "npc_spectre" ) && !Flag( "battery2_combat_zipline_landing" ) )
		{
			vector ornull forwardOrigin = CampaignEnemyMultiplier_WaitForForwardCanyonCopy( phase, distributionSeed + copy )
			if ( forwardOrigin != null )
				spawnOrigin = expect vector( forwardOrigin )
			else
			{
				if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !Flag( "battery2_combat_zipline_landing" ) )
					return
				// 11050 explicitly approves the later cave-side movement.
				spawnOrigin = CampaignEnemyMultiplier_GetDistributedCopyOrigin( origin, classname, phase, distributionSeed + copy )
			}
		}
		else
			spawnOrigin = CampaignEnemyMultiplier_GetDistributedCopyOrigin( origin, classname, phase, distributionSeed + copy )
		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC(
			classname,
			team,
			spawnOrigin,
			angles,
			weaponName,
			aiSettings,
			group,
			phase
		)

		if ( IsValid( extra ) )
		{
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			if ( humanOpeningCopy )
				file.openingCopyEnemies.append( extra )
			CampaignEnemyMultiplier_RecordNpcIdentity( extra, phase, "automatic_copy", string( distributionSeed ) + "_" + copy, origin, spawnOrigin )
			if ( CampaignEnemyMultiplier_IsPressurePhase( phase ) )
				thread CampaignEnemyMultiplier_DynamicPressure( extra, phase )
			printt( "[CampaignEnemyMultiplier] spawned", phase, "copy", copy + 1, "of", copyCount )
		}

		if ( copy + 1 < copyCount )
		{
			if ( isCanyonWave )
				wait RandomFloatRange( 9.0, 13.0 )
			else if ( CampaignEnemyMultiplier_IsPressurePhase( phase ) )
				wait RandomFloatRange( 3.0, 5.0 )
			else
				wait EXTRA_COPY_INTERVAL
		}
	}
}

int function CampaignEnemyMultiplier_GetLiveOpeningCopyCount()
{
	int liveCount = 0
	foreach ( entity npc in file.openingCopyEnemies )
	{
		if ( IsValid( npc ) && IsAlive( npc ) )
			liveCount++
	}
	return liveCount
}

vector ornull function CampaignEnemyMultiplier_WaitForForwardCanyonCopy( string phase, int anchorIndex )
{
	// 11018/11029/11035: automatic copies were still using the old rear floor
	// anchors. Before the zipline landing, feed only these queued copies from
	// existing surveyed higher-side entry seats. Existing actors keep moving.
	array<vector> origins = [
		< -3984.27, -10438.8, 1200.03>,
		< -4248.43, -10352.3, 1200.03>,
		< -4096.01, -10686, 1235.79>,
		< -3839.65, -10636.3, 1214.42>,
		< -4772.72, -10697, 1278.35>
	]
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && !Flag( "battery2_combat_zipline_landing" ) )
	{
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			return null
		array<entity> players = GetPlayerArray()
		bool playable = players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
		if ( playable )
			playable = !players[0].IsTitan() && !players[0].IsWeaponDisabled()
		if ( !false && playable && CampaignEnemyMultiplier_GetLiveCanyonPressureCount() < MAX_LIVE_CANYON_PRESSURE_EXTRAS )
		{
			for ( int offset = 0; offset < origins.len(); offset++ )
			{
				vector requested = origins[( anchorIndex + offset ) % origins.len()]
				vector ornull nav = CampaignEnemyMultiplier_FindClearNavSpawnOrigin( requested, <96, 96, 96>, 112.0, false )
				if ( nav != null )
					return nav
			}
		}
		// Occupancy never consumes a queued copy or falls back behind the player.
		wait 0.75
	}
	return null
}

bool function CampaignEnemyMultiplier_IsCanyonWavePhase( string phase )
{
	return phase == "canyon_left" || phase == "canyon_right"
}

bool function CampaignEnemyMultiplier_IsPressurePhase( string phase )
{
	return phase == "canyon_left"
		|| phase == "canyon_right"
		|| phase == "cave_grunt"
		|| phase == "cave_prowler"
		|| phase == "sniper_ground_pressure"
		|| phase == "battery3_path"
		|| phase == "battery3_path_patrol"
		|| phase == "battery3_combat"
		|| phase == "post_helmet_intro"
		|| phase == "battery2_path_patrol"
		|| phase == "battery2_ship_patrol"
		|| phase == "battery2_return_mixed"
		|| phase == "battery3_ship_patrol"
		|| phase == "battery3_return_patrol"
		|| phase == "battery3_return_approach"
		|| CampaignEnemyMultiplier_IsIntoAbyssPhase( phase )
}

bool function CampaignEnemyMultiplier_IsIntoAbyssPhase( string phase )
{
	return CampaignEnemyMultiplier_AbyssReplayStage( phase ) >= 0
		|| phase == "abyss1_intro"
		|| phase == "abyss1_prop"
		|| phase == "abyss1_titan"
		|| phase == "abyss1_loading"
		|| phase == "abyss2_start"
		|| phase == "abyss2_assembly_start"
		|| phase == "abyss2_dirt"
		|| phase == "abyss2_wallrun"
		|| phase == "abyss2_furniture"
		|| phase == "abyss2_walls"
		|| phase == "abyss2_town_climb"
		|| phase == "abyss2_reapertown"
		|| phase == "abyss2_reapertown_exit"
		|| phase == "abyss3_caves"
		|| phase == "abyss3_towers"
		|| phase == "abyss3_dome"
		|| phase == "abyss3_pre_ash"
		|| CampaignEnemyMultiplier_IsEffectAndCausePhase( phase )
		|| CampaignEnemyMultiplier_IsBeaconPhase( phase )
		|| CampaignEnemyMultiplier_IsContinuedPhase( phase )
}

bool function CampaignEnemyMultiplier_IsEffectAndCausePhase( string phase )
{
	return phase == "effect_lecture_labs"
		|| phase == "effect_window_drones"
		|| phase == "effect_lecture_threshold"
		|| phase == "effect_lecture_exit"
		|| phase == "effect_campus"
		|| phase == "effect_campus_threshold"
		|| phase == "effect_corpse_outer"
		|| phase == "effect_corpse_descent"
		|| phase == "effect_corpse_lobby"
		|| phase == "effect_helmet_return"
		|| phase == "effect_zipline"
		|| phase == "effect_bt_dialogue"
		|| phase == "effect_security"
		|| phase == "effect_skybridge"
		|| phase == "effect_pristine_campus"
		|| phase == "effect_hub_fight"
		|| phase == "effect_bridge_control"
		|| phase == "effect_bridge_return"
		|| phase == "effect_reactor_approach"
		|| phase == "effect_spoke_timeshift"
		|| phase == "effect_spoke_wildlife"
		|| phase == "effect_spoke_firstfight"
		|| phase == "effect_spoke_elevator"
		|| phase == "effect_spoke_humanresearch"
		|| phase == "effect_spoke_sphere"
		|| phase == "effect_spoke_humanroom"
		|| phase == "effect_spoke_campusreturn"
		|| phase == "effect_spoke_fandrop"
		|| phase == "effect_spoke_fandropend"
}

vector function CampaignEnemyMultiplier_GetDistributedCopyOrigin(
	vector sourceOrigin,
	string classname,
	string phase,
	int anchorIndex
)
{
	if ( classname == "npc_drone" || !CampaignEnemyMultiplier_IsPressurePhase( phase ) )
		return sourceOrigin

	vector selectedOrigin = sourceOrigin

	if ( phase == "canyon_left" )
	{
		array<vector> leftAnchors = [
			< -2454, -9171, 924 >,
			< -3032, -8895, 880 >,
			< -3524, -8996, 944 >,
			< -3279, -9310, 880 >,
			< -3794, -9561, 1008 >,
			< -3455, -9710, 1008 >,
			< -4024, -9990, 1025 >,
			< -3839, -10545, 1208 >,
			< -4296, -10920, 1264 >
		]
		selectedOrigin = leftAnchors[ anchorIndex % leftAnchors.len() ]
	}
	else if ( phase == "canyon_right" )
	{
		array<vector> rightAnchors = [
			< -4381, -8558, 880 >,
			< -4569, -9067, 976 >,
			< -4988, -9431, 1123 >,
			< -5218, -8202, 907 >,
			< -5547, -8056, 949 >,
			< -5614, -8070, 954 >,
			< -5472, -10287, 1104 >,
			< -5708, -10158, 1104 >
		]
		selectedOrigin = rightAnchors[ anchorIndex % rightAnchors.len() ]
	}
	else if ( phase == "battery3_combat" )
	{
		// Green human-nav samples from the latest complete playthrough. These span
		// both levels and both sides of the large battlefield, preventing the
		// automatic copies from collecting around one random source shelf.
		array<vector> battery3CombatAnchors = [
			< -6343.67, 6530.89, 981.911>,
			< -6016.89, 6490.30, 1012.10>,
			< -5946.25, 6557.58, 1021.06>,
			< -5924.55, 6215.17, 1033.81>,
			< -5257.11, 6657.45, 1013.58>,
			< -4957.44, 6541.50, 1006.36>,
			< -4416.01, 5581.39, 592.031>,
			< -4591.05, 5331.34, 592.031>,
			< -5278.01, 5597.44, 625.744>,
			< -5504.08, 4977.35, 827.067>,
			< -5558.22, 4466.32, 864.031>,
			< -5161.15, 3870.66, 864.031>
		]
		selectedOrigin = battery3CombatAnchors[ anchorIndex % battery3CombatAnchors.len() ]
	}
	else
	{
		array<vector> nearbyPositions = NavMesh_RandomPositions( sourceOrigin, HULL_HUMAN, 6, 128, 640 )
		if ( nearbyPositions.len() == 0 )
			return sourceOrigin
		selectedOrigin = nearbyPositions[ anchorIndex % nearbyPositions.len() ]
	}

	// The fixed canyon positions come from map cover nodes. Clamp every chosen
	// point before spawning so geometry revisions or marginal nodes safely fall
	// back to the already-valid vanilla source position.
	vector ornull clampedOrigin = NavMesh_ClampPointForHullWithExtents(
		selectedOrigin,
		HULL_HUMAN,
		<192, 192, 256>
	)
	if ( clampedOrigin == null )
	{
		printt( "[CampaignEnemyMultiplier] nav clamp failed for", phase, "anchor", selectedOrigin, "using source", sourceOrigin )
		return sourceOrigin
	}
	return expect vector( clampedOrigin )
}

// Data-only provenance on the entity, not its recyclable entity index. The
// recorder reads this optional table; gameplay never depends on the recorder.
void function CampaignEnemyMultiplier_RecordNpcIdentity( entity npc, string phase, string kind, string slot, vector requested, vector actual )
{
	if ( !CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED || !IsValid( npc ) )
		return
	try
	{
		table state = expect table( npc.s )
		if ( !( "campaignNpcBirthV1" in state ) )
		{
			string id = "M" + file.nextNpcIdentityId++
			state["campaignNpcBirthV1"] <- {
				id = id,
				birth = " spawn_map=" + GetMapName() + " spawn_startpoint=" + GetCurrentStartPointIndex() + " spawn_time=" + Time(),
				fields = ""
			}
		}
		table birth = expect table( state["campaignNpcBirthV1"] )
		birth.fields = " origin_kind=mod_created" + expect string( birth.birth )
			+ " source_phase=" + phase + " source_kind=" + kind + " source_slot=" + slot
			+ " requested_origin=" + format( "<%.3f,%.3f,%.3f>", requested.x, requested.y, requested.z )
			+ " spawn_origin=" + format( "<%.3f,%.3f,%.3f>", actual.x, actual.y, actual.z )
	}
	catch ( identityError )
	{
		printt( "[CampaignNpcIdentity] provenance unavailable", identityError )
	}
}

bool function CampaignEnemyMultiplier_EffectLateVarietyPhase( string phase )
{
	return phase == "effect_spoke_humanroom" || phase == "effect_spoke_campusreturn"
		|| phase == "effect_spoke_fandrop" || phase == "effect_spoke_fandropend"
}

bool function CampaignEnemyMultiplier_EffectLateHeavySeat( string phase, vector origin )
{
	array<vector> heavySeats
	if ( phase == "effect_spoke_humanroom" )
		heavySeats = [ <11124.1,-966.111,-102.08>, <10968,344,-72.9688>, <11180.4,-605.611,11417.9>, <8523.63,693.097,11416> ]
	else if ( phase == "effect_spoke_campusreturn" )
		heavySeats = [ <7360,-1768,11413.8>, <4814.36,332.269,11377.5> ]
	else if ( phase == "effect_spoke_fandrop" )
		heavySeats = [ <3041.97,-4777.18,-119.969>, <2992.44,-5025.19,0.03125>, <2921.53,-4688.34,11392>, <3021.1,-4846.88,11400> ]
	foreach ( vector seat in heavySeats )
		if ( Distance2D( origin, seat ) < 32.0 && fabs( origin.z - seat.z ) < 96.0 ) return true
	return false
}

bool function CampaignEnemyMultiplier_EffectSphereCornerSeat( string phase, vector origin )
{
	return phase == "effect_spoke_sphere" && origin.x >= 10600.0 && origin.x <= 11050.0
		&& origin.y >= -3550.0 && origin.y <= -3300.0
}

entity function CampaignEnemyMultiplier_SpawnDetachedNPC(
	string classname,
	int team,
	vector origin,
	vector angles,
	string weaponName,
	string aiSettings,
	string group,
	string phase,
	string authoredAnchorId = "",
	vector requestedOrigin = <0, 0, 0>,
	bool diagnosticsEnabled = false,
	bool ordinary = true,
	bool intentionalFlank = false,
	bool prewarmedHeld = false,
	bool stationarySniper = false,
	bool holdBeforeRelease = false,
	bool humanOnly = false
)
{
	bool effectVariety = CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase )
	// Final non-yielding gate also counts candidates not yet in spawnedEnemies.
	if ( !CampaignEnemyMultiplier_EffectDensityAllowsSpawn() )
		return null
	int effectRole = -1
	if ( effectVariety )
	{
		// These weapons and the captain model are explicitly in this map's
		// native precache. All additions from the opening through BT's throw
		// are human; native wildlife/story actors never pass through this path.
		classname = "npc_soldier"
		team = TEAM_IMC
		aiSettings = ""
		effectRole = CampaignEnemyMultiplier_EffectNextHumanRole( phase )
		// Two light, advancing soldiers per requested corridor, never a captain.
		if ( authoredAnchorId.find( "effect_checklist_corridor_" ) == 0 )
			effectRole = authoredAnchorId.find( "_r97" ) != null ? 3 : 2
		weaponName = CampaignEnemyMultiplier_EffectRoleWeapon( effectRole )
		if ( effectRole == 5 ) aiSettings = "npc_soldier_shield_captain"
	}
	// Notes 14973/14993: explicit captain seats, not an incidental mixed roll.
	if ( ( phase == "effect_skybridge" && authoredAnchorId.find( "effect_skybridge_01_mobile_" ) == 0 )
		|| ( phase == "effect_spoke_timeshift" && authoredAnchorId == "effect_spoke_device_01_mobile_2" ) )
	{
		aiSettings = "npc_soldier_shield_captain"
		weaponName = "mp_weapon_lmg"
	}
	if ( !humanOnly && phase != "beacon_late_arena" && phase != "beacon_late_return"
		&& classname == "npc_soldier" && ( GetMapName() == "sp_beacon_spoke0" || GetMapName() == "sp_beacon" ) )
		classname = CampaignEnemyMultiplier_BeaconContextClass( origin, stationarySniper )
	// 19150: "one heavy human npc" replaces the generic Stalker roll on Beacon.
	bool heavyHuman = classname == "npc_soldier_heavy_human"
	// Crash 2026-11-14 11:22: meleeing one of these raised "cl_sp_player.gnut #841
	// Invalid attachment index 0" (melee blood decal reads CHESTFOCUS). Deploy now
	// guards that client line, so the heavy human stays a shield captain.
	// 19487/19493: on sp_beacon_spoke0 the captain model is not loaded; it rendered as the
	// ERROR model with only its shield visible (the real cause of the missing CHESTFOCUS).
	// Captains stay on sp_beacon, where the model renders (19023 screenshot).
	if ( heavyHuman )
	{
		classname = "npc_soldier"
		aiSettings = GetMapName() == "sp_beacon_spoke0" ? "" : "npc_soldier_shield_captain"
		weaponName = "mp_weapon_hemlok" // native to Beacon
	}
	if ( GetMapName() == "sp_timeshift_spoke02" && classname == "npc_soldier" && CampaignEnemyMultiplier_EffectLateVarietyPhase( phase ) )
	{
		int choice = ( int( fabs( origin.x ) * 0.01 ) + int( fabs( origin.y ) * 0.01 ) ) % 4
		array<string> mix = [ "mp_weapon_rspn101", "mp_weapon_car", "mp_weapon_hemlok", "mp_weapon_lmg" ]
		weaponName = mix[choice]
		if ( CampaignEnemyMultiplier_EffectLateHeavySeat( phase, origin ) )
		{
			aiSettings = "npc_soldier_shield_captain"
			weaponName = "mp_weapon_lmg"
		}
	}
	// 16451: one existing exit-corner seat per timeline, selected before nav
	// adjustment so a nearby valid floor cannot silently lose the heavy role.
	if ( phase == "effect_spoke_fandropend" && ( authoredAnchorId == "effect_survey2_spoke_sp9_05_mobile_0"
		|| authoredAnchorId == "effect_survey2_spoke_sp9_05_mobile_2" ) )
	{
		aiSettings = "npc_soldier_shield_captain"
		weaponName = "mp_weapon_lmg"
	}
	entity extra = CreateNPC( classname, team, origin, angles )
	if ( aiSettings != "" )
		SetSpawnOption_AISettings( extra, aiSettings )
	if ( weaponName != "" )
		SetSpawnOption_Weapon( extra, weaponName )
	if ( group != "" )
		extra.kv.script_group = group
	// Register only this finite return battle with the native completion list.
	// The level's existing noteworthy spawn callback owns that list.
	if ( phase == "beacon_late_return" )
		extra.kv.script_noteworthy = "HubFightEnemy"

	// CodeCallback_OnSpawned runs synchronously inside DispatchSpawn, so this
	// guard prevents recursion without depending on the entity script table
	// existing before dispatch.
	// Initialize invisible highlight state before dispatch for our own actors;
	// native later context changes require an allocation made at creation time.
	Highlight_ClearOwnedHighlight( extra )
	file.creatingExtra = true
	DispatchSpawn( extra )
	file.creatingExtra = false

	if ( !IsValid( extra ) )
		return null
	if ( effectVariety )
	{
		table roleState = expect table( extra.s )
		roleState["campaignEffectRole"] <- effectRole % 6
		roleState["campaignEffectCornerRush"] <- authoredAnchorId.find( "effect_checklist_corridor_" ) == 0
		roleState["campaignEffectCampusRush"] <- CampaignEnemyMultiplier_EffectCampusRushSeat( authoredAnchorId )
		printt( "[CampaignEffectActor] role", effectRole, "entity", extra.GetEntIndex(), "model", extra.GetModelName(), "weapon", weaponName )
	}

	// The extra is built from clean NPC defaults and therefore inherits no
	// script_flag_killed, dialogue key, story link, or fixed-index role.
	extra.SetScriptName( "campaign_enemy_multiplier_" + phase )
	if ( heavyHuman )
	{
		table heavyState = expect table( extra.s )
		heavyState.campaignHeavyHuman <- true
	}
	if ( CampaignEnemyMultiplier_EffectSphereCornerSeat( phase, origin ) && authoredAnchorId != "" )
	{
		table cornerState = expect table( extra.s )
		cornerState["campaignEffectCornerRush"] <- true
	}
	if ( phase == "canyon_left" || phase == "canyon_right" || phase == "battery3_path_patrol" )
		intentionalFlank = true
	if ( phase == "cave_sniper" || phase == "battery3_sniper" )
		stationarySniper = true
	if ( holdBeforeRelease )
	{
		// DispatchSpawn has already completed, so runtime must still prove that
		// these flags prevent any one-frame acquisition. Route staging uses this
		// path only for authored seats; checkpoint safety still needs runtime proof.
		extra.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
		prewarmedHeld = true
	}
	vector identityRequested = origin
	if ( authoredAnchorId != "" || prewarmedHeld )
		identityRequested = requestedOrigin
	CampaignEnemyMultiplier_RecordNpcIdentity( extra, phase, "detached", authoredAnchorId == "" ? "unspecified" : authoredAnchorId, identityRequested, origin )
	if ( authoredAnchorId == "" )
		requestedOrigin = origin
	if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED && diagnosticsEnabled )
	{
		CampaignEnemyMultiplier_RegisterSpawnDiagnostic(
			extra,
			phase,
			authoredAnchorId,
			requestedOrigin,
			origin,
			diagnosticsEnabled,
			ordinary,
			intentionalFlank,
			prewarmedHeld,
			stationarySniper
		)
	}

	if ( phase == "opening_wave" || phase == "opening_flood" )
	{
		extra.SetLookDistOverride( 2000 )
		extra.AssaultSetFightRadius( 750 )
	}
	else if ( classname == "npc_prowler" )
	{
		extra.SetBehaviorSelector( "behavior_prowler_cqb" )
		extra.SetLookDistOverride( 1500 )
	}

	array<entity> players = GetPlayerArray()
	if ( !holdBeforeRelease && players.len() > 0 && IsValid( players[0] ) )
	{
		extra.SetEnemy( players[0] )
		CampaignEnemyMultiplier_MarkFirstCombatGoal( extra )
	}

	return extra
}

void function CampaignEnemyMultiplier_ReleaseHeldNPC( entity npc, string phase )
{
	if ( !IsValid( npc ) || !IsAlive( npc ) )
		return
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ReleaseHeldNPC" )
		npc.Destroy()
		return
	}

	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) )
		return

	npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
	npc.SetEnemy( players[0] )
	CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
	if ( CampaignEnemyMultiplier_IsPressurePhase( phase ) )
		thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
}

bool function CampaignEnemyMultiplier_ShouldCancelPhase( string phase )
{
	int replayStage = CampaignEnemyMultiplier_AbyssReplayStage( phase )
	if ( replayStage >= 0 )
		return GetMapName() != "sp_boomtown_end" || GetCurrentStartPointIndex() > replayStage
			|| ( replayStage == 4 && Flag( "ashFight_ash_killed" ) )
	string mapName = GetMapName()
	if ( CampaignEnemyMultiplier_IsAbyssPassPhase( phase ) )
	{
		if ( mapName != "sp_boomtown_start" )
			return true
		int stage = GetCurrentStartPointIndex()
		if ( phase == "abyss_pass_intro" )
			return stage > 0 || Flag( "EnteredPropWarehouse" )
		if ( phase == "abyss_pass_prop" )
			return stage > 1 || Flag( "NarrowHallway" )
		return stage > 2
	}
	if ( phase == "sewers_corkscrew_11309" )
		return mapName != "sp_sewers1" || GetCurrentStartPointIndex() > 3
	if ( phase == "sewers_corkscrew_notes" )
		return mapName != "sp_sewers1" || GetCurrentStartPointIndex() > 3 || Flag( "CorkscrewRoomDone" )
	if ( CampaignEnemyMultiplier_IsSewersPassPhase( phase ) )
		return CampaignEnemyMultiplier_SewersPassPhaseCancelled( phase )
	if ( CampaignEnemyMultiplier_IsSewersFlowPhase( phase ) )
		return CampaignEnemyMultiplier_SewersFlowPhaseCancelled( phase )
	if ( CampaignEnemyMultiplier_IsContinuedPhase( phase ) )
		return CampaignEnemyMultiplier_ContinuedPhaseCancelled( phase )
	if ( CampaignEnemyMultiplier_IsBeaconPhase( phase ) )
	{
		if ( mapName != "sp_beacon_spoke0" || Flag( "ExitSpoke0" ) )
			return true
		int stage = GetCurrentStartPointIndex()
		if ( phase == "beacon_entry" )
			return stage > 0
		if ( phase == "beacon_firstfight" )
			return stage > 1 || Flag( "DoveIntoFan1" )
		if ( phase == "beacon_arc_approach" )
			return stage > 2 || Flag( "HasChargeTool" )
		if ( phase == "beacon_arc_return" )
			return stage > 3
		if ( phase == "beacon_fans" )
			return stage > 4
		if ( phase == "beacon_exit" )
			return stage > 5
		return stage > 6
	}
	if ( phase == "abyss1_intro" )
		return mapName != "sp_boomtown_start" || GetCurrentStartPointIndex() > 0 || Flag( "EnteredPropWarehouse" )
	if ( phase == "abyss1_prop" )
		return mapName != "sp_boomtown_start" || GetCurrentStartPointIndex() > 1 || Flag( "NarrowHallway" )
	if ( phase == "abyss1_titan" )
		return mapName != "sp_boomtown_start" || GetCurrentStartPointIndex() > 3 || Flag( "LoadingDock" )
	if ( phase == "abyss1_loading" )
		return mapName != "sp_boomtown_start" || Flag( "ElevatorMoveDown" )
	if ( phase == "abyss2_start" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 0
	if ( phase == "abyss2_assembly_start" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 1
	if ( phase == "abyss2_dirt" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 2
	if ( phase == "abyss2_wallrun" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 3
	if ( phase == "abyss2_furniture" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 4
	if ( phase == "abyss2_walls" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 5
	if ( phase == "abyss2_town_climb" )
		return mapName != "sp_boomtown" || GetCurrentStartPointIndex() > 7 || Flag( "reapertown_begin_teleport" )
	if ( phase == "abyss2_reapertown" )
		return mapName != "sp_boomtown" || Flag( "reapertown_open_dome" )
	if ( phase == "abyss2_reapertown_exit" )
		return mapName != "sp_boomtown"
	if ( phase == "abyss3_caves" )
		return mapName != "sp_boomtown_end" || GetCurrentStartPointIndex() > 0 || Flag( "IntroCavesDone" )
	if ( phase == "abyss3_towers" )
		return mapName != "sp_boomtown_end" || GetCurrentStartPointIndex() > 1 || Flag( "ProwlerTowersDone" )
	if ( phase == "abyss3_dome" )
		return mapName != "sp_boomtown_end" || GetCurrentStartPointIndex() > 2 || Flag( "AboveTheDomeDone" )
	if ( phase == "abyss3_pre_ash" )
		// Titan arrival closes admission, not the lifetime of existing infantry.
		return mapName != "sp_boomtown_end" || GetCurrentStartPointIndex() > 3 || Flag( "PreBossFightDone" )
	if ( phase == "effect_lecture_labs" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 0
	if ( phase == "effect_lecture_threshold" )
	{
		// These two surveyed guards straddle the SP0/SP1 boundary. A chapter
		// index change is not permission to erase them in front of the player.
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 1
	}
	if ( phase == "effect_lecture_exit" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 0
	if ( phase == "effect_campus" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 1
	if ( phase == "effect_campus_threshold" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 2
	if ( phase == "effect_corpse_outer" || phase == "effect_window_drones" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 2
	if ( phase == "effect_corpse_descent" )
	{
		if ( mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 2 )
			return true
		array<entity> descentPlayers = GetPlayerArray()
		return descentPlayers.len() > 0 && IsValid( descentPlayers[0] ) && descentPlayers[0].GetOrigin().y >= -4800
	}
	if ( phase == "effect_corpse_lobby" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 2
	if ( phase == "effect_helmet_return" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 3 || Flag( "PlayerGivesHelmet" )
	if ( phase == "effect_bt_dialogue" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 4 || Flag( "hit_security_window_trigger" )
	if ( phase == "effect_zipline" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 4 || Flag( "hit_security_window_trigger" )
	if ( phase == "effect_security" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 5 || Flag( "player_security_to_bunker_skybridge_approach" )
	if ( phase == "effect_skybridge" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 6 || Flag( "player_security_to_bunker_skybridge_end" )
	if ( phase == "effect_pristine_campus" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 7
	if ( phase == "effect_hub_fight" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 8
	if ( phase == "effect_bridge_control" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 8 || Flag( "panel_bridge_extend_activated" )
	if ( phase == "effect_bridge_return" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 9 || Flag( "player_leaving_bridge_control" )
	if ( phase == "effect_reactor_approach" )
		return mapName != "sp_hub_timeshift" || GetCurrentStartPointIndex() > 10 || Flag( "player_crossing_reactor_bridge_start" ) || Flag( "FadingToFrozenWorld" )
	if ( phase == "effect_spoke_timeshift" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 0
	if ( phase == "effect_spoke_wildlife" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 1
	if ( phase == "effect_spoke_firstfight" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 2
	if ( phase == "effect_spoke_elevator" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 3
	if ( phase == "effect_spoke_humanresearch" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 4
	if ( phase == "effect_spoke_sphere" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 5
	if ( phase == "effect_spoke_humanroom" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 6
	if ( phase == "effect_spoke_campusreturn" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 7
	if ( phase == "effect_spoke_fandrop" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 8
	if ( phase == "effect_spoke_fandropend" )
		return mapName != "sp_timeshift_spoke02" || GetCurrentStartPointIndex() > 9

	if ( phase == "opening_wave" || phase == "opening_flood" )
		return Flag( "stop_spectre_floodspawn" )
	if ( phase == "path_prowler" )
		return Flag( "battery2_combat" )
	if ( phase == "post_helmet_intro" )
		return Flag( "first_wallrun_completed" ) || Flag( "battery2_combat" )
	if ( phase == "battery2_path_patrol" )
		return Flag( "battery2_combat" )
	if ( phase == "canyon_left" )
		return Flag( "battery2_combat_ravine_crossed" )
	if ( phase == "canyon_right" )
		return Flag( "battery2_combat_sniper_attack" )
	if ( phase == "cave_grunt" || phase == "cave_prowler" || phase == "cave_drone" )
		return Flag( "battery2_combat_sniper_attack" )
	if ( phase == "cave_sniper" )
		return Flag( "battery2ship_enter" )
	if ( phase == "sniper_ground_pressure" )
		return Flag( "battery2ship_enter" )
	if ( phase == "battery2_return_prowler" )
		return Flag( "battery2_crossed_river" )
	if ( phase == "battery3_path" )
		return Flag( "battery3_combat_start" )
	if ( phase == "battery3_path_patrol" )
		return Flag( "battery3_combat_start" )
	if ( phase == "battery3_combat" || phase == "battery3_sniper" )
		return Flag( "forward_ship_upstairs" )
	if ( phase == "battery2_return_mixed" )
		return Flag( "battery2_crossed_river" )
	if ( phase == "battery2_ship_patrol" )
		return Flag( "battery2_acquired" )
	if ( phase == "battery3_ship_patrol" )
		return Flag( "battery3_acquired" )
	if ( phase == "battery3_return_patrol" )
		return Flag( "pilot_link_approach" )
	if ( phase == "battery3_return_approach" )
		return GetMapName() != "sp_crashsite" || Flag( "slot_battery3_begin" ) || Flag( "titan_entered" )
	if ( phase == "pilot_link_early" )
		return Flag( "bt_ready_for_battery3" )
	return true
}

int function CampaignEnemyMultiplier_GetEffectTotalEnemyCount( entity player )
{
	int totalAlive = 0
	int addedAlive = 0
	foreach ( entity npc in GetNPCArray() )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || !IsEnemyTeam( player.GetTeam(), npc.GetTeam() ) )
			continue
		// Count held/frozen/preloaded enemies too, with no distance or phase filter.
		totalAlive++
		if ( npc.GetScriptName().find( "campaign_enemy_multiplier_" ) == 0 )
			addedAlive++
	}
	if ( Time() >= file.effectDensityNextLogTime )
	{
		file.effectDensityNextLogTime = Time() + 5.0
		printt( "[CampaignEffectDensity] total", totalAlive, "native", totalAlive - addedAlive,
			"added", addedAlive, "limit", CAMPAIGN_EFFECT_TOTAL_ENEMY_TEST_LIMIT,
			"blocked", addedAlive >= CAMPAIGN_EFFECT_TOTAL_ENEMY_TEST_LIMIT, "time", Time() )
	}
	// User request (October 24): only the mod's own soldiers count toward the budget.
	return addedAlive
}

bool function CampaignEnemyMultiplier_EffectDensityAllowsSpawn()
{
	if ( GetMapName() != "sp_hub_timeshift" || CAMPAIGN_EFFECT_TOTAL_ENEMY_TEST_LIMIT <= 0 )
		return true
	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		return false
	return CampaignEnemyMultiplier_GetEffectTotalEnemyCount( players[0] ) < CAMPAIGN_EFFECT_TOTAL_ENEMY_TEST_LIMIT
}

bool function CampaignEnemyMultiplier_CanSpawnExtra( string phase )
{
	if ( !CampaignEnemyMultiplier_EffectDensityAllowsSpawn() ) return false
	if ( false && CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase ) ) return false
	if ( CampaignEnemyMultiplier_GetLiveExtraCount() >= MAX_LIVE_EXTRA_ENEMIES )
	{
		if ( phase == "effect_spoke_sphere" && CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED && Time() >= file.deletionNextCapLog )
		{
			file.deletionNextCapLog = Time() + 5.0
			printt( "[CampaignDeletion] action=admission_block caller=global_extra_limit phase=" + phase,
				"live=" + CampaignEnemyMultiplier_GetLiveExtraCount(), "limit=" + MAX_LIVE_EXTRA_ENEMIES, "time=" + Time() )
		}
		return false
	}
	if ( phase == "ark_bridge_heavy" )
		return !CampaignEnemyMultiplier_ArkBridgeClosed() && CampaignEnemyMultiplier_GetLivePhaseCount( phase ) < 6
	if ( phase == "ark_lifeboat_guards" )
		return !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && CampaignEnemyMultiplier_GetLivePhaseCount( phase ) < 2
	int arkStage = CampaignEnemyMultiplier_ArkNativeCapacityStage( phase )
	if ( arkStage >= 0 )
		return GetMapName() == "sp_s2s" && CampaignEnemyMultiplier_ArkCombinedCapacity( phase, arkStage )
	if ( phase == "sewers_corkscrew_11309" )
		return file.sewersCorkscrewExtrasSpawned < 3
	if ( phase == "sewers_corkscrew_notes" )
		return file.sewersNoteExtrasSpawned < 17
	if ( phase == "sewers_pass_cork" )
		return file.sewersPassCorkSpawned < 4
	if ( phase == "sewers_pass_pipe" )
		return file.sewersPassPipeSpawned < 8
	if ( phase == "sewers_pass_arena" )
		return file.sewersPassArenaSpawned < 16
	if ( phase == "sewers_pass_exit" )
		return file.sewersPassExitSpawned < 7
	if ( phase == "abyss_pass_intro" )
		return file.abyssPassIntroSpawned < 35
	if ( phase == "abyss_pass_prop" )
		return file.abyssPassPropSpawned < 18
	if ( phase == "abyss_pass_hall" )
		return file.abyssPassHallSpawned < 6
	if ( CampaignEnemyMultiplier_IsSewersFlowPhase( phase ) )
		return file.sewersFlowExtrasSpawned < MAX_SEWERS_FLOW_EXTRAS
	if ( phase == "opening_wave" || phase == "opening_flood" )
		return file.openingExtrasSpawned < MAX_OPENING_EXTRAS
	if ( phase == "path_prowler" || phase == "post_helmet_intro" || phase == "battery2_path_patrol" )
		return file.pathExtrasSpawned < MAX_PATH_EXTRAS
	if ( phase == "canyon_left" || phase == "canyon_right" || phase == "cave_grunt" || phase == "cave_prowler" || phase == "cave_drone" )
		return file.canyonExtrasSpawned < MAX_CANYON_EXTRAS
	if ( phase == "cave_sniper" || phase == "sniper_ground_pressure" )
		return file.sniperExtrasSpawned < MAX_SNIPER_EXTRAS
	if ( phase == "battery2_ship_patrol" || phase == "battery2_return_prowler" || phase == "battery2_return_mixed" || phase == "battery3_path" || phase == "battery3_path_patrol" || phase == "battery3_combat" || phase == "battery3_sniper" || phase == "battery3_ship_patrol" || phase == "battery3_return_patrol" || phase == "battery3_return_approach" || phase == "pilot_link_early" )
		return file.postCaveExtrasSpawned < MAX_POST_CAVE_EXTRAS
	if ( CampaignEnemyMultiplier_IsIntoAbyssPhase( phase ) )
		return file.intoAbyssExtrasSpawned < MAX_INTO_ABYSS_EXTRAS
	return false
}

int function CampaignEnemyMultiplier_GetLiveExtraCount()
{
	int liveCount = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( IsValid( npc ) && IsAlive( npc ) )
			liveCount++
	}
	return liveCount
}

int function CampaignEnemyMultiplier_GetLivePhaseCount( string phase )
{
	string scriptName = "campaign_enemy_multiplier_" + phase
	int liveCount = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( IsValid( npc ) && IsAlive( npc ) && npc.GetScriptName() == scriptName )
			liveCount++
	}
	return liveCount
}

int function CampaignEnemyMultiplier_GetLiveCanyonPressureCount()
{
	int liveCount = 0
	foreach ( entity npc in file.canyonEnemies )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) )
			continue
		string scriptName = npc.GetScriptName()
		if ( scriptName == "campaign_enemy_multiplier_canyon_left" || scriptName == "campaign_enemy_multiplier_canyon_right" )
			liveCount++
	}
	return liveCount
}

void function CampaignEnemyMultiplier_RecordExtra( entity npc, string phase )
{
	file.processedEnemies.append( npc )
	file.spawnedEnemies.append( npc )

	if ( CampaignEnemyMultiplier_IsAbyssPassPhase( phase ) )
	{
		if ( phase == "abyss_pass_intro" ) file.abyssPassIntroSpawned++
		else if ( phase == "abyss_pass_prop" ) file.abyssPassPropSpawned++
		else if ( phase == "abyss_pass_hall" ) file.abyssPassHallSpawned++
		thread CampaignEnemyMultiplier_DestroyOnPhaseCancel( npc, phase )
	}
	else if ( phase == "sewers_corkscrew_11309" )
	{
		file.sewersCorkscrewExtrasSpawned++
		thread CampaignEnemyMultiplier_DestroyOnPhaseCancel( npc, phase )
	}
	else if ( phase == "sewers_corkscrew_notes" )
	{
		file.sewersNoteExtrasSpawned++
		thread CampaignEnemyMultiplier_DestroyOnPhaseCancel( npc, phase )
	}
	else if ( CampaignEnemyMultiplier_IsSewersPassPhase( phase ) )
	{
		if ( phase == "sewers_pass_cork" ) file.sewersPassCorkSpawned++
		else if ( phase == "sewers_pass_pipe" ) file.sewersPassPipeSpawned++
		else if ( phase == "sewers_pass_arena" ) file.sewersPassArenaSpawned++
		else if ( phase == "sewers_pass_exit" ) file.sewersPassExitSpawned++
		thread CampaignEnemyMultiplier_DestroyOnPhaseCancel( npc, phase )
	}
	else if ( CampaignEnemyMultiplier_IsSewersFlowPhase( phase ) )
	{
		file.sewersFlowExtrasSpawned++
		thread CampaignEnemyMultiplier_DestroyOnPhaseCancel( npc, phase )
	}
	else if ( phase == "opening_wave" || phase == "opening_flood" )
	{
		file.openingEnemies.append( npc )
		file.openingExtrasSpawned++
	}
	else if ( phase == "path_prowler" || phase == "post_helmet_intro" || phase == "battery2_path_patrol" )
	{
		file.pathEnemies.append( npc )
		file.pathExtrasSpawned++
		string cleanupFlag = "battery2_combat"
		if ( phase == "post_helmet_intro" )
			cleanupFlag = "first_wallrun_completed"
		thread CampaignEnemyMultiplier_DestroyOnFlag( npc, cleanupFlag )
	}
	else if ( phase == "canyon_left" || phase == "canyon_right" || phase == "cave_grunt" || phase == "cave_prowler" || phase == "cave_drone" )
	{
		file.canyonEnemies.append( npc )
		file.canyonExtrasSpawned++
		string cleanupFlag = "battery2ship_enter"
		if ( phase == "canyon_left" )
			cleanupFlag = "battery2_combat_ravine_crossed"
		else if ( phase == "canyon_right" )
			cleanupFlag = "battery2_combat_sniper_attack"
		thread CampaignEnemyMultiplier_DestroyOnFlag( npc, cleanupFlag )
	}
	else if ( phase == "cave_sniper" || phase == "sniper_ground_pressure" )
	{
		file.sniperEnemies.append( npc )
		file.sniperExtrasSpawned++
		thread CampaignEnemyMultiplier_DestroyOnFlag( npc, "battery2ship_enter" )
	}
	else if ( phase == "battery2_ship_patrol" || phase == "battery2_return_prowler" || phase == "battery2_return_mixed" || phase == "battery3_path" || phase == "battery3_path_patrol" || phase == "battery3_combat" || phase == "battery3_sniper" || phase == "battery3_ship_patrol" || phase == "battery3_return_patrol" || phase == "battery3_return_approach" || phase == "pilot_link_early" )
	{
		file.postCaveEnemies.append( npc )
		file.postCaveExtrasSpawned++

		string cleanupFlag = "bt_ready_for_battery3"
		if ( phase == "battery2_ship_patrol" )
			cleanupFlag = "battery2_acquired"
		else if ( phase == "battery2_return_prowler" )
			cleanupFlag = "battery2_crossed_river"
		else if ( phase == "battery2_return_mixed" )
			cleanupFlag = "battery2_crossed_river"
		else if ( phase == "battery3_path" || phase == "battery3_path_patrol" )
			cleanupFlag = "battery3_combat_start"
		else if ( phase == "battery3_combat" || phase == "battery3_sniper" )
			cleanupFlag = "forward_ship_upstairs"
		else if ( phase == "battery3_ship_patrol" )
			cleanupFlag = "battery3_acquired"
		else if ( phase == "battery3_return_patrol" )
			cleanupFlag = "pilot_link_approach"
		else if ( phase == "battery3_return_approach" )
			cleanupFlag = "slot_battery3_begin"
		thread CampaignEnemyMultiplier_DestroyOnFlag( npc, cleanupFlag )
	}
	else if ( CampaignEnemyMultiplier_IsIntoAbyssPhase( phase ) )
	{
		file.intoAbyssEnemies.append( npc )
		file.intoAbyssExtrasSpawned++
		// Beacon extras persist until killed or the map ends. Phase cancellation
		// still stops pending spawns, but must not delete already-created actors.
		// Ark owns its lifecycle in the per-actor ship controller; avoid two
		// cleanup threads racing and concealing the actual removal reason.
		if ( !CampaignEnemyMultiplier_IsBeaconPhase( phase ) && phase != "beacon_outdoor_marks"
			&& CampaignEnemyMultiplier_ArkNativeCapacityStage( phase ) < 0 )
			thread CampaignEnemyMultiplier_DestroyOnPhaseCancel( npc, phase )
	}
}




// Prepare only individually noted actors early; other encounter timing stays intact.
entity function CampaignEnemyMultiplier_PrewarmAuthoredGround( vector requested, string classname, string weapon, string phase, vector clampExtents, bool projectToGround, float minimumSeparation )
{
	// Only the noted first entry soldier and three destination guards prepare early.
	if ( false || CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		return null
	vector searchOrigin = requested
	if ( projectToGround )
		searchOrigin = OriginToGround( requested + <0, 0, 16> )
	vector ornull nav = CampaignEnemyMultiplier_FindClearNavSpawnOrigin( searchOrigin, clampExtents, minimumSeparation )
	if ( nav == null )
		return null
	entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC(
		classname, TEAM_IMC, expect vector( nav ), Vector( 0, RandomFloatRange( -180, 180 ), 0 ),
		weapon, "", "", phase, "", requested, false, true, false, true, false, true
	)
	if ( !IsValid( npc ) )
		return null
	CampaignEnemyMultiplier_RecordExtra( npc, phase )
	// Retain existing cleanup membership, but do not count held guards as active waves.
	if ( phase == "canyon_right" )
		npc.SetScriptName( "campaign_enemy_multiplier_canyon_right_prepared" )
	printt( "[CampaignNotes] prepared named actor", phase, requested )
	return npc
}

void function CampaignEnemyMultiplier_ReleaseCanyonPrewarmed( entity npc, string phase )
{
	if ( !IsValid( npc ) || !IsAlive( npc ) )
		return
	while ( false && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.25
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) )
		return
	if ( !CampaignEnemyMultiplier_WaitForCanyonPressureSlot( phase ) )
		return
	// Capacity waits may span death, survey pause, or a temporary weapon lock.
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) && IsPilot( players[0] ) )
		{
			if ( !players[0].IsWeaponDisabled() && IsValid( players[0].GetActiveWeapon() ) && CampaignEnemyMultiplier_GetLiveCanyonPressureCount() < MAX_LIVE_CANYON_PRESSURE_EXTRAS )
				break
		}
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	// No yield between counting this guard as pressure and releasing it.
	if ( !IsValid( npc ) || !IsAlive( npc ) )
		return
	npc.SetScriptName( "campaign_enemy_multiplier_" + phase )
	CampaignEnemyMultiplier_ReleaseHeldNPC( npc, phase )
	wait RandomFloatRange( 0.35, 0.65 )
	wait 0.75
}

void function CampaignEnemyMultiplier_LatestMarkBatch( string phase, array<vector> origins, string ids, int liveCap, bool anchored = false, bool preserveGroundedMovement = false )
{
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( origins[0], 1600, phase ) )
		return
	array<bool> completed
	foreach ( vector origin in origins )
		completed.append( false )
	int remaining = origins.len()
	float deadline = Time() + 30.0
	printt( "[CampaignMarks] pending", ids, "seats", remaining )
	// Occupancy is temporary, not a reason to consume a requested placement.
	// Retry exact seats for a bounded window; never respawn a successful seat.
	while ( remaining > 0 && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( false )
		{
			deadline += 0.5
			wait 0.5
			continue
		}
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() )
		{
			wait 0.5
			continue
		}
		for ( int index = 0; index < origins.len(); index++ )
		{
			if ( completed[index] || CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
				continue
			if ( CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= liveCap )
				break
			vector origin = origins[index]
			// Do not create stale pressure after the route has been left behind.
			if ( DistanceSqr( player.GetOrigin(), origin ) > 2200.0 * 2200.0 )
				continue
			vector clearanceOrigin = anchored ? origin + <0, 0, ANCHORED_SURFACE_SPAWN_LIFT> : origin
			if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( clearanceOrigin, 80.0 ) )
				continue
			int spawned = 0
			if ( anchored )
				spawned = CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( [origin], ["npc_spectre"], ["mp_weapon_rspn101"], phase, 80.0, true, false, preserveGroundedMovement )
			else
				spawned = CampaignEnemyMultiplier_SpawnPlacedGroundGroup( [origin], ["npc_soldier"], ["mp_weapon_rspn101"], phase, <64, 64, 64>, false, 80.0, 0.6, 1.0, "crashsite_marks_" + ids + "_" + index, false, true, -1, true, false )
			if ( spawned > 0 )
			{
				completed[index] = true
				remaining--
				printt( "[CampaignMarks] placed", ids, "seat", index, "remaining", remaining )
			}
		}
		if ( remaining > 0 )
			wait 0.5
	}
	printt( "[CampaignMarks] finished", ids, "placed", origins.len() - remaining, "unplaced", remaining )
}

void function CampaignEnemyMultiplier_LatestOpeningMarks()
{
	// Same 30 valid September 6 seats, all human grunts. No serial batch timeout:
	// one blocked seat cannot prevent later in-range seats from being attempted.
	array<vector> origins = [
		<274.412,3082.04,-12325.6>,
		<528.838,3608.99,-12274.8>,
		<97.3865,3409.49,-12327.1>,
		<374.284,3164.87,-12329.7>,
		<362.724,2448.75,-12335>,
		<406.322,2580.49,-12344.8>,
		<240.5,2814.04,-12330.5>,
		<391.692,2958.53,-12337.1>,
		<333.255,3051.07,-12330.5>,
		<234.123,2889.12,-12328.9>,
		<267.854,2191.38,-12340.6>,
		<114.735,2172.61,-12311.2>,
		< -37.2891,2300.21,-12338.8>,
		<276.038,2245.76,-12339.2>,
		<349.758,2138.13,-12335.9>,
		<294.458,1931.2,-12363.1>,
		<415.114,1878.96,-12371.7>,
		< -227.325,1421.05,-12386.5>,
		< -370.213,1456.65,-12383.8>,
		< -230.243,1337.61,-12389.5>,
		< -363.409,834.95,-12377.9>,
		< -151.893,590.538,-12339.8>,
		< -230.293,377.829,-12326.3>,
		< -222.445,535.257,-12336.7>,
		< -230.521,892.729,-12380.1>,
		< -237.899,1164.72,-12390.1>,
		< -554.72,1503.29,-12409.2>,
		< -123.459,642.074,-12342.9>,
		< -89.6428,270.409,-12310.9>,
		<291.163,-304.048,-12243.5>
	]
	array<bool> completed
	foreach ( vector origin in origins )
		completed.append( false )
	int remaining = origins.len()
	FlagWait( "start_intro_combat" )
	while ( remaining > 0 && !CampaignEnemyMultiplier_ShouldCancelPhase( "opening_wave" ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( false || player.IsTitan() || player.IsWeaponDisabled() )
		{
			wait 0.5
			continue
		}
		for ( int index = 0; index < origins.len(); index++ )
		{
			if ( completed[index] || CampaignEnemyMultiplier_ShouldCancelPhase( "opening_wave" ) )
				continue
			if ( !IsValid( player ) || !IsAlive( player ) )
				return
			if ( false || player.IsWeaponDisabled() )
				break
			if ( CampaignEnemyMultiplier_GetLivePhaseCount( "opening_wave" ) >= 12 )
				break
			if ( DistanceSqr( player.GetOrigin(), origins[index] ) > 2200.0 * 2200.0 )
				continue
			if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origins[index], 80.0 ) )
				continue
			int spawned = CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
				[origins[index]], ["npc_soldier"], ["mp_weapon_rspn101"], "opening_wave",
				<64, 64, 64>, false, 80.0, 0.6, 1.0, "", false, true, -1, true, false
			)
			if ( spawned > 0 )
			{
				completed[index] = true
				remaining--
				printt( "[CampaignMarks] opening human grunt placed", index, "remaining", remaining )
			}
		}
		if ( remaining > 0 )
			wait 0.5
	}
	printt( "[CampaignMarks] opening human grunts finished", origins.len() - remaining, "unplaced", remaining )
}

void function CampaignEnemyMultiplier_LatestHelmetMarks()
{
	FlagWait( "BuddyTitanFlyout" )
	CampaignEnemyMultiplier_LatestMarkBatch( "post_helmet_intro", [ < -957.466,-416.736,-16.3204>, < -322.307,-997.252,31.6539>, <133.062,-1213.38,66.5381> ], "10332_10336_10340", MAX_LIVE_POST_HELMET_EXTRAS )
	CampaignEnemyMultiplier_LatestMarkBatch( "post_helmet_intro", [ < -450.153,-1077.52,3.15559>, < -623.598,135.242,-55.8086>, < -313.247,-267.511,25.3945> ], "10345_10347_10348", MAX_LIVE_POST_HELMET_EXTRAS )
}

void function CampaignEnemyMultiplier_LatestPathMarks()
{
	// 11282: retire only marks 10383/10386/10391, the three Spectres behind
	// the player after the first wallrun. Opening human marks are unrelated.
	printt( "[CampaignNotes] removed three rear Spectre marks for note 11282" )
	// 10409 stays retired; the four-robot limit supersedes the old lower marks.
}

void function CampaignEnemyMultiplier_OpeningController()
{
	while ( !Flag( "stop_spectre_floodspawn" ) )
	{
		array<entity> currentNPCs = GetNPCArray()
		foreach ( entity npc in currentNPCs )
		{
			if ( IsValid( npc ) && npc.GetClassName() == "npc_spectre" )
				CampaignEnemyMultiplier_OnNPCSpawned( npc )
		}
		wait 0.50
	}

	// No additional infantry survives into the BT/Titan tutorial phase.
	CampaignEnemyMultiplier_DestroyArray( file.openingEnemies )
	printt( "[CampaignEnemyMultiplier] opening extras cleaned up before the Titan tutorial" )
}

void function CampaignEnemyMultiplier_PathScanner()
{
	while ( !Flag( "battery2_combat" ) )
	{
		array<entity> npcs = GetNPCArray()
		foreach ( entity npc in npcs )
		{
			if ( IsValid( npc ) && npc.GetClassName() == "npc_prowler" )
				CampaignEnemyMultiplier_OnNPCSpawned( npc )
		}
		wait 0.50
	}
}

void function CampaignEnemyMultiplier_CanyonScanner()
{
	FlagWait( "battery2_combat" )
	wait 0.25

	while ( !Flag( "battery2_combat_sniper_attack" ) )
	{
		array<entity> npcs = GetNPCArray()
		foreach ( entity npc in npcs )
		{
			if ( !IsValid( npc ) )
				continue
			string classname = npc.GetClassName()
			if ( classname == "npc_soldier" || classname == "npc_prowler" || classname == "npc_drone" )
				CampaignEnemyMultiplier_OnNPCSpawned( npc )
		}
		wait 0.50
	}
}

void function CampaignEnemyMultiplier_PostCaveScanner()
{
	while ( !Flag( "titan_entered" ) )
	{
		array<entity> npcs = GetNPCArray()
		foreach ( entity npc in npcs )
		{
			if ( !IsValid( npc ) )
				continue
			string classname = npc.GetClassName()
			if ( classname == "npc_soldier" || classname == "npc_spectre" || classname == "npc_prowler" || classname == "npc_drone" )
				CampaignEnemyMultiplier_OnNPCSpawned( npc )
		}
		wait 0.50
	}

	// Never allow prototype Pilot-scale additions to leak into Titan training.
	CampaignEnemyMultiplier_DestroyArray( file.postCaveEnemies )
	printt( "[CampaignEnemyMultiplier] post-cave extras cleaned up before Titan training" )
}

void function CampaignEnemyMultiplier_DynamicPressure( entity npc, string phase )
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	npc.SetLookDistOverride( 2400 )
	npc.AssaultSetGoalRadius( 64 )
	npc.AssaultSetFightRadius( 225 )
	npc.AssaultSetArrivalTolerance( 48 )
	float pressureSpread = 180.0
	float pressureRefreshDistanceSqr = 50625.0
	if ( CampaignEnemyMultiplier_IsEffectAndCausePhase( phase ) )
	{
		// Effect and Cause stores its two timelines 11,520 units apart. Never
		// issue an assault goal into the other copy of the map; that creates an
		// unreachable goal and leaves the actor camping in a room the player has
		// already left. The same actor resumes pressure as soon as the player
		// returns to its timeline.
		pressureSpread = 360.0
		pressureRefreshDistanceSqr = 90000.0
		npc.SetLookDistOverride( 3600 )
		npc.AssaultSetGoalRadius( 96 )
		npc.AssaultSetFightRadius( 360 )
		npc.AssaultSetArrivalTolerance( 80 )
	}
	else if ( phase == "battery3_path_patrol" )
	{
		// The BT return arena is broad. Give each directional wave a different
		// flank around the moving player instead of stacking every assault goal
		// on the battery insertion point.
		pressureSpread = 360.0
		npc.AssaultSetGoalRadius( 96 )
		npc.AssaultSetFightRadius( 450 )
	}
	else if ( phase == "abyss2_dirt" )
	{
		// This arena funnels close-order assaults through one doorway. Keep the
		// attackers aggressive, but let them fight from the wider floor and cover
		// network instead of forcing every NPC within 225 units of the player.
		pressureSpread = 560.0
		pressureRefreshDistanceSqr = 302500.0
		npc.AssaultSetGoalRadius( 144 )
		npc.AssaultSetFightRadius( 550 )
		npc.AssaultSetArrivalTolerance( 112 )
	}
	bool needsInitialPush = true
	bool deviceSupport = phase == "effect_spoke_timeshift"
	float nextSupportGoal = 0.0
	float nextSupportLog = 0.0
	vector previousSupportOrigin = npc.GetOrigin()
	if ( deviceSupport ) pressureSpread = 280.0

	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) )
		{
			entity player = players[0]
			if ( deviceSupport && ( false || npc.IsFrozen() || !IsAlive( player ) || player.IsWeaponDisabled() ) )
			{
				wait 0.25
				continue
			}
			if ( CampaignEnemyMultiplier_IsEffectAndCausePhase( phase )
				&& ( npc.GetOrigin().z > 5000 ) != ( player.GetOrigin().z > 5000 ) )
			{
				wait 0.25
				continue
			}
			if ( phase == "effect_helmet_return" )
				CampaignEnemyMultiplier_ForcePilotAsEnemy( npc, player )
			else
				npc.SetEnemy( player )

			// Push once immediately, even when the NPC spawned close enough to camp
			// and shoot. Later refreshes keep separated enemies closing from several
			// sides instead of holding one static rock or entry coordinate.
			if ( phase == "abyss2_dirt" && Distance2DSqr( npc.GetOrigin(), < -10357, 6485, 2184> ) < 160000 )
			{
				int nearbyAttackers = 0
				foreach ( entity other in GetNPCArray() )
				{
					if ( IsValid( other ) && IsAlive( other ) && Distance2DSqr( other.GetOrigin(), npc.GetOrigin() ) < 32400 )
						nearbyAttackers++
				}

				if ( nearbyAttackers >= 3 )
				{
					array<vector> reliefOrigins = [
						< -10501.5, 6890.22, 2184.03>,
						< -9855.27, 5664.56, 2184.03>,
						< -9862.74, 6235.43, 2184.03>,
						< -9445.92, 7145.57, 2184.03>
					]
					int reliefIndex = npc.GetEntIndex() % reliefOrigins.len()
					vector ornull reliefGoal = NavMesh_ClampPointForHullWithExtents( reliefOrigins[reliefIndex], HULL_HUMAN, <192, 192, 256> )
					if ( reliefGoal != null )
					{
						npc.AssaultPointClamped( expect vector( reliefGoal ) )
						needsInitialPush = false
						wait RandomFloatRange( 2.0, 2.75 )
						continue
					}
				}
			}

			if ( ( !deviceSupport || Time() >= nextSupportGoal )
				&& ( phase == "abyss3_dome" || needsInitialPush || DistanceSqr( npc.GetOrigin(), player.GetOrigin() ) > pressureRefreshDistanceSqr ) )
			{
				vector ornull pressureGoal = CampaignEnemyMultiplier_FindDistributedPressureGoal( npc, player, pressureSpread, phase == "abyss3_dome", deviceSupport )
				// Let support actors travel before replacing their firing position.
				if ( deviceSupport ) nextSupportGoal = Time() + ( pressureGoal != null ? 4.0 : 1.0 )
				if ( pressureGoal != null )
				{
					npc.AssaultPointClamped( expect vector( pressureGoal ) )
					needsInitialPush = false
				}
				else if ( phase == "abyss3_dome" )
				{
					// Cancel the old moving goal if the player has crossed it. Keep
					// fighting here and retry; never fall back to an entrance-side goal.
					npc.AssaultPointClamped( npc.GetOrigin() )
				}
				if ( deviceSupport && Time() >= nextSupportLog )
				{
					printt( "[CampaignEffectSupport]", npc.GetEntIndex(), "goal_ready", pressureGoal != null,
						"origin", npc.GetOrigin(), "goal", pressureGoal, "player_distance", Distance2D( npc.GetOrigin(), player.GetOrigin() ),
						"moved_since_sample", Distance2D( npc.GetOrigin(), previousSupportOrigin ) )
					previousSupportOrigin = npc.GetOrigin()
					nextSupportLog = Time() + 5.0
				}
			}
		}
		wait RandomFloatRange( 1.0, 1.75 )
	}
}

// BT is suppressed as a threat during the helmet-return fight, so refreshing
// the Pilot's enemy/LKP is enough. Do not ClearEnemy here: repeatedly clearing
// combat state interrupts schedules and made soldiers run without finishing a
// firing decision.
void function CampaignEnemyMultiplier_ForcePilotAsEnemy( entity npc, entity player )
{
	if ( npc.GetEnemy() != player )
		npc.SetEnemy( player )
	npc.SetEnemyLKP( player, player.GetOrigin() )
}

void function CampaignEnemyMultiplier_SuppressFriendlyTitanThreatDuringHelmetReturn( string phase )
{
	array<entity> suppressedTitans
	OnThreadEnd(
		function() : ( suppressedTitans )
		{
			foreach ( entity titan in suppressedTitans )
			{
				if ( IsValid( titan ) )
					titan.ClearNPCPriorityOverride()
			}
		}
	)

	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) )
		{
			wait 0.50
			continue
		}
		array<entity> friendlyTitans = GetNPCArrayEx(
			"npc_titan", TEAM_MILITIA, TEAM_ANY, players[0].GetOrigin(), 8000
		)
		foreach ( entity titan in friendlyTitans )
		{
			if ( !IsValid( titan ) )
				continue
			bool alreadySuppressed = false
			foreach ( entity knownTitan in suppressedTitans )
			{
				if ( knownTitan == titan )
				{
					alreadySuppressed = true
					break
				}
			}
			if ( alreadySuppressed )
				continue

			titan.SetNPCPriorityOverride_NoThreat()
			suppressedTitans.append( titan )
			printt( "[CampaignEnemyMultiplier] helmet return suppressed friendly Titan as AI threat", titan.GetEntIndex() )
		}
		wait 0.50
	}
}

void function CampaignEnemyMultiplier_CleanupHelmetReturnAtHandoff( string phase )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.25
	CampaignEnemyMultiplier_DestroyPhase( phase )
	printt( "[CampaignEnemyMultiplier] helmet return extras cleared for BT handoff/window sequence" )
}

// BT is already marked no-threat during this phase. Keep the Pilot relationship
// fresh, but let normal cover/shooting schedules run before asking an isolated
// actor to close distance. Issuing an assault order immediately made every
// return actor run around the arena instead of firing.
void function CampaignEnemyMultiplier_EffectHelmetFocusedCombat( entity npc, string phase )
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	npc.SetLookDistOverride( 4200 )
	npc.AssaultSetGoalRadius( 176 )
	npc.AssaultSetFightRadius( 900 )
	npc.AssaultSetArrivalTolerance( 112 )
	float blindSince = -1.0
	bool usedRecoveryMove = false

	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			entity player = players[0]
			if ( ( npc.GetOrigin().z > 5000 ) == ( player.GetOrigin().z > 5000 ) )
			{
				CampaignEnemyMultiplier_ForcePilotAsEnemy( npc, player )
				bool seesPilot = npc.CanSee( player )
				if ( seesPilot )
					blindSince = -1.0
				else if ( blindSince < 0.0 )
					blindSince = Time()

				bool farFromPilot = Distance2DSqr( npc.GetOrigin(), player.GetOrigin() ) > 1440000.0
				if ( !usedRecoveryMove && farFromPilot && blindSince >= 0.0 && Time() - blindSince >= 5.0 )
				{
					vector ornull approachGoal = CampaignEnemyMultiplier_FindDistributedPressureGoal( npc, player, 520.0 )
					if ( approachGoal != null )
					{
						npc.AssaultPointClamped( expect vector( approachGoal ) )
						usedRecoveryMove = true
					}
				}
			}
		}
		wait 0.75
	}
}

// Most Corpse Search arena soldiers should use the game's normal cover and
// shooting decisions. Repeatedly moving their assault point around the player
// made every actor chase the same nav pocket instead of forming a firing line.
// Keep the enemy relationship fresh across time shifts without issuing a
// moving positional goal; a small flank subset still uses DynamicPressure.
void function CampaignEnemyMultiplier_EffectArenaStableCombat( entity npc, string phase, bool pilotFocus = false )
{
	bool focusStarted = false
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	npc.SetLookDistOverride( 4200 )
	npc.AssaultSetGoalRadius( 160 )
	npc.AssaultSetFightRadius( 900 )
	npc.AssaultSetArrivalTolerance( 128 )

	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			entity player = players[0]
			if ( ( npc.GetOrigin().z > 5000 ) == ( player.GetOrigin().z > 5000 ) )
			{
				if ( pilotFocus )
				{
					if ( !focusStarted )
					{
						thread CampaignEnemyMultiplier_BeaconPilotFocus( npc, player )
						focusStarted = true
					}
				}
				else if ( phase == "effect_helmet_return" || phase == "beacon_late_return" )
					CampaignEnemyMultiplier_ForcePilotAsEnemy( npc, player )
				else
					npc.SetEnemy( player )
			}
		}
		wait 2.50
	}
}

// Note 12549: M12 spawned inside the cave, but pursued to an entrance-side
// point behind the player. Use route direction, not look direction (turning
// around must not invert the attack). The surveyed exit bends north at x=-7900.
bool function CampaignEnemyMultiplier_IsCaveForwardGoal( vector candidate, vector playerOrigin )
{
	if ( fabs( candidate.z - playerOrigin.z ) > 160.0 )
		return false
	if ( playerOrigin.x < -7900.0 )
		return candidate.x >= playerOrigin.x + 320.0 && fabs( candidate.y - playerOrigin.y ) <= 384.0
	return candidate.y >= playerOrigin.y + 320.0 && fabs( candidate.x - playerOrigin.x ) <= 384.0
}

// A player's position can be on collision that has no human AI navigation. If
// every attacker receives that position through AssaultPointClamped, they can
// all collapse onto the same nearest nav point below a rock. Select distinct,
// already-navigable goals around the player and avoid currently occupied goals.
vector ornull function CampaignEnemyMultiplier_FindDistributedPressureGoal(
	entity npc,
	entity player,
	float pressureSpread,
	bool caveApproach = false,
	bool deviceSupport = false
)
{
	array<vector> candidates = NavMesh_RandomPositions(
		player.GetOrigin(),
		HULL_HUMAN,
		12,
		deviceSupport ? 256.0 : 192.0,
		pressureSpread + 360
	)
	if ( candidates.len() == 0 )
		return null

	int startIndex = npc.GetEntIndex() % candidates.len()
	for ( int offset = 0; offset < candidates.len(); offset++ )
	{
		int candidateIndex = ( startIndex + offset ) % candidates.len()
		vector candidate = candidates[candidateIndex]
		if ( deviceSupport && ( ( candidate.z > 5000 ) != ( player.GetOrigin().z > 5000 )
			|| !NavMesh_IsPosReachableForAI( npc, candidate ) ) )
			continue
		if ( caveApproach && ( !CampaignEnemyMultiplier_IsCaveForwardGoal( candidate, player.GetOrigin() )
			|| !NavMesh_IsPosReachableForAI( npc, candidate ) ) )
			continue
		bool occupied = false
		foreach ( entity other in GetNPCArray() )
		{
			if ( other == npc || !IsValid( other ) || !IsAlive( other ) )
				continue
			if ( Distance2DSqr( other.GetOrigin(), candidate ) < 20736 )
			{
				occupied = true
				break
			}
		}
		if ( !occupied )
			return candidate
	}

	if ( caveApproach || deviceSupport )
		return null // Retry instead of selecting a rejected or occupied goal.
	return candidates[startIndex]
}

// Surveyed wall-run platforms often have collision for the player but no human
// navmesh. Keep valid shooters at the authored firing point; if the AI settles
// through the visible surface, move it onto nearby navmesh as a mobile attacker.
vector ornull function CampaignEnemyMultiplier_FindPlatformFallbackOrigin( vector surfaceOrigin )
{
	// A player-only surface can sit above the human AI floor. Move a sinking
	// shooter sideways onto clear navmesh instead of leaving it inside the art.
	array<vector> navPositions = NavMesh_RandomPositions( surfaceOrigin, HULL_HUMAN, 12, 192, 720 )
	foreach ( vector candidate in navPositions )
	{
		if ( CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, 112.0 ) )
			return candidate
	}
	return null
}

void function CampaignEnemyMultiplier_EffectFixedPlatformPost( entity npc, vector point, string phase )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	npc.SetAllowSpecialJump( false )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.AssaultSetGoalRadius( 32 )
	npc.AssaultSetFightRadius( 64 )
	npc.AssaultSetArrivalTolerance( 32 )
	npc.AssaultPoint( point )
	while ( ( npc.IsFrozen() || false ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) wait 0.25
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) return
	wait 0.75
	vector home = npc.GetOrigin()
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( !false && !npc.IsFrozen() )
		{
			array<entity> players = GetPlayerArray()
			if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
				&& ( npc.GetOrigin().z > 5000 ) == ( players[0].GetOrigin().z > 5000 ) )
				npc.SetEnemy( players[0] )
			if ( Distance2D( npc.GetOrigin(), home ) > 64.0 && fabs( npc.GetOrigin().z - home.z ) < 96.0 )
				npc.AssaultPoint( home )
		}
		wait 0.5
	}
}

bool function CampaignEnemyMultiplier_EffectOrbPlatformSeat( string phase, string anchorSet )
{
	return phase == "effect_spoke_fandropend" && ( anchorSet == "effect_survey2_spoke_sp9_02_mobile"
		|| anchorSet == "effect_survey2_spoke_sp9_03_mobile" )
}

bool function CampaignEnemyMultiplier_EffectExitCornerSeat( string phase, string anchorSet, int index )
{
	if ( phase != "effect_spoke_fandropend" ) return false
	return ( anchorSet == "effect_survey2_spoke_sp9_04_mobile" && ( index == 1 || index == 4 ) )
		|| ( anchorSet == "effect_survey2_spoke_sp9_05_mobile" && ( index == 1 || index == 3 ) )
}

void function CampaignEnemyMultiplier_EffectExitCornerCombat( entity npc, string phase )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	npc.SetAllowSpecialJump( false )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.AssaultSetGoalRadius( 32 )
	npc.AssaultSetFightRadius( 64 )
	npc.AssaultPoint( npc.GetOrigin() )
	float contactAt = -1.0
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( false || npc.IsFrozen() || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{ contactAt = -1.0; wait 0.25; continue }
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() || fabs( npc.GetOrigin().z - player.GetOrigin().z ) > 192.0
			|| Distance2D( npc.GetOrigin(), player.GetOrigin() ) > 1000.0 )
		{ contactAt = -1.0; wait 0.25; continue }
		npc.SetEnemy( player )
		if ( contactAt < 0.0 ) contactAt = Time()
		if ( Time() - contactAt >= 1.5 ) break
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) return
	table state = expect table( npc.s )
	state["campaignEffectCornerRush"] <- true
	printt( "[CampaignEffectExitCorner] advancing", npc.GetEntIndex(), npc.GetOrigin() )
	waitthread CampaignEnemyMultiplier_EffectPilotCombat( npc, phase, true, npc.GetOrigin(), 1000.0, 0.0 )
}

bool function CampaignEnemyMultiplier_EffectHubEntranceGroup( string phase, string anchorSet )
{
	return phase == "effect_hub_fight" && ( anchorSet == "effect_survey2_hub_sp8_01"
		|| anchorSet == "effect_survey2_hub_sp8_02" || anchorSet == "effect_survey2_hub_sp8_01_mobile"
		|| anchorSet == "effect_survey2_hub_sp8_02_mobile" )
}

void function CampaignEnemyMultiplier_EffectHubEntranceCombat( entity npc, string phase, bool mobile )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	npc.SetAllowSpecialJump( false )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.AssaultSetGoalRadius( 32 )
	npc.AssaultSetFightRadius( 64 )
	npc.AssaultPoint( npc.GetOrigin() )
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && !npc.IsFrozen() && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			entity player = players[0]
			if ( !player.IsWeaponDisabled() && ( npc.GetOrigin().z > 5000 ) == ( player.GetOrigin().z > 5000 ) )
			{
				npc.SetEnemy( player ) // Holding movement must not disable firing.
				if ( GetCurrentStartPointIndex() >= 8 && Flag( "player_exited_spoke1" ) ) break
			}
		}
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) return
	printt( "[CampaignEffectHubEntrance] released", npc.GetEntIndex(), "mobile", mobile )
	if ( mobile ) waitthread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
	else waitthread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, phase )
}

void function CampaignEnemyMultiplier_AnchoredPlatformHold( entity npc, vector surfaceOrigin, string phase, bool allowNavFallback = true, bool preserveGroundedMovement = false )
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	npc.SetLookDistOverride( 3200 )
	npc.AssaultSetFightRadius( 1800 )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY | NPC_NO_MOVING_PLATFORM_DEATH )

	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) )
		{
			entity player = players[0]
			if ( !CampaignEnemyMultiplier_IsEffectAndCausePhase( phase )
				|| ( npc.GetOrigin().z > 5000 ) == ( player.GetOrigin().z > 5000 ) )
				npc.SetEnemy( player )
		}

		vector currentOrigin = npc.GetOrigin()
		// 10627's three first-ledge actors were culled after moving along the floor.
		// Their opt-in keeps grounded movement; falling actors still use the guard.
		bool leftAnchor = currentOrigin.z < surfaceOrigin.z - 16 || Distance2DSqr( currentOrigin, surfaceOrigin ) > 19600
		if ( leftAnchor && !( preserveGroundedMovement && npc.IsOnGround() ) )
		{
			// Notes 12599/12600: left-canyon fallback can teleport a sinking
			// lower-ledge actor onto the wallrun floor. Never relocate this phase.
			if ( !allowNavFallback || phase == "canyon_left" )
			{
				printt( "[CampaignEnemyMultiplier] discarded shifted strict survey actor", phase, surfaceOrigin, currentOrigin )
				if ( phase == "effect_spoke_sphere" && CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED ) printt( "[CampaignDeletion] action=destroy caller=mod_surface_left_anchor entity=" + npc.GetEntIndex(), "phase=" + phase, "time=" + Time() )
				npc.Destroy()
				return
			}
			vector ornull fallbackOrigin = CampaignEnemyMultiplier_FindPlatformFallbackOrigin( surfaceOrigin )
			if ( fallbackOrigin == null )
			{
				printt( "[CampaignEnemyMultiplier] discarded sinking platform shooter with no clear nav fallback", phase, "surface", surfaceOrigin, "settled", currentOrigin )
				if ( phase == "effect_spoke_sphere" && CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED ) printt( "[CampaignDeletion] action=destroy caller=mod_surface_no_fallback entity=" + npc.GetEntIndex(), "phase=" + phase, "time=" + Time() )
				npc.Destroy()
				return
			}

			vector resolvedOrigin = expect vector( fallbackOrigin )
			npc.SetOrigin( resolvedOrigin + <0, 0, 4> )
			npc.SetVelocity( <0, 0, 0> )
			npc.EnableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER )
			printt( "[CampaignEnemyMultiplier] moved sinking platform shooter onto nav fallback", phase, "surface", surfaceOrigin, "settled", currentOrigin, "fallback", resolvedOrigin )
			thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
			return
		}
		wait 0.50
	}
}

// Fixed firing role, not Freeze(): retain aiming/shooting without roaming or
// cover searches. Never teleport a falling actor back onto its marked ledge.
void function CampaignEnemyMultiplier_LocalFiringSeat( entity npc, vector origin, string phase, bool pilotFocus = false )
{
	bool focusStarted = false
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
	npc.SetLookDistOverride( 3200 )
	npc.AssaultSetGoalRadius( 16 )
	npc.AssaultSetFightRadius( 32 )
	npc.AssaultSetArrivalTolerance( 16 )
	npc.AssaultPoint( origin )
	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( !false )
		{
			vector current = npc.GetOrigin()
			if ( current.z < origin.z - 32
				|| ( phase != "beacon_outdoor_marks" && Distance2DSqr( current, origin ) > 9216 ) )
			{
				CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_LocalFiringSeat" )
				printt( "[CampaignSeptember19] discarded displaced firing seat", phase, origin, current )
				npc.Destroy()
				return
			}
			// Outdoor guards can take a small combat step on a perfectly good
			// floor. Steer them back instead of silently deleting the encounter.
			if ( phase == "beacon_outdoor_marks" && Distance2DSqr( current, origin ) > 4096 )
				npc.AssaultPoint( origin )
			array<entity> players = GetPlayerArray()
			if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
				&& ( !CampaignEnemyMultiplier_IsEffectAndCausePhase( phase )
				|| ( current.z > 5000 ) == ( players[0].GetOrigin().z > 5000 ) ) )
			{
				if ( pilotFocus )
				{
					if ( !focusStarted )
					{
						thread CampaignEnemyMultiplier_BeaconPilotFocus( npc, players[0] )
						focusStarted = true
					}
				}
				else
					npc.SetEnemy( players[0] )
			}
		}
		wait 0.50
	}
}

bool function CampaignEnemyMultiplier_IsSpawnAreaClear( vector origin, float minimumSeparation, float playerSeparation = MIN_SCRIPTED_SPAWN_PLAYER_SEPARATION, array<string> diagnostic = [] )
{
	float minimumSeparationSqr = minimumSeparation * minimumSeparation
	float playerSeparationSqr = playerSeparation * playerSeparation
	foreach ( entity player in GetPlayerArray() )
	{
		if ( IsValid( player ) && IsAlive( player ) && DistanceSqr( player.GetOrigin(), origin ) < playerSeparationSqr )
		{
			if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=player_too_close candidate=" + origin
				+ " blocker_entity=" + player.GetEntIndex() + " blocker_origin=" + player.GetOrigin()
				+ " distance=" + Distance( player.GetOrigin(), origin ) + " required_distance=" + playerSeparation
			return false
		}
	}
	foreach ( entity npc in GetNPCArray() )
	{
		if ( IsValid( npc ) && IsAlive( npc ) && DistanceSqr( npc.GetOrigin(), origin ) < minimumSeparationSqr )
		{
			if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=npc_too_close candidate=" + origin
				+ " blocker_entity=" + npc.GetEntIndex() + " blocker_class=" + npc.GetClassName()
				+ " blocker_origin=" + npc.GetOrigin() + " distance=" + Distance( npc.GetOrigin(), origin )
				+ " required_distance=" + minimumSeparation
			return false
		}
	}
	return true
}

vector ornull function CampaignEnemyMultiplier_FindClearNavSpawnOrigin(
	vector requestedOrigin,
	vector clampExtents,
	float minimumSeparation = 192.0,
	bool allowNearbyFallback = true,
	array<string> diagnostic = []
)
{
	// Optional one-slot output: empty default is never mutated, no hot-loop logs.
	if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=nav_no_result candidate=none"
	vector ornull clampedOrigin = NavMesh_ClampPointForHullWithExtents( requestedOrigin, HULL_HUMAN, clampExtents )
	if ( clampedOrigin == null )
		return null

	vector candidate = expect vector( clampedOrigin )
	if ( !allowNearbyFallback && ( Distance2DSqr( candidate, requestedOrigin ) > 32768 || fabs( candidate.z - requestedOrigin.z ) > 96.0 ) )
	{
		if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=nav_displacement candidate=" + candidate
			+ " horizontal_squared=" + Distance2DSqr( candidate, requestedOrigin ) + " max_horizontal_squared=32768"
			+ " vertical=" + fabs( candidate.z - requestedOrigin.z ) + " max_vertical=96"
		return null
	}
	if ( CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, minimumSeparation, MIN_SCRIPTED_SPAWN_PLAYER_SEPARATION, diagnostic ) )
	{
		if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=accepted candidate=" + candidate
		return candidate
	}
	if ( !allowNearbyFallback )
		return null

	// A successful placement tap always represents one requested enemy. If several
	// taps share a tight patch, fan occupied followers onto nearby navmesh instead
	// of silently merging them or stacking multiple human hulls.
	array<vector> nearbyAlternatives = NavMesh_RandomPositions( candidate, HULL_HUMAN, 12, 96, 320 )
	foreach ( vector alternative in nearbyAlternatives )
	{
		if ( CampaignEnemyMultiplier_IsSpawnAreaClear( alternative, minimumSeparation, MIN_SCRIPTED_SPAWN_PLAYER_SEPARATION, diagnostic ) )
		{
			if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=accepted_near_fallback candidate=" + alternative
			return alternative
		}
	}

	array<vector> wideAlternatives = NavMesh_RandomPositions( candidate, HULL_HUMAN, 12, 320, 640 )
	foreach ( vector alternative in wideAlternatives )
	{
		if ( CampaignEnemyMultiplier_IsSpawnAreaClear( alternative, minimumSeparation, MIN_SCRIPTED_SPAWN_PLAYER_SEPARATION, diagnostic ) )
		{
			if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=accepted_wide_fallback candidate=" + alternative
			return alternative
		}
	}
	if ( diagnostic.len() > 0 ) diagnostic[0] = "reason=fallback_exhausted candidates="
		+ ( 1 + nearbyAlternatives.len() + wideAlternatives.len() ) + " last_" + diagnostic[0]
	return null
}

int function CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
	array<vector> requestedOrigins,
	array<string> classnames,
	array<string> weapons,
	string phase,
	vector clampExtents = <256, 256, 512>,
	bool projectToGround = false,
	float minimumSeparation = 192.0,
	float spawnDelayMin = 0.35,
	float spawnDelayMax = 0.65,
	string diagnosticAnchorSet = "",
	bool enableStaleGuard = false,
	bool enableDynamicPressure = true,
	int maximumDynamicPressure = -1,
	bool requirePlayerReachability = true,
	bool allowNearbyFallback = true,
	bool chargeDispatchAttempts = false
)
{
	// Note 12513: the opening follow-up picked a free point 367 units below
	// its platform. Apply the same strict floor rule to both passes of this
	// one group; an occupied seat must not search the floor underneath it.
	bool strictAbyssPlatform = phase == "abyss2_start"
		&& ( diagnosticAnchorSet == "abyss2_start_01" || diagnosticAnchorSet == "abyss2_start_01_reinforcement" )
	bool strictSphereFloor = phase == "effect_spoke_sphere"
	bool strictNovemberFloor = phase == "effect_skybridge" || phase == "effect_spoke_timeshift"
	bool mixedPreAsh = phase == "abyss3_pre_ash" && diagnosticAnchorSet.find( "abyss3_preash_mixed_" ) == 0
	bool concealedEffectProbe = requirePlayerReachability &&
		( ( GetMapName() == "sp_hub_timeshift" && ( diagnosticAnchorSet.find( "_adaptive_" ) != null || diagnosticAnchorSet.find( "_stage_" ) != null ) )
		|| ( phase == "effect_spoke_sphere" && diagnosticAnchorSet.find( "effect_sphere_followup_" ) == 0 ) )
	if ( strictAbyssPlatform || strictSphereFloor || strictNovemberFloor || mixedPreAsh )
	{
		clampExtents = <96, 96, 48>
		allowNearbyFallback = false
	}
	int count = requestedOrigins.len()
	if ( classnames.len() < count )
		count = classnames.len()
	if ( weapons.len() < count )
		count = weapons.len()

	int spawnedCount = 0
	int dispatchAttempts = 0
	int spherePastSpawned = 0
	int spherePresentSpawned = 0
	for ( int index = 0; index < count; index++ )
	{
		// Preserve this pending seat while the user writes a note. A partially
		// dispatched batch must not keep filling the frozen encounter.
		while ( false && CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase )
			&& !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) wait 0.25
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			break
		// REMOVE17185: M11 on the Wildlife cylinder; preserve other slot indices.
		if ( phase == "effect_spoke_wildlife" && diagnosticAnchorSet == "effect_spoke_wildlife_02_mobile" && index == 4 ) continue
		if ( phase == "effect_bt_dialogue" && Flag( "BTthrowsJavelin" ) ) break
		if ( mixedPreAsh && Flag( "preAshFight_2nd_wave_start" ) )
			break
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			break

		vector requestedOrigin = requestedOrigins[index]
		if ( projectToGround )
			requestedOrigin = OriginToGround( requestedOrigin + <0, 0, 16> )

		string anchorId = ""
		bool diagnosticsEnabled = CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED && diagnosticAnchorSet != ""
		if ( diagnosticsEnabled )
			anchorId = diagnosticAnchorSet + "_" + index

		array<string> placementDiagnostic = [ "reason=not_evaluated" ]
		vector ornull clampedOrigin = CampaignEnemyMultiplier_FindClearNavSpawnOrigin( requestedOrigin, clampExtents, minimumSeparation, allowNearbyFallback, placementDiagnostic )
		if ( clampedOrigin == null )
		{
			printt( "[CampaignEnemyMultiplier] skipped blocked/non-navigable", phase, "anchor", requestedOrigins[index], "projected", requestedOrigin )
			if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED ) printt( "[CampaignPlacement]", placementDiagnostic[0],
				"map=" + GetMapName(), "startpoint=" + GetCurrentStartPointIndex(), "time=" + Time(),
				"phase=" + phase, "group=" + diagnosticAnchorSet, "slot=" + index,
				"requested=" + requestedOrigins[index], "projected=" + requestedOrigin,
				"extents=" + clampExtents, "fallback=" + allowNearbyFallback, "separation=" + minimumSeparation )
			continue
		}

		vector spawnOrigin = expect vector( clampedOrigin )
		if ( GetMapName() == "sp_hub_timeshift"
			&& ( diagnosticAnchorSet.find( "_adaptive_" ) != null || diagnosticAnchorSet.find( "_stage_" ) != null ) )
		{
			array<entity> routePlayers = GetPlayerArray()
			if ( routePlayers.len() > 0 && ( !CampaignEnemyMultiplier_EffectForwardOrigin( routePlayers[0], spawnOrigin, phase )
				|| fabs( spawnOrigin.z - requestedOrigin.z ) > 64.0 ) ) continue
		}
		if ( phase == "abyss3_dome" && ( fabs( spawnOrigin.z - requestedOrigin.z ) > 64.0
			|| Distance2DSqr( spawnOrigin, requestedOrigin ) > 18432.0 ) )
			continue
		if ( ( strictSphereFloor || strictNovemberFloor || mixedPreAsh ) && ( fabs( spawnOrigin.z - requestedOrigin.z ) > 48.0
			|| Distance2DSqr( spawnOrigin, requestedOrigin ) > 9216.0 ) )
		{
			if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED ) printt( "[CampaignPlacement] reason=strict_floor_displacement",
				"phase=" + phase, "group=" + diagnosticAnchorSet, "slot=" + index,
				"requested=" + requestedOrigin, "candidate=" + spawnOrigin,
				"vertical=" + fabs( spawnOrigin.z - requestedOrigin.z ), "max_vertical=48",
				"horizontal_squared=" + Distance2DSqr( spawnOrigin, requestedOrigin ), "max_horizontal_squared=9216" )
			if ( mixedPreAsh )
				printt( "[CampaignPreAsh] rejected wrong-floor seat", anchorId, requestedOrigin, spawnOrigin )
			else
				printt( "[CampaignSeptember19] rejected wrong-floor Sphere seat", anchorId, requestedOrigin, spawnOrigin )
			continue
		}
		if ( strictAbyssPlatform && ( fabs( spawnOrigin.z - requestedOrigin.z ) > 48.0
			|| Distance2DSqr( spawnOrigin, requestedOrigin ) > 18432.0 ) )
		{
			printt( "[CampaignAbyssNotes] rejected wrong-floor opening seat", anchorId, requestedOrigin, spawnOrigin )
			continue
		}
		if ( diagnosticsEnabled && enableStaleGuard && CampaignEnemyMultiplier_ShouldSkipStaleAnchor(
			anchorId,
			phase,
			spawnOrigin,
			true,
			false,
			false
		) )
			continue

		if ( phase == "effect_spoke_wildlife" && diagnosticAnchorSet == "effect_spoke_wildlife_02_mobile" )
		{
			array<entity> viewers = GetPlayerArray()
			if ( viewers.len() == 0 || CampaignEnemyMultiplier_EffectVisibleBirth( viewers[0], spawnOrigin ) )
			{
				printt( "[CampaignPlacement] reason=visible_late_corner phase=" + phase, "slot=" + index, "candidate=" + spawnOrigin )
				continue
			}
		}
		if ( phase == "effect_hub_fight" )
		{
			array<entity> viewers = GetPlayerArray()
			if ( viewers.len() == 0 || CampaignEnemyMultiplier_EffectVisibleBirth( viewers[0], spawnOrigin ) )
			{
				printt( "[CampaignPlacement] reason=visible_hub_seat", diagnosticAnchorSet, index, spawnOrigin )
				continue
			}
		}

		string resolvedClassname = CampaignEnemyMultiplier_GetSafeAuthoredClassname( classnames[index], phase )
		int extraTeam = TEAM_IMC
		if ( resolvedClassname == "npc_prowler" )
			extraTeam = 4 // Vanilla Crash Site wildlife team.

		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC(
			resolvedClassname,
			extraTeam,
			spawnOrigin,
			Vector( 0, RandomFloatRange( -180, 180 ), 0 ),
			weapons[index],
			"",
			"",
			phase,
			anchorId,
			requestedOrigin,
			diagnosticsEnabled,
			true,
			false,
			false,
			false,
			( strictSphereFloor && enableDynamicPressure ) || concealedEffectProbe
		)
		dispatchAttempts++
		// Navigation validation yields a frame. Never expose an armed candidate
		// that may be destroyed by that validation on the very next frame.
		if ( concealedEffectProbe && IsValid( extra ) ) extra.Hide()
		// Preserve the authored seat before either ground projection or nav fallback.
		CampaignEnemyMultiplier_RecordNpcIdentity( extra, phase, "ground", string( index ), requestedOrigins[index], spawnOrigin )
		if ( IsValid( extra ) && ( CampaignEnemyMultiplier_IsEffectAndCausePhase( phase ) || phase == "abyss3_dome" || mixedPreAsh ) && requirePlayerReachability )
		{
			// A valid nav point can still belong to a sealed room, another floor,
			// or a disconnected island. Prove that this exact actor can reach the
			// player's current nav position before it consumes encounter budget.
			wait 0.10
			bool reachable = false
			string reachabilityReason = "player_unavailable"
			array<entity> players = GetPlayerArray()
			if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
			{
				// Prewarm from the upper checkpoint, but require a path into the
				// observed arena landing. The wallrun itself is not an infantry path.
				vector goalOrigin = mixedPreAsh ? < -3979.41,-3321.33,-3271.56> : players[0].GetOrigin()
				vector ornull goalNavOrigin = NavMesh_ClampPointForAI( goalOrigin, extra )
				reachabilityReason = goalNavOrigin == null ? "goal_nav_missing" : "route_unreachable"
				if ( goalNavOrigin != null )
					reachable = NavMesh_IsPosReachableForAI( extra, expect vector( goalNavOrigin ) )
			}

			if ( phase == "abyss3_dome" && ( CampaignEnemyMultiplier_ShouldCancelPhase( phase )
				|| false || ( players.len() > 0 && IsValid( players[0] )
					&& ( players[0].IsTitan() || players[0].IsWeaponDisabled() ) ) ) )
			{
				reachable = false
				reachabilityReason = "encounter_state_changed"
			}
			if ( !reachable )
			{
				CampaignEnemyMultiplier_MarkCleanupRequested( extra, "CampaignEnemyMultiplier_SpawnPlacedGroundGroup" )
				printt( "[CampaignEnemyMultiplier] rejected unreachable adaptive spawn", phase, "at", spawnOrigin )
				if ( CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED ) printt( "[CampaignPlacement] reason=" + reachabilityReason,
					"phase=" + phase, "group=" + diagnosticAnchorSet, "slot=" + index, "candidate=" + spawnOrigin,
					"entity=" + extra.GetEntIndex() )
				extra.Destroy()
				continue
			}
		}
		if ( IsValid( extra ) )
		{
			if ( concealedEffectProbe )
			{
				array<entity> revealPlayers = GetPlayerArray()
				if ( revealPlayers.len() == 0 || CampaignEnemyMultiplier_ShouldCancelPhase( phase )
					|| ( phase == "effect_bt_dialogue" && Flag( "BTthrowsJavelin" ) )
					|| CampaignEnemyMultiplier_EffectVisibleBirth( revealPlayers[0], extra.GetOrigin() ) )
				{
					CampaignEnemyMultiplier_MarkCleanupRequested( extra, "CampaignEnemyMultiplier_SpawnPlacedGroundGroup" )
					extra.Destroy()
					continue
				}
				extra.Show()
				extra.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
				CampaignEnemyMultiplier_MarkFirstCombatGoal( extra )
			}
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			if ( mixedPreAsh && CampaignEnemyMultiplier_PreAshPilotSeat( index ) )
			{
				array<entity> players = GetPlayerArray()
				if ( players.len() > 0 )
					thread CampaignEnemyMultiplier_PreAshPilotFocus( extra, players[0] )
			}
			// Added actors use the Pilot-first controller. Only crowded nearby-BT
			// arenas may rotate its lock; native encounter actors remain untouched.
			if ( phase == "effect_spoke_fandropend" && CampaignEnemyMultiplier_EffectOrbPlatformSeat( phase, diagnosticAnchorSet ) )
				thread CampaignEnemyMultiplier_EffectFixedPlatformPost( extra, spawnOrigin, phase )
			else if ( phase == "effect_spoke_fandropend" && CampaignEnemyMultiplier_EffectExitCornerSeat( phase, diagnosticAnchorSet, index ) )
				thread CampaignEnemyMultiplier_EffectExitCornerCombat( extra, phase )
			else if ( phase == "effect_hub_fight" && CampaignEnemyMultiplier_EffectHubEntranceGroup( phase, diagnosticAnchorSet ) )
				thread CampaignEnemyMultiplier_EffectHubEntranceCombat( extra, phase, index < 2 )
			else if ( CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase )
				|| ( phase == "effect_spoke_timeshift" && ( index == 0 || index == 4 ) ) )
				thread CampaignEnemyMultiplier_EffectPilotCombat( extra, phase, true, spawnOrigin, 99999.0, 0.0 )
			else if ( !mixedPreAsh && enableDynamicPressure && CampaignEnemyMultiplier_IsPressurePhase( phase ) )
			{
				if ( phase == "effect_helmet_return" && maximumDynamicPressure >= 0 )
					thread CampaignEnemyMultiplier_EffectHelmetFocusedCombat( extra, phase )
				else
				{
					int pressureIndex = spawnedCount
					if ( strictSphereFloor )
						pressureIndex = spawnOrigin.z > 5000 ? spherePastSpawned : spherePresentSpawned
					bool useMovingPressure = maximumDynamicPressure < 0 || pressureIndex < maximumDynamicPressure || resolvedClassname == "npc_prowler"
					if ( strictSphereFloor )
						thread CampaignEnemyMultiplier_SphereRoomCombat( extra, phase, useMovingPressure )
					else if ( useMovingPressure )
						thread CampaignEnemyMultiplier_DynamicPressure( extra, phase )
					else
						thread CampaignEnemyMultiplier_EffectArenaStableCombat( extra, phase )
				}
			}
			if ( strictSphereFloor )
			{
				if ( spawnOrigin.z > 5000 )
					spherePastSpawned++
				else
					spherePresentSpawned++
			}
			spawnedCount++
			printt( "[CampaignEnemyMultiplier] placed", phase, resolvedClassname, "at", spawnOrigin )
		}
		if ( !strictSphereFloor )
			wait RandomFloatRange( spawnDelayMin, spawnDelayMax )
	}

	printt( "[CampaignEnemyMultiplier] placed ground group", phase, "count =", spawnedCount )
	// Count rejected post-dispatch probes too. Capacity/nav blocks before birth
	// spend nothing; every other caller keeps the admitted-count contract.
	if ( chargeDispatchAttempts )
		printt( "[CampaignEffectBudget]", diagnosticAnchorSet, "attempted", dispatchAttempts, "admitted", spawnedCount )
	return chargeDispatchAttempts ? dispatchAttempts : spawnedCount
}

// Some wall-run platforms and ship decks are valid player surfaces but have no
// human navmesh. Exact grounded survey positions are safer there than projecting
// guessed coordinates onto a completely different floor.
void function CampaignEnemyMultiplier_SpawnPlacedSurfaceGroup(
	array<vector> origins,
	array<string> classnames,
	array<string> weapons,
	string phase,
	array<vector> facingAngles = []
)
{
	int count = origins.len()
	if ( classnames.len() < count )
		count = classnames.len()
	if ( weapons.len() < count )
		count = weapons.len()

	int spawnedCount = 0
	for ( int index = 0; index < count; index++ )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			break
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origins[index], 192 ) )
		{
			printt( "[CampaignEnemyMultiplier] skipped occupied surveyed surface", phase, origins[index] )
			continue
		}

		string resolvedClassname = CampaignEnemyMultiplier_GetSafeAuthoredClassname( classnames[index], phase )
		int extraTeam = TEAM_IMC
		if ( resolvedClassname == "npc_prowler" )
			extraTeam = 4
		vector spawnAngles = Vector( 0, RandomFloatRange( -180, 180 ), 0 )
		if ( index < facingAngles.len() )
			spawnAngles = facingAngles[index]
		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC(
			resolvedClassname,
			extraTeam,
			origins[index],
			spawnAngles,
			weapons[index],
			"",
			"",
			phase
		)
		if ( IsValid( extra ) )
		{
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			if ( CampaignEnemyMultiplier_IsPressurePhase( phase ) )
				thread CampaignEnemyMultiplier_DynamicPressure( extra, phase )
			spawnedCount++
			CampaignEnemyMultiplier_RecordNpcIdentity( extra, phase, "surface", string( index ), origins[index], origins[index] )
			printt( "[CampaignEnemyMultiplier] placed surveyed surface", phase, resolvedClassname, "at", origins[index] )
		}
		wait RandomFloatRange( 0.55, 0.95 )
	}
	printt( "[CampaignEnemyMultiplier] surveyed surface group", phase, "count =", spawnedCount )
}

int function CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup(
	array<vector> origins,
	array<string> classnames,
	array<string> weapons,
	string phase,
	float minimumSeparation = 96.0,
	bool forceRoboticActors = false,
	bool allowNavFallback = true,
	bool preserveGroundedMovement = false,
	bool caveCheckpointSetup = false
)
{
	// Only the finite opening group, called synchronously during cave map init,
	// may use checkpoint clearance. Late/live waves retain the 600-unit rule.
	if ( caveCheckpointSetup && ( phase != "abyss3_caves" || GetMapName() != "sp_boomtown_end" || GetCurrentStartPointIndex() != 0 ) )
		return 0
	float playerSeparation = caveCheckpointSetup ? 128.0 : MIN_SCRIPTED_SPAWN_PLAYER_SEPARATION
	int count = origins.len()
	if ( classnames.len() < count )
		count = classnames.len()
	if ( weapons.len() < count )
		count = weapons.len()

	int spawnedCount = 0
	for ( int index = 0; index < count; index++ )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			break

		// Survey taps record the player's feet on the rendered surface. Creating
		// an NPC hull at that exact Z can embed it in sloped rock. Start one hull
		// above the marker and let gravity settle it onto the actual collision.
		vector liftedOrigin = origins[index] + <0, 0, ANCHORED_SURFACE_SPAWN_LIFT>
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( liftedOrigin, minimumSeparation, playerSeparation ) )
		{
			printt( "[CampaignEnemyMultiplier] skipped occupied anchored surface", phase, "requested", origins[index], "lifted", liftedOrigin )
			continue
		}

		// Player collision and human AI navigation are separate. A surveyed ledge,
		// pipe, or moving factory slab may safely hold an anchored actor even though
		// it is not a believable place for an ordinary infantry patrol. Use a
		// Spectre whenever no close human-nav point exists, and allow known moving
		// machine pieces to force the same rule even after their temporary nav links
		// become active.
		string resolvedClassname = CampaignEnemyMultiplier_GetSafeAuthoredClassname( classnames[index], phase )
		vector ornull nearbyHumanNav = NavMesh_ClampPointForHullWithExtents( origins[index], HULL_HUMAN, <128, 128, 160> )
		bool useRoboticActor = forceRoboticActors || nearbyHumanNav == null
		if ( !useRoboticActor )
			useRoboticActor = DistanceSqr( expect vector( nearbyHumanNav ), origins[index] ) > 20736
		if ( useRoboticActor && resolvedClassname == "npc_soldier" && !CampaignEnemyMultiplier_IsEffectAndCausePhase( phase )
			&& phase != "abyss2_reapertown" && phase != "abyss2_reapertown_exit" )
		{
			resolvedClassname = "npc_spectre"
			printt( "[CampaignEnemyMultiplier] converted artificial-surface soldier to Spectre", phase, origins[index] )
		}

		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC(
			resolvedClassname,
			TEAM_IMC,
			liftedOrigin,
			Vector( 0, RandomFloatRange( -180, 180 ), 0 ),
			weapons[index],
			"",
			"",
			phase
		)
		if ( IsValid( extra ) )
		{
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			if ( phase == "effect_spoke_fandropend" )
				thread CampaignEnemyMultiplier_EffectFixedPlatformPost( extra, origins[index], phase )
			else
				thread CampaignEnemyMultiplier_AnchoredPlatformHold( extra, origins[index], phase, allowNavFallback, preserveGroundedMovement )
			spawnedCount++
			CampaignEnemyMultiplier_RecordNpcIdentity( extra, phase, "anchored_surface", string( index ), origins[index], liftedOrigin )
			printt( "[CampaignEnemyMultiplier] placed anchored platform shooter", phase, resolvedClassname, "requested", origins[index], "lifted", liftedOrigin )
		}
		if ( !caveCheckpointSetup && phase != "effect_spoke_sphere" )
			wait RandomFloatRange( 0.45, 0.80 )
	}
	printt( "[CampaignEnemyMultiplier] anchored surface group", phase, "count =", spawnedCount )
	return spawnedCount
}

// Two staggered arrivals per approach. Never spawn through the glass,
// warp a drone across a wall, or refill the group after the player leaves.
void function CampaignEnemyMultiplier_ApproachDrones( string phase, string note, vector approach, vector goal, array<vector> seats )
{
	bool windowRoute = phase == "effect_window_drones"
	float deadline = -1.0
	int index = 0
	while ( index < seats.len() && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		wait 0.20
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			continue
		entity player = players[0]
		if ( player.IsTitan() || false || player.IsWeaponDisabled() )
			continue
		vector pos = player.GetOrigin()
		if ( deadline < 0.0 )
		{
			if ( Distance( pos, approach ) > ( windowRoute ? 640.0 : 880.0 ) || fabs( pos.z - approach.z ) > 390.0 )
				continue
			deadline = Time() + 10.0
		}
		if ( Time() >= deadline || Distance( pos, approach ) > 1550.0 || ( windowRoute && pos.y >= -6830 ) )
			return
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			continue
		vector origin = seats[index]
		if ( windowRoute )
		{
			bool clearLane = false
			array<vector> offsets = [ <0, 0, 0>, <0, 0, 84>, < -100, 0, 0>, <100, 0, 0> ]
			vector laneStart = <goal.x, origin.y, goal.z>
			foreach ( vector offset in offsets )
			{
				TraceResults lane = TraceHull( laneStart + offset, goal + offset, < -64, -64, -40>, <64, 64, 40>, player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
				if ( lane.startSolid || lane.fraction < 1.0 )
					continue
				clearLane = true
				break
			}
			if ( !clearLane )
			{
				// Solid pane. Use an unseen air seat on the near side only.
				origin = < -1867, -6860, 595>
			}
		}
		TraceResults clearance = TraceHull( origin, origin + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>, player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( ( clearance.startSolid || clearance.fraction < 1.0 ) && !windowRoute )
		{
			foreach ( float dz in [ -48.0, -96.0, 48.0 ] )
			{
				vector probe = origin + Vector( 0, 0, dz )
				TraceResults alt = TraceHull( probe, probe + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>, player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
				if ( !alt.startSolid && alt.fraction >= 1.0 )
				{
					origin = probe
					clearance = alt
					break
				}
			}
		}
		if ( clearance.startSolid || clearance.fraction < 1.0 )
		{
			printt( "[CampaignDrone] blocked", note, index, origin )
			index++
			continue
		}
		CampaignEnemySpawnDiagnostic sight = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( ( sight.inFOV && sight.hasLOS ) || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 192.0 ) )
			continue
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			return
		entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_drone", TEAM_IMC, origin, <0, 0, 0>, "", "npc_drone_beam", "", phase, "approach_" + note + "_" + string( index ), origin, true )
		index++
		if ( !IsValid( drone ) )
			continue
		CampaignEnemyMultiplier_RecordExtra( drone, phase )
		drone.AssaultSetGoalRadius( 96 )
		drone.AssaultSetFightRadius( 160 )
		drone.AssaultPoint( goal )
		printt( "[CampaignDrone] approach", note, index, origin )
		wait 1.25
	}
}

void function CampaignEnemyMultiplier_SpawnTraversalDrone( vector origin, string phase )
{
	if ( ( GetMapName() == "sp_boomtown" || GetMapName() == "sp_timeshift_spoke02" ) && !file.abyssDroneReady )
	{
		printt( "[CampaignAbyssNotes] drone skipped: beam weapon not ready", phase )
		return
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		return
	if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 192 ) )
	{
		printt( "[CampaignEnemyMultiplier] skipped occupied traversal drone", phase, origin )
		return
	}

	entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC(
		"npc_drone",
		TEAM_IMC,
		origin,
		<0, 0, 0>,
		"",
		"npc_drone_beam",
		"",
		phase
	)
	if ( IsValid( drone ) )
	{
		CampaignEnemyMultiplier_RecordExtra( drone, phase )
		printt( "[CampaignEnemyMultiplier] placed traversal support drone", phase, "at", origin )
	}
}

void function CampaignEnemyMultiplier_SpawnAuthoredDroneWave(
	string phase,
	vector triggerOrigin,
	float triggerRadius,
	array<vector> origins
)
{
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( triggerOrigin, triggerRadius, phase ) )
		return

	foreach ( vector origin in origins )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			break
		CampaignEnemyMultiplier_SpawnTraversalDrone( origin, phase )
		wait RandomFloatRange( 0.65, 1.00 )
	}
}

int function CampaignEnemyMultiplier_SpawnGroundGroupAround(
	vector center,
	array<string> classnames,
	array<string> weapons,
	string phase,
	float minRadius,
	float maxRadius,
	string diagnosticAnchorSet = "",
	bool enableStaleGuard = false
)
{
	vector groundCenter = OriginToGround( center + <0, 0, 32> )
	array<vector> origins = NavMesh_RandomPositions(
		groundCenter,
		HULL_HUMAN,
		classnames.len(),
		minRadius,
		maxRadius
	)
	if ( origins.len() == 0 )
	{
		printt( "[CampaignEnemyMultiplier] no navigable positions for", phase, "around", center )
		return 0
	}
	return CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		origins,
		classnames,
		weapons,
		phase,
		<256, 256, 512>,
		false,
		192.0,
		0.35,
		0.65,
		diagnosticAnchorSet,
		enableStaleGuard
	)
}

bool function CampaignEnemyMultiplier_WaitForPlayablePilot( string phase )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) && IsPilot( players[0] ) )
		{
			entity player = players[0]
			if ( !player.IsWeaponDisabled() && IsValid( player.GetActiveWeapon() ) )
				return true
		}
		wait 0.25
	}
	return false
}

bool function CampaignEnemyMultiplier_WaitForPhaseCapacity( string phase, int incomingCount, int maximumLive )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( CampaignEnemyMultiplier_GetLivePhaseCount( phase ) + incomingCount <= maximumLive )
			return true
		wait 0.50
	}
	return false
}

bool function CampaignEnemyMultiplier_WaitForPhaseCapacityTimeout( string phase, int incomingCount, int maximumLive )
{
	// Assembly Dirt keeps its total enemy budget but releases queued waves only
	// as casualties make room. A timeout here used to trade the visible pile for
	// silently missing reinforcements.
	if ( phase == "abyss2_dirt" || CampaignEnemyMultiplier_IsEffectAndCausePhase( phase ) )
		return CampaignEnemyMultiplier_WaitForPhaseCapacity( phase, incomingCount, maximumLive )

	float timeoutAt = Time() + INTO_ABYSS_PHASE_CAPACITY_TIMEOUT
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( CampaignEnemyMultiplier_GetLivePhaseCount( phase ) + incomingCount <= maximumLive )
			return true
		if ( Time() >= timeoutAt )
		{
			printt( "[CampaignEnemyMultiplier] skipped late Into the Abyss wave at capacity", phase, incomingCount, maximumLive )
			return false
		}
		wait 0.50
	}
	return false
}

string function CampaignEnemyMultiplier_GetIntoAbyssSafeWeapon( string weaponName )
{
	// The generic SP loadout table still names the Volt as hemlok_smg and also
	// offers the Hemlok, but none of the three Into the Abyss map precache lists
	// include either weapon. CAR and R-201 are explicitly precached by all three
	// maps, so authored enemies use those equivalents instead of crashing when
	// _ai_spawn_content resolves the requested weapon info.
	if ( weaponName == "mp_weapon_hemlok_smg" )
		return "mp_weapon_car"
	if ( weaponName == "mp_weapon_hemlok" )
		return "mp_weapon_rspn101"
	return weaponName
}

string function CampaignEnemyMultiplier_GetSafeAuthoredClassname( string classname, string phase )
{
	if ( CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase ) ) return "npc_soldier"
	// User-selected ReaperTown balance: every authored combat/exit addition is
	// human. This also covers follow-ups, without touching native map actors.
	if ( ( phase == "abyss2_reapertown" || phase == "abyss2_reapertown_exit" ) && classname == "npc_spectre" )
		return "npc_soldier"
	// Detached Spectres are unsafe in sp_hub_timeshift. The ADS pull system
	// requests CHESTFOCUS from their model, which has no such attachment and
	// terminates the level. Native map actors use additional setup that the
	// generic detached-spawn path does not reproduce, so keep our authored
	// Effect and Cause contacts on the proven soldier/Prowler paths.
	if ( CampaignEnemyMultiplier_IsEffectAndCausePhase( phase ) && classname == "npc_spectre" )
		return "npc_soldier"
	return classname
}

array<string> function CampaignEnemyMultiplier_GetIntoAbyssSafeWeapons( array<string> requestedWeapons )
{
	array<string> safeWeapons
	foreach ( string weaponName in requestedWeapons )
		safeWeapons.append( CampaignEnemyMultiplier_GetIntoAbyssSafeWeapon( weaponName ) )
	return safeWeapons
}

int function CampaignEnemyMultiplier_GetIntoAbyssLiveCap( string phase, int requestedMaximum )
{
	int phaseMinimum = MAX_LIVE_INTO_ABYSS_TRAVERSAL_EXTRAS
	if ( phase == "abyss1_titan" || phase == "abyss2_reapertown" )
		phaseMinimum = MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS
	else if ( phase == "abyss2_dirt" )
		// Preserve the full reinforcement pool, but do not allow three adjacent
		// authored waves to collapse into the capture-5019 doorway simultaneously.
		phaseMinimum = 12
	else if ( phase == "abyss2_furniture" || phase == "abyss3_towers" || phase == "abyss3_pre_ash" )
		phaseMinimum = 8
	else if ( phase == "abyss2_walls" )
		phaseMinimum = 14
	else if ( phase == "effect_lecture_labs" || phase == "effect_lecture_exit" || phase == "effect_campus" )
		phaseMinimum = 12
	else if ( phase == "effect_corpse_outer" || phase == "effect_corpse_lobby" || phase == "effect_helmet_return" )
		phaseMinimum = 14
	else if ( phase == "effect_zipline" )
		phaseMinimum = 8

	if ( requestedMaximum > phaseMinimum )
		return requestedMaximum
	return phaseMinimum
}

// The survey pictures are the pacing authority. A second mobile pass is used in
// visibly empty traversal and BT-assisted arenas, where a three- or four-NPC dot
// vanished before the next contact. Vanilla-heavy/death-cluster phases retain a
// single pass instead of being multiplied blindly.
bool function CampaignEnemyMultiplier_ShouldReinforceAuthoredWave( string phase, string anchorSet )
{
	if ( phase == "effect_lecture_labs" )
		return true
	if ( phase == "effect_corpse_outer" )
		return anchorSet == "effect_corpse_outer_01"
	if ( phase == "effect_helmet_return" )
		return anchorSet == "effect_return_01"
	if ( phase == "abyss1_intro" || phase == "abyss1_prop" || phase == "abyss1_titan" || phase == "abyss1_loading" )
		return true
	if ( phase == "abyss2_start" || phase == "abyss2_wallrun" || phase == "abyss2_reapertown_exit" )
		return true
	if ( phase == "abyss2_dirt" )
		return anchorSet != "abyss2_dirt_05"
	if ( phase == "abyss3_dome" )
		return false // Note 12544: the cave owns three finite waves, without duplicates.
	return false
}

array<string> function CampaignEnemyMultiplier_GetIntoAbyssReinforcementClasses( array<string> requestedClasses )
{
	array<string> reinforcementClasses
	for ( int index = 0; index < requestedClasses.len(); index++ )
	{
		string classname = requestedClasses[index]
		// Do not multiply Prowlers. Later wildlife sections are already the few
		// places where vanilla pressure can become genuinely dangerous.
		if ( classname == "npc_prowler" )
		{
			if ( index % 2 == 0 )
				classname = "npc_soldier"
			else
				classname = "npc_spectre"
		}
		reinforcementClasses.append( classname )
	}
	return reinforcementClasses
}

void function CampaignEnemyMultiplier_SpawnAuthoredFollowupWave(
	string phase,
	string anchorSet,
	array<vector> origins,
	array<string> classnames,
	array<string> weapons,
	int maximumLive,
	float delay
)
{
	wait delay
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	if ( !CampaignEnemyMultiplier_WaitForPhaseCapacityTimeout( phase, classnames.len(), maximumLive ) )
		return

	array<string> reinforcementClasses = CampaignEnemyMultiplier_GetIntoAbyssReinforcementClasses( classnames )
	array<string> safeWeapons = CampaignEnemyMultiplier_GetIntoAbyssSafeWeapons( weapons )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		origins,
		reinforcementClasses,
		safeWeapons,
		phase,
		<256, 256, 384>,
		false,
		144.0,
		0.35,
		0.65,
		anchorSet + "_reinforcement",
		true,
		true
	)
}

void function CampaignEnemyMultiplier_SpawnAuthoredGroundWave(
	string phase,
	string anchorSet,
	vector triggerOrigin,
	float triggerRadius,
	array<vector> origins,
	array<string> classnames,
	array<string> weapons,
	int maximumLive = MAX_LIVE_INTO_ABYSS_TRAVERSAL_EXTRAS,
	float spawnDelayMin = 0.65,
	float spawnDelayMax = 1.05
)
{
	// Arm before the surveyed corner/platform is visible. The stale-anchor guard
	// still rejects a wave if a checkpoint or rapid traversal has already carried
	// the player past it.
	float armingRadius = triggerRadius + 600.0
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( triggerOrigin, armingRadius, phase ) )
		return
	int effectiveMaximumLive = CampaignEnemyMultiplier_GetIntoAbyssLiveCap( phase, maximumLive )
	if ( !CampaignEnemyMultiplier_WaitForPhaseCapacityTimeout( phase, classnames.len(), effectiveMaximumLive ) )
		return
	array<string> safeWeapons = CampaignEnemyMultiplier_GetIntoAbyssSafeWeapons( weapons )
	float effectiveDelayMin = spawnDelayMin
	float effectiveDelayMax = spawnDelayMax
	if ( effectiveDelayMin > 0.55 )
		effectiveDelayMin = 0.55
	if ( effectiveDelayMax > 0.85 )
		effectiveDelayMax = 0.85
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		origins,
		classnames,
		safeWeapons,
		phase,
		<192, 192, 320>,
		false,
		112.0,
		effectiveDelayMin,
		effectiveDelayMax,
		anchorSet,
		true,
		true
	)

	if ( CampaignEnemyMultiplier_ShouldReinforceAuthoredWave( phase, anchorSet ) )
	{
		thread CampaignEnemyMultiplier_SpawnAuthoredFollowupWave(
			phase,
			anchorSet,
			origins,
			classnames,
			weapons,
			effectiveMaximumLive,
			RandomFloatRange( 2.0, 3.25 )
		)
	}
}

void function CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave(
	string phase,
	vector triggerOrigin,
	float triggerRadius,
	array<vector> origins,
	array<string> classnames,
	array<string> weapons,
	int maximumLive = MAX_LIVE_INTO_ABYSS_TRAVERSAL_EXTRAS,
	float minimumSeparation = 80.0,
	bool forceRoboticActors = false
)
{
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( triggerOrigin, triggerRadius, phase ) )
		return
	if ( !CampaignEnemyMultiplier_WaitForPhaseCapacityTimeout( phase, classnames.len(), maximumLive ) )
		return
	array<string> safeWeapons = CampaignEnemyMultiplier_GetIntoAbyssSafeWeapons( weapons )
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( origins, classnames, safeWeapons, phase, minimumSeparation, forceRoboticActors )
}

void function CampaignEnemyMultiplier_PostHelmetIntroduction()
{
	const string phase = "post_helmet_intro"

	// BuddyTitanFlyout is set immediately after the helmet gives control and the
	// weapon back. Battery-tracker completion is much later and caused this fight
	// to appear during the wall-run sequence or even during a death reload.
	FlagWait( "BuddyTitanFlyout" )
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) )
		return

	// The six new exact marks precede the original fifteen-enemy sequence.
	// Keep this in one controller so two producers cannot race the live cap.
	CampaignEnemyMultiplier_LatestHelmetMarks()
	if ( !CampaignEnemyMultiplier_WaitForPhaseCapacity( phase, 4, MAX_LIVE_POST_HELMET_EXTRAS ) )
		return
	// Fifteen original enemies, but never more than seven from this phase alive at
	// once. Each next wave is casualty-paced, so fast players get a rapid ramp and
	// slower players are not buried by a blind timer.
	array<string> wave1Classes = [ "npc_soldier", "npc_soldier", "npc_spectre", "npc_soldier" ]
	array<string> wave1Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] post-helmet wave 1 released; planned=4 live_cap=7" )
	CampaignEnemyMultiplier_SpawnGroundGroupAround(
		< -350, -430, 40>, wave1Classes, wave1Weapons, phase, 96, 440,
		"post_helmet_intro_wave1", true
	)

	array<string> wave2Classes = [ "npc_soldier", "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ]
	array<string> wave2Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	if ( CampaignEnemyMultiplier_WaitForPhaseCapacity( phase, wave2Classes.len(), MAX_LIVE_POST_HELMET_EXTRAS ) )
	{
		printt( "[CampaignEnemyMultiplier] post-helmet wave 2 released; planned=5 live_cap=7" )
		CampaignEnemyMultiplier_SpawnGroundGroupAround(
			<250, -1450, 70>, wave2Classes, wave2Weapons, phase, 160, 760,
			"post_helmet_intro_wave2", true
		)
	}

	array<string> wave3Classes = [ "npc_soldier", "npc_soldier", "npc_spectre", "npc_soldier", "npc_prowler", "npc_soldier" ]
	array<string> wave3Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "", "mp_weapon_hemlok" ]
	if ( CampaignEnemyMultiplier_WaitForPhaseCapacity( phase, wave3Classes.len(), MAX_LIVE_POST_HELMET_EXTRAS ) )
	{
		printt( "[CampaignEnemyMultiplier] post-helmet wave 3 released; planned=6 live_cap=7" )
		CampaignEnemyMultiplier_SpawnGroundGroupAround(
			< -1050, -2670, 75>, wave3Classes, wave3Weapons, phase, 96, 700,
			"post_helmet_intro_wave3", true
		)
	}

}

void function CampaignEnemyMultiplier_FirstWallrunCheckpointRecovery()
{
	FlagWait( "first_wallrun_completed" )

	// The vanilla checkpoint is attempted on the same frame as this flag. Any
	// surviving pre-wall-run attackers can make that silent save fail, producing
	// a long replay loop on death. Remove only this phase, then retry once after
	// the world has settled; later traversal enemies wait for this retry.
	CampaignEnemyMultiplier_DestroyPhase( "post_helmet_intro" )
	wait 0.75
	if ( !Flag( "battery2_combat" ) )
	{
		CheckPoint_Silent()
		printt( "[CampaignEnemyMultiplier] post-wallrun checkpoint retry requested after intro cleanup" )
	}
	file.firstWallrunCheckpointRecovered = true
}

void function CampaignEnemyMultiplier_Battery2PathPatrol()
{
	if ( GetCurrentStartPointIndex() < 7 )
		FlagWait( "BuddyTitanFlyout" )
	// 10632: prepare only this soldier before exposure. Combat still waits
	// for the original post-checkpoint entry slot.
	entity entryActor = CampaignEnemyMultiplier_PrewarmAuthoredGround( < -905.036, -2940.46, 60.0313>, "npc_soldier", "mp_weapon_rspn101", "battery2_path_patrol", <192, 192, 128>, true, 192.0 )
	bool entryWasCreated = IsValid( entryActor )
	thread CampaignEnemyMultiplier_AnnotatedLedgeSoldier()
	thread CampaignEnemyMultiplier_AnnotatedReserveSoldier()
	array<vector> finalLowPlatformBOrigins = [
		<938.991, -9724.16, 640.031>,
		<1292.3, -9518.52, 646.432>,
		<782.82, -9879.77, 650.551>,
		<934.511, -9790.13, 647.435>
	]
	array<string> finalLowPlatformBClasses = [ "npc_spectre", "npc_spectre", "npc_spectre", "npc_spectre" ]
	array<string> finalLowPlatformBWeapons = [ "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	thread CampaignEnemyMultiplier_FourRobotClearing( finalLowPlatformBOrigins, finalLowPlatformBClasses, finalLowPlatformBWeapons )
	// Coordinates are curated from successful LB+Down survey captures. Nav-valid
	// points become mobile pressure; player-only platforms become anchored
	// crossfire. Every successful spawn tap is preserved as one authored enemy;
	// only repeated blocked attempts are deduplicated.
	FlagWait( "first_wallrun_completed" )
	while ( !file.firstWallrunCheckpointRecovered && !Flag( "battery2_combat" ) )
		wait 0.10
	wait 0.50
	if ( Flag( "battery2_combat" ) )
		return

	// Release only the first ledge team here. The later ledges are held back
	// until the player approaches marker 198, so they cannot migrate into one pile.
	if ( entryWasCreated )
	{
		// A killed pre-created actor is consumed, never replaced.
		CampaignEnemyMultiplier_ReleaseHeldNPC( entryActor, "battery2_path_patrol" )
		wait RandomFloatRange( 0.35, 0.65 )
	}
	else
		CampaignEnemyMultiplier_SpawnPlacedGroundGroup( [ < -905.036, -2940.46, 60.0313> ], [ "npc_soldier" ], [ "mp_weapon_rspn101" ], "battery2_path_patrol", <192, 192, 128>, true )
	array<vector> wave1EntryOrigins = [ < -484, -2996, 304>, < -120.758, -3011.2, 108.404> ]
	array<string> wave1EntryClasses = [ "npc_soldier", "npc_soldier" ]
	array<string> wave1EntryWeapons = [ "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] traversal platform wave 1 entry released" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave1EntryOrigins, wave1EntryClasses, wave1EntryWeapons, "battery2_path_patrol", <192, 192, 128>, true )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -190, -3087, 112 >, 1150, "battery2_path_patrol" ) )
		return
	array<vector> wave1LedgeOrigins = [
		< -32, -3384, 134 >,
		<19.4065, -4194.47, 128.031>,
		<118.381, -4105.65, 132.71>,
		<52.229, -4470.94, 134.738>
	]
	array<string> wave1LedgeClasses = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_spectre" ]
	array<string> wave1LedgeWeapons = [ "mp_weapon_rspn101", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ]
	printt( "[CampaignEnemyMultiplier] curated marker 198/207 ledge contact released (captures 657/659/493)" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave1LedgeOrigins, wave1LedgeClasses, wave1LedgeWeapons, "battery2_path_patrol", <96, 96, 96>, false, 112.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -71, -4075, 128 >, 1250, "battery2_path_patrol" ) )
		return
	// Captures 680/682/683 were three separate successful taps in the same
	// clearing. Release all three as a short reinforcement sequence; occupied
	// authored points fan out locally instead of collapsing into one spawn.
	array<vector> wave1CloseReinforcementOrigins = [
		<50.5314, -4182.97, 128.031>,
		<31.37, -4186.46, 128.031>,
		<63.2827, -4228.56, 128.031>
	]
	array<string> wave1CloseReinforcementClasses = [ "npc_soldier", "npc_soldier", "npc_soldier" ]
	array<string> wave1CloseReinforcementWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] close-clearing reinforcement released (captures 680/682/683)" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave1CloseReinforcementOrigins, wave1CloseReinforcementClasses, wave1CloseReinforcementWeapons, "battery2_path_patrol", <128, 128, 128>, false, 112.0, 1.35, 2.10 )

	array<vector> wave2EntryOrigins = [
		<421.44, -4488.64, -227.928>,
		<639.236, -4864.68, -244.499>,
		<586.896, -4520.21, -231.893>,
		<349.372, -4011.31, -213.824>
	]
	array<string> wave2EntryClasses = [ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ]
	array<string> wave2EntryWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] curated lower-ravine engagement released (captures 665/667/668/669)" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave2EntryOrigins, wave2EntryClasses, wave2EntryWeapons, "battery2_path_patrol", <96, 96, 96> )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( <381, -5105, 204>, 1000, "battery2_path_patrol" ) )
		return
	// 10644 and 11283 moved two individual soldiers earlier. Retain both
	// original stagger slots so the four unrelated reserves do not release early.
	wait RandomFloatRange( 1.00, 1.60 )
	wait RandomFloatRange( 1.00, 1.60 )
	array<vector> wave2ReserveOrigins = [ <712.285, -5991.76, 252.363>, <417.191, -6317.96, 299.883>, <451.608, -6327.82, 301.93>, <303.989, -6373.96, 323.089> ]
	array<string> wave2ReserveClasses = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_soldier" ]
	array<string> wave2ReserveWeapons = [ "mp_weapon_rspn101", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] curated traversal reserve released; marked rock-side spectre removed" )
	// 23497: M34 was already on the upper rock at birth. Keep this reserve
	// on its own floor and decline occupied seats instead of rolling a new ledge.
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave2ReserveOrigins, wave2ReserveClasses, wave2ReserveWeapons, "battery2_path_patrol", <96, 96, 48>, false, 160.0, 1.00, 1.60,
		"battery2_reserve", false, true, -1, true, false )

	// Do not let the next patrol merge into the reserve at the narrow rock route.
	// The latest playtest showed both groups converging there before the player
	// could break up the first formation.
	wait 5.0

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( <220, -6040, 330>, 1000, "battery2_path_patrol" ) )
		return
	// The former five-person advance is intentionally gone. Even with dynamic
	// pressure disabled, human-nav fallback still reduced it to the same ledge.
	// Later shelf and platform contacts preserve the route's density without the
	// recurring stacked pair.
	printt( "[CampaignEnemyMultiplier] skipped retired traversal advance ledge cluster" )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -170, -6820, 535>, 1050, "battery2_path_patrol" ) )
		return
	array<vector> shipViewPlatformOrigins = [ <1492.45, -8000.6, 640.031>, <1478.22, -8116.69, 654.367>, <1528.47, -8033.44, 640.031>, <828.298, -7886.44, 618.932>, <967.115, -7813.23, 638.714> ]
	array<string> shipViewPlatformClasses = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_soldier", "npc_spectre" ]
	array<string> shipViewPlatformWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ]
	printt( "[CampaignEnemyMultiplier] curated ship-view platform team released (captures 707/709/712/854/856; sinking 858 excluded)" )
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( shipViewPlatformOrigins, shipViewPlatformClasses, shipViewPlatformWeapons, "battery2_path_patrol", 40.0 )

	// The same four clearing robots now have their own earlier, retryable gate.
}

void function CampaignEnemyMultiplier_FourRobotClearing( array<vector> origins, array<string> classnames, array<string> weapons )
{
	string phase = "battery2_path_patrol"
	while ( !file.firstWallrunCheckpointRecovered && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.10
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( <1450, -9000, 640>, 1800, phase ) )
		return
	array<bool> completed
	foreach ( vector origin in origins )
		completed.append( false )
	int remaining = origins.len()
	// 11004: the old one-shot gate ran with the player within 600 units of
	// all four seats and consumed four rejected attempts. Keep each seat pending.
	while ( remaining > 0 && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( false || player.IsTitan() || player.IsWeaponDisabled() )
		{
			wait 0.5
			continue
		}
		for ( int index = 0; index < origins.len(); index++ )
		{
			if ( completed[index] || CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
				continue
			if ( !IsValid( player ) || !IsAlive( player ) )
				return
			if ( false || player.IsWeaponDisabled() )
				break
			if ( DistanceSqr( player.GetOrigin(), origins[index] ) > 2200.0 * 2200.0 )
				continue
			int spawned = CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( [origins[index]], [classnames[index]], [weapons[index]], phase, 40.0 )
			if ( spawned > 0 )
			{
				completed[index] = true
				remaining--
			}
		}
		if ( remaining > 0 )
			wait 0.5
	}
	printt( "[CampaignMarks] four-robot clearing finished", origins.len() - remaining, "unplaced", remaining )
}

void function CampaignEnemyMultiplier_AnnotatedReserveSoldier()
{
	string phase = "battery2_path_patrol"
	while ( !file.firstWallrunCheckpointRecovered && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.10
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -71, -4075, 128>, 1250, phase ) )
		return

	// 11283: this R-201 soldier, not the earlier 10644 Hemlok soldier.
	// Use his actual nav position logged at 19:16:43 on September 8, without
	// random nearby fallback. This is where his old requested seat resolved.
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		// The recorded approach reached y=-4304 immediately before wallrunning.
		// Never turn a blocked early placement into another late visible spawn.
		if ( player.GetOrigin().y <= -4300 )
			return
		if ( !false && !player.IsTitan() && !player.IsWeaponDisabled() )
		{
			int spawned = CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
				[ <303.191, -5183.61, 217.198> ], [ "npc_soldier" ], [ "mp_weapon_rspn101" ],
				phase, <96, 96, 96>, false, 160.0, 1.00, 1.60, "", false, true, -1, true, false
			)
			if ( spawned > 0 )
			{
				printt( "[CampaignNotes] note 11283 soldier placed before wallrun" )
				return
			}
		}
		wait 0.25
	}
}

void function CampaignEnemyMultiplier_AnnotatedLedgeSoldier()
{
	while ( !file.firstWallrunCheckpointRecovered && !Flag( "battery2_combat" ) )
		wait 0.10
	if ( Flag( "battery2_combat" ) )
		return

	// 10644: this one soldier was logged at this seat two seconds before the
	// annotation. Bring only him forward to the preceding approach gate.
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -71, -4075, 128>, 1250, "battery2_path_patrol" ) )
		return
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		[ <251.167, -4966.95, 201.5> ], [ "npc_soldier" ], [ "mp_weapon_hemlok" ],
		"battery2_path_patrol", <96, 96, 96>, false, 160.0, 1.00, 1.60
	)

}

void function CampaignEnemyMultiplier_CanyonSurveyReinforcement()
{
	FlagWait( "battery2_combat" )
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -800, -8500, 1000>, 1800, "canyon_left" ) )
		return

	// Note 12600: surviving waterfall guards must exist before the player passes.
	// These finite seats bypass the casualty-paced slot wait, not the global cap.
	CampaignEnemyMultiplier_SpawnCanyonAnchoredCapture( <389.986, -9400.71, 1124.68>, "npc_soldier", "mp_weapon_hemlok", "canyon_left", false, false )
	// Note 12601: removed the middle waterfall seat, embedded in the rock.
	CampaignEnemyMultiplier_SpawnCanyonAnchoredCapture( <238.682, -9804.98, 1178.12>, "npc_spectre", "mp_weapon_hemlok_smg", "canyon_left", false, false )

	// Other surviving survey seats retain their casualty-paced pressure slots.
	printt( "[CampaignEnemyMultiplier] left canyon surveyed reinforcement stream armed (captures 743/885-921)" )
	// Note 12602: removed the mobile rifleman that paths through the wallrun rock.
	CampaignEnemyMultiplier_SpawnCanyonAnchoredCapture( < -326.755, -9831.94, 774.265>, "npc_soldier", "mp_weapon_hemlok", "canyon_left" )
	// Note 12599: removed the two source seats identified as M5/M6 in that run.
	// Both sank and were teleported roughly 380 units up beside the wallrun.
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -759.704, -9309.73, 1204.87>, "npc_soldier", "mp_weapon_hemlok", "canyon_left" )
	// Removed after the latest marker/log pair confirmed this player-only ledge
	// has no usable human hull surface. The NPC visibly fell through before the
	// platform safety monitor could discard it.
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -1059.52, -8811.81, 1200.03>, "npc_soldier", "mp_weapon_rspn101", "canyon_left" )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -1154.1, -8559.25, 1200.03>, "npc_spectre", "mp_weapon_hemlok_smg", "canyon_left" )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -1586.73, -8436.51, 1200.03>, "npc_soldier", "mp_weapon_hemlok", "canyon_left" )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -1864.01, -8950.18, 1234.12>, "npc_soldier", "mp_weapon_rspn101", "canyon_left" )
	// 10686: only the two log-matched rock-face fallback seats stay removed.
	// Original actors retain their classes, weapons and casualty-paced slots.
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -2304.59,-9532.58,1008.03>, "npc_soldier", "mp_weapon_rspn101", "canyon_left", false, true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -1949.67,-9448.3,1008.03>, "npc_soldier", "mp_weapon_rspn101", "canyon_left", false, true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -2161.99,-9279.45,1015.37>, "npc_soldier", "mp_weapon_rspn101", "canyon_left", false, true )
	CampaignEnemyMultiplier_SpawnCanyonAnchoredCapture( < -2767.46,-9004.02,880.031>, "npc_spectre", "mp_weapon_rspn101", "canyon_left", false )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -2725.33,-8712.33,880.031>, "npc_soldier", "mp_weapon_rspn101", "canyon_left", false, true )
	// 10713 remains cancelled by 10714.
}

void function CampaignEnemyMultiplier_CanyonSurveyRightReinforcement()
{
	FlagWait( "battery2_combat" )
	// 10728 changes creation time only for these three destination guards.
	array<vector> destinationOrigins = [ < -5225.27,-9984.73,1104.03>, < -5499.31,-10445.7,1104.03>, < -5636.02,-10151.5,1104.03> ]
	array<string> destinationClasses = [ "npc_spectre", "npc_soldier", "npc_soldier" ]
	array<string> destinationWeapons = [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	array<entity> destinationActors
	array<bool> destinationCreated
	for ( int index = 0; index < destinationOrigins.len(); index++ )
	{
		entity npc = CampaignEnemyMultiplier_PrewarmAuthoredGround( destinationOrigins[index], destinationClasses[index], destinationWeapons[index], "canyon_right", <192, 192, 256>, false, 112.0 )
		destinationActors.append( npc )
		destinationCreated.append( IsValid( npc ) )
	}
	FlagWait( "battery2_combat_ravine_crossed" )
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -2800, -9100, 950>, 1900, "canyon_right" ) )
		return

	// 10709/10716: six rear-origin slots enter from existing higher-side seats.
	// Preserve all eleven upper-wave actors and stop refills after landing.
	printt( "[CampaignEnemyMultiplier] right canyon surveyed reinforcement stream armed (captures 930-955)" )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -3984.27, -10438.8, 1200.03>, "npc_soldier", "mp_weapon_rspn101", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -4248.43, -10352.3, 1200.03>, "npc_soldier", "mp_weapon_hemlok", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -4096.01, -10686, 1235.79>, "npc_spectre", "mp_weapon_hemlok_smg", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -3839.65, -10636.3, 1214.42>, "npc_soldier", "mp_weapon_rspn101", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -4772.72, -10697, 1278.35>, "npc_soldier", "mp_weapon_hemlok", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -3984.27, -10438.8, 1200.03>, "npc_spectre", "mp_weapon_hemlok_smg", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -3984.27, -10438.8, 1200.03>, "npc_soldier", "mp_weapon_rspn101", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -4248.43, -10352.3, 1200.03>, "npc_soldier", "mp_weapon_hemlok", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -4096.01, -10686, 1235.79>, "npc_spectre", "mp_weapon_hemlok_smg", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -3839.65, -10636.3, 1214.42>, "npc_soldier", "mp_weapon_rspn101", "canyon_right", true )
	CampaignEnemyMultiplier_SpawnCanyonGroundCapture( < -4772.72, -10697, 1278.35>, "npc_soldier", "mp_weapon_hemlok", "canyon_right", true )
	for ( int index = 0; index < destinationOrigins.len(); index++ )
	{
		// A killed prepared guard consumes its slot; no replacement.
		if ( destinationCreated[index] )
			CampaignEnemyMultiplier_ReleaseCanyonPrewarmed( destinationActors[index], "canyon_right" )
		else
			CampaignEnemyMultiplier_SpawnCanyonGroundCapture( destinationOrigins[index], destinationClasses[index], destinationWeapons[index], "canyon_right" )
	}
}

bool function CampaignEnemyMultiplier_WaitForCanyonPressureSlot( string phase, string stopFlag = "" )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && ( stopFlag == "" || !Flag( stopFlag ) ) )
	{
		if ( CampaignEnemyMultiplier_GetLiveCanyonPressureCount() < MAX_LIVE_CANYON_PRESSURE_EXTRAS )
			return true
		wait 0.75
	}
	return false
}

void function CampaignEnemyMultiplier_SpawnCanyonGroundCapture( vector origin, string classname, string weapon, string phase, bool stopAfterZiplineLanding = false, bool exactSurveySeat = false )
{
	string stopFlag = stopAfterZiplineLanding ? "battery2_combat_zipline_landing" : ""
	if ( !CampaignEnemyMultiplier_WaitForCanyonPressureSlot( phase, stopFlag ) )
		return
	array<vector> origins = [ origin ]
	array<string> classes = [ classname ]
	array<string> weapons = [ weapon ]
	vector clampExtents = exactSurveySeat ? <96, 96, 96> : <192, 192, 256>
	float minimumSeparation = exactSurveySeat ? 80.0 : 112.0
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( origins, classes, weapons, phase, clampExtents, false, minimumSeparation, 0.35, 0.65, "", false, true, -1, true, !exactSurveySeat )
	wait 0.75
}

void function CampaignEnemyMultiplier_SpawnCanyonAnchoredCapture( vector origin, string classname, string weapon, string phase, bool allowNavFallback = true, bool waitForPressureSlot = true )
{
	if ( waitForPressureSlot && !CampaignEnemyMultiplier_WaitForCanyonPressureSlot( phase ) )
		return
	array<vector> origins = [ origin ]
	array<string> classes = [ classname ]
	array<string> weapons = [ weapon ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( origins, classes, weapons, phase, 64.0, false, allowNavFallback )
	wait 0.75
}

bool function CampaignEnemyMultiplier_WaitUntilPlayerNear( vector origin, float radius, string phase )
{
	float radiusSqr = radius * radius
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			if ( DistanceSqr( players[0].GetOrigin(), origin ) <= radiusSqr )
				return true
		}
		wait 0.25
	}
	return false
}

// Timeshift's two copies of the facility are 11,520 units apart. Route triggers
// therefore use XY only: a marker in either timeline must arm at the same place
// in the player's route without requiring a particular shift state.
bool function CampaignEnemyMultiplier_WaitUntilPlayerNear2D( vector origin, float radius, string phase )
{
	float radiusSqr = radius * radius
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			if ( Distance2DSqr( players[0].GetOrigin(), origin ) <= radiusSqr )
				return true
		}
		wait 0.25
	}
	return false
}

void function CampaignEnemyMultiplier_Battery2SniperGroundPressure()
{
	FlagWait( "battery2_combat_sniper_attack" )
	wait 0.75
	if ( Flag( "battery2ship_enter" ) )
		return

	array<vector> firstOrigins = [
		< -7608, -7254, 966 >,
		< -8069, -7850, 878 >,
		< -7776, -7298, 1054 >
	]
	array<string> firstClasses = [ "npc_soldier", "npc_spectre", "npc_prowler" ]
	array<string> firstWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "" ]
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( firstOrigins, firstClasses, firstWeapons, "sniper_ground_pressure", <128, 128, 128> )

	wait 5.0
	if ( Flag( "battery2ship_enter" ) )
		return
	array<vector> secondOrigins = [
		< -7469, -7241, 877 >,
		< -7303, -6963, 878 >,
		< -5480.01, -6365.96, 791.35>,
		< -5373.89, -6119.59, 1137.01>
	]
	array<string> secondClasses = [ "npc_soldier", "npc_prowler", "npc_soldier", "npc_spectre" ]
	array<string> secondWeapons = [ "mp_weapon_hemlok", "", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( secondOrigins, secondClasses, secondWeapons, "sniper_ground_pressure", <128, 128, 128> )

	// 10774 identified this exact lifted shelf actor. Remove that slot only.
	printt( "[CampaignEnemyMultiplier] sniper ridge kept vanilla; mixed ground pressure includes captures 1001/1002/1008" )
}

void function CampaignEnemyMultiplier_Battery2ShipPatrol()
{
	// The vanilla battery2ship_enter flag fires after the player has already
	// crossed much of this route. Use surveyed route positions so each patrol is
	// waiting ahead of the player instead of appearing behind or face-to-face.
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -5258, -5991, 1156 >, 850, "battery2_ship_patrol" ) )
		return
	if ( Flag( "battery2_acquired" ) )
		return

	array<vector> approachOrigins = [ < -5213.74, -5516.21, 1095.54> ]
	array<string> approachClasses = [ "npc_soldier" ]
	array<string> approachWeapons = [ "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] Battery 2 ship approach marker released (capture 1015)" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( approachOrigins, approachClasses, approachWeapons, "battery2_ship_patrol", <192, 192, 256>, false, 112.0 )

	array<vector> entryOrigins = [
		< -5906, -4496, 1321 >,
		< -5718, -4221, 1357 >
	]
	array<string> entryClasses = [ "npc_soldier", "npc_soldier" ]
	array<string> entryWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	printt( "[CampaignEnemyMultiplier] Battery 2 ship entry patrol released from surveyed route trigger" )
	CampaignEnemyMultiplier_SpawnPlacedSurfaceGroup( entryOrigins, entryClasses, entryWeapons, "battery2_ship_patrol" )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -5906, -4496, 1321 >, 900, "battery2_ship_patrol" ) )
		return
	array<vector> midOrigins = [
		< -5374, -3516, 1433 >,
		< -4877, -3132, 1726 >,
		< -4974, -2523, 2080 >
	]
	array<string> midClasses = [ "npc_soldier", "npc_soldier", "npc_spectre" ]
	array<string> midWeapons = [ "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnPlacedSurfaceGroup( midOrigins, midClasses, midWeapons, "battery2_ship_patrol" )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -5374, -3516, 1433 >, 900, "battery2_ship_patrol" ) )
		return
	array<vector> upperOrigins = [
		< -5206, -3017, 2278 >,
		< -4830, -3438, 2143 >
	]
	array<string> upperClasses = [ "npc_soldier", "npc_soldier" ]
	array<string> upperWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	// 11087/11089: keep the upper soldier. Face the marked player approach
	// (-5272.99,-3001.22) from his (-5206,-3017) seat, rather than random yaw.
	// Only index 0 gets an authored facing; the other soldier is unchanged.
	CampaignEnemyMultiplier_SpawnPlacedSurfaceGroup( upperOrigins, upperClasses, upperWeapons, "battery2_ship_patrol", [ <0, 166.745, 0> ] )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -4974, -2523, 2080 >, 900, "battery2_ship_patrol" ) )
		return
	// The final retained Spectre also settled into the battery-side ledge. Marker
	// 2756 relocates that same contact onto the user's selected shelf rather than
	// reducing the ship encounter by another enemy.
	array<vector> exitOrigins = [ < -4348.89, -3416.34, 2021.96 > ]
	array<string> exitClasses = [ "npc_spectre" ]
	array<string> exitWeapons = [ "mp_weapon_hemlok_smg" ]
	// Monitor settling at the replacement as well: if the art still lacks NPC
	// support, fail closed instead of leaving another half-embedded shooter.
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( exitOrigins, exitClasses, exitWeapons, "battery2_ship_patrol", 96.0 )
}

void function CampaignEnemyMultiplier_Battery2ReturnMixedAmbush()
{
	FlagWait( "battery2_acquired" )
	wait 2.0
	if ( Flag( "battery2_crossed_river" ) )
		return

	// One aerial support unit remains for variety; ground enemies carry the event.
	entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC(
		"npc_drone",
		TEAM_IMC,
		< -4971.55, -2929.4, 1827.82 >,
		<0, 81.0789, 0>,
		"",
		"npc_drone_beam",
		"",
		"battery2_return_mixed"
	)
	if ( IsValid( drone ) )
		CampaignEnemyMultiplier_RecordExtra( drone, "battery2_return_mixed" )

	array<vector> origins = [
		< -2776.97, -1018.37, 105.99 >,
		< -2654.71, -1270.64, 113.82 >,
		< -3541.59, -1226.02, 155.15 >,
		< -3445.59, -1162.02, 155.15 >,
		< -3290, -1360, 150 >,
		< -3000, -1000, 125 >
	]
	array<string> classes = [
		"npc_soldier", "npc_soldier", "npc_soldier", "npc_soldier",
		"npc_spectre", "npc_spectre"
	]
	array<string> weapons = [
		"mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok",
		"mp_weapon_rspn101", "mp_weapon_hemlok_smg"
	]
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( origins, classes, weapons, "battery2_return_mixed" )
	printt( "[CampaignEnemyMultiplier] Battery 2 return composition: 1 drone, 4 grunts, 2 spectres, plus vanilla prowlers" )
}

int function CampaignEnemyMultiplier_GetLiveBattery3PathExtraCount()
{
	int liveCount = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) )
			continue
		if ( npc.GetScriptName() == "campaign_enemy_multiplier_battery3_path_patrol" )
			liveCount++
	}
	return liveCount
}

bool function CampaignEnemyMultiplier_WaitForBattery3PathWaveSlot( int incomingCount, string waveName )
{
	// The cap is local to this one encounter. Preserve a chaotic live force while
	// reserving enough room for the next directional group.
	int allowedSurvivors = MAX_LIVE_BATTERY3_PATH_EXTRAS - incomingCount
	if ( allowedSurvivors < 0 )
		allowedSurvivors = 0

	int lastLiveCount = CampaignEnemyMultiplier_GetLiveBattery3PathExtraCount()
	float deadline = Time() + BATTERY3_PATH_WAVE_WAIT_TIMEOUT
	float minimumWaveGap = BATTERY3_PATH_LATER_WAVE_GAP
	if ( waveName == "cross-flank" )
		minimumWaveGap = BATTERY3_PATH_OPENING_WAVE_GAP
	float earliestReleaseTime = Time() + minimumWaveGap
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( "battery3_path_patrol" ) )
	{
		int liveCount = CampaignEnemyMultiplier_GetLiveBattery3PathExtraCount()
		if ( Time() >= earliestReleaseTime && liveCount <= allowedSurvivors )
		{
			printt( "[CampaignEnemyMultiplier] Battery 3 wave slot open", waveName, "survivors", liveCount, "incoming", incomingCount )
			return true
		}
		if ( liveCount < lastLiveCount )
		{
			// Active combat is making progress, so give the player another full
			// interval. The timeout detects a stalled group, not a slower player.
			lastLiveCount = liveCount
			deadline = Time() + BATTERY3_PATH_WAVE_WAIT_TIMEOUT
		}
		if ( Time() >= deadline )
		{
			// A hidden or unreachable survivor must never make the director pile a
			// fresh wave on top. Stop this optional sequence and leave vanilla flow.
			printt( "[CampaignEnemyMultiplier] Battery 3 wave sequence stopped after casualty timeout", waveName, "live", liveCount )
			return false
		}
		wait 0.50
	}
	return false
}

bool function CampaignEnemyMultiplier_WaitForBattery3PathCleanupWave()
{
	int lastLiveCount = CampaignEnemyMultiplier_GetLiveBattery3PathExtraCount()
	float deadline = Time() + BATTERY3_PATH_WAVE_WAIT_TIMEOUT
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( "battery3_path_patrol" ) )
	{
		int liveCount = CampaignEnemyMultiplier_GetLiveBattery3PathExtraCount()
		if ( liveCount <= BATTERY3_PATH_CLEANUP_WAVE_SURVIVORS )
		{
			printt( "[CampaignEnemyMultiplier] Battery 3 cleanup wave armed; survivors", liveCount )
			return true
		}
		if ( liveCount < lastLiveCount )
		{
			lastLiveCount = liveCount
			deadline = Time() + BATTERY3_PATH_WAVE_WAIT_TIMEOUT
		}
		if ( Time() >= deadline )
		{
			printt( "[CampaignEnemyMultiplier] Battery 3 cleanup wave cancelled after casualty timeout; live", liveCount )
			return false
		}
		wait 0.50
	}
	return false
}

void function CampaignEnemyMultiplier_Battery3PathPatrols()
{
	FlagWait( "scavengers_dead" )
	wait 1.5
	if ( Flag( "battery3_combat_start" ) )
		return

	// Distribute the main eighteen-extra force across five map directions. Give
	// the second group a longer opening gap, then tighten the later cadence while
	// retaining the twelve-extra live budget so the fight keeps building.
	array<vector> wave1Origins = [
		< -1364.22, -1429.96, -44.4437>,
		< -1216.01, -1325.96, 5.87549>,
		< -1112.01, -1253.96, 35.5226>
	]
	array<string> wave1Classes = [ "npc_spectre", "npc_soldier", "npc_soldier" ]
	array<string> wave1Weapons = [ "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	printt( "[CampaignEnemyMultiplier] Battery 3 directional wave 1 southwest released (captures 1052/1051/1048)" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave1Origins, wave1Classes, wave1Weapons, "battery3_path_patrol", <256, 256, 320>, false, 96.0, 1.70, 2.40 )

	if ( !CampaignEnemyMultiplier_WaitForBattery3PathWaveSlot( 4, "cross-flank" ) )
		return
	array<vector> wave2Origins = [
		< -995.434, -1343.47, 23.2397>,
		< -662.292, -1187.21, 38.2599>,
		< -1325.78, -1124.27, 49.9069>,
		< -77.2019, -1218.88, 120.945>
	]
	array<string> wave2Classes = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_soldier" ]
	array<string> wave2Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	printt( "[CampaignEnemyMultiplier] Battery 3 directional wave 2 cross-flank released; former shelf survivor uses nav fallback" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave2Origins, wave2Classes, wave2Weapons, "battery3_path_patrol", <384, 384, 320>, false, 96.0, 0.90, 1.30 )

	if ( !CampaignEnemyMultiplier_WaitForBattery3PathWaveSlot( 4, "stream-approach" ) )
		return
	array<string> wave3Classes = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_spectre" ]
	array<string> wave3Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	printt( "[CampaignEnemyMultiplier] Battery 3 directional wave 3 stream approach released (markers 438/440)" )
	CampaignEnemyMultiplier_SpawnGroundGroupAround( < -52, -1383, 97 >, wave3Classes, wave3Weapons, "battery3_path_patrol", 192, 560 )

	if ( !CampaignEnemyMultiplier_WaitForBattery3PathWaveSlot( 3, "middle-crossing" ) )
		return
	array<vector> wave4Origins = [
		< -93.5201, -558.702, 34.7461 >,
		< -474.195, -705.924, 52.3826 >,
		<176.648, -800.382, 112.978>
	]
	array<string> wave4Classes = [ "npc_soldier", "npc_soldier", "npc_spectre" ]
	array<string> wave4Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ]
	printt( "[CampaignEnemyMultiplier] Battery 3 directional wave 4 middle crossing released" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave4Origins, wave4Classes, wave4Weapons, "battery3_path_patrol", <320, 320, 320>, false, 96.0, 0.90, 1.30 )

	if ( !CampaignEnemyMultiplier_WaitForBattery3PathWaveSlot( 4, "north-forward" ) )
		return
	array<vector> wave5Origins = [
		<537.843, -644.166, 111.473>,
		<620.559, -449.002, 121.81>,
		< -529.953, -142.559, 36.1917>,
		< -137.196, -249.641, 25.8903 >
	]
	array<string> wave5Classes = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_spectre" ]
	array<string> wave5Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	printt( "[CampaignEnemyMultiplier] Battery 3 directional wave 5 north/forward released" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave5Origins, wave5Classes, wave5Weapons, "battery3_path_patrol", <320, 320, 320>, false, 96.0, 0.90, 1.30 )

	// Before the tail falls completely quiet, finish with four ordinary grunts
	// arriving from separated, already-tested sides of the arena. Four remaining
	// extras plus four arrivals sustains frenzy without recreating the opening pile.
	if ( !CampaignEnemyMultiplier_WaitForBattery3PathCleanupWave() )
		return
	array<vector> wave6Origins = [
		< -1216.01, -1325.96, 5.87549>,
		<620.559, -449.002, 121.81>,
		< -995.434, -1343.47, 23.2397>,
		<176.648, -800.382, 112.978>
	]
	array<string> wave6Classes = [ "npc_soldier", "npc_soldier", "npc_soldier", "npc_soldier" ]
	array<string> wave6Weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	printt( "[CampaignEnemyMultiplier] Battery 3 final four-grunt cleanup wave released" )
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup( wave6Origins, wave6Classes, wave6Weapons, "battery3_path_patrol", <384, 384, 320>, false, 112.0, 1.10, 1.70 )
}

void function CampaignEnemyMultiplier_Battery3TraversalFill()
{
	// Fresh marks must not delay the original traversal controller.
	thread CampaignEnemyMultiplier_Battery3LatestMarks()
	// This route used to contain one drone and three reliable infantry across
	// roughly seventy-five seconds of traversal. Stage small contacts ahead of
	// the player on the newly surveyed collision surfaces, then grow into a mixed
	// ground fight. Each stage is far enough ahead to be waiting around the next
	// turn instead of visibly appearing beside the player.
	// Marker 2804 landed on the same point already occupied by the native platform
	// guard, so the authored copy was correctly rejected. Arm before the last wall
	// run and use capture 3001's clear grounded position on the same platform.
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -2500, 1400, 100>, 650, "battery3_path" ) )
		return
	array<vector> firstPlatformOrigins = [ < -2994.41, -6.75733, 280.015> ]
	array<string> firstPlatformClasses = [ "npc_soldier" ]
	array<string> firstPlatformWeapons = [ "mp_weapon_rspn101" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( firstPlatformOrigins, firstPlatformClasses, firstPlatformWeapons, "battery3_path", 96.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -3550, -220, 330>, 900, "battery3_path" ) )
		return
	array<vector> middlePlatformOrigins = [
		< -5461.26, 41.7898, 351.659>,
		< -5641.34, 228.972, 331.976>
	]
	array<string> middlePlatformClasses = [ "npc_soldier", "npc_spectre" ]
	array<string> middlePlatformWeapons = [ "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( middlePlatformOrigins, middlePlatformClasses, middlePlatformWeapons, "battery3_path", 112.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -4950, 40, 360>, 950, "battery3_path" ) )
		return
	CampaignEnemyMultiplier_SpawnTraversalDrone( < -6400, 900, 760>, "battery3_path" )
	array<vector> farPlatformOrigins = [ < -7044.75, 1151.78, 362.747> ]
	array<string> farPlatformClasses = [ "npc_soldier" ]
	array<string> farPlatformWeapons = [ "mp_weapon_rspn101" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( farPlatformOrigins, farPlatformClasses, farPlatformWeapons, "battery3_path", 96.0 )
	printt( "[CampaignEnemyMultiplier] Battery 3 traversal middle pressure released; two infantry plus one drone" )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -6772.46, 1263.33, 311.759>, 950, "battery3_path" ) )
		return
	array<vector> greenShelfOrigins = [
		< -8419.02, 2476.13, 575.381>,
		< -8744.53, 3014.13, 589.919>,
		< -8695.84, 3026.41, 589.081>,
		< -8180.00, 2650.00, 575.381>
	]
	array<string> greenShelfClasses = [ "npc_soldier", "npc_soldier", "npc_spectre", "npc_prowler" ]
	array<string> greenShelfWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "" ]
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		greenShelfOrigins,
		greenShelfClasses,
		greenShelfWeapons,
		"battery3_path",
		<192, 192, 224>,
		false,
		128.0,
		0.70,
		1.10
	)
	printt( "[CampaignEnemyMultiplier] Battery 3 green-shelf mixed contact released; planned=4" )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -8688.56, 2936.17, 576.031>, 800, "battery3_path" ) )
		return
	array<vector> upperShelfOrigins = [ < -9748.44, 7048.86, 896.818> ]
	array<string> upperShelfClasses = [ "npc_spectre" ]
	array<string> upperShelfWeapons = [ "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( upperShelfOrigins, upperShelfClasses, upperShelfWeapons, "battery3_path", 96.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -9550, 6300, 940>, 950, "battery3_path" ) )
		return
	array<vector> finalShelfOrigins = [
		< -7404.78, 7936.52, 840.279>,
		< -7282.28, 7849.98, 841.755>
	]
	array<string> finalShelfClasses = [ "npc_soldier", "npc_soldier" ]
	array<string> finalShelfWeapons = [ "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( finalShelfOrigins, finalShelfClasses, finalShelfWeapons, "battery3_path", 96.0 )
	printt( "[CampaignEnemyMultiplier] Battery 3 traversal fill complete; planned=12 across six staged contacts" )
}

void function CampaignEnemyMultiplier_Battery3LatestMarks()
{
	FlagWait( "scavengers_dead" )
	// Cancelled 10832/10849/10852 remain excluded.
	CampaignEnemyMultiplier_LatestMarkBatch( "battery3_path", [ < -3128.5,-83.3392,288.031>, < -3028.51,-108.034,275.408>, < -2995.41,120.083,192.031> ], "10843_10844_10846", 14, true )
}

void function CampaignEnemyMultiplier_Battery3ShipPatrol()
{
	FlagWait( "forward_ship_entrance" )
	if ( Flag( "battery3_acquired" ) )
		return

	// Treat the ship as an encounter route instead of a mostly empty connector.
	// Four small groups are placed before their respective corners; no group is
	// large enough to form a doorway pile, and no additional drones are used.
	array<vector> entryOrigins = [
		< -4349.69, 2666.12, 1560.41>,
		// Marker 2875 was occupied by a native hull in the latest runtime. Use the
		// player's clear grounded route position from capture 3048 instead.
		< -4353.36, 2421.37, 1151.29>
	]
	array<string> entryClasses = [ "npc_soldier", "npc_spectre" ]
	array<string> entryWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( entryOrigins, entryClasses, entryWeapons, "battery3_ship_patrol", 112.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -4330.81, 2420.06, 1524.51>, 650, "battery3_ship_patrol" ) )
		return
	array<vector> corridorOrigins = [
		< -4129.34, 2885.94, 1794.52>,
		< -4164.36, 3174.40, 1829.62>,
		< -3829.68, 3848.20, 1816.27>,
		< -3696.22, 3270.48, 1729.39>
	]
	array<string> corridorClasses = [ "npc_spectre", "npc_soldier", "npc_soldier", "npc_soldier" ]
	array<string> corridorWeapons = [ "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( corridorOrigins, corridorClasses, corridorWeapons, "battery3_ship_patrol", 112.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -4129.34, 2885.94, 1794.52>, 700, "battery3_ship_patrol" ) )
		return
	// Marker 3060 confirmed the soldier at the first upper anchor was perched on
	// the unwanted ledge. Remove that authored contact; retain the proven Spectre.
	array<vector> upperOrigins = [ < -3342.09, 3801.87, 2257.11> ]
	array<string> upperClasses = [ "npc_spectre" ]
	array<string> upperWeapons = [ "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( upperOrigins, upperClasses, upperWeapons, "battery3_ship_patrol", 112.0 )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -3342.09, 3801.87, 2257.11>, 650, "battery3_ship_patrol" ) )
		return
	array<vector> batteryRoomOrigins = [
		< -3723.01, 4245.16, 2358.93>
	]
	// 11287: remove the elevated battery-room Spectre at former marker 2899.
	// Blank captures 11288/11289 are the same location, not extra removals.
	array<string> batteryRoomClasses = [ "npc_soldier" ]
	array<string> batteryRoomWeapons = [ "mp_weapon_rspn101" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( batteryRoomOrigins, batteryRoomClasses, batteryRoomWeapons, "battery3_ship_patrol", 112.0 )
	printt( "[CampaignEnemyMultiplier] Battery 3 ship staged patrol complete; planned=8 across four route groups" )
}

void function CampaignEnemyMultiplier_Battery3ReturnPatrol()
{
	FlagWait( "battery3_acquired" )
	if ( Flag( "pilot_link_approach" ) )
		return

	// Put infantry on the ship exit while they still have proven collision, keep
	// only one drone in the no-nav descent, then build two separated ground waves
	// across the green-nav PilotLink approach.
	// Markers 3075/3076 are two intentional taps on the broad lower shelf. Marker
	// 3079 is the next descent platform. None has human navmesh, so keep these as
	// monitored stationary shooters and fail each one closed if its hull sinks.
	array<vector> descentShelfOrigins = [
		< -3422.98, 3916.17, 654.774>,
		< -3467.66, 3870.74, 651.419>
	]
	array<string> descentShelfClasses = [ "npc_soldier", "npc_soldier" ]
	array<string> descentShelfWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( descentShelfOrigins, descentShelfClasses, descentShelfWeapons, "battery3_return_patrol", 48.0 )

	array<vector> descentPlatformOrigins = [ < -2726.03, 2741.45, 323.043> ]
	array<string> descentPlatformClasses = [ "npc_spectre" ]
	array<string> descentPlatformWeapons = [ "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( descentPlatformOrigins, descentPlatformClasses, descentPlatformWeapons, "battery3_return_patrol", 96.0 )

	CampaignEnemyMultiplier_SpawnTraversalDrone( < -3300, 3650, 900>, "battery3_return_patrol" )

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -3876.05, 4666.94, 1514.25>, 1050, "battery3_return_patrol" ) )
		return
	array<vector> shipExitOrigins = [
		< -3696.22, 3270.48, 1729.39>,
		< -3342.09, 3801.87, 2257.11>
	]
	array<string> shipExitClasses = [ "npc_soldier", "npc_spectre" ]
	array<string> shipExitWeapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( shipExitOrigins, shipExitClasses, shipExitWeapons, "battery3_return_patrol", 112.0 )

	// 11290: only these six ground-approach actors survive the dialogue trigger.
	// Ship/descent actors above retain their pilot_link_approach cleanup.
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -2553.28, 2254.75, 418.713>, 900, "battery3_return_patrol" ) )
		return
	array<vector> firstApproachOrigins = [
		< -1416.01, 1354.04, -158.893>,
		< -1329.27, 1086.73, -175.482>,
		< -999.478, 677.891, -139.573>
	]
	array<string> firstApproachClasses = [ "npc_prowler", "npc_soldier", "npc_soldier" ]
	array<string> firstApproachWeapons = [ "", "mp_weapon_rspn101", "mp_weapon_hemlok" ]
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		firstApproachOrigins,
		firstApproachClasses,
		firstApproachWeapons,
		"battery3_return_approach",
		<192, 192, 224>,
		false,
		128.0,
		0.70,
		1.10
	)

	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( < -1650, 1450, -130>, 800, "battery3_return_patrol" ) )
		return
	array<vector> finalApproachOrigins = [
		< -1087.44, 833.102, -150.150>,
		< -568.043, 67.5181, -49.1679>,
		< -998.603, -396.296, -37.3085>
	]
	array<string> finalApproachClasses = [ "npc_spectre", "npc_soldier", "npc_soldier" ]
	array<string> finalApproachWeapons = [ "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ]
	CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		finalApproachOrigins,
		finalApproachClasses,
		finalApproachWeapons,
		"battery3_return_approach",
		<192, 192, 224>,
		false,
		144.0,
		0.75,
		1.10
	)
	printt( "[CampaignEnemyMultiplier] Battery 3 return patrol complete; planned=12 with marked descent shelves and two staged PilotLink approach waves" )
}

// -----------------------------------------------------------------------------
// Effect and Cause uses finite adaptive encounters. Each section owns a total
// budget and an active-pressure target. Small validated batches replenish a
// fight only while that budget remains; after the final batch there are no
// infinite respawns, so the quiet tail still tells the player to move forward.
// -----------------------------------------------------------------------------

bool function CampaignEnemyMultiplier_WaitForEffectStartPoint( int minimumStartPoint, string phase )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( GetCurrentStartPointIndex() >= minimumStartPoint )
			return true
		wait 0.25
	}
	return false
}

int function CampaignEnemyMultiplier_GetEffectRelevantLiveCount( string phase, entity player, float radius )
{
	string scriptName = "campaign_enemy_multiplier_" + phase
	float radiusSqr = radius * radius
	int liveCount = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || npc.GetScriptName() != scriptName )
			continue
		table preparedState = expect table( npc.s )
		if ( "campaignEffectHeld" in preparedState && expect bool( preparedState["campaignEffectHeld"] ) )
			continue
		if ( ( npc.GetOrigin().z > 5000 ) != ( player.GetOrigin().z > 5000 ) )
			continue
		if ( Distance2DSqr( npc.GetOrigin(), player.GetOrigin() ) <= radiusSqr )
			liveCount++
	}
	return liveCount
}

int function CampaignEnemyMultiplier_GetEffectActivePressureCount( entity player, float radius )
{
	float radiusSqr = radius * radius
	int activeCount = 0
	foreach ( entity npc in GetNPCArray() )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || !IsEnemyTeam( player.GetTeam(), npc.GetTeam() ) )
			continue
		if ( ( npc.GetOrigin().z > 5000 ) != ( player.GetOrigin().z > 5000 ) )
			continue
		if ( Distance2DSqr( npc.GetOrigin(), player.GetOrigin() ) > radiusSqr )
			continue
		bool recentlySawPlayer = npc.GetEnemyLastTimeSeen() > 0.0 && Time() - npc.GetEnemyLastTimeSeen() <= 3.0
		bool closePressure = Distance2DSqr( npc.GetOrigin(), player.GetOrigin() ) <= 490000.0
		if ( npc.CanSee( player ) || recentlySawPlayer || closePressure )
			activeCount++
	}
	return activeCount
}

bool function CampaignEnemyMultiplier_IsEffectSpawnOriginSeparated(
	vector candidate,
	array<vector> occupiedOrigins,
	float minimumSeparation
)
{
	float minimumSeparationSqr = minimumSeparation * minimumSeparation
	foreach ( vector occupiedOrigin in occupiedOrigins )
	{
		if ( Distance2DSqr( candidate, occupiedOrigin ) < minimumSeparationSqr )
			return false
	}
	return true
}

array<vector> function CampaignEnemyMultiplier_FindEffectPressureSpawnOrigins(
	entity player,
	int desiredCount,
	array<vector> excludedOrigins,
	float minimumOriginSeparation,
	float minimumRadius,
	float maximumRadius,
	float maximumHeightDelta,
	float minimumForwardDot = -0.45,
	string phase = ""
)
{
	array<vector> acceptedOrigins
	int sampleCount = desiredCount * 24
	if ( sampleCount < 48 )
		sampleCount = 48
	// NavMesh_RandomPositions hard-errors at 64 or more requested positions.
	if ( sampleCount > 60 )
		sampleCount = 60

	array<vector> candidates = NavMesh_RandomPositions( player.GetOrigin(), HULL_HUMAN, sampleCount, minimumRadius, maximumRadius )
	vector forward = player.GetViewVector()
	forward.z = 0
	vector ornull travelVector = CampaignEnemyMultiplier_GetRecentTravelVector()
	if ( travelVector != null )
		forward = expect vector( travelVector )
	if ( Distance2D( <0, 0, 0>, forward ) < 0.1 )
		forward = <1, 0, 0>
	else
		forward = Normalize( forward )

	foreach ( vector candidate in candidates )
	{
		if ( !CampaignEnemyMultiplier_EffectForwardOrigin( player, candidate, phase ) ) continue
		if ( ( candidate.z > 5000 ) != ( player.GetOrigin().z > 5000 ) )
			continue
		float heightDelta = candidate.z - player.GetOrigin().z
		if ( heightDelta < 0 )
			heightDelta = -heightDelta
		if ( heightDelta > maximumHeightDelta )
			continue

		vector toCandidate = candidate - player.GetOrigin()
		toCandidate.z = 0
		if ( Distance2D( <0, 0, 0>, toCandidate ) < 1.0 )
			continue
		// Permit broad side entry in open arenas. Only the actual rear corridor is
		// rejected; the reachability pass below will discard sealed nav islands.
		if ( DotProduct( forward, Normalize( toCandidate ) ) < minimumForwardDot )
			continue

		CampaignEnemySpawnDiagnostic diagnostic = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, candidate, true )
		if ( diagnostic.visiblePopin )
			continue
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, 144.0 ) )
			continue
		if ( !CampaignEnemyMultiplier_IsEffectSpawnOriginSeparated( candidate, excludedOrigins, minimumOriginSeparation ) )
			continue
		if ( !CampaignEnemyMultiplier_IsEffectSpawnOriginSeparated( candidate, acceptedOrigins, minimumOriginSeparation ) )
			continue

		acceptedOrigins.append( candidate )
		if ( acceptedOrigins.len() >= desiredCount )
			break
	}
	return acceptedOrigins
}

int function CampaignEnemyMultiplier_SpawnEffectPressureBatch(
	string phase,
	string encounterId,
	int batchIndex,
	int desiredCount,
	bool includeProwler
)
{
	if ( false ) return 0
	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) )
		return 0

	array<vector> noExcludedOrigins
	array<vector> origins = CampaignEnemyMultiplier_FindEffectPressureSpawnOrigins(
		players[0], desiredCount, noExcludedOrigins, 144.0, 500.0, 1350.0, 2048.0, -0.45, phase
	)
	if ( origins.len() == 0 )
	{
		printt( "[CampaignEnemyMultiplier] adaptive pressure found no concealed forward nav", encounterId )
		return 0
	}

	array<string> classnames
	array<string> weapons
	for ( int index = 0; index < origins.len(); index++ )
	{
		bool useProwler = includeProwler && !CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase ) && index == origins.len() - 1
		classnames.append( useProwler ? "npc_prowler" : "npc_soldier" )
		if ( useProwler )
			weapons.append( "" )
		else if ( ( index + batchIndex ) % 2 == 0 )
			weapons.append( "mp_weapon_rspn101" )
		else
			weapons.append( "mp_weapon_car" )
	}

	return CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
		origins,
		classnames,
		weapons,
		phase,
		<160, 160, 256>,
		false,
		144.0,
		0.25,
		0.45,
		encounterId + "_adaptive_" + batchIndex,
		true,
		true,
		-1,
		true,
		true,
		phase == "effect_lecture_labs"
	)
}

// Corpse Search's broad multi-level arena needs authored encounter beats rather
// than the traversal director's continuous top-up loop. Each beat is armed by
// player progression, waits briefly for the previous fight to thin out, then
// makes only bounded placement-recovery attempts. Requested origins remain far
// apart, and only two soldiers per beat receive moving flank orders.
bool function CampaignEnemyMultiplier_WaitForEffectCorpseSearchStage(
	vector triggerOrigin,
	float triggerRadius,
	int stageIndex,
	string phase
)
{
	float triggerRadiusSqr = triggerRadius * triggerRadius
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			vector playerOrigin = players[0].GetOrigin()
			if ( DistanceSqr( playerOrigin, triggerOrigin ) <= triggerRadiusSqr )
				return true

			// A death checkpoint may restore the player beyond an earlier trigger
			// while retaining start point 2. Treat unmistakable route progress as
			// reaching that beat; the casualty gate prevents stacked catch-up waves.
			if ( stageIndex == 0 && ( playerOrigin.z <= -900 || playerOrigin.y >= -3900 ) )
				return true
			if ( stageIndex == 1 && ( playerOrigin.z <= -1300 || playerOrigin.y >= -3600 ) )
				return true
			if ( stageIndex == 2 && playerOrigin.y >= -3200 )
				return true
			if ( stageIndex == 3 && playerOrigin.y >= -2500 )
				return true
		}
		wait 0.25
	}
	return false
}

void function CampaignEnemyMultiplier_EffectStagedPressureWave(
	string phase,
	string encounterId,
	int waveBudget,
	int maximumCarryover,
	int maximumRelevantLive,
	bool includeOneProwler = false,
	float originSeparation = 420.0,
	float minimumSpawnRadius = 600.0,
	float maximumSpawnRadius = 1750.0,
	float maximumSpawnHeightDelta = 360.0,
	int movingPressureLimit = 2,
	float minimumForwardDot = -0.45
)
{
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) )
		return

	float casualtyGateDeadline = Time() + 18.0
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( false )
		{
			casualtyGateDeadline = Time() + 18.0
			wait 0.25
			continue
		}
		array<entity> gatePlayers = GetPlayerArray()
		if ( gatePlayers.len() > 0 && IsValid( gatePlayers[0] ) && IsAlive( gatePlayers[0] ) )
		{
			int carryover = CampaignEnemyMultiplier_GetEffectRelevantLiveCount( phase, gatePlayers[0], 3600.0 )
			if ( carryover <= maximumCarryover || Time() >= casualtyGateDeadline )
				break
		}
		wait 0.50
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return

	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		return
	entity player = players[0]
	int relevantLive = CampaignEnemyMultiplier_GetEffectRelevantLiveCount( phase, player, 3600.0 )
	int liveRoom = maximumRelevantLive - relevantLive
	int plannedCount = waveBudget
	if ( plannedCount > liveRoom )
		plannedCount = liveRoom
	if ( plannedCount <= 0 )
	{
		printt( "[CampaignEnemyMultiplier] Effect staged wave held at live cap", encounterId, relevantLive, "/", maximumRelevantLive )
		return
	}

	array<vector> excludedOrigins
	int spawnedTotal = 0
	int placementAttempt = 0
	int movingPressureRoom = movingPressureLimit
	bool prowlerReleased = false
	while ( spawnedTotal < plannedCount && placementAttempt < 3 && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		while ( false && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) wait 0.25
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) break
		int requestedCount = plannedCount - spawnedTotal
		array<vector> origins = CampaignEnemyMultiplier_FindEffectPressureSpawnOrigins(
			player,
			requestedCount,
			excludedOrigins,
			originSeparation,
			minimumSpawnRadius,
			maximumSpawnRadius,
			maximumSpawnHeightDelta,
			minimumForwardDot,
			phase
		)
		if ( origins.len() == 0 )
		{
			printt( "[CampaignEnemyMultiplier] Effect staged wave found no new separated nav", encounterId, "attempt", placementAttempt )
			break
		}
		foreach ( vector origin in origins )
			excludedOrigins.append( origin )

		array<string> classnames
		array<string> weapons
		bool releaseProwlerThisAttempt = includeOneProwler && !CampaignEnemyMultiplier_IsEffectHumanMixPhase( phase ) && !prowlerReleased
		for ( int index = 0; index < origins.len(); index++ )
		{
			bool useProwler = releaseProwlerThisAttempt && index == origins.len() - 1
			classnames.append( useProwler ? "npc_prowler" : "npc_soldier" )
			if ( useProwler )
				weapons.append( "" )
			else if ( ( index + placementAttempt ) % 2 == 0 )
				weapons.append( "mp_weapon_rspn101" )
			else
				weapons.append( "mp_weapon_car" )
		}

		int spawnedNow = CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
			origins,
			classnames,
			weapons,
			phase,
			<160, 160, 256>,
			false,
			320.0,
			0.35,
			0.70,
			encounterId + "_stage_" + placementAttempt,
			true,
			true,
			movingPressureRoom
		)
		if ( spawnedNow > 0 )
		{
			spawnedTotal += spawnedNow
			if ( movingPressureRoom > spawnedNow )
				movingPressureRoom -= spawnedNow
			else
				movingPressureRoom = 0
			if ( releaseProwlerThisAttempt )
				prowlerReleased = true
		}
		placementAttempt++
		if ( spawnedTotal < plannedCount )
			wait 1.75
	}

	printt(
		"[CampaignEnemyMultiplier] Effect staged wave released",
		encounterId,
		"spawned =", spawnedTotal,
		"planned =", plannedCount,
		"prior live =", relevantLive,
		"placement attempts =", placementAttempt
	)
}

void function CampaignEnemyMultiplier_EffectCorpseSearchStage(
	string phase,
	string encounterId,
	vector triggerOrigin,
	float triggerRadius,
	int stageIndex,
	int waveBudget,
	int maximumCarryover,
	int maximumRelevantLive,
	bool includeOneProwler = false
)
{
	if ( !CampaignEnemyMultiplier_WaitForEffectCorpseSearchStage( triggerOrigin, triggerRadius, stageIndex, phase ) )
		return
	CampaignEnemyMultiplier_EffectStagedPressureWave(
		phase, encounterId, waveBudget, maximumCarryover, maximumRelevantLive, includeOneProwler,
		420.0, 600.0, 1750.0, 360.0, 2, 0.05
	)
}

bool function CampaignEnemyMultiplier_WaitForEffectHelmetReturnStage(
	vector triggerOrigin,
	float triggerRadius,
	int stageIndex,
	string phase
)
{
	float triggerRadiusSqr = triggerRadius * triggerRadius
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			vector playerOrigin = players[0].GetOrigin()
			if ( DistanceSqr( playerOrigin, triggerOrigin ) <= triggerRadiusSqr )
				return true

			// Restore safely from a later checkpoint in the same start point. X
			// decreases through the helmet approach; Y then decreases on the return.
			if ( stageIndex == 0 && playerOrigin.x <= 500 )
				return true
			if ( stageIndex == 1 && playerOrigin.x <= -900 )
				return true
			if ( stageIndex == 2 && ( playerOrigin.x <= -1800 || playerOrigin.y <= -3000 ) )
				return true
			if ( stageIndex == 3 && playerOrigin.y <= -3600 )
				return true
		}
		wait 0.25
	}
	return false
}

void function CampaignEnemyMultiplier_EffectHelmetReturnStage(
	string phase,
	string encounterId,
	vector triggerOrigin,
	float triggerRadius,
	int stageIndex,
	int waveBudget,
	int maximumCarryover,
	int maximumRelevantLive,
	bool includeOneProwler = false
)
{
	if ( !CampaignEnemyMultiplier_WaitForEffectHelmetReturnStage( triggerOrigin, triggerRadius, stageIndex, phase ) )
		return
	CampaignEnemyMultiplier_EffectStagedPressureWave(
		phase,
		encounterId,
		waveBudget,
		maximumCarryover,
		maximumRelevantLive,
		includeOneProwler,
		280.0,
		650.0,
		1200.0,
		240.0,
		0
	)
}

void function CampaignEnemyMultiplier_EffectFinitePressureEncounter(
	string phase,
	string encounterId,
	vector triggerOrigin,
	float triggerRadius,
	int totalBudget,
	int activeTarget,
	int maximumRelevantLive,
	bool allowOneProwler = false,
	float refillDelay = 0.85,
	int maximumBatchSize = 5
)
{
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear( triggerOrigin, triggerRadius, phase ) )
		return
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) )
		return

	int spawnedTotal = 0
	int batchIndex = 0
	bool prowlerReleased = false
	float belowTargetSince = -1.0
	printt( "[CampaignEnemyMultiplier] finite pressure armed", encounterId, "budget =", totalBudget, "active target =", activeTarget )

	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && spawnedTotal < totalBudget )
	{
		if ( false )
		{
			belowTargetSince = -1.0
			wait 0.25
			continue
		}
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.50
			continue
		}

		entity player = players[0]
		// The lecture director must not follow the player into the exit room.
		if ( phase == "effect_lecture_labs" && player.GetOrigin().y < -9700.0 ) break
		bool lectureChoke = ( phase == "effect_lecture_labs" || phase == "effect_lecture_exit" )
			&& CampaignEnemyMultiplier_EffectLectureChoke( player.GetOrigin() )
		float effectiveRefillDelay = lectureChoke ? 3.5 : refillDelay
		int effectiveBatchSize = lectureChoke ? 2 : maximumBatchSize
		if ( player.GetOrigin().z > 5000 || player.IsWeaponDisabled() || !IsValid( player.GetActiveWeapon() ) )
		{
			belowTargetSince = -1.0
			wait 0.50
			continue
		}

		int activePressure = CampaignEnemyMultiplier_GetEffectActivePressureCount( player, 2200.0 )
		int relevantLive = CampaignEnemyMultiplier_GetEffectRelevantLiveCount( phase, player, 2800.0 )
		if ( activePressure >= activeTarget || relevantLive >= maximumRelevantLive )
		{
			belowTargetSince = -1.0
			wait 0.50
			continue
		}

		if ( belowTargetSince < 0.0 )
			belowTargetSince = Time()
		if ( Time() - belowTargetSince < effectiveRefillDelay )
		{
			wait 0.25
			continue
		}

		int desiredCount = activeTarget - activePressure
		if ( desiredCount > effectiveBatchSize )
			desiredCount = effectiveBatchSize
		int liveRoom = maximumRelevantLive - relevantLive
		if ( desiredCount > liveRoom )
			desiredCount = liveRoom
		int budgetRoom = totalBudget - spawnedTotal
		if ( desiredCount > budgetRoom )
			desiredCount = budgetRoom
		if ( desiredCount <= 0 )
		{
			wait 0.50
			continue
		}

		bool includeProwler = allowOneProwler && !prowlerReleased && spawnedTotal >= totalBudget / 3
		int spawnedNow = CampaignEnemyMultiplier_SpawnEffectPressureBatch( phase, encounterId, batchIndex, desiredCount, includeProwler )
		if ( spawnedNow > 0 )
		{
			spawnedTotal += spawnedNow
			batchIndex++
			if ( includeProwler )
				prowlerReleased = true
			printt( "[CampaignEnemyMultiplier] finite pressure batch", encounterId, "spawned =", spawnedNow, "budget used =", spawnedTotal, "/", totalBudget, "active before =", activePressure )
		}
		belowTargetSince = -1.0
		wait 1.00
	}

	if ( spawnedTotal >= totalBudget )
		printt( "[CampaignEnemyMultiplier] finite pressure final wave released", encounterId, "total =", spawnedTotal )
	else
		printt( "[CampaignEnemyMultiplier] finite pressure ended at section boundary", encounterId, "used =", spawnedTotal, "/", totalBudget )
}

void function CampaignEnemyMultiplier_EffectLectureLabsController()
{
	const string phase = "effect_lecture_labs"
	// The 24-attempt ceiling admitted only three enemies. Replace random nav
	// probes with two finite room groups on floors admitted in the earlier run.
	// Prewarm before entry; each room owns its own approach, not a shared budget.
	CampaignEnemyMultiplier_QueueEffectMark( 444100, phase, "effect_lecture_room_a_0", <340.339,-7817.65,824.031>, < -25,-7760,824>, 420.0, false )
	CampaignEnemyMultiplier_QueueEffectMark( 444101, phase, "effect_lecture_room_a_1", <659.472,-7797.81,824.031>, < -25,-7760,824>, 420.0, false )
	CampaignEnemyMultiplier_QueueEffectMark( 444102, phase, "effect_lecture_room_a_2", <392.297,-7915.18,824.031>, < -25,-7760,824>, 420.0, false, false, 1.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444103, phase, "effect_lecture_room_a_3", <453.853,-8580.66,824.031>, < -25,-7760,824>, 420.0, false, false, 1.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444104, phase, "effect_lecture_room_a_4", <1208.04,-8610.06,792.031>, < -25,-7760,824>, 420.0, false, false, 2.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444105, phase, "effect_lecture_room_a_5", <769.553,-8781.65,824.286>, < -25,-7760,824>, 420.0, false, false, 2.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444110, phase, "effect_lecture_room_b_0", < -115.422,-8724.27,824.031>, <1050,-8475,808>, 420.0, false )
	CampaignEnemyMultiplier_QueueEffectMark( 444111, phase, "effect_lecture_room_b_1", <138.657,-8741.62,824.031>, <1050,-8475,808>, 420.0, false )
	CampaignEnemyMultiplier_QueueEffectMark( 444112, phase, "effect_lecture_room_b_2", <353.392,-8972.11,824.031>, <1050,-8475,808>, 420.0, false, false, 1.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444113, phase, "effect_lecture_room_b_3", <542.429,-8917.81,824.031>, <1050,-8475,808>, 420.0, false, false, 1.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444114, phase, "effect_lecture_room_b_4", <691.315,-8820.71,824.286>, <1050,-8475,808>, 420.0, false, false, 2.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 444115, phase, "effect_lecture_room_b_5", <129.004,-9004.63,824.031>, <1050,-8475,808>, 420.0, false, false, 2.0 )
}

void function CampaignEnemyMultiplier_EffectLectureExitController()
{
	const string phase = "effect_lecture_exit"
	// Notes 14335-14337: one prepared encounter, never random room refills.
	// These four floors were successfully admitted in the recorded replay.
	CampaignEnemyMultiplier_QueueEffectMark( 443350, phase, "effect_exit_post_0", < -22.3572,-10879.4,624.031>, < -300,-10000,696>, 560.0, false )
	CampaignEnemyMultiplier_QueueEffectMark( 443351, phase, "effect_exit_post_1", < -558.744,-10762.3,639.534>, < -300,-10000,696>, 560.0, false )
	CampaignEnemyMultiplier_QueueEffectMark( 443352, phase, "effect_exit_post_2", < -873.399,-11100.2,676.621>, < -300,-10000,696>, 560.0, false, false, 1.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 443353, phase, "effect_exit_post_3", < -985.954,-10938.9,664.031>, < -300,-10000,696>, 560.0, false, false, 1.0 )
}

// October 22: finite additions only. The two room seats and four corridor
// seats use grounded replay positions; normal floor/body/nav admission stays.
void function CampaignEnemyMultiplier_EffectChecklistMarks()
{
	if ( GetCurrentStartPointIndex() <= 0 )
	{
		CampaignEnemyMultiplier_QueueEffectMark( 445100, "effect_lecture_labs", "effect_checklist_room_0", <81.9363,-7850.19,824.031>, < -318,-7825,824>, 420.0, false )
		CampaignEnemyMultiplier_QueueEffectMark( 445101, "effect_lecture_labs", "effect_checklist_room_1", <756.806,-7878.54,824.031>, < -318,-7825,824>, 420.0, false, false, 1.0 )
		CampaignEnemyMultiplier_QueueEffectMark( 445110, "effect_lecture_labs", "effect_checklist_corridor_1_shotgun", <1349.46,-8297.59,792.031>, <900,-7960,824>, 420.0, true )
		CampaignEnemyMultiplier_QueueEffectMark( 445111, "effect_lecture_labs", "effect_checklist_corridor_1_r97", <964.219,-8584.38,808.031>, <900,-7960,824>, 420.0, true, false, 0.75 )
		CampaignEnemyMultiplier_QueueEffectMark( 445120, "effect_lecture_labs", "effect_checklist_corridor_2_shotgun", < -599.579,-9221.08,824.031>, <640,-8710,824>, 420.0, true )
		CampaignEnemyMultiplier_QueueEffectMark( 445121, "effect_lecture_labs", "effect_checklist_corridor_2_r97", < -769.34,-9399.26,824.041>, <640,-8710,824>, 420.0, true, false, 0.75 )
		// Exact settled positions from ADDs 14346-14352, not their aim hits.
		CampaignEnemyMultiplier_QueueEffectMark( 14346, "effect_lecture_exit", "effect_checklist_14346", < -659.996,-10956.6,676.621>, < -400,-10400,656>, 420.0, true )
		CampaignEnemyMultiplier_QueueEffectMark( 14347, "effect_lecture_exit", "effect_checklist_14347", < -450.099,-11018.9,676.621>, < -400,-10400,656>, 420.0, true, false, 0.75 )
		CampaignEnemyMultiplier_QueueEffectMark( 14348, "effect_lecture_exit", "effect_checklist_14348", < -805.632,-9923.08,696.031>, < -650,-9600,824>, 320.0, true )
		CampaignEnemyMultiplier_QueueEffectMark( 14349, "effect_lecture_exit", "effect_checklist_14349", < -353.095,-9949.47,712.031>, < -650,-9600,824>, 320.0, true, false, 0.75 )
		CampaignEnemyMultiplier_QueueEffectMark( 14350, "effect_lecture_exit", "effect_checklist_14350", < -759.12,-10457.8,648.031>, < -500,-10000,696>, 320.0, true )
		CampaignEnemyMultiplier_QueueEffectMark( 14351, "effect_lecture_exit", "effect_checklist_14351", < -270.636,-10660.5,624.031>, < -500,-10000,696>, 320.0, true, false, 0.75 )
		CampaignEnemyMultiplier_QueueEffectMark( 14352, "effect_lecture_exit", "effect_checklist_14352", < -870.646,-10936.7,676.621>, < -400,-10400,656>, 420.0, true, false, 1.5 )
	}
}

void function CampaignEnemyMultiplier_EffectCampusController()
{
	const string phase = "effect_campus"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 1, phase ) )
		return

	// The adaptive search repeatedly failed in this narrow route. These ten
	// positions are the successful live probes from the user's full survey run.
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_campus_01", < -1588, -10200, 0>, 720.0,
		[ < -1811.42, -10202.5, 624.031>, < -1765.51, -9496.36, 624.031>,
		  < -1880.27, -9486.96, 624.031>, < -1896.57, -9680.13, 624.031> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_campus_02", < -1831, -8979, 0>, 620.0,
		[ < -1771.64, -7964.82, 497.762>, < -1757.3, -8257.83, 541.725>,
		  < -1890.77, -8844.65, 624.031> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_campus_03", < -1800, -7900, 0>, 620.0,
		[ < -1955.74, -7652.21, 452.214>, < -1836.61, -7340.6, 428.531>,
		  < -1733.85, -7037.45, 424.031> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectCorpseSearchController()
{
	const string outerPhase = "effect_corpse_outer"
	const string descentPhase = "effect_corpse_descent"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 2, outerPhase ) )
		return
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( outerPhase ) )
		return

	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) )
		return

	// Use the successful live probes for the descent. On a later checkpoint
	// restore, skip this opening group instead of replaying it inside the arena.
	if ( players[0].GetOrigin().y < -5200 )
	{
		thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
			descentPhase, "effect_corpse_descent_01", < -2100,-6300,-500>, 420.0,
			// Note 14277: left of the recorded open walking line, not the bushes/edge.
			[ < -2420,-5714,-546.167>, < -2500,-5740,-551.969>,
			  < -2460,-5820,-551.969>, < -2580,-5800,-551.969> ],
			CampaignEnemyMultiplier_EmptyOrigins(), 2
		)
	}
	else
	{
		printt( "[CampaignEnemyMultiplier] Corpse Search descent prelude skipped after checkpoint progress" )
	}

	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		outerPhase, "effect_corpse_survey_outer_01", < -2300,-5700,-552>, 400.0,
		[ < -2450,-5250,-551.969>, < -2530,-5190,-551.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)

	// Keep the finite adaptive budget, but never let it delay preparation of
	// the later authored lobby/stair positions until the player can see them.
	thread CampaignEnemyMultiplier_EffectCorpseAdaptiveSequence()
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		outerPhase, "effect_corpse_marker_02", < -700, -2800, 0>, 900.0,
		[ < -516.102, -2674.51, -1302.97>, <298.538, -2784.8, -1205.58>,
		  <327.521, -2666.64, -1181.56> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		outerPhase, "effect_corpse_marker_03", <900, -2800, 0>, 700.0,
		[ <1095.1, -2713.16, -919.969>, <1008.13, -2726.94, -919.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectCorpseAdaptiveSequence()
{
	const string phase = "effect_corpse_outer"
	CampaignEnemyMultiplier_EffectCorpseSearchStage( phase, "effect_corpse_arena_upper", < -2050,-4400,-552>, 950.0, 0, 12, 4, 18, false )
	CampaignEnemyMultiplier_EffectCorpseSearchStage( phase, "effect_corpse_arena_mid", < -2400,-4225,-1144>, 560.0, 1, 12, 5, 18, false )
	CampaignEnemyMultiplier_EffectCorpseSearchStage( phase, "effect_corpse_arena_lower", < -1600,-3900,-1400>, 780.0, 2, 12, 5, 18, true )
	CampaignEnemyMultiplier_EffectCorpseSearchStage( phase, "effect_corpse_arena_exit", < -1550,-3000,-1392>, 620.0, 3, 8, 4, 16, false )
}

void function CampaignEnemyMultiplier_EffectHelmetReturnController()
{
	const string phase = "effect_helmet_return"
	FlagWait( "RecoveredHelmet" )
	// Actor-local target locks own this battle. Do not suppress BT globally:
	// the optional crowded-arena relief window needs a real nearby BT target.
	thread CampaignEnemyMultiplier_CleanupHelmetReturnAtHandoff( phase )
	// Corpse Search survivors otherwise remain valid IMC actors and switch to BT
	// as the much larger threat. Remove only the finished mod phase before the
	// fresh Pilot-priority return waves are released.
	CampaignEnemyMultiplier_DestroyPhase( "effect_corpse_outer" )
	CampaignEnemyMultiplier_DestroyPhase( "effect_corpse_lobby" )
	wait 0.50
	// Note 14896: the random searches admitted 0/6, 1/8, 0/8 in this run.
	// Two finite groups on existing authored outdoor seats, prepared out of view.
	CampaignEnemyMultiplier_QueueEffectWave( phase, "effect_helmet_november_01", < -500,-2700,-1300>, 850.0,
		[ < -2344.04,-2544.51,-1183.97>, < -2839.03,-1733.66,-1353.79>,
		  < -1748.38,-1492.34,-1353.79>, < -2593.29,-2078.55,-1353.79>,
		  < -1964.37,-2389.97,-1375.97>, < -1562.63,-2231.28,-1391.97>,
		  < -2077.38,-2316.66,-1353.79> ], CampaignEnemyMultiplier_EmptyOrigins() )
	CampaignEnemyMultiplier_QueueEffectWave( phase, "effect_helmet_november_02", < -1400,-2200,-1392>, 850.0,
		[ < -2344.04,-2544.51,-1183.97>, < -2839.03,-1733.66,-1353.79>,
		  < -1748.38,-1492.34,-1353.79>, < -2593.29,-2078.55,-1353.79>,
		  < -1964.37,-2389.97,-1375.97>, < -1562.63,-2231.28,-1391.97> ], CampaignEnemyMultiplier_EmptyOrigins() )
}

void function CampaignEnemyMultiplier_EffectDialogueContacts()
{
	const string phase = "effect_bt_dialogue"
	while ( !Flag( "BTStartsHologram" ) )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) return
		wait 0.25
	}
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) ) return
	// Keep contacts through the talk and javelin preparation. The old fixed pair
	// was either inside the player's 600-unit buffer or visible at reveal.
	// Note 17590: fewer simultaneous contacts and slower replacement pairs.
	int wave = 0
	while ( !Flag( "BTthrowsJavelin" ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) ) break
		if ( Flag( "BTthrowsJavelin" ) ) break
		if ( CampaignEnemyMultiplier_GetLivePhaseCount( phase ) < 6 )
		{
			array<entity> players = GetPlayerArray()
			if ( players.len() == 0 || !IsValid( players[0] ) ) break
			int wanted = 6 - CampaignEnemyMultiplier_GetLivePhaseCount( phase )
			if ( wanted > 2 ) wanted = 2
			array<vector> seats = CampaignEnemyMultiplier_FindEffectPressureSpawnOrigins(
				players[0], wanted, CampaignEnemyMultiplier_EmptyOrigins(), 144.0, 650.0, 1150.0, 128.0, -1.0, phase )
			if ( seats.len() == 0 )
				seats = CampaignEnemyMultiplier_FindEffectPressureSpawnOrigins(
					players[0], wanted, CampaignEnemyMultiplier_EmptyOrigins(), 144.0, 650.0, 1800.0, 128.0, -1.0, phase )
			foreach ( vector seat in seats )
			{
				if ( Flag( "BTthrowsJavelin" ) || CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) break
				CampaignEnemyMultiplier_SpawnPlacedGroundGroup( [seat], [ "npc_soldier" ],
					[ "mp_weapon_car" ], phase, <96,96,48>, false, 144.0,
					0.3, 0.5, "effect_dialogue_stage_" + wave, false, true, 1, true, false )
				wave++
			}
			printt( "[CampaignDialogue] candidates=" + seats.len(), "live=" + CampaignEnemyMultiplier_GetLivePhaseCount( phase ), "time=" + Time() )
		}
		wait 3.0
	}
	// Stop replenishing at the throw; do not visibly delete surviving fighters.
	// Normal phase ownership cleans them up after the player enters Security.
}

void function CampaignEnemyMultiplier_EffectZiplineController()
{
	// The former post-throw refill is now the stronger dialogue encounter.
	// No second producer may restart pressure after BTthrowsJavelin.
	return
}

// -----------------------------------------------------------------------------
// Effect and Cause, spoke 2: these are the 69 add markers from the completed
// 2026-09-03 survey run. Every coordinate passed the live placement probe.
// Mobile markers retain normal nav combat; yellow/anchored markers remain local
// platform shooters. Each checkpoint is a finite sequence, not a refill loop.
// -----------------------------------------------------------------------------

array<vector> function CampaignEnemyMultiplier_EmptyOrigins()
{
	array<vector> origins
	return origins
}

// September 19 accepted ADD results, using their settled coordinates and roles.
// Each route pocket waits independently, including when loading directly at SP5.
void function CampaignEnemyMultiplier_September19EffectMarks()
{
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_firstfight", 2, "sept19_12609_12615", <2900, -4020, 0>, 1100.0,
		[ <2880.32, -4547.17, 10976>, <2649.68, -4013.34, 10976>, <2978.49, -3569.19, 10976>,
		  <2652.15, -4061.89, -544.969>, <2605.21, -3948.55, -543.969>, <2955.42, -3557.33, -543.969> ],
		[ <2897.67, -4265.95, -543.969> ] )
	// 12618 was pressed while shifting; the validated target is PRESENT, not
	// the player's later camera timeline. Preserve that target and anchored role.
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_firstfight", 2, "sept19_12617_12621", <4650, -3570, 0>, 1100.0,
		[ <5108.22, -3327, -543.969>, <4455.39, -3651.5, 10976>, <4090.36, -3631.49, 10976>, <4408.21, -3477.03, 10976> ],
		[ <5093.46, -3480.3, -543.969> ] )
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_elevator", 3, "sept19_12623_12625", <5150, -3900, 0>, 1100.0,
		[ <5116.27, -4060.46, 10720>, <5062.3, -3882.57, 10720>, <5104.91, -4184.49, -285.552> ], CampaignEnemyMultiplier_EmptyOrigins() )
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_sphere", 5, "sept19_12627_12630", <10450, -3700, 0>, 1100.0,
		[ <10683, -3499.36, -111.969>, <10642.1, -3417.13, -111.969>, <10222.6, -3756.53, -111.969>, <10359, -4197.65, -111.969> ], CampaignEnemyMultiplier_EmptyOrigins() )
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_sphere", 5, "sept19_12631_12632", <12000, -2945, 0>, 1100.0,
		[ <12296.8, -2945.13, -191.969>, <11838.1, -2946.69, 11408.2> ], CampaignEnemyMultiplier_EmptyOrigins() )
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_sphere", 5, "sept19_12633", <12636, -2227, 0>, 1000.0,
		[ <12636.8, -2227.47, 11260.9> ], CampaignEnemyMultiplier_EmptyOrigins() )
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_humanroom", 6, "sept19_12634_12637", <10700, -2050, 0>, 1000.0,
		[ <10668.4, -2173.95, -69.8858>, <10642.3, -1634.31, -107.629>, <10685.5, -2075.23, 11451.2>, <10631.2, -2258.63, 11450.1> ], CampaignEnemyMultiplier_EmptyOrigins() )

	// Four copied PAST seats offset by -11520 into PRESENT. These are derived
	// candidates, not validated user marks: tight nav + floor checks may reject.
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_sphere", 5, "sept19_sphere_present_copies_a", <9800, -4200, 0>, 1100.0,
		[ <9659.94, -3814.66, -120>, <9464.35, -4661.92, -192> ], CampaignEnemyMultiplier_EmptyOrigins() )
	thread CampaignEnemyMultiplier_September19EffectWave( "effect_spoke_sphere", 5, "sept19_sphere_present_copies_b", <10800, -3450, 0>, 1100.0,
		[ <10992.5, -3370.58, -112>, <10846.1, -3494.42, -112> ], CampaignEnemyMultiplier_EmptyOrigins() )
	// Aerial offsets above accepted present marks 12629 and 12631; live flight
	// and firing remain explicit replay checks, not claimed by hull validation.
	thread CampaignEnemyMultiplier_SpherePresentDrone( <10222.6, -3756.53, 128.031> )
	thread CampaignEnemyMultiplier_SpherePresentDrone( <12296.8, -2945.13, 48.031> )
}

void function CampaignEnemyMultiplier_September19EffectWave( string phase, int stage, string anchor,
	vector center, float radius, array<vector> mobile, array<vector> anchored )
{
	bool preloadSphere = phase == "effect_spoke_sphere"
	if ( preloadSphere )
	{
		if ( !CampaignEnemyMultiplier_WaitForSpherePreload() )
			return
	}
	else if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( stage, phase )
		|| !CampaignEnemyMultiplier_WaitUntilPlayerNear2D( center, radius, phase )
		|| !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) )
		return
	array<vector> origins
	foreach ( vector origin in mobile )
		origins.append( origin )
	foreach ( vector origin in anchored )
		origins.append( origin )
	for ( int index = 0; index < origins.len(); index++ )
	{
		while ( false && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			wait 0.25
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			return
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		vector requested = origins[index]
		vector ornull ground = CampaignEnemyMultiplier_ContinuedGround( requested, player )
		if ( ground == null )
		{
			printt( "[CampaignSeptember19] rejected surface", anchor, index, requested )
			continue
		}
		vector origin = expect vector( ground )
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 80.0 ) )
		{
			printt( "[CampaignSeptember19] occupied seat", anchor, index, requested )
			continue
		}
		if ( !preloadSphere && CampaignEnemyMultiplier_ShouldSkipStaleAnchor( anchor + "_" + index, phase, origin, true, false, false ) )
			continue
		string weapon = index % 2 == 0 ? "mp_weapon_rspn101" : "mp_weapon_car"
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_soldier", TEAM_IMC, origin + <0, 0, 12>,
			<0, 0, 0>, weapon, "", "", phase, anchor + "_" + index, requested, true,
			true, false, false, false, preloadSphere && index < mobile.len() )
		if ( IsValid( npc ) )
		{
			CampaignEnemyMultiplier_RecordExtra( npc, phase )
			CampaignEnemyMultiplier_RecordNpcIdentity( npc, phase, index < mobile.len() ? "validated_mobile" : "validated_anchored", anchor + "_" + index, requested, origin + <0, 0, 12> )
			if ( index < mobile.len() )
			{
				if ( preloadSphere )
					thread CampaignEnemyMultiplier_SphereRoomCombat( npc, phase, true )
				else
					thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
				thread CampaignEnemyMultiplier_ContinuedWatchGround( npc, anchor + "_" + index )
			}
			else
				thread CampaignEnemyMultiplier_LocalFiringSeat( npc, origin, phase )
			printt( "[CampaignSeptember19] placed", anchor, index, requested, origin )
		}
		if ( !preloadSphere )
			wait 0.40
	}
}

// Populate both physical timelines before the room, including a direct SP5
// start. Weapon/camera state and proximity must not defer individual seats.
void function CampaignEnemyMultiplier_EffectSphereFollowupWaves()
{
	const string phase = "effect_spoke_sphere"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 5, phase ) ) return
	array<int> admitted = [ 0, 0 ]
	array<float> nextWave = [ 0.0, 0.0 ]
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && ( admitted[0] < 4 || admitted[1] < 4 ) )
	{
		wait 1.0
		if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) ) return
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) ) continue
		entity player = players[0]
		vector p = player.GetOrigin()
		if ( p.x > 10150.0 ) return // No delayed waves after leaving the first room.
		if ( p.x < 7900.0 || p.y < -4900.0 || p.y > -3300.0 ) continue
		int timeline = p.z > 5000.0 ? 1 : 0
		if ( admitted[timeline] >= 4 || Time() < nextWave[timeline] ) continue
		int nearby = 0
		foreach ( entity other in GetNPCArray() )
		{
			if ( !IsValid( other ) || !IsAlive( other ) || !IsEnemyTeam( player.GetTeam(), other.GetTeam() ) ) continue
			if ( Distance2D( p, other.GetOrigin() ) < 1300.0 && fabs( p.z - other.GetOrigin().z ) < 512.0 ) nearby++
		}
		if ( nearby > 4 || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) ) continue
		array<vector> candidates = timeline == 0 ?
			[ <8826.71,-4588.15,-191.969>, <9168.32,-4092.01,-264.346>, <9844.88,-4488.21,-163.552> ] :
			[ <8402.39,-4322.02,11400>, <9464.35,-4661.92,11328>, <9659.94,-3814.66,11400> ]
		int wanted = 4 - admitted[timeline]
		if ( wanted > 2 ) wanted = 2
		array<vector> seats
		foreach ( vector candidate in candidates )
		{
			if ( Distance2D( p, candidate ) < 650.0 || !CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, 144.0 ) ) continue
			TraceResults trace = TraceLine( player.EyePosition(), candidate + <0,0,40>, player, TRACE_MASK_BLOCKLOS, TRACE_COLLISION_GROUP_NONE )
			if ( trace.startSolid || trace.fraction >= 0.98 ) continue // Real occlusion, not merely behind the camera.
			seats.append( candidate )
			if ( seats.len() >= wanted ) break
		}
		if ( seats.len() < wanted ) continue
		array<string> classes
		array<string> weapons
		foreach ( vector seat in seats )
		{
			classes.append( "npc_soldier" )
			weapons.append( "mp_weapon_car" )
		}
		int made = CampaignEnemyMultiplier_SpawnPlacedGroundGroup( seats, classes, weapons, phase,
			<96,96,48>, false, 144.0, 0.3, 0.5, "effect_sphere_followup_" + timeline + "_" + admitted[timeline], false, true, 2, true, false )
		admitted[timeline] += made
		nextWave[timeline] = Time() + ( made > 0 ? 12.0 : 2.0 )
		printt( "[CampaignSphereWave] timeline", timeline, "admitted", made, "total", admitted[timeline], "time", Time() )
	}
}

bool function CampaignEnemyMultiplier_WaitForSpherePreload()
{
	const string phase = "effect_spoke_sphere"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 4, phase ) )
		return false
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
			return true
		wait 0.25
	}
	return false
}

void function CampaignEnemyMultiplier_SphereRoomCombat( entity npc, string phase, bool moving )
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	vector seat = npc.GetOrigin()
	table state = expect table( npc.s )
	bool cornerRunner = "campaignEffectCornerRush" in state && expect bool( state["campaignEffectCornerRush"] )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL )
	npc.DisableNPCFlag( NPC_ALLOW_INVESTIGATE )
	npc.AssaultSetGoalRadius( 32 )
	npc.AssaultSetFightRadius( 96 )
	npc.AssaultSetArrivalTolerance( 32 )
	npc.AssaultPoint( seat )
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && GetCurrentStartPointIndex() >= 5
			&& players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			vector playerOrigin = players[0].GetOrigin()
			// Keep the present room populated locally; past attackers resume their
			// original pressure as soon as the player enters that timeline.
			if ( ( seat.z > 5000 ) == ( playerOrigin.z > 5000 )
				&& ( cornerRunner ? Distance2DSqr( seat, playerOrigin ) <= 1000000.0 :
					( seat.z > 5000 || Distance2DSqr( seat, playerOrigin ) <= 810000.0 ) ) )
			{
				npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
				npc.SetEnemy( players[0] )
				CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
				if ( cornerRunner && moving )
					thread CampaignEnemyMultiplier_EffectPilotCombat( npc, phase, true, seat, 1000.0, 0.0 )
				else if ( moving )
					thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
				else
					thread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, phase )
				return
			}
		}
		wait 0.25
	}
}

void function CampaignEnemyMultiplier_SpherePresentDrone( vector origin )
{
	const string phase = "effect_spoke_sphere"
	if ( !file.abyssDroneReady || !CampaignEnemyMultiplier_WaitForSpherePreload() )
		return
	// Try only this marked air column, never another room or timeline.
	array<vector> candidates = [ origin, origin - <0, 0, 64>, origin - <0, 0, 128> ]
	foreach ( vector candidate in candidates )
	{
		TraceResults clearance = TraceHull( candidate, candidate + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>, null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( !clearance.startSolid && clearance.fraction == 1.0 && CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, 192.0 ) )
		{
			CampaignEnemyMultiplier_SpawnTraversalDrone( candidate, phase )
			return
		}
	}
	printt( "[CampaignSeptember19] blocked present drone column", origin )
}

// October 21: prepare real actors before their encounter, then release combat.
// No native actor, BT threat setting or timeline freeze ownership is changed.
bool function CampaignEnemyMultiplier_IsEffectHumanMixPhase( string phase )
{
	return GetMapName() == "sp_hub_timeshift" && ( phase == "effect_lecture_labs"
		|| phase == "effect_lecture_threshold" || phase == "effect_lecture_exit" || phase == "effect_campus" || phase == "effect_campus_threshold"
		|| phase == "effect_corpse_outer" || phase == "effect_corpse_descent" || phase == "effect_corpse_lobby"
		|| phase == "effect_helmet_return" || phase == "effect_zipline" || phase == "effect_bt_dialogue" )
}

int function CampaignEnemyMultiplier_EffectNextHumanRole( string phase )
{
	// Per-phase rotation makes nearby groups mixed even when authored coordinates
	// share a grid. Rejected attempts may advance it, but never change the budget.
	int role = phase in file.effectRoleNextByPhase ? file.effectRoleNextByPhase[phase] : 0
	file.effectRoleNextByPhase[phase] <- ( role + 1 ) % 6
	return role
}

bool function CampaignEnemyMultiplier_EffectLectureChoke( vector point )
{
	// Notes 14299/14303/14326: the east-side turn, not the entire Lecture Halls.
	return GetMapName() == "sp_hub_timeshift" && GetCurrentStartPointIndex() == 0
		&& point.x > 500.0 && point.x < 1750.0 && point.y < -7650.0 && point.y > -8800.0
		&& point.z > 700.0 && point.z < 1100.0
}

bool function CampaignEnemyMultiplier_EffectLecturePursuitAllowed( entity npc, entity player )
{
	table state = expect table( npc.s )
	int role = "campaignEffectRole" in state ? expect int( state["campaignEffectRole"] ) : -1
	if ( role != 2 && role != 3 ) return false // Shotgun / R97 advance; rifles/captain/marksman fire locally.
	float distance = Distance2D( npc.GetOrigin(), player.GetOrigin() )
	if ( distance > 1800.0 ) return false
	bool cornerRush = "campaignEffectCornerRush" in state && expect bool( state["campaignEffectCornerRush"] )
	int ahead = 0
	foreach ( entity other in file.spawnedEnemies )
	{
		if ( other == npc || !IsValid( other ) || !IsAlive( other ) ) continue
		table otherState = expect table( other.s )
		if ( !( "campaignEffectLectureMover" in otherState ) || !expect bool( otherState["campaignEffectLectureMover"] ) ) continue
		if ( "campaignEffectHeld" in otherState && expect bool( otherState["campaignEffectHeld"] ) ) continue
		if ( fabs( other.GetOrigin().z - player.GetOrigin().z ) > 384.0 ) continue
		int otherRole = "campaignEffectRole" in otherState ? expect int( otherState["campaignEffectRole"] ) : -1
		if ( otherRole != 2 && otherRole != 3 ) continue
		float otherDistance = Distance2D( other.GetOrigin(), player.GetOrigin() )
		if ( otherDistance > 1800.0 ) continue
		bool otherCornerRush = "campaignEffectCornerRush" in otherState && expect bool( otherState["campaignEffectCornerRush"] )
		if ( ( otherCornerRush && !cornerRush ) || ( otherCornerRush == cornerRush
			&& ( otherDistance < distance || ( otherDistance == distance && other.GetEntIndex() < npc.GetEntIndex() ) ) ) ) ahead++
		if ( ahead >= 2 ) return false
	}
	return true
}

bool function CampaignEnemyMultiplier_IsEffectPilotPhase( string phase )
{
	return phase == "effect_corpse_outer" || phase == "effect_corpse_descent" || phase == "effect_corpse_lobby"
}

// Follow-up notes 14299-14323: route gates retain the finite enemy budgets.
// Native actors are counted for pressure, never retargeted or modified here.
bool function CampaignEnemyMultiplier_EffectPreparedPassed( CampaignAbyssReplayMark mark, entity player )
{
	vector p = player.GetOrigin()
	if ( GetCurrentStartPointIndex() != mark.stage || ( p.z > 5000 ) != ( mark.origin.z > 5000 ) ) return false
	if ( mark.stage == 0 ) return mark.origin.y > p.y + 320.0 && mark.origin.z > p.z - 384.0
	if ( mark.stage == 2 ) return mark.origin.y < p.y - 320.0 && mark.origin.z > p.z - 384.0
	if ( mark.stage == 3 ) return mark.origin.x > p.x + 320.0 && p.x < 600.0
	return false
}

bool function CampaignEnemyMultiplier_EffectForwardOrigin( entity player, vector point, string phase )
{
	if ( GetMapName() != "sp_hub_timeshift" ) return true
	vector p = player.GetOrigin()
	if ( phase == "effect_lecture_labs" || phase == "effect_lecture_exit" ) return point.y <= p.y + 96.0
	if ( phase == "effect_helmet_return" )
	{
		// Helmet -> west through the lobby -> north to BT; looking backwards
		// must not turn the exited building into a new reinforcement entrance.
		if ( p.x > -1200.0 ) return point.x <= p.x + 96.0
		return point.x <= -900.0 && point.y >= p.y - 96.0
	}
	if ( CampaignEnemyMultiplier_IsEffectPilotPhase( phase ) ) return point.y >= p.y - 96.0
	return true
}

bool function CampaignEnemyMultiplier_EffectPeakReliefArea( vector point )
{
	// Lower outdoor fight, including note 14364 at < -1936.89,-2720.35,-1383.97>.
	// The old y < -3000 cutoff excluded the very peak the user marked.
	bool lowerCourtyard = point.x > -3300.0 && point.x < -900.0
		&& point.y > -4500.0 && point.y < -1400.0
		&& point.z > -1800.0 && point.z < -1100.0
	// Note 17104: include the connected lower stairs, not the upper campus.
	bool courtyardStairs = point.x > -3400.0 && point.x < -2100.0
		&& point.y > -5600.0 && point.y < -4000.0
		&& point.z >= -1100.0 && point.z < -700.0
	return lowerCourtyard || courtyardStairs
}

bool function CampaignEnemyMultiplier_EffectReliefBattle( string phase, vector playerOrigin )
{
	return GetMapName() == "sp_hub_timeshift" && GetCurrentStartPointIndex() == 2
		&& ( phase == "effect_corpse_outer" || phase == "effect_corpse_lobby" )
		&& CampaignEnemyMultiplier_EffectPeakReliefArea( playerOrigin )
}

int function CampaignEnemyMultiplier_EffectCrowdCount( entity player, bool dialogue = false )
{
	if ( !dialogue && !CampaignEnemyMultiplier_EffectPeakReliefArea( player.GetOrigin() ) ) return 0
	if ( !dialogue && Time() < file.effectPressureNextSample ) return file.effectPressureSample
	file.effectPressureNextSample = Time() + 0.5
	file.effectPressureSample = 0
	foreach ( entity other in GetNPCArray() )
	{
		if ( !IsValid( other ) || !IsAlive( other ) || !IsEnemyTeam( player.GetTeam(), other.GetTeam() ) ) continue
		if ( !dialogue && !CampaignEnemyMultiplier_EffectPeakReliefArea( other.GetOrigin() ) ) continue
		float verticalRange = player.GetOrigin().z >= -1100.0 ? 768.0 : 384.0
		if ( fabs( other.GetOrigin().z - player.GetOrigin().z ) > verticalRange || Distance2D( other.GetOrigin(), player.GetOrigin() ) > 1800.0 ) continue
		table otherState = expect table( other.s )
		if ( "campaignEffectHeld" in otherState && expect bool( otherState["campaignEffectHeld"] ) ) continue
		file.effectPressureSample++
	}
	return file.effectPressureSample
}

entity function CampaignEnemyMultiplier_EffectNearbyReliefTitan( entity npc, entity player, string phase )
{
	if ( phase == "effect_bt_dialogue" )
	{
		// Note 17343: share pressure only during the existing talk encounter.
		if ( GetMapName() != "sp_hub_timeshift" || GetCurrentStartPointIndex() < 3
			|| GetCurrentStartPointIndex() > 4 || !Flag( "BTStartsHologram" ) || Flag( "BTthrowsJavelin" ) ) return null
		if ( player.GetOrigin().z > -1100.0 || npc.GetOrigin().z > -1100.0 ) return null
	}
	else if ( !CampaignEnemyMultiplier_EffectReliefBattle( phase, player.GetOrigin() )
		|| !CampaignEnemyMultiplier_EffectReliefBattle( phase, npc.GetOrigin() ) ) return null
	entity titan = player.GetPetTitan() // The native mission's BT, not an arbitrary friendly Titan.
	if ( !IsValid( titan ) || !IsAlive( titan ) || titan.GetTeam() != player.GetTeam() ) return null
	bool onCourtyardStairs = player.GetOrigin().z >= -1100.0
	if ( Distance2D( titan.GetOrigin(), player.GetOrigin() ) > ( onCourtyardStairs ? 2400.0 : 1500.0 )
		|| fabs( titan.GetOrigin().z - player.GetOrigin().z ) > ( onCourtyardStairs ? 768.0 : 320.0 ) ) return null
	if ( Distance2D( titan.GetOrigin(), npc.GetOrigin() ) > 2000.0 || !npc.CanSee( titan ) ) return null
	return titan
}

bool function CampaignEnemyMultiplier_EffectReliefWindow( float clockStart, float now, int pressure, int threshold = 10 )
{
	// Ten or fewer released local enemies: ordinary Pilot targeting. Above that,
	// each extra enemy adds 1.25s of BT focus per independently phased 15s cycle.
	// 14 enemies = one-third BT focus; 18+ = two-thirds, never everyone forever.
	if ( pressure <= threshold ) return false
	float btSeconds = min( 10.0, ( pressure - threshold ) * 1.25 )
	return ( now - clockStart ) % 15.0 >= 15.0 - btSeconds
}

string function CampaignEnemyMultiplier_EffectRoleWeapon( int seed )
{
	int role = seed % 6
	if ( role == 0 ) return "mp_weapon_car"
	if ( role == 2 ) return "mp_weapon_shotgun"
	if ( role == 3 ) return "mp_weapon_r97"
	if ( role == 4 ) return "mp_weapon_vinson"
	return "mp_weapon_rspn101"
}

bool function CampaignEnemyMultiplier_EffectVisibleBirth( entity player, vector point )
{
	if ( ( point.z > 5000 ) != ( player.GetOrigin().z > 5000 ) )
		return false
	if ( Distance( player.GetOrigin(), point ) < 192.0 )
		return true
	vector direction = point + <0,0,40> - player.EyePosition()
	if ( DotProduct( Normalize( direction ), player.GetViewVector() ) < -0.1 )
		return false
	TraceResults view = TraceLine( player.EyePosition(), point + <0,0,40>, player, TRACE_MASK_BLOCKLOS, TRACE_COLLISION_GROUP_NONE )
	return !view.startSolid && view.fraction >= 0.98
}

bool function CampaignEnemyMultiplier_EffectCampusRushSeat( string anchor )
{
	return anchor == "effect_campus_02_mobile_1" || anchor == "effect_campus_03_mobile_0"
		|| anchor == "effect_campus_03_mobile_1" || anchor == "effect_campus_03_mobile_2"
		|| anchor == "effect_survey2_hub_sp1_02_mobile_0" || anchor == "effect_survey2_hub_sp1_02_mobile_1"
}

vector function CampaignEnemyMultiplier_EffectCampusMovingOrigin( string anchor, vector original )
{
	// 14353's six guards: preserve identities/count, move off disconnected
	// lower-ramp nav islands. Both lanes below were floor/body/nav checked live,
	// including reachability back to the marked overlook. Saved marks unchanged.
	if ( anchor == "effect_campus_02_mobile_1" ) return < -1750,-8500,577.896>
	if ( anchor == "effect_campus_03_mobile_0" ) return < -1930,-8500,578.285>
	if ( anchor == "effect_campus_03_mobile_1" ) return < -1750,-8350,555.436>
	if ( anchor == "effect_campus_03_mobile_2" ) return < -1930,-8350,555.964>
	if ( anchor == "effect_survey2_hub_sp1_02_mobile_0" ) return < -1750,-8200,532.976>
	if ( anchor == "effect_survey2_hub_sp1_02_mobile_1" ) return < -1930,-8200,533.642>
	return original
}

void function CampaignEnemyMultiplier_QueueEffectMark( int id, string phase, string anchor, vector origin,
	vector approach, float radius, bool mobile, bool repair = false, float delay = 0.0 )
{
	// User-requested temporary removal after graphical reports 14311/14317.
	// Match stable authored identity, not session-only M283/M313 entity IDs.
	// Retain source coordinates and companion slot indices for later recovery.
	if ( id == 14296 || anchor == "effect_survey2_hub_sp2_01_mobile_0" ) return
	// REMOVE14386 directly identified this seat; keep companion indices intact.
	if ( anchor == "effect_survey2_hub_sp1_02_mobile_1" ) return
	// 21973 and 21974 both selected M14. Preserve the other slot numbers.
	if ( anchor == "effect_october_14269" || anchor == "effect_survey2_hub_sp1_02_mobile_2"
		|| anchor == "effect_stair_ingress_5" || anchor == "effect_followup_14329" ) return
	// User request: remove M33, the repeatedly distorted actor beside the flyer
	// crash-site scene (note 14421 and both October 23 runs). Its replacement on the
	// neighbouring seat distorted too, so this two-seat wave is retired; indices kept.
	if ( anchor == "effect_corpse_survey_outer_01_mobile_0" || anchor == "effect_corpse_survey_outer_01_mobile_1" ) return
	// User request: also remove this seat (M73 in note 14394, M23 in the 19:04 run);
	// it distorted repeatedly as well.
	if ( anchor == "effect_followup_14312" ) return
	// Note 14343: retire the six right-hand bush attackers, not saved marks.
	// The two recorded follow-up seats and four forward left posts remain.
	if ( id >= 442750 && id <= 442755 ) return
	// Note 17240: remove the two lecture-door guards behind the Pilot after
	// the campus time-jump. Keep authored coordinates and other campus actors.
	if ( id == 14264 || id == 14266 ) return
	// Audited standalone removals: 17374/17255 and 16995/17142 respectively.
	if ( id == 14267 || id == 14281 ) return
	if ( anchor == "effect_survey2_hub_sp1_01_mobile_0" || anchor == "effect_survey2_hub_sp5_01_mobile_0" ) return
	CampaignAbyssReplayMark mark
	mark.id = id
	mark.stage = phase == "effect_helmet_return" ? 3 : ( phase == "effect_campus" ? 1 : ( CampaignEnemyMultiplier_IsEffectPilotPhase( phase ) ? 2 : 0 ) )
	if ( id == 14264 || id == 14266 ) phase = "effect_lecture_threshold"
	if ( phase == "effect_campus" && origin.y > -7500.0 ) phase = "effect_campus_threshold"
	if ( phase == "effect_campus" || phase == "effect_campus_threshold" )
		origin = CampaignEnemyMultiplier_EffectCampusMovingOrigin( anchor, origin )
	mark.phase = phase
	mark.anchor = anchor
	mark.origin = origin
	mark.approach = approach
	mark.mobile = mobile
	if ( phase == "effect_corpse_descent" ) mark.mobile = false // Fire ahead from posts; do not rush behind the drop.
	mark.repair = repair
	mark.releaseRadius = radius
	if ( mark.stage == 0 && id != 14237 && id != 14238 && id != 14264 && id != 14266 && radius > 420.0 )
		mark.releaseRadius = 420.0 // Keep later lecture pockets from all rushing the first choke.
	mark.releaseDelay = delay
	mark.weapon = id % 3 == 0 ? "mp_weapon_car" : "mp_weapon_rspn101"
	file.effectPreparedQueue.append( mark )
}

void function CampaignEnemyMultiplier_QueueEffectWave( string phase, string anchor, vector approach, float radius,
	array<vector> mobile, array<vector> anchored )
{
	// Note 14353 replaces the later ramp trigger: these visible guards must
	// advance as the Pilot reaches the marked overlook, not halfway down it.
	if ( phase == "effect_campus" && approach.y > -9500 )
	{
		approach = < -1790.07,-8929.7,628.031>
		radius = 200.0
	}
	foreach ( int index, vector point in mobile )
		CampaignEnemyMultiplier_QueueEffectMark( file.effectPreparedNextId++, phase, anchor + "_mobile_" + index, point, approach, radius, true )
	foreach ( int index, vector point in anchored )
		CampaignEnemyMultiplier_QueueEffectMark( file.effectPreparedNextId++, phase, anchor + "_anchored_" + index, point, approach, radius, false )
}

bool function CampaignEnemyMultiplier_EffectOpeningPreloadAllowed( CampaignAbyssReplayMark mark, entity player )
{
	// Only the two surveyed seats visible immediately after the native vent
	// landing. Weapon disable + height identify the intro, not later gameplay.
	return GetMapName() == "sp_hub_timeshift" && GetCurrentStartPointIndex() == 0
		&& ( mark.id == 14237 || mark.id == 14238 ) && Time() < 8.0
		&& IsValid( player ) && IsAlive( player ) && !player.IsTitan()
		&& player.IsWeaponDisabled() && player.GetOrigin().z > mark.origin.z + 512.0
}

void function CampaignEnemyMultiplier_EffectOpeningPreload()
{
	while ( GetMapName() == "sp_hub_timeshift" && GetCurrentStartPointIndex() == 0 && Time() < 8.0 )
	{
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.05
			continue
		}
		entity player = players[0]
		if ( !player.IsWeaponDisabled() && IsValid( player.GetActiveWeapon() ) )
			return // A restored, already-playable checkpoint retains normal visibility guards.
		bool pendingOpening = false
		for ( int index = 0; index < file.effectPreparedQueue.len(); index++ )
		{
			CampaignAbyssReplayMark mark = file.effectPreparedQueue[index]
			if ( mark.id != 14237 && mark.id != 14238 ) continue
			pendingOpening = true
			if ( !CampaignEnemyMultiplier_EffectOpeningPreloadAllowed( mark, player )
				|| file.effectPreparedPending >= 4 || !CampaignEnemyMultiplier_CanSpawnExtra( mark.phase )
				|| !CampaignEnemyMultiplier_IsSpawnAreaClear( mark.origin, 48.0, 128.0 ) ) continue
			file.effectPreparedQueue.remove( index )
			index--
			file.effectPreparedPending++
			printt( "[CampaignEffectPrepared] opening_preload", mark.id, "time", Time() )
			thread CampaignEnemyMultiplier_AbyssReplaySpawn( mark, player, mark.phase, true )
		}
		if ( !pendingOpening ) return
		wait 0.05
	}
}

void function CampaignEnemyMultiplier_EffectPreparedController()
{
	// Only the two opening posts are prepared during the concealed native drop.
	// All other actors retain the playable-Pilot gate from the crash correction.
	CampaignEnemyMultiplier_EffectOpeningPreload()
	if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( "effect_corpse_outer" ) )
		return
	while ( GetMapName() == "sp_hub_timeshift" && GetCurrentStartPointIndex() <= 3 )
	{
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		for ( int index = 0; index < file.effectPreparedQueue.len(); index++ )
		{
			// Note 14809: admit nearby lecture seats before distant held actors
			// consume the cap. Selection is bounded by the existing pending limit.
			if ( GetCurrentStartPointIndex() == 0 && file.effectPreparedPending < 4
				&& CampaignEnemyMultiplier_CanSpawnExtra( "effect_lecture_labs" ) )
			{
				int nearest = index
				for ( int candidate = index + 1; candidate < file.effectPreparedQueue.len(); candidate++ )
					if ( Distance2D( player.GetOrigin(), file.effectPreparedQueue[candidate].origin )
						< Distance2D( player.GetOrigin(), file.effectPreparedQueue[nearest].origin ) ) nearest = candidate
				CampaignAbyssReplayMark swap = file.effectPreparedQueue[index]
				file.effectPreparedQueue[index] = file.effectPreparedQueue[nearest]
				file.effectPreparedQueue[nearest] = swap
			}
			CampaignAbyssReplayMark mark = file.effectPreparedQueue[index]
			if ( CampaignEnemyMultiplier_ShouldCancelPhase( mark.phase ) )
			{
				printt( "[CampaignEffectPrepared] expired", mark.anchor )
				file.effectPreparedQueue.remove( index )
				index--
				continue
			}
			if ( mark.stage > GetCurrentStartPointIndex() + 1 || Distance2D( player.GetOrigin(), mark.origin ) > 3600.0 )
				continue
			float distance = Distance2D( player.GetOrigin(), mark.origin )
			if ( CampaignEnemyMultiplier_EffectPreparedPassed( mark, player ) )
			{
				printt( "[CampaignEffectPrepared] skipped_route_passed", mark.anchor )
				file.effectPreparedQueue.remove( index )
				index--
				continue
			}
			if ( mark.closestPlayerDistance < 400.0 && distance > 900.0 )
			{
				printt( "[CampaignEffectPrepared] skipped_passed", mark.anchor )
				file.effectPreparedQueue.remove( index )
				index--
				continue
			}
			if ( distance < mark.closestPlayerDistance ) mark.closestPlayerDistance = distance
			if ( CampaignEnemyMultiplier_EffectVisibleBirth( player, mark.origin ) )
				continue // A live cap or late checkpoint must never turn into visible births.
			if ( file.effectPreparedPending >= 4 || CampaignEnemyMultiplier_GetLiveExtraCount() + file.effectPreparedPending >= 52
				|| !CampaignEnemyMultiplier_CanSpawnExtra( mark.phase )
				|| !CampaignEnemyMultiplier_IsSpawnAreaClear( mark.origin, 48.0, 128.0 ) )
				continue // Deferred, never consumed by a temporary capacity/overlap block.
			file.effectPreparedQueue.remove( index )
			index--
			file.effectPreparedPending++
			thread CampaignEnemyMultiplier_AbyssReplaySpawn( mark, player, mark.phase, true )
		}
		wait 0.25
	}
}

int function CampaignEnemyMultiplier_EffectActiveCount( entity player )
{
	int count = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || ( npc.GetOrigin().z > 5000 ) != ( player.GetOrigin().z > 5000 ) )
			continue
		table state = expect table( npc.s )
		if ( "campaignEffectHeld" in state && expect bool( state["campaignEffectHeld"] ) )
			continue
		count++
	}
	return count
}

int function CampaignEnemyMultiplier_EffectEarlyLectureActiveCount()
{
	int count = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) ) continue
		table state = expect table( npc.s )
		if ( !( "campaignEffectEarlyLecture" in state ) || !expect bool( state["campaignEffectEarlyLecture"] ) ) continue
		if ( "campaignEffectHeld" in state && expect bool( state["campaignEffectHeld"] ) ) continue
		count++
	}
	return count
}

vector ornull function CampaignEnemyMultiplier_EffectAdvanceGoal( entity npc, entity player )
{
	// A random 192..600-unit ring can pick the actor's current firing post or
	// another room. These authored runners need a reachable goal at the Pilot.
	vector ornull goal = NavMesh_ClampPointForAI( player.GetOrigin(), npc )
	if ( goal == null ) return null
	vector point = expect vector( goal )
	if ( Distance2D( point, player.GetOrigin() ) > 128.0
		|| fabs( point.z - player.GetOrigin().z ) > 96.0
		|| Distance2D( point, npc.GetOrigin() ) < 96.0
		|| !NavMesh_IsPosReachableForAI( npc, point ) ) return null
	return point
}

// Existing prepared infantry only. Story handoffs, platforms, ship actors and
// dedicated corner/campus rushers keep their own movement controllers.
bool function CampaignEnemyMultiplier_ProgressPhase( string phase )
{
	return GetMapName() == "sp_hub_timeshift" && ( phase == "effect_lecture_labs"
		|| phase == "effect_lecture_exit" || phase == "effect_campus"
		|| phase == "effect_corpse_outer" || phase == "effect_corpse_lobby" )
}

CampaignAdvanceState function CampaignEnemyMultiplier_CreateAdvanceState( entity npc, string phase, bool mobile, int role, bool dedicatedRush )
{
	CampaignAdvanceState state
	state.npc = npc
	state.phase = phase
	state.enabled = CampaignEnemyMultiplier_ProgressPhase( phase ) && !dedicatedRush
	state.mobile = mobile && role != 4 && role != 5
	state.minimumRange = role == 2 ? 256.0 : ( role == 3 ? 320.0 : 360.0 )
	if ( state.enabled ) file.advanceStates.append( state )
	return state
}

bool function CampaignEnemyMultiplier_ProgressContact( entity npc, entity player )
{
	if ( !IsValid( npc ) || !IsAlive( npc ) || !IsEnemyTeam( npc.GetTeam(), player.GetTeam() )
		|| fabs( npc.GetOrigin().z - player.GetOrigin().z ) > 160.0
		|| Distance2D( npc.GetOrigin(), player.GetOrigin() ) > 1600.0 ) return false
	if ( npc.CanSee( player ) ) return true
	// Held sensing cannot be the only way to qualify for release. Visible nearby
	// guards can respond; an existing fighter also keeps contact when turning.
	// Never use this fallback to awaken a new threat behind the player's back.
	if ( Distance2D( npc.GetOrigin(), player.GetOrigin() ) > 1000.0 ) return false
	if ( npc.GetEnemy() != player )
	{
		vector toNPC = npc.EyePosition() - player.EyePosition()
		if ( DotProduct( Normalize( toNPC ), player.GetViewVector() ) < 0.25 ) return false
	}
	TraceResults sight = TraceLine( npc.EyePosition(), player.EyePosition(), [npc, player], TRACE_MASK_BLOCKLOS, TRACE_COLLISION_GROUP_NONE )
	return !sight.startSolid && sight.fraction >= 0.98
}

bool function CampaignEnemyMultiplier_NearestProgressThreat( entity npc, entity player )
{
	float distance = Distance2D( npc.GetOrigin(), player.GetOrigin() )
	if ( distance > 1000.0 || !CampaignEnemyMultiplier_ProgressContact( npc, player ) ) return false
	int closer = 0
	foreach ( entity other in GetNPCArray() )
	{
		if ( other == npc || !IsValid( other ) || !IsAlive( other ) ) continue
		float otherDistance = Distance2D( other.GetOrigin(), player.GetOrigin() )
		if ( otherDistance > distance || ( otherDistance == distance && other.GetEntIndex() > npc.GetEntIndex() ) ) continue
		if ( CampaignEnemyMultiplier_ProgressContact( other, player ) ) closer++
		if ( closer >= 3 ) return false
	}
	return true
}

void function CampaignEnemyMultiplier_WatchAdvanceFront( CampaignAdvanceFront front )
{
	table result = WaitSignal( front.npc, "OnDeath", "OnDestroy" )
	front.died = expect string( result.signal ) == "OnDeath"
	front.ended = true
}

array<CampaignAdvanceFront> function CampaignEnemyMultiplier_FindAdvanceFront( entity npc, entity player )
{
	array<CampaignAdvanceFront> result
	vector fromPlayer = npc.GetOrigin() - player.GetOrigin()
	fromPlayer.z = 0.0
	float distance = Length( fromPlayer )
	if ( distance < 400.0 || distance > 1600.0 ) return result
	vector direction = Normalize( fromPlayer )
	foreach ( entity other in GetNPCArray() )
	{
		if ( other == npc || !IsValid( other ) || !IsAlive( other )
			|| other.GetEnemy() != player || !CampaignEnemyMultiplier_ProgressContact( other, player ) ) continue
		vector offset = other.GetOrigin() - player.GetOrigin()
		offset.z = 0.0
		float along = DotProduct( offset, direction )
		if ( along < 96.0 || along > distance - 128.0 || Length( offset - direction * along ) > 240.0 ) continue
		if ( !NavMesh_IsPosReachableForAI( npc, other.GetOrigin() ) ) continue
		if ( !( other in file.advanceFronts ) )
		{
			CampaignAdvanceFront front
			front.npc = other
			file.advanceFronts[other] <- front
			thread CampaignEnemyMultiplier_WatchAdvanceFront( front )
		}
		result.append( file.advanceFronts[other] )
		if ( result.len() >= 8 ) break
	}
	return result
}

void function CampaignEnemyMultiplier_AdvanceReason( CampaignAdvanceState state, entity player, string reason )
{
	if ( !CAMPAIGN_SPAWN_DIAGNOSTICS_ENABLED ) return
	if ( reason == state.lastReason && Time() < state.nextLog ) return
	state.lastReason = reason
	state.nextLog = Time() + 10.0
	printt( "[CampaignAdvance] entity", state.npc.GetEntIndex(), "phase", state.phase, "reason", reason,
		"time", Time(), "origin", state.npc.GetOrigin(), "goal", state.goal,
		"distance", Distance2D( state.npc.GetOrigin(), player.GetOrigin() ), "front_count", state.front.len(), "nearest", state.nearest )
}

vector ornull function CampaignEnemyMultiplier_HalfwayAdvanceGoal( entity npc, entity player, float minimumRange )
{
	float distance = Distance2D( npc.GetOrigin(), player.GetOrigin() )
	if ( distance < minimumRange + 128.0 ) return null
	float remaining = max( minimumRange, distance * 0.5 )
	vector wanted = player.GetOrigin() + ( npc.GetOrigin() - player.GetOrigin() ) * ( remaining / distance )
	vector ornull nav = NavMesh_ClampPointForAI( wanted, npc )
	if ( nav == null ) return null
	vector point = expect vector( nav )
	if ( fabs( point.z - npc.GetOrigin().z ) > 96.0 || Distance2D( point, wanted ) > 128.0
		|| Distance2D( point, player.GetOrigin() ) < minimumRange
		|| Distance2D( point, player.GetOrigin() ) > distance - 96.0
		|| !NavMesh_IsPosReachableForAI( npc, point ) ) return null
	foreach ( entity other in GetNPCArray() )
		if ( other != npc && IsValid( other ) && IsAlive( other )
			&& fabs( other.GetOrigin().z - point.z ) < 96.0 && Distance2D( other.GetOrigin(), point ) < 128.0 ) return null
	return point
}

void function CampaignEnemyMultiplier_StopProgressAdvance( CampaignAdvanceState state )
{
	if ( !state.moving ) return
	state.moving = false
	state.npc.AssaultPoint( state.npc.GetOrigin() )
	state.npc.AssaultSetFightRadius( 600 )
}

void function CampaignEnemyMultiplier_UpdateProgressAdvance( CampaignAdvanceState state, entity player, bool released )
{
	if ( !state.enabled || Time() < state.nextCheck ) return
	state.nextCheck = Time() + 1.0
	entity npc = state.npc
	int requiredStage = state.phase == "effect_campus" ? 1 : ( state.phase == "effect_corpse_outer" || state.phase == "effect_corpse_lobby" ? 2 : 0 )
	if ( GetCurrentStartPointIndex() != requiredStage )
	{
		state.nearest = false
		CampaignEnemyMultiplier_StopProgressAdvance( state )
		state.armed = false
		state.front.clear()
		return
	}
	state.nearest = CampaignEnemyMultiplier_NearestProgressThreat( npc, player )
	if ( state.moving )
	{
		bool arrived = Distance2D( npc.GetOrigin(), state.goal ) <= 80.0
		bool lostContact = npc.GetEnemy() != player || !CampaignEnemyMultiplier_ProgressContact( npc, player ) || Distance2D( player.GetOrigin(), state.playerSample ) > 320.0
		if ( arrived || lostContact || Time() >= state.deadline || Distance2D( npc.GetOrigin(), player.GetOrigin() ) < state.minimumRange )
		{
			CampaignEnemyMultiplier_StopProgressAdvance( state )
			CampaignEnemyMultiplier_AdvanceReason( state, player, arrived ? "arrived" : ( lostContact ? "contact_changed" : "advance_stopped" ) )
		}
		return
	}
	if ( !state.mobile ) { CampaignEnemyMultiplier_AdvanceReason( state, player, "fixed_firing_role" ); return }
	if ( state.spent ) return // One advance per actor; never repeatedly halve the distance.
	if ( !state.armed )
	{
		state.front = CampaignEnemyMultiplier_FindAdvanceFront( npc, player )
		if ( state.front.len() == 0 ) { CampaignEnemyMultiplier_AdvanceReason( state, player, "no_front_group" ); return }
		state.armed = true
		state.playerSample = player.GetOrigin()
		CampaignEnemyMultiplier_AdvanceReason( state, player, "watching_front_group" )
	}
	if ( Distance2D( player.GetOrigin(), state.playerSample ) > 640.0 )
	{
		state.armed = false
		state.front.clear()
		CampaignEnemyMultiplier_AdvanceReason( state, player, "player_left_encounter" )
		return
	}
	foreach ( CampaignAdvanceFront front in state.front )
	{
		if ( front.ended && !front.died )
		{
			state.spent = true
			CampaignEnemyMultiplier_AdvanceReason( state, player, "front_removed_not_killed" )
			return
		}
		if ( !front.died ) { CampaignEnemyMultiplier_AdvanceReason( state, player, "front_still_fighting" ); return }
		if ( front.advances >= 2 )
		{
			state.spent = true
			CampaignEnemyMultiplier_AdvanceReason( state, player, "group_already_advanced" )
			return
		}
	}
	if ( !released || npc.GetEnemy() != player || !CampaignEnemyMultiplier_ProgressContact( npc, player ) )
	{ CampaignEnemyMultiplier_AdvanceReason( state, player, "waiting_for_contact" ); return }
	int moving = 0
	foreach ( CampaignAdvanceState other in file.advanceStates )
		if ( other.moving && IsValid( other.npc ) && IsAlive( other.npc )
			&& fabs( other.npc.GetOrigin().z - npc.GetOrigin().z ) < 160.0
			&& Distance2D( other.npc.GetOrigin(), npc.GetOrigin() ) < 1600.0 ) moving++
	if ( moving >= 2 ) { CampaignEnemyMultiplier_AdvanceReason( state, player, "two_already_advancing" ); return }
	vector ornull goal = CampaignEnemyMultiplier_HalfwayAdvanceGoal( npc, player, state.minimumRange )
	if ( goal == null ) { CampaignEnemyMultiplier_AdvanceReason( state, player, "no_safe_halfway_goal" ); return }
	state.spent = true
	state.advanced = true
	state.moving = true
	state.goal = expect vector( goal )
	state.playerSample = player.GetOrigin()
	state.deadline = Time() + 12.0
	foreach ( CampaignAdvanceFront front in state.front ) front.advances++
	npc.EnableNPCFlag( NPC_USE_SHOOTING_COVER )
	npc.AssaultSetGoalRadius( 64 )
	npc.AssaultSetArrivalTolerance( 48 )
	npc.AssaultSetFightRadius( 128 )
	npc.AssaultPointClamped( state.goal )
	CampaignEnemyMultiplier_AdvanceReason( state, player, "advance_halfway" )
}

int function CampaignEnemyMultiplier_EffectLobbyActiveCount()
{
	int count = 0
	foreach ( entity other in file.spawnedEnemies )
	{
		if ( !IsValid( other ) || !IsAlive( other ) ) continue
		table state = expect table( other.s )
		if ( !( "campaignEffectLobbyIngress" in state ) || !expect bool( state["campaignEffectLobbyIngress"] ) ) continue
		if ( "campaignEffectHeld" in state && expect bool( state["campaignEffectHeld"] ) ) continue
		count++
	}
	return count
}

void function CampaignEnemyMultiplier_EffectPilotCombat( entity npc, string phase, bool mobile,
	vector approach, float radius, float delay )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	OnThreadEnd( function() : ( npc ) { if ( IsValid( npc ) && IsAlive( npc ) ) npc.ClearEnemy() } )
	table state = expect table( npc.s )
	state["campaignEffectLectureMover"] <- mobile && ( phase == "effect_lecture_labs" || phase == "effect_lecture_exit" )
	bool earlyLecture = phase == "effect_lecture_labs" && npc.GetOrigin().x < 0.0
		&& npc.GetOrigin().y > -7750.0 && npc.GetOrigin().z > 700.0 && npc.GetOrigin().z < 1100.0
	state["campaignEffectEarlyLecture"] <- earlyLecture
	bool released = !( "campaignEffectHeld" in state )
	entity lockedPlayer = null
	float eligibleAt = -1.0
	bool missedRelease = false
	float nextGoal = 0.0
	bool lectureLocalPost = false
	bool lectureHeavyRetired = false
	bool campusRush = "campaignEffectCampusRush" in state && expect bool( state["campaignEffectCampusRush"] )
	bool cornerRush = "campaignEffectCornerRush" in state && expect bool( state["campaignEffectCornerRush"] )
	bool lobbyIngress = "campaignEffectLobbyIngress" in state && expect bool( state["campaignEffectLobbyIngress"] )
	bool authoredAdvance = lobbyIngress || cornerRush || phase == "effect_spoke_timeshift" || phase == "effect_bt_dialogue" // Explicit runners, not distributed firing posts.
	bool deviceHoldingDistance = false
	float nextAdvanceLog = 0.0
	vector lastAdvanceOrigin = npc.GetOrigin()
	float reliefClock = Time() - RandomFloatRange( 0.0, 15.0 )
	int role = "campaignEffectRole" in state ? expect int( state["campaignEffectRole"] ) : 0
	bool lectureHeavy = role == 5 && ( phase == "effect_lecture_labs" || phase == "effect_lecture_exit" )
	CampaignAdvanceState progress = CampaignEnemyMultiplier_CreateAdvanceState( npc, phase, mobile, role, authoredAdvance || campusRush )
	if ( lectureHeavy ) mobile = false // Captains keep their front-facing post.
	npc.SetLookDistOverride( lobbyIngress ? 1000 : 5000 )
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			CampaignEnemyMultiplier_StopProgressAdvance( progress )
			progress.armed = false
			progress.front.clear()
			progress.nearest = false
			if ( IsValid( lockedPlayer ) ) npc.ClearEnemy()
			lockedPlayer = null
			wait 0.25
			continue
		}
		entity player = players[0]
		bool sameTimeline = ( npc.GetOrigin().z > 5000 ) == ( player.GetOrigin().z > 5000 )
		if ( !sameTimeline || player.IsTitan() )
		{
			CampaignEnemyMultiplier_StopProgressAdvance( progress )
			progress.armed = false
			progress.front.clear()
			progress.nearest = false
			if ( IsValid( lockedPlayer ) ) npc.ClearEnemy()
			lockedPlayer = null
			wait 0.25
			continue
		}
		if ( false || npc.IsFrozen() || player.IsWeaponDisabled() )
		{
			if ( player.IsWeaponDisabled() ) CampaignEnemyMultiplier_StopProgressAdvance( progress )
			wait 0.25
			continue
		}
		CampaignEnemyMultiplier_UpdateProgressAdvance( progress, player, released )
		bool keepContact = progress.nearest || ( progress.enabled && released && npc.CanSee( player ) )
		if ( keepContact )
		{
			if ( lectureHeavyRetired ) released = false
			lectureHeavyRetired = false
			missedRelease = false
		}
		// A preloaded captain is not a new birth, but a delayed/rear lock feels
		// like one. Once passed, keep it present and inert, never chase/re-lock.
		if ( lectureHeavy && !keepContact && player.GetOrigin().y < npc.GetOrigin().y - 320.0 )
			lectureHeavyRetired = true
		if ( lectureHeavyRetired )
		{
			if ( IsValid( lockedPlayer ) ) npc.ClearEnemy()
			lockedPlayer = null
			state["campaignEffectHeld"] <- true
			npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			wait 0.25
			continue
		}
		if ( !released )
		{
			// Pending-queue checks alone miss already-created, held actors. If the
			// Pilot has passed this seat, never wake it behind them. Retire it only
			// out of sight and away from the player, not in front of their eyes.
			if ( !progress.nearest && !CampaignEnemyMultiplier_EffectForwardOrigin( player, npc.GetOrigin(), phase ) ) missedRelease = true
			if ( missedRelease )
			{
				if ( Distance2D( npc.GetOrigin(), player.GetOrigin() ) > 900.0
					&& !CampaignEnemyMultiplier_EffectVisibleBirth( player, npc.GetOrigin() ) )
				{
					printt( "[CampaignEffectPrepared] retired_missed_release", npc.GetEntIndex(), phase )
					CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_EffectPilotCombat" )
					npc.Destroy()
					return
				}
				wait 0.25
				continue
			}
			bool descentPost = phase == "effect_corpse_descent"
			if ( ( CampaignEnemyMultiplier_IsEffectPilotPhase( phase ) && GetCurrentStartPointIndex() < 2 )
				|| ( phase == "effect_helmet_return" && GetCurrentStartPointIndex() < 3 )
				|| fabs( npc.GetOrigin().z - player.GetOrigin().z ) > ( descentPost ? 900.0 : 384.0 ) )
			{ wait 0.25; continue }
			if ( !progress.nearest && ( Distance2D( player.GetOrigin(), approach ) > radius || CampaignEnemyMultiplier_EffectActiveCount( player ) >= 20 ) )
			{
				eligibleAt = -1.0
				wait 0.25
				continue
			}
			if ( eligibleAt < 0.0 ) eligibleAt = Time()
			if ( !progress.nearest && Time() - eligibleAt < delay ) { wait 0.25; continue }
			// The first six previously woke within 0.6 seconds. Keep their seats,
			// but release one every two seconds with at most three of them active.
			if ( earlyLecture && !progress.nearest && ( Time() < file.effectEarlyLectureNextRelease
				|| CampaignEnemyMultiplier_EffectEarlyLectureActiveCount() >= 3 ) ) { wait 0.25; continue }
			if ( earlyLecture ) file.effectEarlyLectureNextRelease = Time() + 2.0
			// Note 17286: two existing lobby guards approach at once. A guard
			// already close and visible must still defend itself if walked up to.
			if ( lobbyIngress && CampaignEnemyMultiplier_EffectLobbyActiveCount() >= 2
				&& !( Distance2D( npc.GetOrigin(), player.GetOrigin() ) <= 600.0 && npc.CanSee( player ) ) )
			{ wait 0.25; continue }
			if ( descentPost && Time() < file.effectDescentNextRelease ) { wait 0.25; continue }
			if ( descentPost ) file.effectDescentNextRelease = Time() + 1.0
			state["campaignEffectHeld"] = false
			npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			// Keep animation speed valid even for a fixed firing post. The local
			// assault goal, not a zero movement multiplier, owns the hold.
			npc.SetNPCMoveSpeedScale( 1.0 )
			if ( mobile && !authoredAdvance ) npc.EnableNPCFlag( NPC_USE_SHOOTING_COVER )
			npc.AssaultSetFightRadius( lectureHeavy ? 32 : ( authoredAdvance ? 64 : ( mobile ? 900 : 1800 ) ) )
			CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
			released = true
			printt( "[CampaignEffectPrepared] released", npc.GetEntIndex(), phase )
		}
		entity target = player
		int pressure = 0
		entity reliefTitan = CampaignEnemyMultiplier_EffectNearbyReliefTitan( npc, player, phase )
		if ( IsValid( reliefTitan ) )
		{
			bool dialogueRelief = phase == "effect_bt_dialogue"
			pressure = CampaignEnemyMultiplier_EffectCrowdCount( player, dialogueRelief )
			// The talk wave targets eight alive, so its pressure threshold is four.
			if ( !progress.nearest && CampaignEnemyMultiplier_EffectReliefWindow( reliefClock, Time(), pressure, dialogueRelief ? 4 : 10 ) ) target = reliefTitan
		}
		bool beyondLobbyRange = lobbyIngress && Distance2D( npc.GetOrigin(), target.GetOrigin() ) > 1000.0
		if ( beyondLobbyRange )
		{
			npc.ClearEnemy()
			lockedPlayer = null
		}
		else if ( lockedPlayer != target )
		{
			if ( IsValid( lockedPlayer ) ) npc.ClearEnemy()
			npc.LockEnemy( target )
			lockedPlayer = target
			printt( "[CampaignEffectPrepared] target_locked", npc.GetEntIndex(), target == player ? "Pilot" : "BT", "local_enemies", pressure )
		}
		if ( !beyondLobbyRange ) npc.SetEnemyLKP( target, target.GetOrigin() )
		bool pursue = mobile && target == player && fabs( npc.GetOrigin().z - player.GetOrigin().z ) <= 384.0
		bool progressOwnsMovement = progress.enabled && ( progress.moving || progress.advanced || ( progress.armed && !progress.spent ) )
		if ( progressOwnsMovement ) pursue = false // Pending/finished halfway orders must not be overwritten.
		bool lectureChoke = expect bool( state["campaignEffectLectureMover"] )
			&& CampaignEnemyMultiplier_EffectLectureChoke( player.GetOrigin() )
		if ( !progressOwnsMovement && lectureChoke && !CampaignEnemyMultiplier_EffectLecturePursuitAllowed( npc, player ) )
		{
			pursue = false
			if ( !lectureLocalPost )
			{
				// Replace a previous chase goal; merely withholding new goals lets
				// an already-moving wave continue piling into this corner.
				npc.AssaultSetGoalRadius( 64 )
				npc.AssaultSetFightRadius( 600 )
				npc.AssaultPoint( npc.GetOrigin() )
				lectureLocalPost = true
			}
		}
		else if ( lectureLocalPost )
		{
			lectureLocalPost = false
			nextGoal = 0.0
		}
		float standOff = authoredAdvance ? 160.0 : ( campusRush ? 280.0 : ( role == 4 ? 950.0 : ( role == 2 || role == 3 ? 280.0 : 600.0 ) ) )
		if ( ( phase == "effect_spoke_timeshift" || phase == "effect_bt_dialogue" || phase == "effect_spoke_fandropend" ) && authoredAdvance )
		{
			float deviceDistance = Distance2D( npc.GetOrigin(), player.GetOrigin() )
			if ( deviceDistance <= 448.0 && !deviceHoldingDistance )
			{
				// Replace the old chase goal: withholding refresh alone lets it finish at the Pilot.
				npc.AssaultSetGoalRadius( 64 )
				npc.AssaultSetFightRadius( 64 )
				npc.AssaultPoint( npc.GetOrigin() )
				deviceHoldingDistance = true
				printt( "[CampaignEffectAdvance] holding_distance", npc.GetEntIndex(), deviceDistance )
			}
			else if ( deviceHoldingDistance && deviceDistance > 576.0 )
			{
				deviceHoldingDistance = false
				nextGoal = 0.0
			}
			if ( deviceHoldingDistance ) pursue = false
			standOff = 448.0
		}
		if ( lobbyIngress )
		{
			float distance = Distance2D( npc.GetOrigin(), player.GetOrigin() )
			if ( distance <= 600.0 && !deviceHoldingDistance )
			{
				npc.AssaultSetGoalRadius( 64 )
				npc.AssaultSetFightRadius( 64 )
				npc.AssaultPoint( npc.GetOrigin() )
				deviceHoldingDistance = true
			}
			else if ( deviceHoldingDistance && distance > 768.0 )
			{
				deviceHoldingDistance = false
				nextGoal = 0.0
			}
			if ( deviceHoldingDistance ) pursue = false
			standOff = 600.0
		}
		if ( pursue && Time() >= nextGoal && Distance2D( npc.GetOrigin(), player.GetOrigin() ) > standOff )
		{
			vector ornull goal = authoredAdvance ? CampaignEnemyMultiplier_EffectAdvanceGoal( npc, player )
				: CampaignEnemyMultiplier_FindDistributedPressureGoal( npc, player, 240.0 )
			if ( goal != null && NavMesh_IsPosReachableForAI( npc, expect vector( goal ) ) )
			{
				npc.AssaultSetGoalRadius( authoredAdvance ? 64 : 96 )
				npc.AssaultSetFightRadius( authoredAdvance ? 64 : ( campusRush ? 128 : ( role == 4 ? 1200 : 600 ) ) )
				if ( authoredAdvance ) npc.AssaultSetArrivalTolerance( 32 )
				npc.AssaultPointClamped( expect vector( goal ) )
			}
			if ( authoredAdvance && Time() >= nextAdvanceLog )
			{
				printt( "[CampaignEffectAdvance]", npc.GetEntIndex(), "phase", phase,
					"goal_ready", goal != null, "origin", npc.GetOrigin(), "goal", goal,
					"moved_since_sample", Distance2D( npc.GetOrigin(), lastAdvanceOrigin ) )
				lastAdvanceOrigin = npc.GetOrigin()
				nextAdvanceLog = Time() + 4.0
			}
			nextGoal = Time() + ( authoredAdvance ? 1.0 : 4.0 )
		}
		wait 0.25
	}
	CampaignEnemyMultiplier_StopProgressAdvance( progress )
}

// User request (October 24): a spawned soldier must fight. When its section ends
// before the release trigger fired, it is no longer left inert holding a cap slot.
void function CampaignEnemyMultiplier_EffectPilotCombatThenFight( entity npc, string phase, bool mobile,
	vector approach, float radius, float delay )
{
	waitthread CampaignEnemyMultiplier_EffectPilotCombat( npc, phase, mobile, approach, radius, delay )
	if ( IsValid( npc ) && IsAlive( npc ) )
		CampaignEnemyMultiplier_EffectStrandedAttack( npc, phase )
}

void function CampaignEnemyMultiplier_EffectStrandedAttack( entity npc, string phase )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	table state = expect table( npc.s )
	bool wasHeld = "campaignEffectHeld" in state && expect bool( state["campaignEffectHeld"] )
	// Let the ending combat thread's ClearEnemy cleanup run first.
	wait 0.1
	state["campaignEffectHeld"] <- false
	npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
	npc.SetNPCMoveSpeedScale( 1.0 )
	npc.AssaultSetGoalRadius( 96 )
	npc.AssaultSetFightRadius( 600 )
	printt( "[CampaignEffectStranded] attacking", npc.GetEntIndex(), phase, "was_held", wasHeld, "at", npc.GetOrigin() )
	while ( true )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) && !players[0].IsTitan()
			&& !false && !npc.IsFrozen()
			&& ( npc.GetOrigin().z > 5000 ) == ( players[0].GetOrigin().z > 5000 ) )
		{
			entity player = players[0]
			npc.SetEnemy( player )
			npc.SetEnemyLKP( player, player.GetOrigin() )
			if ( Distance2D( npc.GetOrigin(), player.GetOrigin() ) > 500.0 )
				npc.AssaultPointClamped( player.GetOrigin() )
		}
		wait 2.0
	}
}

// Follow-up ADDs: three accepted seats plus three bounded, revalidated retries.
// Rejected wall aims use their recorded nearby walking floor, never forced air.
void function CampaignEnemyMultiplier_EffectOctoberFollowupMarks()
{
	// 14329 followed removal 14328: restore one deliberate ledge post using its
	// recorded nearby nav floor. 14331/14332 are already covered within 48 units
	// by 14255/14250; do not stack duplicate bodies after the density feedback.
	CampaignEnemyMultiplier_QueueEffectMark( 14329, "effect_lecture_labs", "effect_followup_14329", <984,-8832.14,971.358>, <54.5442,-8820.06,824.161>, 420.0, false, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14306, "effect_corpse_descent", "effect_followup_14306", < -2182.8,-6167.19,-503.947>, < -2065.95,-6465.58,-399.918>, 420.0, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14307, "effect_corpse_descent", "effect_followup_14307", < -2082.36,-6121.94,-503.947>, < -2065.95,-6465.58,-399.918>, 420.0, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14312, "effect_corpse_outer", "effect_followup_14312", < -2091.17,-4336.71,-543.969>, < -2118.96,-4632.3,-572.291>, 420.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14313, "effect_corpse_outer", "effect_followup_14313", < -3187.37,-4959.91,-887.969>, < -3252.71,-5238.38,-767.947>, 420.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14316, "effect_corpse_outer", "effect_followup_14316", < -1303.23,-2527.63,-1321.2>, < -1448.94,-2116.06,-1320>, 600.0, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14320, "effect_helmet_return", "effect_followup_14320", < -339.101,-2831.06,-1310.63>, < -1186.19,-2793.08,-1320>, 1000.0, true, true )
}

// BEGIN GENERATED EFFECT OCTOBER MARKS
void function CampaignEnemyMultiplier_EffectOctoberMarks()
{
	CampaignEnemyMultiplier_QueueEffectMark( 14237, "effect_lecture_labs", "effect_october_14237", < 176.976,-7079.97,904.031>, < 494.247,-7118.52,904.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14238, "effect_lecture_labs", "effect_october_14238", < 469.61,-7183.3,904.031>, < 746.521,-7148.83,904.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14239, "effect_lecture_labs", "effect_october_14239", < -615.23,-7028.63,824.031>, < -239.767,-7112.23,904.031>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14240, "effect_lecture_labs", "effect_october_14240", < -580.085,-7342.72,824.031>, < -256.486,-7116.88,904.031>, 700.0, false, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14242, "effect_lecture_labs", "effect_october_14242", < -527.283,-7112.42,824.031>, < -292.263,-7220.67,924.404>, 700.0, false, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14243, "effect_lecture_labs", "effect_october_14243", < -414.399,-7242.81,824.031>, < -297.832,-7043.09,920.031>, 700.0, false, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14244, "effect_lecture_labs", "effect_october_14244", < -407.469,-7116.15,824.031>, < -270.913,-7063.13,904.031>, 700.0, false, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14245, "effect_lecture_labs", "effect_october_14245", < -388.41,-7472.06,824.031>, < -434.459,-7092.3,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14246, "effect_lecture_labs", "effect_october_14246", < -539.899,-7665.86,824.031>, < -432.151,-7096.81,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14247, "effect_lecture_labs", "effect_october_14247", < -490.628,-7786.06,824.031>, < -487.58,-7535.3,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14248, "effect_lecture_labs", "effect_october_14248", < 27.874,-7969.21,824.031>, < -318.211,-7825.36,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14249, "effect_lecture_labs", "effect_october_14249", < -589.964,-8882.43,824.031>, < -489.33,-8549.72,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14250, "effect_lecture_labs", "effect_october_14250", < -362.142,-9120,824.031>, < -489.33,-8549.72,824.031>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14253, "effect_lecture_labs", "effect_october_14253", < -401.295,-8969.38,824.031>, < -539.757,-8657.2,824.031>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14255, "effect_lecture_labs", "effect_october_14255", < -472.889,-8888.44,824.031>, < -507.073,-8694.77,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14256, "effect_lecture_labs", "effect_october_14256", < -348.228,-9245.05,824.031>, < -410.302,-9068.32,824.031>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14258, "effect_lecture_labs", "effect_october_14258", < -538.946,-9262.58,824.031>, < -392.287,-9059.69,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14259, "effect_lecture_labs", "effect_october_14259", < -799.463,-9351.36,824.031>, < -438.26,-9146.31,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14261, "effect_lecture_labs", "effect_october_14261", < -1011.84,-9471.82,824.031>, < -871.944,-9373.28,824.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14262, "effect_lecture_labs", "effect_october_14262", < -37.908,-9452,824.031>, < -316.265,-9341.53,824.031>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14263, "effect_lecture_labs", "effect_october_14263", < -133.616,-9403.46,824.031>, < -316.265,-9341.53,824.031>, 700.0, false, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14264, "effect_lecture_labs", "effect_october_14264", < -1221.27,-10829.3,724.031>, < -1063.97,-10834.5,752.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14266, "effect_lecture_labs", "effect_october_14266", < -1257.99,-10757.5,724.031>, < -1106.01,-10851.1,752.031>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14267, "effect_campus", "effect_october_14267", < -1298.83,-10222.1,724.031>, < -1145.06,-10469.9,724.031>, 700.0, false, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14269, "effect_campus", "effect_october_14269", < -1515.84,-10236.1,726.582>, < -1357.34,-10295.8,741.661>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14279, "effect_corpse_outer", "effect_october_14279", < -2885.77,-4694.44,-887.969>, < -3008.42,-4824.97,-903.969>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14281, "effect_corpse_outer", "effect_october_14281", < -2552.02,-4297.87,-1143.95>, < -2670.97,-4629.52,-1007.97>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14283, "effect_corpse_outer", "effect_october_14283", < -1678.25,-4108.27,-1391.97>, < -2115.45,-4197.72,-1287.99>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14284, "effect_corpse_outer", "effect_october_14284", < -1057.49,-4378.78,-1399.97>, < -1866.65,-4146.85,-1386.34>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14285, "effect_corpse_outer", "effect_october_14285", < -1424.33,-3913.73,-1399.97>, < -1860.19,-4137.69,-1385.17>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14286, "effect_corpse_outer", "effect_october_14286", < -1549.82,-3556,-1399.97>, < -1860.19,-4137.69,-1385.17>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14287, "effect_corpse_outer", "effect_october_14287", < -1511.75,-3867.99,-1399.97>, < -1860.19,-4137.69,-1385.17>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14288, "effect_corpse_outer", "effect_october_14288", < -1606.37,-2786.64,-1391.97>, < -1668.05,-3140.27,-1391.97>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14289, "effect_corpse_outer", "effect_october_14289", < -1919.22,-3276.77,-1399.97>, < -1597.04,-3203.12,-1391.97>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14290, "effect_corpse_outer", "effect_october_14290", < -122.942,-2414.26,-1302.97>, < -1213.68,-2821.29,-1321.2>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14291, "effect_corpse_outer", "effect_october_14291", < -141.634,-2675.95,-1310.63>, < -1213.68,-2821.29,-1321.2>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14292, "effect_corpse_outer", "effect_october_14292", < -566.871,-2699.37,-1302.97>, < -1233.83,-2799.2,-1321.19>, 700.0, true, false )
	CampaignEnemyMultiplier_QueueEffectMark( 14293, "effect_corpse_outer", "effect_october_14293", < -275.858,-3034.66,-1302.97>, < -992.077,-2638.88,-1320>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14294, "effect_corpse_outer", "effect_october_14294", < -718.397,-2772.25,-1302.97>, < -1017.27,-2613.62,-1320>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14295, "effect_corpse_outer", "effect_october_14295", < -288.939,-2384.02,-1310.63>, < -737.6,-2688.74,-1302.97>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 14296, "effect_corpse_outer", "effect_october_14296", < 129.99,-1908.05,-1271.45>, < -737.6,-2688.74,-1302.97>, 700.0, true, true )
	CampaignEnemyMultiplier_QueueEffectMark( 442750, "effect_corpse_descent", "effect_restored_descent_0", < -1655.1,-6470.89,-367.942>, < -1960,-6850,-400>, 480.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442751, "effect_corpse_descent", "effect_restored_descent_1", < -1740,-6470.89,-367.942>, < -1960,-6850,-400>, 480.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442752, "effect_corpse_descent", "effect_restored_descent_2", < -1655.1,-6375,-367.942>, < -1960,-6850,-400>, 480.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442753, "effect_corpse_descent", "effect_restored_descent_3", < -1740,-6375,-367.942>, < -1960,-6850,-400>, 480.0, true, false, 0.5 )
	CampaignEnemyMultiplier_QueueEffectMark( 442754, "effect_corpse_descent", "effect_restored_descent_4", < -1825,-6470.89,-367.942>, < -1960,-6850,-400>, 480.0, true, false, 0.5 )
	CampaignEnemyMultiplier_QueueEffectMark( 442755, "effect_corpse_descent", "effect_restored_descent_5", < -1825,-6375,-367.942>, < -1960,-6850,-400>, 480.0, true, false, 0.5 )
	CampaignEnemyMultiplier_QueueEffectMark( 442970, "effect_corpse_outer", "effect_lobby_ingress_0", < 163.023,-2618.94,-1407.97>, < -1200,-2850,-1392>, 900.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442971, "effect_corpse_outer", "effect_lobby_ingress_1", < 245,-2618.94,-1407.97>, < -1200,-2850,-1392>, 900.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442972, "effect_corpse_outer", "effect_lobby_ingress_2", < 163.023,-2525,-1407.97>, < -1200,-2850,-1392>, 900.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442973, "effect_corpse_outer", "effect_lobby_ingress_3", < 245,-2525,-1407.97>, < -1200,-2850,-1392>, 900.0, true, false, 7.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442974, "effect_corpse_outer", "effect_lobby_ingress_4", < 325,-2618.94,-1407.97>, < -1200,-2850,-1392>, 900.0, true, false, 7.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442975, "effect_corpse_outer", "effect_lobby_ingress_5", < 325,-2525,-1407.97>, < -1200,-2850,-1392>, 900.0, true, false, 7.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442980, "effect_corpse_outer", "effect_stair_ingress_0", < -2545,-2180,-1353.79>, < -1880,-2920,-1392>, 900.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442981, "effect_corpse_outer", "effect_stair_ingress_1", < -2645,-2180,-1353.79>, < -1880,-2920,-1392>, 900.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442982, "effect_corpse_outer", "effect_stair_ingress_2", < -2545,-2290,-1353.79>, < -1880,-2920,-1392>, 900.0, true, false, 0.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442983, "effect_corpse_outer", "effect_stair_ingress_3", < -2645,-2290,-1353.79>, < -1880,-2920,-1392>, 900.0, true, false, 7.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442984, "effect_corpse_outer", "effect_stair_ingress_4", < -2745,-2180,-1353.79>, < -1880,-2920,-1392>, 900.0, true, false, 7.0 )
	CampaignEnemyMultiplier_QueueEffectMark( 442985, "effect_corpse_outer", "effect_stair_ingress_5", < -2745,-2290,-1353.79>, < -1880,-2920,-1392>, 900.0, true, false, 7.0 )
}
// END GENERATED EFFECT OCTOBER MARKS

void function CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
	string phase,
	string anchorSet,
	vector triggerOrigin,
	float triggerRadius,
	array<vector> mobileOrigins,
	array<vector> anchoredOrigins,
	int movingPressureLimit = 2
)
{
	if ( phase == "effect_campus" || phase == "effect_corpse_outer" || phase == "effect_corpse_descent" || phase == "effect_corpse_lobby" )
	{
		CampaignEnemyMultiplier_QueueEffectWave( phase, anchorSet, triggerOrigin, triggerRadius, mobileOrigins, anchoredOrigins )
		return
	}
	if ( phase == "effect_hub_fight" && CampaignEnemyMultiplier_EffectHubEntranceGroup( phase, anchorSet ) )
	{
		// 16496: prepare once during the preceding indoor stage. The movement
		// owner waits for the native outside flag; final visibility is checked
		// at each actual birth, including direct checkpoint starts.
		if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) ) return
	}
	else if ( phase == "effect_spoke_sphere" )
	{
		if ( !CampaignEnemyMultiplier_WaitForSpherePreload() )
			return
		// A direct room start has already skipped the preceding corridor.
		if ( anchorSet == "effect_survey2_spoke_sp5_01" && GetCurrentStartPointIndex() >= 5 )
			return
	}
	else if ( anchorSet == "effect_spoke_wildlife_02" && GetCurrentStartPointIndex() == 1 )
	{
		// Direct room load has skipped the earlier corridor; only unseen seats
		// may be admitted by this group's final visible-birth guard.
		if ( !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) ) return
	}
	else if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear2D( triggerOrigin, triggerRadius, phase )
		|| !CampaignEnemyMultiplier_WaitForPlayablePilot( phase ) )
		return

	array<string> mobileClasses
	array<string> mobileWeapons
	for ( int index = 0; index < mobileOrigins.len(); index++ )
	{
		mobileClasses.append( "npc_soldier" )
		mobileWeapons.append( index % 2 == 0 ? "mp_weapon_rspn101" : "mp_weapon_car" )
	}
	if ( mobileOrigins.len() > 0 )
	{
		CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
			mobileOrigins, mobileClasses, mobileWeapons, phase,
			<128, 128, 192>, false, 112.0, 0.30, 0.55,
			anchorSet + "_mobile", false, true, movingPressureLimit, false
		)
	}

	array<string> anchoredClasses
	array<string> anchoredWeapons
	for ( int index = 0; index < anchoredOrigins.len(); index++ )
	{
		anchoredClasses.append( "npc_soldier" )
		anchoredWeapons.append( index % 2 == 0 ? "mp_weapon_rspn101" : "mp_weapon_car" )
	}
	if ( anchoredOrigins.len() > 0 )
		CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( anchoredOrigins, anchoredClasses, anchoredWeapons, phase, 112.0 )

	printt( "[CampaignEnemyMultiplier] Effect marker wave released", anchorSet, "mobile =", mobileOrigins.len(), "anchored =", anchoredOrigins.len() )
}

// -----------------------------------------------------------------------------
// Effect and Cause, hub continuation: these are the 47 successful add markers
// from the same full survey run that began at Overgrown Campus. Campus and
// Corpse Search are defined above; Security and Skybridge continue the route.
// -----------------------------------------------------------------------------

void function CampaignEnemyMultiplier_EffectCampusSurvey2Controller()
{
	const string phase = "effect_campus"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 1, phase ) )
		return

	// This is a reinforcement pass over already-authored Campus positions. Give
	// the opening wave time to leave its exact markers before reusing the pocket.
	wait 5.0
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp1_01", < -1594.55, -10229.1, 0>, 620.0,
		// Removal 14271 explicitly removed the past-timeline campus soldier.
		[ < -1845.81, -10212.3, 624.031>,
		  < -1879.67, -9422.61, 624.031> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp1_02", < -1671.81, -8771.56, 0>, 620.0,
		[ < -1804.99, -7049.05, 424.031>, < -1858.84, -6923.8, 424.031>,
		  < -1729.69, -7023.22, 424.031> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
}

void function CampaignEnemyMultiplier_EffectCorpseSearchSurvey2Controller()
{
	const string phase = "effect_corpse_outer"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 2, phase ) )
		return

	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp2_01", < -2280.64, -4940.1, 0>, 620.0,
		[ < -2200.33, -4649.41, -572.291>, < -2748.06, -3965.56, -887.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp2_02", < -2989.14, -4303.47, 0>, 620.0,
		[ < -3103.62, -4601.45, -879.984>, < -2927.78, -4722.69, -887.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp2_03", < -2615.04, -4328.99, 0>, 620.0,
		[ < -2418.96, -4234.78, -1143.95>, < -1486.42, -4039.96, -1399.97>,
		  < -1458.37, -3518.62, -1399.97> ], [ < -2332.24, -4278.93, -1134.77> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp2_04", < -1671.98, -3285.45, 0>, 620.0,
		[ < -1687.61, -3124.36, -1391.97> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp2_05", < -1198.93, -2629.6, 0>, 620.0,
		[ < -918.36, -2691.35, -1310.76>, < -880.118, -2607.02, -1311.97> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp2_06", < -2255.1, -2598.81, 0>, 620.0,
		[ < -2344.04, -2544.51, -1183.97>, < -2839.03, -1733.66, -1353.79>,
		  < -1748.38, -1492.34, -1353.79> ], [ < -2593.29, -2078.55, -1353.79> ], 2
	)
}

void function CampaignEnemyMultiplier_EffectSecuritySurvey2Controller()
{
	const string phase = "effect_security"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 5, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp5_01", < -4859.58, -2958.6, 0>, 620.0,
		[ < -4501, -2861.06, 10768> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectPristineCampusController()
{
	const string phase = "effect_pristine_campus"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 7, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp7_01", <956.041, -2771.51, 0>, 620.0,
		[ <738.198, -2569.98, 10472>, <875.768, -3251.61, 10472>, <593.135, -2697.67, 10472> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp7_02", <968.036, -2742.51, 0>, 620.0,
		[ <548.514, -2480.33, -1047.97>, <621.632, -2976.47, -1047.97>, <344.706, -2662.91, -1170.11> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectHubFightController()
{
	const string phase = "effect_hub_fight"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 7, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp8_01", < -849.719, -2672, 0>, 420.0,
		[ < -1323.09, -2288.14, 10192>, < -1150.02, -2416.85, 10192>,
		  < -1086.54, -2339.83, 10192>, < -873.753, -2113.25, 10208>,
		  < -1716.22, -2659.21, 10128>, < -1890.91, -3215.97, -1399.97> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp8_02", < -1236.83, -2876.27, 0>, 420.0,
		[ < -1964.37, -2389.97, -1375.97>, < -1562.63, -2231.28, -1391.97>,
		  < -990.242, -3147.8, -1343.99>, < -1686.17, -3466.24, -1399.96>,
		  < -2077.38, -2316.66, -1353.79> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 8, phase ) ) return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp8_03", < -1636.67, -2291.1, 0>, 420.0,
		[ < -1715.03, -3061.43, -1391.97>, < -1918.62, -2434.86, -1391.97>,
		  < -1761.34, -2012.5, -1359.97>, < -2020.2, -2024.75, -1353.79> ],
		[ < -2097.07, -2147.19, -1353.79> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_hub_sp8_04", < -3087.66, -3131.71, 0>, 620.0,
		[ < -3208.61, -3646.87, 10120>, < -3430.48, -3241.7, 10120>,
		  < -3260.25, -3025.08, 10159.6>, < -3322.08, -2921.1, 10200> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
}

// Completed Sep 5 survey: supplement the control-room and return-route lulls,
// not the already busy native Titan fights. Batches are finite and expire;
// neither a death nor a slow kill rate creates another wave.
void function CampaignEnemyMultiplier_EffectFinalSurveyBeat(
	string phase, string anchorSet, vector triggerOrigin, float triggerRadius,
	array<vector> mobileOrigins, array<vector> anchoredOrigins, int maximumNearby
)
{
	if ( !CampaignEnemyMultiplier_WaitUntilPlayerNear2D( triggerOrigin, triggerRadius, phase ) )
		return
	float expiresAt = Time() + 18.0
	int incoming = mobileOrigins.len() + anchoredOrigins.len()
	vector sampleOrigin = mobileOrigins.len() > 0 ? mobileOrigins[0] : anchoredOrigins[0]
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && Time() < expiresAt )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		if ( Distance2D( player.GetOrigin(), triggerOrigin ) > triggerRadius + 350.0 )
		{
			printt( "[CampaignEnemyMultiplier] final survey beat skipped: player left area", anchorSet )
			return
		}
		int nearby = 0
		foreach ( entity npc in GetNPCArray() )
		{
			if ( !IsValid( npc ) || !IsAlive( npc ) || !IsEnemyTeam( player.GetTeam(), npc.GetTeam() ) )
				continue
			if ( ( npc.GetOrigin().z > 5000 ) != ( sampleOrigin.z > 5000 ) )
				continue
			if ( Distance2DSqr( npc.GetOrigin(), triggerOrigin ) <= 2250000.0 )
				nearby++
		}
		float lastDamageTime = GetLastDamageTime( player )
		bool recentlyHit = lastDamageTime >= 0.0 && Time() - lastDamageTime < 3.0
		// Counting both vanilla and mod actors protects native peaks. Time-layer
		// filtering permits pre-positioning before a swap, instead of face pop-in.
		if ( !player.IsWeaponDisabled() && !recentlyHit && nearby + incoming <= maximumNearby )
		{
			array<string> classes
			array<string> weapons
			foreach ( vector origin in mobileOrigins )
			{
				classes.append( "npc_soldier" )
				weapons.append( classes.len() % 2 == 0 ? "mp_weapon_car" : "mp_weapon_rspn101" )
			}
			// No occupied-point fan-out: these exact markers must not migrate
			// into the ledge piles fixed earlier. Keep normal pressure on two NPCs.
			int spawned = CampaignEnemyMultiplier_SpawnPlacedGroundGroup(
				mobileOrigins, classes, weapons, phase, <128, 128, 96>, false,
				112.0, 0.65, 1.0, anchorSet, true, true, 2, false, false
			)
			array<string> anchoredClasses
			array<string> anchoredWeapons
			foreach ( vector origin in anchoredOrigins )
			{
				anchoredClasses.append( "npc_soldier" )
				anchoredWeapons.append( "mp_weapon_car" )
			}
			CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup( anchoredOrigins, anchoredClasses, anchoredWeapons, phase, 112.0 )
			printt( "[CampaignEnemyMultiplier] final survey beat released", anchorSet, "mobile_spawned", spawned, "anchored_requested", anchoredOrigins.len(), "nearby_before", nearby )
			return
		}
		wait 0.50
	}
	printt( "[CampaignEnemyMultiplier] final survey beat skipped: pressure/story window", anchorSet )
}

void function CampaignEnemyMultiplier_EffectBridgeControlSurveyController()
{
	const string phase = "effect_bridge_control"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 8, phase ) )
		return
	// Pre-position inside before the entrance, not beside the player upstairs.
	// #7765-7768. Existing four room actors remain; no opening courtyard increase.
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7765_7766", < -2350, -3300, 0>, 650.0,
		[ < -3074.19, -3705.11, 10120>, < -2866.43, -3260.17, 10120> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 9 )
	wait 5.0
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7767_7768", < -2850, -3100, 0>, 850.0,
		[ < -3611, -3414.48, 10312>, < -3681.55, -3141.73, 10312> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 9 )
}

void function CampaignEnemyMultiplier_EffectBridgeReturnSurveyController()
{
	const string phase = "effect_bridge_return"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 9, phase ) )
		return
	// #7788,7790,7795,7797: downstairs and the west recess, spread across room.
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7788_7790_7795_7797", < -3200, -2800, 0>, 1000.0,
		[ < -3006.19, -3494.74, -1399.97>, < -2414.72, -3183.89, -1399.97> ],
		[ < -4893.88, -2879.9, -1407.97>, < -2219.2, -3366.79, -1399.97> ], 9 )
	wait 6.0
	// #7799-7803: one follow-up; no endless refill while using the bridge panel.
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7799_7800_7801_7803", < -3200, -2800, 0>, 1000.0,
		[ < -2408, -3294.04, -1399.97>, < -2408, -3488.79, -1399.97>,
		  < -3132.85, -3651.63, -1399.97>, < -2411.62, -2988.71, -1399.97> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 9 )
}

void function CampaignEnemyMultiplier_EffectReactorApproachSurveyController()
{
	const string phase = "effect_reactor_approach"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 9, phase ) )
		return
	// #7814,7815,7819: arm from the room exit, ahead of the recorded position.
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7814_7815_7819", < -2450, -2800, 0>, 650.0,
		[ < -1953.37, -2485.29, -1383.97>, < -2535.86, -1610.52, -1347.97>,
		  < -1375.81, -2420.88, -1320> ], CampaignEnemyMultiplier_EmptyOrigins(), 9 )
	wait 7.0
	// #7822,7824,7826: support from separate sides, conditional on a combat lull.
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7822_7824_7826", < -2050, -2650, 0>, 800.0,
		[ < -1739.3, -3214.74, -1399.97>, < -2205.91, -1937.88, -1353.79> ],
		[ < -2851.43, -1954.45, -1353.79> ], 9 )
	wait 7.0
	// #7832,7833,7835: the quiet reception frontage, not the Titan bridge battle.
	CampaignEnemyMultiplier_EffectFinalSurveyBeat(
		phase, "effect_final_7832_7833_7835", < -1250, -2400, 0>, 650.0,
		[ < -489.994, -2781.2, -1302.97>, < -254.035, -1491.72, -1311.97> ],
		[ <12.2329, -3237.69, -1302.97> ], 9 )
}

bool function CampaignEnemyMultiplier_IsBeaconPhase( string phase )
{
	return phase == "beacon_entry" || phase == "beacon_firstfight"
		|| phase == "beacon_arc_approach" || phase == "beacon_arc_return"
		|| phase == "beacon_fans" || phase == "beacon_exit" || phase == "beacon_wallrun"
}

void function CampaignEnemyMultiplier_BeaconSpoke0EntitiesDidLoad()
{
	if ( file.beaconSpoke0ControllerStarted )
		return
	file.beaconSpoke0ControllerStarted = true
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()
	int stage = GetCurrentStartPointIndex()
	if ( stage <= 0 )
		thread CampaignEnemyMultiplier_Beacon_entry()
	if ( stage <= 1 )
		thread CampaignEnemyMultiplier_Beacon_firstfight()
	if ( stage <= 2 )
		thread CampaignEnemyMultiplier_Beacon_arc_approach()
	if ( stage <= 3 )
		thread CampaignEnemyMultiplier_Beacon_arc_return()
	if ( stage <= 4 )
		thread CampaignEnemyMultiplier_Beacon_fans()
	if ( stage <= 5 )
		thread CampaignEnemyMultiplier_Beacon_exit()
	if ( stage <= 6 )
		thread CampaignEnemyMultiplier_Beacon_wallrun()
	thread CampaignEnemyMultiplier_BeaconSeptember24Notes()
	CampaignEnemyMultiplier_BeaconSeptember25Notes()
	CampaignEnemyMultiplier_BeaconSeptember26Notes()
	CampaignEnemyMultiplier_BeaconOctober3IndoorMarks()
	thread CampaignEnemyMultiplier_BeaconNovemberWaitingMarks()
	thread CampaignEnemyMultiplier_BeaconNovemberWallrunDrones()
	thread CampaignEnemyMultiplier_BeaconOctober3FirstRoomWaves()
	printt( "[CampaignEnemyMultiplier] Beacon maintenance survey armed; militia hub/airlock excluded; startpoint", stage )
}

bool function CampaignEnemyMultiplier_BeaconSurveyNearAlly( vector origin, float radius = 1200.0 )
{
	foreach ( entity npc in GetNPCArray() )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || npc.GetTeam() != TEAM_MILITIA )
			continue
		string classname = npc.GetClassName()
		if ( classname != "npc_soldier" && classname != "npc_spectre" && classname != "npc_titan" )
			continue
		if ( DistanceSqr( origin, npc.GetOrigin() ) < radius * radius )
			return true
	}
	return false
}

bool function CampaignEnemyMultiplier_BeaconBeforeFanPost( string anchorSet )
{
	// 16868: the approach platform, entrance and control-room floor precede
	// shutdown. Fan1HackPanel itself is at <2688,10387,1059>; these posts
	// must not inherit the lower turbine/Arc-approach creation gate.
	return anchorSet == "beacon_marks_12987_12988" || anchorSet == "beacon_marks_12989_12990_12991"
		|| anchorSet == "beacon_marks_12893_12894" || anchorSet == "beacon_marks_8105_8102_8103"
		|| anchorSet == "beacon_marks_17785_17791" || anchorSet == "beacon_marks_12903_12908_pre_fan"
}

void function CampaignEnemyMultiplier_BeaconSurveyBeat(
	string phase, string anchorSet, vector triggerOrigin, float triggerRadius, float heightTolerance,
	array<vector> mobileOrigins, array<vector> anchoredOrigins, int maximumNearby,
	string requiredFlag = "", bool prewarm = false, bool spawnAfterFlag = false,
	bool movingPressure = true
)
{
	if ( anchorSet == "beacon_marks_12859_12860_12861_12862_12863_12864_12865_12867_12868_12869" )
	{
		// 16773: move the six enabled seats into one finite arrival group,
		// rather than having all fifteen added defenders waiting on entry.
		array<vector> reserve
		for ( int slot = 0; slot < mobileOrigins.len(); slot++ )
			if ( CampaignEnemyMultiplier_BeaconReviewSeatEnabled( anchorSet, slot ) ) reserve.append( mobileOrigins[slot] )
		CampaignEnemyMultiplier_BeaconNoteWave( phase, "note13384_first_reserve", 1, "PlayerEnteredRestrictedArea",
			<100,5450,496>, 2000.0, 500.0, reserve )
		return
	}
	// Prepare each group independently before its route gate. Gates now release
	// existing actors; they no longer start a delayed, serial spawn queue.
	array<vector> origins
	foreach ( vector origin in mobileOrigins )
		origins.append( origin )
	foreach ( vector origin in anchoredOrigins )
		origins.append( origin )
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		pending.append( index )
	int spawned = 0
	while ( pending.len() > 0 && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		// Notes 12645/12646: a held AI is still affected by the active turbine.
		// These selected fan-area groups must not physically exist before shutdown.
		if ( spawnAfterFlag && requiredFlag != "" && !Flag( requiredFlag ) )
		{
			wait 0.25
			continue
		}
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) || false )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		if ( player.IsWeaponDisabled() || ( phase != "beacon_entry" && CampaignEnemyMultiplier_BeaconSurveyNearAlly( player.GetOrigin() ) ) )
		{
			wait 0.25
			continue
		}
		int next = pending[0]
		vector requested = origins[next]
		bool anchored = next >= mobileOrigins.len()
		if ( !CampaignEnemyMultiplier_BeaconReviewSeatEnabled( anchorSet, next ) )
		{
			pending.remove( 0 )
			continue
		}
		bool pinned = CampaignEnemyMultiplier_BeaconReviewPinned( requested ) || CampaignEnemyMultiplier_BeaconBeforeFanPost( anchorSet )
		vector spawnOrigin = requested + <0, 0, ANCHORED_SURFACE_SPAWN_LIFT>
		if ( !anchored )
		{
			vector ornull nav = NavMesh_ClampPointForHullWithExtents( requested, HULL_HUMAN, <128, 128, 96> )
			if ( nav == null )
			{
				printt( "[CampaignEnemyMultiplier] Beacon marker rejected: no tight nav", anchorSet, next, requested )
				pending.remove( 0 )
				continue
			}
			spawnOrigin = expect vector( nav )
			if ( Distance2DSqr( spawnOrigin, requested ) > 32768 || fabs( spawnOrigin.z - requested.z ) > 96.0 )
			{
				printt( "[CampaignEnemyMultiplier] Beacon marker rejected: nav drift", anchorSet, next, requested, spawnOrigin )
				pending.remove( 0 )
				continue
			}
		}
		string anchorId = anchorSet + "_" + next
		// A capacity/occupied-slot delay must never turn into a late back-spawn.
		// Unlike the general guard, Beacon does not require visible pop-in.
		CampaignEnemySpawnDiagnostic evidence = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, spawnOrigin, true )
		if ( ( phase == "beacon_entry" || CampaignEnemyMultiplier_BeaconBeforeFanPost( anchorSet )
			|| anchorSet == "beacon_marks_17864_17865" ) && evidence.inFOV && evidence.hasLOS )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.25
			continue
		}
		if ( evidence.movementConfident && evidence.traversed && evidence.behind )
		{
			printt( "[CampaignBeacon] skipped already-passed pending seat", anchorId )
			pending.remove( 0 )
			continue
		}
		// ADD17682 repeats the existing corner seat beside the friendly entrance.
		float allyRadius = anchorSet == "beacon_marks_13375_13376" ? 320.0 : 1200.0
		if ( CampaignEnemyMultiplier_BeaconSurveyNearAlly( requested, allyRadius )
			|| !CampaignEnemyMultiplier_IsSpawnAreaClear( spawnOrigin, 72.0 )
			|| !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.25
			continue
		}
		string seatClass = CampaignEnemyMultiplier_BeaconReplayIndoorClass( anchorSet, next, requested, anchored, pinned )
		if ( seatClass == "npc_stalker" && !CampaignEnemyMultiplier_BeaconClimbHeavyClear( spawnOrigin, player ) )
			seatClass = "npc_soldier"
		// 18098: the two control-room guards nearest the hack panel face into the room,
		// away from the window side the Pilot enters from, so he can come up behind them.
		// 19685: all three stay unaware until the Pilot actually attacks one of them.
		bool ambushSeat = anchorSet == "beacon_marks_12989_12990_12991"
		float seatYaw = ambushSeat ? 90.0 : RandomFloatRange( -180, 180 )
		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC( seatClass, TEAM_IMC,
			spawnOrigin, Vector( 0, seatYaw, 0 ), "mp_weapon_hemlok", "", "", phase,
			anchorId, requested, true, !anchored, false, true, anchored || pinned, true, true )
		pending.remove( 0 )
		if ( IsValid( extra ) )
		{
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			if ( pinned )
			{
				// These surveyed floors may move actors slightly during nearby combat.
				// Keep supported guards; retain strict displacement cleanup on true ledges.
				bool supportedFloor = anchorSet == "beacon_marks_12893_12894" || anchorSet == "beacon_marks_17785_17791"
					|| anchorSet == "beacon_marks_12987_12988" || anchorSet == "beacon_marks_12989_12990_12991"
					|| anchorSet == "beacon_marks_12903_12908_pre_fan"
				// 18375: in the two waiting pairs right after the wallruns, slot 0 runs at
				// the Pilot once he arrives; its partner keeps firing from its seat.
				// 18862: the floor pair at < 3532,10692,253 > ("both still") gets one human runner.
				// 19202: the pre-fan pair is one guard each side of the fan again; its runner
				// left a side empty ("used too have one guy each side now its one guy across").
				bool runnerOnArrival = next == 0
					&& ( anchorSet == "beacon_marks_17785_17791" || anchorSet == "beacon_marks_12893_12894" )
				thread CampaignEnemyMultiplier_BeaconPinnedCombat( extra, requested, supportedFloor, runnerOnArrival, phase, ambushSeat )
				spawned++
				wait 0.25
				continue
			}
			thread CampaignEnemyMultiplier_BeaconPersistentActor( extra, requested, phase,
				triggerOrigin, triggerRadius, heightTolerance, requiredFlag, anchored, prewarm, movingPressure )
			spawned++
		}
		wait 0.25
	}
	printt( "[CampaignEnemyMultiplier] Beacon survey beat finished", anchorSet, "spawned", spawned,
		"requested", origins.len(), "pending_skipped", pending.len() )
}

void function CampaignEnemyMultiplier_BeaconPersistentActor(
	entity npc, vector requested, string phase, vector triggerOrigin, float triggerRadius,
	float heightTolerance, string requiredFlag, bool anchored, bool releaseEarly, bool movingPressure = true, int droneApproach = 0
)
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	bool released = false
	bool drone = npc.GetClassName() == "npc_drone"
	bool droneFocusStarted = false
	vector dronePost = npc.GetOrigin()
	bool entryFlightHeld = false
	// A prepared flying actor must not patrol out of its checked airspace while
	// waiting for the route gate. Combat chase/attack remain native on release.
	if ( drone )
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE )
	// Note17831: keep the two surveyed bottom-floor guards below the stairs.
	bool lowerArcPost = phase == "beacon_arc_approach" && requested.x > 3300.0 && requested.x < 3600.0
		&& requested.y > 8400.0 && requested.y < 8800.0 && requested.z < -2050.0
	bool arcReturnPost = phase == "beacon_arc_return" && requested.x > 2850.0 && requested.x < 3000.0
		&& requested.y > 9500.0 && requested.y < 10000.0 && requested.z > -1650.0 && requested.z < -1580.0
	bool roomPost = arcReturnPost || lowerArcPost || ( !anchored && CampaignEnemyMultiplier_BeaconReplayCargoSeat( requested ) )
	// 18799 "less bunched": the 12848 trio on the platform before the lane-5 run
	// converged with the 8034 pair into one strip at x ~3950-4010. They now fight
	// around their own seats; the 8034 mobile guard stays the platform's runner.
	bool spreadPost = phase == "beacon_entry" && requested.x >= 3600.0 && requested.x <= 3860.0
		&& requested.y >= 3950.0 && requested.y <= 4270.0 && fabs( requested.z - 301.0 ) < 8.0
	// Same two surveyed entry-floor posts as the scoped admission exception.
	bool entryCorner = phase == "beacon_entry" && requested.x >= 140.0 && requested.x <= 200.0
		&& requested.y >= 2900.0 && requested.y <= 3210.0 && fabs( requested.z - 264.031 ) < 8.0
	bool postReleased = !roomPost
	// 19800: "robots not in shaft... they should not be in thhis room". Before release the
	// entry-corner Spectres roamed into the start room (release waits for the Pilot to
	// leave the squad), so they are held on their seats from birth.
	if ( entryCorner )
	{
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_FLEE | NPC_ALLOW_INVESTIGATE )
		npc.AssaultSetGoalRadius( 64 )
		npc.AssaultSetFightRadius( 64 )
		npc.AssaultSetArrivalTolerance( 32 )
		npc.AssaultPoint( requested )
	}
	int fallingSamples = 0
	while ( IsValid( npc ) && IsAlive( npc ) && GetMapName() == "sp_beacon_spoke0" )
	{
		if ( false )
		{
			wait 0.25
			continue
		}
		// 17915/17971: the entrance drones climbed above the roof BEFORE release,
		// and Freeze() did not stop it (z 500 -> 964.667 in 4 s while frozen).
		// Hold the authored air post with a flight goal instead, the way the
		// working wallrun lanes hold theirs. The spawn posts were probed clear.
		if ( drone && droneApproach == 1 && !released && !entryFlightHeld )
		{
			npc.AssaultSetGoalRadius( 32 )
			npc.AssaultSetFightRadius( 64 )
			npc.AssaultPoint( requested )
			entryFlightHeld = true
			printt( "[CampaignBeaconDroneFlight] pre_release_post_hold", npc.GetEntIndex(), "origin", npc.GetOrigin(), "requested", requested )
		}
		// Retain actors that walk or settle onto a different valid floor. Only
		// a sustained, ungrounded fall far below the marker is invalid placement.
		if ( !npc.IsOnGround() && npc.GetOrigin().z < requested.z - 2048.0 )
			fallingSamples++
		else
			fallingSamples = 0
		if ( fallingSamples >= 12 )
		{
			printt( "[CampaignBeacon] discarded sustained out-of-map fall", npc.GetEntIndex(), requested, npc.GetOrigin() )
			CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_BeaconPersistentActor" )
			npc.Destroy()
			return
		}
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			entity player = players[0]
			bool routeReady = ( Distance2D( player.GetOrigin(), triggerOrigin ) <= triggerRadius + 400.0
					&& fabs( player.GetOrigin().z - triggerOrigin.z ) <= heightTolerance )
				|| ( phase == "beacon_fans" && Distance2D( player.GetOrigin(), npc.GetOrigin() ) <= 800.0
					&& fabs( player.GetOrigin().z - npc.GetOrigin().z ) <= heightTolerance )
			// Notes 13403: these already-existing guards were left held on other floors.
			// A clear shot can release them after their story gate even across storeys.
			if ( !released && !routeReady && requiredFlag != "" && Flag( requiredFlag ) )
				routeReady = CampaignEnemyMultiplier_BeaconReplayClearShot( npc, player, 3200.0 )
			if ( !released && ( releaseEarly || routeReady )
				&& ( requiredFlag == "" || Flag( requiredFlag ) )
				&& !player.IsWeaponDisabled() && ( npc.GetClassName() == "npc_drone"
					|| !CampaignEnemyMultiplier_BeaconSurveyNearAlly( player.GetOrigin(), entryCorner ? 320.0 : 1200.0 ) ) )
			{
				if ( entryFlightHeld )
				{
					entryFlightHeld = false
					printt( "[CampaignBeaconDroneFlight] pre_release_post_released", npc.GetEntIndex(), "origin", npc.GetOrigin(), "pilot", player.GetOrigin() )
				}
				npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
				npc.SetLookDistOverride( 4200 )
				npc.AssaultSetFightRadius( 900 )
				CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
				// 20110: "lil variation in this grop and a lil movement towards me for some"
				// (log-roll cargo floor; also 18033/18335/18347/18618 "too static"). Two seats
				// push the Pilot; the rest move and take cover within ~200 instead of a 16 hold.
				bool logRollFloor = roomPost && !anchored && requested.x > 300.0 && requested.x < 1100.0
					&& requested.y > 6800.0 && requested.y < 7400.0
				bool logRollRunner = logRollFloor && ( Distance2D( requested, < 704.446,7117.21,0 > ) < 8.0
					|| Distance2D( requested, < 965.981,6969.27,0 > ) < 8.0 )
				if ( logRollRunner )
				{
					printt( "[CampaignBeacon] log-roll runner", npc.GetEntIndex(), requested )
					thread CampaignEnemyMultiplier_BeaconRunnerRush( npc, phase )
				}
				else if ( logRollFloor )
				{
					npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_FLEE )
					npc.EnableNPCFlag( NPC_USE_SHOOTING_COVER )
					npc.AssaultSetGoalRadius( 192 )
					npc.AssaultSetFightRadius( 192 )
					npc.AssaultSetArrivalTolerance( 128 )
					npc.AssaultPoint( requested )
				}
				else if ( roomPost )
					CampaignEnemyMultiplier_BeaconReplayHoldPost( npc, requested )
				else if ( spreadPost || entryCorner )
				{
					// Fenced but free: move and take cover within ~200 of the seat, not frozen.
					// 19384: "the robots here walk out from their spawns dont lt them" (the
					// 13375/13376 entry-corner Spectres) use a tighter 128 fence.
					npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_FLEE | ( entryCorner ? NPC_ALLOW_INVESTIGATE : 0 ) )
					npc.EnableNPCFlag( NPC_USE_SHOOTING_COVER )
					npc.AssaultSetGoalRadius( entryCorner ? 128 : 192 )
					npc.AssaultSetFightRadius( entryCorner ? 128 : 192 ) // 19800: the 900 set above let them chase out
					npc.AssaultSetArrivalTolerance( 128 )
					npc.AssaultPoint( requested )
					printt( "[CampaignBeacon] spread post", npc.GetEntIndex(), requested )
				}
				else if ( !anchored && movingPressure )
					thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
				released = true
				printt( "[CampaignBeacon] prepared actor released", npc.GetEntIndex(), phase )
			}
			if ( released )
			{
				if ( drone && !droneFocusStarted )
				{
					thread CampaignEnemyMultiplier_BeaconDronePilotFocus( npc, player, droneApproach, dronePost )
					droneFocusStarted = true
				}
				else if ( !drone )
					npc.SetEnemy( player )
				if ( !postReleased && !lowerArcPost && !arcReturnPost && CampaignEnemyMultiplier_BeaconReplayCargoEntered( player.GetOrigin() ) )
				{
					CampaignEnemyMultiplier_BeaconReplayFreePost( npc )
					if ( movingPressure )
						thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
					postReleased = true
				}
			}
		}
		wait 0.25
	}
}

bool function CampaignEnemyMultiplier_BeaconDroneShouldYield( entity npc, entity player )
{
	// 16739: count actual close ground threats, native and added, rather than
	// every loaded actor or neutral worker. Other drone encounters are unchanged.
	string phaseName = npc.GetScriptName()
	if ( phaseName != "campaign_enemy_multiplier_beacon_entry" && phaseName != "campaign_enemy_multiplier_beacon_firstfight" ) return false
	if ( GetCurrentStartPointIndex() > 1 ) return false
	vector p = player.GetOrigin()
	if ( p.y < 1700.0 || p.y > 8100.0 ) return false
	int engaging = 0
	foreach ( entity other in GetNPCArray() )
	{
		if ( !IsValid( other ) || !IsAlive( other ) || !IsEnemyTeam( other.GetTeam(), player.GetTeam() ) ) continue
		string kind = other.GetClassName()
		if ( kind != "npc_soldier" && kind != "npc_spectre" && kind != "npc_stalker" && kind != "npc_super_spectre" ) continue
		if ( other.GetEnemy() != player || Distance2D( other.GetOrigin(), p ) > 768.0 || fabs( other.GetOrigin().z - p.z ) > 192.0 ) continue
		engaging++
		if ( engaging >= 3 ) return true
	}
	return false
}

bool function CampaignEnemyMultiplier_BeaconDroneRoutePassed( int lane, vector post, vector pilot )
{
	// The first entrance turns east after its northward wallrun. Subsequent
	// entry/gap walls progress east; camera direction never resets a passed post.
	if ( lane == 1 ) return pilot.x > -500.0 || pilot.y > post.y + 128.0
	if ( lane == 5 ) return pilot.x < post.x - 128.0 // First shaft travels west.
	if ( lane == 7 ) return pilot.y > post.y + 128.0 // Last wall travels north.
	return pilot.x > post.x + 128.0
}

// The entry drones were alive above the ceiling with Militia targets despite
// repeated SetEnemy calls. Lock only our maintenance drones to the Pilot once;
// do not change native drones, Militia/BT, flight physics or the outdoor policy.
void function CampaignEnemyMultiplier_BeaconDronePilotFocus( entity npc, entity player, int droneApproach = 0, vector authoredPost = <0,0,0> )
{
	if ( !IsValid( npc ) || !IsAlive( npc ) || !IsValid( player ) || !IsAlive( player )
		|| GetMapName() != "sp_beacon_spoke0" || npc.GetClassName() != "npc_drone"
		|| npc.GetScriptName().find( "campaign_enemy_multiplier_" ) != 0 )
		return
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
			{
				npc.ClearEnemy()
				npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			}
		}
	)
	npc.LockEnemy( player )
	bool pressureHeld = false
	// 17971: lane 1 now uses its authored spawn post, not the height it had
	// already climbed to, and the same post/follow control as the wallrun lanes.
	// The 17675 native-flight experiment left these drones without any goal.
	vector routePost = droneApproach >= 5 || droneApproach == 1 ? authoredPost : npc.GetOrigin()
	bool postPassed = droneApproach == 0
	bool holdingPost = false
	bool following = false
	float nextFlightReport = 0.0
	printt( "[CampaignBeaconDroneFocus] locked", npc.GetEntIndex(), "pilot", player.GetEntIndex() )
	while ( GetMapName() == "sp_beacon_spoke0" && IsValid( npc ) && IsAlive( npc )
		&& IsValid( player ) && IsAlive( player ) )
	{
		if ( false || npc.IsFrozen() || player.IsWeaponDisabled() )
		{ wait 0.5; continue }
		if ( ( droneApproach == 1 || droneApproach >= 5 ) && Time() >= nextFlightReport )
		{
			printt( "[CampaignBeaconDroneFlight] mode", droneApproach == 1 ? "entry_post" : "wallrun_post", "lane", droneApproach, "post", routePost, "entity", npc.GetEntIndex(),
				"origin", npc.GetOrigin(), "pilot", player.GetOrigin(), "sees_pilot", npc.CanSee( player ) )
			nextFlightReport = Time() + 5.0
		}
		bool yieldToGround = CampaignEnemyMultiplier_BeaconDroneShouldYield( npc, player )
		if ( yieldToGround )
		{
			if ( !pressureHeld )
			{
				npc.ClearEnemy()
				npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
				npc.AssaultSetGoalRadius( 64 )
				npc.AssaultSetFightRadius( 64 )
				npc.AssaultPoint( npc.GetOrigin() )
				pressureHeld = true
				printt( "[CampaignBeaconDroneFocus] hold_close_ground_pressure", npc.GetEntIndex() )
			}
			wait 0.5
			continue
		}
		if ( pressureHeld )
		{
			npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			npc.AssaultSetFightRadius( 900 )
			npc.LockEnemy( player )
			pressureHeld = false
			printt( "[CampaignBeaconDroneFocus] resume_below_three", npc.GetEntIndex() )
		}
		if ( droneApproach > 0 && !false && !npc.IsFrozen() && !player.IsWeaponDisabled() )
		{
			if ( npc.GetEnemy() != player ) npc.LockEnemy( player )
			if ( !postPassed && CampaignEnemyMultiplier_BeaconDroneRoutePassed( droneApproach, routePost, player.GetOrigin() ) )
			{
				postPassed = true
				npc.AssaultSetFightRadius( 900 )
				printt( "[CampaignBeaconDroneFocus] follow_after_wallrun", npc.GetEntIndex(), "lane", droneApproach )
			}
			if ( !postPassed && ( !holdingPost || Distance( npc.GetOrigin(), routePost ) > 128.0 ) )
			{
				TraceResults route = TraceHull( npc.GetOrigin(), routePost, < -64,-64,-40>, <64,64,40>,
					npc, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
				if ( !route.startSolid && route.fraction >= 1.0 )
				{
					npc.AssaultSetGoalRadius( 32 )
					npc.AssaultSetFightRadius( 64 )
					npc.AssaultPoint( routePost )
					holdingPost = true
				}
			}
			if ( postPassed )
			{
				float distance = Distance( npc.GetOrigin(), player.GetOrigin() )
				if ( distance > 576.0 )
				{
					vector goal = player.GetOrigin() + <0,0,160>
					TraceResults route = TraceHull( npc.GetOrigin(), goal, < -64,-64,-40>, <64,64,40>,
						npc, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
					if ( !route.startSolid && route.fraction >= 1.0 )
					{
						npc.AssaultSetGoalRadius( 128 )
						npc.AssaultSetFightRadius( 128 )
						npc.AssaultPoint( goal )
						following = true
					}
				}
				else if ( distance < 448.0 && following )
				{
					npc.AssaultSetFightRadius( 64 )
					npc.AssaultPoint( npc.GetOrigin() )
					following = false
				}
			}
		}
		wait 0.5
	}
}

// October 2-3 replay: temporary posts can still shoot; their movement is released
// by entering the recorded room/floor, never by killing or deleting the guards.
bool function CampaignEnemyMultiplier_BeaconReplayCargoSeat( vector point )
{
	return point.x > 200 && point.x < 4800 && point.y > 6750 && point.y < 8000
		&& point.z > 200 && point.z < 420
}

bool function CampaignEnemyMultiplier_BeaconReplayCargoEntered( vector point )
{
	return point.x > 320 && point.x < 4900 && point.y > 6700 && point.y < 8100
		&& point.z > 180 && point.z < 420
}

bool function CampaignEnemyMultiplier_BeaconReplayClearShot( entity npc, entity player, float radius )
{
	if ( Distance( npc.GetOrigin(), player.GetOrigin() ) > radius )
		return false
	TraceResults sight = TraceLine( player.EyePosition(), npc.GetWorldSpaceCenter(), player,
		TRACE_MASK_BLOCKLOS, TRACE_COLLISION_GROUP_NONE )
	return sight.fraction >= 0.98 || sight.hitEnt == npc
}

void function CampaignEnemyMultiplier_BeaconReplayHoldPost( entity npc, vector point )
{
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
	npc.AssaultSetGoalRadius( 16 )
	npc.AssaultSetFightRadius( 32 )
	npc.AssaultSetArrivalTolerance( 16 )
	npc.AssaultPoint( point )
}

void function CampaignEnemyMultiplier_BeaconReplayFreePost( entity npc )
{
	// 18659/18724: released heavies wandered into the rocks, and pushing them still
	// ran them sideways. Per the user, heavies now hold their spot and fight from it.
	if ( IsValid( npc ) && npc.GetClassName() == "npc_stalker" )
	{
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_FLEE | NPC_ALLOW_INVESTIGATE | NPC_AIM_DIRECT_AT_ENEMY )
		npc.AssaultSetGoalRadius( 64 )
		npc.AssaultSetFightRadius( 1200 )
		npc.AssaultSetArrivalTolerance( 32 )
		npc.AssaultPoint( npc.GetOrigin() )
		printt( "[CampaignBeaconHeavy] hold", npc.GetEntIndex(), npc.GetOrigin() )
		return
	}
	npc.EnableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.DisableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
	npc.AssaultSetGoalRadius( 160 )
	npc.AssaultSetFightRadius( 900 )
	npc.AssaultSetArrivalTolerance( 128 )
}

string function CampaignEnemyMultiplier_BeaconReplayIndoorClass( string anchorSet, int slot, vector point, bool anchored, bool pinned )
{
	if ( anchorSet == "beacon_marks_17785_17791" ) return "npc_soldier" // Validated ADD17785/17791.
	if ( anchorSet == "beacon_marks_12989_12990_12991" ) return "npc_soldier" // 18098: humans in the control room.
	if ( anchorSet == "beacon_marks_12893_12894" && slot == 0 ) return "npc_soldier" // 18862: the runner is human.
	if ( anchorSet == "beacon_marks_8272_8273_8277" && slot == 1 ) return "npc_soldier" // 18958: fewer corridor robots.
	// 18943: "a bit less robots" on the fan platforms (4 of 6 nearby were robots).
	if ( anchorSet == "beacon_notes_12658_12659_12660" || ( anchorSet == "beacon_notes_12656_12657" && slot == 1 ) )
		return "npc_soldier"

	// 18799 then November 14 ("that are still has to many rbots and not enough humans"):
	// the platform before the lane-5 run is all human (12848 trio and the 8034 pair).
	if ( anchorSet == "beacon_marks_12848_12849_12850" || anchorSet == "beacon_marks_8034_8030" ) return "npc_soldier"
	// 16714/16717: the two guards to the right and these entry ledges are robots.
	if ( anchorSet == "beacon_marks_13375_13376" || anchorSet == "beacon_marks_12843_12844_12845_12846" ) return "npc_spectre"
	// 19150: pinned ledge seats were all Spectres; now mostly human, one robot in three.
	// 19646: "still to many robot and stalker": pinned seats are now all human.
	if ( pinned )
		return "npc_soldier"
	// Notes 13386/13387: mix the roomy cargo floor; 19150 makes its heavy a human captain.
	if ( !anchored && CampaignEnemyMultiplier_BeaconReplayCargoSeat( point ) )
		return slot % 5 == 4 ? "npc_soldier_heavy_human" : ( slot % 3 == 1 ? "npc_spectre" : "npc_soldier" )
	return CampaignEnemyMultiplier_BeaconContextClass( point, anchored )
}

void function CampaignEnemyMultiplier_BeaconOctober3IndoorMarks()
{
	// Seven close repeats are already occupied by earlier authored seats; see ledger.
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_entry", "beacon_marks_13375_13376", 0, "", false,
		<160,3050,264>, [ <154.641,3196.04,264.031>, <191.009,2912.93,264.031> ], false )
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( "beacon_firstfight", "beacon_marks_13378_13380_13381",
		<700,7100,272>, 1000.0, 500.0,
		[ <965.981,6969.27,272.031>, <541.281,7004.42,269.575>, <675.733,6976.81,270.436> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 12, "LogRollRoomDoorOpen", false, false, false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_13396_13400", 1, "Fan1Disable", false,
		<3350,10700,416>, [ <3230.38,10675.4,416.031>, <3692.21,10767.1,253.573> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_13399", 1, "Fan1Disable", false,
		<3460,10650,254>, [ <3460.92,10654.9,253.573> ], true )
}

void function CampaignEnemyMultiplier_BeaconOctober3FirstRoomWaves()
{
	const string phase = "beacon_firstfight"
	// Note 13384: two finite groups, five each, using vacated surveyed room floors.
	array<vector> seats = [ <159.963,4624.05,491.794>, < -343.122,4967.09,498.136>,
		<466.843,5959.66,496.031>, < -308.117,5790.27,496.148>, <65.1527,4819.78,498.531> ]
	for ( int wave = 0; wave < 2; wave++ )
	{
		float quietSeconds = 0.0
		bool ready = false
		string lastReason = ""
		float reportAt = 0.0
		while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		{
			wait 0.50
			array<entity> players = GetPlayerArray()
			if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			{
				quietSeconds = 0.0
				if ( lastReason != "paused_or_no_live_player" )
					printt( "[CampaignBeaconFirstRoom] wait", wave, "paused_or_no_live_player" )
				lastReason = "paused_or_no_live_player"
				continue
			}
			entity player = players[0]
			if ( CampaignEnemyMultiplier_BeaconFirstRoomWavePassed( player.GetOrigin() ) )
			{
				printt( "[CampaignBeaconFirstRoom] stop", wave, "left_room", player.GetOrigin() )
				return
			}
			string reason = "quiet_timer"
			int hostiles = -1
			if ( GetCurrentStartPointIndex() < 1 || !Flag( "PlayerEnteredRestrictedArea" ) )
				reason = "story_gate"
			else if ( player.IsWeaponDisabled() )
				reason = "weapons_disabled"
			else if ( Distance2D( player.GetOrigin(), <100,5450,496> ) > 2000.0 )
				reason = "outside_room_window"
			else
			{
				hostiles = CampaignEnemyMultiplier_ContinuedHostiles( player, <100,5450,496>, 1450.0 )
				if ( hostiles > 3 )
					reason = "hostiles_remaining"
			}
			if ( reason == "quiet_timer" )
				quietSeconds += 0.50
			else
				quietSeconds = 0.0
			if ( reason != lastReason || Time() >= reportAt )
			{
				printt( "[CampaignBeaconFirstRoom] wait", wave, "reason", reason, "hostiles", hostiles,
					"quiet", quietSeconds, "player", player.GetOrigin() )
				lastReason = reason
				reportAt = Time() + 5.0
			}
			if ( quietSeconds >= ( wave == 0 ? 2.0 : 8.0 ) )
			{
				printt( "[CampaignBeaconFirstRoom] opened", wave, "hostiles", hostiles, "quiet", quietSeconds )
				ready = true
				break
			}
		}
		if ( !ready )
		{
			printt( "[CampaignBeaconFirstRoom] stop", wave, "phase_ended" )
			return
		}
		CampaignEnemyMultiplier_BeaconNoteWave( phase, "note13384_first_" + wave, 1, "PlayerEnteredRestrictedArea",
			<100,5450,496>, 2000.0, 500.0, seats )
	}
}

bool function CampaignEnemyMultiplier_BeaconFirstRoomWavePassed( vector point )
{
	// The recorded overlook (135,7252,498) is still part of this fight. End on
	// entering the cargo floor, or actually travelling beyond its entrance.
	return CampaignEnemyMultiplier_BeaconReplayCargoEntered( point ) || point.y > 7600.0
		|| ( point.x > 1800.0 && point.y > 6500.0 )
}

bool function CampaignEnemyMultiplier_BeaconFirstRoomSeatPassed( vector playerPoint, vector seat )
{
	// 16808: this corridor progresses north. Turning to look back must not
	// rearm a vacated seat behind the player, even without travel telemetry.
	return playerPoint.y > seat.y + 128.0
}

vector ornull function CampaignEnemyMultiplier_BeaconFirstRoomArrivalSeat( entity player, int slot )
{
	// 16780: try the noted near corner first. If watched or passed, use the
	// existing farther room seats; never create actors in a traversed room.
	array<vector> nearSeats = [ < -357.534,5281.9,496.148>, < -267.397,5450.24,496.031> ]
	array<vector> farSeats = [ < -308.117,5790.27,496.148>, <466.843,5959.66,496.031> ]
	array<vector> choices = [ nearSeats[slot % 2], farSeats[slot % 2] ]
	foreach ( vector candidate in choices )
	{
		if ( CampaignEnemyMultiplier_BeaconFirstRoomSeatPassed( player.GetOrigin(), candidate ) ) continue
		if ( CampaignEnemyMultiplier_EffectVisibleBirth( player, candidate ) ) continue
		return candidate
	}
	return null
}

// Beacon survey 7880-8376. The hub and departure-airlock militia marks are excluded.
// All positions below are successful live probes; failed taps are never counted.

void function CampaignEnemyMultiplier_Beacon_entry()
{
	const string phase = "beacon_entry"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 0, phase ) )
		return
	// Accepted markers 8030, 8034.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8034_8030",
		< 3970,3900,397 >, 1000.0, 500.0,
		[ < 4017.17,4108.83,304.031 > ],
		[ < 3993.84,4202.75,304.031 > ],
		8, "", false )
}

void function CampaignEnemyMultiplier_Beacon_firstfight()
{
	const string phase = "beacon_firstfight"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 0, phase ) )
		return
	// Accepted markers 8047, 8051, 8053.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8047_8051_8053",
		< 1200,4500,300 >, 1050.0, 450.0,
		[ < 1111.18,4457.88,272.031 >, < 822.964,4293.23,502.031 >, < 501.301,4807.26,498.531 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "", false )
	// Accepted markers 8054, 8058.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8054_8058",
		< 700,4600,499 >, 950.0, 450.0,
		[ < 159.963,4624.05,491.794 >, < -343.122,4967.09,498.136 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "PlayerEnteredRestrictedArea", false )
	// Accepted markers 8064, 8067, 8069, 8072.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8064_8067_8069_8072",
		< 100,5500,496 >, 1000.0, 450.0,
		[ < 466.843,5959.66,496.031 >, < -308.117,5790.27,496.148 >, < -576.679,5256.67,449.483 >, < 65.1527,4819.78,498.531 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "PlayerEnteredRestrictedArea", false )
	// Accepted markers 8079, 8080, 8081, 8083.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8079_8080_8081_8083",
		< 130,7200,498 >, 1050.0, 450.0,
		[ < 376.728,7312.91,359.057 >, < 704.446,7117.21,269.573 >, < 783.974,6972.7,272.031 >, < 950.643,7118.62,269.575 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "LogRollRoomDoorOpen", false )
	// Accepted markers 8094, 8095, 8097.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8094_8095_8097",
		< 4100,6850,256 >, 1000.0, 450.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ < 4130.91,7643.14,240.031 >, < 4140.84,7077.37,240.031 >, < 4431.39,6961.61,240.031 > ],
		12, "", false )
	// Accepted markers 8102, 8103, 8105.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8105_8102_8103",
		< 4200,10300,400 >, 1200.0, 500.0,
		[ < 3641.36,10848.2,256.031 > ],
		[ < 4181.44,10908.3,256.031 >, < 3946.54,11032.7,256.031 > ],
		12, "", false )
	// Note 12646: remove 8113 (run-local M26), visibly suspended above the fan.
	// Other fan-room guards wait for shutdown and retain normal combat AI.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8107_8108_8113_8116",
		< 3300,10800,416 >, 1000.0, 450.0,
		[ < 2987.76,10875.3,416.031 >, < 2844.49,10573.7,416.031 >, < 3097.3,10005.6,417.269 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "Fan1Disable", false, true, false )
	// Accepted markers 8126, 8133, 8134, 8137.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8126_8133_8134_8137",
		< 2700,10400,416 >, 950.0, 450.0,
		[ < 2378.59,10159.5,416.031 >, < 3035.78,10174.9,416.031 >, < 3194.56,10280.1,416.031 >, < 2687.37,10297.4,416.031 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "Fan1Disable", false, true, false )
	// Accepted markers 8145, 8146.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8145_8146",
		< 2780,10100,1059 >, 1000.0, 800.0,
		[ < 2478.92,10414.9,1055.87 >, < 2829.35,10399.8,1059.02 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		12, "Fan1Disable", false, true, false )
}

void function CampaignEnemyMultiplier_Beacon_arc_approach()
{
	const string phase = "beacon_arc_approach"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 1, phase ) )
		return
	// Accepted markers 8161, 8162, 8164.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8161_8162_8164",
		< 3500,9500,-1633 >, 1100.0, 500.0,
		[ < 3360.39,9154.64,-1719.97 >, < 3497.09,9433.78,-1633.02 >, < 3310.36,9148.19,-1719.97 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		10, "Fan1Disable", false, true, false )
	// Accepted markers 8165, 8166, 8173.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8165_8166_8173",
		< 3500,9500,-1633 >, 1100.0, 800.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ < 3793,8368.87,-1937.18 >, < 3908.76,8649.28,-1984.97 >, < 3799,8530.97,-1984.97 > ],
		10, "", false )
	// Accepted markers 8179, 8180.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8179_8180",
		< 3500,9300,-1720 >, 1100.0, 650.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ < 3393.97,8567.12,-2101.55 >, < 3524.45,8678.36,-2101.55 > ],
		10, "", false )
	// Accepted markers 8187.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8187",
		< 3500,9300,-1720 >, 1100.0, 650.0,
		[ < 3411.8,8080.94,-1569.97 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		10, "", false, false, false )
}

void function CampaignEnemyMultiplier_Beacon_arc_return()
{
	const string phase = "beacon_arc_return"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 2, phase ) )
		return
	// Accepted markers 8210, 8212, 8215.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8210_8212_8215",
		< 3350,9500,-1633 >, 1000.0, 500.0,
		[ < 3080.11,9774.9,-1641.42 > ],
		[ < 2071.18,9542,-1647.97 >, < 2046.61,9822,-1647.97 > ],
		8, "", false )
}

void function CampaignEnemyMultiplier_Beacon_fans()
{
	const string phase = "beacon_fans"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 3, phase ) )
		return
	// Successful return probes 12656/12657 and 12658/12659/12660.
	// Separate height gates keep the fan's lower and upper platforms distinct.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_notes_12656_12657",
		<1350,9250,416>, 800.0, 250.0,
		[ <1731.72,9185.67,416.031>, <959.711,9239.22,416.031> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 8, "HasChargeTool", false, true, false )
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_notes_12658_12659_12660",
		<1300,8900,800>, 900.0, 250.0,
		[ <1709.73,8907.69,796.879>, <1040.09,8991.47,800.031>, <1054.8,8585.85,800.031> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 8, "HasChargeTool", false, true, false )
	// 12670 settled on the walkway but has no navigation: stationary only.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_notes_12670",
		< -2400,11000,800>, 1000.0, 450.0, CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -2408.39,11238.6,800.031> ], 8, "WindPanels", false, true, false )
	// ADD20204 (November 16, SP4 Horizontal Fan): valid anchored placement, settled with no
	// usable nav (YELLOW_LIMITED), so stationary only, like 12670.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_20204",
		< -1020,9484,800>, 1000.0, 450.0, CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -1074.99,9659.48,800.031> ], 8, "", false, false, false )
	// ADD20214/20215 and ADD20220/20227 (same session, SP4): valid anchored placements on the
	// fan walkway, no usable self nav, so stationary seats grouped by where they were marked.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_20214_20215",
		< -2250,10330,800>, 1000.0, 450.0, CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -2420.16,10543.7,800.031>, < -2276.88,10517,800.031> ], 8, "", false, false, false )
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_20220_20227",
		< -3090,11150,800>, 1000.0, 450.0, CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -2964.19,10985,800.031>, < -3071.34,11516,800.031> ], 8, "", false, false, false )
	// ADD20235 (< -2846.37, 12058.1, 800.031>) removed: horizontal wind fan blew this
	// stationary no-nav Spectre 1,580u down the tunnel before its trigger woke it.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_20242",
		< -2546,11496,800>, 1000.0, 450.0, CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -2376.31,11638.3,800.031> ], 8, "", false, false, false ) // ADD20242: stationary, no self nav
	// Accepted markers 8240.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8240",
		< 1050,8800,800 >, 1050.0, 500.0,
		[ < 552.046,8773.57,803.114 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		8, "", false )
	// Accepted markers 8243, 8248.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8243_8248",
		< 300,8800,800 >, 1000.0, 450.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -505.868,8758.26,800.031 >, < -301.611,8953.3,800.031 > ],
		8, "", false )
	// Accepted markers 8272, 8273, 8277.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8272_8273_8277",
		< -1000,9500,800 >, 1200.0, 450.0,
		[ < -1892.98,10287.4,798.031 >, < -1818.49,10213.8,798.031 >, < -2168.82,10342,800.031 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		8, "", false )
	// Accepted markers 8290, 8291.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8290_8291",
		< -2850,11400,800 >, 1200.0, 450.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -2118.88,11633.1,800.031 >, < -1860.59,11708.8,798.031 > ],
		8, "", false )
	// Notes 12674/12675: remove 8293 (run-local M59), suspended 72 units up.
	// Accepted markers 8297, 8299.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8297_8299",
		< -2950,11700,800 >, 1050.0, 450.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ < -3108.79,11785.3,800.031 >, < -2981.9,12045.9,800.031 > ],
		8, "", false )
}

void function CampaignEnemyMultiplier_Beacon_exit()
{
	const string phase = "beacon_exit"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 3, phase ) )
		return
	// Accepted markers 8336.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8336",
		< -2750,11550,800 >, 1050.0, 450.0,
		[ < -1685.67,12120.7,966.131 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		8, "WindPanels", false )
	// Accepted markers 8341.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8341",
		< -2750,11550,800 >, 1050.0, 450.0,
		[ < -1688,12080.7,939.477 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		8, "WindPanels", false )
	// Accepted markers 8351, 8355, 8356.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8351_8355_8356",
		< -2100,11900,960 >, 1100.0, 500.0,
		[ < -1830.07,12424.2,977.115 >, < -1863.2,12738.4,1120.03 >, < -2197.68,12797.9,1280.03 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		8, "", false )
}

void function CampaignEnemyMultiplier_Beacon_wallrun()
{
	const string phase = "beacon_wallrun"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 5, phase ) )
		return
	// Accepted markers 8365, 8367.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( phase, "beacon_marks_8365_8367",
		< -1200,5050,400 >, 1000.0, 450.0,
		[ < -1175.34,5027.3,400.031 >, < -1447.35,4948.7,400.031 > ],
		CampaignEnemyMultiplier_EmptyOrigins(),
		8, "", true )
	thread CampaignEnemyMultiplier_BeaconLastDroneStalker( phase )
}

// ADD20295 + 20297: "maybe make this the stalker and have ui m spawn when i take out last
// drone so hes there b4 i turn". One Stalker at the valid mobile placement (GREEN_NPC_NAV)
// once the return drones (note12961, this phase) have appeared and none remain alive.
void function CampaignEnemyMultiplier_BeaconLastDroneStalker( string phase )
{
	vector seat = < -1076.45,977.289,373.894 >
	bool dronesSeen = false
	while ( GetMapName() == "sp_beacon_spoke0" && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		int dronesAlive = 0
		foreach ( entity other in GetNPCArray() )
			if ( IsValid( other ) && IsAlive( other ) && other.GetClassName() == "npc_drone"
				&& other.GetScriptName() == "campaign_enemy_multiplier_" + phase )
				dronesAlive++
		if ( dronesAlive > 0 )
			dronesSeen = true
		array<entity> players = GetPlayerArray()
		if ( dronesSeen && dronesAlive == 0 && !false && players.len() > 0 && IsValid( players[0] )
			&& IsAlive( players[0] ) && CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			CampaignEnemySpawnDiagnostic evidence = CampaignEnemyMultiplier_ClassifySpawnAnchor( players[0], seat, true )
			if ( !( evidence.inFOV && evidence.hasLOS ) )
			{
				entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_stalker", TEAM_IMC, seat, < 0,90,0 >,
					"mp_weapon_hemlok", "", "", phase, "beacon_mark_20295", seat, true, true, false, false, false, false, true )
				if ( IsValid( npc ) )
				{
					CampaignEnemyMultiplier_RecordExtra( npc, phase )
					npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_FLEE )
					npc.AssaultSetGoalRadius( 128 )
					npc.AssaultSetFightRadius( 128 )
					npc.AssaultPoint( seat )
					npc.SetEnemy( players[0] )
					printt( "[CampaignBeaconLastDroneStalker] spawned", npc.GetEntIndex(), seat )
				}
				return
			}
		}
		wait 0.5
	}
}

// September 24 notes: four finite five-soldier waves and two three-drone groups.
// New inferred seats are candidates, never accepted merely because a note aimed
// nearby. Tight nav, hull clearance and visibility are checked again at admission.
void function CampaignEnemyMultiplier_BeaconSeptember24Notes()
{
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_arc_approach", "note12647_corridor", 1,
		"Fan1Disable", <2892,9902,-1623>, 1300.0, 500.0,
		[ <3603.97,9495.95,-1619.45>, <3640,9330,-1633>, <3480,9260,-1633>,
		  <3520,9520,-1633>, <3650,9690,-1633> ] )
	// First four seats are successful probes 12649/12653/12654/12655.
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_arc_return", "note12648_return", 3,
		"HasChargeTool", <3422,9655,-1633>, 1300.0, 500.0,
		[ <1596.06,9508.54,-1611.97>, <1128.78,9719.32,-1619.46>,
		  <1571.04,10046.2,-1641.74>, <1652.61,9244.79,-1655.97>, <3031.26,9656.4,-1630.41> ] )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_fans", "note12661_corridor", 3,
		"HasChargeTool", <1050,8900,800>, 1400.0, 500.0,
		[ < -1892.98,10287.4,798.031>, < -1818.49,10213.8,798.031>, < -2168.82,10342,800.031>,
		  < -1960,10450,800>, < -2020,10300,800> ] )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_exit", "note12678_stairs", 4,
		"WindPanels", < -1900,12150,980>, 1200.0, 350.0,
		[ < -2197.68,12797.9,1280.03>, < -2027.7,12797.7,1278.03>, < -2360,12800,1280>,
		  < -2520,12800,1280>, < -2680,12800,1280> ], false, true )
	// Airborne seats are derived from the route screenshots, not ground marks.
	// Use this map's native plasma drone and assets, not the Abyss beam variant.
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_wallrun", "note12680_wallrun_drones", 5,
		"", < -3950,5400,1100>, 1600.0, 800.0,
		[ < -4250,5520,1180>, < -3950,5300,1150>, < -3650,5642,1200> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_wallrun", "note12682_return_drones", 5,
		"", < -1200,4900,400>, 1800.0, 800.0,
		[ < -1892,3900,554>, < -1100,4200,654>, < -650,3800,620> ], true )
}

bool function CampaignEnemyMultiplier_BeaconNoteWaveReady( entity player, int minimumStage,
	string requiredFlag, vector triggerOrigin, float triggerRadius, float heightTolerance, bool drones, bool stairs )
{
	if ( GetCurrentStartPointIndex() < minimumStage || false || !IsValid( player ) || !IsAlive( player ) )
		return false
	if ( player.IsTitan() || player.IsWeaponDisabled()
		|| ( !drones && CampaignEnemyMultiplier_BeaconSurveyNearAlly( player.GetOrigin() ) ) )
		return false
	if ( requiredFlag != "" && !Flag( requiredFlag ) )
		return false
	// Notes 13374/13404: prepare ahead while the Pilot is still near the airlock
	// allies. Candidate positions retain their own ally/visibility/hull checks.
	if ( drones )
		return Distance2D( player.GetOrigin(), triggerOrigin ) <= triggerRadius + 1400.0
			&& fabs( player.GetOrigin().z - triggerOrigin.z ) <= heightTolerance + 800.0
	if ( Distance2D( player.GetOrigin(), triggerOrigin ) > triggerRadius
		|| fabs( player.GetOrigin().z - triggerOrigin.z ) > heightTolerance )
		return false
	if ( stairs )
	{
		// Stop before the upper landing: no spawning behind a player already up.
		if ( player.GetOrigin().z > 1120.0 )
			return false
		int defenders = 0
		foreach ( entity npc in GetNPCArray() )
		{
			if ( IsValid( npc ) && IsAlive( npc ) && npc.GetTeam() == TEAM_IMC
				&& DistanceSqr( npc.GetOrigin(), triggerOrigin ) < 2250000.0 )
				defenders++
		}
		if ( defenders > 2 )
			return false
	}
	return true
}

// September 25 notes: contextual robots, accepted marks and bounded additions.
string function CampaignEnemyMultiplier_BeaconContextClass( vector origin, bool fixedSeat )
{
	int nearby = 0
	int stalkers = 0
	foreach ( entity other in GetNPCArray() )
	{
		if ( !IsValid( other ) || !IsAlive( other ) || other.GetTeam() != TEAM_IMC
			|| Distance2DSqr( origin, other.GetOrigin() ) > 1440000.0
			|| fabs( origin.z - other.GetOrigin().z ) > 500.0 )
			continue
		string kind = other.GetClassName()
		if ( kind == "npc_soldier" || kind == "npc_spectre" || kind == "npc_stalker" || kind == "npc_drone" )
			nearby++
		table otherState = expect table( other.s )
		if ( kind == "npc_stalker" || "campaignHeavyHuman" in otherState )
			stalkers++
	}
	// 19150: "to many robot especially stalkers switch them to humans generally and
	// one heavy human npc". The one heavy per mobile ground area is now a shield
	// captain (counted with any nearby Stalker), and Spectres drop from 1 in 3 to 1 in 6.
	if ( !fixedSeat && nearby <= 2 && stalkers == 0 )
		return "npc_soldier_heavy_human"
	if ( nearby % 6 == 1 )
		return "npc_spectre"
	return "npc_soldier"
}

void function CampaignEnemyMultiplier_BeaconSeptember25Group( string phase, string ids,
	int minimumStage, string requiredFlag, bool stairs, vector trigger, array<vector> origins, bool anchored )
{
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && GetCurrentStartPointIndex() >= minimumStage
			&& ( requiredFlag == "" || Flag( requiredFlag ) )
			&& players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			if ( !stairs || ( Distance2D( players[0].GetOrigin(), trigger ) < 400.0
				&& fabs( players[0].GetOrigin().z - trigger.z ) < 220.0 ) )
				break
		}
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	// Settled probe coordinates retain their role. No forced Arc-room pursuit.
	CampaignEnemyMultiplier_BeaconSurveyBeat( phase, ids, trigger, 1000.0, 500.0,
		anchored ? CampaignEnemyMultiplier_EmptyOrigins() : origins,
		anchored ? origins : CampaignEnemyMultiplier_EmptyOrigins(), 12,
		requiredFlag, false, requiredFlag != "", false )
}

// Native pickup callback; checkpoint3 falls back to the existing HasChargeTool flag.
void function CampaignEnemyMultiplier_BeaconArcPickupStarted()
{
	if ( GetMapName() != "sp_beacon_spoke0" ) return
	file.beaconArcPickupStarted = true
	printt( "[CampaignBeaconArcRush] pickup_started", Time() )
}

void function CampaignEnemyMultiplier_BeaconArcRoomRush( entity npc, string phase )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
	npc.AssaultSetGoalRadius( 96 )
	npc.AssaultSetFightRadius( 96 )
	npc.AssaultSetArrivalTolerance( 64 )
	float nextReport = 0.0
	vector birthPost = npc.GetOrigin()
	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( false || npc.IsFrozen() || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{ wait 0.25; continue }
		entity player = players[0]
		if ( !file.beaconArcPickupStarted && !Flag( "HasChargeTool" ) )
		{
			// 19905: "some here stil dont react to me": before the pickup they ignored the
			// Pilot entirely. They now engage from their birth post; the rush still waits
			// for the pickup. Cinematic (weapons disabled) keeps them quiet as before.
			if ( player.IsWeaponDisabled() )
				npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			else
			{
				npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
				npc.SetEnemy( player )
				npc.AssaultPoint( birthPost )
			}
			wait 0.5
			continue
		}
		bool cinematic = player.IsWeaponDisabled()
		if ( cinematic )
		{
			npc.ClearEnemy()
			npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
		}
		else
		{
			npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			npc.SetEnemy( player )
			npc.SetEnemyLKP( player, player.GetOrigin() )
		}
		// Observed upper stair floor while the Pilot is busy; then their nav floor.
		vector desired = cinematic ? <3429.89,9120.3,-1719.97> : player.GetOrigin()
		vector ornull goal = NavMesh_ClampPointForAI( desired, npc )
		bool reachable = goal != null && NavMesh_IsPosReachableForAI( npc, expect vector( goal ) )
		if ( reachable ) npc.AssaultPoint( expect vector( goal ) )
		if ( Time() >= nextReport )
		{
			printt( "[CampaignBeaconArcRush] actor", npc.GetEntIndex(), "cinematic", cinematic, "reachable", reachable, "goal", goal )
			nextReport = Time() + 5.0
		}
		wait 0.75
	}
	if ( IsValid( npc ) && IsAlive( npc ) ) npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
}

void function CampaignEnemyMultiplier_BeaconSeptember25RoomWaves()
{
	const string phase = "beacon_arc_return"
	// 12919-12921 are close entry slots, not three extra simultaneous guards.
	// Reuse only vacated slots for two finite five-actor waves.
	array<vector> seats = [ <3886.11,8422.77,-2101.55>, <3875.97,8445.62,-2101.55>,
		<3842.93,8485.46,-2097.58>, <3886.11,8422.77,-2101.55>, <3842.93,8485.46,-2097.58> ]
	for ( int wave = 0; wave < 2; wave++ )
	{
		if ( wave == 1 )
		{
			float elapsed = 0.0
			while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			{
				wait 0.25
				if ( false || ( !file.beaconArcPickupStarted && !Flag( "HasChargeTool" ) ) )
					continue
				elapsed += 0.25
				array<entity> players = GetPlayerArray()
				if ( elapsed >= 10.0 && players.len() > 0 && IsValid( players[0] )
					&& CampaignEnemyMultiplier_ContinuedHostiles( players[0], <3707,8546,-2098>, 850.0 ) <= 3 )
					break
			}
		}
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			return
		CampaignEnemyMultiplier_BeaconNoteWave( phase, "note12922_room_" + wave, wave == 0 ? 2 : 3, wave == 0 ? "" : "HasChargeTool",
			<3500,8900,-1850>, 1100.0, 600.0, seats )
	}
}

// Notes17788 and validated ADD17785/17791: two waiting ground defenders
// before fan shutdown. Their floors were walked and probed with Fan1 active.
// 17703/17765/17773: one finite drone per wall, hull and sight probed Nov9.
void function CampaignEnemyMultiplier_BeaconNovemberWallrunDrones()
{
	// 18074/18286 "never at end of run": each waiting post moves to the middle of
	// its observed wallrun (ticks: lane 5 x 1277..3882, lane 6 x 2939..3827,
	// lane 7 y 7952..9835). Probe reviews/beacon-november11-wall-mid-air.json:
	// open seat and full sight from each run's start. Old posts were at/after the end.
	// 18570: the mid-corridor post hid behind a pillar (sees_pilot false); move to
	// the south (left, facing west) side. 32-unit seat clear, ceiling z≈692, full
	// sight from the north-wall run (reviews/beacon-november13-wall-left-air.json).
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_firstfight", "note17703_wallrun", 0, "",
		<2500,4484,400>, 2500.0, 650.0, [ <2900,4450,520> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_firstfight", "note17765_wallrun", 0, "",
		<3500,6976,300>, 1800.0, 650.0, [ <3380,7000,470> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_firstfight", "note17773_wallrun", 0, "",
		<4144,9500,350>, 1800.0, 650.0, [ <4167,9200,330> ], true ) // 19665: lower and further away (reviews/beacon-november14-lane7-drone-air.json)
}

void function CampaignEnemyMultiplier_BeaconNovemberWaitingMarks()
{
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_17785_17791", 1, "", false,
		<3338.37,11024.7,415.057>, [ <3150.19,10666.8,416.031>, <3037.44,10787.9,416.031> ], false )
	// 17870: these validated guards wait in the return room after pickup.
	thread CampaignEnemyMultiplier_BeaconSurveyBeat( "beacon_arc_return", "beacon_marks_17864_17865",
		<3263.93,9698.06,-1631.97>, 900.0, 300.0,
		[ <2959.08,9589.56,-1611.97>, <2891.9,9971.3,-1633.08> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2, "HasChargeTool", false, false, false )
	// 17795: the two surviving marked side walkways must exist before shutdown.
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12903_12908_pre_fan", 1, "", false,
		<2688.03,10385.3,417.555>, [ <3122.23,10120.6,416.031>, <2335.51,9113.6,416.031> ], false )
	// Nov 11 ADD18196/18198/18212 (SP4): live-validated "settled" placements.
	// Rejected 18194 is superseded by 18196 at nearly the same point; rejected
	// 18207 (unsafe floor) had no valid retry and is not added.
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_fans", "beacon_marks_18196_18198_18212", 4, "", false,
		< -941.57,9552.13,802.031>, [ < -818.783,9502.66,804.031>, < -1064.36,9601.6,800.031>, < -1180.2,10318.8,799.229> ], false )
}

void function CampaignEnemyMultiplier_BeaconSeptember25Notes()
{
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_entry", "beacon_marks_12843_12844_12845_12846", 0, "", false, < 924.132,3730.7,266.031 >,
		[ < 924.132,3730.7,266.031>, < 1098.39,3840.24,280.031>, < 1111.31,3669.11,280.031>, < 673.795,3751.57,280.031> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_entry", "beacon_marks_12848_12849_12850", 0, "", false, < 3681.73,4251.73,300.031 >,
		[ < 3681.73,4251.73,300.031>, < 3629.98,4035.47,300.031>, < 3836.36,3972.05,302.273> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12859_12860_12861_12862_12863_12864_12865_12867_12868_12869", 0, "", false, < 1139.94,4403.31,272.031 >,
		[ < 1139.94,4403.31,272.031>, < 1285.89,4561.99,272.031>, < 925.269,4277.08,502.031>, < 700.304,4330,502.031>, < 489.998,4934.56,498.531>, < 381.241,4701.52,498.531>, < -9.03078,4596.94,498.531>, < 71.7556,4988.4,498.531>, < 291.256,4622.01,498.531>, < 444.524,4945.15,498.531> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12873_12875_12876_12882_12883_12885_12887_12888", 0, "", false, < 4395.04,7396.54,240.031 >,
		[ < 4395.04,7396.54,240.031>, < 4322.33,6919.16,240.031>, < 4169.16,6946.12,240.031>, < 4253.34,7044.77,240.031>, < 4217.67,7286.5,240.031>, < 4209.35,7498.43,240.031>, < 4055.95,7472.24,240.031>, < 4145.06,7845.09,240.031> ], true )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12893_12894", 0, "", false, < 3532.57,10692.5,253.573 >,
		[ < 3532.57,10692.5,253.573>, < 3585.69,10862.6,256.031> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12895_12896_12897_12898_12899_12902_12903_12904_12905_12906_12907_12908", 1, "Fan1Disable", false, < 3335.94,11043.7,415.057 >,
		[ < 3335.94,11043.7,415.057>, < 2800.64,10662.2,419.113>, < 3258.07,10633.2,416.031>, < 3064.8,10702,416.031>, < 2347.96,10196.8,416.031>, < 2313.88,10217.2,416.031>, < 3122.23,10120.6,416.031>, < 3163.3,9233.26,416.031>, < 3239.2,9461.5,416.031>, < 2575.35,9075.67,416.031>, < 2845.46,9074.11,416.031>, < 2335.51,9113.6,416.031> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12909_12910_12913_12914_12915_12916_12917_12918", 1, "Fan1Disable", false, < 2673.97,8950.39,800.031 >,
		[ < 2673.97,8950.39,800.031>, < 2717.37,9065.99,800.031>, < 2873.93,10390.3,1055.87>, < 2883.58,10501.5,1055.87>, < 2982.01,10368.1,1055.87>, < 2420.69,10288.1,1055.87>, < 2685.07,10498.9,1062.1>, < 2682.12,10247.5,1059.02> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_arc_return", "beacon_marks_12924_12925_12926_12928_12929", 3, "HasChargeTool", true, < 3463,9125,-1720 >,
		[ < 3316.89,9703.01,-1631.97>, < 3482.26,9646.43,-1633.02>, < 2843.38,10162.7,-1655.97>, < 3040.03,9560.76,-1611.97>, < 2852.25,9721.54,-1608.21> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_arc_return", "beacon_marks_12935_12937_12938", 3, "HasChargeTool", false, < 1307.72,9415.92,-1618.97 >,
		[ < 1307.72,9415.92,-1618.97>, < 1231.72,10112.8,-1655.97>, < 1540.87,9922.53,-1619.08> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_arc_return", "beacon_marks_12934_12936", 3, "HasChargeTool", false, < 1544.05,9493.2,-1613.88 >,
		[ < 1544.05,9493.2,-1613.88>, < 992.874,9820.09,-1647.96> ], true )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_fans", "beacon_marks_12939_12940_12941_12942", 3, "HasChargeTool", false, < 998.539,9212.14,416.031 >,
		[ < 998.539,9212.14,416.031>, < 804.183,9409.09,416.031>, < 979.122,10101.3,416.031>, < 1494.91,10184.8,417.269> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_fans", "beacon_marks_12946_12947_12948_12949", 3, "WindPanels", false, < 109.553,8702.95,800.031 >,
		[ < 109.553,8702.95,800.031>, < 397.887,8627.61,800.031>, < 662.83,8794.65,796.879>, < 865.163,8948.18,805.32> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_fans", "beacon_marks_12944", 3, "WindPanels", false, < -561.921,8545.03,800.385 >,
		[ < -561.921,8545.03,800.385> ], true )
	thread CampaignEnemyMultiplier_BeaconSeptember25RoomWaves()
	// Six requested drone sections, three native plasma drones each. These
	// bounded air candidates still need hull, occupancy and live-cap admission.
	// 17971/18237: the original posts (x -1500/-1100/-1500, y 3000/3100/3400,
	// z 500) are open air under a z≈757 ceiling, yet all three drones ended on
	// the roof (floor z 912) within 4 s regardless of Freeze or an AssaultPoint
	// hold. Probes 2026-11-11 (reviews/beacon-november11-entry-air.json): these
	// posts are open air under the z≈760 ceiling, visible from the entry, with a
	// clear 128-unit hull route to the entry floor and >=397 units from Militia;
	// a native drone flies inside here at x -203, y 2640, z 622.
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_entry", "note12841_drones", 0, "",
		< -1196,2421,392>, 1100.0, 650.0,
		[ < -850,2800,600>, < -450,2820,600>, < -250,2900,600> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_entry", "note12842_drones", 0, "",
		< -10,3134,266>, 1100.0, 650.0,
		// 19472/19475: slot 0 sank into the pit from <100,3300,420>; moved to the aimed
		// spot by the wall, the only full 128-hull clear candidate (reviews/beacon-november14-entry-drone-air.json).
		[ <230,3620,560>, <330,3650,500>, <198,3880,540> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_entry", "note12847_drones", 0, "",
		<1104,3757,280>, 1800.0, 650.0,
		[ <2100,4072,520>, <2700,3830,560>, <3300,3708,540> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_firstfight", "note12853_drones", 0, "",
		<3990,4540,304>, 1200.0, 650.0,
		[ <3732,4400,540>, <3240,4218,590>, <2950,4016,560> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_firstfight", "note12870_drones", 0, "",
		<1017,6917,272>, 1500.0, 650.0,
		[ <2500,7300,580>, <2700,7390,600>, <2900,7292,580> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_firstfight", "note12892_drones", 0, "",
		<4270,7894,240>, 1600.0, 700.0,
		[ <3100,7320,540>, <3300,7400,520>, <3500,7370,500> ], true )
}

// Explicit replay decisions; identities and unaffected source arrays stay stable.
bool function CampaignEnemyMultiplier_BeaconReviewSeatEnabled( string anchorSet, int index )
{
	if ( index == 1 && ( anchorSet == "beacon_marks_17864_17865" || anchorSet == "beacon_marks_8365_8367" ) )
		return false // 22551 and 22680
	// Wallrun landing: retain six of eleven ground guards, opening the right
	// side and the Pilot's landing spot without moving the surviving posts.
	if ( anchorSet == "beacon_marks_8094_8095_8097" && index == 2 )
		return false
	if ( anchorSet == "beacon_marks_8064_8067_8069_8072" && index == 2 )
		return false // REMOVE19630: M39 at < -576.679,5256.67,449.483 >.
	if ( anchorSet == "beacon_marks_12903_12908_pre_fan" && index == 1 )
		return false // REMOVE19678: M61 Spectre at < 2335.51,9113.6,416.031 >.
	if ( anchorSet == "beacon_marks_13375_13376" && index == 1 )
		return false // REMOVE20077: M8 entry-corner Spectre at < 191.009,2912.93,264.031 >.
	if ( anchorSet == "beacon_marks_12873_12875_12876_12882_12883_12885_12887_12888" )
		return index != 1 && index != 2 && index != 3 && index != 6
	if ( anchorSet == "beacon_marks_8105_8102_8103" && index == 0 )
		return false // Removed M7: 12981/12986 birth provenance.
	if ( anchorSet == "beacon_marks_8145_8146" && index == 0 )
		return false // 12990 replaces this old seat within 64 units.
	if ( anchorSet == "beacon_marks_12859_12860_12861_12862_12863_12864_12865_12867_12868_12869" )
		return index != 2 && index != 3 && index != 5 && index != 7 && index != 9 // REMOVE16768, including transferred reserve.
	if ( anchorSet == "beacon_marks_12895_12896_12897_12898_12899_12902_12903_12904_12905_12906_12907_12908" )
		return index == 0 || index == 1 || index == 3 || index == 8 // 12903/12908 moved to pre-fan pair (17795).
	if ( anchorSet == "beacon_marks_12909_12910_12913_12914_12915_12916_12917_12918" )
		return false // Replaced by the five latest marks, never stacked.
	if ( anchorSet == "beacon_marks_12939_12940_12941_12942" )
		return index == 0 || index == 3 // 18167: edge shooters cut from four to two, kept spread apart.
	if ( anchorSet == "beacon_marks_12843_12844_12845_12846" && index == 2 )
		return false // REMOVE18266: exact identity M9, entry platform seat <1111.31,3669.11,280.031>.
	return true
}

bool function CampaignEnemyMultiplier_BeaconReviewPinned( vector point )
{
	bool entryPlatform = point.x >= 600 && point.x <= 1150 && point.y >= 3600 && point.y <= 3950
		&& point.z >= 250 && point.z <= 310
	bool firstLedge = point.x >= -700 && point.x <= 1200 && point.y >= 4200 && point.y <= 5400
		&& point.z >= 440 && point.z <= 530
	return entryPlatform || firstLedge
}

void function CampaignEnemyMultiplier_BeaconPinnedCombat( entity npc, vector seat, bool preserveSupportedMovement = false,
	bool runnerOnArrival = false, string runnerPhase = "", bool ambushUntilClose = false )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	// Fire locally without Freeze, chase goals, teleporting or replacement.
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
	npc.AssaultSetGoalRadius( 16 )
	npc.AssaultSetFightRadius( 32 )
	npc.AssaultSetArrivalTolerance( 16 )
	npc.AssaultPoint( seat )
	int unsupported = 0
	wait 1.0
	while ( GetMapName() == "sp_beacon_spoke0" && IsValid( npc ) && IsAlive( npc ) )
	{
		if ( false )
		{
			wait 0.25
			continue
		}
		vector current = npc.GetOrigin()
		TraceResults floor = TraceLine( current + <0,0,24>, current - <0,0,64>,
			npc, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		// Note 17981: horizontal drift on a supported floor deleted a live actor in view.
		// Note 18799: so did a step onto another storey (M28, 56 units up). Only a missing
		// floor is grounds for removal; any drift on supported ground re-issues the post.
		if ( floor.fraction >= 1.0 || fabs( current.z - floor.endPos.z ) > 24.0 )
			unsupported++
		else
		{
			unsupported = 0
			if ( !preserveSupportedMovement && ( Distance2DSqr( current, seat ) > 16384.0 || fabs( current.z - seat.z ) > 48.0 ) )
				npc.AssaultPoint( seat )
		}
		array<entity> viewers = GetPlayerArray()
		if ( unsupported >= 3 && viewers.len() > 0 && IsValid( viewers[0] ) )
		{
			CampaignEnemySpawnDiagnostic sight = CampaignEnemyMultiplier_ClassifySpawnAnchor( viewers[0], current, true )
			if ( sight.inFOV && sight.hasLOS )
				unsupported = 2 // never remove in front of the Pilot; recheck once out of view
		}
		if ( unsupported >= 3 )
		{
			printt( "[CampaignBeaconReview] removed unsupported/displaced ledge actor", npc.GetEntIndex(), seat, current )
			CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_BeaconPinnedCombat" )
			npc.Destroy()
			return
		}
		array<entity> players = GetPlayerArray()
		if ( ambushUntilClose && players.len() > 0 && IsValid( players[0] ) )
		{
			// 18098/19685: stay unaware (back turned) until the Pilot actually attacks: any
			// of the trio hurt alerts all three; only bumping into a guard (96) also alerts.
			if ( !file.beaconControlAmbushGuards.contains( npc ) )
				file.beaconControlAmbushGuards.append( npc )
			// 20145: "should become aware of mee once i use melee etc or shoot one": a guard
			// that is hurt OR already dead (melee/headshot kills end its own loop) alerts all.
			foreach ( entity guard in file.beaconControlAmbushGuards )
				if ( !IsValid( guard ) || !IsAlive( guard ) || guard.GetHealth() < guard.GetMaxHealth() )
					file.beaconControlAmbushAlerted = true
			if ( !file.beaconControlAmbushAlerted && Distance( players[0].GetOrigin(), current ) > 96.0 )
			{
				npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
				wait 0.25
				continue
			}
			ambushUntilClose = false
			printt( "[CampaignBeaconAmbush] alerted", npc.GetEntIndex(), "seat", seat )
		}
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) && !players[0].IsWeaponDisabled() )
		{
			npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			npc.SetLookDistOverride( 3200 )
			npc.SetEnemy( players[0] )
			CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
			// 18375: once the Pilot reaches this pair's floor area (or is in clear
			// sight nearby), the designated runner leaves its seat and pushes him.
			if ( runnerOnArrival )
			{
				vector p = players[0].GetOrigin()
				bool arrived = Distance2D( p, seat ) <= 1100.0 && fabs( p.z - seat.z ) <= 160.0
				if ( arrived || ( Distance( p, current ) <= 1600.0 && npc.CanSee( players[0] ) ) )
				{
					npc.EnableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER )
					printt( "[CampaignBeaconRunner] released", npc.GetEntIndex(), "seat", seat, "pilot", p, "arrived", arrived )
					thread CampaignEnemyMultiplier_BeaconRunnerRush( npc, runnerPhase ) // 20133: a real runner, not a slow pressure goal
					return
				}
			}
		}
		wait 0.50
	}
}

// 20133: "still dont get lose uup runner vibees here". The released runner went through
// DynamicPressure, which only moves when a distributed pressure goal near the Pilot is
// found (none from a lower floor). This rush heads for the nearest reachable point toward
// the Pilot every second, without stopping for cover, and closes half the gap when the
// Pilot himself is unreachable.
void function CampaignEnemyMultiplier_BeaconRunnerRush( entity npc, string phase )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	npc.DisableNPCFlag( NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.SetLookDistOverride( 3200 )
	npc.AssaultSetGoalRadius( 96 )
	npc.AssaultSetFightRadius( 96 )
	npc.AssaultSetArrivalTolerance( 64 )
	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.5
			continue
		}
		entity player = players[0]
		npc.SetEnemy( player )
		vector ornull goal = NavMesh_ClampPointForAI( player.GetOrigin(), npc )
		if ( goal == null || !NavMesh_IsPosReachableForAI( npc, expect vector( goal ) ) )
		{
			vector halfway = ( npc.GetOrigin() + player.GetOrigin() ) * 0.5
			goal = NavMesh_ClampPointForAI( halfway, npc )
		}
		if ( goal != null )
			npc.AssaultPoint( expect vector( goal ) )
		wait 1.0
	}
}

vector ornull function CampaignEnemyMultiplier_BeaconDroneAirSeat( vector requested )
{
	// Bounded same-column clearance search; no room-wide random placement.
	array<float> heights = [ 0.0, -96.0, 96.0, -192.0, 192.0 ]
	foreach ( float height in heights )
	{
		vector candidate = requested + Vector( 0, 0, height )
		TraceResults hull = TraceHull( candidate, candidate + <0,0,1>, < -64,-64,-40>, <64,64,40>,
			null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( !hull.startSolid && hull.fraction == 1.0 )
			return candidate
	}
	return null
}

void function CampaignEnemyMultiplier_BeaconSeptember26Notes()
{
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12987_12988", 1,
		"", false, <2699,9000,800>,
		[ <2699.33,8913.54,800.031>, <2667.32,8999.56,800.031> ], false )
	thread CampaignEnemyMultiplier_BeaconSeptember25Group( "beacon_firstfight", "beacon_marks_12989_12990_12991", 1,
		"", false, <2700,10420,1060>,
		[ <2909.12,10406.8,1055.87>, <2514.42,10467,1059.02>, <2698.62,10492.4,1062.1> ], false )
	// 19002: the October 3 pit posts were ~1500 from the landing and arrived late.
	// Stage-6 probe (reviews/beacon-november13-return-air.json): clear pit air at
	// z 600 (ceiling ~760), 380-1000 from the landing, >= 360 from the squad then.
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_wallrun", "note12961_return_drones", 5, "",
		< -1142,2336,392>, 1500.0, 800.0,
		[ < -1150,2700,600>, < -650,2640,600>, < -250,2900,600> ], true )
	thread CampaignEnemyMultiplier_BeaconNoteWave( "beacon_entry", "note12964_more_drones", 0, "",
		<4064,3814,304>, 1800.0, 700.0,
		[ <3768,4124,492>, <4253,4888,469>, <4556,4544,492> ], true )
}

bool function CampaignEnemyMultiplier_BeaconWaveBypassesPath( string noteId )
{
	return noteId == "note12647_corridor" || noteId == "note12648_return" || noteId == "note12661_corridor"
}

bool function CampaignEnemyMultiplier_BeaconLandingDronePassed( vector point )
{
	return GetCurrentStartPointIndex() > 1 || point.y > 9000.0
}

bool function CampaignEnemyMultiplier_BeaconLandingDroneReady( entity player )
{
	if ( GetMapName() != "sp_beacon_spoke0" || GetCurrentStartPointIndex() != 1
		|| false || !IsValid( player ) || !IsAlive( player )
		|| player.IsTitan() || player.IsWeaponDisabled() )
		return false
	vector point = player.GetOrigin()
	if ( CampaignEnemyMultiplier_BeaconLandingDronePassed( point ) )
		return false
	if ( !file.beaconLandingDronesStarted )
	{
		// 16761/16831: the recorded approach starts at x1061 before the first
		// wallrun. Prepare concealed air posts ahead, without requiring landing.
		if ( point.x < 800 || point.x > 4700
			|| point.y < 6700 || point.y > 8100 || point.z < 100 || point.z > 850 )
			return false
		file.beaconLandingDronesStarted = true
		printt( "[CampaignBeaconLanding] armed", point, "ground_guards", 6, "drone_budget", 6, "max_alive", 2 )
	}
	return point.x >= 800 && point.x <= 5000 && point.y >= 6700 && point.y <= 9000
		&& point.z >= 100 && point.z <= 850
}

bool function CampaignEnemyMultiplier_BeaconLandingDroneSlotReady()
{
	// Only actual deaths release a replacement. Destruction/cleanup does not
	// replenish this finite budget, and two independent queues share the cap.
	return file.beaconLandingDronesSpawned < 6
		&& file.beaconLandingDronesSpawned - file.beaconLandingDroneDeaths < 2
		&& Time() >= file.beaconLandingNextDroneAt
}

void function CampaignEnemyMultiplier_BeaconLandingDroneDeath( entity npc )
{
	npc.EndSignal( "OnDestroy" )
	npc.WaitSignal( "OnDeath" )
	if ( npc in file.spawnDiagnostics && file.spawnDiagnostics[npc].cleanupRequested )
		return
	file.beaconLandingDroneDeaths++
	file.beaconLandingNextDroneAt = Time() + 2.0
	printt( "[CampaignBeaconLanding] death", "spawned", file.beaconLandingDronesSpawned,
		"deaths", file.beaconLandingDroneDeaths, "remaining_budget", 6 - file.beaconLandingDronesSpawned )
}

void function CampaignEnemyMultiplier_BeaconNoteWave( string phase, string noteId, int minimumStage,
	string requiredFlag, vector triggerOrigin, float triggerRadius, float heightTolerance,
	array<vector> origins, bool drones = false, bool stairs = false )
{
	bool firstRoomWave = noteId.find( "note13384_first_" ) == 0
	bool arcRoomWave = noteId == "note12922_room_0" || noteId == "note12922_room_1"
	bool roomWave = arcRoomWave || firstRoomWave
	bool landingDrone = drones && ( noteId == "note12870_drones" || noteId == "note12892_drones" )
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( landingDrone && players.len() > 0 && IsValid( players[0] )
			&& CampaignEnemyMultiplier_BeaconLandingDronePassed( players[0].GetOrigin() ) )
			return
		if ( firstRoomWave && players.len() > 0 && IsValid( players[0] )
			&& CampaignEnemyMultiplier_BeaconFirstRoomWavePassed( players[0].GetOrigin() ) )
		{
			printt( "[CampaignBeaconFirstRoom] stop", noteId, "left_room_before_admission" )
			return
		}
		if ( stairs && players.len() > 0 && IsValid( players[0] )
			&& GetCurrentStartPointIndex() >= 5 && players[0].GetOrigin().z > 1120.0 )
			return
		if ( players.len() > 0 && ( landingDrone ? CampaignEnemyMultiplier_BeaconLandingDroneReady( players[0] )
			: CampaignEnemyMultiplier_BeaconNoteWaveReady( players[0], minimumStage,
				requiredFlag, triggerOrigin, triggerRadius, heightTolerance, drones, stairs ) ) )
			break
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	int spawned = 0
	float activeSeconds = 0.0
	float reportAt = 0.0
	float firstRoomNextPairAt = noteId == "note13384_first_reserve" ? Time() + 5.0 : 0.0
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		if ( ( noteId != "note12853_drones" || index != 1 ) // REMOVE16756, M51.
			&& ( noteId != "note12964_more_drones" || index != 2 ) // REMOVE18292, M50 at <4556,4544,492>.
			// 18545 (screenshots 1039/1043): one of the pair at the drone-path shaft entry
			// (M15) and one of the pair later in the same shaft (M18).
			&& ( noteId != "note12842_drones" || index != 1 )
			&& ( noteId != "note12847_drones" || index != 1 )
			// 18958: the corridor stacked 8 actors (this wave reused the 8272 seats).
			// Keep two of five (now human-only): drop the duplicate of 8272 seat 0 and two more.
			&& ( noteId != "note12661_corridor" || ( index != 0 && index != 1 && index != 3 ) )
			// 18983: the stairs wave's seat 0 duplicates 8351 seat 2 (both < -2197.68,12797.9,1280.03 >).
			&& ( noteId != "note12678_stairs" || index != 0 )
			// 19919: "thesse guys who spawn from under there after i get the energy gun are a
			// bit unnecessary": the second Arc-room wave (lower room, rushes after pickup) is cut.
			&& noteId != "note12922_room_1" )
			pending.append( index )
	// One finite queue. Landing drones spend their six existing seats on
	// staggered, death-gated arrivals; pause/kill waiting consumes no deadline.
	while ( pending.len() > 0 && activeSeconds < ( drones ? 120.0 : ( roomWave ? 60.0 : 30.0 ) ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		wait 0.25
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			continue
		entity player = players[0]
		if ( landingDrone && CampaignEnemyMultiplier_BeaconLandingDronePassed( player.GetOrigin() ) )
		{
			printt( "[CampaignBeaconLanding] stop", noteId, "left_landing", "pending", pending.len() )
			break
		}
		if ( firstRoomWave && CampaignEnemyMultiplier_BeaconFirstRoomWavePassed( player.GetOrigin() ) )
		{
			printt( "[CampaignBeaconFirstRoom] stop", noteId, "left_room", "pending", pending.len(), "player", player.GetOrigin() )
			break
		}
		if ( stairs && player.GetOrigin().z > 1120.0 )
			break
		// The thinning condition opens the wave once; its own arrivals do not
		// repeatedly close admission and turn the wave into casualty refills.
		if ( !( landingDrone ? CampaignEnemyMultiplier_BeaconLandingDroneReady( player )
			: CampaignEnemyMultiplier_BeaconNoteWaveReady( player, minimumStage, requiredFlag,
				triggerOrigin, triggerRadius, heightTolerance, drones, false ) ) )
		{
			if ( firstRoomWave && Time() >= reportAt )
			{
				printt( "[CampaignBeaconFirstRoom] retry", noteId, "admission_gate", "stage", GetCurrentStartPointIndex(),
					"flag", Flag( requiredFlag ), "weapons_disabled", player.IsWeaponDisabled(),
					"near_ally", CampaignEnemyMultiplier_BeaconSurveyNearAlly( player.GetOrigin() ), "player", player.GetOrigin() )
				reportAt = Time() + 5.0
			}
			continue
		}
		if ( landingDrone && !CampaignEnemyMultiplier_BeaconLandingDroneSlotReady() )
			continue
		if ( firstRoomWave && Time() < firstRoomNextPairAt ) continue
		if ( !arcRoomWave || file.beaconArcPickupStarted || Flag( "HasChargeTool" ) ) activeSeconds += 0.25
		int index = pending[0]
		pending.remove( 0 )
		vector requested = origins[index]
		vector origin = requested
		if ( firstRoomWave )
		{
			vector ornull arrival = CampaignEnemyMultiplier_BeaconFirstRoomArrivalSeat( player, index )
			if ( arrival == null )
			{
				if ( player.GetOrigin().y <= 6087.66 ) pending.append( index )
				if ( Time() >= reportAt )
				{
					printt( "[CampaignBeaconFirstRoom] retry", noteId, index, "visible_seat", "or_passed" )
					reportAt = Time() + 5.0
				}
				continue
			}
			requested = expect vector( arrival )
			origin = requested
		}
		if ( firstRoomWave && CampaignEnemyMultiplier_BeaconFirstRoomSeatPassed( player.GetOrigin(), requested ) )
		{
			printt( "[CampaignBeaconFirstRoom] skipped_passed_seat", noteId, index, requested, "player", player.GetOrigin() )
			continue // Consume this seat; never refill the room behind the Pilot.
		}
		if ( drones )
		{
			vector ornull air = CampaignEnemyMultiplier_BeaconDroneAirSeat( requested )
			// 18799: the lane-5 wallrun post only fits a drone-sized seat (probed 32-unit
			// clear, reviews/beacon-november13-wall-left-air.json); the 128 hull rejected it.
			if ( air == null && noteId == "note17703_wallrun" )
			{
				TraceResults small = TraceHull( requested, requested + <0,0,1>, < -16,-16,0>, <16,16,32>,
					null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
				if ( !small.startSolid && small.fraction == 1.0 )
					air = requested
			}
			if ( air == null )
			{
				printt( "[CampaignBeaconNotes] rejected all five air heights", noteId, index, requested )
				continue
			}
			origin = expect vector( air )
		}
		if ( !drones )
		{
			vector ornull nav = NavMesh_ClampPointForHullWithExtents( requested, HULL_HUMAN, <64,64,48> )
			if ( nav == null )
			{
				printt( "[CampaignBeaconNotes] rejected no nav", noteId, index, requested )
				continue
			}
			origin = expect vector( nav )
			if ( Distance2DSqr( origin, requested ) > 4096.0 || fabs( origin.z - requested.z ) > 48.0 )
			{
				printt( "[CampaignBeaconNotes] rejected nav drift", noteId, index, requested, origin )
				continue
			}
		}
		CampaignEnemySpawnDiagnostic evidence = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( !roomWave && !landingDrone && evidence.movementConfident && evidence.traversed && evidence.behind )
		{
			printt( "[CampaignBeaconNotes] rejected passed seat", noteId, index, origin )
			continue
		}
		vector mins = drones ? < -64,-64,-40> : < -16,-16,2>
		vector maxs = drones ? <64,64,40> : <16,16,72>
		TraceResults hull = TraceHull( origin, origin + <0,0,1>, mins, maxs, null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		bool allyBlocked = CampaignEnemyMultiplier_BeaconSurveyNearAlly( origin )
		// 19002: the return drones wait over the pit beside the landing, where the squad
		// stands (user approved "Yes, move closer"); same local body buffer, 300 units.
		if ( noteId == "note12841_drones" || noteId == "note12842_drones" || noteId == "note12961_return_drones" )
		{
			// These Pilot-locked entry drones now approach the entrance. Keep a
			// local body buffer, not the 1200-unit exclusion that prevented entry.
			allyBlocked = false
			foreach ( entity ally in GetNPCArray() )
				if ( IsValid( ally ) && IsAlive( ally ) && ally.GetTeam() == TEAM_MILITIA && Distance( origin, ally.GetOrigin() ) < 320.0 ) allyBlocked = true
		}
		if ( allyBlocked )
		{
			if ( firstRoomWave && Time() >= reportAt )
			{
				printt( "[CampaignBeaconFirstRoom] retry", noteId, index, "ally_near_seat", origin )
				reportAt = Time() + 5.0
			}
			pending.append( index )
			continue
		}
		if ( hull.startSolid || hull.fraction < 1.0 )
		{
			printt( "[CampaignBeaconNotes] rejected blocked/ally seat", noteId, index, origin )
			continue
		}
		if ( landingDrone )
		{
			// Engine-probed approach across the wallrun gap; verify again after
			// any same-column air-seat adjustment. Never force flight through walls.
			TraceResults route = TraceHull( origin, <3900,7480,500>, mins, maxs,
				null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
			if ( route.startSolid || route.fraction < 1.0 )
			{
				printt( "[CampaignBeaconLanding] rejected_air_route", noteId, index, origin )
				continue
			}
		}
		bool visible = evidence.inFOV && evidence.hasLOS
		bool capacity = !visible && CampaignEnemyMultiplier_CanSpawnExtra( phase )
		bool clear = capacity && CampaignEnemyMultiplier_IsSpawnAreaClear( origin, drones ? 192.0 : 80.0 )
		if ( visible || !capacity || !clear )
		{
			if ( firstRoomWave && Time() >= reportAt )
			{
				printt( "[CampaignBeaconFirstRoom] retry", noteId, index, visible ? "visible_seat" : ( !capacity ? "live_cap" : "occupied_seat" ),
					"active_seconds", activeSeconds, "pending", pending.len() + 1 )
				reportAt = Time() + 5.0
			}
			pending.append( index )
			continue
		}
		// Room reinforcements vary ordinary soldiers/Spectres on these raised
		// surveyed floors; no heavy conversion in a shaft or on a ledge.
		// 19646: the first-room waves (reserve was all Spectres) are now human.
		string waveClass = drones ? "npc_drone" : "npc_soldier"
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( waveClass, TEAM_IMC,
			origin, <0,0,0>, drones ? "" : "mp_weapon_hemlok", drones ? "npc_drone_plasma" : "", "", phase,
			noteId + "_" + index, requested, true, !drones, ( roomWave && !firstRoomWave ) || landingDrone, drones || arcRoomWave, false, drones || arcRoomWave,
			// 18958/18983: these waves were rolled into Spectres/Stalkers at spawn ("less robots").
			firstRoomWave || noteId == "note12661_corridor" || noteId == "note12678_stairs" )
		if ( IsValid( npc ) )
		{
			if ( CampaignEnemyMultiplier_BeaconWaveBypassesPath( noteId ) )
			{
				table state = expect table( npc.s )
				if ( "campaignNpcBirthV1" in state )
				{
					table birth = expect table( state["campaignNpcBirthV1"] )
					birth.pathCheckBypassed <- true
					birth.fields = expect string( birth.fields ) + " path_check_bypassed=true"
				}
			}
			if ( !drones && !CampaignEnemyMultiplier_BeaconWaveBypassesPath( noteId ) )
			{
				// Check the specified local exit, not a pilot above it mid-traversal.
				// Substation 03's geometric centre is over the pit (no nav). Use
				// the native door group's surveyed walkable goal on the room floor.
				vector routeGoal = firstRoomWave ? <56.603,6082.24,496.031> : ( roomWave ? <3707,8546,-2098> : player.GetOrigin() )
				vector ornull goal = NavMesh_ClampPointForAI( routeGoal, npc )
				if ( goal == null || !NavMesh_IsPosReachableForAI( npc, expect vector( goal ) ) )
				{
					if ( firstRoomWave )
						printt( "[CampaignBeaconFirstRoom] rejected_path", noteId, index, "goal_has_nav", goal != null,
							"requested_goal", routeGoal, "resolved_goal", goal, "actor_origin", npc.GetOrigin() )
					printt( "[CampaignBeaconNotes] rejected unreachable actor", noteId, index, origin )
					CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_BeaconNoteWave" )
					npc.Destroy()
					continue
				}
				if ( firstRoomWave )
					printt( "[CampaignBeaconFirstRoom] admitted", noteId, index, "entity", npc.GetEntIndex(), "origin", origin, "goal", goal )
			}
			CampaignEnemyMultiplier_RecordExtra( npc, phase )
			if ( landingDrone )
			{
				file.beaconLandingDronesSpawned++
				file.beaconLandingNextDroneAt = Time() + 2.0
				thread CampaignEnemyMultiplier_BeaconLandingDroneDeath( npc )
				npc.AssaultSetGoalRadius( 128 )
				npc.AssaultSetArrivalTolerance( 96 )
				npc.AssaultPoint( origin ) // Hold the wallrun-side post until passed.
				printt( "[CampaignBeaconLanding] arrival", noteId, index, "entity", npc.GetEntIndex(),
					"spawned", file.beaconLandingDronesSpawned, "alive", file.beaconLandingDronesSpawned - file.beaconLandingDroneDeaths,
					"wave", ( file.beaconLandingDronesSpawned + 1 ) / 2, "origin", origin )
			}
			if ( drones )
				thread CampaignEnemyMultiplier_BeaconPersistentActor( npc, requested, phase, triggerOrigin,
					triggerRadius, heightTolerance, "", true, landingDrone, false, noteId == "note17703_wallrun" ? 5 : ( noteId == "note17765_wallrun" ? 6 : ( noteId == "note17773_wallrun" ? 7 : ( landingDrone ? 4 : ( noteId == "note12841_drones" ? 1 : ( noteId == "note12842_drones" ? 2 : ( phase == "beacon_entry" || noteId == "note12853_drones" ? 3 : 0 ) ) ) ) ) ) )
			else if ( arcRoomWave )
				thread CampaignEnemyMultiplier_BeaconArcRoomRush( npc, phase )
			else
				thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
			spawned++
			if ( firstRoomWave && spawned % 2 == 0 ) firstRoomNextPairAt = Time() + 5.0
			printt( "[CampaignBeaconNotes] spawned", noteId, index, origin )
		}
	}
	printt( "[CampaignBeaconNotes] wave finished", noteId, "spawned", spawned, "requested", origins.len(), "pending", pending.len() )
}

void function CampaignEnemyMultiplier_EffectSecurityController()
{
	const string phase = "effect_security"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 5, phase ) )
		return

	// User request (October 24): the room below the security-window landing was too
	// dense at six; three felt light, so four seats spread through the room. Removed:
	// < -3549.67, -3139.39, -751.969>, < -3352.57, -3698.26, -751.969>
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_security_01", < -3341, -2737, 0>, 450.0,
		[ < -3394.18, -2992.49, -751.969>, < -3225.84, -3250.88, -751.969>,
		  < -3560.7, -3422.28, -751.969>, < -3516.1, -3975.29, -751.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_security_02", < -3836, -3045, 0>, 320.0,
		[ < -4918.04, -2776, -696.26>, < -4184.32, -2907.89, -750.212>,
		  < -4014, -3059.98, -750.212> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_security_03", < -4387, -2968, 0>, 320.0,
		[ < -4766.17, -3038.92, -751.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_security_04", < -5066, -3000, 0>, 420.0,
		[ < -5108.68, -2855.71, -609.12>, < -5121.9, -3219.06, -463.906>,
		  < -4970.63, -3426.12, -463.969>, < -5015.24, -3873.3, -483.751>,
		  < -4940.78, -3997.39, -483.751> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_security_05", < -5066, -3000, 0>, 650.0,
		[ < -4410.94, -3630.35, -462.851>, < -3955.53, -3464.46, -463.969>,
		  < -3730.94, -3296, -463.969>, < -4900.87, -3986.91, -483.751>,
		  < -4619.85, -4116.06, -483.751> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_security_06", < -4694, -3487, 0>, 650.0,
		[ < -3363.73, -3332.06, -463.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectSkybridgeController()
{
	const string phase = "effect_skybridge"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 6, phase ) )
		return

	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_skybridge_01", < -2958, -3353, 0>, 720.0,
		[ < -2119.93, -3280.58, -463.153>, < -2119.21, -3420.89, -463.153> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_skybridge_02", < -2958, -3353, 0>, 720.0,
		[ < -1369.22, -3331.58, 11055.1> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_skybridge_03", < -2958, -3353, 0>, 720.0,
		[ < -659.671, -3345.62, 11056.8>, < -819.671, -3345.62, 11056.8>,
		  < -979.671, -3345.62, 11056.8> ], CampaignEnemyMultiplier_EmptyOrigins(), 3
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_skybridge_04", < -2958, -3353, 0>, 720.0,
		[ <626.014, -3331.33, -471.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectSpokeTimeshiftDeviceController()
{
	const string phase = "effect_spoke_timeshift"
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_device_01", <186, -3573, 0>, 650.0,
		[ <288, -4121.6, -591.969>, <229.497, -3736.27, -471.594>,
		  <288, -4280, -591.969>, <128, -4121.6, -591.969>,
		  <128, -4280, -591.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 5
	)
}

void function CampaignEnemyMultiplier_EffectWildlifeCornerPreload()
{
	const string phase = "effect_spoke_wildlife"
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_wildlife_02", <187, -3640, 0>, 1100.0,
		[ <711.218, -5181.77, 10928>, <457.587, -5762.86, 10928>, <469.662, -5627.24, 10928.7>,
		  <660.933, -5340.27, -591.969>, <758.996, -5348.83, -590.786>, <1273.86, -5407.6, -591.969>,
		  <334.078, -5231.4, -591.521> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeWildlifeController()
{
	const string phase = "effect_spoke_wildlife"
	thread CampaignEnemyMultiplier_EffectWildlifeCornerPreload()
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_wildlife_01", <187, -3640, 0>, 620.0,
		[ <182.749, -4239.27, 10928>, <160.045, -4592.95, 10928> ],
		[ <149.479, -4202.51, 10928> ], 1
	)

	wait 4.0
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_wildlife_03", <900, -5465, 0>, 520.0,
		[ <1357.02, -5222.5, -591.969> ], [ <1143.26, -5401.56, -591.969> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_wildlife_04", <2014, -5129, 0>, 650.0,
		[ <2371.09, -5550.87, 10925>, <2500.57, -5483.63, -594.989>, <2575.58, -5268.02, -594.989> ],
		[ <2262.53, -5301.13, 10925> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_wildlife_05", <2820, -5684, 0>, 620.0,
		[ <3023.67, -5155.57, 10976.9> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_wildlife_06", <3052, -5310, 0>, 720.0,
		[ <3194.96, -5176.11, -487.969>, <3243.04, -4917.72, 11032>,
		  <3285.74, -4749.77, 11042.4>, <3195.18, -4503.57, 11092.2> ],
		[ <3223.75, -5037.03, -487.969>, <3205.14, -4614.2, 11069.8> ], 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeFirstFightController()
{
	const string phase = "effect_spoke_firstfight"
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_firstfight_01", <3250, -4320, 0>, 480.0,
		CampaignEnemyMultiplier_EmptyOrigins(), [ <3218.52, -3826.29, 11096>, <3213.66, -3672.47, -423.969> ], 0
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_firstfight_02", <2982, -3896, 0>, 430.0,
		[ <2715.3, -3902.05, -543.969>, <2896.23, -4306.32, -543.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1 // Capture 12557 direct hit: remove the wall-floating anchored rifleman only.
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_firstfight_03", <2652, -3900, 0>, 360.0,
		[ <2722.1, -3514.61, -543.969>, <2935.74, -3623.09, -543.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_firstfight_04", <2963, -3569, 0>, 360.0,
		CampaignEnemyMultiplier_EmptyOrigins(), [ <3205.46, -3401.48, -543.969> ], 0
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_firstfight_05", <4930, -3565, 0>, 800.0,
		[ <5096.41, -3808.84, 10976>, <4607.87, -3617.61, 10976>, <4058.42, -3679.25, 10976>,
		  <4272.36, -3724.9, -543.969>, <4469.18, -3586.12, -543.969> ],
		[ <4671.28, -3950.69, -543.969> ], 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeElevatorController()
{
	const string phase = "effect_spoke_elevator"
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_elevator_01", <5339, -3398, 0>, 520.0,
		[ <5538.39, -3409.56, -543.969>, <5686.54, -3346.25, 10976>, <5616.47, -3420.01, 10976> ],
		[ <5584.43, -3395.36, -543.969>, <5901.17, -3450.85, 10976> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_elevator_02", <6056, -3414, 0>, 520.0,
		[ <6388.27, -3383.07, 10976> ],
		[ <6230.43, -3394.01, -543.969>, <5975.21, -3359.88, 10976> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_elevator_03", <6483, -3643, 0>, 520.0,
		[ <5727.37, -3760, 10720>, <5640.91, -3780.87, -799.969> ],
		[ <6481.21, -3837.48, -671.969>, <5880.14, -3957, 10720>, <5565.97, -3857.54, -799.969> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_elevator_04", <6540, -4232, 0>, 520.0,
		CampaignEnemyMultiplier_EmptyOrigins(), [ <6610.2, -4242.19, -285.552> ], 0
	)
}

void function CampaignEnemyMultiplier_EffectSpokeHumanResearchController()
{
	const string phase = "effect_spoke_humanresearch"
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_human_01", <5533, -4191, 0>, 520.0,
		CampaignEnemyMultiplier_EmptyOrigins(), [ <5492.78, -4184.85, 232.031> ], 0
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_human_02", <6598, -4259, 0>, 520.0,
		[ <6641.03, -4199.34, 11746.4> ], [ <6641.72, -4212.46, 226.448> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_human_03", <6312, -3889, 0>, 520.0,
		[ <6321.99, -3803.47, 11803.9>, <6360.39, -3565.2, 283.885>,
		  <6414.6, -3581.29, 11800>, <6340.08, -3646.35, 11803.9> ],
		[ <6457.43, -3701.15, 280.031>, <6470.41, -3436.1, 11799> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_human_04", <6047, -3598, 0>, 520.0,
		[ <5893.67, -3786.13, 11736>, <5777.02, -3728.58, 11736>, <5567.95, -3147.22, 280.031> ],
		[ <5953.55, -3181.47, 280.031> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_human_05", <5389, -3727, 0>, 520.0,
		[ <5407.91, -3536.67, 216.031> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectSpokeSphereRoomController()
{
	const string phase = "effect_spoke_sphere"
	// 22368: two Past-timeline seats (+11520 Z twin of the verified Present floor)
	// for the corridor entering Sphere Room where Past had only one enemy.
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_sphere_22368", <6752.24, -3347.12, 0>, 620.0,
		[ <7057.93, -3381.17, 11743.031> ], [ <7552.36, -3425.28, 11744.031> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_spoke_sphere_01", <9658, -3435, 0>, 720.0,
		[ <9647.31, -3370.13, 11744> ], [ <9645.71, -3366.71, 224.031> ], 1
	)
}

// Supplemental marker pass from the 2026-09-03 full-route playthrough. These
// batches are additive to the first survey, because they were placed while that
// build was active and identify the pressure that was still missing.

void function CampaignEnemyMultiplier_EffectSpokeElevatorSurvey2Controller()
{
	const string phase = "effect_spoke_elevator"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 3, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp3_01", <3969.72, -3597.9, 0>, 620.0,
		[ <4232.03, -3673, 10976>, <4401, -3720, 11014>,
		  <4776.94, -3924.42, 10976>, <4584.14, -3365.13, 10976> ],
		[ <4892.64, -3711.03, 10976> ], 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeHumanResearchSurvey2Controller()
{
	const string phase = "effect_spoke_humanresearch"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 4, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp4_01", <5493.67, -3765.61, 0>, 620.0,
		[ <5763.59, -3779.35, 216.031>, <5369.62, -3569.76, 216.031>,
		  <5722.94, -3162.33, 11800>, <5354.02, -3493.28, 11736>,
		  <5978, -3803.36, 11736> ], [ <5467.35, -3383.07, 280.031> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp4_02", <6335.96, -3457.97, 0>, 620.0,
		[ <6365.02, -3643.17, 11800> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectSpokeSphereSurvey2Controller()
{
	const string phase = "effect_spoke_sphere"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 4, phase ) )
		return
	// Preload all room seats from the previous section, without route-radius
	// waits. A direct SP5 start fills the room in the initial creation pass.
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_01", <6752.24, -3347.12, 0>, 620.0,
		[ <7057.93, -3381.17, 223.031> ],
		[ <7552.36, -3425.28, 224.031>, <6446.44, -3465.12, 280.031>,
		  <7181.09, -3420.25, 11744> ], 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_02", <9657.96, -3337.19, 0>, 620.0,
		[ <8915.2, -3363.19, 11743> ], [ <9648.07, -3411.68, 224.031> ], 1
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_03", <8787.87, -3841.55, 0>, 620.0,
		[ <8402.39, -4322.02, 11400>, <8826.71, -4588.15, -191.969>,
		  <9168.32, -4092.01, -264.346>, <9464.35, -4661.92, 11328>,
		  <9271.92, -4063.1, 11256> ], [ <8604.73, -4067.52, -423.969> ], 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_04", <10022.2, -4159.1, 0>, 620.0,
		[ <9659.94, -3814.66, 11400>, <8969.26, -4188.96, 11253.2>,
		  <9844.88, -4488.21, -163.552>, <10018.1, -4336.55, -119.969>,
		  <9520, -3676.13, -119.969>, <8931.17, -3575.33, -119.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_05", <9684.57, -3870.41, 0>, 620.0,
		[ <9501.39, -3766.83, -119.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_06", <10165.3, -4468.43, 0>, 620.0,
		[ <10261, -4205.61, 11408>, <10335.4, -3719.96, 11408>,
		  <10273.9, -3681.26, -111.969>, <10291.2, -4256.32, -111.969> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_07", <10364.7, -3530.02, 0>, 620.0,
		[ <10992.5, -3370.58, 11408>, <10846.1, -3494.42, 11408> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_08", <11706.5, -3610.28, 0>, 620.0,
		// 24502: ease Future density before the turrets by shifting one mobile seat to Past (+11520).
		[ <12037.4, -3374.55, 11260.9> ], [ <12074.3, -3542.68, -259.082> ], 1
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_09", <12472.9, -3209.09, 0>, 620.0,
		// 24342: removed M31 (<12871.6, -2934.95, 11260.9>).
		[ <12458.3, -3414.17, 11260> ],
		// 12574/12575: M71 remains suspended at the 72-unit creation lift.
		[ <12543.5, -3328.6, 11260> ], 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_10", <12759.4, -2988.84, 0>, 620.0,
		// 24502: shift one Future mobile seat to Past (+11520) to ease Future density.
		[ <12832.1, -2749.8, 11260.9>, <12640.8, -2506.61, -259.082> ],
		// 12577/12578: M74 is the sole nearby NPC in the marked enclosure.
		[ <12698.1, -2587.99, -259.082> ], 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_11", <12358.3, -2027.87, 0>, 620.0,
		[ <11612.1, -1977.65, -63.9687>, <12400, -2044.72, -237.385>,
		  <12329.3, -1999.5, 11328>, <11700.2, -2004.1, 11408.2> ],
		// 12581/12582 also expose M80 still at its creation lift. It is not
		// claimed to be either aimed-at actor: both traces missed the NPCs.
		[ <11851.7, -1977.93, -111.771> ], 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_12", <11488.9, -2041.79, 0>, 620.0,
		[ <10987.8, -2344.02, 11488.3>, <10957.6, -2847.41, 11488.3>,
		  <10909.6, -2857.9, 11488.3> ],
		// 12581/12582: past-timeline floating/pipe actors matched by camera
		// projection across the time shift. Keep the third anchored companion.
		[ <11478.4, -2936.59, 11488> ], 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_13", <11525.3, -2959.42, 0>, 620.0,
		[ <12260.1, -2938.99, 11328>, <11800.4, -2967.8, 11408.2>,
		  <12073.3, -2938.59, -191.969>, <12596.6, -2681.41, 11260.9>,
		  <12627.7, -2593.29, 11260.9> ],
		// 24502: ease Future density by removing extra anchored seat <12581.6, -2679.11, -259.082>.
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	thread CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp5_14", <11036.6, -2161.11, 0>, 620.0,
		[ <10958.3, -2480.11, 11488.3>, <11196, -2013.69, -31.9688> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
}

void function CampaignEnemyMultiplier_EffectSpokeHumanRoomController()
{
	const string phase = "effect_spoke_humanroom"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 6, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_01", <10869.7, -2376.63, 0>, 620.0,
		[ <10690.6, -2157.89, -69.8858>, <11049.1, -1601.59, 11412.4>,
		  <10741.8, -1785.62, 11419.2>, <11170.4, -1399.75, -107.629> ],
		[ <10857.5, -1906.63, 11435.2>, <10941.3, -1363.4, 11412.6> ], 2
	)
	// The next two taps came from an earlier route pocket after a checkpoint
	// retry, so keep them here instead of sequencing them behind the corridor.
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_02", <10603.1, -2228.65, 0>, 620.0,
		[ <10280.4, -2273.35, 11417.9> ], [ <9824.79, -2091.15, -102.08> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_03", <11100.6, -1377.37, 0>, 620.0,
		[ <11124.1, -966.111, -102.08> ],
		[ <11180.4, -605.611, 11417.9>, <11281.5, -579.65, 11417.9> ], 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_04", <11152, -310.734, 0>, 620.0,
		// 25347/25349/25357: removed M61 (<11166.9, -216.836, -102.08>), M62 (<10968, 344, -72.9688>), M63 (<11480, 425.345, 11442>).
		[ <11205.4, -181.492, -102.08> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 1
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_05", <10979.8, 375.841, 0>, 620.0,
		CampaignEnemyMultiplier_EmptyOrigins(),
		[ <10752.8, 404.232, 11417.9>, <10287.3, 410.518, -102.08> ], 0
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_06", <8676.64, 1107.99, 0>, 620.0,
		[ <8617.62, 581.408, 11416>, <8455.42, 1297.8, 11416>,
		  <8501.13, 1057.32, 11416>, <8153.07, 1044.65, -103.969>,
		  <8567.83, 1094.81, -103.969> ], [ <8523.63, 693.097, 11416> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp6_07", <7895.18, 1234.47, 0>, 620.0,
		[ <7965.12, 1107.61, 104.031>, <8385.76, 1015.7, 11624>,
		  <8182.71, 767.739, 11624>, <8304.82, 685.416, 104.031>,
		  <8307.98, 879.068, 104.031>, <8207.81, 1058, 104.031> ],
		[ <8101.81, 607.014, 11624> ], 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeCampusReturnController()
{
	const string phase = "effect_spoke_campusreturn"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 7, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp7_01", <7402.26, -1636.31, 0>, 620.0,
		CampaignEnemyMultiplier_EmptyOrigins(), [ <7360, -1768, 11413.8> ], 0
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp7_02", <4938.37, 393.191, 0>, 620.0,
		// 24511/24512/24514: removed M4 (<4908.45, 252.326, 11377.5>, snapped to upper ledge).
		[ <4601.18, 386.364, 11379.4>, <4814.36, 332.269, 11377.5> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	// Both groups occupy the same broad fight. Preserve the marker count while
	// avoiding a single nine-actor pop at the beginning of the pocket.
	wait 8.0
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp7_03", <4735.2, 82.9044, 0>, 620.0,
		[ <4207.35, -339.925, 11377>, <3834.98, -580.255, 11377>,
		  <3140.52, -1186.17, -141.485>, <3849.1, -610.735, -142.969>,
		  <3514.49, -811.647, -137.969> ], [ <3634.77, -694.329, -142.969> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp7_04", <4295.87, -228.588, 0>, 620.0,
		// 25402, 25403: added 2 Past marks in Campus Return.
		[ <3829.66, -605.575, 11377>, <3293.8, -1206.75, 11378.5>, <3190.24, -864.002, 11380.4> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp7_05", <2886.22, -1468.7, 0>, 620.0,
		[ <2925.35, -1959.86, 11384>, <3103.7, -1598.9, 11384>,
		  <2860.69, -1717.77, -135.969> ], CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	// 24532, 24536, 24541, 24543: 4 added marks in Campus Return (2 Past, 2 Present).
	wait 4.0
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp7_06", <3050, -1450, 0>, 720.0,
		[ <3250.12, -2130.39, 11456>, <3111.77, -1593.96, 11384>,
		  <2995.48, -1036.09, -139.551>, <3183.62, -1254.41, -141.485> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeFanDropController()
{
	const string phase = "effect_spoke_fandrop"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 8, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp8_01", <2929.91, -4705.16, 0>, 620.0,
		[ <3041.97, -4777.18, -119.969>, <2876.68, -4829.39, -127.969>,
		  <2921.53, -4688.34, 11392>, <2836.88, -4870.42, 11400>,
		  <3021.1, -4846.88, 11400>, <3168.09, -4744.75, 11392> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	wait 4.0
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp8_02", <3076.52, -4685.95, 0>, 620.0,
		// 25416: added Present mark on Fan Drop floor.
		[ <2992.44, -5025.19, 0.03125>, <3261.16, -5011.6, 11520>, <3322.2, -4571.04, -127.969> ],
		[ <3231.18, -4525.25, 11392>, <3145.92, -5020.36, 11520> ], 2
	)
}

void function CampaignEnemyMultiplier_EffectSpokeFanDropEndController()
{
	const string phase = "effect_spoke_fandropend"
	if ( !CampaignEnemyMultiplier_WaitForEffectStartPoint( 9, phase ) )
		return
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp9_01", <2379.26, -4749.56, 0>, 620.0,
		[ <2570.35, -4730.87, -1375.97>, <2767.24, -4842.07, -1375.97>,
		  <3047.41, -4756.01, 10144>, <2868.09, -4788.11, 10144> ],
		CampaignEnemyMultiplier_EmptyOrigins(), 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp9_02", <2539.04, -3753.58, 0>, 620.0,
		// 25433/25441: removed M33 (<2204.76, -3898.59, 10080>).
		// Customer SP9 test: removed <2476.43, -3696.46, -1455.39> (clamped +207u onto awkward upper perch <2329.67, -3483.57, -1248.12>).
		[ <2157.05, -3666.21, 10064>,
		  <3247.68, -3328.93, 10154.5>,
		  <3044.49, -3501.09, -1426.42> ], [ <3054.75, -3519.15, 10094.1> ], 2
	)
	wait 4.0
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp9_03", <3041.48, -3510.51, 0>, 620.0,
		[ <3265.45, -3305.23, -1352.97>, <3263.65, -3029.12, -1287.97>,
		  <3219.03, -2901.37, 10232> ],
		[ <3252.24, -2840.71, -1287.97>, <2869.1, -3664.72, 10041.4> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp9_04", <3265.23, -2627.01, 0>, 620.0,
		// 25449: keep the two Past seats anchored inside the north room so they do not run south through the closed door (y = -2635).
		[ <3308.27, -2224, -1287.97>, <3238.15, -2504.76, -1287.97>,
		  <2566.85, -2373.28, -1191.97>, <2749.63, -2358.01, -1191.97> ],
		[ <3280.64, -2377.09, 10232>, <3163.35, -2443.19, 10232> ], 2
	)
	CampaignEnemyMultiplier_SpawnEffectSurveyMarkerWave(
		phase, "effect_survey2_spoke_sp9_05", <2519.35, -2240.28, 0>, 620.0,
		[ <2647.77, -2546.33, 10328>, <2109.62, -2463.62, 10425.4>,
		  <2134.19, -2572.4, -1094.59>, <2038.9, -2673.06, -1048.97> ],
		[ <2081.78, -2612.89, 10439>, <1857.92, -2609.5, 10472> ], 2
	)
}

// -----------------------------------------------------------------------------
// Into the Abyss part 3: wildlife/set-piece actors remain vanilla. Additions
// occupy only validated human surfaces and end before the scripted Titan run.
// -----------------------------------------------------------------------------

void function CampaignEnemyMultiplier_Abyss3IntroCavesSetup()
{
	const string phase = "abyss3_caves"
	// The native checkpoint starts 250-550 units from these seats. A live wave
	// rejected all three as too close to the player. Preplace once, before the
	// player gains control, without dropping NPC overlap or phase/budget guards.
	int spawned = CampaignEnemyMultiplier_SpawnAnchoredSurfaceGroup(
		[ < -15171.5, -5533, -3171.97>, < -15067.2, -5553.45, -3171.97>, < -14935.5, -5788.54, -3168.91> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ], phase,
		80.0, false, true, false, true )
	printt( "[CampaignAbyssNotes] cave checkpoint opening setup", spawned, "planned", 3 )
}

void function CampaignEnemyMultiplier_Abyss3IntroCavesController()
{
	const string phase = "abyss3_caves"
	// Do not add the former airborne support drone here. This SP map does not
	// precache mp_weapon_dronebeam, so that otherwise valid spawn aborted game
	// logic. The three opening contacts and later shelf shooter retain pressure.
	// Capture 4164 was explicitly removed; the last cave shooter uses the later,
	// separate validated shelf instead of the pipe where the bad spawn stood.
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -15110, -7522, -3085>, 1250.0,
		[ < -15110.3, -7521.63, -3085.36> ], [ "npc_soldier" ], [ "mp_weapon_hemlok" ], 7 )
}

void function CampaignEnemyMultiplier_Abyss3ProwlerTowersController()
{
	const string phase = "abyss3_towers"
	// Vanilla owns the falling Prowlers. The doubled remove marker at capture
	// 4179/4180 excludes that shelf. 21900 keeps the platform guards robotic.
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -14000, -8300, -3260>, 1800.0,
		[ < -14096.6, -8320.32, -3269.97>, < -13706, -8379.69, -3286.62>, < -13420.8, -8357.47, -3231.97>, < -13237.7, -8391.84, -3231.97> ],
		[ "npc_spectre", "npc_spectre", "npc_spectre", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 8, 112.0 )
	// No follow-up reuses these shelves. Runtime evidence showed the second wave
	// could recreate a Spectre on an opening actor before occupancy caught up,
	// briefly stacking both NPCs at the exact same coordinate.
}

// These four defenders are created during EntitiesDidLoad, not popped into
// the entrance later. Hold them through the tower section; they use ordinary
// combat AI on release, without the reinforcements' moving assault goals.
void function CampaignEnemyMultiplier_Abyss3CaveEntranceSetup()
{
	const string phase = "abyss3_dome"
	array<vector> origins = [ < -10338.3, -10582.3, -2096.9>, < -10271.6, -10398, -2070.21>, < -10059.5, -10153.5, -1999.23>, < -10029, -10257.3, -1991.2> ]
	array<string> classes = [ "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier" ]
	array<string> weapons = [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ]
	int spawned = 0
	for ( int index = 0; index < origins.len(); index++ )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			break
		vector ornull nav = CampaignEnemyMultiplier_FindClearNavSpawnOrigin( origins[index], <96, 96, 64>, 112.0, false )
		if ( nav == null )
			continue
		vector origin = expect vector( nav )
		if ( fabs( origin.z - origins[index].z ) > 64.0 || Distance2DSqr( origin, origins[index] ) > 18432.0 )
			continue
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( classes[index], TEAM_IMC, origin, <0, 220, 0>, weapons[index], "", "", phase,
			"abyss3_dome_entrance_" + index, origins[index], true, true, false, true, false, true )
		if ( !IsValid( npc ) )
			continue
		CampaignEnemyMultiplier_RecordExtra( npc, phase )
		thread CampaignEnemyMultiplier_Abyss3CaveEntranceRelease( npc )
		spawned++
	}
	printt( "[CampaignAbyssNotes] cave entrance setup", spawned, "planned", origins.len() )
}

void function CampaignEnemyMultiplier_Abyss3CaveEntranceRelease( entity npc )
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	const string phase = "abyss3_dome"
	while ( IsValid( npc ) && IsAlive( npc ) && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			entity player = players[0]
			if ( GetCurrentStartPointIndex() == 2 && !false && !player.IsTitan() && !player.IsWeaponDisabled()
				&& Distance2D( player.GetOrigin(), < -10200, -10300, -2050> ) <= 1600.0
				&& fabs( player.GetOrigin().z + 2050.0 ) <= 500.0 )
			{
				vector ornull goal = NavMesh_ClampPointForAI( player.GetOrigin(), npc )
				if ( goal != null && NavMesh_IsPosReachableForAI( npc, expect vector( goal ) ) )
				{
					npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
					npc.SetLookDistOverride( 2400 )
					npc.SetEnemy( player )
					CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
					printt( "[CampaignAbyssNotes] cave entrance defender released", npc.GetEntIndex() )
					return
				}
			}
			if ( GetCurrentStartPointIndex() >= 2 && ( player.IsTitan() || player.GetOrigin().x > -9600.0 ) )
				break
		}
		wait 0.25
	}
	if ( IsValid( npc ) )
	{
		CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_Abyss3CaveEntranceRelease" )
		npc.Destroy()
	}
}

// Finite waves overlap under shared pressure caps; they do not wait for a wipe.
// Native enemies contribute to pressure; no mission flags or native actors change.
void function CampaignEnemyMultiplier_Abyss3CaveWave(
	string anchorSet, vector center, float radius, array<vector> origins,
	array<string> classes, array<string> weapons, float breather
)
{
	const string phase = "abyss3_dome"
	int planned = classes.len()
	if ( origins.len() == 0 || weapons.len() != planned )
		return
	bool armed = false
	float quietSince = -1.0
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		if ( !IsAlive( player ) )
			return
		if ( GetCurrentStartPointIndex() < 2 )
		{
			wait 0.25
			continue
		}
		vector position = player.GetOrigin()
		if ( player.IsTitan() || position.x > center.x + 600.0 )
			return
		bool ready = !false && !player.IsWeaponDisabled()
			&& Distance2D( position, center ) <= radius && fabs( position.z - center.z ) <= 500.0
			&& CampaignEnemyMultiplier_GetLivePhaseCount( phase ) < 14
			&& CampaignEnemyMultiplier_ContinuedHostiles( player, position, 1800.0 ) < 20
		if ( !ready )
			quietSince = -1.0
		else
		{
			if ( quietSince < 0.0 )
				quietSince = Time()
			if ( Time() - quietSince >= breather )
			{
				armed = true
				break
			}
		}
		wait 0.25
	}
	if ( !armed )
		return

	// Entry points are reusable after the previous actor has moved away. A
	// visible/occupied point does not consume an enemy from this finite budget.
	array<float> entryReady
	for ( int index = 0; index < origins.len(); index++ )
		entryReady.append( 0.0 )
	float deadline = Time() + 60.0
	float nextReport = Time() + 5.0
	int entryIndex = 0
	int spawned = 0
	while ( spawned < planned && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		vector position = player.GetOrigin()
		if ( player.IsTitan() || GetCurrentStartPointIndex() != 2 || position.x > center.x + 600.0
			|| Distance2D( position, center ) > radius + 350.0 || fabs( position.z - center.z ) > 500.0 )
			return
		if ( false || player.IsWeaponDisabled() )
		{
			deadline += 0.25 // Survey/menu time must not discard queued enemies.
			wait 0.25
			continue
		}
		if ( Time() >= deadline )
			break
		if ( Time() >= nextReport )
		{
			printt( "[CampaignAbyssNotes] cave queued", anchorSet, "remaining", planned - spawned, "waiting for covered entry/pressure" )
			nextReport = Time() + 5.0
		}
		if ( CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 14
			|| CampaignEnemyMultiplier_ContinuedHostiles( player, position, 1800.0 ) >= 20 )
		{
			wait 0.25
			continue
		}
		int seat = entryIndex
		entryIndex = ( entryIndex + 1 ) % origins.len()
		if ( Time() < entryReady[seat] )
		{
			wait 0.25
			continue
		}
		vector requested = origins[seat]
		vector ornull nav = CampaignEnemyMultiplier_FindClearNavSpawnOrigin( requested, <96, 96, 64>, 112.0, false )
		if ( nav != null )
		{
			vector entry = expect vector( nav )
			CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, entry, true )
			// Require actual cover even when the player happens to look away.
			// Check the clamped position, not just the requested coordinate.
			if ( fabs( entry.z - requested.z ) <= 64.0 && Distance2DSqr( entry, requested ) <= 18432.0
				&& position.x <= entry.x && Distance2DSqr( position, entry ) >= 160000.0
				&& !placement.hasLOS && !placement.traversed )
			{
				int added = CampaignEnemyMultiplier_SpawnPlacedGroundGroup( [entry], [classes[spawned]], [weapons[spawned]], phase,
					<96, 96, 64>, false, 112.0, 0.8, 1.2, anchorSet + "_" + spawned, false, true, -1, true, false )
				spawned += added
				entryReady[seat] = Time() + 3.0
			}
		}
		wait 0.25
	}
	printt( "[CampaignAbyssNotes] cave wave", anchorSet, "spawned", spawned, "planned", planned, "unfilled", planned - spawned )
}

void function CampaignEnemyMultiplier_Abyss3AboveDomeController()
{
	// Four preplaced entrance defenders + three ten-enemy waves = 34 extras.
	array<string> classes = [ "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre" ]
	array<string> weapons = [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ]
	CampaignEnemyMultiplier_Abyss3CaveWave( "abyss3_dome_02", < -9600, -9400, -1900>, 1450.0,
		[ < -8463.63, -9181.92, -1818.47>, < -8284.83, -9192.33, -1825.46>, < -8131.72, -9190.1, -1837.04>, < -8094.19, -9636.4, -1840.18>, < -8246.97, -9548.67, -1827.04> ],
		classes, weapons, 0.0 )
	CampaignEnemyMultiplier_Abyss3CaveWave( "abyss3_dome_03", < -8300, -9400, -1820>, 1350.0,
		[ < -7189.78, -8743.38, -2021.6>, < -6924.69, -8980.3, -2121.73>, < -6903.48, -7843.9, -2130.02>, < -7052.74, -7617.34, -2070.7>, < -7063.6, -7458.97, -2061.77> ],
		classes, weapons, 2.0 )
	CampaignEnemyMultiplier_Abyss3CaveWave( "abyss3_dome_04", < -7050, -8200, -2070>, 1450.0,
		[ < -7189.78, -8743.38, -2021.6>, < -6924.69, -8980.3, -2121.73>, < -6903.48, -7843.9, -2130.02>, < -7052.74, -7617.34, -2070.7>, < -7063.6, -7458.97, -2061.77> ],
		classes, weapons, 2.0 )
}

void function CampaignEnemyMultiplier_Abyss3PreAshController()
{
	const string phase = "abyss3_pre_ash"
	// Ahead of BT's arrival/landing, toward the native Titan squad positions.
	// Arm on the approach to the wallrun, not while waiting at the checkpoint;
	// native Titan arrival stops births but no longer deletes living infantry.
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss3_preash_mixed_01", < -3979.41,-3321.33,-3271.56>, 2600.0,
		[ < -2780.04,-3450,-3205.3>, < -2600,-3450,-3211.55>, < -2400,-3450,-3230.36>, < -2600,-3150,-3237.09>,
		  < -2792.58,-2850.22,-3226.14>, < -2600,-2850,-3248.33>, < -2400,-2850,-3258.68>, < -2800,-2550,-3111.06> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_stalker", "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier" ],
		[ "mp_weapon_rspn101", "mp_weapon_car", "mp_weapon_shotgun", "mp_weapon_lstar", "mp_weapon_rspn101", "mp_weapon_car", "mp_weapon_mastiff", "mp_weapon_rspn101" ], 20, 0.05, 0.10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss3_preash_mixed_02", < -3979.41,-3321.33,-3271.56>, 2600.0,
		[ < -2400,-2550,-3240.05>, < -2000,-3450,-3280.13>, < -1800,-3450,-3297.12>, < -1600,-3450,-3291.66>,
		  < -2000,-3150,-3299.23>, < -1800,-3150,-3304.65>, < -1600,-3150,-3283.65>, < -1800,-2850,-3282.62>,
		  < -1600,-2850,-3079.07>, < -2000,-2550,-3252.29>, < -1797.33,-2529.96,-3268.71>, < -1600,-2550,-3237.96> ],
		[ "npc_soldier", "npc_spectre", "npc_stalker", "npc_soldier", "npc_spectre", "npc_soldier",
		  "npc_soldier", "npc_spectre", "npc_stalker", "npc_soldier", "npc_spectre", "npc_soldier" ],
		[ "mp_weapon_car", "mp_weapon_rspn101", "mp_weapon_lstar", "mp_weapon_shotgun", "mp_weapon_mastiff", "mp_weapon_rspn101",
		  "mp_weapon_car", "mp_weapon_rspn101", "mp_weapon_lstar", "mp_weapon_shotgun", "mp_weapon_car", "mp_weapon_rspn101" ], 20, 0.05, 0.10 )
}

int function CampaignEnemyMultiplier_AbyssReplayStage( string phase )
{
	for ( int stage = 0; stage <= 4; stage++ )
		if ( phase == "abyss3_replay_" + stage )
			return stage
	return -1
}

void function CampaignEnemyMultiplier_AddAbyssReplayMark( array<CampaignAbyssReplayMark> marks, int id, int stage, vector origin, vector approach, bool crouched, bool support, bool mobile, bool repair )
{
	if ( id == 14074 ) return // REMOVE 21889, keep the generated historical ledger intact.
	CampaignAbyssReplayMark mark
	mark.id = id
	mark.stage = stage
	mark.origin = origin
	mark.approach = approach
	mark.crouched = crouched
	mark.support = support
	mark.mobile = mobile
	mark.repair = repair
	marks.append( mark )
}

// BEGIN GENERATED ABYSS REPLAY MARKS
array<CampaignAbyssReplayMark> function CampaignEnemyMultiplier_AbyssReplayData()
{
	array<CampaignAbyssReplayMark> marks
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13927, 0, < -15151.5,-5354.16,-3148.78>, < -15104.9,-5459.38,-3169.58>, false, false, false, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13928, 0, < -15020.8,-5514.78,-3166.77>, < -15159.8,-5405.36,-3154.25>, false, false, false, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13934, 0, < -14912.2,-5826.69,-3167.54>, < -14999,-5636.98,-3171.17>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13939, 0, < -15336,-5132.6,-3093.97>, < -15429.1,-5161.87,-3093.97>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13984, 0, < -14924,-5227.86,-3093.97>, < -15092.6,-5235.1,-3093.97>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13985, 0, < -14857.3,-5236.93,-3093.97>, < -14975.3,-5183.31,-3093.97>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13986, 0, < -15450.6,-5191.38,-3093.97>, < -15348.5,-5182.11,-3093.97>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 13992, 0, < -14813.3,-5978.17,-3150.71>, < -14859.4,-5912.07,-3164.46>, false, false, false, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14005, 0, < -15205.2,-5779.79,-3154.58>, < -15285.8,-5616.93,-3135.93>, false, true, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14006, 0, < -14831.1,-5789.48,-3138.12>, < -14913.7,-5584.67,-3134.35>, false, true, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14022, 0, < -15361.9,-5529.58,-3130.04>, < -15370,-5389.03,-3166.85>, false, true, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14028, 0, < -14888.5,-6284.81,-3031.91>, < -14895.9,-6159.63,-3041.63>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14034, 0, < -14882.3,-6440.41,-3034.34>, < -14886.4,-6250.64,-3044>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14035, 0, < -14892.9,-6172.02,-3041.54>, < -14911.8,-6083.73,-3055.63>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14045, 0, < -15263,-6748.64,-3030.16>, < -15197.3,-6556.38,-3031.97>, false, false, false, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14052, 0, < -14870,-6353.15,-3031.88>, < -14857,-6135.53,-3044.36>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14053, 0, < -15135,-6476.89,-3027.94>, < -14969.4,-6402.91,-3035>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14055, 0, < -15213.5,-6609.98,-3029.79>, < -15121.2,-6439.13,-3035.07>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14061, 0, < -15183.7,-6966.17,-3029.45>, < -15251.8,-6751.54,-3031.97>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14062, 0, < -15138.5,-7035.41,-3045.75>, < -15188.3,-6897.39,-3031.97>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14063, 0, < -15160.1,-7178.4,-3024.32>, < -15157.4,-7026.6,-3045.75>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14064, 0, < -15301,-7112.32,-3088.65>, < -15140.5,-7049.79,-3044.67>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14065, 0, < -15263.1,-7584.04,-3030.32>, < -15154,-7372.37,-3026.15>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14067, 0, < -15124.8,-7723.86,-2985.1>, < -15194.3,-7665.78,-2985.97>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14070, 0, < -14983.3,-7884.74,-2917.92>, < -14993.4,-7699.45,-2919.97>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14072, 0, < -14955.6,-8174.82,-2916.55>, < -14974,-7867.83,-2919.97>, true, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14073, 0, < -14805.2,-8171.04,-2915.61>, < -14986,-8168.32,-2919.24>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14074, 1, < -14556.9,-8255.31,-2993.69>, < -14755.8,-8179.66,-2916.98>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14075, 1, < -14063.9,-8229.01,-3269.97>, < -14576.5,-8292.86,-2985.73>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14076, 1, < -14062.4,-8392.21,-3269.97>, < -14552.5,-8286.29,-2984.47>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14078, 1, < -13053.7,-8868.93,-3088.19>, < -13003.9,-8786.46,-3088.19>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14079, 1, < -12828.5,-9071.5,-2946.44>, < -12841.5,-8997.16,-2946.44>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14080, 1, < -12775.5,-9552.29,-2944.19>, < -12882.8,-9092.09,-2946.44>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14081, 1, < -12454.4,-9676.88,-2800.14>, < -12489.2,-9678.86,-2800.14>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14082, 1, < -11744.7,-9182.95,-2802.46>, < -11785.5,-9273.91,-2860.21>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14084, 1, < -11714.4,-9233.31,-2802.46>, < -11756.2,-9149.03,-2802.46>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14085, 1, < -11527.8,-9652.76,-2644.72>, < -11544.9,-9609.36,-2647.77>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14086, 1, < -11659.2,-9933.37,-2656.19>, < -11600.7,-9716.34,-2656.74>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14087, 1, < -11517.7,-10255.7,-2512.19>, < -11552.3,-10259.8,-2512.19>, false, false, false, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14088, 1, < -11420.4,-10557,-2370.19>, < -11455.9,-10540.8,-2370.19>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14089, 1, < -10660,-10348.1,-2239.36>, < -11390.3,-10571,-2370.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14090, 1, < -10558.3,-9830.24,-2190.28>, < -11390.3,-10571,-2370.19>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14091, 1, < -10534.2,-9615.74,-2178.46>, < -11390.3,-10571,-2370.19>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14094, 1, < -10689.5,-10628.1,-2261.94>, < -11390.3,-10571,-2370.19>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14097, 2, < -6384.74,-6233.11,-2917.17>, < -6506.54,-6174.73,-2887.64>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14098, 3, < -6422.82,-5850.01,-2752.09>, < -6448.18,-5997.65,-2750.35>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14099, 3, < -5971.52,-5609.1,-2738.38>, < -6095.54,-5643.89,-2743.3>, false, false, false, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14100, 3, < -4549.89,-3584.18,-3198.51>, < -4580.32,-3665.43,-3199>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14101, 3, < -4520.46,-4037.17,-3260.09>, < -4536.88,-3783.64,-3206.74>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14105, 3, < 1276.61,-879.703,-2793.98>, < 783.781,-720.595,-2782.25>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14107, 3, < 1649.74,-1326.5,-2815.36>, < 1337.63,-918.248,-2803.53>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14110, 3, < 1806.16,-1419.86,-2815.36>, < 1337.63,-918.248,-2803.53>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14111, 3, < 1786.79,-1206.13,-2817.77>, < 1337.63,-918.248,-2803.53>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14112, 3, < 1713.91,-1137.66,-2817.91>, < 1337.63,-918.248,-2803.53>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14113, 3, < 1559.02,-1179.07,-2817.77>, < 1334.98,-914.307,-2803.18>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14114, 3, < 2597.73,-2614.71,-2783.22>, < 1706.85,-1288.42,-2815.52>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14116, 3, < 2129.67,-1967.78,-2915.05>, < 1706.85,-1288.42,-2815.52>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14117, 3, < 2128.76,-1842.93,-2940.48>, < 1706.85,-1288.42,-2815.52>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14118, 3, < 2046.91,-1786.57,-2935.86>, < 1706.85,-1288.42,-2815.52>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14119, 3, < 1909,-1642.46,-2936.19>, < 1706.85,-1288.42,-2815.52>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14121, 3, < 2792.17,-2529.03,-2847.5>, < 2311.42,-2226.62,-2894.43>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14124, 3, < 2911.47,-2702.27,-2853.68>, < 2533.21,-2323.7,-2864.73>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14129, 3, < 3235.73,-3224.72,-2838.55>, < 2834.05,-2495.15,-2847.08>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14133, 3, < 3217.44,-2894.94,-2853.64>, < 2922.91,-2555.44,-2846.68>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14122, 4, < 5317.25,-4440.14,-2742.55>, < 2311.42,-2226.62,-2894.43>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14127, 4, < 3419.45,-3219.63,-2838.54>, < 2545,-2337.05,-2848.73>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14135, 4, < 3281.14,-3296.37,-2835.37>, < 3080.53,-2826.59,-2837.29>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14136, 4, < 3212.99,-4234.38,-3118.53>, < 3228.06,-3391.36,-2836.19>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14137, 4, < 3259.14,-3825.33,-2934.49>, < 3228.06,-3391.36,-2836.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14138, 4, < 3774.76,-3965.63,-3155.19>, < 3228.06,-3391.36,-2836.19>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14139, 4, < 3905.14,-3823.42,-3162.71>, < 3228.06,-3391.36,-2836.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14140, 4, < 3840.17,-3621.06,-3158.7>, < 3228.06,-3391.36,-2836.19>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14142, 4, < 4607.75,-3559.76,-3120.95>, < 3228.06,-3391.36,-2836.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14143, 4, < 4683.96,-3784.72,-3122.59>, < 3228.06,-3391.36,-2836.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14144, 4, < 6336.88,-4380.04,-2579.55>, < 5942.13,-3792.8,-2629.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14148, 4, < 6385.48,-4045.15,-2551.11>, < 5942.13,-3792.8,-2629.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14151, 4, < 7369.01,-4906.78,-2330.37>, < 5942.13,-3792.8,-2629.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14153, 4, < 6258.36,-4004.81,-2611.17>, < 5942.13,-3792.8,-2629.19>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14155, 4, < 6160.01,-4324.99,-2603.12>, < 6299.56,-3913.61,-2557.55>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14156, 4, < 5961.1,-4228.63,-2716.36>, < 6299.56,-3913.61,-2557.55>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14157, 4, < 6079.64,-4173.84,-2690.59>, < 6299.56,-3913.61,-2557.55>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14158, 4, < 6260.82,-4168.94,-2599.22>, < 6299.56,-3913.61,-2557.55>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14160, 4, < 6518.45,-4107.4,-2514.69>, < 6299.56,-3913.61,-2557.55>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14161, 4, < 6642.44,-4184.88,-2454.73>, < 6299.56,-3913.61,-2557.55>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14162, 4, < 6581.7,-4078.95,-2451.89>, < 6299.56,-3913.61,-2557.55>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14163, 4, < 6578.96,-3944.4,-2451.06>, < 6299.56,-3913.61,-2557.55>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14164, 4, < 7329.6,-4277.27,-2447.97>, < 6773.53,-4229.24,-2431.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14165, 4, < 7246.44,-4129.55,-2447.97>, < 6773.53,-4229.24,-2431.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14166, 4, < 7294.07,-3745.89,-2447.97>, < 7146.69,-4325.23,-2445.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14167, 4, < 7160.87,-3457.61,-2447.97>, < 7146.69,-4325.23,-2445.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14168, 4, < 7388.52,-3783.99,-2431.97>, < 7146.69,-4325.23,-2445.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14169, 4, < 7260.8,-1310.59,-2426.36>, < 7146.69,-4325.23,-2445.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14172, 4, < 7318.6,-2028.5,-2675.6>, < 7267.45,-2767.35,-2447.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14174, 4, < 7430.43,-1858.95,-2647.82>, < 7267.45,-2767.35,-2447.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14175, 4, < 7551.97,-2393.07,-2391.93>, < 7267.45,-2767.35,-2447.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14176, 4, < 7619.27,-1771.4,-2579.02>, < 7267.45,-2767.35,-2447.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14178, 4, < 7382.73,-2176,-2666.69>, < 7267.45,-2767.35,-2447.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14179, 4, < 7626.37,-2095.56,-2669.88>, < 7267.45,-2767.35,-2447.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14182, 4, < 7283.63,-2409.6,-2593.55>, < 7267.45,-2767.35,-2447.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14183, 4, < 7479.27,-2278.22,-2640.3>, < 7267.45,-2767.35,-2447.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14185, 4, < 7801.85,-1714.55,-2547.55>, < 7251.04,-2823.96,-2447.97>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14186, 4, < 9119.21,-753.142,-2753.21>, < 7769.53,-1731.87,-2549.92>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14187, 4, < 7947.96,-1118.34,-2643.51>, < 7769.53,-1731.87,-2549.92>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14188, 4, < 8133.89,-850.895,-2583.97>, < 7769.53,-1731.87,-2549.92>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14189, 4, < 8450.5,-1112,-2639.33>, < 7769.53,-1731.87,-2549.92>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14190, 4, < 8403.85,-1002.7,-2641.9>, < 7769.53,-1731.87,-2549.92>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14191, 4, < 9164.6,-517.612,-2669.2>, < 7769.53,-1731.87,-2549.92>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14192, 4, < 8239.97,-1858.79,-2682.52>, < 7769.53,-1731.87,-2549.92>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14193, 4, < 8239.97,-1923.22,-2412.96>, < 7769.53,-1731.87,-2549.92>, false, false, false, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14195, 4, < 8259.97,-1773.58,-2523.97>, < 7769.53,-1731.87,-2549.92>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14202, 4, < 7761.58,1288,-2078.84>, < 8111.9,-1399.08,-2644.66>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14203, 4, < 7763.96,1344,-1894.92>, < 8111.9,-1399.08,-2644.66>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14204, 4, < 7954.2,130.005,-2384.79>, < 8111.9,-1399.08,-2644.66>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14205, 4, < 8055.95,-473.88,-2492.22>, < 8111.9,-1399.08,-2644.66>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14207, 4, < 9203.15,-316.1,-2597.55>, < 8391.32,-1248.81,-2651.12>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14208, 4, < 9242,-508.013,-2666.38>, < 8391.32,-1248.81,-2651.12>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14209, 4, < 9160.94,-1328.52,-2727.95>, < 8391.32,-1248.81,-2651.12>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14210, 4, < 9327.08,-747.883,-2751.79>, < 8391.32,-1248.81,-2651.12>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14211, 4, < 9094.82,-1158.25,-2787.97>, < 8391.32,-1248.81,-2651.12>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14212, 4, < 9944.71,-1518.02,-2804.48>, < 8422,-1235.69,-2646.05>, false, false, true, false )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14213, 4, < 9804.73,-601.096,-2591.25>, < 9011.1,-1214.42,-2787.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14214, 4, < 9398.36,-608,-2714.24>, < 9011.1,-1214.42,-2787.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14215, 4, < 9164.64,-5.87097,-2513.52>, < 9011.1,-1214.42,-2787.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14216, 4, < 9622.58,-1087.78,-2649>, < 9011.1,-1214.42,-2787.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14217, 4, < 9710,-1529.99,-2787.97>, < 9011.1,-1214.42,-2787.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14218, 4, < 9587.96,-1152,-2735.18>, < 9011.1,-1214.42,-2787.97>, false, false, true, true )
	CampaignEnemyMultiplier_AddAbyssReplayMark( marks, 14219, 4, < 9544.75,-1269.09,-2771.97>, < 9011.1,-1214.42,-2787.97>, false, false, true, false )
	return marks
}
// END GENERATED ABYSS REPLAY MARKS

// BEGIN GENERATED ABYSS PLACEMENT GEOMETRY
const float CAMPAIGN_ABYSS_REPLAY_FLOOR_TOLERANCE = 4.0

const float CAMPAIGN_ABYSS_REPLAY_SETTLED_XY_TOLERANCE = 8.0

const float CAMPAIGN_ABYSS_REPLAY_SUPPORT_FOOT_OVERLAP = 1.0

const float CAMPAIGN_ABYSS_REPLAY_SUPPORT_THICKNESS = 4.0

const float CAMPAIGN_ABYSS_REPLAY_CROUCH_HEIGHT = 50.0

vector ornull function CampaignAbyssReplay_GetSafePlacementFloor( vector requested, entity ignore )
{
	// Keep support local to the aimed surface. The two collision masks disagree
	// on some cave rocks: an NPC must not settle through the visible/player floor.
	TraceResults visual = TraceHull( requested + <0,0,16>, requested - <0,0,24>,
		< -8,-8,0>, <8,8,2>, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	TraceResults support = TraceHull( requested + <0,0,16>, requested - <0,0,24>,
		< -8,-8,0>, <8,8,2>, ignore, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	if ( visual.startSolid || support.startSolid || visual.fraction >= 1.0 || support.fraction >= 1.0
		|| visual.surfaceNormal.z < 0.65 || support.surfaceNormal.z < 0.65
		|| fabs( visual.endPos.z - support.endPos.z ) > CAMPAIGN_ABYSS_REPLAY_FLOOR_TOLERANCE
		|| fabs( requested.z - support.endPos.z ) > 12.0 )
		return null
	vector ground = support.endPos + <0,0,4>
	TraceResults npcBody = TraceHull( ground, ground + <0,0,1>, < -16,-16,0>, <16,16,72>,
		ignore, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	TraceResults playerBody = TraceHull( ground, ground + <0,0,1>, < -16,-16,0>, <16,16,72>,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( npcBody.startSolid || npcBody.fraction < 1.0 || playerBody.startSolid || playerBody.fraction < 1.0 )
		return null
	return ground
}

vector ornull function CampaignAbyssReplay_GetSupportPlatformFloor( vector requested, entity ignore, bool crouched = false )
{
	vector footprintMins = crouched ? < -24,-24,0> : < -8,-8,0>
	vector footprintMaxs = crouched ? <24,24,2> : <8,8,2>
	TraceResults visual = TraceHull( requested + <0,0,16>, requested - <0,0,24>,
		footprintMins, footprintMaxs, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( visual.startSolid || visual.fraction >= 1.0 || visual.surfaceNormal.z < 0.65
		|| fabs( requested.z - visual.endPos.z ) > 12.0 )
		return null
	vector floor = visual.endPos
	vector bodyMins = crouched ? < -24,-24,0> : < -16,-16,0>
	vector bodyMaxs = crouched ? Vector( 24, 24, CAMPAIGN_ABYSS_REPLAY_CROUCH_HEIGHT - 2.0 ) : <16,16,74>
	float bodyEnd = crouched ? 2.125 : 3.0
	// Exclude only the lowest two units from visible-rock clearance. Do not
	// excuse an embedded torso or a roof, even if NPC collision misses the rock.
	TraceResults npcBody = TraceHull( floor + <0,0,2>, floor + Vector( 0, 0, bodyEnd ),
		bodyMins, bodyMaxs, ignore, TRACE_MASK_NPCSOLID, TRACE_COLLISION_GROUP_NONE )
	TraceResults playerBody = TraceHull( floor + <0,0,2>, floor + Vector( 0, 0, bodyEnd ),
		bodyMins, bodyMaxs, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( npcBody.startSolid || npcBody.fraction < 1.0 || playerBody.startSolid || playerBody.fraction < 1.0 )
		return null
	return floor
}

vector ornull function CampaignAbyssReplay_GetCrouchedPlacementFloor( vector requested, entity ignore )
{
	// Match the actual NPC footprint. A narrower floor probe falsely rejects
	// legitimate settling higher on a sloped rock under the actor's outer feet.
	TraceResults floor = TraceHull( requested + <0,0,16>, requested - <0,0,24>, < -24,-24,0>, <24,24,2>,
		ignore, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	TraceResults visual = TraceHull( requested + <0,0,16>, requested - <0,0,24>, < -24,-24,0>, <24,24,2>,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	// The tunnel's aimed/NPC floor is above its player collision by 8-12 units.
	// Accept that exact aimed floor; never use an NPC floor below visible rock.
	if ( floor.startSolid || visual.startSolid || floor.fraction >= 1.0 || visual.fraction >= 1.0
		|| floor.surfaceNormal.z < 0.65 || visual.surfaceNormal.z < 0.65
		|| fabs( requested.z - floor.endPos.z ) > 4.0
		|| floor.endPos.z < visual.endPos.z - 1.0 || floor.endPos.z - visual.endPos.z > 16.0 )
	{
		printt( "[CampaignAbyssReplayCrouchClearance] rejected floor", requested, "npc", floor.endPos, "visual", visual.endPos, "solid", floor.startSolid, visual.startSolid )
		return null
	}
	vector p = floor.endPos
	// The two-unit bottom exclusion must not be added to the top height.
	vector maxs = Vector( 24, 24, CAMPAIGN_ABYSS_REPLAY_CROUCH_HEIGHT - 2.0 )
	TraceResults npcBody = TraceHull( p + <0,0,2>, p + <0,0,2.125>, < -24,-24,0>, maxs, ignore, TRACE_MASK_NPCSOLID, TRACE_COLLISION_GROUP_NONE )
	TraceResults playerBody = TraceHull( p + <0,0,2>, p + <0,0,2.125>, < -24,-24,0>, maxs, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( npcBody.startSolid || npcBody.fraction < 1.0 || playerBody.startSolid || playerBody.fraction < 1.0 )
	{
		printt( "[CampaignAbyssReplayCrouchClearance] rejected body", requested, "npc_solid", npcBody.startSolid, "npc_fraction", npcBody.fraction, "visual_solid", playerBody.startSolid, "visual_fraction", playerBody.fraction )
		return null
	}
	return p
}

void function CampaignAbyssReplay_ConfigureCrouchedPlacement( entity grunt )
{
	if ( !grunt.Anim_HasSequence( "CQB_CrouchIdle" ) || !grunt.Anim_HasSequence( "CQB_Fire_Crouch" )
		|| !grunt.Anim_HasSequence( "pt_stand_2_crouch_nodelta" ) )
		throw "crouched rifle animations unavailable"
	grunt.Hide()
	grunt.EnableNPCFlag( NPC_CROUCH_COMBAT )
	// This native selector omits ChangeToDesiredStance, which otherwise stands
	// soldiers up near the player. Keep native firing, reload and flinch tasks;
	// never replace attack sequences or police animation frames after damage.
	grunt.SetBehaviorSelector( "behavior_pilot_elite" )
	grunt.SetDefaultSchedule( "SCHED_CROUCH_DOWN" )
	thread CampaignAbyssReplay_FinishCrouchEntry( grunt )
	// Runtime-tested native crouch: head39.7–41.6 + eight-unit crown reserve.
	// Keep full width; do not shrink a standing actor to fit a crouch-sized hull.
	grunt.SetBoundingBox( < -24,-24,0>, Vector( 24, 24, CAMPAIGN_ABYSS_REPLAY_CROUCH_HEIGHT ) )
	grunt.SetNPCMoveSpeedScale( 0.0 )
}

void function CampaignAbyssReplay_FinishCrouchEntry( entity grunt )
{
	grunt.EndSignal( "OnDestroy" )
	grunt.EndSignal( "OnDeath" )
	wait 0.75
	// Enter the native stance once; repeatedly replaying its transition lifts
	// the head during idle. IdleStand translates to crouch idle in this stance.
	grunt.SetDefaultSchedule( "SCHED_IDLE_STAND" )
}

bool function CampaignAbyssReplay_IsCrouchedBodyValid( entity grunt )
{
	int head = grunt.LookupAttachment( "HEADSHOT" )
	if ( head <= 0 )
		return false
	float headHeight = grunt.GetAttachmentOrigin( head ).z - grunt.GetOrigin().z
	vector mins = grunt.GetBoundingMins()
	vector maxs = grunt.GetBoundingMaxs()
	// Require the real AI stance AND the actual animated body at admission.
	// Later flinch/reload frames are not grounds for destroying an accepted NPC.
	return grunt.IsCrouching() && headHeight >= 24.0 && headHeight + 8.0 <= CAMPAIGN_ABYSS_REPLAY_CROUCH_HEIGHT
		&& maxs.z - mins.z <= CAMPAIGN_ABYSS_REPLAY_CROUCH_HEIGHT && maxs.z - mins.z >= 50.0
}

bool function CampaignAbyssReplay_IsCrouchedPlacementSettled( entity grunt, vector dispatchOrigin )
{
	if ( grunt.IsFrozen() || Length( grunt.GetVelocity() ) > 1.0
		|| Distance2D( grunt.GetOrigin(), dispatchOrigin ) > CAMPAIGN_ABYSS_REPLAY_SETTLED_XY_TOLERANCE )
		return false
	vector origin = grunt.GetOrigin()
	vector ornull floor = CampaignAbyssReplay_GetCrouchedPlacementFloor( origin, grunt )
	if ( floor == null )
		return false
	vector checkedFloor = expect vector( floor )
	return fabs( origin.z + grunt.GetBoundingMins().z - checkedFloor.z ) <= 0.5
}

bool function CampaignAbyssReplay_IsSupportedPlacementSettled( entity grunt, entity support, vector dispatchOrigin )
{
	// Dynamic BBOX movers stop the NPC at their top without populating native
	// ground flags on this SP map. Require measured contact, not those flags.
	if ( !IsValid( support ) || grunt.IsFrozen() )
	{
		printt( "[CampaignAbyssReplaySupportValidation] rejected missing_pad_or_frozen" )
		return false
	}
	vector origin = grunt.GetOrigin()
	vector mins = grunt.GetBoundingMins()
	vector maxs = grunt.GetBoundingMaxs()
	if ( fabs( origin.z + mins.z - support.GetOrigin().z ) > 0.5
		|| Distance2D( origin, dispatchOrigin ) > CAMPAIGN_ABYSS_REPLAY_SETTLED_XY_TOLERANCE )
	{
		printt( "[CampaignAbyssReplaySupportValidation] rejected displaced_feet", origin, "pad", support.GetOrigin() )
		return false
	}
	if ( Length( grunt.GetVelocity() ) > 1.0 )
	{
		printt( "[CampaignAbyssReplaySupportValidation] rejected still_moving", grunt.GetVelocity() )
		return false
	}
	TraceResults feet = TraceLine( origin + Vector( 0, 0, mins.z + 2.0 ), origin + Vector( 0, 0, mins.z - 2.0 ),
		grunt, TRACE_MASK_NPCSOLID, TRACE_COLLISION_GROUP_NONE )
	if ( feet.startSolid || feet.fraction >= 1.0 || feet.hitEnt != support || feet.surfaceNormal.z < 0.9 )
	{
		printt( "[CampaignAbyssReplaySupportValidation] rejected no_pad_contact", "solid", feet.startSolid, "fraction", feet.fraction, "hit_pad", feet.hitEnt == support )
		return false
	}
	vector bodyMins = Vector( mins.x, mins.y, mins.z + 2.0 + CAMPAIGN_ABYSS_REPLAY_SUPPORT_FOOT_OVERLAP )
	TraceResults npcBody = TraceHull( origin, origin + <0,0,1>, bodyMins, maxs, grunt, TRACE_MASK_NPCSOLID, TRACE_COLLISION_GROUP_NONE )
	TraceResults playerBody = TraceHull( origin, origin + <0,0,1>, bodyMins, maxs, grunt, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	bool clear = !npcBody.startSolid && npcBody.fraction >= 1.0 && !playerBody.startSolid && playerBody.fraction >= 1.0
	printt( "[CampaignAbyssReplaySupportValidation] contact", "accepted", clear, "native_grounded", grunt.IsOnGround(), "native_ground_is_pad", grunt.GetGroundEntity() == support,
		"npc_body_solid", npcBody.startSolid, "npc_body_fraction", npcBody.fraction, "player_body_solid", playerBody.startSolid, "player_body_fraction", playerBody.fraction )
	return clear
}

void function CampaignAbyssReplay_SupportPlatformLifetime( entity grunt, entity support )
{
	OnThreadEnd( function() : ( support )
	{
		if ( IsValid( support ) )
			support.Destroy()
	} )
	grunt.EndSignal( "OnDeath" )
	grunt.EndSignal( "OnDestroy" )
	while ( IsValid( grunt ) && IsAlive( grunt ) && IsValid( support ) )
		wait 0.25
}
// END GENERATED ABYSS PLACEMENT GEOMETRY

void function CampaignEnemyMultiplier_AbyssReplayController()
{
	array<CampaignAbyssReplayMark> pending = CampaignEnemyMultiplier_AbyssReplayData()
	while ( pending.len() > 0 && GetMapName() == "sp_boomtown_end" )
	{
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) || players[0].IsWeaponDisabled() )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		for ( int index = 0; index < pending.len(); index++ )
		{
			CampaignAbyssReplayMark mark = pending[index]
			string phase = "abyss3_replay_" + mark.stage
			if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			{
				printt( "[CampaignAbyssReplay] skipped_stage", mark.id )
				pending.remove( index )
				index--
				continue
			}
			// 21951: only the two front soldiers can arm on the preceding descent.
			int currentStage = GetCurrentStartPointIndex()
			if ( currentStage != mark.stage && !( currentStage == 2 && ( mark.id == 14098 || mark.id == 14099 ) ) )
				continue
			float playerDistance = Distance( player.GetOrigin(), mark.origin )
			if ( mark.closestPlayerDistance < 400.0 && playerDistance > 800.0 )
			{
				printt( "[CampaignAbyssReplay] skipped_passed", mark.id )
				pending.remove( index )
				index--
				continue
			}
			if ( playerDistance < mark.closestPlayerDistance )
				mark.closestPlayerDistance = playerDistance
			float armingRadius = mark.stage <= 2 ? 1400.0 : 2200.0
			if ( playerDistance > armingRadius
				|| fabs( player.GetOrigin().z - mark.origin.z ) > 700.0 )
				continue
			int liveCap = player.IsTitan() ? 18 : 12
			if ( file.abyssReplayPending >= 4 || CampaignEnemyMultiplier_GetLivePhaseCount( phase ) + file.abyssReplayPending >= liveCap
				|| CampaignEnemyMultiplier_GetLiveExtraCount() + file.abyssReplayPending >= MAX_LIVE_EXTRA_ENEMIES
				|| !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
				continue // Capacity delays a mark; it never consumes it.
			if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( mark.origin, 48.0, 128.0 ) )
				continue
			pending.remove( index )
			index--
			file.abyssReplayPending++
			thread CampaignEnemyMultiplier_AbyssReplaySpawn( mark, player, phase )
		}
		wait 0.25
	}
}

void function CampaignEnemyMultiplier_AbyssReplaySpawn( CampaignAbyssReplayMark mark, entity player, string phase, bool effectPrepared = false )
{
	entity npc = null
	entity support = null
	CampaignAbyssReplayLifetime lifetime
	OnThreadEnd( function() : ( lifetime, effectPrepared )
	{
		if ( effectPrepared )
			file.effectPreparedPending--
		else
			file.abyssReplayPending--
		if ( !lifetime.admitted )
		{
			if ( IsValid( lifetime.npc ) && IsAlive( lifetime.npc ) )
			{
				CampaignEnemyMultiplier_MarkCleanupRequested( lifetime.npc, "CampaignEnemyMultiplier_AbyssReplaySpawn" )
				lifetime.npc.Destroy()
			}
			if ( IsValid( lifetime.support ) )
				lifetime.support.Destroy()
		}
	} )
	// Reuse the tested recorder floor/support/crouch rules without a developer
	// runtime dependency. Retry short-lived moving geometry, never random-nav.
	vector ornull floorResult = null
	bool crouched = mark.crouched
	bool needsSupport = false
	for ( int attempt = 0; attempt < 3; attempt++ )
	{
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !IsValid( player ) || !IsAlive( player ) )
			return
		while ( false && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			wait 0.25
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
			return
		if ( crouched )
			floorResult = CampaignAbyssReplay_GetCrouchedPlacementFloor( mark.origin, player )
		else if ( !needsSupport )
		{
			floorResult = CampaignAbyssReplay_GetSafePlacementFloor( mark.origin, player )
			if ( floorResult != null )
				floorResult = expect vector( floorResult ) - <0,0,4>
		}
		if ( floorResult == null && mark.repair && ( mark.stage == 0 || effectPrepared ) && !crouched )
		{
			floorResult = CampaignAbyssReplay_GetCrouchedPlacementFloor( mark.origin, player )
			if ( floorResult != null )
				crouched = true
		}
		if ( floorResult == null )
		{
			floorResult = CampaignAbyssReplay_GetSupportPlatformFloor( mark.origin, player, crouched )
			needsSupport = floorResult != null
		}
		if ( floorResult == null && mark.repair && ( mark.stage == 0 || effectPrepared ) && !crouched )
		{
			floorResult = CampaignAbyssReplay_GetSupportPlatformFloor( mark.origin, player, true )
			if ( floorResult != null )
			{
				crouched = true
				needsSupport = true
			}
		}
		if ( floorResult != null )
			break
		wait 1.0
	}
	if ( floorResult == null )
	{
		printt( "[CampaignAbyssReplay] rejected_surface", mark.id, mark.origin )
		return
	}
	vector floor = expect vector( floorResult )
	if ( effectPrepared && CampaignEnemyMultiplier_EffectVisibleBirth( player, floor )
		&& !CampaignEnemyMultiplier_EffectOpeningPreloadAllowed( mark, player ) )
	{
		file.effectPreparedQueue.append( mark )
		return
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) || !CampaignEnemyMultiplier_IsSpawnAreaClear( floor, 48.0, 128.0 ) )
	{
		if ( effectPrepared )
			file.effectPreparedQueue.append( mark )
		return
	}
	// 21900 and 21951. M52 was replay 14097. M53/M54 remain soldiers.
	bool spectre = !effectPrepared && ( mark.stage == 1 || mark.id == 14097 )
	npc = CampaignEnemyMultiplier_SpawnDetachedNPC( spectre ? "npc_spectre" : "npc_soldier", TEAM_IMC, floor + <0,0,4>,
		Vector( 0, VectorToAngles( mark.approach - floor ).y, 0 ), effectPrepared ? mark.weapon : "mp_weapon_rspn101", "", "", phase,
		effectPrepared ? mark.anchor : "abyss_replay_" + mark.id, mark.origin, true, true, false, true, false, true )
	lifetime.npc = npc
	if ( !IsValid( npc ) )
		return
	CampaignEnemyMultiplier_RecordExtra( npc, phase )
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	npc.EnableNPCFlag( NPC_NO_MOVING_PLATFORM_DEATH )
	if ( crouched )
		CampaignAbyssReplay_ConfigureCrouchedPlacement( npc )
	vector mins = npc.GetBoundingMins()
	vector maxs = npc.GetBoundingMaxs()
	if ( mins.x >= maxs.x || mins.y >= maxs.y || maxs.z - mins.z < 16.0
		|| maxs.z - mins.z > 96.0 || fabs( mins.x ) > 32.0 || fabs( mins.y ) > 32.0
		|| fabs( maxs.x ) > 32.0 || fabs( maxs.y ) > 32.0 )
		return
	vector padBase = floor
	if ( needsSupport )
	{
		padBase = floor - <0,0,1>
		support = CreateExpensiveScriptMover( padBase, <0,0,0>, SOLID_BBOX )
		lifetime.support = support
		support.SetScriptName( "campaign_abyss_replay_support" )
		support.SetBoundingBox( Vector( mins.x - 4, mins.y - 4, -4 ), Vector( maxs.x + 4, maxs.y + 4, 0 ) )
		support.SetOrigin( padBase )
		support.Hide()
		TraceResults feet = TraceLine( floor + <0,0,8>, floor - <0,0,8>, npc, TRACE_MASK_NPCSOLID, TRACE_COLLISION_GROUP_NONE )
		if ( feet.startSolid || feet.fraction >= 1.0 || feet.hitEnt != support || fabs( feet.endPos.z - padBase.z ) > 0.5 )
			return
		thread CampaignAbyssReplay_SupportPlatformLifetime( npc, support )
	}
	vector dispatchOrigin = padBase + Vector( 0, 0, ( crouched ? 0.125 : 4.0 ) - mins.z )
	npc.SetOrigin( dispatchOrigin )
	if ( effectPrepared )
	{
		// Every prepared actor needs a valid locomotion multiplier while held,
		// including support-pad and crouched seats. They can remain held much
		// longer under the total-enemy cap; do not leave those branches at zero.
		npc.SetNPCMoveSpeedScale( 1.0 )
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
		if ( !crouched )
		{
			// The local goal holds standing actors, not a zero movement scale.
			// Native soldier minGoalRadius is 64; smaller values are rejected.
			npc.AssaultSetGoalRadius( 64 )
			npc.AssaultSetFightRadius( 64 )
			npc.AssaultSetArrivalTolerance( 16 )
			npc.AssaultPoint( dispatchOrigin )
		}
		// Crouched actors retain the native crouch-entry/idle schedules above.
		printt( "[CampaignEffectHold] configured", mark.anchor, "entity", npc.GetEntIndex(),
			"move_speed", 1.0, "crouched", crouched, "support", needsSupport, "time", Time() )
	}
	else
	{
		// Keep a valid locomotion multiplier (never 0.0) to avoid server.dll+0x6e9adc
		// (0x80000000 animation frame crash) on non-mobile Abyss seats and Continue saves.
		npc.SetNPCMoveSpeedScale( 1.0 )
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
		if ( !crouched )
		{
			npc.AssaultSetGoalRadius( 64 )
			npc.AssaultSetFightRadius( 64 )
			npc.AssaultSetArrivalTolerance( 16 )
			npc.AssaultPoint( dispatchOrigin )
		}
	}
	wait ( crouched ? 2.5 : 0.5 )
	while ( false && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.25
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || !IsValid( npc ) || !IsAlive( npc ) || !IsValid( player ) || !IsAlive( player ) )
		return
	bool settled = false
	if ( needsSupport )
		settled = CampaignAbyssReplay_IsSupportedPlacementSettled( npc, support, dispatchOrigin )
	else if ( crouched )
		settled = CampaignAbyssReplay_IsCrouchedPlacementSettled( npc, dispatchOrigin )
	else
	{
		vector ornull checkedFloor = CampaignAbyssReplay_GetSafePlacementFloor( npc.GetOrigin(), npc )
		settled = checkedFloor != null && Distance2D( npc.GetOrigin(), dispatchOrigin ) <= ( effectPrepared ? 16.0 : 8.0 )
			&& fabs( npc.GetOrigin().z - floor.z ) <= 4.0
	}
	if ( crouched )
		settled = settled && CampaignAbyssReplay_IsCrouchedBodyValid( npc )
	if ( !settled )
	{
		printt( "[CampaignAbyssReplay] rejected_settle", mark.id, npc.GetOrigin() )
		return
	}
	lifetime.admitted = true
	if ( effectPrepared )
	{
		npc.Show()
		table effectState = expect table( npc.s )
		effectState["campaignEffectHeld"] <- true
		bool effectMobile = mark.mobile && !needsSupport && !crouched
		// Only the six standing, navigable lobby ingress seats from note 17286.
		effectState["campaignEffectLobbyIngress"] <- effectMobile && mark.id >= 442970 && mark.id <= 442975
		// A standing campus guard may step off its shallow support pad, but only
		// with an actual connected route. Crouched/platform firing posts stay fixed.
		if ( needsSupport && !crouched && mark.mobile && CampaignEnemyMultiplier_EffectCampusRushSeat( mark.anchor ) )
		{
			vector ornull approachNav = NavMesh_ClampPointForAI( mark.approach, npc )
			effectMobile = approachNav != null && NavMesh_IsPosReachableForAI( npc, expect vector( approachNav ) )
		}
		thread CampaignEnemyMultiplier_EffectPilotCombatThenFight( npc, phase, effectMobile,
			mark.approach, mark.releaseRadius, mark.releaseDelay )
		printt( "[CampaignEffectPrepared] admitted", mark.anchor, "crouched", crouched, "support", needsSupport, "at", npc.GetOrigin() )
		return
	}
	npc.Show()
	npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
	npc.SetLookDistOverride( 2400 )
	npc.SetEnemy( player )
	bool mobile = mark.mobile && !needsSupport && !crouched
	if ( mobile )
	{
		vector ornull playerNav = NavMesh_ClampPointForAI( player.GetOrigin(), npc )
		mobile = playerNav != null && NavMesh_IsPosReachableForAI( npc, expect vector( playerNav ) )
	}
	if ( mobile )
	{
		npc.SetNPCMoveSpeedScale( 1.0 )
		npc.EnableNPCFlag( NPC_USE_SHOOTING_COVER )
		npc.AssaultSetGoalRadius( 96 )
		npc.AssaultSetFightRadius( 1800 )
		npc.AssaultPointClamped( player.GetOrigin() )
	}
	else
	{
		npc.SetNPCMoveSpeedScale( 1.0 )
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
		npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
		npc.AssaultSetFightRadius( 1800 )
	}
	if ( mark.stage >= 3 && !player.IsTitan() && CampaignEnemyMultiplier_PreAshPilotSeat( mark.id ) )
		thread CampaignEnemyMultiplier_AbyssReplayPilotFocus( npc, player, phase )
	printt( "[CampaignAbyssReplay] admitted", mark.id, "stage", mark.stage, "crouched", crouched, "support", needsSupport, "mobile", mobile, "at", npc.GetOrigin() )
}

void function CampaignEnemyMultiplier_AbyssReplayPilotFocus( entity npc, entity player, string phase )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	OnThreadEnd( function() : ( npc ) { if ( IsValid( npc ) && IsAlive( npc ) ) npc.ClearEnemy() } )
	npc.LockEnemy( player )
	while ( IsValid( npc ) && IsAlive( npc ) && IsValid( player ) && IsAlive( player )
		&& !player.IsTitan() && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.5
}

bool function CampaignEnemyMultiplier_PreAshPilotSeat( int index )
{
	return index % 4 != 3
}

void function CampaignEnemyMultiplier_PreAshPilotFocus( entity npc, entity player )
{
	if ( !IsValid( npc ) || !IsAlive( npc ) || !IsValid( player ) || !IsAlive( player )
		|| CampaignEnemyMultiplier_ShouldCancelPhase( "abyss3_pre_ash" ) || player.IsTitan() )
		return
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
				npc.ClearEnemy()
		}
	)
	// Same actor-only method as BeaconPilotFocus; do not alter BT's threat flags.
	npc.LockEnemy( player )
	printt( "[CampaignPreAshPilotFocus] locked", npc.GetEntIndex(), "pilot", player.GetEntIndex() )
	while ( IsValid( npc ) && IsAlive( npc ) && IsValid( player ) && IsAlive( player )
		&& !CampaignEnemyMultiplier_ShouldCancelPhase( "abyss3_pre_ash" ) && !player.IsTitan() )
		wait 0.5
}

// -----------------------------------------------------------------------------
// Into the Abyss part 2: the assembly route uses surveyed stable positions.
// ReaperTown is separately gated by the vanilla terrain and scenario flags.
// -----------------------------------------------------------------------------

// ===== Armory boxes (user design, 2026-11-17) =====
// "armory box ... you can choose your loadout"; bullet weapons; each weapon keeps its own
// ammo; opening a box refills both weapons. The box model is in every SP level pack
// (pelican_case_ammobox, checked per englishclient_<map>.bsp.pak000_dir.vpk) and is
// precached here so it never shows as the ERROR model.
const asset CAMPAIGN_ARMORY_MODEL = $"models/containers/pelican_case_ammobox.mdl"
const asset CAMPAIGN_ARMORY_CASE_CLOSED = $"models/containers/pelican_case_large.mdl"
const asset CAMPAIGN_ARMORY_CASE_OPEN = $"models/containers/pelican_case_large_open.mdl"
// Hologram emitter in the open case (user, 2026-11-18: "circular bulb with black casing"; picked the
// hologram projector ring with the can light placed almost flush, "even lower and make sure its centred").
// 2026-11-19 live tests: kv.modelscale is ignored and the original materials exist only in other levels'
// paks (giant magenta ring). Both now ship pre-scaled (tests/Build-ArmoryHologramTestAssets.py --ship,
// reviews/armory-shipped-emitter-models.json) and are spawned in the SDK's external spawn mode, which
// loads their level-pak materials cross-level (data/pakcache.dat). Ring 14 in across, 2 in tall; bulb
// 9.8 in, lens up, its lens 1.6 in above the insert (the ring's inner floor is 0.42-0.96 in high, its rim 2 in).
const asset CAMPAIGN_ARMORY_EMITTER_RING = $"models/campaign_armory/armory_ring.mdl"
const asset CAMPAIGN_ARMORY_EMITTER_BULB = $"models/campaign_armory/armory_bulb.mdl"
const float CAMPAIGN_ARMORY_EMITTER_INSERT_Z = 28.7 // seated flush on the open case's foam tray (lowered 0.9 in from 29.6)
const float CAMPAIGN_ARMORY_EMITTER_BULB_LIFT = 0.53 // bulb origin above the insert (lens at +1.6 in)
const vector CAMPAIGN_ARMORY_CASE_TURN = < 0.0, -90.0, 0.0 > // both cases: their front is 90 degrees round from model forward (20485/20444)

void function CampaignArmory_Init()
{
	if ( GetMapName().find( "sp_" ) != 0 )
		return
	try
	{
		PrecacheModel( CAMPAIGN_ARMORY_MODEL )
		if ( CampaignArmory_HasCasePair() )
		{
			PrecacheModel( CAMPAIGN_ARMORY_CASE_CLOSED )
			PrecacheModel( CAMPAIGN_ARMORY_CASE_OPEN )
		}
	}
	catch ( modelError )
	{
		printt( "[CampaignArmory] box model precache failed", modelError )
	}
	// 2026-12-06 ringstutterprecachetestbranch: test precaching the emitter models at level load
	// inside external spawn mode so the sp_hub_timeshift.rpak load happens on the loading screen
	// instead of freezing mid-gameplay on first box open.
	if ( CampaignArmory_HasCasePair() )
	{
		printt( "[CampaignArmory] init emitter precache start" )
		EnableExternalSpawnMode()
		try
		{
			PrecacheModel( CAMPAIGN_ARMORY_EMITTER_RING )
			PrecacheModel( CAMPAIGN_ARMORY_EMITTER_BULB )
			file.armoryEmittersReady = true
		}
		catch ( emitterPrecacheError )
		{
			printt( "[CampaignArmory] init emitter precache failed", emitterPrecacheError )
		}
		DisableExternalSpawnMode()
		printt( "[CampaignArmory] init emitter precache done" )
	}
	array<string> all = CampaignArmory_Weapons( false )
	all.extend( CampaignArmory_Weapons( true ) )
	foreach ( string weapon in all )
	{
		try
		{
			PrecacheWeapon( weapon )
		}
		catch ( weaponError )
		{
			printt( "[CampaignArmory] weapon precache failed", weapon, weaponError )
		}
	}
	AddClientCommandCallback( "campaign_armory_cmd", CampaignArmory_Command )
	AddCallback_OnPlayerRespawned( CampaignArmory_RestoreEliteFromTransition )
	thread CampaignArmory_SpawnAuthored()
}

// Curated bullet weapons offered by the armory, filtered to weapons whose view model is
// in this level's pack (englishclient_<map>.bsp.pak000_dir.vpk listing, 2026-11-17).
// The P2016 and Wingman models ship with this mod, so they are offered everywhere.
// KEEP IN SYNC with CampaignArmory_ClientWeapons in cl_campaign_enemy_aftermath.nut.
array<string> function CampaignArmory_Weapons( bool secondary )
{
	array<string> names = [ "mp_weapon_g2", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_vinson", "mp_weapon_car", "mp_weapon_r97", "mp_weapon_alternator_smg",
		"mp_weapon_hemlok_smg", "mp_weapon_lmg", "mp_weapon_esaw", "mp_weapon_shotgun", "mp_weapon_mastiff",
		"mp_weapon_doubletake", "mp_weapon_dmr", "mp_weapon_sniper" ]
	if ( secondary )
		names = [ "mp_weapon_semipistol", "mp_weapon_autopistol", "mp_weapon_wingman", "mp_weapon_wingman_n", "mp_weapon_shotgun_pistol" ]
	string map = GetMapName()
	array<string> result = []
	foreach ( string name in names )
		if ( CampaignArmory_ModelOnMap( name, map ) )
			result.append( name )
	return result
}

// Kept as the single place to exclude a weapon from a level if one ever misbehaves there.
bool function CampaignArmory_ModelOnMap( string weapon, string map )
{
	// Every curated weapon's definition and models ship with this mod (Deploy nativeAssetPaths,
	// reviews/armory-shipped-weapons.json), so all are available on every level.
	return true
}

// Authored boxes from reviewed LB + D-pad Up placements.
void function CampaignArmory_SpawnAuthored()
{
	// User, 2026-11-17: "remember to save box locations". From the [CampaignArmoryPlace] log lines,
	// latest placement per spot (the Beacon start box was re-placed at the same spot in each test
	// session). A fresh level or checkpoint load spawns these; a save already holds its boxes.
	string map = GetMapName()
	array<vector> origins = []
	array<float> yaws = []
	if ( map == "sp_beacon" )
	{
		origins.append( < 14359.0, -10407.8, 778.306 > ) // level start platform (22:53:34)
		yaws.append( 182.324 )
		origins.append( < 12719.3, -2000.12, 84.0313 > ) // Spoke_0_Complete (sp 2)
		yaws.append( 178.271 )
		origins.append( < -3039.19, -1866.67, 1328.03 > ) // Spoke 1 Start (sp 5)
		yaws.append( 1.12982 )
		origins.append( < -4757.34, -2448.93, 1299.03 > ) // Spoke 1 Start (sp 5)
		yaws.append( 292.112 )
		origins.append( < -4443.08, -3710.36, 1311.03 > ) // Spoke 1 First Combat (sp 6)
		yaws.append( 256.382 )
		origins.append( < -9448.33, -4209.97, 1894.95 > ) // Spoke 1 Pillar Room (sp 8)
		yaws.append( 330.382 )
		origins.append( < -10319.9, -2307.65, 1621.7 > ) // Spoke 1 Pillar Room (sp 8)
		yaws.append( 77.777 )
		origins.append( < -12901.6, -1409.15, 1276.23 > ) // Double Crane Puzzle (sp 9)
		yaws.append( 324.916 )
		origins.append( < -13926.7, 6185.61, 1336.03 > ) // Second Beacon (sp 10)
		yaws.append( 267.891 )
		origins.append( < -12474.4, 6474.07, 1972.36 > ) // Spoke 1 Arena (sp 11)
		yaws.append( 359.424 )
		origins.append( < -10180.1, 4711.14, 1906.04 > ) // Wallrun Panels (sp 12)
		yaws.append( 213.379 )
		origins.append( < -2528.61, -1580.58, 1328.03 > ) // Back at HUB (sp 13)
		yaws.append( 350.436 )
		origins.append( < 1857.71, -1663.01, 672.031 > ) // Climb Dish (sp 14)
		yaws.append( 268.505 )
		origins.append( < 3165.43, -2207.23, 3709.1 > ) // Climb Dish mid-climb (sp 14)
		yaws.append( 184.071 )
	}
	else if ( map == "sp_beacon_spoke0" )
	{
		origins.append( < -974.654, -188.748, 1003.45 > ) // maintenance entry room (22:35:01; shifted ~1 dm / 4u viewer-right)
		yaws.append( 179.586 )
		origins.append( < 614.46, 4317, 502.031 > ) // First Fight (sp 1)
		yaws.append( 2.14068 )
		origins.append( < 483.176, 4810.17, 498.531 > ) // First Fight (sp 1)
		yaws.append( 9.66386 )
		origins.append( < 119.22, 6359.25, 499.114 > ) // First Fight (sp 1)
		yaws.append( 178.407 )
		origins.append( < 2606.78, 10198, 417.269 > ) // First Fight / pre-fan (sp 1)
		yaws.append( 102.573 )
		origins.append( < 3064.16, 8108.53, -1551.97 > ) // Got Arc Tool (sp 3)
		yaws.append( 359.246 )
		origins.append( < 2050.66, 9607.63, -1631.97 > ) // Got Arc Tool (sp 3)
		yaws.append( 91.2716 )
		origins.append( < 1012.15, 10057.4, -1655.97 > ) // Got Arc Tool (sp 3)
		yaws.append( 317.648 )
		origins.append( < -1033.81, 1548.53, 392.031 > ) // Fan Wallrun (sp 6)
		yaws.append( 179.916 )
	}
	// Placement route, 2026-11-18 ("spawn me into sections and once i place a box you load me to
	// the next location"; reviews/armory-placement-route.json).
	else if ( map == "sp_crashsite" )
	{
		origins.append( < -484.895, -229.42, 27.3858 > ) // Battery2_Path hub
		yaws.append( 314.806 )
		origins.append( < -60.5052, -6832.46, 528.686 > ) // Battery2_Path (sp 7)
		yaws.append( 180.105 )
		origins.append( < -1609.52, -8350.52, 1216.35 > ) // Battery2_Combat (sp 8)
		yaws.append( 339.375 )
		origins.append( < -4815.02, -10798.8, 1275.21 > ) // Battery2_Combat (sp 8)
		yaws.append( 350.069 )
		origins.append( < -5169.45, -8377.35, 891.981 > ) // Battery2_Combat (sp 8)
		yaws.append( 45.5627 )
		origins.append( < -5849.7, -4288.35, 1358.71 > ) // Battery2_Ship (ship interior, then the Prowler run back)
		yaws.append( 290.858 )
		origins.append( < -2636.17, -1281.89, 91.2531 > ) // Battery2_Ship return (sp 9)
		yaws.append( 193.246 )
		origins.append( < -442.535, -1800.94, 44.6043 > ) // Battery3_Path at BT (sp 10)
		yaws.append( 160.806 )
		origins.append( < -5986.96, 6478.4, 1014.43 > ) // Battery3_Combat, cliff before the jump ("pre jump from cliff side")
		yaws.append( 154.872 )
	}
	else if ( map == "sp_sewers1" )
	{
		origins.append( < 13474.1, 6554.43, 880.031 > ) // first on-foot stretch after the channel ("add to channel")
		yaws.append( 264.814 )
		origins.append( < 10855.5, 6896.21, 784.049 > ) // Sewer Split, on foot after BT
		yaws.append( 222.167 )
		origins.append( < 42.9523, 2773.9, 164.992 > ) // Corkscrew Room
		yaws.append( 180.397 )
		origins.append( < -2769.52, 938.218, 864.031 > ) // Pipe Room Climb (busiest stretch)
		yaws.append( 262.907 )
		origins.append( < -6474.44, -189.815, 1984.04 > ) // Sewer Arena
		yaws.append( 355.214 )
	}
	else if ( map == "sp_boomtown_start" )
	{
		origins.append( < -1371.19, -10638, 7296.03 > ) // Prop House, before Narrow Hallway
		yaws.append( 242.054 )
		origins.append( < 9917.22, -4003.07, 7268.03 > ) // Loading Dock, after Titan Arena (hologram clipped a bit here)
		yaws.append( 244.764 )
	}
	else if ( map == "sp_boomtown" )
	{
		origins.append( < -14708.9, 8090.65, 3104.03 > ) // Assembly_Start, mission start
		yaws.append( 297.641 )
		origins.append( < 5487.87, 11269, 2184.03 > ) // Assembly_Walls
		yaws.append( 92.6272 )
		// ReaperTown (sp 8, replaced Town_Climb_Entry)
		origins.append( < 9418.8, -2628.75, 11779.7 > )
		yaws.append( 1.01352 )
		origins.append( < 9183.89, -4062.35, 11904 > )
		yaws.append( 311.638 )
		origins.append( < 9865.76, -4165.71, 11904 > )
		yaws.append( 226.351 )
		origins.append( < 8772.74, -3539.91, 11776 > )
		yaws.append( 88.9854 )
		origins.append( < 10187.2, -3249.62, 11968 > )
		yaws.append( 1.04131 )
		origins.append( < 10172.6, -2676.35, 11968 > )
		yaws.append( 5.82006 )
		origins.append( < 9030.48, -2126.49, 11776 > )
		yaws.append( 0.513591 )
	}
	else if ( map == "sp_boomtown_end" )
	{
		origins.append( < -13984.9, -8330.78, -3269.97 > ) // Prowler Towers (sp 1)
		yaws.append( 182.796 )
		origins.append( < -7830.13, -9203.44, -1870.68 > ) // sp 2
		yaws.append( 180.54 )
	}
	else if ( map == "sp_hub_timeshift" )
	{
		origins.append( < -50.9391, -7212.8, 904.031 > ) // Lecture Halls (sp 0)
		yaws.append( 92.0741 )
		origins.append( < -367.585, -7548.69, 824.031 > ) // Lecture Halls (sp 0)
		yaws.append( 183.536 )
		origins.append( < -1325.01, -10641.1, 725.923 > ) // Overgrown Campus (sp 1)
		yaws.append( 357.983 )
		origins.append( < -1735.56, -6893.15, 428.031 > ) // Overgrown Campus / sp 2
		yaws.append( 206.228 )
		origins.append( < -2229.61, -5780.2, -503.947 > ) // sp 2
		yaws.append( 268.747 )
		origins.append( < -2302.19, -2034.16, -1353.79 > ) // sp 2
		yaws.append( 195.614 )
		origins.append( < -3645.64, -2963.13, -751.969 > ) // Security (sp 5)
		yaws.append( 358.388 )
	}
	else if ( map == "sp_timeshift_spoke02" )
	{
		origins.append( < 123.555, -3628.03, -471.969 > ) // Timeshift Device (sp 0)
		yaws.append( 1.22036 )
		origins.append( < 3199.39, -3607.95, -423.969 > ) // First Timeshift Fight (sp 2)
		yaws.append( 271.632 )
		origins.append( < 5929.68, -4083.43, -799.969 > ) // Elevator Fight (sp 3)
		yaws.append( 90.0813 )
		origins.append( < 5996.98, -3957.28, 11743 > ) // Human Research (sp 4, past)
		yaws.append( 269.38 )
		origins.append( < 6494.11, -3796.33, 283.885 > ) // Human Research (sp 4, present)
		yaws.append( 178.087 )
		origins.append( < 8993.83, -4700.57, -191.969 > ) // Sphere Room (sp 5, present)
		yaws.append( 180.604 )
		origins.append( < 10242, -3367.64, -111.969 > ) // Sphere Room (sp 5, present)
		yaws.append( 267.712 )
		origins.append( < 10370.8, -3662.42, 11408 > ) // Sphere Room (sp 5, past)
		yaws.append( 177.93 )
		origins.append( < 7325.39, -1566.98, -105.969 > ) // Campus Return (sp 7, present)
		yaws.append( 285.294 )
		origins.append( < 7325.72, -1567.18, 11414 > ) // Campus Return (sp 7, past)
		yaws.append( 285.168 )
	}
	if ( origins.len() == 0 && map != "sp_s2s" )
		return
	while ( GetPlayerArray().len() == 0 )
		wait 0.5
	if ( map == "sp_s2s" )
	{
		array<vector> localOrigins = [
			< 1732.21, -6330.19, -1695.97 >, // Malta Drone Room (sp 8)
			< 1627.43, -6332.82, 96.0313 >, // Malta Guns (sp 9)
			< 1360.9, -1984.14, -143.969 >, // Malta Guns (sp 9)
			< 715.267, 1354.24, -507.969 >, // Malta Hangar (sp 11)
			< -159.712, 3447.31, 560.031 > // Malta Breach (sp 12)
		]
		array<float> localYaws = [
			0.335983,
			90.3136,
			175.521,
			169.089,
			-84.1854
		]
		if ( localOrigins.len() == 0 )
			return
		entity mover = null
		for ( int attempt = 0; attempt < 40 && GetMapName() == "sp_s2s"; attempt++ )
		{
			mover = CampaignArmory_ShipMover()
			if ( IsValid( mover ) )
				break
			wait 0.5
		}
		if ( !IsValid( mover ) )
		{
			printt( "[CampaignArmory] sp_s2s mover unavailable; authored boxes skipped" )
			return
		}
		foreach ( int index, vector localOrigin in localOrigins )
		{
			vector worldOrigin = CampaignArmory_ShipWorldOrigin( mover, localOrigin )
			float worldYaw = localYaws[index] + mover.GetAngles().y
			entity crate = CampaignArmory_SpawnBox( worldOrigin, < 0.0, worldYaw, 0.0 > )
			printt( "[CampaignArmory] authored ship box", map, "local", localOrigin, "local_yaw", localYaws[index], "spawned", IsValid( crate ) )
		}
		return
	}
	foreach ( int index, vector origin in origins )
	{
		entity crate = CampaignArmory_SpawnBox( origin, < 0.0, yaws[index], 0.0 > )
		printt( "[CampaignArmory] authored box", map, origin, "yaw", yaws[index], "spawned", IsValid( crate ) )
	}
}

// 2026-12-12: on sp_s2s the Malta deck is a moving script_mover_lightweight. Parenting the box,
// open case, and emitter parts to it with maintainOffset=true keeps them locked to the ship.
entity function CampaignArmory_ShipMover()
{
	if ( GetMapName() != "sp_s2s" )
		return null
	return CampaignEnemyMultiplier_ArkMaltaMover()
}

vector function CampaignArmory_ShipWorldOrigin( entity mover, vector localOrigin )
{
	return mover.GetOrigin() + mover.GetRightVector() * localOrigin.x
		+ mover.GetForwardVector() * localOrigin.y + mover.GetUpVector() * localOrigin.z
}

// The matching closed/open large case pair is in these level packs only (vpk listing,
// 2026-11-17). There, opening swaps to the open case; elsewhere the ammo box plays an
// "open" sequence if the model has one (logged at spawn).
// Both case models ship with this mod (Deploy nativeAssetPaths, reviews/armory-shipped-case-models.json,
// CRC-checked), so every level gets the same opening case. 2026-11-18 Blood and Rust: the ammo-box
// fallback "spawned wrong angle and had no animation ... overfilled with ammo".
bool function CampaignArmory_HasCasePair()
{
	return true
}

entity function CampaignArmory_SpawnBox( vector origin, vector angles )
{
	asset model = CampaignArmory_HasCasePair() ? CAMPAIGN_ARMORY_CASE_CLOSED : CAMPAIGN_ARMORY_MODEL
	// Runtime 2026-11-17: both case models share their orientation; any turn applied to only one of
	// them read as a 90-degree swing on open (20429/20462, and again with two props). At the facing yaw
	// both show their end (20485); +90 showed the back (20444). So BOTH cases turn -90 together,
	// shown or hidden on open. The panel still uses the facing yaw.
	asset closedModel = model
	vector caseAngles = angles + ( CampaignArmory_HasCasePair() ? CAMPAIGN_ARMORY_CASE_TURN : < 0.0, 0.0, 0.0 > )
	entity crate = CreatePropScript( closedModel, origin, caseAngles, 6 )
	file.armoryBaseAngles[crate] <- angles
	entity mover = CampaignArmory_ShipMover()
	if ( IsValid( mover ) )
		crate.SetParent( mover, "", true, 0 )
	if ( CampaignArmory_HasCasePair() )
	{
		entity openCase = CreatePropScript( CAMPAIGN_ARMORY_CASE_OPEN, origin, caseAngles, 0 )
		if ( IsValid( mover ) )
			openCase.SetParent( mover, "", true, 0 )
		openCase.Hide()
		file.armoryOpenCases[crate] <- openCase
	}
	if ( IsValid( mover ) )
	{
		vector localOrigin = CampaignEnemyMultiplier_ArkShipRelative( mover, origin )
		float localYaw = angles.y - mover.GetAngles().y
		printt( "[CampaignArmoryShip] parented box", crate.GetEntIndex(), "map", GetMapName(), "sp", GetCurrentStartPointIndex(), "local_origin", localOrigin, "local_yaw", localYaw )
	}
	crate.SetScriptName( "campaign_armory_box" )
	CampaignArmory_SetUsable( crate, true )
	file.armoryBoxes.append( crate )
	array<string> candidates = [ "open", "close", "opening", "closing", "idle_open", "open_idle", "idle" ]
	string sequences = ""
	foreach ( string candidate in candidates )
		if ( crate.LookupSequence( candidate ) >= 0 )
			sequences += candidate + " "
	printt( "[CampaignArmory] box", crate.GetEntIndex(), "model", model, "case_pair", CampaignArmory_HasCasePair(), "sequences", sequences == "" ? "none" : sequences )
	thread CampaignArmory_BoxThink( crate )
	return crate
}

// 2026-12-06 armory: LB + D-pad Right removes an armory box when aimed at it (falling back
// to normal NPC removal otherwise). Cleans up open case, emitter props, and closes panel if open.
bool function CampaignArmory_RemoveAimedBox( entity player, vector eyeOrigin, vector targetOrigin, entity hitEnt )
{
	entity selectedCrate = null
	if ( IsValid( hitEnt ) )
	{
		foreach ( entity crate in file.armoryBoxes )
		{
			if ( !IsValid( crate ) )
				continue
			if ( crate == hitEnt )
			{
				selectedCrate = crate
				break
			}
			if ( crate in file.armoryOpenCases && file.armoryOpenCases[crate] == hitEnt )
			{
				selectedCrate = crate
				break
			}
			if ( crate in file.armoryEmitters )
			{
				foreach ( entity part in file.armoryEmitters[crate] )
				{
					if ( part == hitEnt )
					{
						selectedCrate = crate
						break
					}
				}
				if ( IsValid( selectedCrate ) )
					break
			}
		}
	}

	if ( !IsValid( selectedCrate ) )
	{
		float bestDistance = 56.0
		foreach ( entity crate in file.armoryBoxes )
		{
			if ( !IsValid( crate ) )
				continue
			vector center = crate.GetOrigin() + < 0.0, 0.0, 16.0 >
			float hitDist = Distance( center, targetOrigin )
			float rayDist = GetDistanceFromLineSegment( eyeOrigin, targetOrigin, center )
			float score = hitDist < rayDist ? hitDist : rayDist
			if ( score <= bestDistance )
			{
				selectedCrate = crate
				bestDistance = score
			}
		}
	}

	if ( !IsValid( selectedCrate ) )
		return false

	vector origin = selectedCrate.GetOrigin()
	float yaw = ( selectedCrate in file.armoryBaseAngles ) ? file.armoryBaseAngles[selectedCrate].y : selectedCrate.GetAngles().y
	entity parentMover = selectedCrate.GetParent()
	if ( IsValid( parentMover ) && GetMapName() == "sp_s2s" )
	{
		vector localOrigin = CampaignEnemyMultiplier_ArkShipRelative( parentMover, origin )
		float localYaw = CampaignArmory_FacingYaw( selectedCrate ) - parentMover.GetAngles().y
		printt( "[CampaignArmoryShip] removed box", selectedCrate.GetEntIndex(), "map", GetMapName(), "sp", GetCurrentStartPointIndex(), "local_origin", localOrigin, "local_yaw", localYaw )
	}
	if ( file.armoryCrate == selectedCrate )
		CampaignArmory_Close( "removed" )

	array<entity> remaining = []
	foreach ( entity crate in file.armoryBoxes )
	{
		if ( IsValid( crate ) && crate != selectedCrate )
			remaining.append( crate )
	}
	file.armoryBoxes = remaining

	if ( selectedCrate in file.armoryOpenCases )
	{
		entity openCase = file.armoryOpenCases[selectedCrate]
		delete file.armoryOpenCases[selectedCrate]
		if ( IsValid( openCase ) )
			openCase.Destroy()
	}
	if ( selectedCrate in file.armoryEmitters )
	{
		array<entity> parts = file.armoryEmitters[selectedCrate]
		delete file.armoryEmitters[selectedCrate]
		foreach ( entity part in parts )
		{
			if ( IsValid( part ) )
				part.Destroy()
		}
	}
	if ( selectedCrate in file.armoryBaseAngles )
		delete file.armoryBaseAngles[selectedCrate]

	CampaignArmory_SetUsable( selectedCrate, false )
	selectedCrate.Destroy()
	printt( "[CampaignArmoryRemove] removed map", GetMapName(), "sp", GetCurrentStartPointIndex(), "origin", origin, "yaw", yaw, "player", player.GetOrigin() )
	SendHudMessage( player, "Armory box removed", 0.42, 0.30, 255, 160, 100, 255, 0.05, 2.0, 0.2 )
	return true
}

// Ring centred on the case; the bulb (a ceiling can light) is flipped so its lens faces up. Both
// non-solid. Precache once at level init, never reload materials mid-open.
array<entity> function CampaignArmory_SpawnEmitter( entity crate )
{
	array<entity> parts = []
	if ( !file.armoryEmittersReady )
		return parts
	vector origin = crate.GetOrigin()
	vector caseAngles = crate.GetAngles()
	EnableExternalSpawnMode()
	try
	{
		entity ring = CreatePropDynamic( CAMPAIGN_ARMORY_EMITTER_RING, origin + < 0.0, 0.0, CAMPAIGN_ARMORY_EMITTER_INSERT_Z >, caseAngles, 0 )
		parts.append( ring )
		entity bulb = CreatePropDynamic( CAMPAIGN_ARMORY_EMITTER_BULB, origin + < 0.0, 0.0, CAMPAIGN_ARMORY_EMITTER_INSERT_Z + CAMPAIGN_ARMORY_EMITTER_BULB_LIFT >, caseAngles + < 180.0, 0.0, 0.0 >, 0 )
		parts.append( bulb )
		entity parentMover = crate.GetParent()
		if ( IsValid( parentMover ) )
		{
			vector up = AnglesToUp( caseAngles )
			ring.SetOrigin( origin + up * CAMPAIGN_ARMORY_EMITTER_INSERT_Z )
			bulb.SetOrigin( origin + up * ( CAMPAIGN_ARMORY_EMITTER_INSERT_Z + CAMPAIGN_ARMORY_EMITTER_BULB_LIFT ) )
			bulb.SetAngles( AnglesCompose( caseAngles, < 180.0, 0.0, 0.0 > ) )
			ring.SetParent( parentMover, "", true, 0 )
			bulb.SetParent( parentMover, "", true, 0 )
		}
	}
	catch ( emitterError )
	{
		printt( "[CampaignArmory] emitter unavailable", emitterError )
	}
	DisableExternalSpawnMode()
	if ( parts.len() != 2 || !IsValid( parts[0] ) || !IsValid( parts[1] ) )
	{
		foreach ( entity part in parts )
			if ( IsValid( part ) ) part.Destroy()
		parts.clear()
	}
	return parts
}

// The use prompt only exists while the box is closed.
void function CampaignArmory_SetUsable( entity crate, bool usable )
{
	if ( !usable )
	{
		crate.UnsetUsable()
		return
	}
	crate.SetUsable()
	crate.SetUsableByGroup( "pilot" )
	crate.SetUsePrompts( "Hold %use% to open the armory", "Press %use% to open the armory" )
}

void function CampaignArmory_SetCrateOpen( entity crate, bool open )
{
	if ( crate in file.armoryOpenCases )
	{
		entity openCase = file.armoryOpenCases[crate]
		if ( open )
		{
			crate.Hide()
			if ( IsValid( openCase ) )
				openCase.Show()
		}
		else
		{
			if ( IsValid( openCase ) )
				openCase.Hide()
			crate.Show()
		}
		if ( open && !( crate in file.armoryEmitters ) )
			file.armoryEmitters[crate] <- CampaignArmory_SpawnEmitter( crate )
		if ( crate in file.armoryEmitters )
		{
			foreach ( entity part in file.armoryEmitters[crate] )
			{
				if ( !IsValid( part ) )
					continue
				if ( open )
					part.Show()
				else
					part.Hide()
			}
		}
		return
	}
	string sequence = open ? "open" : "close"
	if ( crate.LookupSequence( sequence ) >= 0 )
		crate.Anim_Play( sequence )
}

void function CampaignArmory_BoxThink( entity crate )
{
	crate.EndSignal( "OnDestroy" )
	while ( true )
	{
		table result = crate.WaitSignal( "OnPlayerUse" )
		entity player = expect entity( result.player )
		if ( IsValid( player ) && player.IsPlayer() && IsAlive( player ) && !player.IsTitan() && !IsValid( file.armoryCrate ) )
			CampaignArmory_Open( player, crate )
		wait 1.0 // debounce, as the native loadout crate does
	}
}

void function CampaignArmory_Open( entity player, entity crate )
{
	CampaignArmory_Refill( player )
	file.armoryCrate = crate
	file.armoryGeneration++
	file.armorySecondary = false
	file.armoryIndex = 0 // 2026-12-06: G2A5 is index 0 and always the first gun shown on open
	file.armoryStage = 0
	file.armoryRow = 0
	file.armoryPicks = [ 0, 0, 0 ]
	file.armoryPlayer = player
	file.armoryLastInput = Time()
	// 2026-11-18: "we can not freeze player movement but do stop x from jumping". Movement and
	// looking stay free; only the jump that X (A) would trigger is cancelled while the box is open.
	CampaignArmory_HookJump( player )
	CampaignArmory_SetUsable( crate, false )
	CampaignArmory_SetCrateOpen( crate, true )
	EmitSoundOnEntity( crate, "Coop_AmmoBox_Open" )
	CampaignArmory_NormalizeIndex()
	thread CampaignArmory_Session( player, crate, file.armoryGeneration )
	CampaignArmory_SendState( player )
	printt( "[CampaignArmory] opened", crate.GetEntIndex(), crate.GetOrigin() )
}

void function CampaignArmory_Session( entity player, entity crate, int generation )
{
	crate.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	OnThreadEnd(
		function() : ( generation )
		{
			if ( file.armoryGeneration == generation )
				CampaignArmory_Close( "ended" )
		}
	)
	while ( file.armoryGeneration == generation )
	{
		if ( !IsAlive( player ) || player.IsTitan() || Distance( player.GetOrigin(), crate.GetOrigin() ) > 300.0 )
			break
		// Safety: never leave the Pilot frozen if box input stops arriving.
		if ( Time() - file.armoryLastInput > 30.0 )
			break
		wait 0.1
	}
}

void function CampaignArmory_Close( string why )
{
	entity crate = file.armoryCrate
	entity user = file.armoryPlayer
	file.armoryCrate = null
	file.armoryPlayer = null
	file.armoryGeneration++
	file.armoryStage = 0
	file.armoryJumpBlockUntil = Time() + 0.5 // the X press that equips and closes must not jump either
	if ( IsValid( crate ) )
	{
		EmitSoundOnEntity( crate, "Coop_AmmoBox_Close" )
		CampaignArmory_SetCrateOpen( crate, false )
		CampaignArmory_SetUsable( crate, true )
	}
	foreach ( entity player in GetPlayerArray() )
		Remote_CallFunction_NonReplay( player, "ServerCallback_CampaignArmoryOpen", -1, 0, 0, 0, 0 )
	printt( "[CampaignArmory] closed", why )
}

// "x should not cause a jump action on exit" / "do stop x from jumping": X (A) is also jump. While a
// box is open (and for half a second after it closes) a jump is cancelled at once: no upward
// velocity and no double jump. Hooked once per Pilot; the callback checks the box state.
void function CampaignArmory_HookJump( entity player )
{
	if ( player in file.armoryJumpHooked )
		return
	file.armoryJumpHooked[player] <- true
	AddPlayerMovementEventCallback( player, ePlayerMovementEvents.JUMP, CampaignArmory_OnJump )
	AddPlayerMovementEventCallback( player, ePlayerMovementEvents.DOUBLE_JUMP, CampaignArmory_OnJump )
}

void function CampaignArmory_OnJump( entity player )
{
	bool open = IsValid( file.armoryCrate ) && file.armoryPlayer == player
	if ( !open && Time() > file.armoryJumpBlockUntil )
		return
	vector velocity = player.GetVelocity()
	if ( velocity.z > 0.0 )
		player.SetVelocity( < velocity.x, velocity.y, 0.0 > )
	player.ConsumeDoubleJump()
}

float function CampaignArmory_FacingYaw( entity crate )
{
	if ( IsValid( crate.GetParent() ) )
		return crate.GetAngles().y - CAMPAIGN_ARMORY_CASE_TURN.y
	if ( crate in file.armoryBaseAngles )
		return file.armoryBaseAngles[crate].y
	return crate.GetAngles().y - CAMPAIGN_ARMORY_CASE_TURN.y
}

void function CampaignArmory_SendState( entity player )
{
	if ( IsValid( file.armoryCrate ) )
	{
		// Send the facing yaw: the client may not have the open model's angles yet when this
		// arrives, and the closed angles are turned 90 (runtime 2026-11-17: the panel built edge-on).
		int yaw = ( int( CampaignArmory_FacingYaw( file.armoryCrate ) ) % 360 + 360 ) % 360
		// The closed case's top (32 in): since 2026-11-18 the open model's lid stands up at the back
		// (about 98 degrees), so its height no longer says where the case body ends.
		int caseTop = int( file.armoryCrate.GetBoundingMaxs().z )
		// One packed int keeps the registered five-argument call: bit 0 secondary, bit 1 attachment
		// stage, bits 2-3 row, then 4 bits each for the optic and the two mod picks.
		int state = ( file.armorySecondary ? 1 : 0 ) | ( file.armoryStage << 1 ) | ( file.armoryRow << 2 )
			| ( file.armoryPicks[0] << 4 ) | ( file.armoryPicks[1] << 8 ) | ( file.armoryPicks[2] << 12 )
		Remote_CallFunction_NonReplay( player, "ServerCallback_CampaignArmoryOpen", file.armoryCrate.GetEncodedEHandle(), state, file.armoryIndex, yaw, caseTop )
	}
}

// Start each carousel on the weapon the Pilot already carries, when it is offered.
int function CampaignArmory_CarriedIndex( entity player, bool secondary )
{
	array<string> options = CampaignArmory_Weapons( secondary )
	foreach ( entity owned in player.GetMainWeapons() )
	{
		if ( !IsValid( owned ) )
			continue
		foreach ( int index, string option in options )
			if ( option == owned.GetWeaponClassName() )
				return index
	}
	return 0
}

// The hologram panel (weapon icons, names, controls) is drawn client-side, attached to the
// open case and squared to its angle ("attatch to crate open so its large and not angled based
// on player but correct to box angle"); the server only owns the selection.
void function CampaignArmory_NormalizeIndex()
{
	int count = CampaignArmory_Weapons( file.armorySecondary ).len()
	if ( count > 0 )
		file.armoryIndex = ( file.armoryIndex % count + count ) % count
}

// Opening a box refills both carried weapons (clip and reserve).
void function CampaignArmory_Refill( entity player )
{
	foreach ( entity weapon in player.GetMainWeapons() )
	{
		if ( !IsValid( weapon ) )
			continue
		weapon.SetWeaponPrimaryClipCount( weapon.GetWeaponPrimaryClipCountMax() )
		weapon.SetWeaponPrimaryAmmoCount( weapon.GetWeaponSettingInt( eWeaponVar.ammo_stockpile_max ) )
	}
}

// ----- Attachments (user, 2026-11-17: "once weapon is selected another display of attachments,
// needs to be intuitive like gun carousel but allow attachment combos") -----
// After X picks a weapon the panel shows three rows: OPTIC, MOD, MOD. Up/Down picks the row,
// Left/Right cycles it, X equips the weapon with that combination and closes the box, O goes
// back to the weapon carousel. Only mods in each weapon's own definition (scripts/weapons
// Mods block, checked by tests/Test-CampaignArmory.cjs) are offered; sights are view-model
// bodygroups with their screens built into the view model, so no extra assets are needed.
// KEEP IN SYNC with the client copies in cl_campaign_enemy_aftermath.nut.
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

// Row 0 (optic) needs a sight besides iron sights; rows 1 and 2 need one and two mods.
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

// Next supported pick for a row, skipping the other mod row's choice (no doubled mods).
int function CampaignArmory_StepPick( string weapon, int row, array<int> picks, int step )
{
	array<string> catalog = CampaignArmory_ModCatalog()
	if ( row == 0 )
		catalog = CampaignArmory_OpticCatalog()
	int count = catalog.len()
	int pick = picks[row]
	for ( int tries = 0; tries < count; tries++ )
	{
		pick = ( pick + step + count ) % count
		if ( row == 0 && pick == 0 )
			return 0 // iron sights (no optic mod)
		if ( !CampaignArmory_Supports( weapon, catalog[pick] ) )
			continue
		if ( row > 0 && pick != 0 && pick == picks[3 - row] )
			continue
		return pick
	}
	return picks[row]
}

int function CampaignArmory_StepRow( string weapon, int row, int step )
{
	for ( int tries = 0; tries < 3; tries++ )
	{
		row = ( row + step + 3 ) % 3
		if ( CampaignArmory_RowAvailable( weapon, row ) )
			return row
	}
	return row
}

int function CampaignArmory_IndexOf( array<string> list, string value )
{
	foreach ( int index, string entry in list )
		if ( entry == value )
			return index
	return -1
}

// Start the attachment rows from what the carried copy of this weapon already has.
array<int> function CampaignArmory_CarriedPicks( entity player, string weapon )
{
	array<int> picks = [ 0, 0, 0 ]
	foreach ( entity owned in player.GetMainWeapons() )
	{
		if ( !IsValid( owned ) || owned.GetWeaponClassName() != weapon )
			continue
		foreach ( string mod in owned.GetMods() )
		{
			int optic = CampaignArmory_IndexOf( CampaignArmory_OpticCatalog(), mod )
			int extra = CampaignArmory_IndexOf( CampaignArmory_ModCatalog(), mod )
			if ( optic > 0 && CampaignArmory_Supports( weapon, mod ) )
				picks[0] = optic
			else if ( extra > 0 && CampaignArmory_Supports( weapon, mod ) )
			{
				if ( picks[1] == 0 )
					picks[1] = extra
				else if ( picks[2] == 0 )
					picks[2] = extra
			}
		}
	}
	return picks
}

array<string> function CampaignArmory_PickedMods( string weapon, array<int> picks )
{
	array<string> mods = []
	if ( picks[0] > 0 )
		mods.append( CampaignArmory_OpticCatalog()[picks[0]] )
	for ( int row = 1; row <= 2; row++ )
		if ( picks[row] > 0 )
			mods.append( CampaignArmory_ModCatalog()[picks[row]] )
	array<string> supported = []
	foreach ( string mod in mods )
		if ( CampaignArmory_Supports( weapon, mod ) && !supported.contains( mod ) )
			supported.append( mod )
	return supported
}

// CLIENT -> SERVER while a box is open: "campaign_armory_cmd <prev|next|up|down|take|close>".
// Weapons: Left/Right browse, Up/Down switch primaries and secondaries, X picks the weapon,
// O closes. Attachments: Up/Down row, Left/Right option, X equips and closes, O back to weapons.
bool function CampaignArmory_Command( entity player, array<string> args )
{
	printt( "[CampaignArmory] cmd", args.len() > 0 ? args[0] : "", "open", IsValid( file.armoryCrate ), "stage", file.armoryStage )
	if ( !IsValid( player ) || !IsValid( file.armoryCrate ) || args.len() < 1 )
		return true
	string action = args[0]
	file.armoryLastInput = Time()
	array<string> options = CampaignArmory_Weapons( file.armorySecondary )
	string weapon = options.len() > 0 ? options[( file.armoryIndex % options.len() + options.len() ) % options.len()] : ""
	if ( file.armoryStage == 1 )
	{
		if ( action == "close" )
			file.armoryStage = 0
		else if ( action == "up" || action == "down" )
			file.armoryRow = CampaignArmory_StepRow( weapon, file.armoryRow, action == "up" ? -1 : 1 )
		else if ( action == "prev" || action == "next" )
			file.armoryPicks[file.armoryRow] = CampaignArmory_StepPick( weapon, file.armoryRow, file.armoryPicks, action == "prev" ? -1 : 1 )
		else if ( action == "take" )
		{
			CampaignArmory_Equip( player, file.armorySecondary, file.armoryIndex, CampaignArmory_PickedMods( weapon, file.armoryPicks ) )
			CampaignArmory_AfterTake( player )
			return true
		}
		else
			return true
		CampaignArmory_SendState( player )
		return true
	}
	if ( action == "close" )
	{
		CampaignArmory_Close( "player" )
		return true
	}
	if ( action == "prev" )
		file.armoryIndex--
	else if ( action == "next" )
		file.armoryIndex++
	else if ( action == "down" || action == "up" || action == "toggle" )
	{
		file.armorySecondary = !file.armorySecondary
		file.armoryIndex = CampaignArmory_CarriedIndex( player, file.armorySecondary )
	}
	else if ( action == "take" )
	{
		if ( weapon == "" )
			return true
		if ( !CampaignArmory_RowAvailable( weapon, 0 ) && !CampaignArmory_RowAvailable( weapon, 1 ) )
		{
			CampaignArmory_Equip( player, file.armorySecondary, file.armoryIndex, [] )
			CampaignArmory_AfterTake( player )
			return true
		}
		file.armoryStage = 1
		file.armoryPicks = CampaignArmory_CarriedPicks( player, weapon )
		file.armoryRow = CampaignArmory_RowAvailable( weapon, 0 ) ? 0 : 1
	}
	else
		return true
	CampaignArmory_NormalizeIndex()
	CampaignArmory_SendState( player )
	return true
}

// 2026-11-18: "when main weapon is grabbed it moves to secondary selection instead of closing box".
// Taking a primary opens the secondary carousel; taking a secondary closes the box.
void function CampaignArmory_AfterTake( entity player )
{
	if ( file.armorySecondary )
	{
		CampaignArmory_Close( "taken" )
		return
	}
	file.armorySecondary = true
	file.armoryStage = 0
	file.armoryRow = 0
	file.armoryIndex = CampaignArmory_CarriedIndex( player, true )
	CampaignArmory_NormalizeIndex()
	CampaignArmory_SendState( player )
}

// ----- Wingman Elite level carry-over (2026-11-18, user: "cant we add the wingman code to the game so it
// acts like native"; "Yes, build it") -----
// Level changes store each main weapon as an engine weapon ID (a fixed 118-entry table, probed live)
// plus its mod bitfield. The Wingman Elite has no ID (-1), so the next level gave its default weapon
// instead. Armory Wingman Elites always carry the inert mod below, so their stored bitfield is never 0;
// at level start a slot with ID -1 and a non-zero bitfield can only be the Wingman Elite, and the level's
// default weapon in that slot is swapped for it with the same attachments.
const string CAMPAIGN_ARMORY_ELITE_MARKER = "tactical_cdr_on_kill" // no tactical ability to recharge in the campaign

void function CampaignArmory_RestoreEliteFromTransition( entity player )
{
	if ( file.armoryEliteRestored || !IsValid( player ) || player.IsTitan() )
		return
	file.armoryEliteRestored = true // once per level load; deaths reload saves, which keep their own weapons
	LevelTransitionStruct ornull transOrNull = GetLevelTransitionStruct()
	if ( transOrNull == null )
		return
	LevelTransitionStruct trans = expect LevelTransitionStruct( transOrNull )
	for ( int slot = 0; slot < trans.pilot_mainWeapons.len() && slot < 2; slot++ )
	{
		if ( trans.pilot_mainWeapons[slot] != -1 || trans.pilot_weaponMods[slot] == null )
			continue
		int storedMods = expect int( trans.pilot_weaponMods[slot] ) // the struct field is "int ornull"
		if ( storedMods == 0 )
			continue
		array<entity> weapons = player.GetMainWeapons()
		string replaced = ""
		if ( slot < weapons.len() && IsValid( weapons[slot] ) )
		{
			replaced = weapons[slot].GetWeaponClassName()
			if ( replaced == "mp_weapon_wingman_n" )
				continue
			player.TakeWeaponNow( replaced )
		}
		entity elite = null
		try
		{
			elite = player.GiveWeapon( "mp_weapon_wingman_n" )
			elite.SetModBitField( storedMods )
		}
		catch ( eliteError )
		{
			printt( "[CampaignArmory] elite carry-over failed", eliteError )
			if ( replaced != "" && !IsValid( elite ) )
			{
				try { player.GiveWeapon( replaced ) } catch ( restoreError ) {}
			}
			continue
		}
		printt( "[CampaignArmory] elite carried over: slot", slot, "bitfield", storedMods, "replaced level default", replaced )
	}
}

bool function CampaignArmory_SameMods( array<string> a, array<string> b )
{
	if ( a.len() != b.len() )
		return false
	foreach ( string mod in a )
		if ( !b.contains( mod ) )
			return false
	return true
}

void function CampaignArmory_Equip( entity player, bool secondary, int index, array<string> mods )
{
	if ( !IsAlive( player ) || player.IsTitan() || player.IsWeaponDisabled() )
	{
		printt( "[CampaignArmory] equip skipped (weapons unavailable)" )
		return
	}
	array<string> options = CampaignArmory_Weapons( secondary )
	if ( index < 0 || index >= options.len() )
		return
	string target = options[index]
	if ( target == "mp_weapon_wingman_n" && !mods.contains( CAMPAIGN_ARMORY_ELITE_MARKER ) )
		mods.append( CAMPAIGN_ARMORY_ELITE_MARKER ) // see CampaignArmory_RestoreEliteFromTransition
	array<entity> carried = player.GetMainWeapons()
	// Already carried: keep it when the attachments match, otherwise replace that copy.
	entity previous = null
	foreach ( entity owned in carried )
		if ( IsValid( owned ) && owned.GetWeaponClassName() == target )
			previous = owned
	if ( IsValid( previous ) && CampaignArmory_SameMods( previous.GetMods(), mods ) )
	{
		player.SetActiveWeaponByName( target )
		EmitSoundOnEntityOnlyToPlayer( player, player, "UI_HoloTutorial_AnalyzingFinish" )
		printt( "[CampaignArmory] kept", target, "mods", mods.len() )
		return
	}
	// Otherwise replace the carried weapon of the same kind (pistol for a secondary pick, long
	// gun for a primary pick); GetMainWeapons order changes after a swap, so never trust the index alone.
	array<string> pistolClasses = [ "mp_weapon_semipistol", "mp_weapon_autopistol", "mp_weapon_wingman", "mp_weapon_wingman_n", "mp_weapon_shotgun_pistol" ]
	foreach ( entity owned in carried )
		if ( IsValid( owned ) && !IsValid( previous ) && pistolClasses.contains( owned.GetWeaponClassName() ) == secondary )
			previous = owned
	if ( !IsValid( previous ) && carried.len() >= 2 )
		previous = carried[secondary ? 1 : 0]
	string previousClass = ""
	array<string> previousMods = []
	if ( IsValid( previous ) )
	{
		previousClass = previous.GetWeaponClassName()
		previousMods = previous.GetMods()
	}
	if ( previousClass != "" )
		player.TakeWeaponNow( previousClass )
	entity granted = null
	try
	{
		player.GiveWeapon( target, mods )
	}
	catch ( grantError )
	{
		printt( "[CampaignArmory] grant with mods failed", target, grantError )
		// A rejected mod combination must not cost the weapon: grant it plain.
		try { player.GiveWeapon( target ) } catch ( plainError ) { printt( "[CampaignArmory] grant failed", target, plainError ) }
	}
	foreach ( entity owned in player.GetMainWeapons() )
		if ( IsValid( owned ) && owned.GetWeaponClassName() == target )
			granted = owned
	if ( !IsValid( granted ) )
	{
		// Same safety as the pistol cycle: never leave the Pilot without the old weapon.
		if ( previousClass != "" )
		{
			try { player.GiveWeapon( previousClass, previousMods ) } catch ( restoreError ) {}
		}
		printt( "[CampaignArmory] equip failed; restored", previousClass )
		return
	}
	granted.SetWeaponPrimaryClipCount( granted.GetWeaponPrimaryClipCountMax() )
	granted.SetWeaponPrimaryAmmoCount( granted.GetWeaponSettingInt( eWeaponVar.ammo_stockpile_max ) )
	player.SetActiveWeaponByName( target )
	EmitSoundOnEntityOnlyToPlayer( player, player, "UI_HoloTutorial_AnalyzingFinish" )
	string modList = ""
	foreach ( string mod in granted.GetMods() )
		modList += mod + " "
	printt( "[CampaignArmory] equipped", target, secondary ? "secondary" : "primary", "replaced", previousClass, "mods", modList )
}

void function CampaignEnemyMultiplier_PrepareAbyssDroneAssets()
{
	if ( GetMapName() != "sp_boomtown" && GetMapName() != "sp_timeshift_spoke02"
		&& GetMapName() != "sp_boomtown_end" && GetMapName() != "sp_hub_timeshift" )
		return
	file.abyssDroneReady = false
	try
	{
		// This chapter has the native beam callback, but no beam weapon entry
		// in its autoprecache list. Carry its unchanged native definition and
		// impact table, then register it before any authored NPC is dispatched.
		PrecacheWeapon( "mp_weapon_dronebeam" )
		PrecacheParticleSystem( $"P_wpn_defender_charge_FP" )
		PrecacheParticleSystem( $"P_wpn_defender_charge" )
		PrecacheParticleSystem( $"defender_charge_CH_dlight" )
		int clipSize = expect int( GetWeaponInfoFileKeyField_GlobalNotNull( "mp_weapon_dronebeam", "ammo_clip_size" ) )
		file.abyssDroneReady = clipSize > 0
	}
	catch ( error )
	{
		printt( "[CampaignAbyssNotes] beam setup unavailable; drones disabled:", error )
	}
	printt( "[CampaignAbyssNotes] beam weapon ready =", file.abyssDroneReady )
}

void function CampaignEnemyMultiplier_Abyss2PipeDrones()
{
	const string phase = "abyss2_start"
	if ( !file.abyssDroneReady )
		return
	// Note 12514 was made from the pipe facing the next segment. The previous
	// platform is near < -6900, 8800, 7424>; crossing y=7900 arms this one batch.
	// Keep three total drones, spread along the pipe, not a second group of three.
	array<vector> origins = [ < -7764.75, 6300, 7510>, < -7413.55, 5200, 7580>, < -7745.99, 4021.29, 7540> ]
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) && !players[0].IsTitan()
			&& !players[0].IsWeaponDisabled() && !false )
		{
			vector playerOrigin = players[0].GetOrigin()
			if ( playerOrigin.y <= 7900 && playerOrigin.y >= 6000 && playerOrigin.x >= -8500 && playerOrigin.x <= -6900
				&& playerOrigin.z >= 7000 && playerOrigin.z <= 7650 )
				break
		}
		wait 0.25
	}
	float deadline = Time() + 90.0
	int next = 0
	while ( next < origins.len() && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		vector playerOrigin = player.GetOrigin()
		if ( player.IsTitan() || playerOrigin.y < 2900 || playerOrigin.z < 6800 )
			return
		if ( false || player.IsWeaponDisabled()
			|| DistanceSqr( playerOrigin, origins[next] ) > 4000000.0
			|| CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 10 )
		{
			wait 0.40
			continue
		}
		TraceResults clearance = TraceHull( origins[next], origins[next] + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>,
			null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( !clearance.startSolid && clearance.fraction == 1.0 )
			CampaignEnemyMultiplier_SpawnTraversalDrone( origins[next], phase )
		else
			printt( "[CampaignAbyssNotes] blocked pipe drone seat", origins[next] )
		next++
		wait 0.75
	}
}

void function CampaignEnemyMultiplier_Abyss2StartController()
{
	const string phase = "abyss2_start"
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -6900, 8800, 7424>, 1350.0,
		[ < -7085.81, 8560.83, 7424.03>, < -6871.6, 8711.81, 7420.03> ],
		[ "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok" ], 10, 96.0, true )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_start_01", < -6900, 8800, 7424>, 1350.0,
		[ < -6605.78, 9183.39, 7424.03>, < -7031.81, 8614.18, 7428.03>, < -7209.08, 8477.53, 7424.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok" ], 10 )
	thread CampaignEnemyMultiplier_Abyss2PipeDrones()
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -7765, 4168, 7057>, 1350.0,
		[ < -7765.33, 4167.6, 7057.33> ], [ "npc_soldier" ], [ "mp_weapon_rspn101" ], 10, 96.0, true )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -12800, 5200, 6620>, 1500.0,
		[ < -12750, 5076.95, 6619.54>, < -12727.2, 5401.34, 6622.65> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ], 10, 112.0, true )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -13550, 6000, 5936>, 1150.0,
		[ < -13628.8, 5968.64, 5936.03> ], [ "npc_soldier" ], [ "mp_weapon_hemlok" ], 10, 96.0, true )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -14650, 6300, 5952>, 1550.0,
		[ < -14622.6, 6523.99, 5952.03>, < -14766.2, 6362.88, 5952.03>, < -14740.1, 6113.75, 5952.03> ],
		[ "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], 10, 112.0, true )
}

void function CampaignEnemyMultiplier_Abyss2AssemblyStartController()
{
	const string phase = "abyss2_assembly_start"
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -14608, 8424, 3040>, 1350.0,
		[ < -14608, 8424, 3040.03> ], [ "npc_soldier" ], [ "mp_weapon_rspn101" ], 10, 96.0, true )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -12850, 5350, 3049>, 1250.0,
		[ < -12813.7, 5341.03, 3049.23>, < -12810.2, 5637.94, 3048.92> ],
		[ "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ], 10, 96.0, true )
}

void function CampaignEnemyMultiplier_Abyss2AssemblyDirtController()
{
	const string phase = "abyss2_dirt"
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_dirt_01", < -11000, 5900, 2048>, 1450.0,
		[ < -11044.8, 5996.36, 2048.03>, < -10965, 5923.17, 2048.03>, < -10878.6, 5662.45, 2048.03>, < -10358.9, 5642.78, 2145.07> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 10, 0.75, 1.15 )
	// Captures 5015/5018 are stable upper catwalks. Fixed shooters here retain
	// the encounter's size while the mobile pool is released more gradually.
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -10750, 6650, 2776>, 1300.0,
		[ < -10751.7, 6570.05, 2776.03>, < -10753.2, 6733.61, 2776.03> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ], 12, 112.0 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_dirt_02", < -9800, 6200, 2184>, 1450.0,
		[ < -9855.27, 5664.56, 2184.03>, < -9862.74, 6235.43, 2184.03>, < -9695.58, 7274.89, 2184.03>, < -9239.29, 7053.47, 2184.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], 10, 0.75, 1.15 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_dirt_03", < -9200, 7200, 2280>, 1350.0,
		[ < -9121.37, 7445.25, 2184.03>, < -10501.5, 6890.22, 2184.03>, < -9445.92, 7145.57, 2184.03>, < -9164.93, 7180.17, 2336.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 10, 0.80, 1.20 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_dirt_04", < -8900, 6200, 2336>, 1400.0,
		[ < -9145.4, 7318.77, 2336.03>, < -8812.72, 6295.81, 2336.03>, < -8955.23, 5973.89, 2336.03>, < -9016.64, 6055.22, 2336.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], 10, 0.80, 1.20 )
	// The remove/death cluster around x=-3700 is intentionally thinned. These
	// two arrive from opposite sides instead of rebuilding the seven-NPC pile.
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_dirt_05", < -3500, 5950, 2184>, 1300.0,
		[ < -4014.12, 5972.34, 2184.03>, < -2708.61, 5888.85, 2184.03> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ], 8, 1.00, 1.35 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_dirt_06", < -2000, 6000, 2184>, 1300.0,
		[ < -2102.48, 5949.63, 2184.03>, < -2572.8, 6135.62, 2184.03>, < -931.144, 6002.19, 2184.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ] )
}

void function CampaignEnemyMultiplier_Abyss2AssemblyWallrunController()
{
	const string phase = "abyss2_wallrun"
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_wallrun_01", < -1100, 6600, 2304>, 1200.0,
		[ < -1025.15, 6906.19, 2304.03>, < -1229.83, 6184.17, 2304.03> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_wallrun_02", < -1600, 11300, 2184>, 1400.0,
		[ < -1691.13, 11213.2, 2184.03>, < -1629.84, 11470.4, 2184.03>, < -1286.46, 11355.3, 2184.03> ],
		[ "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ] )
}

void function CampaignEnemyMultiplier_Abyss2AssemblyFurnitureController()
{
	const string phase = "abyss2_furniture"
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_furniture_01", < -1750, 11800, 2184>, 1300.0,
		[ < -1475.52, 11758.7, 2184.03>, < -1776.91, 11448.6, 2184.03>, < -2078, 12061.1, 2184.03>, < -1962.42, 12062.7, 2184.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 8, 0.85, 1.20 )
}

void function CampaignEnemyMultiplier_Abyss2AssemblyWallsController()
{
	const string phase = "abyss2_walls"
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_01", <4268, 12563, 2176>, 1350.0,
		[ <4267.7, 12563, 2176.03>, <5359.96, 11054.4, 2304.03>, <5332.12, 11169.2, 2304.03>, <5575.33, 11275.5, 2184.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_02", <7150, 6900, 2156>, 1450.0,
		[ <7247.17, 6798.51, 2156.03>, <7059.05, 6747.23, 2156.03>, <7072.34, 7005.43, 2156.03>, <7391.42, 6793.17, 2156.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], 10, 0.80, 1.20 )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, <7150, 6900, 2250>, 1450.0,
		[ <6935.53, 6905.33, 2156.03>, <7379.45, 6887.09, 2252.03> ],
		[ "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok" ], 10, 96.0, true )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_03", <7600, 6600, 2304>, 1250.0,
		[ <7730.01, 6623.31, 2304.03>, <7329.29, 6582.15, 2304.03> ],
		[ "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_04", <8100, 4800, 2816>, 1350.0,
		[ <8441.38, 4713.7, 2816.03>, <7955.22, 4680.32, 2816.03>, <7006.31, 4841.26, 2816.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_05", <7000, 700, 2250>, 1450.0,
		[ <6837.7, 800.487, 2304.03>, <6872.44, 474.038, 2304.03>, <7933.16, 847.968, 2176.03>, <7778.56, 257.764, 2184.03>, <8432.83, 230.059, 2176.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ], 12, 0.85, 1.25 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_06", <6900, -900, 2184>, 1350.0,
		[ <7134.54, -1106.78, 2184.03>, <6464.63, -956.772, 2184.03> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ], 8, 1.00, 1.35 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_walls_07", <7200, -2900, 2184>, 1300.0,
		[ <7317.52, -2819.02, 2184.03>, <6983.55, -3091.07, 2184.03> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ] )
}

void function CampaignEnemyMultiplier_Abyss2TownClimbController()
{
	// Intentionally vanilla: the sideways town is a demanding traversal puzzle,
	// and the playtest confirmed that extra fire here harms navigation more than
	// it helps pacing.
	printt( "[CampaignEnemyMultiplier] Town Climb kept vanilla by playtest policy" )
}

void function CampaignEnemyMultiplier_Abyss2ReaperTownController()
{
	const string phase = "abyss2_reapertown"
	// Capture 4061 is the stable post-climb ledge before the assembled arena.
	// It supplies one short contact without touching the moving Town Climb pieces.
	thread CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, < -10305, -3420, 6948>, 1100.0,
		[ < -10305.3, -3420.63, 6948.03> ], [ "npc_soldier" ], [ "mp_weapon_rspn101" ], 8, 96.0, true )

	// reapertown_stop is the vanilla proof that the four terrain sections have
	// completed their motion. The dialogue flag is later still: friendly militia
	// are deployed, cover/nav links are live, and the hostile scenario has begun.
	FlagWait( "reapertown_stop" )
	FlagWait( "reapertown_grunts_done_chatting_intro" )
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return

	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_reapertown_01", <10000, -2600, 11800>, 2600.0,
		[ <10291.1, -2480.56, 11830.4>, <9740.32, -2812.72, 11792.8>, <10585.3, -2487.78, 11872>, <10906.5, -2692.6, 11966> ],
		[ "npc_spectre", "npc_spectre", "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok_smg", "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.85, 1.25 )

	FlagWait( "reapertown_first_reaper_low_health" )
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_reapertown_02", <9700, -2600, 11780>, 2600.0,
		[ <9479.97, -2815.11, 11796>, <9523.98, -2575.92, 11779.7>, <9938, -2441.39, 11780.1>, <9236.35, -2275.7, 11776> ],
		[ "npc_soldier", "npc_spectre", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.85, 1.25 )

	FlagWait( "reapertown_ash_thanks_pilot" )
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_reapertown_03", <9700, -2400, 11800>, 2600.0,
		[ <9755.1, -2509.16, 11779.4>, <9689.55, -2604.15, 11779.7>, <9738.36, -2371.8, 11778.1>, <9778.58, -1203.12, 11779.4> ],
		[ "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.90, 1.30 )
}

void function CampaignEnemyMultiplier_Abyss2ReaperTownExitController()
{
	const string phase = "abyss2_reapertown_exit"
	FlagWait( "reapertown_open_dome" )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_reapertown_exit_01", <10600, -1800, 11900>, 1800.0,
		[ <10921, -1008.13, 11827.9>, <10663.6, -1878.41, 11968>, <10445.8, -2753.67, 11968> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss2_reapertown_exit_02", <7823, -4950, 12000>, 1450.0,
		[ <7823.13, -4950.45, 12000> ], [ "npc_spectre" ], [ "mp_weapon_hemlok_smg" ] )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, <5855, -5185, 11034>, 1450.0,
		[ <5855.05, -5185.3, 11034> ], [ "npc_soldier" ], [ "mp_weapon_rspn101" ] )
}

// -----------------------------------------------------------------------------
// Into the Abyss part 1: authored from the complete survey session. Each wave
// is armed around its destination, so it exists before the player sees it; the
// stale-anchor guard drops any wave the player has already traversed.
// -----------------------------------------------------------------------------

// Accepted September 15 ADD captures 12411-12511. No text annotations.
// Limited-nav results stay human anchored shooters; no arbitrary relocations.
bool function CampaignEnemyMultiplier_IsAbyssPassPhase( string phase )
{
	return phase == "abyss_pass_intro" || phase == "abyss_pass_prop" || phase == "abyss_pass_hall"
}

void function CampaignEnemyMultiplier_AbyssPassEntitiesDidLoad()
{
	if ( file.abyssPassControllerStarted )
		return
	file.abyssPassControllerStarted = true
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12416", <12081,  -8801, 9728>, 1500.0,
		[ <12081.1,  -8801.37, 9728.16> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12412_12414_12415", <10973,  -9342, 9539>, 1500.0,
		[ <10981.9,  -9391.27, 9539.67>, <11349.4,  -9391, 9538.16>, <10587.5,  -9244.94, 9539.67> ], true )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12417_12419", <8970,  -7958, 9629>, 1500.0,
		[ <8558.73,  -7714.2, 9609.42>, <9381.2,  -8202.29, 9649.34> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12418_12421", <9163,  -7880, 9576>, 1500.0,
		[ <9607.31,  -8444.86, 9647.18>, <8717.73,  -7315.23, 9504> ], true )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12422_12424", <5799,  -8171, 9539>, 1500.0,
		[ <6305.88,  -8071.75, 9536>, <5291.74,  -8270.09, 9541> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12425_12429", <5018,  -9695, 9344>, 1500.0,
		[ <5023.35,  -9952.44, 9344.03>, <5013.08,  -9437.66, 9344.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12430_12434_12435_12437_12438_12439", <4560,  -11028, 9344>, 1500.0,
		[ <4839.32,  -10716.3, 9344.03>, <4383.56,  -11383.7, 9344.03>, <4412.07,  -11146.7, 9344.03>, <4602.2,  -11196.2, 9344.03>, <4675.49,  -10803.4, 9344.03>, <4446.88,  -10923.2, 9344.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12447", <4253,  -12836, 8640>, 1500.0,
		[ <4252.63,  -12835.9, 8640.02> ], true )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12448_12449", <4205,  -14084, 8576>, 1500.0,
		[ <4158.57,  -14119.5, 8576.01>, <4250.97,  -14047.7, 8576.01> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12451_12453_12454_12455", <2393,  -13551, 8160>, 1500.0,
		[ <1818.16,  -13598.2, 8160.02>, <2401.25,  -13496.1, 8160.02>, <2521.5,  -13599.4, 8160.02>, <2831.61,  -13509.5, 8160.02> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12458_12459_12460_12461", <2305,  -13820, 8224>, 1500.0,
		[ <1569.4,  -13862.7, 8224.03>, <2436.2,  -13790, 8224.03>, <2566.35,  -13821.2, 8224.03>, <2647.39,  -13807.4, 8224.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12463_12464_12466", <2078,  -13235, 8224>, 1500.0,
		[ <1603.03,  -13360.8, 8224.03>, <2292.75,  -13340.2, 8224.03>, <2338.92,  -13002.6, 8224.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_intro", "abyss_marks_12468_12469_12471", <1284,  -13643, 8224>, 1500.0,
		[ <1252.72,  -13853.7, 8224.03>, <1328.28,  -13732.8, 8224.03>, <1271.54,  -13342.4, 8224.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_prop", "abyss_marks_12472_12473_12474_12478", < -372,  -13898, 7296>, 1500.0,
		[ < -368.527,  -14051.6, 7296.03>, < -392.585,  -13835.1, 7296.03>, < -182.931,  -13747.4, 7296.03>, < -544.969,  -13958.1, 7296.03> ], true )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_prop", "abyss_marks_12475_12476_12477", < -268,  -13212, 7296>, 1500.0,
		[ <31.0035,  -13106.1, 7296.03>, < -325.824,  -13149.8, 7296.03>, < -507.784,  -13378.7, 7296.03> ], true )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_prop", "abyss_marks_12480_12487_12488_12489", < -1671,  -11294, 7296>, 1500.0,
		[ < -1737.72,  -11154.7, 7296.03>, < -1602.19,  -11064.8, 7296.03>, < -1545.54,  -11377.5, 7296.03>, < -1800.02,  -11578.8, 7296.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_prop", "abyss_marks_12483_12484_12486", < -1658,  -10552, 7296>, 1500.0,
		[ < -1644.81,  -10799.4, 7296.03>, < -1614.17,  -10264.6, 7296.03>, < -1716.46,  -10591.6, 7296.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_prop", "abyss_marks_12490_12491_12494", < -2666,  -8762, 7296>, 1500.0,
		[ < -3040.41,  -8629.45, 7296.03>, < -2055.72,  -9534.04, 7296.03>, < -2901.03,  -8122.32, 7296.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_prop", "abyss_marks_12499", < -1825,  -6911, 7296>, 1500.0,
		[ < -1825.37,  -6911.47, 7296.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_hall", "abyss_marks_12501_12502_12504_12511", < -210,  -6782, 7333>, 1500.0,
		[ < -829.336,  -7058.85, 7296.03>, < -456.024,  -6822.24, 7370.03>, < -163.668,  -6656.51, 7370.03>, <608.537,  -6588.87, 7296.03> ], false )
	thread CampaignEnemyMultiplier_AbyssPassGround( "abyss_pass_hall", "abyss_marks_12506_12510", < -13,  -6744, 7104>, 1500.0,
		[ <112.28,  -6816.4, 7104.03>, < -137.929,  -6672, 7104.03> ], false )
	printt( "[CampaignAbyssMarks] armed: 59 accepted human positions, including 13 anchored; rejected attempts excluded" )
}

void function CampaignEnemyMultiplier_AbyssPassGround( string phase, string anchor, vector center, float radius,
	array<vector> origins, bool anchored )
{
	int minimumStage = phase == "abyss_pass_hall" ? 2 : 0
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( GetCurrentStartPointIndex() >= minimumStage && players.len() > 0 && IsValid( players[0] )
			&& IsAlive( players[0] ) && !players[0].IsTitan() && !players[0].IsWeaponDisabled() && !false
			&& Distance2D( players[0].GetOrigin(), center ) <= radius
			&& fabs( players[0].GetOrigin().z - center.z ) <= 380.0 )
			break
		wait 0.25
	}
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		return

	float deadline = Time() + 50.0
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		pending.append( index )
	while ( pending.len() > 0 && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			return
		entity player = players[0]
		if ( player.IsTitan() || Distance2D( player.GetOrigin(), center ) > radius + 350.0
			|| fabs( player.GetOrigin().z - center.z ) > 508.0 )
			return
		if ( false || player.IsWeaponDisabled()
			|| CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 8
			|| CampaignEnemyMultiplier_ContinuedHostiles( player, player.GetOrigin(), 1800.0 ) >= 14 )
		{
			wait 0.40
			continue
		}
		int next = pending[0]
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origins[next], true )
		float separation = anchored ? 64.0 : 80.0
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origins[next], separation ) || ( placement.inFOV && placement.hasLOS ) )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.40
			continue
		}
		if ( anchored )
		{
			vector ornull ground = CampaignEnemyMultiplier_ContinuedGround( origins[next], player )
			if ( ground != null && CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			{
				vector origin = expect vector( ground )
				entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_soldier", TEAM_IMC, origin + <0, 0, 12>,
					<0, 0, 0>, "mp_weapon_rspn101", "", "", phase, anchor + "_" + next, origins[next], true )
				if ( IsValid( extra ) )
				{
					CampaignEnemyMultiplier_RecordExtra( extra, phase )
					thread CampaignEnemyMultiplier_AnchoredPlatformHold( extra, origin, phase, false, true )
				}
			}
			wait 0.40
		}
		else
			CampaignEnemyMultiplier_SpawnPlacedGroundGroup( [origins[next]], ["npc_soldier"], ["mp_weapon_rspn101"], phase,
				<32, 32, 48>, false, 80.0, 0.35, 0.65, anchor + "_" + next, true, false, -1, true, false )
		pending.remove( 0 )
	}
}

void function CampaignEnemyMultiplier_Abyss1IntroController()
{
	const string phase = "abyss1_intro"

	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_01", <11632, -9169, 9609>, 1400.0,
		[ <11631.7, -9168.9, 9609.38>, <11322.2, -9278.69, 9526.81>, <10854.3, -9325.21, 9539.67> ],
		[ "npc_prowler", "npc_prowler", "npc_soldier" ], [ "", "", "mp_weapon_rspn101" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_02", <9949, -8657, 9466>, 1300.0,
		[ <9948.62, -8656.56, 9466.24>, <9371.36, -8527.78, 9649.51>, <9478.2, -8330.86, 9649.17> ],
		[ "npc_prowler", "npc_soldier", "npc_spectre" ], [ "", "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_03", <8194, -8364, 9576>, 1300.0,
		[ <8193.62, -8363.76, 9576.38>, <7927.77, -8546.73, 9570.68>, <7238.35, -8073.75, 9548.36>, <7177.57, -7961.73, 9536> ],
		[ "npc_soldier", "npc_prowler", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_04", <6987, -7910, 9536>, 1250.0,
		[ <6987.13, -7909.87, 9536>, <6368.47, -8168.2, 9536>, <5739.57, -8331.23, 9536> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_05", <5098, -9218, 9344>, 1350.0,
		[ <4783.98, -8500.9, 9492.25>, <5098.09, -9217.99, 9344.03>, <5245.46, -9349.77, 9344.03>, <5166.3, -9425.78, 9344.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_06", <4745, -10651, 9344>, 1350.0,
		// The fourth seat is replaced by accepted human mark 12449 (59 units away).
		[ <4744.69, -10650.6, 9344.03>, <4711.56, -10381.1, 9344.03>, <4296.49, -13262.4, 8576.01> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, <4180, -11600, 8640>, 1400.0,
		[ <4228.02, -11851, 8640.01>, <4139.36, -11932.7, 8640.02> ],
		[ "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_07", <3423, -13490, 8160>, 1350.0,
		[ <3423.11, -13489.7, 8160.02>, <2691.81, -13511.8, 8160.02>, <2804.96, -13630.1, 8160.02> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_intro_08", <1432, -13350, 8224>, 1200.0,
		// The second seat is replaced by accepted human mark 12468 (67 units away).
		[ <1431.53, -13349.8, 8224.03> ],
		[ "npc_spectre" ], [ "mp_weapon_hemlok_smg" ] )
}

void function CampaignEnemyMultiplier_Abyss1PropHouseController()
{
	const string phase = "abyss1_prop"
	CampaignEnemyMultiplier_SpawnAuthoredAnchoredWave( phase, <900, -13560, 8070>, 1500.0,
		[ <416.698, -13636.6, 7313.27>, < -272.284, -13745.3, 7296.03> ],
		[ "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_prop_01", < -571, -14292, 7296>, 1400.0,
		[ < -571.266, -14291.6, 7296.03>, < -401.977, -13966.2, 7296.03>, < -550.935, -13017.1, 7296.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_prop_02", < -1702, -14531, 7296>, 1400.0,
		[ < -1634.9, -13240.1, 7296.03>, < -1701.55, -14531.3, 7296.03>, < -2112.95, -13928.2, 7296.13>, < -2026.14, -12909.7, 7296.03>, < -1577.55, -12933.2, 7296.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ], 12, 0.75, 1.20 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_prop_03", < -1600, -12000, 7296>, 1350.0,
		[ < -1527.87, -11712.9, 7296.03>, < -1652.29, -12239.2, 7296.03>, < -1623.63, -12409.5, 7296.03>, < -1568.88, -12026.6, 7296.03> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier", "npc_spectre" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], 12 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_prop_04", < -1550, -9971, 7296>, 1300.0,
		[ < -1550.47, -9970.52, 7296.03>, < -1785.65, -9852.66, 7296.03>, < -1900.06, -9882.99, 7296.03>, < -1004.46, -10225.5, 7456.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_prop_05", < -1880, -7124, 7296>, 1200.0,
		[ < -1955.46, -7123.74, 7296.03>, < -1806.89, -7124.11, 7296.03> ],
		[ "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ] )
}

void function CampaignEnemyMultiplier_Abyss1TitanArenaController()
{
	const string phase = "abyss1_titan"
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_titan_01", <1900, -5200, 7040>, 1700.0,
		// The previous second/fourth anchors were swallowed by the moving brush
		// visible in the latest run. These replacements are the clear nav positions
		// reached and occupied normally by the two surviving attackers.
		[ <1619.43, -5368.07, 7040.03>, <2241, -6164, 7040.03>, <2711.31, -5064.22, 7040.03>, <2652, -5563, 7040.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.85, 1.30 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_titan_02", <2400, -3000, 7040>, 1800.0,
		[ <2443.54, -4106.33, 7040.03>, <2983.18, -2361.15, 7040.03>, <1721.01, -1253.76, 7040.03>, <1532.71, -1320.82, 7040.03> ],
		[ "npc_spectre", "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.85, 1.30 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_titan_03", <2400, -1200, 7040>, 1700.0,
		[ <2975.35, -854.033, 7040.03>, <1423.33, -154.918, 7040.06>, <2512.84, -1352.85, 7040.03>, <2501.84, -1222.86, 7040.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_hemlok_smg" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.85, 1.30 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_titan_04", <3200, -1300, 7040>, 1700.0,
		[ <2256.93, -707.98, 7040.03>, <2431.5, -1001.96, 7040.03>, <3192.48, -1299.98, 7040.03>, <5274.88, -1303.88, 7181.65> ],
		[ "npc_soldier", "npc_soldier", "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok", "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS, 0.85, 1.30 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_titan_05", <7900, -1600, 7232>, 1500.0,
		[ <8268.41, -1525.43, 7232.02>, <7818.49, -1670.62, 7232.02> ],
		[ "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ], MAX_LIVE_INTO_ABYSS_ARENA_EXTRAS )
}

void function CampaignEnemyMultiplier_Abyss1LoadingDockController()
{
	const string phase = "abyss1_loading"
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_loading_01", <10850, -3150, 7040>, 1300.0,
		[ <10810.2, -3178.32, 7040.03>, <10890.5, -3128.89, 7040.03> ],
		[ "npc_soldier", "npc_spectre" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg" ] )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_loading_02", <10350, -4700, 7224>, 1350.0,
		[ <10283.8, -4763.74, 7223.94>, <10379.3, -4588.54, 7224.03>, <9965.13, -4475.58, 7224.03>, <10110.9, -4216.93, 7224.03> ],
		[ "npc_soldier", "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_rspn101", "mp_weapon_hemlok_smg", "mp_weapon_hemlok", "mp_weapon_rspn101" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_loading_03", <9300, -2600, 7040>, 1400.0,
		[ <9169.8, -2621.74, 7040.02>, <9463.38, -2467.89, 7040.02>, <9344.78, -2741.57, 7040.02> ],
		[ "npc_spectre", "npc_soldier", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101", "mp_weapon_hemlok" ], 10 )
	CampaignEnemyMultiplier_SpawnAuthoredGroundWave( phase, "abyss1_loading_04", <9350, -2350, 7040>, 1150.0,
		[ <9531.05, -2396.34, 7040.02>, <9144.11, -2268.89, 7040.02> ],
		[ "npc_spectre", "npc_soldier" ], [ "mp_weapon_hemlok_smg", "mp_weapon_rspn101" ] )
}

void function CampaignEnemyMultiplier_DestroyAfterSpawn( entity npc, string reason )
{
	wait 0.05
	if ( !IsValid( npc ) )
		return
	CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_DestroyAfterSpawn" )
	printt( "[CampaignEnemyMultiplier] removed", npc.GetClassName(), "reason =", reason )
	npc.Destroy()
}

void function CampaignEnemyMultiplier_DestroyOnFlag( entity npc, string flag )
{
	npc.EndSignal( "OnDestroy" )
	FlagWait( flag )
	if ( IsValid( npc ) )
	{
		CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_DestroyOnFlag" )
		npc.Destroy()
	}
}

bool function CampaignEnemyMultiplier_EffectDeviceCleanupReady( entity npc )
{
	if ( GetMapName() != "sp_timeshift_spoke02" ) return true
	if ( false || npc.IsFrozen() ) return false
	array<entity> players = GetPlayerArray()
	if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) ) return false
	entity player = players[0]
	if ( player.IsWeaponDisabled() ) return false
	return Distance( npc.GetOrigin(), player.GetOrigin() ) >= 1024.0
		&& !CampaignEnemyMultiplier_EffectVisibleBirth( player, npc.GetOrigin() )
}

void function CampaignEnemyMultiplier_DestroyOnPhaseCancel( entity npc, string phase )
{
	npc.EndSignal( "OnDestroy" )
	npc.EndSignal( "OnDeath" )
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.25
	// Note 17173: the scripted gadget transition advances SP0 to SP1 while
	// surviving device guards are still in view. Close admission immediately,
	// but retire those existing actors only after the Pilot leaves their view.
	if ( phase == "effect_spoke_timeshift" )
		while ( !CampaignEnemyMultiplier_EffectDeviceCleanupReady( npc ) )
			wait 0.25
	if ( IsValid( npc ) )
	{
		CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_DestroyOnPhaseCancel" )
		npc.Destroy()
	}
}

void function CampaignEnemyMultiplier_DestroyArray( array<entity> npcs )
{
	foreach ( entity npc in npcs )
	{
		if ( IsValid( npc ) )
		{
			CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_DestroyArray" )
			npc.Destroy()
		}
	}
}

void function CampaignEnemyMultiplier_DestroyPhase( string phase )
{
	string scriptName = "campaign_enemy_multiplier_" + phase
	int removed = 0
	foreach ( entity npc in file.spawnedEnemies )
	{
		if ( !IsValid( npc ) || npc.GetScriptName() != scriptName )
			continue
		CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_DestroyPhase" )
		npc.Destroy()
		removed++
	}
	printt( "[CampaignEnemyMultiplier] phase cleanup", phase, "removed =", removed )
}

// Archived moving-platform marks are not replayed. The separate Malta trial
// uses native blueprint anchors and the live ship transform, not old world points.
bool function CampaignEnemyMultiplier_IsContinuedPhase( string phase )
{
	return phase == "beacon_outdoor_marks" || phase == "fold_smart" || phase == "fold_bridge" || phase == "fold_reunion"
		|| phase == "fold_hill_foot" || phase == "fold_escape_drones" || phase == "ark_fixed_hall" || phase == "ark_lifeboat_guards"
		|| phase == "ark_malta_8" || phase == "ark_malta_9" || phase == "ark_malta_11" || phase == "ark_malta_12"
		|| phase == "beacon_late_first" || phase == "beacon_late_second"
		|| phase == "beacon_late_pillars" || phase == "beacon_late_cranes"
		|| phase == "beacon_late_approach" || phase == "beacon_late_arena"
		|| phase == "beacon_late_return"
}

bool function CampaignEnemyMultiplier_ContinuedPhaseCancelled( string phase )
{
	int stage = GetCurrentStartPointIndex()
	string mapName = GetMapName()
	if ( phase == "ark_malta_8" )
		return mapName != "sp_s2s" || stage > 8 || CampaignEnemyMultiplier_ArkFlag( "DroneLiftUsed" ) || CampaignEnemyMultiplier_ArkFlag( "MaltaBayLiftGuySpawn" )
	if ( phase == "ark_malta_9" )
		return mapName != "sp_s2s" || stage > 9 || CampaignEnemyMultiplier_ArkFlag( "MaltaGunsClear" )
	if ( phase == "ark_malta_11" )
		return mapName != "sp_s2s" || stage > 11 || CampaignEnemyMultiplier_ArkFlag( "HangarFinished" )
	if ( phase == "ark_malta_12" )
		return mapName != "sp_s2s" || stage > 12 || CampaignEnemyMultiplier_ArkFlag( "StartingBreach" ) || CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" )
	if ( phase == "fold_smart" )
		return mapName != "sp_skyway_v1" || stage > 2 || Flag( "SmartPistolRunDone" )
	if ( phase == "fold_bridge" )
		return mapName != "sp_skyway_v1" || stage > 3 || Flag( "BridgeFightDone" )
	if ( phase == "fold_reunion" )
		return CampaignEnemyMultiplier_FoldCallClosed()
	if ( phase == "fold_escape_drones" )
		return CampaignEnemyMultiplier_FoldEscapeDronesEnded()
	if ( phase == "fold_hill_foot" )
	{
		if ( mapName != "sp_skyway_v1" || stage > 5 || Flag( "TitanHillDone" ) )
			return true
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && players[0].IsTitan() )
			file.foldHillTitanCommitted = true
		return file.foldHillTitanCommitted
	}
	if ( phase == "ark_fixed_hall" || phase == "ark_lifeboat_guards" )
		return mapName != "sp_s2s" || stage > 20 || Flag( "PlayerJumpedIntoCore" )
	if ( mapName != "sp_beacon" )
		return true
	if ( phase == "beacon_outdoor_marks" )
		return false // Batch stage gates stop pending seats, not living actors.
	if ( phase == "beacon_late_first" )
		return stage > 6 || Flag( "Spoke1_first_fight_complete" )
	if ( phase == "beacon_late_second" )
		return stage > 7 || Flag( "Spoke1_second_fight_left_tower_cleared" )
	if ( phase == "beacon_late_pillars" )
		return stage > 8
	if ( phase == "beacon_late_cranes" )
		return stage > 9
	if ( phase == "beacon_late_approach" )
		return stage > 10
	if ( phase == "beacon_late_arena" )
		return stage > 11 || Flag( "ModuleAnimSequence1Done" )
	if ( phase == "beacon_late_return" )
		return stage > 13 || Flag( "ReturnToHubBattleOver" )
	return stage > 12
}

void function CampaignEnemyMultiplier_ContinuedEntitiesDidLoad()
{
	if ( file.continuedControllerStarted )
		return
	file.continuedControllerStarted = true
	CampaignEnemyMultiplier_StartDiagnosticsForCurrentMap()
	if ( GetMapName() == "sp_skyway_v1" )
	{
		CampaignEnemyMultiplier_FoldAuthoredBeats()
		CampaignEnemyMultiplier_FoldRecoveredBeats()
		CampaignEnemyMultiplier_FoldCallPerimeterBeats()
		CampaignEnemyMultiplier_FoldDecemberMarks()
		thread CampaignEnemyMultiplier_FoldEscapeDrones()
	}
	else if ( GetMapName() == "sp_s2s" )
	{
		CampaignEnemyMultiplier_ArkNativeStart()
		thread CampaignEnemyMultiplier_ArkMaltaTrial()
		thread CampaignEnemyMultiplier_ArkBridgeHeavyBatch()
		thread CampaignEnemyMultiplier_ArkLifeboatGuards()
		// #9711,9713,9715: fixed OLA interior after the native landing teleport.
		// Close views show the soldiers standing on the hallway floor. Keep
		// the core-console marks and every moving-ship mark out of this pass.
		thread CampaignEnemyMultiplier_ContinuedBeat( "ark_fixed_hall", "ark_marks_9711_9713_9715", 19,
			< -10210, 480, -13056>, 1600.0, 300.0,
			[ < -10213.1,622.449,-13056>, < -10179.1,368.781,-13056>, < -10229.6,446.209,-13056> ], 7 )
	}
	else
		CampaignEnemyMultiplier_BeaconLateAuthoredBeats()
}

// Native sp_s2s_script.ent blueprint origins; Malta's template origin is zero.
// These replace, rather than reconstruct, archived world-space marks. Read-only
// coordinates: never copy native spawners, links, names, or story callbacks.
// BEGIN ISOLATED ARK NATIVE PASS
// Native actors retain their own weapons, names, links, callbacks and kill lists.
// An eligible native birth seeds at most two detached combat reinforcements.
// Budgets: Drone Room 12, three Guns lanes 6 each, Hangar 18, stairs 6 (54 total).
// Moving support, weapons and mixed-class combat still require engine replay.
int function CampaignEnemyMultiplier_ArkNativeSourceStage( string name, string noteworthy )
{
	// Guns share a source name with console/gunner actors: fail closed on ANY role.
	if ( noteworthy != "" )
		return -1
	array<string> droneRoom = [ "malta_introGuys1", "malta_introGuys1_react1", "malta_introGuys1_react2", "malta_pistolGuys", "malta_introGuys2b" ]
	if ( droneRoom.contains( name ) )
		return 8
	array<string> guns = [ "malta_gunGuys1", "malta_gunGuys2", "malta_gunGuys3", "Gun1ReinforcementGuys", "Gun2ReinforcementGuys" ]
	if ( guns.contains( name ) )
		return 9
	// Note #13441: gear-up crews are at the entry side and leave new enemies
	// behind the advancing Pilot. Only far-side native reinforcement groups seed copies.
	array<string> hangar = [ "hangar_backup1", "hangar_backup2" ]
	if ( hangar.contains( name ) )
		return 11
	if ( name == "hangar_backup3" )
		return 12 // Reserve these three native upper-deck footprints for the climb.
	// Rack operators, lift gag, shield captain, bridge/breach crew, Viper and
	// scripted lifeboat runners never enter the multiplier.
	return -1
}

int function CampaignEnemyMultiplier_ArkNativeLane( string name )
{
	if ( name == "malta_gunGuys1" || name == "Gun1ReinforcementGuys" ) return 1
	if ( name == "malta_gunGuys2" || name == "Gun2ReinforcementGuys" ) return 2
	if ( name == "malta_gunGuys3" ) return 3
	return 0
}

int function CampaignEnemyMultiplier_ArkNativeBudget( int stage )
{
	if ( stage == 8 ) return 12
	if ( stage == 11 ) return 18 // Twelve backup1 copies plus six later backup2 copies.
	if ( stage == 9 || stage == 12 ) return 6 // Guns: six per lane, not per actor.
	return 0
}

int function CampaignEnemyMultiplier_ArkNativeCapacityStage( string phase )
{
	if ( phase == "ark_native_8" || phase == "ark_malta_8" ) return 8
	if ( phase == "ark_native_9" || phase == "ark_malta_9" ) return 9
	if ( phase == "ark_native_11" || phase == "ark_malta_11" ) return 11
	if ( phase == "ark_native_12" || phase == "ark_malta_12" ) return 12
	return -1
}

bool function CampaignEnemyMultiplier_ArkNativeSharedCapacity( int stage )
{
	int limit = stage == 11 ? 10 : 8
	int live = CampaignEnemyMultiplier_GetLivePhaseCount( "ark_native_" + stage )
		+ CampaignEnemyMultiplier_GetLivePhaseCount( "ark_malta_" + stage )
	return live < limit
}

bool function CampaignEnemyMultiplier_ArkCombinedCapacity( string phase, int stage )
{
	if ( !CampaignEnemyMultiplier_ArkNativeSharedCapacity( stage ) ) return false
	// Independent reservations: mobile copies cannot take the four authored slots.
	// Together these equal the shared 8/8/10/8 ceilings; global 60 still applies.
	int limit = phase.find( "ark_malta_" ) == 0 ? 4 : ( stage == 11 ? 6 : 4 )
	return CampaignEnemyMultiplier_GetLivePhaseCount( phase ) < limit
}

int function CampaignEnemyMultiplier_ArkPressureLimit( int stage )
{
	return stage == 11 ? 24 : ( stage == 12 ? 18 : 20 )
}

bool function CampaignEnemyMultiplier_ArkRouteAllows( int stage, vector candidate, vector player )
{
	// Native Malta routes advance along ship-local +Y. Camera direction and
	// moving world-space breadcrumbs must not admit late births behind the Pilot.
	if ( stage == 8 || stage == 9 ) return candidate.y >= player.y + 192.0
	if ( stage == 11 )
		return player.z <= 0.0 && candidate.y >= 1800.0 && candidate.y >= player.y + 256.0
	if ( stage == 12 )
		return player.z >= -256.0 && candidate.z >= player.z - 96.0
			&& candidate.z <= player.z + 512.0 && candidate.y >= player.y - 96.0
	return false
}

void function CampaignEnemyMultiplier_ArkRegisterActor( entity npc, string anchor, bool guard )
{
	table state = expect table( npc.s )
	state.campaignArkAnchor <- anchor
	state.campaignArkGuarded <- guard
	state.campaignArkAllyBlocked <- false
	AddEntityCallback_OnKilled( npc, CampaignEnemyMultiplier_ArkActorKilled )
	if ( guard ) AddEntityCallback_OnDamaged( npc, CampaignEnemyMultiplier_ArkDefenderDamaged )
}

void function CampaignEnemyMultiplier_ArkDefenderDamaged( entity npc, var damageInfo )
{
	table state = expect table( npc.s )
	if ( !("campaignArkGuarded" in state) || !( expect bool( state.campaignArkGuarded ) ) ) return
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( !IsValid( attacker ) ) return // World/unknown damage is never suppressed.
	if ( attacker.IsPlayer() )
	{
		state.campaignArkGuarded = false // Player damage always works, even through cover.
		printt( "[CampaignArkShip] event=defender_engaged reason=player_damage anchor", state.campaignArkAnchor )
		return
	}
	if ( !attacker.IsNPC() || attacker.GetTeam() != TEAM_MILITIA ) return
	// Only these six authored stair posts, only before the player's encounter.
	// No faction-wide AI changes and no protection from the player or environment.
	DamageInfo_SetDamage( damageInfo, 0 )
	if ( !( expect bool( state.campaignArkAllyBlocked ) ) )
	{
		state.campaignArkAllyBlocked = true
		printt( "[CampaignArkShip] event=prearrival_ally_damage_blocked anchor", state.campaignArkAnchor,
			"attacker", attacker.GetEntIndex() )
	}
}

void function CampaignEnemyMultiplier_ArkActorKilled( entity npc, var damageInfo )
{
	table state = expect table( npc.s )
	entity attacker = DamageInfo_GetAttacker( damageInfo )
	string kind = "unknown"
	int attackerIndex = -1
	if ( IsValid( attacker ) )
	{
		attackerIndex = attacker.GetEntIndex()
		kind = attacker.IsPlayer() ? "player" : ( attacker.IsNPC() ? "npc" : "entity" )
		if ( attacker.IsNPC() && attacker.GetTeam() == TEAM_MILITIA ) kind = "ally_npc"
	}
	printt( "[CampaignArkShip] event=killed anchor", state.campaignArkAnchor,
		"npc", npc.GetEntIndex(), "attacker_kind", kind, "attacker", attackerIndex )
}

bool function CampaignEnemyMultiplier_ArkNativeClosed( int stage, int lane )
{
	// Note #13721 supersedes #13443: do not deliver hangar waves after the
	// allies leave for the stairs. Surviving actors keep their normal lifecycle.
	if ( stage == 11 )
		return GetMapName() != "sp_s2s" || GetCurrentStartPointIndex() > 11
			|| CampaignEnemyMultiplier_ArkFlag( "HangarFinished" ) || CampaignEnemyMultiplier_ArkFlag( "CrewRunToBreach" )
			|| CampaignEnemyMultiplier_ArkFlag( "StartingBreach" ) || CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" )
	if ( GetMapName() != "sp_s2s" || GetCurrentStartPointIndex() > stage )
		return true
	if ( stage == 8 ) return CampaignEnemyMultiplier_ArkFlag( "DroneLiftUsed" ) || CampaignEnemyMultiplier_ArkFlag( "MaltaBayLiftGuySpawn" )
	if ( stage == 9 ) return CampaignEnemyMultiplier_ArkFlag( "MaltaGunsClear" ) || CampaignEnemyMultiplier_ArkFlag( "malta_gun" + lane + "Clear" )
	if ( stage == 12 ) return CampaignEnemyMultiplier_ArkFlag( "StartingBreach" ) || CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" )
	return true
}

bool function CampaignEnemyMultiplier_ArkNativeReady( int stage, int lane )
{
	if ( stage == 11 )
		return GetCurrentStartPointIndex() == 11
			&& !CampaignEnemyMultiplier_ArkNativeClosed( stage, lane ) && CampaignEnemyMultiplier_ArkFlag( "MaltaLandedInHangar" )
	if ( GetCurrentStartPointIndex() != stage || CampaignEnemyMultiplier_ArkNativeClosed( stage, lane ) )
		return false
	if ( stage == 8 ) return CampaignEnemyMultiplier_ArkFlag( "malta_introGuys2_spawned" )
	if ( stage == 9 ) return CampaignEnemyMultiplier_ArkFlag( "malta_gunGuys" + lane + "React" )
	return CampaignEnemyMultiplier_ArkFlag( "HangarFinished" )
}

string function CampaignEnemyMultiplier_ArkNativeClass( int stage, int ordinal )
{
	// The roomy hangar gets occasional Stalkers; narrow guns/catwalks stay light.
	if ( stage == 11 && ordinal % 6 == 5 ) return "npc_stalker"
	if ( ordinal % 3 == 1 ) return "npc_spectre"
	return "npc_soldier"
}

string function CampaignEnemyMultiplier_ArkNativeWeapon( string classname, int ordinal )
{
	if ( classname != "npc_soldier" ) return "mp_weapon_rspn101"
	if ( ordinal % 6 == 2 ) return "mp_weapon_hemlok"
	if ( ordinal % 6 == 3 ) return "mp_weapon_r97"
	if ( ordinal % 6 == 5 ) return "mp_weapon_shotgun"
	return "mp_weapon_rspn101"
}

void function CampaignEnemyMultiplier_ArkNativeStart()
{
	if ( file.arkNativeControllerStarted || GetMapName() != "sp_s2s" ) return
	file.arkNativeControllerStarted = true
	// Catch native setup births that happened before EntitiesDidLoad. The same
	// entity deduplication is shared with the existing soldier/Spectre callbacks.
	foreach ( entity npc in GetNPCArray() )
		CampaignEnemyMultiplier_ArkNativeObserve( npc )
	printt( "[CampaignArkNative] armed budgets=12/18/18/6 combined_live=8/8/10/8 authored_reserved=4 max_copies_per_native=2 hangar=early_three_waves_no_stair_refill" )
}

void function CampaignEnemyMultiplier_ArkNativeObserve( entity npc )
{
	if ( file.creatingExtra || CAMPAIGN_ENEMY_MULTIPLIER <= 1 || !IsValid( npc ) || !IsAlive( npc )
		|| GetMapName() != "sp_s2s" || npc.GetTeam() != TEAM_IMC
		|| ( npc.GetClassName() != "npc_soldier" && npc.GetClassName() != "npc_spectre" )
		|| npc.GetScriptName().find( "campaign_enemy_multiplier_" ) == 0 || file.arkNativeObserved.contains( npc ) )
		return
	entity spawner = npc.GetSpawner()
	if ( !IsValid( spawner ) ) return
	string name = spawner.GetScriptName()
	string noteworthy = spawner.HasKey( "script_noteworthy" ) ? expect string( spawner.kv.script_noteworthy ) : ""
	int stage = CampaignEnemyMultiplier_ArkNativeSourceStage( name, noteworthy )
	if ( stage < 0 ) return
	file.arkNativeObserved.append( npc )
	thread CampaignEnemyMultiplier_ArkNativeCapture( npc, name, stage, CampaignEnemyMultiplier_ArkNativeLane( name ) )
}

void function CampaignEnemyMultiplier_ArkNativeCapture( entity npc, string name, int stage, int lane )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	// SpawnOnShip first dispatches at a blueprint position and THEN transforms
	// the actor. Never read that dispatch-time world origin as a deck position.
	float activeSeconds = 0.0
	while ( activeSeconds < 8.0 && !CampaignEnemyMultiplier_ArkNativeClosed( stage, lane ) )
	{
		wait 0.25
		if ( false ) continue
		activeSeconds += 0.25
		entity mover = CampaignEnemyMultiplier_ArkMaltaMover()
		if ( !IsValid( mover ) || !npc.IsOnGround()
			|| CampaignEnemyMultiplier_ArkShipFloor( npc.GetOrigin(), npc, mover ) == null ) continue
		string key = stage + "_" + lane
		int quota = CampaignEnemyMultiplier_ArkNativeBudget( stage )
		if ( stage == 11 )
		{
			// Preserve six seats for the later native group; early births cannot
			// reserve the entire hangar budget before backup2 has appeared.
			key = stage + "_" + name
			quota = name == "hangar_backup1" ? 12 : 6
		}
		int reserved = key in file.arkNativeReserved ? file.arkNativeReserved[key] : 0
		// Engine min() returns float even for integers; clamp this integer budget explicitly.
		int copies = CAMPAIGN_ENEMY_MULTIPLIER - 1
		if ( copies > 2 ) copies = 2
		int remaining = quota - reserved
		if ( copies > remaining ) copies = remaining
		if ( copies <= 0 ) return
		file.arkNativeReserved[key] <- reserved + copies
		CampaignArkNativeSeed seed
		seed.original = npc
		seed.mover = mover
		seed.sourceName = name
		seed.stage = stage
		seed.lane = lane
		seed.localOrigin = CampaignEnemyMultiplier_ArkShipRelative( mover, npc.GetOrigin() )
		seed.copyCount = copies
		thread CampaignEnemyMultiplier_ArkNativeReinforcements( seed )
		printt( "[CampaignArkNative] seed", name, "native", npc.GetEntIndex(), "stage", stage,
			"lane", lane, "copies", copies, "local", seed.localOrigin )
		return
	}
	printt( "[CampaignArkNative] rejected_native_support", name, "stage", stage )
}

void function CampaignEnemyMultiplier_ArkNativeReinforcements( CampaignArkNativeSeed seed )
{
	string phase = "ark_native_" + seed.stage
	int spawned = 0
	float activeSeconds = 0.0
	while ( spawned < seed.copyCount && activeSeconds < 90.0 && !CampaignEnemyMultiplier_ArkNativeClosed( seed.stage, seed.lane ) )
	{
		wait 0.75
		if ( false || !CampaignEnemyMultiplier_ArkNativeReady( seed.stage, seed.lane ) ) continue
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) ) continue
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() || !player.IsOnGround() || !IsValid( seed.mover )
			|| CampaignEnemyMultiplier_ArkShipFloor( player.GetOrigin(), player, seed.mover ) == null ) continue
		if ( seed.stage in file.arkNativeNextAt && Time() < file.arkNativeNextAt[seed.stage] ) continue
		// Capacity/kill waiting never consumes a seed's geometry-admission budget.
		int pressureLimit = CampaignEnemyMultiplier_ArkPressureLimit( seed.stage )
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase )
			|| CampaignEnemyMultiplier_ContinuedHostiles( player, player.GetOrigin(), 1800.0 ) >= pressureLimit ) continue
		int ordinal = seed.stage in file.arkNativeBorn ? file.arkNativeBorn[seed.stage] : 0
		// Three finite six-enemy hangar waves, allowing at most two survivors
		// before the next wave starts. Six native slots plus four authored slots.
		if ( seed.stage == 11 && ordinal > 0 && ordinal % 6 == 0
			&& CampaignEnemyMultiplier_GetLivePhaseCount( phase ) > 2 ) continue
		activeSeconds += 0.75
		if ( CampaignEnemyMultiplier_ArkNativeTrySpawn( seed, player, ordinal ) )
		{
			spawned++
			file.arkNativeBorn[seed.stage] <- ordinal + 1
			// Reinforcement pairs, with a longer pause before the next pair.
			float gap = ordinal % 2 == 0 ? 2.0 : 4.0
			if ( seed.stage == 11 ) gap = ordinal % 6 == 5 ? 3.0 : ( ordinal % 2 == 0 ? 0.75 : 1.5 )
			file.arkNativeNextAt[seed.stage] <- Time() + gap
		}
	}
	printt( "[CampaignArkNative] seed_finished", seed.sourceName, "stage", seed.stage, "spawned", spawned, "budget", seed.copyCount )
}

bool function CampaignEnemyMultiplier_ArkNativeTrySpawn( CampaignArkNativeSeed seed, entity player, int ordinal )
{
	string classname = CampaignEnemyMultiplier_ArkNativeClass( seed.stage, ordinal )
	vector mins = classname == "npc_stalker" ? < -32,-32,0> : < -16,-16,0>
	vector maxs = classname == "npc_stalker" ? <32,32,96> : <16,16,72>
	vector localPlayer = CampaignEnemyMultiplier_ArkShipRelative( seed.mover, player.GetOrigin() )
	if ( seed.stage == 11 && localPlayer.z > 0.0 ) return false // Pilot has climbed onto the upper route.
	if ( fabs( localPlayer.z - seed.localOrigin.z ) > 320.0 ) return false
	array<vector> offsets = [ <0,0,0>, <160,0,0>, < -160,0,0>, <0,160,0>, <0,-160,0>, <112,112,0>, < -112,112,0> ]
	foreach ( vector offset in offsets )
	{
		// Malta's native hangar route advances along +local Y toward the stairs.
		// Evaluate this on the ship, not with drifting world-space breadcrumbs.
		vector localCandidate = seed.localOrigin + offset
		if ( !CampaignEnemyMultiplier_ArkRouteAllows( seed.stage, localCandidate, localPlayer ) ) continue
		// Positions and angles are resolved from the LIVE mover on every attempt.
		vector requested = CampaignEnemyMultiplier_ArkShipPoint( seed.mover, localCandidate )
		float range = Distance( requested, player.GetOrigin() )
		if ( range < 384.0 || range > 1600.0 ) continue
		vector ornull floor = CampaignEnemyMultiplier_ArkShipFloor( requested, player, seed.mover )
		if ( floor == null ) continue
		vector origin = expect vector( floor ) + <0,0,4>
		TraceResults hull = TraceHull( origin, origin + <0,0,1>, mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( hull.startSolid || hull.fraction < 1.0 || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, classname == "npc_stalker" ? 160.0 : 112.0 ) ) continue
		// A nearby native footprint is not permission to cross a wall or railing.
		vector exitPoint = CampaignEnemyMultiplier_ArkShipPoint( seed.mover, seed.localOrigin ) + <0,0,4>
		TraceResults route = TraceHull( origin, exitPoint, mins, maxs,
			IsValid( seed.original ) ? seed.original : player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( route.startSolid || route.fraction < 1.0 ) continue
		CampaignEnemySpawnDiagnostic view = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( view.inFOV && view.hasLOS ) continue
		string phase = "ark_native_" + seed.stage
		// Synchronous admission/dispatch/record: no yield can oversubscribe caps.
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) ) return false
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( classname, TEAM_IMC, origin, seed.mover.GetAngles(),
			CampaignEnemyMultiplier_ArkNativeWeapon( classname, ordinal ), "", "", phase,
			seed.sourceName + "_native_copy_" + ordinal, requested, false, true, true, true, false, true )
		if ( !IsValid( npc ) ) return false
		npc.EnableNPCFlag( NPC_NO_MOVING_PLATFORM_DEATH )
		CampaignEnemyMultiplier_ArkRegisterActor( npc, seed.sourceName + "_native_copy_" + ordinal, false )
		CampaignEnemyMultiplier_RecordExtra( npc, phase )
		thread CampaignEnemyMultiplier_ArkNativeCombat( npc, seed.mover, seed.stage )
		printt( "[CampaignArkNative] spawned", phase, "source", seed.sourceName, "class", classname,
			"ordinal", ordinal, "entity", npc.GetEntIndex(), "origin", origin, "mover", seed.mover.GetEntIndex() )
		return true
	}
	return false
}

void function CampaignEnemyMultiplier_ArkNativeCombat( entity npc, entity mover, int birthStage )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
			{
				npc.ClearEnemy()
				CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ArkNativeCombat" )
				npc.Destroy()
			}
		}
	)
	int unsupported = 0
	bool focused = false
	bool held = true
	float nextAdvance = 0.0
	while ( GetMapName() == "sp_s2s" && GetCurrentStartPointIndex() <= 12 && IsValid( mover )
		&& !CampaignEnemyMultiplier_ArkFlag( "StartingBreach" ) && !CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" ) )
	{
		wait 0.25
		if ( false ) continue
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) || players[0].IsTitan() ) return
		entity player = players[0]
		if ( CampaignEnemyMultiplier_ArkShipFloor( npc.GetOrigin(), npc, mover ) == null ) unsupported++
		else unsupported = 0
		if ( unsupported >= 12 )
		{
			printt( "[CampaignArkNative] cleanup_lost_ship_floor", npc.GetEntIndex(), "birth_stage", birthStage )
			return
		}
		if ( player.IsWeaponDisabled() )
		{
			if ( !held ) npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = true
			continue
		}
		if ( npc.IsOnGround() && unsupported == 0 )
		{
			if ( held ) npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = false
			if ( !focused )
			{
				npc.SetLookDistOverride( 2600 )
				npc.LockEnemy( player )
				focused = true
			}
			// #13732: mobile stair copies need an actual approach order, not just
			// a target lock. Authored stair posts have a separate hold controller.
			if ( birthStage == 12 && Time() >= nextAdvance )
			{
				CampaignEnemyMultiplier_ArkMobileAdvance( npc, player, mover )
				nextAdvance = Time() + 1.25
			}
		}
		// Surviving copies persist across local kill flags/room transitions;
		// final bridge/breach and Titan/boss portions never inherit these actors.
	}
}

bool function CampaignEnemyMultiplier_ArkMobileAdvance( entity npc, entity player, entity mover )
{
	if ( !npc.IsOnGround() || !player.IsOnGround() || player.IsWeaponDisabled() || player.IsTitan() ) return false
	vector localNpc = CampaignEnemyMultiplier_ArkShipRelative( mover, npc.GetOrigin() )
	vector localPlayer = CampaignEnemyMultiplier_ArkShipRelative( mover, player.GetOrigin() )
	// Same deck only: do not order a shortcut through a railing to a lower floor.
	if ( fabs( localNpc.z - localPlayer.z ) > 192.0 || Distance2D( localNpc, localPlayer ) < 160.0 ) return false
	vector ornull ground = CampaignEnemyMultiplier_ArkShipFloor( player.GetOrigin(), player, mover )
	if ( ground == null ) return false
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.EnableNPCMoveFlag( NPCMF_PREFER_SPRINT )
	npc.AssaultSetGoalRadius( 96 )
	npc.AssaultSetFightRadius( 160 )
	npc.AssaultSetArrivalTolerance( 80 )
	npc.SetEnemyLKP( player, player.GetOrigin() )
	// Fresh world-space goal every update; ship collision remains authoritative.
	// Do not reject the entire moving deck because static nav reports unreachable.
	npc.AssaultPoint( expect vector( ground ) )
	return true
}

bool function CampaignEnemyMultiplier_ArkBridgeClosed()
{
	return GetMapName() != "sp_s2s" || GetCurrentStartPointIndex() > 13
		|| CampaignEnemyMultiplier_ArkFlag( "PlayerUsedBridgeConsole" ) || CampaignEnemyMultiplier_ArkFlag( "BridgeSkipped" )
}

array<vector> function CampaignEnemyMultiplier_ArkBridgeAnchors()
{
	// Ordinary bridge_guys blueprint footprints, not the captain/console or
	// outside breach positions. Per-point floor and heavy hull checks are required.
	return [ < -260.97,4174.73,608>, <289.57,4088.56,608>, < -65.2709,4329.43,608>,
		<153.17,4283.03,608.001>, < -60,3952,576>, <60,3967,576> ]
}

string function CampaignEnemyMultiplier_ArkBridgeClass( int slot )
{
	return slot < 4 ? "npc_stalker" : "npc_spectre"
}

void function CampaignEnemyMultiplier_ArkBridgeHeavyBatch()
{
	while ( GetCurrentStartPointIndex() < 12 && !CampaignEnemyMultiplier_ArkBridgeClosed() ) wait 0.5
	if ( CampaignEnemyMultiplier_ArkBridgeClosed() || CampaignEnemyMultiplier_ArkFlag( "StartingBreach" )
		|| CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" ) || GetCurrentStartPointIndex() != 12 ) return
	array<vector> anchors = CampaignEnemyMultiplier_ArkBridgeAnchors()
	array<bool> consumed
	for ( int i = 0; i < anchors.len(); i++ ) consumed.append( false )
	float activeSeconds = 0.0
	int born = 0
	while ( born < anchors.len() && activeSeconds < 120.0 && !CampaignEnemyMultiplier_ArkBridgeClosed()
		&& !CampaignEnemyMultiplier_ArkFlag( "StartingBreach" ) && !CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" ) )
	{
		wait 0.5
		if ( CampaignEnemyMultiplier_ArkBridgeClosed() || CampaignEnemyMultiplier_ArkFlag( "StartingBreach" )
			|| CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" ) ) break
		if ( false ) continue
		activeSeconds += 0.5
		if ( !CampaignEnemyMultiplier_ArkFlag( "HangarFinished" ) ) continue
		array<entity> players = GetPlayerArray()
		entity mover = CampaignEnemyMultiplier_ArkMaltaMover()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) || !IsValid( mover ) ) continue
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() || !player.IsOnGround()
			|| CampaignEnemyMultiplier_ArkShipFloor( player.GetOrigin(), player, mover ) == null ) continue
		for ( int slot = 0; slot < anchors.len(); slot++ )
		{
			if ( consumed[slot] ) continue
			if ( !CampaignEnemyMultiplier_CanSpawnExtra( "ark_bridge_heavy" ) ) break
			entity npc = CampaignEnemyMultiplier_ArkBridgeTrySpawn( player, mover, anchors[slot], slot )
			if ( !IsValid( npc ) ) continue
			consumed[slot] = true
			born++
			CampaignEnemyMultiplier_RecordExtra( npc, "ark_bridge_heavy" )
			thread CampaignEnemyMultiplier_ArkBridgeCombat( npc, mover )
			break
		}
	}
	printt( "[CampaignArkBridge] batch_finished spawned", born, "budget", anchors.len(), "no_late_refill=true" )
}

entity function CampaignEnemyMultiplier_ArkBridgeTrySpawn( entity player, entity mover, vector anchor, int slot )
{
	string classname = CampaignEnemyMultiplier_ArkBridgeClass( slot )
	vector mins = classname == "npc_stalker" ? < -32,-32,0> : < -16,-16,0>
	vector maxs = classname == "npc_stalker" ? <32,32,96> : <16,16,72>
	// Small same-room alternatives around each blueprint seat, checked against
	// live floors and occupants. Never copy native names, links, or kill flags.
	array<vector> offsets = [ <0,0,0>, < -160,0,0>, <160,0,0>, <0,160,0>, <0,-160,0> ]
	foreach ( vector offset in offsets )
	{
		vector requested = CampaignEnemyMultiplier_ArkShipPoint( mover, anchor + offset )
		float range = Distance( requested, player.GetOrigin() )
		if ( range < 384.0 || range > 2600.0 ) continue
		vector ornull ground = CampaignEnemyMultiplier_ArkShipFloor( requested, player, mover )
		if ( ground == null ) continue
		vector origin = expect vector( ground ) + <0,0,4>
		TraceResults hull = TraceHull( origin, origin + <0,0,1>, mins, maxs, player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( hull.startSolid || hull.fraction < 1.0 || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 144.0 ) ) continue
		CampaignEnemySpawnDiagnostic view = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( view.inFOV && view.hasLOS ) continue
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( "ark_bridge_heavy" ) ) return null
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( classname, TEAM_IMC, origin, mover.GetAngles(),
			"mp_weapon_rspn101", "", "", "ark_bridge_heavy", "bridge_heavy_" + slot, requested, false, true, false, true, false, true )
		if ( !IsValid( npc ) ) return null
		npc.EnableNPCFlag( NPC_NO_MOVING_PLATFORM_DEATH )
		CampaignEnemyMultiplier_ArkRegisterActor( npc, "bridge_heavy_" + slot, false )
		printt( "[CampaignArkBridge] prepared slot", slot, "class", classname, "npc", npc.GetEntIndex(), "world", origin )
		return npc
	}
	return null
}

void function CampaignEnemyMultiplier_ArkBridgeCombat( entity npc, entity mover )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
			{
				CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ArkBridgeCombat" )
				npc.Destroy()
			}
		}
	)
	bool held = true
	bool focused = false
	int unsupported = 0
	float nextAdvance = 0.0
	while ( !CampaignEnemyMultiplier_ArkBridgeClosed() && IsValid( mover ) )
	{
		wait 0.25
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) || players[0].IsTitan() ) return
		entity player = players[0]
		if ( CampaignEnemyMultiplier_ArkShipFloor( npc.GetOrigin(), npc, mover ) == null ) unsupported++
		else unsupported = 0
		if ( unsupported >= 12 ) return
		// Once the glass is breached and the Pilot can fight, these detached
		// robots must fight back. BridgeClear waits for later ally animations;
		// waiting for it left shootable robots passive inside the open bridge.
		if ( !CampaignEnemyMultiplier_ArkFlag( "BridgeBreached" )
			|| false || player.IsWeaponDisabled() )
		{
			if ( !held ) npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = true
			continue
		}
		if ( !npc.IsOnGround() || unsupported != 0 ) continue
		if ( held ) npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
		held = false
		if ( !focused )
		{
			npc.SetLookDistOverride( 2600 )
			npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
			npc.LockEnemy( player )
			npc.SetEnemyLKP( player, player.GetOrigin() )
			focused = true
			printt( "[CampaignArkBridge] released npc", npc.GetEntIndex(), "target_player", player.GetEntIndex(), "gate=glass_breached_pilot_armed" )
		}
		if ( Time() >= nextAdvance )
		{
			CampaignEnemyMultiplier_ArkMobileAdvance( npc, player, mover )
			nextAdvance = Time() + 1.25
		}
	}
}
// END ISOLATED ARK NATIVE PASS

// BEGIN ARK LIFEBOAT DEFENDERS
// Fixed OLA interior, not the moving Malta deck. These two edge footprints
// come from native runner turn nodes, not occupied spawner origins. No runner
// entities or links are copied; live floor/hull/occupancy checks still apply.
array<vector> function CampaignEnemyMultiplier_ArkLifeboatSeats()
{
	return [ < -10155.8,-970.71,-13056>, < -10341.3,-311.93,-13056> ]
}

void function CampaignEnemyMultiplier_ArkLifeboatGuards()
{
	string phase = "ark_lifeboat_guards"
	while ( GetCurrentStartPointIndex() < 19 && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) wait 0.25
	if ( GetCurrentStartPointIndex() != 19 || CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) return
	array<vector> seats = CampaignEnemyMultiplier_ArkLifeboatSeats()
	array<int> consumed
	float activeSeconds = 0.0
	while ( consumed.len() < seats.len() && activeSeconds < 12.0 && GetCurrentStartPointIndex() == 19
		&& !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		wait 0.25
		if ( GetCurrentStartPointIndex() != 19 || CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) break
		if ( false ) continue
		activeSeconds += 0.25
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) ) continue
		entity player = players[0]
		if ( player.IsTitan() || fabs( player.GetOrigin().z + 13056.0 ) > 128.0 ) continue
		for ( int slot = 0; slot < seats.len(); slot++ )
		{
			if ( consumed.contains( slot ) ) continue
			if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) ) break
			entity npc = CampaignEnemyMultiplier_ArkLifeboatTrySpawn( player, seats[slot], slot )
			if ( !IsValid( npc ) ) continue
			consumed.append( slot )
			CampaignEnemyMultiplier_RecordExtra( npc, phase )
			thread CampaignEnemyMultiplier_ContinuedWatchGround( npc, "lifeboat_guard_" + slot )
			thread CampaignEnemyMultiplier_ArkLifeboatCombat( npc, player, phase, true )
		}
	}
	printt( "[CampaignArkLifeboats] batch_finished spawned", consumed.len(), "budget", seats.len() )
}

entity function CampaignEnemyMultiplier_ArkLifeboatTrySpawn( entity player, vector seat, int slot )
{
	array<vector> offsets = [ <0,0,0>, <0,112,0>, <0,-112,0> ]
	foreach ( vector offset in offsets )
	{
		vector requested = seat + offset
		// Keep ahead of the landing player and outside BT's central walk line.
		if ( requested.y < player.GetOrigin().y + 192.0 || Distance2D( requested, player.GetOrigin() ) > 1800.0 ) continue
		vector ornull floor = CampaignEnemyMultiplier_ContinuedGround( requested, player )
		if ( floor == null ) continue
		vector ground = expect vector( floor )
		if ( fabs( ground.x + 10240.0 ) < 48.0 || fabs( ground.z + 13056.0 ) > 24.0 ) continue
		vector origin = ground + <0,0,4>
		TraceResults hull = TraceHull( origin, origin + <0,0,1>, < -16,-16,0>, <16,16,72>, player,
			TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( hull.startSolid || hull.fraction < 1.0 || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 80.0 ) ) continue
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		// Preparation can occur during the landing animation. Once armed, no
		// visible refill into the player's view is allowed.
		if ( !player.IsWeaponDisabled() && placement.inFOV && placement.hasLOS ) continue
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( "ark_lifeboat_guards" ) ) return null
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_soldier", TEAM_IMC, origin, <0,-90,0>,
			"mp_weapon_rspn101", "", "", "ark_lifeboat_guards", "lifeboat_guard_" + slot, requested,
			true, true, false, true, false, true )
		if ( IsValid( npc ) )
			printt( "[CampaignArkLifeboats] prepared slot", slot, "npc", npc.GetEntIndex(), "origin", origin )
		return npc
	}
	return null
}

// Actor-local focus: never change BT, the fleeing soldiers or native story AI.
void function CampaignEnemyMultiplier_ArkLifeboatCombat( entity npc, entity player, string phase, bool holdPost )
{
	if ( !IsValid( npc ) || !IsAlive( npc ) || !IsValid( player ) || !IsAlive( player )
		|| GetMapName() != "sp_s2s" || GetCurrentStartPointIndex() < 19 || GetCurrentStartPointIndex() > 20
		|| ( phase != "ark_fixed_hall" && phase != "ark_lifeboat_guards" ) || player.IsTitan() ) return
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
			{
				CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ArkLifeboatCombat" )
				npc.Destroy()
			}
		}
	)
	npc.SetLookDistOverride( 2600 )
	if ( holdPost )
	{
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
		npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
		npc.AssaultSetGoalRadius( 16 )
		npc.AssaultSetFightRadius( 32 )
		npc.AssaultSetArrivalTolerance( 16 )
		npc.AssaultPoint( npc.GetOrigin() )
	}
	else
	{
		npc.AssaultSetGoalRadius( 160 )
		npc.AssaultSetFightRadius( 900 )
		npc.AssaultSetArrivalTolerance( 128 )
	}
	npc.LockEnemy( player )
	printt( "[CampaignArkLifeboats] pilot_locked npc", npc.GetEntIndex(), "phase", phase, "hold", holdPost )
	bool held = true
	while ( IsValid( npc ) && IsAlive( npc ) && IsValid( player ) && IsAlive( player ) && !player.IsTitan()
		&& !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		if ( false || player.IsWeaponDisabled() )
		{
			npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = true
		}
		else if ( held )
		{
			npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = false
		}
		wait 0.25
	}
}
// END ARK LIFEBOAT DEFENDERS

array<vector> function CampaignEnemyMultiplier_ArkMaltaTrialAnchors( int stage, int group )
{
	if ( stage == 8 )
		// introGuys1, react1/2 and pistolGuys; excludes rack runners and lift actors.
		return [ <2100.38,-7733.18,-1744>, <2114.06,-7239.09,-1568>, <2101.02,-7348.13,-1568>,
			<2565.4,-7792.08,-1696>, <2507.99,-7861.51,-1696>, <2497.25,-7453.83,-1696>,
			<1951.99,-6591.08,-1744>, <1711.64,-6339.78,-1696>, <1750.18,-6220.39,-1695.99>, <1616.75,-6682.31,-1744> ]
	if ( stage == 9 && group == 1 )
		// malta_gunGuys1: ordinary crew positions only, never the attached gunner.
		return [ <1756,-5412,-24>, <1756,-5724,-24>, <1447.44,-5459.08,-112>, <1450.53,-5677.11,-112> ]
	if ( stage == 9 && group == 2 )
		return [ <1756,-4188,-24>, <1289.89,-4032.19,-112>, <1450.53,-4141.11,-112>, <1756,-3876,-24> ]
	if ( stage == 9 && group == 3 )
		return [ <1284.68,-2497,-111.999>, <1756,-2652,-24>, <1450.53,-2605.11,-112>, <1756,-2340,-24> ]
	if ( stage == 11 )
		// Spread across gear-up floor, backup1 platforms and backup2 floor.
		return [ <1051.71,1029.18,-507.75>, < -336,3008,-320>, <338.765,3680.09,-256.001>, <171.908,3563.02,-512.001> ]
	if ( stage == 12 )
		// Upper backup2/3 catwalks; no bridge actors or breach-animation positions.
		return [ <616.68,5968.87,255.999>, <616.68,4432.87,255.999>, <616.68,5208.87,255.999>,
			<451.786,4443.38,256>, <515.786,4443.38,256>, <579.786,4443.38,256> ]
	return []
}

entity function CampaignEnemyMultiplier_ArkMaltaMover()
{
	array<entity> models = GetEntArrayByScriptName( "maltaTemplate" )
	if ( models.len() != 1 || !IsValid( models[0] ) )
		return null
	// ShipTemplateSetup creates this parent; __SpawnCapShipGeneric reuses it.
	entity mover = models[0].GetParent()
	// CreateScriptMover actually creates script_mover_lightweight. Verified live:
	// GEO_CHUNK_BACK -> maltaTemplate -> lightweight mover. Accept both native
	// mover classes; every spawn still requires its floor to share this parent.
	if ( !IsValid( mover ) || ( mover.GetClassName() != "script_mover"
		&& mover.GetClassName() != "script_mover_lightweight" ) )
		return null
	return mover
}

vector function CampaignEnemyMultiplier_ArkShipPoint( entity mover, vector delta )
{
	// Same right/forward/up convention and quarter-unit clearance as SpawnOnShip.
	return mover.GetOrigin() + mover.GetRightVector() * delta.x
		+ mover.GetForwardVector() * delta.y + mover.GetUpVector() * ( delta.z + 0.25 )
}

vector function CampaignEnemyMultiplier_ArkShipRelative( entity mover, vector point )
{
	vector delta = point - mover.GetOrigin()
	return <DotProduct( delta, mover.GetRightVector() ), DotProduct( delta, mover.GetForwardVector() ), DotProduct( delta, mover.GetUpVector() )>
}

bool function CampaignEnemyMultiplier_ArkShipSupport( entity support, entity mover )
{
	// Bounded parent walk; unrelated/world geometry and unknown supports fail closed.
	for ( int depth = 0; depth < 8 && IsValid( support ); depth++ )
	{
		if ( support == mover )
			return true
		support = support.GetParent()
	}
	return false
}

vector ornull function CampaignEnemyMultiplier_ArkShipFloor( vector requested, entity ignore, entity mover )
{
	TraceResults floor = TraceLine( requested + <0,0,48>, requested - <0,0,64>,
		ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	if ( floor.startSolid || floor.fraction >= 1.0 || floor.surfaceNormal.z < 0.65
		|| fabs( requested.z - floor.endPos.z ) > 32.0
		|| !CampaignEnemyMultiplier_ArkShipSupport( floor.hitEnt, mover ) )
		return null
	return floor.endPos
}

bool function CampaignEnemyMultiplier_ArkFlag( string name )
{
	// Some gun-fight flags are initialized in the native phase's Main function.
	// FlagExists is dynamically typed in the engine; return bool literals so
	// its var type cannot leak through && into this typed function's return.
	if ( FlagExists( name ) && Flag( name ) )
		return true
	return false
}

void function CampaignEnemyMultiplier_ArkMaltaTrial()
{
	thread CampaignEnemyMultiplier_ArkMaltaBatch( 8, 0, "malta_introGuys2_spawned", "MaltaBayLiftGuySpawn" )
	thread CampaignEnemyMultiplier_ArkMaltaBatch( 9, 1, "malta_gunGuys1React", "malta_gun1Clear" )
	thread CampaignEnemyMultiplier_ArkMaltaBatch( 9, 2, "malta_gunGuys2React", "malta_gun2Clear" )
	thread CampaignEnemyMultiplier_ArkMaltaBatch( 9, 3, "malta_gunGuys3React", "malta_gun3Clear" )
	thread CampaignEnemyMultiplier_ArkMaltaBatch( 11, 0, "MaltaLandedInHangar", "HangarFinished" )
	thread CampaignEnemyMultiplier_ArkMaltaBatch( 12, 0, "HangarFinished", "StartingBreach" )
}

void function CampaignEnemyMultiplier_ArkMaltaBatch( int stage, int group, string readyFlag, string endFlag )
{
	string phase = "ark_malta_" + stage
	array<vector> anchors = CampaignEnemyMultiplier_ArkMaltaTrialAnchors( stage, group )
	while ( GetCurrentStartPointIndex() < stage && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
		wait 0.5
	if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		printt( "[CampaignArkShip] event=section_skipped phase", phase, "group", group, "candidates", anchors.len() )
		return
	}
	// Each seat has its own outcome. A blocked/failed seat never consumes another
	// seat's opportunity. Whole-section time budget, no infinite replenishment.
	array<bool> consumed
	array<string> reasons
	for ( int index = 0; index < anchors.len(); index++ )
	{
		consumed.append( false )
		reasons.append( "not_attempted" )
	}
	float deadline = Time() + 240.0
	int attempts = 0
	int spawned = 0
	string blocked = "none"
	int budget = anchors.len()
	// REMOVE 23845 only. Keep the ship-local indices and armories intact.
	if ( stage == 12 && group == 0 && budget > 2 )
	{
		consumed[2] = true
		reasons[2] = "removed_23845"
		budget--
	}
	printt( "[CampaignArkShip] event=armed phase", phase, "group", group, "budget", budget, "timeout=240 live_cap=4" )
	while ( attempts < budget && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && !CampaignEnemyMultiplier_ArkFlag( endFlag ) )
	{
		array<entity> players = GetPlayerArray()
		entity mover = CampaignEnemyMultiplier_ArkMaltaMover()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] )
			|| !IsValid( mover ) || !CampaignEnemyMultiplier_ArkFlag( readyFlag ) )
		{
			blocked = !IsValid( mover ) ? "ship_unavailable" : "player_or_event_not_ready"
			wait 0.5
			continue
		}
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() || !player.IsOnGround()
			|| CampaignEnemyMultiplier_ArkShipFloor( player.GetOrigin(), player, mover ) == null )
		{
			blocked = "player_not_ready_on_ship"
			wait 0.5
			continue
		}
		blocked = "none"
		for ( int index = 0; index < anchors.len(); index++ )
		{
			if ( consumed[index] )
				continue
			if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) || CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 4
				|| CampaignEnemyMultiplier_ContinuedHostiles( player, player.GetOrigin(), 1800.0 ) >= CampaignEnemyMultiplier_ArkPressureLimit( stage ) )
			{
				reasons[index] = "combat_capacity"
				continue
			}
			// Resolve again on each attempt; never retain world points across waits.
			vector localPlayer = CampaignEnemyMultiplier_ArkShipRelative( mover, player.GetOrigin() )
			if ( !CampaignEnemyMultiplier_ArkRouteAllows( stage, anchors[index], localPlayer ) )
			{
				reasons[index] = "outside_forward_route"
				continue
			}
			vector requested = CampaignEnemyMultiplier_ArkShipPoint( mover, anchors[index] )
			float range = Distance( requested, player.GetOrigin() )
			if ( range < 256.0 || range > ( stage == 12 ? 1200.0 : 1800.0 ) )
			{
				reasons[index] = "outside_spawn_range"
				continue
			}
			vector ornull ground = CampaignEnemyMultiplier_ArkShipFloor( requested, player, mover )
			if ( ground == null )
			{
				reasons[index] = "ship_floor_rejected"
				continue
			}
			vector origin = expect vector( ground ) + <0,0,4>
			TraceResults hull = TraceHull( origin, origin + <0,0,1>, < -16,-16,0>, <16,16,72>,
				player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
			if ( hull.startSolid || hull.fraction < 1.0 || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 112.0 ) )
			{
				reasons[index] = "occupied_or_hull_blocked"
				continue
			}
			CampaignEnemySpawnDiagnostic view = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
			if ( view.inFOV && view.hasLOS )
			{
				reasons[index] = "visible"
				continue
			}
			string anchor = phase + "_" + group + "_" + index
			printt( "[CampaignArkShip] event=dispatch anchor", anchor,
				"blueprint", anchors[index], "world", origin, "mover", mover.GetEntIndex(),
				"ship_origin", mover.GetOrigin(), "ship_angles", mover.GetAngles() )
			entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_soldier", TEAM_IMC,
				origin, mover.GetAngles(), "mp_weapon_hemlok", "", "", phase, anchor, requested, false )
			consumed[index] = true
			attempts++
			if ( IsValid( npc ) )
			{
				npc.EnableNPCFlag( NPC_NO_MOVING_PLATFORM_DEATH )
				CampaignEnemyMultiplier_ArkRegisterActor( npc, anchor, stage == 12 )
				CampaignEnemyMultiplier_RecordExtra( npc, phase )
				reasons[index] = "spawned"
				spawned++
				thread CampaignEnemyMultiplier_ArkMaltaCombat( npc, player, mover, phase, anchor, endFlag, anchors[index] )
				thread CampaignEnemyMultiplier_ArkMaltaTrialObserve( npc, player, mover, phase, anchor, endFlag )
			}
			else
			{
				reasons[index] = "spawn_failed"
				printt( "[CampaignArkShip] event=spawn_failed anchor", anchor )
			}
			break // At most one dispatch this tick; refresh all state before the next.
		}
		wait 0.75
	}
	for ( int index = 0; index < anchors.len(); index++ )
		printt( "[CampaignArkShip] event=candidate_result anchor", phase + "_" + group + "_" + index,
			"blueprint", anchors[index], "result", reasons[index], "section_blocker", blocked )
	printt( "[CampaignArkShip] event=batch_finished phase", phase, "group", group,
		"spawned", spawned, "attempted", attempts, "budget", budget, "stage", GetCurrentStartPointIndex() )
}

void function CampaignEnemyMultiplier_ArkMaltaCombat( entity npc, entity player, entity mover, string phase, string anchor, string endFlag, vector post )
{
	table state = expect table( npc.s )
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc, anchor )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
			{
				printt( "[CampaignArkShip] event=cleanup anchor", anchor )
				CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ArkMaltaCombat" )
				npc.Destroy()
			}
		}
	)
	bool defender = phase == "ark_malta_12"
	if ( defender )
	{
		// Same combat-capable post policy as Beacon; update its world goal from
		// ship space below. Never parent, freeze, teleport or replace the actor.
		npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
		npc.EnableNPCFlag( NPC_AIM_DIRECT_AT_ENEMY )
		npc.AssaultSetGoalRadius( 16 )
		npc.AssaultSetFightRadius( 32 )
		npc.AssaultSetArrivalTolerance( 16 )
	}
	int unsupported = 0
	bool focused = false
	bool held = false
	bool postSet = false
	vector lastPost = npc.GetOrigin()
	while ( IsValid( mover ) && IsValid( player ) && IsAlive( player ) && !player.IsTitan()
		&& !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) && !CampaignEnemyMultiplier_ArkFlag( endFlag ) )
	{
		if ( false )
		{
			wait 0.5
			continue
		}
		if ( CampaignEnemyMultiplier_ArkShipFloor( npc.GetOrigin(), npc, mover ) == null ) unsupported++
		else unsupported = 0
		if ( unsupported >= 6 ) // Three seconds of support loss, not a single trace miss.
		{
			printt( "[CampaignArkShip] event=abort reason=lost_ship_floor anchor", anchor )
			return
		}
		if ( player.IsWeaponDisabled() )
		{
			if ( !held ) npc.EnableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = true
			wait 0.5
			continue
		}
		if ( npc.IsOnGround() && unsupported == 0 )
		{
			if ( held ) npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			held = false
			if ( !focused )
			{
				npc.SetLookDistOverride( 2600 )
				npc.LockEnemy( player )
				focused = true
			}
			if ( defender )
			{
				vector worldPost = CampaignEnemyMultiplier_ArkShipPoint( mover, post )
				if ( !postSet || Distance( worldPost, lastPost ) >= 16.0 )
				{
					npc.AssaultPoint( worldPost )
					lastPost = worldPost
					postSet = true
				}
				if ( expect bool( state.campaignArkGuarded ) && Distance( npc.GetOrigin(), player.GetOrigin() ) <= 1100.0 )
				{
					TraceResults sight = TraceLine( player.EyePosition(), npc.EyePosition(), player,
						TRACE_MASK_BLOCKLOS, TRACE_COLLISION_GROUP_NONE )
					if ( !sight.startSolid && ( sight.fraction >= 0.99 || sight.hitEnt == npc ) )
					{
						state.campaignArkGuarded = false
						printt( "[CampaignArkShip] event=defender_engaged reason=player_sight anchor", anchor )
					}
				}
			}
		}
		wait 0.5
	}
	printt( "[CampaignArkShip] event=abort reason=section_or_player_exit anchor", anchor )
}

void function CampaignEnemyMultiplier_ArkMaltaTrialObserve( entity npc, entity player, entity mover, string phase, string anchor, string endFlag )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	// This thread is observation only. Its completion must NEVER delete an NPC.
	vector birthLocal = CampaignEnemyMultiplier_ArkShipRelative( mover, npc.GetOrigin() )
	for ( int sample = 0; sample <= 20; sample++ )
	{
		if ( !IsValid( mover ) || !IsValid( player ) || !IsAlive( player ) || player.IsTitan()
			|| CampaignEnemyMultiplier_ShouldCancelPhase( phase ) || CampaignEnemyMultiplier_ArkFlag( endFlag ) )
			return
		vector relativeOrigin = CampaignEnemyMultiplier_ArkShipRelative( mover, npc.GetOrigin() )
		vector ornull floor = CampaignEnemyMultiplier_ArkShipFloor( npc.GetOrigin(), npc, mover )
		vector ornull goal = NavMesh_ClampPointForHullWithExtents( player.GetOrigin(), HULL_HUMAN, <96,96,96> )
		bool reachable = false
		if ( goal != null )
			reachable = NavMesh_IsPosReachableForAI( npc, expect vector( goal ) )
		// Navigation failure is evidence, not an instruction to freeze/teleport.
		if ( sample == 0 || sample % 5 == 0 || floor == null )
			printt( "[CampaignArkShip] event=sample anchor", anchor, "second", sample, "npc", npc.GetEntIndex(),
				"ship_origin", mover.GetOrigin(), "ship_angles", mover.GetAngles(),
				"npc_world", npc.GetOrigin(), "npc_local", relativeOrigin, "relative_displacement", Distance( relativeOrigin, birthLocal ),
				"ship_floor", floor != null, "grounded", npc.IsOnGround(), "goal_nav", goal != null,
				"reachable", reachable, "health", npc.GetHealth() )
		if ( sample < 20 )
			wait 1.0
	}
	printt( "[CampaignArkShip] event=observation_finished actor_retained=true anchor", anchor )
}

// Do not "repair" an unusable point by moving every soldier onto a nearby ledge.
// A fixed position must agree with both collision surfaces and tight human nav.
vector ornull function CampaignEnemyMultiplier_ContinuedGround( vector requested, entity player )
{
	vector ornull nav = NavMesh_ClampPointForHullWithExtents( requested, HULL_HUMAN, <96, 96, 64> )
	if ( nav == null )
		return null
	vector ground = expect vector( nav )
	if ( Distance2DSqr( ground, requested ) > 9216 || fabs( ground.z - requested.z ) > 48.0 )
		return null
	TraceResults visual = TraceLine( ground + <0, 0, 64>, ground - <0, 0, 96>,
		player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	TraceResults support = TraceLine( ground + <0, 0, 64>, ground - <0, 0, 96>,
		player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	if ( visual.fraction >= 1.0 || support.fraction >= 1.0 )
		return null
	if ( visual.surfaceNormal.z < 0.65 || support.surfaceNormal.z < 0.65
		|| fabs( visual.endPos.z - support.endPos.z ) > 20.0
		|| fabs( ground.z - visual.endPos.z ) > 24.0 )
		return null
	return ground
}

void function CampaignEnemyMultiplier_ContinuedWatchGround( entity npc, string anchor )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	// Give the hull time to settle, then reject sinking/floating actors once.
	// There is no restoring, teleporting or respawn loop.
	wait 0.65
	for ( int check = 0; check < 4; check++ )
	{
		vector origin = npc.GetOrigin()
		if ( GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() == 14 )
		{
			if ( CampaignEnemyMultiplier_BeaconClimbGround( origin, npc ) == null )
			{
				CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ContinuedWatchGround" )
				npc.Destroy()
				return
			}
			wait 0.40
			continue
		}
		TraceResults floor = TraceLine( origin + <0, 0, 64>, origin - <0, 0, 112>,
			npc, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( floor.fraction >= 1.0 || fabs( origin.z - floor.endPos.z ) > 32.0 )
		{
			printt( "[CampaignContinued] rejected settled geometry", anchor, origin )
			CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_ContinuedWatchGround" )
			npc.Destroy()
			return
		}
		wait 0.40
	}
}

int function CampaignEnemyMultiplier_ContinuedHostiles( entity player, vector center, float radius )
{
	int count = 0
	foreach ( entity npc in GetNPCArray() )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || !IsEnemyTeam( player.GetTeam(), npc.GetTeam() ) )
			continue
		if ( Distance2D( npc.GetOrigin(), center ) <= radius && fabs( npc.GetOrigin().z - center.z ) <= 550.0 )
		{
			// A Reaper or Titan contributes more pressure than one grunt.
			string classname = npc.GetClassName()
			count += classname == "npc_titan" ? 6 : ( classname == "npc_super_spectre" ? 4 : 1 )
		}
	}
	return count
}

// BEGIN FOLD ROUTE ADMISSION
// Eight finite plasma drones during the last on-foot escape. Native model,
// weapon and flying AI are already precached by sp_skyway_v1. Never parent an
// NPC to rotating rubble or send a flying actor to a ground-nav destination.
array<string> function CampaignEnemyMultiplier_FoldEscapeDroneAnchors()
{
	return [ "starting_boulder", "floating_island_redirect", "floating_island_grp_2_break_loose", "floating_island_turning", "final_rock_burst_origin" ]
}

bool function CampaignEnemyMultiplier_FoldEscapeDronesEnded()
{
	return GetMapName() != "sp_skyway_v1" || GetCurrentStartPointIndex() > 12
		|| Flag( "final_jump_redirection_01" )
}

vector ornull function CampaignEnemyMultiplier_FoldEscapeDroneSeat( entity player, vector forward, float side )
{
	vector right = Vector( -forward.y, forward.x, 0 )
	vector airBase = player.GetOrigin() + forward * 800.0 + right * side
	foreach ( float height in [ 192.0, 320.0, 448.0 ] )
	{
		vector candidate = airBase + Vector( 0, 0, height )
		TraceResults hull = TraceHull( candidate, candidate + <0,0,1>, < -64,-64,-40>, <64,64,40>,
			player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )
		if ( hull.startSolid || hull.fraction < 1.0 )
			continue
		TraceResults sight = TraceLine( candidate, player.GetOrigin() + <0,0,60>, player,
			TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )
		if ( !sight.startSolid && sight.fraction >= 0.99
			&& CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, 256.0 ) )
			return candidate
	}
	return null
}

void function CampaignEnemyMultiplier_FoldEscapeDroneLifetime( entity drone, entity player, string anchor )
{
	drone.EndSignal( "OnDestroy" )
	drone.EndSignal( "OnDeath" )
	float activeSeconds = 0.0
	while ( !CampaignEnemyMultiplier_FoldEscapeDronesEnded() && activeSeconds < 30.0 )
	{
		if ( !IsValid( player ) || !IsAlive( player ) || player.IsTitan()
			|| Distance( drone.GetOrigin(), player.GetOrigin() ) > 2800.0 )
			break
		wait 0.50
		if ( !false )
			activeSeconds += 0.50
	}
	if ( IsValid( drone ) )
	{
		CampaignEnemyMultiplier_MarkCleanupRequested( drone, "CampaignEnemyMultiplier_FoldEscapeDroneLifetime" )
		printt( "[CampaignFoldDrones] cleanup", anchor, "age", activeSeconds )
		drone.Destroy()
	}
}

void function CampaignEnemyMultiplier_FoldEscapeDrones()
{
	const string phase = "fold_escape_drones"
	array<string> names = CampaignEnemyMultiplier_FoldEscapeDroneAnchors()
	array<bool> spent = [ false, false, false, false, false, false, false, false ]
	int spawned = 0
	int passed = 0
	int blocked = 0
	float activeSeconds = 0.0
	printt( "[CampaignFoldDrones] armed; budget 8; maximum alive 4; stage 12 only" )
	while ( !CampaignEnemyMultiplier_FoldEscapeDronesEnded() && activeSeconds < 180.0 )
	{
		wait 0.50
		if ( CampaignEnemyMultiplier_FoldEscapeDronesEnded() )
			break
		array<entity> players = GetPlayerArray()
		if ( false || GetCurrentStartPointIndex() != 12 || players.len() == 0
			|| !IsValid( players[0] ) || !IsAlive( players[0] ) )
			continue
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() )
			continue
		activeSeconds += 0.50
		vector playerOrigin = player.GetOrigin()
		for ( int slot = 0; slot < spent.len(); slot++ )
		{
			if ( spent[slot] )
				continue
			int group = slot / 2
			entity anchor = GetEntByScriptName( names[group] )
			entity nextAnchor = GetEntByScriptName( names[group + 1] )
			if ( !IsValid( anchor ) || !IsValid( nextAnchor ) )
			{
				spent[slot] = true
				printt( "[CampaignFoldDrones] missing native anchor", names[group], "slot", slot )
				continue
			}
			// This route travels west throughout. Looking back never rearms a pair.
			vector center = anchor.GetOrigin()
			if ( playerOrigin.x < center.x - 600.0 )
			{
				spent[slot] = true
				passed++
				continue
			}
			if ( Distance2D( playerOrigin, center ) > 1600.0 || fabs( playerOrigin.z - center.z ) > 1800.0
				|| CampaignEnemyMultiplier_GetLivePhaseCount( phase ) >= 4
				|| !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
				continue
			vector forward = nextAnchor.GetOrigin() - center
			forward.z = 0
			if ( Length( forward ) < 64.0 )
				continue
			forward = Normalize( forward )
			vector ornull air = CampaignEnemyMultiplier_FoldEscapeDroneSeat( player, forward, slot % 2 == 0 ? -600.0 : 600.0 )
			if ( air == null )
			{
				blocked++
				continue
			}
			vector origin = expect vector( air )
			string id = "fold_escape_pair" + group + "_" + slot
			entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_drone", TEAM_IMC, origin, <0,0,0>,
				"", "npc_drone_plasma", "", phase, id, origin, true, false )
			spent[slot] = true
			if ( IsValid( drone ) )
			{
				CampaignEnemyMultiplier_RecordExtra( drone, phase )
				drone.SetThinkEveryFrame( true )
				drone.SetLookDistOverride( 3000 )
				drone.LockEnemy( player )
				thread CampaignEnemyMultiplier_FoldEscapeDroneLifetime( drone, player, id )
				spawned++
				printt( "[CampaignFoldDrones] spawned", id, "origin", origin, "player", playerOrigin )
			}
			break // at most one birth per half-second; no replenishment
		}
		if ( !spent.contains( false ) )
			break
	}
	printt( "[CampaignFoldDrones] finished; spawned", spawned, "passed", passed, "blocked checks", blocked )
}

// Ordered centers from the accepted Fold marks. Route progress is gameplay
// policy, independent of development breadcrumbs, camera aim and pause length.
array<vector> function CampaignEnemyMultiplier_FoldRoute( string phase )
{
	if ( phase == "fold_smart" )
		return [ < -10957,-7980,3521>, < -10454,-7967,3628>, < -9954,-7392,3648>,
			< -8651,-5747,3776>, < -8180,-5053,3904>, < -7588,-4177,4099>,
			< -6641,-3644,4045>, < -5868,-4461,4000>, < -6278,-6937,3409>,
			< -6705,-7766,3632>, < -6374,-8487,3632>, < -5827,-7738,3634>,
			< -5485,-8060,3631>, < -4976,-8236,3632>, < -1061,-9688,3358>,
			< -146,-9843,3361>, <836,-9277,3423>, <1581,-8892,3426> ]
	if ( phase == "fold_bridge" )
		return [ <836,-9277,3423>, <1581,-8892,3426>, <2357,-8630,3280>,
			<2978,-7397,3384>, <3340,-6732,3360>, <4132,-6270,3337> ]
	if ( phase == "fold_reunion" )
		return [ <2978,-7397,3384>, <3340,-6732,3360>, <4132,-6270,3337>, <6794,-5372,3385> ]
	if ( phase == "fold_hill_foot" )
		return [ <2978,-7397,3384>, <3340,-6732,3360>, <4132,-6270,3337>, <6794,-5372,3385>, <5779,-4213,3038>,
			<6360,-2799,2907>, <6412,-2638,2840>, <7877,-3081,2932>, <8249.83,-2275.08,3110.39> ]
	return []
}

float function CampaignEnemyMultiplier_FoldRouteProgress( vector point, array<vector> route )
{
	float nearest = 1000000000.0
	float progress = -1.0
	float walked = 0.0
	for ( int i = 0; i + 1 < route.len(); i++ )
	{
		vector delta = route[i + 1] - route[i]
		float lengthSquared = DotProduct( delta, delta )
		if ( lengthSquared <= 1.0 ) continue
		float length = Distance( route[i], route[i + 1] )
		float fraction = max( 0.0, min( 1.0, DotProduct( point - route[i], delta ) / lengthSquared ) )
		vector projected = route[i] + delta * fraction
		float distanceSquared = DistanceSqr( point, projected )
		if ( distanceSquared < nearest )
		{
			nearest = distanceSquared
			progress = walked + length * fraction
		}
		walked += length
	}
	// Unknown/off-route positions cannot authorize a birth on a nearby corridor.
	if ( nearest > 589824.0 ) return -1.0 // 768 units from the surveyed route.
	return progress
}

string function CampaignEnemyMultiplier_FoldLightClass( int slot )
{
	return slot % 2 == 0 ? "npc_spectre" : "npc_soldier"
}

int function CampaignEnemyMultiplier_FoldNearbyLimit( int authoredLimit, string phase )
{
	// Smart Pistol kills clear small packs almost immediately. Leave more room
	// for the accepted marks without changing the campaign-wide live ceiling.
	// The bridge follow-ups had a lower limit than their opening groups and
	// missed their route window while the opening actors were still fighting.
	if ( phase == "fold_bridge" || phase == "fold_reunion" ) return 20
	if ( authoredLimit < 10 ) return 16
	return authoredLimit + 6
}

int function CampaignEnemyMultiplier_FoldAdmissionStage( string phase, int authoredStage )
{
	// Entry marks straddle checkpoint boundaries. Prepare hidden ahead seats
	// during the preceding combat section, keeping the original cleanup phase.
	if ( phase == "fold_bridge" && authoredStage == 3 ) return 2
	if ( phase == "fold_reunion" && authoredStage == 4 ) return 3
	return authoredStage
}

void function CampaignEnemyMultiplier_FoldHoldPost( entity npc, vector origin )
{
	// Valid floor/nav, but archived reachability to the Pilot was limited.
	// Defend that exact floor instead of requesting an unreachable pursuit goal.
	npc.DisableNPCFlag( NPC_ALLOW_PATROL | NPC_ALLOW_INVESTIGATE | NPC_USE_SHOOTING_COVER | NPC_ALLOW_FLEE )
	npc.SetLookDistOverride( 2600 )
	npc.AssaultSetGoalRadius( 16 )
	npc.AssaultSetFightRadius( 32 )
	npc.AssaultSetArrivalTolerance( 16 )
	npc.AssaultPoint( origin )
}

bool function CampaignEnemyMultiplier_FoldCallClosed()
{
	if ( GetMapName() != "sp_skyway_v1" || GetCurrentStartPointIndex() > 4 || Flag( "EyeInserted" ) ) return true
	array<entity> players = GetPlayerArray()
	if ( players.len() > 0 && IsValid( players[0] ) )
	{
		entity player = players[0]
		if ( player.IsTitan() || ( Flag( "AcceptEye" ) && player.IsWeaponDisabled() ) ) return true
	}
	// AcceptEye is set when BT is requested, before the hotdrop. Surviving
	// defenders must remain during that wait, not vanish when the call starts.
	return false
}

bool function CampaignEnemyMultiplier_FoldCallSafeSeat( vector point )
{
	entity landing = GetEntByScriptName( "bt_titanfall_ref" )
	if ( !IsValid( landing ) ) return false
	vector center = landing.GetOrigin()
	if ( Distance2D( point, center ) < 650.0 ) return false
	// Reserve the forward-facing boarding approach as well as the landing disc.
	vector facing = AnglesToForward( landing.GetAngles() )
	float along = max( 0.0, min( 1100.0, DotProduct( point - center, facing ) ) )
	vector nearest = center + facing * along
	return Distance2D( point, nearest ) >= 240.0
}

void function CampaignEnemyMultiplier_FoldCallPerimeterBeats()
{
	// Eight floors verified by the bounded 19:39 October 4 engine probe. Cliff,
	// solid-rock, unsupported and boarding-lane samples were excluded.
	thread CampaignEnemyMultiplier_FoldBeat( "fold_reunion", "fold_call_perimeter", 4,
		<5350,-5950,3450>, 1850.0, 650.0,
		[ <4591.66,-5718.13,3373.2>, <5369.44,-6495.38,3455.96>, <5774.71,-6317.78,3549.89>,
		  <6067.53,-6101.18,3562.53>, <6174.71,-5701.18,3493.72>, <4681.89,-5333.78,3360.48>,
		  <4274.71,-5701.18,3357.07>, <4824.71,-6653.81,3290.37> ], 14, 0.0, false, "", true )
}

void function CampaignEnemyMultiplier_FoldDecemberMarks()
{
	// December 13 playtest ADD marks (25540-25572) along the on-foot ridge from
	// BT Reunion approach down toward Titan Hill. Uses fold_hill_foot at minStage 4
	// with wider trigger radii so all seats pre-spawn while the player is still
	// occluded inside the SP4 corridor, and cancels automatically on Titan embark.
	// 25546/25549/25559 are gently spaced >=130u from neighbors/hull edges.
	thread CampaignEnemyMultiplier_FoldBeat( "fold_hill_foot", "fold_marks_25540_25549", 4,
		<4750, -6050, 3410>, 1900.0, 650.0,
		[ <4957.32, -5799.79, 3432.56>, <4780.47, -6081.41, 3415.79>,
		  <4660.0, -5975.0, 3390.0>, <4693.33, -6244.54, 3396.53>,
		  <4835.0, -6215.0, 3412.0> ], 20, 0.0, false, "" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_hill_foot", "fold_marks_25552_25565", 4,
		<5350, -5950, 3450>, 2400.0, 650.0,
		[ <5720.97, -5626.48, 3519.15>, <5498.19, -5765.16, 3527.82>,
		  <6519.37, -5446.86, 3386.21>, <6578.82, -5603.0, 3416.66>,
		  <6337.36, -5649.63, 3460.39>, <6120.0, -5550.0, 3490.0>,
		  <6642.3, -5213.76, 3355.03>, <6550.79, -4960.18, 3333.81> ], 20, 0.0, false, "" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_hill_foot", "fold_marks_25570_25572", 4,
		<6200, -4550, 3150>, 1800.0, 650.0,
		[ <6136.2, -4328.67, 3066.47>, <6191.75, -4519.54, 3127.13>,
		  <6220.41, -4702.65, 3181.96> ], 18, 0.0, false, "" )
}

void function CampaignEnemyMultiplier_FoldRecoveredBeats()
{
	// September 6 marks previously omitted solely for limited reachability.
	// These 14 valid, settled floors are stationary posts, not mobile spawns.
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_anchored_9827", 1,
		< -9363,-6817,3650>, 1400.0, 650.0,
		[ < -9362.91,-6816.65,3650.34> ], 10, 0.0, false, "TRDoorHackable", true )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_anchored_9851_9852", 1,
		< -7228,-3738,4126>, 1400.0, 550.0,
		[ < -7183.38,-3723.19,4124.31>, < -7273.91,-3753.38,4128.03> ], 10, 0.0, false, "TRDoorHackable", true )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_anchored_9872_9873_9874_9876_9879_9882_9883", 1,
		< -6040,-5820,3420>, 1800.0, 750.0,
		[ < -5958.94,-5918.86,3415.39>, < -6303.29,-5928.11,3424.69>, < -6032.27,-6236.26,3424.69>,
		  < -6106.85,-5492.77,3415.39>, < -5801.67,-6232.07,3424.69>, < -6011.21,-5409.08,3415.39>,
		  < -5856.92,-5796.49,3415.39> ], 12, 0.0, false, "TRDoorHackable", true )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_anchored_9918_9919_9920", 1,
		< -1078,-9867,3358>, 1400.0, 650.0,
		[ < -841.919,-10066,3360.13>, < -1201.69,-9873.47,3357.58>, < -1191.29,-9660.7,3357.57> ], 12, 0.0, false, "TRDoorHackable", true )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_reunion", "fold_anchored_9997", 4,
		<4243,-6070,3386>, 1500.0, 550.0,
		[ <4242.9,-6069.78,3385.61> ], 8, 0.0, false, "", true )
	// These 23 initially GREEN marks failed because the test actor died before
	// settle, or the seat was occupied. That is not a failed surface test. Treat
	// them as candidates, with all live floor/hull/occupancy/route guards intact.
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9822_9825_9831", 1,
		< -9800,-7270,3648>, 1450.0, 550.0,
		[ < -10178,-7469.94,3648.03>, < -9728.63,-7345.44,3648.03>, < -9557.92,-7147.11,3648.03> ], 10, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9836_9837", 1,
		< -8760,-5498,3780>, 1450.0, 550.0,
		[ < -8466.94,-5671.29,3775.03>, < -9053.66,-5325.98,3785> ], 10, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9841", 1,
		< -8591,-4710,3904>, 1400.0, 550.0,
		[ < -8591.27,-4710.31,3904.03> ], 10, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9846_9862", 1,
		< -7125,-3850,4100>, 1500.0, 550.0,
		[ < -7377.56,-4380.26,4080.03>, < -6872.87,-3318.4,4124.31> ], 12, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9878_9886", 1,
		< -6330,-6580,3425>, 1400.0, 650.0,
		[ < -6297.24,-6401.04,3424.69>, < -6364.59,-6763.65,3424.69> ], 10, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9895", 1,
		< -6718,-7565,3632>, 1250.0, 550.0,
		[ < -6717.75,-7564.76,3632.03> ], 10, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_smart", "fold_retry_9924_9928_9932_9937", 1,
		<0,-9560,3380>, 2000.0, 650.0,
		[ < -1456.68,-9811.56,3357.58>, <302.259,-9918.06,3360.95>, <686.755,-9394.01,3421.57>, <1250.94,-9055.33,3424.03> ], 12, 0.0, false, "TRDoorHackable" )
	thread CampaignEnemyMultiplier_FoldBeat( "fold_bridge", "fold_retry_9953_9960_9962_9965_9968_9973_9976_9979", 3,
		<3060,-7670,3340>, 1550.0, 550.0,
		[ <2749.22,-8244.73,3199.66>, <3383.11,-7951.32,3374.17>, <2680.99,-7533.68,3295.28>, <2728.23,-7271.38,3381.99>,
		  <2961.45,-7220.04,3423.88>, <3161.17,-7081.85,3425.58>, <3509.29,-7051.53,3359.63>, <3357.31,-6707.09,3359.54> ], 14, 0.0, false, "" )
}

void function CampaignEnemyMultiplier_FoldWatchGround( entity npc, string anchor, vector birthOrigin )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	// Birth validation only: a running actor stepping off a ledge is no longer
	// evidence of a bad spawn. The shared check was deleting moving defenders.
	int unsupported = 0
	wait 0.65
	for ( int check = 0; check < 4; check++ )
	{
		vector origin = npc.GetOrigin()
		if ( Distance2D( origin, birthOrigin ) > 48.0 ) return
		TraceResults floor = TraceLine( origin + <0,0,16>, origin - <0,0,112>,
			npc, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( !floor.startSolid && floor.fraction < 1.0 && fabs( origin.z - floor.endPos.z ) <= 32.0 ) return
		unsupported++
		if ( unsupported >= 3 )
		{
			printt( "[CampaignFold] rejected stationary birth support", anchor, origin )
			CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_FoldWatchGround" )
			npc.Destroy()
			return
		}
		wait 0.40
	}
}

void function CampaignEnemyMultiplier_FoldBeat(
	string phase, string anchorSet, int minimumStage, vector center,
	float radius, float heightTolerance, array<vector> origins, int maximumNearby,
	float delay, bool reinforcement, string requiredFlag, bool stationary = false
)
{
	// Corridor and outdoor call-area defenders wait at their own posts; they
	// must not all charge the previous room before the player reaches them.
	if ( phase == "fold_reunion" ) stationary = true
	array<vector> route = CampaignEnemyMultiplier_FoldRoute( phase )
	array<float> seatProgress
	array<int> pending
	for ( int slot = 0; slot < origins.len(); slot++ )
	{
		seatProgress.append( CampaignEnemyMultiplier_FoldRouteProgress( origins[slot], route ) )
		pending.append( slot )
	}
	float furthest = -1.0
	float readyTime = -1.0
	int nearbyLimit = CampaignEnemyMultiplier_FoldNearbyLimit( maximumNearby, phase )
	int admissionStage = CampaignEnemyMultiplier_FoldAdmissionStage( phase, minimumStage )
	int spawned = 0
	int passed = 0
	int badFloor = 0
	int badHull = 0
	int reserved = 0
	int tooClose = 0
	int spawnFailed = 0
	int densityWaits = 0
	int capacityWaits = 0
	int occupiedWaits = 0
	int visibleWaits = 0
	while ( pending.len() > 0 && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		wait 0.25
		if ( CampaignEnemyMultiplier_ShouldCancelPhase( phase ) ) break
		// All call-area births are prepared beforehand. No new encirclement
		// appears behind the Pilot while BT is falling or waiting for boarding.
		if ( phase == "fold_reunion" && Flag( "AcceptEye" ) ) break
		if ( false || GetCurrentStartPointIndex() < admissionStage ) continue
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) ) continue
		entity player = players[0]
		if ( !IsAlive( player ) || player.IsTitan() ) break
		if ( player.IsWeaponDisabled() ) continue
		if ( requiredFlag != "" && !Flag( requiredFlag )
			&& !( phase == "fold_smart" && GetCurrentStartPointIndex() >= 2 ) ) continue
		float progress = CampaignEnemyMultiplier_FoldRouteProgress( player.GetOrigin(), route )
		if ( progress < 0.0 ) continue
		furthest = max( furthest, progress )
		// Prune before all delay/capacity/occupancy/visibility waits. Once passed,
		// a seat never reopens when the player stops, turns around or backtracks.
		for ( int index = pending.len() - 1; index >= 0; index-- )
		{
			int slot = pending[index]
			if ( seatProgress[slot] < furthest + 128.0 )
			{
				printt( "[CampaignFold] skipped passed seat", anchorSet, "slot", slot, "route", seatProgress[slot], "furthest", furthest )
				pending.remove( index )
				passed++
			}
		}
		if ( pending.len() == 0 ) break
		// Waiting while a seat remains ahead must not consume that mark. The
		// finite seat list, route passage and phase exit bound this controller.
		if ( Distance2D( player.GetOrigin(), center ) > radius + 600.0
			|| fabs( player.GetOrigin().z - center.z ) > heightTolerance ) continue
		if ( readyTime < 0.0 )
		{
			// The old 12/14/22-second follow-ups all missed this fast route.
			// Keep a small gap; occupancy and density still prevent a pile-up.
			readyTime = Time() + ( reinforcement ? min( delay, 2.0 ) : delay )
		}
		if ( Time() < readyTime ) continue
		int nearby = CampaignEnemyMultiplier_ContinuedHostiles( player, center, radius + 250.0 )
		float lastDamage = GetLastDamageTime( player )
		bool alreadyIntense = nearby >= nearbyLimit - 2 && lastDamage >= 0.0 && Time() - lastDamage < 0.75
		if ( nearby >= nearbyLimit || alreadyIntense )
		{
			densityWaits++
			continue
		}
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			capacityWaits++
			continue
		}
		int next = pending[0]
		pending.remove( 0 )
		vector requested = origins[next]
		if ( phase == "fold_reunion" && !CampaignEnemyMultiplier_FoldCallSafeSeat( requested ) )
		{
			reserved++
			printt( "[CampaignFold] reserved BT clearance", anchorSet, "slot", next, requested )
			continue
		}
		// A living actor on a reusable mark is a temporary occupancy wait,
		// not a bad floor/hull. Check before traces that can hit that actor.
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( requested, 112.0 ) )
		{
			occupiedWaits++
			pending.append( next )
			continue
		}
		vector ornull floor = CampaignEnemyMultiplier_ContinuedGround( requested, player )
		if ( floor == null )
		{
			badFloor++
			printt( "[CampaignFold] rejected floor", anchorSet, "slot", next, requested )
			continue
		}
		vector origin = expect vector( floor )
		if ( phase == "fold_reunion" && !CampaignEnemyMultiplier_FoldCallSafeSeat( origin ) )
		{
			reserved++
			continue
		}
		float actualProgress = CampaignEnemyMultiplier_FoldRouteProgress( origin, route )
		if ( actualProgress < furthest + 128.0 )
		{
			passed++
			continue
		}
		if ( Distance2D( player.GetOrigin(), origin ) < 384.0 )
		{
			tooClose++
			continue
		}
		TraceResults hull = TraceHull( origin + <0,0,4>, origin + <0,0,5>, < -16,-16,0>, <16,16,72>,
			player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( hull.startSolid || hull.fraction < 1.0 )
		{
			badHull++
			printt( "[CampaignFold] rejected hull", anchorSet, "slot", next, origin )
			continue
		}
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 112.0 ) )
		{
			occupiedWaits++
			pending.append( next )
			continue
		}
		if ( placement.inFOV && placement.hasLOS )
		{
			visibleWaits++
			pending.append( next )
			continue
		}
		string classname = CampaignEnemyMultiplier_FoldLightClass( next )
		// Both weapons and Spectres are native to this chapter. No heavy classes
		// or new cross-chapter weapon assets are introduced by this pass.
		string weapon = next % 3 == 2 ? "mp_weapon_lmg" : "mp_weapon_hemlok"
		string anchor = anchorSet + "_" + next
		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC( classname, TEAM_IMC,
			origin + <0,0,4>, <0,0,0>, weapon, "", "", phase, anchor, requested, true )
		if ( !IsValid( extra ) )
		{
			spawnFailed++
			continue
		}
		CampaignEnemyMultiplier_RecordExtra( extra, phase )
		thread CampaignEnemyMultiplier_FoldWatchGround( extra, anchor, origin + <0,0,4> )
		if ( stationary )
		{
			CampaignEnemyMultiplier_FoldHoldPost( extra, origin )
			// Only call-area guards: keep pressure on the armed Pilot instead
			// of redirecting their fire into invulnerable, arriving BT.
			if ( phase == "fold_reunion" ) extra.LockEnemy( player )
		}
		else if ( spawned % 3 != 2 )
			thread CampaignEnemyMultiplier_DynamicPressure( extra, phase )
		else
			thread CampaignEnemyMultiplier_EffectArenaStableCombat( extra, phase )
		spawned++
		printt( "[CampaignFold] spawned", anchor, "class", classname, "route", actualProgress, "player_route", furthest )
	}
	printt( "[CampaignFold] beat finished", anchorSet, "spawned", spawned, "requested", origins.len(), "expired", pending.len() )
	// Wait counts are 0.25-second samples, not rejected or deleted NPC counts.
	printt( "[CampaignFold] admission summary", anchorSet, "passed", passed, "floor", badFloor,
		"hull", badHull, "close", tooClose, "reserved_bt", reserved, "spawn_failed", spawnFailed, "nearby_limit", nearbyLimit,
		"density_waits", densityWaits, "capacity_waits", capacityWaits,
		"occupied_waits", occupiedWaits, "visible_waits", visibleWaits )
}
// END FOLD ROUTE ADMISSION

// Each call owns a finite list. Nearby native enemies count toward pressure.
// Follow-up beats wait for room in the fight; walking onward cancels leftovers.
void function CampaignEnemyMultiplier_ContinuedBeat(
	string phase, string anchorSet, int minimumStage, vector center,
	float radius, float heightTolerance, array<vector> origins, int maximumNearby,
	float delay = 0.0, bool reinforcement = false, string requiredFlag = ""
)
{
	// BEGIN FOLD BEAT DISPATCH
	if ( GetMapName() == "sp_skyway_v1" && CampaignEnemyMultiplier_FoldRoute( phase ).len() > 1 )
	{
		CampaignEnemyMultiplier_FoldBeat( phase, anchorSet, minimumStage, center, radius, heightTolerance,
			origins, maximumNearby, delay, reinforcement, requiredFlag )
		return
	}
	// END FOLD BEAT DISPATCH
	bool armed = false
	while ( !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
			&& GetCurrentStartPointIndex() >= minimumStage )
		{
			entity player = players[0]
			if ( !player.IsTitan() && !player.IsWeaponDisabled()
				&& Distance2D( player.GetOrigin(), center ) <= radius
				&& fabs( player.GetOrigin().z - center.z ) <= heightTolerance
				// A direct Smart Pistol checkpoint skips the eye-case pickup
				// that sets TRDoorHackable. SP2 itself proves weapon readiness.
				&& ( requiredFlag == "" || Flag( requiredFlag )
					|| ( phase == "fold_smart" && GetCurrentStartPointIndex() >= 2 ) ) )
			{
				armed = true
				break
			}
		}
		wait 0.25
	}
	if ( !armed )
		return
	float readyTime = Time() + delay
	float deadline = readyTime + ( reinforcement ? 35.0 : 25.0 )
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		pending.append( index )
	int spawned = 0
	while ( pending.len() > 0 && Time() < deadline && !CampaignEnemyMultiplier_ShouldCancelPhase( phase ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		if ( player.IsTitan() || Distance2D( player.GetOrigin(), center ) > radius + 350.0
			|| fabs( player.GetOrigin().z - center.z ) > heightTolerance + 160.0 )
			break
		if ( Time() < readyTime || player.IsWeaponDisabled() )
		{
			wait 0.25
			continue
		}
		int nearby = CampaignEnemyMultiplier_ContinuedHostiles( player, center, radius + 250.0 )
		if ( phase == "beacon_late_arena" && CampaignEnemyMultiplier_BeaconArenaMechAlive() )
		{
			// Hold the old follow-up too, not just October's extra waves.
			deadline += 0.50
			wait 0.50
			continue
		}
		float lastDamage = GetLastDamageTime( player )
		// Do not starve a quiet encounter just because a single bullet landed.
		bool alreadyIntense = nearby >= maximumNearby - 2
			&& lastDamage >= 0.0 && Time() - lastDamage < 0.75
		if ( nearby >= maximumNearby || alreadyIntense )
		{
			wait 0.40
			continue
		}
		int next = pending[0]
		vector requested = origins[next]
		string anchor = anchorSet + "_" + next
		if ( GetMapName() == "sp_beacon" && CampaignEnemyMultiplier_BeaconSurveyNearAlly( requested ) )
		{
			printt( "[CampaignContinued] excluded allied area", anchor )
			pending.remove( 0 )
			continue
		}
		vector ornull safeGround = CampaignEnemyMultiplier_ContinuedGround( requested, player )
		if ( safeGround == null )
		{
			printt( "[CampaignContinued] rejected nav/surface", anchor, requested )
			pending.remove( 0 )
			continue
		}
		vector spawnOrigin = expect vector( safeGround )
		if ( !CampaignEnemyMultiplier_IsSpawnAreaClear( spawnOrigin, 112.0 ) )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.35
			continue
		}
		if ( CampaignEnemyMultiplier_ShouldSkipStaleAnchor( anchor, phase, spawnOrigin, true, false, false ) )
		{
			pending.remove( 0 )
			continue
		}
		CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, spawnOrigin, true )
		if ( placement.movementConfident && placement.traversed && placement.behind )
		{
			printt( "[CampaignContinued] skipped passed position", anchor )
			pending.remove( 0 )
			continue
		}
		if ( reinforcement && placement.inFOV && placement.hasLOS )
		{
			// Pick another entrance while this one is visible; never pop a new
			// follow-up wave into the player's aim or pile onto a living actor.
			pending.remove( 0 )
			pending.append( next )
			wait 0.35
			continue
		}
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			break
		// Only late Beacon gains the new declared mix; other missions unchanged.
		string npcClass = phase == "beacon_late_arena" ? CampaignEnemyMultiplier_BeaconLateSeatClass( anchor, next, false ) : "npc_soldier"
		string weapon = phase == "beacon_late_arena" ? CampaignEnemyMultiplier_BeaconLateWeapon( npcClass, next ) : "mp_weapon_hemlok"
		entity extra = CampaignEnemyMultiplier_SpawnDetachedNPC( npcClass, TEAM_IMC,
			spawnOrigin + <0, 0, 4>, <0, 0, 0>, weapon, "", "", phase,
			anchor, requested, true )
		pending.remove( 0 )
		if ( IsValid( extra ) )
		{
			CampaignEnemyMultiplier_RecordExtra( extra, phase )
			thread CampaignEnemyMultiplier_ContinuedWatchGround( extra, anchor )
			if ( phase == "ark_fixed_hall" )
				thread CampaignEnemyMultiplier_ArkLifeboatCombat( extra, player, phase, false )
			else if ( phase == "beacon_late_arena" )
				thread CampaignEnemyMultiplier_EffectArenaStableCombat( extra, phase )
			else if ( spawned % 3 != 2 )
				thread CampaignEnemyMultiplier_DynamicPressure( extra, phase )
			else
				thread CampaignEnemyMultiplier_EffectArenaStableCombat( extra, phase )
			spawned++
		}
		wait 0.90
		if ( spawned > 0 && spawned % 4 == 0 )
			wait 2.5
	}
	printt( "[CampaignContinued] beat finished", anchorSet, "spawned", spawned,
		"requested", origins.len(), "expired", pending.len() )
}
// Native actor-local lock: applies only to opted-in custom actors on the BT
// walking stages. It never changes BT or any native target relationship.
void function CampaignEnemyMultiplier_BeaconPilotFocus( entity npc, entity player )
{
	int scope = GetCurrentStartPointIndex()
	if ( !IsValid( npc ) || !IsAlive( npc ) || !IsValid( player ) || !IsAlive( player )
		|| GetMapName() != "sp_beacon" || ( scope != 0 && scope != 4 && scope != 13 ) || player.IsTitan() )
		return
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	OnThreadEnd(
		function() : ( npc )
		{
			if ( IsValid( npc ) && IsAlive( npc ) )
				npc.ClearEnemy()
		}
	)
	npc.LockEnemy( player )
	printt( "[CampaignBeaconPilotFocus] locked", npc.GetEntIndex(), "pilot", player.GetEntIndex(), "stage", scope )
	while ( IsValid( npc ) && IsAlive( npc ) && IsValid( player ) && IsAlive( player )
		&& GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() == scope && !player.IsTitan() )
		wait 0.5
}

// Four groups of three along the recorded introductory walk. These are newly
// authored seats backed by October 1 engine floor/nav/hull probes, not lost marks.
void function CampaignEnemyMultiplier_BeaconOctober3OutdoorMarks()
{
	// Accepted mobile and fixed-floor roles are retained. Mobile permission is
	// checked again before releasing an originally non-nav post at close range.
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 0, false, true,
		[ "13349", "13351", "13352", "13353", "13354", "13355", "13356", "13363", "13365", "13366", "13367", "13368", "13369" ],
		[ <13267.4,-9808.79,1063.86>, <13551.7,-9652.32,973.542>, <14230.6,-10026.9,812.669>,
		  <13022,-9581.87,1226.27>, <12452.5,-9863.07,1253.59>, <12370,-9364.76,1096.1>,
		  <12215.6,-9487.61,1152.38>, <11973.1,-8012.98,693.225>, <11485.9,-7842.56,325.009>,
		  <10999,-8110.9,88.7452>, <10455.3,-8808.74,-33.8037>, <9754.17,-7706.15,-195.887>, <9746.06,-7821.38,-197.858> ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 0, true, true,
		[ "13358", "13359", "13360", "13361", "13362", "13364" ],
		[ <12580.6,-8745.51,806.689>, <12246,-8856.98,809.037>, <12404.4,-8289.66,728.566>,
		  <12144.8,-7707.37,691.762>, <12129.2,-7785.58,691.762>, <11353,-8404.26,333.481> ], true )
	// These two accepted marks were explicitly placed after embarking in BT.
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 0, false, true,
		[ "13371", "13372" ], [ <11047.7,-3161.71,-206.706>, <10994.1,-2991.39,-206.355> ], true, false, true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 6, false, false,
		[ "13408" ], [ < -6354.68,-4117.24,1616.45> ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, true, false,
		[ "13414" ], [ < -13962.3,5671.93,1336.03> ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 13, false, true,
		[ "13422" ], [ < -2874.47,-2096.29,1328.03> ], true )
}

void function CampaignEnemyMultiplier_BeaconIntroWalkMarks()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 0, false, true,
		[ "bt_walk_hike_a", "bt_walk_hike_b", "bt_walk_hike_c",
		  "bt_walk_crest_a", "bt_walk_crest_b", "bt_walk_crest_c",
		  "bt_walk_bend_a", "bt_walk_bend_b", "bt_walk_bend_c",
		  "bt_walk_valley_a", "bt_walk_valley_b", "bt_walk_valley_c" ],
		[ <13660,-9900,964.088>, <13900,-9660,909.072>, <14140,-9900,893.451>,
		  <12060,-8910,686.934>, <12540,-9390,1131.2>, <12300,-9390,1100.3>,
		  <10960,-8250,47.747>, <11199.9,-8488.74,256.031>, <11200,-8010,157.432>,
		  <9260,-8150,-197.679>, <9500,-7910,-197.865>, <9500,-8150,-197.448> ], true ) // valley_c moved right per 19048 onto the probed grid floor (was <9740,-8390,-194.388>).
}

void function CampaignEnemyMultiplier_BeaconIntroLifetime( entity npc )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	while ( GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() == 0 && !Flag( "ControlRoomBattleEnded" ) )
	{
		array<entity> players = GetPlayerArray()
		if ( players.len() > 0 && IsValid( players[0] ) && players[0].IsTitan() )
			break
		wait 0.5
	}
	if ( IsValid( npc ) )
	{
		CampaignEnemyMultiplier_MarkCleanupRequested( npc, "CampaignEnemyMultiplier_BeaconIntroLifetime" )
		npc.Destroy()
	}
}

int function CampaignEnemyMultiplier_BeaconIntroBirthState( entity player, vector origin )
{
	CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
	if ( placement.movementConfident && placement.traversed && placement.behind )
		return 2
	return placement.inFOV && placement.hasLOS ? 1 : 0
}

// Successful outdoor probes 12683-12840, reviewed September 25.
// Stage is the forward-route section, not a later backtracking capture stage.
// 12748 duplicates 12738 within 12 units. Failed probes and blank 12808 omitted.
void function CampaignEnemyMultiplier_BeaconOutdoorMarks()
{
	thread CampaignEnemyMultiplier_BeaconControlRoomWaitDrones()
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 4, false, true,
		[ "12683", "12684", "12685", "12686", "12687", "12689", "12690", "12691", "12692", "12693", "12694", "12695", "12696", "12697", "12698", "12699" ],
		[ < 2850.22, -2023.97, 672.031 >,
		  < 3555.85, -1683.23, 670.666 >,
		  < 3422.6, -2115, 668.535 >,
		  < 4132.07, -1966.79, 672.031 >,
		  < 3761.87, -2177.26, 665.834 >,
		  < 1959.98, -761.608, 672.031 >,
		  < 2031.77, -1217.39, 672.055 >,
		  < 1642.46, -1881.93, 672.031 >,
		  < 1892.69, -2204.22, 672.031 >,
		  < 1745.8, -2794.18, 672.031 >,
		  < 1337.65, -2640.74, 672.031 >,
		  < 2625.16, -3078.62, 672.194 >,
		  < 2494.89, -2760.12, 673.546 >,
		  < 2402.37, -3509.3, 672.122 >,
		  < 2609.68, -3300.44, 672.169 >,
		  < 1836.63, -3179.28, 672.031 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 4, true, true,
		[ "12688" ],
		[ < 2089.1, -1604.17, 672.031 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 5, false, false,
		[ "12700", "12701", "12702", "12703", "12707", "12708", "12709" ],
		[ < -2158.94, -1807.48, 1328.03 >,
		  < -2602.39, -1865.77, 1328.03 >,
		  < -2365.77, -2133.42, 1328.03 >,
		  < -2871.01, -1823.22, 1328.03 >,
		  < -4351.74, -2763.26, 1299.03 >,
		  < -4679.23, -2231.74, 1394.37 >,
		  < -4316.22, -1966.63, 1510.14 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 5, true, false,
		[ "12704", "12705", "12706", "12717", "12718", "12722", "12723", "12724" ],
		[ < -3862.83, -2419.94, 1299.03 >,
		  < -3929.47, -2195.42, 1299.03 >,
		  < -3840.56, -2493.45, 1301.03 >,
		  < -4531.63, -3722.67, 1311.03 >,
		  < -4651.53, -3717.01, 1311.03 >,
		  < -4197.39, -4424.41, 1443.58 >,
		  < -4319.92, -3927.98, 1306.2 >,
		  < -4444.16, -3793.81, 1311.03 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 6, false, false,
		[ "12725", "12726", "12727", "12728", "12729", "12730", "12731", "12735", "12736", "12750", "12751", "12754" ],
		[ < -4259.52, -4525.91, 1443.58 >,
		  < -4945.65, -4536.76, 1454.05 >,
		  < -4664.15, -4541.64, 1454.05 >,
		  < -4948.48, -4043.11, 1597.84 >,
		  < -4605.27, -4570.27, 1597.84 >,
		  < -4472.66, -4243.86, 1597.84 >,
		  < -6388.28, -4206.82, 1619.03 >,
		  < -6807.92, -2540.78, 1602.56 >,
		  < -6964.28, -2771.25, 1602.56 >,
		  < -7410.48, -2481.6, 1438.03 >,
		  < -7350.79, -2365.96, 1438.03 >,
		  < -7475.55, -1923.32, 1722 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 6, true, false,
		[ "12738", "12746", "12749", "12755", "12756", "12757", "12758", "12759" ],
		[ < -7444.74, -2149.31, 1722 >,
		  < -7446.33, -2059.45, 1722 >,
		  < -7463.97, -2256.98, 1722 >,
		  < -7103.8, -2358.59, 1574.76 >,
		  < -7241.12, -2705.41, 1572.75 >,
		  < -6680.42, -2630.69, 1602.56 >,
		  < -6875.72, -2571.65, 1602.56 >,
		  < -6952.88, -3086.78, 1602.56 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 7, false, false,
		[ "12760", "12761", "12762", "12763", "12767", "12768", "12769", "12771", "12773", "12774", "12775", "12776", "12777", "12778", "12779" ],
		[ < -9003.73, -2438.68, 1294.37 >,
		  < -8984.61, -2564.33, 1292.03 >,
		  < -9152.89, -3049, 1292.03 >,
		  < -9205.65, -2350.34, 1328.03 >,
		  < -8984.23, -3854.41, 1431.94 >,
		  < -9147.91, -3818.26, 1431.94 >,
		  < -9041.21, -4122.03, 1585.26 >,
		  < -8778.48, -4355.15, 1582.69 >,
		  < -8842.58, -4798.37, 1585.26 >,
		  < -9414.8, -4149.55, 1585.26 >,
		  < -9368.89, -4437, 1712.85 >,
		  < -9292.56, -4312.67, 1913.29 >,
		  < -9150.65, -4597.12, 1913.29 >,
		  < -9201.57, -4342.24, 1998.03 >,
		  < -8965.33, -4195.02, 1913.29 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 7, true, false,
		[ "12782", "12783", "12784" ],
		[ < -9851.51, -3588.12, 1641.29 >,
		  < -9706.77, -3135.25, 1623.26 >,
		  < -9786.58, -3284.35, 1641.29 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 8, false, false,
		[ "12801", "12802", "12803", "12805", "12806", "12809", "12811", "12812", "12819" ],
		[ < -10151.7, -2185.37, 1313.26 >,
		  < -12882.5, -2475.44, 1280.03 >,
		  < -12638.2, -2582.04, 1280.03 >,
		  < -12491.8, -2642.29, 1282.37 >,
		  < -12436.5, -2831.03, 1280.03 >,
		  < -13366.9, -1268.83, 1146.03 >,
		  < -13714.7, -1783, 1146.03 >,
		  < -12860.3, -2035.96, 1276.24 >,
		  < -13608.5, -2226.3, 1374.76 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 8, true, false,
		[ "12786", "12789" ],
		[ < -11373.4, -2920.25, 1691.39 >,
		  < -11693.3, -3020.66, 1706.05 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, false, false,
		[ "12834", "12835", "12836", "12839" ],
		[ < -15262.5, -1295.53, 1535.53 >,
		  < -15195.9, -853.048, 1535.53 >,
		  < -14739, -1905.43, 1535.53 >,
		  < -15378.5, -609.286, 1690.28 > ] )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, true, false,
		[ "12820", "12821", "12822", "12823", "12829" ],
		[ < -14980, -1528.16, 1305.03 >,
		  < -14916.2, -1579.1, 1305.03 >,
		  < -14680.6, -1543.33, 1305.03 >,
		  < -14793.6, -1366.38, 1305.03 >,
		  < -14643, -1418.69, 1305.03 > ] )
}

// 18500/18507: finite drones to fight while the native scenes make the Pilot wait.
// Posts probed 2026-11-13 (32-unit seat clear, full sight from where the Pilot stood):
// outdoor door wait has open sky; the control-room talk posts sit under a z≈663-684 ceiling.
void function CampaignEnemyMultiplier_BeaconControlRoomWaitDrones()
{
	// Outside the control room until Mike & Ike open its door.
	// 19302: "add more staggerre drone on outside till door opens , can be plenty since im
	// in titan": up to 4 alive, one every 6 s, at most 12 in total.
	thread CampaignEnemyMultiplier_BeaconWaitDroneWave( "wait_door_18500", <11468,-2751,-204>, 900.0, "", "ControlRoomDoorOpen",
		[ <11100,-2850,80>, <10900,-2700,100>, <11300,-2500,100> ], 4, 5.0, 12, [ 1, 2 ] ) // 19585: same variety and tempo outside
	// Inside, during the talk scene, until the maintenance door opens.
	// 19258: ControlRoomDoorOpen was false during the talk (log "why start_flag"), so the
	// inside wave starts from its trigger alone; the door and talk triggers do not overlap.
	// 19302: "on inside we stagger like one or two until next shaft opens": up to 2 alive,
	// one every 8 s, at most 6 in total.
	// 19457: "spawn point variation and two closesly then 1 next and he two", refined to a
	// pair (0.6-1.2 s apart, opposite sides) then a single, repeating, 5 s between groups,
	// from six posts (the first two engine-probed; the rest checked at runtime).
	thread CampaignEnemyMultiplier_BeaconWaitDroneWave( "wait_talk_18507", <12718,-2477,84>, 700.0, "", "Door1ToSpoke0Open",
		[ <12300,-2450,250>, <12200,-2600,280>, <12450,-2300,250>, <12450,-2650,250>, <12100,-2400,300>, <12550,-2480,220> ],
		3, 3.0, 24, [ 1, 2 ] ) // 19585 tempo; 19778: "inside drones end too soon , still wait for door to open" (cap 8 -> 24)
	// 20023: "in this room we can have drones until next door is ready" on the return from
	// spoke 0 (native Spoke0Completed -> CenterDoorsOpen), same posts and tempo as the talk wave.
	thread CampaignEnemyMultiplier_BeaconWaitDroneWave( "wait_return_20023", <12450,-2150,84>, 800.0, "Spoke0Completed", "CenterDoorsOpen",
		[ <12300,-2450,250>, <12200,-2600,280>, <12450,-2300,250>, <12450,-2650,250>, <12100,-2400,300>, <12550,-2480,220> ],
		3, 3.0, 24, [ 1, 2 ] )
	thread CampaignEnemyMultiplier_BeaconReturnStairStalker()
	thread CampaignEnemyMultiplier_BeaconTravelDrones()
}

// 20348: "considering drones spawn ing from the direction we move and fly at us, so we have
// somthing to do in this part, but always head so player doesnt stop". From native
// CenterDoorsOpen until StartedSpoke1: drones are born 1100-1700 ahead along the Pilot's
// movement (view when standing), only in clear drone air and out of view, one then a pair.
void function CampaignEnemyMultiplier_BeaconTravelDrones()
{
	const string phase = "beacon_outdoor_marks"
	while ( GetMapName() == "sp_beacon" && !Flag( "CenterDoorsOpen" ) )
		wait 0.5
	array<entity> alive = []
	array<int> bursts = [ 1, 2 ]
	int burstIndex = 0
	int burstLeft = bursts[0]
	int spawned = 0
	float nextSpawnAt = Time() + 3.0
	while ( GetMapName() == "sp_beacon" && !Flag( "StartedSpoke1" ) && spawned < 18 )
	{
		array<entity> living = []
		foreach ( entity other in alive )
			if ( IsValid( other ) && IsAlive( other ) )
				living.append( other )
		alive = living
		array<entity> players = GetPlayerArray()
		if ( false || Time() < nextSpawnAt || alive.len() >= 3 || players.len() == 0 || !IsValid( players[0] )
			|| !IsAlive( players[0] ) || players[0].IsWeaponDisabled() || !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			wait 0.5
			continue
		}
		entity player = players[0]
		vector velocity = player.GetVelocity()
		vector ahead = Vector( velocity.x, velocity.y, 0 )
		if ( Length( ahead ) < 100.0 )
		{
			vector view = player.GetViewVector()
			ahead = Vector( view.x, view.y, 0 )
		}
		if ( Length( ahead ) < 0.01 )
		{
			wait 0.5
			continue
		}
		ahead = Normalize( ahead )
		vector side = Vector( -ahead.y, ahead.x, 0 )
		vector ornull pick = null
		array<float> dists = [ 1400.0, 1700.0, 1100.0 ]
		array<float> laterals = [ 0.0, 400.0, -400.0 ]
		array<float> rises = [ 350.0, 550.0 ]
		foreach ( float dist in dists )
		{
			foreach ( float lateral in laterals )
			{
				foreach ( float rise in rises )
				{
					if ( pick != null )
						continue
					vector p = player.GetOrigin() + ahead * dist + side * lateral + Vector( 0, 0, rise )
					TraceResults hull = TraceHull( p, p + <0,0,1>, < -64,-64,-40>, <64,64,40>, null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
					if ( hull.startSolid || hull.fraction < 1.0 )
						continue
					CampaignEnemySpawnDiagnostic evidence = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, p, true )
					if ( evidence.inFOV && evidence.hasLOS )
						continue
					pick = p
				}
			}
		}
		if ( pick == null )
		{
			wait 0.5
			continue
		}
		vector origin = expect vector( pick )
		entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_drone", TEAM_IMC, origin, <0,0,0>,
			"", "npc_drone_plasma", "", phase, "travel_20348_" + spawned, origin, true, false )
		spawned++
		burstLeft--
		if ( burstLeft > 0 )
			nextSpawnAt = Time() + RandomFloatRange( 0.6, 1.2 )
		else
		{
			burstIndex = ( burstIndex + 1 ) % bursts.len()
			burstLeft = bursts[burstIndex]
			nextSpawnAt = Time() + 6.0
		}
		if ( IsValid( drone ) )
		{
			alive.append( drone )
			CampaignEnemyMultiplier_RecordExtra( drone, phase )
			drone.SetLookDistOverride( 3000 )
			drone.LockEnemy( player )
			printt( "[CampaignBeaconTravelDrones] spawned", spawned, "origin", origin, "player", player.GetOrigin() )
		}
	}
	printt( "[CampaignBeaconTravelDrones] finished spawned", spawned )
}

// 20022: "after i take out drones right b4 here, we can have 1 stalker come down the stair as
// i walk back to this room". One Stalker, born once on the probed upper floor behind the
// stairs (heavy body clear, nav, occluded from the room: reviews/beacon-november16-stair-air.json),
// then pushes the Pilot.
void function CampaignEnemyMultiplier_BeaconReturnStairStalker()
{
	const string phase = "beacon_outdoor_marks"
	vector seat = < 12430,-3000,480.031 >
	while ( GetMapName() == "sp_beacon" && !Flag( "CenterDoorsOpen" ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && Flag( "Spoke0Completed" ) && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
			&& !players[0].IsTitan() && Distance2D( players[0].GetOrigin(), < 12361,-1815,84 > ) < 900.0
			&& fabs( players[0].GetOrigin().z - 84.0 ) < 250.0 && CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			CampaignEnemySpawnDiagnostic evidence = CampaignEnemyMultiplier_ClassifySpawnAnchor( players[0], seat, true )
			if ( !( evidence.inFOV && evidence.hasLOS ) )
			{
				entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_stalker", TEAM_IMC, seat, < 0,90,0 >,
					"mp_weapon_hemlok", "", "", phase, "return_stair_20022", seat, true, true, false, false, false, false, true )
				if ( IsValid( npc ) )
				{
					CampaignEnemyMultiplier_RecordExtra( npc, phase )
					printt( "[CampaignBeaconReturnStalker] spawned", npc.GetEntIndex(), seat )
					thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
				}
				return
			}
		}
		wait 0.5
	}
}

// Reviewed seat relocations requested in later notes. The October 3 ledger keeps the
// original mark; the spawn uses the probed replacement (reviews/beacon-november14-seat-moves.json).
vector function CampaignEnemyMultiplier_BeaconSeatMove( string id, vector origin )
{
	// 19026/19322: "this guy moveright or further away" (M15, seat 13356, ~260 from the
	// Pilot's ledge). Probed floor/body/nav clear, sight 1, ~500 from the ledge.
	if ( id == "13356" ) return < 12210,-9203.6,1102.41 >
	return origin
}

void function CampaignEnemyMultiplier_BeaconWaitDroneWave( string id, vector trigger, float radius,
	string startFlag, string stopFlag, array<vector> posts, int maxAlive, float interval, int totalCap,
	array<int> bursts )
{
	const string phase = "beacon_outdoor_marks"
	int spawned = 0
	array<entity> alive = []
	float reportAt = 0.0
	float nextSpawnAt = 0.0
	// 19457: burst rhythm, e.g. [ 2, 1, 2 ] = two close together, then one, then two.
	int burstIndex = 0
	int burstLeft = bursts[0]
	vector burstOrigin = <0,0,0>
	// Posts not engine-probed beforehand must pass this runtime 32-unit seat check.
	array<vector> clearPosts = []
	foreach ( vector post in posts )
	{
		TraceResults seat = TraceHull( post, post + <0,0,1>, < -16,-16,0>, <16,16,32>, null, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		if ( !seat.startSolid && seat.fraction == 1.0 )
			clearPosts.append( post )
		else
			printt( "[CampaignBeaconWaitDrones] post rejected (blocked seat)", id, post )
	}
	posts = clearPosts
	if ( posts.len() == 0 )
		return
	while ( GetMapName() == "sp_beacon" && spawned < totalCap )
	{
		array<entity> living = []
		foreach ( entity other in alive )
			if ( IsValid( other ) && IsAlive( other ) )
				living.append( other )
		alive = living
		if ( alive.len() >= maxAlive || Time() < nextSpawnAt )
		{
			if ( stopFlag != "" && Flag( stopFlag ) )
				break
			wait 0.5
			continue
		}
		if ( stopFlag != "" && Flag( stopFlag ) )
			break
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.5
			continue
		}
		entity player = players[0]
		vector p = player.GetOrigin()
		// 19085: the combined expression logged ready=false 50 units from the trigger at
		// equal height; evaluate each gate separately and log which one blocks.
		float planar = Distance2D( p, trigger )
		float rise = fabs( p.z - trigger.z )
		string why = ""
		if ( startFlag != "" && !Flag( startFlag ) )
			why = "start_flag"
		// 19258: the Pilot waits at the control-room door in BT ("why titan" every check);
		// these drones are wanted during that wait, so a Titan no longer blocks them.
		else if ( player.IsWeaponDisabled() )
			why = "scene" // 20044: no new drones while a native scene locks the Pilot's weapon
		else if ( planar > radius )
			why = "far"
		else if ( rise > 400.0 )
			why = "height"
		bool ready = why == ""
		bool capacity = CampaignEnemyMultiplier_CanSpawnExtra( phase )
		// 18500/18507 first run logged "spawned 0" with no reason; any post out of view
		// qualifies, and the block is logged. 19302: posts are reused while staggering,
		// but never while a living wave drone is still near that post.
		int pick = -1
		if ( ready && capacity )
		{
			// 19457: random starting post so births vary instead of repeating one spot.
			// "mix up pairs left right first last": the second drone of a pair comes from
			// the valid post farthest from the first, so pairs straddle the room and the
			// random first pick changes which side leads.
			bool pairing = burstLeft < bursts[burstIndex]
			float farthest = -1.0
			int start = int( RandomFloatRange( 0.0, float( posts.len() ) - 0.001 ) )
			for ( int offset = 0; offset < posts.len(); offset++ )
			{
				int candidate = ( start + offset ) % posts.len()
				bool occupied = false
				foreach ( entity other in alive )
					if ( Distance( other.GetOrigin(), posts[candidate] ) < 160.0 )
						occupied = true
				if ( occupied )
					continue
				CampaignEnemySpawnDiagnostic evidence = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, posts[candidate], true )
				if ( evidence.inFOV && evidence.hasLOS )
					continue
				if ( !pairing )
				{
					pick = candidate
					break
				}
				float apart = Distance( posts[candidate], burstOrigin )
				if ( apart > farthest )
				{
					farthest = apart
					pick = candidate
				}
			}
		}
		if ( pick < 0 )
		{
			if ( Distance2D( p, trigger ) <= radius + 600.0 && Time() >= reportAt )
			{
				printt( "[CampaignBeaconWaitDrones] blocked", id, "ready", ready, "why", why, "radius", radius, "planar", planar, "rise", rise, "capacity", capacity,
					"live", CampaignEnemyMultiplier_GetLiveExtraCount(), "all_posts_in_view", ready && capacity,
					"player", p, "dist2d", Distance2D( p, trigger ), "dz", p.z - trigger.z )
				reportAt = Time() + 5.0
			}
			wait 0.5 // never born in view; retry until the Pilot looks away or the door opens
			continue
		}
		vector origin = posts[ pick ]
		string seatId = id + "_" + spawned
		entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_drone", TEAM_IMC, origin, <0,0,0>,
			"", "npc_drone_plasma", "", phase, seatId, origin, true, false )
		spawned++
		burstOrigin = origin
		burstLeft--
		if ( burstLeft > 0 )
			nextSpawnAt = Time() + RandomFloatRange( 0.6, 1.2 ) // "two with small spawn delay"
		else
		{
			burstIndex = ( burstIndex + 1 ) % bursts.len()
			burstLeft = bursts[burstIndex]
			// 19585: "esp. wn run out of native spawns": once no other IMC ground enemy
			// remains near the wait, the next group comes in half the time.
			int groundLeft = 0
			foreach ( entity other in GetNPCArray() )
				if ( IsValid( other ) && IsAlive( other ) && other.GetTeam() == TEAM_IMC && other.GetClassName() != "npc_drone"
					&& Distance( other.GetOrigin(), trigger ) < 2000.0 )
					groundLeft++
			nextSpawnAt = Time() + ( groundLeft == 0 ? interval * 0.5 : interval ) // staggered arrivals between bursts
		}
		if ( IsValid( drone ) )
		{
			alive.append( drone )
			CampaignEnemyMultiplier_RecordExtra( drone, phase )
			drone.SetLookDistOverride( 3000 )
			drone.LockEnemy( player )
			printt( "[CampaignBeaconWaitDrones] spawned", seatId, "origin", origin, "alive", alive.len(), "player", p )
		}
	}
	printt( "[CampaignBeaconWaitDrones] finished", id, "spawned", spawned )
}

vector ornull function CampaignEnemyMultiplier_BeaconOutdoorGround( vector requested, entity player, bool anchored )
{
	vector ground = requested
	if ( !anchored )
	{
		vector ornull nav = CampaignEnemyMultiplier_ContinuedGround( requested, player )
		if ( nav == null )
			return null
		ground = expect vector( nav )
	}
	// No arbitrary floor snapping, including on rotated crane geometry.
	TraceResults visual = TraceLine( ground + <0, 0, 48>, ground - <0, 0, 48>,
		player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	TraceResults support = TraceLine( ground + <0, 0, 48>, ground - <0, 0, 48>,
		player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	if ( visual.fraction >= 1.0 || support.fraction >= 1.0
		|| visual.surfaceNormal.z < 0.65 || support.surfaceNormal.z < 0.65
		|| fabs( visual.endPos.z - support.endPos.z ) > 16.0
		|| fabs( ground.z - support.endPos.z ) > 24.0 )
		return null
	ground.z = support.endPos.z + 4.0
	TraceResults hull = TraceHull( ground + <0,0,1>, ground + <0,0,1>,
		< -16,-16,0>, <16,16,72>, player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	if ( hull.startSolid || hull.fraction < 1.0 )
		return null
	return ground
}

// Explicit composition applies only to authored late-Beacon actors. Native NPCs,
// early Beacon and the currently-being-tested climb are not converted.
string function CampaignEnemyMultiplier_BeaconLateSeatClass( string id, int slot, bool anchored )
{
	// 16647: keep the same twelve opening-walk seats, with two extra light
	// robots and two human captains. Explicit IDs survive batch reordering.
	if ( id == "bt_walk_hike_c" || id == "bt_walk_bend_c" ) return "npc_spectre"
	if ( id == "bt_walk_crest_c" || id == "bt_walk_valley_c" ) return "npc_soldier"
	// 18680: the robots that follow each heavy (13366, valley_a) become regular humans.
	if ( id == "13367" || id == "bt_walk_valley_b" ) return "npc_soldier"
	// Replay note 13340 directly identifies the accepted upper guard 13335.
	if ( id == "13335" )
		return "npc_stalker"
	if ( id.find( "oct_robot_" ) == 0 )
		return "npc_spectre"
	if ( !anchored && slot % 5 == 4 )
		return "npc_stalker"
	return slot % 3 == 1 ? "npc_spectre" : "npc_soldier"
}

string function CampaignEnemyMultiplier_BeaconLateWeapon( string classname, int slot )
{
	if ( classname == "npc_spectre" )
		return "mp_weapon_hemlok_smg"
	return slot % 2 == 0 ? "mp_weapon_hemlok" : "mp_weapon_rspn101"
}

bool function CampaignEnemyMultiplier_BeaconArenaMechAlive()
{
	foreach ( entity npc in GetNPCArray() )
	{
		if ( !IsValid( npc ) || !IsAlive( npc ) || npc.GetTeam() != TEAM_IMC )
			continue
		string kind = npc.GetClassName()
		if ( ( kind == "npc_titan" || kind == "npc_super_spectre" )
			&& Distance2D( npc.GetOrigin(), < -12300,7500,1600> ) < 3500.0 )
			return true
	}
	return false
}

// A small foot-sized sweep catches grating that a zero-width ray misses.
// Player and NPC collision must agree, on this floor, with a full standing hull.
// This never manufactures collision or snaps to a different storey.
vector ornull function CampaignEnemyMultiplier_BeaconClimbGround( vector requested, entity ignore )
{
	TraceResults visual = TraceHull( requested + <0,0,16>, requested - <0,0,24>,
		< -8,-8,0>, <8,8,2>, ignore, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
	TraceResults support = TraceHull( requested + <0,0,16>, requested - <0,0,24>,
		< -8,-8,0>, <8,8,2>, ignore, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	if ( visual.startSolid || support.startSolid || visual.fraction >= 1.0 || support.fraction >= 1.0
		|| visual.surfaceNormal.z < 0.65 || support.surfaceNormal.z < 0.65
		|| fabs( visual.endPos.z - support.endPos.z ) > 12.0
		|| fabs( requested.z - support.endPos.z ) > 24.0 )
		return null
	vector ground = support.endPos + <0,0,4>
	TraceResults body = TraceHull( ground, ground + <0,0,1>, < -16,-16,0>, <16,16,72>,
		ignore, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	if ( body.startSolid || body.fraction < 1.0 )
		return null
	return ground
}

string function CampaignEnemyMultiplier_BeaconClimbSeatClass( string id )
{
	return id.find( "note13288_heavy_" ) == 0 ? "npc_stalker" : "npc_spectre"
}

bool function CampaignEnemyMultiplier_BeaconClimbHeavyClear( vector ground, entity ignore )
{
	TraceResults hull = TraceHull( ground, ground + <0,0,1>, < -24,-24,0>, <24,24,96>,
		ignore, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
	return !hull.startSolid && hull.fraction >= 1.0
}

void function CampaignEnemyMultiplier_BeaconOutdoorBatch(
	int routeStage, bool anchored, bool allowAllies, array<string> ids, array<vector> origins, bool humanOnly = false, bool stopOnModuleReplace = false, bool allowTitan = false )
{
	const string phase = "beacon_outdoor_marks"
	// 23249/23251: these six seats are ahead only during the SP11 approach.
	// Close the pending queue at SP12 even when an SP11 save is restored.
	bool rearGroup = routeStage == 12 && ids.len() > 0 && ids[0] == "13108"
	array<int> pending
	for ( int index = 0; index < origins.len(); index++ )
		if ( ids[index] != "bt_walk_bend_b" && ids[index] != "bt_walk_hike_c" && ids[index] != "bt_walk_hike_a"
			&& ids[index] != "reconstructed_9290" // 23401, direct hit M25
			&& ids[index] != "13285" ) pending.append( index ) // 24710, direct hit M70
	int spawned = 0
	while ( pending.len() > 0 && GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() <= routeStage
		&& ( !rearGroup || GetCurrentStartPointIndex() < 12 )
		&& ( !stopOnModuleReplace || !Flag( "TargetingModuleReplaced" ) ) )
	{
		array<entity> players = GetPlayerArray()
		if ( GetCurrentStartPointIndex() < routeStage - 1 || ( routeStage != 0 && GetCurrentStartPointIndex() < 4 )
			|| false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
		{
			wait 0.25
			continue
		}
		entity player = players[0]
		if ( routeStage == 0 && ( ( player.IsTitan() && !allowTitan ) || Flag( "ControlRoomBattleEnded" ) ) )
			break
		if ( player.IsWeaponDisabled() || ( player.IsTitan() && !allowTitan ) || ( allowTitan && !player.IsTitan() ) )
		{
			wait 0.25
			continue
		}
		int next = pending[0]
		vector requested = CampaignEnemyMultiplier_BeaconSeatMove( ids[next], origins[next] )
		string anchor = "beacon_mark_" + ids[next]
		vector ornull safeGround = routeStage == 14 ? CampaignEnemyMultiplier_BeaconClimbGround( requested, player )
			: CampaignEnemyMultiplier_BeaconOutdoorGround( requested, player, anchored )
		if ( safeGround == null )
		{
			// New crane seats may not have supporting geometry until the crane
			// turns. Retry their exact floor, never snap to another surface.
			if ( humanOnly )
			{
				pending.remove( 0 )
				pending.append( next )
				wait 1.0
				continue
			}
			printt( "[CampaignBeaconOutdoor] rejected geometry", anchor, requested )
			pending.remove( 0 )
			continue
		}
		vector spawnOrigin = expect vector( safeGround )
		if ( routeStage == 0 )
		{
			int birthState = CampaignEnemyMultiplier_BeaconIntroBirthState( player, spawnOrigin )
			if ( birthState != 0 )
			{
				pending.remove( 0 )
				if ( birthState == 1 )
					pending.append( next )
				wait 0.25
				continue
			}
		}
		if ( ( !allowAllies && CampaignEnemyMultiplier_BeaconSurveyNearAlly( requested ) )
			|| !CampaignEnemyMultiplier_IsSpawnAreaClear( spawnOrigin, 72.0 )
			|| !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
		{
			pending.remove( 0 )
			pending.append( next )
			wait 0.25
			continue
		}
		// Each successful/invalid attempt consumes its seat; there is no refill.
		bool lateMix = ( routeStage >= 9 && routeStage <= 13 ) || routeStage == 0 || routeStage == 4
		string npcClass = routeStage == 14 ? CampaignEnemyMultiplier_BeaconClimbSeatClass( ids[next] ) : ( lateMix ? CampaignEnemyMultiplier_BeaconLateSeatClass( ids[next], next, anchored ) : "npc_soldier" )
		if ( ( routeStage == 14 || ids[next] == "13335" || routeStage == 0 || routeStage == 4 ) && npcClass == "npc_stalker" && !CampaignEnemyMultiplier_BeaconClimbHeavyClear( spawnOrigin, player ) )
		{
			printt( "[CampaignBeaconClimb] rejected heavy clearance", anchor )
			pending.remove( 0 )
			continue
		}
		string weapon = routeStage == 14 ? ( npcClass == "npc_stalker" ? "mp_weapon_hemlok" : "mp_weapon_hemlok_smg" ) : ( lateMix ? CampaignEnemyMultiplier_BeaconLateWeapon( npcClass, next ) : "mp_weapon_hemlok" )
		string aiSettings = ""
		// The two BT-walk heavies use the 19150 heavy-human path (shield captain).
		if ( routeStage == 0 && !anchored && ( ids[next] == "bt_walk_crest_c" || ids[next] == "bt_walk_valley_c" ) )
		{
			npcClass = "npc_soldier_heavy_human"
			weapon = "mp_weapon_hemlok"
		}
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( npcClass, TEAM_IMC,
			spawnOrigin, <0,0,0>, weapon, aiSettings, "", phase,
			anchor, requested, true, !anchored, false, true, anchored, true, humanOnly || lateMix )
		pending.remove( 0 )
		if ( IsValid( npc ) )
		{
			CampaignEnemyMultiplier_RecordExtra( npc, phase )
			thread CampaignEnemyMultiplier_ContinuedWatchGround( npc, anchor )
			thread CampaignEnemyMultiplier_BeaconOutdoorActor( npc, requested, routeStage, anchored, ids[next], allowTitan )
			if ( routeStage == 6 && CampaignEnemyMultiplier_BeaconReplayTowerFront( ids[next] ) )
				thread CampaignEnemyMultiplier_BeaconReplayTowerDeath( npc )
			if ( routeStage == 0 && !allowTitan )
				thread CampaignEnemyMultiplier_BeaconIntroLifetime( npc )
			if ( stopOnModuleReplace )
				thread CampaignEnemyMultiplier_BeaconReconstructedClimbLifetime( npc )
			spawned++
		}
		wait 0.25
	}
	printt( "[CampaignBeaconOutdoor] batch finished", routeStage, anchored, "spawned", spawned,
		"requested", origins.len(), "unspawned", pending.len() )
}

bool function CampaignEnemyMultiplier_BeaconReplayTowerFront( string id )
{
	return id == "12725" || id == "12726" || id == "12727" || id == "12728" || id == "12729" || id == "12730"
}

bool function CampaignEnemyMultiplier_BeaconReplayTowerReserve( string id )
{
	return id == "12755" || id == "12757" || id == "12759" || id == "13408"
}

void function CampaignEnemyMultiplier_BeaconReplayTowerDeath( entity npc )
{
	npc.EndSignal( "OnDestroy" )
	npc.WaitSignal( "OnDeath" )
	file.beaconFirstTowerDeaths++
}

bool function CampaignEnemyMultiplier_BeaconReplayCraneAdvance( int stage, vector point )
{
	// Notes 13415/13417: retain the count and expose the far building's ground
	// defenders sooner; ledges and the pilot's own platform keep their roles.
	return ( stage == 9 || stage == 10 ) && point.x > -14250 && point.x < -12000
		&& point.y > 5200 && point.y < 6700 && point.z > 1250 && point.z < 1555
}

void function CampaignEnemyMultiplier_BeaconReplayCraneApproach( entity npc )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	CampaignEnemyMultiplier_BeaconReplayFreePost( npc )
	// These are surveyed floors on the enemy building, never the pilot's crane.
	array<vector> fronts = [ < -13911.3,5387.35,1336.03>, < -13810.8,5352.95,1336.03>, < -13442.3,5269.72,1336.03> ]
	vector ornull goal = NavMesh_ClampPointForAI( fronts[npc.GetEntIndex() % fronts.len()], npc )
	if ( goal != null && NavMesh_IsPosReachableForAI( npc, expect vector( goal ) ) )
		npc.AssaultPoint( expect vector( goal ) )
	thread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, "beacon_outdoor_marks" )
}

void function CampaignEnemyMultiplier_BeaconReplayPostCombat( entity npc, vector point, bool pilotFocus, bool closePost )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	CampaignEnemyMultiplier_BeaconReplayHoldPost( npc, point )
	npc.SetLookDistOverride( 4200 )
	bool focusStarted = false
	bool mobile = false
	while ( GetMapName() == "sp_beacon" && IsValid( npc ) && IsAlive( npc ) )
	{
		array<entity> players = GetPlayerArray()
		if ( !false && players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
		{
			entity player = players[0]
			if ( pilotFocus && !focusStarted )
			{
				thread CampaignEnemyMultiplier_BeaconPilotFocus( npc, player )
				focusStarted = true
			}
			else if ( !pilotFocus )
				npc.SetEnemy( player )
			vector p = player.GetOrigin()
			// Note 17631 follow-up: fifteen metres for all intro posts, ledges too.
			// Return-room stairs still require the actual floor reached.
			bool entered = closePost ? Distance( p, point ) <= 600.0 :
				( p.x > -3300 && p.x < -1900 && p.y > -2500 && p.y < -1000
				&& p.z >= point.z - 56.0 && p.z <= point.z + 144.0 && Distance2D( p, point ) < 800.0 )
			if ( !mobile && entered && !player.IsTitan() )
			{
				vector ornull nav = NavMesh_ClampPointForAI( npc.GetOrigin(), npc )
				if ( nav != null )
				{
					vector floor = expect vector( nav )
					if ( Distance2D( floor, npc.GetOrigin() ) <= 64.0 && fabs( floor.z - npc.GetOrigin().z ) <= 48.0
						&& NavMesh_IsPosReachableForAI( npc, floor ) )
					{
						CampaignEnemyMultiplier_BeaconReplayFreePost( npc )
						mobile = true
						printt( "[CampaignBeaconReplay] post movement released", npc.GetEntIndex(), point )
					}
				}
			}
		}
		wait 0.50
	}
}

void function CampaignEnemyMultiplier_BeaconOutdoorActor( entity npc, vector requested, int routeStage, bool anchored, string id = "", bool allowTitan = false )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	const string phase = "beacon_outdoor_marks"
	bool pilotFocus = !allowTitan && ( routeStage == 0 || routeStage == 4 || routeStage == 13 )
	bool closePost = routeStage == 0 && !allowTitan && id.find( "133" ) == 0
	bool stairPost = routeStage == 13 && requested.x > -3150 && requested.x < -2000
		&& requested.y > -2500 && requested.y < -1000 && requested.z >= 1300
	bool advance = CampaignEnemyMultiplier_BeaconReplayCraneAdvance( routeStage, requested )
	bool reserve = CampaignEnemyMultiplier_BeaconReplayTowerReserve( id )
	while ( GetMapName() == "sp_beacon" && IsValid( npc ) && IsAlive( npc ) )
	{
		array<entity> players = GetPlayerArray()
		float releaseRadius = anchored && routeStage >= 9 && routeStage <= 13 ? 1100.0 : 2600.0
		if ( routeStage == 0 )
			releaseRadius = 1100.0
		if ( advance )
			releaseRadius = 4200.0
		if ( id == "13335" )
			releaseRadius = 1800.0
		float releaseHeight = routeStage == 14 ? 220.0 : 900.0
		if ( !false && GetCurrentStartPointIndex() >= ( advance ? 9 : routeStage )
			&& players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
			&& ( !pilotFocus || !players[0].IsTitan() )
			&& !players[0].IsWeaponDisabled() && Distance2D( players[0].GetOrigin(), requested ) < releaseRadius
			&& fabs( players[0].GetOrigin().z - requested.z ) < releaseHeight
			&& ( !reserve || file.beaconFirstTowerDeaths >= 2 || GetCurrentStartPointIndex() > 6
				|| Distance2D( players[0].GetOrigin(), requested ) < 850.0 ) )
		{
			npc.DisableNPCFlag( NPC_IGNORE_ALL | NPC_DISABLE_SENSING )
			CampaignEnemyMultiplier_MarkFirstCombatGoal( npc )
			// 18731: this soldier wandered west onto the rock (died at < 9024,-7566,-198 >);
			// the user wants him to run at the Pilot instead.
			if ( id == "bt_walk_valley_b" )
			{
				printt( "[CampaignBeaconRunner] valley_b push", npc.GetEntIndex() )
				thread CampaignEnemyMultiplier_DynamicPressure( npc, phase )
			}
			else if ( closePost || stairPost )
				thread CampaignEnemyMultiplier_BeaconReplayPostCombat( npc, requested, pilotFocus, closePost )
			else if ( advance )
				thread CampaignEnemyMultiplier_BeaconReplayCraneApproach( npc )
			// 18724: heavies hold their seat and fire instead of roaming into the rocks.
			// 19023: so do the two BT-walk shield captains (M14 walked ~125 into the rock).
			else if ( anchored || npc.GetClassName() == "npc_stalker" || id == "bt_walk_crest_c" || id == "bt_walk_valley_c" )
				thread CampaignEnemyMultiplier_LocalFiringSeat( npc, requested, phase, pilotFocus )
			else
				thread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, phase, pilotFocus )
			if ( id == "13335" )
			{
				// Note 13420: let the corner Stalker finish acquiring the Pilot early.
				npc.SetEnemy( players[0] )
				npc.SetEnemyLKP( players[0], players[0].GetOrigin() )
			}
			return
		}
		wait 0.50
	}
}

// September 29 positions retained. October 1 supersedes the human-only mix,
// not the held stair/platform roles or mandatory crane-floor checks.
void function CampaignEnemyMultiplier_BeaconSeptember29Marks()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, true, false,
		[ "13003", "13004", "13005", "13006", "13008", "13009", "13011", "13012", "13013", "13014", "13015", "13016", "13018", "13019", "13020", "13022", "13024", "13025", "13026", "13027", "13028", "13029" ],
		[ < -14260, 1337.4, 840.031 >,
		  < -14136.7, 1133.22, 840.031 >,
		  < -13700.6, 1300.41, 840.031 >,
		  < -13880, 1149.02, 840.031 >,
		  < -14345.7, 1808.77, 928.031 >,
		  < -14248.2, 1803.95, 928.031 >,
		  < -14992.6, 2664.54, 957.713 >,
		  < -15131.7, 2320.28, 1148.51 >,
		  < -15333, 2247.56, 1148.51 >,
		  < -15283.8, 2087.42, 1368.51 >,
		  < -14003, 3980.25, 1656.03 >,
		  < -13790.6, 3582.99, 1800.03 >,
		  < -13763.6, 3490.89, 1800.03 >,
		  < -14214.7, 3862.56, 1656.03 >,
		  < -13690.3, 4020.38, 1656.03 >,
		  < -13754, 3865.98, 1656.03 >,
		  < -13911.3, 5387.35, 1336.03 >,
		  < -14020.5, 5257.29, 1336.03 >,
		  < -13442.3, 5269.72, 1336.03 >,
		  < -13620.3, 5353.43, 1336.03 >,
		  < -13810.8, 5352.95, 1336.03 >,
		  < -13723.7, 5323.64, 1336.03 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 10, true, false,
		[ "13035", "13036" ],
		[ < -12554.4, 5778.69, 1338.03 >,
		  < -12478.5, 5992.59, 1332.68 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 11, true, false,
		[ "13041", "13042", "13043", "13044", "13045" ],
		[ < -13636.8, 7442.08, 1550.08 >,
		  < -13575.3, 7685.11, 1550.08 >,
		  < -13188.6, 7595.47, 1733.1 >,
		  < -13147.8, 7409.31, 1733.1 >,
		  < -12870.5, 9162.68, 1619.04 > ], true )
	// 13038: intermediate landing from the note's floor hit; upper landings
	// from native retreat nodes, with floor height confirmed by observed actors.
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 10, true, false,
		[ "note13038_landing", "note13038_upper_a", "note13038_upper_b", "note13038_upper_c" ],
		[ < -12318, 6371.65, 1652.68>, < -12363.2, 5914.7, 1972.36>,
		  < -12291.2, 6218.7, 1972.36>, < -12149.3, 5707.2, 1972.36> ], true )
}

// 13170/13193 supersede the old hub entrances. Reuse only the two accepted
// far-side ground entries; occupancy spacing serializes the five arrivals.
void function CampaignEnemyMultiplier_BeaconReturnReinforcements()
{
	// Note 13424: five separate native HubFightSpawner floor positions, instead
	// of recycling two adjacent slots. Keep the existing three-wave budget.
	CampaignEnemyMultiplier_BeaconOctoberWaves( "note13170_13193", 13, 14,
		<2200,-1700,800>, 2500.0,
		[ <1774.91,-912.954,680.001>, <2003.89,-1389.91,688>, <4079.63,-3848.36,1136>,
		  <3894.07,-1255.93,951.998>, <2641.57,-1957.62,692> ], 3 )
}
bool function CampaignEnemyMultiplier_BeaconHubNearTitan( vector origin )
{
	foreach ( entity titan in GetNPCArrayEx( "npc_titan", TEAM_MILITIA, TEAM_ANY, origin, 1200.0 ) )
	{
		if ( IsValid( titan ) && IsAlive( titan ) )
			return true
	}
	return false
}

// September 5 screenshot reconstruction pilot: approximate replacements, NOT
// recovered coordinates. Native landmarks + September 29 read-only floor/hull
// probes support these flat areas. Keep separate IDs from original valid marks.
// 8782 is already covered approximately by 12839; uncertain crane/upper-stair
// targets remain excluded. Forward SP9 gameplay verification is still required.
void function CampaignEnemyMultiplier_BeaconReconstructedCraneMarks()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, false, false,
		[ "reconstructed_8773", "reconstructed_8775" ],
		[ < -15137.5, -1321.1, 1305.03 >,
		  < -15205.1, -1638, 1440.5 > ], true )
}

// The dish structure rotates after module replacement. Retire only these
// reconstructed actors before that scripted movement; never touch native actors.
void function CampaignEnemyMultiplier_BeaconReconstructedClimbLifetime( entity npc )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	while ( GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() <= 14
		&& !Flag( "TargetingModuleReplaced" ) )
		wait 0.25
	if ( IsValid( npc ) )
		npc.Destroy()
}

// Full image review: approximate area replacements, not recovered coordinates.
// Authored choices and engine support samples are in beacon-full-reconstruction.json.
void function CampaignEnemyMultiplier_BeaconReconstructedAreaMarks()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, false, false,
		[ "reconstructed_8750", "reconstructed_8752", "reconstructed_8756", "reconstructed_8757", "reconstructed_8759" ],
		[ < -13478, -2016, 1146.03 >,
		  < -12966, -1760, 1146.03 >,
		  < -13478, -1632, 1146.03 >,
		  < -13606, -1504, 1146.03 >,
		  < -13094, -1376, 1146.03 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, true, false,
		[ "reconstructed_8828" ],
		[ < -14944, 2222, 1148.51 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 10, false, false,
		[ "reconstructed_8915", "reconstructed_8919" ],
		[ < -12418, 6434, 1972.36 >,
		  < -12162, 6434, 1972.36 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 11, false, false,
		[ "reconstructed_8980", "reconstructed_8981", "reconstructed_8982", "reconstructed_9020", "reconstructed_9021", "reconstructed_9026" ],
		[ < -12300, 7358, 1456.09 >,
		  < -12876, 7550, 1465.79 >,
		  < -11916, 7934, 1462.28 >,
		  < -12684, 7742, 1462.28 >,
		  < -11916, 7166, 1462.28 >,
		  < -12876, 8126, 1458.29 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 12, true, false,
		[ "reconstructed_9087", "reconstructed_9088", "reconstructed_9100", "reconstructed_9101", "reconstructed_9102", "reconstructed_9104" ],
		[ < -9327.9, 2369.86, 1907.93 >,
		  < -9199.9, 1985.86, 1907.93 >,
		  < -8943.9, 2625.86, 1907.93 >,
		  < -8687.9, 2369.86, 1907.93 >,
		  < -8815.9, 1985.86, 1907.93 >,
		  < -8687.9, 2113.86, 1907.93 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 14, true, false,
		[ "reconstructed_9187", "reconstructed_9191", "reconstructed_9203", "reconstructed_9251", "reconstructed_9252", "reconstructed_9258", "reconstructed_9267", "reconstructed_9274", "reconstructed_9290", "reconstructed_9306", "reconstructed_9314", "reconstructed_9318", "reconstructed_9324", "reconstructed_9331", "reconstructed_9353", "reconstructed_9355", "reconstructed_9359", "reconstructed_9361" ],
		[ < 3124, -2576, 2974.18 >,
		  < 3380, -2320, 2974.18 >,
		  < 3078, -2144, 3232.43 >,
		  < 3462, -2528, 3414.31 >,
		  < 3654, -2528, 3411.57 >,
		  < 3846, -2528, 3413.34 >,
		  < 3078, -1760, 3709.1 >,
		  < 3462, -1376, 3705.99 >,
		  < 4230, -1568, 3738.08 >,
		  < 3260, -2793, 4266.93 >,
		  < 3132, -2409, 4224.03 >,
		  < 3772, -2537, 4219.98 >,
		  < 3270, -1952, 4524.88 >,
		  < 3654, -2336, 4525.29 >,
		  < 3031, -1208, 4751.58 >,
		  < 4375, -1592, 4731.54 >,
		  < 4567, -1976, 4745.39 >,
		  < 3607, -2744, 4730.24 > ], true, true )
}


bool function CampaignEnemyMultiplier_BeaconOctoberWaveEnded( int stage, int lastStage )
{
	return GetMapName() != "sp_beacon" || GetCurrentStartPointIndex() > lastStage
		|| ( stage == 11 && Flag( "ModuleAnimSequence1Done" ) )
		|| ( stage >= 13 && Flag( "TargetingModuleReplaced" ) )
}

// Observe genuine deaths, not actors disappearing or moving out of range.
void function CampaignEnemyMultiplier_BeaconOctoberCountDeath( entity npc, array<int> deaths )
{
	npc.EndSignal( "OnDestroy" )
	npc.WaitSignal( "OnDeath" )
	deaths[0]++
}

void function CampaignEnemyMultiplier_BeaconOctoberDropSettle( entity npc, string anchor )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	float elapsed = 0.0
	while ( !npc.IsOnGround() && elapsed < 3.0 )
	{
		wait 0.10
		if ( !false )
			elapsed += 0.10
	}
	thread CampaignEnemyMultiplier_ContinuedWatchGround( npc, anchor )
	thread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, "beacon_outdoor_marks" )
}

// Finite additions: three mixed waves of five, or one three-drone flight.
// No frame polling, no live nav scans, no story-flag writes or vanilla AI edits.
void function CampaignEnemyMultiplier_BeaconOctoberWaves( string noteId, int stage, int lastStage,
	vector center, float radius, array<vector> origins, int waveCount,
	bool drones = false, bool robotDrop = false )
{
	const string phase = "beacon_outdoor_marks"
	array<int> deaths = [0]
	array<entity> watched
	int baselineDeaths = 0
	for ( int wave = 0; wave < waveCount; wave++ )
	{
		bool armed = false
		while ( !CampaignEnemyMultiplier_BeaconOctoberWaveEnded( stage, lastStage ) )
		{
			array<entity> players = GetPlayerArray()
			if ( !false && GetCurrentStartPointIndex() >= stage
				&& players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] ) )
			{
				entity player = players[0]
				bool near = Distance2D( player.GetOrigin(), center ) <= radius
					&& fabs( player.GetOrigin().z - center.z ) <= 600.0
				if ( robotDrop && near )
				{
					foreach ( entity npc in GetNPCArray() )
					{
						if ( IsValid( npc ) && IsAlive( npc ) && npc.GetTeam() == TEAM_IMC
							&& Distance( npc.GetOrigin(), center ) < 1450.0 && !watched.contains( npc ) )
						{
							watched.append( npc )
							thread CampaignEnemyMultiplier_BeaconOctoberCountDeath( npc, deaths )
						}
					}
				}
				// After passing the exit, never replenish the platform behind the pilot.
				if ( robotDrop && near && player.GetOrigin().y < 2250.0 )
					return
				if ( stage == 13 && GetCurrentStartPointIndex() >= 14 && player.GetOrigin().z > 1100.0 )
					return
				if ( near && !player.IsTitan() && !player.IsWeaponDisabled()
					&& ( !robotDrop || deaths[0] >= 2 )
					&& ( wave == 0 || deaths[0] - baselineDeaths >= 2 )
					&& ( stage != 11 || !CampaignEnemyMultiplier_BeaconArenaMechAlive() ) )
				{
					armed = true
					break
				}
			}
			wait 0.50
		}
		if ( !armed )
			return
		baselineDeaths = deaths[0]
		int count = drones ? 3 : ( robotDrop ? 2 : 5 )
		array<int> pending
		for ( int slot = 0; slot < count; slot++ )
			pending.append( slot )
		float elapsed = 0.0
		float delay = wave == 0 ? 0.0 : 18.0
		int spawned = 0
		while ( pending.len() > 0 && elapsed < delay + 60.0
			&& !CampaignEnemyMultiplier_BeaconOctoberWaveEnded( stage, lastStage ) )
		{
			wait 0.50
			array<entity> players = GetPlayerArray()
			if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
				continue
			entity player = players[0]
			if ( player.IsTitan() || player.IsWeaponDisabled() )
				continue
			if ( Distance2D( player.GetOrigin(), center ) > radius + 400.0
				|| fabs( player.GetOrigin().z - center.z ) > 850.0
				|| ( robotDrop && player.GetOrigin().y < 2250.0 )
				|| ( stage == 13 && GetCurrentStartPointIndex() >= 14 && player.GetOrigin().z > 1100.0 ) )
				return
			if ( stage == 11 && CampaignEnemyMultiplier_BeaconArenaMechAlive() )
				continue
			elapsed += 0.50
			if ( elapsed < delay || CampaignEnemyMultiplier_ContinuedHostiles( player, center, radius ) >= ( drones ? 10 : 12 ) )
				continue
			int slot = pending[0]
			pending.remove( 0 )
			vector requested = origins[slot % origins.len()]
			vector ornull safe = drones ? CampaignEnemyMultiplier_BeaconDroneAirSeat( requested )
				: CampaignEnemyMultiplier_BeaconOutdoorGround( requested, player, robotDrop )
			if ( safe == null )
			{
				// Moving geometry can become valid later, but never snap to another floor.
				pending.append( slot )
				continue
			}
			vector landing = expect vector( safe )
			vector origin = landing
			if ( robotDrop )
			{
				origin = landing + <0,0,192>
				TraceResults drop = TraceHull( origin, landing + <0,0,2>, < -16,-16,0>, <16,16,72>,
					player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
				if ( drop.startSolid || drop.fraction < 1.0 )
				{
					pending.append( slot )
					continue
				}
			}
			CampaignEnemySpawnDiagnostic placement = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
			if ( ( placement.movementConfident && placement.traversed && placement.behind )
				|| ( placement.inFOV && placement.hasLOS )
				|| !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, drones ? 192.0 : 112.0 )
				|| ( robotDrop && !CampaignEnemyMultiplier_IsSpawnAreaClear( landing, 112.0 ) )
				|| !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			{
				pending.append( slot )
				continue
			}
			string classname = drones ? "npc_drone" : ( robotDrop ? "npc_spectre" :
				CampaignEnemyMultiplier_BeaconLateSeatClass( noteId, slot, false ) )
			string weapon = drones ? "" : CampaignEnemyMultiplier_BeaconLateWeapon( classname, slot )
			string anchor = noteId + "_wave" + wave + "_" + slot
			entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( classname, TEAM_IMC, origin, <0,0,0>,
				weapon, drones ? "npc_drone_plasma" : "", "", phase, anchor, requested,
				true, !drones, false, false, false, false, true )
			if ( IsValid( npc ) )
			{
				CampaignEnemyMultiplier_RecordExtra( npc, phase )
				thread CampaignEnemyMultiplier_BeaconOctoberCountDeath( npc, deaths )
				if ( stage == 14 )
					thread CampaignEnemyMultiplier_BeaconReconstructedClimbLifetime( npc )
				if ( robotDrop )
					thread CampaignEnemyMultiplier_BeaconOctoberDropSettle( npc, anchor )
				else
				{
					if ( !drones )
						thread CampaignEnemyMultiplier_ContinuedWatchGround( npc, anchor )
					thread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, phase, stage == 13 )
				}
				spawned++
				if ( stage == 14 && drones )
					wait 2.50
			}
		}
		printt( "[CampaignBeaconOctober] wave", noteId, wave, "spawned", spawned, "requested", count,
			"pending", pending.len() )
		// Do not create a fresh wave after a completely blocked/expired one.
		if ( spawned < 2 )
			return
	}
}

void function CampaignEnemyMultiplier_BeaconOctoberNotes()
{
	// 13073/13076: light, finite follow-ups; both Titan and Reaper suppress admission.
	thread CampaignEnemyMultiplier_BeaconOctoberWaves( "note13073_13076", 11, 11,
		< -12300,7500,1600>, 2400.0,
		[ < -11204.4,7752.36,1734.81>, < -11636,7805.85,1732.58>,
		  < -13111.6,7746.14,1733.1>, < -12658.9,7564.93,1462.28>, < -11890,7450,1494.25> ], 3 )
	// 13116: geometry-probed green-light/exit side, after two actual platform deaths.
	// These are supported September 29 samples, not guessed floating drop points.
	thread CampaignEnemyMultiplier_BeaconOctoberWaves( "note13116_green_side", 12, 12,
		< -8900,2500,1907.93>, 1650.0,
		[ < -9199.9,1985.86,1907.93>, < -8815.9,1985.86,1907.93> ], 1, false, true )
	// 13117/13130: aerial alternatives to unreliable rotating-platform collision.
	// Same-column air hull tests are mandatory; no soldiers on the rejected panels.
	thread CampaignEnemyMultiplier_BeaconOctoberWaves( "note13117_wallrun_drones", 12, 12,
		< -8706,2134,1908>, 1400.0,
		[ < -8480,2240,2180>, < -8240,2130,2280>, < -8000,2050,2190> ], 1, true )
	thread CampaignEnemyMultiplier_BeaconOctoberWaves( "note13130_exit_drones", 12, 12,
		< -8100,1850,1905>, 700.0,
		[ < -8000,1680,2200>, < -7760,1800,2280>, < -7530,1660,2200> ], 1, true )
}

// October 1 captures 13054-13194. Exact accepted seats plus explicitly labelled
// note offsets; every offset still needs the same runtime floor/hull/occupancy checks.
void function CampaignEnemyMultiplier_BeaconOctoberMarks()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 9, true, false,
		[ "note13056_step_a", "note13056_step_b", "note13058_a", "note13058_b", "note13059_a", "note13059_b", "note13059_next_a", "note13059_next_b" ],
		[ < -15010.9, 2763.18, 957.713 >,
		  < -15106.9, 2667.18, 957.713 >,
		  < -14658.4, 2453.76, 1334.74 >,
		  < -14562.4, 2453.76, 1334.74 >,
		  < -13728.1, 3773.02, 1800.03 >,
		  < -13824.1, 3773.02, 1800.03 >,
		  < -13720.3, 5450, 1336.03 >,
		  < -13520.3, 5450, 1336.03 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 10, true, false,
		[ "13061", "13062", "13063", "13064", "13065", "13067", "13070", "note13071_corner", "note13066_13061_pair", "note13066_13062_pair", "note13066_13063_pair", "note13066_13064_pair", "note13066_13065_pair", "note13066_13067_pair" ],
		[ < -12186.9, 6140.37, 1652.68 >,
		  < -12573.7, 5907.05, 1337.44 >,
		  < -12072.7, 5823.73, 1551.17 >,
		  < -12198.6, 5652.98, 1494.12 >,
		  < -13054.1, 6431.63, 1815.1 >,
		  < -13001.1, 6209.59, 1811.32 >,
		  < -12977.8, 5624.91, 1811.32 >,
		  < -12857.7, 5616.19, 1811.32 >,
		  < -12074.9, 6140.37, 1652.68 >,
		  < -12461.7, 5907.05, 1337.44 >,
		  < -11960.7, 5823.73, 1551.17 >,
		  < -12086.6, 5652.98, 1494.12 >,
		  < -12942.1, 6431.63, 1815.1 >,
		  < -12889.1, 6209.59, 1811.32 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 11, true, false,
		[ "13072", "oct_robot_13082", "oct_robot_13083", "oct_robot_13084", "oct_robot_13085", "oct_robot_13086", "oct_robot_13106", "oct_robot_13107" ],
		[ < -12658.9, 7564.93, 1462.28 >,
		  < -10811.4, 7986.33, 1799.25 >,
		  < -10846.5, 7888.55, 1828.62 >,
		  < -10635.5, 7741.41, 1960.36 >,
		  < -10957.9, 6899.05, 2160.85 >,
		  < -10848.2, 7262.02, 2059.24 >,
		  < -10204.7, 5993.57, 2042.02 >,
		  < -10327.2, 6027.27, 2056.2 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 11, false, false,
		[ "13074", "13078", "13080" ],
		[ < -13111.6, 7746.14, 1733.1 >,
		  < -11204.4, 7752.36, 1734.81 >,
		  < -11636, 7805.85, 1732.58 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 12, true, false,
		[ "13108", "13109", "13110", "13111", "13112", "13115" ],
		[ < -10371, 4427.78, 1907.93 >,
		  < -10677.8, 4716.23, 1906.04 >,
		  < -10571.7, 4498.73, 1907.93 >,
		  < -10615.2, 4340.82, 1907.93 >,
		  < -10214, 4620.98, 1907.93 >,
		  < -10349.1, 4596.71, 1907.93 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 13, true, true,
		[ "13137", "13140", "13141", "13157", "13158", "13159", "13160", "13161", "13163", "13168" ],
		[ < -2319.15, -1511.37, 1469.03 >,
		  < -2518.4, -2046.27, 1604.41 >,
		  < -2245.78, -1997.74, 1604.41 >,
		  < 1764.02, -2319.93, 672.031 >,
		  < 1845.66, -2271.55, 672.031 >,
		  < 2017.19, -2278.06, 672.031 >,
		  < 1933.82, -2003.79, 672.031 >,
		  < 2117.39, -1675.17, 672.178 >,
		  < 2513.18, -1162.81, 674.019 >,
		  < 3826.89, -2349.44, 1298.22 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 13, false, true,
		[ "13131", "13132", "13133", "13134", "13135", "13136", "13138", "13142", "13166", "13167" ],
		[ < -3205.05, -1610.58, 1151.03 >,
		  < -2990.58, -1296.55, 1151.03 >,
		  < -3105.52, -1460.18, 1151.03 >,
		  < -2463.83, -1867.64, 1328.03 >,
		  < -2951.29, -1695.26, 1328.03 >,
		  < -2849.41, -1962.43, 1328.03 >,
		  < -2554.36, -1522.33, 1469.03 >,
		  < -2376.8, -1942.18, 1604.41 >,
		  < 3343.21, -2161.29, 1298.22 >,
		  < 3500.53, -2139.24, 1323.18 > ], true )
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 14, false, true,
		[ "13183" ],
		[ < 2698.63, 60.3494, 944.031 > ], true, true )
}

// Replay 13312-13348: exact accepted positions, not the rejected nav-shift attempts.
// Note 13317 keeps the arena approach guards local while the pilot heads inside.
void function CampaignEnemyMultiplier_BeaconReplayMarks()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 11, true, false,
		[ "13315", "13318", "13319", "13320", "13321", "13322", "13323", "13324", "13325", "13326", "13327", "13335" ],
		[ < -13744.6,9389.89,1779.51>, < -13870,9394.3,1780.09>,
		  < -13758.7,8946.38,1779.51>, < -14050.6,8924.49,1780.09>,
		  < -14245.9,9419.53,1780.09>, < -14326.8,8933.3,1780.09>,
		  < -14247.6,9374.21,1985.89>, < -14392.6,9403.98,1986.47>,
		  < -14392.5,9158.95,2103.87>, < -14218.4,8985.44,2103.87>,
		  < -14391.2,8708.4,2098.72>, < -13838.1,8408.45,2103.91> ], true )
	// 13342 and 13344 are already covered within 72 units by 13134 and 13138.
	// Preserve those seats rather than introduce two competing occupants.
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 13, false, true,
		[ "13341", "13343", "13345", "13346", "13347" ],
		[ < -2401.79,-1930.77,1328.03>, < -2796.33,-1498.86,1328.03>,
		  < -2306.56,-1554.8,1604.41>, < -2501.92,-2216.57,1604.41>,
		  < -2397.28,-2143.84,1604.41> ], true )
}

void function CampaignEnemyMultiplier_BeaconClimbOctoberMarks()
{
	CampaignEnemyMultiplier_BeaconClimbTopNotes()
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 14, true, false,
		[ "13195", "13196", "13208", "13210", "13211", "13212", "13213", "13223", "13224", "13228", "13230", "13238", "13240", "13241", "13242", "13246", "13247", "13250", "13252", "13253", "13254", "13255", "13256", "13260", "13261", "13263", "13269", "13273", "13275", "13277", "13279", "13280", "13281", "13283", "13285" ],
		[ < 3340.96, -1886.6, 2973.34 >,
		  < 3941.13, -2196.06, 2975.76 >,
		  < 3657.71, -1363.83, 3414.34 >,
		  < 3576.29, -1599.24, 3410.03 >,
		  < 3929.19, -1838.29, 3410.03 >,
		  < 3459.94, -2104.91, 3410.03 >,
		  < 4030.74, -2113.81, 3410.03 >,
		  < 3275.5, -2319.43, 3705.99 >,
		  < 3500.47, -2276.14, 3705.99 >,
		  < 3630.42, -2547.69, 3705.99 >,
		  < 4051.16, -2374.35, 3724.03 >,
		  < 4141.42, -2910.76, 3852.03 >,
		  < 4147.19, -3412.14, 3980.03 >,
		  < 4166.81, -3280.09, 3980.03 >,
		  < 3653.18, -3345.37, 4132.03 >,
		  < 3604.62, -3507.87, 4132.03 >,
		  < 3644.27, -3023.89, 4121.53 >,
		  < 3614.29, -2517.1, 4219.83 >,
		  < 3203.59, -2472.5, 4224.03 >,
		  < 4440.47, -1971.31, 4235.87 >,
		  < 4446.07, -1625.24, 4251 >,
		  < 4198.98, -1435.59, 4226.66 >,
		  < 4035.8, -1190.7, 4250.64 >,
		  < 3790.41, -1241.86, 4353.09 >,
		  < 3506.2, -1330.86, 4516.94 >,
		  < 2873.83, -1948.01, 4437.27 >,
		  < 2620.41, -1936.78, 4283.21 >,
		  < 2450.79, -2193.27, 4603.03 >,
		  < 2927.01, -2649.41, 4603.03 >,
		  < 3133.93, -3054.26, 4603.03 >,
		  < 2965.3, -2942.74, 4603.03 >,
		  < 2790.32, -2865.12, 4603.03 >,
		  < 4122.71, -3182.53, 4603.03 >,
		  < 4160.15, -3253.39, 4603.03 >,
		  < 3863.26, -3021.05, 4526.46 > ], true, true )
	thread CampaignEnemyMultiplier_BeaconClimbRoofDrops()
	thread CampaignEnemyMultiplier_BeaconOctoberWaves( "note13257_lower_drones", 14, 14,
		<4050,-1550,4230>, 1000.0,
		[ <4750,-1740,4410>, <4870,-1460,4500>, <4650,-1130,4430> ], 1, true )
	thread CampaignEnemyMultiplier_BeaconOctoberWaves( "note13257_upper_drones", 14, 14,
		<3200,-2520,4520>, 850.0,
		[ <2210,-2770,4700>, <2050,-2480,4780>, <2160,-2160,4720> ], 1, true )
}

// 13288 + Dec 13 top-tower pass: keep six accepted marks + two Stalkers (trimmed the four
// extra stationary Spectres note13288_a..d since the dish top has no nav paths), and add
// open-air top-tower drones plus mid-climb & top-deck checkpoints.
void function CampaignEnemyMultiplier_BeaconClimbTopNotes()
{
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 14, true, false,
		[ "13290", "13302", "13303", "13304", "13309", "13310",
		  "note13288_heavy_a", "note13288_heavy_b" ],
		[ <3842.49,-1640.13,4679.25>, <3740.22,-2635.06,4715.53>,
		  <3427.8,-3169.05,4797.68>, <3862.29,-3124.13,4788.8>,
		  <3348.54,-1880.23,4678.69>, <3217.03,-2320.14,4804.23>,
		  <3714.49,-1512.13,4686.59>, <3990.29,-2996.13,4773.35> ], true, true )
}

void function CampaignEnemyMultiplier_BeaconClimbCheckpoints()
{
	bool midSaved = false
	while ( GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() <= 14 && !midSaved )
	{
		wait 0.5
		if ( GetCurrentStartPointIndex() != 14 || false )
			continue
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			continue
		entity player = players[0]
		if ( player.IsTitan() || !player.IsOnGround() )
			continue
		float z = player.GetOrigin().z
		if ( z >= 3390.0 && z < 4500.0 )
		{
			wait 0.4
			if ( !IsValid( player ) || !IsAlive( player ) || !player.IsOnGround() || false )
				continue
			midSaved = true
			CheckPoint_ForcedSilent()
			printt( "[CampaignBeaconClimb] mid_checkpoint forced at", player.GetOrigin() )
		}
	}
}

void function CampaignEnemyMultiplier_BeaconTopDrones()
{
	const string phase = "beacon_outdoor_marks"
	// High sky seats well ABOVE the dish rim (z = 5150) so drones swoop down cleanly
	// without getting trapped under the dish underside (#25222).
	array<vector> seats = [ <4950, -2500, 5150>, <3600, -3950, 5150>, <2150, -2300, 5150>, <3600, -850, 5150> ]
	array<int> pending = [ 0, 1, 2, 3 ]
	vector rimGoal = <3650, -2350, 4880>
	int spawned = 0
	while ( GetMapName() == "sp_beacon" && GetCurrentStartPointIndex() <= 14 && !Flag( "TargetingModuleReplaced" ) && pending.len() > 0 )
	{
		wait 0.75
		if ( GetCurrentStartPointIndex() != 14 || false )
			continue
		array<entity> players = GetPlayerArray()
		if ( players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			continue
		entity player = players[0]
		if ( player.IsTitan() || player.IsWeaponDisabled() || player.GetOrigin().z < 4450.0 )
			continue
		if ( !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			continue
		int slot = pending[0]
		pending.remove( 0 )
		vector baseSeat = seats[slot]
		vector ornull clearSeat = null
		foreach ( float dz in [ 0.0, 140.0, -100.0 ] )
		{
			vector probe = baseSeat + Vector( 0, 0, dz )
			TraceResults hull = TraceHull( probe, probe + <0, 0, 1>, < -64, -64, -40>, <64, 64, 40>,
				player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
			if ( !hull.startSolid && hull.fraction >= 1.0 )
			{
				clearSeat = probe
				break
			}
		}
		if ( clearSeat == null )
		{
			printt( "[CampaignBeaconTopDrone] blocked seat", slot, baseSeat )
			continue
		}
		vector origin = expect vector( clearSeat )
		CampaignEnemySpawnDiagnostic sight = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, origin, true )
		if ( ( sight.inFOV && sight.hasLOS ) || !CampaignEnemyMultiplier_IsSpawnAreaClear( origin, 192.0 ) )
		{
			pending.append( slot )
			continue
		}
		entity drone = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_drone", TEAM_IMC, origin, <0, 0, 0>,
			"", "npc_drone_plasma", "", phase, "beacon_top_drone_" + slot, origin, true, false, false, false, false, false, true )
		if ( !IsValid( drone ) )
			continue
		spawned++
		CampaignEnemyMultiplier_RecordExtra( drone, phase )
		thread CampaignEnemyMultiplier_BeaconReconstructedClimbLifetime( drone )
		drone.AssaultSetGoalRadius( 160 )
		drone.AssaultSetFightRadius( 280 )
		drone.AssaultPoint( rimGoal )
		drone.SetEnemy( player )
		drone.SetEnemyLKP( player, player.GetOrigin() )
		thread CampaignEnemyMultiplier_EffectArenaStableCombat( drone, phase, false )
		printt( "[CampaignBeaconTopDrone] spawned", spawned, "slot", slot, "at", origin )
		wait 2.75
	}
}

void function CampaignEnemyMultiplier_BeaconClimbDropExit( entity npc, vector landing, vector exitOrigin )
{
	npc.EndSignal( "OnDeath" )
	npc.EndSignal( "OnDestroy" )
	float elapsed = 0.0
	while ( elapsed < 8.0 )
	{
		wait 0.25
		if ( false )
			continue
		elapsed += 0.25
		if ( !npc.IsOnGround() )
			continue
		if ( Distance2D( npc.GetOrigin(), landing ) >= 112.0 )
			break
		npc.AssaultSetGoalRadius( 32 )
		npc.AssaultSetFightRadius( 64 )
		npc.AssaultSetArrivalTolerance( 32 )
		npc.AssaultPoint( exitOrigin )
	}
	thread CampaignEnemyMultiplier_ContinuedWatchGround( npc, "note13218_roof_drop" )
	thread CampaignEnemyMultiplier_EffectArenaStableCombat( npc, "beacon_outdoor_marks" )
}

void function CampaignEnemyMultiplier_BeaconClimbRoofDrops()
{
	const string phase = "beacon_outdoor_marks"
	// 13214's marked floor was under solid roof geometry. The note13217 hole
	// has a clear full-height shaft here, verified by both engine collision masks.
	vector requested = <3328.85,-2136.24,3410.03>
	array<vector> exits = [ <3576.29,-1599.24,3410.03>, <3929.19,-1838.29,3410.03>,
		<3459.94,-2104.91,3410.03>, <4030.74,-2113.81,3410.03> ]
	array<int> deaths = [0]
	array<entity> watched
	bool armed = false
	while ( !CampaignEnemyMultiplier_BeaconOctoberWaveEnded( 14, 14 ) )
	{
		if ( !false && GetCurrentStartPointIndex() >= 13 )
		{
			foreach ( entity npc in GetNPCArray() )
			{
				if ( IsValid( npc ) && IsAlive( npc ) && npc.GetTeam() == TEAM_IMC
					&& npc.GetScriptName() == "campaign_enemy_multiplier_beacon_outdoor_marks"
					&& Distance2D( npc.GetOrigin(), requested ) < 800.0
					&& fabs( npc.GetOrigin().z - requested.z ) < 96.0 && !watched.contains( npc ) )
				{
					watched.append( npc )
					thread CampaignEnemyMultiplier_BeaconOctoberCountDeath( npc, deaths )
				}
			}
			array<entity> players = GetPlayerArray()
			if ( deaths[0] >= 3 && GetCurrentStartPointIndex() == 14
				&& players.len() > 0 && IsValid( players[0] ) && IsAlive( players[0] )
				&& !players[0].IsTitan() && !players[0].IsWeaponDisabled()
				&& Distance2D( players[0].GetOrigin(), requested ) < 1000.0
				&& fabs( players[0].GetOrigin().z - requested.z ) < 180.0 )
			{
				armed = true
				break
			}
		}
		wait 0.50
	}
	if ( !armed )
		return
	int spawned = 0
	float elapsed = 0.0
	entity previous = null
	while ( spawned < 4 && elapsed < 60.0 && !CampaignEnemyMultiplier_BeaconOctoberWaveEnded( 14, 14 ) )
	{
		wait 0.50
		array<entity> players = GetPlayerArray()
		if ( false || players.len() == 0 || !IsValid( players[0] ) || !IsAlive( players[0] ) )
			continue
		entity player = players[0]
		if ( player.IsWeaponDisabled() || player.IsTitan() )
			continue
		elapsed += 0.50
		if ( Distance2D( player.GetOrigin(), requested ) > 1200.0 || fabs( player.GetOrigin().z - requested.z ) > 220.0 )
			break
		// The preceding robot must actually leave the landing, not merely finish a timer.
		if ( IsValid( previous ) && IsAlive( previous )
			&& ( !previous.IsOnGround() || Distance2D( previous.GetOrigin(), requested ) < 112.0 ) )
			continue
		vector ornull ground = CampaignEnemyMultiplier_BeaconClimbGround( requested, player )
		if ( ground == null )
			continue
		vector landing = expect vector( ground )
		vector air = landing + <0,0,400>
		TraceResults shaft = TraceHull( air, landing, < -16,-16,0>, <16,16,72>,
			player, TRACE_MASK_NPCWORLDSTATIC, TRACE_COLLISION_GROUP_NONE )
		TraceResults visibleShaft = TraceHull( air, landing, < -16,-16,0>, <16,16,72>,
			player, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER )
		if ( shaft.startSolid || shaft.fraction < 1.0 || visibleShaft.startSolid || visibleShaft.fraction < 1.0
			|| !CampaignEnemyMultiplier_IsSpawnAreaClear( air, 112.0 )
			|| !CampaignEnemyMultiplier_IsSpawnAreaClear( landing, 112.0 )
			|| !CampaignEnemyMultiplier_CanSpawnExtra( phase ) )
			continue
		CampaignEnemySpawnDiagnostic birth = CampaignEnemyMultiplier_ClassifySpawnAnchor( player, air, true )
		if ( birth.inFOV && birth.hasLOS )
			continue
		vector exitOrigin = landing
		bool exitFound = false
		for ( int exitIndex = 0; exitIndex < exits.len(); exitIndex++ )
		{
			vector candidate = exits[( spawned + exitIndex ) % exits.len()]
			if ( CampaignEnemyMultiplier_BeaconClimbGround( candidate, player ) != null
				&& CampaignEnemyMultiplier_IsSpawnAreaClear( candidate, 72.0 ) )
			{
				exitOrigin = candidate
				exitFound = true
				break
			}
		}
		if ( !exitFound )
			continue
		entity npc = CampaignEnemyMultiplier_SpawnDetachedNPC( "npc_spectre", TEAM_IMC, air, <0,0,0>,
			"mp_weapon_hemlok_smg", "", "", phase, "note13218_roof_" + spawned, requested, true )
		if ( IsValid( npc ) )
		{
			CampaignEnemyMultiplier_RecordExtra( npc, phase )
			thread CampaignEnemyMultiplier_BeaconReconstructedClimbLifetime( npc )
			thread CampaignEnemyMultiplier_BeaconClimbDropExit( npc, landing, exitOrigin )
			previous = npc
			spawned++
			wait 1.0
		}
	}
	printt( "[CampaignBeaconClimb] roof drops", spawned, "requested", 4, "room_deaths", deaths[0] )
}

void function CampaignEnemyMultiplier_BeaconLateAuthoredBeats()
{
	CampaignEnemyMultiplier_BeaconIntroWalkMarks()
	CampaignEnemyMultiplier_BeaconOctober3OutdoorMarks()
	CampaignEnemyMultiplier_BeaconReplayMarks()
	CampaignEnemyMultiplier_BeaconOctoberMarks()
	CampaignEnemyMultiplier_BeaconOctoberNotes()
	CampaignEnemyMultiplier_BeaconClimbOctoberMarks()
	thread CampaignEnemyMultiplier_BeaconClimbCheckpoints()
	thread CampaignEnemyMultiplier_BeaconTopDrones()
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 14, true, false,
		[ "23352", "23355", "23358", "24718", "24720" ],
		[ <3620.49,-654.672,3064.03>, <3184.6,-478.571,3232.03>, <3679.61,-440.298,3400.03>,
		  <4666.68,-2137.53,4603.03>, <4750.44,-1933.74,4603.03> ], true, true )
	CampaignEnemyMultiplier_BeaconOutdoorMarks()
	CampaignEnemyMultiplier_BeaconSeptember29Marks()
	CampaignEnemyMultiplier_BeaconReconstructedCraneMarks()
	CampaignEnemyMultiplier_BeaconReconstructedAreaMarks()
	thread CampaignEnemyMultiplier_BeaconReturnReinforcements()
	// Native ground spawners and linked move destinations, cross-checked against
	// sp_beacon_script.ent. Airborne dropship seating coordinates are excluded.
	// These are new authored beats, not recovered coordinates for the lost marks.
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_first", "beacon_first_landing", 6,
		< -5900, -3810, 1580>, 1800.0, 550.0,
		[ < -5390.16, -4354.05, 1568>, < -6284.16, -3764.05, 1568>, < -6309.84, -3100.51, 1608>, < -6422.95, -3038.74, 1615.02> ], 12, 0.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_first", "beacon_first_tower_route", 6,
		< -6520, -3650, 1620>, 1600.0, 550.0,
		[ < -6942.65, -3119.55, 1618.53>, < -6859.18, -3091.41, 1618.54>, < -6527.14, -4562.47, 1626.78> ], 12, 3.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_first", "beacon_first_followup", 6,
		< -6220, -3650, 1600>, 1700.0, 550.0,
		[ < -5390.16, -4354.05, 1568>, < -6284.16, -3764.05, 1568>, < -6309.84, -3100.51, 1608>, < -6942.65, -3119.55, 1618.53> ], 8, 16.0, true )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_second", "beacon_second_lower_deck", 7,
		< -8550, -2550, 1360>, 1750.0, 650.0,
		[ < -7962.46, -2269.05, 1448.97>, < -8625.74, -2160.64, 1400>, < -8492.41, -2643.73, 1323.01>, < -8532.6, -2403.6, 1324.01> ], 14, 0.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_second", "beacon_second_inner_deck", 7,
		< -9310, -2720, 1420>, 1650.0, 650.0,
		[ < -9231.9, -2725.63, 1323.99>, < -9225.7, -2512.55, 1323>, < -8831.32, -3127.37, 1400.01>, < -9149.65, -2184.54, 1400> ], 14, 3.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_second", "beacon_second_roof_approach", 7,
		< -9410, -3570, 1740>, 1700.0, 550.0,
		[ < -9755.5, -3134.38, 1636.72>, < -9608.86, -3288.74, 1630.15>, < -9102.54, -4180.73, 1945.27>, < -9298.58, -4292.82, 1945.22> ], 12, 2.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_second", "beacon_second_followup", 7,
		< -9300, -2950, 1470>, 1700.0, 600.0,
		[ < -9149.65, -2184.54, 1400>, < -9231.9, -2725.63, 1323.99>, < -9755.5, -3134.38, 1636.72> ], 8, 20.0, true )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_pillars", "beacon_pillar_entry", 8,
		< -10100, -3100, 1460>, 1800.0, 650.0,
		[ < -10310.7, -2218.65, 1328>, < -9100.82, -3958.47, 1585.23> ], 10, 0.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_pillars", "beacon_pillar_far_floor", 8,
		< -11620, -2800, 1328>, 1800.0, 650.0,
		[ < -11562.7, -2966.54, 1331>, < -11569, -3029.46, 1328.42>, < -11933.2, -2686.5, 1341>, < -12222.5, -2511.99, 1280> ], 10, 0.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_pillars", "beacon_pillar_exit", 8,
		< -13000, -2400, 1350>, 1650.0, 550.0,
		[ < -13296.9, -2310.28, 1374.75>, < -13369.1, -2306.67, 1374.75> ], 10, 0.0, false )
	// 13037: replace roaming approach extras with held human firing positions.
	thread CampaignEnemyMultiplier_BeaconOutdoorBatch( 10, true, false,
		[ "dish_lower_0", "dish_lower_1", "dish_lower_2", "dish_upper_1" ],
		[ < -12834.1, 6138.9, 1344>, < -13096.8, 6143.96, 1344>, < -12982.9, 6115.78, 1344>,
		  < -12118.7, 5656.05, 1504> ], true ) // 13064 replaces the overlapping upper_0.
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_arena", "beacon_dish_arena_west", 11,
		< -12700, 7450, 1630>, 1800.0, 650.0,
		[ < -12914, 7834, 1765.07>, < -13118, 7477.66, 1765.06>, < -12512.5, 6988, 1728>, < -12562, 7418, 1494.25> ], 20, 0.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_arena", "beacon_dish_arena_east", 11,
		< -11950, 7570, 1530>, 1800.0, 650.0,
		[ < -11874, 7562, 1494.25>, < -12178, 7850, 1494.98>, < -12081.9, 7313.64, 1494.26>, < -11576, 7792, 1728> ], 20, 0.0, false )
	thread CampaignEnemyMultiplier_ContinuedBeat( "beacon_late_arena", "beacon_dish_arena_followup", 11,
		< -12300, 7500, 1550>, 1900.0, 650.0,
		[ < -12327.1, 7821.09, 1488.06>, < -12482, 7322, 1494.25>, < -11890, 7450, 1494.25>, < -11550.5, 7700.5, 1728>,
		  < -12178, 7850, 1494.98> ], 14, 18.0, true )
}

void function CampaignEnemyMultiplier_FoldAuthoredBeats()
{
	// Optional on-foot road; cancelled permanently on the first embark.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_hill_foot", "fold_marks_10017_10019", 5,
		<6794, -5372, 3385>, 1700.0, 550.0,
		[ <6822.56,-5684.2,3411.08>, <6765.91,-5060.09,3358.41> ], 10 )
	// Optional on-foot road; cancelled permanently on the first embark.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_hill_foot", "fold_marks_10021_10022_10023_10024_10025", 5,
		<5779, -4213, 3038>, 1700.0, 550.0,
		[ <5655.02,-3908.86,3027.11>, <5675.79,-3994.37,3024.9>, <5730.4,-4327.43,3024.35>, <5795.27,-4445.78,3046.47>, <6038.85,-4389.5,3064.81> ], 10 )
	// Optional on-foot road; cancelled permanently on the first embark.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_hill_foot", "fold_marks_10031_10032_10034_10035", 5,
		<6360, -2799, 2907>, 1700.0, 550.0,
		[ <6719.18,-2461.05,2901.3>, <6362.7,-2473.02,2861.29>, <6683.09,-2716.27,2842.7>, <5673.72,-3544.19,3020.8> ], 10 )
	// Optional on-foot road; cancelled permanently on the first embark.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_hill_foot", "fold_marks_10039_10040", 5,
		<6412, -2638, 2840>, 1700.0, 550.0,
		[ <6334.73,-2679.98,2833.87>, <6489.04,-2595.54,2846.95> ], 10 )
	// Optional on-foot road; cancelled permanently on the first embark.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_hill_foot", "fold_marks_10043_10045_10050_10053", 5,
		<7877, -3081, 2932>, 1700.0, 550.0,
		[ <7457.53,-2818.17,2879.83>, <8085.76,-3732.82,2912.01>, <7715.44,-3496.02,2826.15>, <8249.83,-2275.08,3110.39> ], 10 )

	// Accepted mobile markers: 9809, 9810, 9813, 9815, 9816.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9809_9810_9813_9815_9816", 1,
		< -10957, -7980, 3521>, 1200.0, 550.0,
		[ < -10956.8,-8036.38,3521.03>, < -11208.7,-7911.44,3521.03>, < -11037.6,-8005.33,3521.03>, < -10750.3,-8150.3,3521.03>, < -10831,-7798.2,3521.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9818, 9819, 9821.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9818_9819_9821", 1,
		< -10454, -7967, 3628>, 1200.0, 550.0,
		[ < -10443.4,-7960.4,3648.03>, < -10357.3,-7747.86,3651.83>, < -10562,-8192.25,3584.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9824.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9824", 1,
		< -9954, -7392, 3648>, 1450.0, 550.0,
		[ < -9953.69,-7391.73,3648.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9833, 9834.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9833_9834", 1,
		< -8651, -5747, 3776>, 1450.0, 550.0,
		[ < -8591.75,-5907.68,3776.03>, < -8709.38,-5586.01,3775.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9839, 9840.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9839_9840", 1,
		< -8180, -5053, 3904>, 1300.0, 550.0,
		[ < -8219.53,-4914.69,3904.03>, < -8140.85,-5191.94,3904.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9843, 9844, 9848, 9849, 9854.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9843_9844_9848_9849_9854", 1,
		< -7588, -4177, 4099>, 1200.0, 550.0,
		[ < -7869.46,-4377.24,4032.03>, < -7628.46,-4467.92,4080.03>, < -7614.62,-4124.44,4128.03>, < -7485.25,-4074.98,4128.03>, < -7342.96,-3842.91,4128.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9856, 9857, 9858, 9859, 9861.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9856_9857_9858_9859_9861", 1,
		< -6641, -3644, 4045>, 1400.0, 550.0,
		[ < -7150.59,-3539.27,4124.31>, < -7042.4,-3553.34,4124.31>, < -6341.7,-3567.43,3992.77>, < -6199.36,-3820.11,3992.77>, < -6472.81,-3741.91,3992.77> ], 12, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9864, 9867.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9864_9867", 1,
		< -5868, -4461, 4000>, 1250.0, 550.0,
		[ < -5866.46,-4254.47,4000.03>, < -5868.6,-4667.09,4000.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9885, 9888.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9885_9888", 1,
		< -6278, -6937, 3409>, 1400.0, 550.0,
		[ < -6170.47,-6678.65,3424.69>, < -6385.88,-7195.46,3392.49> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9891, 9892, 9894.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9891_9892_9894", 1,
		< -6705, -7766, 3632>, 1250.0, 550.0,
		[ < -6457.91,-7428.17,3631.41>, < -6905.97,-8047.78,3632.03>, < -6752.03,-7822.84,3632.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9897, 9898.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9897_9898", 1,
		< -6374, -8487, 3632>, 1150.0, 550.0,
		[ < -6250.21,-8526.14,3632.03>, < -6496.99,-8448.44,3632.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9903, 9905.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9903_9905", 1,
		< -5827, -7738, 3634>, 1150.0, 550.0,
		[ < -5875.95,-7586.74,3632.03>, < -5778.1,-7888.89,3636.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9906, 9907, 9908.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9906_9907_9908", 1,
		< -5485, -8060, 3631>, 1200.0, 550.0,
		[ < -5296.86,-7979.27,3632.03>, < -5610.88,-7992.37,3629.57>, < -5547.75,-8207.82,3632.03> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9909, 9911, 9912.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9909_9911_9912", 1,
		< -4976, -8236, 3632>, 1300.0, 550.0,
		[ < -4818.57,-8285.43,3632.03>, < -5016.95,-8409.76,3633.23>, < -5092.61,-8013.78,3632.03> ], 12, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9921, 9922, 9923.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9921_9922_9923", 1,
		< -1061, -9688, 3358>, 1350.0, 550.0,
		[ < -834.345,-9867.85,3359.16>, < -1118.16,-9601.48,3357.57>, < -1231.31,-9593.53,3357.57> ], 12, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9925, 9926, 9927.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9925_9926_9927", 1,
		< -146, -9843, 3361>, 1200.0, 550.0,
		[ < -460.912,-9796.1,3362.05>, < -247.423,-9919.72,3360.95>, <271.512,-9812.96,3360.95> ], 10, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9930, 9931, 9933, 9934, 9936.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_marks_9930_9931_9933_9934_9936", 1,
		<836, -9277, 3423>, 1200.0, 550.0,
		[ <824.413,-9453.38,3421.57>, <690.629,-9536.56,3421.58>, <910.625,-9303.82,3424.03>, <953.987,-8879.88,3424.03>, <800.198,-9211.92,3424.03> ], 12, 0.0, false, "TRDoorHackable" )
	// Accepted mobile markers: 9938, 9939, 9940, 9941, 9943.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_bridge", "fold_marks_9938_9939_9940_9941_9943", 3,
		<1581, -8892, 3426>, 1600.0, 550.0,
		[ <1381.11,-9089.23,3426.89>, <1894.6,-9097.5,3426.89>, <1384.9,-8761.53,3425.85>, <1716.11,-8598.43,3423.66>, <1527.41,-8915.64,3424.43> ], 14, 0.0, false, "" )
	// Accepted mobile markers: 9946, 9947, 9949, 9952.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_bridge", "fold_marks_9946_9947_9949_9952", 3,
		<2357, -8630, 3280>, 1550.0, 550.0,
		[ <2273.78,-9031.42,3423.6>, <2426.44,-8777.66,3266.03>, <2462.22,-8616.41,3228.72>, <2265.01,-8094.73,3199.66> ], 14, 0.0, false, "" )
	// Accepted mobile markers: 9957, 9969, 9971.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_bridge", "fold_marks_9957_9969_9971", 3,
		<2978, -7397, 3384>, 1450.0, 550.0,
		[ <2713.25,-7539.72,3301.9>, <2979.6,-7297.43,3423.88>, <3241.47,-7352.63,3427.38> ], 12, 0.0, false, "" )
	// Accepted corridor markers now hold posts through the BT-call approach.
	thread CampaignEnemyMultiplier_FoldBeat( "fold_reunion", "fold_marks_9974_9978", 3,
		<3340, -6732, 3360>, 1250.0, 550.0,
		[ <3424.5,-6947.18,3359.65>, <3256.13,-6515.9,3359.54> ], 10, 0.0, false, "", true )
	// Accepted mobile markers: 9991, 9992, 9993, 9994, 9995, 9996.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_reunion", "fold_marks_9991_9992_9993_9994_9995_9996", 4,
		<4132, -6270, 3337>, 1500.0, 550.0,
		[ <4063.44,-6199.99,3322.57>, <3943.38,-6007.03,3325.12>, <3945.89,-6314.04,3323.01>, <3874.71,-6387.5,3335.65>, <4362.59,-6463.81,3342.96>, <4604.24,-6246.26,3374.24> ], 8, 0.0, false, "" )
	// Finite follow-up from clean, reusable floors: 9946, 9949, 9952.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_bridge", "fold_followup_9946_9949_9952", 3,
		<2334, -8581, 3284>, 1550.0, 550.0,
		[ <2273.78,-9031.42,3423.6>, <2462.22,-8616.41,3228.72>, <2265.01,-8094.73,3199.66> ], 8, 12.0, true, "" )
	// Finite follow-up from clean, reusable floors: 9957, 9969, 9971.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_bridge", "fold_followup_9957_9969_9971", 3,
		<2978, -7397, 3384>, 1450.0, 550.0,
		[ <2713.25,-7539.72,3301.9>, <2979.6,-7297.43,3423.88>, <3241.47,-7352.63,3427.38> ], 8, 22.0, true, "" )
	// Finite follow-up from clean, reusable floors: 9909, 9911, 9912.
	thread CampaignEnemyMultiplier_ContinuedBeat( "fold_smart", "fold_followup_9909_9911_9912", 1,
		< -4976, -8236, 3632>, 1300.0, 550.0,
		[ < -4818.57,-8285.43,3632.03>, < -5016.95,-8409.76,3633.23>, < -5092.61,-8013.78,3632.03> ], 6, 14.0, true, "TRDoorHackable" )
}
