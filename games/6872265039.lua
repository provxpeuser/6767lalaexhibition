--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.
--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.
local run = function(func) func() end
local cloneref = cloneref or function(obj) return obj end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local inputService = cloneref(game:GetService('UserInputService'))

local lplr = playersService.LocalPlayer
local vape = shared.vape
local entitylib = vape.Libraries.entity
local sessioninfo = vape.Libraries.sessioninfo
local bedwars = {}

local vape = shared.vape
local genv = getgenv()
local blankFunction = function() end
local namecallGuard = {
	block = function() return true end,
	watch = function() return true end,
	unwatch = function() end
}
local runLoops = {
	connections = {}
}
runLoops.BindToHeartbeat = function(arg1, arg2, arg3)
	local name, func
	if type(arg1) == "string" then
		name = arg1
		func = arg2
	else
		name = arg2
		func = arg3
	end
	if runLoops.connections[name] then
		runLoops.connections[name]:Disconnect()
	end
	runLoops.connections[name] = runService.Heartbeat:Connect(func)
	return runLoops.connections[name]
end
runLoops.UnbindFromHeartbeat = function(arg1, arg2)
	local name
	if type(arg1) == "string" then
		name = arg1
	else
		name = arg2
	end
	if runLoops.connections[name] then
		runLoops.connections[name]:Disconnect()
		runLoops.connections[name] = nil
	end
end

-- Ensure bedwars.QueryUtil exists for PingBypass module
if bedwars and not bedwars.QueryUtil then
	bedwars.QueryUtil = {
		setQueryIgnored = function() end
	}
end

-- Ensure bedwars.HangGliderController exists for PingBypass module
if bedwars and not bedwars.HangGliderController then
	bedwars.HangGliderController = {
		hangGliderActive = false
	}
end

-- Ensure vape.Connections exists for PingBypass module
if vape and not vape.Connections then
	vape.Connections = {}
end

local function notif(...)
	return vape:CreateNotification(...)
end

for _, v in {'AimAssist','AutoClicker','Reach','Jesus','Invisible', 'Waypoints', 'Wallhop','PlayerModel', 'AntiRagdoll', 'TriggerBot', 'SilentAim', 'AutoRejoin', 'Rejoin', 'Disabler', 'Timer', 'ServerHop', 'MouseTP', 'MurderMystery'} do
	vape:Remove(v)
end

run(function()
	local function dumpRemote(tab)
		local ind = table.find(tab, 'Client')
		return ind and tab[ind + 1] or ''
	end

	local KnitInit, Knit
	repeat
		KnitInit, Knit = pcall(function() return debug.getupvalue(require(lplr.PlayerScripts.TS.knit).setup, 9) end)
		if KnitInit then break end
		task.wait()
	until KnitInit
	if not debug.getupvalue(Knit.Start, 1) then
		repeat task.wait() until debug.getupvalue(Knit.Start, 1)
	end
	local Flamework = require(replicatedStorage['rbxts_include']['node_modules']['@flamework'].core.out).Flamework
	local Client = require(replicatedStorage.TS.remotes).default.Client

	bedwars = setmetatable({
		Client = Client,
		CrateItemMeta = debug.getupvalue(Flamework.resolveDependency('client/controllers/global/reward-crate/crate-controller@CrateController').onStart, 3),
		Store = require(lplr.PlayerScripts.TS.ui.store).ClientStore
	}, {
		__index = function(self, ind)
			rawset(self, ind, Knit.Controllers[ind])
			return rawget(self, ind)
		end
	})

	local kills = sessioninfo:AddItem('Kills')
	local beds = sessioninfo:AddItem('Beds')
	local wins = sessioninfo:AddItem('Wins')
	local games = sessioninfo:AddItem('Games')

	vape:Clean(function()
		table.clear(bedwars)
	end)
end)

for _, v in vape.Modules do
	if v.Category == 'Combat' or v.Category == 'Minigames' then
		vape:Remove(i)
	end
end

