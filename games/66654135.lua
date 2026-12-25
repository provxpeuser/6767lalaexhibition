local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Vape', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..readfile('exhibition/profiles/commit.txt')..'/'..select(1, path:gsub('exhibition/', '')), true)
		end)
		if not suc or res == '404: Not Found' then
			error(res)
		end
		if path:find('.lua') then
			res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.\n'..res
		end
		writefile(path, res)
	end
	return (func or readfile)(path)
end
local run = function(func)
	func()
end
local queue_on_teleport = queue_on_teleport or function() end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local tweenService = cloneref(game:GetService('TweenService'))
local lightingService = cloneref(game:GetService('Lighting'))
local marketplaceService = cloneref(game:GetService('MarketplaceService'))
local proxService = cloneref(game:GetService('ProximityPromptService'))
local teleportService = cloneref(game:GetService('TeleportService'))
local httpService = cloneref(game:GetService('HttpService'))
local guiService = cloneref(game:GetService('GuiService'))
local groupService = cloneref(game:GetService('GroupService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local contextService = cloneref(game:GetService('ContextActionService'))
local assetService = cloneref(game:GetService('AssetService'))
local coreGui = cloneref(game:GetService('CoreGui'))
local stats = cloneref(game:GetService('Stats'))

local isnetworkowner = identifyexecutor and table.find({'AWP', 'Nihon'}, ({identifyexecutor()})[1]) and isnetworkowner or function()
	return true
end
local gameCamera = workspace.CurrentCamera or workspace:FindFirstChildWhichIsA('Camera')
local lplr = playersService.LocalPlayer

local vape = shared.vape
local tween = vape.Libraries.tween
local targetinfo = vape.Libraries.targetinfo
local getfontbounds = vape.Libraries.getfontbounds
local getvapeasset = vape.Libraries.getvapeasset

local TargetStrafeVector, SpiderShift, WaypointFolder
local Spider = {Enabled = false}
local Phase = {Enabled = false}

local function addBlur(parent)
	local blur = Instance.new('ImageLabel')
	blur.Name = 'Blur'
	blur.Size = UDim2.new(1, 89, 1, 52)
	blur.Position = UDim2.fromOffset(-48, -31)
	blur.BackgroundTransparency = 1
	blur.Image = getvapeasset('exhibition/assets/new/blur.png')
	blur.ScaleType = Enum.ScaleType.Slice
	blur.SliceCenter = Rect.new(52, 31, 261, 502)
	blur.Parent = parent
	return blur
end

local function calculateMoveVector(vec)
	local c, s
	local _, _, _, R00, R01, R02, _, _, R12, _, _, R22 = gameCamera.CFrame:GetComponents()
	if R12 < 1 and R12 > -1 then
		c = R22
		s = R02
	else
		c = R00
		s = -R01 * math.sign(R12)
	end
	vec = Vector3.new((c * vec.X + s * vec.Z), 0, (c * vec.Z - s * vec.X)) / math.sqrt(c * c + s * s)
	return vec.Unit == vec.Unit and vec.Unit or Vector3.zero
end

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

local function canClick()
	local mousepos = (inputService:GetMouseLocation() - guiService:GetGuiInset())
	for _, v in lplr.PlayerGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
		local obj = v:FindFirstAncestorOfClass('ScreenGui')
		if v.Active and v.Visible and obj and obj.Enabled then
			return false
		end
	end
	for _, v in coreGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
		local obj = v:FindFirstAncestorOfClass('ScreenGui')
		if v.Active and v.Visible and obj and obj.Enabled then
			return false
		end
	end
	return (not vape.gui.ScaledGui.ClickGui.Visible) and (not inputService:GetFocusedTextBox())
end

local function getTableSize(tab)
	local ind = 0
	for _ in tab do ind += 1 end
	return ind
end

local function getTool()
	return lplr.Character and lplr.Character:FindFirstChildWhichIsA('Tool', true) or nil
end

local function notif(...)
	return vape:CreateNotification(...)
end

local function removeTags(str)
	str = str:gsub('<br%s*/>', '\n')
	return (str:gsub('<[^<>]->', ''))
end

local function rakNetCheck(module)
	if not (raknet and raknet.add_send_hook and pcall(raknet.add_send_hook, function() end)) then
		notif(module, 'This feature requires raknet! (risky feature, please do not use on mains.)', 10, 'warning')
		return false
	end

	return true
end

local visited, attempted, tpSwitch = {}, {}, false
local cacheExpire, cache = tick()
local function serverHop(pointer, filter)
	visited = shared.vapeserverhoplist and shared.vapeserverhoplist:split('/') or {}
	if not table.find(visited, game.JobId) then
		table.insert(visited, game.JobId)
	end
	if not pointer then
		notif('Vape', 'Searching for an available server.', 2)
	end

	local suc, httpdata = pcall(function()
		return cacheExpire < tick() and game:HttpGet('https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder='..(filter == 'Ascending' and 1 or 2)..'&excludeFullGames=true&limit=100'..(pointer and '&cursor='..pointer or '')) or cache
	end)
	local data = suc and httpService:JSONDecode(httpdata) or nil
	if data and data.data then
		for _, v in data.data do
			if tonumber(v.playing) < playersService.MaxPlayers and not table.find(visited, v.id) and not table.find(attempted, v.id) then
				cacheExpire, cache = tick() + 60, httpdata
				table.insert(attempted, v.id)

				notif('Vape', 'Found! Teleporting.', 5)
				teleportService:TeleportToPlaceInstance(game.PlaceId, v.id)
				return
			end
		end

		if data.nextPageCursor then
			serverHop(data.nextPageCursor, filter)
		else
			notif('Vape', 'Failed to find an available server.', 5, 'warning')
		end
	else
		notif('Vape', 'Failed to grab servers. ('..(data and data.errors[1].message or 'no data')..')', 5, 'warning')
	end
end

vape:Clean(lplr.OnTeleport:Connect(function()
	if not tpSwitch then
		tpSwitch = true
		queue_on_teleport("shared.vapeserverhoplist = '"..table.concat(visited, '/').."'\nshared.vapeserverhopprevious = '"..game.JobId.."'")
	end
end))

local frictionTable, oldfrict, entitylib = {}, {}
local function updateVelocity()
	if getTableSize(frictionTable) > 0 then
		if entitylib.isAlive then
			for _, part in entitylib.character.Character:GetChildren() do
				if part:IsA('BasePart') and part.Name ~= 'HumanoidRootPart' and not oldfrict[part] then
					oldfrict[part] = part.CustomPhysicalProperties or 'none'
					part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
				end
			end
		end
	else
		for part, data in oldfrict do
			part.CustomPhysicalProperties = data ~= 'none' and data or nil
		end

		table.clear(oldfrict)
	end
end

local function motorMove(target, cf)
	local part = Instance.new('Part')
	part.Anchored = true
	part.Parent = workspace
	local motor = Instance.new('Motor6D')
	motor.Part0 = target
	motor.Part1 = part
	motor.C1 = cf
	motor.Parent = part
	task.delay(0, part.Destroy, part)
end

local hash = loadstring(downloadFile('exhibition/libraries/hash.lua'), 'hash')()
local prediction = loadstring(downloadFile('exhibition/libraries/prediction.lua'), 'prediction')()
entitylib = loadstring(downloadFile('exhibition/libraries/entity.lua'), 'entitylibrary')()
local whitelist = {
	alreadychecked = {},
	customtags = {},
	tagcallback = {},
	data = {WhitelistedUsers = {}},
	hashes = setmetatable({}, {
		__index = function(_, data)
			return hash and hash.sha512(data..'SelfReport') or ''
		end
	}),
	hooked = false,
	loaded = false,
	localprio = 0,
	said = {}
}
vape.Libraries.entity = entitylib
vape.Libraries.whitelist = whitelist
vape.Libraries.prediction = prediction
vape.Libraries.hash = hash
vape.Libraries.auraanims = {
	Normal = {
		{CFrame = CFrame.new(-0.17, -0.14, -0.12) * CFrame.Angles(math.rad(-53), math.rad(50), math.rad(-64)), Time = 0.1},
		{CFrame = CFrame.new(-0.55, -0.59, -0.1) * CFrame.Angles(math.rad(-161), math.rad(54), math.rad(-6)), Time = 0.08},
		{CFrame = CFrame.new(-0.62, -0.68, -0.07) * CFrame.Angles(math.rad(-167), math.rad(47), math.rad(-1)), Time = 0.03},
		{CFrame = CFrame.new(-0.56, -0.86, 0.23) * CFrame.Angles(math.rad(-167), math.rad(49), math.rad(-1)), Time = 0.03}
	},
	Random = {},
	['Horizontal Spin'] = {
		{CFrame = CFrame.Angles(math.rad(-10), math.rad(-90), math.rad(-80)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(-10), math.rad(180), math.rad(-80)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(-10), math.rad(90), math.rad(-80)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(-10), 0, math.rad(-80)), Time = 0.12}
	},
	['Vertical Spin'] = {
		{CFrame = CFrame.Angles(math.rad(-90), 0, math.rad(15)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(180), 0, math.rad(15)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(90), 0, math.rad(15)), Time = 0.12},
		{CFrame = CFrame.Angles(0, 0, math.rad(15)), Time = 0.12}
	},
	Exhibition = {
		{CFrame = CFrame.new(0.69, -0.7, 0.6) * CFrame.Angles(math.rad(-30), math.rad(50), math.rad(-90)), Time = 0.1},
		{CFrame = CFrame.new(0.7, -0.71, 0.59) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.2}
	},
	['Exhibition Old'] = {
		{CFrame = CFrame.new(0.69, -0.7, 0.6) * CFrame.Angles(math.rad(-30), math.rad(50), math.rad(-90)), Time = 0.15},
		{CFrame = CFrame.new(0.69, -0.7, 0.6) * CFrame.Angles(math.rad(-30), math.rad(50), math.rad(-90)), Time = 0.05},
		{CFrame = CFrame.new(0.7, -0.71, 0.59) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.1},
		{CFrame = CFrame.new(0.7, -0.71, 0.59) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.05},
		{CFrame = CFrame.new(0.63, -0.1, 1.37) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.15}
	},
	AlSploitHeartbeat = {
		{CFrame = CFrame.new(0.2, 0, -1.3) * CFrame.Angles(math.rad(100), math.rad(100), math.rad(130)), Time = 0.15},
		{CFrame = CFrame.new(0, -0.2, -1.7) * CFrame.Angles(math.rad(40), math.rad(111), math.rad(180)), Time = 0.15}
	},
	AlSploitClassic = {
		{CFrame = CFrame.new(0.2, 0, -1.3) * CFrame.Angles(math.rad(111), math.rad(111), math.rad(130)), Time = 0.17},
		{CFrame = CFrame.new(0, -0.2, -1.7) * CFrame.Angles(math.rad(30), math.rad(111), math.rad(190)), Time = 0.17}
	},
	AlSploitOld = {
		{CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(220), math.rad(100), math.rad(100)), Time = 0.25},
		{CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), Time = 0.25}
	},
	Neutral = {
		{CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), Time = 0.05}
	},
	['PRISMASTRAL'] = {
		{CFrame = CFrame.new(0.7, -0.7, 0.6) * CFrame.Angles(math.rad(-16), math.rad(60), math.rad(-80)), Time = 0.08},
		{CFrame = CFrame.new(0.65, -0.58, 0.8) * CFrame.Angles(math.rad(-5), math.rad(55), math.rad(-90)), Time = 0.08},
		{CFrame = CFrame.new(0.82, -0.88, -0.85) * CFrame.Angles(math.rad(-98), math.rad(60), math.rad(0)), Time = 0.10},
		{CFrame = CFrame.new(0.95, -1.06, -2.25) * CFrame.Angles(math.rad(-179), math.rad(61), math.rad(80)), Time = 0.14}
	},
	['Cat V6'] = {
		{CFrame = CFrame.new(0.63, -0.70, 0.60) * CFrame.Angles(math.rad(-30), math.rad(25), math.rad(-60)), Time = 0.08},
		{CFrame = CFrame.new(0.60, -0.65, 0.65) * CFrame.Angles(math.rad(-38), math.rad(38), math.rad(-80)), Time = 0.07},
		{CFrame = CFrame.new(0.68, -0.75, 0.55) * CFrame.Angles(math.rad(-42), math.rad(55), math.rad(-100)), Time = 0.08},
		{CFrame = CFrame.new(0.65, -0.72, 0.58) * CFrame.Angles(math.rad(-40), math.rad(68), math.rad(-75)), Time = 0.09},
		{CFrame = CFrame.new(0.63, -0.70, 0.60) * CFrame.Angles(math.rad(-30), math.rad(70), math.rad(-70)), Time = 0.12}
	}
}

