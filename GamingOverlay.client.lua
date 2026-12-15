--[[
	GAMING OVERLAY - ULTIMATE PERFORMANCE UI
	Loại: LocalScript
	Vị trí đặt: StarterPlayer > StarterPlayerScripts

	- Chỉ dùng API Roblox chính thức, không Executor, không khai thác.
	- Nền trong suốt, không Blur, không ParticleEmitter, không Tween liên tục.
	- CPU / Nhiệt độ: Roblox KHÔNG cung cấp API -> hiển thị "N/A" (không tạo số giả).
	- Script Manager chỉ HIỂN THỊ thông tin bạn đăng ký, không chạy/tải script nào.
	  Đăng ký từ LocalScript khác:
	      _G.GamingOverlay.SetScript("Tên", "Running")  -- hoặc "Idle" / "Stopped"
	      _G.GamingOverlay.SetScript("Tên", nil)         -- xoá
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Dọn bản cũ nếu chạy lại
if _G.GamingOverlay and _G.GamingOverlay.Destroy then
	pcall(_G.GamingOverlay.Destroy)
end
local oldGui = playerGui:FindFirstChild("GamingOverlay")
if oldGui then oldGui:Destroy() end

--------------------------------------------------------------------------------
-- MODULE: Theme
--------------------------------------------------------------------------------
local T = {
	RED = Color3.fromRGB(255, 32, 56),
	DIM = Color3.fromRGB(110, 16, 28),
	BLACK = Color3.fromRGB(10, 10, 12),
	ROW = Color3.fromRGB(24, 24, 28),
	WHITE = Color3.new(1, 1, 1),
	GRAY = Color3.fromRGB(170, 170, 178),
	OFF = Color3.fromRGB(70, 70, 76),
	GREEN = Color3.fromRGB(60, 255, 100),
	YELLOW = Color3.fromRGB(255, 190, 40),
	ALPHA = 0.22, -- độ trong suốt nền panel
}

--------------------------------------------------------------------------------
-- MODULE: Util
--------------------------------------------------------------------------------
local conns = {}
local function track(c)
	conns[#conns + 1] = c
	return c
end

local function safe(fn, ...)
	local ok, res = pcall(fn, ...)
	if ok then return res end
	return nil
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function label(parent, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextSize = props.TextSize or 13
	props.TextColor3 = props.TextColor3 or T.WHITE
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props, parent)
end

local function hex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function esc(s)
	return (tostring(s):gsub("[<>&]", { ["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;" }))
end

local function fmtRate(kb)
	if type(kb) ~= "number" then return "--" end
	if kb >= 1024 then return string.format("%.1f MB/s", kb / 1024) end
	return string.format("%.0f KB/s", kb)
end

--------------------------------------------------------------------------------
-- MODULE: Metrics (chỉ đọc dữ liệu thật từ API Roblox)
--------------------------------------------------------------------------------
local Metrics = {}

function Metrics.ping()
	local v = safe(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if type(v) == "number" and v > 0 then return v end
	local p = safe(function() return player:GetNetworkPing() end)
	if type(p) == "number" then return p * 1000 end
	return nil
end

function Metrics.netRates()
	local down = safe(function() return Stats.DataReceiveKbps end)
	local up = safe(function() return Stats.DataSendKbps end)
	return down, up
end

function Metrics.memoryMb()
	return safe(function() return Stats:GetTotalMemoryUsageMb() end)
end

function Metrics.connection(ping)
	if not ping then return "Không rõ", T.GRAY end
	if ping < 80 then return "Tốt", T.GREEN end
	if ping < 150 then return "Trung bình", T.YELLOW end
	return "Yếu", T.RED
end

--------------------------------------------------------------------------------
-- MODULE: ScriptRegistry (chỉ lưu thông tin hiển thị)
--------------------------------------------------------------------------------
local ScriptRegistry = { list = {
	{ name = "Maru", status = "Running" },
	{ name = "Banana Cat", status = "Idle" },
} }

function ScriptRegistry.set(name, status)
	for i, s in ipairs(ScriptRegistry.list) do
		if s.name == name then
			if status == nil then table.remove(ScriptRegistry.list, i) else s.status = status end
			return
		end
	end
	if status ~= nil then table.insert(ScriptRegistry.list, { name = name, status = status }) end
end

function ScriptRegistry.color(status)
	if status == "Running" then return T.GREEN end
	if status == "Idle" then return T.YELLOW end
	return T.GRAY
end

function ScriptRegistry.primary()
	for _, s in ipairs(ScriptRegistry.list) do
		if s.status == "Running" then return s end
	end
	return ScriptRegistry.list[1]
end

--------------------------------------------------------------------------------
-- MODULE: Graphics (FPS Boost / Low Graphics - chỉ API được hỗ trợ, có khôi phục)
--------------------------------------------------------------------------------
local Graphics = {}
do
	local saved = { quality = nil, shadows = nil, post = {}, particles = {}, terrain = nil }
	local particleConn, particleToken = nil, 0
	local PARTICLE = { ParticleEmitter = true, Smoke = true, Fire = true, Sparkles = true }

	local function setQuality(level)
		pcall(function()
			local r = settings().Rendering
			if level then
				if saved.quality == nil then saved.quality = r.QualityLevel end
				r.QualityLevel = level
			elseif saved.quality ~= nil then
				r.QualityLevel = saved.quality
				saved.quality = nil
			end
		end)
	end

	local function setShadows(off)
		pcall(function()
			if off then
				if saved.shadows == nil then saved.shadows = { v = Lighting.GlobalShadows } end
				Lighting.GlobalShadows = false
			elseif saved.shadows then
				Lighting.GlobalShadows = saved.shadows.v
				saved.shadows = nil
			end
		end)
	end

	local function setPost(off)
		pcall(function()
			if off then
				local function scan(c)
					for _, ch in ipairs(c:GetChildren()) do
						if ch:IsA("PostEffect") and ch.Enabled then
							saved.post[#saved.post + 1] = ch
							ch.Enabled = false
						end
					end
				end
				scan(Lighting)
				if workspace.CurrentCamera then scan(workspace.CurrentCamera) end
			else
				for _, e in ipairs(saved.post) do
					if e.Parent then e.Enabled = true end
				end
				saved.post = {}
			end
		end)
	end

	local function disableParticle(inst)
		if PARTICLE[inst.ClassName] and inst.Enabled then
			saved.particles[inst] = true
			inst.Enabled = false
		end
	end

	local function setParticles(off)
		if off then
			if particleConn then return end
			particleToken += 1
			local token = particleToken
			particleConn = workspace.DescendantAdded:Connect(function(i) pcall(disableParticle, i) end)
			task.spawn(function()
				local n = 0
				for _, d in ipairs(workspace:GetDescendants()) do
					if token ~= particleToken then return end
					pcall(disableParticle, d)
					n += 1
					if n % 400 == 0 then task.wait() end
				end
			end)
		else
			particleToken += 1
			if particleConn then particleConn:Disconnect() particleConn = nil end
			for inst in pairs(saved.particles) do
				if inst.Parent then pcall(function() inst.Enabled = true end) end
			end
			saved.particles = {}
		end
	end

	local function setTerrain(off)
		pcall(function()
			local t = workspace.Terrain
			if off then
				if saved.terrain == nil then saved.terrain = { v = t.Decoration } end
				t.Decoration = false
			elseif saved.terrain then
				t.Decoration = saved.terrain.v
				saved.terrain = nil
			end
		end)
	end

	function Graphics.apply(boost, low)
		local level = nil
		if low then level = Enum.QualityLevel.Level01 elseif boost then level = Enum.QualityLevel.Level05 end
		setQuality(level)
		setShadows(boost or low)
		setPost(boost or low)
		setParticles(low)
		setTerrain(low)
	end

	function Graphics.restore() Graphics.apply(false, false) end
end

--------------------------------------------------------------------------------
-- UI: ScreenGui gốc (không có nền phủ toàn màn hình)
--------------------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "GamingOverlay",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 50,
}, nil)
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end) -- tránh tai thỏ iPhone
gui.Parent = playerGui

local panels, nextZ = {}, 1

local function makePanel(name, w, h, pos)
	local f = new("Frame", {
		Name = name, Size = UDim2.fromOffset(w, h), Position = pos,
		BackgroundColor3 = T.BLACK, BackgroundTransparency = T.ALPHA,
		BorderSizePixel = 0, Active = true, Visible = false,
	}, gui)
	new("UIStroke", { Color = T.RED, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local sc = new("UIScale", {}, f)
	local function fit()
		local vp = gui.AbsoluteSize
		sc.Scale = math.clamp(math.min(vp.X / (w + 40), vp.Y / (h + 30)), 0.5, 1.15)
	end
	fit()
	track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	panels[f] = { w = w, h = h, sc = sc, default = pos }
	return f
end

local function place(f) -- giữ panel nằm hoàn toàn trong màn hình
	local info, vp = panels[f], gui.AbsoluteSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	local px, py = info.w * info.sc.Scale / vp.X, info.h * info.sc.Scale / vp.Y
	f.Position = UDim2.fromScale(
		math.clamp(f.Position.X.Scale, 0, math.max(0, 1 - px)),
		math.clamp(f.Position.Y.Scale, 0, math.max(0, 1 - py))
	)
end

local function show(f)
	f.ZIndex = nextZ
	nextZ += 1
	place(f)
	f.Visible = true
end

-- Kéo thả (chỉ nghe InputChanged khi đang kéo) + nhận diện chạm/nhấn
local DRAG_THRESHOLD = 6
local function makeDraggable(handle, target, onTap)
	track(handle.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		local startPos, startUDim, moved = input.Position, target.Position, false
		local moveConn, endConn
		local function stop()
			if moveConn then moveConn:Disconnect() moveConn = nil end
			if endConn then endConn:Disconnect() endConn = nil end
			if not moved and onTap then onTap() end
		end
		moveConn = UserInputService.InputChanged:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
			local d = i.Position - startPos
			if d.Magnitude > DRAG_THRESHOLD then moved = true end
			if moved then
				local vp, info = gui.AbsoluteSize, panels[target]
				local px, py = info.w * info.sc.Scale / vp.X, info.h * info.sc.Scale / vp.Y
				target.Position = UDim2.fromScale(
					math.clamp(startUDim.X.Scale + d.X / vp.X, 0, math.max(0, 1 - px)),
					math.clamp(startUDim.Y.Scale + d.Y / vp.Y, 0, math.max(0, 1 - py))
				)
			end
		end)
		endConn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then stop() end
		end)
	end))
end

local function makeHeader(panel, title, subtitle, onClose)
	local hh = subtitle and 46 or 36
	local h = new("Frame", { Size = UDim2.new(1, 0, 0, hh), BackgroundTransparency = 1, Active = true }, panel)
	local tl = label(h, {
		Text = title, Position = UDim2.fromOffset(12, subtitle and 5 or 0),
		Size = UDim2.new(1, -56, 0, subtitle and 22 or 36), TextSize = 16, Font = Enum.Font.GothamBlack,
	})
	if subtitle then
		label(h, {
			Text = subtitle, Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -56, 0, 14),
			TextSize = 10, Font = Enum.Font.Gotham, TextColor3 = T.GRAY,
		})
	end
	new("Frame", { Size = UDim2.new(1, -16, 0, 1), Position = UDim2.new(0, 8, 1, -1), BackgroundColor3 = T.RED, BorderSizePixel = 0 }, h)
	local x = new("TextButton", {
		Text = "✕", Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -40, 0, (hh - 36) / 2),
		BackgroundTransparency = 1, TextColor3 = T.RED, TextSize = 18, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	}, h)
	track(x.Activated:Connect(onClose))
	makeDraggable(h, panel)
	return h, tl