run(function()
	local Sprint
	local old
	
	Sprint = vape.Categories.Combat:CreateModule({
		Name = 'Sprint',
		Function = function(callback)
			if callback then
				old = bedwars.SprintController.stopSprinting
				bedwars.SprintController.stopSprinting = function(...)
					local call = old(...)
					bedwars.SprintController:startSprinting()
					return call
				end
				Sprint:Clean(entitylib.Events.LocalAdded:Connect(function() bedwars.SprintController:stopSprinting() end))
				bedwars.SprintController:stopSprinting()
			else
				bedwars.SprintController.stopSprinting = old
				bedwars.SprintController:stopSprinting()
			end
		end,
		Tooltip = 'Sets your sprinting to true.'
	})
end)

run(function()
	local AutoGamble
	
	AutoGamble = vape.Categories.World:CreateModule({
		Name = 'AutoGamble',
		Function = function(callback)
			if callback then
				AutoGamble:Clean(bedwars.Client:GetNamespace('RewardCrate'):Get('CrateOpened'):Connect(function(data)
					if data.openingPlayer == lplr then
						local tab = bedwars.CrateItemMeta[data.reward.itemType] or {displayName = data.reward.itemType or 'unknown'}
						notif('AutoGamble', 'Won '..tab.displayName, 5)
					end
				end))
	
				repeat
					if not bedwars.CrateAltarController.activeCrates[1] then
						for _, v in bedwars.Store:getState().Consumable.inventory do
							if v.consumable:find('crate') then
								bedwars.CrateAltarController:pickCrate(v.consumable, 1)
								task.wait(1.2)
								if bedwars.CrateAltarController.activeCrates[1] and bedwars.CrateAltarController.activeCrates[1][2] then
									bedwars.Client:GetNamespace('RewardCrate'):Get('OpenRewardCrate'):SendToServer({
										crateId = bedwars.CrateAltarController.activeCrates[1][2].attributes.crateId
									})
								end
								break
							end
						end
					end
					task.wait(1)
				until not AutoGamble.Enabled
			end
		end,
		Tooltip = 'Automatically opens lucky crates, piston inspired!'
	})
end)

--legit
run(function()
	local Viewmodel
	local Depth
	local Horizontal
	local Vertical
	local NoBob
	local Rots = {}
	local old, oldc1
	
	Viewmodel = vape.Legit:CreateModule({
		Name = 'Viewmodel',
		Function = function(callback)
			local viewmodel = gameCamera:FindFirstChild('Viewmodel')
			if callback then
				old = bedwars.ViewmodelController.playAnimation
				oldc1 = viewmodel and viewmodel.RightHand.RightWrist.C1 or CFrame.identity
				if NoBob.Enabled then
					bedwars.ViewmodelController.playAnimation = function(self, animtype, ...)
						if bedwars.AnimationType and animtype == bedwars.AnimationType.FP_WALK then return end
						return old(self, animtype, ...)
					end
				end
	
				bedwars.InventoryViewmodelController:handleStore(bedwars.Store:getState())
				if viewmodel then
					gameCamera.Viewmodel.RightHand.RightWrist.C1 = oldc1 * CFrame.Angles(math.rad(Rots[1].Value), math.rad(Rots[2].Value), math.rad(Rots[3].Value))
				end
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_DEPTH_OFFSET', -Depth.Value)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_HORIZONTAL_OFFSET', Horizontal.Value)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_VERTICAL_OFFSET', Vertical.Value)
			else
				bedwars.ViewmodelController.playAnimation = old
				if viewmodel then
					viewmodel.RightHand.RightWrist.C1 = oldc1
				end
	
				bedwars.InventoryViewmodelController:handleStore(bedwars.Store:getState())
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_DEPTH_OFFSET', 0)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_HORIZONTAL_OFFSET', 0)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_VERTICAL_OFFSET', 0)
				old = nil
			end
		end,
		Tooltip = 'Changes the viewmodel animations'
	})
	Depth = Viewmodel:CreateSlider({
		Name = 'Depth',
		Min = 0,
		Max = 2,
		Default = 0.8,
		Decimal = 10,
		Function = function(val)
			if Viewmodel.Enabled then
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_DEPTH_OFFSET', -val)
			end
		end
	})
	Horizontal = Viewmodel:CreateSlider({
		Name = 'Horizontal',
		Min = 0,
		Max = 2,
		Default = 0.8,
		Decimal = 10,
		Function = function(val)
			if Viewmodel.Enabled then
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_HORIZONTAL_OFFSET', val)
			end
		end
	})
	Vertical = Viewmodel:CreateSlider({
		Name = 'Vertical',
		Min = -0.2,
		Max = 2,
		Default = -0.2,
		Decimal = 10,
		Function = function(val)
			if Viewmodel.Enabled then
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_VERTICAL_OFFSET', val)
			end
		end
	})
	for _, name in {'Rotation X', 'Rotation Y', 'Rotation Z'} do
		table.insert(Rots, Viewmodel:CreateSlider({
			Name = name,
			Min = 0,
			Max = 360,
			Function = function(val)
				if Viewmodel.Enabled then
					gameCamera.Viewmodel.RightHand.RightWrist.C1 = oldc1 * CFrame.Angles(math.rad(Rots[1].Value), math.rad(Rots[2].Value), math.rad(Rots[3].Value))
				end
			end
		}))
	end
	NoBob = Viewmodel:CreateToggle({
		Name = 'No Bobbing',
		Default = true,
		Function = function()
			if Viewmodel.Enabled then
				Viewmodel:Toggle()
				Viewmodel:Toggle()
			end
		end
	})
