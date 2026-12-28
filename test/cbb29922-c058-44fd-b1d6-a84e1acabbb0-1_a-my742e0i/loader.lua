local CFG = {
	roster = "https://raw.githubusercontent.com/ALphacoreEXE/video-frames/main/test/cbb29922-c058-44fd-b1d6-a84e1acabbb0-1_a-my742e0i/roster.txt",
	audio = "https://raw.githubusercontent.com/ALphacoreEXE/video-frames/main/test/cbb29922-c058-44fd-b1d6-a84e1acabbb0-1_a-my742e0i/audio.mp3",
	fps = 29.9426,
	frames = 219,
	chunk = 20,
	width = 720,
	height = 1280,
	folder = "test for video",
	id = "cbb29922-c058-44fd-b1d6-a84e1acabbb0-1_a-my742e0i",
	mode = 1,
	song = "",
}
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local genv = (getgenv and getgenv()) or _G
if genv.__stopPlayer then
	pcall(genv.__stopPlayer)
end

local req = (syn and syn.request) or (http and http.request) or http_request or request

local function httpGet(url)
	for attempt = 1, 3 do
		if req then
			local ok, res = pcall(req, { Url = url, Method = "GET" })
			if ok and res and res.Body and (res.Success or res.StatusCode == 200) then
				return res.Body
			end
		end
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and body and #body > 0 then
			return body
		end
		task.wait(0.5 * attempt)
	end
	return nil
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local LUT = {}
for i = 1, #B64 do
	LUT[string.byte(B64, i)] = i - 1
end

local function luaDecode(s)
	s = (string.gsub(s, "[^%w%+/]", ""))
	local n = #s
	local full = math.floor(n / 4)
	local rem = n % 4
	local outLen = full * 3 + ((rem == 2 and 1) or (rem == 3 and 2) or 0)
	local buf = buffer.create(outLen)
	local o = 0
	for i = 1, full * 4, 4 do
		local a, b, c, d = string.byte(s, i, i + 3)
		local v = LUT[a] * 262144 + LUT[b] * 4096 + LUT[c] * 64 + LUT[d]
		buffer.writeu8(buf, o, math.floor(v / 65536))
		buffer.writeu8(buf, o + 1, math.floor(v / 256) % 256)
		buffer.writeu8(buf, o + 2, v % 256)
		o = o + 3
	end
	if rem >= 2 then
		local i = full * 4 + 1
		local a, b, c = string.byte(s, i, i + 2)
		local v = LUT[a] * 262144 + LUT[b] * 4096 + (c and LUT[c] * 64 or 0)
		buffer.writeu8(buf, o, math.floor(v / 65536))
		if rem == 3 then
			buffer.writeu8(buf, o + 1, math.floor(v / 256) % 256)
		end
	end
	return buffer.tostring(buf)
end

local decode = luaDecode
do
	local candidates = {}
	pcall(function() table.insert(candidates, crypt.base64decode) end)
	pcall(function() table.insert(candidates, crypt.base64_decode) end)
	pcall(function() table.insert(candidates, crypt.base64.decode) end)
	pcall(function() table.insert(candidates, base64_decode) end)
	pcall(function() table.insert(candidates, base64decode) end)
	pcall(function() table.insert(candidates, base64.decode) end)
	for _, fn in ipairs(candidates) do
		if type(fn) == "function" then
			local ok, out = pcall(fn, "QUJDRA==")
			if ok and out == "ABCD" then
				decode = fn
				break
			end
		end
	end
end

local root = CFG.folder
local assetFolder = root .. "/Assets"
local jobFolder = assetFolder .. "/" .. CFG.id
for _, path in ipairs({ root, assetFolder, jobFolder }) do
	if not isfolder(path) then
		makefolder(path)
	end
end

local function framePath(i)
	return jobFolder .. "/f" .. string.format("%05d", i) .. ".jpg"
end

local SESSION = tostring(os.time()) .. tostring(math.random(100000, 999999))
local tempFolder = jobFolder .. "/t"
pcall(function()
	if isfolder(tempFolder) then
		delfolder(tempFolder)
	end
end)
pcall(makefolder, tempFolder)

local function readBack(path)
	local ok, data = pcall(readfile, path)
	if ok and type(data) == "string" then
		return data
	end
	return nil
end

local function writeChecked(path, data)
	for _ = 1, 3 do
		pcall(writefile, path, data)
		for _ = 1, 30 do
			local back = readBack(path)
			if back and #back == #data then
				return true
			end
			task.wait(0.03)
		end
	end
	return false
