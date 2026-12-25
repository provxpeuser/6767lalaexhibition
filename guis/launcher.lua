-- Launcher UI for Exhibition
-- Displays a minimal launcher window on initial load with a searchable Configs browser
-- and a loading state when starting. Skipped automatically on teleport reloads.

local Players = game:GetService('Players')
local TweenService = game:GetService('TweenService')
local RunService = game:GetService('RunService')
local HttpService = game:GetService('HttpService')
local UserInputService = game:GetService('UserInputService')
local CoreGui = game:GetService('CoreGui')

local function safeFn(fn, fallback)
	return type(fn) == 'function' and fn or fallback
end

local isfolder = safeFn(isfolder, function() return false end)
local makefolder = safeFn(makefolder, function() end)
local readfile = safeFn(readfile, function() return '' end)
local writefile = safeFn(writefile, function() end)
local isfile = safeFn(isfile, function(path)
	local ok, res = pcall(readfile, path)
	return ok and res ~= nil and res ~= ''
end)
local listfiles = safeFn(listfiles, function() return {} end)
local setclipboard = safeFn(setclipboard, nil)
local gethui = safeFn(gethui, nil)

local CONFIG_REPO_OWNER = 'provxpeuser'
local CONFIG_REPO_NAME = 'exhibitionconfigs'
local CONFIG_API_URL = 'https://api.github.com/repos/' .. CONFIG_REPO_OWNER .. '/' .. CONFIG_REPO_NAME .. '/contents'
local CONFIG_RAW_BASE = 'https://raw.githubusercontent.com/' .. CONFIG_REPO_OWNER .. '/' .. CONFIG_REPO_NAME .. '/main/'
local CONFIG_SUFFIX = '6872274481'

local UPDATE_REPO_OWNER = 'provxpeuser'
local UPDATE_REPO_NAME = '6767lalaexhibition'
local UPDATE_REPO_URL = 'https://github.com/' .. UPDATE_REPO_OWNER .. '/' .. UPDATE_REPO_NAME
local UPDATE_API_BASE = 'https://api.github.com/repos/' .. UPDATE_REPO_OWNER .. '/' .. UPDATE_REPO_NAME
local UPDATE_FOLDERS = {'games', 'guis'}
local COMMIT_PATH = 'exhibition/profiles/commit.txt'

local PROFILES_DIR = 'exhibition/profiles'
local LAUNCHER_SETTINGS_PATH = 'exhibition/profiles/launcher.json'

local COLORS = {
	Bg = Color3.fromRGB(11, 13, 16),
	Panel = Color3.fromRGB(14, 17, 21),
	Header = Color3.fromRGB(18, 21, 26),
	RowAlt = Color3.fromRGB(15, 18, 22),
	RowSelected = Color3.fromRGB(30, 44, 66),
	RowHover = Color3.fromRGB(22, 26, 33),
	Border = Color3.fromRGB(38, 43, 52),
	InputBorder = Color3.fromRGB(52, 59, 70),
	InputFocus = Color3.fromRGB(118, 152, 212),
	ButtonOutline = Color3.fromRGB(112, 122, 138),
	ButtonDark = Color3.fromRGB(22, 26, 32),
	ButtonDarkHover = Color3.fromRGB(30, 35, 43),
	Divider = Color3.fromRGB(36, 40, 48),
	Primary = Color3.fromRGB(168, 200, 250),
	PrimaryHover = Color3.fromRGB(184, 212, 255),
	PrimaryLoading = Color3.fromRGB(122, 148, 192),
	PrimaryText = Color3.fromRGB(11, 14, 20),
	PrimaryTextLoading = Color3.fromRGB(148, 162, 184),
	Text = Color3.fromRGB(240, 243, 248),
	Muted = Color3.fromRGB(152, 160, 172),
	Dim = Color3.fromRGB(118, 126, 138),
}

local function addCorner(parent, radius)
	local c = Instance.new('UICorner')
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function addStroke(parent, color, thickness)
	local s = Instance.new('UIStroke')
	s.Color = color
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function makeDraggable(frame, handle)
	local dragging = false
	local dragStart
	local startPos

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local function getGuiParent()
	if gethui then
		local ok, res = pcall(gethui)
		if ok and res then return res end
	end
	local ok = pcall(function()
		return CoreGui:GetChildren()
	end)
	if ok then
		return CoreGui
	end
	return Players.LocalPlayer:WaitForChild('PlayerGui')
end

local function loadLauncherSettings()
	if isfile(LAUNCHER_SETTINGS_PATH) then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile(LAUNCHER_SETTINGS_PATH))
		end)
		if ok and type(data) == 'table' then
			return data
		end
	end
	return {}
end

local function saveLauncherSettings(data)
	pcall(function()
		if not isfolder('exhibition') then makefolder('exhibition') end
		if not isfolder(PROFILES_DIR) then makefolder(PROFILES_DIR) end
		writefile(LAUNCHER_SETTINGS_PATH, HttpService:JSONEncode(data))
	end)
end

local function fetchUrl(url)
	local ok, res = pcall(function()
		return game:HttpGet(url, true)
	end)
	if ok and type(res) == 'string' and res ~= '' and res ~= '404: Not Found' then
		return true, res
	end
	return false, res
end

local function appendConfigSuffix(fileName)
	local base, ext = tostring(fileName):match('^(.-)(%.[^%.]+)$')
	if not base or base == '' then
		base = tostring(fileName)
		ext = '.txt'
	end
	if base:sub(-#CONFIG_SUFFIX) ~= CONFIG_SUFFIX then
		base = base .. CONFIG_SUFFIX
	end
	return base .. ext, base
end

local function ensureDir(path)
	local parts = {}
	for seg in tostring(path):gmatch('[^/\\]+') do
		table.insert(parts, seg)
		local current = table.concat(parts, '/')
		if not isfolder(current) then
			pcall(makefolder, current)
		end
	end
end

local function ensureParentDir(filePath)
	local dir = tostring(filePath):match('^(.*)[/\\][^/\\]+$')
	if dir and dir ~= '' then
		ensureDir(dir)
	end
end

local function getRemoteLatestCommit()
	local ok, body = fetchUrl(UPDATE_API_BASE .. '/commits?per_page=1')
	if ok then
		local decodedOk, commits = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		if decodedOk and type(commits) == 'table' and type(commits[1]) == 'table' and type(commits[1].sha) == 'string' then
			return true, commits[1].sha
		end
	end

	-- Fallback: parse currentOid from the GitHub repo page HTML
	local pageOk, html = fetchUrl(UPDATE_REPO_URL)
	if pageOk then
		local idx = html:find('currentOid')
		if idx then
			local sha = html:sub(idx + 13, idx + 52)
			if #sha == 40 then
				return true, sha
			end
		end
	end

	return false, 'Could not check remote commit'
end

local function collectRepoFiles(folderPath, outList)
	outList = outList or {}
	local ok, body = fetchUrl(UPDATE_API_BASE .. '/contents/' .. folderPath)
	if not ok then
		return false, 'Failed to list ' .. folderPath
	end
	local decodedOk, items = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if not decodedOk or type(items) ~= 'table' then
		return false, 'Invalid API response for ' .. folderPath
	end
	if items.message then
		return false, tostring(items.message)
	end

	for _, item in ipairs(items) do
		if type(item) == 'table' and item.type and item.path then
			if item.type == 'dir' then
				local subOk, subErr = collectRepoFiles(item.path, outList)
				if not subOk then
					return false, subErr
				end
			elseif item.type == 'file' and item.download_url then
				table.insert(outList, {
					path = item.path,
					downloadUrl = item.download_url,
				})
			end
		end
	end

	return true, outList
end

local function formatDateFromIso(iso)
	if type(iso) ~= 'string' then return '' end
	local y, m, d = iso:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)')
	if y and m and d then
		return tostring(tonumber(d)) .. '/' .. tostring(tonumber(m)) .. '/' .. y
	end
	return iso