end

local function makeSwitch(parent)
	local trk = new("Frame", {
		Size = UDim2.fromOffset(40, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = T.OFF, BorderSizePixel = 0,
	}, parent)
	local knob = new("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = T.WHITE, BorderSizePixel = 0 }, trk)
	return function(on)
		trk.BackgroundColor3 = on and T.RED or T.OFF
		knob.Position = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
	end
end

local function makeRow(parent, y, icon, title, sub, kind)
	local r = new("TextButton", {
		Text = "", AutoButtonColor = false, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, y),
		BackgroundColor3 = T.ROW, BackgroundTransparency = 0.15,
		BorderColor3 = T.DIM, BorderSizePixel = 1, BorderMode = Enum.BorderMode.Inset,
	}, parent)
	label(r, { Text = icon, Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(30, 40), TextSize = 20, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Center })
	label(r, { Text = title, Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -100, 0, 18), TextSize = 13 })
	local s = label(r, { Text = sub, Position = UDim2.fromOffset(42, 21), Size = UDim2.new(1, -100, 0, 14), TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = T.GRAY })
	local setOn
	if kind == "toggle" then
		setOn = makeSwitch(r)
	else
		label(r, { Text = "›", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(20, 30), TextSize = 24, TextColor3 = T.RED, TextXAlignment = Enum.TextXAlignment.Center })
	end
	return r, setOn, s