end

local function validImage(data)
	if not data or #data < 16 then
		return false
	end
	local a, b = string.byte(data, 1, 2)
	if a ~= 255 or b ~= 216 then
		return false
	end
	return string.find(string.sub(data, -32), "\255\217", 1, true) ~= nil
end

local function frameReady(i)
	if not isfile(framePath(i)) then
		return false
	end
	return validImage(readBack(framePath(i)))
end

local aliasCount = 0
local function freshAsset(path, ext)
	local data = readBack(path)
	if not data or #data == 0 then
		return nil
	end
	aliasCount = aliasCount + 1
	local alias = tempFolder .. "/" .. SESSION .. "_" .. aliasCount .. ext
	if not writeChecked(alias, data) then
		return nil
	end
	local ok, asset = pcall(getcustomasset, alias)
	if ok and asset then
		return asset
	end
	return nil
end

local SONG = genv.VIDEO_SONG
if SONG == nil or tostring(SONG) == "" then
	SONG = CFG.song
end
SONG = string.match(tostring(SONG or ""), "%d+") or ""

local MODE = tonumber(CFG.mode) or 1
if MODE < 1 or MODE > 4 then MODE = 1 end

local guiParent
pcall(function() guiParent = gethui() end)
if not guiParent then
	pcall(function() guiParent = game:GetService("CoreGui") end)
end
if not guiParent then
	guiParent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "Screen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local bg = Instance.new("TextButton")
bg.Text = ""
bg.AutoButtonColor = false
bg.AnchorPoint = Vector2.new(0.5, 0.5)
bg.Position = UDim2.fromScale(0.5, 0.5)
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.new(0, 0, 0)
bg.BorderSizePixel = 0
bg.ClipsDescendants = true
bg.Parent = gui

local screen = Instance.new("Frame")
screen.AnchorPoint = Vector2.new(0.5, 0.5)
screen.Position = UDim2.fromScale(0.5, 0.5)
screen.Size = UDim2.fromScale(0.9, 0.9)
screen.BackgroundTransparency = 1
screen.BorderSizePixel = 0
screen.ClipsDescendants = true
screen.Parent = bg

local CROP = CFG.crop or { 0, 0, CFG.width, CFG.height }
local cropX, cropY, cropW, cropH = CROP[1], CROP[2], CROP[3], CROP[4]
local zoom = 1

local function viewSize()
	local size = bg.AbsoluteSize
	local cam = workspace.CurrentCamera
	if cam then
		local v = cam.ViewportSize
		if size.X < 1 or size.Y < 1 then
			size = v
		end
	end
	return size
end

local function fit()
	local size = viewSize()
	if size.X < 1 or size.Y < 1 then return end
	local sx, sy = size.X / cropW, size.Y / cropH
	local scale
	if zoom == 3 then
		scale = math.max(sx, sy)
	elseif zoom == 2 then
		scale = math.min(sx, sy)
	else
		scale = math.min(sx, sy) * 0.9
	end
	screen.Size = UDim2.fromOffset(math.floor(cropW * scale + 0.5), math.floor(cropH * scale + 0.5))
end
fit()
bg:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.TextColor3 = Color3.new(1, 1, 1)
status.Font = Enum.Font.GothamBold
status.TextSize = 18
status.TextWrapped = true
status.ZIndex = 5
status.Text = ""
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.fromScale(0.5, 0.5)
status.Size = UDim2.new(0.8, 0, 0, 60)
status.Parent = gui

local loadBox = Instance.new("Frame")
loadBox.AnchorPoint = Vector2.new(0.5, 0)
loadBox.Position = UDim2.new(0.5, 0, 0.5, 34)
loadBox.Size = UDim2.new(0.6, 0, 0, 40)
loadBox.BackgroundTransparency = 1
loadBox.ZIndex = 5
loadBox.Visible = false
loadBox.Parent = gui

local loadLimit = Instance.new("UISizeConstraint")
loadLimit.MaxSize = Vector2.new(380, 40)
loadLimit.Parent = loadBox

local track = Instance.new("Frame")
track.Size = UDim2.new(1, 0, 0, 10)
track.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
track.BorderSizePixel = 0
track.ZIndex = 5
track.Parent = loadBox
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = track