end

local function getLocalProfiles()
	local entries = {}
	if not isfolder(PROFILES_DIR) then return entries end
	local ok, files = pcall(listfiles, PROFILES_DIR)
	if not ok or type(files) ~= 'table' then return entries end
	for _, fullPath in ipairs(files) do
		local name = tostring(fullPath):match('[^/\\]+$') or tostring(fullPath)
		if name:sub(-4) == '.txt' or name:sub(-5) == '.json' then
			if name ~= 'gui.txt' and name ~= 'commit.txt' and name ~= 'asset.txt' and name ~= 'launcher.json' and name ~= 'whitelist.json' then
				local display = name:gsub('%.txt$', ''):gsub('%.json$', '')
				table.insert(entries, {
					name = display,
					server = 'Local profile',
					updated = '',
					fileName = name,
					isLocal = true,
				})
			end
		end
	end
	table.sort(entries, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	return entries
end

local function parseRemoteConfigs()
	-- First try an optional manifest/index file for server + updated metadata
	for _, manifestName in ipairs({'configs.json', 'index.json', 'manifest.json'}) do
		local ok, body = fetchUrl(CONFIG_RAW_BASE .. manifestName)
		if ok then
			local decodedOk, decoded = pcall(function()
				return HttpService:JSONDecode(body)
			end)
			if decodedOk and type(decoded) == 'table' then
				local list = decoded.configs or decoded
				if type(list) == 'table' and #list > 0 then
					local out = {}
					for _, item in ipairs(list) do
						if type(item) == 'table' and (item.name or item.config or item.file) then
							local filePath = item.file or item.path or item.name
							local downloadUrl = item.url or item.download_url or (CONFIG_RAW_BASE .. tostring(filePath))
							table.insert(out, {
								name = tostring(item.name or item.config or filePath):gsub('%.txt$', ''):gsub('%.json$', ''),
								server = tostring(item.server or item.game or item.description or ''),
								updated = tostring(item.updated or item.date or ''),
								fileName = tostring(filePath):match('[^/\\]+$') or (tostring(item.name) .. '.txt'),
								downloadUrl = downloadUrl,
								isLocal = false,
							})
						end
					end
					if #out > 0 then
						table.sort(out, function(a, b)
							return a.name:lower() < b.name:lower()
						end)
						return true, out
					end
				end
			end
		end
	end

	-- Fallback: list repository contents via GitHub API
	local ok, body = fetchUrl(CONFIG_API_URL)
	if not ok then
		return false, 'Could not reach github.com/' .. CONFIG_REPO_OWNER .. '/' .. CONFIG_REPO_NAME
	end

	local decodedOk, items = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if not decodedOk or type(items) ~= 'table' then
		return false, 'Unexpected response from GitHub API'
	end
	if items.message then
		return false, tostring(items.message)
	end

	local out = {}
	for _, item in ipairs(items) do
		if type(item) == 'table' and item.type == 'file' and item.name and item.download_url then
			local lower = item.name:lower()
			if lower ~= 'readme.md' and lower ~= 'license' and lower ~= '.gitignore' then
				local ext = lower:match('%.([^%.]+)$')
				if ext == 'txt' or ext == 'json' or ext == 'cfg' or ext == 'lua' or not ext then
					table.insert(out, {
						name = item.name:gsub('%.[^%.]+$', ''),
						server = item.path ~= item.name and tostring(item.path) or '',
						updated = item.updated_at and formatDateFromIso(item.updated_at) or '',
						fileName = item.name,
						downloadUrl = item.download_url,
						isLocal = false,
					})
				end
			end
		end
	end

	table.sort(out, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	return true, out
end

local Launcher = {}

function Launcher.Show(options)
	options = options or {}
	local titleText = options.Title or 'Exhibition'
	local launchLabel = options.LaunchText or ('Launch ' .. titleText)
	local startingText = options.StartingText or ('Starting ' .. titleText .. '...')
	local onLaunch = options.OnLaunch

	local saved = loadLauncherSettings()
	local localPlayer = Players.LocalPlayer
	local defaultName = (saved.playerName and saved.playerName ~= '' and saved.playerName)
		or (localPlayer and localPlayer.Name)
		or 'Player'
	local selectedProfileName = (saved.selectedConfig and saved.selectedConfig ~= '' and saved.selectedConfig)
		or 'Saved profile'

	local logs = {
		'[Launcher] Ready (' .. os.date('%H:%M:%S') .. ')',
	}
	local function addLog(msg)
		table.insert(logs, '[' .. os.date('%H:%M:%S') .. '] ' .. tostring(msg))
	end

	local screenGui = Instance.new('ScreenGui')
	screenGui.Name = 'ExhibitionLauncher'
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = getGuiParent()

	local connections = {}
	local function track(conn)
		table.insert(connections, conn)
		return conn
	end

	local function destroyAll()
		for _, conn in ipairs(connections) do
			pcall(function() conn:Disconnect() end)
		end
		table.clear(connections)
		if screenGui and screenGui.Parent then
			screenGui:Destroy()
		end
	end

	-- Main Launcher Window (Memory and Raw mouse input intentionally omitted)
	local main = Instance.new('Frame')
	main.Name = 'MainWindow'
	main.Size = UDim2.fromOffset(620, 355)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.BackgroundColor3 = COLORS.Bg
	main.BorderSizePixel = 0
	main.ClipsDescendants = true
	main.Parent = screenGui
	addCorner(main, 10)
	addStroke(main, COLORS.Border, 1)

	-- Top bar (drag handle + minimize/close)
	local topBar = Instance.new('Frame')
	topBar.Name = 'TopBar'
	topBar.Size = UDim2.new(1, 0, 0, 34)
	topBar.BackgroundTransparency = 1
	topBar.Parent = main
	makeDraggable(main, topBar)

	local minimizeBtn = Instance.new('TextButton')
	minimizeBtn.Name = 'MinimizeButton'
	minimizeBtn.Size = UDim2.fromOffset(30, 26)
	minimizeBtn.Position = UDim2.new(1, -68, 0, 4)
	minimizeBtn.BackgroundTransparency = 1
	minimizeBtn.Text = '—'
	minimizeBtn.TextColor3 = COLORS.Muted
	minimizeBtn.TextSize = 14
	minimizeBtn.Font = Enum.Font.GothamMedium
	minimizeBtn.AutoButtonColor = false
	minimizeBtn.Parent = topBar

	local closeBtn = Instance.new('TextButton')
	closeBtn.Name = 'CloseButton'
	closeBtn.Size = UDim2.fromOffset(30, 26)
	closeBtn.Position = UDim2.new(1, -36, 0, 4)
	closeBtn.BackgroundTransparency = 1
	closeBtn.Text = '×'
	closeBtn.TextColor3 = COLORS.Muted
	closeBtn.TextSize = 18
	closeBtn.Font = Enum.Font.GothamMedium
	closeBtn.AutoButtonColor = false
	closeBtn.Parent = topBar

	-- Title
	local title = Instance.new('TextLabel')
	title.Name = 'Title'
	title.Size = UDim2.new(1, -64, 0, 48)
	title.Position = UDim2.fromOffset(32, 34)
	title.BackgroundTransparency = 1
	title.Text = titleText
	title.TextColor3 = COLORS.Text
	title.TextSize = 38
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = main

	-- Player name label + textbox
	local playerLabel = Instance.new('TextLabel')
	playerLabel.Size = UDim2.new(1, -64, 0, 18)
	playerLabel.Position = UDim2.fromOffset(32, 98)
	playerLabel.BackgroundTransparency = 1
	playerLabel.Text = 'Player name'
	playerLabel.TextColor3 = COLORS.Dim
	playerLabel.TextSize = 13
	playerLabel.Font = Enum.Font.Gotham
	playerLabel.TextXAlignment = Enum.TextXAlignment.Left
	playerLabel.Parent = main

	local playerBoxFrame = Instance.new('Frame')
	playerBoxFrame.Size = UDim2.new(1, -64, 0, 40)
	playerBoxFrame.Position = UDim2.fromOffset(32, 120)
	playerBoxFrame.BackgroundColor3 = COLORS.Panel
	playerBoxFrame.BorderSizePixel = 0
	playerBoxFrame.Parent = main
	addCorner(playerBoxFrame, 4)
	local playerStroke = addStroke(playerBoxFrame, COLORS.InputBorder, 1)

	local playerBox = Instance.new('TextBox')
	playerBox.Name = 'PlayerNameBox'
	playerBox.Size = UDim2.new(1, -24, 1, 0)
	playerBox.Position = UDim2.fromOffset(12, 0)
	playerBox.BackgroundTransparency = 1
	playerBox.Text = defaultName
	playerBox.PlaceholderText = 'Enter player name'
	playerBox.PlaceholderColor3 = COLORS.Dim
	playerBox.TextColor3 = COLORS.Text
	playerBox.TextSize = 15
	playerBox.Font = Enum.Font.Gotham
	playerBox.TextXAlignment = Enum.TextXAlignment.Left
	playerBox.ClearTextOnFocus = false
	playerBox.Parent = playerBoxFrame

	track(playerBox.Focused:Connect(function()
		playerStroke.Color = COLORS.InputFocus
	end))
	track(playerBox.FocusLost:Connect(function()
		playerStroke.Color = COLORS.InputBorder
		saved.playerName = playerBox.Text
		saveLauncherSettings(saved)
	end))

	-- Config section
	local configLabel = Instance.new('TextLabel')
	configLabel.Size = UDim2.new(0.6, 0, 0, 18)
	configLabel.Position = UDim2.fromOffset(32, 178)
	configLabel.BackgroundTransparency = 1
	configLabel.Text = 'Config'
	configLabel.TextColor3 = COLORS.Dim
	configLabel.TextSize = 13
	configLabel.Font = Enum.Font.Gotham
	configLabel.TextXAlignment = Enum.TextXAlignment.Left
	configLabel.Parent = main

	local selectedConfigLabel = Instance.new('TextLabel')
	selectedConfigLabel.Name = 'SelectedConfigLabel'
	selectedConfigLabel.Size = UDim2.new(1, -180, 0, 36)
	selectedConfigLabel.Position = UDim2.fromOffset(32, 200)
	selectedConfigLabel.BackgroundTransparency = 1
	selectedConfigLabel.Text = selectedProfileName
	selectedConfigLabel.TextColor3 = COLORS.Text
	selectedConfigLabel.TextSize = 16
	selectedConfigLabel.Font = Enum.Font.Gotham
	selectedConfigLabel.TextXAlignment = Enum.TextXAlignment.Left
	selectedConfigLabel.TextTruncate = Enum.TextTruncate.AtEnd
	selectedConfigLabel.Parent = main

	local configsBtn = Instance.new('TextButton')
	configsBtn.Name = 'ConfigsButton'
	configsBtn.Size = UDim2.fromOffset(92, 34)
	configsBtn.Position = UDim2.new(1, -124, 0, 200)
	configsBtn.BackgroundColor3 = COLORS.Bg
	configsBtn.Text = 'Configs'
	configsBtn.TextColor3 = COLORS.Text
	configsBtn.TextSize = 14
	configsBtn.Font = Enum.Font.GothamMedium
	configsBtn.AutoButtonColor = false
	configsBtn.Parent = main
	addCorner(configsBtn, 4)
	addStroke(configsBtn, COLORS.ButtonOutline, 1)

	-- Shown next to Configs when an update is available on GitHub
	local repoUpdateBtn = Instance.new('TextButton')
	repoUpdateBtn.Name = 'RepoUpdateButton'
	repoUpdateBtn.Size = UDim2.fromOffset(92, 34)
	repoUpdateBtn.Position = UDim2.new(1, -224, 0, 200)
	repoUpdateBtn.BackgroundColor3 = COLORS.Primary
	repoUpdateBtn.Text = 'Update'
	repoUpdateBtn.TextColor3 = COLORS.PrimaryText
	repoUpdateBtn.TextSize = 14
	repoUpdateBtn.Font = Enum.Font.GothamBold
	repoUpdateBtn.AutoButtonColor = false
	repoUpdateBtn.Visible = false
	repoUpdateBtn.Parent = main
	addCorner(repoUpdateBtn, 4)

	-- Horizontal Divider
	local divider = Instance.new('Frame')
	divider.Size = UDim2.new(1, -64, 0, 1)
	divider.Position = UDim2.fromOffset(32, 254)
	divider.BackgroundColor3 = COLORS.Divider
	divider.BorderSizePixel = 0
	divider.Parent = main

	-- Status label
	local statusLabel = Instance.new('TextLabel')
	statusLabel.Name = 'StatusLabel'
	statusLabel.Size = UDim2.new(1, -240, 0, 20)
	statusLabel.Position = UDim2.fromOffset(32, 268)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = 'Ready'
	statusLabel.TextColor3 = COLORS.Dim
	statusLabel.TextSize = 13
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	statusLabel.Parent = main

	-- Footer left buttons
	local function createDarkButton(name, text, x, y, width, height, parent)
		local btn = Instance.new('TextButton')
		btn.Name = name
		btn.Size = UDim2.fromOffset(width, height)
		btn.Position = UDim2.fromOffset(x, y)
		btn.BackgroundColor3 = COLORS.ButtonDark
		btn.Text = text
		btn.TextColor3 = COLORS.Text
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamMedium
		btn.AutoButtonColor = false
		btn.Parent = parent
		addCorner(btn, 4)
		addStroke(btn, COLORS.Border, 1)
		track(btn.MouseEnter:Connect(function()
			btn.BackgroundColor3 = COLORS.ButtonDarkHover
		end))
		track(btn.MouseLeave:Connect(function()
			btn.BackgroundColor3 = COLORS.ButtonDark
		end))
		return btn
	end

	local settingsBtn = createDarkButton('SettingsButton', 'Settings', 32, 298, 78, 34, main)
	local folderBtn = createDarkButton('GameFolderButton', 'Game folder', 118, 298, 102, 34, main)
	local logsBtn = createDarkButton('LogsButton', 'Logs', 228, 298, 62, 34, main)

	-- Primary Launch button
	local launchBtn = Instance.new('TextButton')
	launchBtn.Name = 'LaunchButton'
	launchBtn.Size = UDim2.fromOffset(186, 48)
	launchBtn.Position = UDim2.new(1, -218, 0, 286)
	launchBtn.BackgroundColor3 = COLORS.Primary
	launchBtn.Text = ''
	launchBtn.AutoButtonColor = false
	launchBtn.Parent = main
	addCorner(launchBtn, 4)

	local launchBtnText = Instance.new('TextLabel')
	launchBtnText.Name = 'Label'
	launchBtnText.Size = UDim2.fromScale(1, 1)
	launchBtnText.BackgroundTransparency = 1
	launchBtnText.Text = launchLabel
	launchBtnText.TextColor3 = COLORS.PrimaryText
	launchBtnText.TextSize = 15
	launchBtnText.Font = Enum.Font.GothamBold
	launchBtnText.Parent = launchBtn

	-- Spinner (hidden until loading)
	local spinner = Instance.new('Frame')
	spinner.Name = 'Spinner'
	spinner.Size = UDim2.fromOffset(16, 16)
	spinner.Position = UDim2.new(0, 18, 0.5, -8)
	spinner.BackgroundTransparency = 1
	spinner.Visible = false
	spinner.Parent = launchBtn

	local spinnerRing = Instance.new('UIStroke')
	spinnerRing.Color = COLORS.PrimaryText
	spinnerRing.Thickness = 2
	spinnerRing.Parent = spinner
	addCorner(spinner, 8)

	local spinnerGap = Instance.new('UIGradient')
	spinnerGap.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.65, 0.2),
		NumberSequenceKeypoint.new(0.85, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	spinnerGap.Parent = spinnerRing

	-- Minimize / restore pill
	local minimized = false
	local restoreBtn = Instance.new('TextButton')
	restoreBtn.Name = 'RestorePill'
	restoreBtn.Size = UDim2.fromOffset(150, 32)
	restoreBtn.Position = UDim2.new(0, 16, 1, -48)
	restoreBtn.BackgroundColor3 = COLORS.Panel
	restoreBtn.Text = titleText .. ' Launcher'
	restoreBtn.TextColor3 = COLORS.Text
	restoreBtn.TextSize = 13
	restoreBtn.Font = Enum.Font.GothamMedium
	restoreBtn.Visible = false
	restoreBtn.Parent = screenGui
	addCorner(restoreBtn, 6)
	addStroke(restoreBtn, COLORS.Border, 1)

	-- Subtle button hover states
	track(configsBtn.MouseEnter:Connect(function()
		configsBtn.BackgroundColor3 = COLORS.ButtonDarkHover
	end))
	track(configsBtn.MouseLeave:Connect(function()
		configsBtn.BackgroundColor3 = COLORS.Bg
	end))

	local isUpdatingRepo = false
	local latestRemoteCommit = nil
	track(repoUpdateBtn.MouseEnter:Connect(function()
		if not isUpdatingRepo then
			repoUpdateBtn.BackgroundColor3 = COLORS.PrimaryHover
		end
	end))
	track(repoUpdateBtn.MouseLeave:Connect(function()
		if not isUpdatingRepo then
			repoUpdateBtn.BackgroundColor3 = COLORS.Primary
		end
	end))

	local isLaunching = false
	track(launchBtn.MouseEnter:Connect(function()
		if not isLaunching then
			launchBtn.BackgroundColor3 = COLORS.PrimaryHover
		end
	end))
	track(launchBtn.MouseLeave:Connect(function()
		if not isLaunching then
			launchBtn.BackgroundColor3 = COLORS.Primary
		end
	end))

	-- Configs Modal Window
	local configsWin = Instance.new('Frame')
	configsWin.Name = 'ConfigsWindow'
	configsWin.Size = UDim2.fromOffset(660, 420)
	configsWin.AnchorPoint = Vector2.new(0.5, 0.5)
	configsWin.Position = UDim2.fromScale(0.5, 0.5)
	configsWin.BackgroundColor3 = COLORS.Bg
	configsWin.BorderSizePixel = 0
	configsWin.Visible = false
	configsWin.ZIndex = 10
	configsWin.Parent = screenGui
	addCorner(configsWin, 6)
	addStroke(configsWin, COLORS.Border, 1)

	local cfgTopBar = Instance.new('Frame')
	cfgTopBar.Size = UDim2.new(1, 0, 0, 34)
	cfgTopBar.BackgroundColor3 = COLORS.Header
	cfgTopBar.BorderSizePixel = 0
	cfgTopBar.ZIndex = 11
	cfgTopBar.Parent = configsWin
	addCorner(cfgTopBar, 6)
	makeDraggable(configsWin, cfgTopBar)

	local cfgTopMask = Instance.new('Frame')
	cfgTopMask.Size = UDim2.new(1, 0, 0, 8)
	cfgTopMask.Position = UDim2.new(0, 0, 1, -8)
	cfgTopMask.BackgroundColor3 = COLORS.Header
	cfgTopMask.BorderSizePixel = 0
	cfgTopMask.ZIndex = 11
	cfgTopMask.Parent = cfgTopBar

	local cfgTitle = Instance.new('TextLabel')
	cfgTitle.Size = UDim2.new(1, -50, 1, 0)
	cfgTitle.Position = UDim2.fromOffset(14, 0)
	cfgTitle.BackgroundTransparency = 1
	cfgTitle.Text = 'Configs'
	cfgTitle.TextColor3 = COLORS.Text
	cfgTitle.TextSize = 14
	cfgTitle.Font = Enum.Font.GothamMedium
	cfgTitle.TextXAlignment = Enum.TextXAlignment.Left
	cfgTitle.ZIndex = 12
	cfgTitle.Parent = cfgTopBar

	local cfgCloseBtn = Instance.new('TextButton')
	cfgCloseBtn.Size = UDim2.fromOffset(32, 34)
	cfgCloseBtn.Position = UDim2.new(1, -34, 0, 0)
	cfgCloseBtn.BackgroundTransparency = 1
	cfgCloseBtn.Text = '×'
	cfgCloseBtn.TextColor3 = COLORS.Muted
	cfgCloseBtn.TextSize = 18
	cfgCloseBtn.Font = Enum.Font.GothamMedium
	cfgCloseBtn.ZIndex = 12
	cfgCloseBtn.Parent = cfgTopBar

	-- Search row
	local searchLabel = Instance.new('TextLabel')
	searchLabel.Size = UDim2.fromOffset(56, 36)
	searchLabel.Position = UDim2.fromOffset(18, 48)
	searchLabel.BackgroundTransparency = 1
	searchLabel.Text = 'Search'
	searchLabel.TextColor3 = COLORS.Dim
	searchLabel.TextSize = 13
	searchLabel.Font = Enum.Font.Gotham
	searchLabel.TextXAlignment = Enum.TextXAlignment.Left
	searchLabel.ZIndex = 11
	searchLabel.Parent = configsWin

	local searchFrame = Instance.new('Frame')
	searchFrame.Size = UDim2.new(1, -92, 0, 36)
	searchFrame.Position = UDim2.fromOffset(74, 48)
	searchFrame.BackgroundColor3 = COLORS.Panel
	searchFrame.BorderSizePixel = 0
	searchFrame.ZIndex = 11
	searchFrame.Parent = configsWin
	addCorner(searchFrame, 3)
	local searchStroke = addStroke(searchFrame, COLORS.InputBorder, 1)

	local searchBox = Instance.new('TextBox')
	searchBox.Name = 'SearchBox'
	searchBox.Size = UDim2.new(1, -20, 1, 0)
	searchBox.Position = UDim2.fromOffset(10, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.Text = ''
	searchBox.PlaceholderText = 'Search configs...'
	searchBox.PlaceholderColor3 = COLORS.Dim
	searchBox.TextColor3 = COLORS.Text
	searchBox.TextSize = 14
	searchBox.Font = Enum.Font.Gotham
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.ClearTextOnFocus = false
	searchBox.ZIndex = 12
	searchBox.Parent = searchFrame

	track(searchBox.Focused:Connect(function()
		searchStroke.Color = COLORS.InputFocus
	end))
	track(searchBox.FocusLost:Connect(function()
		searchStroke.Color = COLORS.InputBorder
	end))

	-- Table container
	local tableContainer = Instance.new('Frame')
	tableContainer.Size = UDim2.new(1, -36, 0, 232)
	tableContainer.Position = UDim2.fromOffset(18, 96)
	tableContainer.BackgroundColor3 = COLORS.Bg
	tableContainer.BorderSizePixel = 0
	tableContainer.ZIndex = 11
	tableContainer.Parent = configsWin
	addStroke(tableContainer, COLORS.Border, 1)

	local headerRow = Instance.new('Frame')
	headerRow.Size = UDim2.new(1, 0, 0, 26)
	headerRow.BackgroundColor3 = COLORS.Header
	headerRow.BorderSizePixel = 0
	headerRow.ZIndex = 12
	headerRow.Parent = tableContainer

	local function makeHeaderCell(text, xScale, widthScale, align)
		local lbl = Instance.new('TextLabel')
		lbl.Size = UDim2.new(widthScale, -12, 1, 0)
		lbl.Position = UDim2.new(xScale, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = COLORS.Muted
		lbl.TextSize = 13
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextXAlignment = align or Enum.TextXAlignment.Center
		lbl.ZIndex = 13
		lbl.Parent = headerRow
		return lbl
	end

	makeHeaderCell('Config', 0, 0.34, Enum.TextXAlignment.Center)
	makeHeaderCell('Server', 0.34, 0.34, Enum.TextXAlignment.Center)
	makeHeaderCell('Updated', 0.68, 0.32, Enum.TextXAlignment.Center)

	local colDiv1 = Instance.new('Frame')
	colDiv1.Size = UDim2.new(0, 1, 1, 0)
	colDiv1.Position = UDim2.new(0.34, 0, 0, 0)
	colDiv1.BackgroundColor3 = COLORS.Border
	colDiv1.BorderSizePixel = 0
	colDiv1.ZIndex = 13
	colDiv1.Parent = headerRow

	local colDiv2 = Instance.new('Frame')
	colDiv2.Size = UDim2.new(0, 1, 1, 0)
	colDiv2.Position = UDim2.new(0.68, 0, 0, 0)
	colDiv2.BackgroundColor3 = COLORS.Border
	colDiv2.BorderSizePixel = 0
	colDiv2.ZIndex = 13
	colDiv2.Parent = headerRow

	local headerBorder = Instance.new('Frame')
	headerBorder.Size = UDim2.new(1, 0, 0, 1)
	headerBorder.Position = UDim2.new(0, 0, 1, -1)
	headerBorder.BackgroundColor3 = COLORS.Border
	headerBorder.BorderSizePixel = 0
	headerBorder.ZIndex = 13
	headerBorder.Parent = headerRow

	local scroll = Instance.new('ScrollingFrame')
	scroll.Name = 'ConfigList'
	scroll.Size = UDim2.new(1, 0, 1, -26)
	scroll.Position = UDim2.fromOffset(0, 26)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Color3.fromRGB(110, 118, 130)
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ZIndex = 12
	scroll.Parent = tableContainer

	local listLayout = Instance.new('UIListLayout')
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = scroll

	-- Bottom buttons in Configs window
	local updateBtn = createDarkButton('UpdateButton', 'Update', 18, 342, 92, 36, configsWin)
	updateBtn.ZIndex = 12

	local downloadBtn = Instance.new('TextButton')
	downloadBtn.Name = 'DownloadSelectedButton'
	downloadBtn.Size = UDim2.fromOffset(146, 36)
	downloadBtn.Position = UDim2.fromOffset(118, 342)
	downloadBtn.BackgroundColor3 = COLORS.Primary
	downloadBtn.Text = 'Download selected'
	downloadBtn.TextColor3 = COLORS.PrimaryText
	downloadBtn.TextSize = 13
	downloadBtn.Font = Enum.Font.GothamBold
	downloadBtn.AutoButtonColor = false
	downloadBtn.ZIndex = 12
	downloadBtn.Parent = configsWin
	addCorner(downloadBtn, 4)

	local cfgFolderBtn = createDarkButton('ConfigFolderButton', 'Config folder', 272, 342, 112, 36, configsWin)
	cfgFolderBtn.ZIndex = 12

	local countLabel = Instance.new('TextLabel')
	countLabel.Name = 'ConfigCountLabel'
	countLabel.Size = UDim2.new(1, -36, 0, 20)
	countLabel.Position = UDim2.fromOffset(18, 388)
	countLabel.BackgroundTransparency = 1
	countLabel.Text = '0 configs'
	countLabel.TextColor3 = COLORS.Dim
	countLabel.TextSize = 13
	countLabel.Font = Enum.Font.Gotham
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.TextTruncate = Enum.TextTruncate.AtEnd
	countLabel.ZIndex = 11
	countLabel.Parent = configsWin

	-- Secondary small modal for Logs / Settings info
	local infoWin = Instance.new('Frame')
	infoWin.Name = 'InfoWindow'
	infoWin.Size = UDim2.fromOffset(480, 270)
	infoWin.AnchorPoint = Vector2.new(0.5, 0.5)
	infoWin.Position = UDim2.fromScale(0.5, 0.5)
	infoWin.BackgroundColor3 = COLORS.Bg
	infoWin.BorderSizePixel = 0
	infoWin.Visible = false
	infoWin.ZIndex = 20
	infoWin.Parent = screenGui
	addCorner(infoWin, 6)
	addStroke(infoWin, COLORS.Border, 1)

	local infoHeader = Instance.new('Frame')
	infoHeader.Size = UDim2.new(1, 0, 0, 34)
	infoHeader.BackgroundColor3 = COLORS.Header
	infoHeader.BorderSizePixel = 0
	infoHeader.ZIndex = 21
	infoHeader.Parent = infoWin
	addCorner(infoHeader, 6)
	makeDraggable(infoWin, infoHeader)

	local infoTitle = Instance.new('TextLabel')
	infoTitle.Size = UDim2.new(1, -48, 1, 0)
	infoTitle.Position = UDim2.fromOffset(14, 0)
	infoTitle.BackgroundTransparency = 1
	infoTitle.Text = 'Info'
	infoTitle.TextColor3 = COLORS.Text
	infoTitle.TextSize = 14
	infoTitle.Font = Enum.Font.GothamMedium
	infoTitle.TextXAlignment = Enum.TextXAlignment.Left
	infoTitle.ZIndex = 22
	infoTitle.Parent = infoHeader

	local infoClose = Instance.new('TextButton')
	infoClose.Size = UDim2.fromOffset(32, 34)
	infoClose.Position = UDim2.new(1, -34, 0, 0)
	infoClose.BackgroundTransparency = 1
	infoClose.Text = '×'
	infoClose.TextColor3 = COLORS.Muted
	infoClose.TextSize = 18
	infoClose.Font = Enum.Font.GothamMedium
	infoClose.ZIndex = 22
	infoClose.Parent = infoHeader

	local infoScroll = Instance.new('ScrollingFrame')
	infoScroll.Size = UDim2.new(1, -28, 1, -52)
	infoScroll.Position = UDim2.fromOffset(14, 42)
	infoScroll.BackgroundColor3 = COLORS.Panel
	infoScroll.BorderSizePixel = 0
	infoScroll.ScrollBarThickness = 5
	infoScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	infoScroll.CanvasSize = UDim2.fromOffset(0, 0)
	infoScroll.ZIndex = 21
	infoScroll.Parent = infoWin
	addCorner(infoScroll, 4)
	addStroke(infoScroll, COLORS.Border, 1)

	local infoBody = Instance.new('TextLabel')
	infoBody.Size = UDim2.new(1, -16, 0, 0)
	infoBody.Position = UDim2.fromOffset(8, 8)
	infoBody.AutomaticSize = Enum.AutomaticSize.Y
	infoBody.BackgroundTransparency = 1
	infoBody.Text = ''
	infoBody.TextColor3 = COLORS.Text
	infoBody.TextSize = 12
	infoBody.Font = Enum.Font.Code
	infoBody.TextWrapped = true
	infoBody.TextXAlignment = Enum.TextXAlignment.Left
	infoBody.TextYAlignment = Enum.TextYAlignment.Top
	infoBody.ZIndex = 22
	infoBody.Parent = infoScroll

	local function showInfo(heading, bodyText)
		infoTitle.Text = heading
		infoBody.Text = bodyText
		infoWin.Visible = true
	end

	-- Config data & rendering
	local allConfigs = {}
	local selectedEntry = nil
	local rowFrames = {}
	local lastClickEntry = nil
	local lastClickTime = 0
	local downloadSelectedConfig

	local function clearRows()
		for _, r in ipairs(rowFrames) do
			r:Destroy()
		end
		table.clear(rowFrames)
	end

	local function renderRows(statusOverride)
		clearRows()
		local query = searchBox.Text:lower():gsub('^%s+', ''):gsub('%s+$', '')
		local shown = 0

		for idx, entry in ipairs(allConfigs) do
			local match = query == ''
				or entry.name:lower():find(query, 1, true)
				or entry.server:lower():find(query, 1, true)
				or entry.updated:lower():find(query, 1, true)

			if match then
				shown += 1
				local row = Instance.new('TextButton')
				row.LayoutOrder = idx
				row.Size = UDim2.new(1, 0, 0, 28)
				row.BackgroundColor3 = (selectedEntry == entry) and COLORS.RowSelected or ((shown % 2 == 0) and COLORS.RowAlt or COLORS.Bg)
				row.BorderSizePixel = 0
				row.Text = ''
				row.AutoButtonColor = false
				row.ZIndex = 12
				row.Parent = scroll

				local bottomLine = Instance.new('Frame')
				bottomLine.Size = UDim2.new(1, 0, 0, 1)
				bottomLine.Position = UDim2.new(0, 0, 1, -1)
				bottomLine.BackgroundColor3 = COLORS.Divider
				bottomLine.BorderSizePixel = 0
				bottomLine.ZIndex = 13
				bottomLine.Parent = row

				local vDiv1 = Instance.new('Frame')
				vDiv1.Size = UDim2.new(0, 1, 1, 0)
				vDiv1.Position = UDim2.new(0.34, 0, 0, 0)
				vDiv1.BackgroundColor3 = COLORS.Divider
				vDiv1.BorderSizePixel = 0
				vDiv1.ZIndex = 13
				vDiv1.Parent = row

				local vDiv2 = Instance.new('Frame')
				vDiv2.Size = UDim2.new(0, 1, 1, 0)
				vDiv2.Position = UDim2.new(0.68, 0, 0, 0)
				vDiv2.BackgroundColor3 = COLORS.Divider
				vDiv2.BorderSizePixel = 0
				vDiv2.ZIndex = 13
				vDiv2.Parent = row

				local c1 = Instance.new('TextLabel')
				c1.Size = UDim2.new(0.34, -12, 1, 0)
				c1.Position = UDim2.fromOffset(8, 0)
				c1.BackgroundTransparency = 1
				c1.Text = entry.name
				c1.TextColor3 = COLORS.Text
				c1.TextSize = 13
				c1.Font = Enum.Font.Gotham
				c1.TextXAlignment = Enum.TextXAlignment.Left
				c1.TextTruncate = Enum.TextTruncate.AtEnd
				c1.ZIndex = 13
				c1.Parent = row

				local c2 = Instance.new('TextLabel')
				c2.Size = UDim2.new(0.34, -12, 1, 0)
				c2.Position = UDim2.new(0.34, 8, 0, 0)
				c2.BackgroundTransparency = 1
				c2.Text = entry.server
				c2.TextColor3 = COLORS.Muted
				c2.TextSize = 13
				c2.Font = Enum.Font.Gotham
				c2.TextXAlignment = Enum.TextXAlignment.Left
				c2.TextTruncate = Enum.TextTruncate.AtEnd
				c2.ZIndex = 13
				c2.Parent = row

				local c3 = Instance.new('TextLabel')
				c3.Size = UDim2.new(0.32, -16, 1, 0)
				c3.Position = UDim2.new(0.68, 8, 0, 0)
				c3.BackgroundTransparency = 1
				c3.Text = entry.updated
				c3.TextColor3 = COLORS.Muted
				c3.TextSize = 13
				c3.Font = Enum.Font.Gotham
				c3.TextXAlignment = Enum.TextXAlignment.Left
				c3.TextTruncate = Enum.TextTruncate.AtEnd
				c3.ZIndex = 13
				c3.Parent = row

				local defaultBg = (shown % 2 == 0) and COLORS.RowAlt or COLORS.Bg
				row.MouseEnter:Connect(function()
					if selectedEntry ~= entry then
						row.BackgroundColor3 = COLORS.RowHover
					end
				end)
				row.MouseLeave:Connect(function()
					if selectedEntry ~= entry then
						row.BackgroundColor3 = defaultBg
					end
				end)
				row.MouseButton1Click:Connect(function()
					local now = os.clock()
					if lastClickEntry == entry and (now - lastClickTime) < 0.35 then
						selectedEntry = entry
						lastClickEntry = nil
						downloadSelectedConfig()
						return
					end
					lastClickEntry = entry
					lastClickTime = now
					selectedEntry = entry
					renderRows('Selected: ' .. entry.name)
				end)

				table.insert(rowFrames, row)
			end
		end

		if statusOverride then
			countLabel.Text = tostring(shown) .. ' configs  •  ' .. statusOverride
		else
			countLabel.Text = tostring(shown) .. (shown == 1 and ' config' or ' configs')
		end
	end

	local function loadLocalOnly(note)
		allConfigs = getLocalProfiles()
		selectedEntry = allConfigs[1]
		renderRows(note)
	end

	local refreshing = false
	local function refreshFromGitHub()
		if refreshing then return end
		refreshing = true
		updateBtn.Text = 'Updating...'
		countLabel.Text = 'Fetching configs from github.com/' .. CONFIG_REPO_OWNER .. '/' .. CONFIG_REPO_NAME .. '...'
		addLog('Refreshing config list from GitHub...')

		task.spawn(function()
			local ok, result = parseRemoteConfigs()
			if ok and type(result) == 'table' then
				allConfigs = result
				selectedEntry = allConfigs[1]
				addLog('Loaded ' .. tostring(#allConfigs) .. ' remote config(s).')
				renderRows('Select a config and click Download selected')
			else
				addLog('Remote fetch failed: ' .. tostring(result))
				loadLocalOnly('GitHub unavailable — showing local profiles')
			end
			updateBtn.Text = 'Update'
			refreshing = false
		end)
	end

	downloadSelectedConfig = function()
		if not selectedEntry then
			countLabel.Text = tostring(#allConfigs) .. ' configs  •  Select a config first'
			return
		end

		local entry = selectedEntry
		if entry.isLocal then
			selectedProfileName = entry.name
			selectedConfigLabel.Text = selectedProfileName
			saved.selectedConfig = selectedProfileName
			saveLauncherSettings(saved)
			statusLabel.Text = 'Selected profile: ' .. selectedProfileName
			addLog('Selected local profile: ' .. entry.fileName)
			countLabel.Text = tostring(#allConfigs) .. ' configs  •  Using local: ' .. entry.name
			return
		end

		downloadBtn.Text = 'Downloading...'
		countLabel.Text = 'Downloading ' .. entry.name .. '...'
		task.spawn(function()
			local ok, data = fetchUrl(entry.downloadUrl)
			if ok then
				ensureDir(PROFILES_DIR)
				local savedFileName, savedBaseName = appendConfigSuffix(entry.fileName)
				local targetPath = PROFILES_DIR .. '/' .. savedFileName
				writefile(targetPath, data)
				selectedProfileName = savedBaseName
				selectedConfigLabel.Text = selectedProfileName
				saved.selectedConfig = selectedProfileName
				saveLauncherSettings(saved)
				statusLabel.Text = 'Downloaded config: ' .. savedFileName
				addLog('Saved config to ' .. targetPath)
				countLabel.Text = tostring(#allConfigs) .. ' configs  •  Saved: ' .. savedFileName
			else
				addLog('Failed to download ' .. entry.name .. ': ' .. tostring(data))
				countLabel.Text = tostring(#allConfigs) .. ' configs  •  Download failed'
			end
			downloadBtn.Text = 'Download selected'
		end)
	end

	-- Wire controls
	track(searchBox:GetPropertyChangedSignal('Text'):Connect(function()
		renderRows()
	end))

	track(configsBtn.MouseButton1Click:Connect(function()
		configsWin.Visible = true
		if #allConfigs == 0 then
			loadLocalOnly()
			refreshFromGitHub()
		else
			renderRows()
		end
	end))

	track(cfgCloseBtn.MouseButton1Click:Connect(function()
		configsWin.Visible = false
	end))

	track(updateBtn.MouseButton1Click:Connect(refreshFromGitHub))
	track(downloadBtn.MouseButton1Click:Connect(downloadSelectedConfig))

	-- Check for Exhibition repo updates (games & guis)
	local function setRepoUpdateVisible(visible)
		if repoUpdateBtn and repoUpdateBtn.Parent then
			repoUpdateBtn.Visible = visible
		end
		if selectedConfigLabel and selectedConfigLabel.Parent then
			selectedConfigLabel.Size = visible and UDim2.new(1, -268, 0, 36) or UDim2.new(1, -180, 0, 36)
		end
	end

	local function checkForRepoUpdate()
		task.spawn(function()
			local localCommit = isfile(COMMIT_PATH) and tostring(readfile(COMMIT_PATH)):gsub('%s+', '') or ''
			local ok, remoteCommit = getRemoteLatestCommit()
			if not ok then
				addLog('Update check skipped: ' .. tostring(remoteCommit))
				return
			end
			latestRemoteCommit = remoteCommit
			if remoteCommit ~= '' and remoteCommit ~= localCommit then
				addLog('Update available (' .. remoteCommit:sub(1, 7) .. ').')
				if not isLaunching and statusLabel and statusLabel.Parent then
					statusLabel.Text = 'Update available'
				end
				setRepoUpdateVisible(true)
			else
				addLog('Up to date (' .. remoteCommit:sub(1, 7) .. ').')
			end
		end)
	end

	local function runRepoUpdate()
		if isUpdatingRepo or isLaunching then return end
		isUpdatingRepo = true
		repoUpdateBtn.Text = 'Updating...'
		repoUpdateBtn.BackgroundColor3 = COLORS.PrimaryLoading
		repoUpdateBtn.TextColor3 = COLORS.PrimaryTextLoading
		statusLabel.Text = 'Checking files in games and guis...'
		addLog('Starting update from ' .. UPDATE_REPO_URL)

		task.spawn(function()
			local filesToDownload = {}
			for _, folderName in ipairs(UPDATE_FOLDERS) do
				local ok, err = collectRepoFiles(folderName, filesToDownload)
				if not ok then
					addLog('Failed to list ' .. folderName .. ': ' .. tostring(err))
					statusLabel.Text = 'Update failed: ' .. folderName
					repoUpdateBtn.Text = 'Update'
					repoUpdateBtn.BackgroundColor3 = COLORS.Primary
					repoUpdateBtn.TextColor3 = COLORS.PrimaryText
					isUpdatingRepo = false
					return
				end
			end

			local total = #filesToDownload
			local downloaded = 0
			local failed = 0
			for i, fileInfo in ipairs(filesToDownload) do
				if statusLabel and statusLabel.Parent then
					statusLabel.Text = 'Updating (' .. tostring(i) .. '/' .. tostring(total) .. '): ' .. fileInfo.path
				end
				local ok, content = fetchUrl(fileInfo.downloadUrl)
				if ok then
					local destPath = 'exhibition/' .. fileInfo.path
					ensureParentDir(destPath)
					writefile(destPath, content)
					downloaded += 1
				else
					failed += 1
					addLog('Failed to download ' .. fileInfo.path .. ': ' .. tostring(content))
				end
			end

			if failed == 0 and total > 0 then
				if latestRemoteCommit and latestRemoteCommit ~= '' then
					ensureDir(PROFILES_DIR)
					writefile(COMMIT_PATH, latestRemoteCommit)
				end
				addLog('Update complete: ' .. tostring(downloaded) .. ' file(s) downloaded.')
				if statusLabel and statusLabel.Parent then
					statusLabel.Text = 'Updated ' .. tostring(downloaded) .. ' file(s)'
				end
				setRepoUpdateVisible(false)
			elseif total == 0 then
				addLog('No files found in games or guis.')
				if statusLabel and statusLabel.Parent then
					statusLabel.Text = 'No update files found'
				end
			else
				addLog('Update finished with errors: ' .. tostring(downloaded) .. ' saved, ' .. tostring(failed) .. ' failed.')
				if statusLabel and statusLabel.Parent then
					statusLabel.Text = 'Updated ' .. tostring(downloaded) .. '/' .. tostring(total) .. ' (' .. tostring(failed) .. ' failed)'
				end
			end

			repoUpdateBtn.Text = 'Update'
			repoUpdateBtn.BackgroundColor3 = COLORS.Primary
			repoUpdateBtn.TextColor3 = COLORS.PrimaryText
			isUpdatingRepo = false
		end)
	end

	track(repoUpdateBtn.MouseButton1Click:Connect(runRepoUpdate))
	checkForRepoUpdate()

	track(cfgFolderBtn.MouseButton1Click:Connect(function()
		if setclipboard then
			pcall(setclipboard, PROFILES_DIR)
		end
		addLog('Config folder: ' .. PROFILES_DIR)
		showInfo('Config folder', 'Profiles directory:\n' .. PROFILES_DIR .. (setclipboard and '\n\n(Path copied to clipboard)' or ''))
	end))

	track(folderBtn.MouseButton1Click:Connect(function()
		if setclipboard then
			pcall(setclipboard, 'exhibition')
		end
		addLog('Game folder: exhibition')
		showInfo('Game folder', 'Workspace directory:\nexhibition\n\nProfiles:\n' .. PROFILES_DIR .. (setclipboard and '\n\n(Path copied to clipboard)' or ''))
	end))

	track(logsBtn.MouseButton1Click:Connect(function()
		showInfo('Logs', table.concat(logs, '\n'))
	end))

	track(settingsBtn.MouseButton1Click:Connect(function()
		showInfo(
			'Settings',
			'Title: ' .. titleText ..
			'\nPlayer name: ' .. tostring(playerBox.Text) ..
			'\nSelected config: ' .. selectedProfileName ..
			'\nConfig source: https://github.com/' .. CONFIG_REPO_OWNER .. '/' .. CONFIG_REPO_NAME
		)
	end))

	track(infoClose.MouseButton1Click:Connect(function()
		infoWin.Visible = false
	end))

	track(minimizeBtn.MouseButton1Click:Connect(function()
		minimized = true
		main.Visible = false
		configsWin.Visible = false
		infoWin.Visible = false
		restoreBtn.Visible = true
	end))

	track(restoreBtn.MouseButton1Click:Connect(function()
		minimized = false
		restoreBtn.Visible = false
		main.Visible = true
	end))

	local launchEvent = Instance.new('BindableEvent')
	local cancelled = false

	track(closeBtn.MouseButton1Click:Connect(function()
		cancelled = true
		addLog('Launcher closed.')
		launchEvent:Fire(false)
		destroyAll()
	end))

	-- Launch handler with loading spinner state
	local spinConn
	track(launchBtn.MouseButton1Click:Connect(function()
		if isLaunching then return end
		isLaunching = true
		saved.playerName = playerBox.Text
		saved.selectedConfig = selectedProfileName
		saveLauncherSettings(saved)

		configsWin.Visible = false
		infoWin.Visible = false
		statusLabel.Text = startingText
		launchBtn.BackgroundColor3 = COLORS.PrimaryLoading
		launchBtnText.Text = 'Starting...'
		launchBtnText.TextColor3 = COLORS.PrimaryTextLoading
		launchBtnText.Position = UDim2.fromOffset(10, 0)
		spinner.Visible = true
		addLog(startingText)

		spinConn = track(RunService.RenderStepped:Connect(function(dt)
			spinnerGap.Rotation = (spinnerGap.Rotation + dt * 360) % 360
		end))

		task.spawn(function()
			if type(onLaunch) == 'function' then
				local ok, err = pcall(onLaunch, {
					playerName = playerBox.Text,
					selectedConfig = selectedProfileName,
					setStatus = function(msg)
						if statusLabel and statusLabel.Parent then
							statusLabel.Text = tostring(msg)
						end
						addLog(msg)
					end,
				})
				if not ok then
					isLaunching = false
					if spinConn then spinConn:Disconnect() end
					spinner.Visible = false
					launchBtn.BackgroundColor3 = COLORS.Primary
					launchBtnText.Text = launchLabel
					launchBtnText.TextColor3 = COLORS.PrimaryText
					launchBtnText.Position = UDim2.fromOffset(0, 0)
					statusLabel.Text = 'Failed to start'
					addLog('Launch error: ' .. tostring(err))
					return
				end
			end
			launchEvent:Fire(true)
			destroyAll()
		end)
	end))

	-- Return controller; caller can optionally wait on launch
	return {
		WaitForLaunch = function()
			if not onLaunch then
				local launched = launchEvent.Event:Wait()
				launchEvent:Destroy()
				return launched and not cancelled, {
					playerName = playerBox.Text,
					selectedConfig = selectedProfileName,
				}
			end
			return true
		end,
		Destroy = destroyAll,
	}
end

return Launcher
