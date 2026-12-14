local __ok, __err = xpcall(function()
--[[
	AHK SKIL v2 (Mobile)  |  Flags, Skin, FZ/FC, Mods, AHK SKIL, Macro, Fontes, Botoes
	LocalScript / executor de cliente.
	Arquivos criados na pasta "workspace/AHKSkil": hotkey.txt, fonts.txt, profiles.json, ahk_*.json
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local VIM = game:GetService("VirtualInputManager")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local genv = (getgenv and getgenv()) or _G

-- reexecucao: limpa a instancia anterior
if genv.AHKSkilCleanup then pcall(genv.AHKSkilCleanup) end

local BG_URL = "https://i.ibb.co/S7KSH0Nb/484875eff7636b4cf2a572a7c392ee21.jpg"
local BTN_URL = "https://i.ibb.co/93kmgT5d/7db1b1d0590c906e0cc407ea206c2177.jpg"
local AHK_BTN_URL = "https://i.ibb.co/G4m7ZgmY/1795315385693.jpg"
local FLAGS_LIST_URL = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/FVariables.txt"

-- ==========================================================
-- BASE: conexoes, utilitarios, arquivos
-- ==========================================================
local Alive = true
local Conns = {}
local Cleanups = {}

local function bind(sig, fn)
	local c = sig:Connect(fn)
	Conns[#Conns + 1] = c
	return c
end

local function onCleanup(fn) Cleanups[#Cleanups + 1] = fn end

local function trim(s) return (tostring(s or ""):match("^%s*(.-)%s*$")) end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do local okp, ep = pcall(function() o[k] = v end); if not okp then warn("AHK new " .. class .. "." .. tostring(k) .. ": " .. tostring(ep)) end end
	if parent then o.Parent = parent end
	return o
end
local function round(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function stroke(o, col, th, tr)
	return new("UIStroke", {Color = col, Thickness = th or 1, Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function tween(o, t, goal)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- tema
local C = {
	bg = Color3.fromRGB(12, 12, 17), side = Color3.fromRGB(16, 16, 23), card = Color3.fromRGB(21, 21, 30),
	border = Color3.fromRGB(38, 38, 54), accent = Color3.fromRGB(139, 92, 246), accent2 = Color3.fromRGB(168, 120, 250),
	sel = Color3.fromRGB(30, 27, 48), text = Color3.fromRGB(240, 240, 245), dim = Color3.fromRGB(125, 125, 140),
	cat = Color3.fromRGB(96, 96, 112), ctrl = Color3.fromRGB(28, 28, 40), off = Color3.fromRGB(52, 52, 72),
	good = Color3.fromRGB(80, 220, 140), bad = Color3.fromRGB(255, 110, 120), gold = Color3.fromRGB(240, 190, 70),
}
local F_REG, F_MED, F_BOLD = Enum.Font.Gotham, Enum.Font.GothamMedium, Enum.Font.GothamBold

local function txt(parent, str, size, col, font, props)
	local l = new("TextLabel", {BackgroundTransparency = 1, Text = str, TextSize = size, TextColor3 = col or C.text,
		Font = font or F_MED, TextXAlignment = Enum.TextXAlignment.Left}, parent)
	if props then for k, v in pairs(props) do l[k] = v end end
	return l
end

-- arquivos (executor)
local DIR = "AHKSkil"
local function ensureDir()
	pcall(function()
		if makefolder and isfolder and not isfolder(DIR) then makefolder(DIR) end
	end)
end
local function readF(name)
	local ok, r = pcall(function()
		if readfile and isfile and isfile(DIR .. "/" .. name) then return readfile(DIR .. "/" .. name) end
		return nil
	end)
	if ok then return r end
	return nil
end
local function writeF(name, content)
	ensureDir()
	local ok = pcall(function() writefile(DIR .. "/" .. name, content) end)
	return ok
end
local function readRoot(name)
	local ok, r = pcall(function()
		if readfile and isfile and isfile(name) then return readfile(name) end
		return nil
	end)
	if ok then return r end
	return nil
end
local function writeRoot(name, content) return pcall(function() writefile(name, content) end) end

-- registro de mensagens (aparece na aba Config)
local LogLines = {}
local LogHook = nil
local function Log(msg)
	LogLines[#LogLines + 1] = os.date("%H:%M:%S") .. "  " .. tostring(msg)
	while #LogLines > 8 do table.remove(LogLines, 1) end
	pcall(warn, "[AHK] " .. tostring(msg))
	if LogHook then LogHook(table.concat(LogLines, "\n")) end
end

-- ==========================================================
-- PERFIS (config salva em arquivo)
-- ==========================================================
local Store = {profiles = {Default = {}}, order = {"Default"}, current = "Default", dirty = false}

do
	local raw = readF("profiles.json")
	if raw then
		local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
		if ok and type(data) == "table" and type(data.profiles) == "table" then
			Store.profiles = data.profiles
			local seen, order = {}, {}
			for _, n in ipairs(data.order or {}) do
				if Store.profiles[n] and not seen[n] then seen[n] = true; order[#order + 1] = n end
			end
			for n in pairs(Store.profiles) do
				if not seen[n] then seen[n] = true; order[#order + 1] = n end
			end
			if #order == 0 then Store.profiles.Default = {}; order = {"Default"} end
			Store.order = order
			Store.current = (data.current and Store.profiles[data.current]) and data.current or order[1]
		end
	end
end
function Store.get(key)
	local p = Store.profiles[Store.current]
	if p then return p[key] end
	return nil
end
function Store.set(key, v)
	local p = Store.profiles[Store.current]
	if not p then p = {}; Store.profiles[Store.current] = p end
	if p[key] ~= v then p[key] = v; Store.dirty = true end
end
function Store.flush()
	Store.dirty = false
	local ok, enc = pcall(function()
		return HttpService:JSONEncode({profiles = Store.profiles, order = Store.order, current = Store.current})
	end)
	if ok then writeF("profiles.json", enc) end
end
task.spawn(function()
	while Alive do
		task.wait(2)
		if Store.dirty then Store.flush() end
	end
end)
onCleanup(function() if Store.dirty then Store.flush() end end)

-- ==========================================================
-- JANELA PRINCIPAL
-- ==========================================================
local WIN_W, WIN_H, SIDE_W = 700, 390, 156
local UserScale = 1

local parentGui = (gethui and gethui()) or PlayerGui
local Gui = new("ScreenGui", {Name = "AHKSkilGUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50}, parentGui)

local Scale = new("UIScale", {})
local function fitScale()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = math.min(1, (vp.X - 16) / WIN_W, (vp.Y - 16) / WIN_H)
	Scale.Scale = math.max(0.45, s) * UserScale
end
fitScale()
do
	local cam = Workspace.CurrentCamera
	if cam then bind(cam:GetPropertyChangedSignal("ViewportSize"), fitScale) end
end

local Main = new("Frame", {Name = "Main", Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.bg, BorderSizePixel = 0, ClipsDescendants = true,
	Active = true, Visible = false}, Gui)
round(Main, 12)
stroke(Main, C.border, 1.2)
Scale.Parent = Main

local BG = new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.82,
	ScaleType = Enum.ScaleType.Crop, ZIndex = 0}, Main)
task.spawn(function()
	local ok, asset = pcall(function()
		writefile("exotic_bg.jpg", game:HttpGet(BG_URL))
		return getcustomasset("exotic_bg.jpg")
	end)
	if ok and asset and BG.Parent then BG.Image = asset end
end)

-- arrastar (botoes pequenos, toque sem arrastar = acao)
local function makeDrag(obj, onTap, target)
	target = target or obj
	local dragging, moved, dStart, sPos = false, false, nil, nil
	bind(obj.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, dStart, sPos = true, false, i.Position, target.Position
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
					if c then c:Disconnect() end
					if not moved and onTap then onTap() end
				end
			end)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dStart
			if d.Magnitude > 6 then moved = true end
			if moved then
				target.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
			end
		end
	end)
end

-- ===== sidebar =====
local Side = new("Frame", {Size = UDim2.new(0, SIDE_W, 1, 0), BackgroundColor3 = C.side, BorderSizePixel = 0, ZIndex = 2}, Main)
new("Frame", {Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = C.border,
	BorderSizePixel = 0, ZIndex = 3}, Side)
local logoBox = new("Frame", {Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(12, 12),
	BackgroundColor3 = C.accent, BorderSizePixel = 0, ZIndex = 3}, Side)
round(logoBox, 8)
txt(logoBox, "A", 16, Color3.new(1, 1, 1), F_BOLD, {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4})
txt(Side, "AHK SKIL", 14, C.text, F_BOLD, {Size = UDim2.new(1, -56, 0, 16), Position = UDim2.fromOffset(52, 12), ZIndex = 3})
txt(Side, "mobile  v2", 10, C.dim, F_REG, {Size = UDim2.new(1, -56, 0, 12), Position = UDim2.fromOffset(52, 30), ZIndex = 3})

local Nav = new("ScrollingFrame", {Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, -1, 1, -58),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3}, Side)
new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, Nav)
new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)}, Nav)

-- ===== area de conteudo =====
local Content = new("Frame", {Position = UDim2.fromOffset(SIDE_W, 0), Size = UDim2.new(1, -SIDE_W, 1, 0),
	BackgroundTransparency = 1, ZIndex = 2}, Main)
local Top = new("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 3}, Content)
local Pages = new("Frame", {Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44),
	BackgroundTransparency = 1, ZIndex = 2}, Content)

local DragArea = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3}, Top)
do -- arrastar a janela pela barra superior
	local dragging, dStart, sPos = false, nil, nil
	bind(DragArea.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dStart, sPos = true, i.Position, Main.Position
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false; if c then c:Disconnect() end end
			end)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dStart
			Main.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
		end
	end)
end

-- ===== popup flutuante (dropdowns / perfis) =====
local Overlay = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 100, Visible = false}, Gui)
local Catcher = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 100,
	AutoButtonColor = false}, Overlay)
local Pop = new("ScrollingFrame", {BackgroundColor3 = C.ctrl, BorderSizePixel = 0, ZIndex = 101, ScrollBarThickness = 2,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, Overlay)
round(Pop, 8)
stroke(Pop, C.border)
local PopScale = new("UIScale", {}, Pop)
new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, Pop)

local Popup = {}
function Popup.close()
	Overlay.Visible = false
	Pop.Visible = false
end
Catcher.MouseButton1Click:Connect(Popup.close)

-- anchor: GuiObject onde o menu abre | options: lista de textos | onPick(texto, indice)
function Popup.show(anchor, options, current, onPick, minWidth)
	for _, c in ipairs(Pop:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	local s = Scale.Scale
	PopScale.Scale = s
	local ap, asz = anchor.AbsolutePosition, anchor.AbsoluteSize
	local wVis = math.max(asz.X, (minWidth or 0) * s)
	local n = #options
	local hLocal = math.min(n * 26 + 4, 190)
	for idx, opt in ipairs(options) do
		local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.sel, BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 102, LayoutOrder = idx}, Pop)
		txt(b, tostring(opt), 11, (opt == current) and C.accent2 or C.text, F_MED,
			{Size = UDim2.new(1, -14, 1, 0), Position = UDim2.fromOffset(8, 0), ZIndex = 103, TextTruncate = Enum.TextTruncate.AtEnd})
		bind(b.MouseEnter, function() b.BackgroundTransparency = 0 end)
		bind(b.MouseLeave, function() b.BackgroundTransparency = 1 end)
		b.MouseButton1Click:Connect(function()
			Popup.close()
			if onPick then onPick(opt, idx) end
		end)
	end
	Pop.Size = UDim2.fromOffset(wVis / s, hLocal)
	local screen = Gui.AbsoluteSize
	local y = ap.Y + asz.Y + 4
	if y + hLocal * s > screen.Y - 6 then y = math.max(6, ap.Y - hLocal * s - 4) end
	local x = math.min(ap.X, screen.X - wVis - 6)
	Pop.Position = UDim2.fromOffset(math.max(6, x), y)
	Overlay.Visible = true
	Pop.Visible = true
end

-- ==========================================================
-- ABAS / SECOES / CONTROLES
-- ==========================================================
local Tabs, TabOrder = {}, {}
local Controls = {}      -- key -> {Set = fn, default = v}
local navOrder = 0
local currentTab = nil

local function addCategory(name)
	navOrder = navOrder + 1
	txt(Nav, string.upper(name), 10, C.cat, F_BOLD, {Size = UDim2.new(1, 0, 0, 24), LayoutOrder = navOrder, ZIndex = 3,
		TextYAlignment = Enum.TextYAlignment.Bottom})
end

local SearchHook = nil
local function setTab(name)
	Popup.close()
	local prev = Tabs[currentTab]
	if prev then -- desfaz o filtro de busca da aba anterior
		for _, r in ipairs(prev.rows) do
			r.row.Visible = true
			r.sec.holder.Visible = true
		end
	end
	currentTab = name
	for n, t in pairs(Tabs) do
		local on = (n == name)
		t.page.Visible = on
		tween(t.btn, 0.12, {BackgroundTransparency = on and 0 or 1})
		t.stroke.Transparency = on and 0 or 1
		t.icon.TextColor3 = on and C.accent2 or C.dim
		t.label.TextColor3 = on and C.text or C.dim
	end
	if SearchHook then SearchHook() end
end

local Section = {}
Section.__index = Section

local function initValue(o, kind)
	local saved = nil
	if o.key then saved = Store.get(o.key) end
	local v = saved
	if v == nil then v = o.default end
	local fire = (saved ~= nil and saved ~= o.default) or (kind == "toggle" and o.default == true and saved == nil)
	return v, fire
end

local function callChange(o, v)
	if o.onChange then
		local ok, e = pcall(o.onChange, v)
		if not ok then warn("[AHK SKIL] " .. tostring(o.label or o.key) .. ": " .. tostring(e)) end
	end
end

function Section:Row(labelText, h, reserve)
	self.n = self.n + 1
	local row = new("Frame", {Size = UDim2.new(1, 0, 0, h or 30), BackgroundTransparency = 1, LayoutOrder = self.n,
		ZIndex = 3}, self.card)
	local lbl = nil
	if labelText then
		lbl = txt(row, labelText, 12, C.text, F_MED, {Size = UDim2.new(1, -(reserve or 60), 1, 0), ZIndex = 4,
			TextTruncate = Enum.TextTruncate.AtEnd})
		self.tab.rows[#self.tab.rows + 1] = {row = row, text = string.lower(labelText), sec = self}
	end
	return row, lbl
end

function Section:Toggle(o)
	local row = self:Row(o.label, 30, 54)
	local track = new("TextButton", {Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -38, 0.5, -10),
		BackgroundColor3 = C.off, Text = "", AutoButtonColor = false, ZIndex = 4}, row)
	round(track, 10)
	local knob = new("Frame", {Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = C.text, BorderSizePixel = 0, ZIndex = 5}, track)
	round(knob, 7)
	local state = false
	local obj = {kind = "toggle"}
	local function render(anim)
		local col = state and C.accent or C.off
		local pos = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
		if anim then
			tween(track, 0.14, {BackgroundColor3 = col})
			tween(knob, 0.14, {Position = pos})
		else
			track.BackgroundColor3 = col
			knob.Position = pos
		end
	end
	function obj.apply(v) state = v and true or false; render(false) end
	function obj.Set(v, fire)
		state = v and true or false
		render(true)
		if o.key then Store.set(o.key, state) end
		if fire ~= false then callChange(o, state) end
	end
	function obj.Get() return state end
	track.MouseButton1Click:Connect(function() obj.Set(not state, true) end)
	local v, fire = initValue(o, "toggle")
	obj.apply(v)
	if fire then task.defer(callChange, o, state) end
	if o.key then Controls[o.key] = {Set = obj.Set, default = o.default} end
	return obj
end