local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.fromRGB(205, 240, 70)
fill.BorderSizePixel = 0
fill.ZIndex = 6
fill.Parent = track
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local count = Instance.new("TextLabel")
count.BackgroundTransparency = 1
count.Position = UDim2.new(0, 0, 0, 16)
count.Size = UDim2.new(1, 0, 0, 20)
count.TextColor3 = Color3.fromRGB(200, 200, 200)
count.Font = Enum.Font.GothamMedium
count.TextSize = 14
count.ZIndex = 5
count.Text = ""
count.Parent = loadBox

local controls = Instance.new("Frame")
controls.AnchorPoint = Vector2.new(0.5, 1)
controls.Position = UDim2.new(0.5, 0, 1, -10)
controls.Size = UDim2.new(0.92, 0, 0, 36)
controls.BackgroundTransparency = 1
controls.ZIndex = 10
controls.Visible = false
controls.Parent = gui

local limitSize = Instance.new("UISizeConstraint")
limitSize.MaxSize = Vector2.new(440, 36)
limitSize.Parent = controls

local row = Instance.new("UIListLayout")
row.FillDirection = Enum.FillDirection.Horizontal
row.HorizontalAlignment = Enum.HorizontalAlignment.Center
row.SortOrder = Enum.SortOrder.LayoutOrder
row.Padding = UDim.new(0, 8)
row.Parent = controls

local function makeButton(text, color, order)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.15
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.AutoButtonColor = true
	b.LayoutOrder = order
	b.Size = UDim2.new(0.25, -6, 1, 0)
	b.ZIndex = 10
	b.Parent = controls
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

local pauseButton = makeButton("إيقاف مؤقت", Color3.fromRGB(60, 60, 60), 1)
local muteButton = makeButton("كتم الصوت", Color3.fromRGB(60, 60, 60), 2)
local zoomButton = makeButton("تكبير", Color3.fromRGB(60, 60, 60), 3)
local stopButton = makeButton("إخفاء", Color3.fromRGB(200, 50, 50), 4)

local running = true
local connection
local sound
local soundId, soundLooped = nil, false
local muted = false

local function stop()
	running = false
	soundId = nil
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if sound then
		pcall(function() sound:Stop() end)
		pcall(function() sound:Destroy() end)
		sound = nil
	end
	pcall(function() gui:Destroy() end)
	genv.__stopPlayer = nil
end
genv.__stopPlayer = stop
stopButton.MouseButton1Click:Connect(stop)

zoomButton.MouseButton1Click:Connect(function()
	zoom = zoom % 3 + 1
	zoomButton.Text = (zoom == 3) and "تصغير" or "تكبير"
	fit()
end)

muteButton.MouseButton1Click:Connect(function()
	muted = not muted
	muteButton.Text = muted and "تشغيل الصوت" or "كتم الصوت"
	if sound then
		pcall(function() sound.Volume = muted and 0 or 1 end)
	end
end)

local total = CFG.frames
local assets = table.create(total)
local ready = 0

local POOL = (MODE == 3) and 4 or 2
local labels = {}
for i = 1, POOL do
	local l = Instance.new("ImageLabel")
	l.Size = UDim2.fromScale(CFG.width / cropW, CFG.height / cropH)
	l.Position = UDim2.fromScale(-cropX / cropW, -cropY / cropH)
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.ScaleType = Enum.ScaleType.Stretch
	l.ZIndex = 1
	l.Parent = screen
	labels[i] = l
end

local z = 10
local shown = 0
local front, back = labels[1], labels[2]
local pending, pendingAt = 0, 0
local fading, fadeStart = false, 0
local slotFrame = table.create(POOL, 0)
local shownSlot = 0
local ahead, aheadAt = 0, 0
local FADE = math.clamp(0.6 / CFG.fps, 0.02, 0.12)

local repairing = {}
local function repair(f)
	if f < 1 or repairing[f] then return end
	repairing[f] = true
	task.spawn(function()
		local again = freshAsset(framePath(f), ".jpg")
		if again and running then
			assets[f] = again
		end
	end)
end

local function stepLayers(target)
	if pending ~= 0 then
		if back.IsLoaded then
			z = z + 1
			back.ZIndex = z
			front, back = back, front
			shown = pending
			pending = 0
		elseif os.clock() - pendingAt > 0.8 then
			repair(pending)
			pending = 0
		else
			return
		end
	end
	if target ~= shown then
		back.Image = assets[target]
		pending = target
		pendingAt = os.clock()
	end
end

