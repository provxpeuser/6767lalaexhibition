--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.
--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.
repeat task.wait() until game:IsLoaded()
if shared.vape then
	shared.VapeReloading = true
	pcall(function() shared.vape:Uninject() end)
	shared.VapeReloading = nil
end
shared.VapeUninjected = nil
shared.ExhibitionLoadedOnce = true

local vape
local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Vape', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
local queue_on_teleport = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport) or function() end
local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local cloneref = cloneref or function(obj)
	return obj
end
local playersService = cloneref(game:GetService('Players'))

local function downloadFile(path, func)
	if not isfile(path) then
		local commit = isfile('exhibition/profiles/commit.txt') and readfile('exhibition/profiles/commit.txt') or 'main'
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..commit..'/'..select(1, path:gsub('exhibition/', '')), true)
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

local function finishLoading()
	vape.Init = nil
	local loadSuccess, loadError = pcall(function()
		vape:Load()
	end)
	if not loadSuccess then
		pcall(function()
			vape:CreateNotification('Vape', 'Failed to load profile: '..tostring(loadError), 10, 'alert')
		end)
	end
	task.spawn(function()
		repeat
			vape:Save()
			task.wait(10)
		until not vape.Loaded
	end)

	local function queueExhibitionTeleport(force)
		if shared.VapeIndependent or shared.VapeUninjected then return end
		if not force and shared.VapeTeleportQueued then return end
		shared.VapeTeleportQueued = true
		local commit = isfile('exhibition/profiles/commit.txt') and readfile('exhibition/profiles/commit.txt') or 'main'
		local teleportScript = [[
			shared.VapeTeleportQueued = nil
			if shared.VapeUninjected or shared.VapeIndependent then return end
			local loadKey = game.JobId ~= '' and game.JobId or tostring(game.PlaceId)
			if shared.VapeAutoloadJob == loadKey then return end
			shared.VapeAutoloadJob = loadKey
			shared.vapereload = true
			local ok = pcall(function()
				local loader
				if isfile('exhibition/loader.lua') then
					loader = readfile('exhibition/loader.lua')
				end
				if not loader then
					loader = game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..COMMIT..'/loader.lua', true)
				end
				loadstring(loader, 'loader')()
			end)
			if not ok then
				pcall(function()
					local src
					if isfile('exhibition/main.lua') then
						src = readfile('exhibition/main.lua')
					else
						src = game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..COMMIT..'/main.lua', true)
					end
					loadstring(src, 'main')()
				end)
			end
		]]
		teleportScript = teleportScript:gsub('COMMIT', commit)
		if shared.VapeDeveloper then
			teleportScript = 'shared.VapeDeveloper = true\n'..teleportScript
		end
		if shared.VapeCustomProfile then
			teleportScript = 'shared.VapeCustomProfile = "'..shared.VapeCustomProfile..'"\n'..teleportScript
		end
		pcall(function() vape:Save() end)
		pcall(queue_on_teleport, teleportScript)
	end

	vape:Clean(playersService.LocalPlayer.OnTeleport:Connect(function(teleportState)
		if teleportState == Enum.TeleportState.Started then
			-- clear stale guard so a queued script that never ran doesn't block the next teleport
			shared.VapeTeleportQueued = nil
			queueExhibitionTeleport(true)
		end
	end))

	if not shared.vapereload then
		if type(vape.Categories) ~= 'table' then return end

		local bindIndicator = true
		local guiSettings = type(vape.Settings) == 'table' and vape.Settings.GUI or nil
		if type(guiSettings) == 'table' and type(guiSettings.Options) == 'table' then
			bindIndicator = guiSettings.Options['GUI bind indicator'] and guiSettings.Options['GUI bind indicator'].Enabled ~= false
		elseif type(vape.Categories.Main) == 'table' and type(vape.Categories.Main.Options) == 'table' then
			local option = vape.Categories.Main.Options['GUI bind indicator']
			bindIndicator = option and option.Enabled ~= false or false
		end

		if bindIndicator then
			local message = 'GUI loaded successfully'
			if vape.VapeButton then
				message = 'Press the button in the top right to open GUI'
			else
				local keys = type(vape.Keybind) == 'table' and vape.Keybind or nil
				if not keys and vape.GUIBind and type(vape.GUIBind.Keys) == 'table' then
					keys = vape.GUIBind.Keys
				end
				if type(keys) == 'table' and #keys > 0 then
					message = 'Press '..table.concat(keys, ' + '):upper()..' to open GUI'
				end
			end
			pcall(function()
				vape:CreateNotification('Finished Loading', message, 5)
			end)
		end
	end
end

if not isfile('exhibition/profiles/gui.txt') then
	writefile('exhibition/profiles/gui.txt', 'new')
end
local gui = 'new'--readfile('exhibition/profiles/gui.txt')

if not isfolder('exhibition/assets/'..gui) then
	makefolder('exhibition/assets/'..gui)
end

local launchArgs = {...}
local function runMain(setStatus)
	if setStatus then setStatus('Starting Exhibition...') end
	vape = loadstring(downloadFile('exhibition/guis/'..gui..'.lua'), 'gui')()
	shared.vape = vape

	if not shared.VapeIndependent then
		loadstring(downloadFile('exhibition/games/universal.lua'), 'universal')()
		if isfile('exhibition/games/'..game.PlaceId..'.lua') then
			loadstring(readfile('exhibition/games/'..game.PlaceId..'.lua'), tostring(game.PlaceId))(table.unpack(launchArgs))
		else
			if not shared.VapeDeveloper then
				local commit = isfile('exhibition/profiles/commit.txt') and readfile('exhibition/profiles/commit.txt') or 'main'
				local suc, res = pcall(function()
					return game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..commit..'/games/'..game.PlaceId..'.lua', true)
				end)
				if suc and res ~= '404: Not Found' then
					loadstring(downloadFile('exhibition/games/'..game.PlaceId..'.lua'), tostring(game.PlaceId))(table.unpack(launchArgs))
				end
			end
		end
		finishLoading()
		shared.vapereload = nil
	else
		vape.Init = finishLoading
		return vape
	end
end

if not shared.vapereload and not shared.VapeIndependent then
	local ok, Launcher = pcall(function()
		return loadstring(downloadFile('exhibition/guis/launcher.lua'), 'launcher')()
	end)
	if ok and type(Launcher) == 'table' and type(Launcher.Show) == 'function' then
		Launcher.Show({
			Title = 'Exhibition',
			LaunchText = 'Launch Exhibition',
			StartingText = 'Starting Exhibition...',
			OnLaunch = function(ctx)
				runMain(ctx and ctx.setStatus)
			end,
		})
	else
		return runMain()
	end
else
	return runMain()
end