function Section:Slider(o)
	local row = self:Row(o.label, 30, 156)
	local step = o.step or 1
	local box = new("TextBox", {Size = UDim2.fromOffset(46, 20), Position = UDim2.new(1, -46, 0.5, -10),
		BackgroundColor3 = C.ctrl, TextColor3 = C.text, Font = F_MED, TextSize = 11, ClearTextOnFocus = false,
		Text = "", ZIndex = 4}, row)
	round(box, 5)
	stroke(box, C.border)
	local hit = new("TextButton", {Size = UDim2.fromOffset(98, 26), Position = UDim2.new(1, -152, 0.5, -13),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4}, row)
	local track = new("Frame", {Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0.5, -2),
		BackgroundColor3 = C.off, BorderSizePixel = 0, ZIndex = 4}, hit)
	round(track, 2)
	local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BorderSizePixel = 0, ZIndex = 5}, track)
	round(fill, 2)
	local dot = new("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.new(0, -6, 0.5, -6),
		BackgroundColor3 = C.text, BorderSizePixel = 0, ZIndex = 6}, track)
	round(dot, 6)

	local value = o.default
	local obj = {kind = "slider"}
	local function fmt(v)
		if step < 1 then return tostring(math.floor(v * 100 + 0.5) / 100) end
		return tostring(math.floor(v + 0.5))
	end
	local function snap(v)
		v = math.floor((v - o.min) / step + 0.5) * step + o.min
		return math.clamp(v, o.min, o.max)
	end
	local function render()
		local a = (value - o.min) / (o.max - o.min)
		fill.Size = UDim2.fromScale(a, 1)
		dot.Position = UDim2.new(a, -6, 0.5, -6)
		box.Text = fmt(value)
	end
	function obj.apply(v) value = snap(tonumber(v) or o.default); render() end
	function obj.Set(v, fire)
		value = snap(tonumber(v) or value)
		render()
		if o.key then Store.set(o.key, value) end
		if fire ~= false then callChange(o, value) end
	end
	function obj.Get() return value end

	local dragging = false
	local function setFromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		obj.Set(o.min + a * (o.max - o.min), true)
	end
	bind(hit.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			self.tab.page.ScrollingEnabled = false
			setFromX(i.Position.X)
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
					self.tab.page.ScrollingEnabled = true
					if c then c:Disconnect() end
				end
			end)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFromX(i.Position.X)
		end
	end)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text:match("[%-%d%.]+"))
		if n then obj.Set(n, true) else render() end
	end)
	local v, fire = initValue(o, "slider")
	obj.apply(v)
	if fire then task.defer(callChange, o, value) end
	if o.key then Controls[o.key] = {Set = obj.Set, default = o.default} end
	return obj
end