local function stepFade(target)
	if fading then
		local a = (os.clock() - fadeStart) / FADE
		if a >= 1 then
			z = z + 1
			back.ZIndex = z
			front.ImageTransparency = 0
			front, back = back, front
			shown = pending
			pending = 0
			fading = false
		else
			front.ImageTransparency = a
			return
		end
	elseif pending ~= 0 then
		if back.IsLoaded then
			fading = true
			fadeStart = os.clock()
			return
		elseif os.clock() - pendingAt > 0.8 then
			repair(pending)
			pending = 0
		else
			return
		end
	end
	if target ~= shown then
		back.ImageTransparency = 0
		back.Image = assets[target]
		pending = target
		pendingAt = os.clock()
	end
end

local function stepReel(target)
	for f = target, math.min(target + POOL - 2, ready) do
		local s = ((f - 1) % POOL) + 1
		if slotFrame[s] ~= f and (s ~= shownSlot or f == target) then
			labels[s].Image = assets[f]
			slotFrame[s] = f
		end
	end
	if target ~= shown then
		local s = ((target - 1) % POOL) + 1
		if slotFrame[s] == target and labels[s].IsLoaded then
			z = z + 1
			labels[s].ZIndex = z
			shown = target
			shownSlot = s
		end
	end
end

local function stepDirect(target)
	if target ~= shown then
		if ahead ~= target then
			back.Image = assets[target]
			ahead = target
			aheadAt = os.clock()
		end
		if back.IsLoaded or os.clock() - aheadAt > 0.25 then
			z = z + 1
			back.ZIndex = z
			front, back = back, front
			shown = target
			ahead = 0
		end
	end
	if shown == target and ahead == 0 and target < ready then
		back.Image = assets[target + 1]
		ahead = target + 1
		aheadAt = os.clock()
	end
end

local step = ({ stepLayers, stepFade, stepReel, stepDirect })[MODE]

local failed, failMessage = false, nil
local audioDone = false
local soundSynced = false
local okCount = 0

local function makeSound(id, looped)
	local s = Instance.new("Sound")
	s.Name = "Audio"
	s.SoundId = id
	s.Volume = muted and 0 or 1
	s.Looped = looped
	s.Parent = SoundService
	soundId, soundLooped = id, looped
	return s
end

local function loadSound(asset, looped, synced)
	sound = makeSound(asset, looped)
	soundSynced = synced
end

task.spawn(function()
	if SONG ~= "" then
		loadSound("rbxassetid://" .. SONG, true, false)
	elseif CFG.audio ~= "" then
		local audioPath = jobFolder .. "/audio.mp3"
		local have = readBack(audioPath)
		if not have or #have < 64 then
			local body = httpGet(CFG.audio)
			if body and running then
				writeChecked(audioPath, body)
			end
		end
		if running and isfile(audioPath) then
			local ok, asset = pcall(getcustomasset, audioPath)
			if ok and asset then
				loadSound(asset, false, true)
				local t0 = os.clock()
				while running and sound and not sound.IsLoaded and os.clock() - t0 < 4 do
					task.wait(0.1)
				end
				if running and sound and not sound.IsLoaded then
					local again = freshAsset(audioPath, ".mp3")
					if again then
						pcall(function() sound:Destroy() end)
						loadSound(again, false, true)
					end
				end
			end
		end
	end
	audioDone = true
end)

local loaded = 0

local function attach(i)
	local ok, asset = pcall(getcustomasset, framePath(i))
	if ok and asset then
		assets[i] = asset
		okCount = okCount + 1
	else
		local again = freshAsset(framePath(i), ".jpg")
		if again then
			assets[i] = again
			okCount = okCount + 1
		else
			assets[i] = assets[i - 1] or ""
		end
	end
	ready = i
end

task.spawn(function()
	local roster = httpGet(CFG.roster)
	if not running then return end
	if not roster then
		failed, failMessage = true, "تعذر الاتصال، حاول مرة ثانية"
		return
	end

	local parts = {}
	for line in string.gmatch(roster, "[^\r\n]+") do
		if string.sub(line, 1, 4) == "http" then
			table.insert(parts, line)
		end
	end

	for p, url in ipairs(parts) do
		if not running then return end
		local first = (p - 1) * CFG.chunk + 1
		local last = math.min(p * CFG.chunk, total)
		if first > total then break end
		local anyMissing = false
		for i = first, last do
			if frameReady(i) then
				loaded = loaded + 1
				attach(i)
			else
				anyMissing = true
				break
			end
			if i % 10 == 0 then task.wait() end
		end
		if anyMissing then
			local body = httpGet(url)
			if not running then return end
			if not body then
				failed, failMessage = true, "تعذر الاتصال، حاول مرة ثانية"
				return
			end
			local i = first
			for line in string.gmatch(body, "[^\r\n]+") do
				if i > last then break end
				if i > ready then
					local ok, data = pcall(decode, line)
					if not ok or not validImage(data) then
						ok, data = pcall(luaDecode, line)
					end
					if ok and data and #data > 0 then
						writeChecked(framePath(i), data)
					end
					loaded = loaded + 1
					attach(i)
					if i % 5 == 0 then task.wait() end
				end
				i = i + 1
			end
			while ready < last do
				loaded = loaded + 1
				attach(ready + 1)
			end
		end
		if okCount == 0 then
			failed, failMessage = true, "تعذر عرض الصور على هذا الجهاز"
			return
		end
		task.wait()
	end
	if ready < total then
		failed, failMessage = true, "تعذر الاتصال، حاول مرة ثانية"
	end
end)

