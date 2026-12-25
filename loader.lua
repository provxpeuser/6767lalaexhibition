local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local delfile = delfile or function(file)
	writefile(file, '')
end

-- Updates are ONLY performed when pressing the Update button in the launcher.
-- Nothing here downloads, deletes, or overwrites cached files automatically.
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

-- Kept for manual/legacy syncs only; never called automatically.
local function wipeFolder(path)
	if not isfolder(path) then return end
	for _, file in listfiles(path) do
		-- preserve loader, patched main.lua and its backup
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

-- Restore patched main.lua if it was removed or wiped by an older sync.
if not isfile('exhibition/main.lua') and isfile('exhibition/profiles/main.backup.lua') then
	local ok, backup = pcall(readfile, 'exhibition/profiles/main.backup.lua')
	if ok and type(backup) == 'string' and #backup > 1000 then
		pcall(writefile, 'exhibition/main.lua', backup)
	end
end

return loadstring(downloadFile('exhibition/main.lua'), 'main')()
