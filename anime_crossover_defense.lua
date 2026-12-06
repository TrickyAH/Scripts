-- AnimeCrossover, bundled by tools/bundle_modules.py from games/animecrossover/animecrossover.
if shared.AnimeCrossoverHub then
	pcall(shared.AnimeCrossoverHub.unload)
end

local __bundleModules = {}
local __bundleCache = {}

local function __bundleRequire(id)
	local cached = __bundleCache[id]
	if cached ~= nil then
		return cached
	end
	local loader = __bundleModules[id]
	if loader == nil then
		error("bundle: no module " .. id, 2)
	end
	local result = loader()
	__bundleCache[id] = result
	return result
end

__bundleModules["games/animecrossover/animecrossover"] = function()
	--!strict
	-- Anime Crossover Defense:RE (tower defense), universe 5954484868: lobby 17399149936, matches 17399170300. the
	-- standalone build of interestng/sottoro game/animecrossover: every module here is a copy of that one, and this
	-- entry differs only in what it leaves out (sottoro's Performance box) and in what a teleport re-runs (the
	-- published file). checked live 2026-11-28

	local autoplayModule = __bundleRequire("games/animecrossover/autoplay/engine")
	local automationModule = __bundleRequire("games/animecrossover/run/automation")
	local debugLog = __bundleRequire("games/animecrossover/debug")
	local joinerModule = __bundleRequire("games/animecrossover/lobby/joiner")
	local match = __bundleRequire("games/animecrossover/match")
	local panel = __bundleRequire("games/animecrossover/macro/panel")
	local sottoro = __bundleRequire("sottoro")
	local summonModule = __bundleRequire("games/animecrossover/lobby/summon")
	local unitsModule = __bundleRequire("games/animecrossover/run/units")
	local webhookModule = __bundleRequire("games/animecrossover/run/webhook")
	local world = __bundleRequire("games/animecrossover/world")

	-- the published file, run again in the next server after every lobby <-> match teleport
	sottoro.SOURCE =
		'loadstring(game:HttpGet("https://raw.githubusercontent.com/TrickyAH/Scripts/main/anime_crossover_defense.lua"))()'

	local hub = sottoro.init({
		manifest = {
			name = "Anime Crossover Defense",
			status = "beta",
			changelog = {
				{
					version = "0.4.2",
					changes = {
						"recorded skips press at the same second on the skip timer as in the recording, not as soon as it opens",
					},
				},
				{
					version = "0.4.1",
					changes = {
						"macros record wave skips voted by hand and play them back in the same wave",
						"macros record Bulma's Dragon Radar wish (which of the three) and make it again once the wish is ready",
						"macros record where Solo Gamer's level points go (attack, range, crit damage) and spend them the same way",
						"macros record which Spellbook spell Elf Mage casts (and its element) and wait for the mana in playback",
					},
				},
				{
					version = "0.4.0",
					changes = {
						"macros record by wrapping the game's own unit calls: queued placements, the game's auto upgrade and auto ultimate switches",
						"playback places without waiting for coins, never waits behind a saving upgrade, no longer skips upgrades past upgrade 2",
						"autoplay: one point, spread and distance with a live preview, one Units card for every slot",
						"stage macros picked by mode then stage, a debug log to copy from the Player tab",
						"webhook results send again and list the drops",
						"macros record evolved units (evo Nami and every other ue id) and their upgrades",
						"playback uses every slot a unit is equipped in, so a unit in two slots no longer stops at the first cap",
						"a double press while placing no longer records the same unit twice (playback placed one too many)",
						"macros already holding a unit twice play it once, so later units (All Might) are not held up",
					},
				},
				{
					version = "0.2.0",
					changes = {
						"auto join raids, elemental caverns, the challenge rift, daily and weekly challenges, chaos boss and the infinity leaderboard (untested)",
						"stage macros for every mode, challenge rift macros per map",
						"auto summon with wanted units, a reserve and a cap, and going back to the lobby when one is on the banner (untested)",
						"Discord webhook for stage results and summon hits (untested)",
						"autoplay: places your hotbar around the enemy path by path percent, distance, coverage and priority, and upgrades by priority, path and cap (untested)",
						"auto ability: the game's auto ultimate on every placed unit (untested)",
						"fewer options: most settings are now fixed defaults; Join is one list plus a difficulty",
					},
				},
				{
					version = "0.1.0",
					changes = {
						"auto join story: a picked stage, or story progression up to a difficulty",
						"macro record and play by wave, wave timing, money or time, stage macros, import and export",
						"auto start, auto skip waves, next stage, replay or lobby when the run ends",
					},
				},
			},
		},
		tabs = {
			{ name = "Join", icon = "log-in" },
			{ name = "Macro", icon = "clapperboard" },
			{ name = "Autoplay", icon = "bot" },
			{ name = "Run", icon = "flag" },
			{ name = "Summon", icon = "sparkles" },
			{ name = "Webhook", icon = "send" },
			{ name = "Player", icon = "user" },
		},
	})

	local ui = hub.ui
	local currentMatch = if world.isMatch() then match.new() else nil
	local folder = ui:folder()

	local function ready(fn: () -> ())
		ui:onReady(fn)
	end

	-- built further down; auto join waits while it summons, and the run end asks it about the lobby
	local summons: summonModule.Summon

	local alerts = webhookModule.build(ui:groupbox("Webhook", "left", "Discord", "send"), {
		match = currentMatch,
		notify = hub.notify,
	})

	local join = joinerModule.build({
		join = ui:groupbox("Join", "left", "Auto join", "log-in"),
		status = ui:groupbox("Join", "right", "Status", "activity"),
	}, {
		jobs = hub.jobs,
		notify = hub.notify,
		ready = ready,
		busy = function(): boolean
			return summons ~= nil and summons.busy()
		end,
	})

	local macros = panel.build({
		ui = ui,
		jobs = hub.jobs,
		notify = hub.notify,
		match = currentMatch,
		folder = folder,
	})

	local autoplay = autoplayModule.build({
		ui = ui,
		jobs = hub.jobs,
		notify = hub.notify,
		match = currentMatch,
		folder = folder,
		macroPlaying = macros.playing,
	})

	local run = automationModule.build({
		start = ui:groupbox("Run", "left", "Run", "flag"),
	}, {
		jobs = hub.jobs,
		notify = hub.notify,
		ready = ready,
		match = currentMatch,
		wantsLobby = function(): boolean
			return summons ~= nil and summons.wantsLobby()
		end,
	})

	local unitControls = unitsModule.build({
		ability = ui:groupbox("Run", "right", "Abilities", "zap"),
	}, {
		jobs = hub.jobs,
		match = currentMatch,
	})

	summons = summonModule.build({
		run = ui:groupbox("Summon", "left", "Auto summon", "sparkles"),
		wanted = ui:groupbox("Summon", "right", "Wanted units", "target"),
		banner = ui:groupbox("Summon", "right", "Banner now", "image"),
	}, {
		jobs = hub.jobs,
		notify = hub.notify,
		ready = ready,
		folder = folder,
		alert = alerts.summonHit,
	})

	ui:sessionPanel("Player", "left")

	-- the log testers paste back (debug.luau): playback, recordings, auto join and summon, run results and errors
	debugLog.start(folder, "0.4.0")
	if currentMatch then
		currentMatch:onEnd(function(result)
			debugLog.log("run", if result.won then "the run was won" else "the run was lost")
		end)
	end
	local debugBox = ui:groupbox("Player", "right", "Debug log", "bug")
	debugBox:label("Testing? Press Copy debug log and send what it copied to the developer.", true)
	debugBox:button("Copy debug log", function()
		local text = debugLog.text()
		if sottoro.capability.get().clipboard(text) then
			hub.notify("Debug log", "Copied " .. #string.split(text, "\n") .. " lines")
		else
			hub.notify("Debug log", "No clipboard here; the file is " .. folder .. "/debug.log")
		end
	end)
	debugBox:button("Clear debug log", function()
		debugLog.clear()
		hub.notify("Debug log", "Cleared")
	end)

	hub.maid:add(function()
		debugLog.stop()
		for _, object in { join, macros, autoplay, run, unitControls, summons, alerts } :: { any } do
			pcall(object.destroy, object)
		end
		if currentMatch then
			currentMatch:destroy()
		end
	end)

	ui:onReady(function()
		pcall(sottoro.reexec.queue, hub.capabilities.teleportQueue)
	end)

	ui:finish()

	return hub
end

__bundleModules["games/animecrossover/world"] = function()
	--!strict
	-- every handle into Anime Crossover Defense:RE (universe 5954484868, Fish Bean Studio): lobby 17399149936,
	-- matches in 17399170300 ("Play Level"). plain RemoteEvents / RemoteFunctions under ReplicatedStorage, no network
	-- library. call shapes below are the game's own call sites (UnitGameplayActions, PlayContext, TeleportRoomContext,
	-- EndOfGame, StartNextWaveContext), each checked live on 2026-11-28, place version 512 (lobby)
	--
	-- never touched: DevProducts.*, Settings.Surrender, the Studio-only UnitBenchmarkRemote

	local sottoro = __bundleRequire("sottoro")

	local guard = sottoro.guard
	local services = sottoro.services

	local world = {}

	world.LOBBY_PLACE = 17399149936
	world.MATCH_PLACE = 17399170300

	local ReplicatedStorage = services.get("ReplicatedStorage")

	local cache: { [string]: any } = {}

	local function find(path: { string }): Instance?
		local node: Instance? = ReplicatedStorage
		for _, name in path do
			node = node and node:FindFirstChild(name)
		end
		return node
	end

	local function module(name: string, path: { string }): any?
		if cache[name] ~= nil then
			return cache[name]
		end
		local node = find(path)
		if not node then
			return nil
		end
		local ok, result = guard.callNow(require, node)
		if ok and type(result) == "table" then
			cache[name] = result
			return result
		end
		return nil
	end

	local function remote(path: { string }): any?
		return find(path)
	end

	local function valueOf(parent: Instance?, name: string): any
		local node = parent and parent:FindFirstChild(name)
		return node and (node :: any).Value
	end

	function world.localPlayer(): Player
		return services.get("Players").LocalPlayer
	end

	function world.isLobby(): boolean
		return game.PlaceId == world.LOBBY_PLACE
	end

	function world.isMatch(): boolean
		return game.PlaceId == world.MATCH_PLACE
	end

	function world.stageInfo(): any?
		return module("StageInfo", { "ModuleScripts", "StageInfo" })
	end

	function world.unitInfo(): any?
		return module("UnitInfo", { "ModuleScripts", "UnitInfo" })
	end

	function world.root(): BasePart?
		local character = world.localPlayer().Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root else nil
	end

	-- lobby ------------------------------------------------------------------------------------------------------

	type Stage = {
		world: string,
		stage: string,
		id: string,
		name: string,
		worldName: string,
		worldNumber: number,
		-- 1..3 story, 4 is the infinite stage
		number: number,
		infinite: boolean,
	}

	-- StageInfo.Story[WorldN].Stages[StageN] = { StageID, Name, StageType, ... }, World1..World7 with 3 story stages
	-- and an infinite Stage4 each. sorted world then stage
	function world.storyStages(): { Stage }
		local info = world.stageInfo()
		local out: { Stage } = {}
		if not info or type(info.Story) ~= "table" then
			return out
		end
		for worldKey, worldData in info.Story do
			if type(worldData) == "table" and type(worldData.Stages) == "table" then
				for stageKey, stage in worldData.Stages do
					if type(stage) == "table" and type(stage.StageID) == "string" then
						table.insert(out, {
							world = worldKey,
							stage = stageKey,
							id = stage.StageID,
							name = tostring(stage.Name or stage.StageID),
							worldName = tostring(worldData.Name or worldKey),
							worldNumber = tonumber(worldData.WorldNumber)
								or tonumber(string.match(worldKey, "%d+"))
								or 0,
							number = tonumber(string.match(stageKey, "%d+")) or 0,
							infinite = stage.Infinity == true or stage.StageType == "Infinity",
						})
					end
				end
			end
		end
		table.sort(out, function(a, b)
			if a.worldNumber ~= b.worldNumber then
				return a.worldNumber < b.worldNumber
			end
			return a.number < b.number
		end)
		return out
	end

	-- StageInfo.StageIDs[stageId] = the stage's table (Name, StageType, ...), for every mode's stages
	function world.stageById(stageId: string): { name: string, kind: string }?
		local info = world.stageInfo()
		local stage = info and type(info.StageIDs) == "table" and info.StageIDs[stageId]
		if type(stage) ~= "table" then
			return nil
		end
		return { name = tostring(stage.Name or stageId), kind = tostring(stage.StageType or "?") }
	end

	-- ModuleScripts.ChallengeRift's map list (its getMapFromSeed picks one per floor), copied 2026-11-28
	world.RIFT_STAGE = "c01s01"
	world.RIFT_MAPS = {
		"World1Level1",
		"World1Level2",
		"World1Level3",
		"World2Level1",
		"World2Level2",
		"World2Level3",
		"World3Level1",
		"World3Level2",
		"World3Level3",
		"World4Level1",
		"World4Level2",
		"World4Level3",
		"World5Level1",
		"World5Level2",
		"World5Level3",
	}

	-- what a stage macro is bound under: the stage id, or for the challenge rift the rift plus this floor's map
	-- (GameRules.MapName)
	function world.bindingKey(): string?
		local stageId = world.stageId()
		if stageId == world.RIFT_STAGE then
			local map = world.gameRule("MapName")
			if type(map) == "string" and map ~= "" then
				return stageId .. "@" .. map
			end
		end
		return stageId
	end

	-- every stage id StageInfo knows, with its name and type, for the stage macro picker
	function world.allStages(): { { id: string, name: string, kind: string } }
		local info = world.stageInfo()
		local out = {}
		if not info or type(info.StageIDs) ~= "table" then
			return out
		end
		for id, stage in info.StageIDs do
			if type(id) == "string" and type(stage) == "table" then
				table.insert(
					out,
					{ id = id, name = tostring(stage.Name or id), kind = tostring(stage.StageType or "?") }
				)
			end
		end
		table.sort(out, function(a, b)
			return a.id < b.id
		end)
		return out
	end

	-- DIFFICULTY_PROGRESSION.Story.Order: Normal, Hard, Extreme, Nightmare (Nightmare needs the commander line)
	function world.difficulties(): { string }
		local info = world.stageInfo()
		local order = info
			and info.DIFFICULTY_PROGRESSION
			and info.DIFFICULTY_PROGRESSION.Story
			and info.DIFFICULTY_PROGRESSION.Story.Order
		if type(order) == "table" then
			return table.clone(order)
		end
		return { "Normal", "Hard", "Extreme", "Nightmare" }
	end

	-- PlayContext:36 GivePlayerData:InvokeServer("StoryDiffCleared") -> { [stageId] = highest difficulty cleared }
	function world.storyCleared(): { [string]: string }?
		local fn = remote({ "RemoteFunctions", "GivePlayerData" })
		if not fn then
			return nil
		end
		local ok, answer = guard.call(fn.InvokeServer, fn, "StoryDiffCleared")
		if not ok then
			return nil
		end
		return if type(answer) == "table" then answer else {}
	end

	-- the player's chamber (an ObjectValue the server sets once the room's hitbox is touched)
	local function chamberValue(): ObjectValue?
		local holder = world.localPlayer():FindFirstChild("TeleportValue")
		local value = holder and holder:FindFirstChild("Chamber")
		return if value and value:IsA("ObjectValue") then value else nil
	end

	function world.chamber(): Instance?
		local value = chamberValue()
		return value and value.Value
	end

	-- Workspace.TeleportRoomStory.Teleporters.Story: 8 rooms, each with Values.ChamberStatus (0 free, 1 owned,
	-- 2 stage picked), Values.OwnerName and a HitBox part
	function world.freeStoryRoom(): Instance?
		return world.freeRoom("TeleportRoomStory", "Story")
	end

	-- the same rooms exist per mode, 8 each: TeleportRoomRaid.Teleporters.Raid, TeleportRoomEleCaverns.Teleporters
	-- .EleCaverns, TeleportRoomArtifactRift.Teleporters.ArtifactRift (mapped 2026-11-28, only Story entered live)
	function world.freeRoom(hubName: string, folderName: string): Instance?
		local hub = workspace:FindFirstChild(hubName)
		local teleporters = hub and hub:FindFirstChild("Teleporters")
		local rooms = teleporters and teleporters:FindFirstChild(folderName)
		if not rooms then
			return nil
		end
		for _, room in rooms:GetChildren() do
			local values = room:FindFirstChild("Values")
			if
				values
				and room:FindFirstChild("HitBox")
				and valueOf(values, "ChamberStatus") == 0
				and valueOf(values, "OwnerName") == ""
			then
				return room
			end
		end
		return nil
	end

	-- the room flow, verified live 2026-11-28 on w01s01 Normal: standing on a free room's HitBox makes the server
	-- set TeleportValue.Chamber (and fire EnterChamber), SelectStage(world, stage, stageId, difficulty) sets
	-- ChamberStatus 2, StartTeleport() sends the party. SelectStage without a room is ignored silently
	function world.enterRoom(room: Instance): boolean
		local root = world.root()
		local hitbox = room:FindFirstChild("HitBox")
		if not root or not hitbox or not hitbox:IsA("BasePart") then
			return false
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = hitbox.CFrame
		return true
	end

	function world.selectStage(stage: Stage, difficulty: string): boolean
		local event = remote({ "RemoteEvents", "Teleporters", "SelectStage" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, stage.world, stage.stage, stage.id, difficulty))
	end

	-- RaidPlayContext:91 SelectRaid(stageId, difficulty) in a raid room. NOT live tested (raids need level 20)
	function world.selectRaid(stageId: string, difficulty: string): boolean
		local event = remote({ "RemoteEvents", "Teleporters", "SelectRaid" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, stageId, difficulty))
	end

	-- ElementalCavernsContext:20 SelectEleCavern(element, difficulty) in a cavern room. NOT live tested (level 10)
	function world.selectCavern(element: string, difficulty: string): boolean
		local event = remote({ "RemoteEvents", "Teleporters", "SelectEleCavern" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, element, difficulty))
	end

	function world.startTeleport(): boolean
		local event = remote({ "RemoteEvents", "Teleporters", "StartTeleport" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event))
	end

	-- TeleportRoomContext:314 ExitChamber:InvokeServer() -> ok, position to stand on
	function world.exitRoom(): boolean
		local fn = remote({ "RemoteFunctions", "Teleporters", "ExitChamber" })
		if not fn then
			return false
		end
		local ok, left, position = guard.call(fn.InvokeServer, fn)
		if ok and left and typeof(position) == "Vector3" then
			local root = world.root()
			if root then
				root.CFrame = CFrame.new(position)
			end
			pcall(function()
				world.localPlayer().CameraMinZoomDistance = 0
				workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			end)
		end
		return ok and left == true
	end

	function world.roomStatus(room: Instance): (number?, string?)
		local values = room:FindFirstChild("Values")
		return valueOf(values, "ChamberStatus"), valueOf(values, "StageID")
	end

	-- other modes ----------------------------------------------------------------------------------------------------
	-- mapped from the client on 2026-11-28 (place version 512). the test account was level 1, under every one of
	-- these modes' gates, so none of this is live tested: PlayerLevelRequirements has Raid 20, ElementalCaverns 10,
	-- ChallengeRift 10, DailyChallenge 25

	function world.playerLevel(): number
		return tonumber(valueOf(world.localPlayer(), "Level")) or 0
	end

	world.LEVEL_GATES = { Raid = 20, ElementalCaverns = 10, ChallengeRift = 10, DailyChallenge = 25 }

	type Raid = { id: string, name: string }

	-- StageInfo.Raids[raidId] = { StageID, Name, ... }: raid001 Double Dungeon, raid002 Hell Dimension
	function world.raids(): { Raid }
		local info = world.stageInfo()
		local out: { Raid } = {}
		if not info or type(info.Raids) ~= "table" then
			return out
		end
		for key, raid in info.Raids do
			if type(raid) == "table" then
				table.insert(out, { id = tostring(raid.StageID or key), name = tostring(raid.Name or key) })
			end
		end
		table.sort(out, function(a, b)
			return a.id < b.id
		end)
		return out
	end

	function world.raidDifficulties(): { string }
		local info = world.stageInfo()
		local order = info
			and info.DIFFICULTY_PROGRESSION
			and info.DIFFICULTY_PROGRESSION.Raid
			and info.DIFFICULTY_PROGRESSION.Raid.Order
		return if type(order) == "table" then table.clone(order) else { "Normal", "Hard", "Extreme", "Hell" }
	end

	-- ReplicatedInfo.Gamemodes.RaidOpen: raids only run while it is true
	function world.raidOpen(): boolean
		local info = ReplicatedStorage:FindFirstChild("ReplicatedInfo")
		local modes = info and info:FindFirstChild("Gamemodes")
		return valueOf(modes, "RaidOpen") == true
	end

	local function cavernsInfo(): any?
		return module("ElementalCavernsInfo", { "ModuleScriptsRojo", "ElementalCavernsInfo" })
	end

	-- ElementalCavernsInfo.elementOrder / difficultyOrder: Fire .. Spirit, Normal / Hard / Nightmare
	function world.cavernElements(): { string }
		local info = cavernsInfo()
		return if info and type(info.elementOrder) == "table" then table.clone(info.elementOrder) else {}
	end

	function world.cavernDifficulties(): { string }
		local info = cavernsInfo()
		return if info and type(info.difficultyOrder) == "table"
			then table.clone(info.difficultyOrder)
			else { "Normal", "Hard", "Nightmare" }
	end

	-- ChallengeRiftContext:44 ChallengeRiftShared.Remotes.GetStateRF() -> { ReachedFloor, SelectedFloor, Claimed }
	function world.riftState(): any?
		local fn = remote({ "ChallengeRiftShared", "Remotes", "GetStateRF" })
		if not fn then
			return nil
		end
		local ok, state = guard.call(fn.InvokeServer, fn)
		return if ok and type(state) == "table" then state else nil
	end

	-- ChallengeRift UI:395 Teleporters.ChallengeRiftTP(floor), sent from anywhere, for a floor up to ReachedFloor
	function world.enterRift(floor: number): boolean
		local event = remote({ "RemoteEvents", "Teleporters", "ChallengeRiftTP" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, floor))
	end

	-- ChaosBossClientFacade:27 ChaosBossGamemodeRE("start_game")
	function world.startChaosBoss(): boolean
		local event = remote({ "RemoteEvents", "ChaosBossGamemode", "ChaosBossGamemodeRE" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, "start_game"))
	end

	-- InfLeaderboardsClientInterface:381 InfLeaderboardsRE("start_game", "Solo") (the board's Play button)
	function world.startInfinityBoard(): boolean
		local event = remote({ "RemoteEvents", "InfLeaderboards", "InfLeaderboardsRE" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, "start_game", "Solo"))
	end

	-- DailyChallenge_Context:136 PartyActionRE("Create", "Daily" | "Weekly"), then the party's Start button sends
	-- PartyActionRE("Start"); a party of one plays solo
	function world.challengeParty(action: string, ...: any): boolean
		local event = remote({ "DailyChallengeShared", "Remotes", "PartyActionRE" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, action, ...))
	end

	-- banners and summons ----------------------------------------------------------------------------------------------

	type Banner = { name: string, units: { string }, price: number, currency: string, max: number }

	-- ReplicatedInfo.Banners.<name>: Units.Unit1..4 (unit ids), Price, Currency ("Gems" / "Ethereal Coins"),
	-- MaxSummon. Banner1 (the standard banner) rotates every hour (ReplicatedInfo.Time.TimeLeft.HourLeft) and the
	-- server fires Time.UpdBanner. checked live 2026-11-28 in the lobby
	function world.banners(): { [string]: Banner }
		local out: { [string]: Banner } = {}
		local info = ReplicatedStorage:FindFirstChild("ReplicatedInfo")
		local folder = info and info:FindFirstChild("Banners")
		if not folder then
			return out
		end
		for _, banner in folder:GetChildren() do
			local units = {}
			local unitsFolder = banner:FindFirstChild("Units")
			if unitsFolder then
				for index = 1, 8 do
					local id = valueOf(unitsFolder, "Unit" .. index)
					if type(id) == "string" and id ~= "" then
						table.insert(units, id)
					end
				end
			end
			out[banner.Name] = {
				name = banner.Name,
				units = units,
				price = tonumber(valueOf(banner, "Price")) or 0,
				currency = tostring(valueOf(banner, "Currency") or "Gems"),
				max = tonumber(valueOf(banner, "MaxSummon")) or 10,
			}
		end
		return out
	end

	-- GivePlayerData("Currencies") -> { Gems, ["Ethereal Coins"], ["Star Shards"], ... } (Gems 100 live)
	function world.currencies(): { [string]: number }?
		local fn = remote({ "RemoteFunctions", "GivePlayerData" })
		if not fn then
			return nil
		end
		local ok, answer = guard.call(fn.InvokeServer, fn, "Currencies")
		return if ok and type(answer) == "table" then answer else nil
	end

	-- SummonAnimation:1231 InventoryRemoteFunctions.Summon(bannerName, amount) -> (results, message, _). results is
	-- { ["1"] = { ID = "u004001s0", ... }, ... }; a refusal is nil and a message ("Not enough Gems!"). the game's
	-- own buttons send 1 or up to MaxSummon. NOT live tested: it spends gems
	function world.summon(bannerName: string, amount: number): ({ string }?, string?)
		local fn = remote({ "RemoteFunctions", "InventoryRemoteFunctions", "Summon" })
		if not fn then
			return nil, "no summon remote"
		end
		local ok, results, message = guard.call(fn.InvokeServer, fn, bannerName, amount)
		if not ok then
			return nil, tostring(results)
		end
		if type(results) ~= "table" then
			return nil, tostring(message or "refused")
		end
		local ids = {}
		for _, unit in results do
			if type(unit) == "table" and type(unit.ID) == "string" then
				-- the first 7 characters are the unit, the rest its shiny id
				table.insert(ids, string.sub(unit.ID, 1, 7))
			end
		end
		return ids, nil
	end

	function world.unitName(unitId: string): string
		local info = world.unitInfo()
		local unit = info and info[unitId]
		return if type(unit) == "table" and type(unit.Name) == "string" then unit.Name else unitId
	end

	function world.unitRarity(unitId: string): string?
		local info = world.unitInfo()
		local unit = info and info[unitId]
		return if type(unit) == "table" and type(unit.Rarity) == "string" then unit.Rarity else nil
	end

	-- every summonable-looking unit id (u + 6 digits) with its name, for pickers
	function world.allUnits(): { { id: string, name: string, rarity: string? } }
		local info = world.unitInfo()
		local out = {}
		if type(info) ~= "table" then
			return out
		end
		for id, unit in info do
			if type(id) == "string" and string.match(id, "^u%d%d%d%d%d%d$") and type(unit) == "table" then
				table.insert(out, { id = id, name = tostring(unit.Name or id), rarity = unit.Rarity })
			end
		end
		table.sort(out, function(a, b)
			return a.name < b.name
		end)
		return out
	end

	function world.itemName(itemId: string): string
		local info = module("ItemInfo", { "ModuleScripts", "ItemInfo" })
		local items = info and info.Items
		local item = type(items) == "table" and items[itemId]
		return if type(item) == "table" and type(item.Name) == "string" then item.Name else itemId
	end

	-- match state ------------------------------------------------------------------------------------------------

	local function gameRules(): Instance?
		return find({ "ReplicatedInfoFolder", "GameRules" })
	end

	function world.gameRule(name: string): any
		return valueOf(gameRules(), name)
	end

	function world.wave(): number
		local rules = gameRules()
		return tonumber(valueOf(rules and rules:FindFirstChild("TotalWaves"), "CurrentWave")) or 0
	end

	function world.totalWaves(): number
		return tonumber(valueOf(gameRules(), "TotalWaves")) or 0
	end

	function world.lives(): number
		local rules = gameRules()
		return tonumber(valueOf(rules and rules:FindFirstChild("TotalLives"), "CurrentLives")) or 0
	end

	function world.stageId(): string?
		local id = valueOf(gameRules(), "StageID")
		return if type(id) == "string" and id ~= "" then id else nil
	end

	function world.gamemode(): string?
		local mode = valueOf(gameRules(), "Gamemode")
		return if type(mode) == "string" then mode else nil
	end

	function world.difficulty(): string?
		local rules = gameRules()
		local value = valueOf(rules and rules:FindFirstChild("Difficulties"), "Difficulty")
		return if type(value) == "string" then value else nil
	end

	function world.money(): number
		return tonumber(valueOf(world.localPlayer():FindFirstChild("leaderstats"), "Coins")) or 0
	end

	-- seconds left on the skip vote's timer (GameRules.StartNextWave.Countdown), 0 while no vote is open
	function world.voteCountdown(): number
		local rules = gameRules()
		return tonumber(valueOf(rules and rules:FindFirstChild("StartNextWave"), "Countdown")) or 0
	end

	-- a vote to start the next wave is open while its timer runs
	function world.voteOpen(): boolean
		return world.voteCountdown() > 0
	end

	-- MatchLifecycleEvent's MatchId attribute rises on every in place reset (replay, next stage)
	function world.matchId(): number
		local event = remote({ "RemoteEvents", "MatchLifecycleEvent" })
		return tonumber(event and event:GetAttribute("MatchId")) or 0
	end

	type Slot = {
		key: string,
		unitId: string,
		modelId: string,
		-- placements still allowed: UnitsSlotModifiers.<slot>.Placements counts DOWN as units go out (4/0 at the start,
		-- 1 left with 3 placed live on 2026-11-28); cap is placed + placements
		placements: number,
		placed: number,
		cap: number,
		placeCostModifier: number,
		upgradeCostModifier: number,
	}

	-- LocalPlayer.UnitsSlotModifiers."1".."7" (and "0"): UnitID, UnitModelID (unit id + shiny id, u004001s0),
	-- Placements (cap), attribute PlacedUnits. slot keys are strings: PlaceUnit was sent "2" live
	function world.slots(): { Slot }
		local out: { Slot } = {}
		local folder = world.localPlayer():FindFirstChild("UnitsSlotModifiers")
		if not folder then
			return out
		end
		for _, slot in folder:GetChildren() do
			local unitId = valueOf(slot, "UnitID")
			if type(unitId) == "string" and unitId ~= "" then
				table.insert(out, {
					key = slot.Name,
					unitId = unitId,
					modelId = tostring(valueOf(slot, "UnitModelID") or unitId),
					placements = tonumber(valueOf(slot, "Placements")) or 0,
					placed = tonumber(slot:GetAttribute("PlacedUnits")) or 0,
					cap = (tonumber(valueOf(slot, "Placements")) or 0)
						+ (tonumber(slot:GetAttribute("PlacedUnits")) or 0),
					placeCostModifier = tonumber(valueOf(slot, "PlaceCostModifier")) or 1,
					upgradeCostModifier = tonumber(valueOf(slot, "UpgradeCostModifier")) or 1,
				})
			end
		end
		table.sort(out, function(a, b)
			return a.key < b.key
		end)
		return out
	end

	-- the same unit can be equipped in two slots (two copies), each with its own cap: the first one with room left,
	-- else the first one, so a fifth Nami goes into the second slot instead of waiting on the first slot's cap
	function world.slotFor(unitId: string): Slot?
		local first: Slot? = nil
		for _, slot in world.slots() do
			if slot.unitId == unitId then
				if slot.placements > 0 then
					return slot
				end
				first = first or slot
			end
		end
		return first
	end

	-- UnitInfo[id].PlaceCost, scaled by the slot's modifier and GameRules.Costs (750 start coins, 120 for Ichytoe
	-- live with every modifier 1)
	function world.placeCost(slot: Slot): number?
		local info = world.unitInfo()
		local unit = info and info[slot.unitId]
		local cost = unit and tonumber(unit.PlaceCost)
		if not cost then
			return nil
		end
		return cost * slot.placeCostModifier * (tonumber(world.gameRule("Costs")) or 1)
	end

	function world.hmrpHeight(unitId: string): number
		local info = world.unitInfo()
		local unit = info and info[unitId]
		return tonumber(unit and unit.HMRPHeight) or 0
	end

	-- auto play: the path, the ground and the no-place boxes -------------------------------------------------------
	-- checked live 2026-11-28 on w01s02: workspace.Map.EnemyPaths.Path1.Points holds Parts named 0..24 in walking order
	-- (plus EndPoint beside them); Map.NoPlaceBoxes holds 81 small boxes; Ground units need a part tagged PlaceGround,
	-- Air units PlaceAir (Hybrid either, which an Air unit in a Cloud9 slot is). a unit's range in studs is
	-- UnitInfo.Range * the slot's RangeModifier (UnitGameplayActions:1317, the circle shown while placing)

	-- every enemy path in walking order, as lists of { x, y, z }
	function world.enemyPaths(): { { { number } } }
		local out = {}
		local map = workspace:FindFirstChild("Map")
		local folder = map and map:FindFirstChild("EnemyPaths")
		if not folder then
			return out
		end
		for _, path in folder:GetChildren() do
			local points = path:FindFirstChild("Points")
			if points then
				local numbered: { { index: number, pos: Vector3 } } = {}
				for _, part in points:GetChildren() do
					local index = tonumber(part.Name)
					if index and part:IsA("BasePart") then
						table.insert(numbered, { index = index, pos = part.Position })
					end
				end
				table.sort(numbered, function(a, b)
					return a.index < b.index
				end)
				local nodes = {}
				for _, entry in numbered do
					table.insert(nodes, { entry.pos.X, entry.pos.Y, entry.pos.Z })
				end
				local finish = path:FindFirstChild("EndPoint") or points:FindFirstChild("EndPoint")
				if finish and finish:IsA("BasePart") then
					table.insert(nodes, { finish.Position.X, finish.Position.Y, finish.Position.Z })
				end
				if #nodes >= 2 then
					table.insert(out, nodes)
				end
			end
		end
		return out
	end

	-- "Ground", "Air" or "Hybrid" (UnitGameplayActions:950)
	function world.placeType(slot: Slot): string
		local info = world.unitInfo()
		local unit = info and info[slot.unitId]
		local kind = if type(unit) == "table" and type(unit.Type) == "string" then unit.Type else "Ground"
		if kind == "Air" then
			local folder = world.localPlayer():FindFirstChild("UnitsSlotModifiers")
			local node = folder and folder:FindFirstChild(slot.key)
			if node and node:GetAttribute("Cloud9") then
				return "Hybrid"
			end
		end
		return kind
	end

	function world.unitRange(slot: Slot): number
		local info = world.unitInfo()
		local unit = info and info[slot.unitId]
		local folder = world.localPlayer():FindFirstChild("UnitsSlotModifiers")
		local modifier = tonumber(valueOf(folder and folder:FindFirstChild(slot.key), "RangeModifier")) or 1
		return (tonumber(unit and unit.Range) or 0) * modifier
	end

	local collection = services.get("CollectionService")

	local function placeable(part: Instance, kind: string): boolean
		if kind == "Air" then
			return collection:HasTag(part, "PlaceAir")
		elseif kind == "Hybrid" then
			return collection:HasTag(part, "PlaceAir") or collection:HasTag(part, "PlaceGround")
		end
		return collection:HasTag(part, "PlaceGround")
	end

	-- the ground under (x, z) a unit of this kind may stand on, raycast straight down the way the game's placement
	-- raycasts from the camera, skipping what the game skips (debris, enemy paths, the character, the path terrain)
	function world.groundAt(x: number, z: number, kind: string): Vector3?
		local map = workspace:FindFirstChild("Map")
		local skip: { Instance } = {}
		for _, item in
			{
				workspace:FindFirstChild("DebrisFolder"),
				map and map:FindFirstChild("EnemyPaths"),
				world.localPlayer().Character,
				workspace:FindFirstChild("Units"),
			}
		do
			if item then
				table.insert(skip, item)
			end
		end
		local client = map and map:FindFirstChild("ClientStuff")
		local terrain = client and client:FindFirstChild("Terrain")
		local road = terrain and terrain:FindFirstChild("Path")
		if road then
			table.insert(skip, road)
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
		if hit and placeable(hit.Instance, kind) then
			return hit.Position
		end
		return nil
	end

	-- true when pos is inside one of the map's no-place boxes (seen from above)
	function world.inNoPlaceBox(pos: Vector3): boolean
		local map = workspace:FindFirstChild("Map")
		local boxes = map and map:FindFirstChild("NoPlaceBoxes")
		if not boxes then
			return false
		end
		for _, box in boxes:GetChildren() do
			if box:IsA("BasePart") then
				local localPos = box.CFrame:PointToObjectSpace(pos)
				local half = box.Size / 2
				if math.abs(localPos.X) <= half.X and math.abs(localPos.Z) <= half.Z then
					return true
				end
			end
		end
		return false
	end

	-- every placed unit's spot, anyone's (units block each other)
	function world.takenSpots(): { { number } }
		local out = {}
		local folder = workspace:FindFirstChild("Units")
		if not folder then
			return out
		end
		for _, holder in folder:GetChildren() do
			for _, model in holder:GetChildren() do
				local origin = model:IsA("Model") and world.unitValue(model, "HMRPOrigin")
				if typeof(origin) == "Vector3" then
					table.insert(out, { origin.X, origin.Y, origin.Z })
				end
			end
		end
		return out
	end

	-- placed models live at workspace.Units.<folder>.<model>, each with Values.PlayerID, UnitID, SlotNumber,
	-- HMRPOrigin (the root position the place call was sent), Targeting, Sold, UpgradeValues.Path1Upgrades/...
	function world.isMine(model: Instance): boolean
		local values = model:FindFirstChild("Values")
		return valueOf(values, "PlayerID") == world.localPlayer().UserId
	end

	function world.myUnits(): { Model }
		local out: { Model } = {}
		local folder = workspace:FindFirstChild("Units")
		if not folder then
			return out
		end
		for _, holder in folder:GetChildren() do
			for _, model in holder:GetChildren() do
				if model:IsA("Model") and model:FindFirstChild("Values") and world.isMine(model) then
					table.insert(out, model)
				end
			end
		end
		return out
	end

	-- a queued unit (placed without the coins) waits in workspace.PhantomUnits with the Phantom attribute; when the coins
	-- come the SAME model moves to workspace.Units and Phantom turns false (checked live 2026-11-28 on w01s01)
	function world.isQueued(model: Instance): boolean
		return model:GetAttribute("Phantom") == true
	end

	-- our models in both folders, queued ones included
	function world.myUnitsAndQueued(): { Model }
		local out = world.myUnits()
		local folder = workspace:FindFirstChild("PhantomUnits")
		if folder then
			for _, holder in folder:GetChildren() do
				for _, model in holder:GetChildren() do
					if model:IsA("Model") and model:FindFirstChild("Values") and world.isMine(model) then
						table.insert(out, model)
					end
				end
			end
		end
		return out
	end

	-- ReplicatedStorage.ModuleScripts.UnitGameplayActions: every unit button (the unit panel and the hotkeys, through
	-- PlayerGameplayActions) calls its fields at call time, and placing goes through the global attempt_to_place_unit
	-- in its environment. the macro recorder wraps those
	function world.unitActions(): any?
		return module("UnitGameplayActions", { "ModuleScripts", "UnitGameplayActions" })
	end

	function world.unitValue(model: Instance, name: string): any
		return valueOf(model:FindFirstChild("Values"), name)
	end

	function world.alive(model: Instance?): boolean
		return model ~= nil and model.Parent ~= nil and world.unitValue(model, "Sold") ~= true
	end

	-- UpgradeValues.Path<n>Upgrades starts at 1 and is the next upgrade's index: upgrading path 1 once on a fresh
	-- Ichytoe took Upgrade1's 250 coins and moved it to 2
	function world.upgradeLevel(model: Instance, path: number): number
		local values = model:FindFirstChild("Values")
		local upgrades = values and values:FindFirstChild("UpgradeValues")
		return tonumber(valueOf(upgrades, "Path" .. path .. "Upgrades")) or 1
	end

	-- the cost of the next upgrade on a path, nil at the path's last upgrade
	function world.upgradeCost(model: Instance, path: number): number?
		local unitId = world.unitValue(model, "UnitID")
		local info = world.unitInfo()
		local unit = info and type(unitId) == "string" and info[unitId]
		local pathData = unit and unit["Path" .. path]
		if type(pathData) ~= "table" then
			return nil
		end
		local level = world.upgradeLevel(model, path)
		---@note: Path<n>TotalUpgrades is NOT a path's length: Boulmi and Rengogo have 5 path 2 upgrades with it at 2
		---(checked live 2026-11-28), and reading it as the cap skipped every upgrade past 2. a path ends where its table
		---has no Upgrade<level>, or when the game locked it (UpgradeValues.LockedPath = that path)
		local values = model:FindFirstChild("Values")
		local upgrades = values and values:FindFirstChild("UpgradeValues")
		if tonumber(valueOf(upgrades, "LockedPath")) == path then
			return nil
		end
		local upgrade = pathData["Upgrade" .. level]
		local cost = type(upgrade) == "table" and tonumber(upgrade.Cost)
		if not cost then
			return nil
		end
		local slot = world.slotFor(unitId)
		return cost * (if slot then slot.upgradeCostModifier else 1) * (tonumber(world.gameRule("Costs")) or 1)
	end

	-- calls ---------------------------------------------------------------------------------------------------------

	-- UnitGameplayActions:1422 PlaceUnit:InvokeServer(slot, modelId, unitId, rootPosition): rootPosition is the
	-- raycast hit on a PlaceGround / PlaceAir part plus UnitInfo.HMRPHeight. answers (true, _, model) live; a short
	-- answer is (false, message). without the coins the server queues a "Phantom" unit that places itself later
	function world.place(slot: Slot, position: Vector3): (Model?, string?)
		local fn = remote({ "RemoteFunctions", "PlaceUnitFunctions", "PlaceUnit" })
		if not fn then
			return nil, "no place remote"
		end
		local before: { [Instance]: boolean } = {}
		for _, existing in world.myUnits() do
			before[existing] = true
		end
		local ok, placed, message, model =
			guard.call(fn.InvokeServer, fn, slot.key, slot.modelId, slot.unitId, position)
		if not ok then
			return nil, tostring(placed)
		end
		if placed ~= true then
			return nil, tostring(message or "refused")
		end
		if typeof(model) == "Instance" and model:IsA("Model") then
			return model, nil
		end
		-- the server said yes and took the coins: never a refusal (that would place a second copy). the model is
		-- found by its unit id near the spot once it replicates
		local found: Model? = nil
		sottoro.await.when(function()
			for _, candidate in world.myUnits() do
				if not before[candidate] and world.unitValue(candidate, "UnitID") == slot.unitId then
					local origin = world.unitValue(candidate, "HMRPOrigin")
					if typeof(origin) == "Vector3" and (origin - position).Magnitude < 4 then
						found = candidate
						return true
					end
				end
			end
			return false
		end, 3)
		if found then
			return found, nil
		end
		return nil, "placed but the unit never showed up"
	end

	-- UnitGameplayActions:1554 UpgradeUnit:InvokeServer(model, path) with path 1 (top) or 2 (bottom), as the
	-- KeyUpgradeTopPath / KeyUpgradeBottomPath hotkeys send. success is read from the level counter: the answer's
	-- message was "Upgrade Path is locked!" on an upgrade that went through
	function world.upgrade(model: Instance, path: number): (boolean, string?)
		local fn = remote({ "RemoteFunctions", "UpgradeUnitFunctions", "UpgradeUnit" })
		if not fn then
			return false, "no upgrade remote"
		end
		local before = world.upgradeLevel(model, path)
		local ok, accepted, message = guard.call(fn.InvokeServer, fn, model, path)
		if not ok then
			return false, tostring(accepted)
		end
		-- the server's yes is the answer: waiting for the counter to replicate made a slow one look refused, and the
		-- step then bought the upgrade a second time
		if accepted == true or world.upgradeLevel(model, path) > before then
			return true, nil
		end
		return false, tostring(message or "refused")
	end

	-- UnitGameplayActions:1592 SellUnit:FireServer(model); 25% back (GameRules.SellBackPercentage)
	function world.sell(model: Instance): boolean
		local event = remote({ "RemoteEvents", "ChangeUnitRemoteEvents", "SellUnit" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, model))
	end

	-- GameInfo's "Right" cycle, the order ChangeTargeting("Right", model) steps through
	world.TARGET_ORDER = { "First", "Last", "Strongest", "Weakest", "Closest", "Farthest" }

	-- UnitGameplayActions:1662 ChangeTargeting:FireServer(direction, model), direction "Left" or "Right"
	function world.cycleTarget(model: Instance, direction: string): boolean
		local event = remote({ "RemoteEvents", "ChangeUnitRemoteEvents", "ChangeTargeting" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, direction, model))
	end

	-- steps Right until the unit's Targeting reads mode; false when it never does
	function world.setTarget(model: Instance, mode: string): boolean
		for _ = 1, #world.TARGET_ORDER do
			if world.unitValue(model, "Targeting") == mode then
				return true
			end
			local before = world.unitValue(model, "Targeting")
			world.cycleTarget(model, "Right")
			sottoro.await.when(function()
				return world.unitValue(model, "Targeting") ~= before
			end, 1.5)
		end
		return world.unitValue(model, "Targeting") == mode
	end

	-- ultimates -------------------------------------------------------------------------------------------------------
	-- UnitInfoDisplay:2183 model.Ultimates.UltimateObjs holds ObjectValues pointing at each ultimate object, which has
	-- Ready (BoolValue), AutoUlt.<UserId> (BoolValue, the game's own auto ultimate switch) and DisplayName. a unit's
	-- AbilityModule.Ultimates[name].Menu means the ultimate opens a choice menu before it fires. NOT live tested

	type Ultimate = { object: Instance, name: string, ready: boolean, auto: boolean, menu: boolean }

	-- unit id -> its AbilityModule table (false when it has none); requiring it every tick spawned a thread per unit
	local abilityCache: { [string]: any } = {}

	function world.ultimates(model: Instance): { Ultimate }
		local out: { Ultimate } = {}
		local holder = model:FindFirstChild("Ultimates")
		local objects = holder and holder:FindFirstChild("UltimateObjs")
		if not objects then
			return out
		end
		local unitId = world.unitValue(model, "UnitID")
		local units = ReplicatedStorage:FindFirstChild("Units")
		local unitFolder = units and type(unitId) == "string" and units:FindFirstChild(unitId)
		local abilities: any = type(unitId) == "string" and abilityCache[unitId]
		if abilities == nil then
			local abilityNode = unitFolder and unitFolder:FindFirstChild("AbilityModule")
			abilities = false
			if abilityNode then
				local ok, result = guard.callNow(require, abilityNode)
				abilities = if ok and type(result) == "table" then result else false
			end
			if type(unitId) == "string" then
				abilityCache[unitId] = abilities
			end
		end
		local userId = tostring(world.localPlayer().UserId)
		for _, pointer in objects:GetChildren() do
			local object = if pointer:IsA("ObjectValue") then pointer.Value else pointer
			if object then
				local autoFolder = object:FindFirstChild("AutoUlt")
				local menu = false
				if type(abilities) == "table" and type(abilities.Ultimates) == "table" then
					local spec = abilities.Ultimates[object.Name]
					menu = type(spec) == "table" and spec.Menu ~= nil
				end
				table.insert(out, {
					object = object,
					name = object.Name,
					ready = valueOf(object, "Ready") == true,
					auto = valueOf(autoFolder, userId) == true,
					menu = menu,
				})
			end
		end
		return out
	end

	-- UnitGameplayActions:1288 AutoUltToggle:FireServer(on, model, unitId, ultimateName)
	function world.setAutoUltimate(model: Instance, ultimate: Ultimate, on: boolean): boolean
		local event = remote({ "RemoteEvents", "UltimateRemoteEvents", "AutoUltToggle" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, on, model, world.unitValue(model, "UnitID"), ultimate.name))
	end

	-- UnitGameplayActions:1299 UseUltimate:FireServer(model, unitId, ultimateName, choice); choice is nil for an
	-- ultimate without a menu. the game refuses while the model has the UltimatesBlocked attribute
	-- the spell menu's spec for one ultimate (Elf Mage Spellbook: ResourceStackPassiveID "Mana", Options with ID and
	-- Cost, some with Choices), nil for an ultimate without a menu (ReactUI.MainUI.UltimateMenu, live 2026-12-06)
	local function menuSpec(model: Instance, name: string): any?
		local unitId = world.unitValue(model, "UnitID")
		local abilities = type(unitId) == "string" and abilityCache[unitId]
		if not abilities then
			world.ultimates(model)
			abilities = type(unitId) == "string" and abilityCache[unitId]
		end
		local spec = type(abilities) == "table" and type(abilities.Ultimates) == "table" and abilities.Ultimates[name]
		return type(spec) == "table" and spec.Menu or nil
	end

	-- stacks of a unit's stack passive (the Spellbook's "Mana"), as the menu reads them (UnitStackPassivesClient)
	local function stacksOf(model: Instance, passive: string): number
		local client =
			module("UnitStackPassivesClient", { "ModuleScripts", "UnitStackPassivesFolder", "UnitStackPassivesClient" })
		local ok, entry = pcall(function()
			return client.get_stack_passives(model)[passive]
		end)
		return ok and type(entry) == "table" and tonumber(entry.stacks) or 0
	end

	-- true when a menu ultimate can afford the option picked; the menu sends "<option ID>" or "<option ID>:<choice ID>"
	function world.canAffordChoice(model: Instance, name: string, choice: string): boolean
		local menu = menuSpec(model, name)
		if not menu then
			return true
		end
		local optionId = string.match(choice, "^[^:]+")
		for _, option in menu.Options or {} do
			if option.ID == optionId then
				return stacksOf(model, menu.ResourceStackPassiveID) >= (tonumber(option.Cost) or 0)
			end
		end
		return false
	end

	function world.useUltimate(model: Instance, ultimate: Ultimate, choice: string?): boolean
		if model:GetAttribute("UltimatesBlocked") then
			return false
		end
		local event = remote({ "RemoteEvents", "UltimateRemoteEvents", "UseUltimate" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, model, world.unitValue(model, "UnitID"), ultimate.name, choice))
	end

	-- UnitGameplayActions:1283 SetAutoUpgrade:FireServer(model, path) with path 1, 2 or nil (off); the unit shows it
	-- as the Values attribute AutoUpgradePath. NOT live tested
	function world.setGameAutoUpgrade(model: Instance, path: number?): boolean
		local folder = remote({ "RemoteEvents", "ChangeUnitRemoteEvents" })
		local event = folder and folder:FindFirstChild("SetAutoUpgrade")
		if not event then
			return false
		end
		return (guard.callNow((event :: any).FireServer, event, model, path))
	end

	function world.gameAutoUpgradePath(model: Instance): number?
		local values = model:FindFirstChild("Values")
		local path = values and values:GetAttribute("AutoUpgradePath")
		return tonumber(path)
	end

	-- StartNextWaveContext: StartNextWave:FireServer() both readies wave 1 and votes to skip to the next wave
	function world.startNextWave(): boolean
		local event = remote({ "RemoteEvents", "EnemyRemoteEvents", "StartNextWave" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event))
	end

	-- the game's own Auto Skip setting (Settings.Toggles Autoskip attribute, StartNextWaveContext:46)
	local function gameAutoSkipOn(): boolean
		local info = module("GetPlayerInfo", { "ReactUI", "UIUtilityPlayerLevel", "GetPlayerInfo" })
		local ok, on = pcall(function()
			local folder = info.GetPlayerInfo.playerInfoFolder
			return folder.Settings.Toggles:GetAttribute("Autoskip") == true
		end)
		return ok and on == true
	end

	-- presses the game sends straight from its UI, with no module function to patch, are caught on __namecall while a
	-- recording listens, and the hook is put back when the last listener stops. only the player's own presses count,
	-- never this script's calls (checkcaller):
	--   wave skip  StartNextWave:FireServer() from a React callback (StartNextWaveContext:121); not the game's Auto Skip
	--              or the wave 0 start
	--   wish       Artifacts.a006.MakeWishRE:FireServer(model, choice) from the Dragon Radar wish buttons
	--              (a006.VFXModule openWishUI:92); choice 1 coins, 2 damage buff, 3 enemies walk back
	--   stat       Units.u021002.DebrisObjects.LevelUp:FireServer(model, stat) from Solo Gamer's status window
	--              (u021002 VFXModule increaseStats:1423); stat "Attack", "Range" or "CDMG", one point a press
	type HandPresses = {
		-- countdown: seconds left on the skip vote's timer when it was pressed
		skip: ((countdown: number) -> ())?,
		wish: ((model: Instance, choice: number) -> ())?,
		stat: ((model: Instance, stat: string) -> ())?,
	}

	local pressListeners: { [number]: HandPresses } = {}
	local nextPressListener = 0
	-- the hook in place and the __namecall it wraps, so it can be put back
	local hooked: { original: any }? = nil

	local function tellListeners(kind: string, ...: any)
		for _, listener in pressListeners do
			local callback = (listener :: any)[kind]
			if callback then
				task.spawn(callback, ...)
			end
		end
	end

	local function unhookPresses()
		if hooked and next(pressListeners) == nil then
			-- a failed restore leaves the hook in, which still passes every call straight through
			if pcall(hookmetamethod, game, "__namecall", hooked.original) then
				hooked = nil
			end
		end
	end

	-- the game's own reference to a remote, never a cloneref, so rawequal against the hooked self holds
	local function gameRemote(path: { string }): Instance?
		local node: Instance? = game:GetService("ReplicatedStorage")
		for _, name in path do
			node = node and node:FindFirstChild(name)
		end
		return node
	end

	local function hookPresses(): boolean
		if hooked then
			return true
		end
		local skipEvent = gameRemote({ "RemoteEvents", "EnemyRemoteEvents", "StartNextWave" })
		local wishEvent = gameRemote({ "Artifacts", "a006", "MakeWishRE" })
		local statEvent = gameRemote({ "Units", "u021002", "DebrisObjects", "LevelUp" })
		if
			not (skipEvent or wishEvent or statEvent)
			or type(hookmetamethod) ~= "function"
			or type(getnamecallmethod) ~= "function"
			or type(checkcaller) ~= "function"
		then
			return false
		end
		-- set before any call can reach the hook's fall-through, and never cleared, so this hook always has an original
		local oldNameCall: any = nil
		local ok, original = pcall(hookmetamethod, game, "__namecall", function(self: any, ...: any)
			local method = getnamecallmethod()
			if method == "FireServer" and next(pressListeners) ~= nil and not checkcaller() then
				if skipEvent and rawequal(self, skipEvent) then
					task.spawn(function()
						if world.wave() >= 1 and not gameAutoSkipOn() then
							tellListeners("skip", world.voteCountdown())
						end
					end)
				elseif wishEvent and rawequal(self, wishEvent) then
					local model, choice = ...
					if typeof(model) == "Instance" and type(choice) == "number" then
						task.spawn(tellListeners, "wish", model, choice)
					end
				elseif statEvent and rawequal(self, statEvent) then
					local model, stat = ...
					if typeof(model) == "Instance" and type(stat) == "string" then
						task.spawn(tellListeners, "stat", model, stat)
					end
				end
			end
			return oldNameCall(self, ...)
		end)
		if not ok or type(original) ~= "function" then
			return false
		end
		oldNameCall = original
		hooked = { original = original }
		return true
	end

	-- listens for the presses above until the returned stop is called; nil without hook support
	function world.onHandPresses(listener: HandPresses): (() -> ())?
		if not hookPresses() then
			return nil
		end
		nextPressListener += 1
		local id = nextPressListener
		pressListeners[id] = listener
		return function()
			pressListeners[id] = nil
			unhookPresses()
		end
	end

	-- the server grants a wish while the unit carries both attributes (a006 server module:11), set once the Dragon
	-- Radar has its spheres; the client opens the wish window 5 s later
	function world.wishReady(model: Instance): boolean
		-- the server tests both for truth (a006 server module:11), so any truthy value counts
		return model:GetAttribute("ArtifactDragonS") and model:GetAttribute("ArtiAddDS") and true or false
	end

	-- makes the wish as the buttons do, then closes the game's wish window, whose buttons would now do nothing
	function world.makeWish(model: Instance, choice: number): boolean
		local event = find({ "Artifacts", "a006", "MakeWishRE" })
		if not event or not world.wishReady(model) then
			return false
		end
		local ok = guard.callNow(event.FireServer, event, model, choice)
		if ok then
			local gui = world.localPlayer():FindFirstChild("PlayerGui")
			local debris = gui and gui:FindFirstChild("ArtifactEffectsGUI")
			debris = debris and debris:FindFirstChild("Debris")
			if debris then
				for _, child in debris:GetChildren() do
					if child.Name == "WishFrame" then
						child:Destroy()
					end
				end
			end
		end
		return ok
	end

	-- Solo Gamer's unspent level points (Values sgSP); the status window spends one per press
	function world.statPoints(model: Instance): number
		local values = model:FindFirstChild("Values")
		return tonumber(values and values:GetAttribute("sgSP")) or 0
	end

	-- spends one Solo Gamer point on "Attack", "Range" or "CDMG", as the status window's buttons do
	function world.spendStatPoint(model: Instance, stat: string): boolean
		local event = find({ "Units", "u021002", "DebrisObjects", "LevelUp" })
		local before = world.statPoints(model)
		if not event or before <= 0 then
			return false
		end
		if not guard.callNow(event.FireServer, event, model, stat) then
			return false
		end
		-- the count replicates a moment later; until it drops, the next step would see the same point and fire again
		return sottoro.await.when(function()
			return world.statPoints(model) < before
		end, 2) == true
	end

	-- EndOfGame:240 PostEndGameClient:FireServer(choice): "replay" and "nextLevel" reset the match in place
	-- (MatchId 1 -> 2 live), "backToLobby" teleports
	function world.endVote(choice: string): boolean
		local event = remote({ "RemoteEvents", "UIRemoteEvents", "PostEndGameClient" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, choice))
	end

	-- SurrenderClientInterface:9 Settings.Surrender:FireServer(true) starts (and votes yes on) the surrender vote the
	-- settings menu offers. solo it passes at once: EndGame(false, false) arrives and the end screen's "replay" resets
	-- the match to wave 0 (live 2026-12-04, w01s01 at wave 10: surrender -> replay -> MatchId 1 -> 2 in ~4 s).
	-- PostEndGameClient("replay") on its own is ignored while a run is still going
	function world.surrender(): boolean
		local event = remote({ "RemoteEvents", "Settings", "Surrender" })
		if not event then
			return false
		end
		return (guard.callNow(event.FireServer, event, true))
	end

	-- match place remote GetRewardsCollectedData (no client call site was read; asked with no arguments). NOT live
	-- tested: whatever comes back is flattened into reward lines by the webhook
	function world.rewardsCollected(): any?
		local fn = remote({ "RemoteFunctions", "GetRewardsCollectedData" })
		if not fn then
			return nil
		end
		local ok, answer = guard.call(fn.InvokeServer, fn)
		return if ok then answer else nil
	end

	-- GetRewardsCollectedData entries are what the end screen draws (AssetFrameTemplates.RewardFuncs, keyed by loadFunc or
	-- rewardType): unit / specificUnit1 / randomUnit1 / monthlyUnit (id, shinyID), item (id, amount), currency /
	-- currency1 (currencyType, amount), artifact / randomArtifact1 (id, rarity), trait (TraitID, Amount), exp (amount),
	-- title (titleID). one readable line each, "x3 Name"
	function world.rewardLines(rewards: any): { string }
		local out = {}
		if type(rewards) ~= "table" then
			return out
		end
		for _, entry in rewards do
			if type(entry) == "table" then
				local kind = tostring(entry.loadFunc or entry.rewardType or "?")
				local amount = tonumber(entry.amount or entry.Amount)
				local prefix = if amount and amount > 1 then "x" .. amount .. " " else ""
				local line: string
				if string.find(kind, "[Uu]nit") then
					local id = type(entry.id) == "string" and string.sub(entry.id, 1, 7) or nil
					local shiny = type(entry.shinyID) == "string" and entry.shinyID ~= "s0" and entry.shinyID ~= ""
					line = prefix
						.. (if id then world.unitName(id) else tostring(entry.desc or "Random unit"))
						.. (if shiny then " (Shiny)" else "")
						.. " [unit]"
				elseif kind == "item" then
					line = prefix .. world.itemName(tostring(entry.id))
				elseif string.find(kind, "^currency") then
					line = tostring(amount or "?") .. " " .. tostring(entry.currencyType or "currency")
				elseif kind == "exp" then
					line = tostring(amount or "?") .. " XP"
				elseif string.find(kind, "[Aa]rtifact") then
					line = prefix
						.. "Artifact "
						.. tostring(entry.id or entry.desc or "")
						.. " ("
						.. tostring(entry.rarity or "?")
						.. ")"
				elseif kind == "trait" then
					line = prefix .. "Trait " .. tostring(entry.TraitID)
				elseif kind == "title" then
					line = "Title " .. tostring(entry.titleID)
				else
					line = prefix .. kind .. " " .. tostring(entry.id or entry.desc or "")
				end
				table.insert(out, line)
			end
		end
		return out
	end

	-- LootAnimsContext:101 InventoryRemoteEvents.DisplayLootMiddle / DisplayLootSide (loot, extra, style)
	function world.lootEvents(): { RemoteEvent }
		local out = {}
		for _, name in { "DisplayLootMiddle", "DisplayLootSide" } do
			local event = remote({ "RemoteEvents", "InventoryRemoteEvents", name })
			if event and event:IsA("RemoteEvent") then
				table.insert(out, event)
			end
		end
		return out
	end

	-- EndOfGameContext:32 EndGame.OnClientEvent(won, thereIsANextLevel)
	function world.endGameEvent(): RemoteEvent?
		local event = remote({ "RemoteEvents", "UIRemoteEvents", "EndGame" })
		return if event and event:IsA("RemoteEvent") then event else nil
	end

	return world
