--[[
	Rise GUI (restyled to match the real Rise client)
	All look-and-feel values are grouped in the STYLE table right below,
	so you can tweak colors / sizes / icons quickly without hunting through the file.
]]

local STYLE = {
	-- Panel colors
	Background = Color3.fromRGB(17, 21, 34),
	-- Default arraylist / accent gradient (Blend theme: blue -> green)
	AccentMain = Color3.fromRGB(71, 148, 253),
	AccentSecondary = Color3.fromRGB(71, 253, 160),
	-- Sidebar category icons (swap these for anything you like)
	Icons = {
		Search = 'search',
		Combat = 'swords',
		Movement = 'run',
		Player = 'user',
		Render = 'eye',
		Exploit = 'swords',
		Ghost = 'ghost',
		CaS = 'folder',
		Themes = 'search',
		Language = 'search'
	},
	-- Stats overlay (BPS / FPS / XYZ / version) shown with the interface
	ShowStats = true,
	StudsPerBlock = 3,
	-- Layout
	CornerRadius = 18,
	SidebarWidth = 200,
	CategoryHeight = 31,
	CategorySpacing = 11,
	CategoryLeft = 20,
	CategoryTop = 78
}

local mainapi = {
	Categories = {},
	GUIColor = {
		Hue = 0.46,
		Sat = 0.96,
		Value = 0.52
	},
	HeldKeybinds = {},
	Keybind = {'RightShift'},
	Loaded = false,
	Legit = {Modules = {}},
	Libraries = {},
	Modules = {},
	Notifications = {Enabled = true},
	Place = game.PlaceId,
	Profile = 'default',
	Profiles = {},
	RainbowSpeed = {Value = 1},
	RainbowUpdateSpeed = {Value = 60},
	RainbowTable = {},
	RiseThemeSliders = {},
	Scale = {Value = 1},
	ToggleNotifications = {Enabled = true},
	ThreadFix = setthreadidentity and true or false,
	Version = '6.1.30',
	Windows = {}
}

local cloneref = cloneref or function(obj)
	return obj
end
local tweenService = cloneref(game:GetService('TweenService'))
local inputService = cloneref(game:GetService('UserInputService'))
local textService = cloneref(game:GetService('TextService'))
local guiService = cloneref(game:GetService('GuiService'))
local httpService = cloneref(game:GetService('HttpService'))
local playersService = cloneref(game:GetService('Players'))
local runService = cloneref(game:GetService('RunService'))

local fontsize = Instance.new('GetTextBoundsParams')
fontsize.Width = math.huge
local notifications
local assetfunction = getvapeasset or getcustomasset
local getvapeasset
local clickgui
local scaledgui
local mainframe
local sidebar
local guianimation
local guiscale
local categoryholder
local categoryhighlight
local lastSelected
local guiTween
local guiTween2
local guiAnimConnection
local guiAnimating
local scale
local gui
local categorycount = 0
-- Restores executor permissions before touching GUI instances. Fixes
-- "The current thread cannot access 'Instance' (lacking capability Plugin)"
local function ensureIdentity()
	if setthreadidentity then
		pcall(setthreadidentity, 8)
	end
end

local color = {}
local tween = {
	tweens = {},
	tweenstwo = {}
}
local uipallet = {
	Main = STYLE.Background,
	MainColor = STYLE.AccentMain,
	SecondaryColor = STYLE.AccentSecondary,
	Text = Color3.new(1, 1, 1),
	Tween = TweenInfo.new(0.16, Enum.EasingStyle.Linear),
	Themes = {
		Aubergine = {{Color3.fromRGB(170, 7, 107), Color3.fromRGB(97, 4, 95)}, 1, 8},
		Aqua = {{Color3.fromRGB(185, 250, 255), Color3.fromRGB(79, 199, 200)}, 6},
		Banana = {{Color3.fromRGB(253, 236, 177), Color3.fromRGB(255, 255, 255)}, 3},
		Blend = {{Color3.fromRGB(71, 148, 253), Color3.fromRGB(71, 253, 160)}, 4, 6},
		Blossom = {{Color3.fromRGB(226, 208, 249), Color3.fromRGB(49, 119, 115)}, 9, 10},
		Bubblegum = {{Color3.fromRGB(243, 145, 216), Color3.fromRGB(152, 165, 243)}, 8, 9},
		['Candy Cane'] = {{Color3.fromRGB(255, 0, 0), Color3.fromRGB(255, 255, 255)}, 1},
		Cherry = {{Color3.fromRGB(187, 55, 125), Color3.fromRGB(251, 211, 233)}, 1, 8, 9},
		Christmas = {{Color3.fromRGB(255, 64, 64), Color3.fromRGB(255, 255, 255), Color3.fromRGB(64, 255, 64)}, 1, 4},
		Coral = {{Color3.fromRGB(244, 168, 150), Color3.fromRGB(52, 133, 151)}, 2, 7, 9},
		['Creida Two'] = {{Color3.fromRGB(154, 202, 235), Color3.fromRGB(88, 130, 161)}, 10},
		Creida = {{Color3.fromRGB(161, 170, 231), Color3.fromRGB(54, 57, 78)}, 10},
		['Digital Horizon'] = {{Color3.fromRGB(95, 195, 228), Color3.fromRGB(229, 93, 135)}, 1, 6, 9},
		Express = {{Color3.fromRGB(173, 83, 137), Color3.fromRGB(60, 16, 83)}, 8, 9},
		Gothic = {{Color3.fromRGB(31, 30, 30), Color3.fromRGB(196, 190, 190)}, 10},
		Halogen = {{Color3.fromRGB(255, 65, 108), Color3.fromRGB(255, 75, 43)}, 1, 2},
		Hyper = {{Color3.fromRGB(236, 110, 173), Color3.fromRGB(52, 148, 230)}, 6, 7, 9},
		Legacy = {{Color3.fromRGB(112, 206, 255), Color3.fromRGB(112, 206, 255)}, 6, 7},
		['Lime Water'] = {{Color3.fromRGB(18, 255, 247), Color3.fromRGB(179, 255, 171)}, 4, 6},
		Lush = {{Color3.fromRGB(168, 224, 99), Color3.fromRGB(86, 171, 47)}, 4, 5},
		Magic = {{Color3.fromRGB(74, 0, 224), Color3.fromRGB(142, 45, 226)}, 7, 8},
		May = {{Color3.fromRGB(238, 79, 238), Color3.fromRGB(253, 219, 245)}, 8, 9},
		Nord = {{Color3.fromRGB(143, 188, 187), Color3.fromRGB(163, 190, 140), Color3.fromRGB(236, 239, 244)}, 6, 10},
		['Orange Juice'] = {{Color3.fromRGB(252, 74, 26), Color3.fromRGB(247, 183, 51)}, 2, 3},
		Pastel = {{Color3.fromRGB(243, 155, 178), Color3.fromRGB(207, 196, 243)}, 9},
		Peony = {{Color3.fromRGB(226, 208, 249), Color3.fromRGB(207, 171, 255)}, 9, 10},
		Pumpkin = {{Color3.fromRGB(241, 166, 98), Color3.fromRGB(255, 216, 169), Color3.fromRGB(227, 139, 42)}, 2},
		Purple = {{Color3.fromRGB(82, 67, 145), Color3.fromRGB(118, 97, 208)}},
		Rainbow = {{Color3.new(1, 1, 1), Color3.new(1, 1, 1)}},
		Rue = {{Color3.fromRGB(234, 118, 176), Color3.fromRGB(31, 30, 30)}, 9},
		Satin = {{Color3.fromRGB(215, 60, 67), Color3.fromRGB(140, 23, 39)}, 1},
		Shadow = {{Color3.fromRGB(97, 131, 255), Color3.fromRGB(206, 212, 255)}, 6},
		['Snowy Sky'] = {{Color3.fromRGB(1, 171, 179), Color3.fromRGB(234, 234, 234), Color3.fromRGB(18, 232, 232)}, 6, 10},
		['Steel Fade'] = {{Color3.fromRGB(66, 134, 244), Color3.fromRGB(55, 59, 68)}, 7, 10},
		Sundae = {{Color3.fromRGB(206, 74, 126), Color3.fromRGB(122, 44, 77)}, 1, 8, 9},
		Sunkist = {{Color3.fromRGB(242, 201, 76), Color3.fromRGB(242, 153, 74)}, 2, 3},
		Water = {{Color3.fromRGB(12, 232, 199), Color3.fromRGB(12, 163, 232)}, 6, 7},
		Winter = {{Color3.new(1, 1, 1), Color3.new(1, 1, 1)}, 10},
		Wood = {{Color3.fromRGB(79, 109, 81), Color3.fromRGB(170, 139, 87), Color3.fromRGB(240, 235, 206)}, 5}
	},
	ThemeObjects = {}
}

local themecolors = {
	Color3.fromRGB(248, 57, 57),
	Color3.fromRGB(250, 128, 55),
	Color3.fromRGB(252, 255, 53),
	Color3.fromRGB(128, 255, 50),
	Color3.fromRGB(50, 128, 50),
	Color3.fromRGB(50, 200, 255),
	Color3.fromRGB(50, 105, 200),
	Color3.fromRGB(128, 52, 255),
	Color3.fromRGB(255, 128, 255),
	Color3.fromRGB(100, 100, 110)
}

local getvapeassets = {
	['newvape/assets/rise/slice.png'] = 'rbxasset://risesix/slice.png',
	['newvape/assets/rise/blur.png'] = 'rbxasset://risesix/blur.png',
	['newvape/assets/new/blur.png'] = 'rbxassetid://14898786664',
}

local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end

