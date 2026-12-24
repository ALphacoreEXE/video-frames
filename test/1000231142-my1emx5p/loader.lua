-- ═══════════════════════════════════════════════
-- Video Frames Loader
-- 300 frames @ 22.500 fps — 406x720
-- طرق العرض (تختارها من الشاشة أول ما يشتغل): الطبقات ، التذويب ، البكرة ، المباشر
-- ═══════════════════════════════════════════════
local CFG = {
	roster = "https://raw.githubusercontent.com/ALphacoreEXE/video-frames/main/test/1000231142-my1emx5p/roster.txt",
	audio = "https://raw.githubusercontent.com/ALphacoreEXE/video-frames/main/test/1000231142-my1emx5p/audio.mp3",
	fps = 22.5,
	frames = 300,
	chunk = 50,
	width = 406,
	height = 720,
	mode = 1,
	folder = "test for video",
	id = "1000231142-my1emx5p",
	song = "", -- حط هنا كود الأغنية (رقم ID من روبلكس). إذا فاضي يشتغل صوت الفيديو
}
-- ═══════════════════════════════════════════════
-- أدوات
-- ═══════════════════════════════════════════════
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local genv = (getgenv and getgenv()) or _G
if genv.__VideoFramesStop then
	pcall(genv.__VideoFramesStop)
end

local MODE = tonumber(genv.VIDEO_MODE) or CFG.mode
if MODE < 1 or MODE > 4 then MODE = 1 end
local MODE_NAMES = { "الطبقات", "التذويب", "البكرة", "المباشر" }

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

-- Base64: نجرب دالة الـ executor أول لأنها أسرع، وإذا ما اشتغلت نستخدم حقتنا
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

-- ═══════════════════════════════════════════════
-- المجلدات
-- ═══════════════════════════════════════════════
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

-- ═══════════════════════════════════════════════
-- كود الأغنية: رقم ID من روبلكس. إذا فاضي يشتغل صوت الفيديو نفسه
-- ═══════════════════════════════════════════════
local SONG = genv.VIDEO_SONG
if SONG == nil or tostring(SONG) == "" then
	SONG = CFG.song
end
SONG = string.match(tostring(SONG or ""), "%d+") or ""

-- ═══════════════════════════════════════════════
-- الواجهة
-- ═══════════════════════════════════════════════
local guiParent
pcall(function() guiParent = gethui() end)
if not guiParent then
	pcall(function() guiParent = game:GetService("CoreGui") end)
end
if not guiParent then
	guiParent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "VideoFrames"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.new(0, 0, 0)
bg.BorderSizePixel = 0
bg.Active = true
bg.Parent = gui

local screen = Instance.new("Frame")
screen.AnchorPoint = Vector2.new(0.5, 0.5)
screen.Position = UDim2.fromScale(0.5, 0.5)
screen.Size = UDim2.fromScale(1, 1)
screen.BackgroundTransparency = 1
screen.ClipsDescendants = true
screen.Parent = bg

local ratio = Instance.new("UIAspectRatioConstraint")
ratio.AspectRatio = CFG.width / CFG.height
ratio.Parent = screen

local function makeText(parent, size, zindex)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextSize = size
	t.TextWrapped = true
	t.ZIndex = zindex
	t.Text = ""
	t.Parent = parent
	return t
end

-- رسالة بالنص (تحميل / خطأ)
local status = makeText(gui, 18, 5)
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.fromScale(0.5, 0.5)
status.Size = UDim2.new(0.8, 0, 0, 60)

-- سطر صغير فوق: تقدم تحميل الباقي أثناء العرض
local info = makeText(gui, 12, 5)
info.AnchorPoint = Vector2.new(0.5, 0)
info.Position = UDim2.new(0.5, 0, 0, 8)
info.Size = UDim2.new(0.8, 0, 0, 18)
info.TextTransparency = 0.3

local function makeButton(parent, text, color)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.15
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.AutoButtonColor = true
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