end

__bundleModules["sottoro"] = function()
	--!strict
	-- Sottoro module: the slice of the sottoro hub framework the Anime Crossover Defense game modules use (ui, jobs,
	-- notify, maid, guard, await, services, files, capability, reexec, patch), with sottoro's own window: the Obsidian
	-- library from interestng/obs-fork (public, pinned to a tag, the same one sottoro loads in ui/library.luau). the
	-- private sottoro hub is not shipped; the game modules under games/animecrossover are copies of interestng/sottoro
	-- game/animecrossover and work unchanged on top of this file. sottoro_deepvein.luau is the earlier DeepVein version
	--
	-- settings live in <FOLDER>/state.json, written whenever they change and loaded before the window is built, so a
	-- teleport between the lobby and a match keeps every toggle without picking an autoload config. keys are the same
	-- as the DeepVein version's, so its saved settings carry over
	local sottoro = {}

	-- Constants.
	local FOLDER = "AnimeCrossover"
	local STATE_FILE = FOLDER .. "/state.json"
	local POLL = 0.1
	local SAVE_EVERY = 1
	local ERROR_COOLDOWN = 5
	local CALL_TIMEOUT = 10
	local NOTIFY_SECONDS = 4
	local CONFIRM_SECONDS = 2
	-- the Obsidian fork sottoro pins; cached on disk so every lobby <-> match hop does not fetch three files again
	local OBSIDIAN_BASE = "https://raw.githubusercontent.com/interestng/obs-fork/v1.0.3/"
	local OBSIDIAN_CACHE = FOLDER .. "/cache/obsidian_v1.0.3_"
	local CACHE_SECONDS = 6 * 60 * 60

	-- Services.
	local runService = game:GetService("RunService")
	local playersService = game:GetService("Players")
	local starterGui = game:GetService("StarterGui")
	local httpService = game:GetService("HttpService")

	-- Errors already reported, by label, so one broken loop can't flood the console.
	local lastErrors: { [string]: number } = {}

	---Run a function and warn with a label when it errors, at most once per ERROR_COOLDOWN.
	local function protected(label: string, fn: (...any) -> ...any, ...: any): boolean
		local ok, message = pcall(fn, ...)
		if not ok then
			local now = os.clock()
			if now - (lastErrors[label] or -math.huge) >= ERROR_COOLDOWN then
				lastErrors[label] = now
				warn(string.format("[Anime Crossover] %s: %s", label, tostring(message)))
			end
		end

		return ok
	end

	-- services ------------------------------------------------------------------------------------------------------

	local serviceCache: { [string]: any } = {}

	sottoro.services = {
		---Get a service, cloned with cloneref when the executor has it.
		get = function(name: string): any
			local cached = serviceCache[name]
			if cached then
				return cached
			end
			local service = game:GetService(name)
			if cloneref then
				service = cloneref(service)
			end
			serviceCache[name] = service
			return service
		end,
	}

	-- guard ---------------------------------------------------------------------------------------------------------

	---@note: requiring some game modules or calling some game functions drops the calling thread's permissions, and the
	---next UI write then fails with "lacking capability". those run on a thread of their own.
	local function isolated(fn: (...any) -> ...any, ...: any): (boolean, ...any)
		local result: { any }? = nil
		local args = table.pack(...)

		task.spawn(function()
			result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
		end)

		while result == nil do
			task.wait()
		end

		local packed = result :: any
		return table.unpack(packed, 1, packed.n)
	end

	sottoro.guard = {
		---Call a function that is not expected to yield; require runs isolated.
		callNow = function(fn: any, ...: any): (boolean, ...any)
			if fn == require then
				return isolated(require, ...)
			end
			if type(fn) ~= "function" and not (type(fn) == "table" and getmetatable(fn)) then
				return false, "not callable"
			end
			return pcall(fn, ...)
		end,

		---Call a function that may yield, such as a server request, giving up after CALL_TIMEOUT seconds.
		call = function(fn: any, ...: any): (boolean, ...any)
			if type(fn) ~= "function" and not (type(fn) == "table" and getmetatable(fn)) then
				return false, "not callable"
			end
			local args = table.pack(...)
			local result: { any }? = nil
			local thread = task.spawn(function()
				result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
			end)
			local started = os.clock()
			while result == nil and os.clock() - started < CALL_TIMEOUT do
				task.wait()
			end
			if result == nil then
				pcall(task.cancel, thread)
				return false, "timed out"
			end
			local packed = result :: any
			return table.unpack(packed, 1, packed.n)
		end,
	}

	-- await ---------------------------------------------------------------------------------------------------------

	type AwaitOptions = { interval: number?, abort: (() -> boolean)? }

	local function aborted(options: AwaitOptions?): boolean
		local abort = options and options.abort
		if abort == nil then
			return false
		end
		local ok, result = pcall(abort)
		return ok and result == true
	end

	local await = {}

	---Wait until a condition holds. True once it does, false on timeout or abort; a throwing condition counts as false.
	function await.when(condition: () -> boolean, timeout: number, options: AwaitOptions?): boolean
		local started = os.clock()
		local interval = (options and options.interval) or 0.1
		while true do
			local ok, result = pcall(condition)
			if ok and result then
				return true
			end
			if os.clock() - started >= timeout or aborted(options) then
				return false
			end
			task.wait(interval)
		end
	end

	---Wait a number of seconds. False when aborted early.
	function await.seconds(seconds: number, options: AwaitOptions?): boolean
		local started = os.clock()
		while os.clock() - started < seconds do
			if aborted(options) then
				return false
			end
			task.wait(math.min(0.1, math.max(seconds - (os.clock() - started), 0)))
		end
		return true
	end

	sottoro.await = await

	-- files ---------------------------------------------------------------------------------------------------------

	local function ensureFolder(path: string)
		local folder = string.match(path, "^(.*)/[^/]+$")
		if not folder or folder == "" then
			return
		end
		local built = ""
		for part in string.gmatch(folder, "[^/]+") do
			built = if built == "" then part else built .. "/" .. part
			if not isfolder(built) then
				makefolder(built)
			end
		end
	end

	sottoro.files = {
		---The executor's file store, or nil when it has none.
		detect = function(): any?
			if not (readfile and writefile and isfile and listfiles and makefolder and isfolder) then
				return nil
			end
			return {
				read = function(path: string): string?
					local ok, text = pcall(function()
						return if isfile(path) then readfile(path) else nil
					end)
					return if ok then text else nil
				end,
				write = function(path: string, contents: string): boolean
					return (pcall(function()
						ensureFolder(path)
						writefile(path, contents)
					end))
				end,
				exists = function(path: string): boolean
					local ok, found = pcall(isfile, path)
					return ok and found == true
				end,
				delete = function(path: string): boolean
					return (pcall(delfile, path))
				end,
				list = function(folder: string): { string }
					local ok, found = pcall(function()
						return if isfolder(folder) then listfiles(folder) else {}
					end)
					return if ok and type(found) == "table" then found else {}
				end,
			}
		end,
	}

	-- capability ----------------------------------------------------------------------------------------------------

	local capabilities = {
		teleportQueue = queue_on_teleport or (syn and syn.queue_on_teleport) or nil,
		clipboard = function(text: string): boolean
			local copy = setclipboard or toclipboard
			if not copy then
				return false
			end
			return (pcall(copy, text))
		end,
	}

	sottoro.capability = {
		get = function(): any
			return capabilities
		end,
	}

	-- patch ---------------------------------------------------------------------------------------------------------

	-- replaces one field on a game-owned table and puts it back (sottoro helpers/patch): a function looked up at call
	-- time is redirected with no hookfunction, so a detector finds no executor hook
	sottoro.patch = {
		field = function(owner: { [any]: any }, key: any, make: (original: any) -> any): any
			local original = owner[key]
			if original == nil then
				error("patch: " .. tostring(key) .. " is not set on the target", 2)
			end
			local replacement = make(original)
			owner[key] = replacement
			local removed = false
			return {
				original = original,
				destroy = function()
					if removed then
						return
					end
					removed = true
					if rawequal(owner[key], replacement) then
						owner[key] = original
					end
				end,
			}
		end,
	}

	-- reexec --------------------------------------------------------------------------------------------------------

	-- the executor keeps queued code until the next teleport, so queueing twice in one server would run the hub twice
	local queuedThisServer = false

	sottoro.reexec = {
		---Queue this script to run again in the next server. getgenv().AnimeCrossoverSource overrides what runs, which
		---local testing uses to stay on a local file.
		queue = function(queue: any): boolean
			if queuedThisServer or type(queue) ~= "function" then
				return false
			end
			-- a reload in the same server is a new copy of this file: the server's JobId, kept in getgenv, stops it
			-- queueing a second run on top of the first copy's
			local env = getgenv and getgenv()
			if env and env.AnimeCrossoverQueuedJob == game.JobId then
				queuedThisServer = true
				return true
			end
			local source = getgenv and getgenv().AnimeCrossoverSource
			if type(source) ~= "string" or source == "" then
				source = sottoro.SOURCE
			end
			if type(source) ~= "string" or source == "" then
				return false
			end
			local ok = pcall(queue, source)
			queuedThisServer = ok
			if ok and env then
				env.AnimeCrossoverQueuedJob = game.JobId
			end
			return ok
		end,
	}

	-- what the published file re-runs after a teleport; set by the entry before init
	sottoro.SOURCE = nil :: string?

	-- jobs ----------------------------------------------------------------------------------------------------------

	local function newJobs()
		local threads: { [string]: thread } = {}
		local jobs = {}

		function jobs:busy(name: string): boolean
			local thread = threads[name]
			return thread ~= nil and coroutine.status(thread) ~= "dead"
		end

		---Start a job unless one of the same name is still running. False when it was not started.
		function jobs:run(name: string, fn: () -> ()): boolean
			if jobs:busy(name) then
				return false
			end
			threads[name] = task.spawn(protected, name, fn)
			return true
		end

		function jobs:cancel(name: string)
			local thread = threads[name]
			threads[name] = nil
			if thread and thread ~= coroutine.running() and coroutine.status(thread) == "suspended" then
				pcall(task.cancel, thread)
			end
		end

		function jobs:destroy()
			for name in threads do
				jobs:cancel(name)
			end
		end

		return jobs
	end

	-- state ---------------------------------------------------------------------------------------------------------

	local function loadState(): ({ [string]: any }, { [string]: any })
		local ok, saved = pcall(function()
			if isfile and isfile(STATE_FILE) then
				return httpService:JSONDecode(readfile(STATE_FILE))
			end
			return nil
		end)
		local toggles = if ok and type(saved) == "table" and type(saved.toggles) == "table" then saved.toggles else {}
		local settings = if ok
				and type(saved) == "table"
				and type(saved.settings) == "table"
			then saved.settings
			else {}
		return toggles, settings
	end

	-- ui ------------------------------------------------------------------------------------------------------------

	---A comparable form of a setting: multi picks change in place, so they are compared by what is picked.
	local function signature(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local picked = {}
		for key, on in value do
			if on then
				table.insert(picked, tostring(key))
			end
		end
		table.sort(picked)
		return "{" .. table.concat(picked, "|") .. "}"
	end

	---A key per control, unique across tabs and cards (the same scheme as the DeepVein version, so saves carry over).
	local function keyFor(tab: string, card: string, key: string): string
		return (string.gsub(tab .. "_" .. card .. "_" .. key, "[^%w_]", ""))
	end

	---Fetch one Obsidian file: a fresh disk copy, else the network, else an old disk copy.
	local function obsidianSource(path: string): string
		local file = OBSIDIAN_CACHE .. string.gsub(path, "/", "_")
		local stamp =
			tonumber((pcall(isfile, file .. ".time") and isfile(file .. ".time")) and readfile(file .. ".time") or "")
		local copy = (pcall(isfile, file) and isfile(file)) and readfile(file) or nil
		if copy and stamp and os.time() - stamp < CACHE_SECONDS then
			return copy
		end
		local ok, fetched = pcall(game.HttpGet, game, OBSIDIAN_BASE .. path)
		if ok and type(fetched) == "string" and fetched ~= "" then
			pcall(function()
				ensureFolder(file)
				writefile(file, fetched)
				writefile(file .. ".time", tostring(os.time()))
			end)
			return fetched
		end
		if copy then
			return copy
		end
		error("could not download the window library (" .. path .. "): " .. tostring(fetched), 0)
	end

	local function obsidianRun(path: string): any
		local chunk, problem = loadstring(obsidianSource(path), path)
		if type(chunk) ~= "function" then
			error("the window library did not compile (" .. path .. "): " .. tostring(problem), 0)
		end
		return chunk()
	end

	---Build the hub.
	---@param spec table manifest, tabs
	function sottoro.init(spec: any): any
		---@note: a run queued for after a teleport starts before the new server has loaded, with no LocalPlayer
		---yet; building then failed without a word, so the hub never came back after a teleport
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		while playersService.LocalPlayer == nil do
			task.wait(0.1)
		end
		local character = playersService.LocalPlayer.Character or playersService.LocalPlayer.CharacterAdded:Wait()
		if character then
			character:WaitForChild("HumanoidRootPart", 30)
		end

		local previous = shared.AnimeCrossoverHub
		if type(previous) == "table" and type(previous.unload) == "function" then
			pcall(previous.unload)
		end

		local manifest = spec.manifest or {}
		local latest = manifest.changelog and manifest.changelog[1]
		local savedToggles, savedSettings = loadState()

		local Library = obsidianRun("Library.lua")
		local ThemeManager = obsidianRun("addons/ThemeManager.lua")
		ThemeManager:SetLibrary(Library)

		local window = Library:CreateWindow({
			Title = manifest.name or "Script",
			Footer = (if latest then "v" .. latest.version .. " · " else "") .. "sottoro",
			NotifySide = "Right",
			ShowCustomCursor = false,
			Center = true,
			AutoShow = true,
		})

		local jobs = newJobs()
		local cleanups: { () -> () } = {}
		local connections: { RBXScriptConnection } = {}
		local readyCallbacks: { () -> () } = {}
		local pendingLabels: { [any]: string } = {}
		-- every control we made, and how it is saved: "toggle" into toggles, the rest into settings
		local controls: { { full: string, kind: string, read: () -> any } } = {}
		-- keys left out of state.json (live readouts, one-shot actions, bindings shown from their own file)
		local ignored: { [string]: boolean } = {}
		local watched: { { read: () -> any, last: any, listeners: { (any) -> () }, label: string } } = {}
		local tabs: { [string]: any } = {}
		local tabOrder: { { name: string, icon: string? } } = spec.tabs or {}
		local finished = false
		local hub: any = {}

		local function tab(name: string): any
			if tabs[name] then
				return tabs[name]
			end
			-- every earlier tab first, so tabs keep their order and a tab nothing uses never appears
			for _, entry in tabOrder do
				if tabs[entry.name] == nil then
					tabs[entry.name] = window:AddTab(entry.name, entry.icon)
				end
				if entry.name == name then
					break
				end
			end
			if tabs[name] == nil then
				tabs[name] = window:AddTab(name)
			end
			return tabs[name]
		end

		local function watch(label: string, read: () -> any, initial: any): { (any) -> () }
			local entry = { read = read, last = initial, listeners = {}, label = label }
			table.insert(watched, entry)
			return entry.listeners
		end

		local function newBox(tabName: string, group: any, cardTitle: string): any
			local box = { toggles = {}, options = {} }
			local Toggles, Options = Library.Toggles, Library.Options

			function box:toggle(key: string, info: any)
				local full = keyFor(tabName, cardTitle, key)
				local default = info.Default == true
				if info.ignore then
					ignored[full] = true
				elseif type(savedToggles[full]) == "boolean" then
					default = savedToggles[full]
				end
				group:AddToggle(full, { Text = info.Text, Default = default, Tooltip = info.Tooltip })
				local element = Toggles[full]
				local function read(): any
					return element.Value == true
				end
				table.insert(controls, { full = full, kind = "toggle", read = read })
				-- starts false so a value loaded as true reaches the callbacks once the window is done, like a click
				local listeners = watch(cardTitle .. " " .. key, read, false)
				if info.Callback then
					table.insert(listeners, info.Callback)
				end
				local control = setmetatable({}, {
					__index = function(_, field)
						if field == "Value" then
							return element.Value == true
						end
						return nil
					end,
				}) :: any
				function control:SetValue(value: boolean)
					protected("toggle " .. full, element.SetValue, element, value == true)
				end
				function control:OnChanged(fn: (boolean) -> ())
					table.insert(listeners, fn)
				end
				box.toggles[key] = control
				return control
			end

			function box:dropdown(key: string, info: any)
				local full = keyFor(tabName, cardTitle, key)
				local multi = info.Multi == true
				local values: { string } = table.clone(info.Values or {})
				local saved = savedSettings[full]
				if info.ignore then
					ignored[full] = true
					saved = nil
				end
				-- a saved pick missing from a list built from files or the game is kept, not dropped
				if not multi and type(saved) == "string" and saved ~= "" and not table.find(values, saved) then
					table.insert(values, saved)
				elseif multi and type(saved) == "table" then
					for pick in saved do
						if not table.find(values, pick) then
							table.insert(values, pick)
						end
					end
				end
				group:AddDropdown(full, {
					Text = info.Text,
					Values = values,
					Multi = multi,
					AllowNull = info.AllowNull == true or multi,
					Tooltip = info.Tooltip,
					Searchable = #values > 8,
				})
				local element = Options[full]
				local start = if saved ~= nil then saved else info.Default
				if multi then
					local picked = {}
					if type(start) == "table" then
						for k, v in start do
							if type(k) == "number" then
								picked[v] = true
							elseif v then
								picked[k] = true
							end
						end
					end
					protected("dropdown " .. full, element.SetValue, element, picked)
				elseif type(start) == "string" and table.find(values, start) then
					protected("dropdown " .. full, element.SetValue, element, start)
				elseif not info.AllowNull and values[1] then
					protected("dropdown " .. full, element.SetValue, element, values[1])
				end
				local function read(): any
					return element.Value
				end
				table.insert(controls, { full = full, kind = "setting", read = read })
				local listeners = watch(cardTitle .. " " .. key, function()
					return signature(element.Value)
				end, signature(element.Value))
				local control: any = {}
				setmetatable(control, {
					__index = function(_, field)
						if field == "Value" then
							return element.Value
						elseif field == "Values" then
							return element.Values
						end
						return nil
					end,
				})
				function control:SetValues(list: { string })
					local merged = table.clone(list)
					local current = element.Value
					if
						info.keepPicks
						and type(current) == "string"
						and current ~= ""
						and not table.find(merged, current)
					then
						table.insert(merged, current)
					end
					protected("dropdown " .. full, element.SetValues, element, merged)
					if not multi and type(current) == "string" and table.find(merged, current) then
						protected("dropdown " .. full, element.SetValue, element, current)
					end
				end
				function control:SetValue(value: any)
					if not multi and type(value) == "string" and not table.find(element.Values, value) then
						local list = table.clone(element.Values)
						table.insert(list, value)
						protected("dropdown " .. full, element.SetValues, element, list)
					end
					protected("dropdown " .. full, element.SetValue, element, value)
				end
				function control:OnChanged(fn: (any) -> ())
					table.insert(listeners, fn)
				end
				box.options[key] = control
				return control
			end

			function box:slider(key: string, info: any)
				local full = keyFor(tabName, cardTitle, key)
				local default = info.Default or info.Min
				if type(savedSettings[full]) == "number" then
					default = math.clamp(savedSettings[full], info.Min, info.Max)
				end
				group:AddSlider(full, {
					Text = info.Text,
					Default = default,
					Min = info.Min,
					Max = info.Max,
					Rounding = info.Rounding or 0,
					Suffix = info.Suffix,
					Tooltip = info.Tooltip,
				})
				local element = Options[full]
				table.insert(controls, {
					full = full,
					kind = "setting",
					read = function()
						return element.Value
					end,
				})
				local control: any = setmetatable({}, {
					__index = function(_, field)
						if field == "Value" then
							return tonumber(element.Value) or default
						end
						return nil
					end,
				})
				function control:SetValue(value: number)
					protected("slider " .. full, element.SetValue, element, value)
				end
				box.options[key] = control
				return control
			end

			function box:input(key: string, info: any)
				local full = keyFor(tabName, cardTitle, key)
				local default = info.Default or ""
				if info.ignore then
					ignored[full] = true
				elseif type(savedSettings[full]) == "string" then
					default = savedSettings[full]
				end
				group:AddInput(full, {
					Text = info.Text,
					Default = default,
					Placeholder = info.Placeholder,
					Finished = info.Finished == true,
					ClearTextOnFocus = false,
					Tooltip = info.Tooltip,
					Callback = function(value: string)
						if info.Callback and finished then
							task.spawn(protected, cardTitle .. " " .. key, info.Callback, value)
						end
					end,
				})
				local element = Options[full]
				table.insert(controls, {
					full = full,
					kind = "setting",
					read = function()
						return element.Value
					end,
				})
				local control: any = setmetatable({}, {
					__index = function(_, field)
						if field == "Value" then
							return if type(element.Value) == "string" then element.Value else ""
						end
						return nil
					end,
				})
				function control:SetValue(value: string)
					protected("input " .. full, element.SetValue, element, value)
				end
				box.options[key] = control
				return control
			end

			function box:button(text: string, callback: () -> (), tooltip: string?, doubleClick: boolean?)
				group:AddButton({
					Text = text,
					DoubleClick = doubleClick == true,
					Tooltip = tooltip,
					Func = function()
						task.spawn(protected, cardTitle .. " " .. text, callback)
					end,
				})
			end

			function box:label(text: string, wrap: boolean?): any
				local label = group:AddLabel({ Text = text, DoesWrap = wrap ~= false })
				local wrapper = {}
				---@note: a game call can take a thread's permissions; label writes are done from the hub's Heartbeat.
				function wrapper:SetText(value: string)
					pendingLabels[label] = tostring(value)
				end
				return wrapper
			end

			return box
		end

		local ui = {}

		function ui:groupbox(tabName: string, side: string, title: string, icon: string?): any
			local page = tab(tabName)
			local group = if side == "right"
				then page:AddRightGroupbox(title, icon)
				else page:AddLeftGroupbox(title, icon)
			return newBox(tabName, group, title)
		end

		function ui:folder(): string
			return FOLDER
		end

		function ui:notify(title: string, text: string, seconds: number?)
			pcall(Library.Notify, Library, { Title = title, Description = text, Time = seconds or NOTIFY_SECONDS })
		end

		function ui:onReady(fn: () -> ())
			if finished then
				task.spawn(protected, "onReady", fn)
			else
				table.insert(readyCallbacks, fn)
			end
		end

		---A small session card: anti-AFK, since Roblox kicks after 20 idle minutes and scripted play is not input.
		function ui:sessionPanel(tabName: string, side: string)
			local box = ui:groupbox(tabName, side, "Session", "user")
			local antiAfk = box:toggle("antiAfk", {
				Text = "Anti-AFK",
				Default = true,
				Tooltip = "Clicks for you when Roblox marks you idle, so long farms are not kicked",
			})
			local virtualUser = sottoro.services.get("VirtualUser")
			table.insert(
				connections,
				playersService.LocalPlayer.Idled:Connect(function()
					if antiAfk.Value then
						pcall(function()
							virtualUser:CaptureController()
							virtualUser:ClickButton2(Vector2.new())
						end)
					end
				end)
			)
		end

		local lastSaved = ""

		local function saveState()
			local toggles, settings = {}, {}
			for _, control in controls do
				if not ignored[control.full] then
					local ok, value = pcall(control.read)
					if ok then
						if control.kind == "toggle" then
							toggles[control.full] = value
						else
							settings[control.full] = value
						end
					end
				end
			end
			local ok, text = pcall(httpService.JSONEncode, httpService, { toggles = toggles, settings = settings })
			if ok and text ~= lastSaved then
				lastSaved = text
				pcall(function()
					ensureFolder(STATE_FILE)
					writefile(STATE_FILE, text)
				end)
			end
		end

		function ui:finish()
			-- a Settings tab like sottoro's: themes, the menu key and Unload
			local settingsTab = window:AddTab("Settings", "settings")
			local menu = settingsTab:AddLeftGroupbox("Menu", "menu")
			menu:AddLabel("Menu key"):AddKeyPicker("AnimeCrossover_MenuKey", {
				Default = "RightShift",
				NoUI = true,
				Text = "Menu key",
			})
			Library.ToggleKeybind = Library.Options.AnimeCrossover_MenuKey
			menu:AddButton({
				Text = "Unload",
				DoubleClick = true,
				Func = function()
					hub.unload()
				end,
			})
			pcall(function()
				ThemeManager:SetFolder(FOLDER)
				ThemeManager:ApplyToTab(settingsTab)
			end)

			finished = true
			local lastPoll, lastSave = -math.huge, os.clock()
			table.insert(
				connections,
				runService.Heartbeat:Connect(function()
					for label, value in pendingLabels do
						pendingLabels[label] = nil
						protected("label", label.SetText, label, value)
					end
					local now = os.clock()
					if now - lastPoll < POLL then
						return
					end
					lastPoll = now
					for _, entry in watched do
						local ok, value = pcall(entry.read)
						if ok and value ~= entry.last then
							entry.last = value
							for _, listener in entry.listeners do
								task.spawn(protected, entry.label, listener, value)
							end
						end
					end
					if now - lastSave >= SAVE_EVERY then
						lastSave = now
						saveState()
					end
				end)
			)

			for _, fn in readyCallbacks do
				task.spawn(protected, "onReady", fn)
			end
			table.clear(readyCallbacks)
		end

		hub.ui = ui
		hub.jobs = jobs
		hub.notify = function(title: string, text: string, seconds: number?)
			ui:notify(title, text, seconds)
		end
		hub.maid = {
			add = function(_self: any, fn: () -> ())
				table.insert(cleanups, fn)
			end,
		}
		hub.capabilities = capabilities
		-- the DeepVein version's window:SetToggle, kept for code and tests that flip toggles by key
		hub.window = {
			SetToggle = function(_self: any, key: string, value: boolean)
				local element = Library.Toggles[key]
				if element then
					protected("toggle " .. key, element.SetValue, element, value == true)
				end
			end,
		}
		hub.library = Library

		local unloaded = false

		---Stop everything the hub owns. Safe to call twice.
		function hub.unload()
			if unloaded then
				return
			end
			unloaded = true
			saveState()
			for _, connection in connections do
				connection:Disconnect()
			end
			for index = #cleanups, 1, -1 do
				protected("cleanup", cleanups[index])
			end
			jobs:destroy()
			if shared.AnimeCrossoverHub == hub then
				shared.AnimeCrossoverHub = nil
			end
			pcall(Library.Unload, Library)
		end

		pcall(Library.OnUnload, Library, function()
			task.spawn(hub.unload)
		end)
		shared.AnimeCrossoverHub = hub
		return hub
	end

	-- Return sottoro module.
	return sottoro
end

__bundleModules["games/animecrossover/run/webhook"] = function()
	--!strict
	-- the Webhook tab: a Discord message for every stage result (won or lost, stage, difficulty, wave, time, rewards)
	-- and for summon hits. the URL is typed in by the player and kept only in their own settings
	--
	-- rewards are whatever the match sends: the loot pop ups (InventoryRemoteEvents.DisplayLootMiddle / Side) seen
	-- during the run, and GetRewardsCollectedData at the end. their shapes were not seen live, so any unit or item id
	-- found in them is turned into its name and the rest is listed as it came. NOT live tested against Discord

	local sottoro = __bundleRequire("sottoro")
	local match = __bundleRequire("games/animecrossover/match")
	local world = __bundleRequire("games/animecrossover/world")

	local services = sottoro.services

	local webhook = {}

	type Deps = {
		match: match.Match?,
		notify: (title: string, text: string) -> (),
	}

	type Webhook = {
		-- sends a message when the summon toggle is on
		summonHit: (title: string, lines: { string }) -> (),
		destroy: () -> (),
	}

	local MAX_LINES = 15
	local SEND = { "Results and summon hits", "Wins and summon hits", "Results only", "Summon hits only" }
	local GREEN, RED, GOLD = 0x5cd75c, 0xe05a5a, 0xe0c14a

	local function requester(): ((any) -> any)?
		local env: any = getfenv()
		local syn = env.syn
		local http = env.http
		local fn = env.request
			or env.http_request
			or (type(syn) == "table" and syn.request)
			or (type(http) == "table" and http.request)
		return if type(fn) == "function" then fn else nil
	end

	-- names for anything that looks like a game id: units are u + 6 digits (+ shiny id), items i + digits
	local function nameOf(value: any): string
		local text = tostring(value)
		local unitId = string.match(text, "^(u%d%d%d%d%d%d)") or string.match(text, "^(ue%d%d%d%d%d)")
		if unitId then
			return world.unitName(unitId)
		end
		if string.match(text, "^i%d+$") then
			return world.itemName(text)
		end
		return text
	end

	-- turns a reward payload of unknown shape into readable lines
	local function flatten(value: any, prefix: string, out: { string }, depth: number)
		if #out >= MAX_LINES or depth > 4 then
			return
		end
		if type(value) == "table" then
			for key, inner in value do
				local keyText = nameOf(key)
				if type(inner) == "table" then
					flatten(inner, if prefix == "" then keyText else prefix .. " " .. keyText, out, depth + 1)
				elseif type(inner) ~= "function" then
					local line = (if prefix == "" then "" else prefix .. " ") .. keyText .. ": " .. nameOf(inner)
					table.insert(out, line)
				end
				if #out >= MAX_LINES then
					return
				end
			end
		elseif value ~= nil then
			table.insert(out, (if prefix == "" then "" else prefix .. ": ") .. nameOf(value))
		end
	end

	local function clock(seconds: number): string
		local whole = math.max(0, math.floor(seconds))
		return string.format("%d:%02d", whole // 60, whole % 60)
	end

	function webhook.build(box: any, deps: Deps): Webhook
		local http = services.get("HttpService")

		box:input("url", {
			Text = "Discord webhook URL",
			Default = "",
			Placeholder = "https://discord.com/api/webhooks/...",
			Finished = false,
		})
		box:input("ping", {
			Text = "Ping this Discord user id (optional)",
			Default = "",
			Placeholder = "your user id, for wins and summon hits",
			Finished = false,
		})
		box:dropdown("send", {
			Text = "Send",
			Values = SEND,
			Default = SEND[1],
			Tooltip = "What goes to Discord. Nothing is sent until a URL is typed",
		})
		local statusLabel = box:label("", true)

		local function send(embed: { [string]: any }, ping: boolean): boolean
			local url = box.options.url.Value
			if type(url) ~= "string" or not string.match(url, "^https?://") then
				statusLabel:SetText("Type a webhook URL first")
				return false
			end
			local fn = requester()
			if not fn then
				statusLabel:SetText("This executor cannot send web requests")
				return false
			end
			local userId = string.match(tostring(box.options.ping.Value or ""), "%d+")
			local body = {
				username = "Anime Crossover Defense",
				content = if ping and userId then "<@" .. userId .. ">" else nil,
				embeds = { embed },
			}
			local ok, response = pcall(fn, {
				Url = url,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = http:JSONEncode(body),
			})
			local code = ok and type(response) == "table" and tonumber(response.StatusCode) or nil
			local sent = ok and (code == nil or (code >= 200 and code < 300))
			statusLabel:SetText(
				if sent then "Sent " .. os.date("%H:%M:%S") else "Send failed: " .. tostring(code or response)
			)
			return sent
		end

		box:button("Send a test message", function()
			send({ title = "Test", description = "The webhook works.", color = GOLD }, false)
		end)

		local connections: { () -> () } = {}
		local lootConnections: { RBXScriptConnection } = {}
		-- loot pop ups seen during the current run, flattened as they come
		local runLoot: { string } = {}

		local currentMatch = deps.match
		if currentMatch then
			for _, event in world.lootEvents() do
				table.insert(
					lootConnections,
					event.OnClientEvent:Connect(function(loot: any, extra: any)
						flatten(loot, "", runLoot, 0)
						if extra ~= nil and type(extra) ~= "string" then
							flatten(extra, "", runLoot, 0)
						end
					end)
				)
			end
			table.insert(
				connections,
				currentMatch:onRun(function()
					table.clear(runLoot)
				end)
			)
			table.insert(
				connections,
				currentMatch:onEnd(function(result: match.Result)
					-- (was named `send` and hid the function below: every result message errored before it went out)
					local choice = box.options.send.Value or SEND[1]
					if choice == "Summon hits only" or (choice == "Wins and summon hits" and not result.won) then
						return
					end
					local matchNow = currentMatch :: match.Match
					local stageId = world.stageId() or "?"
					local stage = world.stageById(stageId)
					local wave, total, lives, elapsed =
						world.wave(), world.totalWaves(), world.lives(), matchNow:elapsed()
					task.spawn(function()
						-- the game's end screen waits for the drops on the ground to be picked up, then 2 s, before it asks
						-- the server what was collected (EndOfGameContext:58); asked at once it came back empty
						local drops = workspace:FindFirstChild("DebrisFolder")
						drops = drops and drops:FindFirstChild("ItemDrop")
						sottoro.await.when(function()
							return drops == nil or #drops:GetChildren() == 0
						end, 30)
						task.wait(2.5)
						local rewards = world.rewardLines(world.rewardsCollected())
						if #rewards == 0 then
							rewards = table.clone(runLoot)
						end
						local fields = {
							{
								name = "Stage",
								value = (if stage then stage.name .. " " else "") .. "(" .. stageId .. ")",
								inline = true,
							},
							{ name = "Mode", value = tostring(world.gamemode() or "?"), inline = true },
							{ name = "Difficulty", value = tostring(world.difficulty() or "?"), inline = true },
							{
								name = "Wave",
								value = wave .. " / " .. (if total > 0 then tostring(total) else "inf"),
								inline = true,
							},
							{ name = "Time", value = clock(elapsed), inline = true },
							{ name = "Lives left", value = tostring(lives), inline = true },
							{
								name = "Drops",
								value = if #rewards > 0 then table.concat(rewards, "\n") else "none",
								inline = false,
							},
						}
						send({
							title = if result.won then "Stage cleared" else "Stage lost",
							color = if result.won then GREEN else RED,
							fields = fields,
							timestamp = DateTime.now():ToIsoDate(),
						}, result.won)
					end)
				end)
			)
		end

		return {
			summonHit = function(title: string, lines: { string })
				if (box.options.send.Value or SEND[1]) ~= "Results only" then
					send({
						title = title,
						description = table.concat(lines, "\n"),
						color = GOLD,
						timestamp = DateTime.now():ToIsoDate(),
					}, true)
				end
			end,
			destroy = function()
				for _, disconnect in connections do
					disconnect()
				end
				for _, connection in lootConnections do
					connection:Disconnect()
				end
			end,
		}
	end

	return webhook
end

__bundleModules["games/animecrossover/match"] = function()
	--!strict
	-- what the current run is and how far along it is: the stage, the wave, seconds since wave 1 started and since
	-- the current wave started, and the end of each run. one per match place; nothing here acts
	--
	-- replay and next stage reset the match in place (MatchLifecycleEvent's MatchId attribute rises), so a run is
	-- one MatchId: its clock restarts and onRun listeners fire again. checked live 2026-11-28 on w01s01

	local world = __bundleRequire("games/animecrossover/world")

	local match = {}

	type Result = { won: boolean, hasNext: boolean }

	type Match = {
		stageId: (self: Match) -> string?,
		-- seconds since wave 1 started, 0 before it
		elapsed: (self: Match) -> number,
		waveElapsed: (self: Match) -> number,
		wave: (self: Match) -> number,
		started: (self: Match) -> boolean,
		-- set once EndGame arrives for this run, nil while it is running
		result: (self: Match) -> Result?,
		runId: (self: Match) -> number,
		-- fires with the wave number each time it changes
		onWave: (self: Match, fn: (wave: number) -> ()) -> () -> (),
		-- fires with the result when a run ends
		onEnd: (self: Match, fn: (result: Result) -> ()) -> () -> (),
		-- fires when a new run starts in place (replay / next stage)
		onRun: (self: Match, fn: (runId: number) -> ()) -> () -> (),
		destroy: (self: Match) -> (),
	}

	type Fields = {
		_startedAt: number?,
		_waveAt: number,
		_lastWave: number,
		_runId: number,
		_result: Result?,
		_wave: { (wave: number) -> () },
		_end: { (result: Result) -> () },
		_run: { (runId: number) -> () },
		_connections: { RBXScriptConnection },
		_poll: any,
	}

	local Match = {}
	Match.__index = Match

	type Impl = typeof(setmetatable({} :: Fields, Match))

	local POLL = 0.2

	local function fire(list: { any }, ...: any)
		for _, fn in table.clone(list) do
			task.spawn(pcall, fn, ...)
		end
	end

	local function remove(list: { any }, fn: any): () -> ()
		return function()
			local index = table.find(list, fn)
			if index then
				table.remove(list, index)
			end
		end
	end

	function match.new(): Match
		local wave = world.wave()
		local self: Fields = {
			-- loaded mid-run: the clock starts now, which is as close as the client can know
			_startedAt = if wave > 0 then os.clock() else nil,
			_waveAt = os.clock(),
			_lastWave = wave,
			_runId = world.matchId(),
			_result = nil,
			_wave = {},
			_end = {},
			_run = {},
			_connections = {},
			_poll = nil,
		}
		local impl = setmetatable(self, Match) :: Impl

		local endEvent = world.endGameEvent()
		if endEvent then
			table.insert(
				self._connections,
				endEvent.OnClientEvent:Connect(function(won: any, hasNext: any)
					local result: Result = { won = won == true, hasNext = hasNext == true }
					self._result = result
					fire(self._end, result)
				end)
			)
		end

		self._poll = task.spawn(function()
			while true do
				local runId = world.matchId()
				if runId ~= self._runId then
					self._runId = runId
					self._result = nil
					self._startedAt = nil
					self._lastWave = 0
					self._waveAt = os.clock()
					fire(self._run, runId)
				end
				local now = world.wave()
				if now ~= self._lastWave then
					self._lastWave = now
					self._waveAt = os.clock()
					if now >= 1 and self._startedAt == nil then
						self._startedAt = os.clock()
					end
					fire(self._wave, now)
				end
				task.wait(POLL)
			end
		end)

		return (impl :: any) :: Match
	end

	function Match.stageId(_self: Impl): string?
		return world.stageId()
	end

	function Match.elapsed(self: Impl): number
		return if self._startedAt then os.clock() - self._startedAt else 0
	end

	function Match.waveElapsed(self: Impl): number
		return os.clock() - self._waveAt
	end

	function Match.wave(self: Impl): number
		return self._lastWave
	end

	function Match.started(self: Impl): boolean
		return self._lastWave >= 1
	end

	function Match.result(self: Impl): Result?
		return self._result
	end

	function Match.runId(self: Impl): number
		return self._runId
	end

	function Match.onWave(self: Impl, fn: (wave: number) -> ()): () -> ()
		table.insert(self._wave, fn)
		return remove(self._wave, fn)
	end

	function Match.onEnd(self: Impl, fn: (result: Result) -> ()): () -> ()
		table.insert(self._end, fn)
		return remove(self._end, fn)
	end

	function Match.onRun(self: Impl, fn: (runId: number) -> ()): () -> ()
		table.insert(self._run, fn)
		return remove(self._run, fn)
	end

	function Match.destroy(self: Impl)
		for _, connection in self._connections do
			connection:Disconnect()
		end
		table.clear(self._connections)
		if self._poll and coroutine.status(self._poll) ~= "dead" then
			pcall(task.cancel, self._poll)
		end
		table.clear(self._wave)
		table.clear(self._end)
		table.clear(self._run)
	end

	return match
end

__bundleModules["games/animecrossover/run/units"] = function()
	--!strict
	-- the Run tab's Auto ability: turns on the game's own auto ultimate switch (AutoUltToggle) on every ultimate of every
	-- unit you place, the way the unit panel's auto button does, and turns off the ones it turned on when switched off.
	-- the game's switch also handles ultimates with a target menu. auto upgrade lives in Autoplay and the macro now
	-- (trimmed 2026-11-28). NOT live tested: the test account's units had no ultimates

	local match = __bundleRequire("games/animecrossover/match")
	local world = __bundleRequire("games/animecrossover/world")

	local units = {}

	type Deps = {
		jobs: any,
		match: match.Match?,
	}

	local TICK = 1
	-- seconds before the same ultimate's switch is sent again
	local SWITCH_GAP = 3

	function units.build(boxes: { ability: any }, deps: Deps): { destroy: () -> () }
		local ability = boxes.ability
		local currentMatch = deps.match

		ability:toggle("enabled", {
			Text = "Auto ability",
			Default = false,
			Tooltip = "Turns on the game's auto ultimate for every unit you place",
		})
		local abilityLabel = ability:label(if currentMatch then "" else "Works inside a match", true)

		-- ultimate object -> when its switch was last sent; only these are turned back off
		local switched: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

		local function tick()
			if not ability.toggles.enabled.Value then
				return
			end
			local now = os.clock()
			local total, sent = 0, 0
			for _, model in world.myUnits() do
				if world.alive(model) then
					for _, ultimate in world.ultimates(model) do
						total += 1
						if not ultimate.auto and now - (switched[ultimate.object] or -math.huge) >= SWITCH_GAP then
							switched[ultimate.object] = now
							if world.setAutoUltimate(model, ultimate, true) then
								sent += 1
							end
						end
					end
				end
			end
			abilityLabel:SetText(
				if total == 0
					then "No ultimates on your units yet"
					elseif sent > 0 then "Turned on auto for " .. sent .. " ultimates"
					else total .. " ultimates on auto"
			)
		end

		local loop: thread? = nil
		if currentMatch then
			loop = task.spawn(function()
				while true do
					pcall(tick)
					task.wait(TICK)
				end
			end)
		end

		ability.toggles.enabled:OnChanged(function()
			if ability.toggles.enabled.Value or not currentMatch then
				return
			end
			for _, model in world.myUnits() do
				for _, ultimate in world.ultimates(model) do
					if ultimate.auto and switched[ultimate.object] then
						world.setAutoUltimate(model, ultimate, false)
					end
				end
			end
			table.clear(switched)
			abilityLabel:SetText("")
		end)

		return {
			destroy = function()
				if loop and coroutine.status(loop) ~= "dead" then
					pcall(task.cancel, loop)
				end
			end,
		}
	end

	return units
end

__bundleModules["games/animecrossover/lobby/summon"] = function()
	--!strict
	-- the Summon tab (trimmed 2026-11-28: summons only while a wanted unit is on the banner, 10 at a time when affordable,
	-- stops on a hit, no cap): auto summon on a banner, stop when a wanted unit is pulled, and in a match, go back to the lobby
	-- at the end of a run when a wanted unit is on the banner, so it can be summoned
	--
	-- the banner rotates every hour. each rotation (its banner name plus its units) is remembered in
	-- <folder>/summon.json once it is finished with (a wanted unit pulled, out of gems or at the cap), so a farm is
	-- not pulled back to the lobby again for a rotation already summoned on
	--
	-- NOT live tested: summoning spends gems, and the test account had 100 (one pull). the call shape is the game's
	-- own summon button (world.summon)

	local sottoro = __bundleRequire("sottoro")
	local rules = __bundleRequire("games/animecrossover/rules")
	local world = __bundleRequire("games/animecrossover/world")
	local debugLog = __bundleRequire("games/animecrossover/debug")

	local await = sottoro.await
	local services = sottoro.services

	local summon = {}

	type Deps = {
		jobs: any,
		notify: (title: string, text: string) -> (),
		ready: (fn: () -> ()) -> (),
		folder: string,
		-- a summon hit for the webhook: title and lines
		alert: ((title: string, lines: { string }) -> ())?,
	}

	type Summon = {
		-- true while it is summoning, so auto join waits
		busy: () -> boolean,
		-- true when the run should end in the lobby: a wanted unit is on the banner and its rotation is not done
		wantsLobby: () -> boolean,
		destroy: () -> (),
	}

	local JOB = "animecrossover/lobby/summon"
	local BANNERS: { [string]: string } = { Standard = "Banner1", Ethereal = "EtherealBanner" }
	local BANNER_NAMES = { "Standard", "Ethereal" }
	-- seconds between summon calls, like a player pressing the button again after the animation
	local SUMMON_GAP = 1.5
	local REFRESH = 5

	function summon.build(boxes: { run: any, wanted: any, banner: any }, deps: Deps): Summon
		local run, wanted, bannerBox = boxes.run, boxes.wanted, boxes.banner
		local store = sottoro.files.detect()
		local http = services.get("HttpService")
		local statePath = deps.folder .. "/summon.json"
		-- the hour the banner was last seen in the lobby. the match place has no ReplicatedInfo (no banners), so a
		-- match can only tell that the hour has turned since, and the banner may have something new
		local seenPath = deps.folder .. "/banner_seen.json"

		-- rotation key -> { done = summons made, finished = true once it is over }
		local rotations: { [string]: { done: number, finished: boolean? } } = {}
		if store then
			local text = store.read(statePath)
			if text then
				local ok, value = pcall(http.JSONDecode, http, text)
				if ok and type(value) == "table" then
					rotations = value
				end
			end
		end
		local function hourNow(): number
			return math.floor(workspace:GetServerTimeNow() / 3600)
		end

		local function seenHour(): number?
			local text = store and store.read(seenPath)
			if not text then
				return nil
			end
			local ok, value = pcall(http.JSONDecode, http, text)
			return if ok and type(value) == "table" then tonumber(value.hour) else nil
		end

		local function markSeen()
			if store then
				store.write(seenPath, http:JSONEncode({ hour = hourNow() }))
			end
		end

		local function saveRotations()
			if store then
				-- keep only the last few rotations
				local count = 0
				for _ in rotations do
					count += 1
				end
				if count > 50 then
					rotations = {}
				end
				store.write(statePath, http:JSONEncode(rotations))
			end
		end

		local unitLabels: { string } = {}
		local idByLabel: { [string]: string } = {}
		for _, unit in world.allUnits() do
			local label = string.format("%s (%s)", unit.name, unit.rarity or "?")
			if idByLabel[label] then
				label = label .. " " .. unit.id
			end
			table.insert(unitLabels, label)
			idByLabel[label] = unit.id
		end

		run:toggle("enabled", {
			Text = "Auto summon",
			Default = false,
			Tooltip = "In the lobby: summons on the banner below until a wanted unit comes, the cap or the reserve",
		})
		run:dropdown("banner", { Text = "Banner", Values = BANNER_NAMES, Default = "Standard" })
		run:slider("reserve", {
			Text = "Keep at least",
			Default = 0,
			Min = 0,
			Max = 100000,
			Rounding = 0,
			Tooltip = "Gems (or Ethereal Coins) never spent",
		})
		local statusLabel = run:label(if world.isLobby() then "Idle" else "In a match: summons run in the lobby", true)
		do
			-- every status line also goes to the debug log
			local inner = statusLabel
			statusLabel = {
				SetText = function(_self: any, text: string)
					debugLog.log("summon", text)
					inner:SetText(text)
				end,
			} :: any
		end

		wanted:dropdown("units", {
			Text = "Wanted units",
			Values = unitLabels,
			Multi = true,
			Default = {},
			Tooltip = "Units worth summoning for. Pick from every unit in the game",
		})
		wanted:toggle("lobby", {
			Text = "Go back to the lobby for them",
			Default = false,
			Tooltip = "In a match: when a run ends and a wanted unit is on the banner, go to the lobby to summon it",
		})

		local bannerLabel = bannerBox:label("Reading the banner...", true)

		local function wantedSet(): { [string]: boolean }
			local out: { [string]: boolean } = {}
			local value = wanted.options.units.Value
			if type(value) == "table" then
				for label, on in value do
					local id = idByLabel[label]
					if on and id then
						out[id] = true
					end
				end
			end
			return out
		end

		local function currentBanner(): world.Banner?
			local banners = world.banners()
			return banners[BANNERS[run.options.banner.Value or "Standard"] or "Banner1"]
		end

		local function rotationOf(banner: world.Banner): string
			return rules.bannerKey(banner.name, banner.units)
		end

		local function refreshBanner()
			local banner = currentBanner()
			if not banner then
				bannerLabel:SetText(
					if world.isLobby() then "No banner found" else "The banner is only shown in the lobby"
				)
				return
			end
			markSeen()
			local want = wantedSet()
			local lines = {}
			for _, id in banner.units do
				table.insert(
					lines,
					(if want[id] then "* " else "  ")
						.. world.unitName(id)
						.. " ("
						.. tostring(world.unitRarity(id) or "?")
						.. ")"
				)
			end
			local rotation = rotations[rotationOf(banner)]
			table.insert(
				lines,
				string.format(
					"%d %s a summon, changes every hour%s",
					banner.price,
					banner.currency,
					if rotation
						then string.format(
							"\nThis rotation: %d summoned%s",
							rotation.done,
							if rotation.finished then ", done" else ""
						)
						else ""
				)
			)
			bannerLabel:SetText(table.concat(lines, "\n"))
		end

		local function finish(banner: world.Banner, why: string)
			local key = rotationOf(banner)
			local rotation = rotations[key] or { done = 0 }
			rotation.finished = true
			rotations[key] = rotation
			saveRotations()
			statusLabel:SetText("Done with this banner: " .. why)
		end

		local function off(): boolean
			return not run.toggles.enabled.Value or not world.isLobby()
		end

		local function summonLoop()
			while not off() do
				local banner = currentBanner()
				if not banner then
					statusLabel:SetText("No banner found")
					await.seconds(REFRESH, { abort = off })
					continue
				end
				local want = wantedSet()
				local onBanner = rules.wantedOn(banner.units, want)
				local key = rotationOf(banner)
				local rotation = rotations[key] or { done = 0 }
				if next(want) == nil then
					statusLabel:SetText("Pick the units you want under Wanted units")
					await.seconds(REFRESH, { abort = off })
					continue
				end
				if #onBanner == 0 then
					statusLabel:SetText("Waiting for a wanted unit on the banner")
					await.seconds(REFRESH, { abort = off })
					continue
				end
				if rotation.finished then
					statusLabel:SetText("This rotation is done; waiting for the next banner")
					await.seconds(REFRESH, { abort = off })
					continue
				end
				local currencies = world.currencies()
				local have = currencies and tonumber(currencies[banner.currency]) or 0
				local amount, why = rules.nextSummon({
					have = have,
					price = banner.price,
					batch = banner.max,
					reserve = run.options.reserve.Value,
					done = rotation.done,
					cap = 0,
				})
				if amount < 1 then
					finish(banner, tostring(why) .. " (" .. math.floor(have) .. " " .. banner.currency .. ")")
					continue
				end
				statusLabel:SetText(string.format("Summoning %d (%d %s)", amount, math.floor(have), banner.currency))
				local pulled, problem = world.summon(banner.name, amount)
				if not pulled then
					statusLabel:SetText("The game refused: " .. tostring(problem))
					deps.notify("Summon", tostring(problem))
					finish(banner, tostring(problem))
					continue
				end
				rotation.done += #pulled
				rotations[key] = rotation
				saveRotations()
				local hits = {}
				for _, id in pulled do
					if want[id] then
						table.insert(hits, world.unitName(id))
					end
				end
				if #hits > 0 then
					local text = "Pulled " .. table.concat(hits, ", ")
					deps.notify("Summon hit", text)
					if deps.alert then
						local names = {}
						for _, id in pulled do
							table.insert(names, world.unitName(id))
						end
						deps.alert("Summon hit", { text, "All: " .. table.concat(names, ", ") })
					end
					do
						finish(banner, text)
						continue
					end
				end
				refreshBanner()
				await.seconds(SUMMON_GAP, { abort = off })
			end
		end

		local function start()
			if run.toggles.enabled.Value and world.isLobby() then
				deps.jobs:run(JOB, summonLoop)
			end
		end

		run.toggles.enabled:OnChanged(function()
			if run.toggles.enabled.Value then
				start()
			else
				deps.jobs:cancel(JOB)
				statusLabel:SetText("Idle")
			end
		end)
		wanted.options.units:OnChanged(refreshBanner)
		run.options.banner:OnChanged(refreshBanner)

		local refresher = task.spawn(function()
			while true do
				pcall(refreshBanner)
				task.wait(REFRESH)
			end
		end)
		deps.ready(start)

		return {
			busy = function(): boolean
				if not run.toggles.enabled.Value or not world.isLobby() then
					return false
				end
				-- holds the lobby while there is a rotation to summon on
				local banner = currentBanner()
				if not banner then
					return false
				end
				local rotation = rotations[rotationOf(banner)]
				if rotation and rotation.finished then
					return false
				end
				return #rules.wantedOn(banner.units, wantedSet()) > 0
			end,
			wantsLobby = function(): boolean
				if not wanted.toggles.lobby.Value or next(wantedSet()) == nil then
					return false
				end
				local banner = currentBanner()
				if not banner then
					-- in a match: go and look once the hour has turned since the banner was last seen
					local seen = seenHour()
					return seen == nil or seen < hourNow()
				end
				if #rules.wantedOn(banner.units, wantedSet()) == 0 then
					return false
				end
				local rotation = rotations[rotationOf(banner)]
				return not (rotation and rotation.finished)
			end,
			destroy = function()
				deps.jobs:cancel(JOB)
				if coroutine.status(refresher) ~= "dead" then
					pcall(task.cancel, refresher)
				end
			end,
		}
	end

	return summon
end

__bundleModules["games/animecrossover/debug"] = function()
	--!strict
	-- the debug log testers paste back: what playback did, skipped and why, what each recording kept, what auto join
	-- and auto summon tried, how runs ended, and every script warning or error. kept in <folder>/debug.log so it
	-- survives the lobby <-> match teleports; the Player tab copies it to the clipboard and clears it

	local sottoro = __bundleRequire("sottoro")

	local debugLog = {}

	local MAX_LINES = 1500
	-- buffered lines are written this often, so a busy playback does not write a file every step
	local FLUSH_EVERY = 2

	local path: string? = nil
	local store: any = nil
	local buffer: { string } = {}
	local lastByKind: { [string]: string } = {}
	local flusher: thread? = nil
	local errorWatch: RBXScriptConnection? = nil

	local function where(): string
		local ok, text = pcall(function()
			local storage = game:GetService("ReplicatedStorage")
			local rules = storage:FindFirstChild("ReplicatedInfoFolder")
			rules = rules and rules:FindFirstChild("GameRules")
			if not rules then
				return "lobby"
			end
			local stage = rules:FindFirstChild("StageID")
			local waves = rules:FindFirstChild("TotalWaves")
			local wave = waves and waves:FindFirstChild("CurrentWave")
			local stats = game:GetService("Players").LocalPlayer:FindFirstChild("leaderstats")
			local coins = stats and stats:FindFirstChild("Coins")
			return string.format(
				"%s w%s c%s",
				tostring(stage and (stage :: any).Value or "?"),
				tostring(wave and (wave :: any).Value or "?"),
				tostring(coins and math.floor((coins :: any).Value) or "?")
			)
		end)
		return if ok then text else "?"
	end

	local function flush()
		if #buffer == 0 or not store or not path then
			return
		end
		local old = store.read(path) or ""
		local text = old .. table.concat(buffer, "\n") .. "\n"
		table.clear(buffer)
		-- keep the newest MAX_LINES
		local lines = string.split(text, "\n")
		if #lines > MAX_LINES then
			text = table.concat(lines, "\n", #lines - MAX_LINES + 1)
		end
		store.write(path, text)
	end

	-- starts the log: the file, the flush loop and the error watch. a no-op when the executor has no files
	function debugLog.start(folder: string, version: string)
		store = sottoro.files.detect()
		if not store then
			return
		end
		path = folder .. "/debug.log"
		debugLog.log(
			"start",
			"loaded v" .. version .. " in " .. (if game.PlaceId == 17399149936 then "the lobby" else "a match")
		)
		if not flusher then
			flusher = task.spawn(function()
				while true do
					task.wait(FLUSH_EVERY)
					pcall(flush)
				end
			end)
		end
		if not errorWatch then
			local ok, logService = pcall(game.GetService, game, "LogService")
			if ok then
				errorWatch = logService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
					if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
						return
					end
					local lower = string.lower(message)
					if
						string.find(lower, "anime crossover", 1, true) or string.find(lower, "animecrossover", 1, true)
					then
						debugLog.log("error", message)
					end
				end)
			end
		end
	end

	-- one line: time, kind, stage / wave / coins, text. a kind's text identical to its last line is not repeated
	function debugLog.log(kind: string, text: string)
		if lastByKind[kind] == text then
			return
		end
		lastByKind[kind] = text
		table.insert(
			buffer,
			string.format("%s [%s] %s | %s", os.date("%H:%M:%S"), kind, where(), (string.gsub(text, "\n", " / ")))
		)
	end

	function debugLog.text(): string
		pcall(flush)
		return (store and path and store.read(path)) or table.concat(buffer, "\n")
	end

	function debugLog.clear()
		table.clear(buffer)
		table.clear(lastByKind)
		if store and path then
			store.write(path, "")
		end
	end

	function debugLog.stop()
		pcall(flush)
		if flusher and coroutine.status(flusher) ~= "dead" then
			pcall(task.cancel, flusher)
		end
		flusher = nil
		if errorWatch then
			errorWatch:Disconnect()
			errorWatch = nil
		end
	end

	return debugLog
end

__bundleModules["games/animecrossover/rules"] = function()
	--!strict
	-- the joiner's and the run's decisions as plain functions, so they test offline. the game calls live in world.luau

	local rules = {}

	type StageView = { id: string, infinite: boolean }

	-- index of a difficulty in the game's order, 0 for none / unknown
	function rules.difficultyIndex(order: { string }, name: string?): number
		if not name then
			return 0
		end
		return table.find(order, name) or 0
	end

	-- story progression: the first stage (in play order) not yet cleared on a difficulty, walking difficulties
	-- from Normal up to `upTo`. cleared[stageId] is the highest difficulty cleared there. infinite stages are
	-- never picked. nil when everything up to `upTo` is cleared
	function rules.nextStory(
		stages: { StageView },
		cleared: { [string]: string },
		order: { string },
		upTo: string
	): (StageView?, string?)
		local limit = rules.difficultyIndex(order, upTo)
		for index = 1, limit do
			local difficulty = order[index]
			for _, stage in stages do
				if not stage.infinite and rules.difficultyIndex(order, cleared[stage.id]) < index then
					return stage, difficulty
				end
			end
		end
		return nil, nil
	end

	-- the game unlocks one difficulty past the highest cleared (StageInfo.is_difficulty_unlocked)
	function rules.difficultyUnlocked(order: { string }, cleared: string?, wanted: string): boolean
		local index = rules.difficultyIndex(order, wanted)
		return index > 0 and index <= rules.difficultyIndex(order, cleared) + 1
	end

	-- what to send when a run ends, in order: the first the game accepts wins. "next" only after a win with a
	-- next level (the game hides the button otherwise)
	type EndPrefs = { action: string, won: boolean, hasNext: boolean }

	function rules.endChoice(prefs: EndPrefs): string?
		if prefs.action == "Next stage" then
			if prefs.won and prefs.hasNext then
				return "nextLevel"
			end
			return "replay"
		elseif prefs.action == "Replay" then
			return "replay"
		elseif prefs.action == "Lobby" then
			return "backToLobby"
		elseif prefs.action == "Next stage, lobby when none" then
			if prefs.won and prefs.hasNext then
				return "nextLevel"
			end
			return "backToLobby"
		end
		return nil
	end

	rules.END_ACTIONS = { "Next stage", "Next stage, lobby when none", "Replay", "Lobby" }

	-- the wanted units a banner shows right now, in banner order
	function rules.wantedOn(bannerUnits: { string }, wanted: { [string]: boolean }): { string }
		local out = {}
		for _, id in bannerUnits do
			if wanted[id] then
				table.insert(out, id)
			end
		end
		return out
	end

	-- a banner rotation, as one string: the same units mean the same rotation
	function rules.bannerKey(bannerName: string, bannerUnits: { string }): string
		return bannerName .. ":" .. table.concat(bannerUnits, ",")
	end

	type SummonPlan = {
		have: number,
		price: number,
		-- summons per call, 1 or the banner's MaxSummon
		batch: number,
		-- currency kept back
		reserve: number,
		-- summons made this rotation and the cap for one rotation (0 = no cap)
		done: number,
		cap: number,
	}

	-- how many to summon in the next call, or 0 and why not
	function rules.nextSummon(plan: SummonPlan): (number, string?)
		if plan.price <= 0 then
			return 0, "unknown price"
		end
		local left = if plan.cap > 0 then plan.cap - plan.done else math.huge
		if left <= 0 then
			return 0, "summon cap reached for this banner"
		end
		local affordable = math.floor((plan.have - plan.reserve) / plan.price)
		if affordable < 1 then
			return 0, "not enough to summon"
		end
		local amount = math.min(plan.batch, affordable, left)
		-- the game's buttons send 1 or a full batch: a short batch is sent as singles
		if amount < plan.batch then
			amount = 1
		end
		return amount, nil
	end

	-- auto upgrade -------------------------------------------------------------------------------------------------

	type UnitView = {
		key: any,
		-- next upgrade's cost per path, nil when that path is done or locked
		cost: { number? },
		-- next upgrade index per path (starts at 1)
		level: { number },
	}

	rules.UPGRADE_PATHS = { "Top", "Bottom", "Top, then bottom", "Bottom, then top", "Cheapest" }

	-- the paths to try for a unit, in order, for a path setting
	local function pathOrder(setting: string): { number }
		if setting == "Top" then
			return { 1 }
		elseif setting == "Bottom" then
			return { 2 }
		elseif setting == "Bottom, then top" then
			return { 2, 1 }
		end
		return { 1, 2 }
	end

	-- the cheapest affordable upgrade across all units: the unit, the path and its cost. maxLevel caps the upgrade
	-- index per path (0 = no cap). nil when nothing is affordable
	function rules.nextUpgrade(
		units: { UnitView },
		setting: string,
		money: number,
		reserve: number,
		maxLevel: number
	): (any?, number?, number?)
		local budget = money - reserve
		local bestKey, bestPath, bestCost = nil, nil, math.huge
		for _, unit in units do
			local order = pathOrder(setting)
			for _, path in order do
				local cost = unit.cost[path]
				local underCap = maxLevel <= 0 or unit.level[path] <= maxLevel
				if cost and underCap then
					if cost <= budget and cost < bestCost then
						bestKey, bestPath, bestCost = unit.key, path, cost
					end
					-- an ordered setting finishes the first path before the second; "Cheapest" weighs both
					if setting ~= "Cheapest" then
						break
					end
				end
			end
		end
		if bestKey == nil then
			return nil, nil, nil
		end
		return bestKey, bestPath, bestCost
	end

	-- skip votes stop at the wave limit; 0 = no limit
	function rules.shouldSkip(wave: number, skipUntil: number): boolean
		return skipUntil <= 0 or wave < skipUntil
	end

	return rules
end

__bundleModules["games/animecrossover/macro/panel"] = function()
	--!strict
	-- the Macro tab, cut down to what gets used: pick or create a macro, Record, Play, how steps are timed, which macro
	-- each stage plays (and a default), a small step editor and sharing. the decisions live in player.luau /
	-- recorder.luau / library.luau, the game hooks in live.luau
	--
	-- Record records INTO the selected macro (an empty one made by typing a name and pressing Enter, or one to redo; the
	-- old steps are copied to macros_backup first). playback picks the macro bound to this stage, then the default,
	-- then the selected one, so a farm that moves stage to stage plays the right macro on each

	local sottoro = __bundleRequire("sottoro")
	local format = __bundleRequire("games/animecrossover/macro/format")
	local library = __bundleRequire("games/animecrossover/macro/library")
	local live = __bundleRequire("games/animecrossover/macro/live")
	local match = __bundleRequire("games/animecrossover/match")
	local player = __bundleRequire("games/animecrossover/macro/player")
	local recorder = __bundleRequire("games/animecrossover/macro/recorder")
	local world = __bundleRequire("games/animecrossover/world")

	local debugLog = __bundleRequire("games/animecrossover/debug")

	local await = sottoro.await
	local capability = sottoro.capability
	local services = sottoro.services

	local panel = {}

	type Deps = {
		ui: any,
		jobs: any,
		notify: (title: string, text: string) -> (),
		match: match.Match?,
		folder: string,
	}

	type Panel = {
		playing: () -> boolean,
		destroy: () -> (),
	}

	local PLAY_JOB = "animecrossover/macro/play"
	local NONE = "None"

	local TRIGGERS: { [string]: player.Trigger } = {
		["Wave + seconds"] = "wavetime",
		["Wave"] = "wave",
		["Money only"] = "money",
	}
	-- the Dragon Radar's three wishes, by the choice MakeWishRE is sent
	local WISH_NAMES: { [any]: string } = { [1] = "coins", [2] = "damage buff", [3] = "enemies walk back" }
	local TRIGGER_NAMES = { "Wave + seconds", "Wave", "Money only" }

	-- fixed playback settings that used to be toggles: re-place gone units, skip units not equipped, play sells,
	-- targeting and the game's auto upgrade, skip a stuck step after 90 s
	local STEP_DELAY = 0.15
	local STEP_TIMEOUT = 90

	local function json(): format.Json
		local http = services.get("HttpService")
		return {
			encode = function(value: any): string
				return http:JSONEncode(value)
			end,
			decode = function(text: string): any
				return http:JSONDecode(text)
			end,
		}
	end

	function panel.build(deps: Deps): Panel
		local ui = deps.ui
		local store = sottoro.files.detect()
		local codec = json()
		local lib: library.Library? = if store then library.new(deps.folder, store :: any, codec) else nil
		local currentMatch = deps.match

		local main = ui:groupbox("Macro", "left", "Macro", "clapperboard")
		local stages = ui:groupbox("Macro", "right", "Stage macros", "map")
		local edit = ui:groupbox("Macro", "right", "Edit", "pencil")
		local share = ui:groupbox("Macro", "left", "Share", "share-2")

		local function names(): { string }
			return if lib then lib:names() else {}
		end

		-- the macro ------------------------------------------------------------------------------------------------

		if not lib then
			main:label("This executor cannot save files, so macros cannot be kept.", true)
		end
		main:dropdown("selected", { Text = "Macro", Values = names(), AllowNull = true, keepPicks = true })
		local summaryLabel = main:label("No macro selected", true)

		local function selected(): string?
			local value = main.options.selected.Value
			return if type(value) == "string" and value ~= "" then value else nil
		end

		local refreshLists: () -> ()

		local function describe()
			local name = selected()
			if not name or not lib then
				summaryLabel:SetText("No macro selected. Type a name below and press Enter to make one")
				return
			end
			local macro, problem = lib:load(name)
			if not macro then
				summaryLabel:SetText(tostring(problem))
				return
			end
			local summary = format.summary(macro)
			local units = {}
			for id, count in summary.places do
				table.insert(units, world.unitName(id) .. (if count > 1 then " x" .. count else ""))
			end
			table.sort(units)
			summaryLabel:SetText(
				if summary.steps == 0
					then "Empty. Turn on Record in a match and play the stage"
					else string.format(
						"%d steps, %d upgrades, to wave %d\nUnits: %s",
						summary.steps,
						summary.upgrades,
						summary.lastWave,
						if #units > 0 then table.concat(units, ", ") else "none"
					)
			)
		end

		main:input("newName", {
			Text = "New macro",
			Default = "",
			Placeholder = "type a name, press Enter",
			Finished = true,
			ignore = true,
			Callback = function(text: string)
				if not lib or text == "" then
					return
				end
				local name = library.cleanName(text)
				if lib:exists(name) then
					deps.notify("Macro", name .. " already exists; selected it")
				else
					local macro = format.new(name, world.stageId())
					macro.createdAt = os.time()
					local ok, problem = lib:save(macro)
					if not ok then
						deps.notify("Macro", tostring(problem))
						return
					end
					deps.notify("Macro", "Made " .. name .. ". Turn on Record to fill it")
				end
				main.options.newName:SetValue("")
				refreshLists()
				main.options.selected:SetValue(name)
			end,
		})

		-- record ---------------------------------------------------------------------------------------------------

		local recording: live.Watch? = nil
		local recordingMacro: format.Macro? = nil
		local saver: thread? = nil
		local recordLabel: any

		local function saveRecording()
			if lib and recordingMacro then
				lib:save(recordingMacro)
			end
		end

		local function stopRecording()
			local active = recording
			if not active then
				return
			end
			recording = nil
			active.stop()
			if saver and coroutine.status(saver) ~= "dead" then
				pcall(task.cancel, saver)
			end
			saver = nil
			saveRecording()
			if recordingMacro then
				debugLog.log("record", "stop: " .. recordingMacro.name .. ", " .. #recordingMacro.steps .. " steps")
				recordLabel:SetText("Saved " .. recordingMacro.name .. ", " .. #recordingMacro.steps .. " steps")
			end
			refreshLists()
		end

		local function startRecording(): boolean
			if not currentMatch then
				deps.notify("Macro", "Recording works inside a match")
				return false
			end
			if not lib then
				deps.notify("Macro", "This executor cannot save files")
				return false
			end
			-- records into the selected macro only while it is empty (one just made with a name and Enter); a macro with
			-- steps is never overwritten by a Record: a new one is made beside it
			local name = selected()
			local existing = if name then lib:load(name) else nil
			if not name or (existing and #existing.steps > 0) then
				local base = library.cleanName((world.stageId() or "macro") .. " " .. os.date("%m-%d %H%M"))
				local candidate, n = base, 2
				while lib:exists(candidate) do
					candidate = base .. " (" .. n .. ")"
					n += 1
				end
				if name then
					deps.notify("Macro", name .. " already has steps, so this records into " .. candidate)
				end
				name = candidate
			end
			local target = name :: string
			local macro = format.new(target, world.stageId())
			macro.createdAt = os.time()
			local matchNow = currentMatch :: match.Match
			local rec = recorder.new(macro, {
				wave = world.wave,
				elapsed = function()
					return matchNow:elapsed()
				end,
				waveElapsed = function()
					return matchNow:waveElapsed()
				end,
			})
			recording = live.record(rec)
			debugLog.log("record", "start into " .. target)
			recordingMacro = macro
			lib:save(macro)
			refreshLists()
			main.options.selected:SetValue(target)
			recordLabel:SetText("Recording " .. target .. ": 0 steps")
			local count = 0
			saver = task.spawn(function()
				while recording do
					if #macro.steps ~= count then
						for at = count + 1, #macro.steps do
							local step = macro.steps[at]
							debugLog.log(
								"record",
								string.format(
									"#%d %s%s tag %s wave %d +%.1fs%s",
									at,
									step.kind,
									if step.kind == "place" and step.unit
										then " " .. tostring(macro.units[step.unit])
										else "",
									tostring(step.tag),
									step.wave,
									step.waveAt or 0,
									(if step.queued then " queued" else "")
										.. (if step.auto then " auto" else "")
										.. (if step.value ~= nil then " " .. tostring(step.value) else "")
								)
							)
						end
						count = #macro.steps
						saveRecording()
						recordLabel:SetText("Recording " .. target .. ": " .. count .. " steps")
					end
					task.wait(0.5)
				end
			end)
			return true
		end

		main:toggle("recording", {
			Text = "Record",
			Default = false,
			ignore = true,
			Tooltip = "Records into the selected macro (a new one when none is). Turn on before wave 1 and play",
			Callback = function(on: boolean)
				if on then
					if not recording and not startRecording() then
						task.defer(function()
							main.toggles.recording:SetValue(false)
						end)
					end
				else
					stopRecording()
				end
			end,
		})
		recordLabel = main:label("", true)

		-- play -----------------------------------------------------------------------------------------------------

		main:dropdown("trigger", {
			Text = "Play steps by",
			Values = TRIGGER_NAMES,
			Default = "Wave + seconds",
			Tooltip = "Wave + seconds: each step at its wave, as far into it as recorded. Places never wait for coins",
		})
		local playLabel = main:label("", true)

		local playingName: string? = nil

		local function pickMacro(): (string?, string?)
			if not lib then
				return nil, nil
			end
			local levels = lib:bindings().levels
			-- this rift map, then the stage (a rift map with no macro of its own uses one bound to the whole rift)
			for _, key in { world.bindingKey(), world.stageId() } do
				local bound = key and levels[key]
				if bound and lib:exists(bound) then
					return bound, "stage"
				end
			end
			local default = lib:bindings().default
			if default and lib:exists(default) then
				return default, "default"
			end
			local chosen = selected()
			if chosen and lib:exists(chosen) then
				return chosen, "selected"
			end
			return nil, nil
		end

		local function off(): boolean
			return not main.toggles.play.Value
		end

		local function playOneRun()
			local matchNow = currentMatch :: match.Match
			local runId = matchNow:runId()
			local name, why = pickMacro()
			if not name then
				playLabel:SetText("No macro for this stage: bind one, set a default or select one")
				await.when(function()
					name, why = pickMacro()
					return name ~= nil or matchNow:result() ~= nil or matchNow:runId() ~= runId
				end, math.huge, { abort = off, interval = 1 })
				if not name then
					return
				end
			end
			local macro, problem = (lib :: library.Library):load(name :: string)
			if not macro then
				playLabel:SetText(tostring(problem))
				return
			end
			playingName = name
			local runner = player.new(macro, live.world(matchNow), {
				trigger = TRIGGERS[main.options.trigger.Value] or "wavetime",
				skipMissing = true,
				replaceDead = true,
				playSkips = true,
				stepTimeout = STEP_TIMEOUT,
			})
			-- a playback started mid run (a reload, or Play turned on late) takes over the units already standing on its
			-- spots instead of placing them a second time
			local claimed: { [Instance]: boolean } = {}
			local adopted = runner:adopt(function(unitId: string, pos: { number }): any?
				local spot = Vector3.new(pos[1], pos[2], pos[3])
				for _, model in world.myUnitsAndQueued() do
					local origin = world.unitValue(model, "HMRPOrigin")
					if
						not claimed[model]
						and world.alive(model)
						and world.unitValue(model, "UnitID") == unitId
						and typeof(origin) == "Vector3"
						and (origin - spot).Magnitude < 1.5
					then
						claimed[model] = true
						return model
					end
				end
				return nil
			end)
			local header = name
				.. " ("
				.. tostring(why)
				.. ")"
				.. (if adopted > 0 then ", took over " .. adopted else "")
			debugLog.log(
				"play",
				"start " .. header .. ", " .. #macro.steps .. " steps, by " .. tostring(main.options.trigger.Value)
			)
			local function runOver(): boolean
				return matchNow:result() ~= nil or matchNow:runId() ~= runId
			end
			local lastText = ""
			local function show(text: string)
				if text ~= lastText then
					lastText = text
					playLabel:SetText(text)
				end
			end
			while not off() and not runner:finished() and not runOver() do
				local event = runner:step()
				if event.status == "did" then
					debugLog.log("play", "did " .. runner:describe(event.index))
				elseif event.status == "skipped" then
					debugLog.log("skip", runner:describe(event.index) .. ": " .. tostring(event.reason))
				elseif event.status == "waiting" then
					debugLog.log("wait", runner:describe() .. ": " .. tostring(event.reason))
				end
				local stats = runner.stats
				local counts =
					string.format("placed %d, upgraded %d, skipped %d", stats.placed, stats.upgraded, stats.skipped)
				if event.status == "did" then
					show(header .. "\n" .. (runner.index - 1) .. " / " .. #macro.steps .. ", " .. counts)
					-- a backlog (waves skipped fast) plays out without the gap, a frame apart
					local nextStep = macro.steps[runner.index]
					if nextStep and nextStep.wave < world.wave() then
						task.wait()
					else
						task.wait(STEP_DELAY)
					end
				elseif event.status == "skipped" then
					show(header .. "\nskipped " .. runner:describe(event.index) .. ": " .. tostring(event.reason))
					task.wait(0.05)
				elseif event.status == "waiting" then
					show(header .. "\n" .. runner:describe() .. ": " .. tostring(event.reason) .. "\n" .. counts)
					task.wait(0.15)
				else
					break
				end
			end
			playingName = nil
			debugLog.log(
				"play",
				string.format(
					"end at step %d / %d: placed %d, upgraded %d, skipped %d, places refused %d",
					runner.index,
					#macro.steps,
					runner.stats.placed,
					runner.stats.upgraded,
					runner.stats.skipped,
					runner.stats.failedPlaces
				)
			)
			if runner:finished() then
				show(header .. "\nfinished, " .. runner.stats.done .. " steps")
			elseif runOver() then
				show(header .. "\nthe run ended at step " .. runner.index)
			else
				show("Stopped at step " .. runner.index)
			end
		end

		-- one player per run: a replay or next stage resets the match in place and gets a fresh player and macro pick
		local function runPlayback()
			if not currentMatch or not lib then
				playLabel:SetText("Playback works inside a match")
				return
			end
			local matchNow = currentMatch :: match.Match
			while not off() do
				local runId = matchNow:runId()
				if matchNow:result() == nil then
					playOneRun()
				end
				if off() then
					return
				end
				playLabel:SetText("Waiting for the next run")
				await.when(function()
					return matchNow:runId() ~= runId
				end, math.huge, { abort = off })
			end
		end

		main:toggle("play", {
			Text = "Play",
			Default = false,
			Tooltip = "Plays this stage's macro, else the default, else the selected one",
			Callback = function(on: boolean)
				if on then
					deps.jobs:run(PLAY_JOB, runPlayback)
				else
					deps.jobs:cancel(PLAY_JOB)
					playingName = nil
					playLabel:SetText("")
				end
			end,
		})

		main:button("Delete selected", function()
			local name = selected()
			if lib and name then
				lib:delete(name)
				deps.notify("Macro", "Deleted " .. name)
				refreshLists()
			end
		end, "Removes the file and every stage binding to it", true)

		-- stage macros ---------------------------------------------------------------------------------------------

		-- pick a mode, then its stage, the way the Join list reads. keys are stage ids (the challenge rift per map)
		local MODE_OF: { [string]: string } = {
			Story = "Story",
			Infinity = "Story",
			Raid = "Raid",
			ElementalCaverns = "Elemental Caverns",
			ChallengeRift = "Challenge Rift",
			DailyChallenge = "Daily / Weekly",
			ChaosBoss = "Chaos Boss",
			InfLB = "Infinity Leaderboard",
			ForgottenMemory = "Forgotten Memory",
			ArtifactRift = "Artifact Rift",
		}
		local MODE_ORDER = {
			"Story",
			"Raid",
			"Elemental Caverns",
			"Challenge Rift",
			"Daily / Weekly",
			"Chaos Boss",
			"Infinity Leaderboard",
			"Forgotten Memory",
			"Artifact Rift",
		}
		local modeStages: { [string]: { string } } = {}
		local stageIdOf: { [string]: string } = {}
		local labelOf: { [string]: string } = {}
		local modeOfKey: { [string]: string } = {}
		local function addStage(mode: string, label: string, key: string)
			if labelOf[key] then
				return
			end
			modeStages[mode] = modeStages[mode] or {}
			table.insert(modeStages[mode], label)
			stageIdOf[label] = key
			labelOf[key] = label
			modeOfKey[key] = mode
		end
		for _, stage in world.storyStages() do
			addStage(
				"Story",
				string.format(
					"%s %s: %s",
					stage.worldName,
					if stage.infinite then "Infinite" else tostring(stage.number),
					stage.name
				),
				stage.id
			)
		end
		-- the rift always reports c01s01 but lands on a random map, so its macros are bound per map
		for _, map in world.RIFT_MAPS do
			addStage("Challenge Rift", "On " .. map, world.RIFT_STAGE .. "@" .. map)
		end
		for _, stage in world.allStages() do
			local mode = MODE_OF[stage.kind]
			if mode and stage.kind ~= "ChallengeRift" then
				addStage(mode, stage.name .. " (" .. stage.id .. ")", stage.id)
			end
		end
		local modes: { string } = {}
		for _, mode in MODE_ORDER do
			if modeStages[mode] then
				table.insert(modes, mode)
			end
		end
		local here = world.bindingKey()
		local hereMode = here and modeOfKey[here] or modes[1]
		local syncing = false

		stages:dropdown("mode", { Text = "Mode", Values = modes, Default = hereMode, ignore = true })
		stages:dropdown("stage", {
			Text = "Stage",
			Values = modeStages[hereMode or ""] or {},
			Default = (here and labelOf[here]) or (modeStages[hereMode or ""] or {})[1],
			ignore = true,
		})
		stages:dropdown("macro", {
			Text = "Plays",
			Values = { NONE, table.unpack(names()) },
			Default = NONE,
			ignore = true,
			Tooltip = "None: this stage plays the default macro",
		})
		stages:dropdown("default", {
			Text = "Default macro",
			Values = { NONE, table.unpack(names()) },
			Default = NONE,
			ignore = true,
			Tooltip = "Plays on every stage without a macro of its own",
		})
		local bindingsLabel = stages:label("", true)

		local function pickedStage(): string?
			return stageIdOf[stages.options.stage.Value or ""]
		end

		local function showBindings()
			if not lib then
				return
			end
			local bindings = lib:bindings()
			local lines = {}
			for stage, name in bindings.levels do
				table.insert(lines, stage .. " -> " .. name)
			end
			table.sort(lines)
			bindingsLabel:SetText(if #lines > 0 then table.concat(lines, "\n") else "No stage has a macro yet")
			syncing = true
			local stageId = pickedStage()
			local bound = stageId and bindings.levels[stageId]
			stages.options.macro:SetValue(if bound and lib:exists(bound) then bound else NONE)
			stages.options.default:SetValue(
				if bindings.default and lib:exists(bindings.default) then bindings.default else NONE
			)
			syncing = false
		end

		local function picked(option: any): string?
			local value = option.Value
			return if type(value) == "string" and value ~= NONE and value ~= "" then value else nil
		end

		stages.options.mode:OnChanged(function()
			local list = modeStages[stages.options.mode.Value or ""] or {}
			stages.options.stage:SetValues(list)
			if not table.find(list, stages.options.stage.Value) then
				stages.options.stage:SetValue(list[1])
			end
			showBindings()
		end)
		stages.options.stage:OnChanged(showBindings)
		stages.options.macro:OnChanged(function()
			local stageId = pickedStage()
			if syncing or not lib or not stageId then
				return
			end
			local name = picked(stages.options.macro)
			if lib:bindings().levels[stageId] ~= name then
				lib:bind("level", stageId, name)
				showBindings()
			end
		end)
		stages.options.default:OnChanged(function()
			if syncing or not lib then
				return
			end
			local name = picked(stages.options.default)
			if lib:bindings().default ~= name then
				lib:bind("default", nil, name)
				showBindings()
			end
		end)

		-- edit -----------------------------------------------------------------------------------------------------

		edit:input("step", { Text = "Step number", Default = "1", Finished = false, ignore = true })
		local stepLabel = edit:label("", true)

		local function loadSelected(): format.Macro?
			local name = selected()
			if not lib or not name then
				deps.notify("Macro", "Select a macro first")
				return nil
			end
			local macro = lib:load(name)
			return macro
		end

		local function stepIndex(macro: format.Macro): number?
			local index = tonumber(edit.options.step.Value)
			if not index or index < 1 or index > #macro.steps then
				deps.notify("Macro", "Step " .. tostring(edit.options.step.Value) .. " is not in the macro")
				return nil
			end
			return math.floor(index)
		end

		local function describeStep(step: format.Step, macro: format.Macro): string
			local text: string = step.kind
			if step.kind == "place" and step.unit then
				text ..= " " .. world.unitName(macro.units[step.unit]) .. (if step.queued then " (queued)" else "")
			elseif step.kind == "upgrade" then
				text ..= " path " .. tostring(step.value) .. (if step.auto then " (auto)" else "")
			elseif step.kind == "ability" and step.ability then
				text ..= " " .. step.ability .. (if type(step.value) == "string" then " (" .. step.value .. ")" else "")
			elseif step.kind == "wish" then
				text ..= " " .. (WISH_NAMES[step.value] or tostring(step.value))
			elseif step.kind == "skip" and type(step.value) == "number" then
				text ..= " at " .. step.value .. "s left"
			elseif step.kind == "stat" then
				text ..= " " .. (if step.value == "CDMG" then "crit damage" else string.lower(tostring(step.value)))
			elseif step.value ~= nil then
				text ..= " " .. tostring(step.value)
			end
			return text .. (if step.tag then " #" .. step.tag else "") .. ", wave " .. step.wave
		end

		local function showStep()
			local name = selected()
			local macro = if lib and name then lib:load(name) else nil
			if not macro then
				stepLabel:SetText("")
				return
			end
			local index = tonumber(edit.options.step.Value) or 1
			local lines = {}
			for at = math.max(1, index - 1), math.min(#macro.steps, index + 1) do
				table.insert(
					lines,
					(if at == index then "> " else "  ") .. at .. ". " .. describeStep(macro.steps[at], macro)
				)
			end
			stepLabel:SetText(if #lines > 0 then table.concat(lines, "\n") else "No steps")
		end

		local function saveEdit(macro: format.Macro, note: string)
			local ok, problem = (lib :: library.Library):save(macro)
			deps.notify("Macro", if ok then note else tostring(problem))
			describe()
			showStep()
		end

		local function swapSteps(macro: format.Macro, a: number, b: number): boolean
			macro.steps[a], macro.steps[b] = macro.steps[b], macro.steps[a]
			if format.validate(macro) then
				macro.steps[a], macro.steps[b] = macro.steps[b], macro.steps[a]
				deps.notify("Macro", "That would act on a unit before it is placed")
				return false
			end
			return true
		end

		edit:button("Show step", showStep)
		edit:button("Delete step", function()
			local macro = loadSelected()
			local index = macro and stepIndex(macro)
			if macro and index then
				local step = macro.steps[index]
				if step.kind == "place" then
					-- a place takes every later step on its unit with it
					local tag = step.tag
					for at = #macro.steps, index, -1 do
						if macro.steps[at].tag == tag then
							table.remove(macro.steps, at)
						end
					end
				else
					table.remove(macro.steps, index)
				end
				saveEdit(macro, "Deleted step " .. index)
			end
		end)
		edit:button("Move step up", function()
			local macro = loadSelected()
			local index = macro and stepIndex(macro)
			if macro and index and index > 1 and swapSteps(macro, index, index - 1) then
				edit.options.step:SetValue(tostring(index - 1))
				saveEdit(macro, "Moved step up")
			end
		end)
		edit:button("Move step down", function()
			local macro = loadSelected()
			local index = macro and stepIndex(macro)
			if macro and index and index < #macro.steps and swapSteps(macro, index, index + 1) then
				edit.options.step:SetValue(tostring(index + 1))
				saveEdit(macro, "Moved step down")
			end
		end)
		edit:input("wave", {
			Text = "Set its wave, press Enter",
			Default = "",
			Finished = true,
			ignore = true,
			Callback = function(text: string)
				local macro = loadSelected()
				local index = macro and stepIndex(macro)
				local wave = tonumber(text)
				if macro and index and wave then
					macro.steps[index].wave = math.max(0, math.floor(wave))
					saveEdit(macro, "Step " .. index .. " now runs on wave " .. math.floor(wave))
				end
			end,
		})

		local unitLabels: { string } = {}
		local unitIdOfLabel: { [string]: string } = {}
		for _, unit in world.allUnits() do
			local label = unit.name .. " (" .. unit.id .. ")"
			table.insert(unitLabels, label)
			unitIdOfLabel[label] = unit.id
		end
		edit:dropdown("from", { Text = "Replace unit", Values = {}, AllowNull = true, ignore = true })
		edit:dropdown("to", { Text = "With", Values = unitLabels, AllowNull = true, ignore = true })
		edit:button("Replace in this macro", function()
			local macro = loadSelected()
			local from = unitIdOfLabel[edit.options.from.Value or ""]
			local to = unitIdOfLabel[edit.options.to.Value or ""]
			if macro and from and to then
				format.replaceUnit(macro, from, to)
				saveEdit(macro, "Replaced " .. world.unitName(from) .. " with " .. world.unitName(to))
				refreshLists()
			end
		end)

		-- share ----------------------------------------------------------------------------------------------------

		share:button("Copy selected", function()
			local name = selected()
			local text = if lib and name then lib:export(name) else nil
			if not text or not name then
				return
			end
			if capability.get().clipboard(text) then
				deps.notify("Macro", "Copied " .. name)
			else
				deps.notify("Macro", "No clipboard here; the file is " .. deps.folder .. "/macros/" .. name .. ".json")
			end
		end)
		share:input("importText", {
			Text = "Paste a macro, press Enter",
			Default = "",
			Placeholder = "the json, or a message with it inside",
			Finished = true,
			ignore = true,
			Callback = function(text: string)
				if not lib or text == "" then
					return
				end
				local macro, problem = lib:import(text, nil)
				if not macro then
					deps.notify("Macro", "Import failed: " .. tostring(problem))
					return
				end
				share.options.importText:SetValue("")
				deps.notify("Macro", "Imported " .. macro.name .. " (" .. #macro.steps .. " steps)")
				refreshLists()
				main.options.selected:SetValue(macro.name)
			end,
		})

		refreshLists = function()
			local list = names()
			main.options.selected:SetValues(list)
			syncing = true
			stages.options.macro:SetValues({ NONE, table.unpack(list) })
			stages.options.default:SetValues({ NONE, table.unpack(list) })
			local fromLabels = {}
			local name = selected()
			local macro = if lib and name then lib:load(name) else nil
			if macro then
				for _, id in macro.units do
					table.insert(fromLabels, world.unitName(id) .. " (" .. id .. ")")
				end
			end
			edit.options.from:SetValues(fromLabels)
			syncing = false
			describe()
			showBindings()
		end

		main.options.selected:OnChanged(function()
			refreshLists()
			showStep()
		end)
		refreshLists()

		return {
			playing = function()
				return playingName ~= nil
			end,
			destroy = function()
				stopRecording()
				deps.jobs:cancel(PLAY_JOB)
			end,
		}
	end

	return panel
end

__bundleModules["games/animecrossover/macro/recorder"] = function()
	--!strict
	-- turns the actions a player takes into macro steps (adapted from the Anime Adventures recorder). the live side
	-- reports each action it saw land in the game; this file only bookkeeps tags, waves and times, so it runs offline
	--
	-- a model placed before recording started has no tag. actions on it are counted and dropped rather than
	-- guessed at, and the panel says how many were dropped

	local format = __bundleRequire("games/animecrossover/macro/format")

	local recorder = {}

	type Clock = {
		wave: () -> number,
		-- seconds since the run started
		elapsed: () -> number,
		-- seconds since the current wave started
		waveElapsed: () -> number,
	}

	type Options = {
		skips: boolean?,
		targets: boolean?,
	}

	type Recorder = {
		macro: format.Macro,
		untracked: number,
		place: (self: Recorder, unitId: string, model: any, pos: { number }, cost: number?, queued: boolean?) -> number,
		-- an ultimate used by hand
		ability: (self: Recorder, model: any, name: string, choice: string?) -> (),
		-- the game's auto ultimate switch on one ultimate
		autoAbility: (self: Recorder, model: any, name: string, on: boolean) -> (),
		upgrade: (self: Recorder, model: any, path: number, cost: number?, auto: boolean?) -> (),
		-- the game's auto upgrade switched on a unit: the path, or 0 for off
		autoUpgrade: (self: Recorder, model: any, path: number) -> (),
		sell: (self: Recorder, model: any) -> (),
		target: (self: Recorder, model: any, mode: string) -> (),
		-- countdown: seconds left on the skip vote's timer when it was pressed, so playback presses at the same second
		skip: (self: Recorder, countdown: number?) -> (),
		-- a Dragon Radar wish: 1 coins, 2 damage buff, 3 enemies walk back
		wish: (self: Recorder, model: any, choice: number) -> (),
		-- one Solo Gamer level point: "Attack", "Range" or "CDMG"
		stat: (self: Recorder, model: any, stat: string) -> (),
		tagOf: (self: Recorder, model: any) -> number?,
	}

	type Fields = {
		macro: format.Macro,
		untracked: number,
		_clock: Clock,
		_options: Options,
		-- weak, so a sold model's entry does not keep it alive
		_tags: { [any]: number },
	}

	local Recorder = {}
	Recorder.__index = Recorder

	type Impl = typeof(setmetatable({} :: Fields, Recorder))

	-- macro is the one being appended to: a fresh one, or a loaded one to record on top of
	function recorder.new(macro: format.Macro, clock: Clock, options: Options?): Recorder
		local self: Fields = {
			macro = macro,
			untracked = 0,
			_clock = clock,
			_options = options or {},
			_tags = setmetatable({}, { __mode = "k" }) :: any,
		}
		return (setmetatable(self, Recorder) :: any) :: Recorder
	end

	local function push(self: Impl, step: { [string]: any })
		step.wave = self._clock.wave()
		step.at = self._clock.elapsed()
		step.waveAt = self._clock.waveElapsed()
		table.insert(self.macro.steps, step :: any)
	end

	function Recorder.tagOf(self: Impl, model: any): number?
		return self._tags[model]
	end

	function Recorder.place(
		self: Impl,
		unitId: string,
		model: any,
		pos: { number },
		cost: number?,
		queued: boolean?
	): number
		-- a unit is placed once: seeing it again (a double press) keeps its first tag instead of adding a ghost place
		local known = self._tags[model]
		if known then
			return known
		end
		local tag = format.nextTag(self.macro)
		self._tags[model] = tag
		push(self, {
			kind = "place",
			unit = format.unitIndex(self.macro, unitId),
			tag = tag,
			pos = { pos[1], pos[2], pos[3] },
			cost = cost,
			queued = if queued then true else nil,
		})
		return tag
	end

	local function tagged(self: Impl, model: any): number?
		local tag = self._tags[model]
		if not tag then
			self.untracked += 1
		end
		return tag
	end

	function Recorder.autoAbility(self: Impl, model: any, name: string, on: boolean)
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "autoability", tag = tag, ability = name, value = on })
		end
	end

	function Recorder.ability(self: Impl, model: any, name: string, choice: string?)
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "ability", tag = tag, ability = name, value = choice })
		end
	end

	function Recorder.upgrade(self: Impl, model: any, path: number, cost: number?, auto: boolean?)
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "upgrade", tag = tag, value = path, cost = cost, auto = if auto then true else nil })
		end
	end

	function Recorder.autoUpgrade(self: Impl, model: any, path: number)
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "autoupgrade", tag = tag, value = path })
		end
	end

	function Recorder.sell(self: Impl, model: any)
		local tag = tagged(self, model)
		if tag then
			self._tags[model] = nil
			push(self, { kind = "sell", tag = tag })
		end
	end

	function Recorder.target(self: Impl, model: any, mode: string)
		if self._options.targets == false then
			return
		end
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "target", tag = tag, value = mode })
		end
	end

	function Recorder.skip(self: Impl, countdown: number?)
		if self._options.skips == false then
			return
		end
		-- a second press in the same wave adds nothing: the vote is already in
		local wave = self._clock.wave()
		for index = #self.macro.steps, 1, -1 do
			local step = self.macro.steps[index]
			if step.wave ~= wave then
				break
			end
			if step.kind == "skip" then
				return
			end
		end
		push(self, { kind = "skip", value = if countdown and countdown > 0 then countdown else nil })
	end

	function Recorder.wish(self: Impl, model: any, choice: number)
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "wish", tag = tag, value = choice })
		end
	end

	function Recorder.stat(self: Impl, model: any, stat: string)
		local tag = tagged(self, model)
		if tag then
			push(self, { kind = "stat", tag = tag, value = stat })
		end
	end

	return recorder