local getfontsize = function(text, size, font)
	fontsize.Text = text
	fontsize.Size = typeof(size) == 'number' and size or 18

	local ok, result = pcall(function()
		fontsize.Font = typeof(font) == 'Font' and font or Font.fromEnum(Enum.Font.SourceSans)
		return textService:GetTextBoundsAsync(fontsize)
	end)
	if ok then return result end

	local fallbackOk, fallbackResult = pcall(function()
		fontsize.Font = Font.fromEnum(Enum.Font.SourceSans)
		return textService:GetTextBoundsAsync(fontsize)
	end)
	return fallbackOk and fallbackResult or Vector2.new(#tostring(text) * fontsize.Size * 0.6, fontsize.Size)
end

local function addCorner(parent, radius)
	local corner = Instance.new('UICorner')
	corner.CornerRadius = radius or UDim.new(0, STYLE.CornerRadius)
	corner.Parent = parent

	return corner
end

local function addMaid(object)
	object.Connections = {}
	function object:Clean(callback)
		if typeof(callback) == 'Instance' then
			table.insert(self.Connections, {
				Disconnect = function()
					callback:ClearAllChildren()
					callback:Destroy()
				end
			})
		elseif type(callback) == 'function' then
			table.insert(self.Connections, {
				Disconnect = callback
			})
		else
			table.insert(self.Connections, callback)
		end
	end
end

local function checkKeybinds(compare, target, key)
	if type(compare) ~= 'table' or type(target) ~= 'table' or #target == 0 then
		return false
	end
	if table.find(target, key) then
		for _, v in target do
			if not table.find(compare, v) then
				return false
			end
		end
		return true
	end

	return false
end

local function createDownloader(text)
	if mainapi.Loaded ~= true then
		local downloader = mainapi.Downloader
		if not downloader then
			downloader = Instance.new('TextLabel')
			downloader.Size = UDim2.new(1, 0, 0, 40)
			downloader.BackgroundTransparency = 1
			downloader.TextStrokeTransparency = 0
			downloader.TextSize = 20
			downloader.TextColor3 = Color3.new(1, 1, 1)
			downloader.FontFace = Font.fromEnum(Enum.Font.Arial)
			downloader.Parent = mainapi.gui
			mainapi.Downloader = downloader
		end
		downloader.Text = 'Downloading '..text
	end
end

local function pillColor()
	return color.Dark(uipallet.MainColor:Lerp(uipallet.SecondaryColor, 0.5), 0.28)
end

local function createHighlight(size, pos)
	local old = categoryhighlight
	local info = TweenInfo.new(0.3)
	if old then
		if old.Position == pos then return end
		tween:Tween(old, info, {
			BackgroundTransparency = 1
		})
		task.delay(0.4, function()
			old:Destroy()
		end)
	end
	categoryhighlight = Instance.new('Frame')
	categoryhighlight.Size = size
	categoryhighlight.Position = pos
	categoryhighlight.BackgroundTransparency = old and 1 or 0
	categoryhighlight.BackgroundColor3 = pillColor()
	categoryhighlight.BorderSizePixel = 0
	categoryhighlight.Parent = sidebar
	addCorner(categoryhighlight, UDim.new(0, 8))
	if old then
		tween:Tween(categoryhighlight, info, {
			BackgroundTransparency = 0
		})
	end
end

local function downloadFile(path, func)
	if not isfile(path) then
		createDownloader(path)
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/7GrandDadPGN/VapeV4ForRoblox/'..readfile('newvape/profiles/commit.txt')..'/'..select(1, path:gsub('newvape/', '')), true)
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

getvapeasset = not inputService.TouchEnabled and assetfunction and function(path)
	local ok, res = pcall(downloadFile, path, assetfunction)
	if ok then
		return res
	end
	return getvapeassets[path] or ''
end or function(path)
	return getvapeassets[path] or ''
end

local function getSFProFont()
	local otfPath = 'exhibition/assets/rise/SF-Pro-Rounded-Regular.otf'
	local otfAsset = getvapeasset(otfPath)
	if not otfAsset or otfAsset == '' then
		return nil
	end

	local jsonPath = 'exhibition/assets/rise/SF-Pro-Rounded-Regular.font.json'
	local faces = {}
	local sfWeights = {{300, 'Light'}, {400, 'Regular'}, {500, 'Medium'}, {600, 'SemiBold'}, {700, 'Bold'}}
	for i = 1, #sfWeights do
		local weight, name = sfWeights[i][1], sfWeights[i][2]
		table.insert(faces, string.format('{"style":"normal","assetId":"%s","name":"%s","weight":%d}', otfAsset, name, weight))
	end
	local descriptor = '{"name":"SFProRoundedRegular","faces":['..table.concat(faces, ',')..']}'
	local ok, familyAsset = pcall(function()
		if not isfile(jsonPath) or readfile(jsonPath) ~= descriptor then
			writefile(jsonPath, descriptor)
		end
		return getvapeasset(jsonPath)
	end)
	if ok and familyAsset and familyAsset ~= '' then
		local okFont, font = pcall(Font.new, familyAsset, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		if okFont then
			return font
		end
	end

	local okFont, font = pcall(Font.new, otfAsset, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
	return okFont and font or nil
end

local function getMinecraftFont()
	local ttfPath = 'exhibition/assets/rise/Minecraft.ttf'
	local ttfAsset = getvapeasset(ttfPath)
	if not ttfAsset or ttfAsset == '' then
		return nil
	end

	local jsonPath = 'exhibition/assets/rise/Minecraft.font.json'
	local faces = {}
	local mcWeights = {{300, 'Light'}, {400, 'Regular'}, {500, 'Medium'}, {600, 'SemiBold'}, {700, 'Bold'}}
	for i = 1, #mcWeights do
		local weight, name = mcWeights[i][1], mcWeights[i][2]
		table.insert(faces, string.format('{"style":"normal","assetId":"%s","name":"%s","weight":%d}', ttfAsset, name, weight))
	end
	local descriptor = '{"name":"Minecraft","faces":['..table.concat(faces, ',')..']}'
	local ok, familyAsset = pcall(function()
		if not isfile(jsonPath) or readfile(jsonPath) ~= descriptor then
			writefile(jsonPath, descriptor)
		end
		return getvapeasset(jsonPath)
	end)
	if ok and familyAsset and familyAsset ~= '' then
		local okFont, font = pcall(Font.new, familyAsset, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		if okFont then
			return font
		end
	end

	local okFont, font = pcall(Font.new, ttfAsset, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
	return okFont and font or nil
end

local function getTableSize(tab)
	local ind = 0
	for _ in tab do ind += 1 end
	return ind
end

local function loopClean(tab)
	for i, v in tab do
		if type(v) == 'table' then
			loopClean(v)
		end
		tab[i] = nil
	end
end

local function loadJson(path)
	local suc, res = pcall(function()
		return httpService:JSONDecode(readfile(path))
	end)
	return suc and type(res) == 'table' and res or nil
end

local draggingOverlay = false
local chatWasOpen = false
local chatCloseGrace = 0

local function isChatOpen()
	local ok, focused = pcall(function()
		local tcs = game:GetService('TextChatService')
		local bar = tcs:FindFirstChildOfClass('ChatInputBarConfiguration')
		return bar and bar.IsFocused
	end)
	if ok and focused then
		return true
	end
	local tb = inputService:GetFocusedTextBox()
	if tb then
		local name = tb.Name:lower()
		if name:find('chat') then
			return true
		end
		local pathOk, full = pcall(function()
			return tb:GetFullName():lower()
		end)
		if pathOk and (full:find('chat') or full:find('experiencechat')) then
			return true
		end
	end
	return false
end

local function canShowChatOverlay()
	return (not clickgui or not clickgui.Visible) and (isChatOpen() or draggingOverlay or tick() <= chatCloseGrace)
end

local function canDragOverlay()
	return (not clickgui or not clickgui.Visible) and (isChatOpen() or draggingOverlay or tick() <= chatCloseGrace)
end

local function makeDraggable(obj, window, canDrag, onDrag)
	obj.InputBegan:Connect(function(inputObj)
		if window and not window.Visible then return end
		if canDrag and not canDrag() then return end
		if
			(inputObj.UserInputType == Enum.UserInputType.MouseButton1 or inputObj.UserInputType == Enum.UserInputType.Touch)
			and (inputObj.Position.Y - obj.AbsolutePosition.Y < 40 or window or canDrag)
		then
			if canDrag then
				draggingOverlay = true
			end
			local anchorOffset = Vector2.new(obj.AbsoluteSize.X * obj.AnchorPoint.X, obj.AbsoluteSize.Y * obj.AnchorPoint.Y)
			local anchorWorld = obj.AbsolutePosition + anchorOffset
			local dragPosition = Vector2.new(anchorWorld.X - inputObj.Position.X, anchorWorld.Y - inputObj.Position.Y + guiService:GetGuiInset().Y) / scale.Scale
			local changed = inputService.InputChanged:Connect(function(input)
				if input.UserInputType == (inputObj.UserInputType == Enum.UserInputType.MouseButton1 and Enum.UserInputType.MouseMovement or Enum.UserInputType.Touch) then
					local position = input.Position
					if inputService:IsKeyDown(Enum.KeyCode.LeftShift) then
						dragPosition = (dragPosition // 3) * 3
						position = (position // 3) * 3
					end
					local newPos = UDim2.fromOffset((position.X / scale.Scale) + dragPosition.X, (position.Y / scale.Scale) + dragPosition.Y)
					obj.Position = newPos
					if onDrag then
						onDrag(newPos)
					end
				end
			end)

			local ended
			ended = inputObj.Changed:Connect(function()
				if inputObj.UserInputState == Enum.UserInputState.End then
					if canDrag then
						draggingOverlay = false
					end
					if changed then
						changed:Disconnect()
					end
					if ended then
						ended:Disconnect()
					end
				end
			end)
		end
	end)
end

-- Draggable overlay pieces that live inside a NoDrag overlay container
local overlayChildPositions = {}
local function registerOverlayPosition(name, object, apply)
	overlayChildPositions[name] = {Object = object, Apply = apply}
end
local function saveOverlayPosition(position)
	return {
		XScale = position.X.Scale,
		XOffset = position.X.Offset,
		YScale = position.Y.Scale,
		YOffset = position.Y.Offset
	}
end
local function applyOverlayPosition(entry, data)
	if not data then return end
	local pos = typeof(data) == 'UDim2' and data or UDim2.new(
		data.XScale or 0,
		data.XOffset or 0,
		data.YScale or 0,
		data.YOffset or 0
	)
	entry.Object.Position = pos
	if entry.Apply then
		entry.Apply(pos)
	end
end

local function randomString()
	local array = {}
	for i = 1, math.random(10, 100) do
		array[i] = string.char(math.random(32, 126))
	end
	return table.concat(array)
end

if inputService.TouchEnabled then
	writefile('newvape/profiles/gui.txt', 'new')
	return
end

do
	-- Load SF-Pro-Rounded-Regular.otf through getvapeasset (with a FontFamily descriptor so Roblox renders it)
	local sfFont = getSFProFont()
	uipallet.Font = sfFont or Font.fromEnum(Enum.Font.BuilderSans)
	if sfFont then
		local okSemi, semiFont = pcall(Font.new, sfFont.Family, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
		local okLight, lightFont = pcall(Font.new, sfFont.Family, Enum.FontWeight.Light, Enum.FontStyle.Normal)
		uipallet.FontSemiBold = okSemi and semiFont or sfFont
		uipallet.FontLight = okLight and lightFont or sfFont
	else
		uipallet.FontSemiBold = Font.fromEnum(Enum.Font.BuilderSansMedium)
		uipallet.FontLight = Font.fromEnum(Enum.Font.BuilderSans)
	end
	uipallet.FontDisplay = uipallet.Font
	uipallet.FontIcon1 = uipallet.Font
	uipallet.FontIcon3 = uipallet.Font

	local res = isfile('newvape/profiles/color.txt') and loadJson('newvape/profiles/color.txt')
	if res then
		uipallet.Main = res.Main and Color3.fromRGB(unpack(res.Main)) or uipallet.Main
		uipallet.Text = res.Text and Color3.fromRGB(unpack(res.Text)) or uipallet.Text
		if not sfFont and res.Font then
			uipallet.Font = Font.new(
				res.Font:find('rbxasset') and res.Font or string.format('rbxasset://fonts/families/%s.json', res.Font)
			)
			uipallet.FontSemiBold = Font.new(uipallet.Font.Family, Enum.FontWeight.SemiBold)
			uipallet.FontLight = Font.new(uipallet.Font.Family, Enum.FontWeight.Light)
			uipallet.FontDisplay = uipallet.Font
			uipallet.FontIcon1 = uipallet.Font
			uipallet.FontIcon3 = uipallet.Font
		end
	end

	uipallet.FontMinecraft = getMinecraftFont()
	fontsize.Font = uipallet.Font
end

do
	local function getBlendFactor(vec)
		return math.sin(DateTime.now().UnixTimestampMillis / 600 + vec.X * 0.005 + vec.Y * 0.06) * 0.5 + 0.5
	end

	function color.Dark(col, num)
		local h, s, v = col:ToHSV()
		return Color3.fromHSV(h, s, math.clamp(select(3, uipallet.Main:ToHSV()) > 0.5 and v + num or v - num, 0, 1))
	end

	function color.Light(col, num)
		local h, s, v = col:ToHSV()
		return Color3.fromHSV(h, s, math.clamp(select(3, uipallet.Main:ToHSV()) > 0.5 and v - num or v + num, 0, 1))
	end

	function mainapi:Color(h)
		local s = 0.75 + (0.15 * math.min(h / 0.03, 1))
		if h > 0.57 then
			s = 0.9 - (0.4 * math.min((h - 0.57) / 0.09, 1))
		end
		if h > 0.66 then
			s = 0.5 + (0.4 * math.min((h - 0.66) / 0.16, 1))
		end
		if h > 0.87 then
			s = 0.9 - (0.15 * math.min((h - 0.87) / 0.13, 1))
		end
		return h, s, 1
	end

	function mainapi:TextColor(h, s, v, col)
		if v < 0.7 then
			return Color3.new(1, 1, 1)
		end
		if s < 0.6 or h > 0.04 and h < 0.56 then
			return col or color.Light(uipallet.Main, 0.14)
		end
		return Color3.new(1, 1, 1)
	end

	function mainapi:RiseColor(vec)
		local blend = getBlendFactor(vec)
		if uipallet.ThirdColor then
			if blend <= 0.5 then
				return uipallet.MainColor:Lerp(uipallet.SecondaryColor, blend * 2)
			end
			return uipallet.SecondaryColor:Lerp(uipallet.ThirdColor, (blend - 0.5) * 2)
		end
		return uipallet.SecondaryColor:Lerp(uipallet.MainColor, blend)
	end

	function mainapi:RiseColorCustom(v, offset)
		local blend = getBlendFactor(Vector2.new(offset))
		if v[3] then
			if blend <= 0.5 then
				return v[1]:Lerp(v[2], blend * 2)
			end
			return v[2]:Lerp(v[3], (blend - 0.5) * 2)
		end
		return v[2]:Lerp(v[1], blend)
	end

	function mainapi:RiseThemeColor(offset)
		if uipallet.MainColor and uipallet.SecondaryColor then
			offset = offset or 0
			return self:RiseColor(Vector2.new(offset, offset * 0.5))
		end
		return Color3.fromHSV(self.GUIColor.Hue, self.GUIColor.Sat, self.GUIColor.Value)
	end
end

do
	function tween:Tween(obj, tweeninfo, goal, tab, bypass)
		ensureIdentity()
		tab = tab or self.tweens
		if tab[obj] then
			tab[obj]:Cancel()
			tab[obj] = nil
		end

		if bypass or obj.Parent and obj.Visible then
			tab[obj] = tweenService:Create(obj, tweeninfo, goal)
			tab[obj].Completed:Once(function()
				if tab then
					tab[obj] = nil
					tab = nil
				end
			end)
			tab[obj]:Play()
		else
			for i, v in goal do
				obj[i] = v
			end
		end
	end

	function tween:Cancel(obj)
		if self.tweens[obj] then
			self.tweens[obj]:Cancel()
			self.tweens[obj] = nil
		end
	end
end

mainapi.Libraries = {
	color = color,
	getvapeasset = getvapeasset,
	getfontsize = getfontsize,
	tween = tween,
	uipallet = uipallet,
}

local components
components = {
	Button = function(optionsettings, children, api)
		local button = Instance.new('TextButton')
		button.Name = optionsettings.Name..'Button'
		button.Size = UDim2.new(1, 0, 0, 28)
		button.BackgroundTransparency = 1
		button.Text = ''
		button.Visible = optionsettings.Visible == nil or optionsettings.Visible
		button.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, 0)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = button
		optionsettings.Function = optionsettings.Function or function() end
		
		button.MouseButton1Click:Connect(function() optionsettings.Function() end)
	end,
	ColorSlider = function(optionsettings, children, api)
		local optionapi = {
			Type = 'ColorSlider',
			Hue = optionsettings.DefaultHue or 0.44,
			Sat = optionsettings.DefaultSat or 1,
			Value = optionsettings.DefaultValue or 1,
			Opacity = optionsettings.DefaultOpacity or 1,
			Rainbow = false,
			RiseTheme = optionsettings.UseRiseTheme == true,
			RiseThemeOffset = optionsettings.RiseThemeOffset or 0,
			Index = 0
		}
		
		local startpos = getfontsize(optionsettings.Name, 18, uipallet.Font).X + (optionsettings.Darker and 20 or 0) + 26
		local slider = Instance.new('TextButton')
		slider.Name = optionsettings.Name..'Slider'
		slider.Size = UDim2.new(1, 0, 0, 28)
		slider.BackgroundTransparency = 1
		slider.Text = ''
		slider.Visible = optionsettings.Visible == nil or optionsettings.Visible
		slider.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, 0)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = slider
		local valuebutton = Instance.new('TextButton')
		valuebutton.Name = 'Value'
		valuebutton.Size = UDim2.new(1, -13, 1, 0)
		valuebutton.Position = UDim2.fromOffset(startpos + 210, 0)
		valuebutton.BackgroundTransparency = 1
		valuebutton.Text = '0, 255, 60'
		valuebutton.TextColor3 = color.Dark(uipallet.Text, 0.21)
		valuebutton.TextSize = 18
		valuebutton.TextXAlignment = Enum.TextXAlignment.Left
		valuebutton.FontFace = uipallet.Font
		valuebutton.Parent = slider
		local valuebox = Instance.new('TextBox')
		valuebox.Name = 'Box'
		valuebox.Size = valuebutton.Size
		valuebox.Position = valuebutton.Position
		valuebox.BackgroundTransparency = 1
		valuebox.Text = valuebutton.Text
		valuebox.TextColor3 = color.Dark(uipallet.Text, 0.21)
		valuebox.TextSize = 18
		valuebox.TextXAlignment = Enum.TextXAlignment.Left
		valuebox.FontFace = uipallet.Font
		valuebox.ClearTextOnFocus = false
		valuebox.Visible = false
		valuebox.Parent = slider
		local bkg = Instance.new('Frame')
		bkg.Name = 'Slider'
		bkg.Size = UDim2.fromOffset(200, 4)
		bkg.Position = UDim2.fromOffset(startpos, 13)
		bkg.BackgroundColor3 = Color3.new(1, 1, 1)
		bkg.Parent = slider
		addCorner(bkg, UDim.new(1, 0))
		local fill = bkg:Clone()
		fill.Name = 'Fill'
		fill.Size = UDim2.fromScale(0.44, 1)
		fill.Position = UDim2.new()
		fill.BackgroundTransparency = 1
		fill.Parent = bkg
		local rainbowTable = {}
		for i = 0, 1, 0.1 do
			table.insert(rainbowTable, ColorSequenceKeypoint.new(i, Color3.fromHSV(i, 1, 1)))
		end
		local gradient = Instance.new('UIGradient')
		gradient.Color = ColorSequence.new(rainbowTable)
		gradient.Parent = bkg
		local knob = Instance.new('Frame')
		knob.Name = 'Knob'
		knob.Size = UDim2.fromOffset(10, 10)
		knob.Position = UDim2.new(1, -5, 0, -3)
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.Parent = fill
		addCorner(knob, UDim.new(1, 0))
		optionsettings.Function = optionsettings.Function or function() end
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {
				Hue = self.Hue,
				Sat = self.Sat,
				Value = self.Value,
				Opacity = self.Opacity,
				Rainbow = self.Rainbow,
				RiseTheme = self.RiseTheme
			}
		end
		
		function optionapi:Load(tab)
			if tab.RiseTheme ~= nil and tab.RiseTheme ~= self.RiseTheme then
				self:ToggleRiseTheme()
			end
			if tab.Rainbow ~= self.Rainbow then
				self:Toggle()
			end
			if self.Hue ~= tab.Hue or self.Sat ~= tab.Sat or self.Value ~= tab.Value or self.Opacity ~= tab.Opacity then
				self:SetValue(tab.Hue, tab.Sat, tab.Value, tab.Opacity)
			elseif self.RiseTheme then
				self:SetValue()
			end
		end
		
		function optionapi:SetValue(h, s, v, o)
			self.Hue = h or self.Hue
			self.Sat = s or self.Sat
			self.Value = v or self.Value
			self.Opacity = o or self.Opacity
			if self.RiseTheme then
				self.Hue, self.Sat, self.Value = mainapi:RiseThemeColor(self.RiseThemeOffset):ToHSV()
			end
			if self.Rainbow or self.RiseTheme then
				fill.Size = UDim2.fromScale(math.clamp(self.Hue, 0, 0.99), 1)
				valuebutton.Text = self.Rainbow and 'Rainbow' or 'Rise Theme'
			else
				tween:Tween(fill, uipallet.Tween, {
					Size = UDim2.fromScale(math.clamp(self.Hue, 0, 0.99), 1)
				})
				local text = Color3.fromHSV(self.Hue, self.Sat, self.Value)
				valuebutton.Text = math.round(text.R * 255)..', '..math.round(text.G * 255)..', '..math.round(text.B * 255)
			end
			optionsettings.Function(self.Hue, self.Sat, self.Value, self.Opacity)
		end
		
		function optionapi:Toggle()
			self.Rainbow = not self.Rainbow
			if self.Rainbow then
				table.insert(mainapi.RainbowTable, self)
			else
				local ind = table.find(mainapi.RainbowTable, self)
				if ind then
					table.remove(mainapi.RainbowTable, ind)
				end
			end
		end
		
		function optionapi:ToggleRiseTheme()
			self.RiseTheme = not self.RiseTheme
			if self.RiseTheme and self.Rainbow then
				self:Toggle()
			end
			local ind = table.find(mainapi.RiseThemeSliders, self)
			if self.RiseTheme then
				if not ind then
					table.insert(mainapi.RiseThemeSliders, self)
				end
			elseif ind then
				table.remove(mainapi.RiseThemeSliders, ind)
			end
			self:SetValue()
		end
		if optionapi.RiseTheme then
			table.insert(mainapi.RiseThemeSliders, optionapi)
		end
		
		local doubleClick = tick()
		slider.InputBegan:Connect(function(inputObj)
			if inputObj.UserInputType == Enum.UserInputType.MouseButton2 then
				optionapi:ToggleRiseTheme()
				return
			end
			if (inputObj.UserInputType == Enum.UserInputType.MouseButton1 or inputObj.UserInputType == Enum.UserInputType.Touch) then
				if doubleClick > tick() then
					optionapi:Toggle()
				end
				doubleClick = tick() + 0.3
				local changed = inputService.InputChanged:Connect(function(input)
					if input.UserInputType == (inputObj.UserInputType == Enum.UserInputType.MouseButton1 and Enum.UserInputType.MouseMovement or Enum.UserInputType.Touch) then
						optionapi:SetValue(math.clamp((input.Position.X - bkg.AbsolutePosition.X) / bkg.AbsoluteSize.X, 0, 1))
					end
				end)
		
				local ended
				ended = inputObj.Changed:Connect(function()
					if inputObj.UserInputState == Enum.UserInputState.End then
						if changed then
							changed:Disconnect()
						end
						if ended then
							ended:Disconnect()
						end
					end
				end)
			end
		end)
		valuebutton.MouseButton1Click:Connect(function()
			valuebutton.Visible = false
			valuebox.Visible = true
			valuebox:CaptureFocus()
			local text = Color3.fromHSV(optionapi.Hue, optionapi.Sat, optionapi.Value)
			valuebox.Text = math.round(text.R * 255)..', '..math.round(text.G * 255)..', '..math.round(text.B * 255)
		end)
		valuebox.FocusLost:Connect(function(enter)
			valuebutton.Visible = true
			valuebox.Visible = false
			if enter then
				local commas = valuebox.Text:split(',')
				local suc, res = pcall(function()
					return tonumber(commas[1]) and Color3.fromRGB(tonumber(commas[1]), tonumber(commas[2]), tonumber(commas[3])) or Color3.fromHex(valuebox.Text)
				end)
				if suc then
					if optionapi.Rainbow then
						optionapi:Toggle()
					end
					optionapi:SetValue(res:ToHSV())
				end
			end
		end)
		
		optionapi.Object = slider
		api.Options[optionsettings.Name] = optionapi
		
		return optionapi
	end,
	Dropdown = function(optionsettings, children, api)
		local optionapi = {
			Type = 'Dropdown',
			Value = optionsettings.List[1] or 'None',
			Index = 0
		}
		
		local dropdown = Instance.new('TextButton')
		dropdown.Name = optionsettings.Name..'Dropdown'
		dropdown.Size = UDim2.new(1, 0, 0, 28)
		dropdown.BackgroundTransparency = 1
		dropdown.Text = ''
		dropdown.Visible = optionsettings.Visible == nil or optionsettings.Visible
		dropdown.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, 0)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name..': '..optionapi.Value
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = dropdown
		optionsettings.Function = optionsettings.Function or function() end
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {Value = self.Value}
		end
		
		function optionapi:Load(tab)
			if self.Value ~= tab.Value then
				self:SetValue(tab.Value)
			end
		end
		
		function optionapi:Change(list)
			optionsettings.List = list or {}
			if not table.find(optionsettings.List, self.Value) then
				self:SetValue(self.Value)
			end
		end
		
		function optionapi:SetValue(val, mouse)
			self.Value = table.find(optionsettings.List, val) and val or optionsettings.List[1] or 'None'
			title.Text = optionsettings.Name..': '..self.Value
			optionsettings.Function(self.Value, mouse)
		end
		
		dropdown.MouseButton1Click:Connect(function()
			optionapi:SetValue(optionsettings.List[(table.find(optionsettings.List, optionapi.Value) % #optionsettings.List) + 1], true)
		end)
		dropdown.MouseButton2Click:Connect(function()
			local num = table.find(optionsettings.List, optionapi.Value) - 1
			optionapi:SetValue(optionsettings.List[num < 1 and #optionsettings.List or num], true)
		end)
		
		optionapi.Object = dropdown
		api.Options[optionsettings.Name] = optionapi
		
		return optionapi
	end,
	Font = function(optionsettings, children, api)
		local fonts = {
			optionsettings.Blacklist,
			'Custom'
		}
		for _, v in Enum.Font:GetEnumItems() do
			if not table.find(fonts, v.Name) then table.insert(fonts, v.Name) end
		end
		
		local optionapi = {Value = Font.fromEnum(Enum.Font[fonts[1]])}
		local fontdropdown
		local fontbox
		optionsettings.Function = optionsettings.Function or function() end
		
		fontdropdown = components.Dropdown({
			Name = optionsettings.Name,
			List = fonts,
			Function = function(val)
				fontbox.Object.Visible = val == 'Custom' and fontdropdown.Object.Visible
				if val ~= 'Custom' then
					optionapi.Value = Font.fromEnum(Enum.Font[val])
					optionsettings.Function(optionapi.Value)
				else
					pcall(function()
						optionapi.Value = Font.fromId(tonumber(fontbox.Value))
					end)
					optionsettings.Function(optionapi.Value)
				end
			end,
			Darker = optionsettings.Darker,
			Visible = optionsettings.Visible
		}, children, api)
		optionapi.Object = fontdropdown.Object
		fontbox = components.TextBox({
			Name = optionsettings.Name..' Asset',
			Placeholder = 'font (rbxasset)',
			Function = function()
				if fontdropdown.Value == 'Custom' then
					pcall(function()
						optionapi.Value = Font.fromId(tonumber(fontbox.Value))
					end)
					optionsettings.Function(optionapi.Value)
				end
			end,
			Visible = false,
			Darker = true
		}, children, api)
		
		fontdropdown.Object:GetPropertyChangedSignal('Visible'):Connect(function()
			fontbox.Object.Visible = fontdropdown.Object.Visible and fontdropdown.Value == 'Custom'
		end)
		
		return optionapi
	end,
	Slider = function(optionsettings, children, api)
		local optionapi = {
			Type = 'Slider',
			Value = optionsettings.Default or optionsettings.Min,
			Max = optionsettings.Max,
			Index = getTableSize(api.Options)
		}
		
		local startpos = getfontsize(optionsettings.Name, 18, uipallet.Font).X + (optionsettings.Darker and 20 or 0) + 26
		local slider = Instance.new('TextButton')
		slider.Name = optionsettings.Name..'Slider'
		slider.Size = UDim2.new(1, 0, 0, 28)
		slider.BackgroundTransparency = 1
		slider.Text = ''
		slider.Visible = optionsettings.Visible == nil or optionsettings.Visible
		slider.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, 0)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = slider
		local valuebutton = Instance.new('TextButton')
		valuebutton.Name = 'Value'
		valuebutton.Size = UDim2.new(1, -13, 1, 0)
		valuebutton.Position = UDim2.fromOffset(startpos + 210, 0)
		valuebutton.BackgroundTransparency = 1
		valuebutton.Text = optionapi.Value..(optionsettings.Suffix and ' '..(type(optionsettings.Suffix) == 'function' and optionsettings.Suffix(optionapi.Value) or optionsettings.Suffix) or '')
		valuebutton.TextColor3 = color.Dark(uipallet.Text, 0.21)
		valuebutton.TextSize = 18
		valuebutton.TextXAlignment = Enum.TextXAlignment.Left
		valuebutton.FontFace = uipallet.Font
		valuebutton.Parent = slider
		local valuebox = Instance.new('TextBox')
		valuebox.Name = 'Box'
		valuebox.Size = valuebutton.Size
		valuebox.Position = valuebutton.Position
		valuebox.BackgroundTransparency = 1
		valuebox.Text = optionapi.Value
		valuebox.TextColor3 = color.Dark(uipallet.Text, 0.21)
		valuebox.TextSize = 18
		valuebox.TextXAlignment = Enum.TextXAlignment.Left
		valuebox.FontFace = uipallet.Font
		valuebox.ClearTextOnFocus = false
		valuebox.Visible = false
		valuebox.Parent = slider
		local bkg = Instance.new('Frame')
		bkg.Name = 'Slider'
		bkg.Size = UDim2.fromOffset(200, 4)
		bkg.Position = UDim2.fromOffset(startpos, 13)
		bkg.BackgroundColor3 = uipallet.Main
		bkg.Parent = slider
		addCorner(bkg, UDim.new(1, 0))
		local fill = bkg:Clone()
		fill.Name = 'Fill'
		fill.Size = UDim2.fromScale(math.clamp((optionapi.Value - optionsettings.Min) / optionsettings.Max, 0, 1), 1)
		fill.Position = UDim2.new()
		fill.BackgroundColor3 = color.Dark(uipallet.MainColor, 0.5)
		fill.Parent = bkg
		local knob = Instance.new('Frame')
		knob.Name = 'Knob'
		knob.Size = UDim2.fromOffset(10, 10)
		knob.Position = UDim2.new(1, -5, 0, -3)
		knob.BackgroundColor3 = uipallet.MainColor
		knob.Parent = fill
		addCorner(knob, UDim.new(1, 0))
		optionsettings.Function = optionsettings.Function or function() end
		optionsettings.Decimal = optionsettings.Decimal or 1
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {
				Value = self.Value,
				Max = self.Max
			}
		end
		
		function optionapi:Load(tab)
			local newval = tab.Value == tab.Max and tab.Max ~= self.Max and self.Max or tab.Value
			if self.Value ~= newval then
				self:SetValue(newval, nil, true)
			end
		end
		
		function optionapi:Color(hue, sat, val, rainbowcheck)
			fill.BackgroundColor3 = color.Dark(uipallet.MainColor, 0.5)
			knob.BackgroundColor3 = uipallet.MainColor
		end
		
		function optionapi:SetValue(value, pos, final)
			if tonumber(value) == math.huge or value ~= value then return end
			local check = self.Value ~= value
			self.Value = value
			tween:Tween(fill, uipallet.Tween, {
				Size = UDim2.fromScale(math.clamp(pos or math.clamp(value / optionsettings.Max, 0, 1), 0, 1), 1)
			})
			valuebutton.Text = self.Value..(optionsettings.Suffix and ' '..(type(optionsettings.Suffix) == 'function' and optionsettings.Suffix(self.Value) or optionsettings.Suffix) or '')
			if check or final then
				optionsettings.Function(value, final)
			end
		end
		
		slider.InputBegan:Connect(function(inputObj)
			if (inputObj.UserInputType == Enum.UserInputType.MouseButton1 or inputObj.UserInputType == Enum.UserInputType.Touch) then
				local newPosition = math.clamp((inputObj.Position.X - bkg.AbsolutePosition.X) / bkg.AbsoluteSize.X, 0, 1)
				optionapi:SetValue(math.floor((optionsettings.Min + (optionsettings.Max - optionsettings.Min) * newPosition) * optionsettings.Decimal) / optionsettings.Decimal, newPosition)
				local lastValue = optionapi.Value
				local lastPosition = newPosition
		
				local changed = inputService.InputChanged:Connect(function(input)
					if input.UserInputType == (inputObj.UserInputType == Enum.UserInputType.MouseButton1 and Enum.UserInputType.MouseMovement or Enum.UserInputType.Touch) then
						local newPosition = math.clamp((input.Position.X - bkg.AbsolutePosition.X) / bkg.AbsoluteSize.X, 0, 1)
						optionapi:SetValue(math.floor((optionsettings.Min + (optionsettings.Max - optionsettings.Min) * newPosition) * optionsettings.Decimal) / optionsettings.Decimal, newPosition)
						lastValue = optionapi.Value
						lastPosition = newPosition
					end
				end)
		
				local ended
				ended = inputObj.Changed:Connect(function()
					if inputObj.UserInputState == Enum.UserInputState.End then
						if changed then
							changed:Disconnect()
						end
						if ended then
							ended:Disconnect()
						end
						optionapi:SetValue(lastValue, lastPosition, true)
					end
				end)
			end
		end)
		valuebutton.MouseButton1Click:Connect(function()
			valuebutton.Visible = false
			valuebox.Visible = true
			valuebox.Text = optionapi.Value
			valuebox:CaptureFocus()
		end)
		valuebox.FocusLost:Connect(function(enter)
			valuebutton.Visible = true
			valuebox.Visible = false
			if enter and tonumber(valuebox.Text) then
				optionapi:SetValue(tonumber(valuebox.Text), nil, true)
			end
		end)
		
		optionapi.Object = slider
		api.Options[optionsettings.Name] = optionapi
		
		return optionapi
	end,
	Targets = function(optionsettings, children, api)
		local optionapi = {
			Type = 'Targets',
			Index = getTableSize(api.Options)
		}
		
		local textlist = components.Toggle({
			Name = 'Targets',
			Function = function(callback)
				optionapi.Players.Object.Visible = callback
				optionapi.NPCs.Object.Visible = callback
				optionapi.Invisible.Object.Visible = callback
				optionapi.Walls.Object.Visible = callback
			end
		}, children, api)
		optionsettings.Function = optionsettings.Function or function() end
		
		function optionapi:Save(tab)
			tab.Targets = {
				Players = self.Players.Enabled,
				NPCs = self.NPCs.Enabled,
				Invisible = self.Invisible.Enabled,
				Walls = self.Walls.Enabled
			}
		end
		
		function optionapi:Load(tab)
			if self.Players.Enabled ~= tab.Players then
				self.Players:Toggle()
			end
			if self.NPCs.Enabled ~= tab.NPCs then
				self.NPCs:Toggle()
			end
			if self.Invisible.Enabled ~= tab.Invisible then
				self.Invisible:Toggle()
			end
			if self.Walls.Enabled ~= tab.Walls then
				self.Walls:Toggle()
			end
		end
		
		function optionapi:Color(hue, sat, val, rainbowcheck)
			for _, v in {textlist, self.Players, self.NPCs, self.Invisible, self.Walls} do
				v:Color(hue, sat, val, rainbowcheck)
			end
		end
		
		optionapi.Players = components.Toggle({
			Name = 'Players',
			Function = optionsettings.Function,
			Special = true,
			Darker = true,
			Visible = false
		}, children, api)
		optionapi.NPCs = components.Toggle({
			Name = 'NPCs',
			Function = optionsettings.Function,
			Special = true,
			Darker = true,
			Visible = false
		}, children, api)
		optionapi.Invisible = components.Toggle({
			Name = 'Ignore invisible',
			Function = optionsettings.Function,
			Special = true,
			Darker = true,
			Visible = false
		}, children, api)
		optionapi.Walls = components.Toggle({
			Name = 'Ignore behind walls',
			Function = optionsettings.Function,
			Special = true,
			Darker = true,
			Visible = false
		}, children, api)
		if optionsettings.Players then
			optionapi.Players:Toggle()
		end
		if optionsettings.NPCs then
			optionapi.NPCs:Toggle()
		end
		if optionsettings.Invisible then
			optionapi.Invisible:Toggle()
		end
		if optionsettings.Walls then
			optionapi.Walls:Toggle()
		end
		
		optionapi.Object = textlist.Object
		api.Options.Targets = optionapi
		
		return optionapi
	end,
	TextBox = function(optionsettings, children, api)
		local optionapi = {
			Type = 'TextBox',
			Value = optionsettings.Default or '',
			Index = 0
		}
		
		local textbox = Instance.new('TextButton')
		textbox.Name = optionsettings.Name..'TextBox'
		textbox.Size = UDim2.new(1, 0, 0, 55)
		textbox.BackgroundTransparency = 1
		textbox.Text = ''
		textbox.Visible = optionsettings.Visible == nil or optionsettings.Visible
		textbox.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, -27)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = textbox
		local box = Instance.new('TextBox')
		box.Size = UDim2.new(1, -13, 1, -28)
		box.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 28)
		box.BackgroundTransparency = 1
		box.Text = optionsettings.Default or ''
		box.PlaceholderText = optionsettings.Placeholder or 'Click to set'
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.TextColor3 = color.Dark(uipallet.Text, 0.21)
		box.PlaceholderColor3 = color.Dark(uipallet.Text, 0.31)
		box.TextSize = 18
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.FontFace = uipallet.Font
		box.ClearTextOnFocus = false
		box.Parent = textbox
		optionsettings.Function = optionsettings.Function or function() end
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {Value = self.Value}
		end
		
		function optionapi:Load(tab)
			if self.Value ~= tab.Value then
				self:SetValue(tab.Value)
			end
		end
		
		function optionapi:SetValue(val, enter)
			self.Value = val
			box.Text = val
			optionsettings.Function(enter)
		end
		
		textbox.MouseButton1Click:Connect(function()
			box:CaptureFocus()
		end)
		box.FocusLost:Connect(function(enter)
			optionapi:SetValue(box.Text, enter)
		end)
		box:GetPropertyChangedSignal('Text'):Connect(function()
			optionapi:SetValue(box.Text)
		end)
		
		optionapi.Object = textbox
		api.Options[optionsettings.Name] = optionapi
		
		return optionapi
	end,
	TextList = function(optionsettings, children, api)
		local optionapi = {
			Type = 'TextList',
			List = optionsettings.Default or {},
			ListEnabled = optionsettings.Default or {},
			Objects = {},
			Window = {Visible = false},
			Index = getTableSize(api.Options)
		}
		optionsettings.Color = optionsettings.Color or Color3.fromRGB(5, 134, 105)
		
		local textlist = Instance.new('TextButton')
		textlist.Name = optionsettings.Name..'TextList'
		textlist.Size = UDim2.new(1, 0, 0, 55)
		textlist.BackgroundTransparency = 1
		textlist.Text = ''
		textlist.Visible = optionsettings.Visible == nil or optionsettings.Visible
		textlist.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 0, 28)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = textlist
		local box = Instance.new('TextBox')
		box.Size = UDim2.new(1, -13, 0, 28)
		box.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 28)
		box.BackgroundTransparency = 1
		box.Text = ''
		box.PlaceholderText = optionsettings.Placeholder or 'Add entry...'
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.TextColor3 = color.Dark(uipallet.Text, 0.21)
		box.PlaceholderColor3 = color.Dark(uipallet.Text, 0.31)
		box.TextSize = 18
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.FontFace = uipallet.Font
		box.ClearTextOnFocus = false
		box.Parent = textlist
		local children = Instance.new('Frame')
		children.Size = UDim2.new()
		children.Position = UDim2.fromOffset(0, 55)
		children.BackgroundTransparency = 1
		children.Parent = textlist
		optionsettings.Function = optionsettings.Function or function() end
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {
				List = self.List,
				ListEnabled = self.ListEnabled
			}
		end
		
		function optionapi:Load(tab)
			self.List = tab.List or {}
			self.ListEnabled = tab.ListEnabled or {}
			self:ChangeValue()
		end
		
		function optionapi:Color(hue, sat, val, rainbowcheck)
			if children.Visible then
				if optionsettings.Profiles then
					if self.Selected then
						self.Selected.TextLabel.TextColor3 = uipallet.MainColor
					end
				else
					for _, object in self.Objects do
						object.Dot.Dot.BackgroundColor3 = uipallet.MainColor
					end
				end
			end
		end
		
		function optionapi:ChangeValue(val)
			if val then
				if optionsettings.Profiles then
					local ind = self:GetValue(val)
					if ind then
						if val ~= 'default' then
							table.remove(mainapi.Profiles, ind)
							if isfile('newvape/profiles/'..val..mainapi.Place..'.txt') and delfile then
								delfile('newvape/profiles/'..val..mainapi.Place..'.txt')
							end
						end
					else
						table.insert(mainapi.Profiles, {Name = val, Bind = ''})
					end
				else
					local ind = table.find(self.List, val)
					if ind then
						table.remove(self.List, ind)
						ind = table.find(self.ListEnabled, val)
						if ind then
							table.remove(self.ListEnabled, ind)
						end
					else
						table.insert(self.List, val)
						table.insert(self.ListEnabled, val)
					end
				end
			end
		
			optionsettings.Function(self.List)
			for _, v in self.Objects do
				v:Destroy()
			end
			table.clear(self.Objects)
			self.Selected = nil
		
			local list = (optionsettings.Profiles and mainapi.Profiles or self.List)
			for i, v in list do
				local enabled = table.find(self.ListEnabled, v)
				local object = Instance.new('TextButton')
				object.Size = UDim2.new(1, 0, 0, 28)
				object.Position = UDim2.fromOffset(title.Position.X.Offset + 7, -28 + (i * 28))
				object.BackgroundTransparency = 1
				object.Text = ''
				object.Parent = children
				local objecttitle = Instance.new('TextLabel')
				objecttitle.Size = UDim2.new(1, -13, 1, 0)
				objecttitle.Position = UDim2.fromOffset(13, 0)
				objecttitle.BackgroundTransparency = 1
				objecttitle.Text = optionsettings.Profiles and v.Name or v
				objecttitle.TextColor3 = color.Dark(uipallet.Text, 0.21)
				objecttitle.TextSize = 18
				objecttitle.TextXAlignment = Enum.TextXAlignment.Left
				objecttitle.FontFace = uipallet.Font
				objecttitle.Parent = object
				if optionsettings.Profiles then
					object.MouseButton1Click:Connect(function()
						mainapi:Save(v.Name)
						mainapi:Load(true)
					end)
					object.MouseButton2Click:Connect(function()
						if v.Name ~= mainapi.Profile then
							categoryapi:ChangeValue(v.Name)
						end
					end)
					if v.Name == mainapi.Profile then
						objecttitle.TextColor3 = uipallet.MainColor
						objecttitle.TextStrokeTransparency = 0.5
						self.Selected = object
					end
				else
					local objectdot = Instance.new('Frame')
					objectdot.Name = 'Dot'
					objectdot.Size = UDim2.fromOffset(10, 10)
					objectdot.Position = UDim2.fromOffset(getfontsize(v, 18, uipallet.Font).X + 22, 10)
					objectdot.BackgroundColor3 = uipallet.Main
					objectdot.Parent = object
					addCorner(objectdot, UDim.new(1, 0))
					local objectdotin = objectdot:Clone()
					objectdotin.Size = UDim2.fromOffset(enabled and 10 or 0, enabled and 10 or 0)
					objectdotin.Position = UDim2.fromScale(0.5, 0.5)
					objectdotin.AnchorPoint = Vector2.new(0.5, 0.5)
					objectdotin.BackgroundColor3 = uipallet.MainColor
					objectdotin.Parent = objectdot
					object.MouseButton1Click:Connect(function()
						local ind = table.find(self.ListEnabled, v)
						if ind then
							table.remove(self.ListEnabled, ind)
						else
							table.insert(self.ListEnabled, v)
						end
						objectdotin.Visible = true
						tween:Tween(objectdotin, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
							Size = UDim2.fromOffset((not ind) and 10 or 0, (not ind) and 10 or 0)
						})
						task.delay(0.1, function()
							objectdotin.Visible = objectdotin.Size ~= UDim2.new()
						end)
						optionsettings.Function()
					end)
					object.MouseButton2Click:Connect(function()
						self:ChangeValue(v)
					end)
				end
				table.insert(self.Objects, object)
			end
			children.Size = UDim2.new(1, 0, 0, (#list * 28))
			if children.Visible then
				textlist.Size = UDim2.new(1, 0, 0, 55 + children.Size.Y.Offset)
			end
		end
		
		if optionsettings.Profiles then
			function optionapi:GetValue(name)
				for i, v in mainapi.Profiles do
					if v.Name == name then
						return i
					end
				end
			end
		end
		
		box.FocusLost:Connect(function(enter)
			if enter and not table.find(optionapi.List, box.Text) then
				optionapi:ChangeValue(box.Text)
				box.Text = ''
			end
		end)
		textlist.MouseButton1Click:Connect(function()
			children.Visible = not children.Visible
			textlist.Size = UDim2.new(1, 0, 0, 55 + children.Size.Y.Offset)
		end)
		
		if optionsettings.Default then
			optionapi:ChangeValue()
		end
		optionapi.Object = textlist
		api.Options[optionsettings.Name] = optionapi
		
		return optionapi
	end,
	Toggle = function(optionsettings, children, api)
		local optionapi = {
			Type = 'Toggle',
			Enabled = false,
			Index = getTableSize(api.Options)
		}
		
		local toggle = Instance.new('TextButton')
		toggle.Name = optionsettings.Name..'Toggle'
		toggle.Size = UDim2.new(1, 0, 0, 28)
		toggle.BackgroundTransparency = 1
		toggle.Text = ''
		toggle.Visible = optionsettings.Visible == nil or optionsettings.Visible
		toggle.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, 0)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = toggle
		local knobholder = Instance.new('Frame')
		knobholder.Name = 'Knob'
		knobholder.Size = UDim2.fromOffset(10, 10)
		knobholder.Position = UDim2.fromOffset(getfontsize(optionsettings.Name, 18, uipallet.Font).X + (optionsettings.Darker and 20 or 0) + 22, 10)
		knobholder.BackgroundColor3 = uipallet.Main
		knobholder.Parent = toggle
		addCorner(knobholder, UDim.new(1, 0))
		local knob = knobholder:Clone()
		knob.Size = UDim2.new()
		knob.Position = UDim2.fromScale(0.5, 0.5)
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.BackgroundColor3 = uipallet.MainColor
		knob.Parent = knobholder
		optionsettings.Function = optionsettings.Function or function() end
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {Enabled = self.Enabled}
		end
		
		function optionapi:Load(tab)
			if self.Enabled ~= tab.Enabled then
				self:Toggle()
			end
		end
		
		function optionapi:Color(hue, sat, val, rainbowcheck)
			if self.Enabled then
				knob.BackgroundColor3 = uipallet.MainColor
			end
		end
		
		function optionapi:Toggle()
			self.Enabled = not self.Enabled
			knob.Visible = true
			tween:Tween(knob, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
				Size = UDim2.fromOffset(self.Enabled and 10 or 0, self.Enabled and 10 or 0)
			})
			task.delay(0.1, function()
				knob.Visible = knob.Size ~= UDim2.new() or self.Enabled
			end)
			optionsettings.Function(self.Enabled)
		end
		
		toggle.MouseButton1Click:Connect(function()
			optionapi:Toggle()
		end)
		
		if optionsettings.Default then
			optionapi:Toggle()
		end
		optionapi.Object = toggle
		if not optionsettings.Special then
			api.Options[optionsettings.Name] = optionapi
		end
		
		return optionapi
	end,
	TwoSlider = function(optionsettings, children, api)
		local optionapi = {
			Type = 'TwoSlider',
			ValueMin = optionsettings.DefaultMin or optionsettings.Min,
			ValueMax = optionsettings.DefaultMax or 10,
			Max = optionsettings.Max,
			Index = getTableSize(api.Options)
		}
		
		local startpos = getfontsize(optionsettings.Name, 18, uipallet.Font).X + (optionsettings.Darker and 20 or 0) + 26
		local slider = Instance.new('TextButton')
		slider.Name = optionsettings.Name..'Slider'
		slider.Size = UDim2.new(1, 0, 0, 28)
		slider.BackgroundTransparency = 1
		slider.Text = ''
		slider.Visible = optionsettings.Visible == nil or optionsettings.Visible
		slider.Parent = children
		local title = Instance.new('TextLabel')
		title.Size = UDim2.new(1, -13, 1, 0)
		title.Position = UDim2.fromOffset(13 + (optionsettings.Darker and 20 or 0), 0)
		title.BackgroundTransparency = 1
		title.Text = optionsettings.Name
		title.TextColor3 = color.Dark(uipallet.Text, 0.21)
		title.TextSize = 18
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.FontFace = uipallet.Font
		title.Parent = slider
		local valuebutton = Instance.new('TextButton')
		valuebutton.Name = 'Value'
		valuebutton.Size = UDim2.new(1, -13, 1, 0)
		valuebutton.Position = UDim2.fromOffset(startpos + 210, 0)
		valuebutton.BackgroundTransparency = 1
		valuebutton.Text = optionapi.ValueMin..' '..optionapi.ValueMax
		valuebutton.TextColor3 = color.Dark(uipallet.Text, 0.21)
		valuebutton.TextSize = 18
		valuebutton.TextXAlignment = Enum.TextXAlignment.Left
		valuebutton.FontFace = uipallet.Font
		valuebutton.Parent = slider
		local valuebox = Instance.new('TextBox')
		valuebox.Name = 'Box'
		valuebox.Size = valuebutton.Size
		valuebox.Position = valuebutton.Position
		valuebox.BackgroundTransparency = 1
		valuebox.Text = optionapi.ValueMin..' '..optionapi.ValueMax
		valuebox.TextColor3 = color.Dark(uipallet.Text, 0.21)
		valuebox.TextSize = 18
		valuebox.TextXAlignment = Enum.TextXAlignment.Left
		valuebox.FontFace = uipallet.Font
		valuebox.ClearTextOnFocus = false
		valuebox.Visible = false
		valuebox.Parent = slider
		local bkg = Instance.new('Frame')
		bkg.Name = 'Slider'
		bkg.Size = UDim2.fromOffset(200, 4)
		bkg.Position = UDim2.fromOffset(startpos, 13)
		bkg.BackgroundColor3 = uipallet.Main
		bkg.Parent = slider
		addCorner(bkg, UDim.new(1, 0))
		local fill = bkg:Clone()
		fill.Name = 'Fill'
		fill.Position = UDim2.fromScale(math.clamp(optionapi.ValueMin / optionsettings.Max, 0, 1), 0)
		fill.Size = UDim2.fromScale(math.clamp(math.clamp(optionapi.ValueMax / optionsettings.Max, 0, 1), 0, 1) - fill.Position.X.Scale, 1)
		fill.BackgroundColor3 = color.Dark(uipallet.MainColor, 0.5)
		fill.Parent = bkg
		local knob = Instance.new('Frame')
		knob.Name = 'Knob'
		knob.Size = UDim2.fromOffset(10, 10)
		knob.Position = UDim2.fromOffset(-5, -3)
		knob.BackgroundColor3 = uipallet.MainColor
		knob.Parent = fill
		addCorner(knob, UDim.new(1, 0))
		local knobmax = knob:Clone()
		knobmax.Name = 'KnobMax'
		knobmax.Position = UDim2.new(1, -5, 0, -3)
		knobmax.Parent = fill
		optionsettings.Function = optionsettings.Function or function() end
		optionsettings.Decimal = optionsettings.Decimal or 1
		local random = Random.new()
		
		function optionapi:Save(tab)
			tab[optionsettings.Name] = {
				ValueMin = self.ValueMin,
				ValueMax = self.ValueMax
			}
		end
		
		function optionapi:Load(tab)
			if self.ValueMin ~= tab.ValueMin then
				self:SetValue(false, tab.ValueMin)
			end
			if self.ValueMax ~= tab.ValueMax then
				self:SetValue(true, tab.ValueMax)
			end
		end
		
		function optionapi:Color(hue, sat, val, rainbowcheck)
			fill.BackgroundColor3 = color.Dark(uipallet.MainColor, 0.5)
			knob.BackgroundColor3 = uipallet.MainColor
			knobmax.BackgroundColor3 = uipallet.MainColor
		end
		
		function optionapi:GetRandomValue()
			return random:NextNumber(optionapi.ValueMin, optionapi.ValueMax)
		end
		
		function optionapi:SetValue(max, value)
			if tonumber(value) == math.huge or value ~= value then return end
			self[max and 'ValueMax' or 'ValueMin'] = value
			valuebutton.Text = self.ValueMin..' '..self.ValueMax
			local size = math.clamp(math.clamp(self.ValueMin / optionsettings.Max, 0, 1), 0.04, 0.96)
			tween:Tween(fill, TweenInfo.new(0.1), {
				Position = UDim2.fromScale(size, 0), Size = UDim2.fromScale(math.clamp(math.clamp(math.clamp(self.ValueMax / optionsettings.Max, 0.04, 0.96), 0.04, 0.96) - size, 0, 1), 1)
			})
		end
		
		slider.InputBegan:Connect(function(inputObj)
			if (inputObj.UserInputType == Enum.UserInputType.MouseButton1 or inputObj.UserInputType == Enum.UserInputType.Touch) then
				local maxCheck = (inputObj.Position.X - knobmax.AbsolutePosition.X) > -10
				local newPosition = math.clamp((inputObj.Position.X - bkg.AbsolutePosition.X) / bkg.AbsoluteSize.X, 0, 1)
				optionapi:SetValue(maxCheck, math.floor((optionsettings.Min + (optionsettings.Max - optionsettings.Min) * newPosition) * optionsettings.Decimal) / optionsettings.Decimal, newPosition)
		
				local changed = inputService.InputChanged:Connect(function(input)
					if input.UserInputType == (inputObj.UserInputType == Enum.UserInputType.MouseButton1 and Enum.UserInputType.MouseMovement or Enum.UserInputType.Touch) then
						local newPosition = math.clamp((input.Position.X - bkg.AbsolutePosition.X) / bkg.AbsoluteSize.X, 0, 1)
						optionapi:SetValue(maxCheck, math.floor((optionsettings.Min + (optionsettings.Max - optionsettings.Min) * newPosition) * optionsettings.Decimal) / optionsettings.Decimal, newPosition)
					end
				end)
		
				local ended
				ended = inputObj.Changed:Connect(function()
					if inputObj.UserInputState == Enum.UserInputState.End then
						if changed then
							changed:Disconnect()
						end
						if ended then
							ended:Disconnect()
						end
					end
				end)
			end
		end)
		valuebutton.MouseButton1Click:Connect(function()
			valuebutton.Visible = false
			valuebox.Visible = true
			valuebox.Text = optionapi.ValueMin..' '..optionapi.ValueMax
			valuebox:CaptureFocus()
		end)
		valuebox.FocusLost:Connect(function(enter)
			valuebutton.Visible = true
			valuebox.Visible = false
			if enter then
				for i, v in valuebox.Text:split(' ') do
					if tonumber(v) then
						optionapi:SetValue(i == 2, tonumber(v))
					end
				end
			end
		end)
		
		optionapi.Object = slider
		api.Options[optionsettings.Name] = optionapi
		
		return optionapi
	end,
	Divider = function(children, text)
		local divider = Instance.new('Frame')
		divider.Name = 'Divider'
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.BackgroundColor3 = color.Light(uipallet.Main, 0.02)
		divider.BorderSizePixel = 0
		divider.Parent = children
		if text then
			local label = Instance.new('TextLabel')
			label.Name = 'DividerLabel'
			label.Size = UDim2.fromOffset(218, 27)
			label.BackgroundTransparency = 1
			label.Text = '          '..text:upper()
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextColor3 = color.Dark(uipallet.Text, 0.43)
			label.TextSize = 9
			label.FontFace = uipallet.Font
			label.Parent = children
			divider.Position = UDim2.fromOffset(0, 26)
			divider.Parent = label
		end
	end
}

mainapi.Components = setmetatable(components, {
	__newindex = function(self, ind, func)
		for _, v in mainapi.Modules do
			rawset(v, 'Create'..ind, function(_, settings)
				return func(settings, v.Children, v)
			end)
		end
		if mainapi.Legit then
			for _, v in mainapi.Legit.Modules do
				rawset(v, 'Create'..ind, function(_, settings)
					return func(settings, v.Children, v)
				end)
			end
		end
		rawset(self, ind, func)
	end
})

function mainapi:UpdateTextGUI() end
function mainapi:UpdateGUI() end

task.spawn(function()
	repeat
		local hue = tick() * (0.2 * mainapi.RainbowSpeed.Value) % 1
		for _, v in mainapi.RainbowTable do
			v:SetValue(hue)
		end

		if mainapi.Categories.Themes and mainapi.Categories.Themes.Theme == 'Rainbow' then
			uipallet.MainColor = Color3.fromHSV(hue, 0.59, 1)
			uipallet.SecondaryColor = Color3.fromHSV((hue + 0.1) % 1, 0.59, 1)
		end

		mainapi:UpdateGUI(mainapi.GUIColor.Hue, mainapi.GUIColor.Sat, mainapi.GUIColor.Value, true)
		task.wait(1 / mainapi.RainbowUpdateSpeed.Value)
	until mainapi.Loaded == nil
end)

addMaid(mainapi)

function mainapi:CreateGUI()
	return self.Categories.Minigames:CreateModule({
		Name = 'Settings',
		Tooltip = 'Miscellaneous options for the utility.'
	})
end

-- Sidebar icons are drawn with frames so they stay crisp, single-colored and need no assets
local iconParts = setmetatable({}, {__mode = 'k'})

local function setIconColor(icon, col)
	if icon:IsA('TextLabel') then
		icon.TextColor3 = col
		return
	end
	for _, part in iconParts[icon] or {} do
		if part.stroke then
			part.stroke.Color = col
		else
			part.obj.BackgroundColor3 = col
		end
	end
end

local function makeIcon(kind, fallback)
	local height = STYLE.CategoryHeight
	local cy = height / 2
	local icon = Instance.new('Frame')
	icon.Size = UDim2.fromOffset(20, height)
	icon.BackgroundTransparency = 1
	icon.ZIndex = 2
	local parts = {}
	iconParts[icon] = parts

	-- x/y are relative to the icon's center line, radius can be a number or 'full'
	local function shape(x, y, w, h, radius, outline, rotation)
		local f = Instance.new('Frame')
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(x, cy + y)
		f.Size = UDim2.fromOffset(w, h)
		f.Rotation = rotation or 0
		f.BorderSizePixel = 0
		f.ZIndex = 2
		f.Parent = icon
		if radius then
			addCorner(f, radius == 'full' and UDim.new(1, 0) or UDim.new(0, radius))
		end
		if outline then
			f.BackgroundTransparency = 1
			local stroke = Instance.new('UIStroke')
			stroke.Thickness = 1.5
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = f
			table.insert(parts, {obj = f, stroke = stroke})
		else
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			table.insert(parts, {obj = f})
		end
		return f
	end

	if kind == 'search' then
		shape(8, -2, 12, 12, 'full', true)
		shape(15, 5, 2, 7, nil, false, -45)
	elseif kind == 'swords' then
		shape(10, 0, 2, 18, nil, false, 45)
		shape(10, 0, 2, 18, nil, false, -45)
		shape(6, 4, 7, 2, nil, false, 45)
		shape(14, 4, 7, 2, nil, false, -45)
	elseif kind == 'run' then
		shape(13, -6, 5, 5, 'full')
		shape(10.5, -1, 2, 9, nil, false, 20)
		shape(14, -1.5, 2, 7, nil, false, 60)
		shape(7, -2, 2, 6, nil, false, -50)
		shape(8.5, 6, 2, 8, nil, false, -30)
		shape(13.5, 6, 2, 8, nil, false, 35)
	elseif kind == 'user' then
		shape(10, 0, 18, 18, 'full', true)
		shape(10, -3, 5, 5, 'full')
		shape(10, 4, 9, 4, 2)
	elseif kind == 'eye' then
		shape(10, 0, 18, 11, 'full', true)
		shape(10, 0, 5, 5, 'full')
	elseif kind == 'ghost' then
		shape(10, 0, 14, 16, 7, true)
		shape(7.5, -2, 2, 2, 'full')
		shape(12.5, -2, 2, 2, 'full')
	elseif kind == 'folder' then
		shape(10, 1.5, 17, 12, 2, true)
		shape(5.5, -6, 6, 3, 1)
	else
		icon:Destroy()
		local label = Instance.new('TextLabel')
		label.Size = UDim2.fromOffset(20, height)
		label.BackgroundTransparency = 1
		label.Text = fallback or '•'
		label.TextSize = 16
		label.FontFace = uipallet.Font
		label.ZIndex = 2
		return label
	end

	return icon
end

-- Builds the "Name (Category)" + description layout used by module cards and search rows
local function addModuleLabels(parent, name, category, tooltip)
	tooltip = tostring(tooltip or 'None')
	local nameWidth = getfontsize(name, 21, uipallet.FontSemiBold).X
	local title = Instance.new('TextLabel')
	title.Name = 'Title'
	title.Size = UDim2.fromOffset(nameWidth + 6, 24)
	title.Position = UDim2.fromOffset(16, 12)
	title.BackgroundTransparency = 1
	title.Text = name
	title.TextColor3 = color.Dark(uipallet.Text, 0.21)
	title.TextSize = 21
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Top
	title.FontFace = uipallet.FontSemiBold
	title.Parent = parent
	if category then
		local tag = Instance.new('TextLabel')
		tag.Name = 'Category'
		tag.Size = UDim2.fromOffset(150, 24)
		tag.Position = UDim2.fromOffset(16 + nameWidth + 12, 15)
		tag.BackgroundTransparency = 1
		tag.Text = '('..tostring(category)..')'
		tag.TextColor3 = color.Dark(uipallet.Text, 0.6)
		tag.TextSize = 15
		tag.TextXAlignment = Enum.TextXAlignment.Left
		tag.TextYAlignment = Enum.TextYAlignment.Top
		tag.FontFace = uipallet.Font
		tag.Parent = parent
	end
	local desc = Instance.new('TextLabel')
	desc.Name = 'Description'
	desc.Size = UDim2.fromOffset(500, 24)
	desc.Position = UDim2.fromOffset(16, 43 - (tooltip:find('\n') and 10 or 0))
	desc.BackgroundTransparency = 1
	desc.Text = tooltip
	desc.TextColor3 = color.Dark(uipallet.Text, 0.6)
	desc.TextSize = 16
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextYAlignment = Enum.TextYAlignment.Top
	desc.FontFace = uipallet.Font
	desc.Parent = parent
	return title, desc
end

function mainapi:CreateCategory(categorysettings)
	local categoryapi = {Type = 'Category'}

	-- Deterministic sidebar slot so the highlight pill always lines up with its button
	local categoryindex = categorycount
	categorycount += 1
	local categoryY = STYLE.CategoryTop + categoryindex * (STYLE.CategoryHeight + STYLE.CategorySpacing)
	local labelWidth = getfontsize(categorysettings.Name, 17, uipallet.Font).X
	-- the pill hugs the label like the real Rise (icon + text + a little padding)
	local pillSize = UDim2.fromOffset(labelWidth + 52, STYLE.CategoryHeight)
	local pillPos = UDim2.fromOffset(STYLE.CategoryLeft, categoryY)
	local TITLE_IDLE, TITLE_ACTIVE = UDim2.fromOffset(30, 0), UDim2.fromOffset(36, 0)
	local ICON_IDLE, ICON_ACTIVE = UDim2.fromOffset(6, 0), UDim2.fromOffset(12, 0)
	local IDLE_COLOR = color.Dark(uipallet.Text, 0.16)

	local button = Instance.new('TextButton')
	button.Size = UDim2.fromOffset(STYLE.SidebarWidth - STYLE.CategoryLeft - 10, STYLE.CategoryHeight)
	button.BackgroundTransparency = 1
	button.Text = ''
	button.ZIndex = 2
	button.Parent = categoryholder
	local title = Instance.new('TextLabel')
	title.Name = 'Main'
	title.Size = UDim2.fromOffset(120, STYLE.CategoryHeight)
	title.Position = TITLE_IDLE
	title.BackgroundTransparency = 1
	title.Text = categorysettings.Name
	title.TextColor3 = IDLE_COLOR
	title.TextSize = 17
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.FontFace = uipallet.Font
	title.ZIndex = 2
	title.Parent = button
	local icon = makeIcon(STYLE.Icons[categorysettings.Name], categorysettings.RiseIcon)
	icon.Position = ICON_IDLE
	icon.Parent = button
	setIconColor(icon, IDLE_COLOR)
	local children = Instance.new('ScrollingFrame')
	children.Visible = false
	children.Size = UDim2.new(1, -222, 1, -16)
	children.Position = UDim2.fromOffset(216, 14)
	children.BackgroundTransparency = 1
	children.BorderSizePixel = 0
	children.ScrollBarThickness = 2
	children.ScrollBarImageColor3 = color.Dark(uipallet.Text, 0.56)
	children.TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png'
	children.BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png'
	children.Parent = mainframe
	local windowlist = Instance.new('UIListLayout')
	windowlist.SortOrder = Enum.SortOrder.LayoutOrder
	windowlist.FillDirection = Enum.FillDirection.Vertical
	windowlist.HorizontalAlignment = Enum.HorizontalAlignment.Left
	windowlist.VerticalAlignment = Enum.VerticalAlignment.Top
	windowlist.Padding = UDim.new(0, 14)
	windowlist.Parent = children

	--[[
		Search page: type to filter every module, click a row to toggle it
	]]
	if categorysettings.Name == 'Search' then
		local searchbox = Instance.new('TextBox')
		searchbox.Name = 'SearchBox'
		searchbox.Size = UDim2.fromOffset(566, 50)
		searchbox.LayoutOrder = -1
		searchbox.BackgroundTransparency = 1
		searchbox.Text = ''
		searchbox.PlaceholderText = 'Start typing to search...'
		searchbox.PlaceholderColor3 = color.Dark(uipallet.Text, 0.4)
		searchbox.TextColor3 = uipallet.Text
		searchbox.TextSize = 26
		searchbox.TextXAlignment = Enum.TextXAlignment.Center
		searchbox.ClearTextOnFocus = false
		searchbox.FontFace = uipallet.Font
		searchbox.Parent = children
		addCorner(searchbox, UDim.new(0, 12))
		local searchpad = Instance.new('UIPadding')
		searchpad.PaddingLeft = UDim.new(0, 0)
		searchpad.Parent = searchbox

		local rows = {}
		local expanded = {}

		-- gives a module's options back to its own card so they are never destroyed with a search row
		local function collapseRow(row)
			local info = expanded[row]
			if not info then return end
			expanded[row] = nil
			if info.conn then
				info.conn:Disconnect()
			end
			local frame, mod = info.frame, info.mod
			if frame and frame.Parent then
				frame.Visible = false
				if mod.Object and mod.Object.Parent then
					frame.Parent = mod.Object
					mod.Object.Size = UDim2.fromOffset(566, 76)
				else
					frame:Destroy()
				end
			end
			if row.Parent then
				tween:Tween(row, TweenInfo.new(0.25, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(566, 76)
				})
			end
		end

		local function collapseAll()
			for row in expanded do
				collapseRow(row)
			end
		end

		local function refreshSearch()
			ensureIdentity()
			collapseAll()
			for _, row in rows do
				row:Destroy()
			end
			table.clear(rows)

			local query = searchbox.Text:lower()
			local names = {}
			for name in mainapi.Modules do
				if query == '' or name:lower():find(query, 1, true) then
					table.insert(names, name)
				end
			end
			table.sort(names)

			for i, name in names do
				if i > 80 then break end
				local mod = mainapi.Modules[name]
				local row = Instance.new('TextButton')
				row.Name = name
				row.Size = UDim2.fromOffset(566, 76)
				row.LayoutOrder = i
				row.BackgroundColor3 = color.Light(uipallet.Main, 0.03)
				row.AutoButtonColor = false
				row.Text = ''
				row.Parent = children
				addCorner(row, UDim.new(0, 12))
				local rowtitle = addModuleLabels(row, name, mod.Category, mod.Tooltip)
				rowtitle.TextColor3 = mod.Enabled and mainapi:RiseColor(rowtitle.AbsolutePosition) or color.Dark(uipallet.Text, 0.21)
				row.MouseEnter:Connect(function()
					tween:Tween(row, uipallet.Tween, {
						BackgroundColor3 = color.Light(uipallet.Main, 0.055)
					})
				end)
				row.MouseLeave:Connect(function()
					tween:Tween(row, uipallet.Tween, {
						BackgroundColor3 = color.Light(uipallet.Main, 0.03)
					})
				end)
				row.MouseButton1Click:Connect(function()
					mod:Toggle()
					if mainapi.ToggleNotifications.Enabled then
						mainapi:CreateNotification('Toggled', 'Toggled '..name..' '..(mod.Enabled and 'on' or 'off'), 1)
					end
					mainapi:UpdateTextGUI()
					rowtitle.TextColor3 = mod.Enabled and mainapi:RiseColor(rowtitle.AbsolutePosition) or color.Dark(uipallet.Text, 0.21)
				end)
				row.MouseButton2Click:Connect(function()
					ensureIdentity()
					if expanded[row] then
						collapseRow(row)
						return
					end
					local frame = mod.OptionsFrame
					if not frame or not frame.Parent then return end
					local info = {mod = mod, frame = frame}
					expanded[row] = info
					frame.Parent = row
					frame.Position = UDim2.fromOffset(0, 68)
					frame.Visible = true
					local function resize()
						local height = (frame.Size.Y.Offset / scale.Scale) + 66
						tween:Tween(row, TweenInfo.new(math.min(height * 3, 450) / 1000, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
							Size = UDim2.fromOffset(566, height)
						})
					end
					info.conn = frame:GetPropertyChangedSignal('Size'):Connect(resize)
					resize()
				end)
				table.insert(rows, row)
			end
		end

		searchbox:GetPropertyChangedSignal('Text'):Connect(refreshSearch)
		children:GetPropertyChangedSignal('Visible'):Connect(function()
			if not children.Visible then
				collapseAll()
			end
		end)
		categoryapi.OnOpen = refreshSearch
		mainapi:Clean(clickgui:GetPropertyChangedSignal('Visible'):Connect(function()
			if clickgui.Visible and children.Visible then
				refreshSearch()
			end
		end))

		createHighlight(pillSize, pillPos)
		lastSelected = {button, children, title, icon}
		title.Position = TITLE_ACTIVE
		icon.Position = ICON_ACTIVE
		title.TextColor3 = uipallet.Text
		setIconColor(icon, uipallet.Text)
		children.Visible = true
	end

	function categoryapi:CreateModule(modulesettings)
		local moduleapi = {
			Enabled = false,
			Options = {},
			Bind = {},
			Index = modulesettings.Index or getTableSize(mainapi.Modules),
			ExtraText = modulesettings.ExtraText,
			Name = modulesettings.Name,
			Category = categorysettings.Name
		}
		mainapi:Remove(modulesettings.Name)

		local modulebutton = Instance.new('TextButton')
		modulebutton.Size = UDim2.fromOffset(566, 76)
		modulebutton.BackgroundColor3 = color.Light(uipallet.Main, 0.03)
		modulebutton.AutoButtonColor = false
		modulebutton.Text = ''
		modulebutton.Parent = children
		addCorner(modulebutton, UDim.new(0, 12))
		modulesettings.Tooltip = modulesettings.Tooltip or 'None'
		moduleapi.Tooltip = modulesettings.Tooltip
		local mtitle = addModuleLabels(modulebutton, modulesettings.Name, nil, modulesettings.Tooltip)
		local bindlabel = Instance.new('TextLabel')
		bindlabel.Name = 'BindLabel'
		bindlabel.Size = UDim2.fromOffset(200, 24)
		bindlabel.Position = UDim2.new(1, -216, 0, 14)
		bindlabel.BackgroundTransparency = 1
		bindlabel.Text = ''
		bindlabel.TextColor3 = color.Dark(uipallet.Text, 0.45)
		bindlabel.TextSize = 15
		bindlabel.TextXAlignment = Enum.TextXAlignment.Right
		bindlabel.TextYAlignment = Enum.TextYAlignment.Top
		bindlabel.FontFace = uipallet.Font
		bindlabel.Parent = modulebutton
		local modulechildren = Instance.new('Frame')
		modulechildren.Size = UDim2.fromOffset(570, 10)
		modulechildren.Position = UDim2.fromOffset(0, 68)
		modulechildren.BackgroundTransparency = 1
		modulechildren.BorderSizePixel = 0
		modulechildren.Visible = false
		modulechildren.Parent = modulebutton
		moduleapi.OptionsFrame = modulechildren
		local mwindowlist = Instance.new('UIListLayout')
		mwindowlist.SortOrder = Enum.SortOrder.LayoutOrder
		mwindowlist.FillDirection = Enum.FillDirection.Vertical
		mwindowlist.HorizontalAlignment = Enum.HorizontalAlignment.Left
		mwindowlist.VerticalAlignment = Enum.VerticalAlignment.Top
		mwindowlist.Parent = modulechildren
		modulesettings.Function = modulesettings.Function or function() end
		addMaid(moduleapi)

		function moduleapi:SetBind(tab)
			ensureIdentity()
			if type(tab) == 'table' and tab.Mobile then
				return
			end

			self.Bind = type(tab) == 'table' and table.clone(tab) or {}
			bindlabel.Text = #self.Bind > 0 and ('['..table.concat(self.Bind, '+')..']') or ''
		end

		function moduleapi:Toggle(multiple)
			if mainapi.ThreadFix then
				setthreadidentity(8)
			end
			self.Enabled = not self.Enabled
			tween:Tween(mtitle, TweenInfo.new(0.1), {
				TextColor3 = self.Enabled and mainapi:RiseColor(mtitle.AbsolutePosition) or color.Dark(uipallet.Text, 0.21)
			})
			if not self.Enabled then
				for _, v in self.Connections do
					v:Disconnect()
				end
				table.clear(self.Connections)
			end
			if not multiple then
				mainapi:UpdateTextGUI()
			end
			task.spawn(modulesettings.Function, self.Enabled)
		end

		for i, v in components do
			moduleapi['Create'..i] = function(self, optionsettings)
				return v(optionsettings, modulechildren, moduleapi)
			end
		end

		mwindowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
			if mainapi.ThreadFix then
				setthreadidentity(8)
			end
			modulechildren.Size = UDim2.fromOffset(570, mwindowlist.AbsoluteContentSize.Y + 10)
			if modulechildren.Visible then
				local height = (mwindowlist.AbsoluteContentSize.Y / scale.Scale) + 76
				tween:Tween(modulebutton, TweenInfo.new(math.min(height * 3, 450) / 1000, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(566, height)
				})
			end
		end)
		modulebutton.MouseEnter:Connect(function()
			tween:Tween(modulebutton, uipallet.Tween, {
				BackgroundColor3 = color.Light(uipallet.Main, 0.055)
			})
		end)
		modulebutton.MouseLeave:Connect(function()
			tween:Tween(modulebutton, uipallet.Tween, {
				BackgroundColor3 = color.Light(uipallet.Main, 0.03)
			})
		end)
		modulebutton.MouseButton1Click:Connect(function()
			if inputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				mainapi.Binding = moduleapi
				return
			end
			moduleapi:Toggle()
		end)
		modulebutton.MouseButton2Click:Connect(function()
			modulechildren.Visible = not modulechildren.Visible
			local height = modulechildren.Visible and (modulechildren.Size.Y.Offset / scale.Scale) + 66 or 76
			tween:Tween(modulebutton, TweenInfo.new(math.min(height * 3, 450) / 1000, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(566, height)
			})
		end)


		moduleapi.Object = modulebutton
		mainapi.Modules[modulesettings.Name] = moduleapi

		local sorting = {}
		for _, v in mainapi.Modules do
			sorting[v.Category] = sorting[v.Category] or {}
			table.insert(sorting[v.Category], v.Name)
		end

		for _, sort in sorting do
			table.sort(sort)
			for i, v in sort do
				mainapi.Modules[v].Index = i
				mainapi.Modules[v].Object.LayoutOrder = i
			end
		end

		return moduleapi
	end

	button.MouseButton1Click:Connect(function()
		ensureIdentity()
		if not guiTween or guiTween.PlaybackState ~= Enum.PlaybackState.Playing then
			local info = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			if lastSelected then
				tween:Tween(lastSelected[3], info, {
					Position = TITLE_IDLE
				})
				tween:Tween(lastSelected[4], info, {
					Position = ICON_IDLE
				})
				lastSelected[3].TextColor3 = color.Dark(uipallet.Text, 0.16)
				setIconColor(lastSelected[4], color.Dark(uipallet.Text, 0.16))
				lastSelected[2].Visible = false
			end
			lastSelected = {button, children, title, icon}
			tween:Tween(title, info, {
				Position = TITLE_ACTIVE
			})
			tween:Tween(icon, info, {
				Position = ICON_ACTIVE
			})
			createHighlight(pillSize, pillPos)
			title.TextColor3 = uipallet.Text
			setIconColor(icon, uipallet.Text)
			children.Visible = true
			if categoryapi.OnOpen then
				categoryapi.OnOpen()
			end
		end
	end)
	windowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
		if self.ThreadFix then
			setthreadidentity(8)
		end
		children.CanvasSize = UDim2.fromOffset(0, (windowlist.AbsoluteContentSize.Y / scale.Scale) + 10)
	end)

	self.Categories[categorysettings.RealName or categorysettings.Name] = categoryapi
	categoryapi.Object = button
	categoryapi.Sort = windowlist

	return categoryapi
end

function mainapi:CreateCategoryList(categorysettings)
	local module, list = self.Categories.Minigames:CreateModule({
		Name = categorysettings.Name,
		Tooltip = categorysettings.Tooltip or 'Miscellaneous options for the category.'
	})
	categorysettings.Function = categorysettings.Function or function() end
	module.List = {}
	module.ListEnabled = {}
	list = module:CreateTextList({
		Name = categorysettings.Name,
		Function = function()
			module.List = list.List
			module.ListEnabled = list.ListEnabled
			categorysettings.Function()
		end,
		Placeholder = categorysettings.Placeholder,
		Profiles = categorysettings.Profiles
	})

	for i, v in list do
		if type(v) == 'function' then
			module[i] = function(self, ...)
				v(list, ...)
			end
		end
	end

	self.Categories[categorysettings.Name] = module
	return module
end

function mainapi:CreateCategoryTheme(categorysettings)
	local colorsort
	local categoryapi = self:CreateCategory(categorysettings)
	categoryapi.Type = 'CategoryTheme'
	categoryapi.Theme = 'Blend'
	local scrollframe = categoryapi.Sort.Parent
	local sortlabel = Instance.new('TextLabel')
	sortlabel.Size = UDim2.fromOffset(404, 15)
	sortlabel.Position = UDim2.new(1, -404, 0, 23)
	sortlabel.BackgroundTransparency = 1
	sortlabel.Text = 'You can click on a color to filter it. Click again to reset.'
	sortlabel.TextSize = 18
	sortlabel.TextColor3 = color.Dark(uipallet.Text, 0.56)
	sortlabel.TextXAlignment = Enum.TextXAlignment.Left
	sortlabel.FontFace = uipallet.Font
	sortlabel.Parent = scrollframe
	local sortholder = Instance.new('Frame')
	sortholder.Size = UDim2.fromOffset(570, 80)
	sortholder.Position = UDim2.fromOffset(0, 75)
	sortholder.BackgroundTransparency = 1
	sortholder.Parent = scrollframe
	local holder = Instance.new('Frame')
	holder.Size = UDim2.new(1, 0, 1, -194)
	holder.Position = UDim2.fromOffset(0, 194)
	holder.BackgroundTransparency = 1
	holder.Parent = scrollframe
	local windowlist = Instance.new('UIGridLayout')
	windowlist.SortOrder = Enum.SortOrder.LayoutOrder
	windowlist.FillDirection = Enum.FillDirection.Horizontal
	windowlist.FillDirectionMaxCells = 3
	windowlist.CellPadding = UDim2.fromOffset(14, 14)
	windowlist.CellSize = UDim2.fromOffset(180, 100)
	windowlist.Parent = holder
	local sortlist = windowlist:Clone()
	sortlist.FillDirectionMaxCells = 5
	sortlist.CellPadding = UDim2.fromOffset(16, 16)
	sortlist.CellSize = UDim2.fromOffset(101, 32)
	sortlist.Parent = sortholder
	windowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
		if self.ThreadFix then
			setthreadidentity(8)
		end
		holder.Parent.CanvasSize = UDim2.fromOffset(0, windowlist.AbsoluteContentSize.Y + (204 / scale.Scale))
	end)
	categoryapi.Sort:Destroy()

	function categoryapi:SetTheme(val)
		ensureIdentity()
		if uipallet.SelectedTheme then
			uipallet.SelectedTheme.TextColor3 = uipallet.Text
		end
		val = uipallet.Themes[val] and val or 'Blend'
		self.Theme = val
		local obj
		for i, v in uipallet.ThemeObjects do
			if v == uipallet.Themes[val][1] then
				obj = i.Parent.Parent.TextLabel
			end
		end
		local theme = uipallet.Themes[val][1]
		uipallet.SelectedTheme = obj
		uipallet.MainColor = theme[1]
		uipallet.SecondaryColor = theme[2]
		uipallet.ThirdColor = theme[3]
		mainapi:UpdateGUI(mainapi.GUIColor.Hue, mainapi.GUIColor.Sat, mainapi.GUIColor.Value, true)
	end

	local sortedthemes = {}
	for i in uipallet.Themes do
		table.insert(sortedthemes, i)
	end
	table.sort(sortedthemes)

	for i, v in themecolors do
		local button = Instance.new('TextButton')
		button.Name = i
		button.BackgroundColor3 = v
		button.Text = ''
		button.AutoButtonColor = false
		button.Parent = sortholder
		addCorner(button, UDim.new(0, 8))

		button.MouseButton1Click:Connect(function()
			colorsort = (colorsort ~= i and i or nil)

			for ind, bv in themecolors do
				tween:Tween(sortholder[tostring(ind)], TweenInfo.new(0.4), {
					BackgroundColor3 = color.Dark(bv, colorsort ~= ind and colorsort and 0.25 or 0)
				})
			end

			for obj in uipallet.ThemeObjects do
				obj = obj.Parent.Parent
				if colorsort then
					local theme = uipallet.Themes[obj.Name] or {}
					obj.Visible = theme[2] == colorsort or theme[3] == colorsort or theme[4] == colorsort
				else
					obj.Visible = true
				end
			end
		end)
	end

	for _, v in sortedthemes do
		local title = v
		v = uipallet.Themes[v][1]
		local button = Instance.new('TextButton')
		button.Name = title
		button.BackgroundColor3 = color.Light(uipallet.Main, 0.03)
		button.Text = ''
		button.AutoButtonColor = false
		button.Parent = holder
		addCorner(button, UDim.new(0, 16))
		local themeshowcase = Instance.new('Frame')
		themeshowcase.Size = UDim2.fromOffset(180, 90)
		themeshowcase.BackgroundColor3 = Color3.new(1, 1, 1)
		themeshowcase.Parent = button
		addCorner(themeshowcase, UDim.new(0, 16))
		local gradient = Instance.new('UIGradient')
		gradient.Parent = themeshowcase
		uipallet.ThemeObjects[gradient] = v
		local line = Instance.new('Frame')
		line.Size = UDim2.new(1, 0, 0, 30)
		line.Position = UDim2.new(0, 0, 1, -30)
		line.BackgroundColor3 = button.BackgroundColor3
		line.BorderSizePixel = 0
		line.Parent = themeshowcase
		local namelabel = Instance.new('TextLabel')
		namelabel.Size = UDim2.fromOffset(179, 24)
		namelabel.Position = UDim2.fromOffset(0, 65)
		namelabel.BackgroundTransparency = 1
		namelabel.Text = title
		namelabel.TextColor3 = uipallet.Text
		namelabel.TextSize = 18
		namelabel.FontFace = uipallet.Font
		namelabel.ZIndex = 2
		namelabel.Parent = button
		if title == 'Blend' then
			uipallet.SelectedTheme = namelabel
		end

		button.MouseButton1Click:Connect(function()
			categoryapi:SetTheme(title, namelabel)
		end)
	end

	return categoryapi
end

function mainapi:CreateCategoryProfile(categorysettings)
	local categoryapi = self:CreateCategory(categorysettings)
	categoryapi.Type = 'CategoryProfiles'
	local page = categoryapi.Sort.Parent
	categoryapi.Sort:Destroy()

	local layout = Instance.new('UIListLayout')
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, 12)
	layout.Parent = page
	layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
		if self.ThreadFix then
			ensureIdentity()
		end
		page.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 20)
	end)

	local header = Instance.new('TextLabel')
	header.LayoutOrder = 0
	header.Size = UDim2.fromOffset(566, 28)
	header.BackgroundTransparency = 1
	header.Text = 'Save, load and bind configs'
	header.TextColor3 = color.Dark(uipallet.Text, 0.5)
	header.TextSize = 16
	header.TextXAlignment = Enum.TextXAlignment.Right
	header.FontFace = uipallet.Font
	header.Parent = page

	local profilelabel = Instance.new('TextLabel')
	profilelabel.Name = 'ProfileLabel'
	profilelabel.AnchorPoint = Vector2.new(1, 0)
	profilelabel.BackgroundColor3 = color.Light(uipallet.Main, 0.06)
	profilelabel.Position = UDim2.new(1, -12, 0, 3)
	profilelabel.Size = UDim2.fromOffset(70, 24)
	profilelabel.Text = self.Profile
	profilelabel.TextColor3 = color.Dark(uipallet.Text, 0.29)
	profilelabel.TextSize = 12
	profilelabel.FontFace = uipallet.Font
	profilelabel.ZIndex = 3
	profilelabel.Parent = categoryapi.Object
	addCorner(profilelabel, UDim.new(0, 6))
	self.ProfileLabel = profilelabel

	local addrow = Instance.new('Frame')
	addrow.LayoutOrder = 1
	addrow.Size = UDim2.fromOffset(566, 48)
	addrow.BackgroundTransparency = 1
	addrow.Parent = page
	local addbkg = Instance.new('Frame')
	addbkg.Size = UDim2.fromOffset(360, 42)
	addbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.04)
	addbkg.Parent = addrow
	addCorner(addbkg, UDim.new(0, 10))
	local input = Instance.new('TextBox')
	input.Size = UDim2.new(1, -56, 1, 0)
	input.Position = UDim2.fromOffset(12, 0)
	input.BackgroundTransparency = 1
	input.PlaceholderText = categorysettings.Placeholder or 'Type name'
	input.PlaceholderColor3 = color.Dark(uipallet.Text, 0.4)
	input.TextColor3 = uipallet.Text
	input.TextSize = 17
	input.TextXAlignment = Enum.TextXAlignment.Left
	input.ClearTextOnFocus = false
	input.FontFace = uipallet.Font
	input.Parent = addbkg
	local addbutton = Instance.new('TextButton')
	addbutton.Size = UDim2.fromOffset(40, 30)
	addbutton.Position = UDim2.new(1, -44, 0.5, -15)
	addbutton.BackgroundColor3 = uipallet.MainColor
	addbutton.Text = '+'
	addbutton.TextColor3 = uipallet.Text
	addbutton.TextSize = 22
	addbutton.FontFace = uipallet.FontSemiBold
	addbutton.Parent = addbkg
	addCorner(addbutton, UDim.new(0, 8))

	local cards = {}
	local refresh
	local function deleteProfile(name)
		if name == 'default' then return end
		if self.Profile == name then
			self:Save('default')
			self:Load(true, 'default')
		end
		for index, entry in self.Profiles do
			if entry.Name == name then
				table.remove(self.Profiles, index)
				break
			end
		end
		if delfile then
			pcall(delfile, 'newvape/profiles/'..name..self.Place..'.txt')
		end
		self:Save()
		if refresh then
			refresh()
		end
	end

	refresh = function()
		ensureIdentity()
		for _, card in cards do
			card:Destroy()
		end
		table.clear(cards)

		profilelabel.Text = #self.Profile > 12 and self.Profile:sub(1, 12)..'...' or self.Profile
		profilelabel.Size = UDim2.fromOffset(getfontsize(profilelabel.Text, 12, uipallet.Font).X + 16, 24)

		local hasDefault = false
		for _, prof in self.Profiles do
			if prof.Name == 'default' then
				hasDefault = true
				break
			end
		end
		if not hasDefault then
			table.insert(self.Profiles, 1, {Name = 'default', Bind = {}})
		end

		for i, prof in self.Profiles do
			local active = prof.Name == self.Profile
			local card = Instance.new('TextButton')
			card.Name = prof.Name
			card.Size = UDim2.fromOffset(566, 64)
			card.LayoutOrder = 2 + i
			card.BackgroundColor3 = color.Light(uipallet.Main, active and 0.07 or 0.03)
			card.AutoButtonColor = false
			card.Text = ''
			card.Parent = page
			addCorner(card, UDim.new(0, 12))
			local stroke = Instance.new('UIStroke')
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Color = uipallet.MainColor
			stroke.Transparency = active and 0.4 or 1
			stroke.Parent = card

			local title = Instance.new('TextLabel')
			title.Size = UDim2.new(1, -210, 0, 24)
			title.Position = UDim2.fromOffset(16, 12)
			title.BackgroundTransparency = 1
			title.Text = prof.Name
			title.TextColor3 = active and uipallet.SecondaryColor or color.Dark(uipallet.Text, 0.21)
			title.TextSize = 21
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.TextYAlignment = Enum.TextYAlignment.Top
			title.FontFace = uipallet.FontSemiBold
			title.Parent = card
			local desc = Instance.new('TextLabel')
			desc.Size = UDim2.new(1, -210, 0, 20)
			desc.Position = UDim2.fromOffset(16, 39)
			desc.BackgroundTransparency = 1
			desc.Text = active and 'Active config' or 'Click to load  |  Right-click to delete'
			desc.TextColor3 = color.Dark(uipallet.Text, 0.6)
			desc.TextSize = 14
			desc.TextXAlignment = Enum.TextXAlignment.Left
			desc.TextYAlignment = Enum.TextYAlignment.Top
			desc.FontFace = uipallet.Font
			desc.Parent = card

			local binds = type(prof.Bind) == 'table' and prof.Bind or {}
			local bindbutton = Instance.new('TextButton')
			bindbutton.Size = UDim2.fromOffset(86, 28)
			bindbutton.Position = UDim2.new(1, -136, 0, 18)
			bindbutton.BackgroundColor3 = color.Light(uipallet.Main, 0.06)
			bindbutton.Text = #binds > 0 and '['..table.concat(binds, '+')..']' or 'Bind'
			bindbutton.TextColor3 = #binds > 0 and uipallet.MainColor or color.Dark(uipallet.Text, 0.43)
			bindbutton.TextSize = 14
			bindbutton.FontFace = uipallet.Font
			bindbutton.Parent = card
			addCorner(bindbutton, UDim.new(0, 8))

			if prof.Name ~= 'default' then
				local deletebutton = Instance.new('TextButton')
				deletebutton.Size = UDim2.fromOffset(30, 28)
				deletebutton.Position = UDim2.new(1, -40, 0, 18)
				deletebutton.BackgroundColor3 = color.Light(uipallet.Main, 0.06)
				deletebutton.Text = '×'
				deletebutton.TextColor3 = color.Dark(uipallet.Text, 0.43)
				deletebutton.TextSize = 20
				deletebutton.FontFace = uipallet.Font
				deletebutton.Parent = card
				addCorner(deletebutton, UDim.new(0, 8))
				deletebutton.MouseButton1Click:Connect(function()
					deleteProfile(prof.Name)
				end)
			end

			card.MouseEnter:Connect(function()
				tween:Tween(card, uipallet.Tween, {
					BackgroundColor3 = color.Light(uipallet.Main, active and 0.1 or 0.055)
				})
			end)
			card.MouseLeave:Connect(function()
				tween:Tween(card, uipallet.Tween, {
					BackgroundColor3 = color.Light(uipallet.Main, active and 0.07 or 0.03)
				})
			end)
			card.MouseButton1Click:Connect(function()
				if active then return end
				self:Save(prof.Name)
				self:Load(true)
				self:CreateNotification('Config', 'Loaded '..prof.Name, 2)
				refresh()
			end)
			card.MouseButton2Click:Connect(function()
				deleteProfile(prof.Name)
			end)
			bindbutton.MouseButton1Click:Connect(function()
				self.Binding = {
					Bind = table.clone(binds),
					SetBind = function(_, tab)
						prof.Bind = tab
						self:Save()
						refresh()
					end
				}
				self:CreateNotification('Binding', 'Press a key to bind '..prof.Name, 2)
			end)

			table.insert(cards, card)
		end
	end

	local function saveConfig(name)
		name = tostring(name or ''):gsub('^%s+', ''):gsub('%s+$', ''):gsub('[\\/:*?"<>|]', '_')
		if name == '' then return end
		local exists = false
		for _, prof in self.Profiles do
			if prof.Name:lower() == name:lower() then
				prof.Name = name
				exists = true
				break
			end
		end
		if not exists then
			table.insert(self.Profiles, {Name = name, Bind = {}})
		end
		self:Save(name)
		self:Load(true)
		self:CreateNotification('Config', 'Saved '..name, 2)
		refresh()
	end

	addbutton.MouseButton1Click:Connect(function()
		saveConfig(input.Text)
		input.Text = ''
	end)
	input.FocusLost:Connect(function(enter)
		if enter and input.Text ~= '' then
			saveConfig(input.Text)
			input.Text = ''
		end
	end)

	categoryapi.Refresh = refresh
	categoryapi.OnOpen = refresh
	categoryapi.ChangeValue = function(_, name)
		if name then
			saveConfig(name)
		end
		refresh()
	end
	refresh()

	return categoryapi