local WAIT_TEXT = "انتظر قليلاً"
local need = math.min(total, 75)
local barOn = true

local function updateBar()
	loadBox.Visible = barOn and status.Text == WAIT_TEXT
	local n = math.min(loaded, total)
	fill.Size = UDim2.fromScale(math.clamp(n / math.max(total, 1), 0, 1), 1)
	count.Text = n .. " / " .. total
end

task.spawn(function()
	while running do
		updateBar()
		task.wait(0.1)
	end
end)

status.Text = WAIT_TEXT
local readyAt = nil
while running do
	if failed and ready < need then
		if ready == 0 or okCount == 0 then
			barOn = false
			status.Text = tostring(failMessage)
			controls.Visible = true
			pauseButton.Visible = false
			muteButton.Visible = false
			zoomButton.Visible = false
			return
		end
		break
	end
	if ready >= need then
		readyAt = readyAt or os.clock()
		if audioDone or os.clock() - readyAt > 10 then break end
	end
	task.wait(0.1)
end
if not running then return end

controls.Visible = true

local playTime = 0
local paused = false
local buffering = false
local started = false
local startWait = os.clock()
local lastFix = 0

bg.MouseButton1Click:Connect(function()
	if started then
		controls.Visible = not controls.Visible
	end
end)

local function syncSound()
	if not soundId then return end
	local want = started and not paused and not buffering
	if not sound or sound.Parent == nil then
		if not want then return end
		sound = makeSound(soundId, soundLooped)
	end
	if not want then
		if sound.Playing then
			pcall(function() sound:Pause() end)
		end
		return
	end
	if sound.Playing then return end
	local now = os.clock()
	if now - lastFix < 0.4 then return end
	lastFix = now
	pcall(function()
		if soundSynced then
			local len = sound.TimeLength
			if len > 0 and playTime >= len - 0.2 then
				return
			end
			sound.TimePosition = playTime
		end
		if sound.IsPaused then
			sound:Resume()
		else
			sound:Play()
		end
		if soundSynced then
			sound.TimePosition = playTime
		end
	end)
end

pauseButton.MouseButton1Click:Connect(function()
	paused = not paused
	pauseButton.Text = paused and "تشغيل" or "إيقاف مؤقت"
end)

connection = RunService.RenderStepped:Connect(function(dt)
	if not running then return end

	local limit = failed and ready or total
	if limit < 1 then return end
	local length = limit / CFG.fps

	if not started then
		step(1)
		local waited = os.clock() - startWait
		local soundReady = (not soundId) or (sound ~= nil and sound.IsLoaded)
		if (shown >= 1 and soundReady) or waited > 8 or (shown >= 1 and waited > 5) then
			started = true
			status.Text = ""
		else
			return
		end
	end

	if dt > 0.5 then dt = 0.5 end

	if not paused and not buffering then
		playTime = playTime + dt
		if playTime >= length then
			playTime = 0
			if sound and soundSynced then
				pcall(function()
					sound.TimePosition = 0
					sound:Play()
				end)
			end
		elseif sound and soundSynced and sound.IsLoaded and sound.Playing then
			local st = sound.TimePosition
			if st > 0 and st < length and math.abs(st - playTime) > 0.12 then
				playTime = st
			end
		end
	end

	local target = math.clamp(math.floor(playTime * CFG.fps) + 1, 1, limit)

	if buffering then
		if ready >= math.min(limit, target + math.ceil(CFG.fps)) or failed then
			buffering = false
			status.Text = ""
		end
	elseif target > ready then
		buffering = true
		status.Text = WAIT_TEXT
	end

	if not buffering and target <= ready then
		step(target)
	end

	syncSound()
end)