local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Vape', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..readfile('exhibition/profiles/commit.txt')..'/'..select(1, path:gsub('exhibition/', '')), true)
		end)
		if not suc or res == '404: Not Found' then
			error(res)
		end
		if path:find('.lua') then
			res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.\n'..res
		end
		writefile(path, res)
	end
	return (func or readfile)(path)
end
local run = function(func)
	func()
end
local queue_on_teleport = queue_on_teleport or function() end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local tweenService = cloneref(game:GetService('TweenService'))
local lightingService = cloneref(game:GetService('Lighting'))
local marketplaceService = cloneref(game:GetService('MarketplaceService'))
local proxService = cloneref(game:GetService('ProximityPromptService'))
local teleportService = cloneref(game:GetService('TeleportService'))
local httpService = cloneref(game:GetService('HttpService'))
local guiService = cloneref(game:GetService('GuiService'))
local groupService = cloneref(game:GetService('GroupService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local contextService = cloneref(game:GetService('ContextActionService'))
local assetService = cloneref(game:GetService('AssetService'))
local coreGui = cloneref(game:GetService('CoreGui'))
local stats = cloneref(game:GetService('Stats'))

local isnetworkowner = identifyexecutor and table.find({'AWP', 'Nihon'}, ({identifyexecutor()})[1]) and isnetworkowner or function()
	return true
end
local gameCamera = workspace.CurrentCamera or workspace:FindFirstChildWhichIsA('Camera')
local lplr = playersService.LocalPlayer

local vape = shared.vape
local tween = vape.Libraries.tween
local targetinfo = vape.Libraries.targetinfo
local getfontbounds = vape.Libraries.getfontbounds
local getvapeasset = vape.Libraries.getvapeasset

local TargetStrafeVector, SpiderShift, WaypointFolder
local Spider = {Enabled = false}
local Phase = {Enabled = false}

local function addBlur(parent)
	local blur = Instance.new('ImageLabel')
	blur.Name = 'Blur'
	blur.Size = UDim2.new(1, 89, 1, 52)
	blur.Position = UDim2.fromOffset(-48, -31)
	blur.BackgroundTransparency = 1
	blur.Image = getvapeasset('exhibition/assets/new/blur.png')
	blur.ScaleType = Enum.ScaleType.Slice
	blur.SliceCenter = Rect.new(52, 31, 261, 502)
	blur.Parent = parent
	return blur
end

local function calculateMoveVector(vec)
	local c, s
	local _, _, _, R00, R01, R02, _, _, R12, _, _, R22 = gameCamera.CFrame:GetComponents()
	if R12 < 1 and R12 > -1 then
		c = R22
		s = R02
	else
		c = R00
		s = -R01 * math.sign(R12)
	end
	vec = Vector3.new((c * vec.X + s * vec.Z), 0, (c * vec.Z - s * vec.X)) / math.sqrt(c * c + s * s)
	return vec.Unit == vec.Unit and vec.Unit or Vector3.zero
end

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

local function canClick()
	local mousepos = (inputService:GetMouseLocation() - guiService:GetGuiInset())
	for _, v in lplr.PlayerGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
		local obj = v:FindFirstAncestorOfClass('ScreenGui')
		if v.Active and v.Visible and obj and obj.Enabled then
			return false
		end
	end
	for _, v in coreGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
		local obj = v:FindFirstAncestorOfClass('ScreenGui')
		if v.Active and v.Visible and obj and obj.Enabled then
			return false
		end
	end
	return (not vape.gui.ScaledGui.ClickGui.Visible) and (not inputService:GetFocusedTextBox())
end

local function getTableSize(tab)
	local ind = 0
	for _ in tab do ind += 1 end
	return ind
end

local function getTool()
	return lplr.Character and lplr.Character:FindFirstChildWhichIsA('Tool', true) or nil
end

local function notif(...)
	return vape:CreateNotification(...)
end

local function removeTags(str)
	str = str:gsub('<br%s*/>', '\n')
	return (str:gsub('<[^<>]->', ''))
end

local function rakNetCheck(module)
	if not (raknet and raknet.add_send_hook and pcall(raknet.add_send_hook, function() end)) then
		notif(module, 'This feature requires raknet! (risky feature, please do not use on mains.)', 10, 'warning')
		return false
	end

	return true
end

local visited, attempted, tpSwitch = {}, {}, false
local cacheExpire, cache = tick()
local function serverHop(pointer, filter)
	visited = shared.vapeserverhoplist and shared.vapeserverhoplist:split('/') or {}
	if not table.find(visited, game.JobId) then
		table.insert(visited, game.JobId)
	end
	if not pointer then
		notif('Vape', 'Searching for an available server.', 2)
	end

	local suc, httpdata = pcall(function()
		return cacheExpire < tick() and game:HttpGet('https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder='..(filter == 'Ascending' and 1 or 2)..'&excludeFullGames=true&limit=100'..(pointer and '&cursor='..pointer or '')) or cache
	end)
	local data = suc and httpService:JSONDecode(httpdata) or nil
	if data and data.data then
		for _, v in data.data do
			if tonumber(v.playing) < playersService.MaxPlayers and not table.find(visited, v.id) and not table.find(attempted, v.id) then
				cacheExpire, cache = tick() + 60, httpdata
				table.insert(attempted, v.id)

				notif('Vape', 'Found! Teleporting.', 5)
				teleportService:TeleportToPlaceInstance(game.PlaceId, v.id)
				return
			end
		end

		if data.nextPageCursor then
			serverHop(data.nextPageCursor, filter)
		else
			notif('Vape', 'Failed to find an available server.', 5, 'warning')
		end
	else
		notif('Vape', 'Failed to grab servers. ('..(data and data.errors[1].message or 'no data')..')', 5, 'warning')
	end
end

vape:Clean(lplr.OnTeleport:Connect(function()
	if not tpSwitch then
		tpSwitch = true
		queue_on_teleport("shared.vapeserverhoplist = '"..table.concat(visited, '/').."'\nshared.vapeserverhopprevious = '"..game.JobId.."'")
	end
end))

local frictionTable, oldfrict, entitylib = {}, {}
local function updateVelocity()
	if getTableSize(frictionTable) > 0 then
		if entitylib.isAlive then
			for _, part in entitylib.character.Character:GetChildren() do
				if part:IsA('BasePart') and part.Name ~= 'HumanoidRootPart' and not oldfrict[part] then
					oldfrict[part] = part.CustomPhysicalProperties or 'none'
					part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
				end
			end
		end
	else
		for part, data in oldfrict do
			part.CustomPhysicalProperties = data ~= 'none' and data or nil
		end

		table.clear(oldfrict)
	end
end

local function motorMove(target, cf)
	local part = Instance.new('Part')
	part.Anchored = true
	part.Parent = workspace
	local motor = Instance.new('Motor6D')
	motor.Part0 = target
	motor.Part1 = part
	motor.C1 = cf
	motor.Parent = part
	task.delay(0, part.Destroy, part)
end

local hash = loadstring(downloadFile('exhibition/libraries/hash.lua'), 'hash')()
local prediction = loadstring(downloadFile('exhibition/libraries/prediction.lua'), 'prediction')()
entitylib = loadstring(downloadFile('exhibition/libraries/entity.lua'), 'entitylibrary')()
local whitelist = {
	alreadychecked = {},
	customtags = {},
	tagcallback = {},
	data = {WhitelistedUsers = {}},
	hashes = setmetatable({}, {
		__index = function(_, data)
			return hash and hash.sha512(data..'SelfReport') or ''
		end
	}),
	hooked = false,
	loaded = false,
	localprio = 0,
	said = {}
}
vape.Libraries.entity = entitylib
vape.Libraries.whitelist = whitelist
vape.Libraries.prediction = prediction
vape.Libraries.hash = hash
vape.Libraries.auraanims = {
	Normal = {
		{CFrame = CFrame.new(-0.17, -0.14, -0.12) * CFrame.Angles(math.rad(-53), math.rad(50), math.rad(-64)), Time = 0.1},
		{CFrame = CFrame.new(-0.55, -0.59, -0.1) * CFrame.Angles(math.rad(-161), math.rad(54), math.rad(-6)), Time = 0.08},
		{CFrame = CFrame.new(-0.62, -0.68, -0.07) * CFrame.Angles(math.rad(-167), math.rad(47), math.rad(-1)), Time = 0.03},
		{CFrame = CFrame.new(-0.56, -0.86, 0.23) * CFrame.Angles(math.rad(-167), math.rad(49), math.rad(-1)), Time = 0.03}
	},
	Random = {},
	['Horizontal Spin'] = {
		{CFrame = CFrame.Angles(math.rad(-10), math.rad(-90), math.rad(-80)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(-10), math.rad(180), math.rad(-80)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(-10), math.rad(90), math.rad(-80)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(-10), 0, math.rad(-80)), Time = 0.12}
	},
	['Vertical Spin'] = {
		{CFrame = CFrame.Angles(math.rad(-90), 0, math.rad(15)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(180), 0, math.rad(15)), Time = 0.12},
		{CFrame = CFrame.Angles(math.rad(90), 0, math.rad(15)), Time = 0.12},
		{CFrame = CFrame.Angles(0, 0, math.rad(15)), Time = 0.12}
	},
	Exhibition = {
		{CFrame = CFrame.new(0.69, -0.7, 0.6) * CFrame.Angles(math.rad(-30), math.rad(50), math.rad(-90)), Time = 0.1},
		{CFrame = CFrame.new(0.7, -0.71, 0.59) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.2}
	},
	['Exhibition Old'] = {
		{CFrame = CFrame.new(0.69, -0.7, 0.6) * CFrame.Angles(math.rad(-30), math.rad(50), math.rad(-90)), Time = 0.15},
		{CFrame = CFrame.new(0.69, -0.7, 0.6) * CFrame.Angles(math.rad(-30), math.rad(50), math.rad(-90)), Time = 0.05},
		{CFrame = CFrame.new(0.7, -0.71, 0.59) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.1},
		{CFrame = CFrame.new(0.7, -0.71, 0.59) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.05},
		{CFrame = CFrame.new(0.63, -0.1, 1.37) * CFrame.Angles(math.rad(-84), math.rad(50), math.rad(-38)), Time = 0.15}
	},
	AlSploitHeartbeat = {
		{CFrame = CFrame.new(0.2, 0, -1.3) * CFrame.Angles(math.rad(100), math.rad(100), math.rad(130)), Time = 0.15},
		{CFrame = CFrame.new(0, -0.2, -1.7) * CFrame.Angles(math.rad(40), math.rad(111), math.rad(180)), Time = 0.15}
	},
	AlSploitClassic = {
		{CFrame = CFrame.new(0.2, 0, -1.3) * CFrame.Angles(math.rad(111), math.rad(111), math.rad(130)), Time = 0.17},
		{CFrame = CFrame.new(0, -0.2, -1.7) * CFrame.Angles(math.rad(30), math.rad(111), math.rad(190)), Time = 0.17}
	},
	AlSploitOld = {
		{CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(220), math.rad(100), math.rad(100)), Time = 0.25},
		{CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), Time = 0.25}
	},
	Neutral = {
		{CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(0), math.rad(0), math.rad(0)), Time = 0.05}
	},
	['PRISMASTRAL'] = {
		{CFrame = CFrame.new(0.7, -0.7, 0.6) * CFrame.Angles(math.rad(-16), math.rad(60), math.rad(-80)), Time = 0.08},
		{CFrame = CFrame.new(0.65, -0.58, 0.8) * CFrame.Angles(math.rad(-5), math.rad(55), math.rad(-90)), Time = 0.08},
		{CFrame = CFrame.new(0.82, -0.88, -0.85) * CFrame.Angles(math.rad(-98), math.rad(60), math.rad(0)), Time = 0.10},
		{CFrame = CFrame.new(0.95, -1.06, -2.25) * CFrame.Angles(math.rad(-179), math.rad(61), math.rad(80)), Time = 0.14}
	},
	['Cat V6'] = {
		{CFrame = CFrame.new(0.63, -0.70, 0.60) * CFrame.Angles(math.rad(-30), math.rad(25), math.rad(-60)), Time = 0.08},
		{CFrame = CFrame.new(0.60, -0.65, 0.65) * CFrame.Angles(math.rad(-38), math.rad(38), math.rad(-80)), Time = 0.07},
		{CFrame = CFrame.new(0.68, -0.75, 0.55) * CFrame.Angles(math.rad(-42), math.rad(55), math.rad(-100)), Time = 0.08},
		{CFrame = CFrame.new(0.65, -0.72, 0.58) * CFrame.Angles(math.rad(-40), math.rad(68), math.rad(-75)), Time = 0.09},
		{CFrame = CFrame.new(0.63, -0.70, 0.60) * CFrame.Angles(math.rad(-30), math.rad(70), math.rad(-70)), Time = 0.12}
	}
}

