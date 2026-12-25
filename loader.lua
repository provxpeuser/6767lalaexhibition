local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local delfile = delfile or function(file)
	writefile(file, '')
end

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

local function wipeFolder(path)
	if not isfolder(path) then return end
	for _, file in listfiles(path) do
		-- preserve loader and our patched main.lua (and its backup) across commit syncs
		if file:find('loader') or file:find('main.lua') or file:find('main.backup') then continue end
		if isfile(file) and select(1, readfile(file):find('--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.')) == 1 then
			delfile(file)
		end
	end
end

for _, folder in {'exhibition', 'exhibition/games', 'exhibition/profiles', 'exhibition/assets', 'exhibition/libraries', 'exhibition/guis'} do
	if not isfolder(folder) then
		makefolder(folder)
	end
end

if not shared.VapeDeveloper then
	local _, subbed = pcall(function()
		return game:HttpGet('https://github.com/7GrandDadPGN/VapeCompiled')
	end)

	local assetVer = '1'
	local commit = subbed:find('currentOid')
	commit = commit and subbed:sub(commit + 13, commit + 52) or nil
	commit = commit and #commit == 40 and commit or 'main'

	if commit == 'main' or (isfile('exhibition/profiles/commit.txt') and readfile('exhibition/profiles/commit.txt') or '') ~= commit then
		wipeFolder('exhibition')
		wipeFolder('exhibition/games')
		wipeFolder('exhibition/guis')
		wipeFolder('exhibition/libraries')
	end

	if (isfile('exhibition/profiles/asset.txt') and readfile('exhibition/profiles/asset.txt') or '') ~= assetVer then
		wipeFolder('exhibition/assets')
	end

	writefile('exhibition/profiles/asset.txt', assetVer)
	writefile('exhibition/profiles/commit.txt', commit)
end

-- restore patched main.lua if it was removed or wiped by an older sync
if not isfile('exhibition/main.lua') and isfile('exhibition/profiles/main.backup.lua') then
	local ok, backup = pcall(readfile, 'exhibition/profiles/main.backup.lua')
	if ok and type(backup) == 'string' and #backup > 1000 then
		pcall(writefile, 'exhibition/main.lua', backup)
	end
end

return loadstring(downloadFile('exhibition/main.lua'), 'main')()