end

--------------------------------------------------------------------------------
-- Trạng thái
--------------------------------------------------------------------------------
local flags = { boost = false, fixlag = false, low = false }
local lastFps = 0
local detailMode = "network"

--------------------------------------------------------------------------------
-- THANH CÔNG CỤ
--------------------------------------------------------------------------------
local TB_EXPANDED, TB_COLLAPSED = 204, 84
local toolbar = makePanel("Toolbar", 44, TB_EXPANDED, UDim2.fromScale(0.005, 0.05))
new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, toolbar)
new("UIPadding", { PaddingTop = UDim.new(0, 4) }, toolbar)

local tbCount = 0
local function tbButton(icon, tap)
	tbCount += 1
	local b = new("TextButton", {
		Text = icon, AutoButtonColor = false, Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1,
		TextSize = 20, Font = Enum.Font.GothamBold, TextColor3 = T.WHITE, LayoutOrder = tbCount,
	}, toolbar)
	makeDraggable(b, toolbar, tap)
	return b
end

--------------------------------------------------------------------------------
-- MENU GAMING OVERLAY
--------------------------------------------------------------------------------
local menu = makePanel("Menu", 270, 362, UDim2.fromScale(0.09, 0.03))
makeHeader(menu, "GAMING OVERLAY", "ROBLOX OPTIMIZATION", function() menu.Visible = false end)

