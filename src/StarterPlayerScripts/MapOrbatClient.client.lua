-- MapOrbatClient  (LocalScript — StarterPlayerScripts)
-- Arma 3-style tactical map + ORBAT viewer
-- ============================================================

-- ============================================================
-- SERVICES
-- ============================================================
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")

local player   = Players.LocalPlayer
local UnitData = require(ReplicatedStorage:WaitForChild("UnitData"))

-- ============================================================
-- CONFIG  ← everything you want to tweak lives here
-- ============================================================
local CFG = {
	-- Map header text
	mapTitle     = "OPERATIONAL MAP — STRATIS",
	mapToggleKey = Enum.KeyCode.M,

	-- Faction accent colours.  Add new factions here and in UnitData.
	factionColor = {
		NATO = Color3.fromRGB( 50, 110, 200),
		CSAT = Color3.fromRGB(200,  50,  50),
		AAF  = Color3.fromRGB( 50, 160,  70),
	},

	-- Short badge shown on map markers and ORBAT rows.
	-- Add new types here to extend the system.
	typeIcon = {
		Infantry       = "INF",
		Armored        = "ARM",
		Artillery      = "ART",
		Reconnaissance = "REC",
		Aviation       = "AVN",
		Support        = "SUP",
	},

	-- Zoom
	zoomMin  = 1,
	zoomMax  = 5,
	zoomStep = 0.35,

	-- Map tile colours
	mapBg   = Color3.fromRGB(148, 175, 130),
	mapGrid = Color3.fromRGB(118, 145, 105),

	-- ORBAT visual style, indexed by depth (1 = top-level unit).
	-- Add more entries to support deeper hierarchies.
	orbatIndent = {   0,  32,  62,  90, 114 },
	orbatBg     = {
		Color3.fromRGB(20, 30, 58),
		Color3.fromRGB(17, 37, 50),
		Color3.fromRGB(15, 40, 40),
		Color3.fromRGB(15, 38, 26),
		Color3.fromRGB(13, 36, 20),
	},
	orbatRowH  = { 66, 54, 44, 38, 34 },
	orbatFontS = { 15, 13, 12, 11, 10 },
}

-- ============================================================
-- SMALL HELPERS
-- ============================================================
local function factionCol(faction)
	return CFG.factionColor[faction] or Color3.fromRGB(80, 80, 120)
end

local function typeLabel(unitType)
	return CFG.typeIcon[unitType] or "?"
end

local function di(depth)  -- depth → clamped style-table index
	return math.min(depth + 1, #CFG.orbatBg)
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 4)
	c.Parent = parent
end

local function addStroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color     = color
	s.Thickness = thickness or 1.5
	s.Parent    = parent
end

local function brighten(c3, amt)
	return Color3.new(
		math.min(c3.R + amt, 1),
		math.min(c3.G + amt, 1),
		math.min(c3.B + amt, 1)
	)
end

-- ============================================================
-- SCREEN GUI
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name           = "TacMapGui"
gui.ResetOnSpawn   = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.Parent         = player.PlayerGui

-- ============================================================
-- MAP FRAME  (fullscreen)
-- ============================================================
local mapFrame = Instance.new("Frame")
mapFrame.Name             = "MapFrame"
mapFrame.Size             = UDim2.new(1, 0, 1, 0)
mapFrame.BackgroundColor3 = Color3.fromRGB(6, 6, 14)
mapFrame.BorderSizePixel  = 0
mapFrame.Visible          = false
mapFrame.ZIndex           = 10
mapFrame.ClipsDescendants = true
mapFrame.Parent           = gui

-- ── Title bar ──────────────────────────────────────────────
local titleBar = Instance.new("Frame")
titleBar.Size             = UDim2.new(1, 0, 0, 38)
titleBar.BackgroundColor3 = Color3.fromRGB(8, 10, 20)
titleBar.BorderSizePixel  = 0
titleBar.ZIndex           = 20
titleBar.Parent           = mapFrame