end

function mainapi:CreateLegit()
	local legitapi = {Modules = {}}

	function legitapi:CreateModule(modulesettings)
		modulesettings.Function = modulesettings.Function or function() end
		local module
		module = mainapi.Categories.Legit:CreateModule({
			Name = modulesettings.Name,
			Function = function(callback)
				if module.Children then
					module.Children.Visible = callback
				end
				task.spawn(modulesettings.Function, callback)
			end,
			Tooltip = modulesettings.Tooltip
		})
		if modulesettings.Size then
			local modulechildren = Instance.new('Frame')
			modulechildren.Size = modulesettings.Size
			modulechildren.BackgroundTransparency = 1
			modulechildren.Visible = false
			modulechildren.Parent = scaledgui
			makeDraggable(modulechildren, clickgui)
			module.Children = modulechildren
		end

		return module
	end

	return legitapi
end

function mainapi:CreateOverlay(categorysettings)
	local customchildren
	local categoryapi
	categoryapi = {
		Type = 'Overlay',
		Expanded = false,
		Button = self.Categories.Render:CreateModule({
			Name = categorysettings.Name,
			Function = function(callback)
				customchildren.Visible = callback and (not clickgui or not clickgui.Visible)
				if not callback then
					for _, v in categoryapi.Connections do
						v:Disconnect()
					end
					table.clear(categoryapi.Connections)
				end

				if categorysettings.Function then
					task.spawn(categorysettings.Function, callback)
				end
			end,
			Tooltip = categorysettings.Tooltip or 'None',
			ExtraText = categorysettings.ExtraText
		}),
		Options = {}
	}

	customchildren = Instance.new(categorysettings.NoDrag and 'Frame' or 'TextButton')
	customchildren.Name = 'CustomChildren'
	customchildren.Size = categorysettings.NoDrag and UDim2.fromScale(1, 1) or UDim2.fromOffset(220, 200)
	customchildren.Position = UDim2.new()
	customchildren.BackgroundTransparency = 1
	customchildren.Parent = scaledgui
	if not categorysettings.NoDrag then
		makeDraggable(customchildren, nil, canDragOverlay)
		customchildren.Text = ''
	end
	categoryapi.Button.Children = customchildren
	categoryapi.Button.Button = categoryapi.Button
	addMaid(categoryapi)

	function categoryapi:Update()
		customchildren.Visible = self.Button.Enabled and (not clickgui or not clickgui.Visible)
		if self.Expanded then
			self:Expand()
		end
	end

	self:Clean(clickgui:GetPropertyChangedSignal('Visible'):Connect(function()
		categoryapi:Update()
	end))

	categoryapi:Update()
	categoryapi.Object = window
	categoryapi.Children = customchildren
	self.Categories[categorysettings.Name] = categoryapi

	return categoryapi.Button