-- أزرار التحكم (تظهر لما يبدأ الفيديو)
local controls = Instance.new("Frame")
controls.AnchorPoint = Vector2.new(0.5, 0)
controls.Position = UDim2.new(0.5, 0, 0.86, 0)
controls.Size = UDim2.fromOffset(390, 40)
controls.BackgroundTransparency = 1
controls.ZIndex = 10
controls.Visible = false
controls.Parent = gui

local pauseButton = makeButton(controls, "إيقاف مؤقت", Color3.fromRGB(60, 60, 60))
pauseButton.Size = UDim2.fromOffset(122, 40)
pauseButton.Position = UDim2.fromOffset(0, 0)
local modeButton = makeButton(controls, "طريقة العرض", Color3.fromRGB(50, 110, 200))
modeButton.Size = UDim2.fromOffset(122, 40)
modeButton.Position = UDim2.fromOffset(134, 0)
local stopButton = makeButton(controls, "إخفاء الفيديو", Color3.fromRGB(200, 50, 50))
stopButton.Size = UDim2.fromOffset(122, 40)
stopButton.Position = UDim2.fromOffset(268, 0)

local running = true
local connection
local sound

local function stop()
	running = false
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
	genv.__VideoFramesStop = nil
end
genv.__VideoFramesStop = stop
stopButton.MouseButton1Click:Connect(stop)

local total = CFG.frames
local assets = table.create(total)
local ready = 0 -- كم فريم جاهز من البداية (بالترتيب)

-- ═══════════════════════════════════════════════
-- طرق العرض
-- ═══════════════════════════════════════════════
local POOL = 6
local labels = {}
for i = 1, POOL do
	local l = Instance.new("ImageLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.ScaleType = Enum.ScaleType.Stretch
	l.ZIndex = 1
	l.Parent = screen
	labels[i] = l
end

local z = 10        -- أعلى ZIndex مستخدم
local shown = 0     -- الفريم الظاهر الآن
local front, back = labels[1], labels[2]
local pending, pendingAt = 0, 0
local fading, fadeStart = false, 0
local slotFrame = table.create(POOL, 0)
local shownSlot = 0
local ahead, aheadAt = 0, 0 -- الفريم المحمّل مسبقاً في الطبقة الخلفية (المباشر)
local FADE = math.clamp(0.6 / CFG.fps, 0.02, 0.12)

local function resetMode()
	for i = 1, POOL do
		labels[i].ImageTransparency = 0
		slotFrame[i] = 0
	end
	pending, fading, shown, shownSlot, ahead = 0, false, 0, 0, 0
	-- الطبقة الظاهرة حالياً تبقى فوق لين تجهز أول صورة
	local top = labels[1]
	for i = 2, POOL do
		if labels[i].ZIndex > top.ZIndex then top = labels[i] end
	end
	front = top
	back = (top == labels[1]) and labels[2] or labels[1]
end

-- 1) الطبقات: الجديدة تتحمل تحت، وبعد ما تجهز ترتفع فوق
local function stepLayers(target)
	if pending ~= 0 then
		if back.IsLoaded then
			z = z + 1
			back.ZIndex = z
			front, back = back, front
			shown = pending
			pending = 0
		elseif os.clock() - pendingAt > 1 then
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

-- 2) التذويب: الجديدة تتحمل تحت، والقديمة تذوب فوقها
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
		elseif os.clock() - pendingAt > 1 then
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

-- 3) البكرة: نحمّل الفريمات الجاية مسبقاً ونرفع الجاهز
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

-- 4) المباشر: طبقتين، الفريم الجاي يتحمّل تحت قبل وقته ويتبدّل في وقته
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

local steps = { stepLayers, stepFade, stepReel, stepDirect }

-- ═══════════════════════════════════════════════
-- شاشة اختيار الطريقة (تظهر أول ما يشتغل السكربت)
-- ═══════════════════════════════════════════════
local MODE_HINTS = {
	"الصورة الجديدة تطلع فوق القديمة",
	"القديمة تذوب بنعومة فوق الجديدة",
	"تحميل مسبق — للفريمات الكثيرة",
	"يبدّل في وقته بالضبط — أخف شي",
}
local chosen = false