local setBoost, setFix, setLow
local subLabels = {}
local rowBoost, rowFix, rowLow, rowNet, rowScr, rowDev
local y0, step = 52, 46

rowBoost, setBoost, subLabels[1] = makeRow(menu, y0, "🚀", "FPS BOOST", "Tăng FPS", "toggle")
rowFix, setFix, subLabels[2] = makeRow(menu, y0 + step, "⚡", "FIX LAG", "Giảm Lag", "toggle")
rowLow, setLow, subLabels[3] = makeRow(menu, y0 + step * 2, "🖥", "LOW GRAPHICS", "Giảm Đồ Họa", "toggle")
rowNet, _, subLabels[4] = makeRow(menu, y0 + step * 3, "📶", "NETWORK MONITOR", "Theo Dõi Mạng", "arrow")
rowScr, _, subLabels[5] = makeRow(menu, y0 + step * 4, "📄", "SCRIPT MANAGER", "Quản Lý Script", "arrow")
rowDev, _, subLabels[6] = makeRow(menu, y0 + step * 5, "💻", "DEVICE MONITOR", "Theo Dõi Thiết Bị", "arrow")

local footer = new("Frame", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -32), BackgroundTransparency = 1 }, menu)
new("Frame", { Size = UDim2.new(1, -16, 0, 1), Position = UDim2.fromOffset(8, 0), BackgroundColor3 = T.RED, BorderSizePixel = 0 }, footer)
label(footer, { Text = "GAME MODE", Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(100, 24), TextSize = 13, Font = Enum.Font.GothamBlack, TextColor3 = T.RED })
local modeLabel = label(footer, { Text = "STANDARD", Position = UDim2.fromOffset(110, 4), Size = UDim2.new(1, -120, 0, 24), TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = T.GRAY })

--------------------------------------------------------------------------------
-- BẢNG SYSTEM INFORMATION
--------------------------------------------------------------------------------
local sys = makePanel("SystemInfo", 428, 266, UDim2.fromScale(0.3, 0.18))
makeHeader(sys, "SYSTEM INFORMATION", nil, function() sys.Visible = false end)