end

-- Notifications stack under each other. A new "Toggled" notification replaces the previous
-- "Toggled" one in the same slot instead of adding another line to the stack.
local notifs = {}
local NOTIFICATION_GAP = 70
local MAX_NOTIFICATIONS = 6
local notificationFade = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

local function notificationY(index)
	return guiService:GetGuiInset().Y + 84 + (index - 1) * NOTIFICATION_GAP
end

local function layoutNotifications()
	for i, n in notifs do
		tweenService:Create(n.Frame, TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(10 + n.Width / 2, notificationY(i))
		}):Play()
	end
end

local function hideNotification(n, fast)
	local info = fast and TweenInfo.new(0.15) or notificationFade
	if tween.Tween then
		tween:Tween(n.Scale, info, {
			Scale = 1.1
		}, nil, true)
		for _, v in {n.Frame, n.TitleLabel, n.TextLabel, n.Icon} do
			tween:Tween(v, info, {
				[v:IsA('TextLabel') and 'TextTransparency' or 'BackgroundTransparency'] = 1
			})
		end
	end
	task.delay(fast and 0.2 or 0.5, function()
		n.Frame:Destroy()
	end)
end

local function removeNotification(n, fast)
	local ind = table.find(notifs, n)
	if not ind then return end
	table.remove(notifs, ind)
	hideNotification(n, fast)
	layoutNotifications()
end

