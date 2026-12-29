-- Runs in Studio Edit mode. Mirrors src/ into the open place. QA = true also adds
-- test helpers under folders named QA; a release sync removes them.
local QA = ...
local Http = game:GetService("HttpService")
local data = Http:JSONDecode(Http:GetAsync("http://localhost/bundle" .. (if QA then "?qa=1" else "")))
local MANAGED = { ReplicatedStorage = { "Shared", "QA" }, ServerScriptService = { "Server", "QA" }, StarterPlayerScripts = { "Client", "QA" } }
local function container(path)
	local node = game:GetService(path[1])
	for i = 2, #path do
		local child = node:FindFirstChild(path[i])
		if not child then
			child = Instance.new("Folder")
			child.Name = path[i]
			child.Parent = node
		end
		node = child
	end
	return node
end
local roots = { game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts }
local wanted, count = {}, 0
for _, file in data.files do
	local parent = container(file.path)
	local item = parent:FindFirstChild(file.name)
	if item and item.ClassName ~= file.class then
		item:Destroy()
		item = nil
	end
	if not item then
		item = Instance.new(file.class)
		item.Name = file.name
	end
	if item.Source ~= file.source then
		item.Source = file.source
		count += 1
	end
	item.Parent = parent
	wanted[item] = true
end
for _, root in roots do
	for _, name in MANAGED[root.Name] do
		local folder = root:FindFirstChild(name)
		if folder then
			for _, d in folder:GetDescendants() do
				if d:IsA("LuaSourceContainer") and not wanted[d] then
					d:Destroy()
				end
			end
			if #folder:GetChildren() == 0 then
				folder:Destroy()
			end
		end
	end
end
local skipped = {}
for service, props in data.settings do
	for name, spec in props do
		local value = spec[2]
		if spec[1] == "Color3" then
			value = Color3.new(value[1], value[2], value[3])
		end
		if not pcall(function() (game:GetService(service) :: any)[name] = value end) then
			table.insert(skipped, service .. "." .. name)
		end
	end
end
return `synced {#data.files} scripts, {count} changed; settings skipped: {table.concat(skipped, ", ")}`