local chooser = Instance.new("Frame")
chooser.Size = UDim2.fromScale(1, 1)
chooser.BackgroundColor3 = Color3.new(0, 0, 0)
chooser.BackgroundTransparency = 0.3
chooser.BorderSizePixel = 0
chooser.Active = true
chooser.ZIndex = 20
chooser.Parent = gui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(300, 288)
panel.BackgroundTransparency = 1
panel.Parent = chooser

local chooserTitle = makeText(panel, 20, 1)
chooserTitle.Size = UDim2.new(1, 0, 0, 30)
chooserTitle.Text = "اختر طريقة العرض"

local chooserInfo = makeText(panel, 12, 1)
chooserInfo.Position = UDim2.fromOffset(0, 266)
chooserInfo.Size = UDim2.new(1, 0, 0, 20)
chooserInfo.TextTransparency = 0.3

local modeButtons = {}
local function paintModes()
	for i, b in ipairs(modeButtons) do
		b.BackgroundColor3 = (chosen and i == MODE) and Color3.fromRGB(70, 150, 40) or Color3.fromRGB(45, 45, 45)
	end
end
for i = 1, 4 do
	local b = makeButton(panel, i .. " — " .. MODE_NAMES[i] .. "\n" .. MODE_HINTS[i], Color3.fromRGB(45, 45, 45))
	b.Size = UDim2.new(1, 0, 0, 50)
	b.Position = UDim2.fromOffset(0, 38 + (i - 1) * 56)
	b.TextSize = 13
	b.LineHeight = 1.2
	modeButtons[i] = b
	b.MouseButton1Click:Connect(function()
		if MODE ~= i or not chosen then
			MODE = i
			resetMode()
		end
		chosen = true
		chooser.Visible = false
		paintModes()
	end)
end
paintModes()

modeButton.MouseButton1Click:Connect(function()
	chooser.Visible = not chooser.Visible
end)

-- ═══════════════════════════════════════════════
-- التحميل بالخلفية: صوت ← روستر ← ملفات الفريمات
-- ═══════════════════════════════════════════════
local failed, failMessage = false, nil
local audioDone = false
local soundSynced = false -- صوت الفيديو يمشي مع الصور، الأغنية لا
local soundEnded = false
local okCount = 0

local function allCached(first, last)
	for i = first, last do
		if not isfile(framePath(i)) then
			return false
		end
	end
	return true
end

local function makeSound(id, looped)
	local s = Instance.new("Sound")
	s.Name = "VideoFramesAudio"
	s.SoundId = id
	s.Volume = 1
	s.Looped = looped
	s.Parent = SoundService
	s.Ended:Connect(function()
		soundEnded = true
	end)
	return s
end

task.spawn(function()
	if SONG ~= "" then
		sound = makeSound("rbxassetid://" .. SONG, true)
	elseif CFG.audio ~= "" then
		local audioPath = jobFolder .. "/audio.mp3"
		if not isfile(audioPath) then
			local body = httpGet(CFG.audio)
			if body then
				writefile(audioPath, body)
			end
		end
		if running and isfile(audioPath) then
			local ok, asset = pcall(getcustomasset, audioPath)
			if ok and asset then
				sound = makeSound(asset, false)
				soundSynced = true
			end
		end
	end
	audioDone = true
	if not running then return end

	local roster = httpGet(CFG.roster)
	if not running then return end
	if not roster then
		failed, failMessage = true, "تعذر تحميل ملف الروابط"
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
		if not allCached(first, last) then
			local body = httpGet(url)
			if not running then return end
			if not body then
				failed, failMessage = true, "تعذر تحميل الجزء " .. p
				return
			end
			local i = first
			for line in string.gmatch(body, "[^\r\n]+") do
				if i > last then break end
				if not isfile(framePath(i)) then
					local ok, data = pcall(decode, line)
					if not ok or not data or #data < 8 then
						ok, data = pcall(luaDecode, line)
					end
					if ok and data then
						writefile(framePath(i), data)
					end
				end
				i = i + 1
				if i % 10 == 0 then task.wait() end
			end
		end
		for i = first, last do
			local ok, asset = pcall(getcustomasset, framePath(i))
			if ok and asset then
				assets[i] = asset
				okCount = okCount + 1
			else
				-- فريم ناقص: نعيد اللي قبله عشان ما ينقطع العرض
				assets[i] = assets[i - 1] or ""
			end
		end
		if okCount == 0 then
			failed, failMessage = true, "ولا صورة اشتغلت — تأكد أن الـ executor يدعم getcustomasset"
			return
		end
		ready = last
		task.wait()
	end
	if ready < total then
		failed, failMessage = true, "ملف الروابط ناقص"
	end
end)