function mainapi:CreateNotification(title, text, duration, type, continued)
	ensureIdentity()
	if title == 'Finished Loading' then
		title = 'Rise'
		text = 'Reconnecting to nothing...'
		duration = 5
	end
	local isToggle = title == 'Toggled'

	-- size the box to the text so long messages never spill out of the background
	local textwidth = getfontsize(tostring(text), 17, uipallet.FontLight).X
	local titlewidth = getfontsize(tostring(title):gsub('<[^>]->', ''), 18, uipallet.FontSemiBold).X
	local contentwidth = math.min(math.max(textwidth, titlewidth), 520)
	local boxwidth = math.max(280, 61 + contentwidth + 22)

	-- a new toggle notification takes the slot of the old one
	local slot
	for i, n in notifs do
		if n.Toggle and isToggle then
			slot = i
			table.remove(notifs, i)
			hideNotification(n, true)
			break
		end
	end
	if not slot and #notifs >= MAX_NOTIFICATIONS then
		removeNotification(notifs[1], true)
	end

	local notification = Instance.new('Frame')
	notification.Name = 'Notification'
	notification.Size = UDim2.fromOffset(boxwidth, 60)
	notification.Position = UDim2.fromOffset(10 + boxwidth / 2, notificationY(slot or (#notifs + 1)))
	notification.AnchorPoint = Vector2.new(0.5, 0.5)
	notification.BackgroundTransparency = 1
	notification.BackgroundColor3 = color.Dark(uipallet.Main, 0.05)
	notification.Parent = notifications
	addCorner(notification, UDim.new(0, 14))
	local notifscale = Instance.new('UIScale')
	notifscale.Scale = 1.1
	notifscale.Parent = notification
	local icon = Instance.new('Frame')
	icon.Size = UDim2.fromOffset(40, 40)
	icon.Position = UDim2.fromOffset(10, 10)
	icon.BackgroundColor3 = uipallet.MainColor
	icon.Parent = notification
	addCorner(icon, UDim.new(0, 10))
	local titlelabel = Instance.new('TextLabel')
	titlelabel.Name = 'Title'
	titlelabel.Size = UDim2.fromOffset(boxwidth - 71, 30)
	titlelabel.Position = UDim2.fromOffset(61, 6)
	titlelabel.BackgroundTransparency = 1
	titlelabel.Text = title
	titlelabel.TextXAlignment = Enum.TextXAlignment.Left
	titlelabel.TextYAlignment = Enum.TextYAlignment.Center
	titlelabel.TextColor3 = uipallet.MainColor
	titlelabel.TextSize = 18
	titlelabel.RichText = true
	titlelabel.FontFace = uipallet.FontSemiBold
	titlelabel.Parent = notification
	local textlabel = Instance.new('TextLabel')
	textlabel.Size = UDim2.fromOffset(boxwidth - 71, 30)
	textlabel.TextTruncate = Enum.TextTruncate.AtEnd
	textlabel.Position = UDim2.fromOffset(61, 25)
	textlabel.BackgroundTransparency = 1
	textlabel.Text = text
	textlabel.TextColor3 = uipallet.Text
	textlabel.TextSize = 17
	textlabel.TextXAlignment = Enum.TextXAlignment.Left
	textlabel.TextYAlignment = Enum.TextYAlignment.Center
	textlabel.FontFace = uipallet.FontLight
	textlabel.Parent = notification

	local entry = {
		Frame = notification,
		Scale = notifscale,
		Icon = icon,
		TitleLabel = titlelabel,
		TextLabel = textlabel,
		Width = boxwidth,
		Toggle = isToggle
	}
	table.insert(notifs, slot or (#notifs + 1), entry)
	layoutNotifications()

	if tween.Tween then
		tween:Tween(notifscale, notificationFade, {
			Scale = 1
		}, nil, true)
		tween:Tween(notification, notificationFade, {
			BackgroundTransparency = 0.12
		})
		for _, v in {titlelabel, textlabel, icon} do
			tween:Tween(v, notificationFade, {
				[v:IsA('TextLabel') and 'TextTransparency' or 'BackgroundTransparency'] = 0
			})
		end
	end

	task.delay(duration, function()
		removeNotification(entry)
	end)
end

function mainapi:Load(skipgui, profile)
	ensureIdentity()
	local guidata = {}
	local savecheck = true

	if isfile('newvape/profiles/'..game.GameId..'.gui.txt') then
		guidata = loadJson('newvape/profiles/'..game.GameId..'.gui.txt')
		if not guidata then
			guidata = {Categories = {}}
			self:CreateNotification('Vape', 'Failed to load GUI settings.', 10, 'alert')
			savecheck = false
		end

		if not skipgui then
			self.Keybind = type(guidata.Keybind) == 'table' and guidata.Keybind or {'RightShift'}
			for i, v in guidata.Categories do
				local object = self.Categories[i]
				if not object or object.Type ~= 'Overlay' and object.Type ~= 'CategoryTheme' then continue end
				if v.Theme then
					object:SetTheme(v.Theme)
				end
				if v.Position and object.Type ~= 'Overlay' then
					object.Children.Position = UDim2.fromOffset(v.Position.X, v.Position.Y)
				end
			end
		end
	end

	self.Profile = profile or guidata.Profile or 'default'
	self.Profiles = guidata.Profiles or {{
		Name = 'default',
		Bind = {}
	}}
	if self.Categories.Profiles and self.Categories.Profiles.Refresh then
		self.Categories.Profiles:Refresh()
	end

	if isfile('newvape/profiles/'..self.Profile..self.Place..'.txt') then
		local savedata = loadJson('newvape/profiles/'..self.Profile..self.Place..'.txt')
		if not savedata then
			savedata = {
				Categories = {},
				Modules = {},
				Legit = {}
			}
			self:CreateNotification('Vape', 'Failed to load '..self.Profile..' profile.', 10, 'alert')
			savecheck = false
		end

		-- Overlay positions live in the profile; restore them on load but never move overlays mid-session
		if not skipgui then
			for i, v in savedata.Categories do
				local object = self.Categories[i]
				if object and object.Type == 'Overlay' and v.Position and object.Children then
					object.Children.Position = UDim2.fromOffset(v.Position.X, v.Position.Y)
				end
			end
			if type(savedata.OverlayPositions) == 'table' then
				for name, pos in savedata.OverlayPositions do
					local entry = overlayChildPositions[name]
					if entry then
						applyOverlayPosition(entry, pos)
					end
				end
			end
		end

		for i, v in savedata.Modules do
			local object = self.Modules[i]
			if not object then continue end
			if object.Options and v.Options then
				self:LoadOptions(object, v.Options)
			end
			if v.Enabled ~= object.Enabled then
				if skipgui then
					if self.ToggleNotifications.Enabled then
						self:CreateNotification('Toggled', 'Toggled '..i..' '..(v.Enabled and 'on' or 'off'), 1)
					end
				end
				object:Toggle(true)
			end
			object:SetBind(v.Bind)
		end

		for i, v in savedata.Legit do
			local object = self.Legit.Modules[i]
			if not object then continue end
			if object.Options and v.Options then
				self:LoadOptions(object, v.Options)
			end
			if object.Enabled ~= v.Enabled then
				object:Toggle()
			end
			if v.Position and object.Children then
				object.Children.Position = UDim2.fromOffset(v.Position.X, v.Position.Y)
			end
		end

		self:UpdateTextGUI(true)
	else
		self:Save()
	end

	if self.Downloader then
		self.Downloader:Destroy()
		self.Downloader = nil
	end
	self.Loaded = savecheck
end

function mainapi:LoadOptions(object, savedoptions)
	for i, v in savedoptions do
		local option = object.Options[i]
		if not option then continue end
		option:Load(v)
	end
end

function mainapi:Remove(obj)
	local tab = (self.Modules[obj] and self.Modules or self.Legit.Modules[obj] and self.Legit.Modules)
	if tab and tab[obj] then
		local newobj = tab[obj]
		if self.ThreadFix then
			setthreadidentity(8)
		end

		for _, v in {'Object', 'Children', 'Toggle', 'Button'} do
			local childobj = typeof(newobj[v]) == 'table' and newobj[v].Object or newobj[v]
			if typeof(childobj) == 'Instance' then
				childobj:Destroy()
				childobj:ClearAllChildren()
			end
		end

		loopClean(newobj)
		tab[obj] = nil
	end
end

function mainapi:Save(newprofile)
	if not self.Loaded then return end
	local guidata = {
		Categories = {},
		Profile = newprofile or self.Profile,
		Profiles = self.Profiles,
		Keybind = self.Keybind
	}
	local savedata = {
		Modules = {},
		Categories = {},
		OverlayPositions = {},
		Legit = {}
	}

	for i, v in self.Categories do
		if v.Type == 'Overlay' then
			savedata.Categories[i] = {
				Position = v.Children and {X = v.Children.Position.X.Offset, Y = v.Children.Position.Y.Offset} or nil
			}
		elseif v.Type == 'CategoryTheme' then
			guidata.Categories[i] = {
				Position = v.Children and {X = v.Children.Position.X.Offset, Y = v.Children.Position.Y.Offset} or nil,
				Theme = v.Theme
			}
		end
	end

	for name, entry in overlayChildPositions do
		savedata.OverlayPositions[name] = saveOverlayPosition(entry.Object.Position)
	end

	for i, v in self.Modules do
		savedata.Modules[i] = {
			Enabled = v.Enabled,
			Bind = typeof(v.Bind) == 'Instance' and {Mobile = true, X = v.Bind.Position.X.Offset, Y = v.Bind.Position.Y.Offset} or v.Bind,
			Options = mainapi:SaveOptions(v, true)
		}
	end

	for i, v in self.Legit.Modules do
		savedata.Legit[i] = {
			Enabled = v.Enabled,
			Position = v.Children and {X = v.Children.Position.X.Offset, Y = v.Children.Position.Y.Offset} or nil,
			Options = mainapi:SaveOptions(v, v.Options)
		}
	end

	writefile('newvape/profiles/'..game.GameId..'.gui.txt', httpService:JSONEncode(guidata))
	writefile('newvape/profiles/'..self.Profile..self.Place..'.txt', httpService:JSONEncode(savedata))
end

function mainapi:SaveOptions(object, savedoptions)
	if not savedoptions then return end
	savedoptions = {}
	for _, v in object.Options do
		if not v.Save then continue end
		v:Save(savedoptions)
	end
	return savedoptions
end

function mainapi:Uninject()
	if not shared.VapeReloading then
		shared.VapeUninjected = true
		shared.vapereload = nil
	end
	mainapi:Save()
	mainapi.Loaded = nil
	for _, v in self.Modules do
		if v.Enabled then
			v:Toggle()
		end
		v.Button = nil
		v.Options = {}
	end
	for _, v in self.Legit.Modules do
		if v.Enabled then
			v:Toggle()
		end
	end
	for _, v in self.Categories do
		if v.Type == 'Overlay' and v.Button.Enabled then
			v.Button:Toggle()
		end
	end
	for _, v in mainapi.Connections do
		pcall(function()
			v:Disconnect()
		end)
	end
	if mainapi.ThreadFix then
		setthreadidentity(8)
		clickgui.Visible = false
	end
	mainapi.gui:ClearAllChildren()
	mainapi.gui:Destroy()
	table.clear(mainapi.Libraries)
	loopClean(mainapi)
	shared.vape = nil
	shared.VapeIndependent = nil
end

gui = Instance.new('ScreenGui')
gui.Name = randomString()
gui.DisplayOrder = 9999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.OnTopOfCoreBlur = true
if mainapi.ThreadFix then
	gui.Parent = (gethui and gethui()) or cloneref(game:GetService('CoreGui'))
else
	gui.Parent = cloneref(game:GetService('Players')).LocalPlayer.PlayerGui
	gui.ResetOnSpawn = false
end
mainapi.gui = gui
scaledgui = Instance.new('Frame')
scaledgui.Name = 'ScaledGui'
scaledgui.Size = UDim2.fromScale(1, 1)
scaledgui.BackgroundTransparency = 1
scaledgui.Parent = gui
clickgui = Instance.new('Frame')
clickgui.Name = 'ClickGui'
clickgui.Size = UDim2.fromScale(1, 1)
clickgui.BackgroundTransparency = 1
clickgui.Visible = false
clickgui.Parent = scaledgui
guianimation = Instance.new('Frame')
guianimation.Name = 'GuiAnimation'
guianimation.AnchorPoint = Vector2.new(0.5, 0.5)
guianimation.Position = UDim2.fromScale(0.5, 0.5)
guianimation.Size = UDim2.fromScale(1, 1)
guianimation.BackgroundTransparency = 1
guianimation.Parent = clickgui
guiscale = Instance.new('UIScale')
guiscale.Scale = 0
guiscale.Parent = guianimation
-- Track chat open/close (both TextChatService & Legacy Chat) with brief focus-release grace so clicking overlays drags cleanly
do
	local function syncChatFlag()
		local open = isChatOpen()
		if chatWasOpen and not open then
			chatCloseGrace = tick() + 0.15
		end
		chatWasOpen = open
	end
	mainapi:Clean(inputService.TextBoxFocused:Connect(syncChatFlag))
	mainapi:Clean(inputService.TextBoxFocusReleased:Connect(function()
		if chatWasOpen then
			chatCloseGrace = tick() + 0.15
		end
		chatWasOpen = false
	end))
	pcall(function()
		local tcs = game:GetService('TextChatService')
		local bar = tcs:FindFirstChildOfClass('ChatInputBarConfiguration')
		if bar then
			mainapi:Clean(bar:GetPropertyChangedSignal('IsFocused'):Connect(syncChatFlag))
		end
	end)
end
local modal = Instance.new('TextButton')
modal.BackgroundTransparency = 1
modal.Modal = true
modal.Text = ''
modal.Parent = clickgui
local cursor = Instance.new('ImageLabel')
cursor.Size = UDim2.fromOffset(64, 64)
cursor.BackgroundTransparency = 1
cursor.Visible = false
cursor.Image = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
cursor.Parent = gui
notifications = Instance.new('Folder')
notifications.Name = 'Notifications'
notifications.Parent = scaledgui
scale = Instance.new('UIScale')
scale.Scale = 1
scale.Parent = scaledgui
mainapi.guiscale = scale
scaledgui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
mainframe = Instance.new('CanvasGroup')
mainframe.Size = UDim2.fromOffset(800, 600)
mainframe.Position = UDim2.fromScale(0.5, 0.5)
mainframe.AnchorPoint = Vector2.new(0.5, 0.5)
mainframe.BackgroundColor3 = uipallet.Main
mainframe.GroupTransparency = 1
mainframe.Parent = guianimation
local mainstroke = Instance.new('UIStroke')
mainstroke.Color = color.Light(uipallet.Main, 0.09)
mainstroke.Thickness = 1
mainstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
mainstroke.Parent = mainframe
local selected = Instance.new('TextButton')
selected.Text = ''
selected.BackgroundTransparency = 1
selected.Modal = true
selected.Parent = mainframe
addCorner(mainframe)
sidebar = Instance.new('Frame')
sidebar.Size = UDim2.new(0, STYLE.SidebarWidth, 1, 0)
sidebar.BackgroundColor3 = color.Dark(uipallet.Main, 0.03)
sidebar.BorderSizePixel = 0
sidebar.Parent = mainframe
addCorner(sidebar)
local scorner = Instance.new('Frame')
scorner.BorderSizePixel = 0
scorner.BackgroundColor3 = color.Dark(uipallet.Main, 0.03)
scorner.Position = UDim2.new(1, -20, 0, 0)
scorner.Size = UDim2.new(0, 20, 1, 0)
scorner.Parent = sidebar
local swatermark = Instance.new('TextLabel')
swatermark.Size = UDim2.fromOffset(70, 40)
swatermark.Position = UDim2.fromOffset(18, 12)
swatermark.BackgroundTransparency = 1
swatermark.Text = 'Rise'
swatermark.TextColor3 = uipallet.Text
swatermark.TextSize = 38
swatermark.TextXAlignment = Enum.TextXAlignment.Left
swatermark.TextYAlignment = Enum.TextYAlignment.Top
swatermark.FontFace = uipallet.FontSemiBold
swatermark.Parent = sidebar
local swatermarkversion = Instance.new('TextLabel')
swatermarkversion.Size = UDim2.fromOffset(70, 40)
swatermarkversion.Position = UDim2.fromOffset(18 + getfontsize('Rise', 38, uipallet.FontSemiBold).X + 2, 14)
swatermarkversion.BackgroundTransparency = 1
swatermarkversion.Text = mainapi.Version
swatermarkversion.TextColor3 = uipallet.MainColor
swatermarkversion.TextSize = 15
swatermarkversion.TextXAlignment = Enum.TextXAlignment.Left
swatermarkversion.TextYAlignment = Enum.TextYAlignment.Top
swatermarkversion.FontFace = uipallet.Font
swatermarkversion.Parent = sidebar
categoryholder = Instance.new('Frame')
categoryholder.Size = UDim2.new(1, -STYLE.CategoryLeft, 1, -STYLE.CategoryTop)
categoryholder.Position = UDim2.fromOffset(STYLE.CategoryLeft, STYLE.CategoryTop)
categoryholder.ZIndex = 2
categoryholder.BackgroundTransparency = 1
categoryholder.Parent = sidebar
local sort = Instance.new('UIListLayout')
sort.FillDirection = Enum.FillDirection.Vertical
sort.HorizontalAlignment = Enum.HorizontalAlignment.Left
sort.VerticalAlignment = Enum.VerticalAlignment.Top
sort.Padding = UDim.new(0, STYLE.CategorySpacing)
sort.Parent = categoryholder

mainapi:Clean(gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
	if mainapi.Scale.Enabled then
		scale.Scale = math.max(gui.AbsoluteSize.X / 1920, 0.6)
	end
end))

mainapi:Clean(scale:GetPropertyChangedSignal('Scale'):Connect(function()
	scaledgui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	for _, v in scaledgui:GetDescendants() do
		if v:IsA('GuiObject') and v.Visible then
			v.Visible = false
			v.Visible = true
		end
	end
end))

mainapi:Clean(clickgui:GetPropertyChangedSignal('Visible'):Connect(function()
	mainapi:UpdateGUI(mainapi.GUIColor.Hue, mainapi.GUIColor.Sat, mainapi.GUIColor.Value, true)
	if clickgui.Visible and inputService.MouseEnabled then
		repeat
			local visibleCheck = clickgui.Visible
			for _, v in mainapi.Windows do
				visibleCheck = visibleCheck or v.Visible
			end
			if not visibleCheck then break end

			cursor.Visible = not inputService.MouseIconEnabled
			if cursor.Visible then
				local mouseLocation = inputService:GetMouseLocation()
				cursor.Position = UDim2.fromOffset(mouseLocation.X - 31, mouseLocation.Y - 32)
			end

			task.wait()
		until mainapi.Loaded == nil
		cursor.Visible = false
	end
end))

mainapi:CreateCategory({
	Name = 'Search',
	RiseIcon = 'U',
	Font = 3
})
mainapi:CreateCategory({
	Name = 'Combat',
	RiseIcon = 'a'
})
mainapi:CreateCategory({
	Name = 'Movement',
	RealName = 'Blatant',
	RiseIcon = 'b'
})
mainapi:CreateCategory({
	Name = 'Player',
	RealName = 'Utility',
	RiseIcon = 'c'
})
mainapi:CreateCategory({
	Name = 'Render',
	RiseIcon = 'g'
})
mainapi:CreateCategory({
	Name = 'Exploit',
	RealName = 'World',
	RiseIcon = 'a'
})
mainapi:CreateCategory({
	Name = 'Ghost',
	RealName = 'Legit',
	RiseIcon = 'f'
})
mainapi.Categories.Minigames = mainapi.Categories.Utility
mainapi.Categories.Inventory = mainapi.Categories.Utility

--[[
	Profiles
]]
mainapi:CreateCategoryProfile({
	Name = 'CaS',
	RealName = 'Profiles',
	RiseIcon = 'm',
	Font = 3,
	Size = UDim2.fromOffset(17, 10),
	Position = UDim2.fromOffset(12, 16),
	Placeholder = 'Type name'
})

mainapi:CreateCategoryTheme({
	Name = 'Themes',
	RiseIcon = 'U',
	Font = 3
})

-- Language page (visual only, matches the real Rise layout)
do
	local languageapi = mainapi:CreateCategory({
		Name = 'Language',
		RiseIcon = 'U',
		Font = 3
	})
	local languagepage = languageapi.Sort.Parent
	local languageheader = Instance.new('TextLabel')
	languageheader.Size = UDim2.fromOffset(566, 28)
	languageheader.LayoutOrder = 0
	languageheader.BackgroundTransparency = 1
	languageheader.Text = 'Select which language you want Rise to be in'
	languageheader.TextColor3 = color.Dark(uipallet.Text, 0.5)
	languageheader.TextSize = 16
	languageheader.TextXAlignment = Enum.TextXAlignment.Right
	languageheader.FontFace = uipallet.Font
	languageheader.Parent = languagepage

	local languages = {
		{'English (United States)', 'English (United States)'},
		{'French (France)', 'Français (France)'},
		{'Spanish (Spain)', 'Español (España)'},
		{'Swedish (Sweden)', 'Svenska (Sverige)'},
		{'Polish (Poland)', 'Polski (Polska)'},
		{'Russian (Russia)', 'Русский (Россия)'}
	}
	local selectedtitle
	for i, lang in languages do
		local row = Instance.new('TextButton')
		row.Name = lang[1]
		row.Size = UDim2.fromOffset(566, 76)
		row.LayoutOrder = i
		row.BackgroundColor3 = color.Light(uipallet.Main, 0.03)
		row.AutoButtonColor = false
		row.Text = ''
		row.Parent = languagepage
		addCorner(row, UDim.new(0, 12))
		local rowtitle = addModuleLabels(row, lang[1], nil, lang[2])
		if i == 1 then
			rowtitle.TextColor3 = uipallet.SecondaryColor
			selectedtitle = rowtitle
		end
		row.MouseButton1Click:Connect(function()
			if selectedtitle then
				selectedtitle.TextColor3 = color.Dark(uipallet.Text, 0.21)
			end
			rowtitle.TextColor3 = uipallet.SecondaryColor
			selectedtitle = rowtitle
		end)
	end
end

--[[
	Friends
]]
local friends
local friendscolor = {
	Hue = 1,
	Sat = 1,
	Value = 1
}
local friendssettings = {
	Name = 'Friends',
	Size = UDim2.fromOffset(17, 16),
	Placeholder = 'Roblox username',
	Color = Color3.fromRGB(5, 134, 105),
	Function = function()
		friends.Update:Fire()
		friends.ColorUpdate:Fire(friendscolor.Hue, friendscolor.Sat, friendscolor.Value)
	end
}
friends = mainapi:CreateCategoryList(friendssettings)
friends.Update = Instance.new('BindableEvent')
friends.ColorUpdate = Instance.new('BindableEvent')
friends:CreateToggle({
	Name = 'Recolor visuals',
	Darker = true,
	Default = true,
	Function = function()
		friends.Update:Fire()
		friends.ColorUpdate:Fire(friendscolor.Hue, friendscolor.Sat, friendscolor.Value)
	end
})
friendscolor = friends:CreateColorSlider({
	Name = 'Friends color',
	Darker = true,
	Function = function(hue, sat, val)
		friendssettings.Color = Color3.fromHSV(hue, sat, val)
		friends.ColorUpdate:Fire(hue, sat, val)
	end
})
friends:CreateToggle({
	Name = 'Use friends',
	Darker = true,
	Default = true,
	Function = function()
		friends.Update:Fire()
		friends.ColorUpdate:Fire(friendscolor.Hue, friendscolor.Sat, friendscolor.Value)
	end
})
mainapi:Clean(friends.Update)
mainapi:Clean(friends.ColorUpdate)

mainapi.Legit = mainapi:CreateLegit()
mainapi.Categories.Main = mainapi:CreateGUI()

--[[
	Targets
]]
local targets
targets = mainapi:CreateCategoryList({
	Name = 'Targets',
	Size = UDim2.fromOffset(17, 16),
	Placeholder = 'Roblox username',
	Function = function()
		targets.Update:Fire()
	end
})
targets.Update = Instance.new('BindableEvent')
mainapi:Clean(targets.Update)

mainapi.Categories.Main:CreateToggle({
	Name = 'Teams by server',
	Tooltip = 'Ignore players on your team designated by the server',
	Default = true,
	Function = function()
		if mainapi.Libraries.entity and mainapi.Libraries.entity.Running then
			mainapi.Libraries.entity.refresh()
		end
	end
})
mainapi.Categories.Main:CreateToggle({
	Name = 'Use team color',
	Tooltip = 'Uses the TeamColor property on players for render modules',
	Default = true,
	Function = function()
		if mainapi.Libraries.entity and mainapi.Libraries.entity.Running then
			mainapi.Libraries.entity.refresh()
		end
	end
})


--[[
	GUI Settings
]]

mainapi.Categories.Main.Options['GUI bind indicator'] = mainapi.Categories.Main:CreateToggle({
	Name = 'GUI bind indicator',
	Default = true,
	Tooltip = "Displays a message indicating your GUI upon injecting.\nI.E. 'Press RSHIFT to open GUI'"
})
mainapi.Notifications = mainapi.Categories.Main:CreateToggle({
	Name = 'Notifications',
	Tooltip = 'Shows notifications',
	Default = true
})
local scaleslider = {
	Object = {},
	Value = 1
}
mainapi.Scale = mainapi.Categories.Main:CreateToggle({
	Name = 'Auto rescale',
	Default = true,
	Function = function(callback)
		scaleslider.Object.Visible = not callback
		if callback then
			scale.Scale = math.max(gui.AbsoluteSize.X / 1920, 0.6)
		else
			scale.Scale = scaleslider.Value
		end
	end
})
scaleslider = mainapi.Categories.Main:CreateSlider({
	Name = 'Scale',
	Min = 0.1,
	Max = 2,
	Decimal = 10,
	Function = function(val, final)
		if final and not mainapi.Scale.Enabled then
			scale.Scale = val
		end
	end,
	Default = 1,
	Darker = true,
	Visible = false
})
mainapi.Categories.Main:CreateDropdown({
	Name = 'GUI Theme',
	List = {'rise', 'new', 'old'},
	Function = function(val, mouse)
		if mouse then
			writefile('exhibition/profiles/gui.txt', val)
			mainapi:Save()
			shared.vapereload = true
			shared.VapeReloading = true
			local ok, err = pcall(function()
				if isfile('exhibition/loader.lua') then
					loadstring(readfile('exhibition/loader.lua'), 'loader')()
				else
					loadstring(game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..readfile('exhibition/profiles/commit.txt')..'/loader.lua', true), 'loader')()
				end
			end)
			shared.VapeReloading = nil
			if not ok then
				shared.vapereload = nil
				pcall(function() vape:CreateNotification('Exhibition', 'Failed to reload: '..tostring(err), 10, 'alert') end)
			end
		end
	end
})
mainapi.RainbowSpeed = mainapi.Categories.Main:CreateSlider({
	Name = 'Color speed',
	Min = 0.1,
	Max = 10,
	Decimal = 10,
	Default = 1,
	Tooltip = 'Adjusts the speed of color values'
})
mainapi.RainbowUpdateSpeed = mainapi.Categories.Main:CreateSlider({
	Name = 'Color update rate',
	Min = 1,
	Max = 144,
	Default = 60,
	Tooltip = 'Adjusts the update rate of color values',
	Suffix = 'hz'
})
mainapi.Categories.Main:CreateButton({
	Name = 'Reinject',
	Function = function()
		mainapi:Save()
		shared.vapereload = true
		shared.VapeReloading = true
		local ok, err = pcall(function()
			if isfile('exhibition/loader.lua') then
				loadstring(readfile('exhibition/loader.lua'), 'loader')()
			else
				loadstring(game:HttpGet('https://raw.githubusercontent.com/provxpeuser/6767lalaexhibition/'..readfile('exhibition/profiles/commit.txt')..'/loader.lua', true), 'loader')()
			end
		end)
		shared.VapeReloading = nil
		if not ok then
			shared.vapereload = nil
			pcall(function() vape:CreateNotification('Exhibition', 'Failed to reinject: '..tostring(err), 10, 'alert') end)
		end
	end
})
mainapi.Categories.Main:CreateButton({
	Name = 'Uninject',
	Function = function()
		mainapi:Uninject()
	end
})

--[[
	Interface
]]

local interface = mainapi:CreateOverlay({
	Name = 'RiseInterface',
	Function = function()
		mainapi:UpdateTextGUI()
	end,
	ExtraText = function()
		return 'Modern'
	end,
	Tooltip = 'The clients interface with all information',
	NoDrag = true
})
local interfaceshow = interface:CreateDropdown({
	Name = 'Modules to Show',
	List = {
		'All',
		'Exclude render',
		'Only bound'
	},
	Function = function()
		mainapi:UpdateTextGUI()
	end
})
local interfacearraycolor = interface:CreateDropdown({
	Name = 'ArrayList Color Mode',
	List = {
		'Fade',
		'Breathe',
		'Static'
	},
	Function = function()
		mainapi:UpdateTextGUI()
	end
})
local interfacebkg = interface:CreateDropdown({
	Name = 'BackGround',
	List = {
		'Normal',
		'Off'
	},
	Function = function()
		mainapi:UpdateTextGUI()
	end
})
local interfacebar = interface:CreateToggle({
	Name = 'Sidebar',
	Function = function()
		mainapi:UpdateTextGUI()
	end,
	Default = true
})
local interfacesuffix = interface:CreateToggle({
	Name = 'Suffix',
	Function = function()
		mainapi:UpdateTextGUI()
	end,
	Default = true
})
local interfacelowercase = interface:CreateToggle({
	Name = 'Lowercase',
	Function = function()
		mainapi:UpdateTextGUI()
	end
})
local interfacespaced = interface:CreateToggle({
	Name = 'Spaced',
	Function = function()
		mainapi:UpdateTextGUI()
	end
})
local interfacestats = interface:CreateToggle({
	Name = 'Stats (BPS / FPS / XYZ)',
	Function = function() end,
	Default = STYLE.ShowStats
})
mainapi.ToggleNotifications = interface:CreateToggle({
	Name = 'Toggle Notifications',
	Default = true
})
interface.Button:Toggle()

--[[
	Interface Objects
]]

local InterfaceLabels = {}
-- Soft layered bloom behind the watermark (matches Target Info's soft gradient glow)
local watermarkglow = {}
local watermarkglowgrads = {}
local function glowColor()
	return uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.5)
end
local function watermarkGlowSequence()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.34)),
		ColorSequenceKeypoint.new(1, uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.64))
	})
end
for _, ring in {{1.2, 0.80}, {2.8, 0.875}, {5.0, 0.925}, {7.5, 0.96}} do
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local glow = Instance.new('TextLabel')
		glow.Name = 'WatermarkGlow'
		glow.Size = UDim2.fromOffset(70, 40)
		glow.Position = UDim2.fromOffset(12 + math.cos(angle) * ring[1], guiService:GetGuiInset().Y + 5 + math.sin(angle) * ring[1])
		glow.BackgroundTransparency = 1
		glow.Text = 'Rise'
		glow.TextColor3 = Color3.new(1, 1, 1)
		glow.TextTransparency = ring[2]
		glow.TextSize = 43
		glow.TextXAlignment = Enum.TextXAlignment.Left
		glow.TextYAlignment = Enum.TextYAlignment.Top
		glow.FontFace = uipallet.FontSemiBold
		glow.ZIndex = 1
		glow.Parent = interface.Children
		local glowgrad = Instance.new('UIGradient')
		glowgrad.Color = watermarkGlowSequence()
		glowgrad.Parent = glow
		table.insert(watermarkglow, glow)
		table.insert(watermarkglowgrads, glowgrad)
	end
end
interface:CreateToggle({
	Name = 'Watermark glow',
	Function = function(callback)
		for _, glow in watermarkglow do
			glow.Visible = callback
		end
	end,
	Default = true
})
local watermark = Instance.new('TextLabel')
watermark.Size = UDim2.fromOffset(70, 40)
watermark.Position = UDim2.fromOffset(12, guiService:GetGuiInset().Y + 5)
watermark.BackgroundTransparency = 1
watermark.Text = 'Rise'
watermark.TextColor3 = Color3.new(1, 1, 1)
watermark.TextSize = 43
watermark.TextXAlignment = Enum.TextXAlignment.Left
watermark.TextYAlignment = Enum.TextYAlignment.Top
watermark.FontFace = uipallet.FontSemiBold
watermark.ZIndex = 2
watermark.Parent = interface.Children
local watermarkgradient = Instance.new('UIGradient')
watermarkgradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.34)),
	ColorSequenceKeypoint.new(1, uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.64))
})
watermarkgradient.Parent = watermark
-- Allow dragging watermark (moving glow rings with it) and arraylist when chat is open
do
	local wmOffsets = {}
	for i, glow in watermarkglow do
		wmOffsets[i] = Vector2.new(glow.Position.X.Offset - watermark.Position.X.Offset, glow.Position.Y.Offset - watermark.Position.Y.Offset)
	end
	local function moveWatermarkGlows(newPos)
		for i, glow in watermarkglow do
			local off = wmOffsets[i]
			glow.Position = UDim2.fromOffset(newPos.X.Offset + off.X, newPos.Y.Offset + off.Y)
		end
	end
	makeDraggable(watermark, nil, canDragOverlay, moveWatermarkGlows)
	registerOverlayPosition('Watermark', watermark, moveWatermarkGlows)
end
local arrayholder = Instance.new('Frame')
arrayholder.Size = UDim2.fromOffset(100, 100)
arrayholder.Position = UDim2.new(1, -8, 0, 8)
arrayholder.AnchorPoint = Vector2.new(1, 0)
arrayholder.BackgroundTransparency = 1
arrayholder.Parent = interface.Children
makeDraggable(arrayholder, nil, canDragOverlay)
registerOverlayPosition('ArrayList', arrayholder)
local arraylayout = Instance.new('UIListLayout')
arraylayout.SortOrder = Enum.SortOrder.LayoutOrder
arraylayout.FillDirection = Enum.FillDirection.Vertical
arraylayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
arraylayout.VerticalAlignment = Enum.VerticalAlignment.Top
arraylayout.Parent = arrayholder

--[[
	Stats overlay (BPS / FPS bottom-left, XYZ, version + user bottom-right)
]]
local statsholder = Instance.new('Frame')
statsholder.Name = 'Stats'
statsholder.Size = UDim2.fromScale(1, 1)
statsholder.BackgroundTransparency = 1
statsholder.Visible = STYLE.ShowStats
statsholder.Parent = interface.Children

local function makeStatBox(position)
	local box = Instance.new('Frame')
	box.Size = UDim2.fromOffset(96, 30)
	box.Position = position
	box.AnchorPoint = Vector2.new(0, 1)
	box.BackgroundColor3 = Color3.new()
	box.BackgroundTransparency = 0.45
	box.BorderSizePixel = 0
	box.Parent = statsholder
	addCorner(box, UDim.new(0, 8))
	local text = Instance.new('TextLabel')
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.RichText = true
	text.TextSize = 19
	text.FontFace = uipallet.FontSemiBold
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = ''
	text.Parent = box
	return text
end

local bpstext = makeStatBox(UDim2.new(0, 12, 1, -76))
local fpstext = makeStatBox(UDim2.new(0, 12, 1, -40))
local xyztext = Instance.new('TextLabel')
xyztext.Size = UDim2.fromOffset(300, 22)
xyztext.Position = UDim2.new(0, 14, 1, -28)
xyztext.BackgroundTransparency = 1
xyztext.RichText = true
xyztext.TextSize = 17
xyztext.TextXAlignment = Enum.TextXAlignment.Left
xyztext.FontFace = uipallet.Font
xyztext.TextColor3 = Color3.fromRGB(200, 205, 215)
xyztext.TextStrokeTransparency = 0.6
xyztext.Text = ''
xyztext.Parent = statsholder
local versiontext = Instance.new('TextLabel')
versiontext.Size = UDim2.fromOffset(360, 22)
versiontext.Position = UDim2.new(1, -12, 1, -10)
versiontext.AnchorPoint = Vector2.new(1, 1)
versiontext.BackgroundTransparency = 1
versiontext.RichText = true
versiontext.TextSize = 18
versiontext.TextXAlignment = Enum.TextXAlignment.Right
versiontext.FontFace = uipallet.Font
versiontext.TextColor3 = Color3.fromRGB(235, 238, 245)
versiontext.TextStrokeTransparency = 0.6
versiontext.Text = ''
versiontext.Parent = statsholder

local function rgbstring(col)
	return string.format('rgb(%d,%d,%d)', math.round(col.R * 255), math.round(col.G * 255), math.round(col.B * 255))
end

local fpsAccum, fpsFrames, fpsValue = 0, 0, 60
mainapi:Clean(runService.RenderStepped:Connect(function(dt)
	fpsAccum += dt
	fpsFrames += 1
	if fpsAccum >= 0.5 then
		fpsValue = math.round(fpsFrames / fpsAccum)
		fpsAccum, fpsFrames = 0, 0
	end
end))

task.spawn(function()
	while mainapi.Loaded ~= nil do
		pcall(function()
			statsholder.Visible = interfacestats.Enabled
			if interfacestats.Enabled then
				local accent = rgbstring(uipallet.MainColor)
				local lp = playersService.LocalPlayer
				local char = lp and lp.Character
				local root = char and char:FindFirstChild('HumanoidRootPart')
				local bps, pos = 0, Vector3.zero
				if root then
					local vel = root.AssemblyLinearVelocity
					bps = Vector3.new(vel.X, 0, vel.Z).Magnitude / STYLE.StudsPerBlock
					pos = root.Position / STYLE.StudsPerBlock
				end
				bpstext.Text = string.format("<font color='%s'>BPS</font> %.1f", accent, bps)
				fpstext.Text = string.format("<font color='%s'>FPS</font> %d", accent, fpsValue)
				xyztext.Text = string.format("XYZ: %d, %d, %d", math.floor(pos.X), math.floor(pos.Y), math.floor(pos.Z))
				versiontext.Text = string.format("Version:%s  User:%s", mainapi.Version, lp and lp.Name or 'Unknown')
			end
		end)
		task.wait(0.1)
	end
end)



--[[
	Command bar
	Press "." to open it. Commands: .bind  .unbind  .toggle  .friend  .config  .help
	.bind Scaffold C   -> binds Scaffold to C
	.bind Scaffold     -> asks you to press the key you want
]]
do
local commandbar = {Selected = 1, Items = {}, Rows = {}, History = {}}

local function fixThread()
	if mainapi.ThreadFix then
		setthreadidentity(8)
	end
end

local function cmdNotify(text)
	mainapi:CreateNotification('Commands', text, 3)
end

local function normName(str)
	return (tostring(str):lower():gsub('%s+', ''))
end

local function splitWords(str)
	local words = {}
	for word in tostring(str):gmatch('%S+') do
		table.insert(words, word)
	end
	return words
end