local cells = {}
local function makeCell(key, col, row, title)
	local f = new("Frame", {
		Size = UDim2.fromOffset(132, 76), Position = UDim2.fromOffset(8 + col * 140, 46 + row * 84),
		BackgroundColor3 = T.ROW, BackgroundTransparency = 0.15,
		BorderColor3 = T.DIM, BorderSizePixel = 1, BorderMode = Enum.BorderMode.Inset,
	}, sys)
	label(f, { Text = title, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 16), TextSize = 11, TextColor3 = T.GRAY })
	local v = label(f, { Text = "--", Position = UDim2.fromOffset(8, 22), Size = UDim2.new(1, -16, 0, 28), TextSize = 22, Font = Enum.Font.GothamBlack })
	local s = label(f, { Text = "", Position = UDim2.fromOffset(8, 52), Size = UDim2.new(1, -16, 0, 16), TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = T.GRAY })
	cells[key] = { value = v, sub = s }
end
makeCell("fps", 0, 0, "FPS")
makeCell("net", 1, 0, "NETWORK")
makeCell("scr", 2, 0, "SCRIPT STATUS")
makeCell("cpu", 0, 1, "CPU USAGE")
makeCell("tmp", 1, 1, "TEMPERATURE")
makeCell("mem", 2, 1, "MEMORY")

local perf = new("Frame", {
	Size = UDim2.fromOffset(412, 44), Position = UDim2.fromOffset(8, 214),
	BackgroundColor3 = T.ROW, BackgroundTransparency = 0.15,
	BorderColor3 = T.DIM, BorderSizePixel = 1, BorderMode = Enum.BorderMode.Inset,
}, sys)
label(perf, { Text = "PERFORMANCE", Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(120, 14), TextSize = 11, TextColor3 = T.GRAY })
local perfText = label(perf, { Text = "--", Position = UDim2.fromOffset(10, 18), Size = UDim2.fromOffset(120, 22), TextSize = 18, Font = Enum.Font.GothamBlack })
local barTrack = new("Frame", { Size = UDim2.fromOffset(240, 10), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 150, 0.5, 0), BackgroundColor3 = T.OFF, BorderSizePixel = 0 }, perf)
local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.GREEN, BorderSizePixel = 0 }, barTrack)

--------------------------------------------------------------------------------
-- PANEL CHI TIẾT (Network / Script / Device dùng chung 1 panel cho nhẹ)
--------------------------------------------------------------------------------
local detail = makePanel("Detail", 270, 190, UDim2.fromScale(0.45, 0.1))
local _, detailTitle = makeHeader(detail, "DETAIL", nil, function() detail.Visible = false end)
local detailBody = label(detail, {
	Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 1, -52), TextSize = 13, Font = Enum.Font.Gotham,
	TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.2,
})

