--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.
local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end
local vapeEvents = setmetatable({}, {
	__index = function(self, index)
		self[index] = Instance.new('BindableEvent')
		return self[index]
	end
})

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local tweenService = cloneref(game:GetService('TweenService'))
local httpService = cloneref(game:GetService('HttpService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local collectionService = cloneref(game:GetService('CollectionService'))
local contextActionService = cloneref(game:GetService('ContextActionService'))
local proximityPromptService = cloneref(game:GetService('ProximityPromptService'))
local guiService = cloneref(game:GetService('GuiService'))
local coreGui = cloneref(game:GetService('CoreGui'))
local starterGui = cloneref(game:GetService('StarterGui'))

local isnetworkowner = identifyexecutor and table.find({'AWP', 'Nihon'}, ({identifyexecutor()})[1]) and isnetworkowner or function()
	return true
end
local gameCamera = workspace.CurrentCamera
local lplr = playersService.LocalPlayer
local assetfunction = getcustomasset

local vape = shared.vape
local entitylib = vape.Libraries.entity
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo
local uipallet = vape.Libraries.uipallet
local tween = vape.Libraries.tween
local color = vape.Libraries.color
local whitelist = vape.Libraries.whitelist
local prediction = vape.Libraries.prediction
local gameengine = vape.Libraries.gameengine or {
	Custom = false,
	Missing = {},
	probe = function()
		return false
	end
}
local getfontsize = vape.Libraries.getfontsize
local getcustomasset = vape.Libraries.getcustomasset

local rankCache = {}
local store = {
	attackReach = 0,
	lastHit = 0,
	attackReachUpdate = tick(),
	damageBlockFail = tick(),
	hand = {},
	inventory = {
		inventory = {
			items = {},
			armor = {}
		},
		hotbar = {}
	},
	rank = setmetatable({}, {
		__index = function(self, index)
			return {async = function()
				if rankCache[index] then
					return rankCache[index]
				end

				if index then
					local rank = bedwars.Handler:Get('FetchRanks'):Fire('CallServer', {index.UserId})
					if typeof(rank) == 'table' and rank[1] and rank[1].rankDivision then
						rankCache[index] = rank[1].rankDivision
						return rankCache[index]
					end
				end

				return nil
			end}
		end
	}),
	inventories = {},
	matchState = 0,
	queueType = 'bedwars_test',
	tools = {},
	ping = {}
}
local Reach = {}
local HitBoxes = {}
local InfiniteFly = {}
local TrapDisabler
local AntiFallPart
local bedwars, remotes, sides, oldinvrender, oldSwing = {}, {}, {}

local function addBlur(parent)
	local blur = Instance.new('ImageLabel')
	blur.Name = 'Blur'
	blur.Size = UDim2.new(1, 89, 1, 52)
	blur.Position = UDim2.fromOffset(-48, -31)
	blur.BackgroundTransparency = 1
	blur.Image = getcustomasset('exhibition/assets/new/blur.png')
	blur.ScaleType = Enum.ScaleType.Slice
	blur.SliceCenter = Rect.new(52, 31, 261, 502)
	blur.Parent = parent
	return blur
end

local function collection(tags, module, customadd, customremove)
	tags = typeof(tags) ~= 'table' and {tags} or tags
	local objs, connections = {}, {}

	for _, tag in tags do
		table.insert(connections, collectionService:GetInstanceAddedSignal(tag):Connect(function(v)
			if customadd then
				customadd(objs, v, tag)
				return
			end
			table.insert(objs, v)
		end))
		table.insert(connections, collectionService:GetInstanceRemovedSignal(tag):Connect(function(v)
			if customremove then
				customremove(objs, v, tag)
				return
			end
			v = table.find(objs, v)
			if v then
				table.remove(objs, v)
			end
		end))

		for _, v in collectionService:GetTagged(tag) do
			if customadd then
				customadd(objs, v, tag)
				continue
			end
			table.insert(objs, v)
		end
	end

	local cleanFunc = function(self)
		for _, v in connections do
			v:Disconnect()
		end
		table.clear(connections)
		table.clear(objs)
		table.clear(self)
	end
	if module then
		module:Clean(cleanFunc)
	end
	return objs, cleanFunc
end
getgenv().collection = collection

local function fireProjectile(item, ammo, projectile, target)
	local meta = bedwars.ProjectileMeta[projectile]
	if not meta then return false end

	local origin = entitylib.character.RootPart.Position
	local speed, gravity = meta.launchVelocity, meta.gravitationalAcceleration or 196.2
	local calc = solveProjectile(origin, speed, gravity, target)
	if not calc then return false end

	local shootPosition = (CFrame.new(origin, calc) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ))).Position
	local aim = solveProjectile(shootPosition, speed, gravity, target) or calc
	local velocity, id = CFrame.lookAt(shootPosition, aim).LookVector * speed, httpService:GenerateGUID(true)
	bedwars.Handler:Get('ProjectileFire'):Fire('CallServerAsync',
		item.tool,
		ammo,
		projectile,
		shootPosition,
		origin,
		velocity,
		id,
		{
			drawDurationSeconds = 1,
			shotId = httpService:GenerateGUID(false)
		},
		workspace:GetServerTimeNow() - 0.045
	):andThen(function(res)
		if res then
			res.Parent = replicatedStorage
		end
	end)
	prediction.trackShot(target.RootPart)
	return true
end
getgenv().fireProjectile = fireProjectile

local function getBestArmor(slot)
	local closest, mag = nil, 0

	for _, item in store.inventory.inventory.items do
		local meta = item and bedwars.ItemMeta[item.itemType] or {}

		if meta.armor and meta.armor.slot == slot then
			local newmag = (meta.armor.damageReductionMultiplier or 0)

			if newmag > mag then
				closest, mag = item, newmag
			end
		end
	end

	return closest
end
getgenv().getBestArmor = getBestArmor

local function getBow()
	local bestBow, bestBowSlot, bestBowDamage = nil, nil, 0
	for slot, item in store.inventory.inventory.items do
		local bowMeta = bedwars.ItemMeta[item.itemType].projectileSource
		if bowMeta and table.find(bowMeta.ammoItemTypes, 'arrow') then
			local bowDamage = bedwars.ProjectileMeta[bowMeta.projectileType('arrow')].combat.damage or 0
			if bowDamage > bestBowDamage then
				bestBow, bestBowSlot, bestBowDamage = item, slot, bowDamage
			end
		end
	end
	return bestBow, bestBowSlot
end
getgenv().getBow = getBow

local function getItem(itemName, inv)
	for slot, item in (inv or store.inventory.inventory.items) do
		if item.itemType == itemName then
			return item, slot
		end
	end
	return nil
end
getgenv().getItem = getItem

local function getRoactRender(func)
	if gameengine.Custom then
		return nil
	end
	return debug.getupvalue(debug.getupvalue(debug.getupvalue(func, 3).render, 2).render, 1)
end

local function getSword()
	local bestSword, bestSwordSlot, bestSwordDamage = nil, nil, 0
	for slot, item in store.inventory.inventory.items do
		local swordMeta = bedwars.ItemMeta[item.itemType].sword
		if swordMeta then
			local swordDamage = swordMeta.damage or 0
			if swordDamage > bestSwordDamage then
				bestSword, bestSwordSlot, bestSwordDamage = item, slot, swordDamage
			end
		end
	end
	return bestSword, bestSwordSlot
end
getgenv().getSword = getSword

local function getTool(breakType)
	local bestTool, bestToolSlot, bestToolDamage = nil, nil, 0
	for slot, item in store.inventory.inventory.items do
		local toolMeta = bedwars.ItemMeta[item.itemType].breakBlock
		if toolMeta then
			local toolDamage = toolMeta[breakType] or 0
			if toolDamage > bestToolDamage then
				bestTool, bestToolSlot, bestToolDamage = item, slot, toolDamage
			end
		end
	end
	return bestTool, bestToolSlot
end
getgenv().getTool = getTool

local function getWool()
	for _, wool in (inv or store.inventory.inventory.items) do
		if wool.itemType:find('wool') then
			return wool and wool.itemType, wool and wool.amount
		end
	end
end
getgenv().getWool = getWool

local function getStrength(plr)
	if not plr.Player then
		return 0
	end

	local strength = 0
	for _, v in (store.inventories[plr.Player] or {items = {}}).items do
		local itemmeta = bedwars.ItemMeta[v.itemType]
		if itemmeta and itemmeta.sword and itemmeta.sword.damage > strength then
			strength = itemmeta.sword.damage
		end
	end

	return strength
end
getgenv().getStrength = getStrength

local function getPlacedBlock(pos)
	if not pos then
		return
	end
	local roundedPosition = bedwars.BlockController:getBlockPosition(pos)
	return bedwars.BlockController:getStore():getBlockAt(roundedPosition), roundedPosition
end
getgenv().getPlacedBlock = getPlacedBlock

local function getBlocksInPoints(s, e)
	local blocks, list = bedwars.BlockController:getStore(), {}
	for x = s.X, e.X do
		for y = s.Y, e.Y do
			for z = s.Z, e.Z do
				local vec = Vector3.new(x, y, z)
				if blocks:getBlockAt(vec) then
					table.insert(list, vec * 3)
				end
			end
		end
	end
	return list
end
getgenv().getBlocksInPoints = getBlocksInPoints

local function getNearGround(range)
	range = Vector3.new(3, 3, 3) * (range or 10)
	local localPosition, mag, closest = entitylib.character.RootPart.Position, 60
	local blocks = getBlocksInPoints(bedwars.BlockController:getBlockPosition(localPosition - range), bedwars.BlockController:getBlockPosition(localPosition + range))

	for _, v in blocks do
		if not getPlacedBlock(v + Vector3.new(0, 3, 0)) then
			local newmag = (localPosition - v).Magnitude
			if newmag < mag then
				mag, closest = newmag, v + Vector3.new(0, 3, 0)
			end
		end
	end

	table.clear(blocks)
	return closest
end
getgenv().getNearGround = getNearGround

local function getShieldAttribute(char)
	local returned = 0
	for name, val in char:GetAttributes() do
		if name:find('Shield') and type(val) == 'number' and val > 0 then
			returned += val
		end
	end
	return returned
end
getgenv().getShieldAttribute = getShieldAttribute

local function getSpeed()
	local multi, increase, modifiers = 0, true, bedwars.SprintController:getMovementStatusModifier():getModifiers()

	for v in modifiers do
		local val = v.constantSpeedMultiplier and v.constantSpeedMultiplier or 0
		if val and val > math.max(multi, 1) then
			increase = false
			multi = val - (0.06 * math.round(val))
		end
	end

	for v in modifiers do
		multi += math.max((v.moveSpeedMultiplier or 0) - 1, 0)
	end

	if multi > 0 and increase then
		multi += 0.16 + (0.02 * math.round(multi))
	end

	return 20 * (multi + 1)
end
getgenv().getSpeed = getSpeed

local function getTableSize(tab)
	local ind = 0
	for _ in tab do
		ind += 1
	end
	return ind
end
getgenv().getTableSize = getTableSize

local function getHotbar(tool)
	for i, v in (store.inventory.hotbar or {}) do
		if v.item and v.item.tool == tool then
			return i - 1
		end
	end
	return nil
end
getgenv().getHotbar = getHotbar

local function hotbarSwitch(slot)
	if slot and store.inventory.hotbarSlot ~= slot then
		bedwars.Store:dispatch({
			type = 'InventorySelectHotbarSlot',
			slot = slot
		})
		vapeEvents.InventoryChanged.Event:Wait()
		return true
	end
	return false
end
getgenv().hotbarSwitch = hotbarSwitch

local function isFriend(plr, recolor)
	if vape.Categories.Friends.Options['Use friends'].Enabled then
		local friend = table.find(vape.Categories.Friends.ListEnabled, plr.Name) and true
		if recolor then
			friend = friend and vape.Categories.Friends.Options['Recolor visuals'].Enabled
		end
		return friend
	end
	return nil
end

local function isTarget(plr)
	return table.find(vape.Categories.Targets.ListEnabled, plr.Name) and true
end

local function notif(...) return
	vape:CreateNotification(...)
end
getgenv().notif = notif

local function removeTags(str)
	str = str:gsub('<br%s*/>', '\n')
	return (str:gsub('<[^<>]->', ''))
end
getgenv().removeTags = removeTags

local function roundPos(vec)
	return Vector3.new(math.round(vec.X / 3) * 3, math.round(vec.Y / 3) * 3, math.round(vec.Z / 3) * 3)
end
getgenv().roundPos = roundPos

local function switchItem(tool, delayTime)
	delayTime = delayTime or 0.05
	local check = lplr.Character and lplr.Character:FindFirstChild('HandInvItem') or nil
	if check and check.Value ~= tool and tool.Parent ~= nil then
		task.spawn(function()
			bedwars.Handler:Get('SetInvItem'):Fire('CallServerAsync', {hand = tool})
		end)
		check.Value = tool
		if delayTime > 0 then
			task.wait(delayTime)
		end
		return true
	end
end
getgenv().switchItem = switchItem

local function waitForChildOfType(obj, name, timeout, prop)
	local check, returned = tick() + timeout
	repeat
		returned = prop and obj[name] or obj:FindFirstChildOfClass(name)
		if returned and returned.Name ~= 'UpperTorso' or check < tick() then
			break
		end
		task.wait()
	until false
	return returned
end

local frictionTable, oldfrict = {}, {}
local frictionConnection
local frictionState

local function modifyVelocity(v)
	if v:IsA('BasePart') and v.Name ~= 'HumanoidRootPart' and not oldfrict[v] then
		oldfrict[v] = v.CustomPhysicalProperties or 'none'
		v.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
	end
end

local function updateVelocity(force)
	local newState = getTableSize(frictionTable) > 0
	if frictionState ~= newState or force then
		if frictionConnection then
			frictionConnection:Disconnect()
		end
		if newState then
			if entitylib.isAlive then
				for _, v in entitylib.character.Character:GetDescendants() do
					modifyVelocity(v)
				end
				frictionConnection = entitylib.character.Character.DescendantAdded:Connect(modifyVelocity)
			end
		else
			for i, v in oldfrict do
				i.CustomPhysicalProperties = v ~= 'none' and v or nil
			end
			table.clear(oldfrict)
		end
	end
	frictionState = newState
end

local kitorder = {
	hannah = 5,
	spirit_assassin = 4,
	dasher = 3,
	jade = 2,
	regent = 1
}

local sortmethods = {
	Damage = function(a, b)
		return a.Entity.Character:GetAttribute('LastDamageTakenTime') < b.Entity.Character:GetAttribute('LastDamageTakenTime')
	end,
	Threat = function(a, b)
		return getStrength(a.Entity) > getStrength(b.Entity)
	end,
	Kit = function(a, b)
		return (a.Entity.Player and kitorder[a.Entity.Player:GetAttribute('PlayingAsKits')] or 0) > (b.Entity.Player and kitorder[b.Entity.Player:GetAttribute('PlayingAsKits')] or 0)
	end,
	Health = function(a, b)
		return a.Entity.Health < b.Entity.Health
	end,
	Angle = function(a, b)
		local selfrootpos = entitylib.character.RootPart.Position
		local localfacing = entitylib.character.RootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
		local direction = (a.Entity.RootPart.Position - selfrootpos) * Vector3.new(1, 0, 1)
		local direction2 = (b.Entity.RootPart.Position - selfrootpos) * Vector3.new(1, 0, 1)
		local angle = direction.Magnitude > 0 and math.acos(math.clamp(localfacing:Dot(direction.Unit), -1, 1)) or 0
		local angle2 = direction2.Magnitude > 0 and math.acos(math.clamp(localfacing:Dot(direction2.Unit), -1, 1)) or 0
		return angle < angle2
	end,
	Mouse = function(a, b)
		local mouse = lplr:GetMouse()
		local origin = Vector2.new(mouse.X, mouse.Y)

		local posa, visa = gameCamera:WorldToScreenPoint(a.Entity.RootPart.Position)
		local posb, visb = gameCamera:WorldToScreenPoint(b.Entity.RootPart.Position)
		local dista = visa and (Vector2.new(posa.X, posa.Y) - origin).Magnitude or math.huge
        local distb = visb and (Vector2.new(posb.X, posb.Y) - origin).Magnitude or math.huge
        return (dista == dista and dista or math.huge) < (distb == distb and distb or math.huge)
	end
}
getgenv().sortmethods = sortmethods
local getBlockHits
local function getBlockDistance(a)
	local pos = (entitylib.isAlive and (entitylib.character.RootPart.Position - Vector3.new(0, 1, 0)) or Vector3.zero)
	return (pos - Vector3.new(a.Position.X, pos.Y, a.Position.Z)).Magnitude
end

local breakmethods = {
	Health = function(a, b)
		return getBlockHits(a, b)
	end,
	Distance = function(a, b)
		return getBlockDistance(a) + getBlockHits(a, b) * 0.01
	end
}

run(function()
	local oldstart = entitylib.start
	local function customEntity(ent)
		-- Allow hitable potion/inventory entities while still skipping most inventory-entities
		if ent:HasTag('inventory-entity') and not ent:HasTag('Monster') and not ent:HasTag('trainingRoomDummy') then
			local nameLower = (ent.Name or ''):lower()
			-- Skip obvious non-useful entities like falcons/pets entirely
			if nameLower:find('falcon') or nameLower:find('pet') then
				return
			end
			-- detect likely potion entities by checking descendant names for 'potion' or 'speed'
			local function isPotionEntity(e)
				for _,d in pairs(e:GetDescendants()) do
					local dn = (d.Name or ''):lower()
					if dn:find('potion') or dn:find('pot') or dn:find('speed') or dn:find('thrown') then
						return true
					end
				end
				return false
			end
			if not isPotionEntity(ent) then
				return
			end
		end

		entitylib.addEntity(ent, nil, ent:HasTag('Drone') and function(self)
			local droneplr = playersService:GetPlayerByUserId(self.Character:GetAttribute('PlayerUserId'))
			return not droneplr or lplr:GetAttribute('Team') ~= droneplr:GetAttribute('Team')
		end or function(self)
			return lplr:GetAttribute('Team') ~= self.Character:GetAttribute('Team')
		end)
	end

	entitylib.start = function()
		oldstart()
		if entitylib.Running then
			for _, ent in collectionService:GetTagged('entity') do
				customEntity(ent)
			end
			table.insert(entitylib.Connections, collectionService:GetInstanceAddedSignal('entity'):Connect(customEntity))
			table.insert(entitylib.Connections, collectionService:GetInstanceRemovedSignal('entity'):Connect(function(ent)
				entitylib.removeEntity(ent)
			end))
		end
	end

	entitylib.addPlayer = function(plr)
		if plr.Character then
			entitylib.refreshEntity(plr.Character, plr)
		end
		entitylib.PlayerConnections[plr] = {
			plr.CharacterAdded:Connect(function(char)
				entitylib.refreshEntity(char, plr)
			end),
			plr.CharacterRemoving:Connect(function(char)
				entitylib.removeEntity(char, plr == lplr)
			end),
			plr:GetAttributeChangedSignal('Team'):Connect(function()
				for _, v in entitylib.List do
					if v.Targetable ~= entitylib.targetCheck(v) then
						entitylib.refreshEntity(v.Character, v.Player)
					end
				end

				if plr == lplr then
					entitylib.start()
				else
					entitylib.refreshEntity(plr.Character, plr)
				end
			end)
		}
	end

	entitylib.addEntity = function(char, plr, teamfunc)
		if not char then return end
		entitylib.EntityThreads[char] = task.spawn(function()
			local hum, humrootpart, head
			if plr then
				hum = waitForChildOfType(char, 'Humanoid', 10)
				humrootpart = hum and waitForChildOfType(hum, 'RootPart', workspace.StreamingEnabled and 9e9 or 10, true)
				head = char:WaitForChild('Head', 10) or humrootpart
			else
				hum = {HipHeight = 0.5}
				humrootpart = waitForChildOfType(char, 'PrimaryPart', 10, true)
				head = humrootpart
			end
			local updateobjects = plr and plr ~= lplr and {
				char:WaitForChild('ArmorInvItem_0', 5),
				char:WaitForChild('ArmorInvItem_1', 5),
				char:WaitForChild('ArmorInvItem_2', 5),
				char:WaitForChild('HandInvItem', 5)
			} or {}

			if hum and humrootpart then
				local entity = {
					Connections = {},
					Character = char,
					Health = (char:GetAttribute('Health') or 100) + getShieldAttribute(char),
					Head = head,
					Humanoid = hum,
					HumanoidRootPart = humrootpart,
					HipHeight = hum.HipHeight + (humrootpart.Size.Y / 2) + (hum.RigType == Enum.HumanoidRigType.R6 and 2 or 0),
					Jumps = 0,
					JumpTick = tick(),
					Jumping = false,
					LandTick = tick(),
					MaxHealth = char:GetAttribute('MaxHealth') or 100,
					NPC = plr == nil,
					Player = plr,
					RootPart = humrootpart,
					TeamCheck = teamfunc
				}

				if plr == lplr then
					entity.AirTime = tick()
					entitylib.character = entity
					entitylib.isAlive = true
					entitylib.Events.LocalAdded:Fire(entity)
					table.insert(entitylib.Connections, char.AttributeChanged:Connect(function(attr)
						vapeEvents.AttributeChanged:Fire(attr)
					end))
				else
					entity.Targetable = entitylib.targetCheck(entity)

					for _, v in entitylib.getUpdateConnections(entity) do
						table.insert(entity.Connections, v:Connect(function()
							entity.Health = (char:GetAttribute('Health') or 100) + getShieldAttribute(char)
							entity.MaxHealth = char:GetAttribute('MaxHealth') or 100
							entitylib.Events.EntityUpdated:Fire(entity)
						end))
					end

					for _, v in updateobjects do
						table.insert(entity.Connections, v:GetPropertyChangedSignal('Value'):Connect(function()
							task.delay(0.1, function()
								if bedwars.getInventory then
									store.inventories[plr] = bedwars.getInventory(plr)
									entitylib.Events.EntityUpdated:Fire(entity)
								end
							end)
						end))
					end

					if plr then
						local anim = char:FindFirstChild('Animate')
						if anim then
							pcall(function()
								anim = anim.jump:FindFirstChildWhichIsA('Animation').AnimationId
								table.insert(entity.Connections, hum.Animator.AnimationPlayed:Connect(function(playedanim)
									if playedanim.Animation.AnimationId == anim then
										entity.JumpTick = tick()
										entity.Jumps += 1
										entity.LandTick = tick() + 1
										entity.Jumping = entity.Jumps > 1
									end
								end))
							end)
						end

						task.delay(0.1, function()
							if bedwars.getInventory then
								store.inventories[plr] = bedwars.getInventory(plr)
							end
						end)
					end
					table.insert(entitylib.List, entity)
					entitylib.Events.EntityAdded:Fire(entity)
				end

				table.insert(entity.Connections, char.ChildRemoved:Connect(function(part)
					if part == humrootpart or part == hum or part == head then
						if part == humrootpart and hum.RootPart then
							humrootpart = hum.RootPart
							entity.RootPart = hum.RootPart
							entity.HumanoidRootPart = hum.RootPart
							return
						end
						entitylib.removeEntity(char, plr == lplr)
					end
				end))
			end
			entitylib.EntityThreads[char] = nil
		end)
	end

	entitylib.getUpdateConnections = function(ent)
		local char = ent.Character
		local tab = {
			char:GetAttributeChangedSignal('Health'),
			char:GetAttributeChangedSignal('MaxHealth'),
			{
				Connect = function()
					ent.Friend = ent.Player and isFriend(ent.Player) or nil
					ent.Target = ent.Player and isTarget(ent.Player) or nil
					return {Disconnect = function() end}
				end
			}
		}

		if ent.Player then
			table.insert(tab, ent.Player:GetAttributeChangedSignal('PlayingAsKits'))
		end

		for name, val in char:GetAttributes() do
			if name:find('Shield') and type(val) == 'number' then
				table.insert(tab, char:GetAttributeChangedSignal(name))
			end
		end

		return tab
	end

	entitylib.targetCheck = function(ent)
		if ent.TeamCheck then
			return ent:TeamCheck()
		end
		if ent.NPC then return true end
		if isFriend(ent.Player) then return false end
		if not select(2, whitelist:get(ent.Player)) then return false end
		return lplr:GetAttribute('Team') ~= ent.Player:GetAttribute('Team')
	end
	vape:Clean(entitylib.Events.LocalAdded:Connect(updateVelocity))
end)
entitylib.start()

local calculatePath
run(function()
	local KnitInit, Knit
	repeat
		KnitInit, Knit = pcall(function()
			return debug.getupvalue(require(lplr.PlayerScripts.TS.knit).setup, 9)
		end)
		if KnitInit then break end
		task.wait()
	until KnitInit

	if not debug.getupvalue(Knit.Start, 1) then
		repeat task.wait() until debug.getupvalue(Knit.Start, 1)
	end

	local Flamework = require(replicatedStorage['rbxts_include']['node_modules']['@flamework'].core.out).Flamework
	local InventoryUtil = require(replicatedStorage.TS.inventory['inventory-util']).InventoryUtil
	local Remotes = require(game:GetService("ReplicatedStorage").TS.remotes).default

	local Client = Remotes.Client
	local OldGet, OldBreak, OldHit = Client.Get

	local RemoteHandler = {} -- thanks lr <3
	RemoteHandler.CachedRemotes = {}
	RemoteHandler.__index = RemoteHandler

	local RemoteDefinitionConstruct, RemotesInConstruct = next(getupvalue(getrawmetatable(Remotes.Server).Get, 1))
	local GlobalMiddleware = RemoteDefinitionConstruct and getupvalue(RemoteDefinitionConstruct.globalMiddleware[2], 1)
	if not GlobalMiddleware or typeof(GlobalMiddleware) ~= "table" then
		notif('Exhibition', 'Failed to load ratelimits, report this to the discord.', 30, 'alert')
	end

	function RemoteHandler.Get(self, RemoteID: string)
		if RemoteHandler.CachedRemotes[RemoteID] then
			return RemoteHandler.CachedRemotes[RemoteID]
		end

		local Remote = {}
		setmetatable(Remote, RemoteHandler)

		Remote.ID = RemoteID
		Remote.RequestsInLastMinute = 0
		Remote.MaxRequestsPerMinute = Remote:GetRateLimit()
		Remote.LastRateLimitReset = 0
		
		local Success, AttempedRemote = pcall(Client.Get, Client, Remote.ID)
		Remote.Success = Success
		Remote.Remote = AttempedRemote

		if not Success or not Remote.Remote then
			notif('Exhibition', `Tried to Get remote {Remote.ID}, remote is invalid`, 15, 'alert')
			Remote.Remote = nil
		end

		RemoteHandler.CachedRemotes[RemoteID] = Remote
		return Remote
	end

	local lastNotify = 0
	function RemoteHandler:Fire(Method: string?, ...)
		local Remote = self.Remote
		if not self.Success or not Remote then
			if tick() - lastNotify > 0.5 then
				lastNotify = tick()
				notif('Cat', `Tried to Fire remote {Remote.ID}, remote is invalid`, 10, 'alert')
			end
			return {
				andThen = function() end
			}
		end

		if (os.clock() - self.LastRateLimitReset) >= 60 then
			self:ResetRateLimit()
		end

		if self:GetCurrentRequests() >= self:GetRateLimit() then
			if tick() - lastNotify > 0.5 then
				lastNotify = tick()
				notif('Exhibition', `{self.ID} has hit its rate limit of {self.MaxRequestsPerMinute} requests per min`, 15, 'alert')
			end
			return {andThen = function() end}
		end

		self:IncrementRequests()
		local CallingFunction = (Method and Remote[Method]) or (Remote.CallServer or Remote.CallServerAsync or Remote.SendToServer)
		if CallingFunction then
			return CallingFunction(Remote, ...)
		end

		return
	end

	function RemoteHandler:ResetRateLimit()
		self.RequestsInLastMinute = 0
		self.LastRateLimitReset = os.clock()
	end

	function RemoteHandler:GetCurrentRequests()
		return self.RequestsInLastMinute
	end

	function RemoteHandler:IncrementRequests()
		self.RequestsInLastMinute = self.RequestsInLastMinute + 1
	end

	function RemoteHandler:GetRateLimit()
		local RemoteName: string = self.ID
		if self.CachedRemotes[RemoteName] then
			return self.CachedRemotes[RemoteName].MaxRequestsPerMinute
		end

		if not GlobalMiddleware then
			return 300
		end

		local GlobalFind = GlobalMiddleware[RemoteName]
		local RateLimitValue: number = (typeof(GlobalFind) ~= "number" and 300) or GlobalFind

		if not GlobalFind then
			local TargetRemote = RemotesInConstruct[RemoteName]
			local RemoteRateLimit = (TargetRemote and TargetRemote.ServerMiddleware)
			if RemoteRateLimit and typeof(RemoteRateLimit) == "table" then
				for i,v in RemoteRateLimit do
					if typeof(v) == "function" and (#getupvalues(v) >= 6 and tostring(getupvalue(v, 6)):find("Request limit")) then
						local Value: number = getupvalue(v, 3)
						RateLimitValue = (typeof(Value) == "number" and Value) or RateLimitValue
						break
					end
				end
			end
		end
		
		return RateLimitValue
	end

	bedwars = setmetatable({
		AbilityController = Flamework.resolveDependency('@easy-games/game-core:client/controllers/ability/ability-controller@AbilityController'),
		AnimationType = require(replicatedStorage.TS.animation['animation-type']).AnimationType,
		AnimationUtil = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out['shared'].util['animation-util']).AnimationUtil,
		AdetundeUpgradeMeta = require(replicatedStorage.TS.games.bedwars.items['frosty-hammer']['frosty-hammer-upgrades']).FrostyHammerUpgradeMeta,
		AppController = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out.client.controllers['app-controller']).AppController,
		BedBreakEffectMeta = require(replicatedStorage.TS.locker['bed-break-effect']['bed-break-effect-meta']).BedBreakEffectMeta,
		BedwarsKitMeta = require(replicatedStorage.TS.games.bedwars.kit['bedwars-kit-meta']).BedwarsKitMeta,
		BlockBreaker = Knit.Controllers.BlockBreakController.blockBreaker,
		BlockController = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['block-engine'].out).BlockEngine,
		BlockEngine = require(lplr.PlayerScripts.TS.lib['block-engine']['client-block-engine']).ClientBlockEngine,
		BlockPlacer = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['block-engine'].out.client.placement['block-placer']).BlockPlacer,
		BowConstantsTable = debug.getupvalue(Knit.Controllers.ProjectileController.enableBeam, 8),
		BlockSelector = require(replicatedStorage.rbxts_include.node_modules['@easy-games']['block-engine'].out.client.select['block-selector']).BlockSelector,
		BlockSelectorMode = require(replicatedStorage.rbxts_include.node_modules['@easy-games']['block-engine'].out.client.select['block-selector']).BlockSelectorMode,
		ClickHold = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out.client.ui.lib.util['click-hold']).ClickHold,
		Client = Client,
		ClientConstructor = require(replicatedStorage['rbxts_include']['node_modules']['@rbxts'].net.out.client),
		ClientDamageBlock = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['block-engine'].out.shared.remotes).BlockEngineRemotes.Client,
		CombatConstant = require(replicatedStorage.TS.combat['combat-constant']).CombatConstant,
		DamageIndicator = Knit.Controllers.DamageIndicatorController.spawnDamageIndicator,
		DefaultKillEffect = require(lplr.PlayerScripts.TS.controllers.global.locker['kill-effect'].effects['default-kill-effect']),
		EmoteType = require(replicatedStorage.TS.locker.emote['emote-type']).EmoteType,
		EmoteMeta = require(replicatedStorage.TS.locker.emote['emote-meta']).EmoteMeta,
		EnchantMeta = require(replicatedStorage.TS.enchant['enchant-meta']).EnchantMeta,
		GameAnimationUtil = require(replicatedStorage.TS.animation['animation-util']).GameAnimationUtil,
		getItemSkinMeta = require(replicatedStorage.TS.games.bedwars['item-skin']['item-skin-meta']).getItemSkinMeta,
		getIcon = function(item, showinv)
			local itemmeta = bedwars.ItemMeta[item.itemType]
			return itemmeta and showinv and itemmeta.image or ''
		end,
		getInventory = function(plr)
			local suc, res = pcall(function()
				return InventoryUtil.getInventory(plr)
			end)
			return suc and res or {
				items = {},
				armor = {}
			}
		end,
		Handler = RemoteHandler,
		HudAliveCount = require(lplr.PlayerScripts.TS.controllers.global['top-bar'].ui.game['hud-alive-player-counts']).HudAlivePlayerCounts,
		NotificationController = Flamework.resolveDependency('@easy-games/game-core:client/controllers/notification-controller@NotificationController'),
		ItemMeta = debug.getupvalue(require(replicatedStorage.TS.item['item-meta']).getItemMeta, 1),
		KillEffectMeta = require(replicatedStorage.TS.locker['kill-effect']['kill-effect-meta']).KillEffectMeta,
		KillFeedController = Flamework.resolveDependency('client/controllers/game/kill-feed/kill-feed-controller@KillFeedController'),
		ItemSkinType = require(replicatedStorage.TS.games.bedwars['item-skin']['item-skin-types']).ItemSkinType,
		Knit = Knit,
		KnockbackUtil = require(replicatedStorage.TS.damage['knockback-util']).KnockbackUtil,
		MageKitUtil = require(replicatedStorage.TS.games.bedwars.kit.kits.mage['mage-kit-util']).MageKitUtil,
		NametagController = Knit.Controllers.NametagController,
		PartyController = Flamework.resolveDependency('@easy-games/lobby:client/controllers/party-controller@PartyController'),
		ProjectileMeta = require(replicatedStorage.TS.projectile['projectile-meta']).ProjectileMeta,
		QueryUtil = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out).GameQueryUtil,
		QueueCard = require(lplr.PlayerScripts.TS.controllers.global.queue.ui['queue-card']).QueueCard,
		QueueMeta = require(replicatedStorage.TS.game['queue-meta']).QueueMeta,
		SoundList = require(replicatedStorage.TS.sound['game-sound']).GameSound,
		SettingsMeta = require(replicatedStorage.TS.settings['settings-meta']).SettingMeta,
		RankMeta = require(replicatedStorage.TS.rank['rank-meta']).RankMeta,
		Roact = require(replicatedStorage['rbxts_include']['node_modules']['@rbxts']['roact'].src),
		RuntimeLib = require(replicatedStorage['rbxts_include'].RuntimeLib),
		StatusEffectUtil = require(replicatedStorage.TS['status-effect']['status-effect-util']).StatusEffectUtil,
		StatusEffectMeta = require(replicatedStorage.TS['status-effect']['status-effect-type']).StatusEffectType,
		SoundList = require(replicatedStorage.TS.sound['game-sound']).GameSound,
		SharedConstants = require(replicatedStorage.TS['shared-constants']).CpsConstants,
		AudioManager = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out).AudioManager,
		Store = require(lplr.PlayerScripts.TS.ui.store).ClientStore,
		TeamUpgradeMeta = debug.getupvalue(require(replicatedStorage.TS.games.bedwars['team-upgrade']['team-upgrade-meta']).getTeamUpgradeMetaForQueue, 2),
		UILayers = require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out).UILayers,
		VisualizerUtils = require(lplr.PlayerScripts.TS.lib.visualizer['visualizer-utils']).VisualizerUtils,
		WeldTable = require(replicatedStorage.TS.util['weld-util']).WeldUtil,
		WinEffectMeta = require(replicatedStorage.TS.locker['win-effect']['win-effect-meta']).WinEffectMeta,
		ZapNetworking = require(lplr.PlayerScripts.TS.lib.network)
	}, {
		__index = function(self, ind)
			rawset(self, ind, Knit.Controllers[ind])
			return rawget(self, ind)
		end
	})
	store.enchants = setmetatable({}, {
		__index = function(self, plr)
			return {
				async = function()
					if plr and plr.Character then
						for i in plr.Character:GetAttributes() do
							if i:find('StatusEffect_') and not i:find('_stacks') then
								local name = bedwars.StatusEffectMeta[({i:gsub('StatusEffect_', '')})[1]]
								if bedwars.StatusEffectMeta[name] then
									name = bedwars.StatusEffectMeta[name]
									for num = 1, 3 do
										name = name:gsub(`_{num}`, '')
									end

									if bedwars.EnchantMeta[name] then
										return bedwars.EnchantMeta[name].image
									end
								end
							end
						end
					end
					return nil
				end,
			}
		end
	})
	getgenv().store = store
	getgenv().bedwars = bedwars

	OldBreak = bedwars.BlockController.isBlockBreakable
	OldHit = bedwars.BlockBreaker.hitBlock

-- Client.Get hook
local OldGet = bedwars.Client.Get
bedwars.Client.Get = function(self, remoteName)
	if not remoteName then
		return nil
	end
	local success, call = pcall(function()
		return OldGet(self, remoteName)
	end)
	if not success then
		return nil
	end

	if remoteName == 'SwordHit' then
		return {
			instance = call.instance,
			SendToServer = function(_, attackTable, ...)
				local selfpos = attackTable.validate.selfPosition.value
				local targetpos = attackTable.validate.targetPosition.value
				store.attackReach = ((selfpos - targetpos).Magnitude * 100) // 1 / 100
				store.attackReachUpdate = tick() + 1

				if Reach.Enabled or HitBoxes.Enabled then
					attackTable.validate.raycast = attackTable.validate.raycast or {}
					attackTable.validate.selfPosition.value += CFrame.lookAt(selfpos, targetpos).LookVector * math.max((selfpos - targetpos).Magnitude - 14.399, 0)
				end

				return call:SendToServer(attackTable, ...)
			end
		}
	elseif remoteName == 'StepOnSnapTrap' and TrapDisabler.Enabled then
		return {SendToServer = function() end}
	end

	return call
end


	--[[bedwars.BlockController.isBlockBreakable = function(self, breakTable, plr)
		local obj = bedwars.BlockController:getStore():getBlockAt(breakTable.blockPosition)

		if obj and obj.Name == 'bed' then
			for _, plr in playersService:GetPlayers() do
				if obj:GetAttribute('Team'..(plr:GetAttribute('Team') or 0)..'NoBreak') and not select(2, whitelist:get(plr)) then
					return false
				end
			end
		end

		return OldBreak(self, breakTable, plr)
	end]]
	bedwars.BlockBreaker.hitBlock = function(...)
        store.lastHit = tick()
        return OldHit(...)
    end

	local cache, blockhealthbar = {}, {blockHealth = -1, breakingBlockPosition = Vector3.zero}
	store.blockPlacer = bedwars.BlockPlacer.new(bedwars.BlockEngine, 'wool_white')

	local function getBlockHealth(block, blockpos)
		local blockdata = bedwars.BlockController:getStore():getBlockData(blockpos)
		return (blockdata and (blockdata:GetAttribute('1') or blockdata:GetAttribute('Health')) or block:GetAttribute('Health'))
	end

	getBlockHits = function(block, blockpos)
		if not block then return 0 end
		local breaktype = bedwars.ItemMeta[block.Name].block.breakType
		local tool = store.tools[breaktype]
		tool = tool and bedwars.ItemMeta[tool.itemType].breakBlock[breaktype] or 2
		return getBlockHealth(block, bedwars.BlockController:getBlockPosition(blockpos)) / tool
	end

	--[[
		Pathfinding using a luau version of dijkstra's algorithm
		Source: https://stackoverflow.com/questions/39355587/speeding-up-dijkstras-algorithm-to-solve-a-3d-maze
	]]
	local function calculatePath(target, blockpos)
		if cache[blockpos] then
			return unpack(cache[blockpos])
		end
		local visited, unvisited, distances, air, path = {}, {{0, blockpos}}, {[blockpos] = 0}, {}, {}

		for _ = 1, 10000 do
			local _, node = next(unvisited)
			if not node then break end
			table.remove(unvisited, 1)
			visited[node[2]] = true

			for _, side in sides do
				side = node[2] + side
				if visited[side] then continue end

				local block = getPlacedBlock(side)
				if not block or block:GetAttribute('NoBreak') or block == target then
					if not block then
						air[node[2]] = true
					end
					continue
				end

				local curdist = getBlockHits(block, side) + node[1]
				if curdist < (distances[side] or math.huge) then
					table.insert(unvisited, {curdist, side})
					distances[side] = curdist
					path[side] = node[2]
				end
			end
		end

		local pos, cost = nil, math.huge
		for node in air do
			if distances[node] < cost then
				pos, cost = node, distances[node]
			end
		end

		if pos then
			cache[blockpos] = {
				pos,
				cost,
				path
			}
			return pos, cost, path
		end
	end

	bedwars.placeBlock = function(pos, item)
		if getItem(item) then
			store.blockPlacer.blockType = item
			return store.blockPlacer:placeBlock(bedwars.BlockController:getBlockPosition(pos))
		end
	end

	bedwars.breakBlock = function(block, effects, anim, customHealthbar)
		if lplr:GetAttribute('DenyBlockBreak') or not entitylib.isAlive or InfiniteFly.Enabled then return end
		local handler = bedwars.BlockController:getHandlerRegistry():getHandler(block.Name)
		local cost, pos, target, path = math.huge

		for _, v in (handler and handler:getContainedPositions(block) or {block.Position / 3}) do
			local dpos, dcost, dpath = calculatePath(block, v * 3)
			if dpos and dcost < cost then
				cost, pos, target, path = dcost, dpos, v * 3, dpath
			end
		end

		if pos then
			if (entitylib.character.RootPart.Position - pos).Magnitude > 30 then return end
			local dblock, dpos = getPlacedBlock(pos)
			if not dblock then return end

			if (workspace:GetServerTimeNow() - bedwars.SwordController.lastAttack) > 0.4 then
				local breaktype = bedwars.ItemMeta[dblock.Name].block.breakType
				local tool = store.tools[breaktype]
				if tool then
					switchItem(tool.tool)
				end
			end

			if blockhealthbar.blockHealth == -1 or dpos ~= blockhealthbar.breakingBlockPosition then
				blockhealthbar.blockHealth = getBlockHealth(dblock, dpos)
				blockhealthbar.breakingBlockPosition = dpos
			end

			bedwars.ClientDamageBlock:Get('DamageBlock'):CallServerAsync({
				blockRef = {blockPosition = dpos},
				hitPosition = pos,
				hitNormal = Vector3.FromNormalId(Enum.NormalId.Top)
			}):andThen(function(result)
				if result then
					if result == 'cancelled' then
						store.damageBlockFail = tick() + 1
						return
					end

					if effects then
						local blockdmg = (blockhealthbar.blockHealth - (result == 'destroyed' and 0 or getBlockHealth(dblock, dpos)))
						customHealthbar = customHealthbar or bedwars.BlockBreaker.updateHealthbar
						customHealthbar(bedwars.BlockBreaker, {blockPosition = dpos}, blockhealthbar.blockHealth, dblock:GetAttribute('MaxHealth'), blockdmg, dblock)
						blockhealthbar.blockHealth = math.max(blockhealthbar.blockHealth - blockdmg, 0)

						if blockhealthbar.blockHealth <= 0 then
							bedwars.BlockBreaker.breakEffect:playBreak(dblock.Name, dpos, lplr)
							if bedwars.BlockBreaker.healthbarMaid then
								bedwars.BlockBreaker.healthbarMaid:DoCleaning()
							end
							blockhealthbar.breakingBlockPosition = Vector3.zero
						else
							bedwars.BlockBreaker.breakEffect:playHit(dblock.Name, dpos, lplr)
						end
					end

					if anim then
						local animation = bedwars.AnimationUtil:playAnimation(lplr, bedwars.BlockController:getAnimationController():getAssetId(1))
						bedwars.ViewmodelController:playAnimation(15)
						task.wait(0.3)
						animation:Stop()
						animation:Destroy()
					end
				end
			end)

			if effects then
				return pos, path, target
			end
		end
	end

	for _, v in Enum.NormalId:GetEnumItems() do
		table.insert(sides, Vector3.FromNormalId(v) * 3)
	end

	local function updateStore(new, old)
		if new.Bedwars ~= old.Bedwars then
			store.equippedKit = new.Bedwars.kit ~= 'none' and new.Bedwars.kit or ''
		end

		if new.Game ~= old.Game then
			store.matchState = new.Game.matchState
			store.queueType = new.Game.queueType or 'bedwars_test'
		end

		if new.Inventory ~= old.Inventory then
			local newinv = (new.Inventory and new.Inventory.observedInventory or {inventory = {}})
			local oldinv = (old.Inventory and old.Inventory.observedInventory or {inventory = {}})
			store.inventory = newinv

			if newinv ~= oldinv then
				vapeEvents.InventoryChanged:Fire()
			end

			if newinv.inventory.items ~= oldinv.inventory.items then
				vapeEvents.InventoryAmountChanged:Fire()
				store.tools.sword = getSword()
				for _, v in {'stone', 'wood', 'wool'} do
					store.tools[v] = getTool(v)
				end
			end

			if newinv.inventory.hand ~= oldinv.inventory.hand then
				local currentHand, toolType = new.Inventory.observedInventory.inventory.hand, ''
				if currentHand then
					local handData = bedwars.ItemMeta[currentHand.itemType]
					toolType = handData.sword and 'sword' or handData.block and 'block' or currentHand.itemType:find('bow') and 'bow'
				end

				store.hand = {
					tool = currentHand and currentHand.tool,
					amount = currentHand and currentHand.amount or 0,
					toolType = toolType
				}
			end
		end
	end

	local storeChanged = bedwars.Store.changed:connect(updateStore)
	updateStore(bedwars.Store:getState(), {})

	for _, event in {'MatchEndEvent', 'EntityDeathEvent', 'BedwarsBedBreak', 'BalloonPopped', 'AngelProgress', 'GrapplingHookFunctions'} do
		if not vape.Connections then return end
		bedwars.Client:WaitFor(event):andThen(function(connection)
			vape:Clean(connection:Connect(function(...)
				vapeEvents[event]:Fire(...)
			end))
		end)
	end

	vape:Clean(bedwars.ZapNetworking.EntityDamageEventZap.On(function(...)
		vapeEvents.EntityDamageEvent:Fire({
			entityInstance = ...,
			damage = select(2, ...),
			damageType = select(3, ...),
			fromPosition = select(4, ...),
			fromEntity = select(5, ...),
			knockbackMultiplier = select(6, ...),
			knockbackId = select(7, ...),
			disableDamageHighlight = select(13, ...)
		})
	end))

	for _, event in {'PlaceBlockEvent', 'BreakBlockEvent'} do
		vape:Clean(bedwars.ZapNetworking[event..'Zap'].On(function(...)
			local data = {
				blockRef = {
					blockPosition = ...,
				},
				player = select(5, ...)
			}
			for i, v in cache do
				if ((data.blockRef.blockPosition * 3) - v[1]).Magnitude <= 30 then
					table.clear(v[3])
					table.clear(v)
					cache[i] = nil
				end
			end
			vapeEvents[event]:Fire(data)
		end))
	end

	store.blocks = collection('block', gui)
	store.shop = collection({'BedwarsItemShop', 'TeamUpgradeShopkeeper'}, gui, function(tab, obj)
		table.insert(tab, {
			Id = obj.Name,
			RootPart = obj,
			Shop = obj:HasTag('BedwarsItemShop'),
			Upgrades = obj:HasTag('TeamUpgradeShopkeeper')
		})
	end)
	store.enchant = collection({'enchant-table', 'broken-enchant-table'}, gui, nil, function(tab, obj, tag)
		if obj:HasTag('enchant-table') and tag == 'broken-enchant-table' then return end
		obj = table.find(tab, obj)
		if obj then
			table.remove(tab, obj)
		end
	end)

	local kills = sessioninfo:AddItem('Kills')
	local beds = sessioninfo:AddItem('Beds')
	local wins = sessioninfo:AddItem('Wins')
	local games = sessioninfo:AddItem('Games')

	local mapname = 'Unknown'
	sessioninfo:AddItem('Map', 0, function()
		return mapname
	end, false)

	task.delay(1, function()
		games:Increment()
	end)

	task.spawn(function()
		pcall(function()
			repeat task.wait() until store.matchState ~= 0 or vape.Loaded == nil
			if vape.Loaded == nil then return end
			mapname = workspace:WaitForChild('Map', 5):WaitForChild('Worlds', 5):GetChildren()[1].Name
			mapname = string.gsub(string.split(mapname, '_')[2] or mapname, '-', '') or 'Blank'
		end)
	end)

	vape:Clean(vapeEvents.BedwarsBedBreak.Event:Connect(function(bedTable)
		if bedTable.player and bedTable.player.UserId == lplr.UserId then
			beds:Increment()
		end
	end))

	vape:Clean(vapeEvents.MatchEndEvent.Event:Connect(function(winTable)
		if (bedwars.Store:getState().Game.myTeam or {}).id == winTable.winningTeamId or lplr.Neutral then
			wins:Increment()
		end
	end))

	vape:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
		local killer = playersService:GetPlayerFromCharacter(deathTable.fromEntity)
		local killed = playersService:GetPlayerFromCharacter(deathTable.entityInstance)
		if not killed or not killer then return end

		if killed ~= lplr and killer == lplr then
			kills:Increment()
		end
	end))

	task.spawn(function()
		repeat
			if entitylib.isAlive then
				entitylib.character.AirTime = entitylib.character.Humanoid.FloorMaterial ~= Enum.Material.Air and tick() or entitylib.character.AirTime
			end

			for _, v in entitylib.List do
				v.LandTick = math.abs(v.RootPart.Velocity.Y) < 0.1 and v.LandTick or tick()
				if (tick() - v.LandTick) > 0.2 and v.Jumps ~= 0 then
					v.Jumps = 0
					v.Jumping = false
				end
			end
			task.wait()
		until vape.Loaded == nil
	end)

	pcall(function()
		if getthreadidentity and setthreadidentity then
			local old = getthreadidentity()
			setthreadidentity(2)

			bedwars.Shop = require(replicatedStorage.TS.games.bedwars.shop['bedwars-shop']).BedwarsShop
			bedwars.ShopItems = debug.getupvalue(debug.getupvalue(bedwars.Shop.getShopItem, 1), 2)
			bedwars.Shop.getShopItem('iron_sword', lplr)

			setthreadidentity(old)
			store.shopLoaded = true
		else
			task.spawn(function()
				repeat
					task.wait(0.1)
				until vape.Loaded == nil or bedwars.AppController:isAppOpen('BedwarsItemShopApp')

				bedwars.Shop = require(replicatedStorage.TS.games.bedwars.shop['bedwars-shop']).BedwarsShop
				bedwars.ShopItems = debug.getupvalue(debug.getupvalue(bedwars.Shop.getShopItem, 1), 2)
				store.shopLoaded = true
			end)
		end
	end)

	vape:Clean(function()
		Client.Get = OldGet
		bedwars.BlockController.isBlockBreakable = OldBreak
		store.blockPlacer:disable()
		for _, v in vapeEvents do
			v:Destroy()
		end
		for _, v in cache do
			table.clear(v[3])
			table.clear(v)
		end
		table.clear(store.blockPlacer)
		table.clear(vapeEvents)
		table.clear(bedwars)
		table.clear(store)
		table.clear(cache)
		table.clear(sides)
		table.clear(remotes)
		storeChanged:disconnect()
		storeChanged = nil
	end)
end)

local function getFunctionRange(func)
	if gameengine.Custom then
		return nil
	end

	local last = false
	for _, v in debug.getconstants(func) do
		if v == 'maxActivationDistance' then
			last = true
		elseif last then
			return v and typeof(v) == 'number' and v or nil
		end
	end
	return nil
end
getgenv().getFunctionRange = getFunctionRange

for _, v in {'Jesus','Invisible', 'Waypoints', 'Wallhop','PlayerModel', 'AntiRagdoll', 'TriggerBot', 'SilentAim', 'AutoRejoin', 'Rejoin', 'Disabler', 'Timer', 'ServerHop', 'MouseTP', 'MurderMystery'} do
	vape:Remove(v)
end
run(function()
	local AimAssist
	local Targets
	local Sort
	local AimSpeed
	local Distance
	local AngleSlider
	local StrafeIncrease
	local KillauraTarget
	local ClickAim
	
	AimAssist = vape.Categories.Combat:CreateModule({
		Name = 'AimAssist',
		Function = function(callback)
			if callback then
				AimAssist:Clean(runService.Heartbeat:Connect(function(dt)
					if entitylib.isAlive and store.hand.toolType == 'sword' and ((not ClickAim.Enabled) or (tick() - bedwars.SwordController.lastSwing) < 0.4) then
						local ent = not KillauraTarget.Enabled and entitylib.EntityPosition({
							Range = Distance.Value,
							Part = 'RootPart',
							Wallcheck = Targets.Walls.Enabled,
							Players = Targets.Players.Enabled,
							NPCs = Targets.NPCs.Enabled,
							Sort = sortmethods[Sort.Value]
						}) or store.KillauraTarget
	
						if ent then
							local delta = (ent.RootPart.Position - entitylib.character.RootPart.Position)
							local localfacing = entitylib.character.RootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
							local angle = math.acos(localfacing:Dot((delta * Vector3.new(1, 0, 1)).Unit))
							if angle >= (math.rad(AngleSlider.Value) / 2) then return end
							targetinfo.Targets[ent] = tick() + 1
							local function isDesertPotEntity(e)
								local n = (e.Name or ''):lower()
								if n:find('desert') and n:find('pot') then return true end
								for _,d in pairs(e:GetDescendants()) do
									local dn = (d.Name or ''):lower()
									if dn:find('desert') and dn:find('pot') then return true end
								end
								return false
							end
							local targetPos = ent.RootPart.Position
							if isDesertPotEntity(ent) then
								targetPos = targetPos - Vector3.new(0, 1.5, 0)
							end
							gameCamera.CFrame = gameCamera.CFrame:Lerp(CFrame.lookAt(gameCamera.CFrame.p, targetPos), (AimSpeed.Value + (StrafeIncrease.Enabled and (inputService:IsKeyDown(Enum.KeyCode.A) or inputService:IsKeyDown(Enum.KeyCode.D)) and 10 or 0)) * dt)
						end
					end
				end))
			end
		end,
		Tooltip = 'Smoothly aims to closest valid target with sword'
	})
	Targets = AimAssist:CreateTargets({
		Players = true,
		Walls = true
	})
	local methods = {'Damage', 'Distance'}
	for i in sortmethods do
		if not table.find(methods, i) then
			table.insert(methods, i)
		end
	end
	Sort = AimAssist:CreateDropdown({
		Name = 'Target Mode',
		List = methods
	})
	AimSpeed = AimAssist:CreateSlider({
		Name = 'Aim Speed',
		Min = 1,
		Max = 20,
		Default = 6
	})
	Distance = AimAssist:CreateSlider({
		Name = 'Distance',
		Min = 1,
		Max = 30,
		Default = 30,
		Suffx = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	AngleSlider = AimAssist:CreateSlider({
		Name = 'Max angle',
		Min = 1,
		Max = 360,
		Default = 70
	})
	ClickAim = AimAssist:CreateToggle({
		Name = 'Click Aim',
		Default = true
	})
	KillauraTarget = AimAssist:CreateToggle({
		Name = 'Use killaura target'
	})
	StrafeIncrease = AimAssist:CreateToggle({Name = 'Strafe increase'})
end)
	
run(function()
	local AutoClicker
	local CPS
	local BlockCPS = {}
	local Thread
	
	local function AutoClick()
		if Thread then
			task.cancel(Thread)
		end
	
		Thread = task.delay(1 / 7, function()
			repeat
				if not bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) then
					local blockPlacer = bedwars.BlockPlacementController.blockPlacer
					if store.hand.toolType == 'block' and blockPlacer then
						if (workspace:GetServerTimeNow() - bedwars.BlockCpsController.lastPlaceTimestamp) >= ((1 / 12) * 0.5) then
							local mouseinfo = blockPlacer.clientManager:getBlockSelector():getMouseInfo(0)
							if mouseinfo and mouseinfo.placementPosition == mouseinfo.placementPosition then
								task.spawn(blockPlacer.placeBlock, blockPlacer, mouseinfo.placementPosition)
							end
						end
					elseif store.hand.toolType == 'sword' then
						bedwars.SwordController:swingSwordAtMouse()
					end
				end
	
				task.wait(1 / (store.hand.toolType == 'block' and BlockCPS or CPS).GetRandomValue())
			until not AutoClicker.Enabled
		end)
	end
	
	AutoClicker = vape.Categories.Combat:CreateModule({
		Name = 'AutoClicker',
		Function = function(callback)
			if callback then
				AutoClicker:Clean(inputService.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						AutoClick()
					end
				end))
	
				AutoClicker:Clean(inputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 and Thread then
						task.cancel(Thread)
						Thread = nil
					end
				end))
	
				if inputService.TouchEnabled then
					pcall(function()
						AutoClicker:Clean(lplr.PlayerGui.MobileUI['2'].MouseButton1Down:Connect(AutoClick))
						AutoClicker:Clean(lplr.PlayerGui.MobileUI['2'].MouseButton1Up:Connect(function()
							if Thread then
								task.cancel(Thread)
								Thread = nil
							end
						end))
					end)
				end
			else
				if Thread then
					task.cancel(Thread)
					Thread = nil
				end
			end
		end,
		Tooltip = 'Hold attack button to automatically click'
	})
	CPS = AutoClicker:CreateTwoSlider({
		Name = 'CPS',
		Min = 1,
		Max = 9,
		DefaultMin = 7,
		DefaultMax = 7
	})
	AutoClicker:CreateToggle({
		Name = 'Place Blocks',
		Default = true,
		Function = function(callback)
			if BlockCPS.Object then
				BlockCPS.Object.Visible = callback
			end
		end
	})
	BlockCPS = AutoClicker:CreateTwoSlider({
		Name = 'Block CPS',
		Min = 1,
		Max = 12,
		DefaultMin = 12,
		DefaultMax = 12,
		Darker = true
	})
end)
	
run(function()
	local old
	
	vape.Categories.Combat:CreateModule({
		Name = 'NoClickDelay',
		Function = function(callback)
			if callback then
				old = bedwars.SwordController.isClickingTooFast
				bedwars.SwordController.isClickingTooFast = function(self)
					self.lastSwing = os.clock()
					return false
				end
			else
				bedwars.SwordController.isClickingTooFast = old
			end
		end,
		Tooltip = 'Remove the CPS cap'
	})
end)
	
run(function()
	local Value
	
	Reach = vape.Categories.Combat:CreateModule({
		Name = 'Reach',
		Function = function(callback)
			bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE = callback and Value.Value + 2 or 14.4
		end,
		Tooltip = 'Extends attack reach'
	})
	Value = Reach:CreateSlider({
		Name = 'Range',
		Min = 0,
		Max = 18,
		Default = 18,
		Function = function(val)
			if Reach.Enabled then
				bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE = val + 2
			end
		end,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
end)
	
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
				Sprint:Clean(entitylib.Events.LocalAdded:Connect(function() 
					task.delay(0.1, function() 
						bedwars.SprintController:stopSprinting() 
					end) 
				end))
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
	local TriggerBot
	local CPS
	local rayParams = RaycastParams.new()
	
	TriggerBot = vape.Categories.Combat:CreateModule({
		Name = 'TriggerBot',
		Function = function(callback)
			if callback then
				repeat
					local doAttack = false
					if not bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) then
						if entitylib.isAlive and store.hand.toolType == 'sword' and bedwars.DaoController.chargingMaid == nil then
							local attackRange = bedwars.ItemMeta[store.hand.tool.Name].sword.attackRange
							rayParams.FilterDescendantsInstances = {lplr.Character}
	
							local unit = lplr:GetMouse().UnitRay
							local localPos = entitylib.character.RootPart.Position
							local rayRange = (attackRange or 14.4)
							local ray = bedwars.QueryUtil:raycast(unit.Origin, unit.Direction * 200, rayParams)
							if ray and (localPos - ray.Instance.Position).Magnitude <= rayRange then
								local limit = (attackRange)
								for _, ent in entitylib.List do
									doAttack = ent.Targetable and ray.Instance:IsDescendantOf(ent.Character) and (localPos - ent.RootPart.Position).Magnitude <= rayRange
									if doAttack then
										break
									end
								end
							end
	
							doAttack = doAttack or bedwars.SwordController:getTargetInRegion(attackRange or 3.8 * 3, 0)
							if doAttack then
								bedwars.SwordController:swingSwordAtMouse()
							end
						end
					end
	
					task.wait(doAttack and 1 / CPS.GetRandomValue() or 0.016)
				until not TriggerBot.Enabled
			end
		end,
		Tooltip = 'Automatically swings when hovering over a entity'
	})
	CPS = TriggerBot:CreateTwoSlider({
		Name = 'CPS',
		Min = 1,
		Max = 9,
		DefaultMin = 7,
		DefaultMax = 7
	})
end)

-- Client.Get hook
local OldGet = bedwars.Client.Get
bedwars.Client.Get = function(self, remoteName)
	-- Nil check for remoteName
	if not remoteName then
		return OldGet(self, remoteName)
	end
	
	local success, call = pcall(function()
		return OldGet(self, remoteName)
	end)
	
	if not success or not call then
		return OldGet(self, remoteName)
	end

	if remoteName == 'SwordHit' then
		return {
			instance = call.instance,
			SendToServer = function(_, attackTable, ...)
				-- Nil checks for attackTable
				if not attackTable or not attackTable.validate then
					return call:SendToServer(attackTable, ...)
				end
				
				local selfpos = attackTable.validate.selfPosition and attackTable.validate.selfPosition.value
				local targetpos = attackTable.validate.targetPosition and attackTable.validate.targetPosition.value
				
				if selfpos and targetpos then
					store.attackReach = ((selfpos - targetpos).Magnitude * 100) // 1 / 100
					store.attackReachUpdate = tick() + 1

					if Reach.Enabled or HitBoxes.Enabled then
						attackTable.validate.raycast = attackTable.validate.raycast or {}
						attackTable.validate.selfPosition.value += CFrame.lookAt(selfpos, targetpos).LookVector * math.max((selfpos - targetpos).Magnitude - 14.399, 0)
					end
				end

				return call:SendToServer(attackTable, ...)
			end
		}
	elseif remoteName == 'StepOnSnapTrap' and TrapDisabler.Enabled then
		return {SendToServer = function() end}
	end

	return call
end

	
run(function()
	local Velocity
	local Horizontal
	local Vertical
	local Chance
	local TargetCheck
	local rand, old = Random.new()
	
	Velocity = vape.Categories.Combat:CreateModule({
		Name = 'Velocity',
		Function = function(callback)
			if callback then
				old = bedwars.KnockbackUtil.applyKnockback
				bedwars.KnockbackUtil.applyKnockback = function(root, mass, dir, knockback, ...)
					if rand:NextNumber(0, 100) > Chance.Value then return end
					local check = (not TargetCheck.Enabled) or entitylib.EntityPosition({
						Range = 50,
						Part = 'RootPart',
						Players = true
					})
	
					if check then
						knockback = knockback or {}
						if Horizontal.Value == 0 and Vertical.Value == 0 then return end
						knockback.horizontal = (knockback.horizontal or 1) * (Horizontal.Value / 100)
						knockback.vertical = (knockback.vertical or 1) * (Vertical.Value / 100)
					end
					
					return old(root, mass, dir, knockback, ...)
				end
			else
				bedwars.KnockbackUtil.applyKnockback = old
			end
		end,
		Tooltip = 'Reduces knockback taken'
	})
	Horizontal = Velocity:CreateSlider({
		Name = 'Horizontal',
		Min = 0,
		Max = 100,
		Default = 0,
		Suffix = '%'
	})
	Vertical = Velocity:CreateSlider({
		Name = 'Vertical',
		Min = 0,
		Max = 100,
		Default = 0,
		Suffix = '%'
	})
	Chance = Velocity:CreateSlider({
		Name = 'Chance',
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
	TargetCheck = Velocity:CreateToggle({Name = 'Only when targeting'})
end)
	
local AntiFallDirection
run(function()
	local AntiFall
	local Mode
	local Material
	local Color
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true

	local function getLowGround()
		local mag = math.huge
		for _, pos in bedwars.BlockController:getStore():getAllBlockPositions() do
			pos = pos * 3
			if pos.Y < mag and not getPlacedBlock(pos + Vector3.new(0, 3, 0)) then
				mag = pos.Y
			end
		end
		return mag
	end

	AntiFall = vape.Categories.Blatant:CreateModule({
		Name = 'AntiFall',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.matchState ~= 0 or (not AntiFall.Enabled)
				if not AntiFall.Enabled then return end

				local pos, debounce = getLowGround(), tick()
				if pos ~= math.huge then
					AntiFallPart = Instance.new('Part')
					AntiFallPart.Size = Vector3.new(10000, 1, 10000)
					AntiFallPart.Transparency = 1 - Color.Opacity
					AntiFallPart.Material = Enum.Material[Material.Value]
					AntiFallPart.Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
					AntiFallPart.Position = Vector3.new(0, pos - 2, 0)
					AntiFallPart.CanCollide = Mode.Value == 'Collide'
					AntiFallPart.Anchored = true
					AntiFallPart.CanQuery = false
					AntiFallPart.Parent = workspace
					AntiFall:Clean(AntiFallPart)
					AntiFall:Clean(AntiFallPart.Touched:Connect(function(touched)
						if touched.Parent == lplr.Character and entitylib.isAlive and debounce < tick() then
							debounce = tick() + 0.1
							if Mode.Value == 'Normal' then
								local top = getNearGround()
								if top then
									local lastTeleport = lplr:GetAttribute('LastTeleported')
									local connection
									connection = runService.PreSimulation:Connect(function()
										if vape.Modules.Fly.Enabled or vape.Modules.InfiniteFly.Enabled or vape.Modules.LongJump.Enabled then
											connection:Disconnect()
											AntiFallDirection = nil
											return
										end

										if entitylib.isAlive and lplr:GetAttribute('LastTeleported') == lastTeleport then
											local delta = ((top - entitylib.character.RootPart.Position) * Vector3.new(1, 0, 1))
											local root = entitylib.character.RootPart
											AntiFallDirection = delta.Unit == delta.Unit and delta.Unit or Vector3.zero
											root.Velocity *= Vector3.new(1, 0, 1)
											rayCheck.FilterDescendantsInstances = {gameCamera, lplr.Character}
											rayCheck.CollisionGroup = root.CollisionGroup

											local ray = workspace:Raycast(root.Position, AntiFallDirection, rayCheck)
											if ray then
												for _ = 1, 10 do
													local dpos = roundPos(ray.Position + ray.Normal * 1.5) + Vector3.new(0, 3, 0)
													if not getPlacedBlock(dpos) then
														top = Vector3.new(top.X, pos.Y, top.Z)
														break
													end
												end
											end

											root.CFrame += Vector3.new(0, top.Y - root.Position.Y, 0)
											if not frictionTable.Speed then
												root.AssemblyLinearVelocity = (AntiFallDirection * getSpeed()) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
											end

											if delta.Magnitude < 1 then
												connection:Disconnect()
												AntiFallDirection = nil
											end
										else
											connection:Disconnect()
											AntiFallDirection = nil
										end
									end)
									AntiFall:Clean(connection)
								end
							elseif Mode.Value == 'Velocity' then
								entitylib.character.RootPart.Velocity = Vector3.new(entitylib.character.RootPart.Velocity.X, 100, entitylib.character.RootPart.Velocity.Z)
							end
						end
					end))
				end
			else
				AntiFallDirection = nil
			end
		end,
		Tooltip = 'Help\'s you with your Parkinson\'s\nPrevents you from falling into the void.'
	})
	Mode = AntiFall:CreateDropdown({
		Name = 'Move Mode',
		List = {'Normal', 'Collide', 'Velocity'},
		Function = function(val)
			if AntiFallPart then
				AntiFallPart.CanCollide = val == 'Collide'
			end
		end,
	Tooltip = 'Normal - Smoothly moves you towards the nearest safe point\nVelocity - Launches you upward after touching\nCollide - Allows you to walk on the part'
	})
	local materials = {'ForceField'}
	for _, v in Enum.Material:GetEnumItems() do
		if v.Name ~= 'ForceField' then
			table.insert(materials, v.Name)
		end
	end
	Material = AntiFall:CreateDropdown({
		Name = 'Material',
		List = materials,
		Function = function(val)
			if AntiFallPart then
				AntiFallPart.Material = Enum.Material[val]
			end
		end
	})
	Color = AntiFall:CreateColorSlider({
		Name = 'Color',
		DefaultOpacity = 0.5,
		Function = function(h, s, v, o)
			if AntiFallPart then
				AntiFallPart.Color = Color3.fromHSV(h, s, v)
				AntiFallPart.Transparency = 1 - o
			end
		end
	})
end)
	
run(function()
	local FastBreak
	local Time
	
	FastBreak = vape.Categories.Blatant:CreateModule({
		Name = 'FastBreak',
		Function = function(callback)
			if callback then
				repeat
					bedwars.BlockBreakController.blockBreaker:setCooldown(Time.Value)
					task.wait(0.1)
				until not FastBreak.Enabled
			else
				bedwars.BlockBreakController.blockBreaker:setCooldown(0.3)
			end
		end,
		Tooltip = 'Decreases block hit cooldown'
	})
	Time = FastBreak:CreateSlider({
		Name = 'Break speed',
		Min = 0,
		Max = 0.3,
		Default = 0.25,
		Decimal = 100,
		Suffix = 'seconds'
	})
end)
	
local Fly
local LongJump
run(function()
	local Value
	local VerticalValue
	local WallCheck
	local PopBalloons
	local TP
	local TPThreshold
	local ProgressBar
	local ProgressBarColor
	local flyacprogressbarframe
	local flyacprogressbarfill
	local flyacprogressbartext
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true
	local up, down, old = 0, 0
	local groundtime = tick()
	local onground = false

	Fly = vape.Categories.Blatant:CreateModule({
		Name = 'Fly',
		Function = function(callback)
			frictionTable.Fly = callback or nil
			updateVelocity()
			if callback then
				if flyacprogressbarframe and ProgressBar.Enabled then
					flyacprogressbarframe.Visible = true
				end
				up, down, old = 0, 0, bedwars.BalloonController.deflateBalloon
				bedwars.BalloonController.deflateBalloon = function() end
				local tpTick, tpToggle, oldy = tick(), true

				if lplr.Character and (lplr.Character:GetAttribute('InflatedBalloons') or 0) == 0 and getItem('balloon') then
					bedwars.BalloonController:inflateBalloon()
				end
				Fly:Clean(vapeEvents.AttributeChanged.Event:Connect(function(changed)
					if changed == 'InflatedBalloons' and (lplr.Character:GetAttribute('InflatedBalloons') or 0) == 0 and getItem('balloon') then
						bedwars.BalloonController:inflateBalloon()
					end
				end))
				Fly:Clean(runService.PreSimulation:Connect(function(dt)
					if entitylib.isAlive and not InfiniteFly.Enabled and isnetworkowner(entitylib.character.RootPart) then
						local flyAllowed = (lplr.Character:GetAttribute('InflatedBalloons') and lplr.Character:GetAttribute('InflatedBalloons') > 0) or store.matchState == 2
						local mass = (1.5 + (flyAllowed and 6 or 0) * (tick() % 0.4 < 0.2 and -1 or 1)) + ((up + down) * VerticalValue.Value)
						
						-- Progress bar logic
						if ProgressBar.Enabled and flyacprogressbarframe then
							local newray = workspace:Raycast(entitylib.character.RootPart.Position, Vector3.new(0, -10, 0), rayCheck)
							local currentOnground = newray and true or false
							
							if onground ~= currentOnground then
								if not currentOnground then
									groundtime = tick() + 2
									if flyacprogressbarfill then
										flyacprogressbarfill:TweenSize(UDim2.new(0, 0, 1, 0), Enum.EasingDirection.InOut, Enum.EasingStyle.Linear, 2, true)
									end
								else
									if flyacprogressbarfill then
										flyacprogressbarfill:TweenSize(UDim2.new(1, 0, 1, 0), Enum.EasingDirection.InOut, Enum.EasingStyle.Linear, 0, true)
									end
								end
								onground = currentOnground
							end
							
							if flyacprogressbartext then
								flyacprogressbartext.Text = (currentOnground and "2s" or math.max(0, math.floor((groundtime - tick()) * 10) / 10).."s")
							end
						end
						local root, moveDirection = entitylib.character.RootPart, entitylib.character.Humanoid.MoveDirection
						local velo = getSpeed()
						
						-- Check if krystal kit is equipped and momentum is high
						local krystalEquipped = lplr.Character:GetAttribute('PlayingAsKits') == 'glacial_skater'
						local krystalMomentumHigh = false
						if krystalEquipped then
							if bedwars.GlacialSkaterController and bedwars.GlacialSkaterController.momentum then
								krystalMomentumHigh = bedwars.GlacialSkaterController.momentum >= 100
							elseif store.momentum then
								krystalMomentumHigh = store.momentum >= 100
							end
						end
						
						-- Use 40 speed if krystal is equipped and momentum is high, otherwise use slider value
						local speedValue = (krystalEquipped and krystalMomentumHigh) and 40 or Value.Value
						local destination = (moveDirection * math.max(speedValue - velo, 0) * dt)
						rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera, AntiFallPart}
						rayCheck.CollisionGroup = root.CollisionGroup

						if WallCheck.Enabled then
							local ray = workspace:Raycast(root.Position, destination, rayCheck)
							if ray then
								destination = ((ray.Position + ray.Normal) - root.Position)
							end
						end

						if not flyAllowed then
							if tpToggle then
								local airleft = (tick() - entitylib.character.AirTime)
								local ray = workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), rayCheck)
								local groundHeight = ray and ray.Position.Y or root.Position.Y
								local heightAboveGround = root.Position.Y - groundHeight
								
								if airleft > 2 and heightAboveGround <= TPThreshold.Value then
									if not oldy then
										if ray and TP.Enabled then
											tpToggle = false
											oldy = root.Position.Y
											tpTick = tick() + 0.11
											root.CFrame = CFrame.lookAlong(Vector3.new(root.Position.X, ray.Position.Y + entitylib.character.HipHeight, root.Position.Z), root.CFrame.LookVector)
										end
									end
								end
							else
								if oldy then
									if tpTick < tick() then
										local newpos = Vector3.new(root.Position.X, oldy, root.Position.Z)
										root.CFrame = CFrame.lookAlong(newpos, root.CFrame.LookVector)
										tpToggle = true
										oldy = nil
									else
										mass = 0
									end
								end
							end
						end

						root.CFrame += destination
						root.AssemblyLinearVelocity = (moveDirection * velo) + Vector3.new(0, mass, 0)
					end
				end))
				Fly:Clean(inputService.InputBegan:Connect(function(input)
					if not inputService:GetFocusedTextBox() then
						if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
							up = 1
						elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
							down = -1
						end
					end
				end))
				Fly:Clean(inputService.InputEnded:Connect(function(input)
					if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
						up = 0
					elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
						down = 0
					end
				end))
				if inputService.TouchEnabled then
					pcall(function()
						local jumpButton = lplr.PlayerGui.TouchGui.TouchControlFrame.JumpButton
						Fly:Clean(jumpButton:GetPropertyChangedSignal('ImageRectOffset'):Connect(function()
							up = jumpButton.ImageRectOffset.X == 146 and 1 or 0
						end))
					end)
				end
			else
				bedwars.BalloonController.deflateBalloon = old
				if PopBalloons.Enabled and entitylib.isAlive and (lplr.Character:GetAttribute('InflatedBalloons') or 0) > 0 then
					for _ = 1, 3 do
						bedwars.BalloonController:deflateBalloon()
					end
				end
				if flyacprogressbarframe then
					flyacprogressbarframe.Visible = false
				end
			end
		end,
		ExtraText = function()
			return 'Heatseeker'
		end,
		Tooltip = 'Makes you go zoom.'
	})
	Value = Fly:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 23,
		Default = 23,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	VerticalValue = Fly:CreateSlider({
		Name = 'Vertical Speed',
		Min = 1,
		Max = 150,
		Default = 50,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	WallCheck = Fly:CreateToggle({
		Name = 'Wall Check',
		Default = true
	})
	PopBalloons = Fly:CreateToggle({
		Name = 'Pop Balloons',
		Default = true
	})
	TP = Fly:CreateToggle({
		Name = 'TP Down',
		Default = true
	})
	TPThreshold = Fly:CreateSlider({
		Name = 'TP Threshold',
		Min = 5,
		Max = 50,
		Default = 10,
		Suffix = ' studs',
		Darker = true
	})
	ProgressBar = Fly:CreateToggle({
		Name = 'Progress Bar',
		Function = function(callback)
			if callback then
				if not flyacprogressbarframe then
					flyacprogressbarframe = Instance.new("Frame")
					flyacprogressbarframe.Name = "ProgressBarFrame"
					flyacprogressbarframe.AnchorPoint = Vector2.new(0.5, 0)
					flyacprogressbarframe.Position = UDim2.new(0.5, 0, 1, -200)
					flyacprogressbarframe.Size = UDim2.new(0.2, 0, 0, 20)
					flyacprogressbarframe.BackgroundTransparency = 0.5
					flyacprogressbarframe.BorderSizePixel = 0
					flyacprogressbarframe.BackgroundColor3 = Color3.new(0, 0, 0)
					flyacprogressbarframe.Visible = false
					flyacprogressbarframe.Parent = vape.gui
					
					local frameCorner = Instance.new("UICorner")
					frameCorner.CornerRadius = UDim.new(0, 4)
					frameCorner.Parent = flyacprogressbarframe
					
					flyacprogressbarfill = Instance.new("Frame")
					flyacprogressbarfill.Name = "Fill"
					flyacprogressbarfill.AnchorPoint = Vector2.new(0, 0)
					flyacprogressbarfill.Position = UDim2.new(0, 0, 0, 0)
					flyacprogressbarfill.Size = UDim2.new(1, 0, 1, 0)
					flyacprogressbarfill.BackgroundTransparency = 0
					flyacprogressbarfill.BorderSizePixel = 0
					flyacprogressbarfill.BackgroundColor3 = Color3.fromHSV(ProgressBarColor.Hue, ProgressBarColor.Sat, ProgressBarColor.Value)
					flyacprogressbarfill.Parent = flyacprogressbarframe
					
					local fillCorner = Instance.new("UICorner")
					fillCorner.CornerRadius = UDim.new(0, 4)
					fillCorner.Parent = flyacprogressbarfill
					
					local colorBrightness = (ProgressBarColor.Hue * ProgressBarColor.Sat * ProgressBarColor.Value) / 100
					local textColor = colorBrightness > 0.5 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
					
					flyacprogressbartext = Instance.new("TextLabel")
					flyacprogressbartext.Name = "Text"
					flyacprogressbartext.Text = "2s"
					flyacprogressbartext.Font = Enum.Font.Gotham
					flyacprogressbartext.TextStrokeTransparency = 1
					flyacprogressbartext.TextColor3 = textColor
					flyacprogressbartext.TextSize = 14
					flyacprogressbartext.Size = UDim2.new(1, 0, 1, 0)
					flyacprogressbartext.BackgroundTransparency = 1
					flyacprogressbartext.Position = UDim2.new(0, 0, 0, 0)
					flyacprogressbartext.ZIndex = 2
					flyacprogressbartext.Parent = flyacprogressbarframe
				end
				flyacprogressbarframe.Visible = true
			else
				if flyacprogressbarframe then
					flyacprogressbarframe.Visible = false
				end
			end
		end
	})
	ProgressBarColor = Fly:CreateColorSlider({
		Name = 'Progress Color',
		Function = function(hue, sat, val)
			if flyacprogressbarfill then
				flyacprogressbarfill.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
			end
			if flyacprogressbartext then
				local colorBrightness = (hue * sat * val) / 100
				local textColor = colorBrightness > 0.5 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
				flyacprogressbartext.TextColor3 = textColor
			end
		end
	})
end)


	
run(function()
	local Mode
	local Expand
	local objects, set = {}
	
	local function createHitbox(ent)
		if ent.Targetable and ent.Player then
			local hitbox = Instance.new('Part')
			hitbox.Size = Vector3.new(3, 6, 3) + Vector3.one * (Expand.Value / 5)
			hitbox.Position = ent.RootPart.Position
			hitbox.CanCollide = false
			hitbox.Massless = true
			hitbox.Transparency = 1
			hitbox.Parent = ent.Character
			local weld = Instance.new('Motor6D')
			weld.Part0 = hitbox
			weld.Part1 = ent.RootPart
			weld.Parent = hitbox
			objects[ent] = hitbox
		end
	end
	
	HitBoxes = vape.Categories.Blatant:CreateModule({
		Name = 'HitBoxes',
		Function = function(callback)
			if callback then
				if Mode.Value == 'Sword' then
					debug.setconstant(bedwars.SwordController.swingSwordInRegion, 6, (Expand.Value / 3))
					set = true
				else
					HitBoxes:Clean(entitylib.Events.EntityAdded:Connect(createHitbox))
					HitBoxes:Clean(entitylib.Events.EntityRemoving:Connect(function(ent)
						if objects[ent] then
							objects[ent]:Destroy()
							objects[ent] = nil
						end
					end))
					for _, ent in entitylib.List do
						createHitbox(ent)
					end
				end
			else
				if set then
					debug.setconstant(bedwars.SwordController.swingSwordInRegion, 6, 3.8)
					set = nil
				end
				for _, part in objects do
					part:Destroy()
				end
				table.clear(objects)
			end
		end,
		Tooltip = 'Expands attack hitbox'
	})
	Mode = HitBoxes:CreateDropdown({
		Name = 'Mode',
		List = {'Sword', 'Player'},
		Function = function()
			if HitBoxes.Enabled then
				HitBoxes:Toggle()
				HitBoxes:Toggle()
			end
		end,
		Tooltip = 'Sword - Increases the range around you to hit entities\nPlayer - Increases the players hitbox'
	})
	Expand = HitBoxes:CreateSlider({
		Name = 'Expand amount',
		Min = 0,
		Max = 14.4,
		Default = 14.4,
		Decimal = 10,
		Function = function(val)
			if HitBoxes.Enabled then
				if Mode.Value == 'Sword' then
					debug.setconstant(bedwars.SwordController.swingSwordInRegion, 6, (val / 3))
				else
					for _, part in objects do
						part.Size = Vector3.new(3, 6, 3) + Vector3.one * (val / 5)
					end
				end
			end
		end,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
end)
	
run(function()
	vape.Categories.Blatant:CreateModule({
		Name = 'KeepSprint',
		Function = function(callback)
			debug.setconstant(bedwars.SprintController.startSprinting, 5, callback and 'blockSprinting' or 'blockSprint')
			bedwars.SprintController:stopSprinting()
		end,
		Tooltip = 'Lets you sprint with a speed potion.'
	})
end)
	
local Attacking
run(function()
	local Killaura
	local Targets
	local Sort
	local SwingRange
	local AttackRange
	local SwingTime
	local Sync = {}
	local AngleSlider
	local ChanceSlider
	local MaxTargets
	local Mouse
	local Attackable
	local Swing
	local GUI
	local BoxSwingColor
	local BoxAttackColor
	local ParticleTexture
	local ParticleColor1
	local ParticleColor2
	local ParticleSize
	local Face
	local ServerRotations
	local Animation
	local AnimationMode
	local AnimationSpeed
	local AnimationTween
	local Limit
	local LegitAura
	local Particles, Boxes = {}, {}
	local anims, AnimDelay, AnimTween, armC0 = vape.Libraries.auraanims, tick()
	local AttackRemote = {FireServer = function() end}
	local projectileRemote = bedwars.Handler:Get('ProjectileFire')
	local fastHitPending, lastShot = nil, 0
	task.spawn(function()
		AttackRemote = bedwars.Handler:Get('SwordHit')
	end)

	local function getAttackData()
		if Mouse.Enabled then
			if not inputService:IsMouseButtonPressed(0) then return false end
		end

		if GUI.Enabled then
			if bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) then return false end
		end

		if Attackable.Enabled then
			if not entitylib.isAlive then return false end
			if (lplr.Character:GetAttribute('StunnedUntilTime') or 0) > workspace:GetServerTimeNow() then return false end
			if lplr.Character:FindFirstChild('elk') then return false end
			if bedwars.StatusEffectUtil:isActive(lplr.Character, 'frozen') then return false end
		end

		local sword = Limit.Enabled and store.hand or store.tools.sword
		if not sword or not sword.tool then return false end

		local meta = bedwars.ItemMeta[sword.tool.Name]
		if Limit.Enabled then
			if store.hand.toolType ~= 'sword' or bedwars.DaoController.chargingMaid then return false end
		end

		if LegitAura.Enabled then
			if (tick() - bedwars.SwordController.lastSwing) > 0.2 then return false end
		end

		return sword, meta
	end

	local FireRates = {}
	local function getAmmo(check)
		for _, item in store.inventory.inventory.items do
			if check.ammoItemTypes and table.find(check.ammoItemTypes, item.itemType) then
				return item.itemType
			end
		end
		return nil
	end
	local function getProjectiles()
		local items = {}
		for _, item in store.inventory.inventory.items do
			local data = bedwars.ItemMeta[item.itemType]
			local proj = data and data.projectileSource
			local ammo = proj and getAmmo(proj)
			if ammo and (table.find(Whitelist.ListEnabled, ammo) or table.find(Whitelist.ListEnabled, item.itemType) or table.find(Projectiles.ListEnabled, data.displayName)) then
				table.insert(items, {
					item,
					ammo,
					proj.projectileType(ammo),
					proj
				})
			end
		end
		return items
	end
		
	local lastvelos = setmetatable({}, {
		__index = function(self, index)
			self[index] = {}
			return self[index]
		end
	})
	local lastaccels = setmetatable({}, {
		__index = function(self, index)
			self[index] = {}
			return self[index]
		end
	})
	
	local function getMultiplier(ent, root)
		if not root or not root.AssemblyLinearVelocity then
			return Vector3.zero
		end

		-- Track more velocity samples for better accuracy
		if #lastvelos[ent] > 30 then
			table.remove(lastvelos[ent], 1)
		end

		local newvelo, velo = root.AssemblyLinearVelocity, Vector3.zero
		for _, v in lastvelos[ent] do
			velo += v
		end
		local delta = #lastvelos * (1/60)
		table.insert(lastvelos[ent], newvelo)
		
		if delta <= 0 then
			return velo
		end
		return (newvelo - (velo / (#lastvelos - 1)))
	end
	
	local function getAcceleration(ent, root)
		if not root or not root.AssemblyLinearVelocity then
			return Vector3.zero
		end

		-- Track acceleration for better prediction
		if #lastaccels[ent] > 20 then
			table.remove(lastaccels[ent], 1)
		end

		local accel = getMultiplier(ent, root)
		table.insert(lastaccels[ent], accel)
		
		if #lastaccels[ent] < 2 then
			return Vector3.zero
		end
		
		-- Calculate average acceleration
		local totalAccel = Vector3.zero
		for _, v in lastaccels[ent] do
			totalAccel += v
		end
		return totalAccel / #lastaccels[ent]
	end
	
	local function getPosition(ent, root)
		if not root or not root.AssemblyLinearVelocity then
			return root and root.Position or Vector3.zero
		end

		local ping = store.ping.total or 0
		local velocity = root.AssemblyLinearVelocity
		local acceleration = getAcceleration(ent, root)
		
		-- Improved prediction with acceleration
		local pos = root.Position + (velocity * ping) + (0.5 * acceleration * (ping * ping))
		
		-- Account for gravity if target is airborne
		local humanoid = ent.Humanoid
		if humanoid then
			local state = humanoid:GetState()
			if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
				pos = pos + (Vector3.new(0, -0.5 * workspace.Gravity * ping * ping, 0))
			end
		end
		
		return pos
	end

	Killaura = vape.Categories.Blatant:CreateModule({
		Name = 'Killaura',
		Function = function(callback)
			if callback then
				-- Start continuous server rotation loop
				local rotationConnection = nil
				if ServerRotations.Enabled then
					rotationConnection = runService.Heartbeat:Connect(function()
						if not entitylib.isAlive then return end
						if store.killauratarget and store.killauratarget.Character and store.killauratarget.RootPart and store.killauratarget.Humanoid and Attacking then
							local selfpos = entitylib.character.RootPart.Position
							local targetPos = store.killauratarget.RootPart.Position
							
							-- Calculate direction to target
							local direction = (targetPos - selfpos).Unit
							
							-- Calculate pitch angle from direction (vertical tilt only)
							local pitchAngle = math.asin(direction.Y)
							
							-- Get current CFrame and apply only pitch tilt
							local currentCFrame = entitylib.character.RootPart.CFrame
							local currentRotation = currentCFrame - currentCFrame.Position
							local pitchRotation = CFrame.Angles(pitchAngle, 0, 0)
							
							-- Apply pitch to current rotation
							entitylib.character.RootPart.CFrame = CFrame.new(selfpos) * pitchRotation * currentRotation
						else
							store.killauratarget = nil
						end
					end)
				end

				task.spawn(function()
					local started = false
					repeat
						if Attacking then
							if not armC0 then
								armC0 = gameCamera.Viewmodel.RightHand.RightWrist.C0
							end
							local first = not started
							started = true

							if AnimationMode.Value == 'Random' then
								anims.Random = {{CFrame = CFrame.Angles(math.rad(math.random(1, 360)), math.rad(math.random(1, 360)), math.rad(math.random(1, 360))), Time = 0.12}}
							end

							for _, v in anims[AnimationMode.Value] do
								AnimTween = tweenService:Create(gameCamera.Viewmodel.RightHand.RightWrist, TweenInfo.new(first and (AnimationTween.Enabled and 0.001 or 0.1) or v.Time / AnimationSpeed.Value, Enum.EasingStyle.Linear), {
									C0 = armC0 * v.CFrame
								})
								AnimTween:Play()
								AnimTween.Completed:Wait()
								first = false
								if (not Killaura.Enabled) or (not Attacking) then break end
							end
						elseif started then
							started = false
							AnimTween = tweenService:Create(gameCamera.Viewmodel.RightHand.RightWrist, TweenInfo.new(AnimationTween.Enabled and 0.001 or 0.3, Enum.EasingStyle.Exponential), {
								C0 = armC0
							})
							AnimTween:Play()
						end

						if not started then
							task.wait()
						end
					until (not Killaura.Enabled) or (not Animation.Enabled)
				end)

				local swingCooldown = tick()
				repeat
					local attacked, sword, meta = {}, getAttackData()
					Attacking = false
					store.KillauraTarget = nil
					if sword then
						local plrs = entitylib.AllPosition({
							Range = SwingRange.Value,
							Wallcheck = Targets.Walls.Enabled or nil,
							Part = 'RootPart',
							Players = Targets.Players.Enabled,
							NPCs = Targets.NPCs.Enabled,
							Limit = MaxTargets.Value,
							Sort = sortmethods[Sort.Value]
						})

						if #plrs > 0 then
							switchItem(sword.tool, 0)
							local selfpos = entitylib.character.RootPart.Position
							local localfacing = entitylib.character.RootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
							local tinker = meta.displayName:find(' Chainsaw')

							for _, v in plrs do
								-- NIL CHECK: Ensure target is still valid
								if not v or not v.Character or not v.RootPart or not v.Humanoid or (v.Humanoid.Health ~= nil and v.Humanoid.Health <= 0) then
									continue
								end

								local delta = (v.RootPart.Position - selfpos)
								local angle = math.acos(localfacing:Dot((delta * Vector3.new(1, 0, 1)).Unit))
								if angle > (math.rad(AngleSlider.Value) / 2) then continue end

								table.insert(attacked, {
									Entity = v,
									Check = delta.Magnitude > AttackRange.Value and BoxSwingColor or BoxAttackColor
								})
								targetinfo.Targets[v] = tick() + 1

								if not Attacking then
									Attacking = true
									store.KillauraTarget = v
									store.killauratarget = v -- Set current target for continuous rotation
									if not Swing.Enabled and AnimDelay < tick() and not LegitAura.Enabled then
										AnimDelay = tick() + math.max(SwingTime.Value, 0.11)
										if tinker and lplr.Character:FindFirstChild('tinker') then
                                            AnimDelay = tick() + math.max(SwingTime.Value, 0.35)
                                            bedwars.SoundManager:playSound(bedwars.SoundList.DRILL_ATTACK_1)
                                            bedwars.MountAnimationController:playAnimationInMount(lplr.Character.tinker, bedwars.AnimationType.TINKER_ATTACK, 1.85)
                                        else
                                            bedwars.SwordController:playSwordEffect(meta, false)
                                            if meta.displayName:find(' Scythe') then
                                                bedwars.ScytheController:playLocalAnimation()
                                            end
                                        end
										if vape.ThreadFix then
											setthreadidentity(8)
										end
									end
								end

								if delta.Magnitude > AttackRange.Value then continue end
								local actualRoot = v.Character.PrimaryPart
								local pingOffset = (store.ping and store.ping.incoming and store.ping.incoming / 100) or 0
								if actualRoot and (tick() - swingCooldown) >= (((Sync.Enabled and SwingTime.Value) or (tinker and 0.11 or 0.292)) - pingOffset) then
									local dir = CFrame.lookAt(selfpos, actualRoot.Position).LookVector
									local pos = selfpos + dir * math.max(delta.Magnitude - 14.399, 0)
									
									
									bedwars.SwordController.lastAttack = workspace:GetServerTimeNow()
									store.attackReach = (delta.Magnitude * 100) // 1 / 100
									swingCooldown = tick()
									store.attackReachUpdate = tick() + 1

									-- Wrap attack in pcall to prevent game crashes
									local attackSuccess = pcall(function()
										-- Nil checks for attack data
										local targetPos = getPosition(v.Character, actualRoot)
										if not targetPos then targetPos = actualRoot.Position end

										AttackRemote:Fire('FireServer', {
											weapon = sword.tool,
											chargedAttack = {chargeRatio = 0},
											entityInstance = v.Character,
											validate = {
												raycast = {
													cameraPosition = {value = pos},
													cursorDirection = {value = dir}
												},
												targetPosition = {value = targetPos},
												selfPosition = {value = pos}
											}
										})
									end)
									
									if not attackSuccess then
										-- Attack failed, skip to next target
										continue
									end
									if FastHits.Enabled and not fastHitPending and tick() > lastShot and not entitylib.Wallcheck(entitylib.character.RootPart.Position, actualRoot.Position, {gameCamera, lplr.Character, v.Character}) then
										-- Pre-validation check before attempting Fast Hits
										local canFastHit = true
										
										-- Validate all required data exists
										if not v or not v.Character or not v.RootPart or not v.Humanoid then
											canFastHit = false
										elseif v.Humanoid.Health ~= nil and v.Humanoid.Health <= 0 then
											canFastHit = false
										elseif not v.RootPart.AssemblyLinearVelocity then
											canFastHit = false
										elseif not prediction or not prediction.SolveTrajectory then
											canFastHit = false
										elseif not bedwars.ProjectileController then
											canFastHit = false
										elseif not store.ping or store.ping.total == nil then
											canFastHit = false
										end
										
										if not canFastHit then
											continue
										end
										
										-- Wrap entire Fast Hits in pcall to prevent game crashes
										local fastHitSuccess = pcall(function()
											-- NIL CHECK: Ensure target is still valid before firing projectiles
											if not v or not v.Character or not v.RootPart or not v.Humanoid or (v.Humanoid.Health ~= nil and v.Humanoid.Health <= 0) then
												return
											end

											local projectiles = getProjectiles()
											if #projectiles > 0 then
												projectileIndex += 1
												if not projectiles[projectileIndex] then
													projectileIndex = 1
												end
												
												local item, ammo, projectile, itemMeta = unpack(projectiles[projectileIndex])
												local totalPing = store.total and store.total.ping or 0
												if (tick() - totalPing) > (FireRates[item.itemType] or 0) then
												local projmeta = bedwars.ProjectileMeta[projectile]
												if not projmeta or type(projmeta.launchVelocity) ~= 'number' then return end
													local projSpeed, gravity = projmeta.launchVelocity, projmeta.gravitationalAcceleration or 196.2
													local oldhotbar, oldtool = store.inventory.hotbarSlot, store.hand.tool
													local hotbar = getHotbar(item.tool)
													if hotbar then
														switchItem(item.tool)
														if Legit.Enabled then
															hotbarSwitch(hotbar)
														end
													end
												
													-- NIL CHECK: Ensure target is still valid before calculation
													if not v or not v.Character or not v.RootPart or not v.Humanoid or v.Humanoid.Health <= 0 then
														if oldtool then
															switchItem(oldtool)
														end
														return
													end

													local targetPosition = v.RootPart.Position
													local shootPosition = (CFrame.new(selfpos, targetPosition) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ))).Position
												
													-- Nil checks for trajectory calculation
													local velocity = v.RootPart.AssemblyLinearVelocity or Vector3.zero
													local hipHeight = v.HipHeight or 0
													local isJumping = v.Jumping or false
													local floorMaterial = v.Humanoid and v.Humanoid.FloorMaterial or Enum.Material.Air
													local isAirborne = (floorMaterial == Enum.Material.Air) or (math.abs(velocity.Y) > 0.01)
												
													local calc = prediction.SolveTrajectory(shootPosition, projSpeed, gravity, targetPosition, velocity, workspace.Gravity, hipHeight, isJumping and 42.6 or 0, 0, isAirborne, v.RootPart.Position, v.RootPart, 0, true)
													if calc then
														local sdir, id = CFrame.lookAt(shootPosition, calc).LookVector, httpService:GenerateGUID(true)

														bedwars.ProjectileController:createLocalProjectile(itemMeta, ammo, projectile, shootPosition, id, sdir * projSpeed, {drawDurationSeconds = 1})
														fastHitPending = true
														FireRates[item.itemType] = tick() + (itemMeta.fireDelaySec or 0.1)
														lastShot = tick() + FireRate.Value
														task.spawn(function()
															local res = projectileRemote:Fire('CallServer',
																item.tool,
																ammo,
																projectile,
																shootPosition,
																pos,
																sdir * projSpeed,
																id,
																{
																	drawDurationSeconds = 1, 
																	shotId = httpService:GenerateGUID(false)
																},
																workspace:GetServerTimeNow() - ((store.ping and store.ping.total or 0) / 10)
															)
															fastHitPending = false
															if res and typeof(res) == 'Instance' and res.Parent then
																res.Parent = replicatedStorage
																local shoot = itemMeta.launchSound
																shoot = shoot and shoot[math.random(1, #shoot)] or nil
																if shoot then
																	bedwars.SoundManager:playSound(shoot)
																end
															end
														end)
													end
													if oldtool then
														switchItem(oldtool)
													end
													task.spawn(function()
														if Legit.Enabled then
															hotbarSwitch(oldhotbar)
														end
													end)
												end
											end
										end)
										
										if not fastHitSuccess then
											-- Fast hit failed, skip this target
											continue
										end
									end
								end
							end
						end
					end

					for i, v in Boxes do
						pcall(function()
							v.Adornee = attacked[i] and attacked[i].Entity.RootPart or nil
							if v.Adornee then
								v.Color3 = Color3.fromHSV(attacked[i].Check.Hue, attacked[i].Check.Sat, attacked[i].Check.Value)
								v.Transparency = 1 - attacked[i].Check.Opacity
							end
						end)
					end

					for i, v in Particles do
						pcall(function()
							v.Position = attacked[i] and attacked[i].Entity.RootPart.Position or Vector3.new(9e9, 9e9, 9e9)
							v.Parent = attacked[i] and gameCamera or nil
						end)
					end

					if Face.Enabled and attacked[1] then
						local vec = attacked[1].Entity.RootPart.Position * Vector3.new(1, 0, 1)
						entitylib.character.RootPart.CFrame = CFrame.lookAt(entitylib.character.RootPart.Position, Vector3.new(vec.X, entitylib.character.RootPart.Position.Y + 0.001, vec.Z))
					end

					task.wait()
				until not Killaura.Enabled
			else
				store.KillauraTarget = nil
				store.killauratarget = nil -- Reset current target
				for _, v in Boxes do
					v.Adornee = nil
				end
				for _, v in Particles do
					v.Parent = nil
				end
				debug.setupvalue(oldSwing or bedwars.SwordController.playSwordEffect, 7, bedwars.Knit)
				debug.setupvalue(bedwars.ScytheController.playLocalAnimation, 3, bedwars.Knit)
				Attacking = false
				if armC0 then
					AnimTween = tweenService:Create(gameCamera.Viewmodel.RightHand.RightWrist, TweenInfo.new(AnimationTween.Enabled and 0.001 or 0.3, Enum.EasingStyle.Exponential), {
						C0 = armC0
					})
					AnimTween:Play()
				end
			end
		end,
		Tooltip = 'Attack players around you\nwithout aiming at them.'
	})
	Targets = Killaura:CreateTargets({
		Players = true,
		NPCs = true
	})
	local methods = {'Damage', 'Distance'}
	for i in sortmethods do
		if not table.find(methods, i) then
			table.insert(methods, i)
		end
	end
	SwingRange = Killaura:CreateSlider({
		Name = 'Swing range',
		Min = 1,
		Max = 28,
		Default = 28,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	AttackRange = Killaura:CreateSlider({
		Name = 'Attack range',
		Min = 1,
		Max = 20,
		Default = 20,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	AngleSlider = Killaura:CreateSlider({
		Name = 'Max angle',
		Min = 1,
		Max = 360,
		Default = 360
	})
	ChanceSlider = Killaura:CreateSlider({
		Name = 'Air hit chance',
		Min = 1,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
	SwingTime = Killaura:CreateSlider({
		Name = 'Swing time',
		Min = 0,
		Max = 2,
		Decimal = 100,
		Default = 0.11,
		Suffix = 'seconds'
	})
	--[[Sync = Killaura:CreateToggle({
		Name = 'Sync with hitreg',
		Darker = true,
		Tooltip = 'Syncs ur hitreg with the swing time'
	})]]
		
	MaxTargets = Killaura:CreateSlider({
		Name = 'Max targets',
		Min = 1,
		Max = 5,
		Default = 5
	})
	Sort = Killaura:CreateDropdown({
		Name = 'Target Mode',
		List = methods
	})
	FastHits = Killaura:CreateToggle({
		Name = 'Fast Hits',
		Default = false,
		Function = function(callback)
			pcall(function()
				Legit.Object.Visible = callback
				FireRate.Object.Visible = callback
				Whitelist.Object.Visible = callback
			end)
			-- Warn user about potential errors when enabling
			if callback then
				print("[Killaura] Fast Hits enabled - may cause game errors with projectile prediction")
			end
		end,
		Tooltip = 'Deals more damage quicker using projectiles (may cause errors)'
	})
	Whitelist = Killaura:CreateTextList({
		Name = 'Projectiles',
		Default = {'arrow', 'snowball'},
		Darker = true,
		Visible = false,
		Tooltip = 'Projectiles to use for fasthits'
	})
	Legit = Killaura:CreateToggle({
		Name = 'Legit Switch',
		Darker = true,
		Visible = false
	})
	FireRate = Killaura:CreateSlider({
		Name = 'Fire rate',
		Suffix = 'seconds',
		Min = 0,
		Max = 2,
		Decimal = 100,
		Darker = true,
		Visible = false,
		Default = 0.05
	})
	Mouse = Killaura:CreateToggle({Name = 'Require mouse down'})
	Attackable = Killaura:CreateToggle({Name = 'Attackable check'})
	Swing = Killaura:CreateToggle({Name = 'No Swing'})
	GUI = Killaura:CreateToggle({Name = 'GUI check'})
	Killaura:CreateToggle({
		Name = 'Show target',
		Function = function(callback)
			BoxSwingColor.Object.Visible = callback
			BoxAttackColor.Object.Visible = callback
			if callback then
				for i = 1, 10 do
					local box = Instance.new('BoxHandleAdornment')
					box.Adornee = nil
					box.AlwaysOnTop = true
					box.Size = Vector3.new(3, 5, 3)
					box.CFrame = CFrame.new(0, -0.5, 0)
					box.ZIndex = 0
					box.Parent = vape.gui
					Boxes[i] = box
				end
			else
				for _, v in Boxes do
					v:Destroy()
				end
				table.clear(Boxes)
			end
		end
	})
	BoxSwingColor = Killaura:CreateColorSlider({
		Name = 'Target Color',
		Darker = true,
		DefaultHue = 0.6,
		DefaultOpacity = 0.5,
		Visible = false
	})
	BoxAttackColor = Killaura:CreateColorSlider({
		Name = 'Attack Color',
		Darker = true,
		DefaultOpacity = 0.5,
		Visible = false
	})
	Killaura:CreateToggle({
		Name = 'Target particles',
		Function = function(callback)
			ParticleTexture.Object.Visible = callback
			ParticleColor1.Object.Visible = callback
			ParticleColor2.Object.Visible = callback
			ParticleSize.Object.Visible = callback
			if callback then
				for i = 1, 10 do
					local part = Instance.new('Part')
					part.Size = Vector3.new(2, 4, 2)
					part.Anchored = true
					part.CanCollide = false
					part.Transparency = 1
					part.CanQuery = false
					part.Parent = Killaura.Enabled and gameCamera or nil
					local particles = Instance.new('ParticleEmitter')
					particles.Brightness = 1.5
					particles.Size = NumberSequence.new(ParticleSize.Value)
					particles.Shape = Enum.ParticleEmitterShape.Sphere
					particles.Texture = ParticleTexture.Value
					particles.Transparency = NumberSequence.new(0)
					particles.Lifetime = NumberRange.new(0.4)
					particles.Speed = NumberRange.new(16)
					particles.Rate = 128
					particles.Drag = 16
					particles.ShapePartial = 1
					particles.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromHSV(ParticleColor1.Hue, ParticleColor1.Sat, ParticleColor1.Value)),
						ColorSequenceKeypoint.new(1, Color3.fromHSV(ParticleColor2.Hue, ParticleColor2.Sat, ParticleColor2.Value))
					})
					particles.Parent = part
					Particles[i] = part
				end
			else
				for _, v in Particles do
					v:Destroy()
				end
				table.clear(Particles)
			end
		end
	})
	ParticleTexture = Killaura:CreateTextBox({
		Name = 'Texture',
		Default = 'rbxassetid://14736249347',
		Function = function()
			for _, v in Particles do
				v.ParticleEmitter.Texture = ParticleTexture.Value
			end
		end,
		Darker = true,
		Visible = false
	})
	ParticleColor1 = Killaura:CreateColorSlider({
		Name = 'Color Begin',
		Function = function(hue, sat, val)
			for _, v in Particles do
				v.ParticleEmitter.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHSV(hue, sat, val)),
					ColorSequenceKeypoint.new(1, Color3.fromHSV(ParticleColor2.Hue, ParticleColor2.Sat, ParticleColor2.Value))
				})
			end
		end,
		Darker = true,
		Visible = false
	})
	ParticleColor2 = Killaura:CreateColorSlider({
		Name = 'Color End',
		Function = function(hue, sat, val)
			for _, v in Particles do
				v.ParticleEmitter.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHSV(ParticleColor1.Hue, ParticleColor1.Sat, ParticleColor1.Value)),
					ColorSequenceKeypoint.new(1, Color3.fromHSV(hue, sat, val))
				})
			end
		end,
		Darker = true,
		Visible = false
	})
	ParticleSize = Killaura:CreateSlider({
		Name = 'Size',
		Min = 0,
		Max = 1,
		Default = 0.2,
		Decimal = 100,
		Function = function(val)
			for _, v in Particles do
				v.ParticleEmitter.Size = NumberSequence.new(val)
			end
		end,
		Darker = true,
		Visible = false
	})
	Face = Killaura:CreateToggle({Name = 'Face target'})
	ServerRotations = Killaura:CreateToggle({
		Name = 'Server Rotations',
		Default = false,
		Tooltip = 'Rotates your character towards the target server-side'
	})
	Animation = Killaura:CreateToggle({
		Name = 'Custom Animation',
		Function = function(callback)
			AnimationMode.Object.Visible = callback
			AnimationTween.Object.Visible = callback
			AnimationSpeed.Object.Visible = callback
			if Killaura.Enabled then
				Killaura:Toggle()
				Killaura:Toggle()
			end
		end
	})
	local animnames = {}
	for i in anims do
		table.insert(animnames, i)
	end
	AnimationMode = Killaura:CreateDropdown({
		Name = 'Animation Mode',
		List = animnames,
		Darker = true,
		Visible = false
	})
	AnimationSpeed = Killaura:CreateSlider({
		Name = 'Animation Speed',
		Min = 0,
		Max = 2,
		Default = 1,
		Decimal = 10,
		Darker = true,
		Visible = false
	})
	AnimationTween = Killaura:CreateToggle({
		Name = 'No Tween',
		Darker = true,
		Visible = false
	})
	Limit = Killaura:CreateToggle({
		Name = 'Limit to items',
		Function = function(callback)
			if inputService.TouchEnabled and Killaura.Enabled then
				pcall(function()
					lplr.PlayerGui.MobileUI['2'].Visible = callback
				end)
			end
		end,
		Tooltip = 'Only attacks when the sword is held'
	})
	LegitAura = Killaura:CreateToggle({
		Name = 'Swing only',
		Tooltip = 'Only attacks while swinging manually'
	})
end)

	
run(function()
	local Value
	local CameraDir
	local NoItemRequired
	local start
	local JumpTick, JumpSpeed, Direction = tick(), 0
	local projectileRemote = {InvokeServer = function() end}
	task.spawn(function()
		projectileRemote = bedwars.Handler:Get('ProjectileFire').Remote.instance
	end)
	
	local function launchProjectile(item, pos, proj, speed, dir)
		if not pos then return end
	
		pos = pos - dir * 0.1
		local shootPosition = (CFrame.lookAlong(pos, Vector3.new(0, -speed, 0)) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ)))
		switchItem(item.tool, 0)
		task.wait(0.1)
		bedwars.ProjectileController:createLocalProjectile(bedwars.ProjectileMeta[proj], proj, proj, shootPosition.Position, '', shootPosition.LookVector * speed, {drawDurationSeconds = 1})
		if projectileRemote:InvokeServer(item.tool, proj, proj, shootPosition.Position, pos, shootPosition.LookVector * speed, httpService:GenerateGUID(true), {drawDurationSeconds = 1}, workspace:GetServerTimeNow() - 0.045) then
			local shoot = bedwars.ItemMeta[item.itemType].projectileSource.launchSound
			shoot = shoot and shoot[math.random(1, #shoot)] or nil
			if shoot then
				bedwars.AudioManager:playAudio(shoot)
			end
		end
	end
	
	local LongJumpMethods = {
		cannon = function(_, pos, dir)
			pos = pos - Vector3.new(0, (entitylib.character.HipHeight + (entitylib.character.RootPart.Size.Y / 2)) - 3, 0)
			local rounded = Vector3.new(math.round(pos.X / 3) * 3, math.round(pos.Y / 3) * 3, math.round(pos.Z / 3) * 3)
			bedwars.placeBlock(rounded, 'cannon', false)
	
			task.delay(0, function()
				local block, blockpos = getPlacedBlock(rounded)
				if block and block.Name == 'cannon' and (entitylib.character.RootPart.Position - block.Position).Magnitude < 20 then
					local breaktype = bedwars.ItemMeta[block.Name].block.breakType
					local tool = store.tools[breaktype]
					if tool then
						switchItem(tool.tool)
					end
	
					bedwars.Handler:Get(AimCannon):Fire('SendToServer', {
						cannonBlockPos = blockpos,
						lookVector = dir
					})
	
					local broken = 0.1
					if bedwars.BlockController:calculateBlockDamage(lplr, {blockPosition = blockpos}) < block:GetAttribute('Health') then
						broken = 0.4
						bedwars.breakBlock(block, true, true)
					end
	
					task.delay(broken, function()
						for _ = 1, 3 do
							local call = bedwars.Handler:Get('LaunchSelfFromCannon'):Fire('CallServer', {cannonBlockPos = blockpos})
							if call then
								bedwars.breakBlock(block, true, true)
								JumpSpeed = 5.25 * Value.Value
								JumpTick = tick() + 2.3
								Direction = Vector3.new(dir.X, 0, dir.Z).Unit
								break
							end
							task.wait(0.1)
						end
					end)
				end
			end)
		end,
		cat = function(_, _, dir)
			LongJump:Clean(vapeEvents.CatPounce.Event:Connect(function()
				JumpSpeed = 4 * Value.Value
				JumpTick = tick() + 2.5
				Direction = Vector3.new(dir.X, 0, dir.Z).Unit
				entitylib.character.RootPart.Velocity = Vector3.zero
			end))
	
			if not bedwars.AbilityController:canUseAbility('CAT_POUNCE') then
				repeat task.wait() until bedwars.AbilityController:canUseAbility('CAT_POUNCE') or not LongJump.Enabled
			end
	
			if bedwars.AbilityController:canUseAbility('CAT_POUNCE') and LongJump.Enabled then
				bedwars.AbilityController:useAbility('CAT_POUNCE')
			end
		end,
		fireball = function(item, pos, dir)
			launchProjectile(item, pos, 'fireball', 60, dir)
		end,
		grappling_hook = function(item, pos, dir)
			launchProjectile(item, pos, 'grappling_hook_projectile', 140, dir)
		end,
		jade_hammer = function(item, _, dir)
			if not bedwars.AbilityController:canUseAbility(item.itemType..'_jump') then
				repeat task.wait() until bedwars.AbilityController:canUseAbility(item.itemType..'_jump') or not LongJump.Enabled
			end
	
			if bedwars.AbilityController:canUseAbility(item.itemType..'_jump') and LongJump.Enabled then
				bedwars.AbilityController:useAbility(item.itemType..'_jump')
				JumpSpeed = 1.4 * Value.Value
				JumpTick = tick() + 2.5
				Direction = Vector3.new(dir.X, 0, dir.Z).Unit
			end
		end,
		tnt = function(item, pos, dir)
			pos = pos - Vector3.new(0, (entitylib.character.HipHeight + (entitylib.character.RootPart.Size.Y / 2)) - 3, 0)
			local rounded = Vector3.new(math.round(pos.X / 3) * 3, math.round(pos.Y / 3) * 3, math.round(pos.Z / 3) * 3)
			start = Vector3.new(rounded.X, start.Y, rounded.Z) + (dir * (item.itemType == 'pirate_gunpowder_barrel' and 2.6 or 0.2))
			bedwars.placeBlock(rounded, item.itemType, false)
		end,
		wood_dao = function(item, pos, dir)
			if (lplr.Character:GetAttribute('CanDashNext') or 0) > workspace:GetServerTimeNow() or not bedwars.AbilityController:canUseAbility('dash') then
				repeat task.wait() until (lplr.Character:GetAttribute('CanDashNext') or 0) < workspace:GetServerTimeNow() and bedwars.AbilityController:canUseAbility('dash') or not LongJump.Enabled
			end
	
			if LongJump.Enabled then
				bedwars.SwordController.lastAttack = workspace:GetServerTimeNow()
				switchItem(item.tool, 0.1)
				replicatedStorage['events-@easy-games/game-core:shared/game-core-networking@getEvents.Events'].useAbility:FireServer('dash', {
					direction = dir,
					origin = pos,
					weapon = item.itemType
				})
				JumpSpeed = 4.5 * Value.Value
				JumpTick = tick() + 2.4
				Direction = Vector3.new(dir.X, 0, dir.Z).Unit
			end
		end
	}
	for _, v in {'stone_dao', 'iron_dao', 'diamond_dao', 'emerald_dao'} do
		LongJumpMethods[v] = LongJumpMethods.wood_dao
	end
	LongJumpMethods.void_axe = LongJumpMethods.jade_hammer
	LongJumpMethods.siege_tnt = LongJumpMethods.tnt
	LongJumpMethods.pirate_gunpowder_barrel = LongJumpMethods.tnt
	
	-- Default jump method for when no item is required
	local function defaultJump(_, _, dir)
		JumpSpeed = Value.Value
		JumpTick = tick() + 2.5
		Direction = Vector3.new(dir.X, 0, dir.Z).Unit
		entitylib.character.RootPart.Velocity = Vector3.zero
	end
	
	LongJump = vape.Categories.Blatant:CreateModule({
		Name = 'LongJump',
		Function = function(callback)
			frictionTable.LongJump = callback or nil
			updateVelocity()
			if callback then
				LongJump:Clean(vapeEvents.EntityDamageEvent.Event:Connect(function(damageTable)
					if damageTable.entityInstance == lplr.Character and damageTable.fromEntity == lplr.Character and (not damageTable.knockbackMultiplier or not damageTable.knockbackMultiplier.disabled) then
						local knockbackBoost = bedwars.KnockbackUtil.calculateKnockbackVelocity(Vector3.one, 1, {
							vertical = 0,
							horizontal = (damageTable.knockbackMultiplier and damageTable.knockbackMultiplier.horizontal or 1)
						}).Magnitude * 1.1
	
						if knockbackBoost >= JumpSpeed then
							local pos = damageTable.fromPosition and Vector3.new(damageTable.fromPosition.X, damageTable.fromPosition.Y, damageTable.fromPosition.Z) or damageTable.fromEntity and damageTable.fromEntity.PrimaryPart.Position
							if not pos then return end
							local vec = (entitylib.character.RootPart.Position - pos)
							JumpSpeed = knockbackBoost
							JumpTick = tick() + 2.5
							Direction = Vector3.new(vec.X, 0, vec.Z).Unit
						end
					end
				end))
				LongJump:Clean(vapeEvents.GrapplingHookFunctions.Event:Connect(function(dataTable)
					if dataTable.hookFunction == 'PLAYER_IN_TRANSIT' then
						local vec = entitylib.character.RootPart.CFrame.LookVector
						JumpSpeed = 2.5 * Value.Value
						JumpTick = tick() + 2.5
						Direction = Vector3.new(vec.X, 0, vec.Z).Unit
					end
				end))
	
				start = entitylib.isAlive and entitylib.character.RootPart.Position or nil
				LongJump:Clean(runService.PreSimulation:Connect(function(dt)
					local root = entitylib.isAlive and entitylib.character.RootPart or nil
	
					if root and isnetworkowner(root) then
						if JumpTick > tick() then
							root.AssemblyLinearVelocity = Direction * (getSpeed() + ((JumpTick - tick()) > 1.1 and JumpSpeed or 0)) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
							if entitylib.character.Humanoid.FloorMaterial == Enum.Material.Air and not start then
								root.AssemblyLinearVelocity += Vector3.new(0, dt * (workspace.Gravity - 23), 0)
							else
								root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 15, root.AssemblyLinearVelocity.Z)
							end
							start = nil
						else
							if start then
								root.CFrame = CFrame.lookAlong(start, root.CFrame.LookVector)
							end
							root.AssemblyLinearVelocity = Vector3.zero
							JumpSpeed = 0
						end
					else
						start = nil
					end
				end))
	
				-- If No Item Required is enabled, use default jump
				if NoItemRequired.Enabled then
					task.spawn(defaultJump, nil, start, (CameraDir.Enabled and gameCamera or entitylib.character.RootPart).CFrame.LookVector)
					return
				end
	
				-- Otherwise check for items as normal
				if store.hand and LongJumpMethods[store.hand.tool.Name] then
					task.spawn(LongJumpMethods[store.hand.tool.Name], getItem(store.hand.tool.Name), start, (CameraDir.Enabled and gameCamera or entitylib.character.RootPart).CFrame.LookVector)
					return
				end
	
				for i, v in LongJumpMethods do
					local item = getItem(i)
					if item or store.equippedKit == i then
						task.spawn(v, item, start, (CameraDir.Enabled and gameCamera or entitylib.character.RootPart).CFrame.LookVector)
						break
					end
				end
			else
				JumpTick = tick()
				Direction = nil
				JumpSpeed = 0
			end
		end,
		ExtraText = function()
			return 'Heatseeker'
		end,
		Tooltip = 'Lets you jump farther'
	})
	Value = LongJump:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 37,
		Default = 37,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	CameraDir = LongJump:CreateToggle({
		Name = 'Camera Direction'
	})
	NoItemRequired = LongJump:CreateToggle({
		Name = 'No Item Required',
		Default = false,
		Tooltip = 'Allows LongJump to work without requiring the specific item'
	})
end)

	
run(function()
	local NoFall
	
	NoFall = vape.Categories.Blatant:CreateModule({
		Name = 'NoFall',
		Function = function(callback)
			if callback then
				NoFall:Clean(runService.PostSimulation:Connect(function(dt)
					if entitylib.isAlive and store.matchState == 1 then
						local root = entitylib.character.RootPart
						local velo = root.Velocity
	
						if root.Velocity.Y < -30 then
							root.Velocity = Vector3.new(0, 2.5 - dt, 0)
							entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Landed)
							runService.PreRender:Wait()
							root.Velocity = velo
						end
					end
				end))
	
				NoFall:Clean(entitylib.Events.LocalAdded:Connect(function(ent)
					local animator = ent.Humanoid:WaitForChild('Animator', 5)
					if animator and NoFall.Enabled then
						task.wait(.5)
						NoFall:Toggle()
						NoFall:Toggle()
					end
				end))
			end
		end,
		Tooltip = 'Prevents taking fall damage.'
	})
end)
	
run(function()
	local old
	
	vape.Categories.Blatant:CreateModule({
		Name = 'NoSlowdown',
		Function = function(callback)
			local modifier = bedwars.SprintController:getMovementStatusModifier()
			if callback then
				old = modifier.addModifier
				modifier.addModifier = function(self, tab)
					if tab.moveSpeedMultiplier then
						tab.moveSpeedMultiplier = math.max(tab.moveSpeedMultiplier, 1)
					end
					return old(self, tab)
				end
	
				for i in modifier.modifiers do
					if (i.moveSpeedMultiplier or 1) < 1 then
						modifier:removeModifier(i)
					end
				end
			else
				modifier.addModifier = old
				old = nil
			end
		end,
		Tooltip = 'Prevents slowing down when using items.'
	})
end)
	
run(function()
	local TargetPart
	local Targets
	local Sort
	local FOV
	local AutoCharge
	local Aim = {}
	local OtherProjectiles
	local rayCheck = RaycastParams.new()
	rayCheck.FilterType = Enum.RaycastFilterType.Include
	rayCheck.FilterDescendantsInstances = {workspace:FindFirstChild('Map')}
	local old
	
	local ProjectileAimbot = vape.Categories.Blatant:CreateModule({
		Name = 'ProjectileAimbot',
		Function = function(callback)
			if callback then
				old = bedwars.ProjectileController.calculateImportantLaunchValues
				bedwars.ProjectileController.calculateImportantLaunchValues = function(...)
					local self, projmeta, worldmeta, origin, shootpos = ...
					local plr = entitylib.EntityMouse({
						Part = 'RootPart',
						Range = FOV.Value,
						Players = Targets.Players.Enabled,
						NPCs = Targets.NPCs.Enabled,
						Wallcheck = Targets.Walls.Enabled,
						Origin = entitylib.isAlive and (shootpos or entitylib.character.RootPart.Position) or Vector3.zero,
						Sort = sortmethods[Sort.Value]
					})
					if plr then
						local pos = shootpos or self:getLaunchPosition(origin)
						if not pos then
							return old(...)
						end
	
						if (not OtherProjectiles.Enabled) and not projmeta.projectile:find('arrow') then
							return old(...)
						end
	
						if table.find(Blacklist.ListEnabled or {}, ((projmeta.projectile == 'glue_trap' or projmeta.projectile == 'glue_projectile') and 'gloop' or projmeta.projectile)) then
							return old(...)
						end
	
						local meta = projmeta:getProjectileMeta()
						local lifetime = (worldmeta and meta.predictionLifetimeSec or meta.lifetimeSec or 3)
						local gravity = (meta.gravitationalAcceleration or 196.2) * projmeta.gravityMultiplier
						local projSpeed = (meta.launchVelocity or 100)
						local offsetpos = pos + (projmeta.projectile == 'owl_projectile' and Vector3.zero or projmeta.fromPositionOffset)
						local balloons = plr.Character:GetAttribute('InflatedBalloons')
						local playerGravity = workspace.Gravity
	
						if balloons and balloons > 0 then
							playerGravity = (workspace.Gravity * (1 - ((balloons >= 4 and 1.2 or balloons >= 3 and 1 or 0.975))))
						end
	
						if plr.Character.PrimaryPart:FindFirstChild('rbxassetid://8200754399') then
							playerGravity = 6
						end
	
						if plr.Player and plr.Player:GetAttribute('IsOwlTarget') then
							for _, owl in collectionService:GetTagged('Owl') do
								if owl:GetAttribute('Target') == plr.Player.UserId and owl:GetAttribute('Status') == 2 then
									playerGravity = 0
								end
							end
						end
	
						local newlook = CFrame.new(offsetpos, plr[TargetPart.Value].Position) * CFrame.new(projmeta.projectile == 'owl_projectile' and Vector3.zero or Vector3.new(bedwars.BowConstantsTable.RelX, bedwars.BowConstantsTable.RelY, bedwars.BowConstantsTable.RelZ))
						local calc = prediction.SolveTrajectory(newlook.p, projSpeed, gravity, plr[TargetPart.Value].Position, projmeta.projectile == 'telepearl' and Vector3.zero or plr[TargetPart.Value].Velocity, playerGravity, plr.HipHeight, plr.Jumping and 42.6 or nil, rayCheck, plr.Humanoid.FloorMaterial == Enum.Material.Air or math.abs(plr.RootPart.Velocity.Y) > 0.01, plr.RootPart.Position, plr.RootPart, nil, true)
						if calc then
							targetinfo.Targets[plr] = tick() + 1
							return {
								initialVelocity = (CFrame.new(newlook.Position, calc).LookVector * projSpeed) * ((AutoCharge.Enabled or not Aim.Enabled) and 1 or projmeta.velocityMultiplier),
								positionFrom = offsetpos,
								deltaT = lifetime,
								gravitationalAcceleration = gravity,
								drawDurationSeconds = AutoCharge.Enabled and 5 or projmeta.drawDurationSeconds
							}
						end
					end
	
					return old(...)
				end
			else
				bedwars.ProjectileController.calculateImportantLaunchValues = old
			end
		end,
		Tooltip = 'Automatically Adjusts Your Aim to your enemys.'
	})
	Targets = ProjectileAimbot:CreateTargets({
		Players = true,
		Walls = true
	})
	local methods = {'Distance', 'Damage'}
	for i in sortmethods do
		if not table.find(methods, i) then
			table.insert(methods, i)
		end
	end
	Sort = ProjectileAimbot:CreateDropdown({
		Name = 'Target mode',
		List = methods,
		Default = 'Distance'
	})
	TargetPart = ProjectileAimbot:CreateDropdown({
		Name = 'Part',
		List = {'RootPart', 'Head'}
	})
	FOV = ProjectileAimbot:CreateSlider({
		Name = 'FOV',
		Min = 1,
		Max = 1000,
		Default = 1000
	})
	AutoCharge = ProjectileAimbot:CreateToggle({
		Name = 'Auto Charge',
		Function = function(callback)
			if Aim.Object then
				Aim.Object.Visible = callback
			end
		end,
		Default = true,
		Tooltip = 'Fully charges your bow, Allowing your projectile to deal more damage'
	})
	Aim = ProjectileAimbot:CreateToggle({
		Name = 'Aim change',
		Default = true,
		Darker = true,
		Tooltip = 'Changes your trajectory to match charge percentage.'
	})
	OtherProjectiles = ProjectileAimbot:CreateToggle({
		Name = 'Other Projectiles',
		Default = true
	})
	Blacklist = ProjectileAimbot:CreateTextList({
		Name = 'Blacklist',
		Default = {'telepearl'}
	})
end)

run(function()
    local ProjectileAura
    local FireRate
    local Targets
    local Range
    local Sort
    local List
    local rayCheck = RaycastParams.new()
    rayCheck.FilterType = Enum.RaycastFilterType.Include
    local projectileRemote = { InvokeServer = function(self, ...) end }
    local projectileCooldown = 0
    local FireDelays = {}
    task.spawn(function()
    	projectileRemote = bedwars.Handler:Get('ProjectileFire').Remote.instance
    end)
    
    local function getAmmo(check)
    	for _, item in store.inventory.inventory.items do
    		if check.ammoItemTypes and table.find(check.ammoItemTypes, item.itemType) then
    			return item.itemType
    		end
    	end
    	return nil
    end
    local function getProjectiles()
    	local items = {}
    	for _, item in store.inventory.inventory.items do
    		local proj = bedwars.ItemMeta[item.itemType].projectileSource
    		local ammo = proj and getAmmo(proj)
    		if ammo and table.find(List.ListEnabled, ammo) then
    			table.insert(items, {
    				item,
    				ammo,
    				proj.projectileType(ammo),
    				proj,
    			})
    		end
    	end
    	return items
    end
    
    local function getTarget()
    	local plrs = entitylib.AllPosition({
    		Part = 'RootPart',
    		Range = Range.Value,
    		Sort = sortmethods[Sort.Value],
    		Players = Targets.Players.Enabled,
    		NPCs = Targets.NPCs.Enabled,
    		Limit = 10
    	})
    	if #plrs > 0 then
    		for _, v in plrs do
    			if not Targets.Walls.Enabled or not entitylib.Wallcheck(entitylib.character.Head.Position, v.RootPart.Position, {gameCamera, lplr.Character, v.Character}) then
    				return v
    			end
    		end
    	end
    	return nil
    end
    
    ProjectileAura = vape.Categories.Blatant:CreateModule({
    	Name = 'ProjectileAura',
    	Function = function(callback)
    		if callback then
    			repeat
    				if (workspace:GetServerTimeNow() - bedwars.SwordController.lastAttack) > 0.5 then
    					local ent = getTarget()
    					if ent then
    						local pos = entitylib.character.RootPart.Position
    						for _, data in getProjectiles() do
    							local item, ammo, projectile, itemMeta = unpack(data)
    							if (FireDelays[item.itemType] or 0) < tick() then
    								rayCheck.FilterDescendantsInstances = {workspace.Map}
    								local meta = bedwars.ProjectileMeta[projectile]
    								local projSpeed, gravity = meta.launchVelocity, meta.gravitationalAcceleration or 196.2
    
    								targetinfo.Targets[ent] = tick() + 1
														local switched = switchItem(item.tool)
local targetRoot = ent and ent.RootPart
local targetpos = (type(getPosition) == 'function' and getPosition(ent and (ent.Character or ent) or nil, targetRoot)) or (targetRoot and targetRoot.Position or pos)
local calc = prediction and prediction.SolveTrajectory and prediction.SolveTrajectory(pos, projSpeed, gravity, targetpos, targetRoot and targetRoot.AssemblyLinearVelocity or Vector3.zero, workspace.Gravity, (ent and ent.HipHeight or 0) + 2, ent and ent.Jumping and 42.6 or nil, rayCheck)
if calc then
    									task.spawn(function()
    										local dir, id = CFrame.lookAt(pos, calc).LookVector, httpService:GenerateGUID(true)
    										local shootPosition = (CFrame.new(pos, calc) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ))).Position
    										projectileCooldown = 9e9
    										local _, res = pcall(function() return projectileRemote:InvokeServer(
    											item.tool,
    											ammo,
    											projectile,
    											shootPosition,
    											pos,
    											dir * projSpeed,
    											id,
    											{ 
    												drawDurationSeconds = 1, 
    												shotId = httpService:GenerateGUID(false) 
    											},
    											workspace:GetServerTimeNow() - 0.045
    										) end)
    										projectileCooldown = tick()
    										if not res then
    											FireDelays[item.itemType] = tick()
    										else
    											--res.Parent = replicatedStorage
    											local shoot = itemMeta.launchSound
    											shoot = shoot and shoot[math.random(1, #shoot)] or nil
    											if shoot then
    											end
    										end
    									end)
    
    									FireDelays[item.itemType] = tick() + itemMeta.fireDelaySec
    									if switched then
    										repeat task.wait() until tick() > projectileCooldown
    										if FireRate.Value > 0 then
    											task.wait(FireRate.Value)
    										end
    									end
    								end
    							end
    						end
    					end
    				end
    				task.wait(0.012)
    			until not ProjectileAura.Enabled
    		end
    	end,
    	Tooltip = 'Shoots people around you',
    })
    Targets = ProjectileAura:CreateTargets({
    	Players = true,
    	Walls = true,
    })
    local methods = {'Damage', 'Distance'}
    for i in sortmethods do
    	if not table.find(methods, i) then
    		table.insert(methods, i)
    	end
    end
    Sort = ProjectileAura:CreateDropdown({
    	Name = 'Target Mode',
    	List = methods,
    	Default = 'Distance'
    })
    List = ProjectileAura:CreateTextList({
    	Name = 'Projectiles',
    	Default = {'arrow', 'snowball'},
    })
    FireRate = ProjectileAura:CreateSlider({
    	Name = 'Fire Rate',
    	Min = 0,
    	Max = 2,
    	Default = 0.02,
    	Decimal = 100,
    	Suffix = 'seconds'
    })
    Range = ProjectileAura:CreateSlider({
    	Name = 'Range',
    	Min = 1,
    	Max = 50,
    	Default = 50,
    	Suffix = function(val)
    		return val == 1 and 'stud' or 'studs'
    	end,
    })
end)


run(function()
	local Speed
	local Value
	local WallCheck
	local AutoJump
	local AlwaysJump
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true
	
	Speed = vape.Categories.Blatant:CreateModule({
		Name = 'Speed',
		Function = function(callback)
			frictionTable.Speed = callback or nil
			updateVelocity()
			pcall(function()
				debug.setconstant(bedwars.WindWalkerController.updateSpeed, 7, callback and 'constantSpeedMultiplier' or 'moveSpeedMultiplier')
			end)
	
			if callback then
				Speed:Clean(runService.PreSimulation:Connect(function(dt)
					bedwars.StatefulEntityKnockbackController.lastImpulseTime = callback and math.huge or time()
					if entitylib.isAlive and not Fly.Enabled and not InfiniteFly.Enabled and not LongJump.Enabled and isnetworkowner(entitylib.character.RootPart) then
						local state = entitylib.character.Humanoid:GetState()
						if state == Enum.HumanoidStateType.Climbing then return end
	
						local root, velo = entitylib.character.RootPart, getSpeed()
						local moveDirection = AntiFallDirection or entitylib.character.Humanoid.MoveDirection
						
						-- Check if krystal momentum is high (full stamina equivalent) only when Glacial Skater kit is equipped
						local krystalMomentumHigh = false
						if store.equippedKit == 'glacial_skater' then
							if bedwars.GlacialSkaterController and bedwars.GlacialSkaterController.momentum then
								krystalMomentumHigh = bedwars.GlacialSkaterController.momentum >= 100
							elseif store.momentum then
								krystalMomentumHigh = store.momentum >= 100
							end
						end
						
						-- Use 35 speed if krystal momentum is high, otherwise use slider value
						local speedValue = krystalMomentumHigh and 35 or Value.Value
						local destination = (moveDirection * math.max(speedValue - velo, 0) * dt)
	
						if WallCheck.Enabled then
							rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
							rayCheck.CollisionGroup = root.CollisionGroup
							local ray = workspace:Raycast(root.Position, destination, rayCheck)
							if ray then
								destination = ((ray.Position + ray.Normal) - root.Position)
							end
						end
	
						root.CFrame += destination
						root.AssemblyLinearVelocity = (moveDirection * velo) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
						if AutoJump.Enabled and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed) and moveDirection ~= Vector3.zero and (Attacking or AlwaysJump.Enabled) then
							entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
						end
					end
				end))
			end
		end,
		ExtraText = function()
			return 'Heatseeker'
		end,
		Tooltip = 'Increases your movement with various methods.'
	})
	Value = Speed:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 23,
		Default = 23,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	WallCheck = Speed:CreateToggle({
		Name = 'Wall Check',
		Default = true
	})
	AutoJump = Speed:CreateToggle({
		Name = 'AutoJump',
		Function = function(callback)
			AlwaysJump.Object.Visible = callback
		end
	})
	AlwaysJump = Speed:CreateToggle({
		Name = 'Always Jump',
		Visible = false,
		Darker = true
	})
end)

	
run(function()
	local BedESP
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local function Added(bed)
		if not BedESP.Enabled then return end
		local BedFolder = Instance.new('Folder')
		BedFolder.Parent = Folder
		Reference[bed] = BedFolder
		local parts = bed:GetChildren()
		table.sort(parts, function(a, b)
			return a.Name > b.Name
		end)
	
		for _, part in parts do
			if part:IsA('BasePart') and part.Name ~= 'Blanket' then
				local handle = Instance.new('BoxHandleAdornment')
				handle.Size = part.Size + Vector3.new(.01, .01, .01)
				handle.AlwaysOnTop = true
				handle.ZIndex = 2
				handle.Visible = true
				handle.Adornee = part
				handle.Color3 = part.Color
				if part.Name == 'Legs' then
					handle.Color3 = Color3.fromRGB(167, 112, 64)
					handle.Size = part.Size + Vector3.new(.01, -1, .01)
					handle.CFrame = CFrame.new(0, -0.4, 0)
					handle.ZIndex = 0
				end
				handle.Parent = BedFolder
			end
		end
	
		table.clear(parts)
	end
	
	BedESP = vape.Categories.Render:CreateModule({
		Name = 'BedESP',
		Function = function(callback)
			if callback then
				BedESP:Clean(collectionService:GetInstanceAddedSignal('bed'):Connect(function(bed)
					task.delay(0.2, Added, bed)
				end))
				BedESP:Clean(collectionService:GetInstanceRemovedSignal('bed'):Connect(function(bed)
					if Reference[bed] then
						Reference[bed]:Destroy()
						Reference[bed] = nil
					end
				end))
				for _, bed in collectionService:GetTagged('bed') do
					Added(bed)
				end
			else
				Folder:ClearAllChildren()
				table.clear(Reference)
			end
		end,
		Tooltip = 'Render Beds through walls'
	})
end)
	
run(function()
	local Health
	
	Health = vape.Categories.Render:CreateModule({
		Name = 'Health',
		Function = function(callback)
			if callback then
				local label = Instance.new('TextLabel')
				label.Size = UDim2.fromOffset(100, 20)
				label.Position = UDim2.new(0.5, 6, 0.5, 30)
				label.BackgroundTransparency = 1
				label.AnchorPoint = Vector2.new(0.5, 0)
				label.Text = entitylib.isAlive and math.round(lplr.Character:GetAttribute('Health'))..' ❤️' or ''
				label.TextColor3 = entitylib.isAlive and Color3.fromHSV((lplr.Character:GetAttribute('Health') / lplr.Character:GetAttribute('MaxHealth')) / 2.8, 0.86, 1) or Color3.new()
				label.TextSize = 18
				label.Font = Enum.Font.Arial
				label.Parent = vape.gui
				Health:Clean(label)
				Health:Clean(vapeEvents.AttributeChanged.Event:Connect(function()
					label.Text = entitylib.isAlive and math.round(lplr.Character:GetAttribute('Health'))..' ❤️' or ''
					label.TextColor3 = entitylib.isAlive and Color3.fromHSV((lplr.Character:GetAttribute('Health') / lplr.Character:GetAttribute('MaxHealth')) / 2.8, 0.86, 1) or Color3.new()
				end))
			end
		end,
		Tooltip = 'Displays your health in the center of your screen.'
	})
end)
	
run(function()
	local KitESP
	local Background
	local Color = {}
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local ESPKits = {
		alchemist = {'alchemist_ingedients', 'wild_flower'},
		beekeeper = {'bee', 'bee'},
		bigman = {'treeOrb', 'natures_essence_1'},
		ghost_catcher = {'ghost', 'ghost_orb'},
		metal_detector = {'hidden-metal', 'iron'},
		sheep_herder = {'SheepModel', 'purple_hay_bale'},
		sorcerer = {'alchemy_crystal', 'wild_flower'},
		star_collector = {'stars', 'crit_star'}
	}
	
	local function Added(v, icon)
		local billboard = Instance.new('BillboardGui')
		billboard.Parent = Folder
		billboard.Name = icon
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		billboard.Size = UDim2.fromOffset(36, 36)
		billboard.AlwaysOnTop = true
		billboard.ClipsDescendants = false
		billboard.Adornee = v
		local blur = addBlur(billboard)
		blur.Visible = Background.Enabled
		local image = Instance.new('ImageLabel')
		image.Size = UDim2.fromOffset(36, 36)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
		image.BackgroundTransparency = 1 - (Background.Enabled and Color.Opacity or 0)
		image.BorderSizePixel = 0
		image.Image = bedwars.getIcon({itemType = icon}, true)
		image.Parent = billboard
		local uicorner = Instance.new('UICorner')
		uicorner.CornerRadius = UDim.new(0, 4)
		uicorner.Parent = image
		Reference[v] = billboard
	end
	
	local function addKit(tag, icon)
		KitESP:Clean(collectionService:GetInstanceAddedSignal(tag):Connect(function(v)
			Added(v.PrimaryPart, icon)
		end))
		KitESP:Clean(collectionService:GetInstanceRemovedSignal(tag):Connect(function(v)
			if Reference[v.PrimaryPart] then
				Reference[v.PrimaryPart]:Destroy()
				Reference[v.PrimaryPart] = nil
			end
		end))
		for _, v in collectionService:GetTagged(tag) do
			Added(v.PrimaryPart, icon)
		end
	end
	
	KitESP = vape.Categories.Render:CreateModule({
		Name = 'KitESP',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.equippedKit ~= '' or (not KitESP.Enabled)
				local kit = KitESP.Enabled and ESPKits[store.equippedKit] or nil
				if kit then
					addKit(kit[1], kit[2])
				end
			else
				Folder:ClearAllChildren()
				table.clear(Reference)
			end
		end,
		Tooltip = 'ESP for certain kit related objects'
	})
	Background = KitESP:CreateToggle({
		Name = 'Background',
		Function = function(callback)
			if Color.Object then Color.Object.Visible = callback end
			for _, v in Reference do
				v.ImageLabel.BackgroundTransparency = 1 - (callback and Color.Opacity or 0)
				v.Blur.Visible = callback
			end
		end,
		Default = true
	})
	Color = KitESP:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			for _, v in Reference do
				v.ImageLabel.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				v.ImageLabel.BackgroundTransparency = 1 - opacity
			end
		end,
		Darker = true
	})
end)
	
run(function()
	local StorageESP
	local List
	local Background
	local Color = {}
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local function nearStorageItem(item)
		for _, v in List.ListEnabled do
			if item:find(v) then return v end
		end
	end
	
	local function refreshAdornee(v)
		local chest = v.Adornee:FindFirstChild('ChestFolderValue')
		chest = chest and chest.Value or nil
		if not chest then
			v.Enabled = false
			return
		end
	
		local chestitems = chest and chest:GetChildren() or {}
		for _, obj in v.Frame:GetChildren() do
			if obj:IsA('ImageLabel') and obj.Name ~= 'Blur' then
				obj:Destroy()
			end
		end
	
		v.Enabled = false
		local alreadygot = {}
		for _, item in chestitems do
			if not alreadygot[item.Name] and (table.find(List.ListEnabled, item.Name) or nearStorageItem(item.Name)) then
				alreadygot[item.Name] = true
				v.Enabled = true
				local blockimage = Instance.new('ImageLabel')
				blockimage.Size = UDim2.fromOffset(32, 32)
				blockimage.BackgroundTransparency = 1
				blockimage.Image = bedwars.getIcon({itemType = item.Name}, true)
				blockimage.Parent = v.Frame
			end
		end
		table.clear(chestitems)
	end
	
	local function Added(v)
		local chest = v:WaitForChild('ChestFolderValue', 3)
		if not (chest and StorageESP.Enabled) then return end
		chest = chest.Value
		local billboard = Instance.new('BillboardGui')
		billboard.Parent = Folder
		billboard.Name = 'chest'
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		billboard.Size = UDim2.fromOffset(36, 36)
		billboard.AlwaysOnTop = true
		billboard.ClipsDescendants = false
		billboard.Adornee = v
		local blur = addBlur(billboard)
		blur.Visible = Background.Enabled
		local frame = Instance.new('Frame')
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
		frame.BackgroundTransparency = 1 - (Background.Enabled and Color.Opacity or 0)
		frame.Parent = billboard
		local layout = Instance.new('UIListLayout')
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
			billboard.Size = UDim2.fromOffset(math.max(layout.AbsoluteContentSize.X + 4, 36), 36)
		end)
		layout.Parent = frame
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = frame
		Reference[v] = billboard
		StorageESP:Clean(chest.ChildAdded:Connect(function(item)
			if table.find(List.ListEnabled, item.Name) or nearStorageItem(item.Name) then
				refreshAdornee(billboard)
			end
		end))
		StorageESP:Clean(chest.ChildRemoved:Connect(function(item)
			if table.find(List.ListEnabled, item.Name) or nearStorageItem(item.Name) then
				refreshAdornee(billboard)
			end
		end))
		task.spawn(refreshAdornee, billboard)
	end
	
	StorageESP = vape.Categories.Render:CreateModule({
		Name = 'StorageESP',
		Function = function(callback)
			if callback then
				StorageESP:Clean(collectionService:GetInstanceAddedSignal('chest'):Connect(Added))
				for _, v in collectionService:GetTagged('chest') do
					task.spawn(Added, v)
				end
			else
				table.clear(Reference)
				Folder:ClearAllChildren()
			end
		end,
		Tooltip = 'Displays items in chests'
	})
	List = StorageESP:CreateTextList({
		Name = 'Item',
		Function = function()
			for _, v in Reference do
				task.spawn(refreshAdornee, v)
			end
		end
	})
	Background = StorageESP:CreateToggle({
		Name = 'Background',
		Function = function(callback)
			if Color.Object then Color.Object.Visible = callback end
			for _, v in Reference do
				v.Frame.BackgroundTransparency = 1 - (callback and Color.Opacity or 0)
				v.Blur.Visible = callback
			end
		end,
		Default = true
	})
	Color = StorageESP:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			for _, v in Reference do
				v.Frame.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				v.Frame.BackgroundTransparency = 1 - opacity
			end
		end,
		Darker = true
	})
end)
	
run(function()
	local AutoBalloon
	
	AutoBalloon = vape.Categories.Utility:CreateModule({
		Name = 'AutoBalloon',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.matchState ~= 0 or (not AutoBalloon.Enabled)
				if not AutoBalloon.Enabled then return end
	
				local lowestpoint = math.huge
				for _, v in store.blocks do
					local point = (v.Position.Y - (v.Size.Y / 2)) - 50
					if point < lowestpoint then 
						lowestpoint = point 
					end
				end
	
				repeat
					if entitylib.isAlive then
						if entitylib.character.RootPart.Position.Y < lowestpoint and (lplr.Character:GetAttribute('InflatedBalloons') or 0) < 3 then
							local balloon = getItem('balloon')
							if balloon then
								for _ = 1, 3 do 
									bedwars.BalloonController:inflateBalloon() 
								end
							end
							task.wait(0.1)
						end
					end
					task.wait(0.1)
				until not AutoBalloon.Enabled
			end
		end,
		Tooltip = 'Inflates when you fall into the void'
	})
end)
	
run(function()
	local AutoKit
	local Legit
	local Toggles = {}
	
	local function kitCollection(id, func, range, specific)
		local objs = type(id) == 'table' and id or collection(id, AutoKit)
		repeat
			if entitylib.isAlive then
				local localPosition = entitylib.character.RootPart.Position
				for _, v in objs do
					if (vape.Modules.InfiniteFly or {}).Enabled or not AutoKit.Enabled then break end
					local part = not v:IsA('Model') and v or v.PrimaryPart
					if part and (part.Position - localPosition).Magnitude <= (not Legit.Enabled and specific and math.huge or range) then
						func(v)
					end
				end
			end
			task.wait(0.1)
		until not AutoKit.Enabled
	end
	
	local AutoKitFunctions = {
		battery = function()
			repeat
				if entitylib.isAlive then
					local localPosition = entitylib.character.RootPart.Position
					for i, v in bedwars.BatteryEffectsController.liveBatteries do
						if (v.position - localPosition).Magnitude <= 10 then
							local BatteryInfo = bedwars.BatteryEffectsController:getBatteryInfo(i)
							if not BatteryInfo or BatteryInfo.activateTime >= workspace:GetServerTimeNow() or BatteryInfo.consumeTime + 0.1 >= workspace:GetServerTimeNow() then continue end
							BatteryInfo.consumeTime = workspace:GetServerTimeNow()
							bedwars.Handler:Get('ConsumeBattery'):Fire('SendToServer', {batteryId = i})
						end
					end
				end
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		beekeeper = function()
			kitCollection('bee', function(v)
				bedwars.Handler:Get('PickUpBee'):Fire('SendToServer', {beeId = v:GetAttribute('BeeId')})
			end, 18, false)
		end,
		bigman = function()
			kitCollection('treeOrb', function(v)
				if bedwars.Handler:Get('ConsumeTreeOrb'):Fire('CallServer', {treeOrbSecret = v:GetAttribute('TreeOrbSecret')}) then
					v:Destroy()
				end
			end, 12, false)
		end,
		block_kicker = function()
			local old = bedwars.BlockKickerKitController.getKickBlockProjectileOriginPosition
			bedwars.BlockKickerKitController.getKickBlockProjectileOriginPosition = function(...)
				local origin, dir = select(2, ...)
				local plr = entitylib.EntityMouse({
					Part = 'RootPart',
					Range = 1000,
					Origin = origin,
					Players = true,
					Wallcheck = true
				})
	
				if plr then
					local calc = prediction.SolveTrajectory(origin, 100, 20, plr.RootPart.Position, plr.RootPart.Velocity, workspace.Gravity, plr.HipHeight, plr.Jumping and 42.6 or nil)
	
					if calc then
						for i, v in debug.getstack(2) do
							if v == dir then
								debug.setstack(2, i, CFrame.lookAt(origin, calc).LookVector)
							end
						end
					end
				end
	
				return old(...)
			end
	
			AutoKit:Clean(function()
				bedwars.BlockKickerKitController.getKickBlockProjectileOriginPosition = old
			end)
		end,
		cat = function()
			local old = bedwars.CatController.leap
			bedwars.CatController.leap = function(...)
				vapeEvents.CatPounce:Fire()
				return old(...)
			end
	
			AutoKit:Clean(function()
				bedwars.CatController.leap = old
			end)
		end,
		davey = function()
			local old = bedwars.CannonHandController.launchSelf
			bedwars.CannonHandController.launchSelf = function(...)
				local res = {old(...)}
				local self, block = ...
	
				if block:GetAttribute('PlacedByUserId') == lplr.UserId and (block.Position - entitylib.character.RootPart.Position).Magnitude < 30 then
					task.spawn(bedwars.breakBlock, block, false)
				end
	
				return unpack(res)
			end
	
			AutoKit:Clean(function()
				bedwars.CannonHandController.launchSelf = old
			end)
		end,
		dragon_slayer = function()
			kitCollection('KaliyahPunchInteraction', function(v)
				bedwars.DragonSlayerController:deleteEmblem(v)
				bedwars.DragonSlayerController:playPunchAnimation(Vector3.zero)
				bedwars.Handler:Get('RequestDragonPunch'):Fire('SendToServer', {
					target = v
				})
			end, 18, true)
		end,
		farmer_cletus = function()
			kitCollection('HarvestableCrop', function(v)
				if bedwars.Handler:Get('HarvestCrop'):Fire('CallServer', {position = bedwars.BlockController:getBlockPosition(v.Position)}) then
					bedwars.GameAnimationUtil:playAnimation(lplr.Character, bedwars.AnimationType.PUNCH)
					bedwars.AudioManager:playAudio(bedwars.SoundList.CROP_HARVEST)
				end
			end, 10, false)
		end,
		fisherman = function()
			local old = bedwars.FishingMinigameController.startMinigame
			bedwars.FishingMinigameController.startMinigame = function(_, _, result)
				result({win = true})
			end
	
			AutoKit:Clean(function()
				bedwars.FishingMinigameController.startMinigame = old
			end)
		end,
		gingerbread_man = function()
			local old = bedwars.LaunchPadController.attemptLaunch
			bedwars.LaunchPadController.attemptLaunch = function(...)
				local res = {old(...)}
				local self, block = ...
	
				if (workspace:GetServerTimeNow() - self.lastLaunch) < 0.4 then
					if block:GetAttribute('PlacedByUserId') == lplr.UserId and (block.Position - entitylib.character.RootPart.Position).Magnitude < 30 then
						task.spawn(bedwars.breakBlock, block, false)
					end
				end
	
				return unpack(res)
			end
	
			AutoKit:Clean(function()
				bedwars.LaunchPadController.attemptLaunch = old
			end)
		end,
		hannah = function()
			kitCollection('HannahExecuteInteraction', function(v)
				local billboard = bedwars.Handler:Get('HannahPromptTrigger'):Fire('CallServer', {
					user = lplr,
					victimEntity = v
				}) and v:FindFirstChild('Hannah Execution Icon')
	
				if billboard then
					billboard:Destroy()
				end
			end, 30, true)
		end,
		jailor = function()
			kitCollection('jailor_soul', function(v)
				bedwars.JailorController:collectEntity(lplr, v, 'JailorSoul')
			end, 20, false)
		end,
		grim_reaper = function()
			kitCollection(bedwars.GrimReaperController.soulsByPosition, function(v)
				if entitylib.isAlive and lplr.Character:GetAttribute('Health') <= (lplr.Character:GetAttribute('MaxHealth') / 4) and (not lplr.Character:GetAttribute('GrimReaperChannel')) then
					bedwars.Handler:Get('ConsumeGrimReaperSoul'):Fire('CallServer', {
						secret = v:GetAttribute('GrimReaperSoulSecret')
					})
				end
			end, 120, false)
		end,
		melody = function()
			repeat
				local mag, hp, ent = 30, math.huge
				if entitylib.isAlive then
					local localPosition = entitylib.character.RootPart.Position
					for _, v in entitylib.List do
						if v.Player and v.Player:GetAttribute('Team') == lplr:GetAttribute('Team') then
							local newmag = (localPosition - v.RootPart.Position).Magnitude
							if newmag <= mag and v.Health < hp and v.Health < v.MaxHealth then
								mag, hp, ent = newmag, v.Health, v
							end
						end
					end
				end
	
				if ent and getItem('guitar') then
					bedwars.Handler:Get('GuitarHeal'):Fire('SendToServer', {
						healTarget = ent.Character
					})
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		metal_detector = function()
			kitCollection('hidden-metal', function(v)
				bedwars.Handler:Get('CollectCollectableEntity'):Fire('SendToServer', {
					id = v:GetAttribute('Id')
				})
			end, 20, false)
		end,
		miner = function()
			kitCollection('petrified-player', function(v)
				bedwars.Handler:Get('DestroyPetrifiedPlayer'):Fire('SendToServer', {
					petrifyId = v:GetAttribute('PetrifyId')
				})
			end, 6, true)
		end,
		pinata = function()
			kitCollection(lplr.Name..':pinata', function(v)
				if getItem('candy') then
					bedwars.Handler:Get('DepositCoins'):Fire('CallServer', v)
				end
			end, 6, true)
		end,
		spirit_assassin = function()
			kitCollection('EvelynnSoul', function(v)
				bedwars.SpiritAssassinController:useSpirit(lplr, v)
			end, 120, true)
		end,
		star_collector = function()
			kitCollection('stars', function(v)
				bedwars.StarCollectorController:collectEntity(lplr, v, v.Name)
			end, 20, false)
		end,
		summoner = function()
			repeat
				local plr = entitylib.EntityPosition({
					Range = 31,
					Part = 'RootPart',
					Players = true,
					Sort = sortmethods.Health
				})
	
				if plr and (not Legit.Enabled or (lplr.Character:GetAttribute('Health') or 0) > 0) then
					local localPosition = entitylib.character.RootPart.Position
					local shootDir = CFrame.lookAt(localPosition, plr.RootPart.Position).LookVector
					localPosition += shootDir * math.max((localPosition - plr.RootPart.Position).Magnitude - 16, 0)
	
					bedwars.Handler:Get('SummonerClawAttackRequest'):Fire('SendToServer', {
						position = localPosition,
						direction = shootDir,
						clientTime = workspace:GetServerTimeNow()
					})
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		void_dragon = function()
			local oldflap = bedwars.VoidDragonController.flapWings
			local flapped
	
			bedwars.VoidDragonController.flapWings = function(self)
				if not flapped and bedwars.Handler:Get('DragonFlap'):Fire('CallServer') then
					local modifier = bedwars.SprintController:getMovementStatusModifier():addModifier({
						blockSprint = true,
						constantSpeedMultiplier = 2
					})
					self.SpeedMaid:GiveTask(modifier)
					self.SpeedMaid:GiveTask(function()
						flapped = false
					end)
					flapped = true
				end
			end
	
			AutoKit:Clean(function()
				bedwars.VoidDragonController.flapWings = oldflap
			end)
	
			repeat
				if bedwars.VoidDragonController.inDragonForm then
					local plr = entitylib.EntityPosition({
						Range = 30,
						Part = 'RootPart',
						Players = true
					})
	
					if plr then
						bedwars.Handler:Get('DragonBreath'):Fire('SendToServer', {
							player = lplr,
							targetPoint = plr.RootPart.Position
						})
					end
				end
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		warlock = function()
			local lastTarget
			repeat
				if store.hand.tool and store.hand.tool.Name == 'warlock_staff' then
					local plr = entitylib.EntityPosition({
						Range = 30,
						Part = 'RootPart',
						Players = true,
						NPCs = true
					})
	
					if plr and plr.Character ~= lastTarget then
						if not bedwars.Handler:Get('WarlockLinkTarget'):Fire('CallServer', {
							target = plr.Character
						}) then
							plr = nil
						end
					end
	
					lastTarget = plr and plr.Character
				else
					lastTarget = nil
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		wizard = function()
			repeat
				local ability = lplr:GetAttribute('WizardAbility')
				if ability and bedwars.AbilityController:canUseAbility(ability, {disableBlockedAbilityAlert = true}) then
					local plr = entitylib.EntityPosition({
						Range = 50,
						Part = 'RootPart',
						Players = true,
						Sort = sortmethods.Health
					})
	
					if plr then
						bedwars.AbilityController:useAbility(ability, newproxy(true), {target = plr.RootPart.Position})
					end
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end
	}
	
	AutoKit = vape.Categories.Utility:CreateModule({
		Name = 'AutoKit',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.equippedKit ~= '' and store.matchState ~= 0 or (not AutoKit.Enabled)
				if AutoKit.Enabled and AutoKitFunctions[store.equippedKit] and Toggles[store.equippedKit].Enabled then
					AutoKitFunctions[store.equippedKit]()
				end
			end
		end,
		Tooltip = 'Automatically uses kit abilities.'
	})
	Legit = AutoKit:CreateToggle({Name = 'Legit Range'})
	local function kitName(kit)
		local meta = bedwars.BedwarsKitMeta[kit]
		return meta and meta.name or kit
	end
	
	local sortTable = {}
	for i in AutoKitFunctions do
		table.insert(sortTable, i)
	end
	table.sort(sortTable, function(a, b)
		return kitName(a) < kitName(b)
	end)
	for _, v in sortTable do
		Toggles[v] = AutoKit:CreateToggle({
			Name = kitName(v),
			Default = true
		})
	end
end)
	
run(function()
	local AutoPearl
	local Legit
	local Back
	local Check
	local LandCheck
	local BackDelay
	local Limit
	
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true
	rayCheck.FilterType = Enum.RaycastFilterType.Include
	
	local function firePearl(pos, spot, item)
		local hotbar, old = getHotbar(item.tool), store.hand
	
		switchItem(item.tool)
		if Legit.Enabled and hotbar then
			hotbarSwitch(hotbar)
		end
	
		local meta = bedwars.ProjectileMeta.telepearl
		local calc = prediction.SolveTrajectory(pos, meta.launchVelocity, meta.gravitationalAcceleration, spot, Vector3.zero, workspace.Gravity, 0, 0)
		local landed = false
	
		if calc then
			local dir = CFrame.lookAt(pos, calc).LookVector * meta.launchVelocity
			local projectile = bedwars.ProjectileController:createLocalProjectile(meta, 'telepearl', 'telepearl', pos, nil, dir, {drawDurationSeconds = 1})
			local res = bedwars.Handler:Get('ProjectileFire'):Fire('CallServer',
				item.tool,
				'telepearl',
				'telepearl',
				pos,
				pos,
				dir,
				httpService:GenerateGUID(true),
				{
		drawDurationSeconds = 1,
		shotId = httpService:GenerateGUID(false)
		},
				workspace:GetServerTimeNow() - 0.045
			)
			task.spawn(function()
				local timeout = tick() + 10
				repeat
					task.wait()
				until not AutoPearl.Enabled or not projectile or not projectile.Parent or tick() >= timeout
				landed = true
			end)
			if res then
				res.Parent = replicatedStorage
			end
		else
			landed = true
		end
	
		if Back.Enabled and LandCheck.Enabled then
			repeat
				task.wait()
			until landed or not AutoPearl.Enabled
		end
		if Back.Enabled and old and old.tool then
			task.wait(BackDelay:GetRandomValue())
			switchItem(old.tool)
			if Legit.Enabled and getHotbar(old.tool) then
				hotbarSwitch(getHotbar(old.tool))
			end
		end
	end
	
	local function findNearGround(origin)
		for _, v in {Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1)} do
			for i = 1, 24 do
				local ray = workspace:Raycast((origin.Position + (Vector3.yAxis * 3)) + (v * i), Vector3.new(0, -60, 0), rayCheck)
				if ray then
					return ray.Position
				end
			end
		end
		return nil
	end
	
	AutoPearl = vape.Categories.Utility:CreateModule({
		Name = 'AutoPearl',
		Function = function(callback)
			if callback then
				local check, lasty
				repeat
					if entitylib.isAlive and (not Limit.Enabled or store.hand.tool and store.hand.tool.Name == 'telepearl') then
						local root = entitylib.character.RootPart
						local pearl = getItem('telepearl')
						rayCheck.FilterDescendantsInstances = {store.map}
						rayCheck.CollisionGroup = root.CollisionGroup
	
						if entitylib.character.Humanoid.FloorMaterial ~= Enum.Material.Air then
							lasty = root.CFrame
						end
	
						if pearl and root.Velocity.Y < -100 and not workspace:Raycast(root.Position, Vector3.new(0, -200, 0), rayCheck) then
							if not check then
								check = true
								local ground = findNearGround(root.CFrame + Vector3.new(0, 40, 0)) or findNearGround(lasty and lasty + Vector3.new(0, 5, 0) or root.CFrame)
								if ground then
									firePearl(root.Position, ground, pearl)
								end
							end
						else
							check = false
						end
					end
					task.wait(0.1)
				until not AutoPearl.Enabled
			end
		end,
		Tooltip = 'Automatically throws a pearl onto nearby ground after\nfalling a certain distance.'
	})
	Legit = AutoPearl:CreateToggle({
		Name = 'Legit Switch',
		Tooltip = 'Visualizes the switching clientside',
		Default = true
	})
	Back = AutoPearl:CreateToggle({
		Name = 'Switch back',
		Default = true,
		Function = function(callback)
			if BackDelay then
				BackDelay.Object.Visible = callback
			end
			if LandCheck then
				LandCheck.Object.Visible = callback
			end
		end,
		Tooltip = 'Switches back to the last slot before pearl'
	})
	LandCheck = AutoPearl:CreateToggle({
		Name = 'Only after landed',
		Tooltip = 'Only switches back after your pearl landed',
		Darker = true
	})
	Check = AutoPearl:CreateToggle({
		Name = 'Pearl check',
		Tooltip = 'Doesn\'t throw a pearl if ur already pearling',
		Default = true
	})
	BackDelay = AutoPearl:CreateTwoSlider({
		Name = 'Switch Back Delay',
		Min = 0,
		Max = 2,
		DefaultMin = 0.1,
		DefaultMax = 0.2,
		Darker = true
	})
	Limit = AutoPearl:CreateToggle({
		Name = 'Limit to item',
		Tooltip = 'Only throws pearl when holding a pearl'
	})
end)
	
run(function()
    local AutoPlay
    local Random
    
    local function isEveryoneDead()
        return #bedwars.Store:getState().Party.members <= 0
    end
    
    local function joinQueue()
        if not bedwars.Store:getState().Game.customMatch and bedwars.Store:getState().Party.leader.userId == lplr.UserId and bedwars.Store:getState().Party.queueState == 0 then
            if Random.Enabled then
                local listofmodes = {}
                for i, v in bedwars.QueueMeta do
                    if not v.disabled and not v.voiceChatOnly and not v.rankCategory then 
                        table.insert(listofmodes, i) 
                    end
                end
                bedwars.QueueController:joinQueue(listofmodes[math.random(1, #listofmodes)])
            else
                bedwars.QueueController:joinQueue(store.queueType)
            end
        end
    end
    
    AutoPlay = vape.Categories.Utility:CreateModule({
        Name = 'AutoPlay',
        Function = function(callback)
            if callback then
                AutoPlay:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
                    if deathTable.finalKill and deathTable.entityInstance == lplr.Character and isEveryoneDead() and store.matchState ~= 2 then
                        joinQueue()
                    end
                end))
                AutoPlay:Clean(vapeEvents.MatchEndEvent.Event:Connect(joinQueue))
            end
        end,
        Tooltip = 'Automatically queues after the match ends.'
    })
    Random = AutoPlay:CreateToggle({
        Name = 'Random',
        Tooltip = 'Chooses a random mode'
    })
end)
	
run(function()
	local shooting, old = false
	
	local function getCrossbows()
		local crossbows = {}
		for i, v in store.inventory.hotbar do
			if v.item and v.item.itemType:find('crossbow') and i ~= (store.inventory.hotbarSlot + 1) then table.insert(crossbows, i - 1) end
		end
		return crossbows
	end
	
	vape.Categories.Utility:CreateModule({
		Name = 'AutoShoot',
		Function = function(callback)
			if callback then
				old = bedwars.ProjectileController.createLocalProjectile
				bedwars.ProjectileController.createLocalProjectile = function(...)
					local source, data, proj = ...
					if source and (proj == 'arrow' or proj == 'fireball') and not shooting then
						task.spawn(function()
							local bows = getCrossbows()
							if #bows > 0 then
								shooting = true
								task.wait(0.15)
								local selected = store.inventory.hotbarSlot
								for _, v in getCrossbows() do
									if hotbarSwitch(v) then
										task.wait(0.05)
										mouse1click()
										task.wait(0.05)
									end
								end
								hotbarSwitch(selected)
								shooting = false
							end
						end)
					end
					return old(...)
				end
			else
				bedwars.ProjectileController.createLocalProjectile = old
			end
		end,
		Tooltip = 'Automatically crossbow macro\'s'
	})
	
end)
	
run(function()
	local AutoToxic
	local GG
	local Toggles, Lists, said, dead = {}, {}, {}
	
	local function sendMessage(name, obj, default)
		local tab = Lists[name].ListEnabled
		local custommsg = #tab > 0 and tab[math.random(1, #tab)] or default
		if not custommsg then return end
		if #tab > 1 and custommsg == said[name] then
			repeat 
				task.wait() 
				custommsg = tab[math.random(1, #tab)] 
			until custommsg ~= said[name]
		end
		said[name] = custommsg
	
		custommsg = custommsg and custommsg:gsub('<obj>', obj or '') or ''
		if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			textChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync(custommsg)
		else
			replicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(custommsg, 'All')
		end
	end
	
	AutoToxic = vape.Categories.Utility:CreateModule({
		Name = 'AutoToxic',
		Function = function(callback)
			if callback then
				AutoToxic:Clean(vapeEvents.BedwarsBedBreak.Event:Connect(function(bedTable)
					if Toggles.BedDestroyed.Enabled and bedTable.brokenBedTeam.id == lplr:GetAttribute('Team') then
						sendMessage('BedDestroyed', (bedTable.player.DisplayName or bedTable.player.Name), 'how dare you >:( | <obj>')
					elseif Toggles.Bed.Enabled and bedTable.player.UserId == lplr.UserId then
						local team = bedwars.QueueMeta[store.queueType].teams[tonumber(bedTable.brokenBedTeam.id)]
						sendMessage('Bed', team and team.displayName:lower() or 'white', 'nice bed lul | <obj>')
					end
				end))
				AutoToxic:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
					if deathTable.finalKill then
						local killer = playersService:GetPlayerFromCharacter(deathTable.fromEntity)
						local killed = playersService:GetPlayerFromCharacter(deathTable.entityInstance)
						if not killed or not killer then return end
						if killed == lplr then
							if (not dead) and killer ~= lplr and Toggles.Death.Enabled then
								dead = true
								sendMessage('Death', (killer.DisplayName or killer.Name), 'my gaming chair subscription expired :( | <obj>')
							end
						elseif killer == lplr and Toggles.Kill.Enabled then
							sendMessage('Kill', (killed.DisplayName or killed.Name), 'vxp on top | <obj>')
						end
					end
				end))
				AutoToxic:Clean(vapeEvents.MatchEndEvent.Event:Connect(function(winstuff)
					if GG.Enabled then
						if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
							textChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync('gg')
						else
							replicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer('gg', 'All')
						end
					end
					
					local myTeam = bedwars.Store:getState().Game.myTeam
					if myTeam and myTeam.id == winstuff.winningTeamId or lplr.Neutral then
						if Toggles.Win.Enabled then 
							sendMessage('Win', nil, 'yall garbage') 
						end
					end
				end))
			end
		end,
		Tooltip = 'Says a message after a certain action'
	})
	GG = AutoToxic:CreateToggle({
		Name = 'AutoGG',
		Default = true
	})
	for _, v in {'Kill', 'Death', 'Bed', 'BedDestroyed', 'Win'} do
		Toggles[v] = AutoToxic:CreateToggle({
			Name = v..' ',
			Function = function(callback)
				if Lists[v] then
					Lists[v].Object.Visible = callback
				end
			end
		})
		Lists[v] = AutoToxic:CreateTextList({
			Name = v,
			Darker = true,
			Visible = false
		})
	end
end)
	
run(function()
	local AutoVoidDrop
	local OwlCheck
	
	AutoVoidDrop = vape.Categories.Utility:CreateModule({
		Name = 'AutoVoidDrop',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.matchState ~= 0 or (not AutoVoidDrop.Enabled)
				if not AutoVoidDrop.Enabled then return end
	
				local lowestpoint = math.huge
				for _, v in store.blocks do
					local point = (v.Position.Y - (v.Size.Y / 2)) - 50
					if point < lowestpoint then
						lowestpoint = point
					end
				end
	
				repeat
					if entitylib.isAlive then
						local root = entitylib.character.RootPart
						if root.Position.Y < lowestpoint and (lplr.Character:GetAttribute('InflatedBalloons') or 0) <= 0 and not getItem('balloon') then
							if not OwlCheck.Enabled or not root:FindFirstChild('OwlLiftForce') then
								for _, item in {'iron', 'diamond', 'emerald', 'gold'} do
									item = getItem(item)
									if item then
										item = bedwars.Client:Get(remotes.DropItem):CallServer({
											item = item.tool,
											amount = item.amount
										})
	
										if item then
											item:SetAttribute('ClientDropTime', tick() + 100)
										end
									end
								end
							end
						end
					end
	
					task.wait(0.1)
				until not AutoVoidDrop.Enabled
			end
		end,
		Tooltip = 'Drops resources when you fall into the void'
	})
	OwlCheck = AutoVoidDrop:CreateToggle({
		Name = 'Owl check',
		Default = true,
		Tooltip = 'Refuses to drop items if being picked up by an owl'
	})
end)
	
run(function()
	local MissileTP
	
	MissileTP = vape.Categories.Utility:CreateModule({
		Name = 'MissileTP',
		Function = function(callback)
			if callback then
				MissileTP:Toggle()
				local plr = entitylib.EntityMouse({
					Range = 1000,
					Players = true,
					Part = 'RootPart'
				})
	
				if getItem('guided_missile') and plr then
					local projectile = bedwars.RuntimeLib.await(bedwars.GuidedProjectileController.fireGuidedProjectile:CallServerAsync('guided_missile'))
					if projectile then
						local projectilemodel = projectile.model
						if not projectilemodel.PrimaryPart then
							projectilemodel:GetPropertyChangedSignal('PrimaryPart'):Wait()
						end
	
						local bodyforce = Instance.new('BodyForce')
						bodyforce.Force = Vector3.new(0, projectilemodel.PrimaryPart.AssemblyMass * workspace.Gravity, 0)
						bodyforce.Name = 'AntiGravity'
						bodyforce.Parent = projectilemodel.PrimaryPart
	
						repeat
							projectile.model:SetPrimaryPartCFrame(CFrame.lookAlong(plr.RootPart.CFrame.p, gameCamera.CFrame.LookVector))
							task.wait(0.1)
						until not projectile.model or not projectile.model.Parent
					else
						notif('MissileTP', 'Missile on cooldown.', 3)
					end
				end
			end
		end,
		Tooltip = 'Spawns and teleports a missile to a player\nnear your mouse.'
	})
end)
	
run(function()
	local RavenTP
	
	RavenTP = vape.Categories.Utility:CreateModule({
		Name = 'RavenTP',
		Function = function(callback)
			if callback then
				RavenTP:Toggle()
				local plr = entitylib.EntityMouse({
					Range = 1000,
					Players = true,
					Part = 'RootPart'
				})
	
				if getItem('raven') and plr then
					bedwars.Client:Get(remotes.SpawnRaven):CallServerAsync():andThen(function(projectile)
						if projectile then
							local bodyforce = Instance.new('BodyForce')
							bodyforce.Force = Vector3.new(0, projectile.PrimaryPart.AssemblyMass * workspace.Gravity, 0)
							bodyforce.Parent = projectile.PrimaryPart
	
							if plr then
								task.spawn(function()
									for _ = 1, 20 do
										if plr.RootPart and projectile then
											projectile:SetPrimaryPartCFrame(CFrame.lookAlong(plr.RootPart.Position, gameCamera.CFrame.LookVector))
										end
										task.wait(0.05)
									end
								end)
								task.wait(0.3)
								bedwars.RavenController:detonateRaven()
							end
						end
					end)
				end
			end
		end,
		Tooltip = 'Spawns and teleports a raven to a player\nnear your mouse.'
	})
end)
	
run(function()
    local Scaffold
    local Expand
    local Tower
    local Downwards
    local Diagonal
    local LimitItem
    local Mouse
    local adjacent, lastpos, label = {}, Vector3.zero
    
    for x = -3, 3, 3 do
        for y = -3, 3, 3 do
            for z = -3, 3, 3 do
                local vec = Vector3.new(x, y, z)
                if vec ~= Vector3.zero then
                    table.insert(adjacent, vec)
                end
            end
        end
    end
    
    local function nearCorner(poscheck, pos)
        local startpos = poscheck - Vector3.new(3, 3, 3)
        local endpos = poscheck + Vector3.new(3, 3, 3)
        local check = poscheck + (pos - poscheck).Unit * 100
        return Vector3.new(math.clamp(check.X, startpos.X, endpos.X), math.clamp(check.Y, startpos.Y, endpos.Y), math.clamp(check.Z, startpos.Z, endpos.Z))
    end
    
    local function blockProximity(pos)
        local mag, returned = 60, nil
        local tab = getBlocksInPoints(bedwars.BlockController:getBlockPosition(pos - Vector3.new(21, 21, 21)), bedwars.BlockController:getBlockPosition(pos + Vector3.new(21, 21, 21)))
        for _, v in tab do
            local blockpos = nearCorner(v, pos)
            local newmag = (pos - blockpos).Magnitude
            if newmag < mag then
                mag, returned = newmag, blockpos
            end
        end
        table.clear(tab)
        return returned
    end
    
    local function checkAdjacent(pos)
        for _, v in adjacent do
            if getPlacedBlock(pos + v) then
                return true
            end
        end
        return false
    end
    
    local function getScaffoldBlock()
        if store.hand.toolType == 'block' then
            return store.hand.tool.Name, store.hand.amount
        elseif (not LimitItem.Enabled) then
            local wool, amount = getWool()
            if wool then
                return wool, amount
            else
                for _, item in store.inventory.inventory.items do
                    if bedwars.ItemMeta[item.itemType].block then
                        return item.itemType, item.amount
                    end
                end
            end
        end
    
        return nil, 0
    end
    
    Scaffold = vape.Categories.Utility:CreateModule({
        Name = 'Scaffold',
        Function = function(callback)
            if label then
                label.Visible = callback
            end
    
            if callback then
                repeat
                    if entitylib.isAlive then
                        local wool, amount = getScaffoldBlock()
    
                        if Mouse.Enabled then
                            if not inputService:IsMouseButtonPressed(0) then
                                wool = nil
                            end
                        end
    
                        if label then
                            amount = amount or 0
                            label.Count.Text = 'Amount: <b><font color="rgb(146, 99, 247)">' .. tostring(amount) .. '</font></b>'
                            if wool then
                                local blockImage = nil
                                if bedwars.ItemMeta[wool] and bedwars.ItemMeta[wool].image then
                                    blockImage = bedwars.ItemMeta[wool].image
                                end
                                if blockImage and blockImage ~= label.IconBackground.Icon.Image then
                                    label.IconBackground.Icon.Image = blockImage
                                end
                            end
                        end
    
                        if wool then
                            local root = entitylib.character.RootPart
                            if Tower.Enabled and inputService:IsKeyDown(Enum.KeyCode.Space) and (not inputService:GetFocusedTextBox()) then
                                root.Velocity = Vector3.new(root.Velocity.X, 38, root.Velocity.Z)
                            end
    
                            for i = Expand.Value, 1, -1 do
                                local currentpos = roundPos(root.Position - Vector3.new(0, entitylib.character.HipHeight + (Downwards.Enabled and inputService:IsKeyDown(Enum.KeyCode.LeftShift) and 4.5 or 1.5), 0) + entitylib.character.Humanoid.MoveDirection * (i * 3))
                                if Diagonal.Enabled then
                                    if math.abs(math.round(math.deg(math.atan2(-entitylib.character.Humanoid.MoveDirection.X, -entitylib.character.Humanoid.MoveDirection.Z)) / 45) * 45) % 90 == 45 then
                                        local dt = (lastpos - currentpos)
                                        if ((dt.X == 0 and dt.Z ~= 0) or (dt.X ~= 0 and dt.Z == 0)) and ((lastpos - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 2.5 then
                                            currentpos = lastpos
                                        end
                                    end
                                end
    
                                local block, blockpos = getPlacedBlock(currentpos)
                                if not block then
                                    blockpos = checkAdjacent(blockpos * 3) and blockpos * 3 or blockProximity(currentpos)
                                    if blockpos then
                                        task.spawn(bedwars.placeBlock, blockpos, wool, false)
                                    end
                                end
                                lastpos = currentpos
                            end
                        end
                    end
    
                    task.wait(0.03)
                until not Scaffold.Enabled
            else
                Label = nil
            end
        end,
        Tooltip = 'Helps you make bridges/scaffold walk.'
    })
    Expand = Scaffold:CreateSlider({
        Name = 'Expand',
        Min = 1,
        Max = 6
    })
    Tower = Scaffold:CreateToggle({
        Name = 'Tower',
        Default = true
    })
    Downwards = Scaffold:CreateToggle({
        Name = 'Downwards',
        Default = true
    })
    Diagonal = Scaffold:CreateToggle({
        Name = 'Diagonal',
        Default = true
    })
    LimitItem = Scaffold:CreateToggle({Name = 'Limit to items'})
    Mouse = Scaffold:CreateToggle({Name = 'Require mouse down'})
    Count = Scaffold:CreateToggle({
        Name = 'Block Count',
        Function = function(callback)
            if callback then
                label = Instance.new('Frame')
                label.Size = UDim2.fromOffset(150, 44)
                label.Position = UDim2.new(0.5, 0, 1, -100)
                label.BackgroundColor3 = Color3.fromRGB(119, 60, 247)
                label.BackgroundTransparency = 0.2
                label.AnchorPoint = Vector2.new(0.5, 1)
                label.Visible = Scaffold.Enabled
                label.Parent = vape.gui
                
                local corner = Instance.new('UICorner')
                corner.CornerRadius = UDim.new(0, 12)
                corner.Parent = label
                
                local iconBackground = Instance.new('Frame')
                iconBackground.Name = 'IconBackground'
                iconBackground.Size = UDim2.fromOffset(36, 36)
                iconBackground.Position = UDim2.new(0, 4, 0.5, 0)
                iconBackground.AnchorPoint = Vector2.new(0, 0.5)
                iconBackground.BackgroundColor3 = Color3.fromRGB(80, 40, 166) 
                iconBackground.Parent = label
                
                local iconCorner = Instance.new('UICorner')
                iconCorner.CornerRadius = UDim.new(0, 10)
                iconCorner.Parent = iconBackground
                
                local icon = Instance.new('ImageLabel')
                icon.Name = 'Icon'
                icon.Size = UDim2.fromOffset(24, 24)
                icon.Position = UDim2.new(0.5, 0, 0.5, 0)
                icon.AnchorPoint = Vector2.new(0.5, 0.5)
                icon.BackgroundTransparency = 1
                icon.Image = 'rbxassetid://7072702986'
                icon.Parent = iconBackground
                
                local countLabel = Instance.new('TextLabel')
                countLabel.Name = 'Count'
                countLabel.Size = UDim2.new(1, -48, 1, 0)
                countLabel.Position = UDim2.new(0, 44, 0, 0)
                countLabel.BackgroundTransparency = 1
                countLabel.RichText = true
                countLabel.Text = 'Amount: <b><font color="rgb(146, 99, 247)">0</font></b>'
                countLabel.TextColor3 = Color3.new(1, 1, 1)
                countLabel.TextSize = 18
                countLabel.Font = Enum.Font.BuilderSans
                countLabel.TextXAlignment = Enum.TextXAlignment.Left
                countLabel.Parent = label
            else
                label:Destroy()
                label = nil
            end
        end
    })
end)
	
run(function()
	local ShopTierBypass
	local tiered, nexttier = {}, {}
	
	ShopTierBypass = vape.Categories.Utility:CreateModule({
		Name = 'ShopTierBypass',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.shopLoaded or not ShopTierBypass.Enabled
				if ShopTierBypass.Enabled then
					for _, v in bedwars.Shop.ShopItems do
						tiered[v] = v.tiered
						nexttier[v] = v.nextTier
						v.nextTier = nil
						v.tiered = nil
					end
				end
			else
				for i, v in tiered do
					i.tiered = v
				end
				for i, v in nexttier do
					i.nextTier = v
				end
				table.clear(nexttier)
				table.clear(tiered)
			end
		end,
		Tooltip = 'Lets you buy things like armor early.'
	})
end)
	
run(function()
	local StaffDetector
	local Mode
	local Clans
	local Party
	local Profile
	local Users
	local blacklistedclans = {'gg', 'gg2', 'DV', 'DV2'}
	local blacklisteduserids = {1502104539, 3826146717, 4531785383, 1049767300, 4926350670, 653085195, 184655415, 2752307430, 5087196317, 5744061325, 1536265275}
	local joined = {}
	
	local function getRole(plr, id)
		local suc, res = pcall(function()
			return plr:GetRankInGroup(id)
		end)
		if not suc then
			notif('StaffDetector', res, 30, 'alert')
		end
		return suc and res or 0
	end
	
	local function staffFunction(plr, checktype)
		if not vape.Loaded then
			repeat task.wait() until vape.Loaded
		end
	
		notif('StaffDetector', 'Staff Detected ('..checktype..'): '..plr.Name..' ('..plr.UserId..')', 60, 'alert')
		whitelist.customtags[plr.Name] = {{text = 'GAME STAFF', color = Color3.new(1, 0, 0)}}
	
		if Party.Enabled and not checktype:find('clan') then
			bedwars.PartyController:leaveParty()
		end
	
		if Mode.Value == 'Uninject' then
			task.spawn(function()
				vape:Uninject()
			end)
			game:GetService('StarterGui'):SetCore('SendNotification', {
				Title = 'StaffDetector',
				Text = 'Staff Detected ('..checktype..')\n'..plr.Name..' ('..plr.UserId..')',
				Duration = 60,
			})
		elseif Mode.Value == 'Requeue' then
			bedwars.QueueController:joinQueue(store.queueType)
		elseif Mode.Value == 'Profile' then
			vape.Save = function() end
			if vape.Profile ~= Profile.Value then
				vape:Load(true, Profile.Value)
			end
		elseif Mode.Value == 'AutoConfig' then
			local safe = {'AutoClicker', 'Reach', 'Sprint', 'HitFix', 'StaffDetector'}
			vape.Save = function() end
			for i, v in vape.Modules do
				if not (table.find(safe, i) or v.Category == 'Render') then
					if v.Enabled then
						v:Toggle()
					end
					v:SetBind('')
				end
			end
		end
	end
	
	local function checkFriends(list)
		for _, v in list do
			if joined[v] then
				return joined[v]
			end
		end
		return nil
	end
	
	local function checkJoin(plr, connection)
		if not plr:GetAttribute('Team') and plr:GetAttribute('Spectator') and not bedwars.Store:getState().Game.customMatch then
			connection:Disconnect()
			local tab, pages = {}, playersService:GetFriendsAsync(plr.UserId)
			for _ = 1, 4 do
				for _, v in pages:GetCurrentPage() do
					table.insert(tab, v.Id)
				end
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
	
			local friend = checkFriends(tab)
			if not friend then
				staffFunction(plr, 'impossible_join')
				return true
			else
				notif('StaffDetector', string.format('Spectator %s joined from %s', plr.Name, friend), 20)
			end
		end
	end
	
	local function playerAdded(plr)
		joined[plr.UserId] = plr.Name
		if plr == lplr then return end
	
		if table.find(blacklisteduserids, plr.UserId) or table.find(Users.ListEnabled, tostring(plr.UserId)) then
			staffFunction(plr, 'blacklisted_user')
		elseif getRole(plr, 5774246) >= 100 then
			staffFunction(plr, 'staff_role')
		else
			local connection
			connection = plr:GetAttributeChangedSignal('Spectator'):Connect(function()
				checkJoin(plr, connection)
			end)
			StaffDetector:Clean(connection)
			if checkJoin(plr, connection) then
				return
			end
	
			if not plr:GetAttribute('ClanTag') then
				plr:GetAttributeChangedSignal('ClanTag'):Wait()
			end
	
			if table.find(blacklistedclans, plr:GetAttribute('ClanTag')) and vape.Loaded and Clans.Enabled then
				connection:Disconnect()
				staffFunction(plr, 'blacklisted_clan_'..plr:GetAttribute('ClanTag'):lower())
			end
		end
	end
	
	StaffDetector = vape.Categories.Utility:CreateModule({
		Name = 'StaffDetector',
		Function = function(callback)
			if callback then
				StaffDetector:Clean(playersService.PlayerAdded:Connect(playerAdded))
				for _, v in playersService:GetPlayers() do
					task.spawn(playerAdded, v)
				end
			else
				table.clear(joined)
			end
		end,
		Tooltip = 'Detects people with a staff rank ingame'
	})
	Mode = StaffDetector:CreateDropdown({
		Name = 'Mode',
		List = {'Uninject', 'Profile', 'Requeue', 'AutoConfig', 'Notify'},
		Function = function(val)
			if Profile.Object then
				Profile.Object.Visible = val == 'Profile'
			end
		end
	})
	Clans = StaffDetector:CreateToggle({
		Name = 'Blacklist clans',
		Default = true
	})
	Party = StaffDetector:CreateToggle({
		Name = 'Leave party'
	})
	Profile = StaffDetector:CreateTextBox({
		Name = 'Profile',
		Default = 'default',
		Darker = true,
		Visible = false
	})
	Users = StaffDetector:CreateTextList({
		Name = 'Users',
		Placeholder = 'player (userid)'
	})
	
	task.spawn(function()
		repeat task.wait(1) until vape.Loaded or vape.Loaded == nil
		if vape.Loaded and not StaffDetector.Enabled then
			StaffDetector:Toggle()
		end
	end)
end)
	
run(function()
	TrapDisabler = vape.Categories.Utility:CreateModule({
		Name = 'TrapDisabler',
		Tooltip = 'Disables Snap Traps'
	})
end)
	
run(function()
	local AutoSuffocate
	local Range
	local LimitItem
	
	local function fixPosition(pos)
		return bedwars.BlockController:getBlockPosition(pos) * 3
	end
	
	AutoSuffocate = vape.Categories.World:CreateModule({
		Name = 'AutoSuffocate',
		Function = function(callback)
			if callback then
				repeat
					local item = store.hand.toolType == 'block' and store.hand.tool.Name or not LimitItem.Enabled and getWool()
	
					if item then
						local plrs = entitylib.AllPosition({
							Part = 'RootPart',
							Range = Range.Value,
							Players = true
						})
	
						for _, ent in plrs do
							local needPlaced = {}
	
							for _, side in Enum.NormalId:GetEnumItems() do
								side = Vector3.fromNormalId(side)
								if side.Y ~= 0 then continue end
	
								side = fixPosition(ent.RootPart.Position + side * 2)
								if not getPlacedBlock(side) then
									table.insert(needPlaced, side)
								end
							end
	
							if #needPlaced < 3 then
								table.insert(needPlaced, fixPosition(ent.Head.Position))
								table.insert(needPlaced, fixPosition(ent.RootPart.Position - Vector3.new(0, 1, 0)))
	
								for _, pos in needPlaced do
									if not getPlacedBlock(pos) then
										task.spawn(bedwars.placeBlock, pos, item)
										break
									end
								end
							end
						end
					end
	
					task.wait(0.09)
				until not AutoSuffocate.Enabled
			end
		end,
		Tooltip = 'Places blocks on nearby confined entities'
	})
	Range = AutoSuffocate:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 20,
		Default = 20,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	LimitItem = AutoSuffocate:CreateToggle({
		Name = 'Limit to Items',
		Default = true
	})
end)
	
run(function()
	local AutoTool
	local old, event
	
	local function switchHotbarItem(block)
		if block and not block:GetAttribute('NoBreak') and not block:GetAttribute('Team'..(lplr:GetAttribute('Team') or 0)..'NoBreak') then
			local tool, slot = store.tools[bedwars.ItemMeta[block.Name].block.breakType], nil
			if tool then
				for i, v in store.inventory.hotbar do
					if v.item and v.item.itemType == tool.itemType then slot = i - 1 break end
				end
	
				if hotbarSwitch(slot) then
					if inputService:IsMouseButtonPressed(0) then 
						event:Fire() 
					end
					return true
				end
			end
		end
	end
	
	AutoTool = vape.Categories.World:CreateModule({
		Name = 'AutoTool',
		Function = function(callback)
			if callback then
				event = Instance.new('BindableEvent')
				AutoTool:Clean(event)
				AutoTool:Clean(event.Event:Connect(function()
					contextActionService:CallFunction('block-break', Enum.UserInputState.Begin, newproxy(true))
				end))
				old = bedwars.BlockBreaker.hitBlock
				bedwars.BlockBreaker.hitBlock = function(self, maid, raycastparams, ...)
					local block = self.clientManager:getBlockSelector():getMouseInfo(1, {ray = raycastparams})
					if switchHotbarItem(block and block.target and block.target.blockInstance or nil) then return end
					return old(self, maid, raycastparams, ...)
				end
			else
				bedwars.BlockBreaker.hitBlock = old
				old = nil
			end
		end,
		Tooltip = 'Automatically selects the correct tool'
	})
end)
	
run(function()
	local BedProtector
	
	local function getBedNear()
		local localPosition = entitylib.isAlive and entitylib.character.RootPart.Position or Vector3.zero
		for _, v in collectionService:GetTagged('bed') do
			if (localPosition - v.Position).Magnitude < 20 and v:GetAttribute('Team'..(lplr:GetAttribute('Team') or -1)..'NoBreak') then
				return v
			end
		end
	end
	
	local function getBlocks()
		local blocks = {}
		for _, item in store.inventory.inventory.items do
			local block = bedwars.ItemMeta[item.itemType].block
			if block then
				table.insert(blocks, {item.itemType, block.health})
			end
		end
		table.sort(blocks, function(a, b) 
			return a[2] > b[2]
		end)
		return blocks
	end
	
	local function getPyramid(size, grid)
		local positions = {}
		for h = size, 0, -1 do
			for w = h, 0, -1 do
				table.insert(positions, Vector3.new(w, (size - h), ((h + 1) - w)) * grid)
				table.insert(positions, Vector3.new(w * -1, (size - h), ((h + 1) - w)) * grid)
				table.insert(positions, Vector3.new(w, (size - h), (h - w) * -1) * grid)
				table.insert(positions, Vector3.new(w * -1, (size - h), (h - w) * -1) * grid)
			end
		end
		return positions
	end
	
	BedProtector = vape.Categories.World:CreateModule({
		Name = 'BedProtector',
		Function = function(callback)
			if callback then
				local bed = getBedNear()
				bed = bed and bed.Position or nil
				if bed then
					for i, block in getBlocks() do
						for _, pos in getPyramid(i, 3) do
							if not BedProtector.Enabled then break end
							if getPlacedBlock(bed + pos) then continue end
							bedwars.placeBlock(bed + pos, block[1], false)
						end
					end
					if BedProtector.Enabled then 
						BedProtector:Toggle() 
					end
				else
					notif('BedProtector', 'Unable to locate bed', 5)
					BedProtector:Toggle()
				end
			end
		end,
		Tooltip = 'Automatically places strong blocks around the bed.'
	})
end)
	
run(function()
    local ChestSteal
    local Range
    local Open
    local Skywars
    local HighlightEnabled
    local HighlightColor
    local AnimationEnabled
    local HighlightMode
    local Delays = {}
    local HighlightedChests = {}
    local highlightTweens = {}
    
    local function highlightChest(chestPart, enabled)
        if not chestPart or not HighlightEnabled.Enabled then return end
        
        local chestModel = chestPart:FindFirstChild('Model')
        if not chestModel then return end
        
        if enabled then
            if not HighlightedChests[chestPart] then
                local color = Color3.fromHSV(HighlightColor.Hue, HighlightColor.Sat, HighlightColor.Value)
                
                if HighlightMode.Value == 'Highlight' then
                    local highlight = Instance.new('Highlight')
                    highlight.Name = 'ChestStealHighlight'
                    highlight.FillColor = color
                    highlight.OutlineColor = color
                    highlight.FillTransparency = 0.5
                    highlight.OutlineTransparency = 0
                    highlight.Adornee = chestModel
                    highlight.Parent = chestModel
                    HighlightedChests[chestPart] = highlight
                    
                    if AnimationEnabled.Enabled then
                        local tweenService = game:GetService('TweenService')
                        local pulseIn = tweenService:Create(highlight, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                            FillTransparency = 0.2,
                            OutlineTransparency = 0.3
                        })
                        local pulseOut = tweenService:Create(highlight, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                            FillTransparency = 0.7,
                            OutlineTransparency = 0.7
                        })
                        
                        local function pulse()
                            if HighlightedChests[chestPart] and HighlightedChests[chestPart].Parent then
                                pulseIn:Play()
                                pulseIn.Completed:Wait()
                                if HighlightedChests[chestPart] and HighlightedChests[chestPart].Parent then
                                    pulseOut:Play()
                                    pulseOut.Completed:Wait()
                                    if HighlightedChests[chestPart] and HighlightedChests[chestPart].Parent then
                                        pulse()
                                    end
                                end
                            end
                        end
                        
                        highlightTweens[chestPart] = task.spawn(pulse)
                    end
                elseif HighlightMode.Value == 'Box' then
                    local box = Instance.new('BoxHandleAdornment')
                    box.Name = 'ChestStealBox'
                    box.Color3 = color
                    box.Size = chestModel:GetExtentsSize()
                    box.Transparency = 0.5
                    box.AlwaysOnTop = true
                    box.ZIndex = 10
                    box.Adornee = chestModel
                    box.Parent = chestModel
                    HighlightedChests[chestPart] = box
                    
                    if AnimationEnabled.Enabled then
                        local tweenService = game:GetService('TweenService')
                        local pulseIn = tweenService:Create(box, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                            Transparency = 0.2
                        })
                        local pulseOut = tweenService:Create(box, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                            Transparency = 0.8
                        })
                        
                        local function pulse()
                            if HighlightedChests[chestPart] and HighlightedChests[chestPart].Parent then
                                pulseIn:Play()
                                pulseIn.Completed:Wait()
                                if HighlightedChests[chestPart] and HighlightedChests[chestPart].Parent then
                                    pulseOut:Play()
                                    pulseOut.Completed:Wait()
                                    if HighlightedChests[chestPart] and HighlightedChests[chestPart].Parent then
                                        pulse()
                                    end
                                end
                            end
                        end
                        
                        highlightTweens[chestPart] = task.spawn(pulse)
                    end
                end
            end
        else
            if HighlightedChests[chestPart] then
                HighlightedChests[chestPart]:Destroy()
                HighlightedChests[chestPart] = nil
            end
            if highlightTweens[chestPart] then
                highlightTweens[chestPart] = nil
            end
        end
    end
    
    local function cleanupHighlights()
        for chest, highlight in pairs(HighlightedChests) do
            if highlight and highlight.Parent then
                highlight:Destroy()
            end
        end
        for _, tween in pairs(highlightTweens) do
            if tween then
                tween:Cancel()
            end
        end
        table.clear(HighlightedChests)
        table.clear(highlightTweens)
    end
    
    local function lootChest(chest, chestPart)
        chest = chest and chest.Value or nil
        local chestitems = chest and chest:GetChildren() or {}
        if #chestitems > 1 and (Delays[chest] or 0) < tick() then
            Delays[chest] = tick() + 0.2
            
            highlightChest(chestPart, true)
            
            bedwars.Client:GetNamespace('Inventory'):Get('SetObservedChest'):SendToServer(chest)
    
            for _, v in chestitems do
                if v:IsA('Accessory') then
                    task.spawn(pcall, function()
                        bedwars.Client:GetNamespace('Inventory'):Get('ChestGetItem'):CallServer(chest, v)
                    end)
                end
            end
    
            bedwars.Client:GetNamespace('Inventory'):Get('SetObservedChest'):SendToServer(nil)
            
            task.delay(0.3, function()
                highlightChest(chestPart, false)
            end)
        end
    end
    
    ChestSteal = vape.Categories.World:CreateModule({
        Name = 'ChestSteal',
        Function = function(callback)
            if callback then
                local chests = collection('chest', ChestSteal)
                repeat task.wait() until store.queueType ~= 'bedwars_test'
                if (not Skywars.Enabled) or store.queueType:find('skywars') then
                    repeat
                        if entitylib.isAlive and store.matchState ~= 2 then
                            if Open.Enabled then
                                if bedwars.AppController:isAppOpen('ChestApp') then
                                    local observedChest = lplr.Character:FindFirstChild('ObservedChestFolder')
                                    if observedChest then
                                        -- Find the chest part that has this folder as its ChestFolderValue
                                        for _, chestPart in chests do
                                            local chestFolderValue = chestPart:FindFirstChild('ChestFolderValue')
                                            if chestFolderValue and chestFolderValue.Value == observedChest.Value then
                                                lootChest(chestFolderValue, chestPart)
                                                break
                                            end
                                        end
                                    end
                                end
                            else
                                local localPosition = entitylib.character.RootPart.Position
                                for _, v in chests do
                                    if (localPosition - v.Position).Magnitude <= Range.Value then
                                        lootChest(v:FindFirstChild('ChestFolderValue'), v)
                                    end
                                end
                            end
                        end
                        task.wait(0.1)
                    until not ChestSteal.Enabled
                end
                cleanupHighlights()
            end
        end,
        Tooltip = 'Grabs items from near chests.'
    })
    Range = ChestSteal:CreateSlider({
        Name = 'Range',
        Min = 0,
        Max = 18,
        Default = 18,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })
    Open = ChestSteal:CreateToggle({Name = 'GUI Check'})
    Skywars = ChestSteal:CreateToggle({
        Name = 'Only Skywars',
        Function = function()
            if ChestSteal.Enabled then
                ChestSteal:Toggle()
                ChestSteal:Toggle()
            end
        end,
        Default = true
    })
    HighlightEnabled = ChestSteal:CreateToggle({
        Name = 'Highlight Chests',
        Default = true
    })
    HighlightColor = ChestSteal:CreateColorSlider({
        Name = 'Highlight Color',
        DefaultSat = 1,
        DefaultValue = 1,
        DefaultHue = 0.33,
    })
    AnimationEnabled = ChestSteal:CreateToggle({
        Name = 'Highlight Animation',
        Default = false
    })
    HighlightMode = ChestSteal:CreateDropdown({
        Name = 'Highlight Mode',
        List = {'Highlight', 'Box'},
        Default = 'Highlight'
    })
end)
	
run(function()
	local Schematica
	local File
	local Mode
	local Transparency
	local parts, guidata, poschecklist = {}, {}, {}
	local point1, point2
	
	for x = -3, 3, 3 do
		for y = -3, 3, 3 do
			for z = -3, 3, 3 do
				if Vector3.new(x, y, z) ~= Vector3.zero then
					table.insert(poschecklist, Vector3.new(x, y, z))
				end
			end
		end
	end
	
	local function checkAdjacent(pos)
		for _, v in poschecklist do
			if getPlacedBlock(pos + v) then return true end
		end
		return false
	end
	
	local function getPlacedBlocksInPoints(s, e)
		local list, blocks = {}, bedwars.BlockController:getStore()
		for x = (e.X > s.X and s.X or e.X), (e.X > s.X and e.X or s.X) do
			for y = (e.Y > s.Y and s.Y or e.Y), (e.Y > s.Y and e.Y or s.Y) do
				for z = (e.Z > s.Z and s.Z or e.Z), (e.Z > s.Z and e.Z or s.Z) do
					local vec = Vector3.new(x, y, z)
					local block = blocks:getBlockAt(vec)
					if block and block:GetAttribute('PlacedByUserId') == lplr.UserId then
						list[vec] = block
					end
				end
			end
		end
		return list
	end
	
	local function loadMaterials()
		for _, v in guidata do 
			v:Destroy() 
		end
		local suc, read = pcall(function() 
			return isfile(File.Value) and httpService:JSONDecode(readfile(File.Value)) 
		end)
	
		if suc and read then
			local items = {}
			for _, v in read do 
				items[v[2]] = (items[v[2]] or 0) + 1 
			end
			
			for i, v in items do
				local holder = Instance.new('Frame')
				holder.Size = UDim2.new(1, 0, 0, 32)
				holder.BackgroundTransparency = 1
				holder.Parent = Schematica.Children
				local icon = Instance.new('ImageLabel')
				icon.Size = UDim2.fromOffset(24, 24)
				icon.Position = UDim2.fromOffset(4, 4)
				icon.BackgroundTransparency = 1
				icon.Image = bedwars.getIcon({itemType = i}, true)
				icon.Parent = holder
				local text = Instance.new('TextLabel')
				text.Size = UDim2.fromOffset(100, 32)
				text.Position = UDim2.fromOffset(32, 0)
				text.BackgroundTransparency = 1
				text.Text = (bedwars.ItemMeta[i] and bedwars.ItemMeta[i].displayName or i)..': '..v
				text.TextXAlignment = Enum.TextXAlignment.Left
				text.TextColor3 = uipallet.Text
				text.TextSize = 14
				text.FontFace = uipallet.Font
				text.Parent = holder
				table.insert(guidata, holder)
			end
			table.clear(read)
			table.clear(items)
		end
	end
	
	local function save()
		if point1 and point2 then
			local tab = getPlacedBlocksInPoints(point1, point2)
			local savetab = {}
			point1 = point1 * 3
			for i, v in tab do
				i = bedwars.BlockController:getBlockPosition(CFrame.lookAlong(point1, entitylib.character.RootPart.CFrame.LookVector):PointToObjectSpace(i * 3)) * 3
				table.insert(savetab, {
					{
						x = i.X, 
						y = i.Y, 
						z = i.Z
					}, 
					v.Name
				})
			end
			point1, point2 = nil, nil
			writefile(File.Value, httpService:JSONEncode(savetab))
			notif('Schematica', 'Saved '..getTableSize(tab)..' blocks', 5)
			loadMaterials()
			table.clear(tab)
			table.clear(savetab)
		else
			local mouseinfo = bedwars.BlockBreaker.clientManager:getBlockSelector():getMouseInfo(0)
			if mouseinfo and mouseinfo.target then
				if point1 then
					point2 = mouseinfo.target.blockRef.blockPosition
					notif('Schematica', 'Selected position 2, toggle again near position 1 to save it', 3)
				else
					point1 = mouseinfo.target.blockRef.blockPosition
					notif('Schematica', 'Selected position 1', 3)
				end
			end
		end
	end
	
	local function load(read)
		local mouseinfo = bedwars.BlockBreaker.clientManager:getBlockSelector():getMouseInfo(0)
		if mouseinfo and mouseinfo.target then
			local position = CFrame.new(mouseinfo.placementPosition * 3) * CFrame.Angles(0, math.rad(math.round(math.deg(math.atan2(-entitylib.character.RootPart.CFrame.LookVector.X, -entitylib.character.RootPart.CFrame.LookVector.Z)) / 45) * 45), 0)
	
			for _, v in read do
				local blockpos = bedwars.BlockController:getBlockPosition((position * CFrame.new(v[1].x, v[1].y, v[1].z)).p) * 3
				if parts[blockpos] then continue end
				local handler = bedwars.BlockController:getHandlerRegistry():getHandler(v[2]:find('wool') and getWool() or v[2])
				if handler then
					local part = handler:place(blockpos / 3, 0)
					part.Transparency = Transparency.Value
					part.CanCollide = false
					part.Anchored = true
					part.Parent = workspace
					parts[blockpos] = part
				end
			end
			table.clear(read)
	
			repeat
				if entitylib.isAlive then
					local localPosition = entitylib.character.RootPart.Position
					for i, v in parts do
						if (i - localPosition).Magnitude < 60 and checkAdjacent(i) then
							if not Schematica.Enabled then break end
							if not getItem(v.Name) then continue end
							bedwars.placeBlock(i, v.Name, false)
							task.delay(0.1, function()
								local block = getPlacedBlock(i)
								if block then
									v:Destroy()
									parts[i] = nil
								end
							end)
						end
					end
				end
				task.wait()
			until getTableSize(parts) <= 0
	
			if getTableSize(parts) <= 0 and Schematica.Enabled then
				notif('Schematica', 'Finished building', 5)
				Schematica:Toggle()
			end
		end
	end
	
	Schematica = vape.Categories.World:CreateModule({
		Name = 'Schematica',
		Function = function(callback)
			if callback then
				if not File.Value:find('.json') then
					notif('Schematica', 'Invalid file', 3)
					Schematica:Toggle()
					return
				end
	
				if Mode.Value == 'Save' then
					save()
					Schematica:Toggle()
				else
					local suc, read = pcall(function() 
						return isfile(File.Value) and httpService:JSONDecode(readfile(File.Value)) 
					end)
	
					if suc and read then
						load(read)
					else
						notif('Schematica', 'Missing / corrupted file', 3)
						Schematica:Toggle()
					end
				end
			else
				for _, v in parts do 
					v:Destroy() 
				end
				table.clear(parts)
			end
		end,
		Tooltip = 'Save and load placements of buildings'
	})
	File = Schematica:CreateTextBox({
		Name = 'File',
		Function = function()
			loadMaterials()
			point1, point2 = nil, nil
		end
	})
	Mode = Schematica:CreateDropdown({
		Name = 'Mode',
		List = {'Load', 'Save'}
	})
	Transparency = Schematica:CreateSlider({
		Name = 'Transparency',
		Min = 0,
		Max = 1,
		Default = 0.7,
		Decimal = 10,
		Function = function(val)
			for _, v in parts do 
				v.Transparency = val 
			end
		end
	})
end)
	
run(function()
	local ArmorSwitch
	local Mode
	local Targets
	local Range
	
	ArmorSwitch = vape.Categories.Inventory:CreateModule({
		Name = 'ArmorSwitch',
		Function = function(callback)
			if callback then
				if Mode.Value == 'Toggle' then
					repeat
						local state = entitylib.EntityPosition({
							Part = 'RootPart',
							Range = Range.Value,
							Players = Targets.Players.Enabled,
							NPCs = Targets.NPCs.Enabled,
							Wallcheck = Targets.Walls.Enabled
						}) and true or false
	
						for i = 0, 2 do
							if (store.inventory.inventory.armor[i + 1] ~= 'empty') ~= state and ArmorSwitch.Enabled then
								bedwars.Store:dispatch({
									type = 'InventorySetArmorItem',
									item = store.inventory.inventory.armor[i + 1] == 'empty' and state and getBestArmor(i) or nil,
									armorSlot = i
								})
								vapeEvents.InventoryChanged.Event:Wait()
							end
						end
						task.wait(0.1)
					until not ArmorSwitch.Enabled
				else
					ArmorSwitch:Toggle()
					for i = 0, 2 do
						bedwars.Store:dispatch({
							type = 'InventorySetArmorItem',
							item = store.inventory.inventory.armor[i + 1] == 'empty' and getBestArmor(i) or nil,
							armorSlot = i
						})
						vapeEvents.InventoryChanged.Event:Wait()
					end
				end
			end
		end,
		Tooltip = 'Puts on / takes off armor when toggled for baiting.'
	})
	Mode = ArmorSwitch:CreateDropdown({
		Name = 'Mode',
		List = {'Toggle', 'On Key'}
	})
	Targets = ArmorSwitch:CreateTargets({
		Players = true,
		NPCs = true
	})
	Range = ArmorSwitch:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 30,
		Default = 30,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
end)
	
run(function()
	local AutoBank
	local UIToggle
	local UI
	local Chests
	local Items = {}
	
	local function addItem(itemType, shop)
		local item = Instance.new('ImageLabel')
		item.Image = bedwars.getIcon({itemType = itemType}, true)
		item.Size = UDim2.fromOffset(32, 32)
		item.Name = itemType
		item.BackgroundTransparency = 1
		item.LayoutOrder = #UI:GetChildren()
		item.Parent = UI
		local itemtext = Instance.new('TextLabel')
		itemtext.Name = 'Amount'
		itemtext.Size = UDim2.fromScale(1, 1)
		itemtext.BackgroundTransparency = 1
		itemtext.Text = ''
		itemtext.TextColor3 = Color3.new(1, 1, 1)
		itemtext.TextSize = 16
		itemtext.TextStrokeTransparency = 0.3
		itemtext.Font = Enum.Font.Arial
		itemtext.Parent = item
		Items[itemType] = {Object = itemtext, Type = shop}
	end
	
	local function refreshBank(echest)
		for i, v in Items do
			local item = echest:FindFirstChild(i)
			v.Object.Text = item and item:GetAttribute('Amount') or ''
		end
	end
	
	local function nearChest()
		if entitylib.isAlive then
			local pos = entitylib.character.RootPart.Position
			for _, chest in Chests do
				if (chest.Position - pos).Magnitude < 20 then
					return true
				end
			end
		end
	end
	
	local function handleState()
		local chest = replicatedStorage.Inventories:FindFirstChild(lplr.Name..'_personal')
		if not chest then return end
	
		local mapCF = workspace.MapCFrames:FindFirstChild((lplr:GetAttribute('Team') or 1)..'_spawn')
		if mapCF and (entitylib.character.RootPart.Position - mapCF.Value.Position).Magnitude < 80 then
			for _, v in chest:GetChildren() do
				local item = Items[v.Name]
				if item then
					task.spawn(function()
						bedwars.Client:GetNamespace('Inventory'):Get('ChestGetItem'):CallServer(chest, v)
						refreshBank(chest)
					end)
				end
			end
		else
			for _, v in store.inventory.inventory.items do
				local item = Items[v.itemType]
				if item then
					task.spawn(function()
						bedwars.Client:GetNamespace('Inventory'):Get('ChestGiveItem'):CallServer(chest, v.tool)
						refreshBank(chest)
					end)
				end
			end
		end
	end
	
	AutoBank = vape.Categories.Inventory:CreateModule({
		Name = 'AutoBank',
		Function = function(callback)
			if callback then
				Chests = collection('personal-chest', AutoBank)
				UI = Instance.new('Frame')
				UI.Size = UDim2.new(1, 0, 0, 32)
				UI.Position = UDim2.fromOffset(0, -240)
				UI.BackgroundTransparency = 1
				UI.Visible = UIToggle.Enabled
				UI.Parent = vape.gui
				AutoBank:Clean(UI)
				local Sort = Instance.new('UIListLayout')
				Sort.FillDirection = Enum.FillDirection.Horizontal
				Sort.HorizontalAlignment = Enum.HorizontalAlignment.Center
				Sort.SortOrder = Enum.SortOrder.LayoutOrder
				Sort.Parent = UI
				addItem('iron', true)
				addItem('gold', true)
				addItem('diamond', false)
				addItem('emerald', true)
				addItem('void_crystal', true)
	
				repeat
					local hotbar = lplr.PlayerGui:FindFirstChild('hotbar')
					hotbar = hotbar and hotbar['1']:FindFirstChild('HotbarHealthbarContainer')
					if hotbar then
						UI.Position = UDim2.fromOffset(0, (hotbar.AbsolutePosition.Y + guiService:GetGuiInset().Y) - 40)
					end
	
					local newState = nearChest()
					if newState then
						handleState()
					end
	
					task.wait(0.1)
				until (not AutoBank.Enabled)
			else
				table.clear(Items)
			end
		end,
		Tooltip = 'Automatically puts resources in ender chest'
	})
	UIToggle = AutoBank:CreateToggle({
		Name = 'UI',
		Function = function(callback)
			if AutoBank.Enabled then
				UI.Visible = callback
			end
		end,
		Default = true
	})
end)
	
run(function()
    local AutoBuy
    local Sword
    local Armor
    local Upgrades
    local TierCheck
    local BedwarsCheck
    local GUI
    local SmartCheck
    local Custom = {}
    local CustomPost = {}
    local UpgradeToggles = {}
    local Functions, id = {}
    local Callbacks = {Custom, Functions, CustomPost}
    local npctick = tick()
    
    local swords = {
        'wood_sword',
        'stone_sword',
        'iron_sword',
        'diamond_sword',
        'emerald_sword'
    }
    
    local armors = {
        'none',
        'leather_chestplate',
        'iron_chestplate',
        'diamond_chestplate',
        'emerald_chestplate'
    }
    
    local axes = {
        'none',
        'wood_axe',
        'stone_axe',
        'iron_axe',
        'diamond_axe'
    }
    
    local pickaxes = {
        'none',
        'wood_pickaxe',
        'stone_pickaxe',
        'iron_pickaxe',
        'diamond_pickaxe'
    }
    
    local function getShopNPC()
        local shop, items, upgrades, newid = nil, false, false, nil
        if entitylib.isAlive then
            local localPosition = entitylib.character.RootPart.Position
            for _, v in store.shop do
                if (v.RootPart.Position - localPosition).Magnitude <= 20 then
                    shop = v.Upgrades or v.Shop or nil
                    upgrades = upgrades or v.Upgrades
                    items = items or v.Shop
                    newid = v.Shop and v.Id or newid
                end
            end
        end
        return shop, items, upgrades, newid
    end
    
    local function canBuy(item, currencytable, amount)
        amount = amount or 1
        if not currencytable[item.currency] then
            local currency = getItem(item.currency)
            currencytable[item.currency] = currency and currency.amount or 0
        end
        if item.ignoredByKit and table.find(item.ignoredByKit, store.equippedKit or '') then return false end
        if item.lockedByForge or item.disabled then return false end
        if item.require and item.require.teamUpgrade then
            if (bedwars.Store:getState().Bedwars.teamUpgrades[item.require.teamUpgrade.upgradeId] or -1) < item.require.teamUpgrade.lowestTierIndex then
                return false
            end
        end
        return currencytable[item.currency] >= (item.price * amount)
    end
    
    local function buyItem(item, currencytable)
        if not id then return end
        bedwars.NotificationController:sendInfoNotification({
            message = '<font color="rgb(232, 96, 152)"><b>[AutoBuy]</b></font> : Bought '..bedwars.ItemMeta[item.itemType].displayName,
        })
        bedwars.Client:Get('BedwarsPurchaseItem'):CallServerAsync({
            shopItem = item,
            shopId = id
        }):andThen(function(suc)
            if suc then
                pcall(function()
                    if bedwars.AudioManager and bedwars.SoundList then
                        bedwars.AudioManager:playAudio(bedwars.SoundList.BEDWARS_PURCHASE_ITEM)
                    end
                end)
                bedwars.Store:dispatch({
                    type = 'BedwarsAddItemPurchased',
                    itemType = item.itemType
                })
                bedwars.BedwarsShopController.alreadyPurchasedMap[item.itemType] = true
            end
        end)
        currencytable[item.currency] -= item.price
    end
    
    local function buyUpgrade(upgradeType, currencytable)
        if not Upgrades.Enabled then return end
        local upgrade = bedwars.TeamUpgradeMeta[upgradeType]
        local currentUpgrades = bedwars.Store:getState().Bedwars.teamUpgrades[lplr:GetAttribute('Team')] or {}
        local currentTier = (currentUpgrades[upgradeType] or 0) + 1
        local bought = false
    
        for i = currentTier, #upgrade.tiers do
            local tier = upgrade.tiers[i]
            if tier.availableOnlyInQueue and not table.find(tier.availableOnlyInQueue, store.queueType) then continue end
    
            if canBuy({currency = 'diamond', price = tier.cost}, currencytable) then
                bedwars.NotificationController:sendInfoNotification({
                    message = '<font color="rgb(232, 96, 152)"><b>[AutoBuy]</b></font> : Bought '..(upgrade.name == 'Armor' and 'Protection' or upgrade.name)..' '..i,
                })
                bedwars.Client:Get('RequestPurchaseTeamUpgrade'):CallServerAsync(upgradeType)
                currencytable.diamond -= tier.cost
                bought = true
            else
                break
            end
        end
    
        return bought
    end
    
    local function buyTool(tool, tools, currencytable)
        local bought, buyable = false
        tool = tool and table.find(tools, tool.itemType) and table.find(tools, tool.itemType) + 1 or math.huge
    
        for i = tool, #tools do
            local v = bedwars.Shop.getShopItem(tools[i], lplr)
            if canBuy(v, currencytable) then
                if SmartCheck.Enabled and bedwars.ItemMeta[tools[i]].breakBlock and i > 2 then
                    if Armor.Enabled then
                        local currentarmor = store.inventory.inventory.armor[2]
                        currentarmor = currentarmor and currentarmor ~= 'empty' and currentarmor.itemType or 'none'
                        if (table.find(armors, currentarmor) or 3) < 3 then break end
                    end
                    if Sword.Enabled then
                        if store.tools.sword and (table.find(swords, store.tools.sword.itemType) or 2) < 2 then break end
                    end
                end
                bought = true
                buyable = v
            end
            if TierCheck.Enabled and v.nextTier then break end
        end
    
        if buyable then
            buyItem(buyable, currencytable)
        end
    
        return bought
    end
    
    AutoBuy = vape.Categories.Inventory:CreateModule({
        Name = 'AutoBuy',
        Function = function(callback)
            if callback then
                repeat task.wait() until store.queueType ~= 'bedwars_test'
                if BedwarsCheck.Enabled and not store.queueType:find('bedwars') then return end
    
                local lastupgrades
                AutoBuy:Clean(vapeEvents.InventoryAmountChanged.Event:Connect(function()
                    if (npctick - tick()) > 1 then npctick = tick() end
                end))
    
                repeat
                    local npc, shop, upgrades, newid = getShopNPC()
                    id = newid
                    if GUI.Enabled then
                        if not (bedwars.AppController:isAppOpen('BedwarsItemShopApp') or bedwars.AppController:isAppOpen('TeamUpgradeApp')) then
                            npc = nil
                        end
                    end
    
                    if npc and lastupgrades ~= upgrades then
                        if (npctick - tick()) > 1 then npctick = tick() end
                        lastupgrades = upgrades
                    end
    
                    if npc and npctick <= tick() and store.matchState ~= 2 and store.shopLoaded then
                        local currencytable = {}
                        local waitcheck
                        for _, tab in Callbacks do
                            for _, callback in tab do
                                if callback(currencytable, shop, upgrades) then
                                    waitcheck = true
                                end
                            end
                        end
                        npctick = tick() + (waitcheck and 0.4 or math.huge)
                    end
    
                    task.wait(0.1)
                until not AutoBuy.Enabled
            else
                npctick = tick()
            end
        end,
        Tooltip = 'Automatically buys items when you go near the shop'
    })
    Sword = AutoBuy:CreateToggle({
        Name = 'Buy Sword',
        Function = function(callback)
            npctick = tick()
            Functions[2] = callback and function(currencytable, shop)
                if not shop then return end
    
                if store.equippedKit == 'dasher' then
                    swords = {
                        [1] = 'wood_dao',
                        [2] = 'stone_dao',
                        [3] = 'iron_dao',
                        [4] = 'diamond_dao',
                        [5] = 'emerald_dao'
                    }
                elseif store.equippedKit == 'ice_queen' then
                    swords[5] = 'ice_sword'
                elseif store.equippedKit == 'ember' then
                    swords[5] = 'infernal_saber'
                elseif store.equippedKit == 'lumen' then
                    swords[5] = 'light_sword'
                end
    
                return buyTool(store.tools.sword, swords, currencytable)
            end or nil
        end
    })
    Armor = AutoBuy:CreateToggle({
        Name = 'Buy Armor',
        Function = function(callback)
            npctick = tick()
            Functions[1] = callback and function(currencytable, shop)
                if not shop then return end
                local currentarmor = store.inventory.inventory.armor[2] ~= 'empty' and store.inventory.inventory.armor[2] or getBestArmor(1)
                currentarmor = currentarmor and currentarmor.itemType or 'none'
                return buyTool({itemType = currentarmor}, armors, currencytable)
            end or nil
        end,
        Default = true
    })
    AutoBuy:CreateToggle({
        Name = 'Buy Axe',
        Function = function(callback)
            npctick = tick()
            Functions[3] = callback and function(currencytable, shop)
                if not shop then return end
                return buyTool(store.tools.wood or {itemType = 'none'}, axes, currencytable)
            end or nil
        end
    })
    AutoBuy:CreateToggle({
        Name = 'Buy Pickaxe',
        Function = function(callback)
            npctick = tick()
            Functions[4] = callback and function(currencytable, shop)
                if not shop then return end
                return buyTool(store.tools.stone, pickaxes, currencytable)
            end or nil
        end
    })
    Upgrades = AutoBuy:CreateToggle({
        Name = 'Buy Upgrades',
        Function = function(callback)
            for _, v in UpgradeToggles do
                v.Object.Visible = callback
            end
        end,
        Default = true
    })
    local count = 0
    for i, v in bedwars.TeamUpgradeMeta do
        local toggleCount = count
        table.insert(UpgradeToggles, AutoBuy:CreateToggle({
            Name = 'Buy '..(v.name == 'Armor' and 'Protection' or v.name),
            Function = function(callback)
                npctick = tick()
                Functions[5 + toggleCount + (v.name == 'Armor' and 20 or 0)] = callback and function(currencytable, shop, upgrades)
                    if not upgrades then return end
                    if v.disabledInQueue and table.find(v.disabledInQueue, store.queueType) then return end
                    return buyUpgrade(i, currencytable)
                end or nil
            end,
            Darker = true,
            Default = (i == 'ARMOR' or i == 'DAMAGE')
        }))
        count += 1
    end
    TierCheck = AutoBuy:CreateToggle({Name = 'Tier Check'})
    BedwarsCheck = AutoBuy:CreateToggle({
        Name = 'Only Bedwars',
        Function = function()
            if AutoBuy.Enabled then
                AutoBuy:Toggle()
                AutoBuy:Toggle()
            end
        end,
        Default = true
    })
    GUI = AutoBuy:CreateToggle({Name = 'GUI check'})
    SmartCheck = AutoBuy:CreateToggle({
        Name = 'Smart check',
        Default = true,
        Tooltip = 'Buys iron armor before iron axe'
    })
    AutoBuy:CreateTextList({
        Name = 'Item',
        Placeholder = 'priority/item/amount/after',
        Function = function(list)
            table.clear(Custom)
            table.clear(CustomPost)
            for _, entry in list do
                local tab = entry:split('/')
                local ind = tonumber(tab[1])
                if ind then
                    (tab[4] and CustomPost or Custom)[ind] = function(currencytable, shop)
                        if not shop then return end
    
                        local v = bedwars.Shop.getShopItem(tab[2], lplr)
                        if v then
                            local item = getItem(tab[2] == 'wool_white' and bedwars.Shop.getTeamWool(lplr:GetAttribute('Team')) or tab[2])
                            item = (item and tonumber(tab[3]) - item.amount or tonumber(tab[3])) // v.amount
                            if item > 0 and canBuy(v, currencytable, item) then
                                for _ = 1, item do
                                    buyItem(v, currencytable)
                                end
                                return true
                            end
                        end
                    end
                end
            end
        end
    })
end)
	
run(function()
	local AutoConsume
	local Health
	local SpeedPotion
	local Apple
	local ShieldPotion
	
	local function consumeCheck(attribute)
		if entitylib.isAlive then
			local usingKrystal = store.equippedKit == 'glacial_skater' or (bedwars.GlacialSkaterController and bedwars.GlacialSkaterController.momentum and bedwars.GlacialSkaterController.momentum >= 100)
			if SpeedPotion.Enabled and (not attribute or attribute == 'StatusEffect_speed') and not usingKrystal then
				local speedpotion = getItem('speed_potion')
				if speedpotion and (not lplr.Character:GetAttribute('StatusEffect_speed')) then
					local consumeRemote = remotes and remotes.ConsumeItem and bedwars.Client:Get(remotes.ConsumeItem)
					if consumeRemote then
						for _ = 1, 4 do
							if consumeRemote:CallServer({item = speedpotion.tool}) then break end
						end
					end
				end
			end

			if Apple.Enabled and (not attribute or attribute:find('Health')) then
				if (lplr.Character:GetAttribute('Health') / lplr.Character:GetAttribute('MaxHealth')) <= (Health.Value / 100) then
					local apple = getItem('orange') or (not lplr.Character:GetAttribute('StatusEffect_golden_apple') and getItem('golden_apple')) or getItem('apple')
					
					if apple then
						local consumeRemote = remotes and remotes.ConsumeItem and bedwars.Client:Get(remotes.ConsumeItem)
						if consumeRemote then
							consumeRemote:CallServerAsync({
								item = apple.tool
							})
						end
					end
				end
			end
	
			if ShieldPotion.Enabled and (not attribute or attribute:find('Shield')) then
				if (lplr.Character:GetAttribute('Shield_POTION') or 0) == 0 then
					local shield = getItem('big_shield') or getItem('mini_shield')
	
					if shield then
						local consumeRemote = remotes and remotes.ConsumeItem and bedwars.Client:Get(remotes.ConsumeItem)
						if consumeRemote then
							consumeRemote:CallServerAsync({
								item = shield.tool
							})
						end
					end
				end
			end
		end
	end
	
	AutoConsume = vape.Categories.Inventory:CreateModule({
		Name = 'AutoConsume',
		Function = function(callback)
			if callback then
				AutoConsume:Clean(vapeEvents.InventoryAmountChanged.Event:Connect(consumeCheck))
				AutoConsume:Clean(vapeEvents.AttributeChanged.Event:Connect(function(attribute)
					if attribute:find('Shield') or attribute:find('Health') or attribute == 'StatusEffect_speed' then
						consumeCheck(attribute)
					end
				end))
				consumeCheck()
			end
		end,
		Tooltip = 'Automatically heals for you when health or shield is under threshold.'
	})
	Health = AutoConsume:CreateSlider({
		Name = 'Health Percent',
		Min = 1,
		Max = 99,
		Default = 70,
		Suffix = '%'
	})
	SpeedPotion = AutoConsume:CreateToggle({
		Name = 'Speed Potions',
		Default = true
	})
	Apple = AutoConsume:CreateToggle({
		Name = 'Apple',
		Default = true
	})
	ShieldPotion = AutoConsume:CreateToggle({
		Name = 'Shield Potions',
		Default = true
	})
end)
	
run(function()
    local Value
    local oldclickhold, oldshowprogress
    
    local FastConsume = vape.Categories.Inventory:CreateModule({
        Name = 'FastConsume',
        Function = function(callback)
            if callback then
                oldclickhold = bedwars.ClickHold.startClick
                oldshowprogress = bedwars.ClickHold.showProgress
                bedwars.ClickHold.startClick = function(self)
                    self.startedClickTime = tick()
                    local handle = self:showProgress()
                    local clicktime = self.startedClickTime
                    bedwars.RuntimeLib.Promise.defer(function()
                        task.wait(self.durationSeconds * (Value.Value / 40))
                        if handle == self.handle and clicktime == self.startedClickTime and self.closeOnComplete then
                            self:hideProgress()
                            if self.onComplete then self.onComplete() end
                            if self.onPartialComplete then self.onPartialComplete(1) end
                            self.startedClickTime = -1
                        end
                    end)
                end
    
                bedwars.ClickHold.showProgress = function(self)
                    local roact = debug.getupvalue(oldshowprogress, 1)
                    local countdown = roact.mount(roact.createElement('ScreenGui', {}, { roact.createElement('Frame', {
                        [roact.Ref] = self.wrapperRef,
                        Size = UDim2.new(),
                        Position = UDim2.fromScale(0.5, 0.55),
                        AnchorPoint = Vector2.new(0.5, 0),
                        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
                        BackgroundTransparency = 0.8
                    }, { roact.createElement('Frame', {
                        [roact.Ref] = self.progressRef,
                        Size = UDim2.fromScale(0, 1),
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 0.5
                    }) }) }), lplr:FindFirstChild('PlayerGui'))
    
                    self.handle = countdown
                    local sizetween = tweenService:Create(self.wrapperRef:getValue(), TweenInfo.new(0.1), {
                        Size = UDim2.fromScale(0.11, 0.005)
                    })
                    local countdowntween = tweenService:Create(self.progressRef:getValue(), TweenInfo.new(self.durationSeconds * (Value.Value / 100), Enum.EasingStyle.Linear), {
                        Size = UDim2.fromScale(1, 1)
                    })
    
                    sizetween:Play()
                    countdowntween:Play()
                    table.insert(self.tweens, countdowntween)
                    table.insert(self.tweens, sizetween)
                    
                    return countdown
                end
            else
                bedwars.ClickHold.startClick = oldclickhold
                bedwars.ClickHold.showProgress = oldshowprogress
                oldclickhold = nil
                oldshowprogress = nil
            end
        end,
        Tooltip = 'Use/Consume items quicker.'
    })
    Value = FastConsume:CreateSlider({
        Name = 'Multiplier',
        Min = 0,
        Max = 100
    })
end)

run(function()
    local FastDrop
    
    FastDrop = vape.Categories.Inventory:CreateModule({
        Name = 'FastDrop',
        Function = function(callback)
            if callback then
                repeat
                    if entitylib.isAlive and (not store.inventory.opened) and (inputService:IsKeyDown(Enum.KeyCode.H) or inputService:IsKeyDown(Enum.KeyCode.Backspace)) and inputService:GetFocusedTextBox() == nil then
                        task.spawn(bedwars.ItemDropController.dropItemInHand)
                        task.wait()
                    else
                        task.wait(0.1)
                    end
                until not FastDrop.Enabled
            end
        end,
        Tooltip = 'Drops items fast when you hold Q'
    })
end)
	
run(function()
	local BedPlates
	local Background
	local Color = {}
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local function scanSide(self, start, tab)
		for _, side in sides do
			for i = 1, 15 do
				local block = getPlacedBlock(start + (side * i))
				if not block or block == self then break end
				if not block:GetAttribute('NoBreak') and not table.find(tab, block.Name) then
					table.insert(tab, block.Name)
				end
			end
		end
	end
	
	local function refreshAdornee(v)
		for _, obj in v.Frame:GetChildren() do
			if obj:IsA('ImageLabel') and obj.Name ~= 'Blur' then
				obj:Destroy()
			end
		end
	
		local start = v.Adornee.Position
		local alreadygot = {}
		scanSide(v.Adornee, start, alreadygot)
		scanSide(v.Adornee, start + Vector3.new(0, 0, 3), alreadygot)
		table.sort(alreadygot, function(a, b)
			return (bedwars.ItemMeta[a].block and bedwars.ItemMeta[a].block.health or 0) > (bedwars.ItemMeta[b].block and bedwars.ItemMeta[b].block.health or 0)
		end)
		v.Enabled = #alreadygot > 0
	
		for _, block in alreadygot do
			local blockimage = Instance.new('ImageLabel')
			blockimage.Size = UDim2.fromOffset(32, 32)
			blockimage.BackgroundTransparency = 1
			blockimage.Image = bedwars.getIcon({itemType = block}, true)
			blockimage.Parent = v.Frame
		end
	end
	
	local function Added(v)
		local billboard = Instance.new('BillboardGui')
		billboard.Parent = Folder
		billboard.Name = 'bed'
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		billboard.Size = UDim2.fromOffset(36, 36)
		billboard.AlwaysOnTop = true
		billboard.ClipsDescendants = false
		billboard.Adornee = v
		local blur = addBlur(billboard)
		blur.Visible = Background.Enabled
		local frame = Instance.new('Frame')
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
		frame.BackgroundTransparency = 1 - (Background.Enabled and Color.Opacity or 0)
		frame.Parent = billboard
		local layout = Instance.new('UIListLayout')
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
			billboard.Size = UDim2.fromOffset(math.max(layout.AbsoluteContentSize.X + 4, 36), 36)
		end)
		layout.Parent = frame
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = frame
		Reference[v] = billboard
		refreshAdornee(billboard)
	end
	
	local function refreshNear(data)
		data = data.blockRef.blockPosition * 3
		for i, v in Reference do
			if (data - i.Position).Magnitude <= 30 then
				refreshAdornee(v)
			end
		end
	end
	
	BedPlates = vape.Categories.Render:CreateModule({
		Name = 'BedPlates',
		Function = function(callback)
			if callback then
				for _, v in collectionService:GetTagged('bed') do 
					task.spawn(Added, v) 
				end
				BedPlates:Clean(vapeEvents.PlaceBlockEvent.Event:Connect(refreshNear))
				BedPlates:Clean(vapeEvents.BreakBlockEvent.Event:Connect(refreshNear))
				BedPlates:Clean(collectionService:GetInstanceAddedSignal('bed'):Connect(Added))
				BedPlates:Clean(collectionService:GetInstanceRemovedSignal('bed'):Connect(function(v)
					if Reference[v] then
						Reference[v]:Destroy()
						Reference[v]:ClearAllChildren()
						Reference[v] = nil
					end
				end))
			else
				table.clear(Reference)
				Folder:ClearAllChildren()
			end
		end,
		Tooltip = 'Displays blocks over the bed'
	})
	Background = BedPlates:CreateToggle({
		Name = 'Background',
		Function = function(callback)
			if Color.Object then 
				Color.Object.Visible = callback 
			end
			for _, v in Reference do
				v.Frame.BackgroundTransparency = 1 - (callback and Color.Opacity or 0)
				v.Blur.Visible = callback
			end
		end,
		Default = true
	})
	Color = BedPlates:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			for _, v in Reference do
				v.Frame.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				v.Frame.BackgroundTransparency = 1 - opacity
			end
		end,
		Darker = true
	})
end)
	
run(function()
	local Breaker
	local Mode
	local Range
	local BreakSpeed
	local UpdateRate
	local Custom
	local Bed
	local Tesla
	local Hive
	local LuckyBlock
	local IronOre
	local Effect
	local CustomHealth = {}
	local Animation
	local SelfBreak
	local InstantBreak
	local LimitItem
	local Wallcheck
	local AutoTool
	local customlist, parts = {}, {}
	
	local function customHealthbar(self, blockRef, health, maxHealth, changeHealth, block)
	    xpcall(function()
	        if block:GetAttribute('NoHealthbar') then return end
	        if not self.healthbarPart or not self.healthbarBlockRef or self.healthbarBlockRef.blockPosition ~= blockRef.blockPosition then
	            if self.healthbarPart then
	                bedwars.QueryUtil:setQueryIgnored(self.healthbarPart, true)
	            end
	            self.maid:DoCleaning()
	            self.healthbarBlockRef = blockRef
	            local create = bedwars.Roact.createElement
	            local percent = math.clamp(health / maxHealth, 0, 1)
	            local cleanCheck = true
	            local part = Instance.new('Part')
	            part.Size = Vector3.one
	            part.CFrame = CFrame.new(bedwars.BlockController:getWorldPosition(blockRef.blockPosition))
	            part.Transparency = 1
	            part.Anchored = true
	            part.CanCollide = false
	            part.Parent = workspace
	            bedwars.QueryUtil:setQueryIgnored(part, true)
	            self.healthbarPart = part
	
	            local mounted = bedwars.Roact.mount(create('BillboardGui', {
	                Size = UDim2.fromOffset(249, 102),
	                StudsOffset = Vector3.new(0, 2.5, 0),
	                Adornee = part,
	                MaxDistance = 40,
	                AlwaysOnTop = true
	            }, {
	                create('Frame', {
	                    Size = UDim2.fromOffset(160, 50),
	                    Position = UDim2.fromOffset(44, 32),
	                    BackgroundColor3 = uipallet.Main,
	                    BackgroundTransparency = 0.5
	                }, {
	                    create('UICorner', {CornerRadius = UDim.new(0, 5)}),
	                    create('ImageLabel', {
	                        Size = UDim2.new(1, 89, 1, 52),
	                        Position = UDim2.fromOffset(-48, -31),
	                        BackgroundTransparency = 1,
	                        Image = getcustomasset('catsix/assets/new/blur.png'),
	                        ScaleType = Enum.ScaleType.Slice,
	                        SliceCenter = Rect.new(52, 31, 261, 502)
	                    }),
	                    create('TextLabel', {
	                        Size = UDim2.fromOffset(145, 14),
	                        Position = UDim2.fromOffset(13, 12),
	                        BackgroundTransparency = 1,
	                        Text = bedwars.ItemMeta[block.Name].displayName or block.Name,
	                        TextXAlignment = Enum.TextXAlignment.Left,
	                        TextYAlignment = Enum.TextYAlignment.Top,
	                        TextColor3 = Color3.new(),
	                        TextScaled = true,
	                        Font = Enum.Font.Arial
	                    }),
	                    create('TextLabel', {
	                        Size = UDim2.fromOffset(145, 14),
	                        Position = UDim2.fromOffset(12, 11),
	                        BackgroundTransparency = 1,
	                        Text = bedwars.ItemMeta[block.Name].displayName or block.Name,
	                        TextXAlignment = Enum.TextXAlignment.Left,
	                        TextYAlignment = Enum.TextYAlignment.Top,
	                        TextColor3 = color.Dark(uipallet.Text, 0.16),
	                        TextScaled = true,
	                        Font = Enum.Font.Arial
	                    }),
	                    create('Frame', {
	                        Size = UDim2.fromOffset(138, 4),
	                        Position = UDim2.fromOffset(12, 32),
	                        BackgroundColor3 = uipallet.Main
	                    }, {
	                        create('UICorner', {CornerRadius = UDim.new(1, 0)}),
	                        create('Frame', {
	                            [bedwars.Roact.Ref] = self.blockHealthbar.healthbarProgressRef,
	                            Size = UDim2.fromScale(percent, 1),
	                            BackgroundColor3 = Color3.fromHSV(math.clamp(percent / 2.5, 0, 1), 0.89, 0.75)
	                        }, {create('UICorner', {CornerRadius = UDim.new(1, 0)})})
	                    })
	                })
	            }), part)
	
	            self.maid:GiveTask(function()
	                cleanCheck = false
	                self.healthbarBlockRef = nil
	                bedwars.Roact.unmount(mounted)
	                if self.healthbarPart then
	                    self.healthbarPart:Destroy()
	                end
	                self.healthbarPart = nil
	            end)
	
	            bedwars.RuntimeLib.Promise.delay(5):andThen(function()
	                if cleanCheck then
	                    self.maid:DoCleaning()
	                end
	            end)
	        end
	
	        local newpercent = math.clamp((health - changeHealth) / maxHealth, 0, 1)
	        tweenService:Create(self.blockHealthbar.healthbarProgressRef:getValue(), TweenInfo.new(0.3), {
	            Size = UDim2.fromScale(newpercent, 1), BackgroundColor3 = Color3.fromHSV(math.clamp(newpercent / 2.5, 0, 1), 0.89, 0.75)
	        }):Play()
	    end, function(...)
	        if shared.VapeDeveloper then
	            warn(...)
	        end
	    end)
	end
	
	local hit = 0
	
	local function attemptBreak(tab, localPosition)
		if not tab then return end
		for _, v in tab do
			if (v.Position - localPosition).Magnitude < Range.Value and bedwars.BlockController:isBlockBreakable({blockPosition = v.Position / 3}, lplr) then
				if not SelfBreak.Enabled and v:GetAttribute('PlacedByUserId') == lplr.UserId then continue end
				if (v:GetAttribute('BedShieldEndTime') or 0) > workspace:GetServerTimeNow() then continue end
				if LimitItem.Enabled and not (store.hand.tool and bedwars.ItemMeta[store.hand.tool.Name].breakBlock) then continue end
	
				hit += 1
				local target, path, endpos = bedwars.breakBlock(v, Effect.Enabled, Animation.Enabled, CustomHealth.Enabled and customHealthbar or nil, AutoTool.Enabled, Wallcheck.Enabled, breakmethods[Mode.Value])
				if path then
					local currentnode = target
					for _, part in parts do
						part.Position = currentnode or Vector3.zero
						if currentnode then
							part.BoxHandleAdornment.Color3 = currentnode == endpos and Color3.new(1, 0.2, 0.2) or currentnode == target and Color3.new(0.2, 0.2, 1) or Color3.new(0.2, 1, 0.2)
						end
						currentnode = path[currentnode]
					end
				end
	
				task.wait(InstantBreak.Enabled and (store.damageBlockFail > tick() and 4.5 or 0) or BreakSpeed.Value)
	
				return true
			end
		end
	
		return false
	end
	
	Breaker = vape.Categories.World:CreateModule({
		Name = 'Breaker',
		Function = function(callback)
			if callback then
				for _ = 1, 30 do
					local part = Instance.new('Part')
					part.Anchored = true
					part.CanQuery = false
					part.CanCollide = false
					part.Transparency = 1
					part.Parent = gameCamera
					local highlight = Instance.new('BoxHandleAdornment')
					highlight.Size = Vector3.one
					highlight.AlwaysOnTop = true
					highlight.ZIndex = 1
					highlight.Transparency = 0.5
					highlight.Adornee = part
					highlight.Parent = part
					table.insert(parts, part)
				end
	
				local beds = collection('bed', Breaker)
				local teslas = collection('tesla-trap', Breaker, function(tab, obj)
	                task.delay(0.1, function()
	                    if not Breaker.Enabled or not obj.Parent then return end
	                    local player = playersService:GetPlayerByUserId(obj:GetAttribute('PlacedByUserId'))
	                    if player and player:GetAttribute('Team') ~= lplr:GetAttribute('Team') then
	                        table.insert(tab, obj)
	                    end
	                end)
	            end)
				local hives = collection('beehive', Breaker, function(tab, obj)
	                task.delay(0.1, function()
	                    if not Breaker.Enabled or not obj.Parent then return end
	                    local player = playersService:GetPlayerByUserId(obj:GetAttribute('PlacedByUserId'))
	                    if player and player:GetAttribute('Team') ~= lplr:GetAttribute('Team') then
	                        table.insert(tab, obj)
	                    end
	                end)
	            end)
				local luckyblock = collection('LuckyBlock', Breaker)
				local ironores = collection('iron_ore_mesh_block', Breaker)
				customlist = collection('block', Breaker, function(tab, obj)
					if table.find(Custom.ListEnabled, obj.Name) then
						table.insert(tab, obj)
					end
				end)
	
				repeat
					task.wait(1 / UpdateRate.Value)
					if not Breaker.Enabled then break end
					if entitylib.isAlive then
						local localPosition = entitylib.character.RootPart.Position
	
						if attemptBreak(Bed.Enabled and beds, localPosition) then continue end
						if attemptBreak(Hive.Enabled and hives, localPosition) then continue end
						if attemptBreak(Tesla.Enabled and teslas, localPosition) then continue end
						if attemptBreak(customlist, localPosition) then continue end
						if attemptBreak(LuckyBlock.Enabled and luckyblock, localPosition) then continue end
						if attemptBreak(IronOre.Enabled and ironores, localPosition) then continue end
	
						for _, v in parts do
							v.Position = Vector3.zero
						end
					end
				until not Breaker.Enabled
			else
				for _, v in parts do
					v:ClearAllChildren()
					v:Destroy()
				end
				table.clear(parts)
			end
		end,
		Tooltip = 'Break blocks around you automatically'
	})
	Mode = Breaker:CreateDropdown({
		Name = 'Break mode',
		List = {'Health', 'Distance'},
		Default = 'Health'
	})
	Range = Breaker:CreateSlider({
		Name = 'Break range',
		Min = 1,
		Max = 30,
		Default = 30,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	BreakSpeed = Breaker:CreateSlider({
		Name = 'Break speed',
		Min = 0,
		Max = 0.3,
		Default = 0.25,
		Decimal = 100,
		Suffix = 'seconds'
	})
	UpdateRate = Breaker:CreateSlider({
		Name = 'Update rate',
		Min = 1,
		Max = 120,
		Default = 60,
		Suffix = 'hz'
	})
	Custom = Breaker:CreateTextList({
		Name = 'Custom',
		Function = function()
			if not customlist then return end
			table.clear(customlist)
			for _, obj in store.blocks do
				if table.find(Custom.ListEnabled, obj.Name) then
					table.insert(customlist, obj)
				end
			end
		end
	})
	Bed = Breaker:CreateToggle({
		Name = 'Break Bed',
		Default = true
	})
	Tesla = Breaker:CreateToggle({
	    Name = 'Break Tesla',
	    Default = true
	})
	Hive = Breaker:CreateToggle({
	    Name = 'Break Hive',
	    Default = true
	})
	LuckyBlock = Breaker:CreateToggle({
		Name = 'Break Lucky Block',
		Default = true
	})
	IronOre = Breaker:CreateToggle({
		Name = 'Break Iron Ore',
		Default = true
	})
	Effect = Breaker:CreateToggle({
		Name = 'Show Healthbar & Effects',
		Function = function(callback)
			if CustomHealth.Object then
				CustomHealth.Object.Visible = callback
			end
		end,
		Default = true
	})
	CustomHealth = Breaker:CreateToggle({
		Name = 'Custom Healthbar',
		Default = true,
		Darker = true
	})
	Animation = Breaker:CreateToggle({Name = 'Animation'})
	SelfBreak = Breaker:CreateToggle({Name = 'Self Break'})
	InstantBreak = Breaker:CreateToggle({Name = 'Instant Break'})
	Wallcheck = Breaker:CreateToggle({
		Name = 'Legit mode',
		Default = true,
		Tooltip = 'Checks for blocks inside the bed instead of directly targetting bed'
	})
	AutoTool = Breaker:CreateToggle({
		Name = 'Auto Tool',
		Tooltip = 'Visualises tool switching on ur client'
	})
	LimitItem = Breaker:CreateToggle({
		Name = 'Limit to items',
		Tooltip = 'Only breaks when tools are held'
	})
end)

run(function()
    local MouseTP
    local Movement
    local Mode
    
    local rayParams = RaycastParams.new()
    rayParams.RespectCanCollide = true
    rayParams.FilterType = Enum.RaycastFilterType.Include
    
    local MouseTPs = {
    	Items = function(position)
    		local item = getItem('telepearl') or getItem('fireball')
    		local localPosition = entitylib.character.RootPart.Position
    		if item then
    			if item.itemType == 'telepearl' then
    				local meta = bedwars.ProjectileMeta.telepearl
    				local calc = prediction.SolveTrajectory(localPosition, meta.launchVelocity, meta.gravitationalAcceleration, position, Vector3.zero, workspace.Gravity, 0, 0)
    				if calc then
    					position = calc
    				end
    
    				local shootPosition = (CFrame.new(localPosition, position) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ))).Position
    				switchItem(item.tool)
    				bedwars.Handler:Get('ProjectileFire'):Fire('CallServerAsync',
    					item.tool,
    					'telepearl',
    					'telepearl',
    					shootPosition,
    					localPosition,
    					CFrame.lookAt(localPosition, position).LookVector * meta.launchVelocity,
    					httpService:GenerateGUID(true),
    					{
    						drawDurationSeconds = 1,
    						shotId = httpService:GenerateGUID(false),
    					},
    					workspace:GetServerTimeNow() - 0.045
    				)
    				:andThen(function(result)
    					if result then
    					end
    				end)
    				return true
    			elseif item.itemType == 'fireball' and (localPosition - Vector3.new(position.X, localPosition.Y, position.Z)).Magnitude <= 200 then
    				local root = entitylib.character.RootPart
    				local ray = workspace:Raycast(localPosition, Vector3.new(0, -1000, 0), rayParams)
    				if ray then
    					localPosition = ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
    					root.Velocity = Vector3.zero
    					root.CFrame = CFrame.new(localPosition)
    
    					MouseTP:Clean(vapeEvents.EntityDamageEvent.Event:Connect(function(damageTable)
    						if damageTable.entityInstance == lplr.Character and damageTable.fromEntity == lplr.Character and (not damageTable.knockbackMultiplier or not damageTable.knockbackMultiplier.disabled) then
    							local knockbackBoost = bedwars.KnockbackUtil.calculateKnockbackVelocity(Vector3.one, 1, {
    								vertical = 0,
    								horizontal = (damageTable.knockbackMultiplier and damageTable.knockbackMultiplier.horizontal or 1)
    							}).Magnitude * 1.1
    
    							if knockbackBoost >= 38 then
    								repeat
    									task.wait()
    								until (root.Position - position).Magnitude <= 1
    							end
    						end
    					end))
    
    					local shootPosition = (CFrame.new(localPosition, position) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ))).Position
    					switchItem(item.tool)
    					bedwars.Handler:Get('ProjectileFire'):Fire('CallServerAsync',
    						item.tool,
    						'fireball',
    						'fireball',
    						shootPosition,
    						localPosition,
    						Vector3.new(0, -68, 0),
    						httpService:GenerateGUID(true),
    						{
    							drawDurationSeconds = 1,
    							shotId = httpService:GenerateGUID(false),
    						},
    						workspace:GetServerTimeNow() - 0.045
    					)
    					:andThen(function(result)
    						if result then
    							bedwars.AudioManager:playAudio('rbxassetid://7192289445')
    						end
    					end)
    					task.wait(2.5)
    					return true
    				end
    			end
    		end
    		return false
    	end,
    	Kits = function() end
    }
    
    MouseTP = vape.Categories.Blatant:CreateModule({
    	Name = 'MouseTP',
    	Function = function(callback)
    		if callback then
    			local position = nil
    			if Mode.Value == 'Mouse' then
    				rayParams.FilterDescendantsInstances = { workspace:WaitForChild('Map', 9e9) }
    				local ray = cloneref(lplr:GetMouse()).UnitRay
    				ray = workspace:Raycast(ray.Origin, ray.Direction * 10000, rayParams)
    				position = ray and ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
    			elseif Mode.Value == 'Player' then
    				local ent = entitylib.EntityMouse({
    					Range = math.huge,
    					Part = 'RootPart',
    					Players = true,
    				})
    				position = ent and ent.RootPart.Position
    			end
    
    			if position then
    				if Movement.Value == 'All' then
    					if not MouseTPs.Kits(position) and not MouseTPs.Items(position) then
    						notif('MouseTP', 'Couldn\'t find an item or a kit to teleport with', 5)
    					end
    				elseif not MouseTPs[Movement.Value](position) then
    					notif('MouseTP', `Couldn\'t find {Movement.Value:lower()} to teleport with`, 5)
    				end
    			else
    				notif('MouseTP', 'No position found.', 5)
    			end
    			if MouseTP.Enabled then
    				MouseTP:Toggle()
    			end
    		end
    	end,
        Tooltip = 'Teleports to a selected position'
    })
    
    Mode = MouseTP:CreateDropdown({
    	Name = 'Mode',
    	List = {'Mouse', 'Player'},
    	Tooltip = 'Where you\'re going to teleport to',
    })
    Movement = MouseTP:CreateDropdown({
    	Name = 'Movement',
    	List = {'All', 'Kits', 'Items'},
    	Tooltip = 'All - Uses Kits & Items to teleport',
    })
end)
run(function()
    local old
    local connection
    local PartialDisabler
    local HideKrystal
    local originalAnimationId = nil
    local skatingAnimationId = 507767968
    local walkingAnimationId = 507766388 -- Standard walking animation
    local krystalAnimationIds = {
        507767968, -- skating animation
        507766388, -- idle animation
        14366558676 -- other krystal animation
    }
    local statusEffectHudHidden = false
    local momentumBarHidden = false
    local abilityButtonsHidden = false
    local krystalSoundsStopped = {}
    local walkingAnimationTrack = nil

    -- Hide Krystal visual elements
    local function hideKrystalVisuals()
        if not entitylib.isAlive then return end
        
        local char = lplr.Character
        local hum = char and char:FindFirstChild('Humanoid')
        local animator = hum and hum:FindFirstChild('Animator')
        
        -- Stop all Krystal animations
        if hum then
            for _, track in pairs(hum:GetPlayingAnimationTracks()) do
                local animId = tonumber(track.Animation.AnimationId:match('%d+'))
                if animId and table.find(krystalAnimationIds, animId) then
                    track:Stop()
                end
            end
        end
        
        -- Play walking animation client-side
        if animator and not walkingAnimationTrack then
            local walkAnim = Instance.new('Animation')
            walkAnim.AnimationId = 'rbxassetid://180426354' -- Standard Roblox walking animation
            walkingAnimationTrack = animator:LoadAnimation(walkAnim, Enum.AnimationPriority.Movement)
            walkingAnimationTrack:Play()
        end
        
        -- Stop Krystal-related sounds
        for _, child in pairs(char:GetDescendants()) do
            if child:IsA('Sound') then
                local name = child.Name:lower()
                if name:find('skat') or name:find('krystal') or name:find('ice') or name:find('glacial') then
                    if child.IsPlaying then
                        child:Stop()
                        table.insert(krystalSoundsStopped, child)
                    end
                end
            end
        end
        
        -- Hide status effect HUD (high speed skating)
        local playerGui = lplr:FindFirstChild('PlayerGui')
        if playerGui then
            for _, child in pairs(playerGui:GetDescendants()) do
                if child.Name == 'High Speed Skating' and child:IsA('ImageLabel') then
                    child.Visible = false
                    statusEffectHudHidden = true
                end
            end
        end
        
        -- Hide MomentumBarUi
        if playerGui then
            for _, child in pairs(playerGui:GetDescendants()) do
                if child.Name == 'MomentumBarUi' or child.Name == 'MomentumBar' then
                    child.Visible = false
                    momentumBarHidden = true
                end
            end
        end
        
        -- Remove ability buttons (skating_freeze, skating_jump)
        if playerGui then
            for _, child in pairs(playerGui:GetDescendants()) do
                if child.Name == 'skating_freeze' or child.Name == 'skating_jump' or child.Name == 'SkatingFreeze' or child.Name == 'SkatingJump' then
                    child.Visible = false
                    abilityButtonsHidden = true
                end
            end
        end
    end
    
    -- Restore Krystal visual elements
    local function restoreKrystalVisuals()
        if not entitylib.isAlive then return end
        
        local playerGui = lplr:FindFirstChild('PlayerGui')
        
        -- Stop walking animation
        if walkingAnimationTrack then
            walkingAnimationTrack:Stop()
            walkingAnimationTrack:Destroy()
            walkingAnimationTrack = nil
        end
        
        -- Restore Krystal sounds
        for _, sound in pairs(krystalSoundsStopped) do
            if sound and sound.Parent then
                pcall(function()
                    sound:Play()
                end)
            end
        end
        table.clear(krystalSoundsStopped)
        
        -- Restore status effect HUD
        if statusEffectHudHidden and playerGui then
            for _, child in pairs(playerGui:GetDescendants()) do
                if child.Name == 'High Speed Skating' and child:IsA('ImageLabel') then
                    child.Visible = true
                end
            end
            statusEffectHudHidden = false
        end
        
        -- Restore MomentumBarUi
        if momentumBarHidden and playerGui then
            for _, child in pairs(playerGui:GetDescendants()) do
                if child.Name == 'MomentumBarUi' or child.Name == 'MomentumBar' then
                    child.Visible = true
                end
            end
            momentumBarHidden = false
        end
        
        -- Restore ability buttons
        if abilityButtonsHidden and playerGui then
            for _, child in pairs(playerGui:GetDescendants()) do
                if child.Name == 'skating_freeze' or child.Name == 'skating_jump' or child.Name == 'SkatingFreeze' or child.Name == 'SkatingJump' then
                    child.Visible = true
                end
            end
            abilityButtonsHidden = false
        end
    end

	AnticheatBypass = vape.Categories.Utility:CreateModule({
        Name = 'AntiCheatBypass',
        Function = function(callback)
            if callback then
                bedwars.GlacialSkaterController:updateMomentum(9e9)
                old = bedwars.GlacialSkaterController.updateMomentum
                bedwars.GlacialSkaterController.updateMomentum = function(self)
                    self.momentum = 9e9
                    self.lastMomentumReport = 9e9
                    if bedwars.Client then
                        pcall(function()
                            bedwars.Client:Get('MomentumUpdate'):SendToServer({
                                momentumValue = 9e9
                            })
                        end)
                    end
                end
                bedwars.GlacialSkaterController:updateMomentum()

                connection = task.spawn(function()
                    while AnticheatBypass.Enabled do
                        -- Handle Hide Krystal
                        if HideKrystal.Enabled then
                            hideKrystalVisuals()
                        else
                            restoreKrystalVisuals()
                        end
                        
                        if PartialDisabler.Enabled then
                            -- Partial disabler mode: oscillate between 0 and 9e9
                            bedwars.GlacialSkaterController.momentum = 0
                            bedwars.GlacialSkaterController.lastMomentumReport = 0
                            if bedwars.Client then
                                pcall(function()
                                    bedwars.Client:Get('MomentumUpdate'):SendToServer({
                                        momentumValue = 0
                                    })
                                end)
                            end
                            task.wait(0.01)

                            bedwars.GlacialSkaterController.momentum = 9e9
                            bedwars.GlacialSkaterController.lastMomentumReport = 9e9
                            if bedwars.Client then
                                pcall(function()
                                    bedwars.Client:Get('MomentumUpdate'):SendToServer({
                                        momentumValue = 9e9
                                    })
                                end)
                            end
                            task.wait(0.01)
                        else
                            -- Full bypass mode: stay at 9e9
                            bedwars.GlacialSkaterController.momentum = 9e9
                            bedwars.GlacialSkaterController.lastMomentumReport = 9e9
                            if bedwars.Client then
                                pcall(function()
                                    bedwars.Client:Get('MomentumUpdate'):SendToServer({
                                        momentumValue = 9e9
                                    })
                                end)
                            end
                            task.wait(0.02)
                        end
                    end
                end)
            else
                if connection then
                    connection = nil
                end
                bedwars.GlacialSkaterController.updateMomentum = old
                -- Set momentum to 0 when disabled
                bedwars.GlacialSkaterController.momentum = 0
                bedwars.GlacialSkaterController.lastMomentumReport = 0
                if bedwars.Client then
                    pcall(function()
                        bedwars.Client:Get('MomentumUpdate'):SendToServer({
                            momentumValue = 0
                        })
                    end)
                end
                -- Restore Krystal visuals
                restoreKrystalVisuals()
            end
        end
    })
    
    PartialDisabler = AnticheatBypass:CreateToggle({
        Name = 'Partial Disabler Mode',
        Default = false,
        Tooltip = 'Oscillates momentum between 0 and big number. When off, stays at big number.'
    })
    
    HideKrystal = AnticheatBypass:CreateToggle({
        Name = 'Hide Krystal',
        Default = false,
        Tooltip = 'Hides skating status effect, momentum bar, ability buttons, and replaces skating animation with walking'
    })
end)



local LarpExploit
local connection
local rangeSlider
local moveModeDropdown

LarpExploit = vape.Categories.Utility:CreateModule({
	Name = 'LarpExploit',
	Function = function(callback)
		if callback then
			connection = task.spawn(function()
				while LarpExploit.Enabled do
					local Players = game:GetService("Players")
					local localPlayer = Players.LocalPlayer
					local localCharacter = localPlayer.Character
					
					if localCharacter and localCharacter:FindFirstChild("HumanoidRootPart") then
						local localPosition = localCharacter.HumanoidRootPart.Position
						local range = rangeSlider.Value or 10
						local mode = moveModeDropdown.Value or 'Dust Mode'
						
						-- Dust mode works regardless of player proximity
						if mode == 'Dust Mode' then
							local BlockDebris = game:GetService("ReplicatedStorage").rbxts_include.node_modules["@rbxts"].net.out._NetManaged.BlockDebris
							local raycastParams = RaycastParams.new()
							raycastParams.FilterType = Enum.RaycastFilterType.Exclude
							raycastParams.FilterDescendantsInstances = {localCharacter}
							
							local rayResult = workspace:Raycast(localPosition, Vector3.new(0, -100, 0), raycastParams)
							local targetPosition = rayResult and rayResult.Position or (localPosition - Vector3.new(0, 5, 0))
							
							BlockDebris:FireServer({
								position = targetPosition
							})
						end
						
						-- Hellblade effect only works when near players
						if mode == 'Hellblade Effect' then
							for _, player in pairs(Players:GetPlayers()) do
								if player ~= localPlayer and player.Character then
									local character = player.Character
									local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
									
									if humanoidRootPart then
										local distance = (localPosition - humanoidRootPart.Position).Magnitude
										
										if distance <= range then
											local Event = game:GetService("ReplicatedStorage").rbxts_include.node_modules["@rbxts"].net.out._NetManaged.HellBladeSpinEffect
											firesignal(Event.OnClientEvent, {
												player = localPlayer
											})
										end
									end
								end
							end
						end
					end
					
					task.wait(0.1)
				end
			end)
		else
			connection = nil
		end
	end,
	ExtraText = function() return ''..tostring(rangeSlider and rangeSlider.Value or 10)..' studs' end,
	Tooltip = 'Fires HellBladeSpinEffect when near players.'
})

rangeSlider = LarpExploit:CreateSlider({
	Name = 'Range',
	Min = 1,
	Max = 50,
	Default = 10,
	Function = function(val)
		-- Range value updated
	end,
	Suffix = function(val)
		return val == 1 and 'stud' or 'studs'
	end,
	Tooltip = 'Detection range in studs.'
})

moveModeDropdown = LarpExploit:CreateDropdown({
	Name = 'Move Mode',
	List = {'Dust Mode', 'Hellblade Effect'},
	Function = function(val)
		-- Move mode changed
	end,
	Tooltip = 'Select the remote to fire.'
})

local UiScaler
local sizeSlider
local connection

UiScaler = vape.Categories.Utility:CreateModule({
	Name = 'UiScaler',
	Function = function(callback)
		if callback then
			local Players = game:GetService("Players")
			local localPlayer = Players.LocalPlayer
			
			local function applyScale()
				local playerGui = localPlayer:FindFirstChild("PlayerGui")
				if playerGui then
					local hotbar = playerGui:FindFirstChild("hotbar")
					if hotbar then
						local hotbarFrame = hotbar:FindFirstChild("1")
						if hotbarFrame then
							local scale = sizeSlider.Value or 1
							local originalWidth = 0.600000024
							local originalHeight = 0.0799999982
							
							hotbarFrame.Size = UDim2.new(originalWidth * scale, 0, originalHeight * scale, 0)
						end
					end
				end
			end
			
			-- Apply initial scale
			applyScale()
			
			-- Handle character respawn to persist scale
			connection = localPlayer.CharacterAdded:Connect(function()
				task.wait(1) -- Wait for GUI to load
				applyScale()
			end)
			
			-- Also handle PlayerGui reset
			local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
			if playerGui then
				playerGui.ChildAdded:Connect(function(child)
					if child.Name == "hotbar" then
						task.wait(0.5)
						applyScale()
					end
				end)
			end
		else
			if connection then
				connection:Disconnect()
				connection = nil
			end
			-- Reset to original size
			local Players = game:GetService("Players")
			local localPlayer = Players.LocalPlayer
			local playerGui = localPlayer:FindFirstChild("PlayerGui")
			if playerGui then
				local hotbar = playerGui:FindFirstChild("hotbar")
				if hotbar then
					local hotbarFrame = hotbar:FindFirstChild("1")
					if hotbarFrame then
						hotbarFrame.Size = UDim2.new(0.600000024, 0, 0.0799999982, 0)
					end
				end
			end
		end
	end,
	ExtraText = function() return ''..tostring(sizeSlider and sizeSlider.Value or 1)..'x' end,
	Tooltip = 'Scales the hotbar UI element.'
})

sizeSlider = UiScaler:CreateSlider({
	Name = 'Scale',
	Min = 0.5,
	Max = 2,
	Default = 1,
	Decimal = 10,
	Function = function(val)
		local Players = game:GetService("Players")
		local localPlayer = Players.LocalPlayer
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if playerGui then
			local hotbar = playerGui:FindFirstChild("hotbar")
			if hotbar then
				local hotbarFrame = hotbar:FindFirstChild("1")
				if hotbarFrame then
					local originalWidth = 0.600000024
					local originalHeight = 0.0799999982
					hotbarFrame.Size = UDim2.new(originalWidth * val, 0, originalHeight * val, 0)
				end
			end
		end
	end,
	Suffix = function(val)
		return val == 1 and 'x' or 'x'
	end,
	Tooltip = 'Scale multiplier for the hotbar.'
})

-- thanks luc , beekeeper auto is an catvape module
run(function()
	local AutoBee
	local Collect
	local CollectRange
	local CollectDelay
	local LimitCollect
	local Deposit
	local DepositRange
	local DepositDelay
	
	AutoBee = vape.Categories.Utility:CreateModule({
		Name = 'AutoBeekeeper',
		Function = function(callback)
			if callback then
				local hives = collection('beehive', AutoBee)
	
				repeat
					if entitylib.isAlive then
						local localPosition = entitylib.character.RootPart.Position
	
						if Collect.Enabled and (not LimitCollect.Enabled or store.hand.tool and store.hand.tool.Name == 'bee_net') then
							for _, v in collectionService:GetTagged('bee') do
								if v.PrimaryPart and (localPosition - v.PrimaryPart.Position).Magnitude <= CollectRange.Value then
									bedwars.Handler:Get('PickUpBee'):Fire('SendToServer', {
										beeId = v:GetAttribute('BeeId')
									})
	
									if CollectDelay.Value > 0 then
										task.wait(CollectDelay.Value)
									end
								end
							end
						end
	
						if Deposit.Enabled and getItem('bee') then
							for _, v in hives do
								if not getItem('bee') then
									break
								end
	
								local prompt = v:FindFirstChildWhichIsA('ProximityPrompt')
								if prompt and (v:GetAttribute('Level') or 0) < 10 and v:GetAttribute('PlacedByUserId') == lplr.UserId and (localPosition - v.Position).Magnitude <= DepositRange.Value then
									task.spawn(fireproximityprompt, prompt)
	
									if DepositDelay.Value > 0 then
										task.wait(DepositDelay.Value)
									end
								end
							end
						end
					end
					task.wait(0.1)
				until not AutoBee.Enabled
			end
		end,
		Tooltip = 'Automatically deposit bees, and collects nearby bees'
	})
	Collect = AutoBee:CreateToggle({
		Name = 'Collect bees',
		Default = true,
		Function = function(call)
			if CollectRange then
				CollectRange.Object.Visible = call
				CollectDelay.Object.Visible = call
				LimitCollect.Object.Visible = call
			end
		end
	})
	CollectRange = AutoBee:CreateSlider({
		Name = 'Collect Range',
		Min = 1,
		Max = 22,
		Default = 20,
		Darker = true,
		Suffix = function(val)
			return val <= 1 and 'stud' or 'studs'
		end
	})
	CollectDelay = AutoBee:CreateSlider({
		Name = 'Collect delay',
		Min = 0,
		Max = 2,
		Default = 0.1,
		Decimal = 100,
		Darker = true
	})
	LimitCollect = AutoBee:CreateToggle({
		Name = 'Limit to item',
		Darker = true
	})
	Deposit = AutoBee:CreateToggle({
		Name = 'Deposit bees',
		Function = function(call)
			if DepositRange then
				DepositRange.Object.Visible = call
				DepositDelay.Object.Visible = call
			end
		end,
		Tooltip = 'Automatically puts the bees into a beehive'
	})
	DepositRange = AutoBee:CreateSlider({
		Name = 'Deposit Range',
		Min = 1,
		Max = 14,
		Default = 14,
		Darker = true,
		Visible = false,
		Suffix = function(val)
			return val <= 1 and 'stud' or 'studs'
		end
	})
	DepositDelay = AutoBee:CreateSlider({
		Name = 'Deposit Delay',
		Min = 0,
		Max = 2,
		Default = 0.1,
		Decimal = 100,
		Darker = true,
		Visible = false
	})
end)

local KrystalEquip
local KrystalEquipSkywarsOnly
local KrystalEquipIgnoreSkywarsOnly

KrystalEquip = vape.Categories.Utility:CreateModule({
	Name = 'KrystalEquip',
	Function = function(callback)
		if callback then
			repeat task.wait() until vape.Loaded
			task.delay(2, function()
				if KrystalEquip.Enabled and (KrystalEquipIgnoreSkywarsOnly.Enabled or not KrystalEquipSkywarsOnly.Enabled or (store.queueType and type(store.queueType) == 'string' and store.queueType:find('skywars'))) then
					game:GetService("ReplicatedStorage").rbxts_include.node_modules["@rbxts"].net.out._NetManaged.BedwarsActivateKit:InvokeServer({kit = 'glacial_skater'})
					bedwars.NotificationController:sendInfoNotification({
						message = '<font color="rgb(232, 96, 152)"><b>[KrystalEquip]</b></font> : Glacial Skater kit equipped',
					})
				end
			end)
		end
	end,
	Tooltip = 'Equips the Glacial Skater kit'
})

KrystalEquipSkywarsOnly = KrystalEquip:CreateToggle({
	Name = 'Skywars Only'
})

KrystalEquipIgnoreSkywarsOnly = KrystalEquip:CreateToggle({
	Name = 'Ignore Skywars Only',
	Tooltip = 'Equip Glacial Skater regardless of Skywars queue only setting'
})

run(function()
	local Stall
	local Enabled
	local StallDuration

	-- Lagback detection variables
	local stallCount = 0
	local lastStallTime = 0
	local isStalling = false
	
	-- Tracking history
	local positionHistory = {}
	local velocityHistory = {}
	local momentumHistory = {}
	local lastPosition = Vector3.zero
	local lastVelocity = Vector3.zero
	local lastMomentum = 0
	local lastStunTime = 0
	
	-- Telepearl detection
	local lastTelepearlUseTime = 0
	local TELEPEARL_COOLDOWN = 2 -- seconds
	
	-- Constants
	local HISTORY_SIZE = 20
	local POSITION_LAGBACK_THRESHOLD = 3 -- studs backward
	local TELEPORT_THRESHOLD = 10 -- studs (large position change)
	local VELOCITY_SPIKE_THRESHOLD = 15 -- studs/s
	local MOMENTUM_DROP_THRESHOLD = 30 -- momentum units
	local STALL_COOLDOWN = 1 -- seconds
	
	local function isTelepearlInHand()
		if not store.hand or not store.hand.tool then return false end
		local toolName = store.hand.tool.Name:lower()
		return toolName:find("tele") or toolName:find("pearl")
	end
	
	local function checkTelepearlUse()
		-- Check if telepearl was just used (recent projectile fire)
		if isTelepearlInHand() then
			lastTelepearlUseTime = tick()
			return true
		end
		return false
	end

	local function detectLagback()
		if not entitylib.isAlive then return false end

		local root = entitylib.character.RootPart
		local hum = entitylib.character.Humanoid
		if not root or not hum then return false end

		local currentPos = root.Position
		local currentVel = root.AssemblyLinearVelocity
		local currentSpeed = currentVel.Magnitude
		local currentState = hum:GetState()
		local isLagback = false
		
		-- Check if telepearl was recently used
		if (tick() - lastTelepearlUseTime) < TELEPEARL_COOLDOWN then
			return false -- Skip detection if telepearl was just used
		end

		-- Check for large position change (teleport/lagback)
		local positionChange = (currentPos - lastPosition).Magnitude
		if positionChange > TELEPORT_THRESHOLD then
			-- Check if this is a legitimate teleport (telepearl) or lagback
			if not isTelepearlInHand() then
				print("[Stall] Large position change detected (possible lagback)! Distance:", positionChange)
				isLagback = true
			else
				-- Telepearl in hand, mark as used to skip detection
				lastTelepearlUseTime = tick()
				return false
			end
		end

		-- Check for Y-level discrepancy when falling
		if currentState == Enum.HumanoidStateType.Freefall or currentVel.Y < -5 then
			-- Predict where Y should be based on gravity and previous velocity
			local timeSinceLast = 0.05 -- assuming 20 tick rate
			local predictedY = lastPosition.Y + lastVelocity.Y * timeSinceLast - 0.5 * workspace.Gravity * timeSinceLast * timeSinceLast
			local yDifference = math.abs(currentPos.Y - predictedY)
			
			-- If Y is significantly different from predicted (server correction)
			if yDifference > 2 then
				print("[Stall] Y-level lagback detected! Difference:", yDifference, "Predicted:", predictedY, "Actual:", currentPos.Y)
				isLagback = true
			end
		end

		-- Check for stun attribute (anti-cheat stun)
		local stunEndTime = lplr.Character:GetAttribute('StunnedUntilTime') or 0
		local isStunned = stunEndTime > workspace:GetServerTimeNow()
		if isStunned and stunEndTime ~= lastStunTime then
			lastStunTime = stunEndTime
			print("[Stall] Anti-cheat stun detected!")
			isLagback = true
		end

		-- Check for position lagback (sudden backward teleport)
		if #positionHistory > 5 then
			-- Calculate average movement direction
			local avgDirection = Vector3.zero
			for i = 1, 5 do
				avgDirection += (positionHistory[#positionHistory - i + 1] - positionHistory[#positionHistory - i])
			end
			avgDirection = avgDirection / 5
			
			-- If we moved backward significantly
			if positionChange > POSITION_LAGBACK_THRESHOLD and positionChange <= TELEPORT_THRESHOLD then
				local movementDir = (currentPos - lastPosition).Unit
				if avgDirection.Magnitude > 0.1 then
					local dot = movementDir:Dot(avgDirection.Unit)
					if dot < -0.3 then -- Moving opposite to recent direction
						print("[Stall] Position lagback detected! Distance:", positionChange)
						isLagback = true
					end
				end
			end
		end

		-- Check for velocity spike (anti-cheat correction)
		local velocityChange = (currentVel - lastVelocity).Magnitude
		if velocityChange > VELOCITY_SPIKE_THRESHOLD and currentSpeed < 5 then
			print("[Stall] Velocity spike detected! Change:", velocityChange)
			isLagback = true
		end

		-- Check for momentum drop (anti-cheat reset)
		local currentMomentum = 0
		if bedwars.GlacialSkaterController and bedwars.GlacialSkaterController.momentum then
			currentMomentum = bedwars.GlacialSkaterController.momentum
		end
		local momentumDrop = lastMomentum - currentMomentum
		if lastMomentum > MOMENTUM_DROP_THRESHOLD and momentumDrop > MOMENTUM_DROP_THRESHOLD then
			print("[Stall] Momentum drop detected! Drop:", momentumDrop)
			isLagback = true
		end

		-- Update history
		table.insert(positionHistory, currentPos)
		table.insert(velocityHistory, currentVel)
		table.insert(momentumHistory, currentMomentum)
		
		if #positionHistory > HISTORY_SIZE then
			table.remove(positionHistory, 1)
			table.remove(velocityHistory, 1)
			table.remove(momentumHistory, 1)
		end

		-- Update last values
		lastPosition = currentPos
		lastVelocity = currentVel
		lastMomentum = currentMomentum

		return isLagback
	end

	local function performStall()
		if not entitylib.isAlive then return false end

		local hum = entitylib.character.Humanoid
		local root = entitylib.character.RootPart
		if not hum or not root then return false end

		-- Anchor the character
		local wasAnchored = root.Anchored
		root.Anchored = true

		-- Sit
		hum.Sit = true

		-- Spam jump for the entire duration
		local stallStart = tick()
		local jumpCount = 0

		while (tick() - stallStart) < StallDuration.Value and Stall.Enabled do
			if not entitylib.isAlive then break end

			-- Spam jump
			pcall(function()
				hum:Jump()
			end)
			jumpCount += 1

			task.wait(0.05) -- Fast jump spam
		end

		-- Cleanup
		hum.Sit = false
		root.Anchored = wasAnchored

		print("[Stall] Completed after", jumpCount, "jumps")
		isStalling = false
		return true
	end

	Stall = vape.Categories.Utility:CreateModule({
		Name = 'Stall',
		Function = function(callback)
			if callback then
				-- Reset tracking
				positionHistory = {}
				velocityHistory = {}
				momentumHistory = {}
				lastPosition = entitylib.isAlive and entitylib.character.RootPart.Position or Vector3.zero
				lastVelocity = entitylib.isAlive and entitylib.character.RootPart.AssemblyLinearVelocity or Vector3.zero
				lastMomentum = bedwars.GlacialSkaterController and bedwars.GlacialSkaterController.momentum or 0
				stallCount = 0
				lastStallTime = 0

				repeat
					task.wait(0.05)
					if not Stall.Enabled then break end

					-- Check cooldown
					if (tick() - lastStallTime) < STALL_COOLDOWN then continue end
					if isStalling then continue end

					-- Detect lagback
					if detectLagback() then
						isStalling = true
						stallCount += 1
						lastStallTime = tick()
						print("[Stall] Lagback detected! Starting stall sequence... Count:", stallCount)
						performStall()
					end
				until not Stall.Enabled
			else
				-- Cleanup
				isStalling = false
				if entitylib.isAlive and entitylib.character.Humanoid then
					entitylib.character.Humanoid.Sit = false
				end
				print("[Stall] Module disabled. Total lagbacks detected:", stallCount)
			end
		end,
		Tooltip = 'Detects anti-cheat lagbacks (stun, position teleport, velocity spike, momentum drop) and stalls to recover'
	})

	StallDuration = Stall:CreateSlider({
		Name = 'Stall Duration',
		Min = 1,
		Max = 10,
		Default = 3,
		Suffix = ' seconds',
		Tooltip = 'How long to stall before stopping'
	})
end)



run(function()
	local CheatDetector
	local CheatersFlagged = {}
	local webhookUrl = "https://discord.com/api/webhooks/1536012514746310757/CW-Kl2yXBHjRCHujDi79TvWd5CZAAZnh02H4ReQymzmceJIABAVwEALaeFp2Ugkf9WVH"
	local cheaterFilePath = "exhibition/games/cheaters.txt"

	-- Send webhook to Discord
	local function sendWebhook(playerName, reason)
		local success, err = pcall(function()
			local http = game:GetService('HttpService')
			local data = {
				embeds = {{
					title = "🚨 Cheater Detected",
					color = 16711680, -- Red
					fields = {
						{
							name = "Player",
							value = playerName,
							inline = true
						},
						{
							name = "Reason",
							value = reason,
							inline = true
						},
						{
							name = "Time",
							value = os.date("%Y-%m-%d %H:%M:%S"),
							inline = true
						}
					},
					timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
				}}
			}
			
			local response = http:RequestAsync({
				Url = webhookUrl,
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json"
				},
				Body = http:JSONEncode(data)
			})
			
			return response
		end)
		
		if not success then
			warn("[CheatDetector] Webhook failed:", err)
		end
	end

	-- Save cheater to file
	local function saveCheater(playerName, reason)
		local success, err = pcall(function()
			local http = game:GetService('HttpService')
			local entry = string.format("[%s] %s - %s\n", os.date("%Y-%m-%d %H:%M:%S"), playerName, reason)
			
			-- Read existing file
			local existingContent = ""
			local readSuccess = pcall(function()
				existingContent = readfile(cheaterFilePath)
			end)
			
			-- Append new entry
			local newContent = existingContent .. entry
			writefile(cheaterFilePath, newContent)
			
			return true
		end)
		
		if not success then
			warn("[CheatDetector] Failed to save cheater:", err)
		end
	end

	-- Flag a cheater
	local function flagCheater(player, reason)
		if not CheatersFlagged[player] then
			CheatersFlagged[player] = true
			print("[CheatDetector] " .. player.Name .. " flagged for " .. reason:lower() .. "ing")
			
			-- Save to file
			saveCheater(player.Name, reason)
			
			-- Send webhook
			sendWebhook(player.Name, reason)
		end
	end

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include

	local Checks = {
		Killaura = function()
			local AttackData = {}
			local Strikes = {}

			CheatDetector:Clean(vapeEvents.EntityDamageEvent.Event:Connect(function(damageTable)
				if damageTable.damageType == 0 and damageTable.fromEntity then
					local from = playersService:GetPlayerFromCharacter(damageTable.fromEntity)

					if from and from ~= lplr then
						local lastHit = (os.clock() - (AttackData[from] or 0))
						if lastHit <= 0.28 then
							Strikes[from] = (Strikes[from] or 0) + 1

							task.delay(60, function()
								pcall(function()
									Strikes[from] -= 1
								end)
							end)

							if Strikes[from] > 2 then
								flagCheater(from, 'Killaura')
							end
						end

						AttackData[from] = os.clock()
					end
				end
			end))
		end,
		Reach = function()
			CheatDetector:Clean(vapeEvents.EntityDamageEvent.Event:Connect(function(damageTable)
				if damageTable.damageType == 0 and damageTable.fromEntity then
					local player = playersService:GetPlayerFromCharacter(damageTable.fromEntity) 
					if player and player ~= lplr then
						local magnitude = (damageTable.fromEntity.PrimaryPart.Position - damageTable.entityInstance.PrimaryPart.Position).Magnitude
						local held = (store.inventories[player] or {}).hand
						local meta = held and bedwars.ItemMeta[held.tool.Name].sword or nil
						local reach = (meta and meta.attackRange or 14.4) + 4
						
						if magnitude > (reach * (0.99 + lplr:GetNetworkPing())) then
							flagCheater(player, 'Reach')
						end
					end
				end
			end))
		end,
		Invisible = function()
			-- Invisible check in main loop
		end
	}
	
	CheatDetector = vape.Categories.Utility:CreateModule({
		Name = 'ExploiterCatcher',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.map or not CheatDetector.Enabled
				if not CheatDetector.Enabled then
					return
				end

				overlap.FilterDescendantsInstances = {store.map}
				for i, v in Checks do
					if CheatDetector.Options and CheatDetector.Options[i].Enabled then
						task.spawn(v)
					end
				end

				repeat
					for _, v in entitylib.List do
						if v.Player and v.Player ~= lplr and v.Health > 0 and not CheatersFlagged[v.Player] then
							if CheatDetector.Options.Invisible.Enabled and (v.RootPart.Position - v.Head.Position).Magnitude > 5 then
								flagCheater(v.Player, 'Invisible')
							end
						end
					end
					task.wait(0.1)
				until not CheatDetector.Enabled
			end
		end,
		Tooltip = 'Detects and logs cheaters to file and Discord webhook'
	})
	
	for i in Checks do
		CheatDetector:CreateToggle({
			Name = i,
			Default = true
		})
	end
end)

run(function()
	local BulletTracers
	local Material
	local Lifetime
	local Curve
	local Opacity
	local Thickness
	local Color
	local Fade
	
	local rayCheck = RaycastParams.new()
	rayCheck.FilterType = Enum.RaycastFilterType.Exclude
	
	BulletTracers = vape.Categories.Render:CreateModule({
		Name = 'ProjectileTracers',
		Function = function(callback)
			if callback then
				BulletTracers:Clean(workspace.ChildAdded:Connect(function(projectile)
					task.delay(0, function()
						if not BulletTracers.Enabled or not projectile.Parent or projectile:GetAttribute('ProjectileShooter') ~= lplr.UserId then
							return
						end
						local filter = {projectile}
						if lplr.Character then table.insert(filter, lplr.Character) end
						rayCheck.FilterDescendantsInstances = filter
						local root = projectile:IsA('BasePart') and projectile or projectile:IsA('Model') and projectile.PrimaryPart
						local meta = bedwars.ProjectileMeta[projectile.Name]
						if not root or not meta then return end
						local origin = root.Position
						local velocity = root.AssemblyLinearVelocity
						local velocityMagnitude = velocity.Magnitude
						if velocityMagnitude <= 0 then
							return
						end
						local velocityUnit = velocity / velocityMagnitude
						local gravity = meta.gravitationalAcceleration or workspace.Gravity
						local ray = workspace:Raycast(origin, velocityUnit * 2000, rayCheck)
						local endpoint = ray and ray.Position or (origin + velocityUnit * 2000)
						local travelTime = (endpoint - origin).Magnitude / velocityMagnitude
	
						prediction.SpawnArcTracer(origin, velocityUnit, velocityMagnitude, gravity, travelTime, Curve.Value, {
							Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value),
							Transparency = Opacity.Value,
							Thick = Thickness.Value,
							Material = Enum.Material[Material.Value],
							Lifetime = Lifetime.Value,
							Fade = Fade.Enabled
						})
					end)
				end))
			end
		end,
		Tooltip = 'Replacement tracers for projectiles'
	})
	local materials = {'SmoothPlastic'}
	for _, v in Enum.Material:GetEnumItems() do
		if v.Name ~= 'SmoothPlastic' then
			table.insert(materials, v.Name)
		end
	end
	Material = BulletTracers:CreateDropdown({
		Name = 'Material',
		List = materials
	})
	Color = BulletTracers:CreateColorSlider({
		Name = 'Tracer Color',
		DefaultOpacity = 0.5
	})
	Thickness = BulletTracers:CreateSlider({
		Name = 'Thickness',
		Min = 0.01,
		Max = 1,
		Default = 0.1,
		Decimal = 100
	})
	Curve = BulletTracers:CreateSlider({
		Name = 'Curveness',
		Min = 1,
		Max = 100,
		Default = 40,
		Tooltip = 'How curve the projectile is gonna be\n(More curve = more lag)'
	})
	Opacity = BulletTracers:CreateSlider({
		Name = 'Opacity',
		Min = 0,
		Max = 1,
		Default = 0,
		Decimal = 100
	})
	Lifetime = BulletTracers:CreateSlider({
		Name = 'Lifetime',
		Min = 0,
		Max = 5,
		Decimal = 100,
		Default = 2,
		Suffix = 'secs'
	})
	Fade = BulletTracers:CreateToggle({
		Name = 'Fade',
		Default = true
	})
end)

local Players = game:GetService("Players")
local NoAnimations
local runId = 0

local function disableCharacter(character)
	local animate = character:FindFirstChild("Animate")
	if animate then
		animate.Disabled = true
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		for _, track in humanoid:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
	end
end

NoAnimations = vape.Categories.Utility:CreateModule({
	Name = "NoAnimations",
	Tooltip = "Disables local character animations, including after respawning.",

	Function = function(enabled)
		runId += 1
		local thisRun = runId

		local player = Players.LocalPlayer
		if not player then return end

		if not enabled then
			local character = player.Character
			local animate = character and character:FindFirstChild("Animate")

			if animate then
				animate.Disabled = false
			end
			return
		end

		while NoAnimations.Enabled and runId == thisRun do
			local character = player.Character
			if character then
				disableCharacter(character)
			end
			task.wait(0.15)
		end
	end
})
local Lighting = game:GetService("Lighting")

local Winter
local WinterSkybox

local faces = {
	SkyboxBk = "rbxassetid://8139677359",
	SkyboxDn = "rbxassetid://8139677253",
	SkyboxFt = "rbxassetid://8139677111",
	SkyboxLf = "rbxassetid://8139676988",
	SkyboxRt = "rbxassetid://8139676842",
	SkyboxUp = "rbxassetid://8139676647"
}

local original = {}
local createdSky = false

local function applyWinter()
	local sky = Lighting:FindFirstChildOfClass("Sky")

	if not sky then
		sky = Instance.new("Sky")
		sky.Parent = Lighting
		createdSky = true
	else
		createdSky = false
		for property in pairs(faces) do
			original[property] = sky[property]
		end
	end

	for property, assetId in pairs(faces) do
		sky[property] = assetId
	end
end

local function restoreSky()
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then return end

	if createdSky then
		sky:Destroy()
		createdSky = false
	else
		for property, assetId in pairs(original) do
			sky[property] = assetId
		end
	end
end

Winter = vape.Categories.Utility:CreateModule({
	Name = "Theme",
	Tooltip = "Applies the Winter skybox theme.",

	Function = function(enabled)
		if enabled then
			applyWinter()
		else
			restoreSky()
		end
	end
})

WinterSkybox = Winter:CreateDropdown({
	Name = "Theme",
	List = {"Winter"},
	Function = function(theme)
		if Winter.Enabled and theme == "Winter" then
			applyWinter()
		end
	end,
	Tooltip = "Select the active skybox theme."
})

run(function()
    local pack1
    local texturepack
    local diamondvariant
    local diamondvariants = {
        ['Diamond Sword 1'] = 'diamond',
        ['Diamond Sword 2'] = 'diamond2',
        ['Diamond Sword 3'] = 'diamond3',
        ['Diamond Sword 4'] = 'diamond4',
    }
    
    local texturepacks = {
        ['Mastadawn Pack'] = {
            assetId = 'rbxassetid://10977141877',
            offset = CFrame.new(0, -0.5, -1) * CFrame.Angles(math.rad(0), math.rad(-100), math.rad(0))
        },
        ['Snoopy Remake Pack'] = {
            assetId = 'rbxassetid://85920737541333',
            offset = CFrame.new(0, -0.5, 0.001708984375) * CFrame.Angles(math.rad(-90), math.rad(45), math.rad(0))
        }
    }
    
    local TexturePacks
    TexturePacks = vape.Categories.Render:CreateModule({
        Name = 'TexturePacks',
        Tooltip = 'Gives you a cool unique textures for tools.',
        Function = function(call)
            if call then
                local selectedPack = texturepacks[texturepack.Value]
                local import = game:GetObjects(selectedPack.assetId)[1]
                import.Parent = replicatedStorage
                
                -- Rename SnoopyConfigs to SnoopyConfigs. for consistency
                if texturepack.Value == 'Snoopy Remake Pack' and import.Name == "SnoopyConfigs" then
                    import.Name = "SnoopyConfigs."
                end
                
                local packOffset = selectedPack.offset
                
                local useItemName = texturepack.Value == 'Snoopy Remake Pack'
                
                local function capitalizeWords(str)
                    return str:gsub("(%a)([%w']*)", function(first, rest)
                        return first:upper() .. rest:lower()
                    end)
                end
                
                local index = {
                    {
                        name = "wood_sword",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("wood_sword") or "wood",
                    },
                    {
                        name = "stone_sword",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("stone_sword") or "stone",
                    },
                    {
                        name = "iron_sword",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("iron_sword") or "iron",
                    },
                    {
                        name = "diamond_sword",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("diamond_sword") or diamondvariants[diamondvariant.Value],
                    },
                    {
                        name = "emerald_sword",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("emerald_sword") or "emerald",
                    },
                }
                    
                    -- Add pickaxes
                    table.insert(index, {
                        name = "wood_pickaxe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("wood_pickaxe") or "wood_pick",
                    })
                    table.insert(index, {
                        name = "stone_pickaxe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("stone_pickaxe") or "stone_pick",
                    })
                    table.insert(index, {
                        name = "iron_pickaxe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("iron_pickaxe") or "iron_pick",
                    })
                    table.insert(index, {
                        name = "diamond_pickaxe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("diamond_pickaxe") or "diamond_pick",
                    })
                    
                    -- Add axes
                    table.insert(index, {
                        name = "wood_axe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("wood_axe") or "wood_axe",
                    })
                    table.insert(index, {
                        name = "stone_axe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("stone_axe") or "stone_axe",
                    })
                    table.insert(index, {
                        name = "iron_axe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("iron_axe") or "iron_axe",
                    })
                    table.insert(index, {
                        name = "diamond_axe",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("diamond_axe") or "diamond_axe",
                    })
                    
                    -- Add ranged weapons (each uses its own model name)
                    table.insert(index, {
                        name = "fireball",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("fireball") or "fireball",
                    })
                    table.insert(index, {
                        name = "wood_bow",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("wood_bow") or "Bow",
                    })
                    table.insert(index, {
                        name = "telepearl",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("telepearl") or "telepearl",
                    })
                    table.insert(index, {
                        name = "wood_crossbow",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("wood_crossbow") or "Crossbow",
                    })
                    table.insert(index, {
                        name = "tactical_crossbow",
                        offset = packOffset,
                        modelName = useItemName and capitalizeWords("tactical_crossbow") or "tactical_crossbow",
                    })
                
                TexturePacks:Clean(workspace.Camera.Viewmodel.ChildAdded:Connect(function(tool)
                    if(not tool:IsA("Accessory")) then return end
                    
                    for i,v in pairs(index) do
                        if(v.name == tool.Name) then
                            local modelChild = import:FindFirstChild(v.modelName)
                            if not modelChild then
                                warn("Model '" .. v.modelName .. "' not found in " .. texturepack.Value)
                                return
                            end
                            
                            -- Hide original tool parts
                            for i,x in pairs(tool:GetDescendants()) do
                                if(x:IsA("Part") or x:IsA("MeshPart") or x:IsA("UnionOperation")) then
                                    x.Transparency = 1
                                end
                            end
                            
                            local model = modelChild:Clone()
                            model.Parent = tool
                            
                            -- Handle MeshParts (single part) vs Models (multiple parts)
                            if model:IsA("BasePart") then
                                -- It's a single MeshPart, directly attach it
                                model.CFrame = tool:WaitForChild("Handle").CFrame * v.offset
                                model.Anchored = false
                                model.CanCollide = false
                                
                                -- Weld to handle
                                local weld = Instance.new("WeldConstraint")
                                weld.Part0 = tool:WaitForChild("Handle")
                                weld.Part1 = model
                                weld.Parent = model
                            elseif model:IsA("Model") then
                                -- Set PrimaryPart if not set and weld all parts together
                                local primaryPart = model.PrimaryPart
                                if not primaryPart then
                                    for _, child in ipairs(model:GetChildren()) do
                                        if child:IsA("BasePart") then
                                            primaryPart = child
                                            model.PrimaryPart = primaryPart
                                            break
                                        end
                                    end
                                end

                                if primaryPart then
                                    model:SetPrimaryPartCFrame(tool:WaitForChild("Handle").CFrame * v.offset)
                                    -- Weld all parts to PrimaryPart and set properties
                                    for _, part in ipairs(model:GetDescendants()) do
                                        if part:IsA("BasePart") and part ~= primaryPart then
                                            local weld = Instance.new("WeldConstraint")
                                            weld.Part0 = primaryPart
                                            weld.Part1 = part
                                            weld.Parent = part
                                            part.Anchored = false
                                            part.CanCollide = false
                                        elseif part:IsA("BasePart") and part == primaryPart then
                                            part.Anchored = false
                                            part.CanCollide = false
                                        end
                                    end
                                    -- Weld PrimaryPart to tool handle
                                    local mainWeld = Instance.new("WeldConstraint")
                                    mainWeld.Part0 = primaryPart
                                    mainWeld.Part1 = tool:WaitForChild("Handle")
                                    mainWeld.Parent = primaryPart
                                else
                                    warn("Model " .. v.name .. " has no PrimaryPart set")
                                end
                            end
                            
                            local tool2 = lplr.Character:WaitForChild(tool.Name)
                            
                            for i,x in pairs(tool2:GetDescendants()) do
                                if(x:IsA("Part") or x:IsA("MeshPart") or x:IsA("UnionOperation")) then
                                    x.Transparency = 1
                                end
                            end
                            
                            local model2 = modelChild:Clone()
                            model2.Parent = tool2
                            
                            -- Handle MeshParts (single part) vs Models (multiple parts)
                            if model2:IsA("BasePart") then
                                -- It's a single MeshPart, directly attach it
                                model2.CFrame = tool2:WaitForChild("Handle").CFrame * v.offset
                                model2.Anchored = false
                                model2.CanCollide = false
                                
                                -- Weld to handle
                                local weld2 = Instance.new("WeldConstraint")
                                weld2.Part0 = tool2:WaitForChild("Handle")
                                weld2.Part1 = model2
                                weld2.Parent = model2
                            elseif model2:IsA("Model") then
                                -- Set PrimaryPart if not set and weld all parts together
                                local primaryPart2 = model2.PrimaryPart
                                if not primaryPart2 then
                                    for _, child in ipairs(model2:GetChildren()) do
                                        if child:IsA("BasePart") then
                                            primaryPart2 = child
                                            model2.PrimaryPart = primaryPart2
                                            break
                                        end
                                    end
                                end

                                if primaryPart2 then
                                    model2:SetPrimaryPartCFrame(tool2:WaitForChild("Handle").CFrame * v.offset)
                                    -- Weld all parts to PrimaryPart and set properties
                                    for _, part in ipairs(model2:GetDescendants()) do
                                        if part:IsA("BasePart") and part ~= primaryPart2 then
                                            local weld = Instance.new("WeldConstraint")
                                            weld.Part0 = primaryPart2
                                            weld.Part1 = part
                                            weld.Parent = part
                                            part.Anchored = false
                                            part.CanCollide = false
                                        elseif part:IsA("BasePart") and part == primaryPart2 then
                                            part.Anchored = false
                                            part.CanCollide = false
                                        end
                                    end
                                    -- Weld PrimaryPart to tool handle
                                    local mainWeld2 = Instance.new("WeldConstraint")
                                    mainWeld2.Part0 = primaryPart2
                                    mainWeld2.Part1 = tool2:WaitForChild("Handle")
                                    mainWeld2.Parent = primaryPart2
                                else
                                    warn("Model " .. v.name .. " has no PrimaryPart set")
                                end
                            end
                        end
                    end
                end))
            end
        end
    })
    
    local list = {}
    for i,v in diamondvariants do
        table.insert(list, i)
    end
    
    local packlist = {}
    for i,v in texturepacks do
        table.insert(packlist, i)
    end
    
    texturepack = TexturePacks:CreateDropdown({
        Name = 'Texture Pack',
        List = packlist,
        Function = function()
            if TexturePacks.Enabled then
                TexturePacks:Toggle()
                TexturePacks:Toggle()
            end
        end
    })
    
    diamondvariant = TexturePacks:CreateDropdown({
        Name = 'Diamond Variant',
        List = list,
        Function = function()
            if TexturePacks.Enabled then
                TexturePacks:Toggle()
                TexturePacks:Toggle()
            end
        end
    })
end)

run(function()
	local old, overcharge
	
	vape.Categories.Blatant:CreateModule({
		Name = 'InstantVanessa',
		Function = function(callback)
			if callback then
				old = bedwars.TripleShotProjectileController.getChargeTime
				overcharge = bedwars.TripleShotProjectileController.overchargeStartTime
				bedwars.TripleShotProjectileController.getChargeTime = function()
					return 0
				end
				bedwars.TripleShotProjectileController.overchargeStartTime = tick()
			else
				bedwars.TripleShotProjectileController.getChargeTime = old
				bedwars.TripleShotProjectileController.overchargeStartTime = overcharge
			end
		end,
		Tooltip = 'Instantly Charges Your Bow to Full.'
	})
end)

run(function()
	local AutoDavey
	local Switch
	local Break
	local Jump
	
	local old, oldAim
	
	AutoDavey = vape.Categories.Utility:CreateModule({
		Name = 'AutoDavey',
		Function = function(callback)
			if callback then
				oldAim = bedwars.CannonController.startAiming
				bedwars.CannonController.startAiming = function(self, block, ...)
					local call = oldAim(self, block, ...)
	
					if Break.Enabled and block and block.Parent and entitylib.isAlive then
						task.spawn(function()
							if getBlockHits(block, block.Position) > 1 then
								bedwars.breakBlock(block, true, true, nil, Switch.Enabled)
							end
						end)
					end
	
					return call
				end
	
				old = bedwars.CannonHandController.launchSelf
				bedwars.CannonHandController.launchSelf = function(self, block, ...)
					local call = old(self, block, ...)
	
					if Break.Enabled and block and block.Parent and entitylib.isAlive and (block.Position - entitylib.character.RootPart.Position).Magnitude <= 30 then
						task.delay(0, function()
							for i = 1, 2 do
								task.spawn(bedwars.breakBlock, block, true, true, nil, Switch.Enabled)
								task.wait(0.1)
							end
						end)
					end
	
					if Jump.Enabled and entitylib.isAlive then
						entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					end
					return call
				end
			else
				bedwars.CannonHandController.launchSelf = old
				bedwars.CannonController.startAiming = oldAim
			end
		end,
		Tooltip = 'Automatically breaks cannon/jump on launch'
	})
	Jump = AutoDavey:CreateToggle({Name = 'Jump on Lunch'})
	
	Break = AutoDavey:CreateToggle({Name = 'Break on Launch'})
	
	Switch = AutoDavey:CreateToggle({Name = 'Legit Mode'})
end)


run(function()
	local DaveyAim
	local Mode
	local Position
	local Range
	local LaunchCannon
	
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true
	
	local function getLaunchVelocity(delta, velocity, time)
		return (delta + Vector3.new(0, workspace.Gravity * time * time * 0.5, 0)) / time - velocity
	end
	
	local function getCannon()
		local cannons = {}
		local localPosition = entitylib.character.RootPart.Position
		for _, v in store.blocks do
			if v.Name == 'cannon' and (localPosition - v.Position).Magnitude <= Range.Value then
				table.insert(cannons, v)
			end
		end
		if #cannons > 1 then
			table.sort(cannons, function(a, b)
				return (localPosition - a.Position).Magnitude < (localPosition - b.Position).Magnitude
			end)
		end
		return cannons[1] or nil
	end
	
	local function isPathBlocked(origin, velocity, time)
		local previous = origin
	
		for i = 1, 11 do
			local elapsed = time * i / 12
			local point = origin + velocity * elapsed - Vector3.new(0, workspace.Gravity * elapsed * elapsed * 0.5, 0)
			if workspace:Spherecast(previous, 2, point - previous, rayCheck) then
				return true
			end
			previous = point
		end
	
		return false
	end
	
	local function getLaunchTime(origin, delta, velocity, ceiling)
		local low, up = 0.0001, 20
	
		for _ = 1, 50 do
			local first, second = low + (up - low) / 3, up - (up - low) / 3
			if getLaunchVelocity(delta, velocity, first).Magnitude < getLaunchVelocity(delta, velocity, second).Magnitude then
				up = second
			else
				low = first
			end
		end
	
		local middle = (low + up) / 2
		if getLaunchVelocity(delta, velocity, middle).Magnitude > ceiling then return end
		if not isPathBlocked(origin, getLaunchVelocity(delta, Vector3.zero, middle), middle) then return middle end
	
		for i = 1, 20 do
			for _, time in {middle * (1 + i * 0.15), middle * (1 - i * 0.045)} do
				if getLaunchVelocity(delta, velocity, time).Magnitude <= ceiling and not isPathBlocked(origin, getLaunchVelocity(delta, Vector3.zero, time), time) then
					return time
				end
			end
		end
	
		return middle
	end
	
	local function makeVisual(target, blockPosition)
		local part = Instance.new('Part')
		part.Size = Vector3.new(3, 3, 3)
		part.CFrame = CFrame.new(blockPosition)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		local selection = Instance.new('SelectionBox')
		selection.Adornee = part
		selection.LineThickness = 0.04
		selection.Color3 = Color3.new(1, 1, 1)
		selection.SurfaceColor3 = Color3.new(1, 1, 1)
		selection.SurfaceTransparency = 0.75
		selection.Parent = part
		local tagSize = getfontsize('Landing (000 studs)', 14, uipallet.Font, Vector2.new(100000, 100000))
		local billboard = Instance.new('BillboardGui')
		billboard.Name = 'Tag'
		billboard.Size = UDim2.fromOffset(tagSize.X + 8, tagSize.Y + 7)
		billboard.StudsOffsetWorldSpace = (target - blockPosition) + Vector3.new(0, 2, 0)
		billboard.AlwaysOnTop = true
		billboard.Parent = part
		local tag = Instance.new('TextLabel')
		tag.Size = billboard.Size
		tag.BackgroundColor3 = Color3.new()
		tag.BackgroundTransparency = 0.5
		tag.BorderSizePixel = 0
		tag.RichText = true
		tag.FontFace = uipallet.Font
		tag.TextSize = 14
		tag.TextColor3 = Color3.new(1, 1, 1)
		tag.Parent = billboard
		bedwars.QueryUtil:setQueryIgnored(part, true)
		part.Parent = gameCamera
		return part
	end
	
	local function aimCannon(cannon, direction)
		local blockPosition = bedwars.BlockController:getBlockPosition(cannon.Position)
		local aimed
		local timeout = tick() + 1
	
		repeat
			bedwars.Handler:Get('AimCannon'):Fire('SendToServer', {
				cannonBlockPos = blockPosition,
				lookVector = direction
			})
			task.wait(0.15)
			local look = cannon:GetAttribute('LookVector')
			aimed = look and (look - direction).Magnitude < 0.0001
		until aimed or tick() > timeout or not cannon.Parent
	
		return aimed
	end
	
	DaveyAim = vape.Categories.Utility:CreateModule({
		Name = 'DaveyAim',
		Function = function(callback)
			if callback then
				DaveyAim:Toggle()
				if not entitylib.isAlive then return end
	
				local cannon = getCannon()
				if not cannon then
					notif('DaveyAim', 'No cannon in range.', 5, 'warning')
					return
				end
	
				local mouseRay = cloneref(lplr:GetMouse()).UnitRay
				local origin = Position.Value == 'Camera' and gameCamera.CFrame.Position or mouseRay.Origin
				local direction = Position.Value == 'Camera' and gameCamera.CFrame.LookVector or mouseRay.Direction
				rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera, cannon}
				local ray = workspace:Raycast(origin, direction * 10000, rayCheck)
				if not ray then
					notif('DaveyAim', 'No position found.', 5, 'warning')
					return
				end
	
				local localPosition = entitylib.character.RootPart.Position
				local target = ray.Position + Vector3.new(0, entitylib.character.HipHeight, 0)
				local velocity = entitylib.character.RootPart.AssemblyLinearVelocity
				if (target - localPosition).Magnitude > 300 then
					notif('DaveyAim', `Too far away ({math.floor((target - localPosition).Magnitude)} studs away, 300 max).`, 5, 'warning')
					return
				end
	
				local time = getLaunchTime(localPosition, target - localPosition, velocity, math.sqrt(320 * workspace.Gravity))
				if not time then
					notif('DaveyAim', `Out of cannon range ({math.floor((target - localPosition).Magnitude)} studs away, 300 max).`, 5, 'warning')
					return
				end
	
				local launchDirection = getLaunchVelocity(target - localPosition, velocity, time).Unit
				local blockPosition = bedwars.BlockController:getBlockPosition(cannon.Position)
	
				if Mode.Value == 'Legit' then
					cannon.AimPrompt:InputHoldBegin()
					task.wait(cannon.AimPrompt.HoldDuration)
	
					local timeout = tick() + 0.3
					repeat
						gameCamera.CFrame = gameCamera.CFrame:Lerp(CFrame.lookAt(gameCamera.CFrame.Position, gameCamera.CFrame.Position + launchDirection), 22 * runService.PostSimulation:Wait())
						bedwars.Handler:Get('AimCannon'):Fire('SendToServer', {
							cannonBlockPos = blockPosition,
							lookVector = gameCamera.CFrame.LookVector
						})
					until tick() > timeout
				end
	
				if not aimCannon(cannon, launchDirection) then
					notif('DaveyAim', 'Cannon refused the aim.', 5, 'warning')
					if visual then
						visual:Destroy()
					end
					return
				end
	
				if Mode.Value == 'Legit' then
					cannon.StopAimingPrompt:InputHoldBegin()
				end
				task.wait((cannon.StopAimingPrompt.HoldDuration + (0.2 + store.ping.total)) + runService.PostSimulation:Wait())
	
				if LaunchCannon.Enabled then
					if Mode.Value == 'Legit' then
						cannon.LaunchSelfPrompt:InputHoldBegin()
						task.wait(cannon.LaunchSelfPrompt.HoldDuration + runService.PostSimulation:Wait())
					else
						bedwars.CannonHandController:launchSelf(cannon)
					end
				else
					local launched, aimed = false, true
					local connection = cannon.LaunchSelfPrompt.Triggered:Connect(function(plr)
						if plr == lplr then
							launched = true
						end
					end)
					local timeout = tick() + 30
	
					repeat
						runService.PostSimulation:Wait()
						local look = cannon.Parent and cannon:GetAttribute('LookVector')
						aimed = look and (look - launchDirection).Magnitude < 0.0001
					until launched or not aimed or tick() > timeout or not entitylib.isAlive
	
					connection:Disconnect()
					if not launched then
						if not aimed then
							notif('DaveyAim', 'Cannon was re-aimed before you launched.', 5, 'warning')
						end
						if visual then
							visual:Destroy()
						end
						return
					end
				end
	
				local landing = tick() + time
				local root
				repeat
					runService.PreSimulation:Wait()
					root = entitylib.isAlive and entitylib.character.RootPart
					if root then
						local remaining = landing - tick()
						if remaining > 0.1 then
							root.AssemblyLinearVelocity = getLaunchVelocity(target - root.Position, Vector3.zero, remaining)
						end
						if visual then
							visual.Tag.TextLabel.Text = `Landing ({math.floor((target - root.Position).Magnitude)} studs)`
						end
					end
				until not root or tick() > landing
	
				if visual then
					visual:Destroy()
				end
			end
		end,
		Tooltip = 'Aims a nearby cannon at your cursor and launches you onto it'
	})
	Mode = DaveyAim:CreateDropdown({
		Name = 'Aim Mode',
		List = {'Blatant', 'Legit'},
		Default = 'Blatant'
	})
	Position = DaveyAim:CreateDropdown({
		Name = 'Position Mode',
		List = {'Mouse', 'Camera'},
		Default = 'Mouse'
	})
	Range = DaveyAim:CreateSlider({
		Name = 'Search Range',
		Min = 1,
		Max = 18,
		Default = 10,
		Suffix = function(val)
			return val <= 1 and 'stud' or 'studs'
		end
	})
	LaunchCannon = DaveyAim:CreateToggle({
		Name = 'Launch Cannon',
		Default = true,
		Tooltip = 'Launches you itself, turn this off to aim only and still land on target when you launch yourself'
	})
end)

run(function()
	local AntiLasso
	local Chance
	local Check
	
	local function Added(ent)
		AntiLasso:Clean(ent.ChildAdded:Connect(function(v)
			if v:IsA('Accessory') and v:FindFirstChild('Rope') and Random.new(os.clock()):NextNumber(1, 100) < Chance.Value and (not Check.Enabled or entitylib.EntityPosition({
				Range = 50,
				Part = 'RootPart',
				Players = true
			})) then
				ent.PrimaryPart.Anchored = true
				v.Destroying:Once(function()
					task.wait(0.5)
					ent.PrimaryPart.Anchored = false
				end)
			end
		end))
	end
	
	AntiLasso = vape.Categories.Utility:CreateModule({
		Name = 'AntiLasso',
		Function = function(callback)
			if callback then
				AntiLasso:Clean(entitylib.Events.LocalAdded:Connect(function(ent)
					task.delay(1, function()
						Added(ent.Character)
					end)
				end))
				if entitylib.isAlive then
					Added(lplr.Character)
				end
			end
		end,
		Tooltip = 'Prevents you from getting pulled by lasso projectile.'
	})
	Chance = AntiLasso:CreateSlider({
		Name = 'Chance',
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
	Check = AntiLasso:CreateToggle({Name = 'Only when targeting'})
end)

run(function()
	local SetSettings
	local old = bedwars.SettingsController.settings or {}
	local options = {}
	
	SetSettings = vape.Categories.Utility:CreateModule({
		Name = 'SetSettings',
		Function = function(callback)
			if callback then
				for i in old do
					local module = options[i]
					if module then
						bedwars.SettingsController:setSetting(i, module.Value)
					end
				end
			end
		end,
		Tooltip = 'Adds bedwars settings options to Exhibition (also carries the settings with your exhibition config).'
	})
	for i, v in old do
		if bedwars.SettingsMeta[i] and bedwars.SettingsMeta[i].tab == 'Mobile' then
			continue
		end
		local create = typeof(v) == 'boolean' and 'Toggle' or typeof(v) == 'number' and 'Slider' or nil
		if create and bedwars.SettingsMeta[i] then
			options[i] = SetSettings["Create".. create](SetSettings, {
				Name = bedwars.SettingsMeta[i].name,
				Default = v,
				Min = 1,
				Max = 360,
				Decimal = 5,
				Function = function(val)
					if SetSettings.Enabled then
						bedwars.SettingsController:setSetting(i, val)
					end
				end
			})
		elseif shared.VapeDeveloper then
			notif('Vape', 'Unknown bedwars setting detected ('.. i.. ')', 20, 'alert')
		end
	end
end)

run(function()
	local SkinChanger
	local Options = {}
	local skins, families, groups, order = {}, {}, {}, {}
	local added = setmetatable({}, {__mode = 'k'})
	local watching
	local tiers = {leather = true, chainmail = true, wood = true, stone = true, gold = true, iron = true, diamond = true, emerald = true}
	
	local function prettify(text)
		return (text:gsub('_', ' '):gsub('%a+', function(word)
			return `{word:sub(1, 1):upper()}{word:sub(2)}` 
		end))
	end
	
	local function getLabel(itemType, skin)
		local label = `_{skin}_` 
		for word in itemType:gmatch('[^_]+') do
			label = label:gsub(`_{word}_`, '_')
		end
		label = label:gsub('^_+', ''):gsub('_+$', '')
		return label ~= '' and prettify(label) or prettify(skin)
	end
	
	local function getFamily(itemType)
		local family = itemType:gsub('_%d+$', '')
		local tier, base = family:match('^([^_]+)_(.+)$')
		return tier and tiers[tier] and base or family
	end
	
	local function getName(family)
		local members = groups[family]
		return prettify(#members > 1 and family or members[1])
	end
	
	local function getSwordMatchScore(family)
		local lowerFamily = family:lower()
		local lowerSword = 'sword'
		if lowerFamily == lowerSword then
			return 100
		elseif lowerFamily:find(lowerSword) then
			return 50 + (100 - #lowerFamily)
		else
			return 0
		end
	end
	
	for _, skin in bedwars.ItemSkinType do
		local meta = bedwars.getItemSkinMeta(skin)
		local item = meta and meta.itemType and bedwars.ItemMeta[meta.itemType]
		if item and not item.block then
			skins[meta.itemType] = skins[meta.itemType] or {}
			skins[meta.itemType][getLabel(meta.itemType, skin)] = skin
		end
	end
	
	for itemType in skins do
		local family = getFamily(itemType)
		if not groups[family] then
			groups[family] = {}
			table.insert(order, family)
		end
		families[itemType] = family
		table.insert(groups[family], itemType)
	end
	
	table.sort(order, function(a, b)
		local aScore = getSwordMatchScore(a)
		local bScore = getSwordMatchScore(b)
		if aScore ~= bScore then
			return aScore > bScore
		else
			return getName(a) < getName(b)
		end
	end)
	
	local function getSkin(itemType)
		local family = SkinChanger.Enabled and families[itemType]
		local option = family and Options[family]
		return option and skins[itemType][option.Value] or nil
	end
	
	local function applyModel(accessory)
		local handle = accessory:FindFirstChild('Handle')
		local template = replicatedStorage.Items:FindFirstChild(getSkin(accessory.Name) or '')
		if not handle or not template or added[accessory] then return end
	
		local grip = handle:FindFirstChild('RightGripAttachment')
		local templategrip = template.Handle:FindFirstChild('RightGripAttachment')
		local record = {
			Parts = {},
			Size = handle.Size,
			Grip = grip and grip.CFrame or nil
		}
		added[accessory] = record
	
		handle:ApplyMesh(template.Handle)
		handle.Size = template.Handle.Size
		if grip and templategrip then
			grip.CFrame = templategrip.CFrame
		end
	
		for _, v in template.Handle:GetChildren() do
			if v:IsA('BasePart') then
				local part = v:Clone()
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Massless = true
				part.CFrame = handle.CFrame * (template.Handle.CFrame:Inverse() * v.CFrame)
				part.Parent = handle
	
				local weld = Instance.new('WeldConstraint')
				weld.Part0 = handle
				weld.Part1 = part
				weld.Parent = part
				table.insert(record.Parts, part)
			end
		end
	end
	
	local function restoreModel(accessory)
		local handle = accessory:FindFirstChild('Handle')
		local template = replicatedStorage.Items:FindFirstChild(accessory.Name)
		local record = added[accessory]
		if not record then return end
	
		for _, v in record.Parts do
			v:Destroy()
		end
		added[accessory] = nil
	
		if handle then
			if template then
				handle:ApplyMesh(template.Handle)
			end
			handle.Size = record.Size
	
			local grip = handle:FindFirstChild('RightGripAttachment')
			if grip and record.Grip then
				grip.CFrame = record.Grip
			end
		end
	end
	
	local function applySkins()
		local inventory = store.inventory.inventory
		for _, item in inventory.items do
			item.itemSkin = getSkin(item.itemType)
		end
		if inventory.hand then
			inventory.hand.itemSkin = getSkin(inventory.hand.itemType)
		end
		bedwars.InventoryViewmodelController:handleStore(bedwars.Store:getState())
	
		if lplr.Character then
			for _, v in lplr.Character:GetChildren() do
				if v:IsA('Accessory') then
					restoreModel(v)
					applyModel(v)
				end
			end
		end
	end
	
	local function watchCharacter(char)
		if watching then
			watching:Disconnect()
		end
	
		watching = char.ChildAdded:Connect(function(v)
			if v:IsA('Accessory') and v:WaitForChild('Handle', 3) and SkinChanger.Enabled then
				applyModel(v)
			end
		end)
	end
	
	SkinChanger = vape.Categories.Render:CreateModule({
		Name = 'SkinChanger',
		Function = function(callback)
			if callback then
				SkinChanger:Clean(vapeEvents.InventoryChanged.Event:Connect(applySkins))
				SkinChanger:Clean(vapeEvents.InventoryAmountChanged.Event:Connect(applySkins))
				SkinChanger:Clean(lplr.CharacterAdded:Connect(function(char)
					watchCharacter(char)
					task.spawn(function()
						for _ = 1, 10 do
							task.wait(0.4)
							if not SkinChanger.Enabled then return end
							applySkins()
						end
					end)
				end))
	
				if lplr.Character then
					watchCharacter(lplr.Character)
				end
			elseif watching then
				watching:Disconnect()
				watching = nil
			end
			applySkins()
		end,
		Tooltip = 'Reskins the items of your choosing along with their sounds, only you can see the skin.'
	})
	for _, family in order do
		local list, seen = {}, {}
		for _, itemType in groups[family] do
			for label in skins[itemType] do
				if not seen[label] then
					seen[label] = true
					table.insert(list, label)
				end
			end
		end
		table.sort(list)
		table.insert(list, 1, 'None')
	
		Options[family] = SkinChanger:CreateDropdown({
			Name = getName(family),
			List = list,
			Function = function()
				if SkinChanger.Enabled then
					applySkins()
				end
			end
		})
	end
end)


run(function()
	local ItemESP
	local Distance
	local Transparency
	local Scale
	local ShowName
	local WhitelistOnly
	local Whitelist = {}
	
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local Reference, Strings, Sizes = {}, {}, {}
	local function getItemESPText(ent, distance)
		local name = bedwars.ItemMeta[ent.Name] and bedwars.ItemMeta[ent.Name].displayName or ent.Name
		local amountValue = ent:GetAttribute('Amount') or 1
		local amountText = amountValue >= 2 and ' x' .. tostring(amountValue) or ''
		local text
		if ShowName and ShowName.Enabled then
			text = name .. amountText
		else
			text = amountText ~= '' and amountText:sub(2) or ''
		end
		if Distance and Distance.Enabled then
			return ('<font color="rgb(85, 255, 85)">[</font><font color="rgb(255, 255, 255)">%s</font><font color="rgb(85, 255, 85)">]</font> %s'):format(distance or '', text)
		end
		return text
	end
	local function getClusterText(cluster, distance)
		local text = ('%d different items'):format(cluster.distinctCount)
		if cluster.totalAmount > cluster.distinctCount then
			text = text .. (' (%d total)'):format(cluster.totalAmount)
		end
		if Distance and Distance.Enabled then
			return ('<font color="rgb(85, 255, 85)">[</font><font color="rgb(255, 255, 255)">%s</font><font color="rgb(85, 255, 85)">]</font> %s'):format(distance or '', text)
		end
		return text
	end
	local function getItemESPTextColor(ent)
		local name = bedwars.ItemMeta[ent.Name] and bedwars.ItemMeta[ent.Name].displayName or ent.Name
		local lowerName = name:lower()
		if lowerName:match('^emerald') then
			return Color3.fromRGB(85, 255, 85)
		elseif lowerName:match('^diamond') then
			return Color3.fromRGB(153, 204, 255)
		elseif lowerName:match('^iron') then
			return Color3.new(1, 1, 1)
		end
		return Color3.new(1, 1, 1)
	end
	local function Added(ent)
		local Name = bedwars.ItemMeta[ent.Name] and bedwars.ItemMeta[ent.Name].displayName or ent.Name
		if WhitelistOnly.Enabled and not table.find(Whitelist.ListEnabled, Name:lower()) then
			return
		end

		local frame = Instance.new('Frame')
		frame.Name = ent.Name
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.BackgroundColor3 = Color3.new(0, 0, 0)
		frame.BackgroundTransparency = Transparency.Value
		frame.BorderSizePixel = 0
		frame.Visible = false
		frame.Parent = Folder

		local layout = Instance.new('UIListLayout')
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		layout.Parent = frame

		local icon = Instance.new('ImageLabel')
		icon.Name = 'Icon'
		icon.Size = UDim2.fromOffset(18, 18)
		icon.BackgroundTransparency = 1
		icon.Image = bedwars.getIcon({itemType = ent.Name}, true)
		icon.Parent = frame

		local label = Instance.new('TextLabel')
		label.Name = 'Label'
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.TextSize = 14 * (Scale and Scale.Value or 1)
		label.Font = Enum.Font.Arial
		label.TextColor3 = getItemESPTextColor(ent)
		label.RichText = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = getItemESPText(ent, '')
		local labelSize = Vector2.new(0, 0)
		local success, result = pcall(function()
			local cleanText = removeTags and removeTags(label.Text) or label.Text
			labelSize = getfontbounds and getfontbounds(cleanText, label.TextSize, label.FontFace, Vector2.new(100000, 100000)) or Vector2.new(50, 20)
		end)
		if not success or labelSize == Vector2.new(0, 0) then
			labelSize = Vector2.new(50, 20)
		end
		label.Size = UDim2.fromOffset(labelSize.X + 12, labelSize.Y + 6)
		label.Parent = frame

		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = frame

		frame.Size = UDim2.fromOffset(18 + 4 + labelSize.X + 24, labelSize.Y + 16)
		Reference[ent] = frame
	end
	local function Updated(ent)
		if Reference[ent] then
			local frame = Reference[ent]
			local label = frame:FindFirstChild('Label')
			if label then
				local scaleValue = Scale and Scale.Value or 1
				label.TextSize = 14 * scaleValue
				label.TextColor3 = getItemESPTextColor(ent)
				label.Text = getItemESPText(ent, '')
				local labelSize = Vector2.new(0, 0)
				local success, result = pcall(function()
					local cleanText = removeTags and removeTags(label.Text) or label.Text
					labelSize = getfontbounds and getfontbounds(cleanText, label.TextSize, label.FontFace, Vector2.new(100000, 100000)) or Vector2.new(50, 20)
				end)
				if not success or labelSize == Vector2.new(0, 0) then
					labelSize = Vector2.new(50, 20)
				end
				label.Size = UDim2.fromOffset(labelSize.X + 12, labelSize.Y + 6)
				frame.Size = UDim2.fromOffset(18 + 4 + labelSize.X + 24, labelSize.Y + 16)
			end
			frame.BackgroundTransparency = Transparency and Transparency.Value or 0.5
		end
	end

	local function Removing(ent)
		if Reference[ent] then
			Reference[ent]:Destroy()
			Reference[ent] = nil
			Strings[ent] = nil
			Sizes[ent] = nil
		end
	end

	ItemESP = vape.Categories.Render:CreateModule({
		Name = 'ItemESP',
		Function = function(call)
			if call then
				ItemESP:Clean(collectionService:GetInstanceAddedSignal('ItemDrop'):Connect(Added))
				ItemESP:Clean(collectionService:GetInstanceRemovedSignal('ItemDrop'):Connect(Removing))
				ItemESP:Clean(runService.PreRender:Connect(function()
					local ents = {}
					for ent in Reference do
						table.insert(ents, ent)
					end
					local assigned = {}
					local clusters = {}
					for _, ent in ipairs(ents) do
						if not assigned[ent] then
							assigned[ent] = true
							local queue = {ent}
							local cluster = {ents = {}, types = {}, totalAmount = 0}
							while #queue > 0 do
								local current = table.remove(queue)
								table.insert(cluster.ents, current)
								local amount = current:GetAttribute('Amount') or 1
								cluster.totalAmount = cluster.totalAmount + amount
								cluster.types[current.Name] = true
								for _, other in ipairs(ents) do
									if not assigned[other] and (other.Position - current.Position).Magnitude <= 30 then
										assigned[other] = true
										table.insert(queue, other)
									end
								end
							end
							for _ in cluster.types do
								cluster.distinctCount = (cluster.distinctCount or 0) + 1
							end
							local centroid = Vector3.new()
							for _, item in ipairs(cluster.ents) do
								centroid = centroid + item.Position
							end
							cluster.centroid = centroid / #cluster.ents
							table.insert(clusters, cluster)
						end
					end

					for _, cluster in ipairs(clusters) do
						local isGroup = cluster.distinctCount >= 5
						local rep = cluster.ents[1]
						local frame = Reference[rep]
						local anchorPos = cluster.centroid + Vector3.new(0, 2, 0)
						if isGroup and frame then
							local headPos, headVis = gameCamera:WorldToViewportPoint(anchorPos)
							frame.Visible = headVis and anchorPos.Y > -200
							if frame.Visible then
								local label = frame:FindFirstChild('Label')
								if label then
									local mag = entitylib.isAlive and math.floor((entitylib.character.RootPart.Position - anchorPos).Magnitude) or 0
									label.Text = getClusterText(cluster, mag)
									local size = Vector2.new(0, 0)
									local success, result = pcall(function()
										local cleanText = removeTags and removeTags(label.Text) or label.Text
										size = getfontbounds and getfontbounds(cleanText, label.TextSize, label.FontFace, Vector2.new(100000, 100000)) or Vector2.new(50, 20)
									end)
									if not success or size == Vector2.new(0, 0) then
										size = Vector2.new(50, 20)
									end
									label.Size = UDim2.fromOffset(size.X + 12, size.Y + 6)
									frame.Size = UDim2.fromOffset(18 + 4 + size.X + 24, size.Y + 16)
								end
								frame.Position = UDim2.fromOffset(headPos.X, headPos.Y)
							end
							for _, ent in ipairs(cluster.ents) do
								if ent ~= rep and Reference[ent] then
									Reference[ent].Visible = false
								end
							end
						else
							for _, item in ipairs(cluster.ents) do
								local frame = Reference[item]
								if not frame then
									continue
								end
								local itemPos = item.Position + Vector3.new(0, 2, 0)
								local headPos, headVis = gameCamera:WorldToViewportPoint(itemPos)
								frame.Visible = headVis
								if not headVis then
									continue
								end
								if itemPos.Y > -200 then
									local label = frame:FindFirstChild('Label')
									if Distance and Distance.Enabled then
										local mag = entitylib.isAlive and math.floor((entitylib.character.RootPart.Position - itemPos).Magnitude) or 0
										if Sizes[item] ~= mag then
											if label then
												label.Text = getItemESPText(item, mag)
												local size = Vector2.new(0, 0)
												local success, result = pcall(function()
													local cleanText = removeTags and removeTags(label.Text) or label.Text
													size = getfontbounds and getfontbounds(cleanText, label.TextSize, label.FontFace, Vector2.new(100000, 100000)) or Vector2.new(50, 20)
												end)
												if not success or size == Vector2.new(0, 0) then
													size = Vector2.new(50, 20)
												end
												label.Size = UDim2.fromOffset(size.X + 8, size.Y + 4)
												frame.Size = UDim2.fromOffset(18 + 4 + size.X + 20, size.Y + 12)
												Sizes[item] = mag
											end
										end
									else
										if label then
											label.Text = getItemESPText(item, '')
											local size = Vector2.new(0, 0)
											local success, result = pcall(function()
												local cleanText = removeTags and removeTags(label.Text) or label.Text
												size = getfontbounds and getfontbounds(cleanText, label.TextSize, label.FontFace, Vector2.new(100000, 100000)) or Vector2.new(50, 20)
											end)
											if not success or size == Vector2.new(0, 0) then
												size = Vector2.new(50, 20)
											end
											label.Size = UDim2.fromOffset(size.X + 12, size.Y + 6)
											frame.Size = UDim2.fromOffset(18 + 4 + size.X + 24, size.Y + 16)
										end
									end
									frame.Position = UDim2.fromOffset(headPos.X, headPos.Y)
								else
									frame.Visible = false
								end
							end
						end
					end
				end))

				for _, v in collectionService:GetTagged('ItemDrop') do
					Added(v)
				end
			else
				for i in Reference do
					Removing(i)
				end
			end
		end,
		Tooltip = 'Renders tags dropped items'
	})
	Distance = ItemESP:CreateToggle({
		Name = 'Distance',
		Function = function(callback)
			if ItemESP.Enabled then
				for ent in Reference do
					Updated(ent)
				end
			end
		end,
		Tooltip = 'Shows the distance of the item'
	})
	Transparency = ItemESP:CreateSlider({
		Name = 'Transparency',
		Min = 0,
		Max = 1,
		Decimal = 100,
		Function = function()
			if ItemESP.Enabled then
				for ent in Reference do
					Updated(ent)
				end
			end
		end,
		Default = 0.5
	})
	Scale = ItemESP:CreateSlider({
		Name = 'Scale',
		Default = 1,
		Min = 0.1,
		Max = 1.5,
		Decimal = 10,
		Function = function()
			if ItemESP.Enabled then
				for ent in Reference do
					Updated(ent)
				end
			end
		end
	})
	ShowName = ItemESP:CreateToggle({
		Name = 'Show Name',
		Default = true,
		Function = function()
			if ItemESP.Enabled then
				for ent in Reference do
					Updated(ent)
				end
			end
		end,
		Tooltip = 'Toggle item name display'
	})
	WhitelistOnly = ItemESP:CreateToggle({
		Name = 'Whitelist Only',
		Function = function(callback)
			if Whitelist.Object then
				Whitelist.Object.Visible = callback
			end
			if ItemESP.Enabled then
				ItemESP:Toggle()
				ItemESP:Toggle()
			end
		end,
		Tooltip = 'Only renders whitelisted items'
	})
	Whitelist = ItemESP:CreateTextList({
		Name = 'Allowed items',
		Function = function()
			if ItemESP.Enabled then
				ItemESP:Toggle()
				ItemESP:Toggle()
			end
		end,
		Darker = true,
		Visible = false
	})
end)


run(function()
	local BedPatcher
	local PlaceRange
	local Whitelist
	local Mode
	local Switch
	local Limit
	
	local function getBedNear()
		local localPosition = entitylib.isAlive and entitylib.character.RootPart.Position or Vector3.zero
		for _, v in collectionService:GetTagged('bed') do
			if (localPosition - v.Position).Magnitude < 14 and v:GetAttribute('Team' .. (lplr:GetAttribute('Team') or -1) .. 'NoBreak') then
				return v
			end
		end
		return nil
	end
	
	local function getBlock()
		if Limit.Enabled and store.hand.toolType == 'block' and table.find(Whitelist.ListEnabled, store.hand.tool.Name:find('wool') and 'wool' or store.hand.tool.Name) then
			return {store.hand.tool.Name}
		end
		local blocks = {}
		for _, item in store.inventory.inventory.items do
			local block = bedwars.ItemMeta[item.itemType].block
			if block and table.find(Whitelist.ListEnabled, item.itemType:find('wool') and 'wool' or item.itemType) then
				table.insert(blocks, {item.itemType, block.health, item.tool})
			end
		end
		if #blocks > 1 then
			table.sort(blocks, function(a, b)
				return a[2] > b[2]
			end)
		end
		return blocks[1] or {}
	end
	
	local function getPyramid(size, grid)
		local positions = {}
		for h = size, 0, -1 do
			for w = h, 0, -1 do
				table.insert(positions, Vector3.new(w, (size - h), ((h + 1) - w)) * grid)
				table.insert(positions, Vector3.new(w * -1, (size - h), ((h + 1) - w)) * grid)
				table.insert(positions, Vector3.new(w, (size - h), (h - w) * -1) * grid)
				table.insert(positions, Vector3.new(w * -1, (size - h), (h - w) * -1) * grid)
			end
		end
		return positions
	end
	
	BedPatcher = vape.Categories.Blatant:CreateModule({
		Name = 'PatchAura',
		Function = function(callback)
			if callback then
				repeat
					local bed = getBedNear()
					if bed then
						for i = 0, 6 do
							local y = Vector3.yAxis * (3 * i)
							if getPlacedBlock(bed.Position + y) or getPlacedBlock(((bed.CFrame + y) * CFrame.new(0, 0, 3)).Position) then
								for _, pos in getPyramid(i, 3) do
									local itemType, _, tool = unpack(getBlock())
									if not itemType then
										break
									end
									pos = (bed.CFrame * CFrame.new(pos)).Position
									if getPlacedBlock(pos) or (entitylib.character.RootPart.Position - pos).Magnitude > PlaceRange.Value then
										continue
									end
									if Switch.Enabled and getHotbar(tool) and hotbarSwitch(getHotbar(tool)) then
										task.wait()
									end
									task.spawn(bedwars.placeBlock, pos, itemType, false)
									task.wait(0.1)
								end
							end
						end
					else
						if Mode.Value == 'On Key' then
							notif('BedPatcher', 'Unable to locate bed', 5)
							BedPatcher:Toggle()
						end
					end
					task.wait(0.5)
					if Mode.Value == 'On Key' then
						BedPatcher:Toggle()
						break
					end
				until not BedPatcher.Enabled
			end
		end,
		Tooltip = 'Automatically fixes holes in the bed defense.'
	})
	Mode = BedPatcher:CreateDropdown({
		Name = 'Mode',
		List = {'Toggle', 'On Key'},
		Default = 'Toggle'
	})
	Whitelist = BedPatcher:CreateTextList({
		Name = 'Whitelist',
		Default = {'wool', 'obsidian'}
	})
	PlaceRange = BedPatcher:CreateSlider({
		Name = 'Place Range',
		Min = 1,
		Max = 60,
		Default = 15
	})
	Wool = BedPatcher:CreateToggle({Name = 'Wool only', Tooltip = 'Only uses wools to patch.'})
	Switch = BedPatcher:CreateToggle({Name = 'Auto Switch'})
	Limit = BedPatcher:CreateToggle({Name = 'Limit to item'})
end)

run(function()
	local PickupRange
	local Range
	local Network
	local Lower
	local Picked = {}
	
	PickupRange = vape.Categories.Utility:CreateModule({
		Name = 'PickupRange',
		Function = function(callback)
			if callback then
				local items = collection('ItemDrop', PickupRange)
				repeat
					if entitylib.isAlive then
						local localPosition = entitylib.character.RootPart.Position
						for _, v in items do
							if tick() - (v:GetAttribute('ClientDropTime') or 0) < 2 then continue end
							if (localPosition - v.Position).Magnitude > Range.Value then continue end
							if Lower.Enabled and (localPosition.Y - v.Position.Y) < (entitylib.character.HipHeight - 1) then continue end
							if isnetworkowner(v) and Network.Enabled and entitylib.character.Humanoid.Health > 0 then
								v.CFrame = CFrame.new(localPosition - Vector3.new(0, 3, 0))
							end
						end
					end
								task.wait(0.1)
			until not PickupRange.Enabled
			end
		end,
		Tooltip = 'Picks up items from a farther distance'
	})
	Range = PickupRange:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 10,
		Default = 10,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	Network = PickupRange:CreateToggle({
		Name = 'Network TP',
		Default = true
	})
	Lower = PickupRange:CreateToggle({Name = 'Feet Check'})
end)

run(function()
	local SkinChanger
	local Options = {}
	local skins, families, groups, order = {}, {}, {}, {}
	local added = setmetatable({}, {__mode = 'k'})
	local watching
	local tiers = {leather = true, chainmail = true, wood = true, stone = true, gold = true, iron = true, diamond = true, emerald = true}
	
	local function prettify(text)
		return (text:gsub('_', ' '):gsub('%a+', function(word)
			return `{word:sub(1, 1):upper()}{word:sub(2)}`
		end))
	end
	
	local function getLabel(itemType, skin)
		local label = `_{skin}_`
		for word in itemType:gmatch('[^_]+') do
			label = label:gsub(`_{word}_`, '_')
		end
		label = label:gsub('^_+', ''):gsub('_+$', '')
		return label ~= '' and prettify(label) or prettify(skin)
	end
	
	local function getFamily(itemType)
		local family = itemType:gsub('_%d+$', '')
		local tier, base = family:match('^([^_]+)_(.+)$')
		return tier and tiers[tier] and base or family
	end
	
	local function getName(family)
		local members = groups[family]
		return prettify(#members > 1 and family or members[1])
	end
	
	for _, skin in bedwars.ItemSkinType do
		local meta = bedwars.getItemSkinMeta(skin)
		local item = meta and meta.itemType and bedwars.ItemMeta[meta.itemType]
		if item and not item.block then
			skins[meta.itemType] = skins[meta.itemType] or {}
			skins[meta.itemType][getLabel(meta.itemType, skin)] = skin
		end
	end
	
	for itemType in skins do
		local family = getFamily(itemType)
		if not groups[family] then
			groups[family] = {}
			table.insert(order, family)
		end
		families[itemType] = family
		table.insert(groups[family], itemType)
	end
	
	table.sort(order, function(a, b)
		return getName(a) < getName(b)
	end)
	
	local function getSkin(itemType)
		local family = SkinChanger.Enabled and families[itemType]
		local option = family and Options[family]
		return option and skins[itemType][option.Value] or nil
	end
	
	local function applyModel(accessory)
		local handle = accessory:FindFirstChild('Handle')
		local template = replicatedStorage.Items:FindFirstChild(getSkin(accessory.Name) or '')
		if not handle or not template or added[accessory] then return end
	
		local grip = handle:FindFirstChild('RightGripAttachment')
		local templategrip = template.Handle:FindFirstChild('RightGripAttachment')
		local record = {
			Parts = {},
			Size = handle.Size,
			Grip = grip and grip.CFrame or nil
		}
		added[accessory] = record
	
		handle:ApplyMesh(template.Handle)
		handle.Size = template.Handle.Size
		if grip and templategrip then
			grip.CFrame = templategrip.CFrame
		end
	
		for _, v in template.Handle:GetChildren() do
			if v:IsA('BasePart') then
				local part = v:Clone()
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Massless = true
				part.CFrame = handle.CFrame * (template.Handle.CFrame:Inverse() * v.CFrame)
				part.Parent = handle
	
				local weld = Instance.new('WeldConstraint')
				weld.Part0 = handle
				weld.Part1 = part
				weld.Parent = part
				table.insert(record.Parts, part)
			end
		end
	end
	
	local function restoreModel(accessory)
		local handle = accessory:FindFirstChild('Handle')
		local template = replicatedStorage.Items:FindFirstChild(accessory.Name)
		local record = added[accessory]
		if not record then return end
	
		for _, v in record.Parts do
			v:Destroy()
		end
		added[accessory] = nil
	
		if handle then
			if template then
				handle:ApplyMesh(template.Handle)
			end
			handle.Size = record.Size
	
			local grip = handle:FindFirstChild('RightGripAttachment')
			if grip and record.Grip then
				grip.CFrame = record.Grip
			end
		end
	end
	
	local function applySkins()
		local inventory = store.inventory.inventory
		for _, item in inventory.items do
			item.itemSkin = getSkin(item.itemType)
		end
		if inventory.hand then
			inventory.hand.itemSkin = getSkin(inventory.hand.itemType)
		end
		bedwars.InventoryViewmodelController:handleStore(bedwars.Store:getState())
	
		if lplr.Character then
			for _, v in lplr.Character:GetChildren() do
				if v:IsA('Accessory') then
					restoreModel(v)
					applyModel(v)
				end
			end
		end
	end
	
	local function watchCharacter(char)
		if watching then
			watching:Disconnect()
		end
	
		watching = char.ChildAdded:Connect(function(v)
			if v:IsA('Accessory') and v:WaitForChild('Handle', 3) and SkinChanger.Enabled then
				applyModel(v)
			end
		end)
	end
	
	SkinChanger = vape.Categories.Render:CreateModule({
		Name = 'SkinChanger',
		Function = function(callback)
			if callback then
				SkinChanger:Clean(vapeEvents.InventoryChanged.Event:Connect(applySkins))
				SkinChanger:Clean(vapeEvents.InventoryAmountChanged.Event:Connect(applySkins))
				SkinChanger:Clean(lplr.CharacterAdded:Connect(function(char)
					watchCharacter(char)
					task.spawn(function()
						for _ = 1, 10 do
							task.wait(0.4)
							if not SkinChanger.Enabled then return end
							applySkins()
						end
					end)
				end))
	
				if lplr.Character then
					watchCharacter(lplr.Character)
				end
			elseif watching then
				watching:Disconnect()
				watching = nil
			end
			applySkins()
		end,
		Tooltip = 'Reskins the items you hold with their sounds, only you can see it'
	})
	for _, family in order do
		local list, seen = {}, {}
		for _, itemType in groups[family] do
			for label in skins[itemType] do
				if not seen[label] then
					seen[label] = true
					table.insert(list, label)
				end
			end
		end
		table.sort(list)
		table.insert(list, 1, 'None')
	
		Options[family] = SkinChanger:CreateDropdown({
			Name = getName(family),
			List = list,
			Function = function()
				if SkinChanger.Enabled then
					applySkins()
				end
			end
		})
	end
end)

local itemModule
local scaleSlider
local itemList

-- Track original sizes to handle reequips
local originalSizes = {}

local function applyItemScale()
	local viewmodel = game.Workspace.Camera.Viewmodel
	if not viewmodel then return end

	local scale = scaleSlider.Value
	local selectedItems = itemList.List or {}

	for _, accessory in pairs(viewmodel:GetChildren()) do
		if accessory:IsA('Accessory') then
			local itemName = accessory.Name:lower()
			local isSelected = false
			
			for _, selectedItem in pairs(selectedItems) do
				if selectedItem:lower() == itemName then
					isSelected = true
					break
				end
			end

			local handle = accessory:FindFirstChild('Handle')
			if handle and handle:IsA('BasePart') then
				-- Store original size if not already stored
				if not originalSizes[itemName] then
					originalSizes[itemName] = handle.Size
				end

				if isSelected then
					-- Always apply scale to selected items (handles reequips)
					local originalSize = originalSizes[itemName]
					handle.Size = Vector3.new(
						originalSize.X * scale,
						originalSize.Y * scale,
						originalSize.Z * scale
					)
				else
					-- Reset to original size for non-selected items
					if originalSizes[itemName] then
						handle.Size = originalSizes[itemName]
					end
				end
			end
		end
	end
end

itemModule = vape.Categories.Render:CreateModule({
	Name = 'ItemScaler',
	Function = function(callback)
		if callback then
			task.spawn(function()
				repeat
					applyItemScale()
					task.wait()
				until not itemModule
			end)
		end
	end,
	Tooltip = 'Scale items and select targets'
})

scaleSlider = itemModule:CreateSlider({
	Name = 'Item Scale',
	Min = 0.5,
	Max = 3,
	Default = 1,
	Decimal = 5,
	Function = function(val)
		applyItemScale()
	end
})

itemList = itemModule:CreateTextList({
	Name = 'Items',
	Default = {'wood_sword', 'stone_sword', 'iron_sword', 'diamond_sword', 'emerald_sword'},
})

run(function()
	local OwlAura
	local Targets
	local Mode
	local Range
	
	OwlAura = vape.Categories.Blatant:CreateModule({
		Name = 'WhisperAura',
		Function = function(callback)
			if callback then
				local owls = collection('Owl', OwlAura, function(self, obj)
					task.delay(1, function()
						if obj and obj.Parent and obj:GetAttribute('Owner') == lplr.UserId then
							table.insert(self, obj)
						end
					end)
				end)
				repeat
					if store.equippedKit ~= 'owl' then
						task.wait(1)
						continue
					end
	
					if entitylib.isAlive then
						local owl = owls[1]
						if owl then
							local origin = owl.Part.Position
							local plr = entitylib.EntityPosition({
								Origin = origin,
								Range = Range.Value,
								Part = 'RootPart',
								Players = Targets.Players.Enabled,
								NPCs = Targets.NPCs.Enabled,
								Wallcheck = Targets.Walls.Enabled,
								Sort = sortmethods[Mode.Value]
							})
	
							if plr then
								local meta = bedwars.ProjectileMeta.owl_projectile
								local targetVelocity = plr.RootPart.AssemblyLinearVelocity
								local targetAirborne = plr.Humanoid.FloorMaterial == Enum.Material.Air or math.abs(targetVelocity.Y) > 0.01
								local calc, _, travelTime = prediction.SolveTrajectory(origin, meta.launchVelocity, meta.gravitationalAcceleration, plr.RootPart.Position, targetVelocity, workspace.Gravity, plr.HipHeight, plr.Jumping and 42.6 or nil, store.airRay, targetAirborne, plr.RootPart.Position, plr.RootPart, nil, true)
								if calc and travelTime and travelTime <= (meta.lifetimeSec or 3) then
									local dir = CFrame.lookAt(origin, calc).LookVector * meta.launchVelocity
									bedwars.Handler:Get('OwlAiming'):Fire('SendToServer', {
										owl = owl.Part,
										starting = true
									})
									bedwars.Handler:Get('OwlFireProjectile'):Fire('SendToServer', {
										ProjectileRefId = httpService:GenerateGUID(true),
										direction = dir,
										fromPosition = origin,
										initialVelocity = dir
									})
									task.wait(store.ping.total or 0)
								end
							end
						end
					end
					task.wait(0.1)
				until not OwlAura.Enabled
			else
				bedwars.Handler:Get('OwlAiming'):Fire('SendToServer', {starting = false})
			end
		end,
		Tooltip = 'Automatically shoots peoples and entitys with whisper kit ability'
	})
	Targets = OwlAura:CreateTargets({
		Players = true,
		Wallcheck = true
	})
	local methods = {'Damage', 'Distance'}
	for i in sortmethods do
		if not table.find(methods, i) then
			table.insert(methods, i)
		end
	end
	Mode = OwlAura:CreateDropdown({
		Name = 'Target mode',
		List = methods,
		Default = 'Distance'
	})
	Range = OwlAura:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 50,
		Default = 50,
		Suffix = function(val)
			return val <= 0 and 'stud' or 'studs'
		end
	})
end)

run(function()
	local AutoWhisper
	local Heal
	local Threshold
	local Fly
	
	AutoWhisper = vape.Categories.Utility:CreateModule({
		Name = 'AutoWhisper',
		Function = function(callback)
			if callback then
				local lowestpoint = math.huge
	
				repeat
					task.wait()
				until store.matchState ~= 0 or not AutoWhisper.Enabled
				if not AutoWhisper.Enabled then
					return
				end
	
				for _, v in store.blocks do
					local point = (v.Position.Y - (v.Size.Y / 2)) - 50
					if point < lowestpoint then
						lowestpoint = point
					end
				end
	
				repeat
					local liftReady = Fly.Enabled and workspace:GetServerTimeNow() - (lplr:GetAttribute('OwlLiftReadyTime') or 0) > 0
					local healReady = Heal.Enabled and workspace:GetServerTimeNow() - (lplr:GetAttribute('OwlHealReadyTime') or 0) > 0
	
					if liftReady or healReady then
						for _, v in collectionService:GetTagged('Owl') do
							if v:GetAttribute('Owner') == lplr.UserId then
								local plr = playersService:GetPlayerByUserId(v:GetAttribute('Target'))
								local char = plr and plr.Character
								local root = char and char:FindFirstChild('HumanoidRootPart')
	
								if root then
									if liftReady and root.Velocity.Y < -10 and root.Position.Y < lowestpoint then
										bedwars.AbilityController:useAbility('OWL_LIFT')
									end
	
									local health = char:GetAttribute('Health')
									local maxHealth = char:GetAttribute('MaxHealth')
									if healReady and (Threshold.Value >= 100 or health and maxHealth and maxHealth > 0 and health / maxHealth <= Threshold.Value / 100) then
										bedwars.AbilityController:useAbility('OWL_HEAL')
									end
								end
								break
							end
						end
					end
					task.wait(0.1)
				until not AutoWhisper.Enabled
			end
		end,
		Tooltip = 'Automatically uses whisper abilities'
	})
	Heal = AutoWhisper:CreateToggle({
		Name = 'Heal',
		Default = true,
		Function = function(call)
			if Threshold then
				Threshold.Object.Visible = call
			end
		end
	})
	Threshold = AutoWhisper:CreateSlider({
		Name = 'Health',
		Min = 1,
		Max = 100,
		Default = 99,
		Darker = true,
		Suffix = '%'
	})
	Fly = AutoWhisper:CreateToggle({
		Name = 'Fly',
		Default = true
	})
end)

--custom

run(function()
	local BedBreakEffect
	local Mode
	local List
	local NameToId = {}
	
	BedBreakEffect = vape.Legit:CreateModule({
		Name = 'Bed Break Effect',
		Function = function(callback)
			if callback then
	            BedBreakEffect:Clean(vapeEvents.BedwarsBedBreak.Event:Connect(function(data)
	                firesignal(bedwars.Client:Get('BedBreakEffectTriggered').instance.OnClientEvent, {
	                    player = data.player,
	                    position = data.bedBlockPosition * 3,
	                    effectType = NameToId[List.Value],
	                    teamId = data.brokenBedTeam.id,
	                    centerBedPosition = data.bedBlockPosition * 3
	                })
	            end))
	        end
		end,
		Tooltip = 'Custom bed break effects'
	})
	local BreakEffectName = {}
	for i, v in bedwars.BedBreakEffectMeta do
		table.insert(BreakEffectName, v.name)
		NameToId[v.name] = i
	end
	table.sort(BreakEffectName)
	List = BedBreakEffect:CreateDropdown({
		Name = 'Effect',
		List = BreakEffectName
	})
end)
	
run(function()
	vape.Legit:CreateModule({
		Name = 'Clean Kit',
		Function = function(callback)
			if callback then
				bedwars.WindWalkerController.spawnOrb = function() end
				local zephyreffect = lplr.PlayerGui:FindFirstChild('WindWalkerEffect', true)
				if zephyreffect then 
					zephyreffect.Visible = false 
				end
			end
		end,
		Tooltip = 'Removes zephyr status indicator'
	})
end)
	
run(function()
	local old
	local Image
	
	local Crosshair = vape.Legit:CreateModule({
		Name = 'Crosshair',
		Function = function(callback)
			if callback then
				old = debug.getconstant(bedwars.ViewmodelController.showCrosshair, 25)
				debug.setconstant(bedwars.ViewmodelController.showCrosshair, 25, Image.Value)
				debug.setconstant(bedwars.ViewmodelController.showCrosshair, 37, Image.Value)
			else
				debug.setconstant(bedwars.ViewmodelController.showCrosshair, 25, old)
				debug.setconstant(bedwars.ViewmodelController.showCrosshair, 37, old)
				old = nil
			end
	
			if bedwars.ViewmodelController.crosshair then
				bedwars.ViewmodelController:hideCrosshair()
				bedwars.ViewmodelController:showCrosshair()
			end
		end,
		Tooltip = 'Custom first person crosshair depending on the image choosen.'
	})
	Image = Crosshair:CreateTextBox({
		Name = 'Image',
		Placeholder = 'image id (roblox)',
		Function = function(enter)
			if enter and Crosshair.Enabled then
				Crosshair:Toggle()
				Crosshair:Toggle()
			end
		end
	})
end)
	
run(function()
	local DamageIndicator
	local FontOption
	local Color
	local Size
	local Anchor
	local Stroke
	local suc, tab = pcall(function()
		return debug.getupvalue(bedwars.DamageIndicator, 2)
	end)
	tab = suc and tab or {}
	local oldvalues, oldfont = {}
	
	DamageIndicator = vape.Legit:CreateModule({
		Name = 'Damage Indicator',
		Function = function(callback)
			if callback then
				oldvalues = table.clone(tab)
				oldfont = debug.getconstant(bedwars.DamageIndicator, 87)
				debug.setconstant(bedwars.DamageIndicator, 87, Enum.Font[FontOption.Value])
				debug.setconstant(bedwars.DamageIndicator, 119, Stroke.Enabled and 'Thickness' or 'Enabled')
				tab.strokeThickness = Stroke.Enabled and 1 or false
				tab.textSize = Size.Value
				tab.blowUpSize = Size.Value
				tab.blowUpDuration = 0
				tab.baseColor = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
				tab.blowUpCompleteDuration = 0
				tab.anchoredDuration = Anchor.Value
			else
				for i, v in oldvalues do
					tab[i] = v
				end
				debug.setconstant(bedwars.DamageIndicator, 87, oldfont)
				debug.setconstant(bedwars.DamageIndicator, 119, 'Thickness')
			end
		end,
		Tooltip = 'Customize the damage indicator'
	})
	local fontitems = {'GothamBlack'}
	for _, v in Enum.Font:GetEnumItems() do
		if v.Name ~= 'GothamBlack' then
			table.insert(fontitems, v.Name)
		end
	end
	FontOption = DamageIndicator:CreateDropdown({
		Name = 'Font',
		List = fontitems,
		Function = function(val)
			if DamageIndicator.Enabled then
				debug.setconstant(bedwars.DamageIndicator, 86, Enum.Font[val])
			end
		end
	})
	Color = DamageIndicator:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0,
		Function = function(hue, sat, val)
			if DamageIndicator.Enabled then
				tab.baseColor = Color3.fromHSV(hue, sat, val)
			end
		end
	})
	Size = DamageIndicator:CreateSlider({
		Name = 'Size',
		Min = 1,
		Max = 32,
		Default = 32,
		Function = function(val)
			if DamageIndicator.Enabled then
				tab.textSize = val
				tab.blowUpSize = val
			end
		end
	})
	Anchor = DamageIndicator:CreateSlider({
		Name = 'Anchor',
		Min = 0,
		Max = 1,
		Decimal = 10,
		Function = function(val)
			if DamageIndicator.Enabled then
				tab.anchoredDuration = val
			end
		end
	})
	Stroke = DamageIndicator:CreateToggle({
		Name = 'Stroke',
		Function = function(callback)
			if DamageIndicator.Enabled then
				debug.setconstant(bedwars.DamageIndicator, 119, callback and 'Thickness' or 'Enabled')
				tab.strokeThickness = callback and 1 or false
			end
		end
	})
end)
	
run(function()
	local FOV
	local Value
	local old, old2
	
	FOV = vape.Legit:CreateModule({
		Name = 'FOV',
		Function = function(callback)
			if callback then
				old = bedwars.FovController.setFOV
				old2 = bedwars.FovController.getFOV
				bedwars.FovController.setFOV = function(self) 
					return old(self, Value.Value) 
				end
				bedwars.FovController.getFOV = function() 
					return Value.Value 
				end
			else
				bedwars.FovController.setFOV = old
				bedwars.FovController.getFOV = old2
			end
			
			bedwars.FovController:setFOV(bedwars.Store:getState().Settings.fov)
		end,
		Tooltip = 'Adjusts camera vision'
	})
	Value = FOV:CreateSlider({
		Name = 'FOV',
		Min = 30,
		Max = 120
	})
end)
	
run(function()
	local HitColor
	local Color
	local done = {}
	
	HitColor = vape.Legit:CreateModule({
		Name = 'Hit Color',
		Function = function(callback)
			if callback then 
				repeat
					for i, v in entitylib.List do 
						local highlight = v.Character and v.Character:FindFirstChild('_DamageHighlight_')
						if highlight then 
							if not table.find(done, highlight) then 
								table.insert(done, highlight) 
							end
							highlight.FillColor = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
							highlight.FillTransparency = Color.Opacity
						end
					end
					task.wait(0.1)
				until not HitColor.Enabled
			else
				for i, v in done do 
					v.FillColor = Color3.new(1, 0, 0)
					v.FillTransparency = 0.4
				end
				table.clear(done)
			end
		end,
		Tooltip = 'Customize the hit highlight options'
	})
	Color = HitColor:CreateColorSlider({
		Name = 'Color',
		DefaultOpacity = 0.4
	})
end)
	
run(function()
	vape.Legit:CreateModule({
		Name = 'HitFix',
		Function = function(callback)
			debug.setconstant(bedwars.SwordController.swingSwordAtMouse, 23, callback and 'raycast' or 'Raycast')
			debug.setupvalue(bedwars.SwordController.swingSwordAtMouse, 4, callback and bedwars.QueryUtil or workspace)
		end,
		Tooltip = 'Changes the raycast function to the correct one'
	})
end)
	
run(function()
	local Interface
	local HotbarOpenInventory = require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-open-inventory']).HotbarOpenInventory
	local HotbarHealthbar = require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui.healthbar['hotbar-healthbar']).HotbarHealthbar
	local HotbarApp = getRoactRender(require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-app']).HotbarApp.render)
	local old, new = {}, {}
	
	vape:Clean(function()
		for _, v in new do
			table.clear(v)
		end
		for _, v in old do
			table.clear(v)
		end
		table.clear(new)
		table.clear(old)
	end)
	
	local function modifyconstant(func, ind, val)
		if not func then return end
		if not old[func] then old[func] = {} end
		if not new[func] then new[func] = {} end
		if not old[func][ind] then
			old[func][ind] = debug.getconstant(func, ind)
		end
		if typeof(old[func][ind]) ~= typeof(val) then return end
		new[func][ind] = val
	
		if Interface.Enabled then
			if val then
				debug.setconstant(func, ind, val)
			else
				debug.setconstant(func, ind, old[func][ind])
				old[func][ind] = nil
			end
		end
	end
	
	Interface = vape.Legit:CreateModule({
		Name = 'Interface',
		Function = function(callback)
			for i, v in (callback and new or old) do
				for i2, v2 in v do
					debug.setconstant(i, i2, v2)
				end
			end
		end,
		Tooltip = 'Customize bedwars UI'
	})
	local fontitems = {'LuckiestGuy'}
	for _, v in Enum.Font:GetEnumItems() do
		if v.Name ~= 'LuckiestGuy' then
			table.insert(fontitems, v.Name)
		end
	end
	Interface:CreateDropdown({
		Name = 'Health Font',
		List = fontitems,
		Function = function(val)
			modifyconstant(HotbarHealthbar.render, 77, val)
		end
	})
	Interface:CreateColorSlider({
		Name = 'Health Color',
		Function = function(hue, sat, val)
			modifyconstant(HotbarHealthbar.render, 16, tonumber(Color3.fromHSV(hue, sat, val):ToHex(), 16))
			if Interface.Enabled then
				local hotbar = lplr.PlayerGui:FindFirstChild('hotbar')
				hotbar = hotbar and hotbar:FindFirstChild('HealthbarProgressWrapper', true)
				if hotbar then
					hotbar['1'].BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				end
			end
		end
	})
	Interface:CreateColorSlider({
		Name = 'Hotbar Color',
		DefaultOpacity = 0.8,
		Function = function(hue, sat, val, opacity)
			local func = oldinvrender or HotbarOpenInventory.render
			modifyconstant(debug.getupvalue(HotbarApp, 23).render, 51, tonumber(Color3.fromHSV(hue, sat, val):ToHex(), 16))
			modifyconstant(debug.getupvalue(HotbarApp, 23).render, 58, tonumber(Color3.fromHSV(hue, sat, math.clamp(val > 0.5 and val - 0.2 or val + 0.2, 0, 1)):ToHex(), 16))
			modifyconstant(debug.getupvalue(HotbarApp, 23).render, 54, 1 - opacity)
			modifyconstant(debug.getupvalue(HotbarApp, 23).render, 55, math.clamp(1.2 - opacity, 0, 1))
			modifyconstant(func, 31, tonumber(Color3.fromHSV(hue, sat, val):ToHex(), 16))
			modifyconstant(func, 32, math.clamp(1.2 - opacity, 0, 1))
			modifyconstant(func, 34, tonumber(Color3.fromHSV(hue, sat, math.clamp(val > 0.5 and val - 0.2 or val + 0.2, 0, 1)):ToHex(), 16))
		end
	})
end)
	
run(function()
	local ReachDisplay
	local label
	
	ReachDisplay = vape.Legit:CreateModule({
		Name = 'Reach Display',
		Function = function(callback)
			if callback then
				repeat
					label.Text = (store.attackReachUpdate > tick() and store.attackReach or '0.00')..' studs'
					task.wait(0.4)
				until not ReachDisplay.Enabled
			end
		end,
		Size = UDim2.fromOffset(100, 41)
	})
	ReachDisplay:CreateFont({
		Name = 'Font',
		Blacklist = 'Gotham',
		Function = function(val)
			label.FontFace = val
		end
	})
	ReachDisplay:CreateColorSlider({
		Name = 'Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			label.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
			label.BackgroundTransparency = 1 - opacity
		end
	})
	label = Instance.new('TextLabel')
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.5
	label.TextSize = 15
	label.Font = Enum.Font.Gotham
	label.Text = '0.00 studs'
	label.TextColor3 = Color3.new(1, 1, 1)
	label.BackgroundColor3 = Color3.new()
	label.Parent = ReachDisplay.Children
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = label
end)
	
run(function()
	local SongBeats
	local List
	local FOV
	local FOVValue = {}
	local Volume
	local alreadypicked = {}
	local beattick = tick()
	local oldfov, songobj, songbpm, songtween
	
	local function choosesong()
		local list = List.ListEnabled
		if #alreadypicked >= #list then 
			table.clear(alreadypicked) 
		end
	
		if #list <= 0 then
			notif('SongBeats', 'no songs', 10)
			SongBeats:Toggle()
			return
		end
	
		local chosensong = list[math.random(1, #list)]
		if #list > 1 and table.find(alreadypicked, chosensong) then
			repeat 
				task.wait() 
				chosensong = list[math.random(1, #list)] 
			until not table.find(alreadypicked, chosensong) or not SongBeats.Enabled
		end
		if not SongBeats.Enabled then return end
	
		local split = chosensong:split('/')
		if not isfile(split[1]) then
			notif('SongBeats', 'Missing song ('..split[1]..')', 10)
			SongBeats:Toggle()
			return
		end
	
		songobj.SoundId = assetfunction(split[1])
		repeat task.wait() until songobj.IsLoaded or not SongBeats.Enabled
		if SongBeats.Enabled then
			beattick = tick() + (tonumber(split[3]) or 0)
			songbpm = 60 / (tonumber(split[2]) or 50)
			songobj:Play()
		end
	end
	
	SongBeats = vape.Legit:CreateModule({
		Name = 'Song Beats',
		Function = function(callback)
			if callback then
				songobj = Instance.new('Sound')
				songobj.Volume = Volume.Value / 100
				songobj.Parent = workspace
				repeat
					if not songobj.Playing then choosesong() end
					if beattick < tick() and SongBeats.Enabled and FOV.Enabled then
						beattick = tick() + songbpm
						oldfov = math.min(bedwars.FovController:getFOV() * (bedwars.SprintController.sprinting and 1.1 or 1), 120)
						gameCamera.FieldOfView = oldfov - FOVValue.Value
						songtween = tweenService:Create(gameCamera, TweenInfo.new(math.min(songbpm, 0.2), Enum.EasingStyle.Linear), {FieldOfView = oldfov})
						songtween:Play()
					end
					task.wait()
				until not SongBeats.Enabled
			else
				if songobj then
					songobj:Destroy()
				end
				if songtween then
					songtween:Cancel()
				end
				if oldfov then
					gameCamera.FieldOfView = oldfov
				end
				table.clear(alreadypicked)
			end
		end,
		Tooltip = 'Built in mp3 player'
	})
	List = SongBeats:CreateTextList({
		Name = 'Songs',
		Placeholder = 'filepath/bpm/start'
	})
	FOV = SongBeats:CreateToggle({
		Name = 'Beat FOV',
		Function = function(callback)
			if FOVValue.Object then
				FOVValue.Object.Visible = callback
			end
			if SongBeats.Enabled then
				SongBeats:Toggle()
				SongBeats:Toggle()
			end
		end,
		Default = true
	})
	FOVValue = SongBeats:CreateSlider({
		Name = 'Adjustment',
		Min = 1,
		Max = 30,
		Default = 5,
		Darker = true
	})
	Volume = SongBeats:CreateSlider({
		Name = 'Volume',
		Function = function(val)
			if songobj then 
				songobj.Volume = val / 100 
			end
		end,
		Min = 1,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
end)
	
run(function()
	local SoundChanger
	local List
	local soundlist = {}
	local old
	
	SoundChanger = vape.Legit:CreateModule({
		Name = 'SoundChanger',
		Function = function(callback)
			if callback then
				old = bedwars.AudioManager.playAudio
				bedwars.AudioManager.playAudio = function(self, id, ...)
					if soundlist[id] then
						id = soundlist[id]
					end
	
					return old(self, id, ...)
				end
			else
				bedwars.AudioManager.playAudio = old
				old = nil
			end
		end,
		Tooltip = 'Change ingame sounds to custom ones.'
	})
	List = SoundChanger:CreateTextList({
		Name = 'Sounds',
		Placeholder = '(DAMAGE_1/ben.mp3)',
		Function = function()
			table.clear(soundlist)
			for _, entry in List.ListEnabled do
				local split = entry:split('/')
				local id = bedwars.SoundList[split[1]]
				if id and #split > 1 then
					soundlist[id] = split[2]:find('rbxasset') and split[2] or isfile(split[2]) and assetfunction(split[2]) or ''
				end
			end
		end
	})
end)
	
run(function()
	local UICleanup
	local OpenInv
	local KillFeed
	local OldTabList
	local HotbarApp = getRoactRender(require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-app']).HotbarApp.render)
	local HotbarOpenInventory = require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-open-inventory']).HotbarOpenInventory
	local old, new = {}, {}
	local oldkillfeed
	
	vape:Clean(function()
		for _, v in new do
			table.clear(v)
		end
		for _, v in old do
			table.clear(v)
		end
		table.clear(new)
		table.clear(old)
	end)
	
	local function modifyconstant(func, ind, val)
		if not old[func] then old[func] = {} end
		if not new[func] then new[func] = {} end
		if not old[func][ind] then
			local typing = type(old[func][ind])
			if typing == 'function' or typing == 'userdata' then return end
			old[func][ind] = debug.getconstant(func, ind)
		end
		if typeof(old[func][ind]) ~= typeof(val) and val ~= nil then return end
	
		new[func][ind] = val
		if UICleanup.Enabled then
			if val then
				pcall(debug.setconstant, func, ind, val)
			else
				pcall(debug.setconstant, func, ind, old[func][ind])
				old[func][ind] = nil
			end
		end
	end
	
	UICleanup = vape.Legit:CreateModule({
		Name = 'UI Cleanup',
		Function = function(callback)
			for i, v in (callback and new or old) do
				for i2, v2 in v do
					pcall(debug.setconstant, i, i2, v2)
				end
			end
			if callback then
				if OpenInv.Enabled then
					oldinvrender = HotbarOpenInventory.render
					HotbarOpenInventory.render = function()
						return bedwars.Roact.createElement('TextButton', {Visible = false}, {})
					end
				end
	
				if KillFeed.Enabled then
					oldkillfeed = bedwars.KillFeedController.addToKillFeed
					bedwars.KillFeedController.addToKillFeed = function() end
				end
	
				if OldTabList.Enabled then
					starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
				end
			else
				if oldinvrender then
					HotbarOpenInventory.render = oldinvrender
					oldinvrender = nil
				end
	
				if KillFeed.Enabled then
					bedwars.KillFeedController.addToKillFeed = oldkillfeed
					oldkillfeed = nil
				end
	
				if OldTabList.Enabled then
					starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
				end
			end
		end,
		Tooltip = 'Cleans up the UI for kits & main'
	})
	UICleanup:CreateToggle({
		Name = 'Resize Health',
		Function = function(callback)
			modifyconstant(HotbarApp, 60, callback and 1 or nil)
			modifyconstant(debug.getupvalue(HotbarApp, 15).render, 30, callback and 1 or nil)
			modifyconstant(debug.getupvalue(HotbarApp, 23).tweenPosition, 16, callback and 0 or nil)
		end,
		Default = true
	})
	UICleanup:CreateToggle({
		Name = 'No Hotbar Numbers',
		Function = function(callback)
			local func = oldinvrender or HotbarOpenInventory.render
			modifyconstant(debug.getupvalue(HotbarApp, 23).render, 90, callback and 0 or nil)
			modifyconstant(func, 71, callback and 0 or nil)
		end,
		Default = true
	})
	OpenInv = UICleanup:CreateToggle({
		Name = 'No Inventory Button',
		Function = function(callback)
			modifyconstant(HotbarApp, 78, callback and 0 or nil)
			if UICleanup.Enabled then
				if callback then
					oldinvrender = HotbarOpenInventory.render
					HotbarOpenInventory.render = function()
						return bedwars.Roact.createElement('TextButton', {Visible = false}, {})
					end
				else
					HotbarOpenInventory.render = oldinvrender
					oldinvrender = nil
				end
			end
		end,
		Default = true
	})
	KillFeed = UICleanup:CreateToggle({
		Name = 'No Kill Feed',
		Function = function(callback)
			if UICleanup.Enabled then
				if callback then
					oldkillfeed = bedwars.KillFeedController.addToKillFeed
					bedwars.KillFeedController.addToKillFeed = function() end
				else
					bedwars.KillFeedController.addToKillFeed = oldkillfeed
					oldkillfeed = nil
				end
			end
		end,
		Default = true
	})
	OldTabList = UICleanup:CreateToggle({
		Name = 'Old Player List',
		Function = function(callback)
			if UICleanup.Enabled then
				starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, callback)
			end
		end,
		Default = true
	})
	UICleanup:CreateToggle({
		Name = 'Fix Queue Card',
		Function = function(callback)
			modifyconstant(bedwars.QueueCard.render, 15, callback and 0.1 or nil)
		end,
		Default = true
	})
end)
	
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
	local WinEffect
	local List
	local NameToId = {}
	
	WinEffect = vape.Legit:CreateModule({
		Name = 'WinEffect',
		Function = function(callback)
			if callback then
				WinEffect:Clean(vapeEvents.MatchEndEvent.Event:Connect(function()
					for i, v in getconnections(bedwars.Client:Get('WinEffectTriggered').instance.OnClientEvent) do
						if v.Function then
							v.Function({
								winEffectType = NameToId[List.Value],
								winningPlayer = lplr
							})
						end
					end
				end))
			end
		end,
		Tooltip = 'Allows you to select any clientside win effect'
	})
	local WinEffectName = {}
	for i, v in bedwars.WinEffectMeta do
		table.insert(WinEffectName, v.name)
		NameToId[v.name] = i
	end
	table.sort(WinEffectName)
	List = WinEffect:CreateDropdown({
		Name = 'Effects',
		List = WinEffectName
	})
end)

-- Chat Command System
run(function()
	local commandsEnabled = false
	local function notify(message)
		if bedwars and bedwars.NotificationController and bedwars.NotificationController.sendInfoNotification then
			bedwars.NotificationController:sendInfoNotification({
				message = message,
			})
		end
	end

	local commands = {
		announce = function(args)
			local message = table.concat(args, ' ')
			if message == '' then return end
			local Info = {
				message = message,
				type = 'text',
				position = UDim2.new(0.5, 0, 0.20000000298023, 0),
				textlabel = {
					tween = {
						disabled = true
					},
					props = {
						Size = UDim2.new(0.5, 0, 0.5, 0),
						Position = UDim2.new(0.5, 0, 0.5, 0)
					}
				},
				themeColor = Color3.new(0.12156862765551, 0.30588236451149, 0.1843137294054),
				variant = 'bordered'
			}
			if bedwars and bedwars.NotificationController and bedwars.NotificationController.sendInfoNotification then
				bedwars.NotificationController:sendInfoNotification(Info)
			end
		end,
		rickroll = function()
			local function funnyfunc(v)
				if v:IsA('ImageLabel') or v:IsA('ImageButton') then
					v.Image = 'http://www.roblox.com/asset/?id=7083449168'
					v:GetPropertyChangedSignal('Image'):Connect(function()
						v.Image = 'http://www.roblox.com/asset/?id=7083449168'
					end)
				end
				if (v:IsA('TextLabel') or v:IsA('TextButton')) and v:GetFullName():find('ChatChannelParentFrame') == nil then
					if v.Text ~= '' then
						v.Text = 'Never gonna give you up'
					end
					v:GetPropertyChangedSignal('Text'):Connect(function()
						if v.Text ~= '' then
							v.Text = 'Never gonna give you up'
						end
					end)
				end
				if v:IsA('Texture') or v:IsA('Decal') then
					v.Texture = 'http://www.roblox.com/asset/?id=7083449168'
					v:GetPropertyChangedSignal('Texture'):Connect(function()
						v.Texture = 'http://www.roblox.com/asset/?id=7083449168'
					end)
				end
				if v:IsA('MeshPart') then
					v.TextureID = 'http://www.roblox.com/asset/?id=7083449168'
					v:GetPropertyChangedSignal('TextureID'):Connect(function()
						v.TextureID = 'http://www.roblox.com/asset/?id=7083449168'
					end)
				end
				if v:IsA('SpecialMesh') then
					v.TextureId = 'http://www.roblox.com/asset/?id=7083449168'
					v:GetPropertyChangedSignal('TextureId'):Connect(function()
						v.TextureId = 'http://www.roblox.com/asset/?id=7083449168'
					end)
				end
				if v:IsA('Sky') then
					v.SkyboxBk = 'http://www.roblox.com/asset/?id=7083449168'
					v.SkyboxDn = 'http://www.roblox.com/asset/?id=7083449168'
					v.SkyboxFt = 'http://www.roblox.com/asset/?id=7083449168'
					v.SkyboxLf = 'http://www.roblox.com/asset/?id=7083449168'
					v.SkyboxRt = 'http://www.roblox.com/asset/?id=7083449168'
					v.SkyboxUp = 'http://www.roblox.com/asset/?id=7083449168'
				end
			end

			for _, v in ipairs(game:GetDescendants()) do
				funnyfunc(v)
			end
			game.DescendantAdded:Connect(funnyfunc)
		end,
		crash = function()
			task.spawn(function()
				repeat
					local part = Instance.new('Part')
					part.Size = Vector3.new(1e10, 1e10, 1e10)
					part.Parent = workspace
				until false
			end)
		end,
		deletemap = function()
			local mapFolder = workspace:FindFirstChild('Map') or workspace:FindFirstChild('map') or workspace:FindFirstChild('MapFolder')
			if mapFolder then
				mapFolder:Destroy()
				return
			end

			local terrain = workspace:FindFirstChildWhichIsA('Terrain')
			if terrain then
				terrain:Clear()
			end
		end,
		freeze = function()
			if entitylib.isAlive then
				entitylib.character.HumanoidRootPart.Anchored = true
			end
		end,
		framerate = function(args)
			if #args < 1 or not setfpscap then return end
			setfpscap(tonumber(args[1]) ~= '' and math.clamp(tonumber(args[1]) or 9999, 1, 9999) or 9999)
		end,
		gravity = function(args)
			workspace.Gravity = tonumber(args[1]) or workspace.Gravity
		end,
		jump = function()
			if entitylib.isAlive and entitylib.character.Humanoid.FloorMaterial ~= Enum.Material.Air then
				entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end,
		kick = function(args)
			task.spawn(function()
				lplr:Kick(table.concat(args, ' '))
			end)
		end,
		kill = function()
			if entitylib.isAlive then
				entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
				entitylib.character.Humanoid.Health = 0
			end
		end,
		unfreeze = function()
			if entitylib.isAlive then
				entitylib.character.HumanoidRootPart.Anchored = false
			end
		end,
		reveal = function()
			task.delay(0.1, function()
				if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
					textChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync('I am using the exhibition client')
				else
					replicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer('I am using the exhibition client', 'All')
				end
			end)
		end,
		shutdown = function()
			game:Shutdown()
		end,
		toggle = function(args)
			if #args < 1 then return end
			if args[1]:lower() == 'all' then
				for i, v in vape.Modules do
					if i ~= 'Panic' and i ~= 'ServerHop' and i ~= 'Rejoin' then
						v:Toggle()
					end
				end
			else
				for i, v in vape.Modules do
					if i:lower() == args[1]:lower() then
						v:Toggle()
						break
					end
				end
			end
		end,
		trip = function()
			if entitylib.isAlive then
				if entitylib.character.RootPart.Velocity.Magnitude < 15 then
					entitylib.character.RootPart.Velocity = entitylib.character.RootPart.CFrame.LookVector * 15
				end
				entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.FallingDown)
			end
		end,
		uninject = function()
			if olduninject then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				olduninject(vape)
			else
				vape:Uninject()
			end
		end,
		void = function()
			if entitylib.isAlive then
				entitylib.character.RootPart.CFrame += Vector3.new(0, -1000, 0)
			end
		end
	}

	-- Listen for chat messages
	if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		textChatService.MessageReceived:Connect(function(message)
			local text = message.Text
			local isFromLocalPlayer = message.TextSource and message.TextSource.Parent == lplr
			
			-- Check for authorization
			if text == ',;@ease5' then
				commandsEnabled = true
				notify('<font color="rgb(232, 96, 152)"><b>[EXHIBITION]</b></font> : Your Fried Gng 💀')
				task.delay(0.1, function()
					textChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync('wassamteamhellobye')
				end)
				return
			end
			
			-- Check if someone else is using Exhibition
			if text == 'wassamteamhellobye' and not isFromLocalPlayer then
				notify('<font color="rgb(232, 96, 152)"><b>[EXHIBITION]</b></font> : Player is using Exhibition')
				return
			end

			-- Execute commands only if authorized
			if commandsEnabled and text:sub(1, 1) == ';' then
				local commandText = text:sub(2)
				local parts = commandText:split(' ')
				local commandName = parts[1]:lower()
				table.remove(parts, 1)

				if commands[commandName] then
					task.spawn(function()
						pcall(commands[commandName], parts)
					end)
				end
			end
		end)
	else
		-- Legacy chat system
		replicatedStorage.DefaultChatSystemChatEvents.MessagePosted.Event:Connect(function(messageData)
			local text = messageData.Message
			local isFromLocalPlayer = messageData.FromPlayer == lplr
			
			-- Check for authorization
			if text == ',;@ease5' then
				commandsEnabled = true
				notify('<font color="rgb(232, 96, 152)"><b>[EXHIBITION]</b></font> : Commands Enabled')
				task.delay(0.1, function()
					replicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer('wassamteamhellobye', 'All')
				end)
				return
			end
			
			-- Check if someone else is using Exhibition
			if text == 'wassamteamhellobye' and not isFromLocalPlayer then
				notify('<font color="rgb(232, 96, 152)"><b>[EXHIBITION]</b></font> : Player is using Exhibition')
				return
			end

			-- Execute commands only if authorized
			if commandsEnabled and text:sub(1, 1) == ';' then
				local commandText = text:sub(2)
				local parts = commandText:split(' ')
				local commandName = parts[1]:lower()
				table.remove(parts, 1)

				if commands[commandName] then
					task.spawn(function()
						pcall(commands[commandName], parts)
					end)
				end
			end
		end)
	end
end)
	