local function escapeRich(str)
	return (tostring(str):gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'))
end

local function findModule(name, prefix)
	local want = normName(name)
	if want == '' then return end
	local found
	for modname, mod in mainapi.Modules do
		local have = normName(modname)
		if have == want then
			return mod
		elseif prefix and not found and have:sub(1, #want) == want then
			found = mod
		end
	end
	return found
end

-- Finds the module at the start of the words, returns it plus whatever text is left over
local function parseModuleAndRest(words)
	for _, prefix in {false, true} do
		for i = #words, 1, -1 do
			local mod = findModule(table.concat(words, ' ', 1, i), prefix)
			if mod then
				return mod, table.concat(words, ' ', i + 1)
			end
		end
	end
end

local keyAliases = {
	ctrl = 'LeftControl', lctrl = 'LeftControl', rctrl = 'RightControl',
	shift = 'LeftShift', lshift = 'LeftShift', rshift = 'RightShift',
	alt = 'LeftAlt', lalt = 'LeftAlt', ralt = 'RightAlt',
	enter = 'Return', esc = 'Escape', caps = 'CapsLock',
	del = 'Delete', ins = 'Insert', pgup = 'PageUp', pgdn = 'PageDown',
	['.'] = 'Period', [','] = 'Comma', ['/'] = 'Slash', [';'] = 'Semicolon',
	["'"] = 'Quote', ['-'] = 'Minus', ['='] = 'Equals', ['`'] = 'Backquote'
}
local digitNames = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'}

local function resolveKey(text)
	text = text:gsub('%s', '')
	if text == '' then return end
	if text:match('^%d$') then
		return digitNames[tonumber(text) + 1]
	end
	local lower = text:lower()
	if keyAliases[lower] then
		return keyAliases[lower]
	end
	for _, item in Enum.KeyCode:GetEnumItems() do
		if item.Name:lower() == lower then
			return item.Name
		end
	end
end

-- "C" -> {'C'}, "LeftShift+C" -> {'LeftShift', 'C'}
local function parseKeys(text)
	local keys = {}
	for part in text:gmatch('[^+]+') do
		local key = resolveKey(part)
		if not key then return end
		table.insert(keys, key)
	end
	return #keys > 0 and keys or nil
end

local commands
commands = {
	{
		Name = 'bind',
		Aliases = {'binds', 'keybind', 'b'},
		Short = 'Binds a module to the given key',
		Usage = '.bind <module> [key]  (leave the key out to be asked for it)',
		Arg = 'module',
		Run = function(rest)
			local words = splitWords(rest)
			local mod, keytext = parseModuleAndRest(words)
			if not mod then
				cmdNotify(#words == 0 and 'Usage: .bind <module> [key]' or 'Module not found: '..rest)
				return
			end
			keytext = keytext or ''
			if keytext == '' then
				cmdNotify('Press a key to bind '..mod.Name..' (press the same key again to clear)')
				-- small delay so releasing Enter is not picked up as the key
				task.delay(0.35, function()
					mainapi.Binding = mod
				end)
				return
			end
			local lowered = keytext:lower()
			if lowered == 'none' or lowered == 'clear' or lowered == 'off' then
				mod:SetBind({})
				cmdNotify('Cleared the bind for '..mod.Name)
			else
				local keys = parseKeys(keytext)
				if not keys then
					cmdNotify('Unknown key: '..keytext)
					return
				end
				mod:SetBind(keys)
				cmdNotify('Bound '..mod.Name..' to '..table.concat(keys, '+'))
			end
			mainapi:Save()
		end
	},
	{
		Name = 'unbind',
		Aliases = {'ub', 'clearbind'},
		Short = 'Removes the key bind from a module',
		Usage = '.unbind <module>',
		Arg = 'module',
		Run = function(rest)
			local mod = parseModuleAndRest(splitWords(rest))
			if not mod then
				cmdNotify('Module not found: '..rest)
				return
			end
			mod:SetBind({})
			mainapi:Save()
			cmdNotify('Cleared the bind for '..mod.Name)
		end
	},
	{
		Name = 'toggle',
		Aliases = {'t'},
		Short = 'Toggles the given module',
		Usage = '.toggle <module>',
		Arg = 'module',
		Run = function(rest)
			local mod = parseModuleAndRest(splitWords(rest))
			if not mod then
				cmdNotify('Module not found: '..rest)
				return
			end
			mod:Toggle()
			mainapi:UpdateTextGUI()
			cmdNotify('Toggled '..mod.Name..' '..(mod.Enabled and 'on' or 'off'))
		end
	},
	{
		Name = 'friend',
		Aliases = {'f', 'setfriend'},
		Short = 'Adds or removes a player from your friends list',
		Usage = '.friend <username>',
		Run = function(rest)
			local name = rest:match('%S+')
			if not name then
				cmdNotify('Usage: .friend <username>')
				return
			end
			local had = table.find(friends.List or {}, name)
			friends:ChangeValue(name)
			cmdNotify((had and 'Removed ' or 'Added ')..name..(had and ' from' or ' to')..' friends')
		end
	},
	{
		Name = 'config',
		Aliases = {'configs', 'cfg', 'profile', 'settings'},
		Short = 'Save, load or list configs',
		Usage = '.config save/load/list <name>',
		Suggest = function(rest)
			local words = splitWords(rest)
			local trailing = rest:match('%s$') ~= nil
			local out = {}
			if #words == 0 or (#words == 1 and not trailing) then
				for _, sub in {'save', 'load', 'list'} do
					if #words == 0 or sub:sub(1, #words[1]) == words[1]:lower() then
						table.insert(out, {Name = sub, Desc = 'Usage: .config '..sub..' <name>', Insert = '.config '..sub..' '})
					end
				end
			elseif words[1]:lower() == 'load' then
				for _, prof in mainapi.Profiles do
					table.insert(out, {Name = prof.Name, Desc = 'Load this config', Insert = '.config load '..prof.Name})
				end
			end
			if #out == 0 then
				out = {{Name = '.config', Desc = 'Usage: .config save/load/list <name>', Insert = '.config '}}
			end
			return out
		end,
		Run = function(rest)
			local words = splitWords(rest)
			local sub = (words[1] or ''):lower()
			local name = words[2]
			if sub == 'list' then
				local names = {}
				for _, prof in mainapi.Profiles do
					table.insert(names, prof.Name)
				end
				cmdNotify('Configs: '..table.concat(names, ', '))
			elseif sub == 'save' then
				name = name or mainapi.Profile
				local exists = false
				for _, prof in mainapi.Profiles do
					if prof.Name == name then exists = true end
				end
				if not exists then
					table.insert(mainapi.Profiles, {Name = name, Bind = {}})
				end
				mainapi.Profile = name
				mainapi:Save()
				if mainapi.Categories.Profiles and mainapi.Categories.Profiles.Refresh then
					mainapi.Categories.Profiles:Refresh()
				end
				cmdNotify('Saved config '..name)
			elseif sub == 'load' and name then
				for _, prof in mainapi.Profiles do
					if prof.Name:lower() == name:lower() then
						mainapi:Save(prof.Name)
						mainapi:Load(true)
						if mainapi.Categories.Profiles and mainapi.Categories.Profiles.Refresh then
							mainapi.Categories.Profiles:Refresh()
						end
						cmdNotify('Loaded config '..prof.Name)
						return
					end
				end
				cmdNotify('Config not found: '..name)
			else
				cmdNotify('Usage: .config save/load/list <name>')
			end
		end
	},
	{
		Name = 'help',
		Aliases = {'?', 'h'},
		Short = 'Gives you a list of all commands',
		Usage = '.help',
		Run = function()
			local names = {}
			for _, cmd in commands do
				table.insert(names, '.'..cmd.Name)
			end
			cmdNotify('Commands: '..table.concat(names, ', '))
		end
	}
}

local function findCommand(word)
	word = word:lower()
	for _, cmd in commands do
		if cmd.Name == word or table.find(cmd.Aliases, word) then
			return cmd
		end
	end
end

--[[
	Command bar UI
]]
local cmdframe = Instance.new('Frame')
cmdframe.Name = 'CommandBar'
cmdframe.Size = UDim2.fromOffset(720, 430)
cmdframe.Position = UDim2.new(0.5, 0, 0, 60)
cmdframe.AnchorPoint = Vector2.new(0.5, 0)
cmdframe.BackgroundColor3 = color.Dark(uipallet.Main, 0.03)
cmdframe.BackgroundTransparency = 0.08
cmdframe.BorderSizePixel = 0
cmdframe.Visible = false
cmdframe.Parent = scaledgui
addCorner(cmdframe, UDim.new(0, 18))
local cmdstroke = Instance.new('UIStroke')
cmdstroke.Color = color.Light(uipallet.Main, 0.14)
cmdstroke.Thickness = 1
cmdstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cmdstroke.Parent = cmdframe
local cmdbox = Instance.new('TextBox')
cmdbox.Size = UDim2.fromOffset(680, 40)
cmdbox.Position = UDim2.fromOffset(20, 12)
cmdbox.BackgroundTransparency = 1
cmdbox.Text = '.'
cmdbox.PlaceholderText = 'Type a command...'
cmdbox.PlaceholderColor3 = color.Dark(uipallet.Text, 0.4)
cmdbox.TextColor3 = uipallet.Text
cmdbox.TextSize = 25
cmdbox.TextXAlignment = Enum.TextXAlignment.Left
cmdbox.ClearTextOnFocus = false
cmdbox.FontFace = uipallet.Font
cmdbox.Parent = cmdframe
local cmdhint = Instance.new('TextLabel')
cmdhint.Size = UDim2.fromOffset(680, 20)
cmdhint.Position = UDim2.fromOffset(20, 56)
cmdhint.BackgroundTransparency = 1
cmdhint.Text = 'Enter to run | Tab inserts alias | ESC closes'
cmdhint.TextColor3 = color.Dark(uipallet.Text, 0.45)
cmdhint.TextSize = 15
cmdhint.TextXAlignment = Enum.TextXAlignment.Left
cmdhint.FontFace = uipallet.Font
cmdhint.Parent = cmdframe
local cmdlist = Instance.new('ScrollingFrame')
cmdlist.Size = UDim2.fromOffset(692, 332)
cmdlist.Position = UDim2.fromOffset(14, 84)
cmdlist.BackgroundTransparency = 1
cmdlist.BorderSizePixel = 0
cmdlist.ScrollBarThickness = 2
cmdlist.ScrollBarImageColor3 = color.Dark(uipallet.Text, 0.56)
cmdlist.CanvasSize = UDim2.new()
cmdlist.AutomaticCanvasSize = Enum.AutomaticSize.Y
cmdlist.Parent = cmdframe
local cmdlayout = Instance.new('UIListLayout')
cmdlayout.SortOrder = Enum.SortOrder.LayoutOrder
cmdlayout.Padding = UDim.new(0, 8)
cmdlayout.Parent = cmdlist

local function buildItems(text)
	local items = {}
	local body = text:sub(2)
	local word, rest = body:match('^(%S*)%s*(.*)$')
	word = word or ''
	rest = rest or ''
	local typedSpace = body:find('%s') ~= nil

	-- still typing the command name
	if not typedSpace then
		local lowerword = word:lower()
		if lowerword == '' then
			for i = #commandbar.History, math.max(#commandbar.History - 2, 1), -1 do
				table.insert(items, {Name = commandbar.History[i], Desc = '', Right = 'Previous command', Insert = commandbar.History[i]})
			end
		end
		for _, cmd in commands do
			local match = lowerword == '' or cmd.Name:sub(1, #lowerword) == lowerword
			if not match then
				for _, alias in cmd.Aliases do
					if alias:sub(1, #lowerword) == lowerword then
						match = true
						break
					end
				end
			end
			if match then
				table.insert(items, {
					Name = '.'..cmd.Name,
					Desc = cmd.Short,
					Extra = table.concat(cmd.Aliases, ', '),
					Insert = '.'..cmd.Name..' '
				})
			end
		end
		return items
	end

	local cmd = findCommand(word)
	if not cmd then return items end

	if cmd.Arg == 'module' then
		local words = splitWords(rest)
		local trailing = rest:match('%s$') ~= nil
		for i = #words, 0, -1 do
			if cmd.Name ~= 'bind' and (i ~= #words or trailing and #words > 0) then break end
			local partial = normName(table.concat(words, ' ', 1, i))
			local matches = {}
			for modname, mod in mainapi.Modules do
				if partial == '' or normName(modname):sub(1, #partial) == partial then
					table.insert(matches, mod)
				end
			end
			if #matches > 0 then
				table.sort(matches, function(a, b)
					return a.Name < b.Name
				end)
				local keytext = i < #words and table.concat(words, ' ', i + 1) or ''
				for n, mod in matches do
					if n > 8 then break end
					table.insert(items, {
						Name = mod.Name,
						Desc = '('..tostring(mod.Category)..') '..tostring(mod.Tooltip or ''),
						Right = '.'..cmd.Name..(keytext ~= '' and ' > '..keytext or ''),
						Insert = '.'..cmd.Name..' '..mod.Name..' '..keytext
					})
				end
				break
			end
		end
		if #items == 0 then
			items = {{Name = 'No module found', Desc = 'Usage: '..cmd.Usage, Insert = text}}
		end
	elseif cmd.Suggest then
		items = cmd.Suggest(rest)
	else
		items = {{Name = '.'..cmd.Name, Desc = 'Usage: '..cmd.Usage, Insert = text}}
	end

	return items
end

local function applySelection()
	for i, row in commandbar.Rows do
		row.BackgroundColor3 = i == commandbar.Selected and color.Light(uipallet.Main, 0.22) or color.Light(uipallet.Main, 0.05)
	end
end

local function acceptItem(item)
	if not item or not item.Insert then return end
	cmdbox.Text = item.Insert
	cmdbox:CaptureFocus()
	cmdbox.CursorPosition = #cmdbox.Text + 1
end

local function refreshCommandBar()
	fixThread()
	for _, row in commandbar.Rows do
		row:Destroy()
	end
	table.clear(commandbar.Rows)
	commandbar.Items = buildItems(cmdbox.Text)

	for i, item in commandbar.Items do
		local row = Instance.new('TextButton')
		row.Size = UDim2.new(1, -4, 0, 52)
		row.LayoutOrder = i
		row.BackgroundColor3 = color.Light(uipallet.Main, 0.05)
		row.BackgroundTransparency = 0.1
		row.AutoButtonColor = false
		row.Text = ''
		row.Parent = cmdlist
		addCorner(row, UDim.new(0, 12))

		local nameWidth = getfontsize(item.Name, 20, uipallet.FontSemiBold).X
		local rightWidth = item.Right and (getfontsize(item.Right, 15, uipallet.Font).X + 28) or 12
		local namelabel = Instance.new('TextLabel')
		namelabel.Size = UDim2.fromOffset(nameWidth + 6, 52)
		namelabel.Position = UDim2.fromOffset(16, 0)
		namelabel.BackgroundTransparency = 1
		namelabel.Text = item.Name
		namelabel.TextColor3 = uipallet.Text
		namelabel.TextSize = 20
		namelabel.TextXAlignment = Enum.TextXAlignment.Left
		namelabel.FontFace = uipallet.FontSemiBold
		namelabel.Parent = row

		local descX = 16 + nameWidth + 16
		local desclabel = Instance.new('TextLabel')
		desclabel.Size = UDim2.new(1, -(descX + rightWidth + 8), 1, 0)
		desclabel.Position = UDim2.fromOffset(descX, 0)
		desclabel.BackgroundTransparency = 1
		desclabel.RichText = true
		desclabel.Text = escapeRich(item.Desc or '')..(item.Extra and " <font color='rgb(120,128,146)'>"..escapeRich(item.Extra)..'</font>' or '')
		desclabel.TextColor3 = Color3.fromRGB(190, 196, 210)
		desclabel.TextSize = 15
		desclabel.TextXAlignment = Enum.TextXAlignment.Left
		desclabel.TextTruncate = Enum.TextTruncate.AtEnd
		desclabel.FontFace = uipallet.Font
		desclabel.Parent = row

		if item.Right then
			local rightlabel = Instance.new('TextLabel')
			rightlabel.Size = UDim2.fromOffset(rightWidth, 52)
			rightlabel.Position = UDim2.new(1, -(rightWidth + 4), 0, 0)
			rightlabel.BackgroundTransparency = 1
			rightlabel.Text = item.Right
			rightlabel.TextColor3 = color.Dark(uipallet.Text, 0.35)
			rightlabel.TextSize = 15
			rightlabel.TextXAlignment = Enum.TextXAlignment.Right
			rightlabel.FontFace = uipallet.Font
			rightlabel.Parent = row
		end

		row.MouseEnter:Connect(function()
			commandbar.Selected = i
			applySelection()
		end)
		row.MouseButton1Down:Connect(function()
			acceptItem(item)
		end)
		row.MouseButton1Click:Connect(function()
			acceptItem(item)
		end)
		table.insert(commandbar.Rows, row)
	end

	commandbar.Selected = math.clamp(commandbar.Selected, 1, math.max(#commandbar.Items, 1))
	applySelection()
end

local function closeCommandBar()
	fixThread()
	cmdframe.Visible = false
	if cmdbox:IsFocused() then
		cmdbox:ReleaseFocus()
	end
end

local function openCommandBar()
	fixThread()
	commandbar.Selected = 1
	cmdframe.Visible = true
	cmdbox.Text = '.'
	cmdbox:CaptureFocus()
	cmdbox.CursorPosition = 2
	refreshCommandBar()
end

local function runCommand(text)
	local body = text:sub(2)
	local word, rest = body:match('^(%S+)%s*(.*)$')
	if not word then return end
	local cmd = findCommand(word)
	if not cmd then
		cmdNotify('Unknown command: '..word)
		return
	end
	local entry = text:gsub('%s+$', '')
	local ind = table.find(commandbar.History, entry)
	if ind then
		table.remove(commandbar.History, ind)
	end
	table.insert(commandbar.History, entry)
	if #commandbar.History > 10 then
		table.remove(commandbar.History, 1)
	end
	local ok, err = pcall(cmd.Run, rest)
	if not ok then
		cmdNotify('Command failed: '..tostring(err))
	end
end

-- Keeps the box starting with a single "." and updates suggestions as you type
cmdbox:GetPropertyChangedSignal('Text'):Connect(function()
	fixThread()
	local text = cmdbox.Text:gsub('\t', '')
	if text:sub(1, 1) ~= '.' then
		text = '.'..text
	elseif text:sub(2, 2) == '.' then
		text = text:sub(2)
	end
	if text ~= cmdbox.Text then
		cmdbox.Text = text
		cmdbox.CursorPosition = #text + 1
		return
	end
	commandbar.Selected = 1
	refreshCommandBar()
end)

cmdbox.FocusLost:Connect(function(enter)
	fixThread()
	if enter then
		local text = cmdbox.Text
		closeCommandBar()
		runCommand(text)
	else
		-- small delay so clicking a suggestion can grab focus back first
		task.delay(0.2, function()
			if cmdframe.Visible and not cmdbox:IsFocused() then
				closeCommandBar()
			end
		end)
	end
end)

mainapi:Clean(inputService.InputBegan:Connect(function(inputObj)
	if inputObj.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if inputObj.KeyCode == Enum.KeyCode.Period and not inputService:GetFocusedTextBox() and not mainapi.Binding and mainapi.Loaded ~= nil then
		openCommandBar()
	elseif cmdframe.Visible then
		if inputObj.KeyCode == Enum.KeyCode.Tab then
			local item = commandbar.Items[commandbar.Selected]
			acceptItem(item)
		elseif inputObj.KeyCode == Enum.KeyCode.Down then
			commandbar.Selected = math.min(commandbar.Selected + 1, math.max(#commandbar.Items, 1))
			applySelection()
		elseif inputObj.KeyCode == Enum.KeyCode.Up then
			commandbar.Selected = math.max(commandbar.Selected - 1, 1)
			applySelection()
		end
	end
end))


end


--leaderboard

--[[
	BedWars Leaderboard (Rise style)
	Same data as before (map, players, bed status per team, guardians, titan),
	drawn like Rise's Scoreboard:
	  * dark see-through rounded panel with a theme colored glow
	  * centered title, then plain text lines
	  * footer website with the animated theme gradient wave
	  * options: Outline, Blur color, Show Website
	Drag it around while the GUI is open.
]]
local bedwarsleaderboard
local bedwarsleaderboardobj

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local LocalPlayer = Players.LocalPlayer

-- =============================================
-- CONFIG
-- =============================================
local CONFIG = {
    TITLE         = "BED WARS",
    WEBSITE       = "easy.gg",
    UPDATE_RATE   = 0.5,
    MIN_WIDTH     = 210,
    BG_ALPHA      = 0.6,    -- Rise: black at alpha 100
    CORNER        = 10,
    TEXT_SIZE     = 16,
    LINE_HEIGHT   = 20,
    TITLE_SIZE    = 19,
}

local TEAM_COLORS = {
    Red      = Color3.fromRGB(255, 80,  80),
    Blue     = Color3.fromRGB(85,  150, 255),
    Green    = Color3.fromRGB(80,  220, 80),
    Yellow   = Color3.fromRGB(255, 255, 80),
    Aqua     = Color3.fromRGB(80,  255, 230),
    White    = Color3.fromRGB(240, 240, 240),
    Pink     = Color3.fromRGB(255, 120, 200),
    Gray     = Color3.fromRGB(160, 160, 160),
    Orange   = Color3.fromRGB(255, 165, 65),
    Purple   = Color3.fromRGB(180, 80,  255),
    Cyan     = Color3.fromRGB(0,   255, 255),
    Brown    = Color3.fromRGB(150, 75,  0),
}

local TEAM_LETTERS = {
    Red = "R", Blue = "B", Green = "G", Yellow = "Y",
    Aqua = "A", White = "W", Pink = "P", Gray = "G",
    Orange = "O", Purple = "P", Cyan = "C", Brown = "B",
}

-- =============================================
-- BED STATUS TRACKING
-- =============================================

local bedStatus = {}
local teamIdMap = {}
local guardiansSpawned = false
local titanSpawned = false

local function initializeBedStatus()
    for i, team in pairs(Teams:GetTeams()) do
        if team.Name ~= "Spectators" then
            bedStatus[team.Name] = true
            teamIdMap[i - 1] = team.Name
        end
    end
end

local function findRemote(name)
    for _, v in pairs(ReplicatedStorage:GetDescendants()) do
        if v.Name == name and v:IsA("RemoteEvent") then
            return v
        end
    end
    return nil
end

local function setupBedBreakListener()
    local bedBrokenRemote = findRemote("BedBroken")
    if bedBrokenRemote then
        bedBrokenRemote.OnClientEvent:Connect(function(data)
            local teamId = tonumber(data)
            local teamName = nil

            if teamId then
                teamName = teamIdMap[teamId]
            elseif type(data) == "string" then
                if bedStatus[data] ~= nil then
                    teamName = data
                else
                    local idNum = tonumber(data)
                    if idNum then
                        teamName = teamIdMap[idNum]
                    end
                end
            end

            if teamName then
                bedStatus[teamName] = false
            end
        end)
    end
end

local function setupEventListeners()
    local guardiansRemote = findRemote("DiamondGuardiansSpawned")
    if guardiansRemote then
        guardiansRemote.OnClientEvent:Connect(function()
            guardiansSpawned = true
        end)
    end

    local titanRemote = findRemote("TitanHealTotemSpawn")
    if titanRemote then
        titanRemote.OnClientEvent:Connect(function()
            titanSpawned = true
        end)
    end
end

-- =============================================
-- HELPERS
-- =============================================

local function getMapName()
    local map = workspace:FindFirstChild("Map")
    if map then
        local worlds = map:FindFirstChild("Worlds")
        if worlds then
            for _, world in pairs(worlds:GetChildren()) do
                local mapName = world.Name:match("^to%d+_(.+)$")
                if mapName then
                    return (mapName:gsub("[-_]", " "))
                end
            end
        end
    end

    local sp = workspace:FindFirstChild("SpectatorPlatform")
    if sp then
        local label = sp:FindFirstChild("MapName", true)
        if label and label.ClassName == "TextLabel" then
            return label.Text
        end
    end
    return "Unknown"
end

local function isBedAlive(teamName)
    if bedStatus[teamName] == false then
        return false
    end

    local colorKey = teamName:lower()

    for _, v in pairs(workspace:GetChildren()) do
        if v.Name == "wool_" .. colorKey then
            return true
        end
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        local worlds = map:FindFirstChild("Worlds")
        if worlds then
            for _, world in pairs(worlds:GetChildren()) do
                local blocks = world:FindFirstChild("Blocks")
                if blocks then
                    for _, v in pairs(blocks:GetChildren()) do
                        if v.Name == "wool_" .. colorKey then
                            return true
                        end
                    end
                end
            end
        end
    end

    local bedModels = workspace:FindFirstChild("BedModels")
    if bedModels then
        for _, v in pairs(bedModels:GetChildren()) do
            if v.Name:lower():find(colorKey) then
                return true
            end
        end
    end

    return false
end

local function isGameActive()
    for _, part in pairs(workspace:GetChildren()) do
        if part.Name == "GeneratorAdornee" then
            if part:FindFirstChild("RoactTree") then
                return true
            end
        end
    end
    return false
end

local function getPlayerCounts()
    return #Players:GetPlayers()
end

local function getMode()
    local maxPerTeam = 0
    for _, team in pairs(Teams:GetTeams()) do
        if team.Name ~= "Spectators" then
            local c = #team:GetPlayers()
            if c > maxPerTeam then maxPerTeam = c end
        end
    end
    if maxPerTeam <= 1 then return "Solo"
    elseif maxPerTeam == 2 then return "Doubles"
    elseif maxPerTeam == 3 then return "Trios"
    else return "4v4v4v4" end
end

local function getServerId()
    local jid = game.JobId
    if jid and #jid >= 4 then
        return "m" .. (jid:sub(-4):upper():gsub("-", ""))
    end
    return "mXXXX"
end

local function getDateString()
    local ok, result = pcall(function() return os.date("%m/%d/%y") end)
    if ok and result then return result end
    return "??/??/??"
end

-- =============================================
-- STYLE HELPERS
-- =============================================

local function getPallet()
    return mainapi.Libraries and mainapi.Libraries.uipallet
end

local function themePair()
    local pallet = getPallet()
    if pallet then
        return pallet.MainColor, pallet.SecondaryColor
    end
    return Color3.fromRGB(71, 148, 253), Color3.fromRGB(71, 253, 160)
end

local function getFont(semibold)
    local pallet = getPallet()
    if pallet then
        return semibold and pallet.FontSemiBold or pallet.Font
    end
    return Font.fromEnum(semibold and Enum.Font.BuilderSansMedium or Enum.Font.BuilderSans)
end

local measureParams = Instance.new("GetTextBoundsParams")
local function measure(text, size, font)
    local ok, result = pcall(function()
        measureParams.Text = text
        measureParams.Size = size
        measureParams.Font = font
        measureParams.Width = 100000
        return TextService:GetTextBoundsAsync(measureParams)
    end)
    if ok and result then
        return result
    end
    return Vector2.new(#text * size * 0.55, size)
end

local function stripTags(text)
    return (tostring(text):gsub("<[^>]->", ""))
end

local function escapeRich(text)
    return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function rgbstring(col)
    return string.format("rgb(%d,%d,%d)", math.round(col.R * 255), math.round(col.G * 255), math.round(col.B * 255))
end

-- wave of theme colors across the text, same formula as Rise's scoreboard website
local function gradientText(text)
    local main, second = themePair()
    local clock = os.clock() * 1000
    local length = utf8.len(text) or #text
    local out = {}
    local index = 0
    for _, code in utf8.codes(text) do
        index += 1
        local phase = (index - 1) / length * math.pi * 2
        local mix = (math.sin(clock * 0.005 + phase) + 1) * 0.5
        out[index] = string.format("<font color='%s'>%s</font>", rgbstring(main:Lerp(second, mix)), escapeRich(utf8.char(code)))
    end
    return table.concat(out)
end

-- =============================================
-- OVERLAY CREATION
-- =============================================

local labels = {}
local websiteIndex = nil
local showWebsite, outlineToggle, blurColorToggle

bedwarsleaderboardobj = mainapi:CreateOverlay({
	Name = 'BedWars Leaderboard',
	Tooltip = 'Scoreboard with the bed status of every team',
	Function = function(callback)
		if callback then
			task.spawn(function()
				repeat
					bedwarsleaderboard:UpdateInfo()
					task.wait(CONFIG.UPDATE_RATE)
				until not bedwarsleaderboardobj or not bedwarsleaderboardobj.Button or not bedwarsleaderboardobj.Button.Enabled
			end)
			-- fast loop just for the animated colors
			task.spawn(function()
				repeat
					bedwarsleaderboard:Animate()
					task.wait(0.05)
				until not bedwarsleaderboardobj or not bedwarsleaderboardobj.Button or not bedwarsleaderboardobj.Button.Enabled
			end)
		end
	end
})

outlineToggle = bedwarsleaderboardobj:CreateToggle({
	Name = 'Outline',
	Tooltip = 'Theme gradient outline instead of the soft glow'
})
blurColorToggle = bedwarsleaderboardobj:CreateToggle({
	Name = 'Blur color',
	Tooltip = 'Tints the background with the theme color'
})
showWebsite = bedwarsleaderboardobj:CreateToggle({
	Name = 'Show Website',
	Default = true
})

local leaderboardRoot = Instance.new('Frame')
leaderboardRoot.Name = 'LeaderboardRoot'
leaderboardRoot.BackgroundTransparency = 1
leaderboardRoot.BorderSizePixel = 0
leaderboardRoot.Position = UDim2.fromOffset(12, 14)
leaderboardRoot.Size = UDim2.fromOffset(CONFIG.MIN_WIDTH, 0)
leaderboardRoot.AutomaticSize = Enum.AutomaticSize.Y
leaderboardRoot.Parent = bedwarsleaderboardobj.Children

-- Soft 3-layer outer bloom matching Target Info (hidden when "Outline" is on)
local leaderboardBloom = {}
for _, cfg in {{6, 0.87}, {12, 0.92}, {19, 0.955}} do
	local layer = Instance.new('Frame')
	layer.Name = 'Bloom'
	layer.Size = UDim2.new(1, cfg[1] * 2, 1, cfg[1] * 2)
	layer.Position = UDim2.fromOffset(-cfg[1], -cfg[1])
	layer.BackgroundColor3 = Color3.new(1, 1, 1)
	layer.BackgroundTransparency = cfg[2]
	layer.BorderSizePixel = 0
	layer.ZIndex = 1
	layer.Parent = leaderboardRoot
	addCorner(layer, UDim.new(0, CONFIG.CORNER + cfg[1]))
	local grad = Instance.new('UIGradient')
	grad.Color = ColorSequence.new(uipallet.MainColor, uipallet.SecondaryColor)
	grad.Rotation = 90
	grad.Parent = layer
	table.insert(leaderboardBloom, {Frame = layer, Gradient = grad})
end

local mainFrame = Instance.new('Frame')
mainFrame.Name = 'MainFrame'
mainFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
mainFrame.BackgroundTransparency = CONFIG.BG_ALPHA
mainFrame.BorderSizePixel = 0
mainFrame.Size = UDim2.fromOffset(CONFIG.MIN_WIDTH, 0)
mainFrame.AutomaticSize = Enum.AutomaticSize.Y
mainFrame.ZIndex = 2
mainFrame.Parent = leaderboardRoot

local corner = Instance.new('UICorner')
corner.CornerRadius = UDim.new(0, CONFIG.CORNER)
corner.Parent = mainFrame

-- thin gradient outline when "Outline" is on; soft outer bloom layers when off
local stroke = Instance.new('UIStroke')
stroke.Thickness = 1.5
stroke.Transparency = 0.4
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Enabled = false
stroke.Parent = mainFrame
local strokeGradient = Instance.new('UIGradient')
strokeGradient.Enabled = false
strokeGradient.Parent = stroke

local padding = Instance.new('UIPadding')
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.Parent = mainFrame

local layout = Instance.new('UIListLayout')
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 0)
layout.Parent = mainFrame

local titleLabel = Instance.new('TextLabel')
titleLabel.Name = 'Title'
titleLabel.BackgroundTransparency = 1
titleLabel.Size = UDim2.new(1, 0, 0, 28)
titleLabel.Text = CONFIG.TITLE
titleLabel.TextColor3 = Color3.fromRGB(255, 220, 0)
titleLabel.TextSize = CONFIG.TITLE_SIZE
titleLabel.FontFace = getFont(true)
titleLabel.TextXAlignment = Enum.TextXAlignment.Center
titleLabel.LayoutOrder = 0
titleLabel.Parent = mainFrame

local function getLabel(index)
    local label = labels[index]
    if not label then
        label = Instance.new('TextLabel')
        label.Name = 'Line' .. index
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 0, CONFIG.LINE_HEIGHT)
        label.RichText = true
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextSize = CONFIG.TEXT_SIZE
        label.FontFace = getFont(false)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.LayoutOrder = index
        label.Parent = mainFrame
        labels[index] = label
    end
    return label
end

-- writes the lines, hides unused labels and sizes the panel to the widest line (like Rise)
local function setLines(lines)
    local widest = measure(CONFIG.TITLE, CONFIG.TITLE_SIZE, getFont(true)).X
    local font = getFont(false)
    for i, text in ipairs(lines) do
        local label = getLabel(i)
        label.Text = text == '' and ' ' or text
        label.Visible = true
        widest = math.max(widest, measure(stripTags(text), CONFIG.TEXT_SIZE, font).X)
    end
    for i = #lines + 1, #labels do
        labels[i].Visible = false
    end
    mainFrame.Size = UDim2.fromOffset(math.max(CONFIG.MIN_WIDTH, math.ceil(widest) + 24 + 6), 0)
end

-- =============================================
-- LINES
-- =============================================

local WHITE = "#ffffff"
local GREEN = "#55ff55"
local GRAY = "#aaaaaa"

local function lobbyLines(mapName, playerCount, mode)
    return {
        "<font color='" .. GRAY .. "'>" .. getDateString() .. "  " .. getServerId() .. "</font>",
        "",
        "<font color='" .. WHITE .. "'>Map:</font> <font color='" .. GREEN .. "'>" .. escapeRich(mapName) .. "</font>",
        "<font color='" .. WHITE .. "'>Players:</font> <font color='" .. GREEN .. "'>" .. playerCount .. "/8</font>",
        "",
        "<font color='" .. GRAY .. "'>Waiting...</font>",
        "<font color='" .. WHITE .. "'>Mode:</font> <font color='" .. GREEN .. "'>" .. mode .. "</font>",
        "<font color='" .. WHITE .. "'>Version:</font> <font color='" .. GRAY .. "'>v1.1.0</font>",
    }
end

local function gameLines(mapName)
    local lines = {
        "<font color='" .. GRAY .. "'>" .. getDateString() .. "  " .. getServerId() .. "</font>",
        "",
        "<font color='" .. WHITE .. "'>Map:</font> <font color='" .. GREEN .. "'>" .. escapeRich(mapName) .. "</font>",
        guardiansSpawned and "<font color='#ff55ff'>Guardians SPAWNED</font>" or "<font color='" .. GRAY .. "'>Guardians: Not spawned</font>",
        titanSpawned and "<font color='#ff5555'>TITAN SPAWNED</font>" or "<font color='" .. GRAY .. "'>Titan: Not spawned</font>",
        "",
    }

    local teamList = {}
    for _, team in pairs(Teams:GetTeams()) do
        if team.Name ~= "Spectators" then
            table.insert(teamList, team)
        end
    end
    table.sort(teamList, function(a, b) return a.Name < b.Name end)

    for _, team in pairs(teamList) do
        local tName = team.Name
        local letter = TEAM_LETTERS[tName] or tName:sub(1, 1):upper()
        local tColor = TEAM_COLORS[tName] or Color3.fromRGB(255, 255, 255)
        local bedAlive = isBedAlive(tName)
        local isMyTeam = (LocalPlayer.Team == team)
        local eliminated = (not bedAlive) and (#team:GetPlayers() == 0)

        local nameColor = eliminated and "#787878" or WHITE
        local check = bedAlive and "<font color='" .. GREEN .. "'>✔</font>" or "<font color='#ff5555'>✘</font>"
        local line = string.format(
            "<font color='%s'><b>%s</b></font> <font color='%s'>%s:</font> %s",
            rgbstring(tColor), letter, nameColor, tName, check
        )
        if isMyTeam then
            line = line .. " <font color='#ffff55'><b>YOU</b></font>"
        end
        table.insert(lines, line)
    end

    return lines
end

-- =============================================
-- UPDATE
-- =============================================

bedwarsleaderboard = {
	Object = mainFrame,
	UpdateInfo = function(self)
		local lines
		if isGameActive() then
			lines = gameLines(getMapName())
		else
			lines = lobbyLines(getMapName(), getPlayerCounts(), getMode())
		end

		-- blank line + the website at the bottom, animated in Animate()
		websiteIndex = nil
		if showWebsite.Enabled then
			table.insert(lines, "")
			table.insert(lines, gradientText(CONFIG.WEBSITE))
			websiteIndex = #lines
		end

		setLines(lines)
		self:Animate()
	end,
	-- theme colors + the animated website wave
	Animate = function(self)
		local main, second = themePair()
		if websiteIndex and labels[websiteIndex] and labels[websiteIndex].Visible then
			labels[websiteIndex].Text = gradientText(CONFIG.WEBSITE)
		end

		if blurColorToggle.Enabled then
			mainFrame.BackgroundColor3 = second
			mainFrame.BackgroundTransparency = 0.76
		else
			mainFrame.BackgroundColor3 = Color3.new(0, 0, 0)
			mainFrame.BackgroundTransparency = CONFIG.BG_ALPHA
		end

		if outlineToggle.Enabled then
			stroke.Enabled = true
			stroke.Thickness = 1.5
			stroke.Transparency = 0.4
			strokeGradient.Enabled = true
			strokeGradient.Rotation = 90
			strokeGradient.Color = ColorSequence.new(main, second)
			stroke.Color = Color3.new(1, 1, 1)
			for _, b in leaderboardBloom do
				b.Frame.Visible = false
			end
		else
			stroke.Enabled = false
			strokeGradient.Enabled = false
			for _, b in leaderboardBloom do
				b.Frame.Visible = true
				b.Gradient.Color = ColorSequence.new(main, second)
			end
		end
	end
}

-- =============================================
-- START
-- =============================================

initializeBedStatus()
setupBedBreakListener()
setupEventListeners()

mainapi.Libraries.bedwarsleaderboard = bedwarsleaderboard

--[[
	Target Info
]]

local targetinfo
local targetinfoobj
local targetinfobcolor
targetinfoobj = mainapi:CreateOverlay({
	Name = 'Target Info',
	Tooltip = "Displays information about the entity you're fighting",
	Function = function(callback)
		if callback then
			task.spawn(function()
				repeat
					targetinfo:UpdateInfo()
					task.wait()
				until not targetinfoobj.Button or not targetinfoobj.Button.Enabled
			end)
		end
	end,
	NoDrag = true
})

-- Options (matching Rise Client's TargetInfo module & targetinfo/ modes)
local TI_MODES = {'Modern', 'Creida Modern', 'Compact', 'Novoline', 'Exhibition', 'Godly', 'BMS', 'Wurst'}
local lastlayout
local applyTargetInfoVisuals
local updateTargetInfoPreview

local targetinfomode = targetinfoobj:CreateDropdown({
	Name = 'Mode',
	List = TI_MODES,
	Function = function()
		lastlayout = nil
		if applyTargetInfoVisuals then
			applyTargetInfoVisuals()
		end
		if updateTargetInfoPreview then
			updateTargetInfoPreview()
		end
	end
})
local targetinfoparticles = targetinfoobj:CreateToggle({
	Name = 'Particles',
	Default = true,
	Darker = true
})
local targetinfobackground = targetinfoobj:CreateDropdown({
	Name = 'Background Mode',
	List = {'Tint', 'Solid', 'Normal'},
	Darker = true
})
local targetinfofollow = targetinfoobj:CreateToggle({
	Name = 'Follow Player'
})
local targetinfodisplay = targetinfoobj:CreateToggle({
	Name = 'Use Displayname',
	Default = true
})

-- Layout follows the Rise source at 2x scale (e.g. ModernMode: 8px pad, 32px head, 6px bar, 48px height)
local TI_HEIGHT = 96
local TI_TEXT_X = 94
local TI_DEFAULT_POSITION = UDim2.new(0.5, 0, 0.5, 95)
local tiCustomPos = TI_DEFAULT_POSITION

-- Root container (transparent; holds bloom layers behind the card face so UIScale/Position affect everything)
local targetinfobkg = Instance.new('Frame')
targetinfobkg.Name = 'TargetInfo'
targetinfobkg.Size = UDim2.fromOffset(303, TI_HEIGHT)
targetinfobkg.Position = TI_DEFAULT_POSITION
targetinfobkg.AnchorPoint = Vector2.new(0.5, 0.5)
targetinfobkg.BackgroundTransparency = 1
targetinfobkg.BorderSizePixel = 0
targetinfobkg.Parent = targetinfoobj.Children
makeDraggable(targetinfobkg, nil, canDragOverlay, function(newPos)
	tiCustomPos = newPos
end)
registerOverlayPosition('TargetInfo', targetinfobkg, function(newPos)
	tiCustomPos = newPos
end)
local targetinfoscale = Instance.new('UIScale')
targetinfoscale.Scale = 0
targetinfoscale.Parent = targetinfobkg

-- Soft outer bloom layers standing in for Rise's gh.BLOOM pass (no hard outline)
local targetinfobloom = {}
for _, cfg in {{6, 0.87}, {12, 0.92}, {19, 0.955}} do
	local layer = Instance.new('Frame')
	layer.Name = 'Bloom'
	layer.Size = UDim2.new(1, cfg[1] * 2, 1, cfg[1] * 2)
	layer.Position = UDim2.fromOffset(-cfg[1], -cfg[1])
	layer.BackgroundColor3 = Color3.new(1, 1, 1)
	layer.BackgroundTransparency = cfg[2]
	layer.BorderSizePixel = 0
	layer.ZIndex = 1
	layer.Parent = targetinfobkg
	local corner = addCorner(layer, UDim.new(0, 32 + cfg[1]))
	local grad = Instance.new('UIGradient')
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, uipallet.MainColor),
		ColorSequenceKeypoint.new(1, uipallet.SecondaryColor)
	})
	grad.Rotation = 90
	grad.Parent = layer
	table.insert(targetinfobloom, {
		Frame = layer,
		Corner = corner,
		Gradient = grad,
		Pad = cfg[1],
		BaseTransparency = cfg[2]
	})
end

-- Main card face
local targetinfocard = Instance.new('Frame')
targetinfocard.Name = 'Card'
targetinfocard.Size = UDim2.fromScale(1, 1)
targetinfocard.BackgroundColor3 = Color3.new(1, 1, 1)
targetinfocard.BackgroundTransparency = 0.5
targetinfocard.BorderSizePixel = 0
targetinfocard.ZIndex = 2
targetinfocard.Parent = targetinfobkg
local targetinfocardcorner = addCorner(targetinfocard, UDim.new(0, 32))
local targetinfogradient = Instance.new('UIGradient')
targetinfogradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(uipallet.MainColor.R / 5, uipallet.MainColor.G / 5, uipallet.MainColor.B / 5)),
	ColorSequenceKeypoint.new(1, Color3.new(uipallet.SecondaryColor.R / 5, uipallet.SecondaryColor.G / 5, uipallet.SecondaryColor.B / 5))
})
targetinfogradient.Rotation = 90
targetinfogradient.Parent = targetinfocard
local targetinfocardstroke = Instance.new('UIStroke')
targetinfocardstroke.Thickness = 1
targetinfocardstroke.Transparency = 0.22
targetinfocardstroke.Color = Color3.new(1, 1, 1)
targetinfocardstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
targetinfocardstroke.Enabled = false
targetinfocardstroke.Parent = targetinfocard
local targetinfocardstrokegrad = Instance.new('UIGradient')
targetinfocardstrokegrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, uipallet.MainColor),
	ColorSequenceKeypoint.new(1, uipallet.SecondaryColor)
})
targetinfocardstrokegrad.Rotation = 0
targetinfocardstrokegrad.Parent = targetinfocard

-- Exhibition multi-layer border (ExhibitionMode.java lines 45-48)
local exhborder1 = Instance.new('Frame')
exhborder1.Name = 'ExhBorder1'
exhborder1.Size = UDim2.new(1, -2, 1, -2)
exhborder1.Position = UDim2.fromOffset(1, 1)
exhborder1.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
exhborder1.BorderSizePixel = 0
exhborder1.ZIndex = 2
exhborder1.Visible = false
exhborder1.Parent = targetinfocard
local exhborder2 = Instance.new('Frame')
exhborder2.Name = 'ExhBorder2'
exhborder2.Size = UDim2.new(1, -6, 1, -6)
exhborder2.Position = UDim2.fromOffset(3, 3)
exhborder2.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
exhborder2.BorderSizePixel = 0
exhborder2.ZIndex = 2
exhborder2.Visible = false
exhborder2.Parent = targetinfocard
local exhborder3 = Instance.new('Frame')
exhborder3.Name = 'ExhBorder3'
exhborder3.Size = UDim2.new(1, -8, 1, -8)
exhborder3.Position = UDim2.fromOffset(4, 4)
exhborder3.BackgroundColor3 = Color3.fromRGB(25, 25, 24)
exhborder3.BorderSizePixel = 0
exhborder3.ZIndex = 2
exhborder3.Visible = false
exhborder3.Parent = targetinfocard

-- Headshot holder with subtle drop shadow and thin dark outline (ModernMode.java lines 147, 301-302)
local targetinfoheadholder = Instance.new('Frame')
targetinfoheadholder.Name = 'HeadHolder'
targetinfoheadholder.Size = UDim2.fromOffset(64, 64)
targetinfoheadholder.Position = UDim2.fromOffset(48, 48)
targetinfoheadholder.AnchorPoint = Vector2.new(0.5, 0.5)
targetinfoheadholder.BackgroundTransparency = 1
targetinfoheadholder.ZIndex = 3
targetinfoheadholder.Parent = targetinfobkg

local targetinfoshotshadow = Instance.new('Frame')
targetinfoshotshadow.Name = 'HeadShadow'
targetinfoshotshadow.Size = UDim2.new(1, 6, 1, 6)
targetinfoshotshadow.Position = UDim2.fromOffset(-3, -1)
targetinfoshotshadow.BackgroundColor3 = Color3.new(0, 0, 0)
targetinfoshotshadow.BackgroundTransparency = 0.82
targetinfoshotshadow.BorderSizePixel = 0
targetinfoshotshadow.ZIndex = 3
targetinfoshotshadow.Parent = targetinfoheadholder
local targetinfoshotshadowcorner = addCorner(targetinfoshotshadow, UDim.new(0, 14))

local targetinfoshot = Instance.new('ImageLabel')
targetinfoshot.Name = 'Head'
targetinfoshot.Size = UDim2.fromScale(1, 1)
targetinfoshot.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
targetinfoshot.BackgroundTransparency = 1
targetinfoshot.Image = 'rbxthumb://type=AvatarHeadShot&id=1&w=420&h=420'
targetinfoshot.ZIndex = 4
targetinfoshot.Parent = targetinfoheadholder
local targetinfoshotcorner = addCorner(targetinfoshot, UDim.new(0, 12))
local targetinfoshotstroke = Instance.new('UIStroke')
targetinfoshotstroke.Thickness = 1
targetinfoshotstroke.Transparency = 0.84
targetinfoshotstroke.Color = Color3.new(0, 0, 0)
targetinfoshotstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
targetinfoshotstroke.Parent = targetinfoshot

-- Primary label ("Winning:" / "Losing:" / "Name:")
local targetinfoextra = Instance.new('TextLabel')
targetinfoextra.Name = 'Extra'
targetinfoextra.Size = UDim2.fromOffset(80, 26)
targetinfoextra.Position = UDim2.fromOffset(TI_TEXT_X, 22)
targetinfoextra.BackgroundTransparency = 1
targetinfoextra.Text = 'Winning:'
targetinfoextra.TextSize = 22
targetinfoextra.TextXAlignment = Enum.TextXAlignment.Left
targetinfoextra.TextYAlignment = Enum.TextYAlignment.Center
targetinfoextra.TextColor3 = Color3.new(1, 1, 1)
targetinfoextra.FontFace = uipallet.FontLight
targetinfoextra.ZIndex = 5
targetinfoextra.Parent = targetinfobkg

-- Target name
local targetinfoname = targetinfoextra:Clone()
targetinfoname.Name = 'TargetName'
targetinfoname.Text = 'Rise'
targetinfoname.TextColor3 = uipallet.MainColor
targetinfoname.FontFace = uipallet.FontSemiBold
targetinfoname.Parent = targetinfobkg

-- Health number / percentage / heart (Godly)
local targetinfohealthtext = targetinfoname:Clone()
targetinfohealthtext.Name = 'HealthText'
targetinfohealthtext.Position = UDim2.fromOffset(TI_TEXT_X + 153, 50)
targetinfohealthtext.Size = UDim2.fromOffset(48, 28)
targetinfohealthtext.Text = '20.0'
targetinfohealthtext.Parent = targetinfobkg

local targetinfoheart = Instance.new('TextLabel')
targetinfoheart.Name = 'Heart'
targetinfoheart.Size = UDim2.fromOffset(22, 22)
targetinfoheart.BackgroundTransparency = 1
targetinfoheart.Text = '❤'
targetinfoheart.TextSize = 18
targetinfoheart.TextColor3 = Color3.fromRGB(170, 0, 0)
targetinfoheart.FontFace = uipallet.FontSemiBold
targetinfoheart.TextXAlignment = Enum.TextXAlignment.Left
targetinfoheart.TextYAlignment = Enum.TextYAlignment.Center
targetinfoheart.Visible = false
targetinfoheart.ZIndex = 5
targetinfoheart.Parent = targetinfobkg

-- Health bar track + trailing lag bar (Novoline) + main fill + Exhibition ticks
local targetinfohealthbkg = Instance.new('Frame')
targetinfohealthbkg.Name = 'HealthBKG'
targetinfohealthbkg.Size = UDim2.fromOffset(145, 12)
targetinfohealthbkg.Position = UDim2.fromOffset(TI_TEXT_X, 58)
targetinfohealthbkg.BackgroundColor3 = Color3.new(0, 0, 0)
targetinfohealthbkg.BackgroundTransparency = 0
targetinfohealthbkg.BorderSizePixel = 0
targetinfohealthbkg.ClipsDescendants = true
targetinfohealthbkg.ZIndex = 4
targetinfohealthbkg.Parent = targetinfobkg
local targetinfohealthbkgcorner = addCorner(targetinfohealthbkg, UDim.new(1, 0))
local targetinfohealthbkggradient = Instance.new('UIGradient')
targetinfohealthbkggradient.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.new(0, 0, 0))
targetinfohealthbkggradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.65),
	NumberSequenceKeypoint.new(1, 0.35)
})
targetinfohealthbkggradient.Rotation = 0
targetinfohealthbkggradient.Parent = targetinfohealthbkg