function Section:Dropdown(o)
	local row = self:Row(o.label, 30, 132)
	local btn = new("TextButton", {Size = UDim2.fromOffset(126, 22), Position = UDim2.new(1, -126, 0.5, -11),
		BackgroundColor3 = C.ctrl, Text = "", AutoButtonColor = false, ZIndex = 4}, row)
	round(btn, 6)
	stroke(btn, C.border)
	local cur = txt(btn, "", 11, C.text, F_MED, {Size = UDim2.new(1, -22, 1, 0), Position = UDim2.fromOffset(8, 0),
		TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5})
	txt(btn, "v", 10, C.dim, F_BOLD, {Size = UDim2.fromOffset(14, 22), Position = UDim2.new(1, -16, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5})
	local value = o.default
	local obj = {kind = "dropdown"}
	local function list()
		if type(o.options) == "function" then return o.options() end
		return o.options
	end
	function obj.apply(v) value = v; cur.Text = tostring(v or "-") end
	function obj.Set(v, fire)
		value = v
		cur.Text = tostring(v or "-")
		if o.key then Store.set(o.key, value) end
		if fire ~= false then callChange(o, value) end
	end
	function obj.Get() return value end
	btn.MouseButton1Click:Connect(function()
		local opts = list() or {}
		if #opts == 0 then return end
		Popup.show(btn, opts, value, function(v) obj.Set(v, true) end, 126)
	end)
	local v, fire = initValue(o, "dropdown")
	obj.apply(v)
	if fire then task.defer(callChange, o, value) end
	if o.key then Controls[o.key] = {Set = obj.Set, default = o.default} end
	return obj
end

-- tecla atribuivel (pilula escura)
local KeyBinds = {}
local listeningKB = nil
function Section:Keybind(o)
	local row = self:Row(o.label, 30, 84)
	local pill = new("TextButton", {Size = UDim2.fromOffset(76, 22), Position = UDim2.new(1, -76, 0.5, -11),
		BackgroundColor3 = Color3.fromRGB(14, 14, 20), Text = "None", TextColor3 = C.text, Font = F_MED, TextSize = 11,
		AutoButtonColor = false, ZIndex = 4}, row)
	round(pill, 11)
	stroke(pill, C.border)
	local value = nil
	local obj = {kind = "keybind"}
	function obj.apply(v)
		if v == "" then v = nil end
		value = v
		pill.Text = v or "None"
	end
	function obj.Set(v, fire)
		obj.apply(v)
		if o.key then Store.set(o.key, value or "") end
		if fire ~= false then callChange(o, value) end
	end
	function obj.Get() return value end
	pill.MouseButton1Click:Connect(function()
		listeningKB = obj
		pill.Text = "..."
	end)
	obj.pill = pill
	KeyBinds[#KeyBinds + 1] = {obj = obj, press = o.onPress}
	local v = nil
	if o.key then v = Store.get(o.key) end
	if v == nil then v = o.default end
	obj.apply(v)
	if o.key then Controls[o.key] = {Set = obj.Set, default = o.default} end
	return obj
end

function Section:Button(o)
	local row = self:Row(nil, 28)
	local b = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = o.primary and C.accent or C.ctrl,
		Text = o.label, TextColor3 = C.text, Font = F_BOLD, TextSize = 11, AutoButtonColor = false, ZIndex = 4}, row)
	round(b, 6)
	if not o.primary then stroke(b, C.border) end
	self.tab.rows[#self.tab.rows + 1] = {row = row, text = string.lower(o.label), sec = self}
	b.MouseButton1Click:Connect(function()
		if o.onClick then
			local ok, e = pcall(o.onClick)
			if not ok then warn("[AHK SKIL] " .. tostring(o.label) .. ": " .. tostring(e)) end
		end
	end)
	local obj = {btn = b}
	function obj.SetText(t) b.Text = t end
	function obj.SetColor(col) b.TextColor3 = col end
	return obj
end

function Section:Status(initial, col)
	self.n = self.n + 1
	local l = txt(self.card, initial or "", 10, col or C.dim, F_REG, {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true, LayoutOrder = self.n, ZIndex = 4, TextYAlignment = Enum.TextYAlignment.Top})
	local obj = {label = l}
	function obj.Set(t, c)
		if l.Parent then
			l.Text = t
			l.TextColor3 = c or C.dim
		end
	end
	return obj
end

function Section:Custom(h)
	self.n = self.n + 1
	local f = new("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = self.n, ZIndex = 3}, self.card)
	return f
end

local function addTab(name, icon)
	navOrder = navOrder + 1
	local btn = new("TextButton", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.sel, BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false, LayoutOrder = navOrder, ZIndex = 3}, Nav)
	round(btn, 7)
	local st = stroke(btn, C.accent, 1, 1)
	local ic = txt(btn, icon or "*", 13, C.dim, F_BOLD, {Size = UDim2.fromOffset(20, 30), Position = UDim2.fromOffset(8, 0),
		TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4})
	local lb = txt(btn, name, 12, C.dim, F_MED, {Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(34, 0), ZIndex = 4,
		TextTruncate = Enum.TextTruncate.AtEnd})

	local page = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 2}, Pages)
	new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, page)
	new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 14)}, page)
	local wrap = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, page)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top}, wrap)
	local cols = {}
	for ci = 1, 2 do
		local col = new("Frame", {Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, LayoutOrder = ci}, wrap)
		new("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, col)
		cols[ci] = col
	end

	local tab = {name = name, btn = btn, stroke = st, icon = ic, label = lb, page = page, cols = cols, rows = {}, secN = 0}
	function tab:Section(colIdx, title)
		self.secN = self.secN + 1
		local holder = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, LayoutOrder = self.secN}, cols[colIdx])
		new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, holder)
		txt(holder, string.upper(title), 10, C.cat, F_BOLD, {Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 0, ZIndex = 3})
		local card = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.card, BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = 1, ZIndex = 3}, holder)
		round(card, 8)
		stroke(card, C.border)
		new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, card)
		new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10)}, card)
		return setmetatable({card = card, holder = holder, tab = self, n = 0}, Section)
	end
	Tabs[name] = tab
	TabOrder[#TabOrder + 1] = name
	btn.MouseButton1Click:Connect(function() setTab(name) end)
	return tab
end

-- ==========================================================
-- BARRA SUPERIOR: perfis + busca + janela
-- ==========================================================
local profBtn = new("TextButton", {Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(12, 8),
	BackgroundColor3 = C.ctrl, Text = "", AutoButtonColor = false, ZIndex = 4}, Top)
round(profBtn, 7)
stroke(profBtn, C.border)
local profLbl = txt(profBtn, "", 11, C.text, F_MED, {Size = UDim2.new(1, -26, 1, 0), Position = UDim2.fromOffset(10, 0),
	TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5})
txt(profBtn, "v", 10, C.dim, F_BOLD, {Size = UDim2.fromOffset(14, 28), Position = UDim2.new(1, -18, 0, 0),
	TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5})

local editBtn = new("TextButton", {Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(168, 8),
	BackgroundColor3 = C.ctrl, Text = "", AutoButtonColor = false, ZIndex = 4}, Top)
round(editBtn, 7)
stroke(editBtn, C.border)
-- icone de lapis desenhado com formas (nao depende de fonte)
do
	local pen = new("Frame", {Size = UDim2.fromOffset(4, 13), Position = UDim2.new(0.5, -2, 0.5, -7),
		BackgroundColor3 = C.text, BorderSizePixel = 0, Rotation = 45, ZIndex = 5}, editBtn)
	round(pen, 1)
	new("Frame", {Size = UDim2.fromOffset(4, 3), Position = UDim2.new(0.5, -9, 0.5, 5), BackgroundColor3 = C.accent2,
		BorderSizePixel = 0, Rotation = 45, ZIndex = 5}, editBtn)
end
local renameBox = new("TextBox", {Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(12, 8),
	BackgroundColor3 = C.ctrl, TextColor3 = C.text, Font = F_MED, TextSize = 11, ClearTextOnFocus = false, Text = "",
	Visible = false, ZIndex = 6}, Top)
round(renameBox, 7)
stroke(renameBox, C.accent)

-- busca (lupa desenhada)
local searchBox = new("TextBox", {Size = UDim2.fromOffset(132, 28), Position = UDim2.new(1, -200, 0, 8),
	BackgroundColor3 = C.ctrl, TextColor3 = C.text, PlaceholderText = "Buscar...", PlaceholderColor3 = C.dim,
	Font = F_MED, TextSize = 11, ClearTextOnFocus = false, Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4}, Top)
round(searchBox, 7)
stroke(searchBox, C.border)
new("UIPadding", {PaddingLeft = UDim.new(0, 28)}, searchBox)
do
	local lens = new("Frame", {Size = UDim2.fromOffset(9, 9), Position = UDim2.new(1, -(200 - 10), 0, 14),
		BackgroundTransparency = 1, ZIndex = 5}, Top)
	round(lens, 5)
	stroke(lens, C.dim, 1.5)
	new("Frame", {Size = UDim2.fromOffset(5, 1.6), Position = UDim2.new(1, -(200 - 17), 0, 24), BackgroundColor3 = C.dim,
		BorderSizePixel = 0, Rotation = 45, ZIndex = 5}, Top)
end

local function topIconBtn(text, xRight, cb, col)
	local b = new("TextButton", {Size = UDim2.fromOffset(26, 28), Position = UDim2.new(1, -xRight, 0, 8), BackgroundTransparency = 1,
		Text = text, TextColor3 = col or C.dim, Font = F_BOLD, TextSize = 14, ZIndex = 4}, Top)
	b.MouseButton1Click:Connect(cb)
	return b
end
local minimized = false
topIconBtn("-", 62, function()
	minimized = not minimized
	Pages.Visible = not minimized
	Side.Visible = not minimized
	Main.Size = minimized and UDim2.fromOffset(WIN_W, 44) or UDim2.fromOffset(WIN_W, WIN_H)
end)
topIconBtn("X", 34, function() Main.Visible = false end, C.bad)

local function applySearch()
	local q = string.lower(trim(searchBox.Text))
	local tab = Tabs[currentTab]
	if not tab then return end
	local secVisible = {}
	for _, r in ipairs(tab.rows) do
		local show = (q == "") or (string.find(r.text, q, 1, true) ~= nil)
		r.row.Visible = show
		if show then secVisible[r.sec] = true end
	end
	for _, r in ipairs(tab.rows) do
		if q ~= "" then r.sec.holder.Visible = secVisible[r.sec] == true else r.sec.holder.Visible = true end
	end
end
bind(searchBox:GetPropertyChangedSignal("Text"), applySearch)
SearchHook = applySearch

-- perfis
local function refreshProfile() profLbl.Text = "Perfil: " .. Store.current end
local function loadProfile(name)
	Store.current = name
	Store.dirty = true
	for key, ctl in pairs(Controls) do
		local v = Store.get(key)
		if v == nil then v = ctl.default end
		pcall(ctl.Set, v, true)
	end
	refreshProfile()
	Log("perfil: " .. name)
end
profBtn.MouseButton1Click:Connect(function()
	local opts = {}
	for _, n in ipairs(Store.order) do opts[#opts + 1] = n end
	opts[#opts + 1] = "+ Novo perfil"
	Popup.show(profBtn, opts, Store.current, function(pick)
		if pick == "+ Novo perfil" then
			local nm = "Perfil " .. (#Store.order + 1)
			Store.profiles[nm] = {}
			Store.order[#Store.order + 1] = nm
			loadProfile(nm)
		else
			loadProfile(pick)
		end
	end, 150)
end)
editBtn.MouseButton1Click:Connect(function()
	renameBox.Text = Store.current
	renameBox.Visible = true
	renameBox:CaptureFocus()
end)
renameBox.FocusLost:Connect(function()
	renameBox.Visible = false
	local nm = trim(renameBox.Text):sub(1, 18)
	if nm ~= "" and nm ~= Store.current and not Store.profiles[nm] then
		Store.profiles[nm] = Store.profiles[Store.current]
		Store.profiles[Store.current] = nil
		for i, n in ipairs(Store.order) do
			if n == Store.current then Store.order[i] = nm end
		end
		Store.current = nm
		Store.dirty = true
		refreshProfile()
	end
end)
refreshProfile()

-- teclas atribuiveis (rebind + disparo)
bind(UIS.InputBegan, function(i)
	if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if listeningKB then
		local ob = listeningKB
		listeningKB = nil
		if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.Backspace then
			ob.Set(nil, false)
		else
			ob.Set(i.KeyCode.Name, true)
		end
		return
	end
	if UIS:GetFocusedTextBox() then return end
	for _, k in ipairs(KeyBinds) do
		local v = k.obj.Get()
		if v and v == i.KeyCode.Name and k.press then pcall(k.press) end
	end
end)

-- botao flutuante que abre/fecha a janela
local Open = new("ImageButton", {Size = UDim2.fromOffset(60, 60), Position = UDim2.fromScale(0.03, 0.2),
	BackgroundColor3 = Color3.fromRGB(14, 14, 18), Image = "", ScaleType = Enum.ScaleType.Crop,
	AutoButtonColor = false, ZIndex = 60}, Gui)
round(Open, 30)
stroke(Open, Color3.fromRGB(235, 235, 245), 2)
txt(Open, "AHK", 13, C.text, F_BOLD, {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 61})
task.spawn(function()
	local ok, asset = pcall(function()
		writefile("ahk_btn.jpg", game:HttpGet(BTN_URL))
		return getcustomasset("ahk_btn.jpg")
	end)
	if ok and asset and Open.Parent then Open.Image = asset end
end)
makeDrag(Open, function() Main.Visible = not Main.Visible; Popup.close() end)

-- ==========================================================
-- INFRA DE ENTRADA: trava, gatilhos, botoes aprendidos, envio
-- ==========================================================
local Cfg = {sendMode = "Auto", waitEquip = 0.12, soruWait = 0.25, soruMove = true, faceCam = false}

local Lock = {busy = false, busyAt = 0, lastInput = 0, quietUntil = 0}
function Lock.acquire()
	if Lock.busy and os.clock() - Lock.busyAt > 10 then Lock.busy = false end -- watchdog: nunca fica preso
	if Lock.busy then return false end
	Lock.busy = true
	Lock.busyAt = os.clock()
	return true
end
function Lock.release(quiet)
	Lock.busy = false
	Lock.quietUntil = os.clock() + (quiet or 0.8)
end

-- toques gerados pelo proprio script (para nao disparar gatilho em cima de si mesmo)
local Synth = {n = 0}
function Synth.begin() Synth.n = Synth.n + 1 end
function Synth.finish()
	task.delay(0.3, function() Synth.n = math.max(0, Synth.n - 1) end)
end
function Synth.active() return Synth.n > 0 end

bind(UIS.InputBegan, function()
	if not Synth.active() then Lock.lastInput = os.clock() end
end)

-- ---------- gatilhos ----------
local Triggers = {handlers = {}, last = {}}
function Triggers.on(fn) Triggers.handlers[#Triggers.handlers + 1] = fn end
function Triggers.fire(name, src)
	if Synth.active() then return end
	local now = os.clock()
	if Triggers.last[name] and now - Triggers.last[name] < 0.25 then return end
	Triggers.last[name] = now
	Log("gatilho " .. name .. " (" .. tostring(src) .. ")")
	for _, h in ipairs(Triggers.handlers) do
		task.spawn(function()
			local ok, e = pcall(h, name, src)
			if not ok then Log("erro no gatilho " .. name .. ": " .. tostring(e)) end
		end)
	end
end

local TRIGGER_KEY = {Z = true, X = true, C = true, V = true, F = true, One = true, Two = true, Three = true, Four = true}
bind(UIS.InputBegan, function(i)
	if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if UIS:GetFocusedTextBox() then return end
	local n = i.KeyCode.Name
	if TRIGGER_KEY[n] then Triggers.fire(n, "tecla") end
end)

-- observa (sem alterar) os remotes que o jogo dispara; so serve de gatilho extra e de diagnostico
local Remotes = {recent = {}}
genv.AHKSkilOnRemote = function(a1)
	genv.AHKSkilLast = a1
	local seen = false
	for _, v in ipairs(Remotes.recent) do if v == a1 then seen = true end end
	if not seen then
		Remotes.recent[#Remotes.recent + 1] = a1
		while #Remotes.recent > 6 do table.remove(Remotes.recent, 1) end
	end
	if string.upper(a1) == "F" then Triggers.fire("F", "remote")
	elseif a1 == "Soru" then Triggers.fire("Soru", "remote") end
end
if hookmetamethod and getnamecallmethod and not genv.AHKSkilHook3 then
	pcall(function()
		local old
		old = hookmetamethod(game, "__namecall", function(self, ...)
			if getnamecallmethod() == "FireServer" then
				local a1 = ...
				if typeof(a1) == "string" and genv.AHKSkilOnRemote then
					local fn = genv.AHKSkilOnRemote
					task.defer(fn, a1)
				end
			end
			return old(self, ...)
		end)
		genv.AHKSkilHook3 = true
	end)
end

-- ---------- botoes de skill aprendidos (celular) ----------
local SKILL_NAMES = {"Z", "X", "C", "V", "F", "Soru", "One", "Two", "Three", "Four"}
local SKILL_LABEL = {Z = "Z", X = "X", C = "C", V = "V", F = "F", Soru = "Soru", One = "Slot 1", Two = "Slot 2",
	Three = "Slot 3", Four = "Slot 4"}
local SKILL_CANON = {}
for _, n in ipairs(SKILL_NAMES) do SKILL_CANON[string.lower(n)] = n end
SKILL_CANON["1"], SKILL_CANON["2"], SKILL_CANON["3"], SKILL_CANON["4"] = "One", "Two", "Three", "Four"

local Skills = {slots = {}, learning = nil, learnConns = {}, learnToken = 0, onLearned = nil}
for _, n in ipairs(SKILL_NAMES) do Skills.slots[n] = {obj = nil, path = nil, conns = {}} end
for _, n in ipairs(SKILL_NAMES) do
	local p = Store.get("btn." .. n)
	if type(p) == "table" and #p > 0 then Skills.slots[n].path = p end
end

local function pathOf(o)
	local p = {}
	local cur = o
	while cur and cur ~= PlayerGui and cur ~= game do
		table.insert(p, 1, cur.Name)
		cur = cur.Parent
	end
	return p
end
local function resolvePath(path)
	local cur = PlayerGui
	for _, n in ipairs(path) do
		cur = cur and cur:FindFirstChild(n)
		if not cur then return nil end
	end
	return cur
end
local function shortPath(path)
	if not path then return "?" end
	local n = #path
	if n <= 3 then return table.concat(path, "/") end
	return ".../" .. table.concat(path, "/", n - 2, n)
end

local function attachSlot(name)
	local s = Skills.slots[name]
	for _, c in ipairs(s.conns) do c:Disconnect() end
	s.conns = {}
	local o = s.obj
	if not o then return end
	local function fire() Triggers.fire(name, "botão") end
	s.conns[#s.conns + 1] = o.InputBegan:Connect(function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then fire() end
	end)
	if o:IsA("GuiButton") then
		s.conns[#s.conns + 1] = o.Activated:Connect(fire)
		s.conns[#s.conns + 1] = o.MouseButton1Down:Connect(fire)
	end
end

function Skills.hitTest(pos)
	local inset = GuiService:GetGuiInset()
	local out, seen = {}, {}
	for _, y in ipairs({pos.Y, pos.Y - inset.Y}) do
		for _, o in ipairs(PlayerGui:GetGuiObjectsAtPosition(pos.X, y)) do
			if not seen[o] and not o:IsDescendantOf(Gui) then
				seen[o] = true
				out[#out + 1] = o
			end
		end
	end
	return out
end

function Skills.stopLearning()
	for _, c in ipairs(Skills.learnConns) do c:Disconnect() end
	Skills.learnConns = {}
	Skills.learning = nil
	Skills.learnToken = Skills.learnToken + 1
end

function Skills.finish(o)
	local name = Skills.learning
	if not name then return end
	Skills.stopLearning()
	local s = Skills.slots[name]
	s.obj = o
	s.path = pathOf(o)
	Store.set("btn." .. name, s.path)
	attachSlot(name)
	Log("aprendido " .. name .. ": " .. shortPath(s.path))
	if Skills.onLearned then Skills.onLearned(name) end
end

-- ouve os sinais do proprio botao tocado (nao depende de posicao do toque)
function Skills.learn(name)
	Skills.stopLearning()
	Skills.learning = name
	local token = Skills.learnToken
	Log("toque no botão do jogo que será: " .. name)
	task.spawn(function()
		local n = 0
		for _, d in ipairs(PlayerGui:GetDescendants()) do
			if Skills.learnToken ~= token then return end
			if d:IsA("GuiButton") and not d:IsDescendantOf(Gui) then
				local function got() Skills.finish(d) end
				Skills.learnConns[#Skills.learnConns + 1] = d.Activated:Connect(got)
				Skills.learnConns[#Skills.learnConns + 1] = d.MouseButton1Down:Connect(got)
			end
			n = n + 1
			if n % 250 == 0 then task.wait() end
		end
	end)
	task.delay(20, function()
		if Skills.learning == name and Skills.learnToken == token then
			Skills.stopLearning()
			Log("tempo esgotado ao aprender " .. name)
			if Skills.onLearned then Skills.onLearned(nil) end
		end
	end)
end

-- plano B do aprendizado: botoes que nao sao GuiButton (usa a posicao do toque)
bind(UIS.InputBegan, function(i)
	local t = i.UserInputType
	if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
	local cur = Skills.learning
	if not cur then return end
	local pos = i.Position
	local token = Skills.learnToken
	task.delay(0.3, function()
		if Skills.learning ~= cur or Skills.learnToken ~= token then return end
		local hits = Skills.hitTest(pos)
		for _, o in ipairs(hits) do
			if o:IsA("GuiButton") then Skills.finish(o); return end
		end
		if hits[1] then Skills.finish(hits[1]) else Log("não achei botão ali - toque em cima do botão do jogo") end
	end)
end)

function Skills.forget(name)
	local s = Skills.slots[name]
	for _, c in ipairs(s.conns) do c:Disconnect() end
	s.conns, s.obj, s.path = {}, nil, nil
	Store.set("btn." .. name, {})
	if Skills.onLearned then Skills.onLearned(name) end
end


-- ---------- descoberta AUTOMATICA dos botoes "Usar" ao lado de [Z] [X] [C] [V] [F] ----------
local AUTO_KEYS = {Z = true, X = true, C = true, V = true, F = true}
local function guiShown(o)
	local cur = o
	while cur and cur ~= PlayerGui do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return o.AbsoluteSize.X > 0 and o.AbsoluteSize.Y > 0
end
local function isUseText(t)
	t = string.lower(trim(t or ""))
	return t == "usar" or t == "use" or t == "utilizar" or t == "click" or t == "tap"
end
local lastAutoScan = 0
function Skills.autoScan()
	local now = os.clock()
	if now - lastAutoScan < 0.25 then return end
	lastAutoScan = now
	-- estrutura real do Blox Fruits: PlayerGui.Main.Skills.<frame da arma>.<Z|X|C|V|F> (botoes com o nome da tecla)
	local main = PlayerGui:FindFirstChild("Main")
	local sk = main and main:FindFirstChild("Skills")
	if sk then
		local foundAny = false
		for _, wf in ipairs(sk:GetChildren()) do
			if wf:IsA("GuiObject") and wf.Visible then
				for key in pairs(AUTO_KEYS) do
					local b = wf:FindFirstChild(key)
					if b and b:IsA("GuiButton") then
						local s = Skills.slots[key]
						if not (s.path and #s.path > 0 and s.obj and s.obj:IsDescendantOf(PlayerGui)) and s.obj ~= b then
							s.obj, s.auto = b, true
							attachSlot(key)
							if Skills.onLearned then Skills.onLearned(key) end
						end
						foundAny = true
					end
				end
			end
		end
		if foundAny then return end
	end
	local labels, useBtns = {}, {}
	for _, d in ipairs(PlayerGui:GetDescendants()) do
		if not d:IsDescendantOf(Gui) then
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local t = trim(d.Text or "")
				local key = t:match("^%[(%u)%]$")
				if key and AUTO_KEYS[key] and guiShown(d) then
					labels[key] = labels[key] or {}
					table.insert(labels[key], d)
				end
				if d:IsA("TextButton") and isUseText(t) and guiShown(d) then useBtns[#useBtns + 1] = d end
			end
		end
	end
	for key, list in pairs(labels) do
		local s = Skills.slots[key]
		if not (s.path and #s.path > 0 and s.obj and s.obj:IsDescendantOf(PlayerGui)) then
			local best, bestD = nil, 1e9
			for _, lb in ipairs(list) do
				local ly = lb.AbsolutePosition.Y + lb.AbsoluteSize.Y / 2
				if lb:IsA("GuiButton") then
					best, bestD = lb, 0
				else
					for _, b in ipairs(useBtns) do
						local by = b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2
						local dy = math.abs(by - ly)
						if dy < 44 and dy < bestD then best, bestD = b, dy end
					end
					if not best then
						local anc = lb.Parent
						for _ = 1, 3 do
							if anc and anc ~= PlayerGui then
								for _, c in ipairs(anc:GetDescendants()) do
									if c:IsA("GuiButton") and guiShown(c) then best, bestD = c, 30 break end
								end
								if best then break end
								anc = anc.Parent
							end
						end
					end
				end
			end
			if best and s.obj ~= best then
				s.obj, s.auto = best, true
				attachSlot(key)
				if Skills.onLearned then Skills.onLearned(key) end
			end
		end
	end
end
task.spawn(function()
	while Alive do
		pcall(Skills.autoScan)
		task.wait(1.2)
	end
end)

-- reencontra botoes se o jogo recriar a interface (ex.: ao equipar outra arma)
task.spawn(function()
	while Alive do
		for _, n in ipairs(SKILL_NAMES) do
			local s = Skills.slots[n]
			if s.path and #s.path > 0 and (not s.obj or not s.obj:IsDescendantOf(PlayerGui)) then
				local o = resolvePath(s.path)
				if o then
					s.obj = o
					attachSlot(n)
					if Skills.onLearned then Skills.onLearned(n) end
				end
			end
		end
		task.wait(0.6)
	end
end)
onCleanup(function()
	Skills.stopLearning()
	for _, n in ipairs(SKILL_NAMES) do
		for _, c in ipairs(Skills.slots[n].conns) do c:Disconnect() end
	end
end)

-- ---------- envio ----------
local VK = {Z = 0x5A, X = 0x58, C = 0x43, V = 0x56, F = 0x46, One = 0x31, Two = 0x32, Three = 0x33, Four = 0x34}

function Skills.pressKey(name, hold, viaExecutor)
	if viaExecutor then
		if keypress and keyrelease and VK[name] then
			keypress(VK[name])
			task.wait((hold and hold > 0) and hold or 0.05)
			keyrelease(VK[name])
			return true
		end
		return false
	end
	local kc = Enum.KeyCode[name]
	if not kc or not VK[name] then return false end
	VIM:SendKeyEvent(true, kc, false, game)
	task.wait((hold and hold > 0) and hold or 0.05)
	VIM:SendKeyEvent(false, kc, false, game)
	return true
end

local function fireSig(sig)
	local did = false
	if getconnections then
		local ok, cs = pcall(getconnections, sig)
		if ok and type(cs) == "table" then
			for _, c in ipairs(cs) do
				pcall(function() c:Fire() end)
				did = true
			end
		end
	end
	if not did and firesignal then
		did = pcall(firesignal, sig)
	end
	return did
end
function Skills.canSignal() return (getconnections ~= nil) or (firesignal ~= nil) end

function Skills.pressObj(obj, hold, method)
	if method == "Sinal" then
		if not Skills.canSignal() then return false end
		fireSig(obj.MouseButton1Down)
		task.wait((hold and hold > 0) and hold or 0.04)
		fireSig(obj.MouseButton1Up)
		fireSig(obj.Activated)
		fireSig(obj.MouseButton1Click)
		return true
	end
	local inset = Vector2.new(0, 0)
	local sg = obj:FindFirstAncestorOfClass("ScreenGui")
	if sg and not sg.IgnoreGuiInset then inset = GuiService:GetGuiInset() end
	local c = obj.AbsolutePosition + obj.AbsoluteSize / 2 + inset
	VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
	task.wait((hold and hold > 0) and hold or 0.05)
	VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
	return true
end

-- name: Z X C V F Soru One..Four | hold: segundos (opcional)
function Skills.press(name, hold)
	Synth.begin()
	local ok, res = pcall(function()
		local mode = Cfg.sendMode
		local s = Skills.slots[name]
		local obj = s and s.obj
		if obj and not obj:IsDescendantOf(PlayerGui) then obj = nil end
		if not obj and Skills.autoScan then
			Skills.autoScan()
			obj = s and s.obj
		end
		if mode == "Executor" then return Skills.pressKey(name, hold, true) end
		if mode == "Tecla" then return Skills.pressKey(name, hold, false) end
		if mode == "Sinal" and obj then return Skills.pressObj(obj, hold, "Sinal") end
		if obj and Skills.canSignal() then return Skills.pressObj(obj, hold, "Sinal") end
		if obj then return Skills.pressObj(obj, hold, "Toque") end
		return Skills.pressKey(name, hold, false)
	end)
	Synth.finish()
	if not ok then
		Log("erro ao apertar " .. name .. ": " .. tostring(res))
		return false
	end
	if not res then Log(name .. ": botão não encontrado na tela (abra o painel de skills da arma)") end
	return res
end

local function overRect(f, p)
	if not f.Visible then return false end
	local fp, fs = f.AbsolutePosition, f.AbsoluteSize
	return p.X >= fp.X and p.X <= fp.X + fs.X and p.Y >= fp.Y and p.Y <= fp.Y + fs.Y
end
function Skills.clickCenter()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	local spots = {Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.2), Vector2.new(0.8, 0.5), Vector2.new(0.2, 0.5)}
	for _, s in ipairs(spots) do
		local p = Vector2.new(vp.X * s.X, vp.Y * s.Y)
		if not overRect(Main, p) then
			Synth.begin()
			pcall(function()
				VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
				task.wait(0.03)
				VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
			end)
			Synth.finish()
			return true
		end
	end
	return false
end

-- ---------- equipar / personagem ----------
local function equipWhere(pred)
	local ch = LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum then return false, false end
	for _, t in ipairs(ch:GetChildren()) do
		if t:IsA("Tool") and pred(t) then return true, false end
	end
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and pred(t) then
				hum:EquipTool(t)
				task.wait(Cfg.waitEquip)
				return true, true
			end
		end
	end
	return false, false
end
local function equipByName(match)
	match = string.lower(match)
	return equipWhere(function(t) return string.find(string.lower(t.Name), match, 1, true) ~= nil end)
end
local function equipByTip(tip)
	return equipWhere(function(t) return t.ToolTip == tip end)
end
local TIP_OF = {melee = "Melee", soco = "Melee", fruit = "Blox Fruit", fruta = "Blox Fruit", sword = "Sword",
	espada = "Sword", gun = "Gun", arma = "Gun"}
local function equipSmart(what)
	local tip = TIP_OF[string.lower(what)]
	if tip then return equipByTip(tip) end
	return equipByName(what)
end
local function portalEquipped()
	local ch = LocalPlayer.Character
	if not ch then return false end
	for _, t in ipairs(ch:GetChildren()) do
		if t:IsA("Tool") and string.find(string.lower(t.Name), "portal", 1, true) then return true end
	end
	return false
end
local function heldToolName()
	local ch = LocalPlayer.Character
	for _, t in ipairs(ch and ch:GetChildren() or {}) do
		if t:IsA("Tool") then return t.Name end
	end
	return "nenhuma"
end
local function getPing()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and v then return v end
	return 0
end
-- vira o boneco (so a direcao, sem teleportar) para onde a camera olha
local function faceCamera()
	local ch = LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not hrp or not cam then return end
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then return end
	hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit)
end

-- detecta o Soru pelo movimento (sempre ativo se nao houver botao Soru aprendido)
do
	local SORU_DIST, SORU_WINDOW, SORU_COOLDOWN = 12, 0.15, 0.8
	local samples, lastTp = {}, 0
	bind(RunService.Heartbeat, function()
		if not Cfg.soruMove then
			if #samples > 0 then samples = {} end
			return
		end
		local ch = LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not hrp then samples = {} return end
		local now, pos = os.clock(), hrp.Position
		samples[#samples + 1] = {now, pos}
		while #samples > 1 and now - samples[1][1] > SORU_WINDOW do table.remove(samples, 1) end
		if Lock.busy or Synth.active() or now < Lock.quietUntil or now - lastTp < SORU_COOLDOWN then return end
		if now - Lock.lastInput > 3 then return end
		local dv = pos - samples[1][2]
		if Vector3.new(dv.X, 0, dv.Z).Magnitude >= SORU_DIST then
			lastTp = now
			samples = {}
			Triggers.fire("Soru", "movimento")
		end
	end)
end

-- ==========================================================
-- SKIN ENGINE (cores de portal / efeitos)
-- ==========================================================
local Presets = {
	{"White", Color3.fromRGB(245, 248, 255)}, {"Purple", Color3.fromRGB(145, 65, 255)},
	{"Red", Color3.fromRGB(255, 48, 72)}, {"Divine", Color3.fromRGB(255, 205, 55)},
	{"Cosmic Nebula", Color3.fromRGB(95, 55, 235)}, {"Electric Pink", Color3.fromRGB(255, 45, 165)},
	{"Sunset Horizon", Color3.fromRGB(255, 115, 55)}, {"Black", Color3.fromRGB(10, 10, 12)},
}
local PresetColor = {}
local PresetNames = {}
for _, p in ipairs(Presets) do PresetColor[p[1]] = p[2]; PresetNames[#PresetNames + 1] = p[1] end

local Skin = {Enabled = false, Color = Presets[2][2], Orig = {}}

-- Skin: so recolore a FRUTA enquanto ela estiver na mao (nunca as cores do personagem)
Skin.Held = nil
local function heldFruit()
	local ch = LocalPlayer.Character
	for _, t in ipairs(ch and ch:GetChildren() or {}) do
		if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then return t end
	end
	return nil
end
local function skSave(inst, key, val)
	Skin.Orig[inst] = Skin.Orig[inst] or {}
	if Skin.Orig[inst][key] == nil then Skin.Orig[inst][key] = val end
end
local function skApply(inst, col)
	if not inst or not inst.Parent then return end
	pcall(function()
		if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
			skSave(inst, "Color", inst.Color)
			inst.Color = ColorSequence.new(col)
		elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
			skSave(inst, "Color", inst.Color)
			inst.Color = col
		elseif inst:IsA("Highlight") then
			skSave(inst, "Fill", inst.FillColor)
			skSave(inst, "Outline", inst.OutlineColor)
			inst.FillColor = col
			inst.OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.35)
		elseif inst:IsA("BasePart") then
			skSave(inst, "Color", inst.Color)
			inst.Color = col
		end
	end)
end
local function skRestoreAll()
	for inst, o in pairs(Skin.Orig) do
		pcall(function()
			if inst.Parent then
				if inst:IsA("Highlight") then
					if o.Fill then inst.FillColor = o.Fill end
					if o.Outline then inst.OutlineColor = o.Outline end
				elseif o.Color then
					inst.Color = o.Color
				end
			end
		end)
	end
	Skin.Orig = {}
end
local function skScan()
	local tool = heldFruit()
	if not Skin.Enabled or not tool then
		if next(Skin.Orig) then skRestoreAll() end
		Skin.Held = nil
		return
	end
	Skin.Held = tool
	local n = 0
	for _, d in ipairs(tool:GetDescendants()) do
		skApply(d, Skin.Color)
		n = n + 1
		if n % 300 == 0 then task.wait() end
	end
	-- efeitos da fruta (particulas/trilhas/luzes) soltos no mapa, nunca partes do boneco
	for _, root in ipairs(Workspace:GetChildren()) do
		local nm = root.Name
		if nm == "Effects" or nm == "FX" or nm == "Debris" or nm == "Fruit" then
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("PointLight") or d:IsA("Highlight") then
					skApply(d, Skin.Color)
				end
				n = n + 1
				if n % 300 == 0 then task.wait() end
			end
		end
	end
end
bind(Workspace.DescendantAdded, function(d)
	if not Skin.Enabled or not Skin.Held then return end
	task.defer(function()
		if Skin.Enabled and Skin.Held and (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("PointLight")) then
			local p = d.Parent
			if p and (d:IsDescendantOf(Skin.Held) or (p:IsA("BasePart") and not (LocalPlayer.Character and p:IsDescendantOf(LocalPlayer.Character)))) then
				skApply(d, Skin.Color)
			end
		end
	end)
end)
task.spawn(function()
	while Alive do
		task.wait(1)
		pcall(skScan)
	end
end)

-- Cosmeticos locais (so voce ve): Korblox falso e Headless falso
local Cosm = {Korblox = false, Headless = false, saved = {}}
local KOR_MESH, KOR_TEX = "rbxassetid://902942093", "rbxassetid://902843398"
local function cosmApply()
	local ch = LocalPlayer.Character
	if not ch then return end
	pcall(function()
		local head = ch:FindFirstChild("Head")
		if head then
			if Cosm.Headless then
				Cosm.saved[head] = Cosm.saved[head] or head.Transparency
				head.Transparency = 1
				for _, f in ipairs(head:GetChildren()) do
					if f:IsA("Decal") then Cosm.saved[f] = Cosm.saved[f] or f.Transparency; f.Transparency = 1 end
				end
			elseif Cosm.saved[head] then
				head.Transparency = Cosm.saved[head]
				Cosm.saved[head] = nil
				for _, f in ipairs(head:GetChildren()) do
					if f:IsA("Decal") and Cosm.saved[f] then f.Transparency = Cosm.saved[f]; Cosm.saved[f] = nil end
				end
			end
		end
		-- Korblox = UMA peca so (coxa); canela e pe ficam escondidos (senao aparecem 3 pernas)
		for _, nm in ipairs({"RightUpperLeg", "RightLowerLeg", "RightFoot"}) do
			local p = ch:FindFirstChild(nm)
			if p and p:IsA("MeshPart") then
				if Cosm.Korblox then
					if not Cosm.saved[p] then Cosm.saved[p] = {p.MeshId, p.TextureID, p.Transparency} end
					if nm == "RightUpperLeg" then
						pcall(function() p.MeshId = KOR_MESH; p.TextureID = KOR_TEX end)
					else
						p.Transparency = 1
					end
				elseif Cosm.saved[p] then
					pcall(function() p.MeshId = Cosm.saved[p][1]; p.TextureID = Cosm.saved[p][2] end)
					p.Transparency = Cosm.saved[p][3] or 0
					Cosm.saved[p] = nil
				end
			end
		end
	end)
end
bind(LocalPlayer.CharacterAdded, function() task.wait(1); cosmApply() end)
task.spawn(function()
	while Alive do
		task.wait(2)
		if Cosm.Korblox or Cosm.Headless then cosmApply() end
	end
end)
onCleanup(function() Cosm.Korblox = false; Cosm.Headless = false; cosmApply() end)
onCleanup(function() Skin.Enabled = false; skRestoreAll() end)

-- ==========================================================
-- FLAGS ENGINE (valida, remove duplicadas e aplica uma a uma)
-- ==========================================================
local MAX_FLAGS = 5000
local FLAGS_SAVE = "delta_fastflags.txt"
local Flags = {Official = nil, OfficialCount = 0, Results = {}, Busy = false,
	opts = {onlyExisting = true, useOfficial = true, verify = true, blockRisky = true}}

local RISKY = {"crash", "assert", "abort", "terminate", "forcequit", "deadlock", "nullderef", "disablevalidation"}
local PREFIXES = {"DFFlag", "DFInt", "DFString", "DFLog", "SFFlag", "FFlag", "FInt", "FString", "FLog"}
local function stripPrefix(n)
	for _, p in ipairs(PREFIXES) do
		if n:sub(1, #p) == p then return n:sub(#p + 1) end
	end
	return n
end
local function riskOf(name)
	local l = string.lower(name)
	for _, r in ipairs(RISKY) do
		if l:find(r, 1, true) then return r end
	end
	return nil
end
local function normVal(v)
	v = tostring(v or "")
	v = v:gsub(",%s*$", "")
	v = trim(v)
	if v:match('^"[^{%[]*"$') then v = v:sub(2, -2) end
	local l = string.lower(v)
	if l == "true" then v = "True" elseif l == "false" then v = "False" end
	return v
end

-- JSON aninhado ou "Nome=Valor" / "Nome: Valor"
local function parseEntries(content)
	local entries = {}
	if content:match("^%s*{") then
		local pos, len = 1, #content
		local function skipWS()
			while pos <= len and content:sub(pos, pos):match("%s") do pos = pos + 1 end
		end
		local function readStr()
			pos = pos + 1
			local st = pos
			while pos <= len do
				local c = content:sub(pos, pos)
				if c == "\\" then
					pos = pos + 2
				elseif c == '"' then
					local r = content:sub(st, pos - 1)
					pos = pos + 1
					return r
				else
					pos = pos + 1
				end
			end
			return content:sub(st, pos - 1)
		end
		local function readVal()
			skipWS()
			local c = content:sub(pos, pos)
			if c == '"' then
				return readStr()
			elseif c == "{" or c == "[" then
				local d, st, op, cl = 0, pos, c, (c == "{") and "}" or "]"
				repeat
					local ch = content:sub(pos, pos)
					if ch == op then d = d + 1 elseif ch == cl then d = d - 1 end
					pos = pos + 1
				until d == 0 or pos > len
				return (content:sub(st, pos - 1):gsub("%s+", " "))
			else
				local st = pos
				while pos <= len and not content:sub(pos, pos):match("[,}%]\n]") do pos = pos + 1 end
				return trim(content:sub(st, pos - 1))
			end
		end
		while pos <= len and content:sub(pos, pos) ~= "{" do pos = pos + 1 end
		pos = pos + 1
		while pos <= len do
			skipWS()
			local c = content:sub(pos, pos)
			if c == "}" then break end
			if c == "," then
				pos = pos + 1
				skipWS()
			end
			if content:sub(pos, pos) == '"' then
				local key = readStr()
				skipWS()
				if content:sub(pos, pos) == ":" then pos = pos + 1 end
				local v = readVal()
				v = trim((v or ""):gsub(",%s*$", ""))
				if key ~= "" then entries[#entries + 1] = {name = key, val = v} end
			else
				pos = pos + 1
			end
		end
	else
		for line in content:gmatch("[^\r\n]+") do
			line = trim(line)
			if line ~= "" and not line:match("^[{%[%]}]") then
				local name, v = line:match('^"?([^"=:]+)"?%s*[=:]%s*"?(.-)"?%s*,?$')
				if not name then name, v = line:match("^(%S+)%s+(.+)$") end
				if name then
					name = name:gsub("%s", "")
					if name ~= "" then entries[#entries + 1] = {name = name, val = v or ""} end
				end
			end
		end
	end
	return entries
end

-- lista oficial de nomes de flags (internet) -> descobre quais existem de verdade
function Flags.fetchOfficial()
	if Flags.Official then return Flags.Official end
	local ok, body = pcall(function() return game:HttpGet(FLAGS_LIST_URL, true) end)
	if not ok or type(body) ~= "string" or #body < 2000 then return nil end
	local set, n = {}, 0
	for line in body:gmatch("[^\r\n]+") do
		local nm = line:match("^%s*%[[^%]]*%]%s*([%w_]+)") or line:match("^%s*([%w_]+)%s*$")
		if nm then
			set[nm] = true
			set[stripPrefix(nm)] = true
			n = n + 1
		end
	end
	if n < 100 then return nil end
	Flags.Official, Flags.OfficialCount = set, n
	return set
end

-- true = existe | false = nao existe | nil = nao da pra saber
local function flagExists(name, set)
	local cands = {name, stripPrefix(name)}
	if set then
		for _, c in ipairs(cands) do
			if set[c] then return true end
		end
	end
	if getfflag then
		for _, c in ipairs(cands) do
			local ok, v = pcall(getfflag, c)
			if ok and v ~= nil and tostring(v) ~= "" then return true end
		end
		return false
	end
	if set then return false end
	return nil
end

local function setOne(name, val)
	local tried = {}
	for _, c in ipairs({name, stripPrefix(name)}) do
		if c ~= "" and not tried[c] then
			tried[c] = true
			if setfflag and pcall(setfflag, c, val) then return true, c end
			if syn and syn.setfflag and pcall(syn.setfflag, c, val) then return true, c end
		end
	end
	local n = string.lower(name)
	local fps = tonumber(val)
	if fps and (n:find("fps", 1, true) or n:find("framerate", 1, true)) and setfpscap then
		if pcall(setfpscap, fps) then return true, name end
	end
	return false, nil
end

local function confirmed(used, val)
	if not getfflag then return false end
	local ok, cur = pcall(getfflag, used)
	return ok and cur ~= nil and string.lower(tostring(cur)) == string.lower(val)
end

function Flags.run(content, onProgress)
	local entries = parseEntries(content)
	local idx, list, dup = {}, {}, 0
	for _, e in ipairs(entries) do
		if e.name ~= "" then
			if idx[e.name] then
				list[idx[e.name]].val = e.val
				dup = dup + 1
			else
				list[#list + 1] = {name = e.name, val = e.val}
				idx[e.name] = #list
			end
		end
	end
	local extra = 0
	if #list > MAX_FLAGS then
		extra = #list - MAX_FLAGS
		for k = #list, MAX_FLAGS + 1, -1 do list[k] = nil end
	end
	local set = nil
	if Flags.opts.useOfficial then set = Flags.fetchOfficial() end
	local st = {total = #list, ok = 0, confirmed = 0, missing = 0, risky = 0, refused = 0, dup = dup, extra = extra,
		official = set ~= nil}
	Flags.Results = {}
	for i, e in ipairs(list) do
		local val = normVal(e.val)
		local res = {name = e.name, val = val, status = "ok"}
		local risk = Flags.opts.blockRisky and riskOf(e.name) or nil
		if risk then
			res.status, res.reason = "risco", "risco de crash (" .. risk .. ")"
			st.risky = st.risky + 1
		else
			local exists = flagExists(e.name, set)
			if exists == false and Flags.opts.onlyExisting then
				res.status, res.reason = "inexistente", "não existe nesta versão do Roblox"
				st.missing = st.missing + 1
			else
				local ok, used = setOne(e.name, val)
				if ok and Flags.opts.verify and not confirmed(used, val) then
					local alt = string.lower(val)
					if alt ~= val then pcall(setfflag, used, alt) end
					if not confirmed(used, val) and val:lower() == "true" then pcall(setfflag, used, "1") end
				end
				if ok then
					st.ok = st.ok + 1
					if Flags.opts.verify and confirmed(used, val) then
						res.confirmed = true
						st.confirmed = st.confirmed + 1
					end
				else
					res.status, res.reason = "recusada", "executor recusou"
					st.refused = st.refused + 1
				end
			end
		end
		Flags.Results[#Flags.Results + 1] = res
		if onProgress then onProgress(i, #list, res, st) end
		if i % 8 == 0 then task.wait(0.2) end
	end
	return st
end

function Flags.exportValid()
	local lines = {}
	for _, r in ipairs(Flags.Results) do
		if r.status == "ok" then
			lines[#lines + 1] = '  "' .. r.name .. '": ' .. HttpService:JSONEncode(r.val)
		end
	end
	return "{\n" .. table.concat(lines, ",\n") .. "\n}", #lines
end

-- ==========================================================
-- MODS (visual / desempenho)
-- ==========================================================
local Mods = {sky = {}, mineSky = nil, oof = {on = false, orig = {}}, fpsLbl = nil, fpsConn = nil, al = nil}

function Mods.graySky(on)
	if on then
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("Sky") or c:IsA("Atmosphere") then
				Mods.sky[#Mods.sky + 1] = c
				c.Parent = nil
			end
		end
		local a = Instance.new("Atmosphere")
		a.Color, a.Decay = Color3.fromRGB(150, 150, 155), Color3.fromRGB(150, 150, 155)
		a.Density, a.Offset, a.Glare, a.Haze = 0.3, 1, 0, 0
		a.Parent = Lighting
		Mods.mineSky = a
	else
		if Mods.mineSky then Mods.mineSky:Destroy(); Mods.mineSky = nil end
		for _, c in ipairs(Mods.sky) do c.Parent = Lighting end
		Mods.sky = {}
	end
end

local function oofApply(char)
	task.spawn(function()
		local head = char:WaitForChild("Head", 5)
		local d = head and head:WaitForChild("Died", 5)
		if d and Mods.oof.on then
			Mods.oof.orig[d] = Mods.oof.orig[d] or d.SoundId
			d.SoundId = "rbxasset://sounds/uuhhh.mp3"
		end
	end)
end
bind(LocalPlayer.CharacterAdded, oofApply)
function Mods.oofToggle(on)
	Mods.oof.on = on
	if on then
		if LocalPlayer.Character then oofApply(LocalPlayer.Character) end
	else
		for d, id in pairs(Mods.oof.orig) do
			if d.Parent then d.SoundId = id end
		end
		Mods.oof.orig = {}
	end
end

function Mods.showFps(on)
	if Mods.fpsConn then Mods.fpsConn:Disconnect(); Mods.fpsConn = nil end
	if Mods.fpsLbl then Mods.fpsLbl:Destroy(); Mods.fpsLbl = nil end
	if not on then return end
	Mods.fpsLbl = new("TextLabel", {Size = UDim2.fromOffset(160, 22), Position = UDim2.new(1, -170, 0, 6),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, TextColor3 = Color3.new(1, 1, 1),
		Font = F_BOLD, TextSize = 12, Text = "FPS: --", ZIndex = 60}, Gui)
	round(Mods.fpsLbl, 6)
	local frames, t0 = 0, os.clock()
	Mods.fpsConn = RunService.RenderStepped:Connect(function()
		frames = frames + 1
		local dt = os.clock() - t0
		if dt >= 0.5 and Mods.fpsLbl then
			Mods.fpsLbl.Text = ("FPS: %d  Ping: %dms"):format(math.floor(frames / dt), math.floor(getPing()))
			frames, t0 = 0, os.clock()
		end
	end)
end

function Mods.antiLag(on)
	pcall(function()
		local r = settings().Rendering
		if on then
			Mods.al = {q = r.QualityLevel, sh = Lighting.GlobalShadows, deco = Workspace.Terrain.Decoration}
			r.QualityLevel = Enum.QualityLevel.Level01
			Lighting.GlobalShadows = false
			Workspace.Terrain.Decoration = false
		elseif Mods.al then
			r.QualityLevel = Mods.al.q
			Lighting.GlobalShadows = Mods.al.sh
			Workspace.Terrain.Decoration = Mods.al.deco
			Mods.al = nil
		end
	end)
end

function Mods.stretch(pct)
	pcall(function() RunService:UnbindFromRenderStep("AHKStretch") end)
	if pct >= 100 then return end
	local f = pct / 100
	RunService:BindToRenderStep("AHKStretch", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = Workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, f, 0, 0, 0, 1)
	end)
end
onCleanup(function()
	Mods.graySky(false)
	Mods.oofToggle(false)
	Mods.showFps(false)
	Mods.antiLag(false)
	pcall(function() RunService:UnbindFromRenderStep("AHKStretch") end)
end)

-- ==========================================================
-- FONTES (lista vem do arquivo AHKSkil/fonts.txt)
-- ==========================================================
local FONTS_TEMPLATE = [[# FONTES - uma por linha (linhas com # sao ignoradas)
# Aceita nomes de Enum.Font (Gotham, GothamBold, Arcade, Fantasy, SciFi, Bangers, Creepster,
# FredokaOne, Oswald, PermanentMarker, Sarpanch, Ubuntu, Michroma, Merriweather, Highway...)
# ou um caminho de familia: rbxasset://fonts/families/GothamSSm.json
Gotham
GothamBold
Arcade
Fantasy
SciFi
Bangers
Creepster
FredokaOne
Oswald
PermanentMarker
Sarpanch
Ubuntu
Michroma
Highway
]]

local Fonts = {list = {}, orig = {}, current = nil, token = 0, conn = nil}
local function fontIsText(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end

function Fonts.loadList()
	local raw = readF("fonts.txt")
	if not raw then
		raw = FONTS_TEMPLATE
		writeF("fonts.txt", raw)
	end
	local out = {}
	for line in raw:gmatch("[^\r\n]+") do
		line = trim(line)
		if line ~= "" and line:sub(1, 1) ~= "#" then out[#out + 1] = line end
	end
	Fonts.list = out
	return out
end

function Fonts.resolve(name)
	local ok, f = pcall(function() return Enum.Font[name] end)
	if ok and f then return "enum", f end
	if name:match("^rbxasset") then
		local ok2, face = pcall(Font.new, name)
		if ok2 and face then return "face", face end
	end
	return nil, nil
end

local function fontApplyTo(o, kind, val)
	if Fonts.orig[o] == nil then Fonts.orig[o] = o.FontFace end
	if kind == "enum" then o.Font = val else o.FontFace = val end
end

function Fonts.restore()
	Fonts.token = Fonts.token + 1
	Fonts.current = nil
	local arr = {}
	for o, face in pairs(Fonts.orig) do arr[#arr + 1] = {o, face} end
	Fonts.orig = {}
	task.spawn(function()
		for i, pair in ipairs(arr) do
			if pair[1].Parent then pcall(function() pair[1].FontFace = pair[2] end) end
			if i % 150 == 0 then task.wait() end
		end
	end)
end

function Fonts.apply(name)
	local kind, val = Fonts.resolve(name)
	if not kind then
		Log("fonte inválida no arquivo: " .. tostring(name))
		return false
	end
	Fonts.token = Fonts.token + 1
	local tk = Fonts.token
	Fonts.current = {kind, val}
	task.spawn(function()
		local n = 0
		for _, d in ipairs(PlayerGui:GetDescendants()) do
			if Fonts.token ~= tk then return end
			if fontIsText(d) and not d:IsDescendantOf(Gui) then pcall(fontApplyTo, d, kind, val) end
			n = n + 1
			if n % 150 == 0 then task.wait() end
		end
	end)
	if not Fonts.conn then
		Fonts.conn = bind(PlayerGui.DescendantAdded, function(d)
			if Fonts.current and fontIsText(d) and not d:IsDescendantOf(Gui) then
				task.defer(function()
					if Fonts.current then pcall(fontApplyTo, d, Fonts.current[1], Fonts.current[2]) end
				end)
			end
		end)
	end
	return true
end
onCleanup(function() Fonts.restore() end)

-- ==========================================================
-- MACRO (arquivo AHKSkil/hotkey.txt)
-- ==========================================================
local HOTKEY_TEMPLATE = [[# HOTKEY - macros (o script le este arquivo e segue exatamente o que estiver aqui)
# Formato:   GATILHO -> acao ; acao ; acao
# Gatilhos:  Z X C V F Soru One Two Three Four
# Acoes:
#   key Z          aperta a skill Z        |  key Z 0.3   aperta e segura 0.3s  |  key Z x3  aperta 3 vezes
#   hold Z 0.5     segura a skill Z por 0.5s
#   wait 0.15      espera 0.15s
#   equip sword    troca de arma (melee, fruit, sword, gun ou parte do nome da arma)
#   click          toque no centro da tela (M1)
#   face           vira o boneco para a direcao da camera
# Exemplos (tire o # do comeco para ativar):
# F -> wait 0.15 ; key Z
# Soru -> equip sword ; key Z ; key X
]]

local Macro = {On = false, rules = {}, errors = {}, count = 0, text = nil, onReload = nil}

function Macro.parseAction(str)
	local cmd, rest = str:match("^(%S+)%s*(.-)$")
	cmd = string.lower(cmd or "")
	if cmd == "key" or cmd == "tap" or cmd == "hold" then
		local toks = {}
		for t in rest:gmatch("%S+") do toks[#toks + 1] = t end
		if #toks == 0 then return nil, cmd .. " sem tecla" end
		local name = SKILL_CANON[string.lower(toks[1])]
		if not name then return nil, "tecla '" .. toks[1] .. "' inválida" end
		local hold, count = 0, 1
		for k = 2, #toks do
			local x = toks[k]:match("^[xX](%d+)$")
			if x then
				count = math.clamp(tonumber(x), 1, 20)
			else
				local n = tonumber(toks[k])
				if n then hold = math.clamp(n, 0, 10) else return nil, "argumento '" .. toks[k] .. "' inválido" end
			end
		end
		if cmd == "hold" and hold == 0 then hold = 0.3 end
		return {type = "key", name = name, hold = hold, count = count}
	elseif cmd == "wait" or cmd == "delay" then
		local n = tonumber(rest)
		if not n then return nil, "wait precisa de um número" end
		return {type = "wait", t = math.clamp(n, 0, 10)}
	elseif cmd == "equip" then
		if rest == "" then return nil, "equip sem nome da arma" end
		return {type = "equip", what = rest}
	elseif cmd == "click" then
		return {type = "click"}
	elseif cmd == "face" then
		return {type = "face"}
	end
	return nil, "ação '" .. cmd .. "' desconhecida"
end

function Macro.parseLine(line, no)
	local trig, acts = line:match("^(%S+)%s*%-%>%s*(.+)$")
	if not trig then return nil, "linha " .. no .. ": use  GATILHO -> ação ; ação" end
	local canon = SKILL_CANON[string.lower(trig)]
	if not canon then return nil, "linha " .. no .. ": gatilho '" .. trig .. "' inválido" end
	local list = {}
	for part in (acts .. ";"):gmatch("([^;]*);") do
		part = trim(part)
		if part ~= "" then
			local a, err = Macro.parseAction(part)
			if not a then return nil, "linha " .. no .. ": " .. err end
			list[#list + 1] = a
		end
	end
	if #list == 0 then return nil, "linha " .. no .. ": sem ações" end
	return {trigger = canon, actions = list}
end

function Macro.parse(content)
	local rules, errors, n, no = {}, {}, 0, 0
	for line in (content .. "\n"):gmatch("([^\n]*)\n") do
		no = no + 1
		line = trim(line:gsub("\r", ""))
		if line ~= "" and line:sub(1, 1) ~= "#" and line:sub(1, 2) ~= "--" then
			line = line:gsub("=>", "->")
			local r, err = Macro.parseLine(line, no)
			if r then
				local key = string.lower(r.trigger)
				rules[key] = rules[key] or {}
				table.insert(rules[key], r)
				n = n + 1
			else
				errors[#errors + 1] = err
			end
		end
	end
	return rules, errors, n
end

function Macro.reload(content)
	local rules, errors, n = Macro.parse(content)
	Macro.rules, Macro.errors, Macro.count, Macro.text = rules, errors, n, content
	Log("hotkey: " .. n .. " macro(s) carregada(s), " .. #errors .. " erro(s)")
	if Macro.onReload then Macro.onReload() end
end

function Macro.exec(rule)
	for _, a in ipairs(rule.actions) do
		if not Macro.On then return end
		if a.type == "key" then
			for i = 1, a.count do
				Skills.press(a.name, a.hold)
				if i < a.count then task.wait(0.05) end
			end
		elseif a.type == "wait" then
			task.wait(a.t)
		elseif a.type == "equip" then
			local found = equipSmart(a.what)
			if not found then Log("macro: arma '" .. a.what .. "' não encontrada") end
		elseif a.type == "click" then
			Skills.clickCenter()
		elseif a.type == "face" then
			faceCamera()
		end
	end
end

Triggers.on(function(name)
	if not Macro.On or Macro.count == 0 then return end
	local list = Macro.rules[string.lower(name)]
	if not list then return end
	if not Lock.acquire() then return end
	local ok, e = pcall(function()
		for _, r in ipairs(list) do Macro.exec(r) end
	end)
	Lock.release(0.5)
	if not ok then Log("macro erro: " .. tostring(e)) end
end)

task.spawn(function()
	local raw = readF("hotkey.txt")
	if not raw then
		raw = HOTKEY_TEMPLATE
		writeF("hotkey.txt", raw)
	end
	Macro.reload(raw)
	while Alive do
		task.wait(1)
		local cur = readF("hotkey.txt")
		if cur and cur ~= Macro.text then Macro.reload(cur) end
	end
end)

-- ==========================================================
-- JANELAS AHK (Soru / Combo)
-- ==========================================================
local PURPLE = Color3.fromRGB(170, 120, 255)
local WIN_BG = Color3.fromRGB(14, 12, 22)
local WIN_ROW = Color3.fromRGB(26, 21, 40)
local WIN_BOX = Color3.fromRGB(32, 28, 48)
local DEF_T = 0.2 -- padrao de delay/hold

local Cats = {
	{name = "Melee", tip = "Melee",      slot = "One",   keys = {"Z", "X", "C"}},
	{name = "Fruit", tip = "Blox Fruit", slot = "Two",   keys = {"Z", "X", "C", "V", "F"}},
	{name = "Sword", tip = "Sword",      slot = "Three", keys = {"Z", "X"}},
	{name = "Gun",   tip = "Gun",        slot = "Four",  keys = {"Z", "X"}},
}
local catInfo = {}
for _, c in ipairs(Cats) do catInfo[c.name] = c end

local function clampNum(v, d)
	local n = tonumber(v)
	if not n then return d end
	return math.clamp(n, 0, 5)
end
local function numTxt(s, d) return clampNum(tostring(s):match("[%d%.]+"), d) end

local function winBtn(parent, text, size, pos, bg)
	local b = new("TextButton", {Size = size, Position = pos, BackgroundColor3 = bg or WIN_BOX, TextColor3 = C.text,
		Font = F_BOLD, TextSize = 10, Text = text, AutoButtonColor = false}, parent)
	round(b, 6)
	return b
end

local function miniSwitch(parent, pos, onTap)
	local pill = new("TextButton", {Size = UDim2.fromOffset(40, 20), Position = pos, BackgroundColor3 = C.off, Text = "",
		AutoButtonColor = false}, parent)
	round(pill, 10)
	local knob = new("Frame", {Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = C.text,
		BorderSizePixel = 0}, pill)
	round(knob, 7)
	local function set(on)
		tween(pill, 0.12, {BackgroundColor3 = on and C.accent or C.off})
		tween(knob, 0.12, {Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)})
	end
	pill.MouseButton1Click:Connect(onTap)
	return set
end


local function heldTip()
	local ch = LocalPlayer.Character
	for _, t in ipairs(ch and ch:GetChildren() or {}) do
		if t:IsA("Tool") then return t.ToolTip end
	end
	return nil
end
local function ensureHeld(tip, slot)
	for attempt = 1, 4 do
		if heldTip() == tip then
			if attempt > 1 then task.wait(0.15) end -- painel de skills atualiza
			return true
		end
		local found = equipByTip(tip)
		if not found and slot then Skills.press(slot) end
		task.wait(math.max(Cfg.waitEquip, 0.12) + 0.05 * attempt)
	end
	return heldTip() == tip
end

local function makeAhk(kind, winOffset, btnPos)
	local A = {On = false, Queue = {}, Cfg = {}, Win = nil, Btn = nil, MacroBtn = nil, Mod = "V2", status = nil}
	for _, c in ipairs(Cats) do
		A.Cfg[c.name] = {}
		for _, k in ipairs(c.keys) do A.Cfg[c.name][k] = {on = false, delay = DEF_T, hold = DEF_T} end
	end
	local fileName = "ahk_" .. string.lower(kind) .. ".json"

	local function normalize()
		local inQ = {}
		local clean = {}
		for _, st in ipairs(A.Queue) do
			local d = A.Cfg[st.cat] and A.Cfg[st.cat][st.key]
			local id = st.cat .. "_" .. st.key
			if d and d.on and not inQ[id] then
				inQ[id] = true
				clean[#clean + 1] = st
			end
		end
		for _, c in ipairs(Cats) do
			for _, k in ipairs(c.keys) do
				local d = A.Cfg[c.name][k]
				if d.on and not inQ[c.name .. "_" .. k] then
					clean[#clean + 1] = {cat = c.name, key = k, switchDelay = 0.15}
				end
			end
		end
		A.Queue = clean
	end

	function A.export()
		local data = {mod = A.Mod, queue = {}, cfg = {}}
		for _, st in ipairs(A.Queue) do
			data.queue[#data.queue + 1] = {cat = st.cat, key = st.key, sw = st.switchDelay}
		end
		for _, c in ipairs(Cats) do
			for _, k in ipairs(c.keys) do
				local d = A.Cfg[c.name][k]
				data.cfg[c.name .. "_" .. k] = {on = d.on, delay = d.delay, hold = d.hold}
			end
		end
		return HttpService:JSONEncode(data)
	end

	function A.import(json)
		local ok, data = pcall(function() return HttpService:JSONDecode(json) end)
		if not ok or type(data) ~= "table" then return false, "JSON inválido" end
		if data.mod == "V1" or data.mod == "V2" then A.Mod = data.mod end
		if type(data.cfg) == "table" then
			for _, c in ipairs(Cats) do
				for _, k in ipairs(c.keys) do
					local s = data.cfg[c.name .. "_" .. k]
					if type(s) == "table" then
						local d = A.Cfg[c.name][k]
						d.on = (s.on == true)
						d.delay = clampNum(s.delay, DEF_T)
						d.hold = clampNum(s.hold, DEF_T)
					end
				end
			end
		end
		A.Queue = {}
		if type(data.queue) == "table" then
			for _, q in ipairs(data.queue) do
				if type(q) == "table" and A.Cfg[q.cat] and A.Cfg[q.cat][q.key] then
					A.Queue[#A.Queue + 1] = {cat = q.cat, key = q.key, switchDelay = clampNum(q.sw, 0.15)}
				end
			end
		end
		normalize()
		return true
	end

	function A.reset()
		for _, c in ipairs(Cats) do
			for _, k in ipairs(c.keys) do
				local d = A.Cfg[c.name][k]
				d.on, d.delay, d.hold = false, DEF_T, DEF_T
			end
		end
		A.Queue = {}
		A.Mod = "V2"
	end

	local saved = readF(fileName)
	if saved then A.import(saved) end

	function A.run()
		if not A.On then return end
		if #A.Queue == 0 then
			Log("AHK " .. kind .. ": fila vazia - ligue as skills na janela")
			if A.status then A.status("Fila vazia: ligue skills na janela", C.gold) end
			return
		end
		if not Lock.acquire() then return end
		local q = {}
		for _, st in ipairs(A.Queue) do q[#q + 1] = st end
		task.spawn(function()
			if A.status then A.status("Executando fila...", C.gold) end
			local ok, err = pcall(function()
				local lastCat = nil
				if kind == "Soru" then
					-- espera a animacao do Soru terminar (o boneco parar de deslizar) antes de usar a fila
					local t0, calm = os.clock(), 0
					while os.clock() - t0 < 1.4 do
						local ch = LocalPlayer.Character
						local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
						local v = hrp and hrp.AssemblyLinearVelocity or Vector3.new()
						if Vector3.new(v.X, 0, v.Z).Magnitude < 10 then calm = calm + RunService.Heartbeat:Wait() else calm = 0; RunService.Heartbeat:Wait() end
						if calm >= 0.12 then break end
					end
					task.wait(Cfg.soruWait or 0.25)
				end
				for idx, st in ipairs(q) do
					local d = A.Cfg[st.cat][st.key]
					if d.on then
						local info = catInfo[st.cat]
						if lastCat and lastCat ~= st.cat then task.wait(math.clamp(st.switchDelay or 0.15, 0, 5)) end
						-- sempre coloca na mao o que foi escolhido (confere antes de CADA skill)
						ensureHeld(info.tip, info.slot)
						lastCat = st.cat
						if d.delay > 0 then task.wait(d.delay) end
						Skills.press(st.key, d.hold)
						if A.status then A.status(("[%d] %s %s enviado"):format(idx, st.cat, st.key), C.good) end
						RunService.Heartbeat:Wait()
					end
				end
			end)
			task.wait(0.15)
			Lock.release(0.8)
			if A.status then A.status(ok and "Pronto" or ("Erro: " .. tostring(err)), ok and C.good or C.bad) end
		end)
	end

	local buildWindow

	local function rebuild()
		if not A.Win then return end
		local vis, pos = A.Win.Visible, A.Win.Position
		A.Win:Destroy()
		A.Win = buildWindow()
		A.Win.Position = pos
		A.Win.Visible = vis
	end

	function buildWindow()
		local W = new("Frame", {Size = UDim2.fromOffset(560, 330), Position = UDim2.new(0.5, winOffset, 0.5, winOffset),
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WIN_BG, BorderSizePixel = 0, Active = true, ZIndex = 30}, Gui)
		round(W, 12)
		stroke(W, Color3.fromRGB(120, 70, 230), 1.5)
		local WS = new("UIScale", {Scale = math.min(1, Scale.Scale * 1.0)}, W)
		local H = new("Frame", {Size = UDim2.new(1, -120, 0, 34), BackgroundTransparency = 1}, W)
		txt(H, kind == "Soru" and "AHK SORU" or "AHK COMBO", 13, PURPLE, F_BOLD, {Size = UDim2.new(1, 0, 1, 0),
			Position = UDim2.fromOffset(12, 0)})
		makeDrag(H, nil, W)
		winBtn(W, "-", UDim2.fromOffset(28, 24), UDim2.new(1, -36, 0, 5)).MouseButton1Click:Connect(function() W.Visible = false end)

		local L = new("Frame", {Size = UDim2.fromOffset(262, 280), Position = UDim2.fromOffset(10, 40),
			BackgroundColor3 = Color3.fromRGB(20, 16, 30), BorderSizePixel = 0}, W)
		round(L, 8)
		local R = new("Frame", {Size = UDim2.fromOffset(268, 280), Position = UDim2.fromOffset(282, 40),
			BackgroundColor3 = Color3.fromRGB(20, 16, 30), BorderSizePixel = 0}, W)
		round(R, 8)

		-- ===== direita: fila + botoes =====
		txt(R, "FILA DO COMBO", 10, PURPLE, F_BOLD, {Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 6)})
		local QS = new("ScrollingFrame", {Size = UDim2.new(1, -16, 0, 148), Position = UDim2.fromOffset(8, 26),
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y}, R)
		new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, QS)
		local setters, delayBoxes, holdBoxes = {}, {}, {}

		local redrawQueue
		function redrawQueue()
			for _, c in ipairs(QS:GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			local order, prev = 0, nil
			for idx, st in ipairs(A.Queue) do
				if prev and prev ~= st.cat then
					order = order + 1
					local sw = new("Frame", {Size = UDim2.new(1, -4, 0, 22), BackgroundColor3 = WIN_BG, BorderSizePixel = 0,
						LayoutOrder = order}, QS)
					round(sw, 4)
					txt(sw, "Delay da troca de arma", 9, C.gold, F_BOLD, {Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(8, 0)})
					local box = new("TextBox", {Size = UDim2.fromOffset(52, 16), Position = UDim2.new(1, -56, 0, 3),
						BackgroundColor3 = WIN_BOX, TextColor3 = C.gold, Text = (st.switchDelay or 0.15) .. "s",
						ClearTextOnFocus = false, Font = F_BOLD, TextSize = 9}, sw)
					round(box, 4)
					box.FocusLost:Connect(function()
						st.switchDelay = numTxt(box.Text, 0.15)
						box.Text = st.switchDelay .. "s"
					end)
				end
				order = order + 1
				local d = A.Cfg[st.cat][st.key]
				local row = new("Frame", {Size = UDim2.new(1, -4, 0, 26), BackgroundColor3 = WIN_BG, BorderSizePixel = 0,
					LayoutOrder = order}, QS)
				round(row, 4)
				txt(row, ("[%d] %s %s  D:%ss H:%ss"):format(idx, st.cat, st.key, d.delay, d.hold), 9, C.text, F_BOLD,
					{Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(8, 0)})
				local del = winBtn(row, "x", UDim2.fromOffset(18, 18), UDim2.new(1, -22, 0.5, -9))
				del.TextColor3 = C.bad
				del.MouseButton1Click:Connect(function()
					d.on = false
					local sset = setters[st.cat .. "_" .. st.key]
					if sset then sset(false) end
					for i2, q in ipairs(A.Queue) do
						if q == st then table.remove(A.Queue, i2); break end
					end
					redrawQueue()
				end)
				prev = st.cat
			end
		end

		local stl = txt(R, "Pronto", 9, C.good, Enum.Font.Code, {Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 258),
			TextTruncate = Enum.TextTruncate.AtEnd})
		A.status = function(t, col)
			if stl.Parent then stl.Text = t; stl.TextColor3 = col or C.good end
		end
		if kind == "Soru" then A.status("Gatilho: Soru (botão aprendido, remote ou movimento)", C.dim) end

		local smart = winBtn(R, "DELAY SMART", UDim2.new(0.5, -12, 0, 26), UDim2.fromOffset(8, 180))
		smart.TextColor3 = C.gold
		local runBtn = winBtn(R, "RODAR FILA", UDim2.new(0.5, -12, 0, 26), UDim2.new(0.5, 4, 0, 180), C.accent)
		local resetBtn = winBtn(R, "RESET", UDim2.new(0.33, -8, 0, 26), UDim2.fromOffset(8, 212))
		resetBtn.TextColor3 = C.bad
		local saveBtn = winBtn(R, "SAVE", UDim2.new(0.33, -8, 0, 26), UDim2.new(0.33, 0, 0, 212))
		local shareBtn = winBtn(R, "SHARE", UDim2.new(0.33, -8, 0, 26), UDim2.new(0.66, 0, 0, 212))

		smart.MouseButton1Click:Connect(function()
			local ping = LocalPlayer:GetNetworkPing()
			local prev = nil
			for idx, st in ipairs(A.Queue) do
				local d = A.Cfg[st.cat][st.key]
				local v = (idx == 1) and math.max(0.05, ping * 1.2) or math.max(0.04, ping * 0.9)
				if prev and prev ~= st.cat then st.switchDelay = math.clamp(tonumber(("%.2f"):format(ping * 1.5)), 0.15, 5) end
				d.delay = tonumber(("%.2f"):format(v))
				local tb = delayBoxes[st.cat .. "_" .. st.key]
				if tb then tb.Text = d.delay .. "s" end
				prev = st.cat
			end
			redrawQueue()
			A.status("Delays calculados pelo ping", C.good)
		end)
		runBtn.MouseButton1Click:Connect(function()
			if #A.Queue == 0 then A.status("Fila vazia: ligue as skills", C.bad) return end
			A.run()
		end)
		resetBtn.MouseButton1Click:Connect(function()
			A.reset()
			rebuild()
			A.status("Resetado", C.good)
		end)
		saveBtn.MouseButton1Click:Connect(function()
			local ok = writeF(fileName, A.export())
			A.status(ok and "Salvo em AHKSkil/" .. fileName or "Não foi possível salvar (executor sem arquivos)", ok and C.good or C.bad)
		end)

		-- share: copiar / importar
		local share = new("Frame", {Size = UDim2.fromOffset(500, 210), Position = UDim2.fromOffset(30, 60), BackgroundColor3 = WIN_BG,
			Visible = false, ZIndex = 40}, W)
		round(share, 10)
		stroke(share, PURPLE, 1.5)
		txt(share, "SHARE: copie o texto abaixo ou cole uma config e toque em Importar", 10, PURPLE, F_BOLD,
			{Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), ZIndex = 41})
		local shScroll = new("ScrollingFrame", {Size = UDim2.new(1, -20, 0, 120), Position = UDim2.fromOffset(10, 30),
			BackgroundColor3 = WIN_ROW, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41}, share)
		round(shScroll, 6)
		local shBox = new("TextBox", {Size = UDim2.new(1, -8, 0, 100), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			TextColor3 = C.text, Font = Enum.Font.Code, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, MultiLine = true, ClearTextOnFocus = false, TextWrapped = true,
			Text = "", ZIndex = 42}, shScroll)
		local shMsg = txt(share, "", 9, C.good, Enum.Font.Code, {Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(10, 154), ZIndex = 41})
		local shCopy = winBtn(share, "COPIAR", UDim2.fromOffset(110, 28), UDim2.fromOffset(10, 172))
		local shImp = winBtn(share, "IMPORTAR", UDim2.fromOffset(110, 28), UDim2.fromOffset(128, 172), C.accent)
		local shClose = winBtn(share, "FECHAR", UDim2.fromOffset(110, 28), UDim2.new(1, -120, 0, 172))
		for _, b in ipairs({shCopy, shImp, shClose}) do b.ZIndex = 41 end
		shareBtn.MouseButton1Click:Connect(function()
			shBox.Text = A.export()
			shMsg.Text = ""
			share.Visible = true
		end)
		shClose.MouseButton1Click:Connect(function() share.Visible = false end)
		shCopy.MouseButton1Click:Connect(function()
			local ok = pcall(function() setclipboard(shBox.Text) end)
			shMsg.Text = ok and "Copiado!" or "Executor sem setclipboard: selecione e copie o texto"
			shMsg.TextColor3 = ok and C.good or C.bad
		end)
		shImp.MouseButton1Click:Connect(function()
			local ok, err = A.import(shBox.Text)
			if ok then
				share.Visible = false
				rebuild()
				A.status("Config importada", C.good)
			else
				shMsg.Text = tostring(err)
				shMsg.TextColor3 = C.bad
			end
		end)

		if kind == "Combo" then -- botao flutuante MACRO executa a fila
			local macroTog = winBtn(W, "MACRO", UDim2.fromOffset(56, 24), UDim2.new(1, -100, 0, 5))
			local function setMacroBtn(on)
				if on and not A.MacroBtn then
					local b = new("TextButton", {Size = UDim2.fromOffset(70, 36), Position = UDim2.fromScale(0.85, 0.4),
						BackgroundColor3 = WIN_BG, Text = "MACRO", TextColor3 = PURPLE, Font = Enum.Font.GothamBlack,
						TextSize = 12, AutoButtonColor = false, ZIndex = 46}, Gui)
					round(b, 8)
					stroke(b, Color3.fromRGB(150, 100, 255), 1.5)
					makeDrag(b, function() A.run() end)
					A.MacroBtn = b
				elseif not on and A.MacroBtn then
					A.MacroBtn:Destroy()
					A.MacroBtn = nil
				end
				macroTog.TextColor3 = A.MacroBtn and C.good or PURPLE
			end
			macroTog.MouseButton1Click:Connect(function() setMacroBtn(not A.MacroBtn) end)
			setMacroBtn(A.MacroBtn ~= nil or true)
		end

		-- ===== esquerda: modo, categorias e skills =====
		txt(L, "MODO:", 10, C.text, F_BOLD, {Size = UDim2.new(0.3, 0, 0, 22), Position = UDim2.fromOffset(10, 6)})
		local modBtn = winBtn(L, "", UDim2.fromOffset(150, 22), UDim2.new(1, -160, 0, 6))
		modBtn.TextColor3 = PURPLE
		local function modText() modBtn.Text = (A.Mod == "V2") and "V2: troca por tipo" or "V1: troca por slot" end
		modText()
		modBtn.MouseButton1Click:Connect(function()
			A.Mod = (A.Mod == "V2") and "V1" or "V2"
			modText()
		end)

		local tabs, pages = {}, {}
		local function showCat(n)
			for name, pg in pairs(pages) do pg.Visible = (name == n) end
			for name, b in pairs(tabs) do b.TextColor3 = (name == n) and PURPLE or Color3.fromRGB(190, 190, 205) end
		end
		for ci, c in ipairs(Cats) do
			local name = c.name
			local tb = new("TextButton", {Size = UDim2.new(0.25, 0, 0, 22), Position = UDim2.new((ci - 1) * 0.25, 0, 0, 34),
				BackgroundTransparency = 1, Text = name, Font = F_BOLD, TextSize = 11}, L)
			tabs[name] = tb
			tb.MouseButton1Click:Connect(function() showCat(name) end)
			local pg = new("ScrollingFrame", {Size = UDim2.new(1, -12, 0, 214), Position = UDim2.fromOffset(6, 60),
				BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, L)
			new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, pg)
			pages[name] = pg
			for ki, key in ipairs(c.keys) do
				local cfg = A.Cfg[name][key]
				local id = name .. "_" .. key
				local row = new("Frame", {Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = WIN_ROW, BorderSizePixel = 0,
					LayoutOrder = ki}, pg)
				round(row, 6)
				txt(row, "Skill " .. key, 10, C.text, F_BOLD, {Size = UDim2.fromOffset(46, 30), Position = UDim2.fromOffset(6, 0)})
				local function box(x, ph, val)
					local tb2 = new("TextBox", {Size = UDim2.fromOffset(52, 22), Position = UDim2.fromOffset(x, 4),
						BackgroundColor3 = WIN_BG, TextColor3 = PURPLE, Text = val .. "s", PlaceholderText = ph,
						ClearTextOnFocus = false, Font = F_BOLD, TextSize = 9}, row)
					round(tb2, 4)
					return tb2
				end
				local dBox, hBox = box(54, "Delay", cfg.delay), box(112, "Hold", cfg.hold)
				delayBoxes[id], holdBoxes[id] = dBox, hBox
				dBox.FocusLost:Connect(function()
					cfg.delay = numTxt(dBox.Text, DEF_T)
					dBox.Text = cfg.delay .. "s"
					redrawQueue()
				end)
				hBox.FocusLost:Connect(function()
					cfg.hold = numTxt(hBox.Text, DEF_T)
					hBox.Text = cfg.hold .. "s"
					redrawQueue()
				end)
				local set
				set = miniSwitch(row, UDim2.new(1, -48, 0.5, -10), function()
					cfg.on = not cfg.on
					set(cfg.on)
					if cfg.on then
						A.Queue[#A.Queue + 1] = {cat = name, key = key, switchDelay = 0.15}
					else
						for i2, q in ipairs(A.Queue) do
							if q.cat == name and q.key == key then table.remove(A.Queue, i2); break end
						end
					end
					redrawQueue()
				end)
				setters[id] = set
				set(cfg.on)
			end
		end
		showCat("Melee")
		redrawQueue()
		return W
	end

	local function buildButton()
		local b = new("ImageButton", {Size = UDim2.fromOffset(56, 56), Position = btnPos, BackgroundColor3 = WIN_BG, Image = "",
			ScaleType = Enum.ScaleType.Crop, AutoButtonColor = false, ZIndex = 45}, Gui)
		round(b, 28)
		stroke(b, Color3.fromRGB(150, 100, 255), 2)
		txt(b, kind == "Soru" and "SORU" or "COMBO", 9, PURPLE, F_BOLD, {Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 46})
		task.spawn(function()
			local ok, asset = pcall(function()
				writefile("ahk_win_btn.jpg", game:HttpGet(AHK_BTN_URL))
				return getcustomasset("ahk_win_btn.jpg")
			end)
			if ok and asset and b.Parent then b.Image = asset end
		end)
		makeDrag(b, function() if A.Win then A.Win.Visible = not A.Win.Visible end end)
		return b
	end

	function A.set(on)
		A.On = on
		if on then
			if not A.Win then A.Win = buildWindow() end
			if not A.Btn then A.Btn = buildButton() end
			A.Win.Visible = true
		else
			if A.Win then A.Win:Destroy(); A.Win = nil end
			if A.Btn then A.Btn:Destroy(); A.Btn = nil end
			if A.MacroBtn then A.MacroBtn:Destroy(); A.MacroBtn = nil end
			A.status = nil
		end
	end
	return A
end

local ahkSoru = makeAhk("Soru", 0, UDim2.fromScale(0.03, 0.55))
local ahkCombo = makeAhk("Combo", 16, UDim2.fromScale(0.03, 0.72))
Triggers.on(function(name)
	if name == "Soru" and ahkSoru.On then ahkSoru.run() end
end)
onCleanup(function() ahkSoru.set(false); ahkCombo.set(false) end)

-- ==========================================================
-- FZ / FC  (F da Portal -> Z  |  F da Portal -> Sanguine Art C)
-- ==========================================================
local FZ = {mode = nil, armed = false, delayZ = 0.15, delayC = 0.3, delayD = 0.15, floatBtn = nil, pick = {cat = "Estilo", key = "Z"}}

local function fzRefreshFloat()
	local b = FZ.floatBtn
	if not b then return end
	b.TextTransparency = FZ.armed and 0 or 0.55
	b.BackgroundTransparency = FZ.armed and 0.3 or 0.6
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then st.Transparency = FZ.armed and 0 or 0.6 end
end
local function fzDestroyFloat()
	if FZ.floatBtn then FZ.floatBtn:Destroy(); FZ.floatBtn = nil end
end
local function fzCreateFloat(text)
	fzDestroyFloat()
	local b = new("TextButton", {Size = UDim2.fromOffset(54, 54), Position = UDim2.fromScale(0.85, 0.45),
		BackgroundColor3 = Color3.new(0, 0, 0), Text = text, TextColor3 = Color3.new(1, 1, 1), Font = F_BOLD, TextSize = 13,
		AutoButtonColor = false, ZIndex = 40}, Gui)
	round(b, 27)
	stroke(b, Color3.new(1, 1, 1), 1.5)
	FZ.floatBtn = b
	FZ.armed = true
	fzRefreshFloat()
	makeDrag(b, function() FZ.armed = not FZ.armed; fzRefreshFloat() end)
end
local function fzSetMode(m)
	FZ.mode = m
	if m then
		fzCreateFloat(m == "FD" and "FZ\nDark" or "F\nPortal")
	else
		FZ.armed = false
		fzDestroyFloat()
	end
end
onCleanup(fzDestroyFloat)

Triggers.on(function(name)
	if name ~= "F" then return end
	if not FZ.mode or not FZ.armed then return end
	if FZ.mode == "FP" and not portalEquipped() then
		Log("F detectado, mas a Portal não está equipada (atual: " .. heldToolName() .. ")")
		return
	end
	if not Lock.acquire() then return end
	local ok, err = pcall(function()
		if FZ.mode == "FD" then
			local held = string.lower(heldToolName())
			if not string.find(held, "dark", 1, true) then
				Log("FZ Dark: a fruta Dark não está na mão (atual: " .. heldToolName() .. ")")
				return
			end
			task.wait(FZ.delayD)
			equipSmart("melee")
			task.wait(0.12)
			if Cfg.faceCam then faceCamera() end
			Skills.press("Z")
		else
			task.wait(0.15)
			local what = ({Estilo = "melee", Fruta = "fruit", Espada = "sword", Arma = "gun"})[FZ.pick.cat] or "melee"
			equipSmart(what)
			task.wait(0.15)
			if Cfg.faceCam then faceCamera() end
			Skills.press(FZ.pick.key)
		end
	end)
	Lock.release(1)
	if not ok then Log("FZ/FC erro: " .. tostring(err)) end
end)


-- janela flutuante simples com grupos de botoes de escolha
local function pickWindow(title, groups, pos, onPick, actions)
	local W = new("Frame", {Size = UDim2.fromOffset(300, 60 + #groups * 50 + (actions and 36 or 0)), Position = pos,
		BackgroundColor3 = WIN_BG, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 30}, Gui)
	round(W, 12)
	stroke(W, Color3.fromRGB(120, 70, 230), 1.5)
	local H = new("Frame", {Size = UDim2.new(1, -40, 0, 34), BackgroundTransparency = 1}, W)
	txt(H, title, 12, PURPLE, F_BOLD, {Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(12, 0)})
	makeDrag(H, nil, W)
	winBtn(W, "-", UDim2.fromOffset(26, 22), UDim2.new(1, -32, 0, 6)).MouseButton1Click:Connect(function() W.Visible = false end)
	local btns = {}
	for gi, g in ipairs(groups) do
		local y = 40 + (gi - 1) * 50
		txt(W, g.name, 10, C.dim, F_MED, {Size = UDim2.fromOffset(280, 14), Position = UDim2.fromOffset(12, y)})
		local n = #g.items
		local w = math.floor((276 - (n - 1) * 4) / n)
		for i, it in ipairs(g.items) do
			local b = winBtn(W, it, UDim2.fromOffset(w, 24), UDim2.fromOffset(12 + (i - 1) * (w + 4), y + 16))
			b.MouseButton1Click:Connect(function()
				g.value = it
				for _, bb in ipairs(btns) do
					if bb.g == g then bb.b.BackgroundColor3 = (bb.it == it) and C.accent or WIN_BOX end
				end
				if onPick then onPick(g.id, it) end
			end)
			btns[#btns + 1] = {b = b, g = g, it = it}
		end
	end
	if actions then
		local ay = 40 + #groups * 50 + 2
		local aw = math.floor((276 - (#actions - 1) * 4) / #actions)
		for i, ac in ipairs(actions) do
			local b = winBtn(W, ac.label, UDim2.fromOffset(aw, 26), UDim2.fromOffset(12 + (i - 1) * (aw + 4), ay), ac.color)
			b.MouseButton1Click:Connect(ac.fn)
		end
	end
	local api = {Win = W}
	function api.set(id, val)
		for _, bb in ipairs(btns) do
			if bb.g.id == id then
				bb.g.value = val
				bb.b.BackgroundColor3 = (bb.it == val) and C.accent or WIN_BOX
			end
		end
	end
	function api.show(v) W.Visible = v end
	onCleanup(function() W:Destroy() end)
	return api
end

-- ==========================================================
-- ABAS
-- ==========================================================
addCategory("Combate")
local tAhk = addTab("AHK SKIL", "A")
local tFz = addTab("FZ/FC", "F")
local tMac = addTab("Macro", "M")
local tMov = addTab("Movimento", "V")
addCategory("Visual")
local tSkin = addTab("Skin", "S")
local tFont = addTab("Fontes", "T")
local tMods = addTab("Mods", "+")
addCategory("Sistema")
local tFlags = addTab("Flags", "#")
local tCfg = addTab("Config", "*")

-- ---------------- AHK SKIL ----------------
xpcall(function()
	local s1 = tAhk:Section(1, "AHK Soru")
	s1:Status("Ao usar o Soru, troca de arma e usa as skills escolhidas na janela.")
	s1:Toggle({label = "Ativar AHK Soru (janela)", key = "ahk.soru", default = false,
		onChange = function(v) ahkSoru.set(v) end})
	s1:Toggle({label = "Detectar Soru pelo movimento", key = "cfg.soruMove", default = true,
		onChange = function(v) Cfg.soruMove = v end})
	local s2 = tAhk:Section(1, "AHK Combo")
	s2:Status("Monte a fila e toque no botão MACRO (ou RODAR FILA) para executar.")
	s2:Toggle({label = "Ativar AHK Combo (janela)", key = "ahk.combo", default = false,
		onChange = function(v) ahkCombo.set(v) end})
	local s3 = tAhk:Section(2, "Envio das teclas")
	s3:Dropdown({label = "Método", key = "cfg.send", options = {"Auto", "Toque", "Sinal", "Tecla", "Executor"}, default = "Auto",
		onChange = function(v) Cfg.sendMode = v end})
	s3:Status("Auto: acha sozinho os botões Usar das skills ([Z] [X] [C] [V] [F]) e aperta por sinal, sem mouse na tela. Só use outro método se a skill não sair.")
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- FZ/FC ----------------
xpcall(function()
	local fpTog, fdTog
	local fpWin = pickWindow("SKILL F PORTAL  (o que sai depois do F)", {
		{id = "cat", name = "Categoria", items = {"Estilo", "Fruta", "Espada", "Arma"}, value = "Estilo"},
		{id = "key", name = "Skill", items = {"Z", "X", "C", "V", "F"}, value = "Z"},
	}, UDim2.fromScale(0.35, 0.3), function(id, v)
		FZ.pick[id] = v
		Store.set("fp." .. id, v)
	end)
	FZ.pick.cat = Store.get("fp.cat") or "Estilo"
	FZ.pick.key = Store.get("fp.key") or "Z"
	fpWin.set("cat", FZ.pick.cat)
	fpWin.set("key", FZ.pick.key)
	local s1 = tFz:Section(1, "Skill F Portal")
	fpTog = s1:Toggle({label = "Skill F Portal", key = "fp.on", default = false, onChange = function(v)
		if v then
			if fdTog then fdTog.apply(false) end
			fzSetMode("FP")
		elseif FZ.mode == "FP" then
			fzSetMode(nil)
		end
		fpWin.show(v)
	end})
	s1:Status("Segure a Portal, use o F. Escolha na janela qual skill sai depois: Estilo, Fruta, Espada ou Arma + Z, X, C, V ou F.")
	local s5 = tFz:Section(1, "FZ Dark")
	fdTog = s5:Toggle({label = "Ativar FZ Dark", key = "fd.on", default = false, onChange = function(v)
		if v then
			if fpTog then fpTog.apply(false) end
			fzSetMode("FD")
		elseif FZ.mode == "FD" then
			fzSetMode(nil)
		end
	end})
	s5:Status("Segure a fruta Dark, use o F. O script troca para o estilo de luta e usa o Z.")
	local s3 = tFz:Section(2, "Opções")
	s3:Toggle({label = "Virar para a câmera antes", key = "fz.face", default = false, onChange = function(v) Cfg.faceCam = v end})
	local s4 = tFz:Section(2, "Diagnóstico")
	local fzInfo = s4:Status("...")
	task.spawn(function()
		while Alive do
			local f = Skills.slots.F.obj and "botão F: achado" or "botão F: não achado (abra o painel de skills)"
			fzInfo.Set("Arma na mão: " .. heldToolName() .. "\n" .. f, Skills.slots.F.obj and C.good or C.gold)
			task.wait(0.5)
		end
	end)
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- MACRO ----------------
xpcall(function()
	local s1 = tMac:Section(1, "Arquivo hotkey")
	local info = s1:Status("...")
	local errs = nil
	local editor = nil
	local function refreshInfo()
		local state
		if not Macro.On then state = "desligado"
		elseif Macro.count > 0 then state = "ATIVO"
		else state = "ligado, mas o arquivo não tem macros (inativo)" end
		info.Set("Arquivo: workspace/AHKSkil/hotkey.txt\nMacros: " .. Macro.count .. "   Erros: " .. #Macro.errors .. "\nEstado: " .. state,
			(Macro.On and Macro.count > 0) and C.good or C.dim)
		if errs then
			if #Macro.errors > 0 then errs.Set(table.concat(Macro.errors, "\n"), C.bad) else errs.Set("Nenhum erro.", C.good) end
		end
		if editor and Macro.text and not editor:IsFocused() then editor.Text = Macro.text end
	end
	Macro.onReload = refreshInfo
	s1:Toggle({label = "Ativar macros do arquivo", key = "macro.on", default = false, onChange = function(v)
		Macro.On = v
		refreshInfo()
	end})
	s1:Button({label = "Salvar editor no arquivo", primary = true, onClick = function()
		if editor then
			writeF("hotkey.txt", editor.Text)
			Macro.reload(editor.Text)
		end
	end})
	s1:Button({label = "Recarregar do arquivo", onClick = function()
		local cur = readF("hotkey.txt")
		if cur then Macro.reload(cur) end
	end})
	s1:Button({label = "Restaurar modelo", onClick = function()
		writeF("hotkey.txt", HOTKEY_TEMPLATE)
		Macro.reload(HOTKEY_TEMPLATE)
	end})
	local s2 = tMac:Section(1, "Erros do arquivo")
	errs = s2:Status("...")
	local s3 = tMac:Section(2, "Editor (hotkey.txt)")
	local holder = s3:Custom(230)
	local ed = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4}, holder)
	round(ed, 6)
	editor = new("TextBox", {Size = UDim2.new(1, -8, 0, 224), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		TextColor3 = C.text, Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, MultiLine = true, ClearTextOnFocus = false, TextWrapped = true,
		Text = Macro.text or "", ZIndex = 5}, ed)
	new("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4)}, editor)
	refreshInfo()
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- SKIN ----------------
xpcall(function()
	local skWin = pickWindow("SKIN DA FRUTA  (só quando ela está na mão)", {
		{id = "p1", name = "Cores", items = {"White", "Purple", "Red", "Divine"}, value = "Purple"},
		{id = "p2", name = "Mais cores", items = {"Cosmic Nebula", "Electric Pink", "Sunset Horizon", "Black"}, value = nil},
	}, UDim2.fromScale(0.35, 0.25), function(id, v)
		Skin.Color = PresetColor[v] or Skin.Color
		Store.set("skin.preset", v)
		skWin.set(id == "p1" and "p2" or "p1", nil)
	end, {
		{label = "APLICAR COR", color = Color3.fromRGB(70, 40, 160), fn = function()
			Skin.Enabled = true
			task.spawn(skScan)
		end},
		{label = "REMOVER COR", color = Color3.fromRGB(120, 40, 60), fn = function()
			Skin.Enabled = false
			skRestoreAll()
		end},
	})
	local saved = Store.get("skin.preset") or "Purple"
	Skin.Color = PresetColor[saved] or Skin.Color
	skWin.set("p1", saved)
	skWin.set("p2", saved)
	local s1 = tSkin:Section(1, "Skin da fruta")
	s1:Toggle({label = "Trocar skin da fruta", key = "skin.on", default = false, onChange = function(v)
		skWin.show(v)
		if not v then Skin.Enabled = false; skRestoreAll() end
	end})
	s1:Status("Escolha a cor na janela e toque em APLICAR COR (ou REMOVER COR). Só muda a fruta quando ela está na mão.")
	local s2 = tSkin:Section(2, "Visual falso (só você vê)")
	s2:Toggle({label = "Korblox falso", key = "skin.korblox", default = false, onChange = function(v)
		Cosm.Korblox = v; cosmApply()
	end})
	s2:Toggle({label = "Headless falso", key = "skin.headless", default = false, onChange = function(v)
		Cosm.Headless = v; cosmApply()
	end})
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- FONTES ----------------
xpcall(function()
	Fonts.loadList()
	local sel = nil
	local s1 = tFont:Section(1, "Fonte do jogo")
	local info = s1:Status("...")
	local function refreshInfo()
		info.Set("Arquivo: workspace/AHKSkil/fonts.txt\nFontes na lista: " .. #Fonts.list, C.dim)
	end
	sel = s1:Dropdown({label = "Selecionar fonte", key = "font.sel", default = "Padrão (original)", options = function()
		local o = {"Padrão (original)"}
		for _, f in ipairs(Fonts.list) do o[#o + 1] = f end
		return o
	end, onChange = function(v)
		if v == "Padrão (original)" then Fonts.restore() else Fonts.apply(v) end
	end})
	s1:Button({label = "Recarregar lista do arquivo", onClick = function()
		Fonts.loadList()
		refreshInfo()
	end})
	s1:Button({label = "Voltar à fonte original", onClick = function()
		Fonts.restore()
		sel.Set("Padrão (original)", false)
	end})
	refreshInfo()
	local s2 = tFont:Section(2, "Como usar")
	s2:Status("Edite o arquivo fonts.txt (uma fonte por linha) e toque em Recarregar. Aceita nomes de Enum.Font (Arcade, Fantasy, SciFi...) ou rbxasset://fonts/families/<Nome>.json. A fonte é aplicada na interface do jogo, incluindo botões novos.")
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- MODS ----------------
xpcall(function()
	local s1 = tMods:Section(1, "Visual")
	s1:Toggle({label = "Gray Sky", key = "mod.gray", default = false, onChange = Mods.graySky})
	s1:Toggle({label = "Old Oof Sound", key = "mod.oof", default = false, onChange = Mods.oofToggle})
	s1:Toggle({label = "Display FPS", key = "mod.fps", default = false, onChange = Mods.showFps})
	s1:Toggle({label = "De-Rendering (Anti-Lag)", key = "mod.antilag", default = false, onChange = Mods.antiLag})
	local s2 = tMods:Section(2, "Câmera")
	s2:Slider({label = "Camera Sensitivity", key = "mod.sens", min = 1, max = 7, step = 1, default = 4, onChange = function(v)
		pcall(function() UserSettings():GetService("UserGameSettings").MouseSensitivity = v * 0.25 end)
	end})
	s2:Slider({label = "Stretch Resolution %", key = "mod.stretch", min = 40, max = 100, step = 1, default = 100,
		onChange = Mods.stretch})
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- FLAGS ----------------
xpcall(function()
	local s1 = tFlags:Section(1, "Flags (cole aqui)")
	local lineLbl = s1:Status("0 / " .. MAX_FLAGS .. " linhas")
	local holder = s1:Custom(150)
	local scroll = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4}, holder)
	round(scroll, 6)
	local flagBox = new("TextBox", {Size = UDim2.new(1, -8, 0, 140), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Text = readRoot(FLAGS_SAVE) or "", PlaceholderText = 'Cole as flags (JSON ou Nome=Valor)\n{ "FFlagExemplo": "true" }',
		TextColor3 = C.text, PlaceholderColor3 = C.dim, Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, MultiLine = true, ClearTextOnFocus = false, TextWrapped = true, ZIndex = 5}, scroll)
	new("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4)}, flagBox)
	local function updateLines()
		local n = 0
		for _ in flagBox.Text:gmatch("[^\n]+") do n = n + 1 end
		lineLbl.Set(n .. " / " .. MAX_FLAGS .. " linhas", n > MAX_FLAGS and C.bad or C.dim)
	end
	bind(flagBox:GetPropertyChangedSignal("Text"), updateLines)
	updateLines()

	local s3 = tFlags:Section(2, "Opções")
	s3:Toggle({label = "Só flags que existem", key = "flags.exist", default = true, onChange = function(v) Flags.opts.onlyExisting = v end})
	s3:Toggle({label = "Usar lista oficial (internet)", key = "flags.official", default = true, onChange = function(v) Flags.opts.useOfficial = v end})
	s3:Toggle({label = "Confirmar valor aplicado", key = "flags.verify", default = true, onChange = function(v) Flags.opts.verify = v end})
	s3:Toggle({label = "Bloquear flags de crash", key = "flags.risky", default = true, onChange = function(v) Flags.opts.blockRisky = v end})

	local s4 = tFlags:Section(2, "Resultado")
	local resStatus = s4:Status("Aguardando injeção...")
	local barHolder = s4:Custom(8)
	local barBg = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(32, 32, 38), BorderSizePixel = 0, ZIndex = 4}, barHolder)
	round(barBg, 4)
	local bar = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BorderSizePixel = 0, ZIndex = 5}, barBg)
	round(bar, 4)

	local s5 = tFlags:Section(2, "Falhas")
	local failHolder = s5:Custom(130)
	local failList = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4}, failHolder)
	round(failList, 6)
	new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder}, failList)
	local shown = 0
	local function clearFails()
		for _, c in ipairs(failList:GetChildren()) do
			if c:IsA("TextLabel") then c:Destroy() end
		end
		shown = 0
	end
	local function addFail(res)
		if shown >= 400 then return end
		shown = shown + 1
		local l = txt(failList, res.name .. " = " .. tostring(res.val) .. "  (" .. tostring(res.reason) .. ")", 10, C.bad, Enum.Font.Code,
			{Size = UDim2.new(1, -6, 0, 13), ZIndex = 5, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = shown})
		l.Position = UDim2.fromOffset(4, 0)
	end

	local function showStats(st, done)
		local lines = {
			"Únicas: " .. st.total .. "   Duplicadas removidas: " .. st.dup,
			"Aplicadas OK: " .. st.ok .. "   Confirmadas: " .. st.confirmed,
			"Inexistentes: " .. st.missing .. "   Risco: " .. st.risky .. "   Recusadas: " .. st.refused,
			"Lista oficial: " .. (st.official and ("sim (" .. Flags.OfficialCount .. " nomes)") or "indisponível (uso getfflag)"),
		}
		if st.extra > 0 then lines[#lines + 1] = "+" .. st.extra .. " acima do limite ignoradas" end
		resStatus.Set(table.concat(lines, "\n"), done and (st.ok > 0 and C.good or C.gold) or C.dim)
	end

	local function runFlags(detailed)
		if Flags.Busy then return end
		local content = flagBox.Text
		if trim(content) == "" then resStatus.Set("Nenhuma flag colada!", C.bad) return end
		writeRoot(FLAGS_SAVE, content)
		Flags.Busy = true
		clearFails()
		bar.Size = UDim2.fromScale(0, 1)
		resStatus.Set("Preparando (buscando lista oficial)...", C.dim)
		task.spawn(function()
			local ok, err = pcall(function()
				local st = Flags.run(content, function(i, n, res, stats)
					bar.Size = UDim2.fromScale(i / math.max(1, n), 1)
					if res.status ~= "ok" then addFail(res) end
					if detailed or i % 25 == 0 or i == n then showStats(stats, false) end
				end)
				bar.Size = UDim2.fromScale(1, 1)
				showStats(st, true)
				Log("flags: " .. st.ok .. " OK de " .. st.total)
			end)
			if not ok then resStatus.Set("Erro: " .. tostring(err), C.bad) end
			Flags.Busy = false
		end)
	end

	local s2 = tFlags:Section(1, "Ações")
	s2:Button({label = "Injetar tudo", primary = true, onClick = function() runFlags(false) end})
	s2:Button({label = "Linha a linha (detalhado)", onClick = function() runFlags(true) end})
	s2:Button({label = "Copiar só as válidas", onClick = function()
		local out, n = Flags.exportValid()
		if n == 0 then resStatus.Set("Nenhuma flag válida ainda: injete primeiro.", C.gold) return end
		writeF("flags_validas.json", out)
		local ok = pcall(function() setclipboard(out) end)
		resStatus.Set(n .. " flags válidas " .. (ok and "copiadas" or "salvas") .. " (AHKSkil/flags_validas.json).", C.good)
	end})
	s2:Button({label = "Copiar falhas", onClick = function()
		local out = ""
		for _, r in ipairs(Flags.Results) do
			if r.status ~= "ok" then out = out .. r.name .. " = " .. tostring(r.val) .. "  (" .. tostring(r.reason) .. ")\n" end
		end
		if out == "" then out = "Nenhuma falha." end
		pcall(function() setclipboard(out) end)
	end})
	s2:Button({label = "Limpar", onClick = function()
		if Flags.Busy then return end
		flagBox.Text = ""
		clearFails()
		Flags.Results = {}
		bar.Size = UDim2.fromScale(0, 1)
		resStatus.Set("Limpo!", C.dim)
		pcall(function() if delfile then delfile(FLAGS_SAVE) end end)
	end})
	local s6 = tFlags:Section(1, "Por que nem todas passam")
	s6:Status("O Roblox só aceita flags que existem na versão instalada. As inexistentes são puladas (e listadas em Falhas), sem erro. 'Copiar só as válidas' gera uma lista limpa para reutilizar.")
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- CONFIG ----------------
xpcall(function()
	local s1 = tCfg:Section(1, "Interface")
	s1:Keybind({label = "Abrir/fechar janela", key = "ui.key", default = "RightShift", onPress = function()
		Main.Visible = not Main.Visible
		Popup.close()
	end})
	s1:Slider({label = "Tamanho da janela %", key = "ui.scale", min = 60, max = 130, step = 5, default = 100, onChange = function(v)
		UserScale = v / 100
		fitScale()
	end})
	s1:Button({label = "Salvar perfil agora", primary = true, onClick = function()
		Store.flush()
		Log("perfil salvo: " .. Store.current)
	end})
	local s2 = tCfg:Section(1, "Script")
	s2:Button({label = "Destruir script", onClick = function()
		if genv.AHKSkilCleanup then genv.AHKSkilCleanup() end
	end})
	local s3 = tCfg:Section(2, "Registro")
	local logS = s3:Status("-")
	LogHook = function(t) logS.Set(t, C.dim) end
	LogHook(table.concat(LogLines, "\n"))
	local s4 = tCfg:Section(2, "Remotes vistos (diagnóstico)")
	local rem = s4:Status("-")
	task.spawn(function()
		while Alive do
			if hookmetamethod then
				rem.Set(#Remotes.recent > 0 and table.concat(Remotes.recent, ", ") or "nenhum ainda", C.dim)
			else
				rem.Set("hook indisponível neste executor", C.gold)
			end
			task.wait(1)
		end
	end)
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ==========================================================
-- FINAL
-- ==========================================================

-- ---------------- EXTRAS: Soru V2, diagnostico, Movimento, flags ao abrir ----------------
local lastSoruAt, lastSoruSrc = 0, "-"
Triggers.on(function(name, src)
	if name == "Soru" then lastSoruAt, lastSoruSrc = os.clock(), tostring(src) end
end)

-- Soru V2: o personagem fica sempre virado para onde a camera olha (so a direcao), entao o Soru sai direcionado
local SoruV2 = {On = false}
bind(RunService.Heartbeat, function()
	if not SoruV2.On then return end
	local ch = LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		if hum.AutoRotate then hum.AutoRotate = false end
		pcall(faceCamera)
	end
end)
local function soruV2Set(v)
	SoruV2.On = v
	local ch = LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and not v then hum.AutoRotate = true end
end
onCleanup(function() soruV2Set(false) end)

xpcall(function()
	local s5 = tAhk:Section(1, "Soru V2")
	s5:Toggle({label = "Soru V2 (direcionar sempre)", key = "ahk.soruv2", default = false, onChange = soruV2Set})
	s5:Status("Mantém o boneco virado para a direção da câmera, então o Soru sai para onde você olha.")
	local s6 = tAhk:Section(2, "Diagnóstico")
	local dg = s6:Status("...")
	task.spawn(function()
		while Alive do
			local function b(n) return Skills.slots[n].obj and "ok" or "--" end
			local ago = lastSoruAt > 0 and string.format("%.1fs atrás (%s)", os.clock() - lastSoruAt, lastSoruSrc) or "nunca"
			dg.Set("Botões  Z:" .. b("Z") .. " X:" .. b("X") .. " C:" .. b("C") .. " V:" .. b("V") .. " F:" .. b("F") ..
				"\nSoru detectado: " .. ago .. "\nFila Soru: " .. #ahkSoru.Queue .. " skills",
				Skills.slots.Z.obj and C.good or C.gold)
			task.wait(0.5)
		end
	end)
	s6:Button({label = "Testar: apertar Z agora", onClick = function()
		task.spawn(function()
			local ok = Skills.press("Z")
			Log("teste Z: " .. tostring(ok))
		end)
	end})
	s6:Button({label = "Testar: rodar fila do Soru", onClick = function()
		task.spawn(function()
			local was = ahkSoru.On
			ahkSoru.On = true
			ahkSoru.run()
			task.wait(0.1)
			ahkSoru.On = was
		end)
	end})
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

xpcall(function()
	local s1 = tMov:Section(1, "Dash / Jump")
	local dj = {on = false, last = 0}
	s1:Toggle({label = "Dash -> Jump automático", key = "mov.dashjump", default = false, onChange = function(v) dj.on = v end})
	s1:Status("Assim que o dash/Soru é detectado, o boneco pula sozinho.")
	Triggers.on(function(name)
		if name ~= "Soru" or not dj.on or os.clock() - dj.last < 0.5 then return end
		dj.last = os.clock()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum.Jump = true end)
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		end
	end)
	local s2 = tMov:Section(2, "Não incluído")
	s2:Status("Boost de Z (Sanguine, Godhuman, Dragon Talon, Electric Claw) e super jump aumentam velocidade e pulo do personagem: isso é exploit de movimento e não foi adicionado.")
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

xpcall(function()
	local s = tFlags:Section(2, "Arquivo")
	s:Toggle({label = "Aplicar flags salvas ao abrir", key = "flags.auto", default = false, onChange = function(v) end})
	s:Status("As flags coladas ficam salvas em workspace/delta_fastflags.txt. Com o toggle ligado, são aplicadas devagar (8 por vez) quando o script abre.")
	task.delay(4, function()
		if Store.get("flags.auto") == true and not Flags.Busy then
			local content = readRoot(FLAGS_SAVE)
			if content and trim(content) ~= "" then
				Flags.Busy = true
				pcall(Flags.run, content)
				Flags.Busy = false
				Log("flags salvas aplicadas")
			end
		end
	end)
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)


-- ---------------- Troca de slot (aba Macro) ----------------
xpcall(function()
	local TS = {On = false, trig = Store.get("ts.trig") or "Z", out = Store.get("ts.out") or "X", last = 0}
	local tsWin = pickWindow("TROCA DE SLOT", {
		{id = "trig", name = "Gatilho (quando eu usar)", items = {"Z", "X", "C", "V", "F"}, value = TS.trig},
		{id = "out", name = "Sai depois", items = {"Z", "X", "C", "V", "F"}, value = TS.out},
	}, UDim2.fromScale(0.35, 0.3), function(id, v)
		TS[id] = v
		Store.set("ts." .. id, v)
	end)
	tsWin.set("trig", TS.trig)
	tsWin.set("out", TS.out)
	local s = tMac:Section(2, "Troca de slot")
	s:Toggle({label = "Troca de slot", key = "ts.on", default = false, onChange = function(v)
		TS.On = v
		tsWin.show(v)
	end})
	s:Status("Escolha na janela o gatilho (Z, X, C, V ou F) e qual skill sai depois. Usa o botão Usar do jogo, sem mouse na tela.")
	Triggers.on(function(name)
		if not TS.On or name ~= TS.trig or name == TS.out and false then return end
		if os.clock() - TS.last < 0.4 then return end
		TS.last = os.clock()
		task.spawn(function()
			task.wait(0.12)
			if not Lock.acquire() then return end
			pcall(function() Skills.press(TS.out) end)
			Lock.release(0.4)
		end)
	end)
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

-- ---------------- Acessorios (aba Skin) ----------------
xpcall(function()
	local ACC = {{"Capuz", 130060953298771}, {"Chapéu", 93683504142883}, {"Cabelo", 130619533251454}, {"Fada", 150381051}}
	local Acc = {On = false, added = {}, busy = false}
	local function removeAll()
		for _, a in ipairs(Acc.added) do pcall(function() a:Destroy() end) end
		Acc.added = {}
	end
	local function addAll()
		if Acc.busy then return end
		Acc.busy = true
		task.spawn(function()
			local ch = LocalPlayer.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if hum then
				for _, it in ipairs(ACC) do
					local ok, res = pcall(function()
						local model
						if game.GetObjects then
							model = game:GetObjects("rbxassetid://" .. it[2])[1]
						else
							model = game:GetService("InsertService"):LoadAsset(it[2])
						end
						local acc = model and (model:IsA("Accessory") and model or model:FindFirstChildWhichIsA("Accessory", true))
						if not acc then error("sem acessório") end
						acc.Parent = nil
						hum:AddAccessory(acc)
						Acc.added[#Acc.added + 1] = acc
					end)
					if not ok then Log("acessório " .. it[1] .. ": " .. tostring(res)) end
					task.wait(0.2)
				end
			end
			Acc.busy = false
		end)
	end
	bind(LocalPlayer.CharacterAdded, function()
		task.wait(1.5)
		if Acc.On then removeAll(); addAll() end
	end)
	onCleanup(removeAll)
	local s = tSkin:Section(1, "Acessórios")
	s:Toggle({label = "Capuz, chapéu, cabelo e fada", key = "skin.acc", default = false, onChange = function(v)
		Acc.On = v
		if v then addAll() else removeAll() end
	end})
	s:Status("Coloca em você capuz, chapéu, cabelo e a Fada da Primavera. Só você vê.")
end, function(e) Log("Erro numa aba: " .. tostring(e)) end)

local function Cleanup()
	Alive = false
	for _, fn in ipairs(Cleanups) do pcall(fn) end
	for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
	Conns = {}
	genv.AHKSkilOnRemote = nil
	pcall(function() Gui:Destroy() end)
end
genv.AHKSkilCleanup = Cleanup

setTab("AHK SKIL")
Main.Visible = true
Log("AHK SKIL v2 carregado")

end, function(e) return tostring(e) .. "\n" .. tostring(debug and debug.traceback and debug.traceback() or "") end)
if not __ok then
	warn("[AHK SKIL] ERRO AO CARREGAR: " .. tostring(__err))
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {Title = "AHK SKIL erro", Text = tostring(__err):sub(1, 180), Duration = 15})
	end)
end