end)

run(function()
	local connection = nil
	local v34 = nil
	local gravity = nil
	local seat = replicatedStorage.Assets.Effects.snowball_rider.Handle.Seat
	local tbl3 = { madium = true, codex = true, sirhurt = true, real = true }
	local str = identifyexecutor

	if str then
		str = tostring(({ identifyexecutor() })[1] or ""):lower()
	end

	str = str or ""
	local flag = tbl3[str] or str:find("vega", 1, true) ~= nil
	local fn9

	if flag then
		fn9 = function()
			return true
		end
	else
		local isnetworkowner2 = getgenv().isnetworkowner or _G.isnetworkowner
		fn9 = type(isnetworkowner2) == "function" and isnetworkowner2 or isnetworkowner
	end

	local v35 = vape.Categories.Blatant:CreateModule({
		Name = "Stall",
		Function = function(arg)
			if connection then
				connection:Disconnect()
				connection = nil
			end

			if arg then
				connection = runService.PreSimulation:Connect(function()
					if entitylib.isAlive then
						local character = entitylib.character
						local rootPart = character.RootPart
						local humanoid = character.Humanoid

						if rootPart then
							if humanoid then
								if not (humanoid.Health <= 0) then
									if humanoid.FloorMaterial == Enum.Material.Air then
										if fn9(rootPart) then
											if gravity then
												workspace.Gravity = gravity

												if genv.RealGravity == gravity then
													genv.RealGravity = nil
												end

												gravity = nil
											end
										else
											pcall(function()
												if not flag then
													replicatesignal(seat.RemoteCreateSeatWeld, humanoid)
												end

												humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
											end)

											if v34.Enabled then
												if not gravity then
													gravity = workspace.Gravity
												end

												genv.RealGravity = gravity
												workspace.Gravity = 0
											end
										end
									elseif gravity then
										workspace.Gravity = gravity

										if genv.RealGravity == gravity then
											genv.RealGravity = nil
										end

										gravity = nil
									end

									return
								end
							end
						end

						return
					end
				end)
			end
		end,
		Tooltip = "Makes it so that you can't fall into the void.",
	})

	v35:Clean(function()
		if connection then
			connection:Disconnect()
			connection = nil
		end

		if gravity then
			workspace.Gravity = gravity

			if genv.RealGravity == gravity then
				genv.RealGravity = nil
			end

			gravity = nil
		end
	end)

	v34 = v35:CreateToggle({
		Name = "Zero Gravity",
		Default = false,
		Tooltip = "Sets workspace.Gravity to 0 while clutching. Restores your original gravity once you regain network ownership.",
	})
end)