local targetinfohealthlag = Instance.new('Frame')
targetinfohealthlag.Name = 'HealthLag'
targetinfohealthlag.Size = UDim2.fromScale(0.8, 1)
targetinfohealthlag.BackgroundColor3 = color.Dark(uipallet.SecondaryColor, 0.35)
targetinfohealthlag.BackgroundTransparency = 0
targetinfohealthlag.BorderSizePixel = 0
targetinfohealthlag.Visible = false
targetinfohealthlag.ZIndex = 4
targetinfohealthlag.Parent = targetinfohealthbkg
local targetinfohealthlagcorner = addCorner(targetinfohealthlag, UDim.new(1, 0))

local targetinfohealth = Instance.new('Frame')
targetinfohealth.Name = 'HealthFill'
targetinfohealth.Size = UDim2.fromScale(0.8, 1)
targetinfohealth.Position = UDim2.new()
targetinfohealth.BackgroundColor3 = Color3.new(1, 1, 1)
targetinfohealth.BackgroundTransparency = 0
targetinfohealth.BorderSizePixel = 0
targetinfohealth.ZIndex = 5
targetinfohealth.Parent = targetinfohealthbkg
local targetinfohealthcorner = addCorner(targetinfohealth, UDim.new(1, 0))
targetinfohealth:GetPropertyChangedSignal('Size'):Connect(function()
	targetinfohealth.Visible = targetinfohealth.Size.X.Scale > 0.005
end)
local targetinfohealthgradient = Instance.new('UIGradient')
targetinfohealthgradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, uipallet.SecondaryColor),
	ColorSequenceKeypoint.new(1, uipallet.MainColor)
})
targetinfohealthgradient.Rotation = 0
targetinfohealthgradient.Parent = targetinfohealth

-- Exhibition bar top/bottom border & 10 segmented dividers (ExhibitionMode.java lines 63-67)
local exhticks = Instance.new('Frame')
exhticks.Name = 'ExhTicks'
exhticks.Size = UDim2.fromScale(1, 1)
exhticks.BackgroundTransparency = 1
exhticks.Visible = false
exhticks.ZIndex = 6
exhticks.Parent = targetinfohealthbkg
do
	local topLine = Instance.new('Frame')
	topLine.Size = UDim2.new(1, 0, 0, 2)
	topLine.BackgroundColor3 = Color3.new(0, 0, 0)
	topLine.BorderSizePixel = 0
	topLine.ZIndex = 6
	topLine.Parent = exhticks
	local botLine = Instance.new('Frame')
	botLine.Size = UDim2.new(1, 0, 0, 2)
	botLine.Position = UDim2.new(0, 0, 1, -2)
	botLine.BackgroundColor3 = Color3.new(0, 0, 0)
	botLine.BorderSizePixel = 0
	botLine.ZIndex = 6
	botLine.Parent = exhticks
	for i = 0, 9 do
		local tickLine = Instance.new('Frame')
		tickLine.Size = UDim2.new(0, 2, 1, 0)
		tickLine.Position = UDim2.fromOffset(20 * i, 0)
		tickLine.BackgroundColor3 = Color3.new(0, 0, 0)
		tickLine.BorderSizePixel = 0
		tickLine.ZIndex = 6
		tickLine.Parent = exhticks
	end
end

local lasthealth = 16
local lastmaxhealth = 20
local lastvisible
local lastfollow = false
local previewName = 'Rise'
local previewHP = 16
local previewMaxHP = 20
local previewDist = 5
local previewState = 'Winning:'

local function getExhibitionBarColor(hp, maxhp)
	if hp < maxhp / 4 then
		return Color3.fromRGB(120, 0, 0)
	elseif hp < maxhp / 2.5 then
		return Color3.fromRGB(200, 155, 0)
	elseif hp < maxhp / 1.5 then
		return Color3.fromRGB(200, 200, 0)
	end
	return Color3.fromRGB(0, 165, 0)
end

local function setBloomVisible(enabled, radius)
	for _, b in targetinfobloom do
		b.Frame.Visible = enabled
		if enabled then
			b.Corner.CornerRadius = UDim.new(0, radius + b.Pad)
		end
	end
end

applyTargetInfoVisuals = function()
	local mode = targetinfomode.Value
	local bgMode = targetinfobackground.Value
	local isExh = mode == 'Exhibition'
	exhborder1.Visible = isExh
	exhborder2.Visible = isExh
	exhborder3.Visible = isExh
	exhticks.Visible = isExh
	targetinfoheart.Visible = mode == 'Godly'
	targetinfohealthlag.Visible = mode == 'Novoline'
	targetinfohealthbkggradient.Enabled = mode == 'Creida Modern' or mode == 'Compact' or mode == 'Godly'
	targetinfohealthgradient.Enabled = mode ~= 'Novoline' and mode ~= 'Exhibition' and mode ~= 'BMS' and mode ~= 'Wurst'

	if mode == 'Modern' then
		local top, bottom
		if bgMode == 'Tint' then
			local c1 = mainapi:RiseColor(targetinfobkg.AbsolutePosition / 2)
			local c2 = mainapi:RiseColor((targetinfobkg.AbsolutePosition + Vector2.new(0, 100)) / 2)
			top = Color3.new(c1.R / 5, c1.G / 5, c1.B / 5)
			bottom = Color3.new(c2.R / 5, c2.G / 5, c2.B / 5)
		elseif bgMode == 'Solid' then
			top, bottom = uipallet.MainColor, uipallet.SecondaryColor
		else
			top, bottom = Color3.fromRGB(18, 18, 18), Color3.fromRGB(18, 18, 18)
		end
		targetinfocard.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfocard.BackgroundTransparency = 0.5
		targetinfogradient.Enabled = true
		targetinfogradient.Color = ColorSequence.new(top, bottom)
		targetinfocardcorner.CornerRadius = UDim.new(0, 32)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = false
		targetinfoshotcorner.CornerRadius = UDim.new(0, 12)
		targetinfoshotstroke.Enabled = false
		targetinfohealthbkg.BackgroundColor3 = color.Dark(uipallet.MainColor, 0.65)
		targetinfohealthbkg.BackgroundTransparency = 0.35
		targetinfohealthbkgcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealth.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfohealth.BackgroundTransparency = 0
		local accent = bgMode == 'Solid' and Color3.new(1, 1, 1) or uipallet.MainColor
		if bgMode == 'Solid' then
			targetinfohealthgradient.Color = ColorSequence.new(Color3.fromRGB(164, 164, 164), Color3.new(1, 1, 1))
		else
			targetinfohealthgradient.Color = ColorSequence.new(uipallet.SecondaryColor, uipallet.MainColor)
		end
		targetinfoextra.TextColor3 = Color3.new(1, 1, 1)
		targetinfoname.TextColor3 = accent
		targetinfohealthtext.TextColor3 = accent
		setBloomVisible(true, 32)
	elseif mode == 'Creida Modern' then
		local top, bottom
		if bgMode == 'Tint' then
			local c1 = mainapi:RiseColor(targetinfobkg.AbsolutePosition / 2)
			local c2 = mainapi:RiseColor((targetinfobkg.AbsolutePosition + Vector2.new(0, 100)) / 2)
			top = Color3.new(c1.R / 5, c1.G / 5, c1.B / 5)
			bottom = Color3.new(c2.R / 5, c2.G / 5, c2.B / 5)
		elseif bgMode == 'Solid' then
			top, bottom = uipallet.MainColor, uipallet.SecondaryColor
		else
			top, bottom = Color3.new(0, 0, 0), Color3.new(0, 0, 0)
		end
		targetinfocard.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfocard.BackgroundTransparency = 0.5
		targetinfogradient.Enabled = true
		targetinfogradient.Color = ColorSequence.new(top, bottom)
		targetinfocardcorner.CornerRadius = UDim.new(0, 22)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = true
		targetinfoshotcorner.CornerRadius = UDim.new(0, 14)
		targetinfoshotshadowcorner.CornerRadius = UDim.new(0, 16)
		targetinfoshotstroke.Enabled = true
		targetinfohealthbkg.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfohealthbkg.BackgroundTransparency = 0
		targetinfohealthbkgcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealth.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfohealth.BackgroundTransparency = 0
		local accent = bgMode == 'Solid' and Color3.new(1, 1, 1) or uipallet.MainColor
		if bgMode == 'Solid' then
			targetinfohealthgradient.Color = ColorSequence.new(Color3.fromRGB(164, 164, 164), Color3.new(1, 1, 1))
		else
			targetinfohealthgradient.Color = ColorSequence.new(uipallet.SecondaryColor, uipallet.MainColor)
		end
		targetinfoextra.TextColor3 = Color3.new(1, 1, 1)
		targetinfoname.TextColor3 = accent
		targetinfohealthtext.TextColor3 = accent
		setBloomVisible(true, 22)
	elseif mode == 'Compact' then
		targetinfocard.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfocard.BackgroundTransparency = 0.52
		targetinfogradient.Enabled = false
		targetinfocardcorner.CornerRadius = UDim.new(0, 16)
		targetinfocardstroke.Enabled = true
		targetinfocardstroke.Thickness = 1
		targetinfocardstroke.Transparency = 0.22
		targetinfocardstrokegrad.Color = ColorSequence.new(uipallet.MainColor, uipallet.SecondaryColor)
		targetinfoshotshadow.Visible = true
		targetinfoshotcorner.CornerRadius = UDim.new(0, 12)
		targetinfoshotshadowcorner.CornerRadius = UDim.new(0, 14)
		targetinfoshotstroke.Enabled = true
		targetinfohealthbkg.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfohealthbkg.BackgroundTransparency = 0
		targetinfohealthbkgcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealth.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfohealth.BackgroundTransparency = 0
		targetinfohealthgradient.Color = ColorSequence.new(uipallet.SecondaryColor, uipallet.MainColor)
		targetinfoname.TextColor3 = Color3.new(1, 1, 1)
		targetinfohealthtext.TextColor3 = uipallet.SecondaryColor
		setBloomVisible(true, 16)
	elseif mode == 'Novoline' then
		targetinfocard.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
		targetinfocard.BackgroundTransparency = 0
		targetinfogradient.Enabled = false
		targetinfocardcorner.CornerRadius = UDim.new(0, 0)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = false
		targetinfoshotcorner.CornerRadius = UDim.new(0, 0)
		targetinfoshotstroke.Enabled = false
		targetinfohealthbkg.BackgroundColor3 = Color3.fromRGB(21, 21, 21)
		targetinfohealthbkg.BackgroundTransparency = 0.41
		targetinfohealthbkgcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealthlagcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealthlag.BackgroundColor3 = color.Dark(uipallet.SecondaryColor, 0.35)
		targetinfohealth.BackgroundColor3 = uipallet.MainColor
		targetinfohealth.BackgroundTransparency = 0
		targetinfoname.TextColor3 = Color3.new(1, 1, 1)
		targetinfohealthtext.TextColor3 = Color3.new(1, 1, 1)
		setBloomVisible(false, 0)
	elseif mode == 'Exhibition' then
		targetinfocard.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfocard.BackgroundTransparency = 0
		targetinfogradient.Enabled = false
		targetinfocardcorner.CornerRadius = UDim.new(0, 0)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = false
		targetinfoshotcorner.CornerRadius = UDim.new(0, 0)
		targetinfoshotstroke.Enabled = false
		local barCol = getExhibitionBarColor(previewHP, previewMaxHP)
		targetinfohealthbkg.BackgroundColor3 = Color3.new(barCol.R * 0.25, barCol.G * 0.25, barCol.B * 0.25)
		targetinfohealthbkg.BackgroundTransparency = 0
		targetinfohealthbkgcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealth.BackgroundColor3 = barCol
		targetinfohealth.BackgroundTransparency = 0
		targetinfoname.TextColor3 = Color3.new(1, 1, 1)
		targetinfoextra.TextColor3 = Color3.new(1, 1, 1)
		setBloomVisible(false, 0)
	elseif mode == 'Godly' then
		targetinfocard.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfocard.BackgroundTransparency = 0.52
		targetinfogradient.Enabled = false
		targetinfocardcorner.CornerRadius = UDim.new(0, 16)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = true
		targetinfoshotcorner.CornerRadius = UDim.new(0, 12)
		targetinfoshotshadowcorner.CornerRadius = UDim.new(0, 14)
		targetinfoshotstroke.Enabled = true
		targetinfohealthbkg.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfohealthbkg.BackgroundTransparency = 0
		targetinfohealthbkgcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(1, 0)
		targetinfohealth.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfohealth.BackgroundTransparency = 0
		targetinfohealthgradient.Color = ColorSequence.new(uipallet.SecondaryColor, uipallet.MainColor)
		targetinfoname.TextColor3 = uipallet.MainColor
		targetinfohealthtext.TextColor3 = Color3.new(1, 1, 1)
		setBloomVisible(false, 0)
	elseif mode == 'BMS' then
		targetinfocard.BackgroundColor3 = Color3.new(0, 0, 0)
		targetinfocard.BackgroundTransparency = 0.5
		targetinfogradient.Enabled = false
		targetinfocardcorner.CornerRadius = UDim.new(0, 12)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = false
		targetinfoshotcorner.CornerRadius = UDim.new(0, 6)
		targetinfoshotstroke.Enabled = false
		targetinfohealthbkg.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
		targetinfohealthbkg.BackgroundTransparency = 0
		targetinfohealthbkgcorner.CornerRadius = UDim.new(0, 4)
		targetinfohealthcorner.CornerRadius = UDim.new(0, 4)
		targetinfohealth.BackgroundColor3 = uipallet.MainColor
		targetinfohealth.BackgroundTransparency = 0.35
		targetinfoname.TextColor3 = Color3.new(1, 1, 1)
		targetinfohealthtext.TextColor3 = Color3.new(1, 1, 1)
		setBloomVisible(true, 12)
	elseif mode == 'Wurst' then
		targetinfocard.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfocard.BackgroundTransparency = 0.61
		targetinfogradient.Enabled = false
		targetinfocardcorner.CornerRadius = UDim.new(0, 0)
		targetinfocardstroke.Enabled = false
		targetinfoshotshadow.Visible = false
		targetinfoshotstroke.Enabled = false
		targetinfohealthbkg.BackgroundColor3 = Color3.new(1, 1, 1)
		targetinfohealthbkg.BackgroundTransparency = 1
		targetinfohealthbkgcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealthcorner.CornerRadius = UDim.new(0, 0)
		targetinfohealth.BackgroundColor3 = Color3.fromRGB(255, 165, 0)
		targetinfohealth.BackgroundTransparency = 0
		targetinfoextra.TextColor3 = Color3.new(0, 0, 0)
		setBloomVisible(false, 0)
	end

	local cTop = mainapi:RiseColor(targetinfobkg.AbsolutePosition / 2)
	local cBot = mainapi:RiseColor((targetinfobkg.AbsolutePosition + Vector2.new(0, 100)) / 2)
	for _, b in targetinfobloom do
		b.Gradient.Color = ColorSequence.new(cTop, cBot)
		b.Frame.BackgroundTransparency = b.BaseTransparency
	end