run(function()
	local NameTags
	local Targets
	local Color
	local Background
	local Stroke
	local DisplayName
	local Health
	local Distance
	local DrawingToggle
	local Scale
	local FontOption
	local Teammates
	local DistanceCheck
	local DistanceLimit
	local Strings, Sizes, Reference = {}, {}, {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	local methodused
	
	-- Get CurrentRoundClient for role detection
	local CurrentRoundClient
	local success, err = pcall(function()
		CurrentRoundClient = require(game.ReplicatedStorage.Modules.CurrentRoundClient)
	end)
	
	-- Helper function to get player role
	local function getPlayerRole(playerName)
		-- First check if player has Gun in Backpack or Character (highest priority)
		local player = playersService:FindFirstChild(playerName)
		if player then
			if player.Backpack:FindFirstChild("Gun") then
				return "Sheriff" -- Player has gun, they're Sheriff
			end
			if player.Character and player.Character:FindFirstChild("Gun") then
				return "Sheriff" -- Player has gun equipped, they're Sheriff
			end
		end
		
		-- Fall back to role data from CurrentRoundClient
		if not CurrentRoundClient then
			return nil
		end
		local playerData = CurrentRoundClient.PlayerData
		if not playerData or next(playerData) == nil then
			local success, latestData = pcall(function()
				return CurrentRoundClient.GetLatestPlayerData()
			end)
			if success and latestData then
				playerData = latestData
			end
		end
		
		if playerData then
			local data = playerData[playerName]
			if data then
				return data.Role
			end
		end
		return nil
	end
	
	-- Helper function to get role-based color
	local function getRoleColor(ent)
		if ent.Player then
			local role = getPlayerRole(ent.Player.Name)
			if role == "Sheriff" or role == "Hero" then
				return Color3.fromRGB(0, 100, 255) -- Blue for Sheriff/Hero (both have gun)
			elseif role == "Murderer" then
				return Color3.fromRGB(255, 0, 0) -- Red for Murderer
			end
		end
		return nil -- Return nil if no special role
	end
	
	-- Helper function to safely get entity color
	local function getSafeEntityColor(ent, fallbackColor)
		if entitylib and entitylib.getEntityColor then
			return entitylib.getEntityColor(ent) or fallbackColor
		end
		return fallbackColor
	end
	
	-- Function to update all nametag colors when roles change
	local function updateAllNametagColors()
		for ent, nametag in Reference do
			local roleColor = getRoleColor(ent)
			local fallbackColor = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
			if methodused == 'Normal' then
				nametag.TextColor3 = roleColor or getSafeEntityColor(ent, fallbackColor)
			elseif methodused == 'Drawing' then
				nametag.Text.Color = roleColor or getSafeEntityColor(ent, fallbackColor)
			end
		end
	end
	
	-- Listen for player data changes (role assignments)
	if CurrentRoundClient and CurrentRoundClient.PlayerDataChanged then
		CurrentRoundClient.PlayerDataChanged.Event:Connect(function()
			if NameTags.Enabled then
				updateAllNametagColors()
			end
		end)
	end
	
	-- Periodic refresh of role data (every 2 seconds) to catch any missed updates
	task.spawn(function()
		while true do
			task.wait(2)
			if NameTags.Enabled then
				updateAllNametagColors()
			end
		end
	end)
	
	local Added = {
		Normal = function(ent)
			if not Targets.Players.Enabled and ent.Player then return end
			if not Targets.NPCs.Enabled and ent.NPC then return end
			if Teammates.Enabled and (not ent.Targetable) and (not ent.Friend) then return end
			if vape.ThreadFix then
				setthreadidentity(8)
			end
	
			local tagText = ""
			if ent.Player and whitelist and whitelist.tag then
				local success, result = pcall(function()
					return whitelist:tag(ent.Player, true, true)
				end)
				tagText = success and result or ""
			end
			Strings[ent] = ent.Player and tagText..(DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
	
			if Health.Enabled then
				local healthColor = Color3.fromHSV(math.clamp(ent.Health / ent.MaxHealth, 0, 1) / 2.5, 0.89, 0.75)
				Strings[ent] = Strings[ent]..' <font color="rgb('..tostring(math.floor(healthColor.R * 255))..','..tostring(math.floor(healthColor.G * 255))..','..tostring(math.floor(healthColor.B * 255))..')">'..math.round(ent.Health)..'</font>'
			end
	
			if Distance.Enabled then
				Strings[ent] = '<font color="rgb(85, 255, 85)">[</font><font color="rgb(255, 255, 255)">%s</font><font color="rgb(85, 255, 85)">]</font> '..Strings[ent]
			end
	
			local nametag = Instance.new('TextLabel')
			nametag.TextSize = 14 * Scale.Value
			nametag.FontFace = FontOption.Value
			local size = getfontbounds(removeTags(Strings[ent]), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
			nametag.Name = ent.Player and ent.Player.Name or ent.Character.Name
			nametag.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
			nametag.AnchorPoint = Vector2.new(0.5, 1)
			nametag.BackgroundColor3 = Color3.new()
			nametag.BackgroundTransparency = Background.Value
			nametag.TextStrokeTransparency = Stroke.Value
			nametag.BorderSizePixel = 0
			nametag.Visible = false
			nametag.Text = Strings[ent]
			-- Check role color first, then fall back to entity color
			local roleColor = getRoleColor(ent)
			nametag.TextColor3 = roleColor or getSafeEntityColor(ent, Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
			nametag.RichText = true
			nametag.Parent = Folder
			-- Add rounded corners
			local uiCorner = Instance.new('UICorner')
			uiCorner.CornerRadius = UDim.new(0, 4)
			uiCorner.Parent = nametag
			Reference[ent] = nametag
		end,
		Drawing = function(ent)
			if not Targets.Players.Enabled and ent.Player then return end
			if not Targets.NPCs.Enabled and ent.NPC then return end
			if Teammates.Enabled and (not ent.Targetable) and (not ent.Friend) then return end
	
			local nametag = {}
			nametag.BG = Drawing.new('Square')
			nametag.BG.Filled = true
			nametag.BG.Transparency = 1 - Background.Value
			nametag.BG.Color = Color3.new()
			nametag.BG.ZIndex = 1
			nametag.Text = Drawing.new('Text')
			nametag.Text.Size = 15 * Scale.Value
			nametag.Text.Font = 0
			nametag.Text.ZIndex = 2
			local tagText = ""
			if ent.Player and whitelist and whitelist.tag then
				local success, result = pcall(function()
					return whitelist:tag(ent.Player, true)
				end)
				tagText = success and result or ""
			end
			Strings[ent] = ent.Player and tagText..(DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
	
			if Health.Enabled then
				Strings[ent] = Strings[ent]..' '..math.round(ent.Health)
			end
	
			if Distance.Enabled then
				Strings[ent] = '[%s] '..Strings[ent]
			end
	
			nametag.Text.Text = Strings[ent]
			-- Check role color first, then fall back to entity color
			local roleColor = getRoleColor(ent)
			nametag.Text.Color = roleColor or getSafeEntityColor(ent, Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
			nametag.BG.Size = Vector2.new(nametag.Text.TextBounds.X + 8, nametag.Text.TextBounds.Y + 7)
			Reference[ent] = nametag
		end
	}
	
	local Removed = {
		Normal = function(ent)
			local v = Reference[ent]
			if v then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				Reference[ent] = nil
				Strings[ent] = nil
				Sizes[ent] = nil
				v:Destroy()
			end
		end,
		Drawing = function(ent)
			local v = Reference[ent]
			if v then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				Reference[ent] = nil
				Strings[ent] = nil
				Sizes[ent] = nil
				for _, obj in v do
					pcall(function()
						obj.Visible = false
						obj:Remove()
					end)
				end
			end
		end
	}
	
	local Updated = {
		Normal = function(ent)
			local nametag = Reference[ent]
			if nametag then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				Sizes[ent] = nil
				local tagText = ""
			if ent.Player and whitelist and whitelist.tag then
				local success, result = pcall(function()
					return whitelist:tag(ent.Player, true, true)
				end)
				tagText = success and result or ""
			end
			Strings[ent] = ent.Player and tagText..(DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
	
				if Health.Enabled then
					local color = Color3.fromHSV(math.clamp(ent.Health / ent.MaxHealth, 0, 1) / 2.5, 0.89, 0.75)
					Strings[ent] = Strings[ent]..' <font color="rgb('..tostring(math.floor(color.R * 255))..','..tostring(math.floor(color.G * 255))..','..tostring(math.floor(color.B * 255))..')">'..math.round(ent.Health)..'</font>'
				end
	
				if Distance.Enabled then
					Strings[ent] = '<font color="rgb(85, 255, 85)">[</font><font color="rgb(255, 255, 255)">%s</font><font color="rgb(85, 255, 85)">]</font> '..Strings[ent]
				end
	
				local size = getfontbounds(removeTags(Strings[ent]), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
				nametag.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
				nametag.Text = Strings[ent]
				-- Check role color first, then fall back to entity color
				local roleColor = getRoleColor(ent)
				nametag.TextColor3 = roleColor or getSafeEntityColor(ent, Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
			end
		end,
		Drawing = function(ent)
			local nametag = Reference[ent]
			if nametag then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				Sizes[ent] = nil
				Strings[ent] = ent.Player and whitelist:tag(ent.Player, true)..(DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
	
				if Health.Enabled then
					Strings[ent] = Strings[ent]..' '..math.round(ent.Health)
				end
	
				if Distance.Enabled then
					Strings[ent] = '[%s] '..Strings[ent]
					local isAlive = entitylib and entitylib.isAlive
					local character = entitylib and entitylib.character
					nametag.Text.Text = isAlive and character and character.RootPart and string.format(Strings[ent], math.floor((character.RootPart.Position - ent.RootPart.Position).Magnitude)) or Strings[ent]
				else
					nametag.Text.Text = Strings[ent]
				end
	
				nametag.BG.Size = Vector2.new(nametag.Text.TextBounds.X + 8, nametag.Text.TextBounds.Y + 7)
				-- Check role color first, then fall back to entity color
				local roleColor = getRoleColor(ent)
				nametag.Text.Color = roleColor or getSafeEntityColor(ent, Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
			end
		end
	}
	
	local ColorFunc = {
		Normal = function(hue, sat, val)
			local color = Color3.fromHSV(hue, sat, val)
			for i, v in Reference do
				-- Check role color first, then fall back to entity color or slider color
				local roleColor = getRoleColor(i)
				v.TextColor3 = roleColor or getSafeEntityColor(i, color)
			end
		end,
		Drawing = function(hue, sat, val)
			local color = Color3.fromHSV(hue, sat, val)
			for i, v in Reference do
				-- Check role color first, then fall back to entity color or slider color
				local roleColor = getRoleColor(i)
				v.Text.Color = roleColor or getSafeEntityColor(i, color)
			end
		end
	}
	
	local Loop = {
		Normal = function()
			for ent, nametag in Reference do
				if DistanceCheck.Enabled then
					local isAlive = entitylib and entitylib.isAlive
					local character = entitylib and entitylib.character
					local distance = isAlive and character and character.RootPart and (character.RootPart.Position - ent.RootPart.Position).Magnitude or math.huge
					if distance < DistanceLimit.ValueMin or distance > DistanceLimit.ValueMax then
						nametag.Visible = false
						continue
					end
				end
	
				local headPos, headVis = gameCamera:WorldToViewportPoint(ent.RootPart.Position + Vector3.new(0, ent.HipHeight + 1, 0))
				nametag.Visible = headVis
				if not headVis then
					continue
				end
	
				if Distance.Enabled then
					local isAlive = entitylib and entitylib.isAlive
					local character = entitylib and entitylib.character
					local mag = isAlive and character and character.RootPart and math.floor((character.RootPart.Position - ent.RootPart.Position).Magnitude) or 0
					if Sizes[ent] ~= mag then
						nametag.Text = string.format(Strings[ent], mag)
						local ize = getfontbounds(removeTags(nametag.Text), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
						nametag.Size = UDim2.fromOffset(ize.X + 8, ize.Y + 7)
						Sizes[ent] = mag
					end
				end
				nametag.Position = UDim2.fromOffset(headPos.X, headPos.Y)
			end
		end,
		Drawing = function()
			for ent, nametag in Reference do
				if DistanceCheck.Enabled then
					local isAlive = entitylib and entitylib.isAlive
					local character = entitylib and entitylib.character
					local distance = isAlive and character and character.RootPart and (character.RootPart.Position - ent.RootPart.Position).Magnitude or math.huge
					if distance < DistanceLimit.ValueMin or distance > DistanceLimit.ValueMax then
						nametag.Text.Visible = false
						nametag.BG.Visible = false
						continue
					end
				end
	
				local headPos, headVis = gameCamera:WorldToViewportPoint(ent.RootPart.Position + Vector3.new(0, ent.HipHeight + 1, 0))
				nametag.Text.Visible = headVis
				nametag.BG.Visible = headVis
				if not headVis then
					continue
				end
	
				if Distance.Enabled then
					local isAlive = entitylib and entitylib.isAlive
					local character = entitylib and entitylib.character
					local mag = isAlive and character and character.RootPart and math.floor((character.RootPart.Position - ent.RootPart.Position).Magnitude) or 0
					if Sizes[ent] ~= mag then
						nametag.Text.Text = string.format(Strings[ent], mag)
						nametag.BG.Size = Vector2.new(nametag.Text.TextBounds.X + 8, nametag.Text.TextBounds.Y + 7)
						Sizes[ent] = mag
					end
				end
				nametag.BG.Position = Vector2.new(headPos.X - (nametag.BG.Size.X / 2), headPos.Y - nametag.BG.Size.Y)
				nametag.Text.Position = nametag.BG.Position + Vector2.new(4, 3)
			end
		end
	}
	
	NameTags = vape.Categories.Render:CreateModule({
		Name = 'NameTags',
		Function = function(callback)
			if callback then
				-- Check if entitylib is available
				if not entitylib or not entitylib.Events or not entitylib.List then
					warn("NameTags: entitylib not available")
					return
				end
				
				methodused = DrawingToggle.Enabled and 'Drawing' or 'Normal'
				if Removed[methodused] then
					NameTags:Clean(entitylib.Events.EntityRemoved:Connect(Removed[methodused]))
				end
				if Added[methodused] then
					for _, v in entitylib.List do
						if Reference[v] then
							Removed[methodused](v)
						end
						Added[methodused](v)
					end
					NameTags:Clean(entitylib.Events.EntityAdded:Connect(function(ent)
						if Reference[ent] then
							Removed[methodused](ent)
						end
						Added[methodused](ent)
					end))
				end
				if Updated[methodused] then
					NameTags:Clean(entitylib.Events.EntityUpdated:Connect(Updated[methodused]))
					for _, v in entitylib.List do
						Updated[methodused](v)
					end
				end
				if ColorFunc[methodused] then
					NameTags:Clean(vape.Categories.Friends.ColorUpdate.Event:Connect(function()
						ColorFunc[methodused](Color.Hue, Color.Sat, Color.Value)
					end))
				end
				if Loop[methodused] then
					NameTags:Clean(runService.RenderStepped:Connect(Loop[methodused]))
				end
			else
				if Removed[methodused] then
					for i in Reference do
						Removed[methodused](i)
					end
				end
			end
		end,
		Tooltip = 'Renders nametags on entities through walls.'
	})
	Targets = NameTags:CreateTargets({
		Players = true,
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end
	})
	FontOption = NameTags:CreateFont({
		Name = 'Font',
		Blacklist = 'Arial',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end
	})
	Color = NameTags:CreateColorSlider({
		Name = 'Player Color',
		Function = function(hue, sat, val)
			if NameTags.Enabled and ColorFunc[methodused] then
				ColorFunc[methodused](hue, sat, val)
			end
		end
	})
	Scale = NameTags:CreateSlider({
		Name = 'Scale',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end,
		Default = 1,
		Min = 0.1,
		Max = 1.5,
		Decimal = 10
	})
	Background = NameTags:CreateSlider({
		Name = 'Transparency',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end,
		Default = 0.5,
		Min = 0,
		Max = 1,
		Decimal = 10
	})
	Stroke = NameTags:CreateSlider({
		Name = 'Stroke Transparency',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end,
		Default = 1,
		Min = 0,
		Max = 1,
		Decimal = 10
	})
	Health = NameTags:CreateToggle({
		Name = 'Health',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end
	})
	Distance = NameTags:CreateToggle({
		Name = 'Distance',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end
	})
	DisplayName = NameTags:CreateToggle({
		Name = 'Use Displayname',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end,
		Default = true
	})
	Teammates = NameTags:CreateToggle({
		Name = 'Priority Only',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end,
		Default = true,
		Tooltip = 'Hides teammates & non targetable entities'
	})
	DrawingToggle = NameTags:CreateToggle({
		Name = 'Drawing',
		Function = function()
			if NameTags.Enabled then
				NameTags:Toggle()
				NameTags:Toggle()
			end
		end
	})
	DistanceCheck = NameTags:CreateToggle({
		Name = 'Distance Check',
		Function = function(callback)
			DistanceLimit.Object.Visible = callback
		end
	})
	DistanceLimit = NameTags:CreateTwoSlider({
		Name = 'Player Distance',
		Min = 0,
		Max = 256,
		DefaultMin = 0,
		DefaultMax = 64,
		Darker = true,
		Visible = false
	})
end)

run(function()
	local GunESP
	local GunColor
	local GunBackground
	local GunStroke
	local GunScale
	local GunFontOption
	local GunDrawingToggle
	local GunStrings, GunSizes, GunReference = {}, {}, {}
	local GunFolder = Instance.new('Folder')
	GunFolder.Parent = vape.gui
	local GunMethodUsed
	
	local function getGunName(part)
		if part.Name:find("Gun") then
			return "Gun"
		elseif part.Name:find("Knife") then
			return "Knife"
		end
		return part.Name
	end
	
	local function isDroppedWeapon(part)
		-- Only detect parts named exactly "GunDrop"
		if part:IsA('Part') or part:IsA('MeshPart') then
			if part.Name == "GunDrop" then
				return true
			end
		end
		return false
	end
	
	local GunAdded = {
		Normal = function(part)
			if not isDroppedWeapon(part) then return end
			if vape.ThreadFix then
				setthreadidentity(8)
			end
			
			local gunName = getGunName(part)
			GunStrings[part] = gunName
			
			local esp = Instance.new('TextLabel')
			esp.TextSize = 14 * GunScale.Value
			esp.FontFace = GunFontOption.Value
			local size = getfontbounds(GunStrings[part], esp.TextSize, esp.FontFace, Vector2.new(100000, 100000))
			esp.Name = gunName
			esp.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
			esp.AnchorPoint = Vector2.new(0.5, 1)
			esp.BackgroundColor3 = Color3.new()
			esp.BackgroundTransparency = GunBackground.Value
			esp.TextStrokeTransparency = GunStroke.Value
			esp.BorderSizePixel = 0
			esp.Visible = false
			esp.Text = GunStrings[part]
			esp.TextColor3 = Color3.fromHSV(GunColor.Hue, GunColor.Sat, GunColor.Value)
			esp.RichText = true
			esp.Parent = GunFolder
			
			local uiCorner = Instance.new('UICorner')
			uiCorner.CornerRadius = UDim.new(0, 4)
			uiCorner.Parent = esp
			
			GunReference[part] = esp
		end,
		Drawing = function(part)
			if not isDroppedWeapon(part) then return end
			
			local esp = {}
			esp.BG = Drawing.new('Square')
			esp.BG.Filled = true
			esp.BG.Transparency = 1 - GunBackground.Value
			esp.BG.Color = Color3.new()
			esp.BG.ZIndex = 1
			esp.Text = Drawing.new('Text')
			esp.Text.Size = 15 * GunScale.Value
			esp.Text.Font = 0
			esp.Text.ZIndex = 2
			
			local gunName = getGunName(part)
			GunStrings[part] = gunName
			esp.Text.Text = GunStrings[part]
			esp.Text.Color = Color3.fromHSV(GunColor.Hue, GunColor.Sat, GunColor.Value)
			esp.BG.Size = Vector2.new(esp.Text.TextBounds.X + 8, esp.Text.TextBounds.Y + 7)
			GunReference[part] = esp
		end
	}
	
	local GunRemoved = {
		Normal = function(part)
			local v = GunReference[part]
			if v then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				GunReference[part] = nil
				GunStrings[part] = nil
				GunSizes[part] = nil
				v:Destroy()
			end
		end,
		Drawing = function(part)
			local v = GunReference[part]
			if v then
				if vape.ThreadFix then
					setthreadidentity(8)
				end
				GunReference[part] = nil
				GunStrings[part] = nil
				GunSizes[part] = nil
				for _, obj in v do
					pcall(function()
						obj.Visible = false
						obj:Remove()
					end)
				end
			end
		end
	}
	
	local GunLoop = {
		Normal = function()
			for part, esp in GunReference do
				if not part.Parent then
					esp.Visible = false
					continue
				end
				
				local headPos, headVis = gameCamera:WorldToViewportPoint(part.Position + Vector3.new(0, 2, 0))
				esp.Visible = headVis
				if not headVis then
					continue
				end
				
				esp.Position = UDim2.fromOffset(headPos.X, headPos.Y)
			end
		end,
		Drawing = function()
			for part, esp in GunReference do
				if not part.Parent then
					esp.Text.Visible = false
					esp.BG.Visible = false
					continue
				end
				
				local headPos, headVis = gameCamera:WorldToViewportPoint(part.Position + Vector3.new(0, 2, 0))
				esp.Text.Visible = headVis
				esp.BG.Visible = headVis
				if not headVis then
					continue
				end
				
				esp.BG.Position = Vector2.new(headPos.X - (esp.BG.Size.X / 2), headPos.Y - esp.BG.Size.Y)
				esp.Text.Position = esp.BG.Position + Vector2.new(4, 3)
			end
		end
	}
	
	local GunColorFunc = {
		Normal = function(hue, sat, val)
			local color = Color3.fromHSV(hue, sat, val)
			for _, v in GunReference do
				v.TextColor3 = color
			end
		end,
		Drawing = function(hue, sat, val)
			local color = Color3.fromHSV(hue, sat, val)
			for _, v in GunReference do
				v.Text.Color = color
			end
		end
	}
	
	GunESP = vape.Categories.Render:CreateModule({
		Name = 'GunESP',
		Function = function(callback)
			if callback then
				GunMethodUsed = GunDrawingToggle.Enabled and 'Drawing' or 'Normal'
				
				-- Scan for existing dropped guns (Parts/MeshParts with Gun/Knife in name)
				for _, obj in workspace:GetDescendants() do
					if isDroppedWeapon(obj) then
						if GunReference[obj] then
							GunRemoved[GunMethodUsed](obj)
						end
						GunAdded[GunMethodUsed](obj)
					end
				end
				
				-- Listen for new descendants in workspace
				GunESP:Clean(workspace.DescendantAdded:Connect(function(child)
					if isDroppedWeapon(child) then
						-- Notify when gun is dropped
						notif('GunESP', 'Gun dropped!', 3)
						if GunReference[child] then
							GunRemoved[GunMethodUsed](child)
						end
						GunAdded[GunMethodUsed](child)
					end
				end))
				
				-- Listen for descendants being removed
				GunESP:Clean(workspace.DescendantRemoving:Connect(function(child)
					if GunReference[child] then
						GunRemoved[GunMethodUsed](child)
					end
				end))
				
				if GunColorFunc[GunMethodUsed] then
					GunESP:Clean(vape.Categories.Friends.ColorUpdate.Event:Connect(function()
						GunColorFunc[GunMethodUsed](GunColor.Hue, GunColor.Sat, GunColor.Value)
					end))
				end
				
				if GunLoop[GunMethodUsed] then
					GunESP:Clean(runService.RenderStepped:Connect(GunLoop[GunMethodUsed]))
				end
			else
				if GunRemoved[GunMethodUsed] then
					for part in GunReference do
						GunRemoved[GunMethodUsed](part)
					end
				end
			end
		end,
		Tooltip = 'Shows ESP for dropped guns on the ground.'
	})
	
	GunFontOption = GunESP:CreateFont({
		Name = 'Font',
		Blacklist = 'Arial',
		Function = function()
			if GunESP.Enabled then
				GunESP:Toggle()
				GunESP:Toggle()
			end
		end
	})
	
	GunColor = GunESP:CreateColorSlider({
		Name = 'Gun Color',
		Function = function(hue, sat, val)
			if GunESP.Enabled and GunColorFunc[GunMethodUsed] then
				GunColorFunc[GunMethodUsed](hue, sat, val)
			end
		end
	})
	
	GunScale = GunESP:CreateSlider({
		Name = 'Scale',
		Function = function()
			if GunESP.Enabled then
				GunESP:Toggle()
				GunESP:Toggle()
			end
		end,
		Default = 1,
		Min = 0.1,
		Max = 1.5,
		Decimal = 10
	})
	
	GunBackground = GunESP:CreateSlider({
		Name = 'Transparency',
		Function = function()
			if GunESP.Enabled then
				GunESP:Toggle()
				GunESP:Toggle()
			end
		end,
		Default = 0.5,
		Min = 0,
		Max = 1,
		Decimal = 10
	})
	
	GunStroke = GunESP:CreateSlider({
		Name = 'Stroke Transparency',
		Function = function()
			if GunESP.Enabled then
				GunESP:Toggle()
				GunESP:Toggle()
			end
		end,
		Default = 1,
		Min = 0,
		Max = 1,
		Decimal = 10
	})
	
	GunDrawingToggle = GunESP:CreateToggle({
		Name = 'Drawing',
		Function = function()
			if GunESP.Enabled then
				GunESP:Toggle()
				GunESP:Toggle()
			end
		end
	})
end)

run(function()
	local MouseTP
	local Mode
	local MovementMode
	local Length
	local Delay
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true
	
	local function getWaypointInMouse()
		local obj, dist, location = nil, math.huge, inputService:GetMouseLocation()
	
		for _, tag in WaypointFolder:GetChildren() do
			local position, vis = gameCamera:WorldToViewportPoint(tag.StudsOffsetWorldSpace)
			if not vis then
				continue
			end
	
			local mag = (location - Vector2.new(position.x, position.y)).Magnitude
			if mag < dist then
				obj, dist = tag, mag
			end
		end
	
		return obj
	end
	
	local function getGunDrop()
		for _, obj in workspace:GetDescendants() do
			if obj.Name == "GunDrop" and (obj:IsA('Part') or obj:IsA('MeshPart')) then
				return obj
			end
		end
		return nil
	end
	
	MouseTP = vape.Categories.Blatant:CreateModule({
		Name = 'MouseTP',
		Function = function(callback)
			if callback then
				local position
				if Mode.Value == 'Mouse' then
					local ray = cloneref(lplr:GetMouse()).UnitRay
					rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
					ray = workspace:Raycast(ray.Origin, ray.Direction * 10000, rayCheck)
					position = ray and ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
				elseif Mode.Value == 'Waypoint' then
					local waypoint = getWaypointInMouse()
					position = waypoint and waypoint.StudsOffsetWorldSpace
				elseif Mode.Value == 'Gun' then
					local gunDrop = getGunDrop()
					position = gunDrop and gunDrop.Position
				else
					local entity = entitylib.EntityMouse({
						Range = math.huge,
						Part = 'RootPart',
						Players = true
					})
	
					position = entity and entity.RootPart.Position
				end
	
				if not position then
					notif('MouseTP', 'No position found.', 5)
					MouseTP:Toggle()
					return
				end
	
				if MovementMode.Value ~= 'Lerp' then
					MouseTP:Toggle()
	
					if entitylib.isAlive then
						if MovementMode.Value == 'Motor' then
							motorMove(entitylib.character.RootPart, CFrame.lookAlong(position, entitylib.character.RootPart.CFrame.LookVector))
						else
							entitylib.character.RootPart.CFrame = CFrame.lookAlong(position, entitylib.character.RootPart.CFrame.LookVector)
						end
					end
				else
					MouseTP:Clean(runService.Heartbeat:Connect(function()
						if entitylib.isAlive then
							entitylib.character.RootPart.AssemblyLinearVelocity = Vector3.zero
						end
					end))
	
					repeat
						if entitylib.isAlive then
							local direction = CFrame.lookAt(entitylib.character.RootPart.Position, position).LookVector * math.min((entitylib.character.RootPart.Position - position).Magnitude, Length.Value)
							entitylib.character.RootPart.CFrame += direction
							if (entitylib.character.RootPart.Position - position).Magnitude < 3 and MouseTP.Enabled then
								MouseTP:Toggle()
							end
						elseif MouseTP.Enabled then
							MouseTP:Toggle()
							notif('MouseTP', 'Character missing', 5, 'warning')
						end
	
						task.wait(Delay.Value)
					until not MouseTP.Enabled
				end
			end
		end,
		Tooltip = 'Teleports to a selected position.'
	})
	Mode = MouseTP:CreateDropdown({
		Name = 'Mode',
		List = {'Mouse', 'Player', 'Waypoint', 'Gun'}
	})
	MovementMode = MouseTP:CreateDropdown({
		Name = 'Movement',
		List = {'CFrame', 'Motor', 'Lerp'},
		Function = function(val)
			Length.Object.Visible = val == 'Lerp'
			Delay.Object.Visible = val == 'Lerp'
		end
	})
	Length = MouseTP:CreateSlider({
		Name = 'Length',
		Min = 0,
		Max = 150,
		Darker = true,
		Visible = false,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	Delay = MouseTP:CreateSlider({
		Name = 'Delay',
		Min = 0,
		Max = 1,
		Decimal = 100,
		Darker = true,
		Visible = false,
		Suffix = function(val)
			return val == 1 and 'second' or 'seconds'
		end
	})
end)

run(function()
	local SilentAim
	local SilentAimEnabled
	local SilentAimFOV
	local SilentAimSmoothness
	local SilentAimTargetPart
	local SilentAimPrediction
	local SilentAimVisibleCheck
	local SilentAimTarget
	
	local function getClosestTarget()
		if not entitylib or not entitylib.List then
			return nil
		end
		
		local closest = nil
		local closestDist = math.huge
		local mousePos = inputService:GetMouseLocation()
		
		for _, ent in entitylib.List do
			if not ent.Player then continue end
			if not ent.Targetable and ent.Friend then continue end
			if not ent.Character then continue end
			if not ent.Character:FindFirstChild(SilentAimTargetPart.Value) then continue end
			
			local part = ent.Character[SilentAimTargetPart.Value]
			local pos, onScreen = gameCamera:WorldToViewportPoint(part.Position)
			if not onScreen then continue end
			
			if SilentAimVisibleCheck.Enabled then
				local ray = workspace:Raycast(gameCamera.CFrame.Position, part.Position - gameCamera.CFrame.Position, RaycastParams.new({FilterDescendantsInstances = {lplr.Character}}))
				if ray and ray.Instance ~= part then continue end
			end
			
			local dist = (Vector2.new(pos.X, pos.Y) - mousePos).Magnitude
			if dist < SilentAimFOV.Value and dist < closestDist then
				closest = ent
				closestDist = dist
			end
		end
		
		return closest
	end
	
	SilentAim = vape.Categories.Combat:CreateModule({
		Name = 'SilentAim',
		Function = function(callback)
			if callback then
				SilentAim:Clean(runService.RenderStepped:Connect(function()
					if not entitylib or not entitylib.isAlive then
						SilentAimTarget = nil
						return
					end
					
					-- Check if player has gun (Sheriff check)
					local hasGun = lplr.Backpack:FindFirstChild("Gun") or (lplr.Character and lplr.Character:FindFirstChild("Gun"))
					if not hasGun then
						SilentAimTarget = nil
						return
					end
					
					local target = getClosestTarget()
					if not target then
						SilentAimTarget = nil
						return
					end
					
					SilentAimTarget = target
					
					if SilentAimPrediction.Enabled and prediction then
						local targetPart = target.Character[SilentAimTargetPart.Value]
						local targetVelocity = target.Character.HumanoidRootPart and target.Character.HumanoidRootPart.Velocity or Vector3.zero
						local predictedPos = prediction.SolveTrajectory(
							gameCamera.CFrame.Position,
							200, -- projectile speed
							0, -- gravity
							targetPart.Position,
							targetVelocity,
							nil, nil, nil, nil
						)
						if predictedPos then
							SilentAimTarget.PredictedPosition = predictedPos
						else
							SilentAimTarget.PredictedPosition = targetPart.Position
						end
					else
						SilentAimTarget.PredictedPosition = target.Character[SilentAimTargetPart.Value].Position
					end
				end))
			else
				SilentAimTarget = nil
			end
		end,
		Tooltip = 'Silent aim with prediction for Sheriff gun.'
	})
	
	SilentAimEnabled = SilentAim:CreateToggle({
		Name = 'Enabled',
		Function = function()
			-- Toggle handled by main function
		end,
		Default = true
	})
	
	SilentAimFOV = SilentAim:CreateSlider({
		Name = 'FOV',
		Function = function()
			-- Dynamic update
		end,
		Min = 10,
		Max = 360,
		Default = 100
	})
	
	SilentAimSmoothness = SilentAim:CreateSlider({
		Name = 'Smoothness',
		Function = function()
			-- Dynamic update
		end,
		Min = 0,
		Max = 1,
		Decimal = 100,
		Default = 0.1
	})
	
	SilentAimTargetPart = SilentAim:CreateDropdown({
		Name = 'Target Part',
		List = {'Head', 'HumanoidRootPart', 'Torso', 'LeftArm', 'RightArm', 'LeftLeg', 'RightLeg'}
	})
	
	SilentAimPrediction = SilentAim:CreateToggle({
		Name = 'Prediction',
		Function = function()
			-- Dynamic update
		end,
		Default = true
	})
	
	SilentAimVisibleCheck = SilentAim:CreateToggle({
		Name = 'Visible Check',
		Function = function()
			-- Dynamic update
		end,
		Default = true
	})
	
	-- Hook mouse UnitRay for silent aim
	local mouse = lplr:GetMouse()
	local oldUnitRay = mouse.UnitRay
	
	getfenv().getmetatable(mouse).__namecall = newcclosure(function(self, ...)
		local method = getnamecallmethod()
		if method == "UnitRay" and SilentAimEnabled.Enabled and SilentAimTarget and SilentAimTarget.PredictedPosition then
			local origin = gameCamera.CFrame.Position
			local direction = (SilentAimTarget.PredictedPosition - origin).Unit
			return Ray.new(origin, direction)
		end
		return oldUnitRay(self, ...)
	end)
	
	SilentAim:Clean(function()
		getfenv().getmetatable(mouse).__namecall = oldUnitRay
	end)
end)