end

__bundleModules["games/animecrossover/macro/format"] = function()
	--!strict
	-- the macro file format, adapted from the Anime Adventures one. a macro is a list of steps over a palette of unit
	-- catalogue ids (u006001), never slots, so one recorded on one account plays on any account with the same units
	-- equipped in any slots.
	-- placed units are addressed by a tag the place step gives them; later steps name the tag, and
	-- playback binds each tag to whatever model its place step produced
	--
	-- decode never throws: a pasted macro from a stranger is untrusted text, and every problem comes
	-- back as one readable line naming the step it is in

	local format = {}

	format.NAME = "sottoro-acd-macro"
	format.VERSION = 1

	type Kind =
		"place"
		| "upgrade"
		| "sell"
		| "target"
		| "skip"
		| "wait"
		| "autoupgrade"
		| "ability"
		| "autoability"
		| "wish"

	type Step = {
		kind: Kind,
		-- place: index into units
		unit: number?,
		-- place creates it, upgrade/sell/target act on it
		tag: number?,
		-- place: the root position the game was sent (hit point plus the unit's HMRPHeight)
		pos: { number }?,
		-- wave the action happened on, 0 before the first wave
		wave: number,
		-- seconds since the run started
		at: number,
		-- seconds into its wave
		waveAt: number?,
		-- what it cost when recorded, for display only: playback asks the game for the live cost
		cost: number?,
		-- upgrade: the path, 1 (top) or 2 (bottom). target: the targeting mode (First, Last, Strongest ...).
		-- autoupgrade: the path the game's auto upgrade was set to, 0 when it was turned off.
		-- wish: the Dragon Radar wish picked, 1 coins, 2 damage buff, 3 enemies walk back.
		-- stat: the Solo Gamer stat a level point went to, "Attack", "Range" or "CDMG".
		-- ability: the menu option picked for a menu ultimate (Elf Mage Spellbook), nil for the rest.
		-- skip: seconds left on the skip vote's timer when it was pressed (nil in older recordings: press at once)
		value: any,
		-- upgrade: done by the game's auto upgrade while it was on; playback leaves it to the game again
		auto: boolean?,
		-- place: it was queued (placed without the coins, the game's "Phantom" unit); playback queues it too
		queued: boolean?,
		-- ability: the ultimate's name
		ability: string?,
		-- wait: hold until this wave (and at, when set)
		untilWave: number?,
	}

	type Macro = {
		format: string,
		version: number,
		name: string,
		-- stage id it was recorded on (w01s01), when known
		map: string?,
		notes: string?,
		createdAt: number?,
		units: { string },
		steps: { Step },
	}

	type Json = {
		encode: (value: any) -> string,
		decode: (text: string) -> any,
	}

	local KINDS: { [string]: boolean } = {
		place = true,
		upgrade = true,
		sell = true,
		target = true,
		skip = true,
		wait = true,
		autoupgrade = true,
		ability = true,
		autoability = true,
		wish = true,
		stat = true,
	}

	-- kinds that act on a placed unit
	local TAGGED: { [string]: boolean } = {
		upgrade = true,
		sell = true,
		target = true,
		autoupgrade = true,
		ability = true,
		autoability = true,
		wish = true,
		stat = true,
	}

	local MAX_STEPS = 5000

	function format.new(name: string, map: string?): Macro
		return {
			format = format.NAME,
			version = format.VERSION,
			name = name,
			map = map,
			units = {},
			steps = {},
		}
	end

	local function round(n: number, places: number): number
		local scale = 10 ^ places
		return math.floor(n * scale + 0.5) / scale
	end

	function format.unitIndex(macro: Macro, unitId: string): number
		for index, id in macro.units do
			if id == unitId then
				return index
			end
		end
		table.insert(macro.units, unitId)
		return #macro.units
	end

	-- the next tag a place step should take
	function format.nextTag(macro: Macro): number
		local highest = 0
		for _, step in macro.steps do
			if step.kind == "place" and step.tag and step.tag > highest then
				highest = step.tag
			end
		end
		return highest + 1
	end

	local function isNumber(value: any): boolean
		return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
	end

	local function checkStep(step: any, index: number, unitCount: number, placed: { [number]: boolean }): string?
		local where = "step " .. index
		if type(step) ~= "table" then
			return where .. ": not an object"
		end
		if not KINDS[step.kind] then
			return where .. ": unknown kind " .. tostring(step.kind)
		end
		if not isNumber(step.wave) or not isNumber(step.at) then
			return where .. ": wave and at must be numbers"
		end
		if step.kind == "place" then
			if not isNumber(step.unit) or step.unit < 1 or step.unit > unitCount or step.unit % 1 ~= 0 then
				return where .. ": place names unit " .. tostring(step.unit) .. ", the macro has " .. unitCount
			end
			if not isNumber(step.tag) then
				return where .. ": place has no tag"
			end
			if placed[step.tag] then
				return where .. ": tag " .. step.tag .. " is placed twice"
			end
			local pos = step.pos
			if type(pos) ~= "table" or not isNumber(pos[1]) or not isNumber(pos[2]) or not isNumber(pos[3]) then
				return where .. ": place has no position"
			end
			placed[step.tag] = true
		elseif TAGGED[step.kind] then
			if step.kind == "upgrade" and step.value ~= 1 and step.value ~= 2 then
				return where .. ": upgrade has no path (1 or 2)"
			end
			if step.kind == "autoupgrade" and step.value ~= 0 and step.value ~= 1 and step.value ~= 2 then
				return where .. ": autoupgrade has no path (0, 1 or 2)"
			end
			if (step.kind == "ability" or step.kind == "autoability") and type(step.ability) ~= "string" then
				return where .. ": ability has no ultimate name"
			end
			if step.kind == "wish" and step.value ~= 1 and step.value ~= 2 and step.value ~= 3 then
				return where .. ": wish has no choice (1, 2 or 3)"
			end
			if step.kind == "stat" and step.value ~= "Attack" and step.value ~= "Range" and step.value ~= "CDMG" then
				return where .. ": stat has no stat (Attack, Range or CDMG)"
			end
			if not isNumber(step.tag) or not placed[step.tag] then
				return where
					.. ": "
					.. step.kind
					.. " refers to tag "
					.. tostring(step.tag)
					.. ", which no earlier step places"
			end
		elseif step.kind == "wait" then
			if not isNumber(step.untilWave) then
				return where .. ": wait has no wave"
			end
		end
		return nil
	end

	function format.validate(macro: any): string?
		if type(macro) ~= "table" then
			return "not a macro"
		end
		if macro.format ~= format.NAME then
			return "not a sottoro Anime Crossover Defense macro"
		end
		if not isNumber(macro.version) then
			return "missing version"
		end
		if macro.version > format.VERSION then
			return "made by a newer version (" .. macro.version .. "), update the script"
		end
		if type(macro.name) ~= "string" then
			return "missing name"
		end
		if type(macro.units) ~= "table" or type(macro.steps) ~= "table" then
			return "missing units or steps"
		end
		for index, id in macro.units do
			if type(id) ~= "string" or id == "" then
				return "unit " .. tostring(index) .. " is not a unit id"
			end
		end
		if #macro.steps > MAX_STEPS then
			return "too many steps (" .. #macro.steps .. ")"
		end
		local placed: { [number]: boolean } = {}
		for index, step in macro.steps do
			local problem = checkStep(step, index, #macro.units, placed)
			if problem then
				return problem
			end
		end
		return nil
	end

	-- only the fields the format knows survive, so an imported file cannot smuggle anything along
	local STEP_FIELDS = {
		"kind",
		"unit",
		"tag",
		"pos",
		"wave",
		"at",
		"waveAt",
		"cost",
		"value",
		"untilWave",
		"auto",
		"queued",
		"ability",
	}

	local function cleanStep(step: any): Step
		local out: any = {}
		for _, field in STEP_FIELDS do
			out[field] = step[field]
		end
		if out.pos then
			out.pos = { round(out.pos[1], 3), round(out.pos[2], 3), round(out.pos[3], 3) }
		end
		out.at = round(out.at, 2)
		if type(out.waveAt) == "number" then
			out.waveAt = round(out.waveAt, 2)
		else
			out.waveAt = nil
		end
		local valueType = type(out.value)
		if valueType ~= "nil" and valueType ~= "string" and valueType ~= "number" and valueType ~= "boolean" then
			out.value = nil
		end
		return out
	end

	local function clean(macro: any): Macro
		local steps = {}
		for _, step in macro.steps do
			table.insert(steps, cleanStep(step))
		end
		local units = {}
		for _, id in macro.units do
			table.insert(units, id)
		end
		return {
			format = format.NAME,
			version = format.VERSION,
			name = macro.name,
			map = if type(macro.map) == "string" then macro.map else nil,
			notes = if type(macro.notes) == "string" then macro.notes else nil,
			createdAt = if isNumber(macro.createdAt) then macro.createdAt else nil,
			units = units,
			steps = steps,
		}
	end

	function format.encode(macro: Macro, json: Json): string
		return json.encode(clean(macro))
	end

	-- pasted text often carries a code fence or a sentence around the json; the object is cut out of it
	local function extractObject(text: string): string?
		local first = string.find(text, "{", 1, true)
		if not first then
			return nil
		end
		local last: number? = nil
		local at = first
		while true do
			local found = string.find(text, "}", at, true)
			if not found then
				break
			end
			last = found
			at = found + 1
		end
		if not last then
			return nil
		end
		return string.sub(text, first, last)
	end

	function format.decode(text: string, json: Json): (Macro?, string?)
		if type(text) ~= "string" or text == "" then
			return nil, "nothing to import"
		end
		local body = extractObject(text)
		if not body then
			return nil, "no macro in the text"
		end
		local ok, value = pcall(json.decode, body)
		if not ok then
			return nil, "the text is not valid json"
		end
		local problem = format.validate(value)
		if problem then
			return nil, problem
		end
		return clean(value), nil
	end

	function format.copy(macro: Macro): Macro
		return clean(macro)
	end

	-- swaps every place of one unit for another, the "replace macro unit" tool. the palette entry is
	-- rewritten, so the tags and every later step follow it
	function format.replaceUnit(macro: Macro, fromId: string, toId: string): boolean
		local changed = false
		for index, id in macro.units do
			if id == fromId then
				macro.units[index] = toId
				changed = true
			end
		end
		return changed
	end

	-- the place steps per unit id and the highest upgrade each tag reaches, for the macro's summary
	type Summary = { steps: number, places: { [string]: number }, upgrades: number, lastWave: number }

	function format.summary(macro: Macro): Summary
		local places: { [string]: number } = {}
		local upgrades = 0
		local lastWave = 0
		for _, step in macro.steps do
			if step.kind == "place" and step.unit then
				local id = macro.units[step.unit]
				places[id] = (places[id] or 0) + 1
			elseif step.kind == "upgrade" then
				upgrades += 1
			end
			if step.wave > lastWave then
				lastWave = step.wave
			end
		end
		return { steps = #macro.steps, places = places, upgrades = upgrades, lastWave = lastWave }
	end

	return format
end

__bundleModules["games/animecrossover/macro/player"] = function()
	--!strict
	-- plays a macro one step at a time (adapted from the Anime Adventures player). the player decides, the world acts:
	-- everything that touches the game sits behind World, so the whole decision table runs offline in tests
	--
	-- each call to step() does at most one game action and says why it did not when it did not. the
	-- runner loop owns the pacing; the player never yields or waits on its own
	--
	-- what can go wrong, and what happens:
	--   not enough money        wait (the reason line shows have / need)
	--   wave or time not yet     wait
	--   unit not owned           the place and every step on its tag are skipped, or playback stops
	--   placement refused        nudged to nearby spots, then the tag is given up and its steps skipped
	--   bound unit died or sold  its later steps are skipped, or it is placed again when allowed
	--   upgrade at max           skipped
	--   a step stuck too long    skipped after the timeout, so one bad step never stalls a whole run

	local format = __bundleRequire("games/animecrossover/macro/format")

	local player = {}

	-- wave: its wave has come. wavetime: its wave, and as many seconds into it as when recorded.
	-- time: seconds since the run started. money: as soon as it can be paid for. money gates every one
	type Trigger = "wave" | "wavetime" | "money" | "time"

	type World = {
		money: () -> number,
		wave: () -> number,
		-- seconds since the run started
		elapsed: () -> number,
		waveElapsed: () -> number,
		-- the equipped slot holding this catalogue id, nil when not equipped
		resolve: (unitId: string) -> any?,
		placeCost: (slot: any) -> number?,
		-- true while the slot is at its placement cap
		placeBlocked: (slot: any) -> boolean,
		-- yields until the game answers; the model it made, or nil and why
		place: (slot: any, pos: { number }) -> (any, string?),
		alive: (model: any) -> boolean,
		-- nil when the path is at its last upgrade
		upgradeCost: (model: any, path: number) -> number?,
		upgrade: (model: any, path: number) -> (boolean, string?),
		sell: (model: any) -> boolean,
		target: (model: any, mode: any) -> boolean,
		-- sets the game's own auto upgrade on a unit: path 1 or 2, 0 for off
		autoUpgrade: (model: any, path: number) -> boolean,
		-- the next upgrade index on a path (starts at 1), for an auto upgrade off that must wait for the game
		upgradeLevel: ((model: any, path: number) -> number)?,
		-- sets the game's auto ultimate switch on one ultimate; false while the ultimate is not there yet
		autoAbility: ((model: any, name: string, on: boolean) -> boolean)?,
		-- uses the unit's ultimate by name; false while it is not ready
		-- choice: the menu option for a menu ultimate (Elf Mage Spellbook); false while it cannot be afforded
		ability: ((model: any, name: string, choice: string?) -> boolean)?,
		-- true while a placed unit is still queued (placed without the coins)
		queued: ((model: any) -> boolean)?,
		skip: () -> boolean,
		-- true while a vote to start the next wave is open
		voteOpen: (() -> boolean)?,
		-- seconds left on the skip vote's timer
		voteCountdown: (() -> number)?,
		-- makes a Dragon Radar wish; false while the unit has no wish to make yet
		wish: ((model: any, choice: number) -> boolean)?,
		-- spends one Solo Gamer level point; false while the unit has none
		stat: ((model: any, stat: string) -> boolean)?,
		-- true for a unit sold on purpose outside the macro (the Run tab's sell at a wave): never re-placed
		retired: ((model: any) -> boolean)?,
	}

	type Options = {
		trigger: Trigger?,
		-- step to start from, for resuming part way
		startAt: number?,
		-- catalogue id swaps applied when resolving units
		replace: { [string]: string }?,
		-- skip a missing unit's steps instead of stopping
		skipMissing: boolean?,
		-- place a bound unit again when it is gone before its later steps
		replaceDead: boolean?,
		playSkips: boolean?,
		-- flip the game's auto upgrade as recorded and leave its upgrades to it (false: buy every upgrade step)
		playAutoUpgrade: boolean?,
		playSells: boolean?,
		playTargets: boolean?,
		-- seconds a step may wait on something other than money before it is skipped
		stepTimeout: number?,
		-- offsets in studs tried around a refused placement
		nudges: { { number } }?,
	}

	type Event = {
		status: "did" | "waiting" | "skipped" | "done" | "stopped",
		index: number,
		reason: string?,
	}

	type Stats = { done: number, skipped: number, placed: number, upgraded: number, failedPlaces: number }

	type Player = {
		macro: format.Macro,
		index: number,
		stats: Stats,
		step: (self: Player) -> Event,
		-- binds place steps to units already standing (a playback restarted mid run); returns how many
		adopt: (self: Player, find: (unitId: string, pos: { number }) -> any?) -> number,
		describe: (self: Player, index: number?) -> string,
		finished: (self: Player) -> boolean,
	}

	-- a ring of small offsets, closest first. a refused place is almost always a neighbour's hitbox or
	-- the path's edge, which a stud or so fixes
	local DEFAULT_NUDGES: { { number } } = {
		{ 0.75, 0 },
		{ -0.75, 0 },
		{ 0, 0.75 },
		{ 0, -0.75 },
		{ 1.5, 0 },
		{ -1.5, 0 },
		{ 0, 1.5 },
		{ 0, -1.5 },
		{ 1.5, 1.5 },
		{ -1.5, -1.5 },
		{ 1.5, -1.5 },
		{ -1.5, 1.5 },
		{ 3, 0 },
		{ -3, 0 },
		{ 0, 3 },
		{ 0, -3 },
	}

	local DEFAULT_TIMEOUT = 90

	-- a refused place is tried again this many times, this many seconds apart, before its tag is given up: a unit
	-- or an enemy standing on the spot for a moment, or a refusal that clears, must not cost the run its unit
	local PLACE_TRIES = 6
	local PLACE_RETRY_GAP = 3

	-- two place steps of one unit this close in time and space are one placement recorded twice
	local DOUBLE_PLACE_SECONDS = 0.5
	local DOUBLE_PLACE_STUDS = 1

	local function distance(a: { number }, b: { number }): number
		local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
		return math.sqrt(dx * dx + dy * dy + dz * dz)
	end

	type Fields = {
		macro: format.Macro,
		index: number,
		stats: Stats,
		_world: World,
		_options: Options,
		_trigger: Trigger,
		-- tag -> the model it is bound to
		_bound: { [number]: any },
		-- tags whose place step was given up; their steps are skipped
		_dead: { [number]: boolean },
		-- tag -> refused place rounds so far, and when the last one was
		_placeTries: { [number]: number },
		-- later place steps already done out of order while an upgrade saved up for its coins
		_early: { [number]: boolean },
		_placeTriedAt: { [number]: number },
		-- tag -> index of the place step that made it, for replaceDead
		_placeOf: { [number]: number },
		-- tag -> earlier tag it is the same unit as: one placement recorded twice by a double press
		_sameAs: { [number]: number },
		_waitingSince: number?,
		_waitingIndex: number?,
		_stopped: string?,
	}

	local Player = {}
	Player.__index = Player

	type Impl = typeof(setmetatable({} :: Fields, Player))

	function player.new(macro: format.Macro, world: World, options: Options?): Player
		local opts: Options = options or {}
		local self: Fields = {
			macro = macro,
			index = math.max(1, opts.startAt or 1),
			stats = { done = 0, skipped = 0, placed = 0, upgraded = 0, failedPlaces = 0 },
			_world = world,
			_options = opts,
			_trigger = opts.trigger or "wave",
			_bound = {},
			_dead = {},
			_placeOf = {},
			_sameAs = {},
			_placeTries = {},
			_early = {},
			_placeTriedAt = {},
			_stopped = nil,
		}
		local earlier: { format.Step } = {}
		for index, step in macro.steps do
			if step.kind == "place" and step.tag then
				self._placeOf[step.tag] = index
				-- macros recorded before the recorder fix can hold one unit twice: the same unit, within a stud and
				-- half a second of a place before it (New Chef 2: tags 5 and 6, 0.01 s and 0.2 studs apart). playing
				-- both placed one unit too many and stalled at the unit's cap
				for _, other in earlier do
					if
						other.unit == step.unit
						and type(other.at) == "number"
						and type(step.at) == "number"
						and math.abs(step.at - other.at) <= DOUBLE_PLACE_SECONDS
						and other.pos
						and step.pos
						and distance(other.pos, step.pos) <= DOUBLE_PLACE_STUDS
					then
						self._sameAs[step.tag] = self._sameAs[other.tag :: number] or other.tag :: number
						break
					end
				end
				table.insert(earlier, step)
			end
		end
		return (setmetatable(self, Player) :: any) :: Player
	end

	local function unitIdOf(self: Impl, step: format.Step): string
		local id = self.macro.units[step.unit :: number]
		local replace = self._options.replace
		if replace and replace[id] then
			return replace[id]
		end
		return id
	end

	function Player.describe(self: Impl, index: number?): string
		local at = index or self.index
		local step = self.macro.steps[at]
		if not step then
			return "finished"
		end
		local text = "#" .. at .. " " .. step.kind
		if step.kind == "place" then
			text ..= " " .. unitIdOf(self, step) .. " (tag " .. tostring(step.tag) .. ")"
		elseif step.tag then
			local placeIndex = self._placeOf[step.tag]
			local placeStep = placeIndex and self.macro.steps[placeIndex]
			text ..= " tag " .. step.tag .. (if placeStep then " " .. unitIdOf(self, placeStep) else "")
		elseif step.kind == "wait" then
			text ..= " until wave " .. tostring(step.untilWave)
		end
		return text .. " @ wave " .. step.wave
	end

	function Player.finished(self: Impl): boolean
		return self._stopped ~= nil or self.index > #self.macro.steps
	end

	local function advance(self: Impl, status: "did" | "skipped", reason: string?): Event
		local index = self.index
		self.index += 1
		-- place steps already done ahead of their turn
		while self._early[self.index] do
			self._early[self.index] = nil
			self.index += 1
			self.stats.done += 1
		end
		self._waitingSince = nil
		self._waitingIndex = nil
		if status == "did" then
			self.stats.done += 1
		else
			self.stats.skipped += 1
		end
		return { status = status, index = index, reason = reason }
	end

	-- a wait that is not about money counts toward the step timeout. money is exempt: a slow economy is
	-- the macro working as recorded, not a stuck step
	local function wait(self: Impl, reason: string, countsTowardTimeout: boolean): Event
		if countsTowardTimeout then
			if self._waitingIndex ~= self.index then
				self._waitingIndex = self.index
				self._waitingSince = self._world.elapsed()
			end
			local since = self._waitingSince :: number
			if self._world.elapsed() - since > (self._options.stepTimeout or DEFAULT_TIMEOUT) then
				return advance(self, "skipped", "timed out: " .. reason)
			end
		end
		return { status = "waiting", index = self.index, reason = reason }
	end

	local function triggerReady(self: Impl, step: format.Step): string?
		local world = self._world
		if self._trigger == "wave" then
			local wave = world.wave()
			if wave < step.wave then
				return "wave " .. wave .. " / " .. step.wave
			end
		elseif self._trigger == "wavetime" then
			local wave = world.wave()
			if wave < step.wave then
				return "wave " .. wave .. " / " .. step.wave
			end
			local into = world.waveElapsed()
			if wave == step.wave and step.waveAt and into < step.waveAt then
				return string.format("wave %d at %.0fs / %.0fs", wave, into, step.waveAt)
			end
		elseif self._trigger == "time" then
			local now = world.elapsed()
			if now < step.at then
				return string.format("time %.0fs / %.0fs", now, step.at)
			end
		end
		return nil
	end

	local function moneyReady(self: Impl, cost: number?): string?
		if not cost then
			return nil
		end
		local have = self._world.money()
		if have < cost then
			return "money " .. math.floor(have) .. " / " .. math.ceil(cost)
		end
		return nil
	end

	local function offset(pos: { number }, nudge: { number }): { number }
		return { pos[1] + nudge[1], pos[2], pos[3] + nudge[2] }
	end

	-- tries the recorded spot, then the nudges. the money check already passed, so a refusal here is
	-- about the spot (or a cap the game did not tell us about)
	local function tryPlace(self: Impl, uuid: any, step: format.Step): (any, string?)
		local world = self._world
		local pos = step.pos :: { number }
		local model, why = world.place(uuid, pos)
		if model then
			return model, nil
		end
		for _, nudge in self._options.nudges or DEFAULT_NUDGES do
			model = world.place(uuid, offset(pos, nudge))
			if model then
				return model, nil
			end
		end
		return nil, why or "refused"
	end

	function Player.adopt(self: Impl, find: (unitId: string, pos: { number }) -> any?): number
		local count = 0
		for _, step in self.macro.steps do
			local tag = step.tag
			if step.kind == "place" and tag and not self._sameAs[tag] and self._bound[tag] == nil and step.pos then
				local model = find(unitIdOf(self, step), step.pos)
				if model then
					self._bound[tag] = model
					count += 1
				end
			end
		end
		return count
	end

	local function doPlace(self: Impl, step: format.Step): Event
		local world = self._world
		local tag = step.tag :: number
		local unitId = unitIdOf(self, step)
		-- already standing there (adopted from before a restart): nothing to place
		local standing = self._bound[tag]
		if standing and world.alive(standing) then
			return advance(self, "did")
		end
		local first = self._sameAs[tag]
		if first then
			return advance(self, "skipped", "same unit as tag " .. first .. " (recorded twice)")
		end
		local uuid = world.resolve(unitId)
		if not uuid then
			if self._options.skipMissing == false then
				self._stopped = unitId .. " is not equipped"
				return { status = "stopped", index = self.index, reason = self._stopped }
			end
			self._dead[tag] = true
			return advance(self, "skipped", unitId .. " is not equipped")
		end
		if world.placeBlocked(uuid) then
			return wait(self, unitId .. " on cooldown or at its cap", true)
		end
		-- no wait for the coins: a place the coins do not cover yet is queued by the game ("Phantom") and lands by
		-- itself when they come, exactly like the player's own placement, so playback keeps the recorded timing
		local tries = self._placeTries[tag] or 0
		local triedAt = self._placeTriedAt[tag]
		if triedAt and world.elapsed() - triedAt < PLACE_RETRY_GAP then
			return wait(
				self,
				"placing " .. unitId .. " again (try " .. tries + 1 .. " of " .. PLACE_TRIES .. ")",
				false
			)
		end
		local model, why = tryPlace(self, uuid, step)
		if model then
			self._bound[tag] = model
			self._dead[tag] = nil
			self._placeTries[tag] = nil
			self._placeTriedAt[tag] = nil
			self.stats.placed += 1
			return advance(self, "did")
		end
		if why == "money" then
			return wait(self, "money", false)
		end
		tries += 1
		self._placeTries[tag] = tries
		self._placeTriedAt[tag] = world.elapsed()
		if tries < PLACE_TRIES then
			return wait(self, "place refused (" .. tostring(why) .. "), trying again", false)
		end
		self.stats.failedPlaces += 1
		self._dead[tag] = true
		return advance(
			self,
			"skipped",
			"could not place " .. unitId .. " after " .. tries .. " tries: " .. tostring(why)
		)
	end

	-- the model a tagged step acts on. a unit that is gone is placed again when replaceDead is on, by
	-- running its place step out of order once; otherwise the step is skipped
	local function boundModel(self: Impl, step: format.Step): (any, Event?)
		local tag = self._sameAs[step.tag :: number] or step.tag :: number
		if self._dead[tag] then
			return nil, advance(self, "skipped", "tag " .. tag .. " was never placed")
		end
		local model = self._bound[tag]
		if model and self._world.alive(model) then
			return model, nil
		end
		local retired = self._world.retired
		if model and retired and retired(model) then
			self._dead[tag] = true
			return nil, advance(self, "skipped", "tag " .. tag .. " was sold by the Run tab")
		end
		if self._options.replaceDead and self._placeOf[tag] then
			local placeStep = self.macro.steps[self._placeOf[tag]]
			local uuid = self._world.resolve(unitIdOf(self, placeStep))
			if uuid and self._world.placeBlocked(uuid) then
				return nil, wait(self, "re-placing tag " .. tag .. ": on cooldown", true)
			end
			if uuid then
				local short = moneyReady(self, self._world.placeCost(uuid))
				if short then
					return nil, wait(self, "re-placing tag " .. tag .. ": " .. short, false)
				end
				local replaced = tryPlace(self, uuid, placeStep)
				if replaced then
					self._bound[tag] = replaced
					self.stats.placed += 1
					return replaced, nil
				end
			end
		end
		return nil, advance(self, "skipped", "tag " .. tag .. " is gone")
	end

	-- how many steps ahead a place may be pulled forward while an upgrade saves up
	local LOOKAHEAD = 30

	-- while the current step saves up for an upgrade, a later place whose time has come goes out now (the game queues
	-- it if the coins are short): a placement never sits behind a pricey upgrade. true when one went out
	local function placeAhead(self: Impl): boolean
		local world = self._world
		local steps = self.macro.steps
		for index = self.index + 1, math.min(#steps, self.index + LOOKAHEAD) do
			local step = steps[index]
			local tag = step.tag
			if
				step.kind == "place"
				and tag
				and not self._early[index]
				and not self._sameAs[tag]
				and self._bound[tag] == nil
				and not self._dead[tag]
			then
				if triggerReady(self, step) == nil then
					local uuid = world.resolve(unitIdOf(self, step))
					if uuid and not world.placeBlocked(uuid) then
						local model = tryPlace(self, uuid, step)
						if model then
							self._bound[tag] = model
							self._early[index] = true
							self.stats.placed += 1
							return true
						end
					end
				end
			end
		end
		return false
	end

	local PLAY_FLAG: { [string]: string } = {
		skip = "playSkips",
		sell = "playSells",
		target = "playTargets",
	}

	function Player.step(self: Impl): Event
		if self._stopped then
			return { status = "stopped", index = self.index, reason = self._stopped }
		end
		local step = self.macro.steps[self.index]
		if not step then
			return { status = "done", index = self.index }
		end

		local flag = PLAY_FLAG[step.kind]
		if flag and (self._options :: any)[flag] == false then
			return advance(self, "skipped", step.kind .. " steps are off")
		end

		local notYet = triggerReady(self, step)
		if notYet then
			return wait(self, notYet, false)
		end

		local world = self._world
		local kind = step.kind
		if kind == "place" then
			return doPlace(self, step)
		elseif kind == "wait" then
			local wave = world.wave()
			if wave < (step.untilWave :: number) then
				return wait(self, "wave " .. wave .. " / " .. tostring(step.untilWave), false)
			end
			return advance(self, "did")
		elseif kind == "skip" then
			-- a skip belongs to the wave it was voted in: before it, wait (the money trigger can get here early); once that
			-- wave is over, voting would skip a later one
			local wave = world.wave()
			if step.wave and wave < step.wave then
				return wait(self, "wave " .. wave .. " / " .. tostring(step.wave), false)
			end
			if step.wave and wave > step.wave then
				return advance(self, "skipped", "wave " .. tostring(step.wave) .. " is over")
			end
			-- a vote sent before the game opens it does nothing
			if world.voteOpen and not world.voteOpen() then
				return wait(self, "skip vote not open yet", false)
			end
			-- press at the second the recording pressed (20 s left on the timer, say), not the moment the vote opens
			local at = tonumber(step.value)
			if at and world.voteCountdown then
				local left = world.voteCountdown()
				if left > at then
					return wait(self, string.format("skip at %ds left, timer at %ds", at, left), false)
				end
			end
			world.skip()
			-- a skip vote that lost changes nothing the macro depends on
			return advance(self, "did")
		end

		local model, settled = boundModel(self, step)
		if settled then
			return settled
		end
		-- a unit still queued for its coins cannot be upgraded, sold or targeted yet
		if world.queued and world.queued(model) then
			placeAhead(self)
			return wait(self, "waiting for the queued unit to land", false)
		end
		if kind == "autoability" then
			if world.autoAbility and world.autoAbility(model, step.ability :: string, step.value == true) then
				return advance(self, "did")
			end
			-- an ultimate an upgrade unlocks is not there until that upgrade lands
			return wait(self, "ultimate " .. tostring(step.ability) .. " not unlocked yet", true)
		end
		if kind == "stat" then
			if world.stat and world.stat(model, tostring(step.value)) then
				return advance(self, "did")
			end
			return wait(self, "Solo Gamer has no level point yet", true)
		end
		if kind == "wish" then
			if world.wish and world.wish(model, tonumber(step.value) or 1) then
				return advance(self, "did")
			end
			return wait(self, "the Dragon Radar has no wish yet", true)
		end
		if kind == "ability" then
			local choice = if type(step.value) == "string" then step.value else nil
			if world.ability and world.ability(model, step.ability :: string, choice) then
				return advance(self, "did")
			end
			return wait(self, "ultimate " .. tostring(step.ability) .. " not ready", true)
		end
		if kind == "autoupgrade" then
			if self._options.playAutoUpgrade == false then
				return advance(self, "skipped", "auto upgrade steps are off")
			end
			local path = tonumber(step.value) or 0
			if path == 0 and world.upgradeLevel then
				-- the game switches auto upgrade off by itself once a unit is maxed, and older recordings kept that as a
				-- step. a playback running behind would switch it off before the unit got there, so an off waits until
				-- the unit has every upgrade it had at this point of the recording; past the step timeout auto upgrade
				-- is simply left on (the game turns it off at the top anyway)
				local wanted = { 1, 1 }
				for at = 1, self.index - 1 do
					local earlier = self.macro.steps[at]
					if earlier.kind == "upgrade" and earlier.tag == step.tag then
						local p = if earlier.value == 2 then 2 else 1
						wanted[p] += 1
					end
				end
				for p = 1, 2 do
					local level = world.upgradeLevel(model, p)
					if level and level < wanted[p] then
						return wait(
							self,
							"auto upgrade still working (path " .. p .. " " .. level .. " / " .. wanted[p] .. ")",
							true
						)
					end
				end
			end
			world.autoUpgrade(model, path)
			return advance(self, "did")
		end
		if kind == "upgrade" then
			-- the game's auto upgrade, switched on by an earlier step, buys this one itself
			if step.auto and self._options.playAutoUpgrade ~= false then
				return advance(self, "did", "left to the game's auto upgrade")
			end
			local path = if step.value == 2 then 2 else 1
			local cost = world.upgradeCost(model, path)
			if cost == nil then
				return advance(self, "skipped", "path " .. path .. " already at its last upgrade")
			end
			local short = moneyReady(self, cost)
			if short then
				placeAhead(self)
				return wait(self, short, false)
			end
			local upgraded, why = world.upgrade(model, path)
			if upgraded then
				self.stats.upgraded += 1
				return advance(self, "did")
			end
			local reason = string.lower(tostring(why))
			-- a locked path stays locked for the rest of the run
			if string.find(reason, "locked", 1, true) then
				return advance(self, "skipped", "path " .. path .. " is locked")
			end
			-- the price was a guess and the coins fell short: that is a wait for coins, never a stuck step to skip
			if string.find(reason, "coin", 1, true) or string.find(reason, "money", 1, true) then
				placeAhead(self)
				return wait(self, "saving up for the upgrade", false)
			end
			return wait(self, "upgrade refused: " .. tostring(why), true)
		elseif kind == "sell" then
			world.sell(model)
			local tag = self._sameAs[step.tag :: number] or step.tag :: number
			self._bound[tag] = nil
			self._dead[tag] = true
			return advance(self, "did")
		elseif kind == "target" then
			world.target(model, step.value)
			return advance(self, "did")
		end
		return advance(self, "skipped", "unknown step")
	end

	return player
end

__bundleModules["games/animecrossover/macro/live"] = function()
	--!strict
	-- the macro player's World over the real game, and the recorder's eyes. checked live 2026-11-28 on w01s01:
	--   PlaceUnit answers (true, _, model); the model sits at workspace.Units.<folder>.<model> with Values.UnitID,
	--   Values.HMRPOrigin (the exact root position the place was sent with), Values.Targeting, Values.Sold and
	--   Values.UpgradeValues.Path1Upgrades / Path2Upgrades (next upgrade index, starts at 1)
	--
	-- recording watches those values instead of hooking anything: a new model of ours is a place, a path counter
	-- rising is an upgrade on that path, Targeting changing is a target step, Sold / removal is a sell. a queued
	-- "Phantom" unit (placed without the coins) is recorded when it turns real

	local sottoro = __bundleRequire("sottoro")
	local match = __bundleRequire("games/animecrossover/match")
	local player = __bundleRequire("games/animecrossover/macro/player")
	local recorder = __bundleRequire("games/animecrossover/macro/recorder")
	local world = __bundleRequire("games/animecrossover/world")

	local live = {}

	function live.world(currentMatch: match.Match): player.World
		return {
			money = world.money,
			wave = function(): number
				return world.wave()
			end,
			elapsed = function(): number
				return currentMatch:elapsed()
			end,
			waveElapsed = function(): number
				return currentMatch:waveElapsed()
			end,
			resolve = function(unitId: string): any?
				return world.slotFor(unitId)
			end,
			placeCost = function(slot: any): number?
				return world.placeCost(slot)
			end,
			placeBlocked = function(slot: any): boolean
				local fresh = world.slotFor(slot.unitId)
				-- Placements counts down as units go out: none left means the unit is at its cap
				return fresh ~= nil and fresh.cap > 0 and fresh.placements <= 0
			end,
			place = function(slot: any, pos: { number }): (any, string?)
				local fresh = world.slotFor(slot.unitId) or slot
				return world.place(fresh, Vector3.new(pos[1], pos[2], pos[3]))
			end,
			alive = function(model: any): boolean
				return world.alive(model)
			end,
			upgradeCost = function(model: any, path: number): number?
				return world.upgradeCost(model, path)
			end,
			upgrade = function(model: any, path: number): (boolean, string?)
				return world.upgrade(model, path)
			end,
			sell = function(model: any): boolean
				return world.sell(model)
			end,
			target = function(model: any, mode: any): boolean
				return type(mode) == "string" and world.setTarget(model, mode)
			end,
			ability = function(model: any, name: string, choice: string?): boolean
				for _, ultimate in world.ultimates(model) do
					if ultimate.name == name then
						if choice and not world.canAffordChoice(model, name, choice) then
							return false
						end
						return ultimate.ready and world.useUltimate(model, ultimate, choice)
					end
				end
				return false
			end,
			upgradeLevel = function(model: any, path: number): number
				return world.upgradeLevel(model, path)
			end,
			autoAbility = function(model: any, name: string, on: boolean): boolean
				for _, ultimate in world.ultimates(model) do
					if ultimate.name == name then
						if ultimate.auto == on then
							return true
						end
						return world.setAutoUltimate(model, ultimate, on)
					end
				end
				return false
			end,
			queued = function(model: any): boolean
				return world.isQueued(model)
			end,
			autoUpgrade = function(model: any, path: number): boolean
				return world.setGameAutoUpgrade(model, if path == 1 or path == 2 then path else nil)
			end,
			skip = function(): boolean
				return world.startNextWave()
			end,
			voteOpen = function(): boolean
				return world.voteOpen()
			end,
			voteCountdown = function(): number
				return world.voteCountdown()
			end,
			wish = function(model: any, choice: number): boolean
				return typeof(model) == "Instance" and world.makeWish(model, choice)
			end,
			stat = function(model: any, stat: string): boolean
				return typeof(model) == "Instance" and world.spendStatPoint(model, stat)
			end,
		}
	end

	type Watch = { stop: () -> () }

	local function vectorOf(value: any): { number }?
		if typeof(value) == "Vector3" then
			return { value.X, value.Y, value.Z }
		end
		return nil
	end

	-- watches our units and feeds the recorder. models already standing when it starts are left untagged
	local function watchRecord(rec: recorder.Recorder): Watch
		local connections: { RBXScriptConnection } = {}
		local perModel: { [Instance]: { RBXScriptConnection } } = {}
		local known: { [Instance]: boolean } = {}
		-- queued (Phantom) models already waiting to turn real
		local pending: { [Instance]: boolean } = {}
		local scanning = true

		local function drop(model: Instance)
			for _, connection in perModel[model] or {} do
				connection:Disconnect()
			end
			perModel[model] = nil
		end

		local function sold(model: Instance)
			if rec:tagOf(model) then
				rec:sell(model)
			end
			drop(model)
		end

		local function track(model: Instance)
			local values = model:FindFirstChild("Values")
			local unitId = world.unitValue(model, "UnitID")
			local pos = vectorOf(world.unitValue(model, "HMRPOrigin"))
			if not values or type(unitId) ~= "string" or not pos then
				return
			end
			local slot = world.slotFor(unitId)
			rec:place(unitId, model, pos, slot and world.placeCost(slot))

			local list: { RBXScriptConnection } = {}
			perModel[model] = list

			-- the game's auto upgrade (Values attribute AutoUpgradePath, set by SetAutoUpgrade): its switch is a step,
			-- and the upgrades the game makes while it is on are marked auto, so playback flips the same switch
			-- and leaves those upgrades to the game instead of chasing each one
			local autoPath = world.gameAutoUpgradePath(model)
			if autoPath then
				rec:autoUpgrade(model, autoPath)
			end
			table.insert(
				list,
				values:GetAttributeChangedSignal("AutoUpgradePath"):Connect(function()
					local path = world.gameAutoUpgradePath(model)
					if path ~= autoPath then
						local was = autoPath
						autoPath = path
						-- the game turns it off by itself on a maxed path: that is not the player's switch
						if path == nil and was and world.upgradeCost(model, was) == nil then
							return
						end
						rec:autoUpgrade(model, path or 0)
					end
				end)
			)

			local upgrades = values:FindFirstChild("UpgradeValues")
			for path = 1, 2 do
				local counter = upgrades and upgrades:FindFirstChild("Path" .. path .. "Upgrades")
				if counter and counter:IsA("ValueBase") then
					local last = tonumber((counter :: any).Value) or 1
					table.insert(
						list,
						(counter :: any).Changed:Connect(function(value: any)
							local now = tonumber(value) or last
							for _ = last + 1, now do
								rec:upgrade(model, path, nil, autoPath ~= nil)
							end
							last = now
						end)
					)
				end
			end
			local targeting = values:FindFirstChild("Targeting")
			if targeting and targeting:IsA("ValueBase") then
				table.insert(
					list,
					(targeting :: any).Changed:Connect(function(mode: any)
						if type(mode) == "string" then
							rec:target(model, mode)
						end
					end)
				)
			end
			local soldValue = values:FindFirstChild("Sold")
			if soldValue and soldValue:IsA("ValueBase") then
				table.insert(
					list,
					(soldValue :: any).Changed:Connect(function(value: any)
						if value == true then
							sold(model)
						end
					end)
				)
			end
			table.insert(
				list,
				model.AncestryChanged:Connect(function()
					if model.Parent == nil and perModel[model] then
						sold(model)
					end
				end)
			)
		end

		local function consider(model: Instance)
			if known[model] or not model:IsA("Model") or not model:FindFirstChild("Values") then
				return
			end
			if not world.isMine(model) then
				return
			end
			if model:GetAttribute("Phantom") == true then
				-- queued until affordable: recorded once the server makes it real
				if pending[model] then
					return
				end
				pending[model] = true
				local waiting: RBXScriptConnection
				waiting = model:GetAttributeChangedSignal("Phantom"):Connect(function()
					if model:GetAttribute("Phantom") ~= true then
						waiting:Disconnect()
						pending[model] = nil
						consider(model)
					end
				end)
				table.insert(connections, waiting)
				return
			end
			-- its unit id and spot replicate a moment after the model: the scan comes back for it until they have
			if
				type(world.unitValue(model, "UnitID")) ~= "string"
				or typeof(world.unitValue(model, "HMRPOrigin")) ~= "Vector3"
			then
				return
			end
			known[model] = true
			track(model)
		end

		-- what stands now is untagged; actions on it count as untracked
		for _, model in world.myUnits() do
			known[model] = true
		end

		local units = workspace:FindFirstChild("Units")
		if units then
			table.insert(
				connections,
				units.DescendantAdded:Connect(function(child: Instance)
					if child:IsA("Model") then
						-- Values and its children replicate a moment after the model
						task.delay(0.1, function()
							sottoro.await.when(function()
								return child:FindFirstChild("Values") ~= nil
									and world.unitValue(child, "HMRPOrigin") ~= nil
									and world.unitValue(child, "PlayerID") ~= nil
							end, 3)
							consider(child)
						end)
					end
				end)
			)
		end

		---@note: a queued (Phantom) placement was never recorded: the ghost is not ours yet when it appears, and turning
		---real adds nothing new under workspace.Units, so the DescendantAdded watch never saw it. a scan of our units
		---twice a second records any unit that is real and untracked, however the game made it
		task.spawn(function()
			while scanning do
				for _, model in world.myUnits() do
					if not known[model] then
						consider(model)
					end
				end
				task.wait(0.5)
			end
		end)

		return {
			stop = function()
				scanning = false
				for _, connection in connections do
					connection:Disconnect()
				end
				table.clear(connections)
				for model in perModel do
					drop(model)
				end
			end,
		}
	end

	-- reads what the game's placement code holds while a unit is being placed: the ghost model it moves with the mouse
	-- (its root is the position PlaceUnit is sent), the slot number and the unit id. found by shape, not by index, so
	-- a game update that reorders the upvalues does not break it
	local function placingState(fn: any): (Vector3?, string?, string?)
		local getUpvalues = (debug :: any).getupvalues or getupvalues
		if type(getUpvalues) ~= "function" then
			return nil, nil, nil
		end
		local ok, upvalues = pcall(getUpvalues, fn)
		if not ok or type(upvalues) ~= "table" then
			return nil, nil, nil
		end
		-- a unit id is any key of UnitInfo: base units are u + 6 digits (u011004), evolved ones ue + 5 (ue11004)
		local info = world.unitInfo()
		local pos: Vector3?, slot: string?, unitId: string? = nil, nil, nil
		for _, value in upvalues do
			if typeof(value) == "Instance" and value:IsA("Model") then
				local root = value:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					pos = root.Position
				end
			elseif type(value) == "number" and slot == nil then
				slot = tostring(value)
			elseif
				type(value) == "string"
				and (
					if type(info) == "table"
						then type(info[value]) == "table"
						else string.match(value, "^ue?%d+$") ~= nil
				)
			then
				unitId = value
			end
		end
		return pos, slot, unitId
	end

	-- records by wrapping the game's own unit functions, the way the Anime Adventures recorder wraps its endpoint:
	-- each action is kept the moment the player makes it, with what the game was sent. playback goes straight to the
	-- remotes (world.place / world.upgrade ...), so it is never recorded. the game's own auto upgrade runs on the
	-- server, so its upgrades are still read off the unit's counters. falls back to watching values when the game's
	-- module is not there
	function live.record(rec: recorder.Recorder): Watch
		local actions = world.unitActions()
		local patch = sottoro.patch
		if type(actions) ~= "table" or not patch then
			return watchRecord(rec)
		end
		local patches: { any } = {}
		local connections: { RBXScriptConnection } = {}
		-- models whose upgrade a hand call is making right now, so the counter watch does not count it twice
		local manual: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
		local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
		-- models a placement was already recorded for: two quick presses both see the same new unit appear, and it
		-- must be recorded once (a double press gave one Nami two tags, so playback placed one too many)
		local claimed: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

		local function swap(owner: any, key: string, make: (original: any) -> any)
			if type(owner) == "table" and type(rawget(owner, key)) == "function" then
				local ok, made = pcall(patch.field, owner, key, make)
				if ok then
					table.insert(patches, made)
				end
			end
		end

		-- the server's auto upgrade: its switch is recorded by the hook, its upgrades from the counters
		local function watchCounters(model: Instance)
			if watched[model] then
				return
			end
			watched[model] = true
			local values = model:FindFirstChild("Values")
			local upgrades = values and values:FindFirstChild("UpgradeValues")
			for path = 1, 2 do
				local counter = upgrades and upgrades:FindFirstChild("Path" .. path .. "Upgrades")
				if counter and counter:IsA("ValueBase") then
					local last = tonumber((counter :: any).Value) or 1
					table.insert(
						connections,
						(counter :: any).Changed:Connect(function(value: any)
							local now = tonumber(value) or last
							if not manual[model] and world.gameAutoUpgradePath(model) ~= nil then
								for _ = last + 1, now do
									rec:upgrade(model, path, nil, true)
								end
							end
							last = now
						end)
					)
				end
			end
		end

		-- placing: the global attempt_to_place_unit in the module's environment (UnitGameplayActions:1098)
		local env = getfenv and pcall(getfenv, actions.upgrade_unit) and getfenv(actions.upgrade_unit)
		if type(env) == "table" then
			swap(env, "attempt_to_place_unit", function(original: any)
				return function(...: any)
					local pos, slot, unitId = placingState(original)
					local before: { [Instance]: boolean } = {}
					for _, model in world.myUnitsAndQueued() do
						before[model] = true
					end
					local results = table.pack(original(...))
					if pos and unitId then
						task.spawn(function()
							local found: Instance? = nil
							sottoro.await.when(function()
								for _, model in world.myUnitsAndQueued() do
									if
										not before[model]
										and not claimed[model]
										and world.unitValue(model, "UnitID") == unitId
									then
										local origin = world.unitValue(model, "HMRPOrigin")
										if typeof(origin) ~= "Vector3" or (origin - (pos :: Vector3)).Magnitude < 2 then
											claimed[model] = true
											found = model
											return true
										end
									end
								end
								return false
							end, 3)
							if found then
								local placed = found :: Instance
								local at = pos :: Vector3
								local slotInfo = world.slotFor(unitId :: string)
								rec:place(
									unitId :: string,
									placed,
									{ at.X, at.Y, at.Z },
									slotInfo and world.placeCost(slotInfo),
									world.isQueued(placed)
								)
								watchCounters(placed)
							end
						end)
					end
					return table.unpack(results, 1, results.n)
				end
			end)
		end

		swap(actions, "upgrade_unit", function(original: any)
			return function(model: any, path: any, ...: any)
				local levels = {}
				if typeof(model) == "Instance" then
					manual[model] = true
					for p = 1, 2 do
						levels[p] = world.upgradeLevel(model, p)
					end
				end
				local cost = if typeof(model) == "Instance" and (path == 1 or path == 2)
					then world.upgradeCost(model, path)
					else nil
				local results = table.pack(original(model, path, ...))
				if typeof(model) == "Instance" then
					task.spawn(function()
						-- the counter replicates a moment after the answer
						sottoro.await.when(function()
							return world.upgradeLevel(model, 1) > levels[1] or world.upgradeLevel(model, 2) > levels[2]
						end, 1.5)
						for p = 1, 2 do
							for _ = levels[p] + 1, world.upgradeLevel(model, p) do
								rec:upgrade(model, p, cost, false)
							end
						end
						manual[model] = nil
					end)
				end
				return table.unpack(results, 1, results.n)
			end
		end)

		swap(actions, "sell_unit", function(original: any)
			return function(model: any, ...: any)
				local results = table.pack(original(model, ...))
				if typeof(model) == "Instance" then
					task.spawn(function()
						-- a confirm dialog sells later, through a second call; only a sale that happened counts
						if sottoro.await.when(function()
							return not world.alive(model)
						end, 1.5) then
							rec:sell(model)
						end
					end)
				end
				return table.unpack(results, 1, results.n)
			end
		end)

		swap(actions, "change_targeting", function(original: any)
			return function(model: any, ...: any)
				local before = typeof(model) == "Instance" and world.unitValue(model, "Targeting")
				local results = table.pack(original(model, ...))
				if typeof(model) == "Instance" then
					task.spawn(function()
						sottoro.await.when(function()
							return world.unitValue(model, "Targeting") ~= before
						end, 1.5)
						local mode = world.unitValue(model, "Targeting")
						if type(mode) == "string" and mode ~= before then
							rec:target(model, mode)
						end
					end)
				end
				return table.unpack(results, 1, results.n)
			end
		end)

		swap(actions, "set_auto_upgrade", function(original: any)
			return function(model: any, path: any, ...: any)
				local results = table.pack(original(model, path, ...))
				if typeof(model) == "Instance" then
					rec:autoUpgrade(model, if path == 1 or path == 2 then path else 0)
					watchCounters(model)
				end
				return table.unpack(results, 1, results.n)
			end
		end)

		-- the unit panel's auto ultimate button (UnitGameplayActions:1288 auto_use_ultimate(model, ultimateObject)) flips
		-- AutoUlt.<UserId>; what it ended up as is read back a moment later
		swap(actions, "auto_use_ultimate", function(original: any)
			return function(model: any, ultimate: any, ...: any)
				local results = table.pack(original(model, ultimate, ...))
				if typeof(model) == "Instance" and typeof(ultimate) == "Instance" then
					task.spawn(function()
						local folder = ultimate:FindFirstChild("AutoUlt")
						local mine = folder and folder:FindFirstChild(tostring(world.localPlayer().UserId))
						local before = mine and (mine :: any).Value
						sottoro.await.when(function()
							return mine ~= nil and (mine :: any).Value ~= before
						end, 1.5)
						local on = if mine then (mine :: any).Value == true else before ~= true
						rec:autoAbility(model, ultimate.Name, on)
					end)
				end
				return table.unpack(results, 1, results.n)
			end
		end)

		swap(actions, "use_ultimate", function(original: any)
			return function(model: any, ultimate: any, ...: any)
				-- a press the game refuses (on cooldown, blocked, not enough mana) is not a step: playback would cast it
				-- when the recording never did
				local usable = false
				if typeof(model) == "Instance" and typeof(ultimate) == "Instance" then
					local choice = select(1, ...)
					for _, info in world.ultimates(model) do
						if info.name == ultimate.Name then
							usable = info.ready
								and not model:GetAttribute("UltimatesBlocked")
								and (type(choice) ~= "string" or world.canAffordChoice(model, info.name, choice))
						end
					end
				end
				local results = table.pack(original(model, ultimate, ...))
				if usable then
					-- a menu ultimate (Elf Mage Spellbook) sends the spell picked: "SuperBigBeam", "ChangeElement:<element>"
					local choice = select(1, ...)
					rec:ability(model, ultimate.Name, if type(choice) == "string" then choice else nil)
				end
				return table.unpack(results, 1, results.n)
			end
		end)

		-- wave skips voted by hand, Dragon Radar wishes and Solo Gamer stat points
		local stopSkips = world.onHandPresses({
			skip = function(countdown: number)
				rec:skip(countdown)
			end,
			wish = function(model: Instance, choice: number)
				rec:wish(model, choice)
			end,
			stat = function(model: Instance, stat: string)
				rec:stat(model, stat)
			end,
		})

		if #patches == 0 then
			local watch = watchRecord(rec)
			return {
				stop = function()
					if stopSkips then
						stopSkips()
					end
					watch.stop()
				end,
			}
		end

		return {
			stop = function()
				if stopSkips then
					stopSkips()
				end
				for index = #patches, 1, -1 do
					pcall(patches[index].destroy, patches[index])
				end
				table.clear(patches)
				for _, connection in connections do
					connection:Disconnect()
				end
				table.clear(connections)
			end,
		}
	end

	return live
end

__bundleModules["games/animecrossover/macro/library"] = function()
	--!strict
	-- the macros on disk and which one plays where. one json file per macro under <folder>/macros, so a
	-- user can drop a file a friend sent straight into the folder; a bindings file maps a stage (level id)
	-- or a mode to the macro that plays there
	--
	-- the lookup order when a run starts: the exact level, then the run's mode, then the default. that is
	-- what makes "stage macros" work without the user picking a macro before every run

	local format = __bundleRequire("games/animecrossover/macro/format")

	local library = {}

	type Files = {
		read: (path: string) -> string?,
		write: (path: string, contents: string) -> boolean,
		exists: (path: string) -> boolean,
		delete: (path: string) -> boolean,
		list: (folder: string) -> { string },
	}

	type Bindings = {
		-- level id -> macro name
		levels: { [string]: string },
		-- mode name (story, raid, portal, infinite, challenge, dungeon, contract, event) -> macro name
		modes: { [string]: string },
		default: string?,
	}

	type Library = {
		folder: string,
		names: (self: Library) -> { string },
		load: (self: Library, name: string) -> (format.Macro?, string?),
		save: (self: Library, macro: format.Macro) -> (boolean, string?),
		delete: (self: Library, name: string) -> boolean,
		rename: (self: Library, from: string, to: string) -> (boolean, string?),
		exists: (self: Library, name: string) -> boolean,
		import: (self: Library, text: string, name: string?) -> (format.Macro?, string?),
		export: (self: Library, name: string) -> (string?, string?),
		bindings: (self: Library) -> Bindings,
		bind: (self: Library, kind: "level" | "mode" | "default", key: string?, macroName: string?) -> (),
		pick: (self: Library, levelId: string?, mode: string?) -> (string?, string?),
	}

	type Fields = {
		folder: string,
		_files: Files,
		_json: format.Json,
		_bindings: Bindings?,
	}

	local Library = {}
	Library.__index = Library

	type Impl = typeof(setmetatable({} :: Fields, Library))

	local MAX_NAME = 60

	-- a macro name becomes a file name: anything outside a plain set is replaced, and it is trimmed
	function library.cleanName(name: string): string
		local cleaned = string.gsub(name, "[^%w%s%-_%.%(%)]", "_")
		cleaned = string.gsub(cleaned, "^%s+", "")
		cleaned = string.gsub(cleaned, "%s+$", "")
		cleaned = string.gsub(cleaned, "^%.+", "_")
		if #cleaned > MAX_NAME then
			cleaned = string.sub(cleaned, 1, MAX_NAME)
		end
		return cleaned
	end

	function library.new(folder: string, files: Files, json: format.Json): Library
		local self: Fields = { folder = folder, _files = files, _json = json }
		return (setmetatable(self, Library) :: any) :: Library
	end

	local function macroPath(self: Impl, name: string): string
		return self.folder .. "/macros/" .. library.cleanName(name) .. ".json"
	end

	local function bindingsPath(self: Impl): string
		return self.folder .. "/bindings.json"
	end

	function Library.names(self: Impl): { string }
		local out = {}
		for _, path in self._files.list(self.folder .. "/macros") do
			local name = string.match(path, "([^/\\]+)%.json$")
			if name then
				table.insert(out, name)
			end
		end
		table.sort(out, function(a, b)
			return string.lower(a) < string.lower(b)
		end)
		return out
	end

	function Library.exists(self: Impl, name: string): boolean
		return self._files.exists(macroPath(self, name))
	end

	function Library.load(self: Impl, name: string): (format.Macro?, string?)
		local text = self._files.read(macroPath(self, name))
		if not text then
			return nil, "no macro called " .. name
		end
		local macro, problem = format.decode(text, self._json)
		if not macro then
			return nil, name .. ": " .. tostring(problem)
		end
		-- the file name wins over the name inside, so a renamed file loads under its new name
		macro.name = name
		return macro, nil
	end

	function Library.save(self: Impl, macro: format.Macro): (boolean, string?)
		local name = library.cleanName(macro.name)
		if name == "" then
			return false, "the macro needs a name"
		end
		macro.name = name
		local problem = format.validate(macro)
		if problem then
			return false, problem
		end
		if not self._files.write(macroPath(self, name), format.encode(macro, self._json)) then
			return false, "the executor refused to write the file"
		end
		return true, nil
	end

	-- bindings that pointed at a deleted macro are dropped with it
	local function forget(self: Impl, name: string)
		local bindings = self:bindings()
		for key, value in bindings.levels do
			if value == name then
				bindings.levels[key] = nil
			end
		end
		for key, value in bindings.modes do
			if value == name then
				bindings.modes[key] = nil
			end
		end
		if bindings.default == name then
			bindings.default = nil
		end
	end

	local function saveBindings(self: Impl)
		self._files.write(bindingsPath(self), self._json.encode(self:bindings()))
	end

	function Library.delete(self: Impl, name: string): boolean
		local ok = self._files.delete(macroPath(self, name))
		if ok then
			forget(self, name)
			saveBindings(self)
		end
		return ok
	end

	function Library.rename(self: Impl, from: string, to: string): (boolean, string?)
		local macro, problem = self:load(from)
		if not macro then
			return false, problem
		end
		local target = library.cleanName(to)
		if target == "" then
			return false, "the macro needs a name"
		end
		if self:exists(target) then
			return false, target .. " already exists"
		end
		macro.name = target
		local ok, why = self:save(macro)
		if not ok then
			return false, why
		end
		self._files.delete(macroPath(self, from))
		local bindings = self:bindings()
		for key, value in bindings.levels do
			if value == from then
				bindings.levels[key] = target
			end
		end
		for key, value in bindings.modes do
			if value == from then
				bindings.modes[key] = target
			end
		end
		if bindings.default == from then
			bindings.default = target
		end
		saveBindings(self)
		return true, nil
	end

	-- an import never overwrites: a clash gets " (2)", " (3)" ...
	local function freeName(self: Impl, wanted: string): string
		local base = library.cleanName(wanted)
		if base == "" then
			base = "imported"
		end
		if not self:exists(base) then
			return base
		end
		local n = 2
		while self:exists(base .. " (" .. n .. ")") do
			n += 1
		end
		return base .. " (" .. n .. ")"
	end

	function Library.import(self: Impl, text: string, name: string?): (format.Macro?, string?)
		local macro, problem = format.decode(text, self._json)
		if not macro then
			return nil, problem
		end
		macro.name = freeName(self, if name and name ~= "" then name else macro.name)
		local ok, why = self:save(macro)
		if not ok then
			return nil, why
		end
		return macro, nil
	end

	function Library.export(self: Impl, name: string): (string?, string?)
		local macro, problem = self:load(name)
		if not macro then
			return nil, problem
		end
		return format.encode(macro, self._json), nil
	end

	function Library.bindings(self: Impl): Bindings
		if self._bindings then
			return self._bindings
		end
		local loaded: Bindings = { levels = {}, modes = {} }
		local text = self._files.read(bindingsPath(self))
		if text then
			local ok, value = pcall(self._json.decode, text)
			if ok and type(value) == "table" then
				if type(value.levels) == "table" then
					loaded.levels = value.levels
				end
				if type(value.modes) == "table" then
					loaded.modes = value.modes
				end
				if type(value.default) == "string" then
					loaded.default = value.default
				end
			end
		end
		self._bindings = loaded
		return loaded
	end

	-- macroName nil clears the binding
	function Library.bind(self: Impl, kind: "level" | "mode" | "default", key: string?, macroName: string?)
		local bindings = self:bindings()
		if kind == "default" then
			bindings.default = macroName
		elseif kind == "level" and key then
			(bindings.levels :: any)[key] = macroName
		elseif kind == "mode" and key then
			(bindings.modes :: any)[key] = macroName
		end
		saveBindings(self)
	end

	-- the macro for this run and why it was chosen. a binding to a macro that no longer exists is passed
	-- over, so a deleted file falls through to the next rule instead of failing the run
	function Library.pick(self: Impl, levelId: string?, mode: string?): (string?, string?)
		local bindings = self:bindings()
		local byLevel = if levelId then bindings.levels[levelId] else nil
		if byLevel and self:exists(byLevel) then
			return byLevel, "stage " .. tostring(levelId)
		end
		local byMode = if mode then bindings.modes[mode] else nil
		if byMode and self:exists(byMode) then
			return byMode, "mode " .. tostring(mode)
		end
		local default = bindings.default
		if default and self:exists(default) then
			return default, "default"
		end
		return nil, nil
	end

	return library
end

__bundleModules["games/animecrossover/lobby/joiner"] = function()
	--!strict
	-- the Join tab: auto join from the lobby. story (progression or a picked stage, infinite stages included), raids,
	-- elemental caverns, the challenge rift, daily / weekly challenges, the chaos boss and the infinity leaderboard
	--
	-- room modes are the game's room flow sped up: the character is put on a free room's HitBox instead of walking
	-- there, then the room's pick and start buttons are sent. story is verified live 2026-11-28 on w01s01 Normal; every
	-- other mode is mapped from the client but NOT live tested (the test account was under their level gates)

	local sottoro = __bundleRequire("sottoro")
	local rules = __bundleRequire("games/animecrossover/rules")
	local world = __bundleRequire("games/animecrossover/world")
	local debugLog = __bundleRequire("games/animecrossover/debug")

	local await = sottoro.await

	local joiner = {}

	type Deps = {
		jobs: any,
		notify: (title: string, text: string) -> (),
		ready: (fn: () -> ()) -> (),
		-- true while another lobby feature (auto summon) needs the lobby; joining waits
		busy: (() -> boolean)?,
	}

	local JOB = "animecrossover/lobby/join"

	-- seconds before a join fires (time to switch it off), between attempts, and per step of the room flow
	local JOIN_DELAY = 5
	local RETRY = 8
	local ROOM_WAIT = 4
	local TELEPORT_WAIT = 25

	-- every difficulty any mode has, in order (story: Normal..Nightmare, raids: ..Hell, caverns: Normal/Hard/Nightmare)
	local DIFFICULTIES = { "Normal", "Hard", "Extreme", "Nightmare", "Hell" }

	-- an entry of the Join list and the mode it starts
	type Target = {
		mode: string,
		stage: world.Stage?,
		raid: string?,
		element: string?,
	}

	-- the level each mode needs (PlayerLevelRequirements), checked before trying
	local GATE: { [string]: string } = {
		Raid = "Raid",
		["Elemental Caverns"] = "ElementalCaverns",
		["Challenge Rift"] = "ChallengeRift",
		["Daily Challenge"] = "DailyChallenge",
		["Weekly Challenge"] = "DailyChallenge",
	}

	function joiner.build(boxes: { join: any, status: any }, deps: Deps): { destroy: () -> () }
		local join, status = boxes.join, boxes.status
		local inLobby = world.isLobby()

		-- one Join list: story progression, then every target the game has. its entry says the mode
		local stages = if inLobby then world.storyStages() else {}
		local labels: { string } = { "Story progression" }
		local targets: { [string]: Target } = { ["Story progression"] = { mode = "Story progression" } }
		for _, stage in stages do
			local label = string.format(
				"%s %s: %s",
				stage.worldName,
				if stage.infinite then "Infinite" else tostring(stage.number),
				stage.name
			)
			table.insert(labels, label)
			targets[label] = { mode = "Story stage", stage = stage }
		end
		for _, raid in if inLobby then world.raids() else {} do
			local label = "Raid: " .. raid.name
			table.insert(labels, label)
			targets[label] = { mode = "Raid", raid = raid.id }
		end
		for _, element in if inLobby then world.cavernElements() else {} do
			local label = "Elemental Cavern: " .. element
			table.insert(labels, label)
			targets[label] = { mode = "Elemental Caverns", element = element }
		end
		for _, mode in { "Challenge Rift", "Daily Challenge", "Weekly Challenge", "Chaos Boss", "Infinity Leaderboard" } do
			table.insert(labels, mode)
			targets[mode] = { mode = mode }
		end
		local difficulties = world.difficulties()

		join:toggle("enabled", {
			Text = "Auto join",
			Default = false,
			Tooltip = "Joins from the lobby a few seconds after it loads. Turn it off to stay in the lobby",
		})
		join:dropdown("target", {
			Text = "Join",
			Values = labels,
			Default = "Story progression",
			Tooltip = "Story progression plays the first stage you have not cleared, Normal everywhere first",
		})
		join:dropdown("difficulty", {
			Text = "Difficulty",
			Values = DIFFICULTIES,
			Default = "Normal",
			Tooltip = "Story progression: the highest to clear. Other modes: the one to play, or the nearest they have",
		})
		local statusLabel = status:label(if inLobby then "Idle" else "In a match", true)
		do
			-- every status line also goes to the debug log
			local inner = statusLabel
			statusLabel = {
				SetText = function(_self: any, text: string)
					debugLog.log("join", text)
					inner:SetText(text)
				end,
			} :: any
		end

		-- the difficulty a mode plays: the pick when the mode has it, else the hardest it has below the pick
		local function difficultyFor(available: { string }): string
			local wanted = join.options.difficulty.Value or "Normal"
			if table.find(available, wanted) then
				return wanted
			end
			local rank = table.find(DIFFICULTIES, wanted) or 1
			local best = available[1] or "Normal"
			for _, name in available do
				local at = table.find(DIFFICULTIES, name)
				if at and at <= rank then
					best = name
				end
			end
			return best
		end

		local function off(): boolean
			return not join.toggles.enabled.Value or not world.isLobby()
		end

		-- after a start, the teleport takes this script with it: still here after the wait means it did not go
		local function waitForTeleport(): boolean
			await.seconds(TELEPORT_WAIT, { abort = off })
			return off()
		end

		-- the room flow for every room mode: stand on a free room, send the pick, wait for the room to show it, start
		local function roomJoin(
			hubName: string,
			folderName: string,
			pick: () -> (),
			picked: (room: Instance) -> boolean,
			what: string
		): (boolean, string?)
			if world.chamber() == nil then
				local room = world.freeRoom(hubName, folderName)
				if not room then
					return false, "no free room"
				end
				world.enterRoom(room)
				local entered = await.when(function()
					if world.chamber() ~= nil then
						return true
					end
					-- the touch is read by the server's physics: stand on it again until it counts
					world.enterRoom(room)
					return false
				end, ROOM_WAIT, { abort = off })
				if not entered then
					return false, "the room did not take you"
				end
			end
			local room = world.chamber() :: Instance
			pick()
			local ok = await.when(function()
				return picked(room)
			end, ROOM_WAIT, { abort = off })
			if not ok then
				world.exitRoom()
				return false, what .. " was not accepted (locked?)"
			end
			statusLabel:SetText("Starting " .. what)
			world.startTeleport()
			if waitForTeleport() then
				return true, nil
			end
			world.exitRoom()
			return false, "the teleport did not start"
		end

		local function statusIs(code: number): (room: Instance) -> boolean
			return function(room: Instance): boolean
				return (world.roomStatus(room)) == code
			end
		end

		local function joinStory(stage: world.Stage, difficulty: string): (boolean, string?)
			return roomJoin("TeleportRoomStory", "Story", function()
				world.selectStage(stage, difficulty)
			end, function(room: Instance): boolean
				local code, stageId = world.roomStatus(room)
				return code == 2 and stageId == stage.id
			end, stage.name .. " (" .. stage.id .. ") on " .. difficulty)
		end

		local function chooseStory(target: Target): (world.Stage?, string?, string?)
			if target.stage then
				return target.stage, difficultyFor(difficulties), nil
			end
			local cleared = world.storyCleared()
			if not cleared then
				return nil, nil, "could not read your clears"
			end
			local upTo = difficultyFor(difficulties)
			local picked, difficulty = rules.nextStory(stages :: any, cleared, difficulties, upTo)
			if not picked then
				return nil, nil, "every stage is cleared up to " .. upTo
			end
			return picked :: any, difficulty, nil
		end

		-- one attempt at the picked mode; false and why when it did not go
		local function attempt(target: Target): (boolean, string?)
			local mode = target.mode
			local gate = GATE[mode]
			local need = gate and world.LEVEL_GATES[gate]
			local level = world.playerLevel()
			if need and level > 0 and level < need then
				return false, mode .. " needs level " .. need .. " (you are " .. level .. ")"
			end

			if mode == "Story progression" or mode == "Story stage" then
				local stage, difficulty, why = chooseStory(target)
				if not stage then
					return false, why
				end
				statusLabel:SetText("Joining " .. stage.name .. " (" .. stage.id .. ") on " .. tostring(difficulty))
				return joinStory(stage, difficulty :: string)
			elseif mode == "Raid" then
				local raidId = target.raid :: string
				if not world.raidOpen() then
					return false, "raids are closed right now"
				end
				local difficulty = difficultyFor(world.raidDifficulties())
				statusLabel:SetText("Joining raid " .. raidId .. " on " .. difficulty)
				return roomJoin("TeleportRoomRaid", "Raid", function()
					world.selectRaid(raidId, difficulty)
				end, statusIs(2), "raid " .. raidId .. " on " .. difficulty)
			elseif mode == "Elemental Caverns" then
				local element = target.element :: string
				local difficulty = difficultyFor(world.cavernDifficulties())
				statusLabel:SetText("Joining the " .. element .. " cavern on " .. difficulty)
				return roomJoin("TeleportRoomEleCaverns", "EleCaverns", function()
					world.selectCavern(element, difficulty)
				end, statusIs(2), element .. " cavern on " .. difficulty)
			elseif mode == "Challenge Rift" then
				local state = world.riftState()
				local reached = tonumber(state and state.ReachedFloor) or 1
				local floor = reached
				statusLabel:SetText("Entering rift floor " .. floor)
				world.enterRift(floor)
				if waitForTeleport() then
					return true, nil
				end
				return false, "the rift did not start"
			elseif mode == "Daily Challenge" or mode == "Weekly Challenge" then
				local which = if mode == "Daily Challenge" then "Daily" else "Weekly"
				statusLabel:SetText("Starting the " .. string.lower(which) .. " challenge")
				world.challengeParty("Create", which)
				await.seconds(1.5, { abort = off })
				world.challengeParty("Start")
				if waitForTeleport() then
					return true, nil
				end
				world.challengeParty("Leave")
				return false, "the challenge did not start (cleared today?)"
			elseif mode == "Chaos Boss" then
				statusLabel:SetText("Starting the chaos boss")
				world.startChaosBoss()
				if waitForTeleport() then
					return true, nil
				end
				return false, "the chaos boss did not start"
			elseif mode == "Infinity Leaderboard" then
				statusLabel:SetText("Starting the infinity leaderboard (solo)")
				world.startInfinityBoard()
				if waitForTeleport() then
					return true, nil
				end
				return false, "the leaderboard run did not start"
			end
			return false, "unknown mode " .. tostring(mode)
		end

		local function run()
			if off() then
				statusLabel:SetText(if world.isLobby() then "Idle" else "In a match")
				return
			end
			deps.jobs:run(JOB, function()
				await.when(function()
					return world.root() ~= nil
				end, 60, { abort = off })
				for left = JOIN_DELAY, 1, -1 do
					statusLabel:SetText("Joining in " .. left .. " s")
					if not await.seconds(1, { abort = off }) then
						statusLabel:SetText("Idle")
						return
					end
				end
				while not off() do
					if deps.busy and deps.busy() then
						statusLabel:SetText("Waiting for auto summon to finish")
						await.seconds(2, { abort = off })
					else
						local target = targets[join.options.target.Value or ""] or targets["Story progression"]
						local ok, problem = attempt(target)
						if not ok then
							statusLabel:SetText("Retrying: " .. tostring(problem))
							await.seconds(RETRY, { abort = off })
						end
					end
				end
			end)
		end

		join.toggles.enabled:OnChanged(function()
			if join.toggles.enabled.Value then
				run()
			else
				deps.jobs:cancel(JOB)
				statusLabel:SetText("Idle")
			end
		end)
		deps.ready(run)

		return {
			destroy = function()
				deps.jobs:cancel(JOB)
			end,
		}
	end

	return joiner
end

__bundleModules["games/animecrossover/run/automation"] = function()
	--!strict
	-- the Run tab: start the match, skip waves, and what to do when a run ends. StartNextWave:FireServer() both
	-- readies wave 1 and votes to skip, exactly as the game's own Auto Start / Auto Skip settings send it
	-- (StartNextWaveContext); the end choice is PostEndGameClient's "nextLevel" / "replay" / "backToLobby".
	-- checked live 2026-11-28 on w01s01: start moved wave 0 -> 1, replay reset the match in place
	--
	-- everything runs from one tick loop with timestamps, not from jobs: job threads spawned here stopped waking up
	-- from task.wait after a surrender/replay (all three sat "suspended" with an empty traceback, live 2026-12-04), so
	-- the end vote, auto start and skips silently stopped after the first restart

	local match = __bundleRequire("games/animecrossover/match")
	local rules = __bundleRequire("games/animecrossover/rules")
	local world = __bundleRequire("games/animecrossover/world")
	local debugLog = __bundleRequire("games/animecrossover/debug")

	local automation = {}

	type Deps = {
		jobs: any,
		notify: (title: string, text: string) -> (),
		ready: (fn: () -> ()) -> (),
		match: match.Match?,
		-- true when the run should end in the lobby whatever the end action says (a wanted unit on the banner)
		wantsLobby: (() -> boolean)?,
	}

	-- seconds between surrender votes while a restart has not ended the run
	local RESTART_RETRY = 8
	-- seconds between end votes, so a vote the server ignored is sent again
	local END_RETRY = 6
	local TICK = 0.5
	-- fixed timings that used to be sliders: a few seconds to place before wave 1, a second before a skip vote, and a
	-- moment on the results screen before the end vote
	local START_DELAY = 2
	local SKIP_DELAY = 1
	local END_DELAY = 2
	-- seconds a start or skip vote waits for the wave to move before it is sent again
	local VOTE_RETRY = 6
	local OFF = "Do nothing"

	function automation.build(boxes: { start: any }, deps: Deps): { destroy: () -> () }
		local start = boxes.start
		local finish = start
		local currentMatch = deps.match

		start:toggle("autoStart", { Text = "Auto start", Default = false, Tooltip = "Readies wave 1 by itself" })
		start:toggle("skip", { Text = "Auto skip waves", Default = false })
		start:dropdown("endAction", {
			Text = "When a run ends",
			Values = { OFF, table.unpack(rules.END_ACTIONS) },
			Default = OFF,
			Tooltip = "Next stage replays a stage you lost. The lobby lets Auto join pick the next one",
		})
		start:toggle("autoRestart", {
			Text = "Auto restart",
			Default = false,
			Tooltip = "Surrenders at the wave below and replays the stage from wave 1",
		})
		start:slider("restartWave", {
			Text = "Restart at wave",
			Default = 10,
			Min = 1,
			Max = 100,
			Rounding = 0,
			Tooltip = "Restarts as soon as this wave starts. Needs the other players to vote yes in a party",
		})
		local finishLabel = finish:label("", true)

		local connections: { () -> () } = {}
		local ticking: thread? = nil
		-- the run id a restart surrender was sent for, so its end replays whatever the end action says
		local restartRun: number? = nil
		-- when the last restart surrender went out, so a vote the server ignored is sent again
		local lastSurrender = -math.huge
		-- the end vote waiting to go out: sent from the tick until the run resets or the teleport takes us
		local pendingEnd: { choice: string, runId: number, nextAt: number, forLobby: boolean, restarting: boolean }? =
			nil
		-- the run and wave a start or skip vote is being timed for, and when it goes out next
		local voteKey: string? = nil
		local voteAt = 0

		local function runEnd(result: match.Result)
			local matchNow = currentMatch
			if not matchNow then
				return
			end
			local forLobby = deps.wantsLobby ~= nil and deps.wantsLobby()
			local restarting = restartRun ~= nil and restartRun == matchNow:runId()
			local action = start.options.endAction.Value
			local acting = type(action) == "string" and action ~= OFF
			if not acting and not forLobby and not restarting then
				return
			end
			local choice = if forLobby
				then "backToLobby"
				elseif restarting then "replay"
				else rules.endChoice({
					action = action :: string,
					won = result.won,
					hasNext = result.hasNext,
				})
			if not choice then
				return
			end
			debugLog.log("run", (if result.won then "won" else "lost") .. ", sending " .. tostring(choice))
			finishLabel:SetText(
				(if restarting and not forLobby then "Restarting" else if result.won then "Won" else "Lost")
					.. ", sending "
					.. choice
					.. (if forLobby then " (a wanted unit is on the banner)" else "")
			)
			pendingEnd = {
				choice = choice,
				runId = matchNow:runId(),
				nextAt = os.clock() + END_DELAY,
				forLobby = forLobby,
				restarting = restarting,
			}
		end

		local function tickEnd(matchNow: match.Match, now: number)
			local pending = pendingEnd
			if not pending then
				return
			end
			local wanted = start.options.endAction.Value ~= OFF or pending.forLobby or pending.restarting
			if not wanted or matchNow:runId() ~= pending.runId then
				pendingEnd = nil
				return
			end
			if now >= pending.nextAt then
				pending.nextAt = now + END_RETRY
				world.endVote(pending.choice)
			end
		end

		local function tickRestart(matchNow: match.Match, wave: number, now: number)
			local restartAt = tonumber(start.options.restartWave.Value) or 0
			if
				not start.toggles.autoRestart.Value
				or restartAt < 1
				or wave < restartAt
				or matchNow:result() ~= nil
				or now - lastSurrender < RESTART_RETRY
			then
				return
			end
			local runId = matchNow:runId()
			if restartRun ~= runId then
				restartRun = runId
				debugLog.log("run", "wave " .. wave .. " reached, surrendering to restart")
			end
			lastSurrender = now
			finishLabel:SetText("Wave " .. wave .. ", restarting")
			world.surrender()
		end

		-- one StartNextWave vote per run start (wave 0) and per wave (skip), sent after a short delay and again every
		-- VOTE_RETRY seconds while the wave has not moved
		local function tickVote(matchNow: match.Match, wave: number, now: number)
			local wanted = if wave == 0
				then start.toggles.autoStart.Value
				else start.toggles.skip.Value and matchNow:result() == nil
			if not wanted or not world.voteOpen() then
				voteKey = nil
				return
			end
			local key = matchNow:runId() .. ":" .. wave
			if voteKey ~= key then
				voteKey = key
				voteAt = now + (if wave == 0 then START_DELAY else SKIP_DELAY)
				return
			end
			if now >= voteAt then
				voteAt = now + VOTE_RETRY
				world.startNextWave()
			end
		end

		local function tick()
			local matchNow = currentMatch
			if not matchNow then
				return
			end
			local now = os.clock()
			local wave = world.wave()
			tickEnd(matchNow, now)
			tickRestart(matchNow, wave, now)
			tickVote(matchNow, wave, now)
		end

		if currentMatch then
			table.insert(connections, currentMatch:onEnd(runEnd))
			ticking = task.spawn(function()
				while true do
					pcall(tick)
					task.wait(TICK)
				end
			end)
		else
			finishLabel:SetText("Works inside a match")
		end

		return {
			destroy = function()
				for _, disconnect in connections do
					disconnect()
				end
				if ticking and coroutine.status(ticking) ~= "dead" then
					pcall(task.cancel, ticking)
				end
				pendingEnd = nil
			end,
		}
	end

	return automation
end

__bundleModules["games/animecrossover/autoplay/engine"] = function()
	--!strict
	-- the Autoplay tab (trimmed 2026-11-28: one point, spread and distance for every slot; spots that worked are always
	-- reused, the most path in range always picked, placing always comes before upgrading): places the units in your hotbar around the enemy path and upgrades them, with no macro. each
	-- hotbar slot has its own settings: how many, from which wave, where along the path (0% spawn .. 100% base), how
	-- far off the path, priority, which upgrade path and how far. adapted from the Anime Adventures autoplay engine
	--
	-- where: one placement point for every slot (0% spawn .. 100% base) with a spread either side of it along the path,
	-- or each slot's own point; the same % is laid on every enemy path and units go to the path with the fewest of
	-- yours. a preview draws the point, the spread and the next spot in the world (parts with CanQuery off, so the
	-- ground raycasts never hit them)
	--
	-- a spot is found by raycasting down onto ground the unit may stand on (PlaceGround / PlaceAir), outside the map's
	-- no-place boxes, off the road and clear of other units, then sent with the game's own place call. spots that worked
	-- are remembered per stage and slot and tried first next run. it stands down while a macro plays this run.
	-- written 2026-11-28 from the game's placement code; NOT soak tested yet

	local sottoro = __bundleRequire("sottoro")
	local match = __bundleRequire("games/animecrossover/match")
	local plan = __bundleRequire("games/animecrossover/autoplay/plan")
	local world = __bundleRequire("games/animecrossover/world")
	local debugLog = __bundleRequire("games/animecrossover/debug")

	local services = sottoro.services

	local engine = {}

	-- one hotbar slot's autoplay settings
	type SlotSettings = { on: boolean, count: number, priority: number, path: string, upgradeCap: number }

	type Deps = {
		ui: any,
		jobs: any,
		notify: (title: string, text: string) -> (),
		match: match.Match?,
		folder: string,
		macroPlaying: () -> boolean,
	}

	local SLOTS = { "1", "2", "3", "4", "5", "6", "7" }
	local UPGRADE_PATHS = { "Top, then bottom", "Bottom, then top", "Top", "Bottom" }
	local TICK = 0.4
	-- studs between samples of the path, how far the spot search reaches around the anchor and its ring step
	local SAMPLE_STEP = 1
	local SEARCH_REACH = 24
	local SEARCH_STEP = 1.5
	-- studs a spot keeps from other units, and from the road's centre line
	local SPACING = 2.2
	local ROAD_CLEARANCE = 2
	local COVERAGE_TRIES = 40
	-- studs searched around each anchor inside a spread, and the smallest gap between anchors (path fraction)
	local ANCHOR_REACH = 8
	local MIN_WINDOW_STEP = 0.02
	-- a coverage spot or learned spot counts as inside the spread with this much slack (path fraction)
	local WINDOW_SLACK = 0.02
	local PREVIEW_EVERY = 1.5
	-- how often the preview looks for a moved slider
	local PREVIEW_TICK = 0.1
	-- seconds a slider must rest before the next unit's spot is searched and drawn
	local SPOT_SETTLE = 0.3
	local PREVIEW_FOLDER = "AnimeCrossoverAutoplayPreview"
	-- a unit refused this many times rests for REST seconds so the units behind it get their turn
	local REFUSALS_BEFORE_REST = 6
	local REST = 30

	local function json(): any
		return services.get("HttpService")
	end

	local function pathOrder(setting: string?): { number }
		if setting == "Bottom, then top" then
			return { 2, 1 }
		elseif setting == "Top" then
			return { 1 }
		elseif setting == "Bottom" then
			return { 2 }
		end
		return { 1, 2 }
	end

	function engine.build(deps: Deps): { destroy: () -> () }
		local ui = deps.ui
		local currentMatch = deps.match

		local main = ui:groupbox("Autoplay", "left", "Autoplay", "bot")
		local status = ui:groupbox("Autoplay", "left", "Status", "activity")

		main:toggle("enabled", {
			Text = "Autoplay",
			Default = false,
			Tooltip = "Places and upgrades your hotbar units on its own. Stands down while a macro plays",
		})
		main:slider("point", {
			Text = "Placement point",
			Default = 40,
			Min = 0,
			Max = 100,
			Rounding = 0,
			Suffix = "%",
			Tooltip = "0 is where enemies spawn, 100 is your base. Laid on every enemy path",
		})
		main:slider("spread", {
			Text = "Spread along the path",
			Default = 10,
			Min = 0,
			Max = 50,
			Rounding = 0,
			Suffix = "%",
			Tooltip = "How far before and after the point units may go. 0 packs them around the point",
		})
		main:slider("distance", {
			Text = "Distance from path",
			Default = 3,
			Min = 1,
			Max = 20,
			Rounding = 0,
			Suffix = " studs",
		})
		main:toggle("preview", {
			Text = "Show where it places",
			Default = true,
			Tooltip = "Draws the point (white), the spread (blue) and the next unit's spot (green) on the map",
		})
		local statusLabel = status:label(if currentMatch then "Off" else "Works inside a match", true)
		do
			-- every status line also goes to the debug log
			local inner = statusLabel
			statusLabel = {
				SetText = function(_self: any, text: string)
					debugLog.log("autoplay", text)
					inner:SetText(text)
				end,
			} :: any
		end

		-- one Units card instead of a card per slot: pick a slot, and the controls below edit that slot's settings. each
		-- slot's settings are kept in <folder>/autoplay/slots.json; a slot nobody touched is used with these defaults
		local function defaults(slotKey: string): SlotSettings
			return {
				on = true,
				count = 10,
				priority = tonumber(slotKey) or 7,
				path = UPGRADE_PATHS[1],
				upgradeCap = 15,
			}
		end
		local slotsPath = deps.folder .. "/autoplay/slots.json"
		local slotStore = sottoro.files.detect()
		local slotSettings: { [string]: SlotSettings } = {}
		do
			local text = slotStore and slotStore.read(slotsPath)
			local ok, value = pcall(function()
				return if text then json():JSONDecode(text) else nil
			end)
			if ok and type(value) == "table" then
				for key, entry in value do
					if type(entry) == "table" then
						local base = defaults(tostring(key))
						for field, fallback in base do
							if type(entry[field]) ~= type(fallback) then
								entry[field] = fallback
							end
						end
						slotSettings[tostring(key)] = entry
					end
				end
			end
		end
		local function saveSlots()
			if slotStore then
				slotStore.write(slotsPath, json():JSONEncode(slotSettings))
			end
		end
		local function settingsOf(slotKey: string): SlotSettings
			local entry = slotSettings[slotKey]
			if not entry then
				entry = defaults(slotKey)
				slotSettings[slotKey] = entry
			end
			return entry
		end

		-- the shape the rest of the engine reads (settings.toggles.on.Value, settings.options.count.Value ...)
		local function config(slotKey: string): any?
			if not table.find(SLOTS, slotKey) then
				return nil
			end
			local entry = settingsOf(slotKey)
			return {
				toggles = { on = { Value = entry.on } },
				options = {
					count = { Value = entry.count },
					priority = { Value = entry.priority },
					path = { Value = entry.path },
					upgradeCap = { Value = entry.upgradeCap },
				},
			}
		end

		local units = ui:groupbox("Autoplay", "right", "Units", "box")
		local function slotLabels(): { string }
			local names: { [string]: string } = {}
			for _, slot in world.slots() do
				names[slot.key] = world.unitName(slot.unitId)
			end
			local out = {}
			for _, key in SLOTS do
				table.insert(out, "Slot " .. key .. (if names[key] then ": " .. names[key] else " (empty)"))
			end
			return out
		end
		local function pickedSlot(): string
			return string.match(tostring(units.options.slot.Value or ""), "^Slot (%d)") or "1"
		end
		units:dropdown("slot", { Text = "Slot", Values = slotLabels(), Default = slotLabels()[1], ignore = true })
		units:toggle("on", { Text = "Use this slot", Default = true, ignore = true })
		units:slider("count", {
			Text = "Place up to",
			Default = 10,
			Min = 0,
			Max = 10,
			Rounding = 0,
			Tooltip = "The game's own cap for the unit still applies",
		})
		units:slider("priority", {
			Text = "Priority",
			Default = 1,
			Min = 1,
			Max = 7,
			Rounding = 0,
			Tooltip = "Lower places and upgrades first",
		})
		units:dropdown(
			"path",
			{ Text = "Upgrade path", Values = UPGRADE_PATHS, Default = UPGRADE_PATHS[1], ignore = true }
		)
		units:slider("upgradeCap", {
			Text = "Upgrade up to",
			Default = 15,
			Min = 0,
			Max = 15,
			Rounding = 0,
			Tooltip = "The highest upgrade per path. 0 never upgrades this slot",
		})

		-- the controls show the picked slot; a change goes into that slot's settings. sliders are polled, the rest
		-- report changes
		local showing = false
		-- the slot the controls show right now; only it takes their values
		local shownSlot: string? = nil
		local function showSlot()
			showing = true
			shownSlot = pickedSlot()
			local entry = settingsOf(shownSlot :: string)
			units.toggles.on:SetValue(entry.on)
			units.options.path:SetValue(entry.path)
			if units.options.count.SetValue then
				units.options.count:SetValue(entry.count)
				units.options.priority:SetValue(entry.priority)
				units.options.upgradeCap:SetValue(entry.upgradeCap)
			end
			showing = false
		end
		local function takeControls()
			if showing or shownSlot ~= pickedSlot() then
				return
			end
			local entry = settingsOf(shownSlot :: string)
			local changed = false
			local function take(field: string, value: any)
				if value ~= nil and entry[field] ~= value then
					(entry :: any)[field] = value
					changed = true
				end
			end
			take("on", units.toggles.on.Value)
			take("count", math.floor(tonumber(units.options.count.Value) or entry.count))
			take("priority", math.floor(tonumber(units.options.priority.Value) or entry.priority))
			take("path", units.options.path.Value)
			take("upgradeCap", math.floor(tonumber(units.options.upgradeCap.Value) or entry.upgradeCap))
			if changed then
				saveSlots()
			end
		end
		units.options.slot:OnChanged(showSlot)
		units.toggles.on:OnChanged(takeControls)
		units.options.path:OnChanged(takeControls)
		-- sliders: read every half second, so a drag lands in the slot it was made on
		local slotWatch = task.spawn(function()
			task.wait(1)
			showSlot()
			while true do
				task.wait(0.5)
				pcall(takeControls)
			end
		end)

		-- learned spots ----------------------------------------------------------------------------------------------

		local learned: { [string]: { plan.Point } } = {}
		local learnedFor: string? = nil

		local function learnedPath(stageId: string): string
			return deps.folder .. "/autoplay/" .. stageId .. ".json"
		end

		local function loadLearned(stageId: string)
			if learnedFor == stageId then
				return
			end
			learnedFor = stageId
			learned = {}
			local store = sottoro.files.detect()
			local text = store and store.read(learnedPath(stageId))
			if text then
				local ok, value = pcall(json().JSONDecode, json(), text)
				if ok and type(value) == "table" then
					learned = value
				end
			end
		end

		local function remember(stageId: string, slotKey: string, ground: Vector3)
			local list: { plan.Point } = learned[slotKey] or {}
			learned[slotKey] = list
			for _, existing in list do
				if math.abs(existing[1] - ground.X) < 0.5 and math.abs(existing[3] - ground.Z) < 0.5 then
					return
				end
			end
			table.insert(list, { ground.X, ground.Y, ground.Z })
			local store = sottoro.files.detect()
			if store then
				store.write(learnedPath(stageId), json():JSONEncode(learned))
			end
		end

		-- the loop ---------------------------------------------------------------------------------------------------

		-- ground spots the game refused this run, by "x:z" at half a stud
		local refused: { [string]: boolean } = {}
		-- slot key -> clock until which it is not placed, and its refusals since the last success
		local restingUntil: { [string]: number } = {}
		local refusals: { [string]: number } = {}
		-- model -> clock until which a refused upgrade is not picked again
		local upgradeRefusedUntil: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

		local function spotKey(pos: Vector3): string
			return math.floor(pos.X * 2) .. ":" .. math.floor(pos.Z * 2)
		end

		-- the point, spread and distance a slot places by
		local function placementOf(settings: any): (number, number, number)
			local spread = main.options.spread.Value / 100
			return main.options.point.Value / 100, spread, main.options.distance.Value
		end

		local function inWindow(samples: { plan.Sample }, pos: plan.Point, centre: number, spread: number): boolean
			return math.abs(plan.progressAt(samples, pos) - centre) <= spread + WINDOW_SLACK
		end

		-- the paths with the fewest of your units beside them first, so a two lane map gets both lanes covered
		local function pathsByLoad(paths: { { plan.Sample } }): { { plan.Sample } }
			if #paths <= 1 then
				return paths
			end
			local load: { [number]: number } = {}
			for _, model in world.myUnits() do
				local origin = world.unitValue(model, "HMRPOrigin")
				if typeof(origin) == "Vector3" then
					local point = { origin.X, origin.Y, origin.Z }
					local nearest, nearestDistance = 1, math.huge
					for index, samples in paths do
						local d = plan.distanceToPath(samples, point)
						if d < nearestDistance then
							nearest, nearestDistance = index, d
						end
					end
					load[nearest] = (load[nearest] or 0) + 1
				end
			end
			local order = {}
			for index in paths do
				table.insert(order, index)
			end
			table.sort(order, function(a, b)
				return (load[a] or 0) < (load[b] or 0)
			end)
			local out = {}
			for _, index in order do
				table.insert(out, paths[index])
			end
			return out
		end

		-- coverage spots cost a lot to score, so they are kept per path, range, distance and point for the run
		local coverageCache: { [string]: { plan.Point } } = {}

		local function findSpot(slot: world.Slot, settings: any, paths: { { plan.Sample } }): Vector3?
			local kind = world.placeType(slot)
			local taken = world.takenSpots()
			local centre, spread, distance = placementOf(settings)
			local function usable(pos: plan.Point): Vector3?
				local ground = world.groundAt(pos[1], pos[3], kind)
				if not ground or refused[spotKey(ground)] then
					return nil
				end
				local point = { ground.X, ground.Y, ground.Z }
				if not plan.clear(point, taken, SPACING) then
					return nil
				end
				for _, samples in paths do
					if plan.distanceToPath(samples, point) < ROAD_CLEARANCE then
						return nil
					end
				end
				if world.inNoPlaceBox(ground) then
					return nil
				end
				return ground
			end
			local range = world.unitRange(slot)
			local step = math.max(MIN_WINDOW_STEP, spread / 8)
			local reach = if spread > 0 then ANCHOR_REACH else SEARCH_REACH
			for _, samples in pathsByLoad(paths) do
				do
					for _, pos in learned[slot.key] or {} do
						if inWindow(samples, pos, centre, spread) then
							local ground = usable(pos)
							if ground then
								return ground
							end
						end
					end
				end
				if range > 0 then
					local key = table.concat({ tostring(samples), range, distance, centre }, ":")
					local spots = coverageCache[key]
					if not spots then
						spots = {}
						for _, pos in plan.coverageSpots(samples, range, distance, centre) do
							if inWindow(samples, pos, centre, spread) then
								table.insert(spots, pos)
							end
						end
						coverageCache[key] = spots
					end
					for index = 1, math.min(#spots, COVERAGE_TRIES) do
						local ground = usable(spots[index])
						if ground then
							return ground
						end
					end
				end
				for _, progress in plan.window(centre, spread, step) do
					local anchor = plan.at(samples, progress).pos
					for _, pos in plan.candidates(samples, anchor, distance, reach, SEARCH_STEP) do
						local ground = usable(pos)
						if ground then
							return ground
						end
					end
				end
			end
			return nil
		end

		local function countBySlot(): { [string]: number }
			local counts: { [string]: number } = {}
			for _, model in world.myUnits() do
				if world.alive(model) then
					local slotNumber = tostring(world.unitValue(model, "SlotNumber") or "")
					counts[slotNumber] = (counts[slotNumber] or 0) + 1
				end
			end
			return counts
		end

		-- one placement attempt: acted, a note for the status, and saving (coins are held back for a placement)
		local function tryPlace(paths: { { plan.Sample } }, stageId: string?): (boolean, string?, boolean)
			local slots = world.slots()
			table.sort(slots, function(a, b)
				local ca, cb = config(a.key), config(b.key)
				local pa = if ca then ca.options.priority.Value else 99
				local pb = if cb then cb.options.priority.Value else 99
				if pa ~= pb then
					return pa < pb
				end
				return a.key < b.key
			end)
			local counts = countBySlot()
			local wave = world.wave()
			local waitingOn: string? = nil
			for _, slot in slots do
				local settings = config(slot.key)
				if settings and settings.toggles.on.Value then
					-- the game's cap is what is placed plus what Placements still allows
					local cap = settings.options.count.Value
					if slot.cap > 0 then
						cap = math.min(cap, slot.cap)
					end
					local resting = (restingUntil[slot.key] or 0) > os.clock()
					if (counts[slot.key] or 0) < cap and not resting then
						local name = world.unitName(slot.unitId)
						local cost = world.placeCost(slot) or math.huge
						if world.money() < cost then
							waitingOn = waitingOn
								or (name .. ": coins " .. math.floor(world.money()) .. " / " .. math.ceil(cost))
							-- every slot gets its units before coins go to upgrades
							return false, waitingOn, true
						else
							local ground = findSpot(slot, settings, paths)
							if not ground then
								waitingOn = waitingOn or (name .. ": no free spot")
							else
								local spot = ground :: Vector3
								local model, why =
									world.place(slot, spot + Vector3.new(0, world.hmrpHeight(slot.unitId), 0))
								if model then
									refusals[slot.key] = 0
									if stageId then
										remember(stageId, slot.key, spot)
									end
									return true, "placed " .. name, false
								end
								-- "Cannot place more of this unit!" is the unit's cap, not the spot: no more this run (the
								-- slot's Placements value does not always show it, 3 placed and 1 left was refused live)
								local reason = string.lower(tostring(why))
								if string.find(reason, "place more", 1, true) then
									restingUntil[slot.key] = math.huge
									return true, name .. " is at its cap for this stage", false
								end
								refused[spotKey(spot)] = true
								refusals[slot.key] = (refusals[slot.key] or 0) + 1
								if refusals[slot.key] >= REFUSALS_BEFORE_REST then
									refusals[slot.key] = 0
									restingUntil[slot.key] = os.clock() + REST
								end
								return true, name .. " refused: " .. tostring(why), false
							end
						end
					end
				end
			end
			return false, waitingOn, false
		end

		local function tryUpgrade(): (boolean, string?)
			local wave = world.wave()
			local now = os.clock()
			local best: { model: Instance, path: number, cost: number, priority: number }? = nil
			for _, model in world.myUnits() do
				if world.alive(model) and (upgradeRefusedUntil[model] or 0) <= now then
					local settings = config(tostring(world.unitValue(model, "SlotNumber") or ""))
					if settings then
						local cap = settings.options.upgradeCap.Value
						for _, path in pathOrder(settings.options.path.Value) do
							local cost = world.upgradeCost(model, path)
							if cost and world.upgradeLevel(model, path) <= cap then
								local priority = settings.options.priority.Value
								local current = best
								if
									current == nil
									or priority < current.priority
									or (priority == current.priority and cost < current.cost)
								then
									best = { model = model, path = path, cost = cost, priority = priority }
								end
								-- the first open path of the setting is the one to work on
								break
							end
						end
					end
				end
			end
			if not best then
				return false, nil
			end
			local pick = best :: { model: Instance, path: number, cost: number, priority: number }
			local name = world.unitName(tostring(world.unitValue(pick.model, "UnitID")))
			if world.money() < pick.cost then
				return false,
					"upgrade " .. name .. ": coins " .. math.floor(world.money()) .. " / " .. math.ceil(pick.cost)
			end
			local ok, why = world.upgrade(pick.model, pick.path)
			if not ok then
				upgradeRefusedUntil[pick.model] = now + 20
				return false, "upgrade refused: " .. name .. " (" .. tostring(why) .. ")"
			end
			return true, "upgraded " .. name .. ", path " .. pick.path
		end

		local function pathsNow(): { { plan.Sample } }
			local out = {}
			for _, nodes in world.enemyPaths() do
				local samples = plan.resample(nodes, SAMPLE_STEP)
				if #samples > 1 then
					table.insert(out, samples)
				end
			end
			return out
		end

		local function off(): boolean
			return not main.toggles.enabled.Value
		end

		local function run()
			local matchNow = currentMatch :: match.Match
			local paths: { { plan.Sample } } = {}
			local runId = -1
			while not off() do
				if matchNow:runId() ~= runId then
					-- a replay or next stage: a new map, new refusals
					runId = matchNow:runId()
					paths = {}
					table.clear(coverageCache)
					table.clear(refused)
					table.clear(restingUntil)
					table.clear(refusals)
				end
				if matchNow:result() ~= nil then
					statusLabel:SetText("Waiting for the next run")
					task.wait(1)
				elseif deps.macroPlaying() then
					statusLabel:SetText("A macro is playing this run")
					task.wait(1)
				else
					if #paths == 0 then
						paths = pathsNow()
					end
					local stageId = world.bindingKey()
					if stageId then
						loadLearned(stageId)
					end
					local acted, note, saving = false, nil :: string?, false
					if #paths > 0 then
						acted, note, saving = tryPlace(paths, stageId)
					else
						note = "no enemy path found on this map"
					end
					if not acted and not saving then
						local upgraded, upgradeNote = tryUpgrade()
						acted = upgraded
						note = upgradeNote or note
					end
					statusLabel:SetText(
						"Wave " .. world.wave() .. ", coins " .. math.floor(world.money()) .. "\n" .. (note or "idle")
					)
					task.wait(if acted then TICK else TICK * 2)
				end
			end
			statusLabel:SetText("Off")
		end

		-- preview ----------------------------------------------------------------------------------------------------

		local previewFolder: Folder? = nil

		local function clearPreview()
			if previewFolder then
				previewFolder:Destroy()
				previewFolder = nil
			end
		end

		local function marker(parent: Instance, pos: Vector3, size: number, color: Color3, transparency: number)
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Shape = Enum.PartType.Ball
			part.Material = Enum.Material.Neon
			part.Color = color
			part.Transparency = transparency
			part.Size = Vector3.new(size, size, size)
			part.Position = pos
			part.Parent = parent
		end

		local WHITE, BLUE, GREEN =
			Color3.fromRGB(255, 255, 255), Color3.fromRGB(80, 160, 255), Color3.fromRGB(90, 230, 120)

		local function drawPreview(paths: { { plan.Sample } }, withSpot: boolean)
			local folder = Instance.new("Folder")
			folder.Name = PREVIEW_FOLDER
			local centre, spread = placementOf(nil)
			for _, samples in paths do
				for index, sample in samples do
					if index % 2 == 0 and math.abs(sample.progress - centre) <= spread then
						marker(folder, Vector3.new(sample.pos[1], sample.pos[2] + 0.5, sample.pos[3]), 0.6, BLUE, 0.35)
					end
				end
				local at = plan.at(samples, centre).pos
				marker(folder, Vector3.new(at[1], at[2] + 1, at[3]), 1.6, WHITE, 0.1)
			end
			-- the spot the next placement would take: the first slot, by priority, still short of its count. it costs
			-- a spot search, so it waits until a slider stops moving
			local slots = if withSpot then world.slots() else {}
			table.sort(slots, function(a, b)
				local ca, cb = config(a.key), config(b.key)
				return (if ca then ca.options.priority.Value else 99) < (if cb then cb.options.priority.Value else 99)
			end)
			local counts = countBySlot()
			for _, slot in slots do
				local settings = config(slot.key)
				if settings and settings.toggles.on.Value then
					-- the game's cap is what is placed plus what Placements still allows
					local cap = settings.options.count.Value
					if slot.cap > 0 then
						cap = math.min(cap, slot.cap)
					end
					if (counts[slot.key] or 0) < cap then
						local ground = findSpot(slot, settings, paths)
						if ground then
							marker(folder, ground + Vector3.new(0, 1, 0), 1.4, GREEN, 0.1)
						end
						break
					end
				end
			end
			-- the new markers go up before the old come down, so dragging a slider does not flicker
			folder.Parent = workspace
			local old = previewFolder
			previewFolder = folder
			if old then
				old:Destroy()
			end
		end

		local previewLoop: thread? = nil
		if currentMatch then
			previewLoop = task.spawn(function()
				local paths: { { plan.Sample } } = {}
				local runId = -1
				local drawnFor = ""
				local drawnAt = -math.huge
				local movedAt = -math.huge
				local spotDrawn = false
				while true do
					local matchNow = currentMatch :: match.Match
					if matchNow:runId() ~= runId then
						runId = matchNow:runId()
						paths = {}
					end
					if main.toggles.preview.Value then
						if #paths == 0 then
							paths = pathsNow()
						end
						-- live while a slider moves: a new point, spread or distance redraws at once; otherwise every
						-- PREVIEW_EVERY seconds for units placed in the meantime
						local settings = table.concat({
							main.options.point.Value,
							main.options.spread.Value,
							main.options.distance.Value,
						}, ":")
						local now = os.clock()
						if settings ~= drawnFor then
							-- moving: the point and spread follow the slider straight away
							drawnFor = settings
							drawnAt = now
							movedAt = now
							spotDrawn = false
							pcall(drawPreview, paths, false)
						elseif (not spotDrawn and now - movedAt >= SPOT_SETTLE) or now - drawnAt >= PREVIEW_EVERY then
							drawnAt = now
							spotDrawn = true
							pcall(drawPreview, paths, true)
						end
					else
						clearPreview()
						drawnFor = ""
					end
					task.wait(PREVIEW_TICK)
				end
			end)
		end

		local JOB = "animecrossover/autoplay"
		main.toggles.enabled:OnChanged(function()
			if main.toggles.enabled.Value and currentMatch then
				deps.jobs:run(JOB, run)
			elseif not main.toggles.enabled.Value then
				deps.jobs:cancel(JOB)
				statusLabel:SetText(if currentMatch then "Off" else "Works inside a match")
			end
		end)

		return {
			destroy = function()
				if coroutine.status(slotWatch) ~= "dead" then
					pcall(task.cancel, slotWatch)
				end
				deps.jobs:cancel(JOB)
				if previewLoop and coroutine.status(previewLoop) ~= "dead" then
					pcall(task.cancel, previewLoop)
				end
				clearPreview()
			end,
		}
	end

	return engine
end

__bundleModules["games/animecrossover/autoplay/plan"] = function()
	--!strict
	-- where auto play puts units, as plain math so it runs offline (copied from the Anime Adventures autoplay plan).
	-- positions are { x, y, z } arrays
	--
	-- the enemy route is resampled into evenly spaced points with a progress from 0 (spawn) to 1 (base); a unit's
	-- spot is picked around the point at its slot's path percent, at its distance from the path, nearest first

	local plan = {}

	type Point = { number }

	type Sample = { pos: Point, progress: number }

	local function dist2(a: Point, b: Point): number
		local dx, dz = a[1] - b[1], a[3] - b[3]
		return dx * dx + dz * dz
	end

	-- the lane's parts in walking order. names are "spawn", "1".."n", "final"
	function plan.order(named: { [string]: Point }): { Point }
		local out = {}
		if named.spawn then
			table.insert(out, named.spawn)
		end
		local index = 1
		while named[tostring(index)] do
			table.insert(out, named[tostring(index)])
			index += 1
		end
		if named.final then
			table.insert(out, named.final)
		end
		return out
	end

	-- evenly spaced points along the polyline, every `step` studs
	function plan.resample(nodes: { Point }, step: number): { Sample }
		local samples: { Sample } = {}
		if #nodes == 0 then
			return samples
		end
		local total = 0
		for i = 2, #nodes do
			total += math.sqrt(dist2(nodes[i - 1], nodes[i]))
		end
		if total == 0 then
			return { { pos = nodes[1], progress = 0 } }
		end
		local walked = 0
		table.insert(samples, { pos = nodes[1], progress = 0 })
		local nextAt = step
		for i = 2, #nodes do
			local a, b = nodes[i - 1], nodes[i]
			local length = math.sqrt(dist2(a, b))
			while length > 0 and nextAt <= walked + length do
				local t = (nextAt - walked) / length
				table.insert(samples, {
					pos = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t },
					progress = nextAt / total,
				})
				nextAt += step
			end
			walked += length
		end
		local last = nodes[#nodes]
		if samples[#samples].progress < 1 then
			table.insert(samples, { pos = last, progress = 1 })
		end
		return samples
	end

	function plan.at(samples: { Sample }, progress: number): Sample
		local best = samples[1]
		local bestGap = math.huge
		for _, sample in samples do
			local gap = math.abs(sample.progress - progress)
			if gap < bestGap then
				best = sample
				bestGap = gap
			end
		end
		return best
	end

	-- the progress (0 spawn .. 1 base) of the route point nearest pos
	function plan.progressAt(samples: { Sample }, pos: Point): number
		local best, bestProgress = math.huge, 0
		for _, sample in samples do
			local d = dist2(sample.pos, pos)
			if d < best then
				best = d
				bestProgress = sample.progress
			end
		end
		return bestProgress
	end

	-- progress values from the centre outward across [centre - spread, centre + spread], clamped to the route:
	-- centre first, then alternately later and earlier, `step` apart
	function plan.window(centre: number, spread: number, step: number): { number }
		local out = { math.clamp(centre, 0, 1) }
		if spread <= 0 or step <= 0 then
			return out
		end
		local offset = step
		while offset <= spread + 1e-9 do
			for _, sign in { 1, -1 } do
				local value = centre + sign * offset
				if value >= 0 and value <= 1 then
					table.insert(out, value)
				end
			end
			offset += step
		end
		return out
	end

	-- how close a spot is to the route, in studs
	function plan.distanceToPath(samples: { Sample }, pos: Point): number
		local best = math.huge
		for _, sample in samples do
			local d = dist2(sample.pos, pos)
			if d < best then
				best = d
			end
		end
		return math.sqrt(best)
	end

	-- spots around the anchor, nearest the wanted distance from the path first. rings every `step`
	-- studs out to `reach`; each ring is walked in 16 directions. the caller checks each against the
	-- game (ground, road, other units) and takes the first that holds
	function plan.candidates(
		samples: { Sample },
		anchor: Point,
		distance: number,
		reach: number,
		step: number
	): { Point }
		local scored: { { pos: Point, score: number } } = {}
		local ring = step
		while ring <= reach do
			local around = math.max(8, math.floor(2 * math.pi * ring / step))
			for k = 0, around - 1 do
				local angle = (k / around) * 2 * math.pi
				local pos = { anchor[1] + math.cos(angle) * ring, anchor[2], anchor[3] + math.sin(angle) * ring }
				local off = math.abs(plan.distanceToPath(samples, pos) - distance)
				-- keeping to the wanted distance matters more than staying close to the anchor
				table.insert(scored, { pos = pos, score = off * 3 + ring })
			end
			ring += step
		end
		table.sort(scored, function(a, b)
			return a.score < b.score
		end)
		local out = {}
		for _, entry in scored do
			table.insert(out, entry.pos)
		end
		return out
	end

	-- route samples within range of pos: how much of the path a unit standing there covers
	function plan.coverage(samples: { Sample }, pos: Point, range: number): number
		local limit = range * range
		local count = 0
		for _, sample in samples do
			if dist2(sample.pos, pos) <= limit then
				count += 1
			end
		end
		return count
	end

	-- spots `distance` off the route, most route in `range` first; ties go to the spot nearest `bias`
	-- (0 spawn .. 1 base). shielded or tanky waves want the unit where the path folds into its range
	function plan.coverageSpots(samples: { Sample }, range: number, distance: number, bias: number): { Point }
		local scored: { { pos: Point, score: number, lean: number } } = {}
		local directions = 12
		for index = 1, #samples, 2 do
			local sample = samples[index]
			for k = 0, directions - 1 do
				local angle = (k / directions) * 2 * math.pi
				local pos = {
					sample.pos[1] + math.cos(angle) * distance,
					sample.pos[2],
					sample.pos[3] + math.sin(angle) * distance,
				}
				-- off the road by at least most of the wanted distance (another bend may run closer)
				if plan.distanceToPath(samples, pos) >= distance * 0.75 then
					table.insert(scored, {
						pos = pos,
						score = plan.coverage(samples, pos, range),
						lean = math.abs(sample.progress - bias),
					})
				end
			end
		end
		table.sort(scored, function(a, b)
			if a.score ~= b.score then
				return a.score > b.score
			end
			return a.lean < b.lean
		end)
		local out = {}
		for _, entry in scored do
			table.insert(out, entry.pos)
		end
		return out
	end

	-- true when pos keeps `spacing` studs from every taken spot
	function plan.clear(pos: Point, taken: { Point }, spacing: number): boolean
		local limit = spacing * spacing
		for _, other in taken do
			if dist2(pos, other) < limit then
				return false
			end
		end
		return true
	end

	type Upgradable = {
		key: any,
		-- lower goes first
		priority: number,
		cost: number?,
		level: number,
		cap: number,
		farm: boolean,
	}

	-- the next unit to upgrade. farms first when asked, then priority, then the cheapest. nil when every
	-- unit is capped or maxed
	function plan.nextUpgrade(units: { Upgradable }, farmsFirst: boolean): Upgradable?
		local best: Upgradable? = nil
		for _, unit in units do
			if unit.cost ~= nil and unit.level < unit.cap then
				if best == nil then
					best = unit
				else
					local current = best :: Upgradable
					local better = false
					if farmsFirst and unit.farm ~= current.farm then
						better = unit.farm
					elseif unit.priority ~= current.priority then
						better = unit.priority < current.priority
					else
						better = (unit.cost :: number) < (current.cost :: number)
					end
					if better then
						best = unit
					end
				end
			end
		end
		return best
	end

	return plan
end

return __bundleRequire("games/animecrossover/animecrossover")