local titleLbl = Instance.new("TextLabel")
titleLbl.Size             = UDim2.new(1, -244, 1, 0)
titleLbl.Position         = UDim2.new(0, 14, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.TextColor3       = Color3.fromRGB(220, 220, 220)
titleLbl.Text             = CFG.mapTitle .. "   [M] toggle"
titleLbl.Font             = Enum.Font.GothamBold
titleLbl.TextSize         = 13
titleLbl.TextXAlignment   = Enum.TextXAlignment.Left
titleLbl.ZIndex           = 21
titleLbl.Parent           = titleBar

local zoomLbl = Instance.new("TextLabel")
zoomLbl.Size             = UDim2.new(0, 44, 0, 28)
zoomLbl.Position         = UDim2.new(1, -228, 0, 5)
zoomLbl.BackgroundTransparency = 1
zoomLbl.TextColor3       = Color3.fromRGB(160, 160, 160)
zoomLbl.Text             = "1.0×"
zoomLbl.Font             = Enum.Font.Gotham
zoomLbl.TextSize         = 11
zoomLbl.ZIndex           = 21
zoomLbl.Parent           = titleBar

local function makeHeaderBtn(label, xOff, bg)
	local btn = Instance.new("TextButton")
	btn.Size             = UDim2.new(0, 34, 0, 28)
	btn.Position         = UDim2.new(1, xOff, 0, 5)
	btn.BackgroundColor3 = bg or Color3.fromRGB(38, 40, 60)
	btn.TextColor3       = Color3.fromRGB(255, 255, 255)
	btn.Text             = label
	btn.Font             = Enum.Font.GothamBold
	btn.TextSize         = 15
	btn.BorderSizePixel  = 0
	btn.ZIndex           = 21
	btn.Parent           = titleBar
	addCorner(btn, 4)
	return btn
end

local zoomInBtn  = makeHeaderBtn("+",  -180)
local zoomOutBtn = makeHeaderBtn("−",  -142)
local resetBtn   = makeHeaderBtn("⟳",  -104)
local closeBtn   = makeHeaderBtn("✕",   -38, Color3.fromRGB(155, 35, 35))
resetBtn.TextSize = 18

-- ── Map content (clipping viewport) ────────────────────────
local mapContent = Instance.new("Frame")
mapContent.Name             = "MapContent"
mapContent.Size             = UDim2.new(1, 0, 1, -38)
mapContent.Position         = UDim2.new(0, 0, 0, 38)
mapContent.BackgroundTransparency = 1
mapContent.ClipsDescendants = true
mapContent.ZIndex           = 11
mapContent.Parent           = mapFrame

-- ── Map background (the zoomed/panned surface) ─────────────
local mapBg = Instance.new("Frame")
mapBg.Name             = "MapBg"
mapBg.Size             = UDim2.new(1, 0, 1, 0)
mapBg.BackgroundColor3 = CFG.mapBg
mapBg.BorderSizePixel  = 0
mapBg.ZIndex           = 11
mapBg.Parent           = mapContent

-- Grid lines
for i = 1, 9 do
	local function gridLine(vertical)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = CFG.mapGrid
		f.BorderSizePixel  = 0
		f.ZIndex           = 12
		f.Parent           = mapBg
		if vertical then
			f.Size     = UDim2.new(0, 1, 1, 0)
			f.Position = UDim2.new(i / 10, 0, 0, 0)
		else
			f.Size     = UDim2.new(1, 0, 0, 1)
			f.Position = UDim2.new(0, 0, i / 10, 0)
		end
	end
	gridLine(true)
	gridLine(false)
end

-- ── Legend ─────────────────────────────────────────────────
local legend = Instance.new("Frame")
legend.Size              = UDim2.new(0, 148, 0, 0)
legend.AnchorPoint       = Vector2.new(0, 1)
legend.Position          = UDim2.new(0, 10, 1, -10)
legend.BackgroundColor3  = Color3.fromRGB(6, 6, 14)
legend.BackgroundTransparency = 0.15
legend.BorderSizePixel   = 0
legend.AutomaticSize     = Enum.AutomaticSize.Y
legend.ZIndex            = 13
legend.Parent            = mapContent
addCorner(legend, 4)

local legendLayout = Instance.new("UIListLayout")
legendLayout.SortOrder = Enum.SortOrder.LayoutOrder
legendLayout.Parent    = legend

local legendPad = Instance.new("UIPadding")
legendPad.PaddingTop    = UDim.new(0, 6)
legendPad.PaddingBottom = UDim.new(0, 6)
legendPad.PaddingLeft   = UDim.new(0, 10)
legendPad.Parent        = legend

local function legendRow(text, color, order)
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder      = order
	lbl.Size             = UDim2.new(1, -10, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3       = color
	lbl.Text             = text
	lbl.Font             = Enum.Font.Gotham
	lbl.TextSize         = 11
	lbl.TextXAlignment   = Enum.TextXAlignment.Left
	lbl.ZIndex           = 14
	lbl.Parent           = legend
end
legendRow("LEGEND",  Color3.fromRGB(200, 200, 200), 1)
legendRow("■  NATO", CFG.factionColor.NATO,          2)
legendRow("■  CSAT", CFG.factionColor.CSAT,          3)

local panHint = Instance.new("TextLabel")
panHint.Size             = UDim2.new(0, 280, 0, 22)
panHint.AnchorPoint      = Vector2.new(1, 1)
panHint.Position         = UDim2.new(1, -10, 1, -8)
panHint.BackgroundTransparency = 1
panHint.TextColor3       = Color3.fromRGB(125, 125, 125)
panHint.Text             = "Scroll = zoom  |  RMB drag = pan  |  Esc = close"
panHint.Font             = Enum.Font.Gotham
panHint.TextSize         = 10
panHint.TextXAlignment   = Enum.TextXAlignment.Right
panHint.ZIndex           = 14
panHint.Parent           = mapContent

-- ============================================================
-- ORBAT FRAME  (fullscreen overlay)
-- ============================================================
local orbatFrame = Instance.new("Frame")
orbatFrame.Name             = "OrbatFrame"
orbatFrame.Size             = UDim2.new(1, 0, 1, 0)
orbatFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
orbatFrame.BorderSizePixel  = 0
orbatFrame.Visible          = false
orbatFrame.ZIndex           = 200
orbatFrame.Parent           = gui

-- Faction colour stripe at very top (changes per unit)
local orbatStripe = Instance.new("Frame")
orbatStripe.Size             = UDim2.new(1, 0, 0, 4)
orbatStripe.BackgroundColor3 = CFG.factionColor.NATO
orbatStripe.BorderSizePixel  = 0
orbatStripe.ZIndex           = 203
orbatStripe.Parent           = orbatFrame

-- Title bar
local orbatBar = Instance.new("Frame")
orbatBar.Size             = UDim2.new(1, 0, 0, 46)
orbatBar.Position         = UDim2.new(0, 0, 0, 4)
orbatBar.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
orbatBar.BorderSizePixel  = 0
orbatBar.ZIndex           = 201
orbatBar.Parent           = orbatFrame

local orbatTitleLbl = Instance.new("TextLabel")
orbatTitleLbl.Name            = "OrbatTitle"
orbatTitleLbl.Size            = UDim2.new(1, -170, 1, 0)
orbatTitleLbl.Position        = UDim2.new(0, 16, 0, 0)
orbatTitleLbl.BackgroundTransparency = 1
orbatTitleLbl.TextColor3      = Color3.fromRGB(240, 240, 240)
orbatTitleLbl.Text            = "ORDER OF BATTLE"
orbatTitleLbl.Font            = Enum.Font.GothamBold
orbatTitleLbl.TextSize        = 16
orbatTitleLbl.TextXAlignment  = Enum.TextXAlignment.Left
orbatTitleLbl.ZIndex          = 202
orbatTitleLbl.Parent          = orbatBar

local orbatBackBtn = Instance.new("TextButton")
orbatBackBtn.Size             = UDim2.new(0, 140, 0, 32)
orbatBackBtn.AnchorPoint      = Vector2.new(1, 0.5)
orbatBackBtn.Position         = UDim2.new(1, -14, 0.5, 0)
orbatBackBtn.BackgroundColor3 = Color3.fromRGB(32, 52, 100)
orbatBackBtn.TextColor3       = Color3.fromRGB(180, 210, 255)
orbatBackBtn.Text             = "← BACK TO MAP"
orbatBackBtn.Font             = Enum.Font.GothamBold
orbatBackBtn.TextSize         = 11
orbatBackBtn.BorderSizePixel  = 0
orbatBackBtn.ZIndex           = 202
orbatBackBtn.Parent           = orbatBar
addCorner(orbatBackBtn, 4)

-- Scrolling list
local orbatScroll = Instance.new("ScrollingFrame")
orbatScroll.Size                = UDim2.new(1, 0, 1, -50)
orbatScroll.Position            = UDim2.new(0, 0, 0, 50)
orbatScroll.BackgroundTransparency = 1
orbatScroll.BorderSizePixel     = 0
orbatScroll.ScrollBarThickness  = 6
orbatScroll.ScrollBarImageColor3 = Color3.fromRGB(80, 110, 180)
orbatScroll.CanvasSize          = UDim2.new(0, 0, 0, 0)
orbatScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
orbatScroll.ZIndex              = 201
orbatScroll.Parent              = orbatFrame

local orbatLayout = Instance.new("UIListLayout")
orbatLayout.SortOrder = Enum.SortOrder.LayoutOrder
orbatLayout.Padding   = UDim.new(0, 0)
orbatLayout.Parent    = orbatScroll

-- ============================================================
-- ORBAT ROW BUILDER
-- ============================================================
local rowOrder = 0

local function makeOrbatRow(node, depth, faction)
	rowOrder += 1

	local idx    = di(depth)
	local indent = CFG.orbatIndent[idx]
	local bgCol  = CFG.orbatBg[idx]
	local rowH   = CFG.orbatRowH[idx]
	local fs     = CFG.orbatFontS[idx]
	local symSz  = math.max(38 - depth * 6, 22)
	local fc     = factionCol(faction)

	local row = Instance.new("Frame")
	row.Name             = "OrbRow_" .. rowOrder
	row.LayoutOrder      = rowOrder
	row.Size             = UDim2.new(1, 0, 0, rowH)
	row.BackgroundColor3 = bgCol
	row.BorderSizePixel  = 0
	row.ZIndex           = 202
	row.Parent           = orbatScroll

	-- Indent accent bar (connects row to its depth level visually)
	if depth > 0 then
		local bar = Instance.new("Frame")
		bar.Size              = UDim2.new(0, 3, 1, 0)
		bar.Position          = UDim2.new(0, indent - 14, 0, 0)
		bar.BackgroundColor3  = fc
		bar.BackgroundTransparency = 0.45
		bar.BorderSizePixel   = 0
		bar.ZIndex            = 203
		bar.Parent            = row
	end

	-- NATO-style mil-sym box
	local sym = Instance.new("Frame")
	sym.Size             = UDim2.new(0, symSz, 0, math.floor(symSz * 0.6))
	sym.AnchorPoint      = Vector2.new(0, 0.5)
	sym.Position         = UDim2.new(0, indent + 6, 0.5, 0)
	sym.BackgroundColor3 = Color3.fromRGB(165, 198, 238)
	sym.BorderSizePixel  = 0
	sym.ZIndex           = 203
	sym.Parent           = row
	addStroke(sym, fc, 2)

	-- X lines inside the mil-sym
	for _, rot in ipairs({ 33, -33 }) do
		local xl = Instance.new("Frame")
		xl.Size             = UDim2.new(1.35, 0, 0, 2)
		xl.Position         = UDim2.new(-0.175, 0, 0.5, -1)
		xl.Rotation         = rot
		xl.BackgroundColor3 = fc
		xl.BorderSizePixel  = 0
		xl.ZIndex           = 204
		xl.Parent           = sym
	end

	-- Unit name
	local nameX   = indent + symSz + 20
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size            = UDim2.new(0.44, -nameX, 1, 0)
	nameLbl.Position        = UDim2.new(0, nameX, 0, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextColor3      = Color3.fromRGB(235, 235, 235)
	nameLbl.Text            = node.name
	nameLbl.Font            = depth == 0 and Enum.Font.GothamBold or Enum.Font.Gotham
	nameLbl.TextSize        = fs
	nameLbl.TextXAlignment  = Enum.TextXAlignment.Left
	nameLbl.TextTruncate    = Enum.TextTruncate.AtEnd
	nameLbl.ZIndex          = 203
	nameLbl.Parent          = row

	-- Commander
	local cmdLbl = Instance.new("TextLabel")
	cmdLbl.Size            = UDim2.new(0.3, 0, 1, 0)
	cmdLbl.Position        = UDim2.new(0.47, 0, 0, 0)
	cmdLbl.BackgroundTransparency = 1
	cmdLbl.TextColor3      = Color3.fromRGB(190, 170, 100)
	cmdLbl.Text            = node.commander and ("✦  " .. node.commander) or ""
	cmdLbl.Font            = Enum.Font.Gotham
	cmdLbl.TextSize        = math.max(fs - 1, 10)
	cmdLbl.TextXAlignment  = Enum.TextXAlignment.Left
	cmdLbl.TextTruncate    = Enum.TextTruncate.AtEnd
	cmdLbl.ZIndex          = 203
	cmdLbl.Parent          = row

	-- Type badge (right-aligned)
	local badge = Instance.new("TextLabel")
	badge.Size             = UDim2.new(0, 52, 0, 20)
	badge.AnchorPoint      = Vector2.new(1, 0.5)
	badge.Position         = UDim2.new(1, -14, 0.5, 0)
	badge.BackgroundColor3 = Color3.fromRGB(14, 16, 34)
	badge.TextColor3       = Color3.fromRGB(140, 180, 255)
	badge.Text             = typeLabel(node.type)
	badge.Font             = Enum.Font.GothamBold
	badge.TextSize         = 10
	badge.ZIndex           = 203
	badge.Parent           = row
	addCorner(badge, 3)

	-- Separator line
	local sep = Instance.new("Frame")
	sep.Size              = UDim2.new(1, 0, 0, 1)
	sep.AnchorPoint       = Vector2.new(0, 1)
	sep.Position          = UDim2.new(0, 0, 1, 0)
	sep.BackgroundColor3  = Color3.fromRGB(255, 255, 255)
	sep.BackgroundTransparency = 0.9
	sep.BorderSizePixel   = 0
	sep.ZIndex            = 203
	sep.Parent            = row
end

local function buildOrbatTree(node, depth, faction)
	makeOrbatRow(node, depth, faction)
	if node.children then
		for _, child in ipairs(node.children) do
			buildOrbatTree(child, depth + 1, faction)
		end
	end
end

-- ============================================================
-- OPEN / CLOSE ORBAT
-- ============================================================
local function openOrbat(unitName)
	local data = UnitData[unitName]
	if not data then
		warn("TacMap: no UnitData entry for '" .. tostring(unitName) .. "'")
		return
	end

	-- Clear previous rows
	for _, child in ipairs(orbatScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	rowOrder = 0

	orbatStripe.BackgroundColor3 = factionCol(data.faction)
	orbatTitleLbl.Text           = "ORDER OF BATTLE  —  " .. data.name:upper()
	orbatScroll.CanvasPosition   = Vector2.new(0, 0)

	buildOrbatTree(data, 0, data.faction)

	mapFrame.Visible   = false
	orbatFrame.Visible = true
end

local function closeOrbat()
	orbatFrame.Visible = false
	mapFrame.Visible   = true
end

-- ============================================================
-- ZOOM & PAN
-- ============================================================
local zoomScale  = CFG.zoomMin
local mapOffX    = 0
local mapOffY    = 0
local isDragging = false
local dragStart  = Vector2.zero
local dragOff    = Vector2.zero

local function clampOffset(ox, oy)
	local m = (zoomScale - 1) * 0.5
	return math.clamp(ox, -m, m), math.clamp(oy, -m, m)
end

local function applyZoom()
	mapOffX, mapOffY = clampOffset(mapOffX, mapOffY)
	mapBg.Size     = UDim2.new(zoomScale, 0, zoomScale, 0)
	mapBg.Position = UDim2.new(
		(1 - zoomScale) / 2 + mapOffX, 0,
		(1 - zoomScale) / 2 + mapOffY, 0
	)
	zoomLbl.Text = string.format("%.1f×", zoomScale)
end

local function zoomIn()
	zoomScale = math.min(zoomScale + CFG.zoomStep, CFG.zoomMax)
	applyZoom()
end

local function zoomOut()
	zoomScale = math.max(zoomScale - CFG.zoomStep, CFG.zoomMin)
	if zoomScale <= CFG.zoomMin then mapOffX, mapOffY = 0, 0 end
	applyZoom()
end

local function resetView()
	zoomScale = CFG.zoomMin
	mapOffX, mapOffY = 0, 0
	applyZoom()
end

zoomInBtn.MouseButton1Click:Connect(zoomIn)
zoomOutBtn.MouseButton1Click:Connect(zoomOut)
resetBtn.MouseButton1Click:Connect(resetView)

mapContent.InputChanged:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseWheel then
		if inp.Position.Z > 0 then zoomIn() else zoomOut() end
	end
end)

mapContent.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton2 then
		isDragging = true
		dragStart  = Vector2.new(inp.Position.X, inp.Position.Y)
		dragOff    = Vector2.new(mapOffX, mapOffY)
	end
end)

UserInputService.InputChanged:Connect(function(inp)
	if not isDragging then return end
	if inp.UserInputType == Enum.UserInputType.MouseMovement then
		local sz   = mapContent.AbsoluteSize
		local delta = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
		mapOffX = dragOff.X + delta.X / sz.X
		mapOffY = dragOff.Y + delta.Y / sz.Y
		applyZoom()
	end
end)

UserInputService.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton2 then
		isDragging = false
	end
end)

-- ============================================================
-- MAP MARKERS
-- ============================================================
local TWEEN_IN  = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_OUT = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function buildMarkers()
	for unitName, data in pairs(UnitData) do
		local fc = factionCol(data.faction)

		-- Zero-size container anchored at the marker's map position.
		-- Both the button and the label are children, so they pan/zoom together.
		local container = Instance.new("Frame")
		container.Name              = "Marker_" .. unitName
		container.Size              = UDim2.new(0, 0, 0, 0)
		container.AnchorPoint       = Vector2.new(0.5, 0.5)
		container.Position          = UDim2.new(data.mapX, 0, data.mapY, 0)
		container.BackgroundTransparency = 1
		container.BorderSizePixel   = 0
		container.ZIndex            = 15
		container.Parent            = mapBg

		-- Marker button
		local btn = Instance.new("TextButton")
		btn.Size             = UDim2.new(0, 50, 0, 34)
		btn.AnchorPoint      = Vector2.new(0.5, 0.5)
		btn.Position         = UDim2.new(0, 0, 0, 0)
		btn.BackgroundColor3 = fc
		btn.TextColor3       = Color3.fromRGB(255, 255, 255)
		btn.Text             = typeLabel(data.type)
		btn.Font             = Enum.Font.GothamBold
		btn.TextSize         = 10
		btn.BorderSizePixel  = 0
		btn.ZIndex           = 16
		btn.Parent           = container
		addStroke(btn, Color3.fromRGB(255, 255, 255), 1.5)

		-- X lines (NATO mil-sym style)
		for _, rot in ipairs({ 25, -25 }) do
			local xl = Instance.new("Frame")
			xl.Size             = UDim2.new(1.1, 0, 0, 2)
			xl.Position         = UDim2.new(-0.05, 0, 0.5, -1)
			xl.Rotation         = rot
			xl.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			xl.BackgroundTransparency = 0.2
			xl.BorderSizePixel  = 0
			xl.ZIndex           = 17
			xl.Parent           = btn
		end

		-- Label below marker
		local lbl = Instance.new("TextLabel")
		lbl.Size             = UDim2.new(0, 130, 0, 16)
		lbl.AnchorPoint      = Vector2.new(0.5, 0)
		lbl.Position         = UDim2.new(0, 0, 0, 22)
		lbl.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		lbl.BackgroundTransparency = 0.35
		lbl.TextColor3       = Color3.fromRGB(245, 245, 245)
		lbl.Text             = unitName
		lbl.Font             = Enum.Font.Gotham
		lbl.TextSize         = 9
		lbl.ZIndex           = 16
		lbl.Parent           = container
		addCorner(lbl, 2)

		-- Hover effects
		local hoverColor = brighten(fc, 0.18)
		btn.MouseEnter:Connect(function()
			TweenService:Create(btn, TWEEN_IN, { BackgroundColor3 = hoverColor }):Play()
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(btn, TWEEN_OUT, { BackgroundColor3 = fc }):Play()
		end)

		btn.MouseButton1Click:Connect(function()
			openOrbat(unitName)
		end)
	end
end

-- ============================================================
-- MAP TOGGLE & GLOBAL KEYBINDS
-- ============================================================
local function toggleMap()
	if orbatFrame.Visible then
		closeOrbat()
		return
	end
	mapFrame.Visible = not mapFrame.Visible
	if not mapFrame.Visible then resetView() end
end

closeBtn.MouseButton1Click:Connect(function()
	mapFrame.Visible   = false
	orbatFrame.Visible = false
	resetView()
end)
orbatBackBtn.MouseButton1Click:Connect(closeOrbat)

UserInputService.InputBegan:Connect(function(inp, processed)
	if processed then return end
	if inp.KeyCode == CFG.mapToggleKey then
		toggleMap()
	elseif inp.KeyCode == Enum.KeyCode.Escape then
		if orbatFrame.Visible then
			closeOrbat()
		elseif mapFrame.Visible then
			mapFrame.Visible = false
			resetView()
		end
	end
end)

-- ============================================================
-- INIT
-- ============================================================
buildMarkers()