end

local function layoutTargetInfo(state, displayname, hp20, maxhp20, dist)
	local mode = targetinfomode.Value
	local ratio = math.clamp(maxhp20 > 0 and hp20 / maxhp20 or 0, 0, 1)
	local pct = math.round(ratio * 100)
	local hp1 = string.format('%.1f', hp20)
	local hpInt = tostring(math.round(hp20))
	local layoutkey = mode..'|'..state..'|'..displayname..'|'..hp1..'|'..tostring(math.round(dist))
	if layoutkey == lastlayout then return end
	lastlayout = layoutkey

	targetinfoheadholder.Visible = mode ~= 'Wurst'
	targetinfoextra.Visible = mode == 'Modern' or mode == 'Creida Modern' or mode == 'Exhibition' or mode == 'Wurst'
	targetinfoname.Visible = mode ~= 'Wurst'
	targetinfohealthtext.Visible = mode ~= 'Exhibition' and mode ~= 'Wurst'
	targetinfoheart.Visible = mode == 'Godly'
	targetinfoextra.TextXAlignment = Enum.TextXAlignment.Left
	targetinfoname.TextXAlignment = Enum.TextXAlignment.Left
	targetinfohealthtext.TextXAlignment = Enum.TextXAlignment.Left

	if mode == 'Modern' then
		local labelW = getfontsize(state, 24, uipallet.FontLight).X
		local nameW = getfontsize(displayname, 24, uipallet.FontSemiBold).X
		local healthW = getfontsize(hp1, 24, uipallet.FontSemiBold).X
		local barW = math.max(labelW + nameW + 70 - healthW, 130)
		targetinfoheadholder.Size = UDim2.fromOffset(64, 64)
		targetinfoheadholder.Position = UDim2.fromOffset(48, 48)
		targetinfoextra.FontFace = uipallet.FontLight
		targetinfoextra.TextSize = 24
		targetinfoextra.Text = state
		targetinfoextra.Position = UDim2.fromOffset(TI_TEXT_X, 12)
		targetinfoextra.Size = UDim2.fromOffset(labelW + 6, 28)
		targetinfoname.FontFace = uipallet.FontSemiBold
		targetinfoname.TextSize = 24
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(TI_TEXT_X + labelW + 6, 12)
		targetinfoname.Size = UDim2.fromOffset(nameW + 6, 28)
		targetinfohealthbkg.Position = UDim2.fromOffset(TI_TEXT_X, 58)
		targetinfohealthbkg.Size = UDim2.fromOffset(barW, 12)
		targetinfohealthtext.FontFace = uipallet.FontSemiBold
		targetinfohealthtext.TextSize = 24
		targetinfohealthtext.Text = hp1
		targetinfohealthtext.Position = UDim2.fromOffset(TI_TEXT_X + barW + 8, 52)
		targetinfohealthtext.Size = UDim2.fromOffset(healthW + 6, 28)
		targetinfobkg.Size = UDim2.fromOffset(118 + barW + healthW, TI_HEIGHT)
	elseif mode == 'Creida Modern' then
		local nameLbl = 'Name:'
		local labelW = getfontsize(nameLbl, 22, uipallet.FontLight).X
		local nameW = getfontsize(displayname, 22, uipallet.FontSemiBold).X
		local healthW = getfontsize(hp1, 22, uipallet.FontSemiBold).X
		local barW = math.max(nameW + 70 - healthW, 150)
		targetinfoheadholder.Size = UDim2.fromOffset(64, 64)
		targetinfoheadholder.Position = UDim2.fromOffset(48, 42)
		targetinfoextra.FontFace = uipallet.FontLight
		targetinfoextra.TextSize = 22
		targetinfoextra.Text = nameLbl
		targetinfoextra.Position = UDim2.fromOffset(96, 16)
		targetinfoextra.Size = UDim2.fromOffset(labelW + 4, 26)
		targetinfoname.FontFace = uipallet.FontSemiBold
		targetinfoname.TextSize = 22
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(96 + labelW + 6, 17)
		targetinfoname.Size = UDim2.fromOffset(nameW + 6, 26)
		targetinfohealthbkg.Position = UDim2.fromOffset(96, 50)
		targetinfohealthbkg.Size = UDim2.fromOffset(barW, 13)
		targetinfohealthtext.FontFace = uipallet.FontSemiBold
		targetinfohealthtext.TextSize = 22
		targetinfohealthtext.Text = hp1
		targetinfohealthtext.Position = UDim2.fromOffset(96 + barW + 8, 42)
		targetinfohealthtext.Size = UDim2.fromOffset(healthW + 6, 28)
		targetinfobkg.Size = UDim2.fromOffset(124 + barW + healthW, 84)
	elseif mode == 'Compact' then
		local nameW = getfontsize(displayname, 19, uipallet.FontLight).X
		local hpW = getfontsize(hpInt, 19, uipallet.FontLight).X
		local barW = math.max(nameW + 30, 140)
		targetinfoheadholder.Size = UDim2.fromOffset(64, 64)
		targetinfoheadholder.Position = UDim2.fromOffset(42, 42)
		targetinfoname.FontFace = uipallet.FontLight
		targetinfoname.TextSize = 19
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(84, 14)
		targetinfoname.Size = UDim2.fromOffset(nameW + 6, 24)
		targetinfohealthtext.FontFace = uipallet.FontLight
		targetinfohealthtext.TextSize = 19
		targetinfohealthtext.Text = hpInt
		targetinfohealthtext.TextXAlignment = Enum.TextXAlignment.Right
		targetinfohealthtext.Position = UDim2.fromOffset(84 + barW - hpW - 4, 14)
		targetinfohealthtext.Size = UDim2.fromOffset(hpW + 6, 24)
		targetinfohealthbkg.Position = UDim2.fromOffset(84, 52)
		targetinfohealthbkg.Size = UDim2.fromOffset(barW, 12)
		targetinfobkg.Size = UDim2.fromOffset(100 + barW, 84)
	elseif mode == 'Novoline' then
		local nameW = getfontsize(displayname, 20, uipallet.FontSemiBold).X
		local barW = math.max(52 + nameW, 140)
		local pctText = string.format('%.1f%%', ratio * 100)
		targetinfoheadholder.Size = UDim2.fromOffset(80, 80)
		targetinfoheadholder.Position = UDim2.fromOffset(42, 42)
		targetinfoname.FontFace = uipallet.FontSemiBold
		targetinfoname.TextSize = 20
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(88, 18)
		targetinfoname.Size = UDim2.fromOffset(nameW + 8, 22)
		targetinfohealthbkg.Position = UDim2.fromOffset(88, 44)
		targetinfohealthbkg.Size = UDim2.fromOffset(barW, 22)
		targetinfohealthtext.FontFace = uipallet.FontSemiBold
		targetinfohealthtext.TextSize = 16
		targetinfohealthtext.Text = pctText
		targetinfohealthtext.TextXAlignment = Enum.TextXAlignment.Center
		targetinfohealthtext.Position = UDim2.fromOffset(88, 44)
		targetinfohealthtext.Size = UDim2.fromOffset(barW, 22)
		targetinfobkg.Size = UDim2.fromOffset(88 + barW + 8, 84)
	elseif mode == 'Exhibition' then
		local exhibitionFont = uipallet.FontMinecraft or uipallet.FontSemiBold
		targetinfoheadholder.Size = UDim2.fromOffset(68, 68)
		targetinfoheadholder.Position = UDim2.fromOffset(42, 50)
		targetinfoname.FontFace = exhibitionFont
		targetinfoname.TextSize = 20
		targetinfoname.TextTruncate = Enum.TextTruncate.AtEnd
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(82, 12)
		targetinfoname.Size = UDim2.fromOffset(186, 20)
		targetinfoextra.FontFace = exhibitionFont
		targetinfoextra.TextSize = 14
		targetinfoextra.TextTruncate = Enum.TextTruncate.AtEnd
		targetinfoextra.Text = string.format('HP: %d | Dist: %d', math.round(hp20), math.round(dist))
		targetinfoextra.Position = UDim2.fromOffset(82, 34)
		targetinfoextra.Size = UDim2.fromOffset(186, 16)
		targetinfohealthbkg.Position = UDim2.fromOffset(82, 54)
		targetinfohealthbkg.Size = UDim2.fromOffset(182, 12)
		targetinfobkg.Size = UDim2.fromOffset(280, 100)
	elseif mode == 'Godly' then
		local nameW = getfontsize(displayname, 19, uipallet.FontSemiBold).X
		local hpW = getfontsize(hpInt, 18, uipallet.FontSemiBold).X
		local barW = math.max(nameW + 30, 140)
		targetinfoheadholder.Size = UDim2.fromOffset(64, 64)
		targetinfoheadholder.Position = UDim2.fromOffset(40, 40)
		targetinfoname.FontFace = uipallet.FontSemiBold
		targetinfoname.TextSize = 19
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(80, 12)
		targetinfoname.Size = UDim2.fromOffset(nameW + 6, 20)
		targetinfohealthtext.FontFace = uipallet.FontSemiBold
		targetinfohealthtext.TextSize = 18
		targetinfohealthtext.Text = hpInt
		targetinfohealthtext.Position = UDim2.fromOffset(80, 32)
		targetinfohealthtext.Size = UDim2.fromOffset(hpW + 4, 20)
		targetinfoheart.Position = UDim2.fromOffset(80 + hpW + 4, 31)
		targetinfohealthbkg.Position = UDim2.fromOffset(80, 56)
		targetinfohealthbkg.Size = UDim2.fromOffset(barW, 12)
		targetinfobkg.Size = UDim2.fromOffset(96 + barW, 80)
	elseif mode == 'BMS' then
		local nameW = getfontsize(displayname, 20, uipallet.FontSemiBold).X
		targetinfoheadholder.Size = UDim2.fromOffset(64, 64)
		targetinfoheadholder.Position = UDim2.fromOffset(40, 40)
		targetinfoname.FontFace = uipallet.FontSemiBold
		targetinfoname.TextSize = 20
		targetinfoname.Text = displayname
		targetinfoname.Position = UDim2.fromOffset(80, 14)
		targetinfoname.Size = UDim2.fromOffset(math.max(nameW + 6, 200), 22)
		targetinfohealthbkg.Position = UDim2.fromOffset(80, 44)
		targetinfohealthbkg.Size = UDim2.fromOffset(200, 24)
		targetinfohealthtext.FontFace = uipallet.FontSemiBold
		targetinfohealthtext.TextSize = 16
		targetinfohealthtext.Text = pct..'%'
		targetinfohealthtext.TextXAlignment = Enum.TextXAlignment.Center
		targetinfohealthtext.Position = UDim2.fromOffset(80, 44)
		targetinfohealthtext.Size = UDim2.fromOffset(200, 24)
		targetinfobkg.Size = UDim2.fromOffset(296, 80)
	elseif mode == 'Wurst' then
		targetinfoextra.FontFace = uipallet.FontSemiBold
		targetinfoextra.TextSize = 20
		targetinfoextra.Text = 'Name: '..displayname
		targetinfoextra.Position = UDim2.fromOffset(8, 6)
		targetinfoextra.Size = UDim2.fromOffset(354, 22)
		targetinfohealthbkg.Position = UDim2.fromOffset(8, 32)
		targetinfohealthbkg.Size = UDim2.fromOffset(354, 20)
		targetinfobkg.Size = UDim2.fromOffset(370, 68)
	end
end

updateTargetInfoPreview = function()
	layoutTargetInfo(previewState, previewName, previewHP, previewMaxHP, previewDist)
	targetinfohealth.Size = UDim2.fromScale(math.clamp(previewHP / previewMaxHP, 0, 1), 1)
	targetinfohealthlag.Size = targetinfohealth.Size
end

-- Initialize visuals and layout immediately so ClickGui preview never overlaps
applyTargetInfoVisuals()
updateTargetInfoPreview()

-- particles fly out of the head when the target takes damage (like ModernMode / CreidaModernMode)
local function spawnTargetParticles(count)
	local origin = targetinfoheadholder.Position
	local ox, oy = origin.X.Offset, origin.Y.Offset
	for _ = 1, count do
		local particle = Instance.new('Frame')
		local size = math.random(4, 7)
		particle.Size = UDim2.fromOffset(size, size)
		particle.AnchorPoint = Vector2.new(0.5, 0.5)
		particle.Position = UDim2.fromOffset(ox, oy)
		particle.BackgroundColor3 = uipallet.MainColor:Lerp(uipallet.SecondaryColor, math.random())
		particle.BorderSizePixel = 0
		particle.ZIndex = 6
		particle.Parent = targetinfobkg
		addCorner(particle, UDim.new(1, 0))
		local angle = math.random() * math.pi * 2
		local distance = math.random(38, 92)
		local duration = 0.55 + math.random() * 0.45
		tweenService:Create(particle, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(ox + math.cos(angle) * distance, oy + math.sin(angle) * distance),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(2, 2)
		}):Play()
		task.delay(duration + 0.05, function()
			particle:Destroy()
		end)
	end
end

targetinfo = {
	Targets = {},
	Object = targetinfobkg,
	UpdateInfo = function(self)
		ensureIdentity()
		local entitylib = mainapi.Libraries
		if not entitylib then return end
		for i, v in self.Targets do
			if v < tick() then
				self.Targets[i] = nil
			end
		end

		local v, highest = nil, tick()
		for i, check in self.Targets do
			if check > highest then
				v = i
				highest = check
			end
		end

		local visible = (not clickgui.Visible) and (v ~= nil or canShowChatOverlay())
		if clickgui.Visible then
			if lastvisible then
				tween:Cancel(targetinfoscale)
				targetinfoscale.Scale = 0
				lastvisible = false
			end
			return v
		end
		if v then
			local displayname = v.Player and (targetinfodisplay.Enabled and v.Player.DisplayName or v.Player.Name) or v.Character and v.Character.Name or targetinfoname.Text
			targetinfoshot.Image = 'rbxthumb://type=AvatarHeadShot&id='..(v.Player and v.Player.UserId or 1)..'&w=420&h=420'

			if not v.Character then
				v.Health = v.Health or 0
				v.MaxHealth = v.MaxHealth or 100
			end

			local maxhp = (v.MaxHealth and v.MaxHealth > 0) and v.MaxHealth or 100
			local hp = math.clamp(v.Health or 0, 0, maxhp)
			local hp20 = hp / 5
			local maxhp20 = maxhp / 5

			local lp = playersService.LocalPlayer
			local lpChar = lp and lp.Character
			local hum = lpChar and lpChar:FindFirstChildOfClass('Humanoid')
			local mine = hum and hum.Health or 0
			local state = mine > hp and 'Winning:' or 'Losing:'

			local dist = 0
			local lpRoot = lpChar and lpChar:FindFirstChild('HumanoidRootPart')
			local tgtRoot = v.RootPart or (v.Character and v.Character:FindFirstChild('HumanoidRootPart'))
			if lpRoot and tgtRoot then
				dist = (lpRoot.Position - tgtRoot.Position).Magnitude
			end

			previewName, previewHP, previewMaxHP, previewDist, previewState = displayname, hp20, maxhp20, dist, state
			layoutTargetInfo(state, displayname, hp20, maxhp20, dist)

			if v.Health ~= lasthealth or v.MaxHealth ~= lastmaxhealth then
				local ratio = math.clamp(hp / maxhp, 0, 1)
				local mode = targetinfomode.Value
				if mode == 'Novoline' then
					targetinfohealth.Size = UDim2.fromScale(ratio, 1)
					tween:Tween(targetinfohealthlag, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
						Size = UDim2.fromScale(ratio, 1)
					})
				elseif mode == 'Exhibition' then
					local barCol = getExhibitionBarColor(hp20, maxhp20)
					targetinfohealth.BackgroundColor3 = barCol
					targetinfohealthbkg.BackgroundColor3 = Color3.new(barCol.R * 0.25, barCol.G * 0.25, barCol.B * 0.25)
					targetinfohealth.Size = UDim2.fromScale(ratio, 1)
				else
					tween:Tween(targetinfohealth, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
						Size = UDim2.fromScale(ratio, 1)
					})
				end

				if lasthealth > v.Health and self.LastTarget == v and mode ~= 'Wurst' then
					local baseSize = mode == 'Novoline' and 80 or (mode == 'Exhibition' and 68 or 64)
					local shrinkSize = mode == 'Modern' and 52 or math.max(baseSize - 10, 44)
					local hurtColor = mode == 'Modern' and Color3.new(1, 0, 0) or Color3.new(1, 0.35, 0.35)
					local hurtTime = mode == 'Modern' and 0.5 or 0.45
					tween:Cancel(targetinfoheadholder)
					tween:Cancel(targetinfoshot)
					targetinfoheadholder.Size = UDim2.fromOffset(shrinkSize, shrinkSize)
					targetinfoshot.ImageColor3 = hurtColor
					tween:Tween(targetinfoheadholder, TweenInfo.new(hurtTime, Enum.EasingStyle.Linear), {
						Size = UDim2.fromOffset(baseSize, baseSize)
					})
					tween:Tween(targetinfoshot, TweenInfo.new(hurtTime, Enum.EasingStyle.Linear), {
						ImageColor3 = Color3.new(1, 1, 1)
					})
					if targetinfoparticles.Enabled and (mode == 'Modern' or mode == 'Creida Modern') then
						spawnTargetParticles(math.random(4, 8))
					end
				end
				lasthealth = v.Health
				lastmaxhealth = v.MaxHealth
			end

			-- Follow Player: float over the target's head
			if targetinfofollow.Enabled then
				local part = v.Head or v.RootPart
				local camera = workspace.CurrentCamera
				if part and camera then
					local point, onscreen = camera:WorldToViewportPoint(part.Position + Vector3.new(0, 2.5, 0))
					if onscreen then
						targetinfobkg.Position = UDim2.fromOffset(point.X / scale.Scale, point.Y / scale.Scale - 60)
					end
				end
				lastfollow = true
			elseif lastfollow then
				targetinfobkg.Position = tiCustomPos
				lastfollow = false
			end

			if not v.Character then table.clear(v) end
			self.LastTarget = v
		end

		if visible ~= lastvisible then
			if visible then
				tween:Tween(targetinfoscale, TweenInfo.new(0.85, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
					Scale = 1
				}, nil, true)
			else
				tween:Tween(targetinfoscale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
					Scale = 0
				}, nil, true)
			end
			lastvisible = visible
		end

		return v
	end
}
mainapi.Libraries.targetinfo = targetinfo

local function spaceCapitals(text)
	return (tostring(text):gsub('([a-z0-9])([A-Z])', '%1 %2'):gsub('([A-Z])([A-Z][a-z])', '%1 %2'))
end

function mainapi:UpdateTextGUI(afterload)
	ensureIdentity()
	if not afterload and not mainapi.Loaded then return end
	if interface.Button.Enabled then
		local found = {}
		for _, v in InterfaceLabels do
			if v.Enabled then
				table.insert(found, v.Object.Name)
			end
			v.Object:Destroy()
		end
		table.clear(InterfaceLabels)

		local info = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
		for i, v in mainapi.Modules do
			if v.Enabled or table.find(found, i) then
				if interfaceshow.Value == 'Exclude render' and v.Category == 'Render' then continue end
				if interfaceshow.Value == 'Only bound' and #v.Bind <= 0 then continue end
				if i == 'RiseInterface' then continue end
				local holder = Instance.new('Frame')
				holder.Name = i
				holder.Size = UDim2.fromOffset(0, 22)
				holder.BackgroundTransparency = 1
				holder.BorderSizePixel = 0
				holder.Parent = arrayholder
				local holderbackground = Instance.new('Frame')
				local moduleName = interfacespaced.Enabled and spaceCapitals(i) or i
				local moduletext = moduleName..(v.ExtraText and interfacesuffix.Enabled and ' '..v.ExtraText() or '')
				if interfacelowercase.Enabled then
					moduletext = moduletext:lower()
				end
				holderbackground.Size = UDim2.fromOffset(getfontsize(moduletext, 20, uipallet.Font).X + (v.ExtraText and 14 or 10), 22)
				holderbackground.Position = UDim2.fromOffset(-holderbackground.Size.X.Offset, 0)
				holderbackground.BackgroundColor3 = Color3.new()
				holderbackground.BackgroundTransparency = interfacebkg.Value == 'Normal' and 0.4 or 1
				holderbackground.BorderSizePixel = 0
				holderbackground.Parent = holder
				local holdertext = Instance.new('TextLabel')
				holdertext.Size = UDim2.fromScale(1, 1)
				holdertext.Position = UDim2.fromOffset(-6, 0)
				holdertext.BackgroundColor3 = Color3.new()
				holdertext.BackgroundTransparency = 1
				holdertext.Text = moduleName..(v.ExtraText and interfacesuffix.Enabled and " <font color='rgb(240, 242, 248)'>"..v.ExtraText()..'</font>' or '')
				if interfacelowercase.Enabled then
					holdertext.Text = holdertext.Text:lower()
				end
				holdertext.TextColor3 = uipallet.MainColor
				holdertext.TextSize = 20
				holdertext.TextXAlignment = Enum.TextXAlignment.Right
				holdertext.TextYAlignment = Enum.TextYAlignment.Center
				holdertext.RichText = true
				holdertext.FontFace = uipallet.Font
				holdertext.Parent = holderbackground
				local holderline
				if interfacebar.Enabled then
					holderline = Instance.new('Frame')
					holderline.Size = UDim2.fromOffset(3, 22)
					holderline.Position = UDim2.new(1, 0, 0, 0)
					holderline.BackgroundColor3 = uipallet.MainColor
					holderline.BorderSizePixel = 0
					holderline.Parent = holderbackground
					addCorner(holderline, UDim.new(0, 1))
				end

				if not table.find(found, i) then
					holder.Size = UDim2.fromOffset(0, 0)
					holderbackground.Position = UDim2.fromOffset(15, 0)
					tween:Tween(holder, info, {
						Size = UDim2.fromOffset(0, 22)
					})
					tween:Tween(holderbackground, info, {
						Position = UDim2.fromOffset(-holderbackground.Size.X.Offset, 0)
					})
				else
					holder.Size = UDim2.fromOffset(0, 22)
					holderbackground.Position = UDim2.fromOffset(-holderbackground.Size.X.Offset, 0)
					if not v.Enabled then
						tween:Tween(holder, info, {
							Size = UDim2.fromOffset(0, 0)
						})
						tween:Tween(holderbackground, info, {
							Position = UDim2.fromOffset(15, 0)
						})
					end
				end

				table.insert(InterfaceLabels, {
					Object = holder,
					Text = holdertext,
					Background = holderbackground,
					Color = holderline,
					Enabled = v.Enabled
				})
			end
		end

		table.sort(InterfaceLabels, function(a, b)
			return a.Background.Size.X.Offset > b.Background.Size.X.Offset
		end)

		for i, v in InterfaceLabels do
			v.Object.LayoutOrder = i
		end
	end

	mainapi:UpdateGUI(mainapi.GUIColor.Hue, mainapi.GUIColor.Sat, mainapi.GUIColor.Value, true)
end

function mainapi:UpdateGUI(hue, sat, val, default)
	ensureIdentity()
	if self.Loaded == nil or guiAnimating then return end
	if not default and self.GUIColor.Rainbow then return end
	if uipallet.MainColor then
		local sliderCount = #self.RiseThemeSliders
		if self.LastRiseMain ~= uipallet.MainColor
			or self.LastRiseSecondary ~= uipallet.SecondaryColor
			or self.LastRiseThird ~= uipallet.ThirdColor
			or sliderCount ~= self.LastRiseThemeCount
		then
			self.LastRiseMain = uipallet.MainColor
			self.LastRiseSecondary = uipallet.SecondaryColor
			self.LastRiseThird = uipallet.ThirdColor
			self.LastRiseThemeCount = sliderCount
			task.defer(function()
				for _, slider in self.RiseThemeSliders do
					if slider.RiseTheme then
						pcall(slider.SetValue, slider)
					end
				end
			end)
		end
	end
	if interface.Button.Enabled then
		if self.LastWMMain ~= uipallet.MainColor or self.LastWMSecondary ~= uipallet.SecondaryColor then
			self.LastWMMain = uipallet.MainColor
			self.LastWMSecondary = uipallet.SecondaryColor
			watermarkgradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.34)),
				ColorSequenceKeypoint.new(1, uipallet.SecondaryColor:Lerp(uipallet.MainColor, 0.64))
			})
		end
		local wmSeq = watermarkGlowSequence()
		for _, glowgrad in watermarkglowgrads do
			glowgrad.Color = wmSeq
		end
		for _, v in InterfaceLabels do
			local col = interfacearraycolor.Value == 'Static' and uipallet.MainColor or self:RiseColor(interfacearraycolor.Value == 'Fade' and v.Text.AbsolutePosition / 2 or Vector2.new())
			if v.Text.TextColor3 ~= col then
				v.Text.TextColor3 = col
			end
			if v.Color and v.Color.BackgroundColor3 ~= col then
				v.Color.BackgroundColor3 = col
			end
		end
	end

	if not clickgui.Visible and targetinfoobj.Button.Enabled then
		applyTargetInfoVisuals()
	end

	if not clickgui.Visible then return end

	if swatermarkversion.TextColor3 ~= uipallet.MainColor then
		swatermarkversion.TextColor3 = uipallet.MainColor
	end
	local pill = pillColor()
	if categoryhighlight.BackgroundColor3 ~= pill then
		categoryhighlight.BackgroundColor3 = pill
	end

	for _, button in self.Modules do
		if button.Enabled then
			local col = self:RiseColor(button.Object.Title.AbsolutePosition)
			if button.Object.Title.TextColor3 ~= col then
				button.Object.Title.TextColor3 = col
			end
		end

		for _, option in button.Options do
			if option.Color then
				option:Color(hue, sat, val, rainbowcheck)
			end
		end
	end

	if uipallet.SelectedTheme then
		uipallet.SelectedTheme.TextColor3 = uipallet.MainColor
	end
	for i, v in uipallet.ThemeObjects do
		i.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, self:RiseColorCustom(v, 0)),
			ColorSequenceKeypoint.new(0.5, self:RiseColorCustom(v, 300)),
			ColorSequenceKeypoint.new(1, self:RiseColorCustom(v, 700))
		})
	end
end

local GUI_ANIM_TIME = 0.3
local GUI_ANIM_STYLE = Enum.EasingStyle.Exponential

local function playGuiAnimation(open)
	if guiAnimConnection then
		guiAnimConnection:Disconnect()
		guiAnimConnection = nil
	end
	if guiTween then
		guiTween:Cancel()
	end
	if guiTween2 then
		guiTween2:Cancel()
	end
	-- Old Rise center scale + fade: Exponential Out/In are exact reverses, so close mirrors open
	local info = TweenInfo.new(GUI_ANIM_TIME, GUI_ANIM_STYLE, open and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	guiTween = tweenService:Create(guiscale, info, {
		Scale = open and 1 or 0
	})
	guiTween2 = tweenService:Create(mainframe, info, {
		GroupTransparency = open and 0 or 1
	})
	guiAnimating = true
	guiTween:Play()
	guiTween2:Play()
	guiAnimConnection = guiTween.Completed:Connect(function()
		guiAnimConnection = nil
		guiAnimating = false
		if mainapi.Visible then
			if mainapi.Loaded ~= nil then
				mainapi:UpdateGUI(mainapi.GUIColor.Hue, mainapi.GUIColor.Sat, mainapi.GUIColor.Value, true)
			end
		else
			clickgui.Visible = false
		end
	end)
end

mainapi:Clean(inputService.InputBegan:Connect(function(inputObj)
	if not inputService:GetFocusedTextBox() and inputObj.KeyCode ~= Enum.KeyCode.Unknown then
		table.insert(mainapi.HeldKeybinds, inputObj.KeyCode.Name)
		if mainapi.Binding then return end

		if checkKeybinds(mainapi.HeldKeybinds, mainapi.Keybind, inputObj.KeyCode.Name) then
			if mainapi.ThreadFix then
				setthreadidentity(8)
			end
			mainapi.Visible = not mainapi.Visible
			task.defer(function()
				if mainapi.Loaded == nil then return end
				mainapi:CreateNotification('Toggled', 'Toggled Click GUI '..(mainapi.Visible and 'on' or 'off'), 1)
			end)
			if mainapi.Visible then
				guiscale.Scale = 0
				mainframe.GroupTransparency = 1
				guiAnimating = true
				clickgui.Visible = true
			end
			playGuiAnimation(mainapi.Visible)
		end

		local toggled = false
		for i, v in mainapi.Modules do
			if checkKeybinds(mainapi.HeldKeybinds, v.Bind, inputObj.KeyCode.Name) then
				toggled = true
				if mainapi.ToggleNotifications.Enabled then
					mainapi:CreateNotification('Toggled', 'Toggled '..i..' '..(not v.Enabled and 'on' or 'off'), 1)
				end
				v:Toggle(true)
			end
		end
		if toggled then
			mainapi:UpdateTextGUI()
		end

		for _, v in mainapi.Profiles do
			if checkKeybinds(mainapi.HeldKeybinds, v.Bind, inputObj.KeyCode.Name) and v.Name ~= mainapi.Profile then
				mainapi:Save(v.Name)
				mainapi:Load(true)
				if mainapi.Categories.Profiles and mainapi.Categories.Profiles.Refresh then
					mainapi.Categories.Profiles:Refresh()
				end
				break
			end
		end
	end
end))

mainapi:Clean(inputService.InputEnded:Connect(function(inputObj)
	if not inputService:GetFocusedTextBox() and inputObj.KeyCode ~= Enum.KeyCode.Unknown then
		if mainapi.Binding and inputObj.KeyCode.Name ~= 'LeftShift' then
			mainapi.Binding:SetBind(checkKeybinds(mainapi.HeldKeybinds, mainapi.Binding.Bind, inputObj.KeyCode.Name) and {} or mainapi.HeldKeybinds, true)
			mainapi.Binding = nil
		end
	end

	local ind = table.find(mainapi.HeldKeybinds, inputObj.KeyCode.Name)
	if ind then
		table.remove(mainapi.HeldKeybinds, ind)
	end
end))

return mainapi