local function buildDetail()
	local lines = {}
	if detailMode == "network" then
		detailTitle.Text = "NETWORK MONITOR"
		local ping = Metrics.ping()
		local st, col = Metrics.connection(ping)
		local down, up = Metrics.netRates()
		lines = {
			"Ping: <b>" .. (ping and (math.floor(ping + 0.5) .. " ms") or "N/A") .. "</b>",
			"Kết nối: <font color=\"" .. hex(col) .. "\"><b>" .. st .. "</b></font>",
			"Tải xuống: " .. fmtRate(down),
			"Tải lên: " .. fmtRate(up),
		}
	elseif detailMode == "scripts" then
		detailTitle.Text = "SCRIPT MANAGER"
		if #ScriptRegistry.list == 0 then
			lines[1] = "Chưa có script nào được đăng ký."
		end
		for _, s in ipairs(ScriptRegistry.list) do
			lines[#lines + 1] = "<font color=\"" .. hex(ScriptRegistry.color(s.status)) .. "\">●</font> <b>" .. esc(s.name) .. "</b> - " .. esc(s.status)
		end
		lines[#lines + 1] = "<font color=\"" .. hex(T.GRAY) .. "\">Chỉ hiển thị thông tin bạn đăng ký qua _G.GamingOverlay.SetScript().</font>"
	else
		detailTitle.Text = "DEVICE MONITOR"
		local platform = safe(function() return UserInputService:GetPlatform().Name end) or "N/A"
		local input = {}
		if UserInputService.TouchEnabled then input[#input + 1] = "Cảm ứng" end
		if UserInputService.KeyboardEnabled then input[#input + 1] = "Bàn phím" end
		if UserInputService.GamepadEnabled then input[#input + 1] = "Tay cầm" end
		local q = safe(function() return settings().Rendering.QualityLevel.Name end) or "N/A"
		local mem = Metrics.memoryMb()
		local vp = gui.AbsoluteSize
		lines = {
			"Nền tảng: <b>" .. platform .. "</b>",
			"Nhập liệu: " .. (#input > 0 and table.concat(input, ", ") or "N/A"),
			"Màn hình: " .. math.floor(vp.X) .. "x" .. math.floor(vp.Y),
			"Chất lượng đồ họa: " .. q,
			"RAM (Roblox): " .. (mem and (math.floor(mem) .. " MB") or "N/A"),
			"CPU / Nhiệt độ: <font color=\"" .. hex(T.GRAY) .. "\">Roblox không hỗ trợ</font>",
		}
	end
	return table.concat(lines, "\n")
end

--------------------------------------------------------------------------------
-- CẬP NHẬT (giới hạn tần suất, chỉ khi panel đang hiện)
--------------------------------------------------------------------------------
local function refresh()
	if sys.Visible then
		local fps = lastFps
		local fc = (fps >= 50 and T.GREEN) or (fps >= 30 and T.YELLOW) or T.RED
		cells.fps.value.Text = tostring(math.floor(fps + 0.5))
		cells.fps.value.TextColor3 = fc
		cells.fps.sub.Text = "khung hình/giây"

		local ping = Metrics.ping()
		local st, col = Metrics.connection(ping)
		local down, up = Metrics.netRates()
		cells.net.value.Text = ping and (math.floor(ping + 0.5) .. " ms") or "N/A"
		cells.net.value.TextColor3 = col
		cells.net.sub.Text = "↓" .. fmtRate(down) .. " ↑" .. fmtRate(up)

		local s = ScriptRegistry.primary()
		cells.scr.value.Text = s and s.name or "N/A"
		cells.scr.value.TextSize = 18
		cells.scr.sub.Text = s and ("● " .. s.status) or "Không có"
		cells.scr.sub.TextColor3 = s and ScriptRegistry.color(s.status) or T.GRAY

		cells.cpu.value.Text = "N/A"
		cells.cpu.value.TextColor3 = T.GRAY
		cells.cpu.sub.Text = "Roblox không cung cấp"
		cells.tmp.value.Text = "N/A"
		cells.tmp.value.TextColor3 = T.GRAY
		cells.tmp.sub.Text = "Roblox không cung cấp"

		local mem = Metrics.memoryMb()
		cells.mem.value.Text = mem and (math.floor(mem) .. " MB") or "N/A"
		cells.mem.sub.Text = "RAM của Roblox"

		local rating, rc = "Poor", T.RED
		if fps >= 55 then rating, rc = "Excellent", T.GREEN
		elseif fps >= 40 then rating, rc = "Good", T.GREEN
		elseif fps >= 25 then rating, rc = "Fair", T.YELLOW end
		perfText.Text, perfText.TextColor3 = rating, rc
		barFill.BackgroundColor3 = rc
		barFill.Size = UDim2.fromScale(math.clamp(fps / 60, 0, 1), 1)
	end
	if detail.Visible then
		detailBody.Text = buildDetail()
	end
end

local frames, acc = 0, 0
track(RunService.RenderStepped:Connect(function(dt)
	frames += 1
	acc += dt
	if acc < (flags.fixlag and 2 or 0.5) then return end
	lastFps = frames / acc
	frames, acc = 0, 0
	if sys.Visible or detail.Visible then refresh() end
end))

--------------------------------------------------------------------------------
-- LOGIC BẬT/TẮT
--------------------------------------------------------------------------------
local btnGame -- khai báo trước để updateMode dùng

local function updateMode()
	setBoost(flags.boost)
	setFix(flags.fixlag)
	setLow(flags.low)
	local all = flags.boost and flags.fixlag and flags.low
	modeLabel.Text = all and "ULTRA PERFORMANCE" or "STANDARD"
	modeLabel.TextColor3 = all and T.WHITE or T.GRAY
	if btnGame then btnGame.TextColor3 = all and T.RED or T.WHITE end
	-- Fix Lag: ẩn dòng phụ để giảm số phần tử vẽ
	for _, s in ipairs(subLabels) do s.Visible = not flags.fixlag end
end

local function toggleFlag(name)
	flags[name] = not flags[name]
	if name ~= "fixlag" then Graphics.apply(flags.boost, flags.low) end
	updateMode()
end

track(rowBoost.Activated:Connect(function() toggleFlag("boost") end))
track(rowFix.Activated:Connect(function() toggleFlag("fixlag") end))
track(rowLow.Activated:Connect(function() toggleFlag("low") end))

local function openDetail(mode)
	detailMode = mode
	show(detail)
	refresh()
end
track(rowNet.Activated:Connect(function() openDetail("network") end))
track(rowScr.Activated:Connect(function() openDetail("scripts") end))
track(rowDev.Activated:Connect(function() openDetail("device") end))

--------------------------------------------------------------------------------
-- SETTINGS + ẨN HOÀN TOÀN + HỦY
--------------------------------------------------------------------------------
local settingsPanel = makePanel("Settings", 220, 160, UDim2.fromScale(0.09, 0.4))
makeHeader(settingsPanel, "SETTINGS", nil, function() settingsPanel.Visible = false end)

local handle = new("TextButton", {
	Name = "ShowHandle", Text = "›", Size = UDim2.fromOffset(28, 56), Position = UDim2.fromScale(0, 0.45),
	BackgroundColor3 = T.BLACK, BackgroundTransparency = T.ALPHA, TextColor3 = T.RED, TextSize = 26,
	Font = Enum.Font.GothamBlack, AutoButtonColor = false, Visible = false, BorderSizePixel = 0,
}, gui)
new("UIStroke", { Color = T.RED, Thickness = 1.5 }, handle)
panels[handle] = { w = 28, h = 56, sc = { Scale = 1 } }

local function hideAll()
	for p in pairs(panels) do
		if p ~= handle then p.Visible = false end
	end
	handle.Visible = true
end
local function showAll()
	handle.Visible = false
	show(toolbar)
end
makeDraggable(handle, handle, showAll)

local function resetPositions()
	for p, info in pairs(panels) do
		if info.default then p.Position = info.default end
	end
	for p in pairs(panels) do
		if p.Visible then place(p) end
	end
end

local function destroy()
	Graphics.restore()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	if gui then gui:Destroy() end
	_G.GamingOverlay = nil
end

local function settingsButton(text, y, cb)
	local b = new("TextButton", {
		Text = text, AutoButtonColor = false, Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, y),
		BackgroundColor3 = T.ROW, BackgroundTransparency = 0.15, TextColor3 = T.WHITE, TextSize = 12, Font = Enum.Font.GothamBold,
		BorderColor3 = T.DIM, BorderSizePixel = 1, BorderMode = Enum.BorderMode.Inset,
	}, settingsPanel)
	track(b.Activated:Connect(cb))
end
settingsButton("Đặt lại vị trí", 44, resetPositions)
settingsButton("Ẩn giao diện", 84, hideAll)
settingsButton("Tắt hẳn & giải phóng", 124, destroy)

--------------------------------------------------------------------------------
-- NÚT THANH CÔNG CỤ
--------------------------------------------------------------------------------
local function toggle(p)
	if p.Visible then p.Visible = false else show(p) refresh() end
end

tbButton("◈", function() toggle(menu) end).TextColor3 = T.RED
btnGame = tbButton("🎮", function()
	local allOn = flags.boost and flags.fixlag and flags.low
	flags.boost, flags.fixlag, flags.low = not allOn, not allOn, not allOn
	Graphics.apply(flags.boost, flags.low)
	updateMode()
end)
local btnPerf = tbButton("📊", function() toggle(sys) end)
local btnSet = tbButton("⚙", function() toggle(settingsPanel) end)

local collapsed = false
local btnChevron
btnChevron = tbButton("‹", function()
	collapsed = not collapsed
	btnGame.Visible, btnPerf.Visible, btnSet.Visible = not collapsed, not collapsed, not collapsed
	btnChevron.Text = collapsed and "›" or "‹"
	local h = collapsed and TB_COLLAPSED or TB_EXPANDED
	panels[toolbar].h = h
	toolbar.Size = UDim2.fromOffset(44, h)
	place(toolbar)
end)
btnChevron.TextColor3 = T.RED

--------------------------------------------------------------------------------
-- KHỞI ĐỘNG
--------------------------------------------------------------------------------
updateMode()
show(toolbar)

_G.GamingOverlay = {
	SetScript = function(name, status)
		ScriptRegistry.set(name, status)
		refresh()
	end,
	Destroy = destroy,
}