-- ═══════════════════════════════════════════════
-- ننتظر: اختيار الطريقة + ربع الفريمات على الأقل
-- ═══════════════════════════════════════════════
local need = math.max(1, math.ceil(total / 4))
while running do
	if failed and ready < need then
		if ready == 0 or okCount == 0 then
			chooser.Visible = false
			warn("[VideoFrames] " .. tostring(failMessage))
			status.Text = tostring(failMessage)
			controls.Visible = true
			pauseButton.Visible = false
			modeButton.Visible = false
			return
		end
		if chosen then break end -- نشغّل اللي نزل
	end
	if chosen and audioDone and ready >= need then break end
	local line = "تحميل الفريمات " .. ready .. " / " .. total .. "  (يبدأ عند " .. need .. ")"
	chooserInfo.Text = line
	status.Text = chosen and line or ""
	task.wait(0.1)
end
if not running then return end

-- ═══════════════════════════════════════════════
-- العرض
-- ═══════════════════════════════════════════════
status.Text = ""
chooserInfo.Text = ""
controls.Visible = true

local playTime = 0
local paused = false
local buffering = false

local function setSound(play)
	if not sound then return end
	pcall(function()
		if play then
			if sound.IsPaused then
				sound:Resume()
			elseif not sound.Playing and not soundEnded then
				sound:Play()
			end
		else
			sound:Pause()
		end
	end)
end

pauseButton.MouseButton1Click:Connect(function()
	paused = not paused
	pauseButton.Text = paused and "تشغيل" or "إيقاف مؤقت"
	setSound(not paused and not buffering)
end)

setSound(true)

connection = RunService.RenderStepped:Connect(function(dt)
	if not running then return end

	-- إذا وقف التحميل نعيد اللي نزل بس
	local limit = failed and ready or total
	if limit < 1 then return end
	local length = limit / CFG.fps

	if ready < total and not failed then
		info.Text = "تحميل الباقي " .. ready .. " / " .. total
	elseif failed then
		info.Text = "توقف التحميل عند " .. ready .. " / " .. total
	else
		info.Text = ""
	end

	if not paused and not buffering then
		playTime = playTime + dt
		if playTime >= length then
			-- إعادة من البداية
			playTime = 0
			if sound and soundSynced then
				soundEnded = false
				pcall(function()
					sound.TimePosition = 0
					sound:Play()
				end)
			end
		elseif sound and soundSynced and sound.IsLoaded and sound.Playing then
			-- نمشي على وقت الصوت إذا فرق عن ساعتنا
			local st = sound.TimePosition
			if st > 0 and st < length and math.abs(st - playTime) > 0.12 then
				playTime = st
			end
		end
	end

	local target = math.clamp(math.floor(playTime * CFG.fps) + 1, 1, limit)

	-- وصلنا لفريمات لسا ما نزلت: نوقف لين ينزل شوي
	if buffering then
		if ready >= math.min(limit, target + math.ceil(CFG.fps)) or failed then
			buffering = false
			status.Text = ""
			setSound(not paused)
		end
	elseif target > ready then
		buffering = true
		status.Text = "جاري التحميل…"
		setSound(false)
	end

	if not buffering and target <= ready then
		steps[MODE](target)
	end
end)
