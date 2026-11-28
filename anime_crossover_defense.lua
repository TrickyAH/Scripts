-- AnimeCrossover, bundled by tools/bundle_modules.py from games/animecrossover/animecrossover.
if shared.AnimeCrossoverHub then
	pcall(shared.AnimeCrossoverHub.unload)
end

-- DeepVein library, bundled by tools/build.py.
local DeepVein = (function()
-- DeepVein window library. Game-independent: draggable tabs and cards, pop-out cards, themes and configs.
local Library = {
	running = false,
	toggles = {},
	settings = {},
	onUnload = nil,
}

-- Classes.
local Window = {}
Window.__index = Window

local Page = {}
Page.__index = Page

local Row = {}
Row.__index = Row

local Card = {}
Card.__index = Card

local ButtonRow = {}
ButtonRow.__index = ButtonRow

-- Constants. Sizes are the design's CSS pixels.
local DEFAULT_SIZE = Vector2.new(976, 750)
local MIN_WINDOW_SIZE = Vector2.new(820, 560)
local HEADER_HEIGHT = 64
local FOOTER_HEIGHT = 28
local RAIL_WIDTH = 200
local BRAND_WIDTH = 184
local TAB_HEIGHT = 40
local TAB_GAP = 4
local PAGE_PADDING = 16
local PAGE_TITLE_HEIGHT = 61
local DOCK_NOTE_HEIGHT = 196
local DRAG_THRESHOLD = 6
local EDGE_SCROLL_ZONE = 56
local EDGE_SCROLL_SPEED = 560
local LAYOUT_SAVE_DELAY = 0.8
local REVEAL_STAGGER = 0.04
local POP_OFFSET = Vector2.new(28, 24)
local DEFAULT_POP_WIDTH = 368
local HAIR_SPACE = utf8.char(0x200A)

-- Roblox draws each font smaller than CSS does at the same number, so design sizes are scaled by these.
local FONT_FACTORS = {
	body = 1.515,
	medium = 1.515,
	bold = 1.515,
	mono = 1.32,
	monoBold = 1.32,
	display = 1.392,
}

-- The icon sheet: Lucide icons, white on transparent, 64 pixels each, 8 per row.
local ICON_URL = "https://raw.githubusercontent.com/TrickyAH/Scripts/main/assets/deepvein-icons.png"
local ICON_PATH = "DeepVein/icons.png"
local ICON_CELL = 64
local ICON_COLUMNS = 8
local ICONS = {
	["arrow-down-to-line"] = 0,
	["arrow-up"] = 1,
	check = 2,
	["chevron-down"] = 3,
	["circle-dot"] = 4,
	circle = 5,
	["external-link"] = 6,
	["file-text"] = 7,
	gem = 8,
	gift = 9,
	["grip-vertical"] = 10,
	hammer = 11,
	house = 12,
	lock = 13,
	minus = 14,
	pickaxe = 15,
	search = 16,
	settings = 17,
	sparkles = 18,
	star = 19,
	x = 20,
}

-- Each theme is named after an ore. Every other color is mixed from these.
local THEME_ORDER = { "Obsidian", "Amethyst", "Emerald", "Ruby", "Sapphire", "Topaz", "Iron", "Quartz" }
local THEME_SOURCES = {
	Obsidian = { window = "101215", rail = "0B0D10", edge = "262B33", stripe = "262B33", accent = "5BD6E0", text = "ECEEF1" },
	Amethyst = { window = "160F1F", rail = "0F0A16", edge = "2A2236", stripe = "33264A", accent = "B48CFF", text = "E6DDF2" },
	Emerald = { window = "0D1813", rail = "08110D", edge = "1E3329", stripe = "234533", accent = "6BD38A", text = "DDF2E6" },
	Ruby = { window = "1C0E11", rail = "13090B", edge = "36202A", stripe = "4A232B", accent = "FF6B7A", text = "F5DDE1" },
	Sapphire = { window = "0D1220", rail = "080C16", edge = "1F2B44", stripe = "233457", accent = "5B9BFF", text = "DDE6F7" },
	Topaz = { window = "1A140A", rail = "110D06", edge = "3A2E18", stripe = "4A3A1C", accent = "F0B649", text = "F5EBD6" },
	Iron = { window = "14161A", rail = "0E1013", edge = "2C3038", stripe = "3A3F48", accent = "C7CDD6", text = "E4E7EC" },
	Quartz = { window = "F3F4F6", rail = "FFFFFF", edge = "D5D8DE", stripe = "D5D8DE", accent = "2A8F99", text = "1B1E23", light = true },
}

-- The exact Obsidian colors from the design.
local OBSIDIAN = {
	header = "0D0F12",
	line = "1E2229",
	divider = "22262D",
	card = "171A1F",
	inset = "13161A",
	field = "15181D",
	deep = "0F1114",
	chip = "22282F",
	track = "2A2F37",
	buttonEdge = "2E343D",
	edgeStrong = "3A4048",
	lift = "1B2027",
	soft = "B4BAC4",
	muted = "8A929D",
	faint = "5A616C",
	dim = "5E6873",
	accentBg = "12262A",
	accentNav = "14272B",
	accentEdge = "1F4A50",
	accentText = "BFF1F4",
	accentDim = "23383C",
	accentMid = "2E5A60",
	accentAvatar = "1E3438",
	accentInk = "062024",
	dock = "0F1A1C",
	ink = "0B0D10",
}

-- Looks change the corner size and transparency of the window.
local LOOK_ORDER = { "Soft", "Sharp", "Glass" }
local LOOKS = {
	Soft = { radius = 1, glass = 0 },
	Sharp = { radius = 0.35, glass = 0 },
	Glass = { radius = 1.15, glass = 0.14 },
}

-- Properties that accept a theme token.
local COLOR_PROPERTIES = {
	BackgroundColor3 = true,
	Color = true,
	ImageColor3 = true,
	PlaceholderColor3 = true,
	ScrollBarImageColor3 = true,
	TextColor3 = true,
}

-- Services.
local userInputService = game:GetService("UserInputService")
local tweenService = game:GetService("TweenService")
local httpService = game:GetService("HttpService")
local runService = game:GetService("RunService")
local playersService = game:GetService("Players")
local coreGui = game:GetService("CoreGui")
local textService = game:GetService("TextService")

---Build a font from a built-in family, falling back to Gotham.
---@param enumFont Enum.Font
---@param weight Enum.FontWeight
---@return Font
local function getFont(enumFont, weight)
	local success, font = pcall(function()
		return Font.new(Font.fromEnum(enumFont).Family, weight)
	end)

	return success and font or Font.fromEnum(Enum.Font.Gotham)
end

-- Fonts players can pick for the body text, all built into Roblox (most are Google Fonts). Titillium Web is the design's own.
local FONT_ORDER = {
	"Titillium",
	"Gotham",
	"Builder Sans",
	"Fredoka",
	"Luckiest Guy",
	"Bangers",
	"Denk One",
	"Oswald",
	"Josefin Sans",
	"Michroma",
	"Jura",
	"Press Start",
	"Comic Neue",
	"Permanent Marker",
	"Patrick Hand",
	"Special Elite",
	"Merriweather",
	"Garamond",
	"Creepster",
	"Indie Flower",
}
local FONT_ENUMS = {
	Titillium = "TitilliumWeb",
	Gotham = "Gotham",
	["Builder Sans"] = "BuilderSans",
	Fredoka = "FredokaOne",
	["Luckiest Guy"] = "LuckiestGuy",
	Bangers = "Bangers",
	["Denk One"] = "DenkOne",
	Oswald = "Oswald",
	["Josefin Sans"] = "JosefinSans",
	Michroma = "Michroma",
	Jura = "Jura",
	["Press Start"] = "Arcade",
	["Comic Neue"] = "Cartoon",
	["Permanent Marker"] = "PermanentMarker",
	["Patrick Hand"] = "PatrickHand",
	["Special Elite"] = "SpecialElite",
	Merriweather = "Merriweather",
	Garamond = "Garamond",
	Creepster = "Creepster",
	["Indie Flower"] = "IndieFlower",
}
local FONT_SCALE_RANGE = { 80, 125 }
local FONT_WIDTH_CLAMP = { 0.55, 1.15 }
local FONT_APPLY_DELAY = 0.15
local FIXED_FONT_ATTRIBUTE = "DeepVeinFixedFont"
local FONT_SAMPLE = "The quick brown fox jumps over the lazy dog 0123456789"
local FONT_BODY_KINDS = { body = true, medium = true, bold = true }

local FONTS = {
	body = getFont(Enum.Font.TitilliumWeb, Enum.FontWeight.Regular),
	medium = getFont(Enum.Font.TitilliumWeb, Enum.FontWeight.SemiBold),
	bold = getFont(Enum.Font.TitilliumWeb, Enum.FontWeight.Bold),
	mono = getFont(Enum.Font.RobotoMono, Enum.FontWeight.Medium),
	monoBold = getFont(Enum.Font.RobotoMono, Enum.FontWeight.SemiBold),
	display = getFont(Enum.Font.Sarpanch, Enum.FontWeight.Bold),
}

-- The design's own size factors, before any font or text size change.
local BASE_FACTORS = table.clone(FONT_FACTORS)

-- How wide each family draws, and each text's size in the design font.
local fontWidths = {}
local baseTextSizes = setmetatable({}, { __mode = "k" })

-- The font and size scales currently applied to the window, and the latest queued change.
local appliedFontScale, appliedTextScale = 1, 1
local textApplyToken = 0

---Build a full theme from its source colors.
---@param source table
---@param exact table? exact colors that replace the mixed ones
---@return table
local function makeTheme(source, exact)
	local white, black = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local window, rail, edge = Color3.fromHex(source.window), Color3.fromHex(source.rail), Color3.fromHex(source.edge)
	local accent, text = Color3.fromHex(source.accent), Color3.fromHex(source.text)
	local theme = { window = window, rail = rail, edge = edge, accent = accent, text = text, shadow = black }

	if source.light then
		theme.header = white
		theme.line = Color3.fromHex("E3E6EA")
		theme.divider = Color3.fromHex("E6E8EC")
		theme.card = white
		theme.inset = Color3.fromHex("F7F8F9")
		theme.field = white
		theme.deep = Color3.fromHex("EEF0F3")
		theme.chip = white
		theme.track = edge
		theme.buttonEdge = Color3.fromHex("CDD1D8")
		theme.edgeStrong = Color3.fromHex("B8BEC7")
		theme.lift = white
		theme.soft = Color3.fromHex("4A515B")
		theme.muted = Color3.fromHex("6B737E")
		theme.faint = Color3.fromHex("A2A9B3")
		theme.dim = Color3.fromHex("9AA1AB")
		theme.accentBg = white:Lerp(accent, 0.1)
		theme.accentNav = white:Lerp(accent, 0.12)
		theme.accentEdge = white:Lerp(accent, 0.35)
		theme.accentText = accent:Lerp(black, 0.35)
		theme.accentDim = white:Lerp(accent, 0.2)
		theme.accentMid = white:Lerp(accent, 0.45)
		theme.accentAvatar = white:Lerp(accent, 0.15)
		theme.accentInk = white
		theme.dock = white:Lerp(accent, 0.05)
		theme.ink = white
		theme.gold = Color3.fromHex("B07A10")
		theme.good = Color3.fromHex("2E9E5B")
		theme.red = Color3.fromHex("D8404F")
		theme.dangerBg = Color3.fromHex("FDECEE")
		theme.dangerCard = Color3.fromHex("FFF5F6")
		theme.dangerEdge = Color3.fromHex("F0BEC4")
		theme.dangerText = Color3.fromHex("B02838")
		theme.dangerTitle = Color3.fromHex("8A1E2B")
		theme.dangerSub = Color3.fromHex("B0606A")
	else
		theme.header = rail:Lerp(window, 0.4)
		theme.line = window:Lerp(edge, 0.64)
		theme.divider = window:Lerp(edge, 0.82)
		theme.card = window:Lerp(edge, 0.32)
		theme.inset = window:Lerp(edge, 0.14)
		theme.field = window:Lerp(edge, 0.23)
		theme.deep = rail:Lerp(window, 0.8)
		theme.chip = window:Lerp(edge, 0.8):Lerp(text, 0.02)
		theme.track = edge:Lerp(text, 0.02)
		theme.buttonEdge = edge:Lerp(text, 0.045)
		theme.edgeStrong = edge:Lerp(text, 0.1)
		theme.lift = window:Lerp(edge, 0.32):Lerp(edge, 0.35)
		theme.soft = text:Lerp(window, 0.25)
		theme.muted = text:Lerp(window, 0.45)
		theme.faint = text:Lerp(window, 0.66)
		theme.dim = text:Lerp(window, 0.62)
		theme.accentBg = window:Lerp(accent, 0.1)
		theme.accentNav = window:Lerp(accent, 0.115)
		theme.accentEdge = window:Lerp(accent, 0.27)
		theme.accentText = accent:Lerp(white, 0.6)
		theme.accentDim = window:Lerp(accent, 0.17)
		theme.accentMid = window:Lerp(accent, 0.37)
		theme.accentAvatar = window:Lerp(accent, 0.15)
		theme.accentInk = accent:Lerp(black, 0.86)
		theme.dock = window:Lerp(accent, 0.05)
		theme.ink = rail
		theme.gold = Color3.fromHex("F0B649")
		theme.good = Color3.fromHex("8FE3A6")
		theme.red = Color3.fromHex("FF6B7A")
		theme.dangerBg = Color3.fromHex("1E1416")
		theme.dangerCard = Color3.fromHex("1A1214")
		theme.dangerEdge = Color3.fromHex("4A2A2E")
		theme.dangerText = Color3.fromHex("FFB3BA")
		theme.dangerTitle = Color3.fromHex("FFD6DA")
		theme.dangerSub = Color3.fromHex("C99BA0")
	end

	theme.dangerSolid = Color3.fromHex("E2525F")
	theme.dangerInk = Color3.fromHex("1A0B0D")

	for token, value in pairs(exact or {}) do
		theme[token] = Color3.fromHex(value)
	end

	return theme
end

local THEMES = {}

for name, source in pairs(THEME_SOURCES) do
	THEMES[name] = makeTheme(source, name == "Obsidian" and OBSIDIAN or nil)
end

-- Color tokens. The active theme turns these into real colors.
local THEME = {}

for token in pairs(THEMES.Obsidian) do
	THEME[token] = token
end

-- Interface root.
local screenGui = nil

-- Built instances and window state.
local ui = {}

-- Connections cut on unload.
local connections = {}

-- Everything the appearance settings need to update.
local themed = setmetatable({}, { __mode = "k" })
local corners = setmetatable({}, { __mode = "k" })
local glassy = setmetatable({}, { __mode = "k" })

-- Functions that redraw a control from its value.
local paints = {}

-- Redraw functions for every row bound to a toggle key.
local keyPaints = {}

-- Functions called when a toggle changes.
local toggleWatchers = {}

-- Validation rules for saved settings, by key.
local rules = {}

-- The page each toggle key lives on.
local toggleKeys = {}

-- Rows the search box can filter.
local searchRows = {}

-- Pages by name, and in the order they were added.
local pages = {}
local pageList = {}

-- Rail sections by name, in order.
local sections = {}
local sectionList = {}

-- Cards by id.
local cards = {}

-- The card that owns each slot frame.
local slotCards = setmetatable({}, { __mode = "k" })

-- The press waiting to become a drag, and the drag in progress.
local pointer = { pending = nil, drag = nil, position = Vector2.zero }

-- File paths for configs and the saved layout.
local paths = {
	folder = "DeepVein",
	configs = "DeepVein/configs",
	autoload = "DeepVein/autoload.txt",
	layout = "DeepVein/layout.json",
}

-- The open page.
local currentPage = nil

-- The layout before any saved one was applied.
local defaultLayout = nil

-- Defined further down.
local showPage, saveLayoutSoon, captureLayout, applyLayout, popOut, dock, updateBadges, refreshSettings
local refreshConfigList, refreshFooter

---Connect a signal and cut it on unload.
---@param signal RBXScriptSignal
---@param callback function
---@return RBXScriptConnection
local function connect(signal, callback)
	local connection = signal:Connect(callback)

	connections[#connections + 1] = connection

	return connection
end

---Get the active theme.
---@return table
local function getPalette()
	return THEMES[Library.settings.theme] or THEMES.Obsidian
end

---Get the active look.
---@return table
local function getLook()
	return LOOKS[Library.settings.look] or LOOKS.Soft
end

---Get a theme color as hex, for rich text.
---@param token string
---@return string
local function hexOf(token)
	return "#" .. getPalette()[token]:ToHex()
end

---Bind a property to a theme token.
---@param instance Instance
---@param property string
---@param token string
local function setColor(instance, property, token)
	themed[instance] = themed[instance] or {}
	themed[instance][property] = token
	instance[property] = getPalette()[token]
end

---Set a fixed color that no theme changes.
---@param instance Instance
---@param property string
---@param color Color3
local function setRawColor(instance, property, color)
	if themed[instance] then
		themed[instance][property] = nil
	end

	instance[property] = color
end

---Play a tween and return it.
---@param instance Instance
---@param properties table
---@param duration number?
---@param easing Enum.EasingStyle?
---@param delay number?
---@return Tween
local function tween(instance, properties, duration, easing, delay)
	local info = TweenInfo.new(
		duration or 0.18,
		easing or Enum.EasingStyle.Quint,
		Enum.EasingDirection.Out,
		0,
		false,
		delay or 0
	)
	local created = tweenService:Create(instance, info, properties)

	created:Play()

	return created
end

---Fade a property to a theme token.
---@param instance Instance
---@param property string
---@param token string
---@param duration number?
---@return Tween
local function fadeColor(instance, property, token, duration)
	themed[instance] = themed[instance] or {}
	themed[instance][property] = token

	return tween(instance, { [property] = getPalette()[token] }, duration or 0.18)
end

---Apply the active theme and look to everything.
local function applyAppearance()
	local palette = getPalette()
	local look = getLook()

	-- Set directly: a tween per object dropped the game to 29 FPS on every theme change.
	for instance, properties in pairs(themed) do
		for property, token in pairs(properties) do
			instance[property] = palette[token]
		end
	end

	for corner, radius in pairs(corners) do
		corner.CornerRadius = UDim.new(0, math.floor(radius * look.radius + 0.5))
	end

	for element, transparency in pairs(glassy) do
		element.BackgroundTransparency = math.min(transparency + look.glass, 1)
	end
end

---Create an instance. String colors are theme tokens.
---@param className string
---@param properties table
---@return Instance
local function create(className, properties)
	local instance = Instance.new(className)

	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end

	for property, value in pairs(properties) do
		if property == "Parent" then
			continue
		end

		if COLOR_PROPERTIES[property] and type(value) == "string" then
			setColor(instance, property, value)
		else
			instance[property] = value
		end
	end

	instance.Parent = properties.Parent

	return instance
end

---Round an element and optionally give it an edge.
---@param element GuiObject
---@param radius number
---@param edge string?
---@param thickness number?
---@return UIStroke?
local function style(element, radius, edge, thickness)
	local corner = create("UICorner", {
		CornerRadius = UDim.new(0, math.floor(radius * getLook().radius + 0.5)),
		Parent = element,
	})

	corners[corner] = radius

	if edge then
		return create("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = edge,
			Thickness = thickness or 1,
			Parent = element,
		})
	end

	return nil
end

---Make an element fully round.
---@param element GuiObject
local function pill(element)
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = element })
end

---Add padding to an element.
---@param element GuiObject
---@param top number
---@param right number?
---@param bottom number?
---@param left number?
---@return UIPadding
local function pad(element, top, right, bottom, left)
	right = right or top
	bottom = bottom or top
	left = left or right

	return create("UIPadding", {
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
		PaddingTop = UDim.new(0, top),
		Parent = element,
	})
end

---Add a list layout to an element.
---@param element GuiObject
---@param gap number
---@param horizontal boolean?
---@return UIListLayout
local function list(element, gap, horizontal)
	return create("UIListLayout", {
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
		Parent = element,
	})
end

---Turn a design size into a Roblox text size.
---@param kind string
---@param size number
---@return number
local function textSize(kind, size)
	return math.floor(size * FONT_FACTORS[kind] + 0.5)
end

---Spell text in capitals with a hair space between letters, like the design's letter spacing.
---@param value string
---@return string
local function caps(value)
	local characters = {}

	for _, code in utf8.codes(string.upper(value)) do
		characters[#characters + 1] = utf8.char(code)
	end

	return table.concat(characters, HAIR_SPACE)
end

---Create a text label from a design size.
---@param parent Instance
---@param value string
---@param size number design font size
---@param kind string? body, medium, bold, mono, monoBold or display
---@param color string? a theme token
---@param properties table?
---@return TextLabel
local function text(parent, value, size, kind, color, properties)
	kind = kind or "body"

	local robloxSize = textSize(kind, size)
	local instance = create("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONTS[kind],
		Size = UDim2.new(1, 0, 0, robloxSize),
		Text = value,
		TextColor3 = color or THEME.text,
		TextSize = robloxSize,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})

	baseTextSizes[instance] = math.floor(size * BASE_FACTORS[kind] + 0.5)

	for property, propertyValue in pairs(properties or {}) do
		if COLOR_PROPERTIES[property] and type(propertyValue) == "string" then
			setColor(instance, property, propertyValue)
		else
			instance[property] = propertyValue
		end
	end

	return instance
end

---Get the font family for a picker name.
---@param name string
---@return string?
local function fontFamily(name)
	local success, family = pcall(function()
		return Font.fromEnum(Enum.Font[FONT_ENUMS[name]]).Family
	end)

	return success and family or nil
end

---Measure how wide a family draws a sample line, so sizes can be matched.
---@param family string
---@return number
local function fontWidth(family)
	if fontWidths[family] then
		return fontWidths[family]
	end

	local success, bounds = pcall(function()
		local params = Instance.new("GetTextBoundsParams")

		params.Text = FONT_SAMPLE
		params.Font = Font.new(family, Enum.FontWeight.Regular)
		params.Size = 100
		params.Width = 100000

		return textService:GetTextBoundsAsync(params)
	end)

	fontWidths[family] = success and bounds.X > 0 and bounds.X or 1

	return fontWidths[family]
end

---Apply the picked font and text size to everything in the window.
---@note: Fonts draw at different sizes for the same TextSize, so body text is scaled to the width the design font gives.
local function applyText()
	local family = fontFamily(Library.settings.font) or fontFamily("Titillium")
	local designFamily = fontFamily("Titillium") or family
	local oldFamily = FONTS.body.Family
	local fontScale = math.clamp(fontWidth(designFamily) / fontWidth(family), FONT_WIDTH_CLAMP[1], FONT_WIDTH_CLAMP[2])
	local textScale = math.clamp((Library.settings.fontScale or 100) / 100, FONT_SCALE_RANGE[1] / 100, FONT_SCALE_RANGE[2] / 100)

	for kind, factor in pairs(BASE_FACTORS) do
		if FONT_BODY_KINDS[kind] then
			FONTS[kind] = Font.new(family, FONTS[kind].Weight, FONTS[kind].Style)
			FONT_FACTORS[kind] = factor * fontScale * textScale
		else
			FONT_FACTORS[kind] = factor * textScale
		end
	end

	if screenGui then
		for _, element in ipairs(screenGui:GetDescendants()) do
			if element:IsA("TextLabel") or element:IsA("TextButton") or element:IsA("TextBox") then
				local body = element.FontFace.Family == oldFamily and not element:GetAttribute(FIXED_FONT_ATTRIBUTE)
				local applied = body and appliedFontScale * appliedTextScale or appliedTextScale
				local base = baseTextSizes[element] or element.TextSize / applied

				baseTextSizes[element] = base

				if body then
					element.FontFace = Font.new(family, element.FontFace.Weight, element.FontFace.Style)
				end

				element.TextSize = math.max(1, math.floor(base * (body and fontScale or 1) * textScale + 0.5))
			end
		end
	end

	appliedFontScale, appliedTextScale = fontScale, textScale
end

---Apply text settings once a burst of changes, like dragging the size slider, settles.
local function queueApplyText()
	textApplyToken += 1

	local token = textApplyToken

	task.delay(FONT_APPLY_DELAY, function()
		if token == textApplyToken then
			applyText()
		end
	end)
end

---Load the icon sheet once.
---@return string?
local function loadIcons()
	local success, asset = pcall(function()
		if not isfolder("DeepVein") then
			makefolder("DeepVein")
		end

		if not isfile(ICON_PATH) then
			local data = game:HttpGet(ICON_URL)

			if string.sub(data, 2, 4) ~= "PNG" then
				return nil
			end

			writefile(ICON_PATH, data)
		end

		return getcustomasset(ICON_PATH)
	end)

	return success and asset or nil
end

---Point an icon image at a different icon.
---@param image ImageLabel
---@param name string
local function setIcon(image, name)
	local index = ICONS[name] or 0

	image.ImageRectOffset = Vector2.new(index % ICON_COLUMNS * ICON_CELL, index // ICON_COLUMNS * ICON_CELL)
end

---Create an icon.
---@param parent Instance
---@param name string
---@param size number
---@param color string? a theme token
---@param properties table?
---@return ImageLabel
local function icon(parent, name, size, color, properties)
	local image = create("ImageLabel", {
		BackgroundTransparency = 1,
		Image = ui.iconAsset or "",
		ImageColor3 = color or THEME.soft,
		ImageRectSize = Vector2.new(ICON_CELL, ICON_CELL),
		Size = UDim2.fromOffset(size, size),
		Parent = parent,
	})

	setIcon(image, name)

	for property, value in pairs(properties or {}) do
		if COLOR_PROPERTIES[property] and type(value) == "string" then
			setColor(image, property, value)
		else
			image[property] = value
		end
	end

	return image
end

---Draw six grip dots, 10 by 16.
---@param parent Instance
---@param properties table?
---@return Frame
local function drawGrip(parent, properties)
	local grip = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(10, 16),
		Parent = parent,
	})

	for _, offset in ipairs({ { 2, 3 }, { 6, 3 }, { 2, 7 }, { 6, 7 }, { 2, 11 }, { 6, 11 } }) do
		local dot = create("Frame", {
			BackgroundColor3 = THEME.faint,
			Position = UDim2.fromOffset(offset[1] - 0.3, offset[2] - 0.3),
			Size = UDim2.fromOffset(2.6, 2.6),
			Parent = grip,
		})

		pill(dot)
	end

	for property, value in pairs(properties or {}) do
		grip[property] = value
	end

	return grip
end

---Fade grip dots in or out.
---@param grip Frame
---@param shown boolean
local function setGripShown(grip, shown)
	for _, dot in ipairs(grip:GetChildren()) do
		if dot:IsA("Frame") then
			tween(dot, { BackgroundTransparency = shown and 0 or 1 }, 0.16)
		end
	end
end

---Fade a background between two tokens while the pointer is over it.
---@param button GuiObject
---@param normal string
---@param hovered string
local function hover(button, normal, hovered)
	button.MouseEnter:Connect(function()
		fadeColor(button, "BackgroundColor3", hovered)
	end)

	button.MouseLeave:Connect(function()
		fadeColor(button, "BackgroundColor3", normal)
	end)
end

---Shrink a button while pressed and spring it back.
---@param button GuiButton
---@param amount number?
local function addPress(button, amount)
	local scale = create("UIScale", { Parent = button })
	local pressed = false

	button.MouseButton1Down:Connect(function()
		pressed = true
		tween(scale, { Scale = amount or 0.96 }, 0.08)
	end)

	-- Only spring back after a real press, so moving the mouse around creates no tweens.
	for _, signal in ipairs({ button.MouseButton1Up, button.MouseLeave }) do
		signal:Connect(function()
			if pressed then
				pressed = false
				tween(scale, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
			end
		end)
	end
end

---Set label text only when it changed.
---@param target TextLabel
---@param value string
local function setText(target, value)
	if target.Text ~= value then
		target.Text = value
	end
end

-- Last value shown by each bar.
local barValues = setmetatable({}, { __mode = "k" })

---Glide a progress bar only when its value changed.
---@param fill Frame
---@param alpha number
local function setBar(fill, alpha)
	alpha = math.clamp(alpha, 0, 1)

	if math.abs(alpha - (barValues[fill] or -1)) > 0.001 then
		barValues[fill] = alpha
		tween(fill, { Size = UDim2.fromScale(alpha, 1) }, 0.5)
	end
end

---Check for a click or touch.
---@param input InputObject
---@return boolean
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

---Check for pointer movement.
---@param input InputObject
---@return boolean
local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

---Get an input's position as a Vector2.
---@param input InputObject
---@return Vector2
local function inputPosition(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end

---Check whether a point is inside a GUI object.
---@param object GuiObject
---@param position Vector2
---@return boolean
local function isInside(object, position)
	local topLeft = object.AbsolutePosition
	local bottomRight = topLeft + object.AbsoluteSize

	return position.X >= topLeft.X and position.Y >= topLeft.Y and position.X <= bottomRight.X and position.Y <= bottomRight.Y
end

---Wait for a press to move far enough, then start a drag. A press that never moves is a click.
---@param input InputObject
---@param handlers table begin(position, start) returns a drag, click() runs on a plain click
local function trackPress(input, handlers)
	if pointer.drag or pointer.pending or ui.busy then
		return
	end

	pointer.pending = { start = inputPosition(input), handlers = handlers }
end

---Run a callback without letting its error break the window.
---@param labelText string
---@param callback function?
---@vararg any
local function safeCall(labelText, callback, ...)
	if not callback then
		return
	end

	local success, message = pcall(callback, ...)

	if not success then
		warn(string.format("[DeepVein] %s: %s", labelText, tostring(message)))
	end
end

---Ease a value from 0 to 1, fast then slow.
---@param alpha number
---@return number
local function easeOut(alpha)
	return 1 - (1 - alpha) ^ 4
end

---Check that the executor can save files.
---@return boolean
local function canSave()
	return writefile ~= nil and readfile ~= nil and isfile ~= nil and isfolder ~= nil and makefolder ~= nil
end

---Create the save folders.
local function ensureFolders()
	if not isfolder(paths.folder) then
		makefolder(paths.folder)
	end

	if not isfolder(paths.configs) then
		makefolder(paths.configs)
	end
end

---Read and decode a JSON file.
---@param path string
---@return table?
local function readJson(path)
	if not canSave() or not isfile(path) then
		return nil
	end

	local success, value = pcall(function()
		return httpService:JSONDecode(readfile(path))
	end)

	return success and type(value) == "table" and value or nil
end

-- Bumped on every layout change, so only the last one writes.
local layoutSaveToken = 0

---Save the layout shortly after the last change.
function saveLayoutSoon()
	if not canSave() or not defaultLayout then
		return
	end

	layoutSaveToken += 1

	local token = layoutSaveToken

	refreshFooter()

	task.delay(LAYOUT_SAVE_DELAY, function()
		if token ~= layoutSaveToken or not Library.running then
			return
		end

		pcall(function()
			ensureFolders()
			writefile(paths.layout, httpService:JSONEncode(captureLayout()))
		end)
	end)
end

---List the slot frames in a container, in order.
---@param container Instance
---@param except Instance?
---@return Frame[]
local function listSlots(container, except)
	local slots = {}

	for _, child in ipairs(container:GetChildren()) do
		if child ~= except and child:GetAttribute("DeepVeinSlot") then
			slots[#slots + 1] = child
		end
	end

	table.sort(slots, function(left, right)
		return left.LayoutOrder < right.LayoutOrder
	end)

	return slots
end

---Number slots 2, 4, 6..., leaving odd numbers free for markers.
---@param container Instance
---@param except Instance?
local function renumber(container, except)
	for index, slot in ipairs(listSlots(container, except)) do
		slot.LayoutOrder = index * 2
	end
end

---Find where a pointer height would insert into a container.
---@param container Instance
---@param except Instance?
---@param y number
---@return number
local function insertIndex(container, except, y)
	local slots = listSlots(container, except)

	for index, slot in ipairs(slots) do
		if y < slot.AbsolutePosition.Y + slot.AbsoluteSize.Y / 2 then
			return index
		end
	end

	return #slots + 1
end

---Create the outline left where a dragged item started.
---@param container Instance
---@param insertAt number
---@param session table
---@return Frame
local function makeGhost(container, insertAt, session)
	local outer = create("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = insertAt * 2 - 1,
		Size = UDim2.new(1, 0, 0, session.height),
		Parent = container,
	})

	local inner = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, session.height - session.gap),
		Parent = outer,
	})

	local stroke = style(inner, session.radius, THEME.edgeStrong)

	stroke.Transparency = 0.35

	if session.ghostText then
		text(inner, session.ghostText, 12, "body", THEME.dim, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end

	return outer
end

---Create the glowing line that shows where a dragged item will land.
---@param container Instance
---@param insertAt number
---@param session table
---@return Frame
local function makeMarker(container, insertAt, session)
	local outer = create("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = insertAt * 2 - 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = container,
	})

	local line = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = THEME.accent,
		Position = UDim2.new(0.5, 0, 0, session.markerTop),
		Size = UDim2.new(1, -session.markerInset * 2, 0, 3),
		Parent = outer,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 2), Parent = line })

	local glow = create("UIStroke", { Color = THEME.accent, Thickness = 3, Transparency = 0.7, Parent = line })

	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	return outer
end

---Move the landing line. Siblings slide apart where it opens and close where it left.
---@param session table
---@param container Instance
---@param insertAt number
local function moveMarker(session, container, insertAt)
	if session.container == container and session.insertAt == insertAt then
		return
	end

	local leaving = session.marker

	if leaving then
		tween(leaving, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)

		task.delay(0.19, function()
			leaving:Destroy()
		end)
	end

	session.container, session.insertAt, session.marker = container, insertAt, nil

	-- Dropping right where the item started needs no line.
	if container == session.ghostContainer and insertAt == session.ghostIndex then
		return
	end

	renumber(container, session.slot)
	session.marker = makeMarker(container, insertAt, session)
	tween(session.marker, { Size = UDim2.new(1, 0, 0, session.markerHeight) }, 0.18)
end

---Glide a dragged item into its landing place, then call done with the frame that held the place.
---@param session table
---@param toPosition function turns a screen position into the item's Position
---@param done function
local function settle(session, toPosition, done)
	local landing = session.marker or session.ghost

	ui.busy = true

	-- The line opens to full size while the start outline closes, so everything slides into place.
	if session.marker then
		for _, child in ipairs(landing:GetChildren()) do
			child:Destroy()
		end

		tween(landing, { Size = UDim2.new(1, 0, 0, session.height) }, 0.26)
		tween(session.ghost, { Size = UDim2.new(1, 0, 0, 0) }, 0.26)
	end

	local start = session.slot.Position
	local startedAt = os.clock()
	local gliding

	gliding = connect(runService.RenderStepped, function()
		local alpha = math.clamp((os.clock() - startedAt) / 0.3, 0, 1)
		local target = toPosition(landing.AbsolutePosition)

		session.slot.Position = start:Lerp(target, easeOut(alpha))

		if alpha >= 1 then
			gliding:Disconnect()

			if Library.running then
				done(landing)

				if session.marker then
					session.ghost:Destroy()
				end

				landing:Destroy()
			end

			ui.busy = false
		end
	end)
end

---Check whether a card can be seen right now.
---@param card table
---@return boolean
local function isCardVisible(card)
	if card.pop then
		return ui.popLayer.Visible and not card.pop.collapsed
	end

	return ui.windowShown and not ui.minimized and currentPage == card.page
end

---Paint a tab as selected or not.
---@param page table
local function paintTab(page)
	local selected = page == currentPage
	local tab = page.tab

	fadeColor(tab.button, "BackgroundColor3", selected and THEME.accentNav or THEME.inset)
	tween(tab.button, { BackgroundTransparency = selected and 0 or 1 }, 0.18)
	tween(tab.stroke, { Transparency = selected and 0 or 1 }, 0.18)
	fadeColor(tab.name, "TextColor3", selected and THEME.accentText or THEME.soft)
	fadeColor(tab.icon, "ImageColor3", selected and THEME.accent or THEME.soft)
	tab.name.FontFace = selected and FONTS.medium or FONTS.body
end

---Count toggles that are on, per page, for the tab badges and page subtitles.
function updateBadges()
	for _, page in ipairs(pageList) do
		local total, on = #page.toggleKeys, 0

		for _, key in ipairs(page.toggleKeys) do
			on += Library.toggles[key] and 1 or 0
		end

		setText(page.tab.badge, on > 0 and string.format("%d on", on) or "")

		if page.subtitle and total > 0 then
			local prefix = page.description ~= "" and page.description .. " " or ""

			setText(page.subtitle, string.format("%s%d of %d running.", prefix, on, total))
		end
	end

	for _, card in pairs(cards) do
		if card.pop and card.pop.badge then
			local on = 0

			for _, key in ipairs(card.toggleKeys) do
				on += Library.toggles[key] and 1 or 0
			end

			setText(card.pop.badge, on > 0 and string.format("%d on", on) or "")
		end
	end
end

---Show the hide key, config and theme in the footer.
function refreshFooter()
	if not ui.footerKey then
		return
	end

	local settings = Library.settings
	local key = settings.key == "RightShift" and "RShift" or settings.key == "LeftShift" and "LShift" or settings.key

	setText(ui.footerKey, key)

	local config = ui.activeConfig
	local autoload = ui.autoloadName

	ui.footerConfig.Text = config
			and string.format(
				'Config: <font color="%s">%s</font>%s',
				hexOf(THEME.soft),
				config,
				config == autoload and " (autoload)" or ""
			)
		or "Config: none"

	local floating = 0

	for _, card in pairs(cards) do
		floating += card.pop and 1 or 0
	end

	setText(
		ui.footerRight,
		floating > 0 and string.format("%d card%s popped out", floating, floating == 1 and "" or "s")
			or "Theme: " .. settings.theme
	)
end

---Get the height a card needs for its own content, ignoring any stretch.
---@param card table
---@return number
local function naturalHeight(card)
	local scale = ui.scale
	local height = card.paddingValues[1] * 2 + card.body.AbsoluteSize.Y / scale

	if card.header.Visible then
		height += card.header.AbsoluteSize.Y / scale + card.gap
	end

	if card.note then
		height = card.note.AbsoluteSize.Y / scale
	end

	return math.max(height, card.pop and 0 or card.minHeight or 0)
end

---Get the smallest size a card's constraint may take: its own minimum height, minus padding.
---@param card table
---@return Vector2
local function baseMinimum(card)
	return Vector2.new(0, card.minHeight and card.minHeight - card.paddingValues[1] * 2 or 0)
end

---Stretch the last card in each column of the page's bottom row down to the page's bottom edge, like the design.
---@param page table
local function stretchPage(page)
	local lastRow = page.rows[#page.rows]

	if not page.stretch or not lastRow or not page.frame.Visible or ui.busy then
		return
	end

	local scale = ui.scale
	local above = 0

	for index = 1, #page.rows - 1 do
		above += page.rows[index].frame.AbsoluteSize.Y / scale
	end

	local available = page.scroller.AbsoluteWindowSize.Y / scale - page.bottomPadding - above

	for _, column in ipairs(lastRow.columns) do
		local slots = listSlots(column)
		local used = 0

		for index, slot in ipairs(slots) do
			local card = slotCards[slot]

			if index < #slots then
				card.stretch.MinSize = baseMinimum(card)
				used += naturalHeight(card) + page.gap
			elseif not card.pop then
				local fill = math.max(naturalHeight(card), available - used)

				card.stretch.MinSize = Vector2.new(0, math.max(fill - card.paddingValues[1] * 2, 0))
			end
		end
	end
end

-- Pages waiting for a stretch on the next frame.
local stretchQueue = {}

---Stretch a page's columns once the layout has settled.
---@param page table
local function stretchSoon(page)
	if not page or not page.stretch or stretchQueue[page] then
		return
	end

	stretchQueue[page] = true

	task.defer(function()
		task.wait()
		stretchQueue[page] = nil

		if Library.running then
			stretchPage(page)
		end
	end)
end

---Fade a page's cards in one after another.
---@param page table
local function reveal(page)
	local scale = ui.scale
	local targets = {}

	stretchPage(page)
	page.scroller.CanvasPosition = Vector2.zero
	page.scroller.Position = UDim2.new(0, 0, 0, page.contentTop + 10)
	tween(page.scroller, { Position = UDim2.new(0, 0, 0, page.contentTop) }, 0.34)

	if page.title then
		page.title.TextTransparency = 1
		page.subtitle.TextTransparency = 1
		tween(page.title, { TextTransparency = 0 }, 0.3)
		tween(page.subtitle, { TextTransparency = 0 }, 0.3, nil, 0.05)
	end

	for _, card in ipairs(page.cards) do
		if card.slot.Parent and card.slot.Parent ~= ui.dragLayer then
			targets[#targets + 1] = card
		end
	end

	table.sort(targets, function(left, right)
		local leftY, rightY = left.slot.AbsolutePosition.Y, right.slot.AbsolutePosition.Y

		if math.abs(leftY - rightY) > 4 then
			return leftY < rightY
		end

		return left.slot.AbsolutePosition.X < right.slot.AbsolutePosition.X
	end)

	for index, card in ipairs(targets) do
		local size = card.frame.AbsoluteSize / scale

		if size.X < 1 or size.Y < 1 then
			continue
		end

		-- A veil in the window color fades away, so the card seems to fade in.
		local veil = create("Frame", {
			BackgroundColor3 = THEME.window,
			Size = UDim2.fromOffset(size.X, size.Y),
			ZIndex = 5,
			Parent = card.slot,
		})

		style(veil, 12)
		tween(veil, { BackgroundTransparency = 1 }, 0.34, Enum.EasingStyle.Quad, (index - 1) * REVEAL_STAGGER)

		task.delay((index - 1) * REVEAL_STAGGER + 0.36, function()
			veil:Destroy()
		end)
	end
end

---Show one page.
---@param name string
function showPage(name)
	local page = pages[name]

	if not page or page == currentPage then
		return
	end

	currentPage = page

	for _, other in ipairs(pageList) do
		other.frame.Visible = other == page
		paintTab(other)
	end

	reveal(page)
end

---Create a small square icon button.
---@param parent Instance
---@param iconName string
---@param properties table?
---@return TextButton, ImageLabel
local function iconButton(parent, iconName, properties)
	local button = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = THEME.chip,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(28, 28),
		Text = "",
		Parent = parent,
	})

	style(button, 7)
	addPress(button, 0.9)

	local image = icon(button, iconName, 14, THEME.muted, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})

	button.MouseEnter:Connect(function()
		tween(button, { BackgroundTransparency = 0.2 }, 0.15)
		fadeColor(image, "ImageColor3", button:GetAttribute("HoverToken") or THEME.text, 0.15)
	end)

	button.MouseLeave:Connect(function()
		tween(button, { BackgroundTransparency = button:GetAttribute("RestTransparency") or 1 }, 0.15)
		fadeColor(image, "ImageColor3", button:GetAttribute("RestToken") or THEME.muted, 0.15)
	end)

	for property, value in pairs(properties or {}) do
		button[property] = value
	end

	return button, image
end

---Build a button in one of the design's styles.
---@param parent Instance
---@param label string
---@param kind string? "ghost" (default), "text", "primary", "danger", "dangerSolid" or "dangerSoft"
---@param callback function
---@param height number?
---@return TextButton
local function makeButton(parent, label, kind, callback, height)
	kind = kind or "ghost"

	local styles = {
		ghost = { bg = THEME.card, bgAlpha = 1, edge = THEME.buttonEdge, text = THEME.soft, font = "body" },
		text = { bg = THEME.card, bgAlpha = 1, edge = THEME.buttonEdge, text = THEME.text, font = "body" },
		primary = { bg = THEME.accent, bgAlpha = 0, text = THEME.accentInk, font = "bold" },
		danger = { bg = THEME.card, bgAlpha = 1, edge = THEME.dangerEdge, text = THEME.dangerText, font = "body" },
		dangerSolid = { bg = THEME.dangerSolid, bgAlpha = 0, text = THEME.dangerInk, font = "bold" },
		dangerSoft = { bg = THEME.dangerBg, bgAlpha = 0, edge = THEME.dangerEdge, text = THEME.dangerText, font = "medium" },
	}
	local look = styles[kind] or styles.ghost
	local button = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = look.bg,
		BackgroundTransparency = look.bgAlpha,
		FontFace = FONTS[look.font],
		Size = UDim2.new(1, 0, 0, height or 34),
		Text = label,
		TextColor3 = look.text,
		TextSize = textSize(look.font, 13),
		Parent = parent,
	})

	style(button, 9, look.edge)
	addPress(button)

	button.MouseEnter:Connect(function()
		if look.bgAlpha == 1 then
			fadeColor(button, "BackgroundColor3", THEME.chip)
			tween(button, { BackgroundTransparency = 0.4 }, 0.15)
		else
			tween(button, { BackgroundTransparency = 0.12 }, 0.15)
		end
	end)

	button.MouseLeave:Connect(function()
		tween(button, { BackgroundTransparency = look.bgAlpha }, 0.15)
	end)

	button.MouseButton1Click:Connect(function()
		safeCall(label, callback)
	end)

	return button
end

---Build the panel that takes a card's place while it floats.
---@param card table
---@param height number
---@return Frame
local function buildDockNote(card, height)
	local note = create("Frame", {
		BackgroundColor3 = THEME.dock,
		ClipsDescendants = true,
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, height),
		Parent = card.frame,
	})

	card.noteStroke = style(note, 12, THEME.accentEdge)

	local holder = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -40, 0, 0),
		Parent = note,
	})

	local layout = list(holder, 12)

	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	icon(holder, "external-link", 32, THEME.accent, { LayoutOrder = 1 })
	card.noteTitle = text(holder, card.title .. " is popped out", 15, "medium", THEME.accentText, {
		LayoutOrder = 2,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	text(holder, "It's floating over the game. Its settings still save with your config.", 12, "body", THEME.muted, {
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 3,
		Size = UDim2.new(0, 240, 0, 0),
		TextTruncate = Enum.TextTruncate.None,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local button = makeButton(holder, "Dock it back here", "ghost", function()
		dock(card)
	end)

	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(0, 34)
	button.LayoutOrder = 4
	button.FontFace = FONTS.medium
	setColor(button, "BackgroundColor3", THEME.accentBg)
	button.BackgroundTransparency = 0
	setColor(button, "TextColor3", THEME.accentText)
	setColor(button:FindFirstChildOfClass("UIStroke"), "Color", THEME.accentEdge)
	pad(button, 0, 16)

	return note
end

---Show the dock target while a floating card hovers over the window.
---@param card table
---@param hovering boolean
local function setDockHover(card, hovering)
	if card.dockHover == hovering or not card.note then
		return
	end

	card.dockHover = hovering
	fadeColor(card.noteStroke, "Color", hovering and THEME.accent or THEME.accentEdge)
	fadeColor(card.note, "BackgroundColor3", hovering and THEME.accentBg or THEME.dock)
	card.noteTitle.Text = hovering and "Release to dock it here" or card.title .. " is popped out"
	fadeColor(card.pop.stroke, "Color", hovering and THEME.accent or THEME.edge)
end

---Fold a floating card down to its header, or open it again.
---@param card table
---@param collapsed boolean
---@param instant boolean?
local function setCollapsed(card, collapsed, instant)
	local pop = card.pop

	if not pop or pop.collapsed == collapsed then
		return
	end

	pop.collapsed = collapsed
	pop.token += 1

	local token = pop.token
	local content = pop.content
	local full = pop.wrap.AbsoluteSize.Y / ui.scale
	local duration = instant and 0 or 0.28

	setIcon(pop.collapseIcon, collapsed and "chevron-down" or "minus")
	pop.line.Visible = not collapsed
	pop.filler.Visible = not collapsed
	pop.dot.Visible = collapsed
	pop.badge.Visible = collapsed
	content.AutomaticSize = Enum.AutomaticSize.None

	if collapsed then
		content.Size = UDim2.new(1, 0, 0, full)
		tween(content, { Size = UDim2.new(1, 0, 0, 0) }, duration)
		tween(pop.frame, { Size = UDim2.fromOffset(260, 0) }, duration)
	else
		content.Size = UDim2.new(1, 0, 0, 0)
		tween(content, { Size = UDim2.new(1, 0, 0, full) }, duration)
		tween(pop.frame, { Size = UDim2.fromOffset(pop.width, 0) }, duration)

		task.delay(duration + 0.02, function()
			if pop.token == token and not pop.collapsed then
				content.AutomaticSize = Enum.AutomaticSize.Y
				content.Size = UDim2.new(1, 0, 0, 0)
			end
		end)
	end

	updateBadges()
	saveLayoutSoon()
end

---Keep a floating window on screen.
---@param position Vector2
---@param size Vector2
---@return Vector2
local function clampToScreen(position, size)
	local viewport = ui.viewport

	return Vector2.new(
		math.clamp(position.X, 0, math.max(viewport.X - size.X, 0)),
		math.clamp(position.Y, 0, math.max(viewport.Y - 44, 0))
	)
end

---Build the floating window for a card.
---@param card table
---@param width number
---@return table
local function buildPopout(card, width)
	local pop = { collapsed = false, token = 0, width = width }
	local frame = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = THEME.window,
		ClipsDescendants = true,
		Size = UDim2.fromOffset(width, 0),
		Parent = ui.popLayer,
	})

	glassy[frame] = 0
	frame.BackgroundTransparency = getLook().glass
	pop.frame = frame
	pop.stroke = style(frame, 12, THEME.edge)
	pop.scale = create("UIScale", { Scale = ui.scale, Parent = frame })
	list(frame, 0)

	local header = create("Frame", {
		Active = true,
		BackgroundColor3 = THEME.header,
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = frame,
	})

	glassy[header] = 0
	style(header, 12)
	pop.filler = create("Frame", {
		BackgroundColor3 = THEME.header,
		Position = UDim2.new(0, 0, 1, -12),
		Size = UDim2.new(1, 0, 0, 12),
		Parent = header,
	})
	pop.line = create("Frame", {
		BackgroundColor3 = THEME.line,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = header,
	})

	local row = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = header,
	})

	pad(row, 0, 6, 0, 12)
	list(row, 8, true)
	drawGrip(row, { LayoutOrder = 1 })
	icon(row, "gem", 14, THEME.accent, { LayoutOrder = 2 })

	pop.dot = create("Frame", {
		BackgroundColor3 = THEME.accent,
		LayoutOrder = 3,
		Size = UDim2.fromOffset(8, 8),
		Visible = false,
		Parent = row,
	})

	pill(pop.dot)

	local title = text(row, card.title, 13, "medium", THEME.text, { LayoutOrder = 4, Size = UDim2.new(0, 10, 1, 0) })

	create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = title })

	pop.badge = text(row, "", 11, "mono", THEME.accent, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 5,
		Size = UDim2.new(0, 0, 1, 0),
		TextTruncate = Enum.TextTruncate.None,
		Visible = false,
	})

	local collapseButton, collapseIcon = iconButton(row, "minus", { LayoutOrder = 6 })

	pop.collapseIcon = collapseIcon

	local dockButton, dockIcon = iconButton(row, "arrow-down-to-line", { LayoutOrder = 7 })

	dockButton:SetAttribute("RestTransparency", 0)
	dockButton:SetAttribute("RestToken", THEME.accent)
	dockButton:SetAttribute("HoverToken", THEME.accentText)
	setColor(dockButton, "BackgroundColor3", THEME.accentBg)
	dockButton.BackgroundTransparency = 0
	setColor(dockIcon, "ImageColor3", THEME.accent)

	collapseButton.MouseButton1Click:Connect(function()
		setCollapsed(card, not pop.collapsed)
	end)

	dockButton.MouseButton1Click:Connect(function()
		dock(card)
	end)

	pop.content = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = frame,
	})
	pop.wrap = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = pop.content,
	})

	pad(pop.wrap, 12)

	-- Drag the header to move it. Drop it over the window to dock it.
	header.InputBegan:Connect(function(input)
		if not isPress(input) or pointer.drag or ui.busy then
			return
		end

		local start = inputPosition(input)
		local origin = Vector2.new(frame.Position.X.Offset, frame.Position.Y.Offset)
		local overWindow = false

		tween(pop.scale, { Scale = ui.scale * 1.02 }, 0.2, Enum.EasingStyle.Back)

		pointer.drag = {
			move = function(position)
				local target = clampToScreen(origin + position - start, frame.AbsoluteSize)

				frame.Position = UDim2.fromOffset(target.X, target.Y)
				overWindow = ui.windowShown and not ui.minimized and isInside(ui.main, position)

				if overWindow and currentPage ~= card.page then
					showPage(card.page.name)
				end

				setDockHover(card, overWindow)
			end,
			finish = function()
				tween(pop.scale, { Scale = ui.scale }, 0.24, Enum.EasingStyle.Back)
				setDockHover(card, false)

				if overWindow then
					dock(card)
				else
					saveLayoutSoon()
				end
			end,
		}
	end)

	return pop
end

---Hide or show a card's own frame while it floats.
---@param card table
---@param floating boolean
local function setCardFloating(card, floating)
	card.header.Visible = not floating and card.headerShown
	card.padding.PaddingTop = UDim.new(0, floating and 0 or card.paddingValues[1])
	card.padding.PaddingBottom = UDim.new(0, floating and 0 or card.paddingValues[1])
	card.padding.PaddingLeft = UDim.new(0, floating and 0 or card.paddingValues[2])
	card.padding.PaddingRight = UDim.new(0, floating and 0 or card.paddingValues[2])
	glassy[card.frame] = (not floating) and 0 or nil
	card.frame.BackgroundTransparency = floating and 1 or getLook().glass
	card.stroke.Transparency = floating and 1 or 0

	card.stretch.MinSize = floating and Vector2.zero or baseMinimum(card)
	stretchSoon(card.page)

	for _, overlay in ipairs(card.overlays) do
		overlay.Visible = false
	end
end

---Float a card over the game.
---@param card table
---@param restore Vector2? a saved position, placed without animation
function popOut(card, restore)
	if card.pop then
		return
	end

	local scale = ui.scale
	local start = card.frame.AbsolutePosition
	local width = card.frame.AbsoluteSize.X / scale
	local height = card.frame.AbsoluteSize.Y / scale

	if width < 50 then
		width = DEFAULT_POP_WIDTH
	end

	local pop = buildPopout(card, width)

	card.pop = pop
	setCardFloating(card, true)
	card.note = buildDockNote(card, restore and DOCK_NOTE_HEIGHT or math.max(height, 60))
	card.body.Parent = pop.wrap

	if restore then
		pop.frame.Position = UDim2.fromOffset(restore.X, restore.Y)
	else
		local target = clampToScreen(start + POP_OFFSET, Vector2.new(width * scale, 100))

		pop.frame.Position = UDim2.fromOffset(start.X, start.Y)
		pop.scale.Scale = scale * 0.94
		tween(pop.frame, { Position = UDim2.fromOffset(target.X, target.Y) }, 0.36)
		tween(pop.scale, { Scale = scale }, 0.4, Enum.EasingStyle.Back)
		tween(card.note, { Size = UDim2.new(1, 0, 0, DOCK_NOTE_HEIGHT) }, 0.32)
	end

	updateBadges()
	saveLayoutSoon()
end

---Put a floating card back in its place in the window.
---@param card table
---@param instant boolean?
function dock(card, instant)
	local pop = card.pop

	if not pop or pop.docking then
		return
	end

	pop.docking = true

	local function finish()
		card.body.Parent = card.frame

		if card.note then
			card.note:Destroy()
			card.note = nil
		end

		pop.frame:Destroy()
		card.pop = nil
		card.dockHover = false
		setCardFloating(card, false)
		saveLayoutSoon()
	end

	local visible = not instant and ui.windowShown and not ui.minimized and currentPage == card.page

	if not visible then
		finish()

		return
	end

	if pop.collapsed then
		pop.content.AutomaticSize = Enum.AutomaticSize.Y
	end

	local paddingValues = card.paddingValues
	local cardHeight = card.body.AbsoluteSize.Y / ui.scale
		+ paddingValues[1] * 2
		+ (card.headerShown and card.header.AbsoluteSize.Y / ui.scale + card.gap or 0)
	local target = card.frame.AbsolutePosition

	tween(pop.frame, { Position = UDim2.fromOffset(target.X, target.Y) }, 0.28)
	tween(pop.scale, { Scale = ui.scale * 0.97 }, 0.28)
	tween(card.note, { Size = UDim2.new(1, 0, 0, math.max(cardHeight, card.minHeight or 0)) }, 0.28)
	task.delay(0.28, function()
		if Library.running then
			finish()
		end
	end)
end

---Lift a dragged item: tilt it, light its edge and drop a shadow.
---@param target GuiObject the visible box
---@param stroke UIStroke
---@param shadow Frame
---@param tilt number
---@param slot Frame
local function lift(target, stroke, shadow, tilt, slot)
	fadeColor(target, "BackgroundColor3", THEME.lift, 0.2)
	tween(target, { BackgroundTransparency = 0 }, 0.2)
	fadeColor(stroke, "Color", THEME.accent, 0.2)
	tween(stroke, { Transparency = 0 }, 0.2)
	tween(slot, { Rotation = tilt }, 0.28, Enum.EasingStyle.Back)
	tween(shadow, { BackgroundTransparency = 0.45 }, 0.26)
end

---Put a lifted item down again.
---@param target GuiObject
---@param stroke UIStroke
---@param shadow Frame
---@param slot Frame
---@param rest table background, backgroundAlpha, stroke, strokeAlpha
local function putDown(target, stroke, shadow, slot, rest)
	fadeColor(target, "BackgroundColor3", rest.background, 0.26)
	tween(target, { BackgroundTransparency = rest.backgroundAlpha }, 0.26)
	fadeColor(stroke, "Color", rest.stroke, 0.26)
	tween(stroke, { Transparency = rest.strokeAlpha }, 0.26)
	tween(slot, { Rotation = 0 }, 0.3, Enum.EasingStyle.Back)
	tween(shadow, { BackgroundTransparency = 1 }, 0.24)
end

---Find the column and position a pointer is over.
---@param page table
---@param position Vector2
---@param except Instance
---@return Frame, number
local function findCardTarget(page, position, except)
	local bestColumn, bestDistance = nil, math.huge

	for _, column in ipairs(page:GetColumns()) do
		local topLeft = column.AbsolutePosition
		local bottomRight = topLeft + Vector2.new(column.AbsoluteSize.X, math.max(column.AbsoluteSize.Y, 40))
		local dx = position.X < topLeft.X and topLeft.X - position.X
			or position.X > bottomRight.X and position.X - bottomRight.X
			or 0
		local dy = position.Y < topLeft.Y and topLeft.Y - position.Y
			or position.Y > bottomRight.Y and position.Y - bottomRight.Y
			or 0
		local distance = dx * dx + dy * dy

		if distance < bestDistance then
			bestColumn, bestDistance = column, distance
		end
	end

	return bestColumn, insertIndex(bestColumn, except, position.Y)
end

---Create a drop shadow in the drag layer.
---@param width number
---@param height number
---@param radius number
---@return Frame
local function makeShadow(width, height, radius)
	local shadow = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = THEME.shadow,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(width + 8, height + 8),
		Parent = ui.dragLayer,
	})

	style(shadow, radius + 4)

	return shadow
end

---Start dragging a card around its page.
---@param card table
---@param position Vector2
---@param start Vector2
---@return table?
local function beginCardDrag(card, position, start)
	local page = card.page

	if card.pop or page ~= currentPage then
		return nil
	end

	local scale = ui.scale
	local slot = card.slot
	local layer = ui.dragLayer
	local column = slot.Parent
	local absolute = slot.AbsolutePosition
	local width = slot.AbsoluteSize.X / scale
	local session = {
		slot = slot,
		height = slot.AbsoluteSize.Y / scale,
		gap = page.gap,
		radius = 12,
		markerHeight = page.gap + 6,
		markerTop = math.floor((page.gap + 6) / 2) - 1,
		markerInset = 0,
		ghostText = card.title .. " was here",
	}

	local before = 0

	for _, other in ipairs(listSlots(column, slot)) do
		before += other.LayoutOrder < slot.LayoutOrder and 1 or 0
	end

	renumber(column, slot)
	session.ghostIndex = before + 1
	session.ghostContainer = column
	session.container, session.insertAt = column, session.ghostIndex
	session.ghost = makeGhost(column, session.ghostIndex, session)

	local shadow = makeShadow(width, session.height - page.gap, 12)

	slot.Parent = layer
	slot.AnchorPoint = Vector2.new(0.5, 0)
	slot.Size = UDim2.fromOffset(width, 0)

	local grab = start - absolute

	---Place the card under the pointer.
	---@param at Vector2
	local function place(at)
		local origin = layer.AbsolutePosition
		local x = (at.X - grab.X - origin.X) / scale + width / 2
		local y = (at.Y - grab.Y - origin.Y) / scale

		slot.Position = UDim2.fromOffset(x, y)
	end

	---Move the line to where the card would land.
	local function retarget()
		local target, insertAt = findCardTarget(page, pointer.position, slot)

		moveMarker(session, target, insertAt)
	end

	place(position)
	lift(card.frame, card.stroke, shadow, 1.5, slot)

	-- Keep the shadow under the card, and scroll the page while the card is held near its top or bottom.
	local following = connect(runService.RenderStepped, function(deltaTime)
		local scroller = page.scroller
		local top = scroller.AbsolutePosition.Y
		local bottom = top + scroller.AbsoluteSize.Y
		local y = pointer.position.Y
		local speed = 0

		shadow.Position = UDim2.new(slot.Position.X, slot.Position.Y + UDim.new(0, 12))

		if session.settling then
			return
		end

		if y < top + EDGE_SCROLL_ZONE then
			speed = -EDGE_SCROLL_SPEED * math.clamp(1 - (y - top) / EDGE_SCROLL_ZONE, 0, 1)
		elseif y > bottom - EDGE_SCROLL_ZONE then
			speed = EDGE_SCROLL_SPEED * math.clamp(1 - (bottom - y) / EDGE_SCROLL_ZONE, 0, 1)
		end

		if speed ~= 0 then
			local limit = math.max(scroller.AbsoluteCanvasSize.Y - scroller.AbsoluteWindowSize.Y, 0)

			scroller.CanvasPosition = Vector2.new(0, math.clamp(scroller.CanvasPosition.Y + speed * deltaTime, 0, limit))
			retarget()
		end
	end)

	session.move = function(at)
		place(at)
		retarget()
	end

	session.finish = function()
		session.settling = true
		putDown(card.frame, card.stroke, shadow, slot, {
			background = card.restBackground,
			backgroundAlpha = getLook().glass,
			stroke = card.restStroke,
			strokeAlpha = 0,
		})

		settle(session, function(target)
			local origin = layer.AbsolutePosition

			return UDim2.fromOffset((target.X - origin.X) / scale + width / 2, (target.Y - origin.Y) / scale)
		end, function(landing)
			following:Disconnect()
			slot.Parent = landing.Parent
			slot.AnchorPoint = Vector2.zero
			slot.Position = UDim2.new()
			slot.Size = UDim2.new(1, 0, 0, 0)
			slot.Rotation = 0
			slot.LayoutOrder = landing.LayoutOrder
			shadow:Destroy()

			task.defer(function()
				renumber(slot.Parent)
				stretchSoon(page)
				saveLayoutSoon()
			end)
		end)
	end

	return session
end

---Start dragging a tab up or down its rail section.
---@param page table
---@param position Vector2
---@param start Vector2
---@return table?
local function beginTabDrag(page, position, start)
	if page.pinned then
		return nil
	end

	local scale = ui.scale
	local slot = page.tab.slot
	local container = slot.Parent
	local layer = ui.dragLayer
	local absolute = slot.AbsolutePosition
	local width = slot.AbsoluteSize.X / scale
	local session = {
		slot = slot,
		height = TAB_HEIGHT + TAB_GAP,
		gap = TAB_GAP,
		radius = 9,
		markerHeight = 7,
		markerTop = 2,
		markerInset = 6,
	}

	local before = 0

	for _, other in ipairs(listSlots(container, slot)) do
		before += other.LayoutOrder < slot.LayoutOrder and 1 or 0
	end

	renumber(container, slot)
	session.ghostIndex = before + 1
	session.ghostContainer = container
	session.container, session.insertAt = container, session.ghostIndex
	session.ghost = makeGhost(container, session.ghostIndex, session)

	local shadow = makeShadow(width, TAB_HEIGHT, 9)

	slot.Parent = layer
	slot.AnchorPoint = Vector2.new(0.5, 0)
	slot.Size = UDim2.fromOffset(width, TAB_HEIGHT + TAB_GAP)

	local grab = start - absolute
	local x = (absolute.X - layer.AbsolutePosition.X) / scale + width / 2

	---Place the tab under the pointer, inside its section.
	---@param at Vector2
	local function place(at)
		local origin = layer.AbsolutePosition
		local top = (container.AbsolutePosition.Y - origin.Y) / scale
		local bottom = top + container.AbsoluteSize.Y / scale - TAB_HEIGHT
		local y = math.clamp((at.Y - grab.Y - origin.Y) / scale, top - 8, math.max(bottom, top) + 8)

		slot.Position = UDim2.fromOffset(x, y)
		shadow.Position = UDim2.fromOffset(x, y + 10)
	end

	place(position)
	page.tab.button.BackgroundTransparency = 0
	page.tab.stroke.Transparency = 0
	lift(page.tab.button, page.tab.stroke, shadow, -2, slot)

	session.move = function(at)
		place(at)
		moveMarker(session, container, insertIndex(container, slot, at.Y))
	end

	session.finish = function()
		local selected = page == currentPage

		putDown(page.tab.button, page.tab.stroke, shadow, slot, {
			background = selected and THEME.accentNav or THEME.inset,
			backgroundAlpha = selected and 0 or 1,
			stroke = THEME.accentEdge,
			strokeAlpha = selected and 0 or 1,
		})

		settle(session, function(target)
			local origin = layer.AbsolutePosition

			return UDim2.fromOffset(x, (target.Y - origin.Y) / scale)
		end, function(landing)
			slot.Parent = container
			slot.AnchorPoint = Vector2.zero
			slot.Position = UDim2.new()
			slot.Size = UDim2.new(1, 0, 0, TAB_HEIGHT + TAB_GAP)
			slot.Rotation = 0
			slot.LayoutOrder = landing.LayoutOrder
			shadow:Destroy()

			task.defer(function()
				renumber(container)
				paintTab(page)
				saveLayoutSoon()
			end)
		end)
	end

	return session
end

---Set a toggle and redraw everything bound to it.
---@param key string
---@param enabled boolean
local function setToggle(key, enabled)
	if Library.toggles[key] == enabled then
		return
	end

	Library.toggles[key] = enabled

	for _, paint in ipairs(keyPaints[key] or {}) do
		paint()
	end

	for _, watcher in ipairs(toggleWatchers[key] or {}) do
		safeCall(key, watcher, enabled)
	end

	updateBadges()
end

---Register a function to run when a toggle changes.
---@param key string
---@param callback function
local function watchToggle(key, callback)
	toggleWatchers[key] = toggleWatchers[key] or {}
	table.insert(toggleWatchers[key], callback)
end

---Redraw every control from its value, and tell watchers about toggles that changed.
local function repaintAll()
	for key, keyList in pairs(keyPaints) do
		local changed = false

		for _, paint in ipairs(keyList) do
			changed = paint() or changed
		end

		if changed then
			for _, watcher in ipairs(toggleWatchers[key] or {}) do
				safeCall(key, watcher, Library.toggles[key] == true)
			end
		end
	end

	for _, paint in ipairs(paints) do
		paint()
	end

	updateBadges()
end

---Build a switch: a 40 by 22 track with a sliding knob.
---@param parent Instance
---@param properties table?
---@return Frame, function
local function makeSwitch(parent, properties)
	local track = create("Frame", {
		BackgroundColor3 = THEME.track,
		Size = UDim2.fromOffset(40, 22),
		Parent = parent,
	})

	pill(track)

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = THEME.muted,
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		Parent = track,
	})

	pill(knob)

	local knobScale = create("UIScale", { Parent = knob })

	for property, value in pairs(properties or {}) do
		track[property] = value
	end

	---Show on or off.
	---@param enabled boolean
	---@param animate boolean
	local function show(enabled, animate)
		local duration = animate and 0.22 or 0

		fadeColor(track, "BackgroundColor3", enabled and THEME.accent or THEME.track, duration)
		fadeColor(knob, "BackgroundColor3", enabled and THEME.ink or THEME.muted, duration)
		tween(knob, { Position = UDim2.new(0, enabled and 21 or 3, 0.5, 0) }, animate and 0.34 or 0, Enum.EasingStyle.Back)

		if animate then
			-- The knob squashes as it travels.
			knobScale.Scale = 0.8
			tween(knobScale, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
		end
	end

	return track, show
end

---Get the next layout position in a card's body.
---@param card table
---@return number
local function nextOrder(card)
	card.order += 1

	return card.order
end

---Create a block in a card's body. With showWhen, it folds away while that toggle is off.
---@param card table
---@param options table? showWhen, gap, top
---@return Frame
local function addBlock(card, options)
	options = options or {}

	local outer = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(card),
		Size = UDim2.new(1, 0, 0, 0),
		Parent = card.body,
	})

	local inner = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = outer,
	})

	if options.top then
		pad(inner, options.top, 0, 0, 0)
	end

	list(inner, options.gap or 8)
	card.lastRow = nil

	local key = options.showWhen

	if key then
		local token = 0

		outer.ClipsDescendants = true

		---Unfold or fold the block.
		---@param open boolean
		local function setOpen(open)
			token += 1

			local current = token

			if open then
				outer.AutomaticSize = Enum.AutomaticSize.None
				outer.Size = UDim2.new(1, 0, 0, 0)
				outer.Visible = true

				task.spawn(function()
					-- Measure after a frame, once the hidden content has a size.
					task.wait()

					if token ~= current then
						return
					end

					tween(outer, { Size = UDim2.new(1, 0, 0, inner.AbsoluteSize.Y / ui.scale) }, 0.34, Enum.EasingStyle.Back)
					task.wait(0.36)

					if token == current then
						outer.AutomaticSize = Enum.AutomaticSize.Y
						outer.Size = UDim2.new(1, 0, 0, 0)
					end
				end)
			else
				outer.AutomaticSize = Enum.AutomaticSize.None
				outer.Size = UDim2.new(1, 0, 0, inner.AbsoluteSize.Y / ui.scale)
				tween(outer, { Size = UDim2.new(1, 0, 0, 0) }, 0.22)

				task.delay(0.22, function()
					if token == current then
						outer.Visible = false
					end
				end)
			end
		end

		watchToggle(key, setOpen)

		if not Library.toggles[key] then
			outer.AutomaticSize = Enum.AutomaticSize.None
			outer.Visible = false
		end
	end

	return inner
end

---Build a segmented control: the design's tab strip.
---@param parent Instance
---@param count number
---@param isSelected function
---@param onSelect function
---@param labelFor function returns the rich text for a segment
---@return table
local function makeSegmented(parent, count, isSelected, onSelect, labelFor)
	local frame = create("Frame", {
		BackgroundColor3 = THEME.deep,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = parent,
	})

	style(frame, 10, THEME.divider)
	pad(frame, 3)

	local highlight = create("Frame", {
		BackgroundColor3 = THEME.chip,
		Size = UDim2.fromScale(1 / count, 1),
		Parent = frame,
	})

	style(highlight, 8)

	local segmented = { frame = frame, buttons = {} }

	for index = 1, count do
		local button = create("TextButton", {
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			FontFace = FONTS.body,
			Position = UDim2.fromScale((index - 1) / count, 0),
			RichText = true,
			Size = UDim2.fromScale(1 / count, 1),
			Text = "",
			TextColor3 = THEME.muted,
			TextSize = textSize("body", 13),
			ZIndex = 2,
			Parent = frame,
		})

		segmented.buttons[index] = button
		button.MouseButton1Click:Connect(function()
			onSelect(index)
			segmented.paint()
		end)
	end

	local shown = nil

	---Slide the highlight to the selected segment and refresh the labels.
	function segmented.paint()
		for index, button in ipairs(segmented.buttons) do
			local selected = isSelected(index)

			button.FontFace = selected and FONTS.medium or FONTS.body
			setColor(button, "TextColor3", selected and THEME.text or THEME.muted)
			button.Text = labelFor(index, selected)

			if selected and shown ~= index then
				tween(highlight, { Position = UDim2.fromScale((index - 1) / count, 0) }, shown and 0.3 or 0)
				shown = index
			end
		end
	end

	segmented.paint()

	return segmented
end

---Add a switch row with a title and description. Read it from Library.toggles[key].
---@param key string
---@param title string
---@param description string?
---@param default boolean?
---@param callback function? called with the new state
---@return TextButton
function Card:AddToggle(key, title, description, default, callback)
	if Library.toggles[key] == nil then
		Library.toggles[key] = default == true
	end

	toggleKeys[key] = self.page
	table.insert(self.page.toggleKeys, key)
	table.insert(self.toggleKeys, key)

	local tall = description ~= nil and description ~= ""
	local height = tall and 52 or 44
	local row = create("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Size = UDim2.new(1, 0, 0, height),
		Text = "",
		Parent = self.body,
	})

	-- A divider sits under every row that has another row after it.
	if self.lastRow then
		create("Frame", {
			BackgroundColor3 = THEME.divider,
			Position = UDim2.new(0, 0, 1, 1),
			Size = UDim2.new(1, 0, 0, 1),
			Parent = self.lastRow,
		})
	end

	self.lastRow = row

	local titleSize = textSize("medium", 15)
	local descriptionSize = textSize("body", 12)
	local top = math.floor((height - titleSize - (tall and descriptionSize or 0)) / 2) + 1

	text(row, title, 15, "medium", THEME.text, {
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, -56, 0, titleSize),
	})

	if tall then
		text(row, description, 12, "body", THEME.muted, {
			Position = UDim2.fromOffset(0, top + titleSize - 3),
			Size = UDim2.new(1, -56, 0, descriptionSize),
		})
	end

	local _, show = makeSwitch(row, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
	})

	local shown = nil

	---Show the current state. Returns true when it changed.
	---@return boolean
	local function paint()
		local enabled = Library.toggles[key] == true

		if enabled == shown then
			return false
		end

		show(enabled, shown ~= nil)
		shown = enabled

		return true
	end

	if callback then
		watchToggle(key, callback)
	end

	addPress(row, 0.99)
	row.MouseButton1Click:Connect(function()
		setToggle(key, not Library.toggles[key])
	end)

	keyPaints[key] = keyPaints[key] or {}
	table.insert(keyPaints[key], paint)
	paint()
	searchRows[#searchRows + 1] = {
		page = self.page,
		text = string.lower(title .. " " .. (description or "")),
		frame = row,
	}

	return row
end

---Add a compact switch row, like the design's quick switches. It shares its value with any other row for the key.
---@param key string
---@param title string
---@return TextButton
function Card:AddSwitch(key, title)
	if Library.toggles[key] == nil then
		Library.toggles[key] = false
	end

	local row = create("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Size = UDim2.new(1, 0, 0, 32),
		Text = "",
		Parent = self.body,
	})

	local label = text(row, title, 14, "body", THEME.text, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, -56, 0, textSize("body", 14)),
	})

	local _, show = makeSwitch(row, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
	})

	local shown = nil

	---Show the current state. Returns true when it changed.
	---@return boolean
	local function paint()
		local enabled = Library.toggles[key] == true

		if enabled == shown then
			return false
		end

		show(enabled, shown ~= nil)
		fadeColor(label, "TextColor3", enabled and THEME.text or THEME.soft, shown ~= nil and 0.2 or 0)
		shown = enabled

		return true
	end

	addPress(row, 0.99)
	row.MouseButton1Click:Connect(function()
		setToggle(key, not Library.toggles[key])
	end)

	keyPaints[key] = keyPaints[key] or {}
	table.insert(keyPaints[key], paint)
	paint()

	return row
end

---Add a whole-number slider in an inset box. Read it from Library.settings[key].
---@param key string
---@param title string
---@param range number[]
---@param suffix string?
---@param default number?
---@param callback function?
---@param options table? showWhen = a toggle key, ticks = labels spread under the track
---@return Frame
function Card:AddSlider(key, title, range, suffix, default, callback, options)
	options = options or {}

	if type(Library.settings[key]) ~= "number" then
		Library.settings[key] = default or range[1]
	end

	rules[key] = { kind = "slider", range = range }

	local inner = addBlock(self, { showWhen = options.showWhen, top = 2 })
	local ticks = options.ticks
	local labelSize = textSize("body", 13)
	local tickSize = textSize("mono", 11)
	local trackTop = 12 + labelSize + 6
	local height = trackTop + 18 + (ticks and 6 + tickSize or 0) + 12
	local box = create("Frame", {
		BackgroundColor3 = THEME.inset,
		Size = UDim2.new(1, 0, 0, height),
		Parent = inner,
	})

	style(box, 10, THEME.divider)
	text(box, title, 13, "body", THEME.soft, {
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.new(1, -150, 0, labelSize),
	})

	local value = nil

	if options.input then
		-- A typeable value box, for numbers too fine to hit by dragging.
		local valueSize = textSize("monoBold", 14)

		value = create("TextBox", {
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = THEME.deep,
			ClearTextOnFocus = false,
			FontFace = FONTS.monoBold,
			Position = UDim2.new(1, -10, 0, 7),
			Size = UDim2.new(0, 110, 0, labelSize + 10),
			Text = "",
			TextColor3 = THEME.text,
			TextSize = valueSize,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = box,
		})

		baseTextSizes[value] = math.floor(14 * BASE_FACTORS.monoBold + 0.5)
		style(value, 7, THEME.buttonEdge)
		pad(value, 0, 8)
	else
		value = text(box, "", 14, "monoBold", THEME.text, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 12),
			Size = UDim2.new(0, 140, 0, labelSize),
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end

	local area = create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, trackTop),
		Size = UDim2.new(1, -28, 0, 18),
		Parent = box,
	})

	local track = create("Frame", {
		BackgroundColor3 = THEME.track,
		Position = UDim2.fromOffset(0, 7),
		Size = UDim2.new(1, 0, 0, 4),
		Parent = area,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 2), Parent = track })

	local fill = create("Frame", {
		BackgroundColor3 = THEME.accent,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 2), Parent = fill })

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = THEME.text,
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(12, 12),
		Parent = track,
	})

	pill(knob)
	create("UIStroke", { Color = THEME.accent, Thickness = 3, Parent = knob })

	if ticks then
		local count = #ticks

		for index, tick in ipairs(ticks) do
			local alpha = (index - 1) / math.max(count - 1, 1)

			text(box, tick, 11, "mono", THEME.muted, {
				AnchorPoint = Vector2.new(alpha, 0),
				Position = UDim2.new(alpha, 14 - alpha * 28, 0, trackTop + 18 + 6),
				Size = UDim2.new(0, 40, 0, tickSize),
				TextXAlignment = index == 1 and Enum.TextXAlignment.Left
					or index == count and Enum.TextXAlignment.Right
					or Enum.TextXAlignment.Center,
			})
		end
	end

	local shown = nil

	---Show the current value.
	local function paint()
		local current = Library.settings[key]

		if current == shown then
			return
		end

		local alpha = math.clamp((current - range[1]) / math.max(range[2] - range[1], 1), 0, 1)

		shown = current

		if not (value:IsA("TextBox") and value:IsFocused()) then
			value.Text = suffix and string.format("%d %s", current, suffix) or tostring(current)
		end

		tween(fill, { Size = UDim2.fromScale(alpha, 1) }, 0.12)
		tween(knob, { Position = UDim2.fromScale(alpha, 0.5) }, 0.12)
	end

	---Set the value from a pointer position.
	---@param x number
	local function setFromPointer(x)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local new = math.floor(range[1] + (range[2] - range[1]) * alpha + 0.5)

		if new ~= Library.settings[key] then
			Library.settings[key] = new
			paint()
			safeCall(key, callback, new)
		end
	end

	if value:IsA("TextBox") then
		value.Focused:Connect(function()
			value.Text = tostring(Library.settings[key])
		end)

		value.FocusLost:Connect(function()
			local typed = tonumber(string.match(value.Text, "%-?%d+"))

			shown = nil

			if typed then
				local new = math.clamp(math.floor(typed), range[1], range[2])

				if new ~= Library.settings[key] then
					Library.settings[key] = new
					safeCall(key, callback, new)
				end
			end

			paint()
		end)
	end

	local hit = create("TextButton", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, -6, 0, -6),
		Size = UDim2.new(1, 12, 1, 12),
		Text = "",
		Parent = area,
	})

	hit.InputBegan:Connect(function(input)
		if not isPress(input) or pointer.drag then
			return
		end

		tween(knob, { Size = UDim2.fromOffset(16, 16) }, 0.22, Enum.EasingStyle.Back)
		setFromPointer(input.Position.X)

		pointer.drag = {
			move = function(position)
				setFromPointer(position.X)
			end,
			finish = function()
				tween(knob, { Size = UDim2.fromOffset(12, 12) }, 0.22, Enum.EasingStyle.Back)
			end,
		}
	end)

	paint()
	paints[#paints + 1] = paint
	searchRows[#searchRows + 1] = { page = self.page, text = string.lower(title), frame = box }

	return box
end

---Add option chips, optionally split into tabs. Read each tab from Library.settings[tab.key].
---@param tabs table[] each { name, key, choices, defaults, colors, single, callback }
---@param options table? actions = Select all and Clear buttons, columns, showWhen
function Card:AddChips(tabs, options)
	options = options or {}

	for _, tab in ipairs(tabs) do
		if tab.single then
			if not table.find(tab.choices, Library.settings[tab.key]) then
				Library.settings[tab.key] = tab.defaults or tab.choices[1]
			end

			rules[tab.key] = { kind = "single", options = tab.choices }
		else
			if type(Library.settings[tab.key]) ~= "table" then
				Library.settings[tab.key] = tab.defaults or {}
			end

			rules[tab.key] = { kind = "multi", options = tab.choices }
		end
	end

	local inner = addBlock(self, { gap = options.gap or 12, showWhen = options.showWhen })
	local active = math.clamp(options.startTab or 1, 1, #tabs)
	local segmented = nil
	local tabPaints = {}
	local paintSummary = nil

	-- With a label, the chips fold away behind a dropdown button that shows a summary.
	if options.label then
		local header = create("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = THEME.inset,
			LayoutOrder = 0,
			Size = UDim2.new(1, 0, 0, 44),
			Text = "",
			Parent = inner,
		})

		local headerStroke = style(header, 9, THEME.edge)

		text(header, options.label, 14, "body", THEME.text, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.new(0.55, -14, 0, textSize("body", 14)),
		})

		local summary = text(header, "", 13, "body", THEME.muted, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -40, 0.5, 0),
			Size = UDim2.new(0.45, -40, 0, textSize("body", 13)),
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		local chevron = icon(header, "chevron-down", 16, THEME.muted, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
		})

		local body = create("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 0),
			Visible = options.open == true,
			Parent = inner,
		})

		list(body, options.gap or 12)
		addPress(header, 0.99)

		---Show or hide the chips.
		---@param open boolean
		local function setOpen(open)
			body.Visible = open
			tween(chevron, { Rotation = open and 180 or 0 }, 0.18)
			fadeColor(headerStroke, "Color", open and THEME.edgeStrong or THEME.edge, 0.18)
		end

		header.MouseButton1Click:Connect(function()
			setOpen(not body.Visible)
		end)

		paintSummary = function()
			local value

			if options.summary then
				value = options.summary()
			else
				local picked = 0

				for _, tab in ipairs(tabs) do
					if tab.single then
						value = tostring(Library.settings[tab.key])
					else
						for _, option in ipairs(tab.choices) do
							picked += Library.settings[tab.key][option] and 1 or 0
						end
					end
				end

				value = value or (picked == 0 and "None picked" or string.format("%d picked", picked))
			end

			setText(summary, value or "")
		end

		inner = body
	end

	---Count picked options in a tab.
	---@param tab table
	---@return number
	local function countPicked(tab)
		if tab.single then
			return 1
		end

		local picked = 0

		for _, option in ipairs(tab.choices) do
			picked += Library.settings[tab.key][option] and 1 or 0
		end

		return picked
	end

	if #tabs > 1 then
		segmented = makeSegmented(inner, #tabs, function(index)
			return index == active
		end, function(index)
			active = index

			for other, tab in ipairs(tabs) do
				tab.grid.Visible = other == index
			end
		end, function(index, selected)
			local tab = tabs[index]

			return string.format(
				'%s <font family="rbxasset://fonts/families/RobotoMono.json"%s>%d</font>',
				tab.name,
				selected and string.format(' color="%s"', hexOf(THEME.accent)) or "",
				countPicked(tab)
			)
		end)

		segmented.frame.LayoutOrder = 1
	end

	local columns = options.columns or 2

	---Create the chips of one tab, in its grid.
	---@param index number
	---@param tab table
	local function buildChips(index, tab)
		local grid = tab.grid

		for order, option in ipairs(tab.choices) do
			local chip = create("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = THEME.inset,
				BackgroundTransparency = 1,
				LayoutOrder = order,
				Text = "",
				Parent = grid,
			})

			local stroke = style(chip, 9, THEME.edge)
			local color = tab.colors and tab.colors[option]
			local dot = create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = color or THEME.muted,
				Position = UDim2.new(0, 12, 0.5, 0),
				Size = UDim2.fromOffset(10, 10),
				Parent = chip,
			})

			pill(dot)

			local name = text(chip, option, 13, "body", THEME.muted, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 31, 0.5, 0),
				Size = UDim2.new(1, -60, 0, textSize("body", 13)),
			})

			-- A preview font shows the option in itself and keeps it through font changes.
			if tab.fonts and tab.fonts[option] then
				local preview = tab.fonts[option]

				name.FontFace = preview
				name:SetAttribute(FIXED_FONT_ATTRIBUTE, true)

				-- Measuring yields, so each preview is sized to the design font's width in the background.
				task.spawn(function()
					local designFamily = fontFamily("Titillium") or preview.Family
					local ratio = math.clamp(
						fontWidth(designFamily) / fontWidth(preview.Family),
						FONT_WIDTH_CLAMP[1],
						FONT_WIDTH_CLAMP[2]
					)

					baseTextSizes[name] = math.floor(13 * BASE_FACTORS.body * ratio + 0.5)
					name.TextSize = math.max(1, math.floor(baseTextSizes[name] * appliedTextScale + 0.5))
				end)
			end

			local check = icon(chip, "check", 14, THEME.accent, {
				AnchorPoint = Vector2.new(1, 0.5),
				ImageTransparency = 1,
				Position = UDim2.new(1, -12, 0.5, 0),
			})

			local checkScale = create("UIScale", { Scale = 0.6, Parent = check })
			local shown = nil

			addPress(chip, 0.97)

			---Show whether the option is picked.
			local function paint()
				local selected

				if tab.single then
					selected = Library.settings[tab.key] == option
				else
					selected = Library.settings[tab.key][option] == true
				end

				if selected == shown then
					return
				end

				local animate = shown ~= nil

				shown = selected
				tween(chip, { BackgroundTransparency = selected and 0 or 1 }, animate and 0.18 or 0)
				fadeColor(stroke, "Color", selected and THEME.edgeStrong or THEME.edge, animate and 0.18 or 0)
				fadeColor(name, "TextColor3", selected and THEME.text or THEME.muted, animate and 0.18 or 0)
				tween(check, { ImageTransparency = selected and 0 or 1 }, animate and 0.16 or 0)
				tween(checkScale, { Scale = selected and 1 or 0.6 }, animate and 0.3 or 0, Enum.EasingStyle.Back)
			end

			table.insert(tabPaints[index], paint)

			chip.MouseButton1Click:Connect(function()
				if tab.single then
					Library.settings[tab.key] = option
				else
					local selection = Library.settings[tab.key]

					selection[option] = not selection[option] or nil
				end

				for _, repaint in ipairs(tabPaints[index]) do
					repaint()
				end

				if segmented then
					segmented.paint()
				end

				if paintSummary then
					paintSummary()
				end

				safeCall(tab.key, tab.callback, Library.settings[tab.key])
			end)
		end
	end

	for index, tab in ipairs(tabs) do
		local grid = create("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = index + 1,
			Size = UDim2.new(1, 0, 0, 0),
			Visible = index == active,
			Parent = inner,
		})

		create("UIGridLayout", {
			CellPadding = UDim2.fromOffset(8, 8),
			CellSize = UDim2.new(1 / columns, -8 * (columns - 1) / columns, 0, 40),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = grid,
		})

		tab.grid = grid
		tabPaints[index] = {}
		buildChips(index, tab)
	end

	if options.actions then
		local actions = create("Frame", {
			BackgroundTransparency = 1,
			LayoutOrder = #tabs + 2,
			Size = UDim2.new(1, 0, 0, 34),
			Parent = inner,
		})

		list(actions, 8, true).HorizontalFlex = Enum.UIFlexAlignment.Fill

		---Pick or clear every option in the open tab.
		---@param picked boolean
		local function setAll(picked)
			local tab = tabs[active]

			if tab.single then
				return
			end

			local selection = {}

			for _, option in ipairs(tab.choices) do
				selection[option] = picked or nil
			end

			Library.settings[tab.key] = selection

			for _, repaint in ipairs(tabPaints[active]) do
				repaint()
			end

			if segmented then
				segmented.paint()
			end

			if paintSummary then
				paintSummary()
			end

			safeCall(tab.key, tab.callback, selection)
		end

		makeButton(actions, "Select all", "ghost", function()
			setAll(true)
		end).LayoutOrder = 1
		makeButton(actions, "Clear", "ghost", function()
			setAll(false)
		end).LayoutOrder = 2
	end

	paints[#paints + 1] = function()
		for _, group in ipairs(tabPaints) do
			for _, paint in ipairs(group) do
				paint()
			end
		end

		if segmented then
			segmented.paint()
		end

		if paintSummary then
			paintSummary()
		end
	end

	local repaintAll = paints[#paints]

	repaintAll()

	local handle = {}

	---Swap the options of one tab (the first by default), keeping the picks that are still offered.
	---@param choices string[]
	---@param tabIndex number?
	function handle:SetChoices(choices, tabIndex)
		local index = tabIndex or 1
		local tab = tabs[index]

		if not tab then
			return
		end

		for _, child in ipairs(tab.grid:GetChildren()) do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end

		tab.choices = table.clone(choices)
		rules[tab.key].options = tab.choices

		if tab.single then
			if not table.find(tab.choices, Library.settings[tab.key]) then
				Library.settings[tab.key] = tab.choices[1]
			end
		elseif type(Library.settings[tab.key]) == "table" then
			for option in pairs(Library.settings[tab.key]) do
				if not table.find(tab.choices, option) then
					Library.settings[tab.key][option] = nil
				end
			end
		end

		tabPaints[index] = {}
		buildChips(index, tab)
		repaintAll()
	end

	return handle
end

---Add a list of options as chips. Kept for scripts written for the dropdown API.
---@param key string
---@param title string
---@param choices string[]
---@param defaults any a table of picked options, or one option when single
---@param callback function?
---@param options table? single, colors, showWhen, actions
function Card:AddDropdown(key, title, choices, defaults, callback, options)
	options = options or {}
	self:AddChips({
		{
			name = title,
			key = key,
			choices = choices,
			defaults = defaults,
			colors = options.colors,
			single = options.single,
			callback = callback,
		},
	}, { showWhen = options.showWhen, actions = not options.single and options.actions })
end

---Add a segmented pick-one control. Read it from Library.settings[key].
---@param key string
---@param title string?
---@param choices string[]
---@param default string?
---@param callback function?
---@return table
function Card:AddSegmented(key, title, choices, default, callback)
	if not table.find(choices, Library.settings[key]) then
		Library.settings[key] = default or choices[1]
	end

	rules[key] = { kind = "single", options = choices }

	local inner = addBlock(self)

	if title then
		text(inner, title, 13, "body", THEME.soft)
	end

	local segmented = makeSegmented(inner, #choices, function(index)
		return Library.settings[key] == choices[index]
	end, function(index)
		Library.settings[key] = choices[index]
		safeCall(key, callback, choices[index])
	end, function(index)
		return choices[index]
	end)

	segmented.frame.LayoutOrder = 2
	paints[#paints + 1] = segmented.paint

	return segmented
end

---Add a full-width button. Kind can be "ghost", "text", "primary", "danger", "dangerSolid" or "dangerSoft".
---@param label string
---@param callback function
---@param kind string?
---@return TextButton
function Card:AddButton(label, callback, kind)
	return makeButton(addBlock(self), label, kind, callback)
end

---Add a row of buttons that share the width.
---@return table
function Card:AddButtonRow()
	local frame = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34),
		Parent = addBlock(self),
	})

	list(frame, 8, true).HorizontalFlex = Enum.UIFlexAlignment.Fill

	return setmetatable({ frame = frame, count = 0 }, ButtonRow)
end

---Add a button to the row.
---@param label string
---@param callback function
---@param kind string?
---@return TextButton
function ButtonRow:AddButton(label, callback, kind)
	self.count += 1

	local button = makeButton(self.frame, label, kind, callback)

	button.LayoutOrder = self.count

	return button
end

---Add a text input.
---@param placeholder string
---@return TextBox
function Card:AddInput(placeholder)
	local input = create("TextBox", {
		BackgroundColor3 = THEME.deep,
		ClearTextOnFocus = false,
		FontFace = FONTS.body,
		PlaceholderColor3 = THEME.muted,
		PlaceholderText = placeholder,
		Size = UDim2.new(1, 0, 0, 36),
		Text = "",
		TextColor3 = THEME.text,
		TextSize = textSize("body", 13),
		TextXAlignment = Enum.TextXAlignment.Left,
		-- Long values (webhook URLs) stay inside the box: cut with "..." until it is clicked.
		ClipsDescendants = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = addBlock(self),
	})

	local stroke = style(input, 9, THEME.buttonEdge)

	pad(input, 0, 12)

	input.Focused:Connect(function()
		input.TextTruncate = Enum.TextTruncate.None
		fadeColor(stroke, "Color", THEME.accentEdge)
	end)

	input.FocusLost:Connect(function()
		input.TextTruncate = Enum.TextTruncate.AtEnd
		fadeColor(stroke, "Color", THEME.buttonEdge)
	end)

	return input
end

---Add wrapped text. Update it with Library.setText.
---@param value string
---@return TextLabel
function Card:AddLabel(value)
	return text(addBlock(self), value, 13, "body", THEME.soft, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		TextTruncate = Enum.TextTruncate.None,
		TextWrapped = true,
	})
end

---Add a line of text. Options: size, color (a token), kind, align, rich, top.
---@param value string
---@param options table?
---@return TextLabel
function Card:AddText(value, options)
	options = options or {}

	return text(
		addBlock(self, { top = options.top }),
		value,
		options.size or 13,
		options.kind or "body",
		options.color or THEME.soft,
		{
			RichText = options.rich == true,
			TextXAlignment = options.align == "center" and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
		}
	)
end

---Add a tinted note with an icon, such as a warning about what is never sold.
---@param value string
---@param iconName string?
---@return TextLabel
function Card:AddNote(value, iconName)
	local note = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = THEME.accentBg,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = addBlock(self),
	})

	style(note, 9, THEME.accentEdge)
	pad(note, 8, 10)
	list(note, 8, true)
	icon(note, iconName or "lock", 14, THEME.accent, { LayoutOrder = 1 })

	return text(note, value, 12, "body", THEME.accentText, {
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Size = UDim2.new(1, -22, 0, 0),
		TextTruncate = Enum.TextTruncate.None,
		TextWrapped = true,
	})
end

---Add a large display title, like a zone name.
---@param value string
---@param size number? design size, 24 by default
---@param color string? a theme token
---@return TextLabel
function Card:AddValue(value, size, color)
	return text(addBlock(self, { gap = 0 }), value, size or 24, "display", color or THEME.text)
end

---Add a name and value row. Returns the value label.
---@param name string
---@param color string? value color token
---@param mono boolean? false for plain text values
---@return TextLabel
function Card:AddStat(name, color, mono)
	local row = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, textSize("body", 13)),
		Parent = addBlock(self, { gap = 0 }),
	})

	text(row, name, 13, "body", THEME.soft, { Size = UDim2.new(0.5, 0, 1, 0) })

	return text(row, "—", 13, mono == false and "body" or "mono", color or THEME.text, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		RichText = true,
		Size = UDim2.new(0.5, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
end

---Add a progress row: a name and value with a bar under it. Returns the value label and the bar fill.
---@param name string
---@return TextLabel, Frame
function Card:AddProgress(name)
	local inner = addBlock(self, { gap = 6 })
	local row = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, textSize("body", 13)),
		Parent = inner,
	})

	text(row, name, 13, "body", THEME.soft, { Size = UDim2.new(0.5, 0, 1, 0) })

	local value = text(row, "—", 13, "mono", THEME.text, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local track = create("Frame", {
		BackgroundColor3 = THEME.edge,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 6),
		Parent = inner,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = track })

	local fill = create("Frame", {
		BackgroundColor3 = THEME.accent,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = fill })

	return value, fill
end

---Add a thin progress bar. Returns the fill for Library.setBar.
---@return Frame
function Card:AddBar()
	local track = create("Frame", {
		BackgroundColor3 = THEME.edge,
		Size = UDim2.new(1, 0, 0, 6),
		Parent = addBlock(self),
	})

	create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = track })

	local fill = create("Frame", {
		BackgroundColor3 = THEME.accent,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = fill })

	return fill
end

---Add the headline block: a title, a big number, a rate line, a bar chart, and stats down the right side.
---Use it on a card made with header = false. Returns value, rate (rich text), stats and SetBars.
---@param stats string[] names for the right-side stats
---@param barCount number?
---@return table
function Card:AddHero(stats, barCount)
	barCount = barCount or 12

	local height = (self.minHeight or 188) - self.paddingValues[1] * 2 - 2
	local hero = create("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Size = UDim2.new(1, 0, 0, height),
		Parent = self.body,
	})

	local left = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -168, 1, 0),
		Parent = hero,
	})

	local titleSize = textSize("medium", 10)
	local title = text(left, caps(self.title), 10, "medium", THEME.muted, { Size = UDim2.new(1, 0, 0, titleSize) })
	local valueTop = titleSize + 4
	local value = text(left, "—", 34, "monoBold", THEME.text, {
		Position = UDim2.fromOffset(0, valueTop),
		Size = UDim2.new(1, 0, 0, 38),
	})

	local rateSize = textSize("body", 13)
	local rateTop = valueTop + 38
	local rate = text(left, "", 13, "body", THEME.accentText, {
		Position = UDim2.fromOffset(0, rateTop),
		RichText = true,
		Size = UDim2.new(1, 0, 0, rateSize),
	})

	local chartTop = rateTop + rateSize + 10
	local chart = create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, chartTop),
		Size = UDim2.new(1, 0, 1, -chartTop),
		Parent = left,
	})

	local layout = list(chart, 5, true)

	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.HorizontalFlex = Enum.UIFlexAlignment.Fill

	local bars = {}

	for index = 1, barCount do
		local bar = create("Frame", {
			BackgroundColor3 = index == barCount and THEME.accent
				or index == barCount - 1 and THEME.accentMid
				or THEME.accentDim,
			LayoutOrder = index,
			Size = UDim2.new(0, 4, 0.1, 0),
			Parent = chart,
		})

		create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = bar })
		bars[index] = bar
	end

	local right = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 150, 1, 0),
		Parent = hero,
	})

	create("Frame", {
		BackgroundColor3 = THEME.edge,
		Size = UDim2.new(0, 1, 1, 0),
		Parent = right,
	})

	local statLabels = {}
	local labelSize, valueSize = textSize("body", 12), textSize("mono", 16)
	local blockHeight = labelSize + valueSize - 2

	for index, name in ipairs(stats) do
		local alpha = (index - 1) / math.max(#stats - 1, 1)
		local block = create("Frame", {
			AnchorPoint = Vector2.new(0, alpha),
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 17, alpha, 0),
			Size = UDim2.new(1, -17, 0, blockHeight),
			Parent = right,
		})

		text(block, name, 12, "body", THEME.muted, { Size = UDim2.new(1, 0, 0, labelSize) })
		statLabels[index] = text(block, "—", 16, "mono", THEME.text, {
			Position = UDim2.fromOffset(0, labelSize - 2),
			Size = UDim2.new(1, 0, 0, valueSize),
		})
	end

	self:AddHandle(title)

	local shownBars = {}
	local heroObject = { value = value, rate = rate, stats = statLabels }

	---Show the latest amounts as bars, scaled to the largest.
	---@param values number[]
	function heroObject:SetBars(values)
		local highest = 0

		for _, amount in ipairs(values) do
			highest = math.max(highest, amount)
		end

		for index, bar in ipairs(bars) do
			local amount = values[#values - barCount + index] or 0
			local alpha = highest > 0 and math.max(amount / highest, 0.06) or 0.06

			if math.abs(alpha - (shownBars[index] or -1)) > 0.005 then
				shownBars[index] = alpha
				tween(bar, { Size = UDim2.new(0, 4, alpha, 0) }, 0.5)
			end
		end
	end

	return heroObject
end

---Add a grid of tiles, like the crew pads. Each tile has :Set({ id, badge, badgeColor, badgeInk, name, sub, strong }).
---@param count number
---@param columns number?
---@return table[]
function Card:AddTiles(count, columns)
	columns = columns or 4

	local grid = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = addBlock(self),
	})

	local idSize, nameSize, subSize = textSize("bold", 11), textSize("medium", 14), textSize("body", 12)
	local tileHeight = 8 + idSize + nameSize + subSize + 2

	create("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8),
		CellSize = UDim2.new(1 / columns, -8 * (columns - 1) / columns, 0, tileHeight),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})

	local tiles = {}

	for index = 1, count do
		local frame = create("Frame", {
			BackgroundColor3 = THEME.inset,
			LayoutOrder = index,
			Parent = grid,
		})

		local stroke = style(frame, 9, THEME.edge)
		local id = text(frame, "", 11, "mono", THEME.muted, {
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(0, 40, 0, idSize),
		})

		local badge = create("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -10, 0, 8),
			Size = UDim2.fromOffset(0, idSize - 2),
			Parent = frame,
		})

		create("UICorner", { CornerRadius = UDim.new(0, 5), Parent = badge })

		local badgeStroke = create("UIStroke", { Color = THEME.buttonEdge, Parent = badge })

		badgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local badgeText = text(badge, "", 11, "bold", THEME.muted, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			TextTruncate = Enum.TextTruncate.None,
		})

		pad(badge, 0, 6)

		local name = text(frame, "", 14, "medium", THEME.text, {
			Position = UDim2.fromOffset(10, 6 + idSize),
			Size = UDim2.new(1, -20, 0, nameSize),
		})

		local sub = text(frame, "", 12, "body", THEME.muted, {
			Position = UDim2.fromOffset(10, 4 + idSize + nameSize),
			Size = UDim2.new(1, -20, 0, subSize),
		})

		local tile = { frame = frame }

		---Fill the tile. badgeColor fills the badge; without it the badge is an outline.
		---@param data table
		function tile:Set(data)
			setText(id, data.id or "")
			setText(name, data.name or "")
			setText(sub, data.sub or "")
			setText(badgeText, data.badge or "")
			badge.Visible = data.badge ~= nil and data.badge ~= ""
			setColor(stroke, "Color", data.strong and THEME.edgeStrong or THEME.edge)

			if data.badgeColor then
				badge.BackgroundTransparency = 0
				setRawColor(badge, "BackgroundColor3", data.badgeColor)
				badgeStroke.Transparency = 1
				badgeText.FontFace = FONTS.bold
				setRawColor(badgeText, "TextColor3", data.badgeInk or Color3.fromHex("1A1D22"))
			else
				badge.BackgroundTransparency = 1
				badgeStroke.Transparency = 0
				badgeText.FontFace = FONTS.body
				setColor(badgeText, "TextColor3", THEME.muted)
			end
		end

		tiles[index] = tile
	end

	return tiles
end

---Add a feed of timed lines, newest first. Set it with feed:Set({ { text, time, dot, dim } }).
---@param count number
---@return table
function Card:AddFeed(count)
	local inner = addBlock(self, { gap = 8 })
	local lineSize = textSize("body", 13)
	local rows = {}

	for index = 1, count do
		local row = create("Frame", {
			BackgroundTransparency = 1,
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, lineSize - 2),
			Visible = false,
			Parent = inner,
		})

		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = THEME.muted,
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(6, 6),
			Parent = row,
		})

		pill(dot)

		local label = text(row, "", 13, "body", THEME.text, {
			Position = UDim2.fromOffset(16, -1),
			Size = UDim2.new(1, -96, 0, lineSize),
		})

		local time = text(row, "", 12, "mono", THEME.muted, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.new(0, 80, 0, textSize("mono", 12)),
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		rows[index] = { frame = row, dot = dot, label = label, time = time }
	end

	local feed = {}

	---Show entries. dot is a theme token, dim greys the text.
	---@param entries table[]
	function feed:Set(entries)
		for index, row in ipairs(rows) do
			local entry = entries[index]

			row.frame.Visible = entry ~= nil

			if entry then
				setText(row.label, entry.text or "")
				setText(row.time, entry.time or "")
				setColor(row.dot, "BackgroundColor3", entry.dot or THEME.muted)
				setColor(row.label, "TextColor3", entry.dim and THEME.soft or THEME.text)
			end
		end
	end

	return feed
end

---Add empty space.
---@param height number
function Card:AddSpace(height)
	create("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Size = UDim2.new(1, 0, 0, height),
		Parent = self.body,
	})
end

---Add a frame for custom content.
---@param height number
---@return Frame
function Card:AddFrame(height)
	return create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height),
		Parent = addBlock(self),
	})
end

---Show a small outlined badge at the right of the card's header, like "Z5".
---@param value string
function Card:SetBadge(value)
	if not self.badge then
		self.badge = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(0, 21),
			Parent = self.header,
		})

		create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = self.badge })
		create("UIStroke", { Color = THEME.accentEdge, Parent = self.badge }).ApplyStrokeMode =
			Enum.ApplyStrokeMode.Border
		pad(self.badge, 0, 7)
		self.badgeText = text(self.badge, "", 12, "display", THEME.accent, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			TextTruncate = Enum.TextTruncate.None,
		})
		self.header.Size = UDim2.new(1, 0, 0, 21)
	end

	setText(self.badgeText, value)
end

---Show a note at the right of the card's header. Rich text works; Library.hex gives theme colors.
---@param value string
function Card:SetNote(value)
	if not self.noteLabel then
		self.noteLabel = text(self.header, "", 12, "body", THEME.muted, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			RichText = true,
			Size = UDim2.new(0.6, 0, 0, textSize("body", 12)),
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end

	setText(self.noteLabel, value)
end

---Change the card's title.
---@param value string
function Card:SetTitle(value)
	self.title = value
	setText(self.titleLabel, caps(value))
end

---Make an element start a drag of this card, like its header does.
---@param element GuiObject
function Card:AddHandle(element)
	element.Active = true
	element.InputBegan:Connect(function(input)
		if isPress(input) and not self.overButton then
			trackPress(input, {
				begin = function(position, start)
					return beginCardDrag(self, position, start)
				end,
			})
		end
	end)
end

---Check whether this card can be seen right now, so updates can be skipped when it can't.
---@return boolean
function Card:IsVisible()
	return isCardVisible(self)
end

---Float this card over the game.
function Card:PopOut()
	popOut(self)
end

---Put this card back in the window.
function Card:Dock()
	dock(self)
end

---Create a band of columns on a page. Weights set the column widths, such as { 7, 5 }.
---@param weights number[]?
---@return table
function Page:AddRow(weights)
	weights = weights or { 1, 1 }

	local total = 0

	for _, weight in ipairs(weights) do
		total += weight
	end

	local frame = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = #self.rows + 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = self.holder,
	})

	list(frame, self.gap, true).VerticalAlignment = Enum.VerticalAlignment.Top

	local row = setmetatable({ page = self, columns = {}, frame = frame }, Row)
	local gapShare = self.gap * (#weights - 1)

	for index, weight in ipairs(weights) do
		local column = create("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = index,
			Size = UDim2.new(weight / total, -gapShare * weight / total, 0, 0),
			Parent = frame,
		})

		list(column, 0)
		row.columns[index] = column
	end

	self.rows[#self.rows + 1] = row

	return row
end

---List every column on the page, row by row.
---@return Frame[]
function Page:GetColumns()
	local columns = {}

	for _, row in ipairs(self.rows) do
		for _, column in ipairs(row.columns) do
			columns[#columns + 1] = column
		end
	end

	return columns
end

---Add a card to the page's first row. Column 1 is the left.
---@param title string
---@param column number?
---@param options table?
---@return table
function Page:AddCard(title, column, options)
	self.defaultRow = self.defaultRow or self.rows[1] or self:AddRow({ 1, 1 })

	return self.defaultRow:AddCard(title, column, options)
end

---Add a card to a column of this row. Drag its header to move it, or pop it out over the game.
---@param title string
---@param column number?
---@param options table? id, header ("chrome", "quiet" or false), padding { vertical, horizontal }, gap, minHeight, tone
---@return table
function Row:AddCard(title, column, options)
	options = options or {}

	local page = self.page
	local columnIndex = math.clamp(column or 1, 1, #self.columns)
	local container = self.columns[columnIndex]
	local headerMode = options.header

	if headerMode == nil then
		headerMode = page.title and "chrome" or "quiet"
	end

	local chrome = headerMode == "chrome"
	local paddingValues = options.padding or { 14, 16 }
	local gap = options.gap or (chrome and 4 or 10)
	local danger = options.tone == "danger"
	local slot = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = (#listSlots(container) + 1) * 2,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = container,
	})

	slot:SetAttribute("DeepVeinSlot", true)
	pad(slot, 0, 0, page.gap, 0)

	local frame = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = danger and THEME.dangerCard or THEME.card,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = slot,
	})

	glassy[frame] = 0
	frame.BackgroundTransparency = getLook().glass

	local stroke = style(frame, 12, danger and THEME.dangerEdge or THEME.edge)
	local padding = pad(frame, paddingValues[1], paddingValues[2])

	list(frame, gap)

	local minSize = nil

	if options.minHeight then
		-- The minimum applies inside the padding, so the padding comes off first.
		minSize = create("UISizeConstraint", {
			MinSize = Vector2.new(0, options.minHeight - paddingValues[1] * 2),
			Parent = frame,
		})
	end

	-- A second minimum, set when the card stretches to the bottom of the page.
	local stretch = minSize or create("UISizeConstraint", { Parent = frame })

	local header = create("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, chrome and 28 or textSize("medium", 10)),
		Visible = headerMode ~= false,
		Parent = frame,
	})

	local titleLabel = text(header, caps(title), 10, "medium", THEME.muted, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, chrome and 18 or 0, 0.5, 0),
		Size = UDim2.new(1, chrome and -50 or -40, 0, textSize("medium", 10)),
	})

	local body = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = frame,
	})

	list(body, gap)

	local card = setmetatable({
		id = options.id or (page.name .. "/" .. title),
		title = title,
		page = page,
		defaultRow = self,
		defaultColumn = columnIndex,
		slot = slot,
		frame = frame,
		stroke = stroke,
		padding = padding,
		paddingValues = paddingValues,
		gap = gap,
		header = header,
		headerShown = headerMode ~= false,
		titleLabel = titleLabel,
		body = body,
		minSize = minSize,
		stretch = stretch,
		minHeight = options.minHeight,
		restBackground = danger and THEME.dangerCard or THEME.card,
		restStroke = danger and THEME.dangerEdge or THEME.edge,
		overlays = {},
		toggleKeys = {},
		order = 0,
	}, Card)

	cards[card.id] = card
	slotCards[slot] = card
	page.cards[#page.cards + 1] = card

	-- The pop-out button and grip. Chrome cards show them in the header; quiet cards show them on hover.
	local grip
	local popButton

	if chrome then
		grip = drawGrip(header, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) })
		popButton = iconButton(header, "external-link", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 6, 0.5, 0),
		})
	else
		grip = drawGrip(slot, {
			Position = UDim2.fromOffset(paddingValues[2] - 14, paddingValues[1] - 3),
			ZIndex = 3,
		})

		for _, dot in ipairs(grip:GetChildren()) do
			dot.BackgroundTransparency = 1
		end

		popButton = iconButton(slot, "external-link", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Visible = false,
			ZIndex = 3,
		})
		card.overlays = { popButton }
		card:AddHandle(grip)

		local function showChrome(shown)
			if card.pop then
				return
			end

			setGripShown(grip, shown)
			popButton.Visible = shown
		end

		frame.MouseEnter:Connect(function()
			showChrome(true)
		end)

		frame.MouseLeave:Connect(function()
			task.delay(0.05, function()
				if not card.overButton then
					showChrome(false)
				end
			end)
		end)

		popButton.MouseLeave:Connect(function()
			task.delay(0.05, function()
				if not card.overButton then
					showChrome(false)
				end
			end)
		end)
	end

	popButton.MouseEnter:Connect(function()
		card.overButton = true
	end)

	popButton.MouseLeave:Connect(function()
		card.overButton = false
	end)

	popButton.MouseButton1Click:Connect(function()
		card.overButton = false

		if card.pop then
			dock(card)
		else
			popOut(card)
		end
	end)

	card:AddHandle(header)
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		stretchSoon(page)
	end)

	return card
end

---Add a button to the top right of the page, beside the title.
---@param label string
---@param kind string?
---@param callback function
---@return TextButton
function Page:AddAction(label, kind, callback)
	local button = makeButton(self.actions, label, kind or "dangerSoft", callback)

	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(0, 34)
	pad(button, 0, 14)

	return button
end

---Change the line under the page title.
---@param value string
function Page:SetDescription(value)
	self.description = value

	if self.subtitle then
		self.subtitle.Text = value
	end

	updateBadges()
end

---Get or create a rail section.
---@param name string
---@return Frame
local function getSection(name)
	if sections[name] then
		return sections[name]
	end

	local first = #sectionList == 0
	local section = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = #sectionList + 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = ui.sectionHolder,
	})

	list(section, 0)

	local labelTop = first and 6 or 10
	local labelSize = textSize("medium", 10)
	local labelFrame = create("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, labelTop + labelSize + 4),
		Parent = section,
	})

	text(labelFrame, caps(name), 10, "medium", THEME.muted, {
		Position = UDim2.fromOffset(10, labelTop),
		Size = UDim2.new(1, -20, 0, labelSize),
	})

	sections[name] = section
	sectionList[#sectionList + 1] = section

	return section
end

---Build a tab in the rail.
---@param page table
---@param parent Instance
---@return table
local function buildTab(page, parent)
	local slot = create("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = (#listSlots(parent) + 1) * 2,
		Size = UDim2.new(1, 0, 0, TAB_HEIGHT + (page.pinned and 0 or TAB_GAP)),
		Parent = parent,
	})

	if not page.pinned then
		slot:SetAttribute("DeepVeinSlot", true)
	end

	local button = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = THEME.inset,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, TAB_HEIGHT),
		Text = "",
		Parent = slot,
	})

	style(button, 9)

	local stroke = create("UIStroke", { Color = THEME.accentEdge, Transparency = 1, Parent = button })

	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local tabIcon = icon(button, page.icon or "star", 16, THEME.soft, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
	})

	local grip = nil

	if not page.pinned then
		grip = drawGrip(button, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
		})

		for _, dot in ipairs(grip:GetChildren()) do
			dot.BackgroundTransparency = 1
		end
	end

	local name = text(button, page.name, 14, "body", THEME.soft, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 38, 0.5, 0),
		Size = UDim2.new(1, -96, 0, textSize("body", 14)),
	})

	local badge = text(button, "", 11, "mono", THEME.accent, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 48, 0, textSize("mono", 11)),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local tab = {
		slot = slot,
		button = button,
		stroke = stroke,
		icon = tabIcon,
		name = name,
		badge = badge,
	}

	button.MouseEnter:Connect(function()
		if page ~= currentPage then
			tween(button, { BackgroundTransparency = 0.3 }, 0.15)
		end

		if grip then
			setGripShown(grip, true)
			tween(badge, { TextTransparency = 1 }, 0.12)
		end
	end)

	button.MouseLeave:Connect(function()
		if page ~= currentPage and not (pointer.drag and pointer.drag.slot == slot) then
			tween(button, { BackgroundTransparency = 1 }, 0.2)
		end

		if grip then
			setGripShown(grip, false)
			tween(badge, { TextTransparency = 0 }, 0.16)
		end
	end)

	addPress(button, 0.97)

	button.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end

		trackPress(input, {
			begin = function(position, start)
				return beginTabDrag(page, position, start)
			end,
			click = function()
				ui.search.Text = ""
				showPage(page.name)
			end,
		})
	end)

	return tab
end

---Add a page with a tab in the rail. Drag the tab to reorder it inside its section.
---@param name string
---@param options table? icon, section, title (false hides the page title), description, gap, padding
---@return table
function Window:AddPage(name, options)
	options = options or {}

	local showTitle = options.title ~= false
	local paddingValue = options.padding or PAGE_PADDING
	local frame = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = ui.main,
	})

	local title, subtitle = nil, nil

	if showTitle then
		title = text(frame, name, 26, "display", THEME.text, {
			Position = UDim2.fromOffset(paddingValue, paddingValue),
			Size = UDim2.new(1, -320, 0, 29),
		})
		subtitle = text(frame, options.description or "", 13, "body", THEME.muted, {
			Position = UDim2.fromOffset(paddingValue, paddingValue + 28),
			Size = UDim2.new(1, -320, 0, textSize("body", 13)),
		})
	end

	local actions = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -paddingValue, 0, paddingValue + 14),
		Size = UDim2.fromOffset(300, 34),
		Parent = frame,
	})

	list(actions, 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Right

	local contentTop = showTitle and paddingValue + PAGE_TITLE_HEIGHT or paddingValue
	local scroller = create("ScrollingFrame", {
		Active = true,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		Position = UDim2.new(0, 0, 0, contentTop),
		ScrollBarImageColor3 = THEME.faint,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.new(1, 0, 1, -contentTop),
		Parent = frame,
	})

	-- Side padding inside a scrolling frame moves content without shrinking it, so the holder is inset by hand.
	local holder = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(paddingValue, 0),
		Size = UDim2.new(1, -paddingValue * 2, 0, 0),
		Parent = scroller,
	})

	list(holder, 0)

	local page

	scroller:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
		stretchSoon(page)
	end)

	page = setmetatable({
		name = name,
		icon = options.icon,
		description = options.description or "",
		pinned = options.pinned == true,
		gap = options.gap or 12,
		stretch = options.stretch ~= false,
		bottomPadding = paddingValue,
		frame = frame,
		title = title,
		subtitle = subtitle,
		actions = actions,
		scroller = scroller,
		holder = holder,
		contentTop = contentTop,
		rows = {},
		cards = {},
		toggleKeys = {},
	}, Page)

	page.tab = buildTab(page, page.pinned and ui.pinnedTabs or getSection(options.section or "Automation"))
	pages[name] = page
	pageList[#pageList + 1] = page

	return page
end

---Record the current tab order, card places, floating cards and window size.
---@return table
function captureLayout()
	local layout = { tabs = {}, pages = {}, popped = {} }

	for _, section in ipairs(sectionList) do
		for _, slot in ipairs(listSlots(section)) do
			for _, page in ipairs(pageList) do
				if page.tab.slot == slot then
					table.insert(layout.tabs, page.name)
				end
			end
		end
	end

	for _, page in ipairs(pageList) do
		local rows = {}

		for rowIndex, row in ipairs(page.rows) do
			rows[rowIndex] = {}

			for columnIndex, column in ipairs(row.columns) do
				rows[rowIndex][columnIndex] = {}

				for _, slot in ipairs(listSlots(column)) do
					table.insert(rows[rowIndex][columnIndex], slotCards[slot].id)
				end
			end
		end

		layout.pages[page.name] = rows
	end

	for id, card in pairs(cards) do
		if card.pop then
			local position = card.pop.frame.Position

			layout.popped[id] = { x = position.X.Offset, y = position.Y.Offset, collapsed = card.pop.collapsed }
		end
	end

	layout.width, layout.height = Library.settings.width, Library.settings.height

	return layout
end

---Apply a saved layout. Unknown names are skipped and new cards keep their default place.
---@param layout table
function applyLayout(layout)
	if type(layout) ~= "table" then
		return
	end

	if type(layout.tabs) == "table" then
		local orders, placed = {}, {}

		for _, name in ipairs(layout.tabs) do
			local page = pages[name]

			if page and not page.pinned and not placed[page] then
				local section = page.tab.slot.Parent

				orders[section] = (orders[section] or 0) + 1
				placed[page] = true
				page.tab.slot.LayoutOrder = orders[section] * 2
			end
		end

		for _, page in ipairs(pageList) do
			if not page.pinned and not placed[page] then
				local section = page.tab.slot.Parent

				orders[section] = (orders[section] or 0) + 1
				page.tab.slot.LayoutOrder = orders[section] * 2
			end
		end
	end

	if type(layout.pages) == "table" then
		for _, page in ipairs(pageList) do
			local saved = layout.pages[page.name]

			if type(saved) ~= "table" then
				continue
			end

			local placed, counts = {}, {}

			for rowIndex, savedRow in ipairs(saved) do
				local row = page.rows[rowIndex]

				if not row or type(savedRow) ~= "table" then
					continue
				end

				for columnIndex, ids in ipairs(savedRow) do
					local column = row.columns[columnIndex]

					if not column or type(ids) ~= "table" then
						continue
					end

					for _, id in ipairs(ids) do
						local card = cards[id]

						if card and card.page == page and not placed[card] then
							placed[card] = true
							counts[column] = (counts[column] or 0) + 1
							card.slot.Parent = column
							card.slot.LayoutOrder = counts[column] * 2
						end
					end
				end
			end

			for _, card in ipairs(page.cards) do
				if not placed[card] then
					local column = card.defaultRow.columns[card.defaultColumn]

					counts[column] = (counts[column] or 0) + 1
					card.slot.Parent = column
					card.slot.LayoutOrder = counts[column] * 2
				end
			end
		end
	end

	local popped = type(layout.popped) == "table" and layout.popped or {}

	for id, card in pairs(cards) do
		local entry = popped[id]

		if type(entry) == "table" and type(entry.x) == "number" and type(entry.y) == "number" then
			local position = clampToScreen(Vector2.new(entry.x, entry.y), Vector2.new(DEFAULT_POP_WIDTH, 44))

			if card.pop then
				card.pop.frame.Position = UDim2.fromOffset(position.X, position.Y)
			else
				popOut(card, position)
			end

			if entry.collapsed == true then
				task.defer(setCollapsed, card, true, true)
			end
		elseif card.pop then
			dock(card, true)
		end
	end

	if type(layout.width) == "number" and type(layout.height) == "number" then
		ui.setWindowSize(layout.width, layout.height)
	end
end

---Put every tab and card back where the script placed them.
local function resetLayout()
	local anyFloating = false

	for _, card in pairs(cards) do
		if card.pop then
			anyFloating = true
			dock(card)
		end
	end

	task.delay(anyFloating and 0.32 or 0, function()
		if not Library.running then
			return
		end

		local width, height = Library.settings.width, Library.settings.height

		applyLayout(defaultLayout)
		ui.setWindowSize(width, height)

		if currentPage then
			reveal(currentPage)
		end

		saveLayoutSoon()
	end)
end

---Get the file path of a config.
---@param name string
---@return string
local function configFile(name)
	return string.format("%s/%s.json", paths.configs, name)
end

---Turn a typed name into a safe file name.
---@param name string
---@return string
local function cleanConfigName(name)
	return (string.gsub(string.gsub(name, "[^%w%s_-]", ""), "^%s*(.-)%s*$", "%1"))
end

---List saved configs with how many toggles they turn on and when they were saved.
---@return table[]
local function listConfigs()
	local entries = {}

	if not canSave() or not listfiles then
		return entries
	end

	ensureFolders()

	for _, path in ipairs(listfiles(paths.configs)) do
		local name = string.match(string.gsub(path, "\\", "/"), "([^/]+)%.json$")

		if name then
			local saved = readJson(configFile(name)) or {}
			local on = 0

			for _, value in pairs(type(saved.toggles) == "table" and saved.toggles or {}) do
				on += value == true and 1 or 0
			end

			entries[#entries + 1] = { name = name, on = on, savedAt = tonumber(saved.savedAt) }
		end
	end

	table.sort(entries, function(left, right)
		return left.name < right.name
	end)

	return entries
end

---Describe when a config was saved, like the design: a time today, "yesterday", or a date.
---@param savedAt number?
---@return string
local function describeSaved(savedAt)
	if not savedAt then
		return "saved"
	end

	local today = os.date("*t")
	local saved = os.date("*t", savedAt)

	if saved.year == today.year and saved.yday == today.yday then
		return "saved " .. os.date("%H:%M", savedAt)
	elseif saved.year == today.year and saved.yday == today.yday - 1 then
		return "saved yesterday"
	end

	return "saved " .. string.gsub(os.date("%b %d", savedAt), " 0", " ")
end

---Save the toggles and settings.
---@param name string
---@return boolean
local function saveConfig(name)
	if not canSave() or name == "" then
		return false
	end

	local settings = {}

	-- Window size lives in the layout file, so loading a config never resizes the window.
	for key, value in pairs(Library.settings) do
		if key ~= "width" and key ~= "height" then
			settings[key] = value
		end
	end

	ensureFolders()
	writefile(
		configFile(name),
		httpService:JSONEncode({ toggles = Library.toggles, settings = settings, savedAt = os.time() })
	)
	ui.activeConfig = name
	refreshFooter()

	return true
end

---Copy only known and valid values from a saved config.
---@param saved table
local function applyConfig(saved)
	local settings = Library.settings
	local savedSettings = type(saved.settings) == "table" and saved.settings or {}

	for key, value in pairs(type(saved.toggles) == "table" and saved.toggles or {}) do
		if (toggleKeys[key] or Library.toggles[key] ~= nil) and type(value) == "boolean" then
			Library.toggles[key] = value
		end
	end

	for key, rule in pairs(rules) do
		local value = savedSettings[key]

		if rule.kind == "slider" and type(value) == "number" then
			-- Edited files can hold decimals, which would break the number display.
			settings[key] = math.clamp(math.floor(value), rule.range[1], rule.range[2])
		elseif rule.kind == "single" and table.find(rule.options, value) then
			settings[key] = value
		elseif rule.kind == "multi" and type(value) == "table" then
			local selection = {}

			for _, option in ipairs(rule.options) do
				selection[option] = value[option] == true or nil
			end

			settings[key] = selection
		end
	end

	if THEMES[savedSettings.theme] then
		settings.theme = savedSettings.theme
	end

	if LOOKS[savedSettings.look] then
		settings.look = savedSettings.look
	end

	if FONT_ENUMS[savedSettings.font] then
		settings.font = savedSettings.font
	end

	if type(savedSettings.fontScale) == "number" then
		settings.fontScale = math.clamp(savedSettings.fontScale, FONT_SCALE_RANGE[1], FONT_SCALE_RANGE[2])
	end

	queueApplyText()

	if type(savedSettings.key) == "string" and pcall(function()
		return Enum.KeyCode[savedSettings.key]
	end) then
		settings.key = savedSettings.key
	end

	applyAppearance()
	refreshSettings()
end

---Load a saved config.
---@param name string
---@return boolean
local function loadConfig(name)
	local saved = readJson(configFile(name))

	if not saved then
		return false
	end

	applyConfig(saved)
	ui.activeConfig = name
	refreshFooter()

	return true
end

---Get the name of the autoload config.
---@return string?
local function getAutoload()
	if not canSave() or not isfile(paths.autoload) then
		return nil
	end

	local name = readfile(paths.autoload)

	return name ~= "" and name or nil
end

---Show the selected theme, look, key and window size on the Settings page, and redraw every control.
function refreshSettings()
	local settings = Library.settings

	for name, entry in pairs(ui.themeSwatches or {}) do
		local selected = name == settings.theme

		if selected then
			setColor(entry.stroke, "Color", THEME.accent)
		else
			setRawColor(entry.stroke, "Color", Color3.fromHex(THEME_SOURCES[name].edge))
		end

		entry.stroke.Thickness = selected and 2 or 1
	end

	if ui.lookControl then
		ui.lookControl.paint()
	end

	if ui.keyChip then
		ui.keyChip.Text = settings.key == "RightShift" and "RShift" or settings.key
	end

	if ui.sizeLabel then
		ui.sizeLabel.Text = string.format("%d × %d", settings.width, settings.height)
	end

	refreshFooter()
	repaintAll()
end

---Show a short message under the config list.
---@param value string
local function setConfigNote(value)
	ui.configNote.Text = value
	ui.configNote.Parent.Parent.Visible = value ~= ""
end

---Rebuild the saved config list.
function refreshConfigList()
	for _, child in ipairs(ui.configList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local entries = listConfigs()
	local autoload = getAutoload()
	local names = {}

	ui.autoloadName = autoload

	for _, entry in ipairs(entries) do
		names[#names + 1] = entry.name
	end

	if not table.find(names, ui.selectedConfig) then
		ui.selectedConfig = nil
	end

	for order, entry in ipairs(entries) do
		local selected = entry.name == ui.selectedConfig
		local row = create("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = selected and THEME.accentBg or THEME.inset,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 46),
			Text = "",
			Parent = ui.configList,
		})

		style(row, 10, selected and THEME.accentEdge or THEME.edge)
		addPress(row, 0.98)
		icon(row, selected and "circle-dot" or "circle", 14, selected and THEME.accent or THEME.muted, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
		})

		local nameSize, subSize = textSize("medium", 14), textSize("body", 11)
		local top = math.floor((46 - nameSize - subSize) / 2) + 2

		text(row, entry.name, 14, "medium", THEME.text, {
			Position = UDim2.fromOffset(36, top),
			Size = UDim2.new(1, -130, 0, nameSize),
		})
		text(row, string.format("%d toggles · %s", entry.on, describeSaved(entry.savedAt)), 11, "body", THEME.muted, {
			Position = UDim2.fromOffset(36, top + nameSize - 4),
			Size = UDim2.new(1, -130, 0, subSize),
		})

		if entry.name == autoload then
			local badge = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = THEME.accent,
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(0, textSize("bold", 10)),
				Parent = row,
			})

			create("UICorner", { CornerRadius = UDim.new(0, 5), Parent = badge })
			pad(badge, 0, 6)
			text(badge, caps("Autoload"), 10, "bold", THEME.accentInk, {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				TextTruncate = Enum.TextTruncate.None,
			})
		end

		row.MouseButton1Click:Connect(function()
			ui.selectedConfig = entry.name
			ui.configName.Text = entry.name
			refreshConfigList()
		end)
	end

	ui.configEmpty.Parent.Parent.Visible = #entries == 0

	if ui.autoloadButton then
		local isAutoload = ui.selectedConfig ~= nil and ui.selectedConfig == autoload

		ui.autoloadButton.Text = isAutoload and "Clear autoload" or "Set autoload"
	end

	refreshFooter()
end

---Build one settings row: a label on the left, controls on the right. Returns the right side.
---@param card table
---@param title string
---@param sub string?
---@return Frame
local function settingsRow(card, title, sub)
	local titleSize = textSize("body", 14)
	local subSize = sub and textSize("body", 12) or 0
	local height = math.max(30, titleSize + subSize - 4)
	local row = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height),
		Parent = addBlock(card, { gap = 0 }),
	})

	local top = math.floor((height - titleSize - (sub and subSize - 4 or 0)) / 2)

	text(row, title, 14, "body", THEME.text, {
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(0.5, 0, 0, titleSize),
	})

	if sub then
		text(row, sub, 12, "body", THEME.muted, {
			Position = UDim2.fromOffset(0, top + titleSize - 4),
			Size = UDim2.new(0.75, 0, 0, subSize),
		})
	end

	local right = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(0, 30),
		Parent = row,
	})

	list(right, 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Right

	return right
end

---Build a small outlined button for settings rows.
---@param parent Instance
---@param label string
---@param order number
---@param callback function
---@return TextButton
local function smallButton(parent, label, order, callback)
	local button = makeButton(parent, label, "ghost", callback, 30)

	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(0, 30)
	button.LayoutOrder = order
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8)
	pad(button, 0, 12)

	return button
end

---Build the Settings page, matching the design.
---@param window table
local function buildSettings(window)
	local settingsPage = window:AddPage("Settings", { icon = "settings", pinned = true, title = false })
	local row = settingsPage:AddRow({ 1, 1 })

	-- Theme swatches show each theme's own rail, edge and accent.
	local theme = row:AddCard("Theme", 1, { id = "DeepVein/Theme" })

	theme:SetNote("Named after ores")

	local grid = theme:AddFrame(4 * 46 + 3 * 8)

	create("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8),
		CellSize = UDim2.new(0.5, -4, 0, 46),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})

	ui.themeSwatches = {}

	for order, name in ipairs(THEME_ORDER) do
		local source = THEME_SOURCES[name]
		local swatch = create("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromHex(source.window),
			LayoutOrder = order,
			Text = "",
			Parent = grid,
		})

		style(swatch, 10)

		local stroke = create("UIStroke", { Color = Color3.fromHex(source.edge), Parent = swatch })

		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local stripes = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(27, 22),
			Parent = swatch,
		})

		for index, color in ipairs({ source.rail, source.stripe, source.accent }) do
			local stripe = create("Frame", {
				BackgroundColor3 = Color3.fromHex(color),
				Position = UDim2.fromOffset((index - 1) * 9, 0),
				Size = UDim2.fromOffset(9, 22),
				Parent = stripes,
			})

			if index ~= 2 then
				create("UICorner", { CornerRadius = UDim.new(0, 5), Parent = stripe })
				create("Frame", {
					BackgroundColor3 = Color3.fromHex(color),
					Position = UDim2.fromOffset(index == 1 and 4 or 0, 0),
					Size = UDim2.fromOffset(5, 22),
					Parent = stripe,
				})
			end
		end

		local label = text(swatch, name, 13, "medium", THEME.text, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 47, 0.5, 0),
			Size = UDim2.new(1, -52, 0, textSize("medium", 13)),
		})

		setRawColor(label, "TextColor3", Color3.fromHex(source.text))
		ui.themeSwatches[name] = { stroke = stroke }
		addPress(swatch)
		swatch.MouseButton1Click:Connect(function()
			Library.settings.theme = name
			applyAppearance()
			refreshSettings()
		end)
	end

	local look = row:AddCard("Look", 1, { id = "DeepVein/Look" })

	ui.lookControl = look:AddSegmented("look", nil, LOOK_ORDER, Library.settings.look, function()
		applyAppearance()
	end)

	local fontCard = row:AddCard("Font", 1, { id = "DeepVein/Font" })

	local previews = {}

	for _, name in ipairs(FONT_ORDER) do
		previews[name] = Font.new(fontFamily(name) or FONTS.body.Family)
	end

	fontCard:AddChips({
		{
			name = "Font",
			key = "font",
			choices = FONT_ORDER,
			single = true,
			fonts = previews,
			callback = queueApplyText,
		},
	}, { label = "Font", columns = 2 })
	fontCard:AddSlider("fontScale", "Text size", FONT_SCALE_RANGE, "%", 100, queueApplyText, {
		ticks = { "80%", "100%", "125%" },
	})

	local windowCard = row:AddCard("Window", 1, { id = "DeepVein/Window" })
	local keyRow = settingsRow(windowCard, "Hide key")
	local chip = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = THEME.deep,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 26),
		Parent = keyRow,
	})

	style(chip, 7, THEME.buttonEdge)
	pad(chip, 0, 10)

	-- The thicker bottom edge makes it look like a key.
	local keyEdge = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = THEME.buttonEdge,
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.new(1, 18, 0, 3),
		ZIndex = 0,
		Parent = chip,
	})

	create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = keyEdge })

	ui.keyChip = text(chip, "RShift", 13, "mono", THEME.text, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.new(0, 0, 1, 0),
		TextTruncate = Enum.TextTruncate.None,
	})

	smallButton(keyRow, "Change", 2, function()
		ui.capturingKey = true
		ui.keyChip.Text = "Press a key"
	end)

	local sizeRow = settingsRow(windowCard, "Window size")

	ui.sizeLabel = text(sizeRow, "", 13, "mono", THEME.soft, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 1,
		Size = UDim2.new(0, 0, 1, 0),
		TextTruncate = Enum.TextTruncate.None,
	})

	smallButton(sizeRow, "Reset", 2, function()
		ui.setWindowSize(DEFAULT_SIZE.X, DEFAULT_SIZE.Y)
		refreshSettings()
		saveLayoutSoon()
	end)

	local layoutRow = settingsRow(windowCard, "Layout", "Tab order, card order, popped-out cards")

	smallButton(layoutRow, "Reset", 1, resetLayout)

	local configs = row:AddCard("Configs", 2, { id = "DeepVein/Configs" })
	local inputRow = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 36),
		Parent = addBlock(configs),
	})

	list(inputRow, 8, true)

	ui.configName = create("TextBox", {
		BackgroundColor3 = THEME.deep,
		ClearTextOnFocus = false,
		FontFace = FONTS.body,
		LayoutOrder = 1,
		PlaceholderColor3 = THEME.muted,
		PlaceholderText = "Name a new config",
		Size = UDim2.new(1, -70, 0, 36),
		Text = "",
		TextColor3 = THEME.text,
		TextSize = textSize("body", 13),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = inputRow,
	})

	style(ui.configName, 9, THEME.buttonEdge)
	pad(ui.configName, 0, 12)

	local saveButton = makeButton(inputRow, "Save", "primary", function()
		local name = cleanConfigName(ui.configName.Text)

		if saveConfig(name) then
			ui.selectedConfig = name
			setConfigNote("")
			refreshConfigList()
		else
			setConfigNote("Type a config name first.")
		end
	end, 36)

	saveButton.LayoutOrder = 2
	saveButton.Size = UDim2.fromOffset(62, 36)

	local listHolder = configs:AddFrame(0)

	listHolder.AutomaticSize = Enum.AutomaticSize.Y
	ui.configList = listHolder
	list(listHolder, 6)

	ui.configEmpty = configs:AddText("No saved configs yet.", { color = THEME.muted, size = 12 })
	ui.configNote = configs:AddText("", { color = THEME.muted, size = 12 })
	ui.configNote.Parent.Parent.Visible = false

	local firstRow = configs:AddButtonRow()

	firstRow:AddButton("Load", function()
		local name = ui.selectedConfig

		if not name then
			setConfigNote("Pick a config first.")
		elseif loadConfig(name) then
			setConfigNote("")
		else
			setConfigNote("Could not read " .. name)
		end
	end, "text")

	firstRow:AddButton("Overwrite", function()
		local name = ui.selectedConfig

		if name and saveConfig(name) then
			setConfigNote("")
			refreshConfigList()
		else
			setConfigNote("Pick a config first.")
		end
	end, "text")

	local secondRow = configs:AddButtonRow()

	ui.autoloadButton = secondRow:AddButton("Set autoload", function()
		local name = ui.selectedConfig

		if not name then
			setConfigNote("Pick a config first.")

			return
		end

		ensureFolders()
		writefile(paths.autoload, getAutoload() == name and "" or name)
		setConfigNote("")
		refreshConfigList()
	end, "text")

	secondRow:AddButton("Delete", function()
		local name = ui.selectedConfig

		if not delfile then
			setConfigNote("This executor cannot delete files.")

			return
		elseif not name then
			setConfigNote("Pick a config first.")

			return
		end

		delfile(configFile(name))

		if getAutoload() == name then
			writefile(paths.autoload, "")
		end

		if ui.activeConfig == name then
			ui.activeConfig = nil
		end

		ui.selectedConfig = nil
		ui.configName.Text = ""
		setConfigNote("")
		refreshConfigList()
	end, "danger")

	if not canSave() then
		setConfigNote("This executor cannot save files.")
	end

	local unload = row:AddCard("Unload", 2, { id = "DeepVein/Unload", header = false, tone = "danger" })
	local unloadRow = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 38),
		Parent = addBlock(unload, { gap = 0 }),
	})

	local titleSize, subSize = textSize("medium", 14), textSize("body", 12)
	local titleTop = math.floor((38 - titleSize - subSize + 4) / 2)
	local unloadTitle = text(unloadRow, "Unload script", 14, "medium", THEME.dangerTitle, {
		Position = UDim2.fromOffset(0, titleTop),
		Size = UDim2.new(1, -110, 0, titleSize),
	})

	text(unloadRow, "Stops every loop and closes this window.", 12, "body", THEME.dangerSub, {
		Position = UDim2.fromOffset(0, titleTop + titleSize - 4),
		Size = UDim2.new(1, -110, 0, subSize),
	})

	local unloadButton = makeButton(unloadRow, "Unload", "dangerSolid", function()
		window:Destroy()
	end, 36)

	unloadButton.AnchorPoint = Vector2.new(1, 0.5)
	unloadButton.Position = UDim2.new(1, 0, 0.5, 0)
	unloadButton.Size = UDim2.fromOffset(72, 36)
	unload:AddHandle(unloadTitle)
end

---Get the screen area below the Roblox top bar, where the window lives.
---@return Vector2
local function getScreenArea()
	local inset = game:GetService("GuiService"):GetGuiInset()

	return workspace.CurrentCamera.ViewportSize - inset
end

---Work out how far to shrink the window to fit the screen.
---@return number
local function computeScale()
	local settings = Library.settings

	return math.min(1, ui.viewport.X * 0.94 / settings.width, ui.viewport.Y * 0.94 / settings.height)
end

---Build the window frame: header, rail, page area, footer and the layers above them.
---@param options table
local function buildWindow(options)
	local settings = Library.settings
	local title = options.title or "Script"

	screenGui = create("ScreenGui", {
		Name = "DeepVein",
		DisplayOrder = 20,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = gethui and gethui() or coreGui,
	})

	ui.iconAsset = loadIcons()
	ui.viewport = getScreenArea()
	ui.scale = computeScale()
	ui.windowShown = true
	ui.minimized = false

	local window = create("Frame", {
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = THEME.window,
		ClipsDescendants = true,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(settings.width, settings.height),
		Parent = screenGui,
	})

	glassy[window] = 0
	style(window, 14, THEME.edge)
	ui.window = window
	ui.windowScale = create("UIScale", { Scale = ui.scale * 0.94, Parent = window })

	-- Header.
	local header = create("Frame", {
		Active = true,
		BackgroundColor3 = THEME.header,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		ZIndex = 2,
		Parent = window,
	})

	glassy[header] = 0
	style(header, 14)
	create("Frame", {
		BackgroundColor3 = THEME.header,
		Position = UDim2.new(0, 0, 1, -14),
		Size = UDim2.new(1, 0, 0, 14),
		Parent = header,
	})
	create("Frame", {
		BackgroundColor3 = THEME.line,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = header,
	})

	icon(header, "gem", 26, THEME.accent, { Position = UDim2.fromOffset(20, 19) })
	text(header, caps(title), 17, "display", THEME.text, {
		Position = UDim2.fromOffset(56, 16),
		Size = UDim2.fromOffset(BRAND_WIDTH - 36, 17),
	})
	text(header, options.subtitle or "", 11, "body", THEME.muted, {
		Position = UDim2.fromOffset(56, 35),
		Size = UDim2.fromOffset(BRAND_WIDTH - 36, 14),
	})

	local searchFrame = create("Frame", {
		BackgroundColor3 = THEME.field,
		Position = UDim2.fromOffset(20 + BRAND_WIDTH + 16, 13),
		Size = UDim2.new(1, -560, 0, 38),
		Parent = header,
	})

	local searchStroke = style(searchFrame, 10, THEME.edge)

	icon(searchFrame, "search", 15, THEME.muted, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
	})

	local search = create("TextBox", {
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		FontFace = FONTS.body,
		PlaceholderColor3 = THEME.muted,
		PlaceholderText = "Search toggles and settings",
		Position = UDim2.fromOffset(39, 0),
		Size = UDim2.new(1, -78, 1, 0),
		Text = "",
		TextColor3 = THEME.text,
		TextSize = textSize("body", 14),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = searchFrame,
	})

	local slash = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(20, 18),
		Parent = searchFrame,
	})

	style(slash, 5, THEME.buttonEdge)
	text(slash, "/", 11, "mono", THEME.muted, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	ui.search = search

	search.Focused:Connect(function()
		fadeColor(searchStroke, "Color", THEME.accentEdge)
	end)

	search.FocusLost:Connect(function()
		fadeColor(searchStroke, "Color", THEME.edge)
	end)

	local right = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(0, 34),
		Parent = header,
	})

	list(right, 16, true).HorizontalAlignment = Enum.HorizontalAlignment.Right

	---Give the search box whatever width the right side leaves.
	local function fitSearch()
		local used = right.AbsoluteSize.X / math.max(ui.windowScale.Scale, 0.01)

		searchFrame.Size = UDim2.new(1, -(20 + BRAND_WIDTH + 16 + used + 16 + 16), 0, 38)
	end

	right:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSearch)

	local stat = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 34),
		Visible = false,
		Parent = right,
	})

	pad(stat, 0, 4)

	local statLayout = list(stat, 0)

	statLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	statLayout.VerticalAlignment = Enum.VerticalAlignment.Center

	ui.stat = stat
	ui.statName = text(stat, "", 10, "medium", THEME.muted, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 12),
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	ui.statValue = text(stat, "", 17, "monoBold", THEME.gold, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 20),
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local status = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = THEME.field,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 30),
		Parent = right,
	})

	pill(status)
	pad(status, 0, 12)
	list(status, 7, true)
	ui.status = status
	ui.statusStroke = create("UIStroke", { Color = THEME.edge, Parent = status })
	ui.statusStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ui.statusDot = create("Frame", {
		BackgroundColor3 = THEME.faint,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(8, 8),
		Parent = status,
	})

	pill(ui.statusDot)
	ui.statusGlow = create("UIStroke", { Color = THEME.accent, Thickness = 3, Transparency = 1, Parent = ui.statusDot })
	ui.statusText = text(status, "Idle", 13, "medium", THEME.soft, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 30),
		TextTruncate = Enum.TextTruncate.None,
	})

	local controls = create("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 3,
		Size = UDim2.fromOffset(68, 32),
		Parent = right,
	})

	list(controls, 4, true)

	local minimizeButton = iconButton(controls, "minus", { LayoutOrder = 1, Size = UDim2.fromOffset(32, 32) })
	local closeButton = iconButton(controls, "x", { LayoutOrder = 2, Size = UDim2.fromOffset(32, 32) })

	minimizeButton:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8)
	closeButton:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8)

	minimizeButton.MouseButton1Click:Connect(function()
		ui.setMinimized(not ui.minimized)
	end)

	closeButton.MouseButton1Click:Connect(function()
		ui.setWindowVisible(false)
	end)

	-- Rail.
	local rail = create("Frame", {
		BackgroundColor3 = THEME.rail,
		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
		Size = UDim2.new(0, RAIL_WIDTH, 1, -HEADER_HEIGHT - FOOTER_HEIGHT),
		Parent = window,
	})

	glassy[rail] = 0
	create("Frame", {
		BackgroundColor3 = THEME.line,
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		Parent = rail,
	})

	ui.sectionHolder = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.new(1, -24, 0, 0),
		Parent = rail,
	})

	list(ui.sectionHolder, 0)

	ui.pinnedTabs = create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 1, -(14 + 54 + 6 + TAB_HEIGHT)),
		Size = UDim2.new(1, -24, 0, TAB_HEIGHT),
		Parent = rail,
	})

	list(ui.pinnedTabs, 0)

	local profile = create("Frame", {
		BackgroundColor3 = THEME.inset,
		Position = UDim2.new(0, 12, 1, -(14 + 54)),
		Size = UDim2.new(1, -24, 0, 54),
		Parent = rail,
	})

	style(profile, 10, THEME.line)

	local localPlayer = playersService.LocalPlayer
	local playerName = localPlayer and localPlayer.Name or "Player"
	local avatar = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = THEME.accentAvatar,
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		Parent = profile,
	})

	pill(avatar)

	-- The design's initials, like "CS" for ChillSato37: the capitals in the name, or its first two letters.
	local initials = string.gsub(playerName, "[^%u]", "")

	initials = #initials >= 2 and string.sub(initials, 1, 2) or string.upper(string.sub(playerName, 1, 2))

	text(avatar, initials, 13, "display", THEME.accent, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local nameSize, lineSize = textSize("medium", 13), textSize("body", 11)
	local nameTop = math.floor((54 - nameSize - lineSize + 4) / 2)

	text(profile, playerName, 13, "medium", THEME.text, {
		Position = UDim2.fromOffset(52, nameTop),
		Size = UDim2.new(1, -58, 0, nameSize),
	})
	ui.profileLine = text(profile, "", 11, "body", THEME.muted, {
		Position = UDim2.fromOffset(52, nameTop + nameSize - 4),
		Size = UDim2.new(1, -58, 0, lineSize),
	})

	-- Page area.
	ui.main = create("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(RAIL_WIDTH, HEADER_HEIGHT),
		Size = UDim2.new(1, -RAIL_WIDTH, 1, -HEADER_HEIGHT - FOOTER_HEIGHT),
		Parent = window,
	})

	-- Footer.
	local footer = create("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = THEME.header,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT),
		Parent = window,
	})

	glassy[footer] = 0
	create("Frame", {
		BackgroundColor3 = THEME.line,
		Size = UDim2.new(1, 0, 0, 1),
		Parent = footer,
	})

	local footerRow = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = footer,
	})

	pad(footerRow, 0, 16)
	list(footerRow, 14, true)

	local keyGroup = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 18),
		Parent = footerRow,
	})

	list(keyGroup, 4, true)

	local keyChip = create("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 16),
		Parent = keyGroup,
	})

	style(keyChip, 4, THEME.buttonEdge)
	pad(keyChip, 0, 5)
	ui.footerKey = text(keyChip, "RShift", 11, "mono", THEME.soft, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.new(0, 0, 1, 0),
		TextTruncate = Enum.TextTruncate.None,
	})
	text(keyGroup, "hide", 11, "body", THEME.muted, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Size = UDim2.new(0, 0, 1, 0),
		TextTruncate = Enum.TextTruncate.None,
	})
	ui.footerConfig = text(footerRow, "Config: none", 11, "body", THEME.muted, {
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		RichText = true,
		Size = UDim2.fromOffset(0, 18),
		TextTruncate = Enum.TextTruncate.None,
	})
	ui.footerRight = text(footer, "", 11, "body", THEME.muted, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(240, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	-- Resize grip in the bottom right corner.
	local grip = create("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -2, 1, -2),
		Size = UDim2.fromOffset(14, 14),
		Text = "",
		ZIndex = 5,
		Parent = window,
	})

	for _, offset in ipairs({ { 10, 10 }, { 10, 6 }, { 6, 10 }, { 10, 2 }, { 6, 6 }, { 2, 10 } }) do
		create("Frame", {
			BackgroundColor3 = THEME.faint,
			Position = UDim2.fromOffset(offset[1], offset[2]),
			Size = UDim2.fromOffset(2, 2),
			Parent = grip,
		})
	end

	-- Dragged tabs and cards ride above everything else in the window.
	ui.dragLayer = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = window,
	})

	-- Floating cards live outside the window so they stay up while it is hidden.
	ui.popLayer = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
		Parent = screenGui,
	})

	local reopen = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = THEME.window,
		Position = UDim2.fromOffset(-200, 20),
		Size = UDim2.fromOffset(170, 40),
		Text = "",
		Visible = false,
		ZIndex = 6,
		Parent = screenGui,
	})

	style(reopen, 10, THEME.edge)
	hover(reopen, THEME.window, THEME.card)
	addPress(reopen)
	icon(reopen, "gem", 18, THEME.accent, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
	})
	text(reopen, caps(title), 13, "display", THEME.text, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 38, 0.5, 0),
		Size = UDim2.new(1, -46, 0, 18),
	})

	reopen.MouseButton1Click:Connect(function()
		ui.setWindowVisible(true)
	end)

	---Show or hide the window. Floating cards stay where they are.
	---@param visible boolean
	function ui.setWindowVisible(visible)
		if ui.windowShown == visible then
			return
		end

		ui.windowShown = visible

		if visible then
			window.Visible = true
			ui.windowScale.Scale = ui.scale * 0.94
			tween(ui.windowScale, { Scale = ui.scale }, 0.34, Enum.EasingStyle.Back)
			tween(reopen, { Position = UDim2.fromOffset(-200, 20) }, 0.2)

			task.delay(0.2, function()
				if ui.windowShown then
					reopen.Visible = false
				end
			end)
		else
			tween(ui.windowScale, { Scale = ui.scale * 0.92 }, 0.14)
			reopen.Visible = true
			tween(reopen, { Position = UDim2.fromOffset(20, 20) }, 0.36, Enum.EasingStyle.Back)

			task.delay(0.14, function()
				if not ui.windowShown then
					window.Visible = false
				end
			end)
		end
	end

	---Hide or show everything, including floating cards.
	local function toggleEverything()
		local shown = ui.windowShown or ui.popLayer.Visible

		ui.popLayer.Visible = not shown
		ui.setWindowVisible(not shown)

		if shown then
			reopen.Visible = false
		end
	end

	---Resize the window within the allowed limits.
	---@param width number
	---@param height number
	function ui.setWindowSize(width, height)
		local maxWidth = math.max(MIN_WINDOW_SIZE.X, ui.viewport.X / ui.scale)
		local maxHeight = math.max(MIN_WINDOW_SIZE.Y, ui.viewport.Y / ui.scale)

		settings.width = math.clamp(math.floor(width), MIN_WINDOW_SIZE.X, maxWidth)
		settings.height = math.clamp(math.floor(height), MIN_WINDOW_SIZE.Y, maxHeight)

		if not ui.minimized then
			window.Size = UDim2.fromOffset(settings.width, settings.height)
		end

		if ui.sizeLabel then
			ui.sizeLabel.Text = string.format("%d × %d", settings.width, settings.height)
		end
	end

	---Fold the window down to its header, or open it again.
	---@param minimized boolean
	function ui.setMinimized(minimized)
		ui.minimized = minimized
		grip.Visible = not minimized
		tween(window, { Size = UDim2.fromOffset(settings.width, minimized and HEADER_HEIGHT or settings.height) }, 0.32)
	end

	header.InputBegan:Connect(function(input)
		if not isPress(input) or pointer.drag or search:IsFocused() then
			return
		end

		local start = inputPosition(input)
		local origin = window.Position

		pointer.drag = {
			move = function(position)
				local delta = position - start
				local viewport = ui.viewport
				local halfHeight = window.AbsoluteSize.Y / 2
				local x = math.clamp(origin.X.Offset + delta.X, -viewport.X / 2, viewport.X / 2)
				local topLimit = math.min(halfHeight - viewport.Y / 2, 0)
				local y = math.clamp(origin.Y.Offset + delta.Y, topLimit, math.max(topLimit, viewport.Y / 2))

				window.Position = UDim2.new(0.5, x, 0.5, y)
			end,
			finish = function() end,
		}
	end)

	grip.InputBegan:Connect(function(input)
		if not isPress(input) or pointer.drag then
			return
		end

		local start = inputPosition(input)
		local startWidth, startHeight = settings.width, settings.height
		local startPosition = window.Position

		pointer.drag = {
			move = function(position)
				local delta = position - start

				ui.setWindowSize(startWidth + delta.X / ui.scale, startHeight + delta.Y / ui.scale)

				-- The window is centered on its position, so move it to keep the top-left corner still.
				window.Position = startPosition
					+ UDim2.fromOffset(
						(settings.width - startWidth) * ui.scale / 2,
						(settings.height - startHeight) * ui.scale / 2
					)
			end,
			finish = function()
				saveLayoutSoon()
			end,
		}
	end)

	search:GetPropertyChangedSignal("Text"):Connect(function()
		local query = string.lower(search.Text)
		local firstMatch = nil

		for _, row in ipairs(searchRows) do
			local matches = query == "" or string.find(row.text, query, 1, true) ~= nil

			row.frame.Visible = matches
			firstMatch = firstMatch or (matches and query ~= "" and row.page)
		end

		if firstMatch then
			showPage(firstMatch.name)
		end
	end)

	connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
		ui.viewport = getScreenArea()
		ui.scale = computeScale()
		ui.windowScale.Scale = ui.scale
		ui.setWindowSize(settings.width, settings.height)
		stretchSoon(currentPage)

		for _, card in pairs(cards) do
			if card.pop then
				card.pop.scale.Scale = ui.scale
			end
		end
	end)

	connect(userInputService.InputChanged, function(input)
		if not isMove(input) then
			return
		end

		local position = inputPosition(input)
		local pending = pointer.pending

		pointer.position = position

		if pending and (position - pending.start).Magnitude >= DRAG_THRESHOLD then
			pointer.pending = nil
			pointer.drag = pending.handlers.begin and pending.handlers.begin(position, pending.start) or nil
		end

		if pointer.drag then
			pointer.drag.move(position)
		end
	end)

	connect(userInputService.InputEnded, function(input)
		if not isPress(input) then
			return
		end

		local pending, drag = pointer.pending, pointer.drag

		pointer.pending, pointer.drag = nil, nil

		if pending and pending.handlers.click then
			safeCall("Click", pending.handlers.click)
		end

		if drag then
			safeCall("Drop", drag.finish, inputPosition(input))
		end
	end)

	connect(userInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		if ui.capturingKey then
			ui.capturingKey = false

			-- Escape cancels, so the hide key can't be set to the game menu key.
			if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown then
				settings.key = input.KeyCode.Name
			end

			refreshSettings()
		elseif not processed and input.KeyCode.Name == settings.key then
			toggleEverything()
		elseif not processed and input.KeyCode == Enum.KeyCode.Slash and ui.windowShown then
			task.defer(function()
				search:CaptureFocus()
			end)
		end
	end)

	task.defer(fitSearch)
end

---Show a status in the header pill. Active lights it up and makes the dot glow.
---@param value string
---@param active boolean
function Window:SetStatus(value, active)
	setText(ui.statusText, value)

	if ui.statusActive == active then
		return
	end

	ui.statusActive = active
	fadeColor(ui.status, "BackgroundColor3", active and THEME.accentBg or THEME.field, 0.3)
	fadeColor(ui.statusStroke, "Color", active and THEME.accentEdge or THEME.edge, 0.3)
	fadeColor(ui.statusText, "TextColor3", active and THEME.accentText or THEME.soft, 0.3)
	fadeColor(ui.statusDot, "BackgroundColor3", active and THEME.accent or THEME.faint, 0.3)

	if ui.pulse then
		ui.pulse:Cancel()
		ui.pulse = nil
	end

	ui.statusGlow.Transparency = 1

	if active then
		local info = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

		ui.statusGlow.Transparency = 0.55
		ui.pulse = tweenService:Create(ui.statusGlow, info, { Transparency = 0.9 })
		ui.pulse:Play()
	end
end

---Show a named number in the header, such as cash.
---@param name string
---@param value string
function Window:SetStat(name, value)
	ui.stat.Visible = true
	setText(ui.statName, caps(name))
	setText(ui.statValue, value)
end

---Set the second line of the profile card in the rail.
---@param value string
function Window:SetProfile(value)
	setText(ui.profileLine, value)
end

---Check whether a page is on screen.
---@param name string
---@return boolean
function Window:IsPageVisible(name)
	return ui.windowShown and not ui.minimized and currentPage ~= nil and currentPage.name == name
end

---Turn every toggle off.
function Window:DisableAll()
	for key in pairs(toggleKeys) do
		setToggle(key, false)
	end
end

---Set a toggle from the script, updating every row bound to it.
---@param key string
---@param enabled boolean
function Window:SetToggle(key, enabled)
	setToggle(key, enabled)
end

---Open a page by name.
---@param name string
function Window:ShowPage(name)
	showPage(name)
end

---Finish building: add Settings, restore the saved layout, open the first tab and load the autoload config.
---Call this last. Returns the name of the config it loaded, if any.
---@return string?
function Window:Ready()
	buildSettings(self)

	if Library.settings.font ~= "Titillium" or Library.settings.fontScale ~= 100 then
		queueApplyText()
	end
	defaultLayout = captureLayout()

	local saved = readJson(paths.layout)

	if saved then
		applyLayout(saved)
	end

	refreshSettings()
	refreshConfigList()

	for _, section in ipairs(sectionList) do
		local first = listSlots(section)[1]

		for _, page in ipairs(pageList) do
			if page.tab.slot == first and not currentPage then
				showPage(page.name)
			end
		end
	end

	updateBadges()
	tween(ui.windowScale, { Scale = ui.scale }, 0.38, Enum.EasingStyle.Back)

	local autoload = getAutoload()

	if autoload and loadConfig(autoload) then
		refreshConfigList()

		return autoload
	end

	refreshFooter()

	return nil
end

---Remove the window and stop everything. Calls Library.onUnload once.
function Window:Destroy()
	if not Library.running then
		return
	end

	Library.running = false
	pointer.pending, pointer.drag = nil, nil

	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end

	table.clear(connections)

	if ui.pulse then
		ui.pulse:Cancel()
	end

	if screenGui then
		screenGui:Destroy()
		screenGui = nil
	end

	safeCall("onUnload", Library.onUnload)
end

---Create the window. Only one window per loaded copy of the library.
---@param options table? title, subtitle, configFolder, toggles, settings, theme, look, key
---@return table
function Library.new(options)
	options = options or {}

	local folder = options.configFolder or "DeepVein"

	paths.folder = folder
	paths.configs = folder .. "/configs"
	paths.autoload = folder .. "/autoload.txt"
	paths.layout = folder .. "/layout.json"

	-- Scripts can pass their own tables, so their loops read values without going through the library.
	Library.toggles = options.toggles or Library.toggles
	Library.settings = options.settings or Library.settings

	local settings = Library.settings

	settings.theme = THEMES[settings.theme] and settings.theme
		or (THEMES[options.theme] and options.theme or "Obsidian")
	settings.look = LOOKS[settings.look] and settings.look or (LOOKS[options.look] and options.look or "Soft")
	settings.key = type(settings.key) == "string" and settings.key or options.key or "RightShift"
	settings.font = FONT_ENUMS[settings.font] and settings.font or "Titillium"
	settings.fontScale = type(settings.fontScale) == "number" and settings.fontScale or 100
	settings.width = DEFAULT_SIZE.X
	settings.height = DEFAULT_SIZE.Y
	Library.running = true

	buildWindow(options)

	return setmetatable({}, Window)
end

-- Shared helpers for scripts.
Library.setText = setText
-- redraws every control from Library.toggles / Library.settings, for values a script changed itself
Library.repaint = repaintAll
Library.setBar = setBar
Library.setColor = setColor
Library.fadeColor = fadeColor
Library.caps = caps
Library.theme = THEME
Library.fonts = FONTS

-- Re-apply Library.settings.font and Library.settings.fontScale after a script changes them.
Library.applyText = queueApplyText

---Get a theme color as a hex string, for rich text.
---@param token string
---@return string
function Library.hex(token)
	return hexOf(token)
end

Library.helpers = {
	create = create,
	text = text,
	icon = icon,
	style = style,
	tween = tween,
	hover = hover,
	addPress = addPress,
	textSize = textSize,
}

-- Return Library module.
return Library
end)()

local __bundleModules = {}
local __bundleCache = {}

local function __bundleRequire(id)
	local cached = __bundleCache[id]
	if cached ~= nil then
		return cached
	end
	local loader = __bundleModules[id]
	if loader == nil then
		error("bundle: no module " .. id, 2)
	end
	local result = loader()
	__bundleCache[id] = result
	return result
end

__bundleCache["@deepvein"] = DeepVein

__bundleModules["games/animecrossover/animecrossover"] = function()
--!strict
-- Anime Crossover Defense:RE (tower defense), universe 5954484868: lobby 17399149936, matches 17399170300. the
-- standalone build of interestng/sottoro game/animecrossover: every module here is a copy of that one, and this
-- entry differs only in what it leaves out (sottoro's Performance box) and in what a teleport re-runs (the
-- published file). checked live 2026-11-28

local autoplayModule = __bundleRequire("games/animecrossover/autoplay/engine")
local automationModule = __bundleRequire("games/animecrossover/run/automation")
local debugLog = __bundleRequire("games/animecrossover/debug")
local joinerModule = __bundleRequire("games/animecrossover/lobby/joiner")
local match = __bundleRequire("games/animecrossover/match")
local panel = __bundleRequire("games/animecrossover/macro/panel")
local sottoro = __bundleRequire("sottoro")
local summonModule = __bundleRequire("games/animecrossover/lobby/summon")
local unitsModule = __bundleRequire("games/animecrossover/run/units")
local webhookModule = __bundleRequire("games/animecrossover/run/webhook")
local world = __bundleRequire("games/animecrossover/world")

-- the published file, run again in the next server after every lobby <-> match teleport
sottoro.SOURCE =
	'loadstring(game:HttpGet("https://raw.githubusercontent.com/TrickyAH/Scripts/main/anime_crossover_defense.lua"))()'

local hub = sottoro.init({
	manifest = {
		name = "Anime Crossover Defense",
		status = "beta",
		changelog = {
			{
				version = "0.2.0",
				changes = {
					"auto join raids, elemental caverns, the challenge rift, daily and weekly challenges, chaos boss and the infinity leaderboard (untested)",
					"stage macros for every mode, challenge rift macros per map",
					"auto summon with wanted units, a reserve and a cap, and going back to the lobby when one is on the banner (untested)",
					"Discord webhook for stage results and summon hits (untested)",
					"autoplay: places your hotbar around the enemy path by path percent, distance, coverage and priority, and upgrades by priority, path and cap (untested)",
					"auto ability: the game's auto ultimate on every placed unit (untested)",
					"fewer options: most settings are now fixed defaults; Join is one list plus a difficulty",
				},
			},
			{
				version = "0.1.0",
				changes = {
					"auto join story: a picked stage, or story progression up to a difficulty",
					"macro record and play by wave, wave timing, money or time, stage macros, import and export",
					"auto start, auto skip waves, next stage, replay or lobby when the run ends",
				},
			},
		},
	},
	tabs = {
		{ name = "Join", icon = "log-in" },
		{ name = "Macro", icon = "clapperboard" },
		{ name = "Autoplay", icon = "bot" },
		{ name = "Run", icon = "flag" },
		{ name = "Summon", icon = "sparkles" },
		{ name = "Webhook", icon = "send" },
		{ name = "Player", icon = "user" },
	},
})

local ui = hub.ui
local currentMatch = if world.isMatch() then match.new() else nil
local folder = ui:folder()

local function ready(fn: () -> ())
	ui:onReady(fn)
end

-- built further down; auto join waits while it summons, and the run end asks it about the lobby
local summons: summonModule.Summon

local alerts = webhookModule.build(ui:groupbox("Webhook", "left", "Discord", "send"), {
	match = currentMatch,
	notify = hub.notify,
})

local join = joinerModule.build({
	join = ui:groupbox("Join", "left", "Auto join", "log-in"),
	status = ui:groupbox("Join", "right", "Status", "activity"),
}, {
	jobs = hub.jobs,
	notify = hub.notify,
	ready = ready,
	busy = function(): boolean
		return summons ~= nil and summons.busy()
	end,
})

local macros = panel.build({
	ui = ui,
	jobs = hub.jobs,
	notify = hub.notify,
	match = currentMatch,
	folder = folder,
})

local autoplay = autoplayModule.build({
	ui = ui,
	jobs = hub.jobs,
	notify = hub.notify,
	match = currentMatch,
	folder = folder,
	macroPlaying = macros.playing,
})

local run = automationModule.build({
	start = ui:groupbox("Run", "left", "Run", "flag"),
}, {
	jobs = hub.jobs,
	notify = hub.notify,
	ready = ready,
	match = currentMatch,
	wantsLobby = function(): boolean
		return summons ~= nil and summons.wantsLobby()
	end,
})

local unitControls = unitsModule.build({
	ability = ui:groupbox("Run", "right", "Abilities", "zap"),
}, {
	jobs = hub.jobs,
	match = currentMatch,
})

summons = summonModule.build({
	run = ui:groupbox("Summon", "left", "Auto summon", "sparkles"),
	wanted = ui:groupbox("Summon", "right", "Wanted units", "target"),
	banner = ui:groupbox("Summon", "right", "Banner now", "image"),
}, {
	jobs = hub.jobs,
	notify = hub.notify,
	ready = ready,
	folder = folder,
	alert = alerts.summonHit,
})

ui:sessionPanel("Player", "left")

-- the log testers paste back (debug.luau): playback, recordings, auto join and summon, run results and errors
debugLog.start(folder, "0.2.0")
if currentMatch then
	currentMatch:onEnd(function(result)
		debugLog.log("run", if result.won then "the run was won" else "the run was lost")
	end)
end
local debugBox = ui:groupbox("Player", "right", "Debug log", "bug")
debugBox:label("Testing? Press Copy debug log and send what it copied to the developer.", true)
debugBox:button("Copy debug log", function()
	local text = debugLog.text()
	if sottoro.capability.get().clipboard(text) then
		hub.notify("Debug log", "Copied " .. #string.split(text, "\n") .. " lines")
	else
		hub.notify("Debug log", "No clipboard here; the file is " .. folder .. "/debug.log")
	end
end)
debugBox:button("Clear debug log", function()
	debugLog.clear()
	hub.notify("Debug log", "Cleared")
end)

hub.maid:add(function()
	debugLog.stop()
	for _, object in { join, macros, autoplay, run, unitControls, summons, alerts } :: { any } do
		pcall(object.destroy, object)
	end
	if currentMatch then
		currentMatch:destroy()
	end
end)

ui:onReady(function()
	pcall(sottoro.reexec.queue, hub.capabilities.teleportQueue)
end)

ui:finish()

return hub
end

__bundleModules["games/animecrossover/world"] = function()
--!strict
-- every handle into Anime Crossover Defense:RE (universe 5954484868, Fish Bean Studio): lobby 17399149936,
-- matches in 17399170300 ("Play Level"). plain RemoteEvents / RemoteFunctions under ReplicatedStorage, no network
-- library. call shapes below are the game's own call sites (UnitGameplayActions, PlayContext, TeleportRoomContext,
-- EndOfGame, StartNextWaveContext), each checked live on 2026-11-28, place version 512 (lobby)
--
-- never touched: DevProducts.*, Settings.Surrender, the Studio-only UnitBenchmarkRemote

local sottoro = __bundleRequire("sottoro")

local guard = sottoro.guard
local services = sottoro.services

local world = {}

world.LOBBY_PLACE = 17399149936
world.MATCH_PLACE = 17399170300

local ReplicatedStorage = services.get("ReplicatedStorage")

local cache: { [string]: any } = {}

local function find(path: { string }): Instance?
	local node: Instance? = ReplicatedStorage
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local function module(name: string, path: { string }): any?
	if cache[name] ~= nil then
		return cache[name]
	end
	local node = find(path)
	if not node then
		return nil
	end
	local ok, result = guard.callNow(require, node)
	if ok and type(result) == "table" then
		cache[name] = result
		return result
	end
	return nil
end

local function remote(path: { string }): any?
	return find(path)
end

local function valueOf(parent: Instance?, name: string): any
	local node = parent and parent:FindFirstChild(name)
	return node and (node :: any).Value
end

function world.localPlayer(): Player
	return services.get("Players").LocalPlayer
end

function world.isLobby(): boolean
	return game.PlaceId == world.LOBBY_PLACE
end

function world.isMatch(): boolean
	return game.PlaceId == world.MATCH_PLACE
end

function world.stageInfo(): any?
	return module("StageInfo", { "ModuleScripts", "StageInfo" })
end

function world.unitInfo(): any?
	return module("UnitInfo", { "ModuleScripts", "UnitInfo" })
end

function world.root(): BasePart?
	local character = world.localPlayer().Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- lobby ------------------------------------------------------------------------------------------------------

type Stage = {
	world: string,
	stage: string,
	id: string,
	name: string,
	worldName: string,
	worldNumber: number,
	-- 1..3 story, 4 is the infinite stage
	number: number,
	infinite: boolean,
}

-- StageInfo.Story[WorldN].Stages[StageN] = { StageID, Name, StageType, ... }, World1..World7 with 3 story stages
-- and an infinite Stage4 each. sorted world then stage
function world.storyStages(): { Stage }
	local info = world.stageInfo()
	local out: { Stage } = {}
	if not info or type(info.Story) ~= "table" then
		return out
	end
	for worldKey, worldData in info.Story do
		if type(worldData) == "table" and type(worldData.Stages) == "table" then
			for stageKey, stage in worldData.Stages do
				if type(stage) == "table" and type(stage.StageID) == "string" then
					table.insert(out, {
						world = worldKey,
						stage = stageKey,
						id = stage.StageID,
						name = tostring(stage.Name or stage.StageID),
						worldName = tostring(worldData.Name or worldKey),
						worldNumber = tonumber(worldData.WorldNumber) or tonumber(string.match(worldKey, "%d+")) or 0,
						number = tonumber(string.match(stageKey, "%d+")) or 0,
						infinite = stage.Infinity == true or stage.StageType == "Infinity",
					})
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.worldNumber ~= b.worldNumber then
			return a.worldNumber < b.worldNumber
		end
		return a.number < b.number
	end)
	return out
end

-- StageInfo.StageIDs[stageId] = the stage's table (Name, StageType, ...), for every mode's stages
function world.stageById(stageId: string): { name: string, kind: string }?
	local info = world.stageInfo()
	local stage = info and type(info.StageIDs) == "table" and info.StageIDs[stageId]
	if type(stage) ~= "table" then
		return nil
	end
	return { name = tostring(stage.Name or stageId), kind = tostring(stage.StageType or "?") }
end

-- ModuleScripts.ChallengeRift's map list (its getMapFromSeed picks one per floor), copied 2026-11-28
world.RIFT_STAGE = "c01s01"
world.RIFT_MAPS = {
	"World1Level1",
	"World1Level2",
	"World1Level3",
	"World2Level1",
	"World2Level2",
	"World2Level3",
	"World3Level1",
	"World3Level2",
	"World3Level3",
	"World4Level1",
	"World4Level2",
	"World4Level3",
	"World5Level1",
	"World5Level2",
	"World5Level3",
}

-- what a stage macro is bound under: the stage id, or for the challenge rift the rift plus this floor's map
-- (GameRules.MapName)
function world.bindingKey(): string?
	local stageId = world.stageId()
	if stageId == world.RIFT_STAGE then
		local map = world.gameRule("MapName")
		if type(map) == "string" and map ~= "" then
			return stageId .. "@" .. map
		end
	end
	return stageId
end

-- every stage id StageInfo knows, with its name and type, for the stage macro picker
function world.allStages(): { { id: string, name: string, kind: string } }
	local info = world.stageInfo()
	local out = {}
	if not info or type(info.StageIDs) ~= "table" then
		return out
	end
	for id, stage in info.StageIDs do
		if type(id) == "string" and type(stage) == "table" then
			table.insert(out, { id = id, name = tostring(stage.Name or id), kind = tostring(stage.StageType or "?") })
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

-- DIFFICULTY_PROGRESSION.Story.Order: Normal, Hard, Extreme, Nightmare (Nightmare needs the commander line)
function world.difficulties(): { string }
	local info = world.stageInfo()
	local order = info
		and info.DIFFICULTY_PROGRESSION
		and info.DIFFICULTY_PROGRESSION.Story
		and info.DIFFICULTY_PROGRESSION.Story.Order
	if type(order) == "table" then
		return table.clone(order)
	end
	return { "Normal", "Hard", "Extreme", "Nightmare" }
end

-- PlayContext:36 GivePlayerData:InvokeServer("StoryDiffCleared") -> { [stageId] = highest difficulty cleared }
function world.storyCleared(): { [string]: string }?
	local fn = remote({ "RemoteFunctions", "GivePlayerData" })
	if not fn then
		return nil
	end
	local ok, answer = guard.call(fn.InvokeServer, fn, "StoryDiffCleared")
	if not ok then
		return nil
	end
	return if type(answer) == "table" then answer else {}
end

-- the player's chamber (an ObjectValue the server sets once the room's hitbox is touched)
local function chamberValue(): ObjectValue?
	local holder = world.localPlayer():FindFirstChild("TeleportValue")
	local value = holder and holder:FindFirstChild("Chamber")
	return if value and value:IsA("ObjectValue") then value else nil
end

function world.chamber(): Instance?
	local value = chamberValue()
	return value and value.Value
end

-- Workspace.TeleportRoomStory.Teleporters.Story: 8 rooms, each with Values.ChamberStatus (0 free, 1 owned,
-- 2 stage picked), Values.OwnerName and a HitBox part
function world.freeStoryRoom(): Instance?
	return world.freeRoom("TeleportRoomStory", "Story")
end

-- the same rooms exist per mode, 8 each: TeleportRoomRaid.Teleporters.Raid, TeleportRoomEleCaverns.Teleporters
-- .EleCaverns, TeleportRoomArtifactRift.Teleporters.ArtifactRift (mapped 2026-11-28, only Story entered live)
function world.freeRoom(hubName: string, folderName: string): Instance?
	local hub = workspace:FindFirstChild(hubName)
	local teleporters = hub and hub:FindFirstChild("Teleporters")
	local rooms = teleporters and teleporters:FindFirstChild(folderName)
	if not rooms then
		return nil
	end
	for _, room in rooms:GetChildren() do
		local values = room:FindFirstChild("Values")
		if
			values
			and room:FindFirstChild("HitBox")
			and valueOf(values, "ChamberStatus") == 0
			and valueOf(values, "OwnerName") == ""
		then
			return room
		end
	end
	return nil
end

-- the room flow, verified live 2026-11-28 on w01s01 Normal: standing on a free room's HitBox makes the server
-- set TeleportValue.Chamber (and fire EnterChamber), SelectStage(world, stage, stageId, difficulty) sets
-- ChamberStatus 2, StartTeleport() sends the party. SelectStage without a room is ignored silently
function world.enterRoom(room: Instance): boolean
	local root = world.root()
	local hitbox = room:FindFirstChild("HitBox")
	if not root or not hitbox or not hitbox:IsA("BasePart") then
		return false
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = hitbox.CFrame
	return true
end

function world.selectStage(stage: Stage, difficulty: string): boolean
	local event = remote({ "RemoteEvents", "Teleporters", "SelectStage" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, stage.world, stage.stage, stage.id, difficulty))
end

-- RaidPlayContext:91 SelectRaid(stageId, difficulty) in a raid room. NOT live tested (raids need level 20)
function world.selectRaid(stageId: string, difficulty: string): boolean
	local event = remote({ "RemoteEvents", "Teleporters", "SelectRaid" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, stageId, difficulty))
end

-- ElementalCavernsContext:20 SelectEleCavern(element, difficulty) in a cavern room. NOT live tested (level 10)
function world.selectCavern(element: string, difficulty: string): boolean
	local event = remote({ "RemoteEvents", "Teleporters", "SelectEleCavern" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, element, difficulty))
end

function world.startTeleport(): boolean
	local event = remote({ "RemoteEvents", "Teleporters", "StartTeleport" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event))
end

-- TeleportRoomContext:314 ExitChamber:InvokeServer() -> ok, position to stand on
function world.exitRoom(): boolean
	local fn = remote({ "RemoteFunctions", "Teleporters", "ExitChamber" })
	if not fn then
		return false
	end
	local ok, left, position = guard.call(fn.InvokeServer, fn)
	if ok and left and typeof(position) == "Vector3" then
		local root = world.root()
		if root then
			root.CFrame = CFrame.new(position)
		end
		pcall(function()
			world.localPlayer().CameraMinZoomDistance = 0
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end)
	end
	return ok and left == true
end

function world.roomStatus(room: Instance): (number?, string?)
	local values = room:FindFirstChild("Values")
	return valueOf(values, "ChamberStatus"), valueOf(values, "StageID")
end

-- other modes ----------------------------------------------------------------------------------------------------
-- mapped from the client on 2026-11-28 (place version 512). the test account was level 1, under every one of
-- these modes' gates, so none of this is live tested: PlayerLevelRequirements has Raid 20, ElementalCaverns 10,
-- ChallengeRift 10, DailyChallenge 25

function world.playerLevel(): number
	return tonumber(valueOf(world.localPlayer(), "Level")) or 0
end

world.LEVEL_GATES = { Raid = 20, ElementalCaverns = 10, ChallengeRift = 10, DailyChallenge = 25 }

type Raid = { id: string, name: string }

-- StageInfo.Raids[raidId] = { StageID, Name, ... }: raid001 Double Dungeon, raid002 Hell Dimension
function world.raids(): { Raid }
	local info = world.stageInfo()
	local out: { Raid } = {}
	if not info or type(info.Raids) ~= "table" then
		return out
	end
	for key, raid in info.Raids do
		if type(raid) == "table" then
			table.insert(out, { id = tostring(raid.StageID or key), name = tostring(raid.Name or key) })
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

function world.raidDifficulties(): { string }
	local info = world.stageInfo()
	local order = info
		and info.DIFFICULTY_PROGRESSION
		and info.DIFFICULTY_PROGRESSION.Raid
		and info.DIFFICULTY_PROGRESSION.Raid.Order
	return if type(order) == "table" then table.clone(order) else { "Normal", "Hard", "Extreme", "Hell" }
end

-- ReplicatedInfo.Gamemodes.RaidOpen: raids only run while it is true
function world.raidOpen(): boolean
	local info = ReplicatedStorage:FindFirstChild("ReplicatedInfo")
	local modes = info and info:FindFirstChild("Gamemodes")
	return valueOf(modes, "RaidOpen") == true
end

local function cavernsInfo(): any?
	return module("ElementalCavernsInfo", { "ModuleScriptsRojo", "ElementalCavernsInfo" })
end

-- ElementalCavernsInfo.elementOrder / difficultyOrder: Fire .. Spirit, Normal / Hard / Nightmare
function world.cavernElements(): { string }
	local info = cavernsInfo()
	return if info and type(info.elementOrder) == "table" then table.clone(info.elementOrder) else {}
end

function world.cavernDifficulties(): { string }
	local info = cavernsInfo()
	return if info and type(info.difficultyOrder) == "table"
		then table.clone(info.difficultyOrder)
		else { "Normal", "Hard", "Nightmare" }
end

-- ChallengeRiftContext:44 ChallengeRiftShared.Remotes.GetStateRF() -> { ReachedFloor, SelectedFloor, Claimed }
function world.riftState(): any?
	local fn = remote({ "ChallengeRiftShared", "Remotes", "GetStateRF" })
	if not fn then
		return nil
	end
	local ok, state = guard.call(fn.InvokeServer, fn)
	return if ok and type(state) == "table" then state else nil
end

-- ChallengeRift UI:395 Teleporters.ChallengeRiftTP(floor), sent from anywhere, for a floor up to ReachedFloor
function world.enterRift(floor: number): boolean
	local event = remote({ "RemoteEvents", "Teleporters", "ChallengeRiftTP" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, floor))
end

-- ChaosBossClientFacade:27 ChaosBossGamemodeRE("start_game")
function world.startChaosBoss(): boolean
	local event = remote({ "RemoteEvents", "ChaosBossGamemode", "ChaosBossGamemodeRE" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, "start_game"))
end

-- InfLeaderboardsClientInterface:381 InfLeaderboardsRE("start_game", "Solo") (the board's Play button)
function world.startInfinityBoard(): boolean
	local event = remote({ "RemoteEvents", "InfLeaderboards", "InfLeaderboardsRE" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, "start_game", "Solo"))
end

-- DailyChallenge_Context:136 PartyActionRE("Create", "Daily" | "Weekly"), then the party's Start button sends
-- PartyActionRE("Start"); a party of one plays solo
function world.challengeParty(action: string, ...: any): boolean
	local event = remote({ "DailyChallengeShared", "Remotes", "PartyActionRE" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, action, ...))
end

-- banners and summons ----------------------------------------------------------------------------------------------

type Banner = { name: string, units: { string }, price: number, currency: string, max: number }

-- ReplicatedInfo.Banners.<name>: Units.Unit1..4 (unit ids), Price, Currency ("Gems" / "Ethereal Coins"),
-- MaxSummon. Banner1 (the standard banner) rotates every hour (ReplicatedInfo.Time.TimeLeft.HourLeft) and the
-- server fires Time.UpdBanner. checked live 2026-11-28 in the lobby
function world.banners(): { [string]: Banner }
	local out: { [string]: Banner } = {}
	local info = ReplicatedStorage:FindFirstChild("ReplicatedInfo")
	local folder = info and info:FindFirstChild("Banners")
	if not folder then
		return out
	end
	for _, banner in folder:GetChildren() do
		local units = {}
		local unitsFolder = banner:FindFirstChild("Units")
		if unitsFolder then
			for index = 1, 8 do
				local id = valueOf(unitsFolder, "Unit" .. index)
				if type(id) == "string" and id ~= "" then
					table.insert(units, id)
				end
			end
		end
		out[banner.Name] = {
			name = banner.Name,
			units = units,
			price = tonumber(valueOf(banner, "Price")) or 0,
			currency = tostring(valueOf(banner, "Currency") or "Gems"),
			max = tonumber(valueOf(banner, "MaxSummon")) or 10,
		}
	end
	return out
end

-- GivePlayerData("Currencies") -> { Gems, ["Ethereal Coins"], ["Star Shards"], ... } (Gems 100 live)
function world.currencies(): { [string]: number }?
	local fn = remote({ "RemoteFunctions", "GivePlayerData" })
	if not fn then
		return nil
	end
	local ok, answer = guard.call(fn.InvokeServer, fn, "Currencies")
	return if ok and type(answer) == "table" then answer else nil
end

-- SummonAnimation:1231 InventoryRemoteFunctions.Summon(bannerName, amount) -> (results, message, _). results is
-- { ["1"] = { ID = "u004001s0", ... }, ... }; a refusal is nil and a message ("Not enough Gems!"). the game's
-- own buttons send 1 or up to MaxSummon. NOT live tested: it spends gems
function world.summon(bannerName: string, amount: number): ({ string }?, string?)
	local fn = remote({ "RemoteFunctions", "InventoryRemoteFunctions", "Summon" })
	if not fn then
		return nil, "no summon remote"
	end
	local ok, results, message = guard.call(fn.InvokeServer, fn, bannerName, amount)
	if not ok then
		return nil, tostring(results)
	end
	if type(results) ~= "table" then
		return nil, tostring(message or "refused")
	end
	local ids = {}
	for _, unit in results do
		if type(unit) == "table" and type(unit.ID) == "string" then
			-- the first 7 characters are the unit, the rest its shiny id
			table.insert(ids, string.sub(unit.ID, 1, 7))
		end
	end
	return ids, nil
end

function world.unitName(unitId: string): string
	local info = world.unitInfo()
	local unit = info and info[unitId]
	return if type(unit) == "table" and type(unit.Name) == "string" then unit.Name else unitId
end

function world.unitRarity(unitId: string): string?
	local info = world.unitInfo()
	local unit = info and info[unitId]
	return if type(unit) == "table" and type(unit.Rarity) == "string" then unit.Rarity else nil
end

-- every summonable-looking unit id (u + 6 digits) with its name, for pickers
function world.allUnits(): { { id: string, name: string, rarity: string? } }
	local info = world.unitInfo()
	local out = {}
	if type(info) ~= "table" then
		return out
	end
	for id, unit in info do
		if type(id) == "string" and string.match(id, "^u%d%d%d%d%d%d$") and type(unit) == "table" then
			table.insert(out, { id = id, name = tostring(unit.Name or id), rarity = unit.Rarity })
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

function world.itemName(itemId: string): string
	local info = module("ItemInfo", { "ModuleScripts", "ItemInfo" })
	local items = info and info.Items
	local item = type(items) == "table" and items[itemId]
	return if type(item) == "table" and type(item.Name) == "string" then item.Name else itemId
end

-- match state ------------------------------------------------------------------------------------------------

local function gameRules(): Instance?
	return find({ "ReplicatedInfoFolder", "GameRules" })
end

function world.gameRule(name: string): any
	return valueOf(gameRules(), name)
end

function world.wave(): number
	local rules = gameRules()
	return tonumber(valueOf(rules and rules:FindFirstChild("TotalWaves"), "CurrentWave")) or 0
end

function world.totalWaves(): number
	return tonumber(valueOf(gameRules(), "TotalWaves")) or 0
end

function world.lives(): number
	local rules = gameRules()
	return tonumber(valueOf(rules and rules:FindFirstChild("TotalLives"), "CurrentLives")) or 0
end

function world.stageId(): string?
	local id = valueOf(gameRules(), "StageID")
	return if type(id) == "string" and id ~= "" then id else nil
end

function world.gamemode(): string?
	local mode = valueOf(gameRules(), "Gamemode")
	return if type(mode) == "string" then mode else nil
end

function world.difficulty(): string?
	local rules = gameRules()
	local value = valueOf(rules and rules:FindFirstChild("Difficulties"), "Difficulty")
	return if type(value) == "string" then value else nil
end

function world.money(): number
	return tonumber(valueOf(world.localPlayer():FindFirstChild("leaderstats"), "Coins")) or 0
end

-- GameRules.StartNextWave.Countdown is above 0 while a vote to start the next wave is open
function world.voteOpen(): boolean
	local rules = gameRules()
	return (tonumber(valueOf(rules and rules:FindFirstChild("StartNextWave"), "Countdown")) or 0) > 0
end

-- MatchLifecycleEvent's MatchId attribute rises on every in place reset (replay, next stage)
function world.matchId(): number
	local event = remote({ "RemoteEvents", "MatchLifecycleEvent" })
	return tonumber(event and event:GetAttribute("MatchId")) or 0
end

type Slot = {
	key: string,
	unitId: string,
	modelId: string,
	-- placements still allowed: UnitsSlotModifiers.<slot>.Placements counts DOWN as units go out (4/0 at the start,
	-- 1 left with 3 placed live on 2026-11-28); cap is placed + placements
	placements: number,
	placed: number,
	cap: number,
	placeCostModifier: number,
	upgradeCostModifier: number,
}

-- LocalPlayer.UnitsSlotModifiers."1".."7" (and "0"): UnitID, UnitModelID (unit id + shiny id, u004001s0),
-- Placements (cap), attribute PlacedUnits. slot keys are strings: PlaceUnit was sent "2" live
function world.slots(): { Slot }
	local out: { Slot } = {}
	local folder = world.localPlayer():FindFirstChild("UnitsSlotModifiers")
	if not folder then
		return out
	end
	for _, slot in folder:GetChildren() do
		local unitId = valueOf(slot, "UnitID")
		if type(unitId) == "string" and unitId ~= "" then
			table.insert(out, {
				key = slot.Name,
				unitId = unitId,
				modelId = tostring(valueOf(slot, "UnitModelID") or unitId),
				placements = tonumber(valueOf(slot, "Placements")) or 0,
				placed = tonumber(slot:GetAttribute("PlacedUnits")) or 0,
				cap = (tonumber(valueOf(slot, "Placements")) or 0) + (tonumber(slot:GetAttribute("PlacedUnits")) or 0),
				placeCostModifier = tonumber(valueOf(slot, "PlaceCostModifier")) or 1,
				upgradeCostModifier = tonumber(valueOf(slot, "UpgradeCostModifier")) or 1,
			})
		end
	end
	table.sort(out, function(a, b)
		return a.key < b.key
	end)
	return out
end

function world.slotFor(unitId: string): Slot?
	for _, slot in world.slots() do
		if slot.unitId == unitId then
			return slot
		end
	end
	return nil
end

-- UnitInfo[id].PlaceCost, scaled by the slot's modifier and GameRules.Costs (750 start coins, 120 for Ichytoe
-- live with every modifier 1)
function world.placeCost(slot: Slot): number?
	local info = world.unitInfo()
	local unit = info and info[slot.unitId]
	local cost = unit and tonumber(unit.PlaceCost)
	if not cost then
		return nil
	end
	return cost * slot.placeCostModifier * (tonumber(world.gameRule("Costs")) or 1)
end

function world.hmrpHeight(unitId: string): number
	local info = world.unitInfo()
	local unit = info and info[unitId]
	return tonumber(unit and unit.HMRPHeight) or 0
end

-- auto play: the path, the ground and the no-place boxes -------------------------------------------------------
-- checked live 2026-11-28 on w01s02: workspace.Map.EnemyPaths.Path1.Points holds Parts named 0..24 in walking order
-- (plus EndPoint beside them); Map.NoPlaceBoxes holds 81 small boxes; Ground units need a part tagged PlaceGround,
-- Air units PlaceAir (Hybrid either, which an Air unit in a Cloud9 slot is). a unit's range in studs is
-- UnitInfo.Range * the slot's RangeModifier (UnitGameplayActions:1317, the circle shown while placing)

-- every enemy path in walking order, as lists of { x, y, z }
function world.enemyPaths(): { { { number } } }
	local out = {}
	local map = workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("EnemyPaths")
	if not folder then
		return out
	end
	for _, path in folder:GetChildren() do
		local points = path:FindFirstChild("Points")
		if points then
			local numbered: { { index: number, pos: Vector3 } } = {}
			for _, part in points:GetChildren() do
				local index = tonumber(part.Name)
				if index and part:IsA("BasePart") then
					table.insert(numbered, { index = index, pos = part.Position })
				end
			end
			table.sort(numbered, function(a, b)
				return a.index < b.index
			end)
			local nodes = {}
			for _, entry in numbered do
				table.insert(nodes, { entry.pos.X, entry.pos.Y, entry.pos.Z })
			end
			local finish = path:FindFirstChild("EndPoint") or points:FindFirstChild("EndPoint")
			if finish and finish:IsA("BasePart") then
				table.insert(nodes, { finish.Position.X, finish.Position.Y, finish.Position.Z })
			end
			if #nodes >= 2 then
				table.insert(out, nodes)
			end
		end
	end
	return out
end

-- "Ground", "Air" or "Hybrid" (UnitGameplayActions:950)
function world.placeType(slot: Slot): string
	local info = world.unitInfo()
	local unit = info and info[slot.unitId]
	local kind = if type(unit) == "table" and type(unit.Type) == "string" then unit.Type else "Ground"
	if kind == "Air" then
		local folder = world.localPlayer():FindFirstChild("UnitsSlotModifiers")
		local node = folder and folder:FindFirstChild(slot.key)
		if node and node:GetAttribute("Cloud9") then
			return "Hybrid"
		end
	end
	return kind
end

function world.unitRange(slot: Slot): number
	local info = world.unitInfo()
	local unit = info and info[slot.unitId]
	local folder = world.localPlayer():FindFirstChild("UnitsSlotModifiers")
	local modifier = tonumber(valueOf(folder and folder:FindFirstChild(slot.key), "RangeModifier")) or 1
	return (tonumber(unit and unit.Range) or 0) * modifier
end

local collection = services.get("CollectionService")

local function placeable(part: Instance, kind: string): boolean
	if kind == "Air" then
		return collection:HasTag(part, "PlaceAir")
	elseif kind == "Hybrid" then
		return collection:HasTag(part, "PlaceAir") or collection:HasTag(part, "PlaceGround")
	end
	return collection:HasTag(part, "PlaceGround")
end

-- the ground under (x, z) a unit of this kind may stand on, raycast straight down the way the game's placement
-- raycasts from the camera, skipping what the game skips (debris, enemy paths, the character, the path terrain)
function world.groundAt(x: number, z: number, kind: string): Vector3?
	local map = workspace:FindFirstChild("Map")
	local skip: { Instance } = {}
	for _, item in
		{
			workspace:FindFirstChild("DebrisFolder"),
			map and map:FindFirstChild("EnemyPaths"),
			world.localPlayer().Character,
			workspace:FindFirstChild("Units"),
		}
	do
		if item then
			table.insert(skip, item)
		end
	end
	local client = map and map:FindFirstChild("ClientStuff")
	local terrain = client and client:FindFirstChild("Terrain")
	local road = terrain and terrain:FindFirstChild("Path")
	if road then
		table.insert(skip, road)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	if hit and placeable(hit.Instance, kind) then
		return hit.Position
	end
	return nil
end

-- true when pos is inside one of the map's no-place boxes (seen from above)
function world.inNoPlaceBox(pos: Vector3): boolean
	local map = workspace:FindFirstChild("Map")
	local boxes = map and map:FindFirstChild("NoPlaceBoxes")
	if not boxes then
		return false
	end
	for _, box in boxes:GetChildren() do
		if box:IsA("BasePart") then
			local localPos = box.CFrame:PointToObjectSpace(pos)
			local half = box.Size / 2
			if math.abs(localPos.X) <= half.X and math.abs(localPos.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

-- every placed unit's spot, anyone's (units block each other)
function world.takenSpots(): { { number } }
	local out = {}
	local folder = workspace:FindFirstChild("Units")
	if not folder then
		return out
	end
	for _, holder in folder:GetChildren() do
		for _, model in holder:GetChildren() do
			local origin = model:IsA("Model") and world.unitValue(model, "HMRPOrigin")
			if typeof(origin) == "Vector3" then
				table.insert(out, { origin.X, origin.Y, origin.Z })
			end
		end
	end
	return out
end

-- placed models live at workspace.Units.<folder>.<model>, each with Values.PlayerID, UnitID, SlotNumber,
-- HMRPOrigin (the root position the place call was sent), Targeting, Sold, UpgradeValues.Path1Upgrades/...
function world.isMine(model: Instance): boolean
	local values = model:FindFirstChild("Values")
	return valueOf(values, "PlayerID") == world.localPlayer().UserId
end

function world.myUnits(): { Model }
	local out: { Model } = {}
	local folder = workspace:FindFirstChild("Units")
	if not folder then
		return out
	end
	for _, holder in folder:GetChildren() do
		for _, model in holder:GetChildren() do
			if model:IsA("Model") and model:FindFirstChild("Values") and world.isMine(model) then
				table.insert(out, model)
			end
		end
	end
	return out
end

-- a queued unit (placed without the coins) waits in workspace.PhantomUnits with the Phantom attribute; when the coins
-- come the SAME model moves to workspace.Units and Phantom turns false (checked live 2026-11-28 on w01s01)
function world.isQueued(model: Instance): boolean
	return model:GetAttribute("Phantom") == true
end

-- our models in both folders, queued ones included
function world.myUnitsAndQueued(): { Model }
	local out = world.myUnits()
	local folder = workspace:FindFirstChild("PhantomUnits")
	if folder then
		for _, holder in folder:GetChildren() do
			for _, model in holder:GetChildren() do
				if model:IsA("Model") and model:FindFirstChild("Values") and world.isMine(model) then
					table.insert(out, model)
				end
			end
		end
	end
	return out
end

-- ReplicatedStorage.ModuleScripts.UnitGameplayActions: every unit button (the unit panel and the hotkeys, through
-- PlayerGameplayActions) calls its fields at call time, and placing goes through the global attempt_to_place_unit
-- in its environment. the macro recorder wraps those
function world.unitActions(): any?
	return module("UnitGameplayActions", { "ModuleScripts", "UnitGameplayActions" })
end

function world.unitValue(model: Instance, name: string): any
	return valueOf(model:FindFirstChild("Values"), name)
end

function world.alive(model: Instance?): boolean
	return model ~= nil and model.Parent ~= nil and world.unitValue(model, "Sold") ~= true
end

-- UpgradeValues.Path<n>Upgrades starts at 1 and is the next upgrade's index: upgrading path 1 once on a fresh
-- Ichytoe took Upgrade1's 250 coins and moved it to 2
function world.upgradeLevel(model: Instance, path: number): number
	local values = model:FindFirstChild("Values")
	local upgrades = values and values:FindFirstChild("UpgradeValues")
	return tonumber(valueOf(upgrades, "Path" .. path .. "Upgrades")) or 1
end

-- the cost of the next upgrade on a path, nil at the path's last upgrade
function world.upgradeCost(model: Instance, path: number): number?
	local unitId = world.unitValue(model, "UnitID")
	local info = world.unitInfo()
	local unit = info and type(unitId) == "string" and info[unitId]
	local pathData = unit and unit["Path" .. path]
	if type(pathData) ~= "table" then
		return nil
	end
	local level = world.upgradeLevel(model, path)
	---@note: Path<n>TotalUpgrades is NOT a path's length: Boulmi and Rengogo have 5 path 2 upgrades with it at 2
	---(checked live 2026-11-28), and reading it as the cap skipped every upgrade past 2. a path ends where its table
	---has no Upgrade<level>, or when the game locked it (UpgradeValues.LockedPath = that path)
	local values = model:FindFirstChild("Values")
	local upgrades = values and values:FindFirstChild("UpgradeValues")
	if tonumber(valueOf(upgrades, "LockedPath")) == path then
		return nil
	end
	local upgrade = pathData["Upgrade" .. level]
	local cost = type(upgrade) == "table" and tonumber(upgrade.Cost)
	if not cost then
		return nil
	end
	local slot = world.slotFor(unitId)
	return cost * (if slot then slot.upgradeCostModifier else 1) * (tonumber(world.gameRule("Costs")) or 1)
end

-- calls ---------------------------------------------------------------------------------------------------------

-- UnitGameplayActions:1422 PlaceUnit:InvokeServer(slot, modelId, unitId, rootPosition): rootPosition is the
-- raycast hit on a PlaceGround / PlaceAir part plus UnitInfo.HMRPHeight. answers (true, _, model) live; a short
-- answer is (false, message). without the coins the server queues a "Phantom" unit that places itself later
function world.place(slot: Slot, position: Vector3): (Model?, string?)
	local fn = remote({ "RemoteFunctions", "PlaceUnitFunctions", "PlaceUnit" })
	if not fn then
		return nil, "no place remote"
	end
	local before: { [Instance]: boolean } = {}
	for _, existing in world.myUnits() do
		before[existing] = true
	end
	local ok, placed, message, model = guard.call(fn.InvokeServer, fn, slot.key, slot.modelId, slot.unitId, position)
	if not ok then
		return nil, tostring(placed)
	end
	if placed ~= true then
		return nil, tostring(message or "refused")
	end
	if typeof(model) == "Instance" and model:IsA("Model") then
		return model, nil
	end
	-- the server said yes and took the coins: never a refusal (that would place a second copy). the model is
	-- found by its unit id near the spot once it replicates
	local found: Model? = nil
	sottoro.await.when(function()
		for _, candidate in world.myUnits() do
			if not before[candidate] and world.unitValue(candidate, "UnitID") == slot.unitId then
				local origin = world.unitValue(candidate, "HMRPOrigin")
				if typeof(origin) == "Vector3" and (origin - position).Magnitude < 4 then
					found = candidate
					return true
				end
			end
		end
		return false
	end, 3)
	if found then
		return found, nil
	end
	return nil, "placed but the unit never showed up"
end

-- UnitGameplayActions:1554 UpgradeUnit:InvokeServer(model, path) with path 1 (top) or 2 (bottom), as the
-- KeyUpgradeTopPath / KeyUpgradeBottomPath hotkeys send. success is read from the level counter: the answer's
-- message was "Upgrade Path is locked!" on an upgrade that went through
function world.upgrade(model: Instance, path: number): (boolean, string?)
	local fn = remote({ "RemoteFunctions", "UpgradeUnitFunctions", "UpgradeUnit" })
	if not fn then
		return false, "no upgrade remote"
	end
	local before = world.upgradeLevel(model, path)
	local ok, accepted, message = guard.call(fn.InvokeServer, fn, model, path)
	if not ok then
		return false, tostring(accepted)
	end
	-- the server's yes is the answer: waiting for the counter to replicate made a slow one look refused, and the
	-- step then bought the upgrade a second time
	if accepted == true or world.upgradeLevel(model, path) > before then
		return true, nil
	end
	return false, tostring(message or "refused")
end

-- UnitGameplayActions:1592 SellUnit:FireServer(model); 25% back (GameRules.SellBackPercentage)
function world.sell(model: Instance): boolean
	local event = remote({ "RemoteEvents", "ChangeUnitRemoteEvents", "SellUnit" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, model))
end

-- GameInfo's "Right" cycle, the order ChangeTargeting("Right", model) steps through
world.TARGET_ORDER = { "First", "Last", "Strongest", "Weakest", "Closest", "Farthest" }

-- UnitGameplayActions:1662 ChangeTargeting:FireServer(direction, model), direction "Left" or "Right"
function world.cycleTarget(model: Instance, direction: string): boolean
	local event = remote({ "RemoteEvents", "ChangeUnitRemoteEvents", "ChangeTargeting" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, direction, model))
end

-- steps Right until the unit's Targeting reads mode; false when it never does
function world.setTarget(model: Instance, mode: string): boolean
	for _ = 1, #world.TARGET_ORDER do
		if world.unitValue(model, "Targeting") == mode then
			return true
		end
		local before = world.unitValue(model, "Targeting")
		world.cycleTarget(model, "Right")
		sottoro.await.when(function()
			return world.unitValue(model, "Targeting") ~= before
		end, 1.5)
	end
	return world.unitValue(model, "Targeting") == mode
end

-- ultimates -------------------------------------------------------------------------------------------------------
-- UnitInfoDisplay:2183 model.Ultimates.UltimateObjs holds ObjectValues pointing at each ultimate object, which has
-- Ready (BoolValue), AutoUlt.<UserId> (BoolValue, the game's own auto ultimate switch) and DisplayName. a unit's
-- AbilityModule.Ultimates[name].Menu means the ultimate opens a choice menu before it fires. NOT live tested

type Ultimate = { object: Instance, name: string, ready: boolean, auto: boolean, menu: boolean }

-- unit id -> its AbilityModule table (false when it has none); requiring it every tick spawned a thread per unit
local abilityCache: { [string]: any } = {}

function world.ultimates(model: Instance): { Ultimate }
	local out: { Ultimate } = {}
	local holder = model:FindFirstChild("Ultimates")
	local objects = holder and holder:FindFirstChild("UltimateObjs")
	if not objects then
		return out
	end
	local unitId = world.unitValue(model, "UnitID")
	local units = ReplicatedStorage:FindFirstChild("Units")
	local unitFolder = units and type(unitId) == "string" and units:FindFirstChild(unitId)
	local abilities: any = type(unitId) == "string" and abilityCache[unitId]
	if abilities == nil then
		local abilityNode = unitFolder and unitFolder:FindFirstChild("AbilityModule")
		abilities = false
		if abilityNode then
			local ok, result = guard.callNow(require, abilityNode)
			abilities = if ok and type(result) == "table" then result else false
		end
		if type(unitId) == "string" then
			abilityCache[unitId] = abilities
		end
	end
	local userId = tostring(world.localPlayer().UserId)
	for _, pointer in objects:GetChildren() do
		local object = if pointer:IsA("ObjectValue") then pointer.Value else pointer
		if object then
			local autoFolder = object:FindFirstChild("AutoUlt")
			local menu = false
			if type(abilities) == "table" and type(abilities.Ultimates) == "table" then
				local spec = abilities.Ultimates[object.Name]
				menu = type(spec) == "table" and spec.Menu ~= nil
			end
			table.insert(out, {
				object = object,
				name = object.Name,
				ready = valueOf(object, "Ready") == true,
				auto = valueOf(autoFolder, userId) == true,
				menu = menu,
			})
		end
	end
	return out
end

-- UnitGameplayActions:1288 AutoUltToggle:FireServer(on, model, unitId, ultimateName)
function world.setAutoUltimate(model: Instance, ultimate: Ultimate, on: boolean): boolean
	local event = remote({ "RemoteEvents", "UltimateRemoteEvents", "AutoUltToggle" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, on, model, world.unitValue(model, "UnitID"), ultimate.name))
end

-- UnitGameplayActions:1299 UseUltimate:FireServer(model, unitId, ultimateName, choice); choice is nil for an
-- ultimate without a menu. the game refuses while the model has the UltimatesBlocked attribute
function world.useUltimate(model: Instance, ultimate: Ultimate): boolean
	if model:GetAttribute("UltimatesBlocked") then
		return false
	end
	local event = remote({ "RemoteEvents", "UltimateRemoteEvents", "UseUltimate" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, model, world.unitValue(model, "UnitID"), ultimate.name, nil))
end

-- UnitGameplayActions:1283 SetAutoUpgrade:FireServer(model, path) with path 1, 2 or nil (off); the unit shows it
-- as the Values attribute AutoUpgradePath. NOT live tested
function world.setGameAutoUpgrade(model: Instance, path: number?): boolean
	local folder = remote({ "RemoteEvents", "ChangeUnitRemoteEvents" })
	local event = folder and folder:FindFirstChild("SetAutoUpgrade")
	if not event then
		return false
	end
	return (guard.callNow((event :: any).FireServer, event, model, path))
end

function world.gameAutoUpgradePath(model: Instance): number?
	local values = model:FindFirstChild("Values")
	local path = values and values:GetAttribute("AutoUpgradePath")
	return tonumber(path)
end

-- StartNextWaveContext: StartNextWave:FireServer() both readies wave 1 and votes to skip to the next wave
function world.startNextWave(): boolean
	local event = remote({ "RemoteEvents", "EnemyRemoteEvents", "StartNextWave" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event))
end

-- EndOfGame:240 PostEndGameClient:FireServer(choice): "replay" and "nextLevel" reset the match in place
-- (MatchId 1 -> 2 live), "backToLobby" teleports
function world.endVote(choice: string): boolean
	local event = remote({ "RemoteEvents", "UIRemoteEvents", "PostEndGameClient" })
	if not event then
		return false
	end
	return (guard.callNow(event.FireServer, event, choice))
end

-- match place remote GetRewardsCollectedData (no client call site was read; asked with no arguments). NOT live
-- tested: whatever comes back is flattened into reward lines by the webhook
function world.rewardsCollected(): any?
	local fn = remote({ "RemoteFunctions", "GetRewardsCollectedData" })
	if not fn then
		return nil
	end
	local ok, answer = guard.call(fn.InvokeServer, fn)
	return if ok then answer else nil
end

-- GetRewardsCollectedData entries are what the end screen draws (AssetFrameTemplates.RewardFuncs, keyed by loadFunc or
-- rewardType): unit / specificUnit1 / randomUnit1 / monthlyUnit (id, shinyID), item (id, amount), currency /
-- currency1 (currencyType, amount), artifact / randomArtifact1 (id, rarity), trait (TraitID, Amount), exp (amount),
-- title (titleID). one readable line each, "x3 Name"
function world.rewardLines(rewards: any): { string }
	local out = {}
	if type(rewards) ~= "table" then
		return out
	end
	for _, entry in rewards do
		if type(entry) == "table" then
			local kind = tostring(entry.loadFunc or entry.rewardType or "?")
			local amount = tonumber(entry.amount or entry.Amount)
			local prefix = if amount and amount > 1 then "x" .. amount .. " " else ""
			local line: string
			if string.find(kind, "[Uu]nit") then
				local id = type(entry.id) == "string" and string.sub(entry.id, 1, 7) or nil
				local shiny = type(entry.shinyID) == "string" and entry.shinyID ~= "s0" and entry.shinyID ~= ""
				line = prefix
					.. (if id then world.unitName(id) else tostring(entry.desc or "Random unit"))
					.. (if shiny then " (Shiny)" else "")
					.. " [unit]"
			elseif kind == "item" then
				line = prefix .. world.itemName(tostring(entry.id))
			elseif string.find(kind, "^currency") then
				line = tostring(amount or "?") .. " " .. tostring(entry.currencyType or "currency")
			elseif kind == "exp" then
				line = tostring(amount or "?") .. " XP"
			elseif string.find(kind, "[Aa]rtifact") then
				line = prefix .. "Artifact " .. tostring(entry.id or entry.desc or "") .. " (" .. tostring(entry.rarity or "?") .. ")"
			elseif kind == "trait" then
				line = prefix .. "Trait " .. tostring(entry.TraitID)
			elseif kind == "title" then
				line = "Title " .. tostring(entry.titleID)
			else
				line = prefix .. kind .. " " .. tostring(entry.id or entry.desc or "")
			end
			table.insert(out, line)
		end
	end
	return out
end

-- LootAnimsContext:101 InventoryRemoteEvents.DisplayLootMiddle / DisplayLootSide (loot, extra, style)
function world.lootEvents(): { RemoteEvent }
	local out = {}
	for _, name in { "DisplayLootMiddle", "DisplayLootSide" } do
		local event = remote({ "RemoteEvents", "InventoryRemoteEvents", name })
		if event and event:IsA("RemoteEvent") then
			table.insert(out, event)
		end
	end
	return out
end

-- EndOfGameContext:32 EndGame.OnClientEvent(won, thereIsANextLevel)
function world.endGameEvent(): RemoteEvent?
	local event = remote({ "RemoteEvents", "UIRemoteEvents", "EndGame" })
	return if event and event:IsA("RemoteEvent") then event else nil
end

return world
end

__bundleModules["sottoro"] = function()
--!strict
-- Sottoro module: the slice of the sottoro hub framework the Anime Crossover Defense game modules use (ui, jobs,
-- notify, maid, guard, await, services, files, capability, reexec), rebuilt on the DeepVein window library so the
-- game ships on its own without the private sottoro hub. the game modules under games/animecrossover are copies of
-- interestng/sottoro game/animecrossover and must keep working unchanged on top of this file
--
-- settings live in <FOLDER>/state.json, written whenever they change and loaded before the window is built, so a
-- teleport between the lobby and a match keeps every toggle without picking an autoload config
local sottoro = {}

---@module UI.DeepVein
local Library = __bundleRequire("@deepvein")

-- Constants.
local FOLDER = "AnimeCrossover"
local STATE_FILE = FOLDER .. "/state.json"
local POLL = 0.1
local SAVE_EVERY = 1
local ERROR_COOLDOWN = 5
local CALL_TIMEOUT = 10
local NOTIFY_SECONDS = 4
local LONG_CHOICE = 18
local CONFIRM_SECONDS = 2
local TAB_ICONS: { [string]: string } = {
	["log-in"] = "external-link",
	clapperboard = "file-text",
	flag = "star",
	user = "settings",
}

-- Services.
local runService = game:GetService("RunService")
local playersService = game:GetService("Players")
local starterGui = game:GetService("StarterGui")
local httpService = game:GetService("HttpService")

-- Errors already reported, by label, so one broken loop can't flood the console.
local lastErrors: { [string]: number } = {}

---Run a function and warn with a label when it errors, at most once per ERROR_COOLDOWN.
local function protected(label: string, fn: (...any) -> ...any, ...: any): boolean
	local ok, message = pcall(fn, ...)
	if not ok then
		local now = os.clock()
		if now - (lastErrors[label] or -math.huge) >= ERROR_COOLDOWN then
			lastErrors[label] = now
			warn(string.format("[Anime Crossover] %s: %s", label, tostring(message)))
		end
	end

	return ok
end

-- services ------------------------------------------------------------------------------------------------------

local serviceCache: { [string]: any } = {}

sottoro.services = {
	---Get a service, cloned with cloneref when the executor has it.
	get = function(name: string): any
		local cached = serviceCache[name]
		if cached then
			return cached
		end
		local service = game:GetService(name)
		if cloneref then
			service = cloneref(service)
		end
		serviceCache[name] = service
		return service
	end,
}

-- guard ---------------------------------------------------------------------------------------------------------

---@note: requiring some game modules or calling some game functions drops the calling thread's permissions, and the
---next UI write then fails with "lacking capability". those run on a thread of their own.
local function isolated(fn: (...any) -> ...any, ...: any): (boolean, ...any)
	local result: { any }? = nil
	local args = table.pack(...)

	task.spawn(function()
		result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
	end)

	while result == nil do
		task.wait()
	end

	local packed = result :: any
	return table.unpack(packed, 1, packed.n)
end

sottoro.guard = {
	---Call a function that is not expected to yield; require runs isolated.
	callNow = function(fn: any, ...: any): (boolean, ...any)
		if fn == require then
			return isolated(require, ...)
		end
		if type(fn) ~= "function" and not (type(fn) == "table" and getmetatable(fn)) then
			return false, "not callable"
		end
		return pcall(fn, ...)
	end,

	---Call a function that may yield, such as a server request, giving up after CALL_TIMEOUT seconds.
	call = function(fn: any, ...: any): (boolean, ...any)
		if type(fn) ~= "function" and not (type(fn) == "table" and getmetatable(fn)) then
			return false, "not callable"
		end
		local args = table.pack(...)
		local result: { any }? = nil
		local thread = task.spawn(function()
			result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
		end)
		local started = os.clock()
		while result == nil and os.clock() - started < CALL_TIMEOUT do
			task.wait()
		end
		if result == nil then
			pcall(task.cancel, thread)
			return false, "timed out"
		end
		local packed = result :: any
		return table.unpack(packed, 1, packed.n)
	end,
}

-- await ---------------------------------------------------------------------------------------------------------

type AwaitOptions = { interval: number?, abort: (() -> boolean)? }

local function aborted(options: AwaitOptions?): boolean
	local abort = options and options.abort
	if abort == nil then
		return false
	end
	local ok, result = pcall(abort)
	return ok and result == true
end

local await = {}

---Wait until a condition holds. True once it does, false on timeout or abort; a throwing condition counts as false.
function await.when(condition: () -> boolean, timeout: number, options: AwaitOptions?): boolean
	local started = os.clock()
	local interval = (options and options.interval) or 0.1
	while true do
		local ok, result = pcall(condition)
		if ok and result then
			return true
		end
		if os.clock() - started >= timeout or aborted(options) then
			return false
		end
		task.wait(interval)
	end
end

---Wait a number of seconds. False when aborted early.
function await.seconds(seconds: number, options: AwaitOptions?): boolean
	local started = os.clock()
	while os.clock() - started < seconds do
		if aborted(options) then
			return false
		end
		task.wait(math.min(0.1, math.max(seconds - (os.clock() - started), 0)))
	end
	return true
end

sottoro.await = await

-- files ---------------------------------------------------------------------------------------------------------

local function ensureFolder(path: string)
	local folder = string.match(path, "^(.*)/[^/]+$")
	if not folder or folder == "" then
		return
	end
	local built = ""
	for part in string.gmatch(folder, "[^/]+") do
		built = if built == "" then part else built .. "/" .. part
		if not isfolder(built) then
			makefolder(built)
		end
	end
end

sottoro.files = {
	---The executor's file store, or nil when it has none.
	detect = function(): any?
		if not (readfile and writefile and isfile and listfiles and makefolder and isfolder) then
			return nil
		end
		return {
			read = function(path: string): string?
				local ok, text = pcall(function()
					return if isfile(path) then readfile(path) else nil
				end)
				return if ok then text else nil
			end,
			write = function(path: string, contents: string): boolean
				return (pcall(function()
					ensureFolder(path)
					writefile(path, contents)
				end))
			end,
			exists = function(path: string): boolean
				local ok, found = pcall(isfile, path)
				return ok and found == true
			end,
			delete = function(path: string): boolean
				return (pcall(delfile, path))
			end,
			list = function(folder: string): { string }
				local ok, found = pcall(function()
					return if isfolder(folder) then listfiles(folder) else {}
				end)
				return if ok and type(found) == "table" then found else {}
			end,
		}
	end,
}

-- capability ----------------------------------------------------------------------------------------------------

local capabilities = {
	teleportQueue = queue_on_teleport or (syn and syn.queue_on_teleport) or nil,
	clipboard = function(text: string): boolean
		local copy = setclipboard or toclipboard
		if not copy then
			return false
		end
		return (pcall(copy, text))
	end,
}

sottoro.capability = {
	get = function(): any
		return capabilities
	end,
}

-- patch ---------------------------------------------------------------------------------------------------------

-- replaces one field on a game-owned table and puts it back (sottoro helpers/patch): a function looked up at call
-- time is redirected with no hookfunction, so a detector finds no executor hook
sottoro.patch = {
	field = function(owner: { [any]: any }, key: any, make: (original: any) -> any): any
		local original = owner[key]
		if original == nil then
			error("patch: " .. tostring(key) .. " is not set on the target", 2)
		end
		local replacement = make(original)
		owner[key] = replacement
		local removed = false
		return {
			original = original,
			destroy = function()
				if removed then
					return
				end
				removed = true
				if rawequal(owner[key], replacement) then
					owner[key] = original
				end
			end,
		}
	end,
}

-- reexec --------------------------------------------------------------------------------------------------------

-- the executor keeps queued code until the next teleport, so queueing twice in one server would run the hub twice
local queuedThisServer = false

sottoro.reexec = {
	---Queue this script to run again in the next server. getgenv().AnimeCrossoverSource overrides what runs, which
	---local testing uses to stay on a local file.
	queue = function(queue: any): boolean
		if queuedThisServer or type(queue) ~= "function" then
			return false
		end
		-- a reload in the same server is a new copy of this file: the server's JobId, kept in getgenv, stops it
		-- queueing a second run on top of the first copy's
		local env = getgenv and getgenv()
		if env and env.AnimeCrossoverQueuedJob == game.JobId then
			queuedThisServer = true
			return true
		end
		local source = getgenv and getgenv().AnimeCrossoverSource
		if type(source) ~= "string" or source == "" then
			source = sottoro.SOURCE
		end
		if type(source) ~= "string" or source == "" then
			return false
		end
		local ok = pcall(queue, source)
		queuedThisServer = ok
		if ok and env then
			env.AnimeCrossoverQueuedJob = game.JobId
		end
		return ok
	end,
}

-- what the published file re-runs after a teleport; set by the entry before init
sottoro.SOURCE = nil :: string?

-- jobs ----------------------------------------------------------------------------------------------------------

local function newJobs()
	local threads: { [string]: thread } = {}
	local jobs = {}

	function jobs:busy(name: string): boolean
		local thread = threads[name]
		return thread ~= nil and coroutine.status(thread) ~= "dead"
	end

	---Start a job unless one of the same name is still running. False when it was not started.
	function jobs:run(name: string, fn: () -> ()): boolean
		if jobs:busy(name) then
			return false
		end
		threads[name] = task.spawn(protected, name, fn)
		return true
	end

	function jobs:cancel(name: string)
		local thread = threads[name]
		threads[name] = nil
		if thread and thread ~= coroutine.running() and coroutine.status(thread) == "suspended" then
			pcall(task.cancel, thread)
		end
	end

	function jobs:destroy()
		for name in threads do
			jobs:cancel(name)
		end
	end

	return jobs
end

-- state ---------------------------------------------------------------------------------------------------------

local function loadState(): ({ [string]: any }, { [string]: any })
	local ok, saved = pcall(function()
		if isfile and isfile(STATE_FILE) then
			return httpService:JSONDecode(readfile(STATE_FILE))
		end
		return nil
	end)
	local toggles = if ok and type(saved) == "table" and type(saved.toggles) == "table" then saved.toggles else {}
	local settings = if ok and type(saved) == "table" and type(saved.settings) == "table" then saved.settings else {}
	return toggles, settings
end

-- ui ------------------------------------------------------------------------------------------------------------

---A comparable form of a setting: multi picks change in place, so they are compared by what is picked.
local function signature(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local picked = {}
	for key, on in value do
		if on then
			table.insert(picked, tostring(key))
		end
	end
	table.sort(picked)
	return "{" .. table.concat(picked, "|") .. "}"
end

---Make a DeepVein key from the tab, card and the module's own key.
local function keyFor(tab: string, card: string, key: string): string
	return (string.gsub(tab .. "_" .. card .. "_" .. key, "[^%w_]", ""))
end

---Build the hub.
---@param spec table manifest, tabs
function sottoro.init(spec: any): any
	---@note: a run queued for after a teleport starts before the new server has loaded, with no LocalPlayer
	---yet; building then failed without a word, so the hub never came back after a teleport
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	while playersService.LocalPlayer == nil do
		task.wait(0.1)
	end
	local character = playersService.LocalPlayer.Character or playersService.LocalPlayer.CharacterAdded:Wait()
	if character then
		character:WaitForChild("HumanoidRootPart", 30)
	end

	local previous = shared.AnimeCrossoverHub
	if type(previous) == "table" and type(previous.unload) == "function" then
		pcall(previous.unload)
	end

	local manifest = spec.manifest or {}
	local latest = manifest.changelog and manifest.changelog[1]
	local savedToggles, savedSettings = loadState()

	local window = Library.new({
		title = manifest.name or "Script",
		subtitle = latest and ("v" .. latest.version) or nil,
		configFolder = FOLDER,
		toggles = savedToggles,
		settings = savedSettings,
	})

	local jobs = newJobs()
	local cleanups: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local readyCallbacks: { () -> () } = {}
	local pendingLabels: { [any]: string } = {}
	-- keys left out of state.json (live readouts, one-shot actions, bindings shown from their own file)
	local ignored: { [string]: boolean } = {}
	-- toggles and options whose changes reach callbacks, polled every POLL seconds
	local watchedToggles: { { key: string, last: boolean, listeners: { (boolean) -> () } } } = {}
	local watchedOptions: { { key: string, last: any, listeners: { (any) -> () } } } = {}
	local inputs: { { box: TextBox, key: string } } = {}
	local pages: { [string]: any } = {}
	local tabOrder: { string } = {}
	local tabIcons: { [string]: string } = {}
	local finished = false
	local hub: any = {}

	for _, tab in spec.tabs or {} do
		table.insert(tabOrder, tab.name)
		tabIcons[tab.name] = TAB_ICONS[tab.icon] or "star"
	end

	---Get a page, creating every earlier tab first so tabs keep their order.
	local function page(name: string): any
		if pages[name] then
			return pages[name]
		end
		for _, tabName in tabOrder do
			if pages[tabName] == nil then
				pages[tabName] = window:AddPage(tabName, { icon = tabIcons[tabName] or "star" })
			end
			if tabName == name then
				break
			end
		end
		if pages[name] == nil then
			pages[name] = window:AddPage(name, { icon = "star" })
		end
		return pages[name]
	end

	local function newBox(tabName: string, card: any, cardTitle: string): any
		local box = { toggles = {}, options = {} }

		function box:toggle(key: string, info: any)
			local full = keyFor(tabName, cardTitle, key)
			if info.ignore then
				ignored[full] = true
				Library.toggles[full] = nil
			end
			card:AddToggle(full, info.Text, info.Tooltip, info.Default == true)

			local entry = { key = full, last = false, listeners = {} }
			if info.Callback then
				table.insert(entry.listeners, info.Callback)
			end
			table.insert(watchedToggles, entry)

			local control = setmetatable({}, {
				__index = function(_, field)
					if field == "Value" then
						return Library.toggles[full] == true
					end
					return nil
				end,
			})
			function control:SetValue(value: boolean)
				protected("toggle " .. full, window.SetToggle, window, full, value == true)
			end
			function control:OnChanged(fn: (boolean) -> ())
				table.insert(entry.listeners, fn)
			end
			box.toggles[key] = control
			return control
		end

		function box:dropdown(key: string, info: any)
			local full = keyFor(tabName, cardTitle, key)
			if info.ignore then
				ignored[full] = true
				Library.settings[full] = nil
			end
			local multi = info.Multi == true
			local choices: { string } = table.clone(info.Values or {})
			local saved = Library.settings[full]
			local defaults = info.Default
			if multi then
				-- a multi pick is stored as { [choice] = true }, the way DeepVein chips and Obsidian keep it
				local picked = {}
				for _, value in (if type(defaults) == "table" then defaults else {}) do
					picked[value] = true
				end
				defaults = picked
				if type(saved) == "table" then
					for pick in saved do
						if not table.find(choices, pick) then
							table.insert(choices, pick)
						end
					end
				end
			end
			-- a saved pick missing from a list built from files or the game is kept, not dropped
			if type(saved) == "string" and saved ~= "" and not table.find(choices, saved) then
				table.insert(choices, saved)
			end
			local long = false
			for _, choice in choices do
				if #tostring(choice) > LONG_CHOICE then
					long = true
				end
			end
			local handle = card:AddChips({
				{
					name = info.Text,
					key = full,
					choices = choices,
					defaults = defaults,
					single = not multi,
				},
			}, {
				label = info.Text,
				columns = if long then 1 else 2,
				actions = multi,
				summary = function()
					local value = Library.settings[full]
					if type(value) == "table" then
						local count = 0
						for _, on in value do
							count += if on then 1 else 0
						end
						return if count == 0 then "None picked" else count .. " picked"
					end
					return if type(value) == "string" then value else "None"
				end,
			})

			local entry = { key = full, last = signature(Library.settings[full]), listeners = {} }
			table.insert(watchedOptions, entry)

			local control: any = {}
			setmetatable(control, {
				__index = function(_, field)
					if field == "Value" then
						return Library.settings[full]
					elseif field == "Values" then
						return choices
					end
					return nil
				end,
			})
			function control:SetValues(values: { string })
				local merged = table.clone(values)
				local current = Library.settings[full]
				-- only a list built from files or the game keeps a pick it no longer offers (keepPicks, as in sottoro)
				if info.keepPicks and type(current) == "string" and current ~= "" and not table.find(merged, current) then
					table.insert(merged, current)
				end
				choices = merged
				protected("dropdown " .. full, handle.SetChoices, handle, merged)
			end
			function control:SetValue(value: any)
				if type(value) == "string" and not table.find(choices, value) then
					table.insert(choices, value)
				end
				Library.settings[full] = value
				protected("dropdown " .. full, handle.SetChoices, handle, choices)
			end
			function control:OnChanged(fn: (any) -> ())
				table.insert(entry.listeners, fn)
			end
			box.options[key] = control
			return control
		end

		function box:slider(key: string, info: any)
			local full = keyFor(tabName, cardTitle, key)
			local rounding = info.Rounding or 0
			-- DeepVein sliders hold whole numbers: a decimal slider in seconds becomes one in milliseconds
			local scale, suffix = 1, info.Suffix or ""
			if rounding > 0 then
				if suffix == "s" then
					scale, suffix = 1000, "ms"
				else
					scale = 10 ^ rounding
				end
			end
			card:AddSlider(
				full,
				info.Text,
				{ math.floor(info.Min * scale + 0.5), math.floor(info.Max * scale + 0.5) },
				suffix,
				math.floor((info.Default or info.Min) * scale + 0.5),
				nil,
				{ input = true }
			)
			local control: any = setmetatable({}, {
				__index = function(_, field)
					if field == "Value" then
						return (tonumber(Library.settings[full]) or info.Default or info.Min) / scale
					end
					return nil
				end,
			})
			function control:SetValue(value: number)
				local scaled = math.floor((tonumber(value) or info.Min) * scale + 0.5)
				Library.settings[full] = math.clamp(scaled, math.floor(info.Min * scale + 0.5), math.floor(info.Max * scale + 0.5))
				protected("slider " .. full, Library.repaint)
			end
			box.options[key] = control
			return control
		end

		function box:input(key: string, info: any)
			local full = keyFor(tabName, cardTitle, key)
			if info.ignore then
				ignored[full] = true
				Library.settings[full] = nil
			end
			if type(Library.settings[full]) ~= "string" then
				Library.settings[full] = info.Default or ""
			end
			if info.Text then
				card:AddText(info.Text, { size = 12 })
			end
			local textBox: TextBox = card:AddInput(info.Placeholder or "")
			textBox.Text = Library.settings[full]
			table.insert(
				connections,
				textBox:GetPropertyChangedSignal("Text"):Connect(function()
					Library.settings[full] = textBox.Text
				end)
			)
			table.insert(
				connections,
				textBox.FocusLost:Connect(function(enterPressed: boolean)
					Library.settings[full] = textBox.Text
					if info.Callback and (enterPressed or not info.Finished) then
						task.spawn(protected, cardTitle .. " " .. key, info.Callback, textBox.Text)
					end
				end)
			)
			table.insert(inputs, { box = textBox, key = full })
			local control = setmetatable({}, {
				__index = function(_, field)
					if field == "Value" then
						local value = Library.settings[full]
						return if type(value) == "string" then value else ""
					end
					return nil
				end,
			})
			function control:SetValue(value: string)
				Library.settings[full] = value
				textBox.Text = value
			end
			box.options[key] = control
			return control
		end

		function box:button(text: string, callback: () -> (), _tooltip: string?, doubleClick: boolean?)
			local armedAt = -math.huge
			card:AddButton(text, function()
				if doubleClick then
					local now = os.clock()
					if now - armedAt > CONFIRM_SECONDS then
						armedAt = now
						hub.notify(text, "Click again to confirm")
						return
					end
					armedAt = -math.huge
				end
				task.spawn(protected, cardTitle .. " " .. text, callback)
			end, "ghost")
		end

		function box:label(text: string, _wrap: boolean?): any
			local label = card:AddLabel(text)
			local wrapper = {}
			---@note: a game call can take a thread's permissions; label writes are done from the hub's Heartbeat.
			function wrapper:SetText(value: string)
				pendingLabels[label] = tostring(value)
			end
			return wrapper
		end

		return box
	end

	local ui = {}

	function ui:groupbox(tabName: string, side: string, title: string, _icon: string?): any
		local card = page(tabName):AddCard(title, if side == "right" then 2 else 1)
		return newBox(tabName, card, title)
	end

	function ui:folder(): string
		return FOLDER
	end

	function ui:notify(title: string, text: string, seconds: number?)
		pcall(starterGui.SetCore, starterGui, "SendNotification", {
			Title = title,
			Text = text,
			Duration = seconds or NOTIFY_SECONDS,
		})
	end

	function ui:onReady(fn: () -> ())
		if finished then
			task.spawn(protected, "onReady", fn)
		else
			table.insert(readyCallbacks, fn)
		end
	end

	---A small session card: anti-AFK, since Roblox kicks after 20 idle minutes and scripted play is not input.
	function ui:sessionPanel(tabName: string, side: string)
		local box = ui:groupbox(tabName, side, "Session")
		local antiAfk = box:toggle("antiAfk", {
			Text = "Anti-AFK",
			Default = true,
			Tooltip = "Clicks for you when Roblox marks you idle, so long farms are not kicked",
		})
		local virtualUser = sottoro.services.get("VirtualUser")
		table.insert(
			connections,
			playersService.LocalPlayer.Idled:Connect(function()
				if antiAfk.Value then
					pcall(function()
						virtualUser:CaptureController()
						virtualUser:ClickButton2(Vector2.new())
					end)
				end
			end)
		)
	end

	local lastSaved = ""

	local function saveState()
		local toggles, settings = {}, {}
		for key, value in Library.toggles do
			if not ignored[key] then
				toggles[key] = value
			end
		end
		for key, value in Library.settings do
			if not ignored[key] and key ~= "width" and key ~= "height" then
				settings[key] = value
			end
		end
		local ok, text = pcall(httpService.JSONEncode, httpService, { toggles = toggles, settings = settings })
		if ok and text ~= lastSaved then
			lastSaved = text
			pcall(function()
				ensureFolder(STATE_FILE)
				writefile(STATE_FILE, text)
			end)
		end
	end

	function ui:finish()
		window:Ready()
		finished = true

		local lastPoll, lastSave = -math.huge, os.clock()
		table.insert(
			connections,
			runService.Heartbeat:Connect(function()
				for label, value in pendingLabels do
					pendingLabels[label] = nil
					protected("label", Library.setText, label, value)
				end

				local now = os.clock()
				if now - lastPoll < POLL then
					return
				end
				lastPoll = now

				for _, entry in inputs do
					local value = Library.settings[entry.key]
					if type(value) == "string" and entry.box.Text ~= value and not entry.box:IsFocused() then
						entry.box.Text = value
					end
				end
				for _, entry in watchedToggles do
					local value = Library.toggles[entry.key] == true
					if value ~= entry.last then
						entry.last = value
						for _, listener in entry.listeners do
							task.spawn(protected, "toggle " .. entry.key, listener, value)
						end
					end
				end
				for _, entry in watchedOptions do
					local value = Library.settings[entry.key]
					local mark = signature(value)
					if mark ~= entry.last then
						entry.last = mark
						for _, listener in entry.listeners do
							task.spawn(protected, "option " .. entry.key, listener, value)
						end
					end
				end
				if now - lastSave >= SAVE_EVERY then
					lastSave = now
					saveState()
				end
			end)
		)

		for _, fn in readyCallbacks do
			task.spawn(protected, "onReady", fn)
		end
		table.clear(readyCallbacks)
	end

	hub.ui = ui
	hub.jobs = jobs
	hub.notify = function(title: string, text: string, seconds: number?)
		ui:notify(title, text, seconds)
	end
	hub.maid = {
		add = function(_self: any, fn: () -> ())
			table.insert(cleanups, fn)
		end,
	}
	hub.capabilities = capabilities
	hub.window = window

	local unloaded = false

	---Stop everything the hub owns. Safe to call twice.
	function hub.unload()
		if unloaded then
			return
		end
		unloaded = true
		saveState()
		for _, connection in connections do
			connection:Disconnect()
		end
		for index = #cleanups, 1, -1 do
			protected("cleanup", cleanups[index])
		end
		jobs:destroy()
		if shared.AnimeCrossoverHub == hub then
			shared.AnimeCrossoverHub = nil
		end
		pcall(window.Destroy, window)
	end

	Library.onUnload = hub.unload
	shared.AnimeCrossoverHub = hub
	return hub
end

-- Return sottoro module.
return sottoro
end

__bundleModules["games/animecrossover/run/webhook"] = function()
--!strict
-- the Webhook tab: a Discord message for every stage result (won or lost, stage, difficulty, wave, time, rewards)
-- and for summon hits. the URL is typed in by the player and kept only in their own settings
--
-- rewards are whatever the match sends: the loot pop ups (InventoryRemoteEvents.DisplayLootMiddle / Side) seen
-- during the run, and GetRewardsCollectedData at the end. their shapes were not seen live, so any unit or item id
-- found in them is turned into its name and the rest is listed as it came. NOT live tested against Discord

local sottoro = __bundleRequire("sottoro")
local match = __bundleRequire("games/animecrossover/match")
local world = __bundleRequire("games/animecrossover/world")

local services = sottoro.services

local webhook = {}

type Deps = {
	match: match.Match?,
	notify: (title: string, text: string) -> (),
}

type Webhook = {
	-- sends a message when the summon toggle is on
	summonHit: (title: string, lines: { string }) -> (),
	destroy: () -> (),
}

local MAX_LINES = 15
local SEND = { "Results and summon hits", "Wins and summon hits", "Results only", "Summon hits only" }
local GREEN, RED, GOLD = 0x5cd75c, 0xe05a5a, 0xe0c14a

local function requester(): ((any) -> any)?
	local env: any = getfenv()
	local syn = env.syn
	local http = env.http
	local fn = env.request
		or env.http_request
		or (type(syn) == "table" and syn.request)
		or (type(http) == "table" and http.request)
	return if type(fn) == "function" then fn else nil
end

-- names for anything that looks like a game id: units are u + 6 digits (+ shiny id), items i + digits
local function nameOf(value: any): string
	local text = tostring(value)
	local unitId = string.match(text, "^(u%d%d%d%d%d%d)")
	if unitId then
		return world.unitName(unitId)
	end
	if string.match(text, "^i%d+$") then
		return world.itemName(text)
	end
	return text
end

-- turns a reward payload of unknown shape into readable lines
local function flatten(value: any, prefix: string, out: { string }, depth: number)
	if #out >= MAX_LINES or depth > 4 then
		return
	end
	if type(value) == "table" then
		for key, inner in value do
			local keyText = nameOf(key)
			if type(inner) == "table" then
				flatten(inner, if prefix == "" then keyText else prefix .. " " .. keyText, out, depth + 1)
			elseif type(inner) ~= "function" then
				local line = (if prefix == "" then "" else prefix .. " ") .. keyText .. ": " .. nameOf(inner)
				table.insert(out, line)
			end
			if #out >= MAX_LINES then
				return
			end
		end
	elseif value ~= nil then
		table.insert(out, (if prefix == "" then "" else prefix .. ": ") .. nameOf(value))
	end
end

local function clock(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

function webhook.build(box: any, deps: Deps): Webhook
	local http = services.get("HttpService")

	box:input("url", {
		Text = "Discord webhook URL",
		Default = "",
		Placeholder = "https://discord.com/api/webhooks/...",
		Finished = false,
	})
	box:input("ping", {
		Text = "Ping this Discord user id (optional)",
		Default = "",
		Placeholder = "your user id, for wins and summon hits",
		Finished = false,
	})
	box:dropdown("send", {
		Text = "Send",
		Values = SEND,
		Default = SEND[1],
		Tooltip = "What goes to Discord. Nothing is sent until a URL is typed",
	})
	local statusLabel = box:label("", true)

	local function send(embed: { [string]: any }, ping: boolean): boolean
		local url = box.options.url.Value
		if type(url) ~= "string" or not string.match(url, "^https?://") then
			statusLabel:SetText("Type a webhook URL first")
			return false
		end
		local fn = requester()
		if not fn then
			statusLabel:SetText("This executor cannot send web requests")
			return false
		end
		local userId = string.match(tostring(box.options.ping.Value or ""), "%d+")
		local body = {
			username = "Anime Crossover Defense",
			content = if ping and userId then "<@" .. userId .. ">" else nil,
			embeds = { embed },
		}
		local ok, response = pcall(fn, {
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = http:JSONEncode(body),
		})
		local code = ok and type(response) == "table" and tonumber(response.StatusCode) or nil
		local sent = ok and (code == nil or (code >= 200 and code < 300))
		statusLabel:SetText(
			if sent then "Sent " .. os.date("%H:%M:%S") else "Send failed: " .. tostring(code or response)
		)
		return sent
	end

	box:button("Send a test message", function()
		send({ title = "Test", description = "The webhook works.", color = GOLD }, false)
	end)

	local connections: { () -> () } = {}
	local lootConnections: { RBXScriptConnection } = {}
	-- loot pop ups seen during the current run, flattened as they come
	local runLoot: { string } = {}

	local currentMatch = deps.match
	if currentMatch then
		for _, event in world.lootEvents() do
			table.insert(
				lootConnections,
				event.OnClientEvent:Connect(function(loot: any, extra: any)
					flatten(loot, "", runLoot, 0)
					if extra ~= nil and type(extra) ~= "string" then
						flatten(extra, "", runLoot, 0)
					end
				end)
			)
		end
		table.insert(
			connections,
			currentMatch:onRun(function()
				table.clear(runLoot)
			end)
		)
		table.insert(
			connections,
			currentMatch:onEnd(function(result: match.Result)
				-- (was named `send` and hid the function below: every result message errored before it went out)
				local choice = box.options.send.Value or SEND[1]
				if choice == "Summon hits only" or (choice == "Wins and summon hits" and not result.won) then
					return
				end
				local matchNow = currentMatch :: match.Match
				local stageId = world.stageId() or "?"
				local stage = world.stageById(stageId)
				local wave, total, lives, elapsed = world.wave(), world.totalWaves(), world.lives(), matchNow:elapsed()
				task.spawn(function()
					-- the game's end screen waits for the drops on the ground to be picked up, then 2 s, before it asks
					-- the server what was collected (EndOfGameContext:58); asked at once it came back empty
					local drops = workspace:FindFirstChild("DebrisFolder")
					drops = drops and drops:FindFirstChild("ItemDrop")
					sottoro.await.when(function()
						return drops == nil or #drops:GetChildren() == 0
					end, 30)
					task.wait(2.5)
					local rewards = world.rewardLines(world.rewardsCollected())
					if #rewards == 0 then
						rewards = table.clone(runLoot)
					end
					local fields = {
						{
							name = "Stage",
							value = (if stage then stage.name .. " " else "") .. "(" .. stageId .. ")",
							inline = true,
						},
						{ name = "Mode", value = tostring(world.gamemode() or "?"), inline = true },
						{ name = "Difficulty", value = tostring(world.difficulty() or "?"), inline = true },
						{
							name = "Wave",
							value = wave .. " / " .. (if total > 0 then tostring(total) else "inf"),
							inline = true,
						},
						{ name = "Time", value = clock(elapsed), inline = true },
						{ name = "Lives left", value = tostring(lives), inline = true },
						{
							name = "Drops",
							value = if #rewards > 0 then table.concat(rewards, "\n") else "none",
							inline = false,
						},
					}
					send({
						title = if result.won then "Stage cleared" else "Stage lost",
						color = if result.won then GREEN else RED,
						fields = fields,
						timestamp = DateTime.now():ToIsoDate(),
					}, result.won)
				end)
			end)
		)
	end

	return {
		summonHit = function(title: string, lines: { string })
			if (box.options.send.Value or SEND[1]) ~= "Results only" then
				send({
					title = title,
					description = table.concat(lines, "\n"),
					color = GOLD,
					timestamp = DateTime.now():ToIsoDate(),
				}, true)
			end
		end,
		destroy = function()
			for _, disconnect in connections do
				disconnect()
			end
			for _, connection in lootConnections do
				connection:Disconnect()
			end
		end,
	}
end

return webhook
end

__bundleModules["games/animecrossover/match"] = function()
--!strict
-- what the current run is and how far along it is: the stage, the wave, seconds since wave 1 started and since
-- the current wave started, and the end of each run. one per match place; nothing here acts
--
-- replay and next stage reset the match in place (MatchLifecycleEvent's MatchId attribute rises), so a run is
-- one MatchId: its clock restarts and onRun listeners fire again. checked live 2026-11-28 on w01s01

local world = __bundleRequire("games/animecrossover/world")

local match = {}

type Result = { won: boolean, hasNext: boolean }

type Match = {
	stageId: (self: Match) -> string?,
	-- seconds since wave 1 started, 0 before it
	elapsed: (self: Match) -> number,
	waveElapsed: (self: Match) -> number,
	wave: (self: Match) -> number,
	started: (self: Match) -> boolean,
	-- set once EndGame arrives for this run, nil while it is running
	result: (self: Match) -> Result?,
	runId: (self: Match) -> number,
	-- fires with the wave number each time it changes
	onWave: (self: Match, fn: (wave: number) -> ()) -> () -> (),
	-- fires with the result when a run ends
	onEnd: (self: Match, fn: (result: Result) -> ()) -> () -> (),
	-- fires when a new run starts in place (replay / next stage)
	onRun: (self: Match, fn: (runId: number) -> ()) -> () -> (),
	destroy: (self: Match) -> (),
}

type Fields = {
	_startedAt: number?,
	_waveAt: number,
	_lastWave: number,
	_runId: number,
	_result: Result?,
	_wave: { (wave: number) -> () },
	_end: { (result: Result) -> () },
	_run: { (runId: number) -> () },
	_connections: { RBXScriptConnection },
	_poll: any,
}

local Match = {}
Match.__index = Match

type Impl = typeof(setmetatable({} :: Fields, Match))

local POLL = 0.2

local function fire(list: { any }, ...: any)
	for _, fn in table.clone(list) do
		task.spawn(pcall, fn, ...)
	end
end

local function remove(list: { any }, fn: any): () -> ()
	return function()
		local index = table.find(list, fn)
		if index then
			table.remove(list, index)
		end
	end
end

function match.new(): Match
	local wave = world.wave()
	local self: Fields = {
		-- loaded mid-run: the clock starts now, which is as close as the client can know
		_startedAt = if wave > 0 then os.clock() else nil,
		_waveAt = os.clock(),
		_lastWave = wave,
		_runId = world.matchId(),
		_result = nil,
		_wave = {},
		_end = {},
		_run = {},
		_connections = {},
		_poll = nil,
	}
	local impl = setmetatable(self, Match) :: Impl

	local endEvent = world.endGameEvent()
	if endEvent then
		table.insert(
			self._connections,
			endEvent.OnClientEvent:Connect(function(won: any, hasNext: any)
				local result: Result = { won = won == true, hasNext = hasNext == true }
				self._result = result
				fire(self._end, result)
			end)
		)
	end

	self._poll = task.spawn(function()
		while true do
			local runId = world.matchId()
			if runId ~= self._runId then
				self._runId = runId
				self._result = nil
				self._startedAt = nil
				self._lastWave = 0
				self._waveAt = os.clock()
				fire(self._run, runId)
			end
			local now = world.wave()
			if now ~= self._lastWave then
				self._lastWave = now
				self._waveAt = os.clock()
				if now >= 1 and self._startedAt == nil then
					self._startedAt = os.clock()
				end
				fire(self._wave, now)
			end
			task.wait(POLL)
		end
	end)

	return (impl :: any) :: Match
end

function Match.stageId(_self: Impl): string?
	return world.stageId()
end

function Match.elapsed(self: Impl): number
	return if self._startedAt then os.clock() - self._startedAt else 0
end

function Match.waveElapsed(self: Impl): number
	return os.clock() - self._waveAt
end

function Match.wave(self: Impl): number
	return self._lastWave
end

function Match.started(self: Impl): boolean
	return self._lastWave >= 1
end

function Match.result(self: Impl): Result?
	return self._result
end

function Match.runId(self: Impl): number
	return self._runId
end

function Match.onWave(self: Impl, fn: (wave: number) -> ()): () -> ()
	table.insert(self._wave, fn)
	return remove(self._wave, fn)
end

function Match.onEnd(self: Impl, fn: (result: Result) -> ()): () -> ()
	table.insert(self._end, fn)
	return remove(self._end, fn)
end

function Match.onRun(self: Impl, fn: (runId: number) -> ()): () -> ()
	table.insert(self._run, fn)
	return remove(self._run, fn)
end

function Match.destroy(self: Impl)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	if self._poll and coroutine.status(self._poll) ~= "dead" then
		pcall(task.cancel, self._poll)
	end
	table.clear(self._wave)
	table.clear(self._end)
	table.clear(self._run)
end

return match
end

__bundleModules["games/animecrossover/run/units"] = function()
--!strict
-- the Run tab's Auto ability: turns on the game's own auto ultimate switch (AutoUltToggle) on every ultimate of every
-- unit you place, the way the unit panel's auto button does, and turns off the ones it turned on when switched off.
-- the game's switch also handles ultimates with a target menu. auto upgrade lives in Autoplay and the macro now
-- (trimmed 2026-11-28). NOT live tested: the test account's units had no ultimates

local match = __bundleRequire("games/animecrossover/match")
local world = __bundleRequire("games/animecrossover/world")

local units = {}

type Deps = {
	jobs: any,
	match: match.Match?,
}

local TICK = 1
-- seconds before the same ultimate's switch is sent again
local SWITCH_GAP = 3

function units.build(boxes: { ability: any }, deps: Deps): { destroy: () -> () }
	local ability = boxes.ability
	local currentMatch = deps.match

	ability:toggle("enabled", {
		Text = "Auto ability",
		Default = false,
		Tooltip = "Turns on the game's auto ultimate for every unit you place",
	})
	local abilityLabel = ability:label(if currentMatch then "" else "Works inside a match", true)

	-- ultimate object -> when its switch was last sent; only these are turned back off
	local switched: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

	local function tick()
		if not ability.toggles.enabled.Value then
			return
		end
		local now = os.clock()
		local total, sent = 0, 0
		for _, model in world.myUnits() do
			if world.alive(model) then
				for _, ultimate in world.ultimates(model) do
					total += 1
					if not ultimate.auto and now - (switched[ultimate.object] or -math.huge) >= SWITCH_GAP then
						switched[ultimate.object] = now
						if world.setAutoUltimate(model, ultimate, true) then
							sent += 1
						end
					end
				end
			end
		end
		abilityLabel:SetText(
			if total == 0
				then "No ultimates on your units yet"
				elseif sent > 0 then "Turned on auto for " .. sent .. " ultimates"
				else total .. " ultimates on auto"
		)
	end

	local loop: thread? = nil
	if currentMatch then
		loop = task.spawn(function()
			while true do
				pcall(tick)
				task.wait(TICK)
			end
		end)
	end

	ability.toggles.enabled:OnChanged(function()
		if ability.toggles.enabled.Value or not currentMatch then
			return
		end
		for _, model in world.myUnits() do
			for _, ultimate in world.ultimates(model) do
				if ultimate.auto and switched[ultimate.object] then
					world.setAutoUltimate(model, ultimate, false)
				end
			end
		end
		table.clear(switched)
		abilityLabel:SetText("")
	end)

	return {
		destroy = function()
			if loop and coroutine.status(loop) ~= "dead" then
				pcall(task.cancel, loop)
			end
		end,
	}
end

return units
end

__bundleModules["games/animecrossover/lobby/summon"] = function()
--!strict
-- the Summon tab (trimmed 2026-11-28: summons only while a wanted unit is on the banner, 10 at a time when affordable,
-- stops on a hit, no cap): auto summon on a banner, stop when a wanted unit is pulled, and in a match, go back to the lobby
-- at the end of a run when a wanted unit is on the banner, so it can be summoned
--
-- the banner rotates every hour. each rotation (its banner name plus its units) is remembered in
-- <folder>/summon.json once it is finished with (a wanted unit pulled, out of gems or at the cap), so a farm is
-- not pulled back to the lobby again for a rotation already summoned on
--
-- NOT live tested: summoning spends gems, and the test account had 100 (one pull). the call shape is the game's
-- own summon button (world.summon)

local sottoro = __bundleRequire("sottoro")
local rules = __bundleRequire("games/animecrossover/rules")
local world = __bundleRequire("games/animecrossover/world")
local debugLog = __bundleRequire("games/animecrossover/debug")

local await = sottoro.await
local services = sottoro.services

local summon = {}

type Deps = {
	jobs: any,
	notify: (title: string, text: string) -> (),
	ready: (fn: () -> ()) -> (),
	folder: string,
	-- a summon hit for the webhook: title and lines
	alert: ((title: string, lines: { string }) -> ())?,
}

type Summon = {
	-- true while it is summoning, so auto join waits
	busy: () -> boolean,
	-- true when the run should end in the lobby: a wanted unit is on the banner and its rotation is not done
	wantsLobby: () -> boolean,
	destroy: () -> (),
}

local JOB = "animecrossover/lobby/summon"
local BANNERS: { [string]: string } = { Standard = "Banner1", Ethereal = "EtherealBanner" }
local BANNER_NAMES = { "Standard", "Ethereal" }
-- seconds between summon calls, like a player pressing the button again after the animation
local SUMMON_GAP = 1.5
local REFRESH = 5

function summon.build(boxes: { run: any, wanted: any, banner: any }, deps: Deps): Summon
	local run, wanted, bannerBox = boxes.run, boxes.wanted, boxes.banner
	local store = sottoro.files.detect()
	local http = services.get("HttpService")
	local statePath = deps.folder .. "/summon.json"
	-- the hour the banner was last seen in the lobby. the match place has no ReplicatedInfo (no banners), so a
	-- match can only tell that the hour has turned since, and the banner may have something new
	local seenPath = deps.folder .. "/banner_seen.json"

	-- rotation key -> { done = summons made, finished = true once it is over }
	local rotations: { [string]: { done: number, finished: boolean? } } = {}
	if store then
		local text = store.read(statePath)
		if text then
			local ok, value = pcall(http.JSONDecode, http, text)
			if ok and type(value) == "table" then
				rotations = value
			end
		end
	end
	local function hourNow(): number
		return math.floor(workspace:GetServerTimeNow() / 3600)
	end

	local function seenHour(): number?
		local text = store and store.read(seenPath)
		if not text then
			return nil
		end
		local ok, value = pcall(http.JSONDecode, http, text)
		return if ok and type(value) == "table" then tonumber(value.hour) else nil
	end

	local function markSeen()
		if store then
			store.write(seenPath, http:JSONEncode({ hour = hourNow() }))
		end
	end

	local function saveRotations()
		if store then
			-- keep only the last few rotations
			local count = 0
			for _ in rotations do
				count += 1
			end
			if count > 50 then
				rotations = {}
			end
			store.write(statePath, http:JSONEncode(rotations))
		end
	end

	local unitLabels: { string } = {}
	local idByLabel: { [string]: string } = {}
	for _, unit in world.allUnits() do
		local label = string.format("%s (%s)", unit.name, unit.rarity or "?")
		if idByLabel[label] then
			label = label .. " " .. unit.id
		end
		table.insert(unitLabels, label)
		idByLabel[label] = unit.id
	end

	run:toggle("enabled", {
		Text = "Auto summon",
		Default = false,
		Tooltip = "In the lobby: summons on the banner below until a wanted unit comes, the cap or the reserve",
	})
	run:dropdown("banner", { Text = "Banner", Values = BANNER_NAMES, Default = "Standard" })
	run:slider("reserve", {
		Text = "Keep at least",
		Default = 0,
		Min = 0,
		Max = 100000,
		Rounding = 0,
		Tooltip = "Gems (or Ethereal Coins) never spent",
	})
	local statusLabel = run:label(if world.isLobby() then "Idle" else "In a match: summons run in the lobby", true)
	do
		-- every status line also goes to the debug log
		local inner = statusLabel
		statusLabel = {
			SetText = function(_self: any, text: string)
				debugLog.log("summon", text)
				inner:SetText(text)
			end,
		} :: any
	end

	wanted:dropdown("units", {
		Text = "Wanted units",
		Values = unitLabels,
		Multi = true,
		Default = {},
		Tooltip = "Units worth summoning for. Pick from every unit in the game",
	})
	wanted:toggle("lobby", {
		Text = "Go back to the lobby for them",
		Default = false,
		Tooltip = "In a match: when a run ends and a wanted unit is on the banner, go to the lobby to summon it",
	})

	local bannerLabel = bannerBox:label("Reading the banner...", true)

	local function wantedSet(): { [string]: boolean }
		local out: { [string]: boolean } = {}
		local value = wanted.options.units.Value
		if type(value) == "table" then
			for label, on in value do
				local id = idByLabel[label]
				if on and id then
					out[id] = true
				end
			end
		end
		return out
	end

	local function currentBanner(): world.Banner?
		local banners = world.banners()
		return banners[BANNERS[run.options.banner.Value or "Standard"] or "Banner1"]
	end

	local function rotationOf(banner: world.Banner): string
		return rules.bannerKey(banner.name, banner.units)
	end

	local function refreshBanner()
		local banner = currentBanner()
		if not banner then
			bannerLabel:SetText(
				if world.isLobby() then "No banner found" else "The banner is only shown in the lobby"
			)
			return
		end
		markSeen()
		local want = wantedSet()
		local lines = {}
		for _, id in banner.units do
			table.insert(
				lines,
				(if want[id] then "* " else "  ")
					.. world.unitName(id)
					.. " ("
					.. tostring(world.unitRarity(id) or "?")
					.. ")"
			)
		end
		local rotation = rotations[rotationOf(banner)]
		table.insert(
			lines,
			string.format(
				"%d %s a summon, changes every hour%s",
				banner.price,
				banner.currency,
				if rotation
					then string.format(
						"\nThis rotation: %d summoned%s",
						rotation.done,
						if rotation.finished then ", done" else ""
					)
					else ""
			)
		)
		bannerLabel:SetText(table.concat(lines, "\n"))
	end

	local function finish(banner: world.Banner, why: string)
		local key = rotationOf(banner)
		local rotation = rotations[key] or { done = 0 }
		rotation.finished = true
		rotations[key] = rotation
		saveRotations()
		statusLabel:SetText("Done with this banner: " .. why)
	end

	local function off(): boolean
		return not run.toggles.enabled.Value or not world.isLobby()
	end

	local function summonLoop()
		while not off() do
			local banner = currentBanner()
			if not banner then
				statusLabel:SetText("No banner found")
				await.seconds(REFRESH, { abort = off })
				continue
			end
			local want = wantedSet()
			local onBanner = rules.wantedOn(banner.units, want)
			local key = rotationOf(banner)
			local rotation = rotations[key] or { done = 0 }
			if next(want) == nil then
				statusLabel:SetText("Pick the units you want under Wanted units")
				await.seconds(REFRESH, { abort = off })
				continue
			end
			if #onBanner == 0 then
				statusLabel:SetText("Waiting for a wanted unit on the banner")
				await.seconds(REFRESH, { abort = off })
				continue
			end
			if rotation.finished then
				statusLabel:SetText("This rotation is done; waiting for the next banner")
				await.seconds(REFRESH, { abort = off })
				continue
			end
			local currencies = world.currencies()
			local have = currencies and tonumber(currencies[banner.currency]) or 0
			local amount, why = rules.nextSummon({
				have = have,
				price = banner.price,
				batch = banner.max,
				reserve = run.options.reserve.Value,
				done = rotation.done,
				cap = 0,
			})
			if amount < 1 then
				finish(banner, tostring(why) .. " (" .. math.floor(have) .. " " .. banner.currency .. ")")
				continue
			end
			statusLabel:SetText(string.format("Summoning %d (%d %s)", amount, math.floor(have), banner.currency))
			local pulled, problem = world.summon(banner.name, amount)
			if not pulled then
				statusLabel:SetText("The game refused: " .. tostring(problem))
				deps.notify("Summon", tostring(problem))
				finish(banner, tostring(problem))
				continue
			end
			rotation.done += #pulled
			rotations[key] = rotation
			saveRotations()
			local hits = {}
			for _, id in pulled do
				if want[id] then
					table.insert(hits, world.unitName(id))
				end
			end
			if #hits > 0 then
				local text = "Pulled " .. table.concat(hits, ", ")
				deps.notify("Summon hit", text)
				if deps.alert then
					local names = {}
					for _, id in pulled do
						table.insert(names, world.unitName(id))
					end
					deps.alert("Summon hit", { text, "All: " .. table.concat(names, ", ") })
				end
				do
					finish(banner, text)
					continue
				end
			end
			refreshBanner()
			await.seconds(SUMMON_GAP, { abort = off })
		end
	end

	local function start()
		if run.toggles.enabled.Value and world.isLobby() then
			deps.jobs:run(JOB, summonLoop)
		end
	end

	run.toggles.enabled:OnChanged(function()
		if run.toggles.enabled.Value then
			start()
		else
			deps.jobs:cancel(JOB)
			statusLabel:SetText("Idle")
		end
	end)
	wanted.options.units:OnChanged(refreshBanner)
	run.options.banner:OnChanged(refreshBanner)

	local refresher = task.spawn(function()
		while true do
			pcall(refreshBanner)
			task.wait(REFRESH)
		end
	end)
	deps.ready(start)

	return {
		busy = function(): boolean
			if not run.toggles.enabled.Value or not world.isLobby() then
				return false
			end
			-- holds the lobby while there is a rotation to summon on
			local banner = currentBanner()
			if not banner then
				return false
			end
			local rotation = rotations[rotationOf(banner)]
			if rotation and rotation.finished then
				return false
			end
			return #rules.wantedOn(banner.units, wantedSet()) > 0
		end,
		wantsLobby = function(): boolean
			if not wanted.toggles.lobby.Value or next(wantedSet()) == nil then
				return false
			end
			local banner = currentBanner()
			if not banner then
				-- in a match: go and look once the hour has turned since the banner was last seen
				local seen = seenHour()
				return seen == nil or seen < hourNow()
			end
			if #rules.wantedOn(banner.units, wantedSet()) == 0 then
				return false
			end
			local rotation = rotations[rotationOf(banner)]
			return not (rotation and rotation.finished)
		end,
		destroy = function()
			deps.jobs:cancel(JOB)
			if coroutine.status(refresher) ~= "dead" then
				pcall(task.cancel, refresher)
			end
		end,
	}
end

return summon
end

__bundleModules["games/animecrossover/debug"] = function()
--!strict
-- the debug log testers paste back: what playback did, skipped and why, what each recording kept, what auto join
-- and auto summon tried, how runs ended, and every script warning or error. kept in <folder>/debug.log so it
-- survives the lobby <-> match teleports; the Player tab copies it to the clipboard and clears it

local sottoro = __bundleRequire("sottoro")

local debugLog = {}

local MAX_LINES = 1500
-- buffered lines are written this often, so a busy playback does not write a file every step
local FLUSH_EVERY = 2

local path: string? = nil
local store: any = nil
local buffer: { string } = {}
local lastByKind: { [string]: string } = {}
local flusher: thread? = nil
local errorWatch: RBXScriptConnection? = nil

local function where(): string
	local ok, text = pcall(function()
		local storage = game:GetService("ReplicatedStorage")
		local rules = storage:FindFirstChild("ReplicatedInfoFolder")
		rules = rules and rules:FindFirstChild("GameRules")
		if not rules then
			return "lobby"
		end
		local stage = rules:FindFirstChild("StageID")
		local waves = rules:FindFirstChild("TotalWaves")
		local wave = waves and waves:FindFirstChild("CurrentWave")
		local stats = game:GetService("Players").LocalPlayer:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return string.format(
			"%s w%s c%s",
			tostring(stage and (stage :: any).Value or "?"),
			tostring(wave and (wave :: any).Value or "?"),
			tostring(coins and math.floor((coins :: any).Value) or "?")
		)
	end)
	return if ok then text else "?"
end

local function flush()
	if #buffer == 0 or not store or not path then
		return
	end
	local old = store.read(path) or ""
	local text = old .. table.concat(buffer, "\n") .. "\n"
	table.clear(buffer)
	-- keep the newest MAX_LINES
	local lines = string.split(text, "\n")
	if #lines > MAX_LINES then
		text = table.concat(lines, "\n", #lines - MAX_LINES + 1)
	end
	store.write(path, text)
end

-- starts the log: the file, the flush loop and the error watch. a no-op when the executor has no files
function debugLog.start(folder: string, version: string)
	store = sottoro.files.detect()
	if not store then
		return
	end
	path = folder .. "/debug.log"
	debugLog.log(
		"start",
		"loaded v" .. version .. " in " .. (if game.PlaceId == 17399149936 then "the lobby" else "a match")
	)
	if not flusher then
		flusher = task.spawn(function()
			while true do
				task.wait(FLUSH_EVERY)
				pcall(flush)
			end
		end)
	end
	if not errorWatch then
		local ok, logService = pcall(game.GetService, game, "LogService")
		if ok then
			errorWatch = logService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
				if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
					return
				end
				local lower = string.lower(message)
				if string.find(lower, "anime crossover", 1, true) or string.find(lower, "animecrossover", 1, true) then
					debugLog.log("error", message)
				end
			end)
		end
	end
end

-- one line: time, kind, stage / wave / coins, text. a kind's text identical to its last line is not repeated
function debugLog.log(kind: string, text: string)
	if lastByKind[kind] == text then
		return
	end
	lastByKind[kind] = text
	table.insert(
		buffer,
		string.format("%s [%s] %s | %s", os.date("%H:%M:%S"), kind, where(), (string.gsub(text, "\n", " / ")))
	)
end

function debugLog.text(): string
	pcall(flush)
	return (store and path and store.read(path)) or table.concat(buffer, "\n")
end

function debugLog.clear()
	table.clear(buffer)
	table.clear(lastByKind)
	if store and path then
		store.write(path, "")
	end
end

function debugLog.stop()
	pcall(flush)
	if flusher and coroutine.status(flusher) ~= "dead" then
		pcall(task.cancel, flusher)
	end
	flusher = nil
	if errorWatch then
		errorWatch:Disconnect()
		errorWatch = nil
	end
end

return debugLog
end

__bundleModules["games/animecrossover/rules"] = function()
--!strict
-- the joiner's and the run's decisions as plain functions, so they test offline. the game calls live in world.luau

local rules = {}

type StageView = { id: string, infinite: boolean }

-- index of a difficulty in the game's order, 0 for none / unknown
function rules.difficultyIndex(order: { string }, name: string?): number
	if not name then
		return 0
	end
	return table.find(order, name) or 0
end

-- story progression: the first stage (in play order) not yet cleared on a difficulty, walking difficulties
-- from Normal up to `upTo`. cleared[stageId] is the highest difficulty cleared there. infinite stages are
-- never picked. nil when everything up to `upTo` is cleared
function rules.nextStory(
	stages: { StageView },
	cleared: { [string]: string },
	order: { string },
	upTo: string
): (StageView?, string?)
	local limit = rules.difficultyIndex(order, upTo)
	for index = 1, limit do
		local difficulty = order[index]
		for _, stage in stages do
			if not stage.infinite and rules.difficultyIndex(order, cleared[stage.id]) < index then
				return stage, difficulty
			end
		end
	end
	return nil, nil
end

-- the game unlocks one difficulty past the highest cleared (StageInfo.is_difficulty_unlocked)
function rules.difficultyUnlocked(order: { string }, cleared: string?, wanted: string): boolean
	local index = rules.difficultyIndex(order, wanted)
	return index > 0 and index <= rules.difficultyIndex(order, cleared) + 1
end

-- what to send when a run ends, in order: the first the game accepts wins. "next" only after a win with a
-- next level (the game hides the button otherwise)
type EndPrefs = { action: string, won: boolean, hasNext: boolean }

function rules.endChoice(prefs: EndPrefs): string?
	if prefs.action == "Next stage" then
		if prefs.won and prefs.hasNext then
			return "nextLevel"
		end
		return "replay"
	elseif prefs.action == "Replay" then
		return "replay"
	elseif prefs.action == "Lobby" then
		return "backToLobby"
	elseif prefs.action == "Next stage, lobby when none" then
		if prefs.won and prefs.hasNext then
			return "nextLevel"
		end
		return "backToLobby"
	end
	return nil
end

rules.END_ACTIONS = { "Next stage", "Next stage, lobby when none", "Replay", "Lobby" }

-- the wanted units a banner shows right now, in banner order
function rules.wantedOn(bannerUnits: { string }, wanted: { [string]: boolean }): { string }
	local out = {}
	for _, id in bannerUnits do
		if wanted[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- a banner rotation, as one string: the same units mean the same rotation
function rules.bannerKey(bannerName: string, bannerUnits: { string }): string
	return bannerName .. ":" .. table.concat(bannerUnits, ",")
end

type SummonPlan = {
	have: number,
	price: number,
	-- summons per call, 1 or the banner's MaxSummon
	batch: number,
	-- currency kept back
	reserve: number,
	-- summons made this rotation and the cap for one rotation (0 = no cap)
	done: number,
	cap: number,
}

-- how many to summon in the next call, or 0 and why not
function rules.nextSummon(plan: SummonPlan): (number, string?)
	if plan.price <= 0 then
		return 0, "unknown price"
	end
	local left = if plan.cap > 0 then plan.cap - plan.done else math.huge
	if left <= 0 then
		return 0, "summon cap reached for this banner"
	end
	local affordable = math.floor((plan.have - plan.reserve) / plan.price)
	if affordable < 1 then
		return 0, "not enough to summon"
	end
	local amount = math.min(plan.batch, affordable, left)
	-- the game's buttons send 1 or a full batch: a short batch is sent as singles
	if amount < plan.batch then
		amount = 1
	end
	return amount, nil
end

-- auto upgrade -------------------------------------------------------------------------------------------------

type UnitView = {
	key: any,
	-- next upgrade's cost per path, nil when that path is done or locked
	cost: { number? },
	-- next upgrade index per path (starts at 1)
	level: { number },
}

rules.UPGRADE_PATHS = { "Top", "Bottom", "Top, then bottom", "Bottom, then top", "Cheapest" }

-- the paths to try for a unit, in order, for a path setting
local function pathOrder(setting: string): { number }
	if setting == "Top" then
		return { 1 }
	elseif setting == "Bottom" then
		return { 2 }
	elseif setting == "Bottom, then top" then
		return { 2, 1 }
	end
	return { 1, 2 }
end

-- the cheapest affordable upgrade across all units: the unit, the path and its cost. maxLevel caps the upgrade
-- index per path (0 = no cap). nil when nothing is affordable
function rules.nextUpgrade(
	units: { UnitView },
	setting: string,
	money: number,
	reserve: number,
	maxLevel: number
): (any?, number?, number?)
	local budget = money - reserve
	local bestKey, bestPath, bestCost = nil, nil, math.huge
	for _, unit in units do
		local order = pathOrder(setting)
		for _, path in order do
			local cost = unit.cost[path]
			local underCap = maxLevel <= 0 or unit.level[path] <= maxLevel
			if cost and underCap then
				if cost <= budget and cost < bestCost then
					bestKey, bestPath, bestCost = unit.key, path, cost
				end
				-- an ordered setting finishes the first path before the second; "Cheapest" weighs both
				if setting ~= "Cheapest" then
					break
				end
			end
		end
	end
	if bestKey == nil then
		return nil, nil, nil
	end
	return bestKey, bestPath, bestCost
end

-- skip votes stop at the wave limit; 0 = no limit
function rules.shouldSkip(wave: number, skipUntil: number): boolean
	return skipUntil <= 0 or wave < skipUntil
end

return rules
end

__bundleModules["games/animecrossover/macro/panel"] = function()
--!strict
-- the Macro tab, cut down to what gets used: pick or create a macro, Record, Play, how steps are timed, which macro
-- each stage plays (and a default), a small step editor and sharing. the decisions live in player.luau /
-- recorder.luau / library.luau, the game hooks in live.luau
--
-- Record records INTO the selected macro (an empty one made by typing a name and pressing Enter, or one to redo; the
-- old steps are copied to macros_backup first). playback picks the macro bound to this stage, then the default,
-- then the selected one, so a farm that moves stage to stage plays the right macro on each

local sottoro = __bundleRequire("sottoro")
local format = __bundleRequire("games/animecrossover/macro/format")
local library = __bundleRequire("games/animecrossover/macro/library")
local live = __bundleRequire("games/animecrossover/macro/live")
local match = __bundleRequire("games/animecrossover/match")
local player = __bundleRequire("games/animecrossover/macro/player")
local recorder = __bundleRequire("games/animecrossover/macro/recorder")
local world = __bundleRequire("games/animecrossover/world")

local debugLog = __bundleRequire("games/animecrossover/debug")

local await = sottoro.await
local capability = sottoro.capability
local services = sottoro.services

local panel = {}

type Deps = {
	ui: any,
	jobs: any,
	notify: (title: string, text: string) -> (),
	match: match.Match?,
	folder: string,
}

type Panel = {
	playing: () -> boolean,
	destroy: () -> (),
}

local PLAY_JOB = "animecrossover/macro/play"
local NONE = "None"

local TRIGGERS: { [string]: player.Trigger } = {
	["Wave + seconds"] = "wavetime",
	["Wave"] = "wave",
	["Money only"] = "money",
}
local TRIGGER_NAMES = { "Wave + seconds", "Wave", "Money only" }

-- fixed playback settings that used to be toggles: re-place gone units, skip units not equipped, play sells,
-- targeting and the game's auto upgrade, skip a stuck step after 90 s
local STEP_DELAY = 0.15
local STEP_TIMEOUT = 90

local function json(): format.Json
	local http = services.get("HttpService")
	return {
		encode = function(value: any): string
			return http:JSONEncode(value)
		end,
		decode = function(text: string): any
			return http:JSONDecode(text)
		end,
	}
end

function panel.build(deps: Deps): Panel
	local ui = deps.ui
	local store = sottoro.files.detect()
	local codec = json()
	local lib: library.Library? = if store then library.new(deps.folder, store :: any, codec) else nil
	local currentMatch = deps.match

	local main = ui:groupbox("Macro", "left", "Macro", "clapperboard")
	local stages = ui:groupbox("Macro", "right", "Stage macros", "map")
	local edit = ui:groupbox("Macro", "right", "Edit", "pencil")
	local share = ui:groupbox("Macro", "left", "Share", "share-2")

	local function names(): { string }
		return if lib then lib:names() else {}
	end

	-- the macro ------------------------------------------------------------------------------------------------

	if not lib then
		main:label("This executor cannot save files, so macros cannot be kept.", true)
	end
	main:dropdown("selected", { Text = "Macro", Values = names(), AllowNull = true, keepPicks = true })
	local summaryLabel = main:label("No macro selected", true)

	local function selected(): string?
		local value = main.options.selected.Value
		return if type(value) == "string" and value ~= "" then value else nil
	end

	local refreshLists: () -> ()

	local function describe()
		local name = selected()
		if not name or not lib then
			summaryLabel:SetText("No macro selected. Type a name below and press Enter to make one")
			return
		end
		local macro, problem = lib:load(name)
		if not macro then
			summaryLabel:SetText(tostring(problem))
			return
		end
		local summary = format.summary(macro)
		local units = {}
		for id, count in summary.places do
			table.insert(units, world.unitName(id) .. (if count > 1 then " x" .. count else ""))
		end
		table.sort(units)
		summaryLabel:SetText(
			if summary.steps == 0
				then "Empty. Turn on Record in a match and play the stage"
				else string.format(
					"%d steps, %d upgrades, to wave %d\nUnits: %s",
					summary.steps,
					summary.upgrades,
					summary.lastWave,
					if #units > 0 then table.concat(units, ", ") else "none"
				)
		)
	end

	main:input("newName", {
		Text = "New macro",
		Default = "",
		Placeholder = "type a name, press Enter",
		Finished = true,
		ignore = true,
		Callback = function(text: string)
			if not lib or text == "" then
				return
			end
			local name = library.cleanName(text)
			if lib:exists(name) then
				deps.notify("Macro", name .. " already exists; selected it")
			else
				local macro = format.new(name, world.stageId())
				macro.createdAt = os.time()
				local ok, problem = lib:save(macro)
				if not ok then
					deps.notify("Macro", tostring(problem))
					return
				end
				deps.notify("Macro", "Made " .. name .. ". Turn on Record to fill it")
			end
			main.options.newName:SetValue("")
			refreshLists()
			main.options.selected:SetValue(name)
		end,
	})

	-- record ---------------------------------------------------------------------------------------------------

	local recording: live.Watch? = nil
	local recordingMacro: format.Macro? = nil
	local saver: thread? = nil
	local recordLabel: any

	local function saveRecording()
		if lib and recordingMacro then
			lib:save(recordingMacro)
		end
	end

	local function stopRecording()
		local active = recording
		if not active then
			return
		end
		recording = nil
		active.stop()
		if saver and coroutine.status(saver) ~= "dead" then
			pcall(task.cancel, saver)
		end
		saver = nil
		saveRecording()
		if recordingMacro then
			debugLog.log("record", "stop: " .. recordingMacro.name .. ", " .. #recordingMacro.steps .. " steps")
			recordLabel:SetText("Saved " .. recordingMacro.name .. ", " .. #recordingMacro.steps .. " steps")
		end
		refreshLists()
	end

	local function startRecording(): boolean
		if not currentMatch then
			deps.notify("Macro", "Recording works inside a match")
			return false
		end
		if not lib then
			deps.notify("Macro", "This executor cannot save files")
			return false
		end
		-- records into the selected macro only while it is empty (one just made with a name and Enter); a macro with
		-- steps is never overwritten by a Record: a new one is made beside it
		local name = selected()
		local existing = if name then lib:load(name) else nil
		if not name or (existing and #existing.steps > 0) then
			local base = library.cleanName((world.stageId() or "macro") .. " " .. os.date("%m-%d %H%M"))
			local candidate, n = base, 2
			while lib:exists(candidate) do
				candidate = base .. " (" .. n .. ")"
				n += 1
			end
			if name then
				deps.notify("Macro", name .. " already has steps, so this records into " .. candidate)
			end
			name = candidate
		end
		local target = name :: string
		local macro = format.new(target, world.stageId())
		macro.createdAt = os.time()
		local matchNow = currentMatch :: match.Match
		local rec = recorder.new(macro, {
			wave = world.wave,
			elapsed = function()
				return matchNow:elapsed()
			end,
			waveElapsed = function()
				return matchNow:waveElapsed()
			end,
		})
		recording = live.record(rec)
		debugLog.log("record", "start into " .. target)
		recordingMacro = macro
		lib:save(macro)
		refreshLists()
		main.options.selected:SetValue(target)
		recordLabel:SetText("Recording " .. target .. ": 0 steps")
		local count = 0
		saver = task.spawn(function()
			while recording do
				if #macro.steps ~= count then
					for at = count + 1, #macro.steps do
						local step = macro.steps[at]
						debugLog.log(
							"record",
							string.format(
								"#%d %s%s tag %s wave %d +%.1fs%s",
								at,
								step.kind,
								if step.kind == "place" and step.unit then " " .. tostring(macro.units[step.unit]) else "",
								tostring(step.tag),
								step.wave,
								step.waveAt or 0,
								(if step.queued then " queued" else "")
									.. (if step.auto then " auto" else "")
									.. (if step.value ~= nil then " " .. tostring(step.value) else "")
							)
						)
					end
					count = #macro.steps
					saveRecording()
					recordLabel:SetText("Recording " .. target .. ": " .. count .. " steps")
				end
				task.wait(0.5)
			end
		end)
		return true
	end

	main:toggle("recording", {
		Text = "Record",
		Default = false,
		ignore = true,
		Tooltip = "Records into the selected macro (a new one when none is). Turn on before wave 1 and play",
		Callback = function(on: boolean)
			if on then
				if not recording and not startRecording() then
					task.defer(function()
						main.toggles.recording:SetValue(false)
					end)
				end
			else
				stopRecording()
			end
		end,
	})
	recordLabel = main:label("", true)

	-- play -----------------------------------------------------------------------------------------------------

	main:dropdown("trigger", {
		Text = "Play steps by",
		Values = TRIGGER_NAMES,
		Default = "Wave + seconds",
		Tooltip = "Wave + seconds: each step at its wave, as far into it as recorded. Places never wait for coins",
	})
	local playLabel = main:label("", true)

	local playingName: string? = nil

	local function pickMacro(): (string?, string?)
		if not lib then
			return nil, nil
		end
		local levels = lib:bindings().levels
		-- this rift map, then the stage (a rift map with no macro of its own uses one bound to the whole rift)
		for _, key in { world.bindingKey(), world.stageId() } do
			local bound = key and levels[key]
			if bound and lib:exists(bound) then
				return bound, "stage"
			end
		end
		local default = lib:bindings().default
		if default and lib:exists(default) then
			return default, "default"
		end
		local chosen = selected()
		if chosen and lib:exists(chosen) then
			return chosen, "selected"
		end
		return nil, nil
	end

	local function off(): boolean
		return not main.toggles.play.Value
	end

	local function playOneRun()
		local matchNow = currentMatch :: match.Match
		local runId = matchNow:runId()
		local name, why = pickMacro()
		if not name then
			playLabel:SetText("No macro for this stage: bind one, set a default or select one")
			await.when(function()
				name, why = pickMacro()
				return name ~= nil or matchNow:result() ~= nil or matchNow:runId() ~= runId
			end, math.huge, { abort = off, interval = 1 })
			if not name then
				return
			end
		end
		local macro, problem = (lib :: library.Library):load(name :: string)
		if not macro then
			playLabel:SetText(tostring(problem))
			return
		end
		playingName = name
		local runner = player.new(macro, live.world(matchNow), {
			trigger = TRIGGERS[main.options.trigger.Value] or "wavetime",
			skipMissing = true,
			replaceDead = true,
			playSkips = false,
			stepTimeout = STEP_TIMEOUT,
		})
		-- a playback started mid run (a reload, or Play turned on late) takes over the units already standing on its
		-- spots instead of placing them a second time
		local claimed: { [Instance]: boolean } = {}
		local adopted = runner:adopt(function(unitId: string, pos: { number }): any?
			local spot = Vector3.new(pos[1], pos[2], pos[3])
			for _, model in world.myUnitsAndQueued() do
				local origin = world.unitValue(model, "HMRPOrigin")
				if
					not claimed[model]
					and world.alive(model)
					and world.unitValue(model, "UnitID") == unitId
					and typeof(origin) == "Vector3"
					and (origin - spot).Magnitude < 1.5
				then
					claimed[model] = true
					return model
				end
			end
			return nil
		end)
		local header = name .. " (" .. tostring(why) .. ")" .. (if adopted > 0 then ", took over " .. adopted else "")
		debugLog.log("play", "start " .. header .. ", " .. #macro.steps .. " steps, by " .. tostring(main.options.trigger.Value))
		local function runOver(): boolean
			return matchNow:result() ~= nil or matchNow:runId() ~= runId
		end
		local lastText = ""
		local function show(text: string)
			if text ~= lastText then
				lastText = text
				playLabel:SetText(text)
			end
		end
		while not off() and not runner:finished() and not runOver() do
			local event = runner:step()
			if event.status == "did" then
				debugLog.log("play", "did " .. runner:describe(event.index))
			elseif event.status == "skipped" then
				debugLog.log("skip", runner:describe(event.index) .. ": " .. tostring(event.reason))
			elseif event.status == "waiting" then
				debugLog.log("wait", runner:describe() .. ": " .. tostring(event.reason))
			end
			local stats = runner.stats
			local counts =
				string.format("placed %d, upgraded %d, skipped %d", stats.placed, stats.upgraded, stats.skipped)
			if event.status == "did" then
				show(header .. "\n" .. (runner.index - 1) .. " / " .. #macro.steps .. ", " .. counts)
				-- a backlog (waves skipped fast) plays out without the gap, a frame apart
				local nextStep = macro.steps[runner.index]
				if nextStep and nextStep.wave < world.wave() then
					task.wait()
				else
					task.wait(STEP_DELAY)
				end
			elseif event.status == "skipped" then
				show(header .. "\nskipped " .. runner:describe(event.index) .. ": " .. tostring(event.reason))
				task.wait(0.05)
			elseif event.status == "waiting" then
				show(header .. "\n" .. runner:describe() .. ": " .. tostring(event.reason) .. "\n" .. counts)
				task.wait(0.15)
			else
				break
			end
		end
		playingName = nil
		debugLog.log(
			"play",
			string.format(
				"end at step %d / %d: placed %d, upgraded %d, skipped %d, places refused %d",
				runner.index,
				#macro.steps,
				runner.stats.placed,
				runner.stats.upgraded,
				runner.stats.skipped,
				runner.stats.failedPlaces
			)
		)
		if runner:finished() then
			show(header .. "\nfinished, " .. runner.stats.done .. " steps")
		elseif runOver() then
			show(header .. "\nthe run ended at step " .. runner.index)
		else
			show("Stopped at step " .. runner.index)
		end
	end

	-- one player per run: a replay or next stage resets the match in place and gets a fresh player and macro pick
	local function runPlayback()
		if not currentMatch or not lib then
			playLabel:SetText("Playback works inside a match")
			return
		end
		local matchNow = currentMatch :: match.Match
		while not off() do
			local runId = matchNow:runId()
			if matchNow:result() == nil then
				playOneRun()
			end
			if off() then
				return
			end
			playLabel:SetText("Waiting for the next run")
			await.when(function()
				return matchNow:runId() ~= runId
			end, math.huge, { abort = off })
		end
	end

	main:toggle("play", {
		Text = "Play",
		Default = false,
		Tooltip = "Plays this stage's macro, else the default, else the selected one",
		Callback = function(on: boolean)
			if on then
				deps.jobs:run(PLAY_JOB, runPlayback)
			else
				deps.jobs:cancel(PLAY_JOB)
				playingName = nil
				playLabel:SetText("")
			end
		end,
	})

	main:button("Delete selected", function()
		local name = selected()
		if lib and name then
			lib:delete(name)
			deps.notify("Macro", "Deleted " .. name)
			refreshLists()
		end
	end, "Removes the file and every stage binding to it", true)

	-- stage macros ---------------------------------------------------------------------------------------------

	-- pick a mode, then its stage, the way the Join list reads. keys are stage ids (the challenge rift per map)
	local MODE_OF: { [string]: string } = {
		Story = "Story",
		Infinity = "Story",
		Raid = "Raid",
		ElementalCaverns = "Elemental Caverns",
		ChallengeRift = "Challenge Rift",
		DailyChallenge = "Daily / Weekly",
		ChaosBoss = "Chaos Boss",
		InfLB = "Infinity Leaderboard",
		ForgottenMemory = "Forgotten Memory",
		ArtifactRift = "Artifact Rift",
	}
	local MODE_ORDER = {
		"Story",
		"Raid",
		"Elemental Caverns",
		"Challenge Rift",
		"Daily / Weekly",
		"Chaos Boss",
		"Infinity Leaderboard",
		"Forgotten Memory",
		"Artifact Rift",
	}
	local modeStages: { [string]: { string } } = {}
	local stageIdOf: { [string]: string } = {}
	local labelOf: { [string]: string } = {}
	local modeOfKey: { [string]: string } = {}
	local function addStage(mode: string, label: string, key: string)
		if labelOf[key] then
			return
		end
		modeStages[mode] = modeStages[mode] or {}
		table.insert(modeStages[mode], label)
		stageIdOf[label] = key
		labelOf[key] = label
		modeOfKey[key] = mode
	end
	for _, stage in world.storyStages() do
		addStage(
			"Story",
			string.format(
				"%s %s: %s",
				stage.worldName,
				if stage.infinite then "Infinite" else tostring(stage.number),
				stage.name
			),
			stage.id
		)
	end
	-- the rift always reports c01s01 but lands on a random map, so its macros are bound per map
	for _, map in world.RIFT_MAPS do
		addStage("Challenge Rift", "On " .. map, world.RIFT_STAGE .. "@" .. map)
	end
	for _, stage in world.allStages() do
		local mode = MODE_OF[stage.kind]
		if mode and stage.kind ~= "ChallengeRift" then
			addStage(mode, stage.name .. " (" .. stage.id .. ")", stage.id)
		end
	end
	local modes: { string } = {}
	for _, mode in MODE_ORDER do
		if modeStages[mode] then
			table.insert(modes, mode)
		end
	end
	local here = world.bindingKey()
	local hereMode = here and modeOfKey[here] or modes[1]
	local syncing = false

	stages:dropdown("mode", { Text = "Mode", Values = modes, Default = hereMode, ignore = true })
	stages:dropdown("stage", {
		Text = "Stage",
		Values = modeStages[hereMode or ""] or {},
		Default = (here and labelOf[here]) or (modeStages[hereMode or ""] or {})[1],
		ignore = true,
	})
	stages:dropdown("macro", {
		Text = "Plays",
		Values = { NONE, table.unpack(names()) },
		Default = NONE,
		ignore = true,
		Tooltip = "None: this stage plays the default macro",
	})
	stages:dropdown("default", {
		Text = "Default macro",
		Values = { NONE, table.unpack(names()) },
		Default = NONE,
		ignore = true,
		Tooltip = "Plays on every stage without a macro of its own",
	})
	local bindingsLabel = stages:label("", true)

	local function pickedStage(): string?
		return stageIdOf[stages.options.stage.Value or ""]
	end

	local function showBindings()
		if not lib then
			return
		end
		local bindings = lib:bindings()
		local lines = {}
		for stage, name in bindings.levels do
			table.insert(lines, stage .. " -> " .. name)
		end
		table.sort(lines)
		bindingsLabel:SetText(if #lines > 0 then table.concat(lines, "\n") else "No stage has a macro yet")
		syncing = true
		local stageId = pickedStage()
		local bound = stageId and bindings.levels[stageId]
		stages.options.macro:SetValue(if bound and lib:exists(bound) then bound else NONE)
		stages.options.default:SetValue(
			if bindings.default and lib:exists(bindings.default) then bindings.default else NONE
		)
		syncing = false
	end

	local function picked(option: any): string?
		local value = option.Value
		return if type(value) == "string" and value ~= NONE and value ~= "" then value else nil
	end

	stages.options.mode:OnChanged(function()
		local list = modeStages[stages.options.mode.Value or ""] or {}
		stages.options.stage:SetValues(list)
		if not table.find(list, stages.options.stage.Value) then
			stages.options.stage:SetValue(list[1])
		end
		showBindings()
	end)
	stages.options.stage:OnChanged(showBindings)
	stages.options.macro:OnChanged(function()
		local stageId = pickedStage()
		if syncing or not lib or not stageId then
			return
		end
		local name = picked(stages.options.macro)
		if lib:bindings().levels[stageId] ~= name then
			lib:bind("level", stageId, name)
			showBindings()
		end
	end)
	stages.options.default:OnChanged(function()
		if syncing or not lib then
			return
		end
		local name = picked(stages.options.default)
		if lib:bindings().default ~= name then
			lib:bind("default", nil, name)
			showBindings()
		end
	end)

	-- edit -----------------------------------------------------------------------------------------------------

	edit:input("step", { Text = "Step number", Default = "1", Finished = false, ignore = true })
	local stepLabel = edit:label("", true)

	local function loadSelected(): format.Macro?
		local name = selected()
		if not lib or not name then
			deps.notify("Macro", "Select a macro first")
			return nil
		end
		local macro = lib:load(name)
		return macro
	end

	local function stepIndex(macro: format.Macro): number?
		local index = tonumber(edit.options.step.Value)
		if not index or index < 1 or index > #macro.steps then
			deps.notify("Macro", "Step " .. tostring(edit.options.step.Value) .. " is not in the macro")
			return nil
		end
		return math.floor(index)
	end

	local function describeStep(step: format.Step, macro: format.Macro): string
		local text: string = step.kind
		if step.kind == "place" and step.unit then
			text ..= " " .. world.unitName(macro.units[step.unit]) .. (if step.queued then " (queued)" else "")
		elseif step.kind == "upgrade" then
			text ..= " path " .. tostring(step.value) .. (if step.auto then " (auto)" else "")
		elseif step.kind == "ability" and step.ability then
			text ..= " " .. step.ability
		elseif step.value ~= nil then
			text ..= " " .. tostring(step.value)
		end
		return text .. (if step.tag then " #" .. step.tag else "") .. ", wave " .. step.wave
	end

	local function showStep()
		local name = selected()
		local macro = if lib and name then lib:load(name) else nil
		if not macro then
			stepLabel:SetText("")
			return
		end
		local index = tonumber(edit.options.step.Value) or 1
		local lines = {}
		for at = math.max(1, index - 1), math.min(#macro.steps, index + 1) do
			table.insert(
				lines,
				(if at == index then "> " else "  ") .. at .. ". " .. describeStep(macro.steps[at], macro)
			)
		end
		stepLabel:SetText(if #lines > 0 then table.concat(lines, "\n") else "No steps")
	end

	local function saveEdit(macro: format.Macro, note: string)
		local ok, problem = (lib :: library.Library):save(macro)
		deps.notify("Macro", if ok then note else tostring(problem))
		describe()
		showStep()
	end

	local function swapSteps(macro: format.Macro, a: number, b: number): boolean
		macro.steps[a], macro.steps[b] = macro.steps[b], macro.steps[a]
		if format.validate(macro) then
			macro.steps[a], macro.steps[b] = macro.steps[b], macro.steps[a]
			deps.notify("Macro", "That would act on a unit before it is placed")
			return false
		end
		return true
	end

	edit:button("Show step", showStep)
	edit:button("Delete step", function()
		local macro = loadSelected()
		local index = macro and stepIndex(macro)
		if macro and index then
			local step = macro.steps[index]
			if step.kind == "place" then
				-- a place takes every later step on its unit with it
				local tag = step.tag
				for at = #macro.steps, index, -1 do
					if macro.steps[at].tag == tag then
						table.remove(macro.steps, at)
					end
				end
			else
				table.remove(macro.steps, index)
			end
			saveEdit(macro, "Deleted step " .. index)
		end
	end)
	edit:button("Move step up", function()
		local macro = loadSelected()
		local index = macro and stepIndex(macro)
		if macro and index and index > 1 and swapSteps(macro, index, index - 1) then
			edit.options.step:SetValue(tostring(index - 1))
			saveEdit(macro, "Moved step up")
		end
	end)
	edit:button("Move step down", function()
		local macro = loadSelected()
		local index = macro and stepIndex(macro)
		if macro and index and index < #macro.steps and swapSteps(macro, index, index + 1) then
			edit.options.step:SetValue(tostring(index + 1))
			saveEdit(macro, "Moved step down")
		end
	end)
	edit:input("wave", {
		Text = "Set its wave, press Enter",
		Default = "",
		Finished = true,
		ignore = true,
		Callback = function(text: string)
			local macro = loadSelected()
			local index = macro and stepIndex(macro)
			local wave = tonumber(text)
			if macro and index and wave then
				macro.steps[index].wave = math.max(0, math.floor(wave))
				saveEdit(macro, "Step " .. index .. " now runs on wave " .. math.floor(wave))
			end
		end,
	})

	local unitLabels: { string } = {}
	local unitIdOfLabel: { [string]: string } = {}
	for _, unit in world.allUnits() do
		local label = unit.name .. " (" .. unit.id .. ")"
		table.insert(unitLabels, label)
		unitIdOfLabel[label] = unit.id
	end
	edit:dropdown("from", { Text = "Replace unit", Values = {}, AllowNull = true, ignore = true })
	edit:dropdown("to", { Text = "With", Values = unitLabels, AllowNull = true, ignore = true })
	edit:button("Replace in this macro", function()
		local macro = loadSelected()
		local from = unitIdOfLabel[edit.options.from.Value or ""]
		local to = unitIdOfLabel[edit.options.to.Value or ""]
		if macro and from and to then
			format.replaceUnit(macro, from, to)
			saveEdit(macro, "Replaced " .. world.unitName(from) .. " with " .. world.unitName(to))
			refreshLists()
		end
	end)

	-- share ----------------------------------------------------------------------------------------------------

	share:button("Copy selected", function()
		local name = selected()
		local text = if lib and name then lib:export(name) else nil
		if not text or not name then
			return
		end
		if capability.get().clipboard(text) then
			deps.notify("Macro", "Copied " .. name)
		else
			deps.notify("Macro", "No clipboard here; the file is " .. deps.folder .. "/macros/" .. name .. ".json")
		end
	end)
	share:input("importText", {
		Text = "Paste a macro, press Enter",
		Default = "",
		Placeholder = "the json, or a message with it inside",
		Finished = true,
		ignore = true,
		Callback = function(text: string)
			if not lib or text == "" then
				return
			end
			local macro, problem = lib:import(text, nil)
			if not macro then
				deps.notify("Macro", "Import failed: " .. tostring(problem))
				return
			end
			share.options.importText:SetValue("")
			deps.notify("Macro", "Imported " .. macro.name .. " (" .. #macro.steps .. " steps)")
			refreshLists()
			main.options.selected:SetValue(macro.name)
		end,
	})

	refreshLists = function()
		local list = names()
		main.options.selected:SetValues(list)
		syncing = true
		stages.options.macro:SetValues({ NONE, table.unpack(list) })
		stages.options.default:SetValues({ NONE, table.unpack(list) })
		local fromLabels = {}
		local name = selected()
		local macro = if lib and name then lib:load(name) else nil
		if macro then
			for _, id in macro.units do
				table.insert(fromLabels, world.unitName(id) .. " (" .. id .. ")")
			end
		end
		edit.options.from:SetValues(fromLabels)
		syncing = false
		describe()
		showBindings()
	end

	main.options.selected:OnChanged(function()
		refreshLists()
		showStep()
	end)
	refreshLists()

	return {
		playing = function()
			return playingName ~= nil
		end,
		destroy = function()
			stopRecording()
			deps.jobs:cancel(PLAY_JOB)
		end,
	}
end

return panel
end

__bundleModules["games/animecrossover/macro/recorder"] = function()
--!strict
-- turns the actions a player takes into macro steps (adapted from the Anime Adventures recorder). the live side
-- reports each action it saw land in the game; this file only bookkeeps tags, waves and times, so it runs offline
--
-- a model placed before recording started has no tag. actions on it are counted and dropped rather than
-- guessed at, and the panel says how many were dropped

local format = __bundleRequire("games/animecrossover/macro/format")

local recorder = {}

type Clock = {
	wave: () -> number,
	-- seconds since the run started
	elapsed: () -> number,
	-- seconds since the current wave started
	waveElapsed: () -> number,
}

type Options = {
	skips: boolean?,
	targets: boolean?,
}

type Recorder = {
	macro: format.Macro,
	untracked: number,
	place: (self: Recorder, unitId: string, model: any, pos: { number }, cost: number?, queued: boolean?) -> number,
	-- an ultimate used by hand
	ability: (self: Recorder, model: any, name: string) -> (),
	-- the game's auto ultimate switch on one ultimate
	autoAbility: (self: Recorder, model: any, name: string, on: boolean) -> (),
	upgrade: (self: Recorder, model: any, path: number, cost: number?, auto: boolean?) -> (),
	-- the game's auto upgrade switched on a unit: the path, or 0 for off
	autoUpgrade: (self: Recorder, model: any, path: number) -> (),
	sell: (self: Recorder, model: any) -> (),
	target: (self: Recorder, model: any, mode: string) -> (),
	skip: (self: Recorder) -> (),
	tagOf: (self: Recorder, model: any) -> number?,
}

type Fields = {
	macro: format.Macro,
	untracked: number,
	_clock: Clock,
	_options: Options,
	-- weak, so a sold model's entry does not keep it alive
	_tags: { [any]: number },
}

local Recorder = {}
Recorder.__index = Recorder

type Impl = typeof(setmetatable({} :: Fields, Recorder))

-- macro is the one being appended to: a fresh one, or a loaded one to record on top of
function recorder.new(macro: format.Macro, clock: Clock, options: Options?): Recorder
	local self: Fields = {
		macro = macro,
		untracked = 0,
		_clock = clock,
		_options = options or {},
		_tags = setmetatable({}, { __mode = "k" }) :: any,
	}
	return (setmetatable(self, Recorder) :: any) :: Recorder
end

local function push(self: Impl, step: { [string]: any })
	step.wave = self._clock.wave()
	step.at = self._clock.elapsed()
	step.waveAt = self._clock.waveElapsed()
	table.insert(self.macro.steps, step :: any)
end

function Recorder.tagOf(self: Impl, model: any): number?
	return self._tags[model]
end

function Recorder.place(self: Impl, unitId: string, model: any, pos: { number }, cost: number?, queued: boolean?): number
	local tag = format.nextTag(self.macro)
	self._tags[model] = tag
	push(self, {
		kind = "place",
		unit = format.unitIndex(self.macro, unitId),
		tag = tag,
		pos = { pos[1], pos[2], pos[3] },
		cost = cost,
		queued = if queued then true else nil,
	})
	return tag
end

local function tagged(self: Impl, model: any): number?
	local tag = self._tags[model]
	if not tag then
		self.untracked += 1
	end
	return tag
end

function Recorder.autoAbility(self: Impl, model: any, name: string, on: boolean)
	local tag = tagged(self, model)
	if tag then
		push(self, { kind = "autoability", tag = tag, ability = name, value = on })
	end
end

function Recorder.ability(self: Impl, model: any, name: string)
	local tag = tagged(self, model)
	if tag then
		push(self, { kind = "ability", tag = tag, ability = name })
	end
end

function Recorder.upgrade(self: Impl, model: any, path: number, cost: number?, auto: boolean?)
	local tag = tagged(self, model)
	if tag then
		push(self, { kind = "upgrade", tag = tag, value = path, cost = cost, auto = if auto then true else nil })
	end
end

function Recorder.autoUpgrade(self: Impl, model: any, path: number)
	local tag = tagged(self, model)
	if tag then
		push(self, { kind = "autoupgrade", tag = tag, value = path })
	end
end

function Recorder.sell(self: Impl, model: any)
	local tag = tagged(self, model)
	if tag then
		self._tags[model] = nil
		push(self, { kind = "sell", tag = tag })
	end
end

function Recorder.target(self: Impl, model: any, mode: string)
	if self._options.targets == false then
		return
	end
	local tag = tagged(self, model)
	if tag then
		push(self, { kind = "target", tag = tag, value = mode })
	end
end

function Recorder.skip(self: Impl)
	if self._options.skips == false then
		return
	end
	push(self, { kind = "skip" })
end

return recorder
end

__bundleModules["games/animecrossover/macro/format"] = function()
--!strict
-- the macro file format, adapted from the Anime Adventures one. a macro is a list of steps over a palette of unit
-- catalogue ids (u006001), never slots, so one recorded on one account plays on any account with the same units
-- equipped in any slots.
-- placed units are addressed by a tag the place step gives them; later steps name the tag, and
-- playback binds each tag to whatever model its place step produced
--
-- decode never throws: a pasted macro from a stranger is untrusted text, and every problem comes
-- back as one readable line naming the step it is in

local format = {}

format.NAME = "sottoro-acd-macro"
format.VERSION = 1

type Kind = "place" | "upgrade" | "sell" | "target" | "skip" | "wait" | "autoupgrade" | "ability" | "autoability"

type Step = {
	kind: Kind,
	-- place: index into units
	unit: number?,
	-- place creates it, upgrade/sell/target act on it
	tag: number?,
	-- place: the root position the game was sent (hit point plus the unit's HMRPHeight)
	pos: { number }?,
	-- wave the action happened on, 0 before the first wave
	wave: number,
	-- seconds since the run started
	at: number,
	-- seconds into its wave
	waveAt: number?,
	-- what it cost when recorded, for display only: playback asks the game for the live cost
	cost: number?,
	-- upgrade: the path, 1 (top) or 2 (bottom). target: the targeting mode (First, Last, Strongest ...).
	-- autoupgrade: the path the game's auto upgrade was set to, 0 when it was turned off
	value: any,
	-- upgrade: done by the game's auto upgrade while it was on; playback leaves it to the game again
	auto: boolean?,
	-- place: it was queued (placed without the coins, the game's "Phantom" unit); playback queues it too
	queued: boolean?,
	-- ability: the ultimate's name
	ability: string?,
	-- wait: hold until this wave (and at, when set)
	untilWave: number?,
}

type Macro = {
	format: string,
	version: number,
	name: string,
	-- stage id it was recorded on (w01s01), when known
	map: string?,
	notes: string?,
	createdAt: number?,
	units: { string },
	steps: { Step },
}

type Json = {
	encode: (value: any) -> string,
	decode: (text: string) -> any,
}

local KINDS: { [string]: boolean } = {
	place = true,
	upgrade = true,
	sell = true,
	target = true,
	skip = true,
	wait = true,
	autoupgrade = true,
	ability = true,
	autoability = true,
}

-- kinds that act on a placed unit
local TAGGED: { [string]: boolean } = { upgrade = true, sell = true, target = true, autoupgrade = true, ability = true, autoability = true }

local MAX_STEPS = 5000

function format.new(name: string, map: string?): Macro
	return {
		format = format.NAME,
		version = format.VERSION,
		name = name,
		map = map,
		units = {},
		steps = {},
	}
end

local function round(n: number, places: number): number
	local scale = 10 ^ places
	return math.floor(n * scale + 0.5) / scale
end

function format.unitIndex(macro: Macro, unitId: string): number
	for index, id in macro.units do
		if id == unitId then
			return index
		end
	end
	table.insert(macro.units, unitId)
	return #macro.units
end

-- the next tag a place step should take
function format.nextTag(macro: Macro): number
	local highest = 0
	for _, step in macro.steps do
		if step.kind == "place" and step.tag and step.tag > highest then
			highest = step.tag
		end
	end
	return highest + 1
end

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function checkStep(step: any, index: number, unitCount: number, placed: { [number]: boolean }): string?
	local where = "step " .. index
	if type(step) ~= "table" then
		return where .. ": not an object"
	end
	if not KINDS[step.kind] then
		return where .. ": unknown kind " .. tostring(step.kind)
	end
	if not isNumber(step.wave) or not isNumber(step.at) then
		return where .. ": wave and at must be numbers"
	end
	if step.kind == "place" then
		if not isNumber(step.unit) or step.unit < 1 or step.unit > unitCount or step.unit % 1 ~= 0 then
			return where .. ": place names unit " .. tostring(step.unit) .. ", the macro has " .. unitCount
		end
		if not isNumber(step.tag) then
			return where .. ": place has no tag"
		end
		if placed[step.tag] then
			return where .. ": tag " .. step.tag .. " is placed twice"
		end
		local pos = step.pos
		if type(pos) ~= "table" or not isNumber(pos[1]) or not isNumber(pos[2]) or not isNumber(pos[3]) then
			return where .. ": place has no position"
		end
		placed[step.tag] = true
	elseif TAGGED[step.kind] then
		if step.kind == "upgrade" and step.value ~= 1 and step.value ~= 2 then
			return where .. ": upgrade has no path (1 or 2)"
		end
		if step.kind == "autoupgrade" and step.value ~= 0 and step.value ~= 1 and step.value ~= 2 then
			return where .. ": autoupgrade has no path (0, 1 or 2)"
		end
		if (step.kind == "ability" or step.kind == "autoability") and type(step.ability) ~= "string" then
			return where .. ": ability has no ultimate name"
		end
		if not isNumber(step.tag) or not placed[step.tag] then
			return where
				.. ": "
				.. step.kind
				.. " refers to tag "
				.. tostring(step.tag)
				.. ", which no earlier step places"
		end
	elseif step.kind == "wait" then
		if not isNumber(step.untilWave) then
			return where .. ": wait has no wave"
		end
	end
	return nil
end

function format.validate(macro: any): string?
	if type(macro) ~= "table" then
		return "not a macro"
	end
	if macro.format ~= format.NAME then
		return "not a sottoro Anime Crossover Defense macro"
	end
	if not isNumber(macro.version) then
		return "missing version"
	end
	if macro.version > format.VERSION then
		return "made by a newer version (" .. macro.version .. "), update the script"
	end
	if type(macro.name) ~= "string" then
		return "missing name"
	end
	if type(macro.units) ~= "table" or type(macro.steps) ~= "table" then
		return "missing units or steps"
	end
	for index, id in macro.units do
		if type(id) ~= "string" or id == "" then
			return "unit " .. tostring(index) .. " is not a unit id"
		end
	end
	if #macro.steps > MAX_STEPS then
		return "too many steps (" .. #macro.steps .. ")"
	end
	local placed: { [number]: boolean } = {}
	for index, step in macro.steps do
		local problem = checkStep(step, index, #macro.units, placed)
		if problem then
			return problem
		end
	end
	return nil
end

-- only the fields the format knows survive, so an imported file cannot smuggle anything along
local STEP_FIELDS =
	{ "kind", "unit", "tag", "pos", "wave", "at", "waveAt", "cost", "value", "untilWave", "auto", "queued", "ability" }

local function cleanStep(step: any): Step
	local out: any = {}
	for _, field in STEP_FIELDS do
		out[field] = step[field]
	end
	if out.pos then
		out.pos = { round(out.pos[1], 3), round(out.pos[2], 3), round(out.pos[3], 3) }
	end
	out.at = round(out.at, 2)
	if type(out.waveAt) == "number" then
		out.waveAt = round(out.waveAt, 2)
	else
		out.waveAt = nil
	end
	local valueType = type(out.value)
	if valueType ~= "nil" and valueType ~= "string" and valueType ~= "number" and valueType ~= "boolean" then
		out.value = nil
	end
	return out
end

local function clean(macro: any): Macro
	local steps = {}
	for _, step in macro.steps do
		table.insert(steps, cleanStep(step))
	end
	local units = {}
	for _, id in macro.units do
		table.insert(units, id)
	end
	return {
		format = format.NAME,
		version = format.VERSION,
		name = macro.name,
		map = if type(macro.map) == "string" then macro.map else nil,
		notes = if type(macro.notes) == "string" then macro.notes else nil,
		createdAt = if isNumber(macro.createdAt) then macro.createdAt else nil,
		units = units,
		steps = steps,
	}
end

function format.encode(macro: Macro, json: Json): string
	return json.encode(clean(macro))
end

-- pasted text often carries a code fence or a sentence around the json; the object is cut out of it
local function extractObject(text: string): string?
	local first = string.find(text, "{", 1, true)
	if not first then
		return nil
	end
	local last: number? = nil
	local at = first
	while true do
		local found = string.find(text, "}", at, true)
		if not found then
			break
		end
		last = found
		at = found + 1
	end
	if not last then
		return nil
	end
	return string.sub(text, first, last)
end

function format.decode(text: string, json: Json): (Macro?, string?)
	if type(text) ~= "string" or text == "" then
		return nil, "nothing to import"
	end
	local body = extractObject(text)
	if not body then
		return nil, "no macro in the text"
	end
	local ok, value = pcall(json.decode, body)
	if not ok then
		return nil, "the text is not valid json"
	end
	local problem = format.validate(value)
	if problem then
		return nil, problem
	end
	return clean(value), nil
end

function format.copy(macro: Macro): Macro
	return clean(macro)
end

-- swaps every place of one unit for another, the "replace macro unit" tool. the palette entry is
-- rewritten, so the tags and every later step follow it
function format.replaceUnit(macro: Macro, fromId: string, toId: string): boolean
	local changed = false
	for index, id in macro.units do
		if id == fromId then
			macro.units[index] = toId
			changed = true
		end
	end
	return changed
end

-- the place steps per unit id and the highest upgrade each tag reaches, for the macro's summary
type Summary = { steps: number, places: { [string]: number }, upgrades: number, lastWave: number }

function format.summary(macro: Macro): Summary
	local places: { [string]: number } = {}
	local upgrades = 0
	local lastWave = 0
	for _, step in macro.steps do
		if step.kind == "place" and step.unit then
			local id = macro.units[step.unit]
			places[id] = (places[id] or 0) + 1
		elseif step.kind == "upgrade" then
			upgrades += 1
		end
		if step.wave > lastWave then
			lastWave = step.wave
		end
	end
	return { steps = #macro.steps, places = places, upgrades = upgrades, lastWave = lastWave }
end

return format
end

__bundleModules["games/animecrossover/macro/player"] = function()
--!strict
-- plays a macro one step at a time (adapted from the Anime Adventures player). the player decides, the world acts:
-- everything that touches the game sits behind World, so the whole decision table runs offline in tests
--
-- each call to step() does at most one game action and says why it did not when it did not. the
-- runner loop owns the pacing; the player never yields or waits on its own
--
-- what can go wrong, and what happens:
--   not enough money        wait (the reason line shows have / need)
--   wave or time not yet     wait
--   unit not owned           the place and every step on its tag are skipped, or playback stops
--   placement refused        nudged to nearby spots, then the tag is given up and its steps skipped
--   bound unit died or sold  its later steps are skipped, or it is placed again when allowed
--   upgrade at max           skipped
--   a step stuck too long    skipped after the timeout, so one bad step never stalls a whole run

local format = __bundleRequire("games/animecrossover/macro/format")

local player = {}

-- wave: its wave has come. wavetime: its wave, and as many seconds into it as when recorded.
-- time: seconds since the run started. money: as soon as it can be paid for. money gates every one
type Trigger = "wave" | "wavetime" | "money" | "time"

type World = {
	money: () -> number,
	wave: () -> number,
	-- seconds since the run started
	elapsed: () -> number,
	waveElapsed: () -> number,
	-- the equipped slot holding this catalogue id, nil when not equipped
	resolve: (unitId: string) -> any?,
	placeCost: (slot: any) -> number?,
	-- true while the slot is at its placement cap
	placeBlocked: (slot: any) -> boolean,
	-- yields until the game answers; the model it made, or nil and why
	place: (slot: any, pos: { number }) -> (any, string?),
	alive: (model: any) -> boolean,
	-- nil when the path is at its last upgrade
	upgradeCost: (model: any, path: number) -> number?,
	upgrade: (model: any, path: number) -> (boolean, string?),
	sell: (model: any) -> boolean,
	target: (model: any, mode: any) -> boolean,
	-- sets the game's own auto upgrade on a unit: path 1 or 2, 0 for off
	autoUpgrade: (model: any, path: number) -> boolean,
	-- the next upgrade index on a path (starts at 1), for an auto upgrade off that must wait for the game
	upgradeLevel: ((model: any, path: number) -> number)?,
	-- sets the game's auto ultimate switch on one ultimate; false while the ultimate is not there yet
	autoAbility: ((model: any, name: string, on: boolean) -> boolean)?,
	-- uses the unit's ultimate by name; false while it is not ready
	ability: ((model: any, name: string) -> boolean)?,
	-- true while a placed unit is still queued (placed without the coins)
	queued: ((model: any) -> boolean)?,
	skip: () -> boolean,
	-- true for a unit sold on purpose outside the macro (the Run tab's sell at a wave): never re-placed
	retired: ((model: any) -> boolean)?,
}

type Options = {
	trigger: Trigger?,
	-- step to start from, for resuming part way
	startAt: number?,
	-- catalogue id swaps applied when resolving units
	replace: { [string]: string }?,
	-- skip a missing unit's steps instead of stopping
	skipMissing: boolean?,
	-- place a bound unit again when it is gone before its later steps
	replaceDead: boolean?,
	playSkips: boolean?,
	-- flip the game's auto upgrade as recorded and leave its upgrades to it (false: buy every upgrade step)
	playAutoUpgrade: boolean?,
	playSells: boolean?,
	playTargets: boolean?,
	-- seconds a step may wait on something other than money before it is skipped
	stepTimeout: number?,
	-- offsets in studs tried around a refused placement
	nudges: { { number } }?,
}

type Event = {
	status: "did" | "waiting" | "skipped" | "done" | "stopped",
	index: number,
	reason: string?,
}

type Stats = { done: number, skipped: number, placed: number, upgraded: number, failedPlaces: number }

type Player = {
	macro: format.Macro,
	index: number,
	stats: Stats,
	step: (self: Player) -> Event,
	-- binds place steps to units already standing (a playback restarted mid run); returns how many
	adopt: (self: Player, find: (unitId: string, pos: { number }) -> any?) -> number,
	describe: (self: Player, index: number?) -> string,
	finished: (self: Player) -> boolean,
}

-- a ring of small offsets, closest first. a refused place is almost always a neighbour's hitbox or
-- the path's edge, which a stud or so fixes
local DEFAULT_NUDGES: { { number } } = {
	{ 0.75, 0 },
	{ -0.75, 0 },
	{ 0, 0.75 },
	{ 0, -0.75 },
	{ 1.5, 0 },
	{ -1.5, 0 },
	{ 0, 1.5 },
	{ 0, -1.5 },
	{ 1.5, 1.5 },
	{ -1.5, -1.5 },
	{ 1.5, -1.5 },
	{ -1.5, 1.5 },
	{ 3, 0 },
	{ -3, 0 },
	{ 0, 3 },
	{ 0, -3 },
}

local DEFAULT_TIMEOUT = 90

-- a refused place is tried again this many times, this many seconds apart, before its tag is given up: a unit
-- or an enemy standing on the spot for a moment, or a refusal that clears, must not cost the run its unit
local PLACE_TRIES = 6
local PLACE_RETRY_GAP = 3

type Fields = {
	macro: format.Macro,
	index: number,
	stats: Stats,
	_world: World,
	_options: Options,
	_trigger: Trigger,
	-- tag -> the model it is bound to
	_bound: { [number]: any },
	-- tags whose place step was given up; their steps are skipped
	_dead: { [number]: boolean },
	-- tag -> refused place rounds so far, and when the last one was
	_placeTries: { [number]: number },
	-- later place steps already done out of order while an upgrade saved up for its coins
	_early: { [number]: boolean },
	_placeTriedAt: { [number]: number },
	-- tag -> index of the place step that made it, for replaceDead
	_placeOf: { [number]: number },
	_waitingSince: number?,
	_waitingIndex: number?,
	_stopped: string?,
}

local Player = {}
Player.__index = Player

type Impl = typeof(setmetatable({} :: Fields, Player))

function player.new(macro: format.Macro, world: World, options: Options?): Player
	local opts: Options = options or {}
	local self: Fields = {
		macro = macro,
		index = math.max(1, opts.startAt or 1),
		stats = { done = 0, skipped = 0, placed = 0, upgraded = 0, failedPlaces = 0 },
		_world = world,
		_options = opts,
		_trigger = opts.trigger or "wave",
		_bound = {},
		_dead = {},
		_placeOf = {},
		_placeTries = {},
		_early = {},
		_placeTriedAt = {},
		_stopped = nil,
	}
	for index, step in macro.steps do
		if step.kind == "place" and step.tag then
			self._placeOf[step.tag] = index
		end
	end
	return (setmetatable(self, Player) :: any) :: Player
end

local function unitIdOf(self: Impl, step: format.Step): string
	local id = self.macro.units[step.unit :: number]
	local replace = self._options.replace
	if replace and replace[id] then
		return replace[id]
	end
	return id
end

function Player.describe(self: Impl, index: number?): string
	local at = index or self.index
	local step = self.macro.steps[at]
	if not step then
		return "finished"
	end
	local text = "#" .. at .. " " .. step.kind
	if step.kind == "place" then
		text ..= " " .. unitIdOf(self, step) .. " (tag " .. tostring(step.tag) .. ")"
	elseif step.tag then
		local placeIndex = self._placeOf[step.tag]
		local placeStep = placeIndex and self.macro.steps[placeIndex]
		text ..= " tag " .. step.tag .. (if placeStep then " " .. unitIdOf(self, placeStep) else "")
	elseif step.kind == "wait" then
		text ..= " until wave " .. tostring(step.untilWave)
	end
	return text .. " @ wave " .. step.wave
end

function Player.finished(self: Impl): boolean
	return self._stopped ~= nil or self.index > #self.macro.steps
end

local function advance(self: Impl, status: "did" | "skipped", reason: string?): Event
	local index = self.index
	self.index += 1
	-- place steps already done ahead of their turn
	while self._early[self.index] do
		self._early[self.index] = nil
		self.index += 1
		self.stats.done += 1
	end
	self._waitingSince = nil
	self._waitingIndex = nil
	if status == "did" then
		self.stats.done += 1
	else
		self.stats.skipped += 1
	end
	return { status = status, index = index, reason = reason }
end

-- a wait that is not about money counts toward the step timeout. money is exempt: a slow economy is
-- the macro working as recorded, not a stuck step
local function wait(self: Impl, reason: string, countsTowardTimeout: boolean): Event
	if countsTowardTimeout then
		if self._waitingIndex ~= self.index then
			self._waitingIndex = self.index
			self._waitingSince = self._world.elapsed()
		end
		local since = self._waitingSince :: number
		if self._world.elapsed() - since > (self._options.stepTimeout or DEFAULT_TIMEOUT) then
			return advance(self, "skipped", "timed out: " .. reason)
		end
	end
	return { status = "waiting", index = self.index, reason = reason }
end

local function triggerReady(self: Impl, step: format.Step): string?
	local world = self._world
	if self._trigger == "wave" then
		local wave = world.wave()
		if wave < step.wave then
			return "wave " .. wave .. " / " .. step.wave
		end
	elseif self._trigger == "wavetime" then
		local wave = world.wave()
		if wave < step.wave then
			return "wave " .. wave .. " / " .. step.wave
		end
		local into = world.waveElapsed()
		if wave == step.wave and step.waveAt and into < step.waveAt then
			return string.format("wave %d at %.0fs / %.0fs", wave, into, step.waveAt)
		end
	elseif self._trigger == "time" then
		local now = world.elapsed()
		if now < step.at then
			return string.format("time %.0fs / %.0fs", now, step.at)
		end
	end
	return nil
end

local function moneyReady(self: Impl, cost: number?): string?
	if not cost then
		return nil
	end
	local have = self._world.money()
	if have < cost then
		return "money " .. math.floor(have) .. " / " .. math.ceil(cost)
	end
	return nil
end

local function offset(pos: { number }, nudge: { number }): { number }
	return { pos[1] + nudge[1], pos[2], pos[3] + nudge[2] }
end

-- tries the recorded spot, then the nudges. the money check already passed, so a refusal here is
-- about the spot (or a cap the game did not tell us about)
local function tryPlace(self: Impl, uuid: any, step: format.Step): (any, string?)
	local world = self._world
	local pos = step.pos :: { number }
	local model, why = world.place(uuid, pos)
	if model then
		return model, nil
	end
	for _, nudge in self._options.nudges or DEFAULT_NUDGES do
		model = world.place(uuid, offset(pos, nudge))
		if model then
			return model, nil
		end
	end
	return nil, why or "refused"
end

function Player.adopt(self: Impl, find: (unitId: string, pos: { number }) -> any?): number
	local count = 0
	for _, step in self.macro.steps do
		local tag = step.tag
		if step.kind == "place" and tag and self._bound[tag] == nil and step.pos then
			local model = find(unitIdOf(self, step), step.pos)
			if model then
				self._bound[tag] = model
				count += 1
			end
		end
	end
	return count
end

local function doPlace(self: Impl, step: format.Step): Event
	local world = self._world
	local tag = step.tag :: number
	local unitId = unitIdOf(self, step)
	-- already standing there (adopted from before a restart): nothing to place
	local standing = self._bound[tag]
	if standing and world.alive(standing) then
		return advance(self, "did")
	end
	local uuid = world.resolve(unitId)
	if not uuid then
		if self._options.skipMissing == false then
			self._stopped = unitId .. " is not equipped"
			return { status = "stopped", index = self.index, reason = self._stopped }
		end
		self._dead[tag] = true
		return advance(self, "skipped", unitId .. " is not equipped")
	end
	if world.placeBlocked(uuid) then
		return wait(self, unitId .. " on cooldown or at its cap", true)
	end
	-- no wait for the coins: a place the coins do not cover yet is queued by the game ("Phantom") and lands by
	-- itself when they come, exactly like the player's own placement, so playback keeps the recorded timing
	local tries = self._placeTries[tag] or 0
	local triedAt = self._placeTriedAt[tag]
	if triedAt and world.elapsed() - triedAt < PLACE_RETRY_GAP then
		return wait(self, "placing " .. unitId .. " again (try " .. tries + 1 .. " of " .. PLACE_TRIES .. ")", false)
	end
	local model, why = tryPlace(self, uuid, step)
	if model then
		self._bound[tag] = model
		self._dead[tag] = nil
		self._placeTries[tag] = nil
		self._placeTriedAt[tag] = nil
		self.stats.placed += 1
		return advance(self, "did")
	end
	if why == "money" then
		return wait(self, "money", false)
	end
	tries += 1
	self._placeTries[tag] = tries
	self._placeTriedAt[tag] = world.elapsed()
	if tries < PLACE_TRIES then
		return wait(self, "place refused (" .. tostring(why) .. "), trying again", false)
	end
	self.stats.failedPlaces += 1
	self._dead[tag] = true
	return advance(self, "skipped", "could not place " .. unitId .. " after " .. tries .. " tries: " .. tostring(why))
end

-- the model a tagged step acts on. a unit that is gone is placed again when replaceDead is on, by
-- running its place step out of order once; otherwise the step is skipped
local function boundModel(self: Impl, step: format.Step): (any, Event?)
	local tag = step.tag :: number
	if self._dead[tag] then
		return nil, advance(self, "skipped", "tag " .. tag .. " was never placed")
	end
	local model = self._bound[tag]
	if model and self._world.alive(model) then
		return model, nil
	end
	local retired = self._world.retired
	if model and retired and retired(model) then
		self._dead[tag] = true
		return nil, advance(self, "skipped", "tag " .. tag .. " was sold by the Run tab")
	end
	if self._options.replaceDead and self._placeOf[tag] then
		local placeStep = self.macro.steps[self._placeOf[tag]]
		local uuid = self._world.resolve(unitIdOf(self, placeStep))
		if uuid and self._world.placeBlocked(uuid) then
			return nil, wait(self, "re-placing tag " .. tag .. ": on cooldown", true)
		end
		if uuid then
			local short = moneyReady(self, self._world.placeCost(uuid))
			if short then
				return nil, wait(self, "re-placing tag " .. tag .. ": " .. short, false)
			end
			local replaced = tryPlace(self, uuid, placeStep)
			if replaced then
				self._bound[tag] = replaced
				self.stats.placed += 1
				return replaced, nil
			end
		end
	end
	return nil, advance(self, "skipped", "tag " .. tag .. " is gone")
end

-- how many steps ahead a place may be pulled forward while an upgrade saves up
local LOOKAHEAD = 30

-- while the current step saves up for an upgrade, a later place whose time has come goes out now (the game queues
-- it if the coins are short): a placement never sits behind a pricey upgrade. true when one went out
local function placeAhead(self: Impl): boolean
	local world = self._world
	local steps = self.macro.steps
	for index = self.index + 1, math.min(#steps, self.index + LOOKAHEAD) do
		local step = steps[index]
		local tag = step.tag
		if step.kind == "place" and tag and not self._early[index] and self._bound[tag] == nil and not self._dead[tag] then
			if triggerReady(self, step) == nil then
				local uuid = world.resolve(unitIdOf(self, step))
				if uuid and not world.placeBlocked(uuid) then
					local model = tryPlace(self, uuid, step)
					if model then
						self._bound[tag] = model
						self._early[index] = true
						self.stats.placed += 1
						return true
					end
				end
			end
		end
	end
	return false
end

local PLAY_FLAG: { [string]: string } = {
	skip = "playSkips",
	sell = "playSells",
	target = "playTargets",
}

function Player.step(self: Impl): Event
	if self._stopped then
		return { status = "stopped", index = self.index, reason = self._stopped }
	end
	local step = self.macro.steps[self.index]
	if not step then
		return { status = "done", index = self.index }
	end

	local flag = PLAY_FLAG[step.kind]
	if flag and (self._options :: any)[flag] == false then
		return advance(self, "skipped", step.kind .. " steps are off")
	end

	local notYet = triggerReady(self, step)
	if notYet then
		return wait(self, notYet, false)
	end

	local world = self._world
	local kind = step.kind
	if kind == "place" then
		return doPlace(self, step)
	elseif kind == "wait" then
		local wave = world.wave()
		if wave < (step.untilWave :: number) then
			return wait(self, "wave " .. wave .. " / " .. tostring(step.untilWave), false)
		end
		return advance(self, "did")
	elseif kind == "skip" then
		world.skip()
		-- a skip vote that lost or came late changes nothing the macro depends on
		return advance(self, "did")
	end

	local model, settled = boundModel(self, step)
	if settled then
		return settled
	end
	-- a unit still queued for its coins cannot be upgraded, sold or targeted yet
	if world.queued and world.queued(model) then
		placeAhead(self)
		return wait(self, "waiting for the queued unit to land", false)
	end
	if kind == "autoability" then
		if world.autoAbility and world.autoAbility(model, step.ability :: string, step.value == true) then
			return advance(self, "did")
		end
		-- an ultimate an upgrade unlocks is not there until that upgrade lands
		return wait(self, "ultimate " .. tostring(step.ability) .. " not unlocked yet", true)
	end
	if kind == "ability" then
		if world.ability and world.ability(model, step.ability :: string) then
			return advance(self, "did")
		end
		return wait(self, "ultimate " .. tostring(step.ability) .. " not ready", true)
	end
	if kind == "autoupgrade" then
		if self._options.playAutoUpgrade == false then
			return advance(self, "skipped", "auto upgrade steps are off")
		end
		local path = tonumber(step.value) or 0
		if path == 0 and world.upgradeLevel then
			-- the game switches auto upgrade off by itself once a unit is maxed, and older recordings kept that as a
			-- step. a playback running behind would switch it off before the unit got there, so an off waits until
			-- the unit has every upgrade it had at this point of the recording; past the step timeout auto upgrade
			-- is simply left on (the game turns it off at the top anyway)
			local wanted = { 1, 1 }
			for at = 1, self.index - 1 do
				local earlier = self.macro.steps[at]
				if earlier.kind == "upgrade" and earlier.tag == step.tag then
					local p = if earlier.value == 2 then 2 else 1
					wanted[p] += 1
				end
			end
			for p = 1, 2 do
				local level = world.upgradeLevel(model, p)
				if level and level < wanted[p] then
					return wait(self, "auto upgrade still working (path " .. p .. " " .. level .. " / " .. wanted[p] .. ")", true)
				end
			end
		end
		world.autoUpgrade(model, path)
		return advance(self, "did")
	end
	if kind == "upgrade" then
		-- the game's auto upgrade, switched on by an earlier step, buys this one itself
		if step.auto and self._options.playAutoUpgrade ~= false then
			return advance(self, "did", "left to the game's auto upgrade")
		end
		local path = if step.value == 2 then 2 else 1
		local cost = world.upgradeCost(model, path)
		if cost == nil then
			return advance(self, "skipped", "path " .. path .. " already at its last upgrade")
		end
		local short = moneyReady(self, cost)
		if short then
			placeAhead(self)
			return wait(self, short, false)
		end
		local upgraded, why = world.upgrade(model, path)
		if upgraded then
			self.stats.upgraded += 1
			return advance(self, "did")
		end
		local reason = string.lower(tostring(why))
		-- a locked path stays locked for the rest of the run
		if string.find(reason, "locked", 1, true) then
			return advance(self, "skipped", "path " .. path .. " is locked")
		end
		-- the price was a guess and the coins fell short: that is a wait for coins, never a stuck step to skip
		if string.find(reason, "coin", 1, true) or string.find(reason, "money", 1, true) then
			placeAhead(self)
			return wait(self, "saving up for the upgrade", false)
		end
		return wait(self, "upgrade refused: " .. tostring(why), true)
	elseif kind == "sell" then
		world.sell(model)
		self._bound[step.tag :: number] = nil
		self._dead[step.tag :: number] = true
		return advance(self, "did")
	elseif kind == "target" then
		world.target(model, step.value)
		return advance(self, "did")
	end
	return advance(self, "skipped", "unknown step")
end

return player
end

__bundleModules["games/animecrossover/macro/live"] = function()
--!strict
-- the macro player's World over the real game, and the recorder's eyes. checked live 2026-11-28 on w01s01:
--   PlaceUnit answers (true, _, model); the model sits at workspace.Units.<folder>.<model> with Values.UnitID,
--   Values.HMRPOrigin (the exact root position the place was sent with), Values.Targeting, Values.Sold and
--   Values.UpgradeValues.Path1Upgrades / Path2Upgrades (next upgrade index, starts at 1)
--
-- recording watches those values instead of hooking anything: a new model of ours is a place, a path counter
-- rising is an upgrade on that path, Targeting changing is a target step, Sold / removal is a sell. a queued
-- "Phantom" unit (placed without the coins) is recorded when it turns real

local sottoro = __bundleRequire("sottoro")
local match = __bundleRequire("games/animecrossover/match")
local player = __bundleRequire("games/animecrossover/macro/player")
local recorder = __bundleRequire("games/animecrossover/macro/recorder")
local world = __bundleRequire("games/animecrossover/world")

local live = {}

function live.world(currentMatch: match.Match): player.World
	return {
		money = world.money,
		wave = function(): number
			return world.wave()
		end,
		elapsed = function(): number
			return currentMatch:elapsed()
		end,
		waveElapsed = function(): number
			return currentMatch:waveElapsed()
		end,
		resolve = function(unitId: string): any?
			return world.slotFor(unitId)
		end,
		placeCost = function(slot: any): number?
			return world.placeCost(slot)
		end,
		placeBlocked = function(slot: any): boolean
			local fresh = world.slotFor(slot.unitId)
			-- Placements counts down as units go out: none left means the unit is at its cap
			return fresh ~= nil and fresh.cap > 0 and fresh.placements <= 0
		end,
		place = function(slot: any, pos: { number }): (any, string?)
			local fresh = world.slotFor(slot.unitId) or slot
			return world.place(fresh, Vector3.new(pos[1], pos[2], pos[3]))
		end,
		alive = function(model: any): boolean
			return world.alive(model)
		end,
		upgradeCost = function(model: any, path: number): number?
			return world.upgradeCost(model, path)
		end,
		upgrade = function(model: any, path: number): (boolean, string?)
			return world.upgrade(model, path)
		end,
		sell = function(model: any): boolean
			return world.sell(model)
		end,
		target = function(model: any, mode: any): boolean
			return type(mode) == "string" and world.setTarget(model, mode)
		end,
		ability = function(model: any, name: string): boolean
			for _, ultimate in world.ultimates(model) do
				if ultimate.name == name then
					return ultimate.ready and world.useUltimate(model, ultimate)
				end
			end
			return false
		end,
		upgradeLevel = function(model: any, path: number): number
			return world.upgradeLevel(model, path)
		end,
		autoAbility = function(model: any, name: string, on: boolean): boolean
			for _, ultimate in world.ultimates(model) do
				if ultimate.name == name then
					if ultimate.auto == on then
						return true
					end
					return world.setAutoUltimate(model, ultimate, on)
				end
			end
			return false
		end,
		queued = function(model: any): boolean
			return world.isQueued(model)
		end,
		autoUpgrade = function(model: any, path: number): boolean
			return world.setGameAutoUpgrade(model, if path == 1 or path == 2 then path else nil)
		end,
		skip = function(): boolean
			return world.startNextWave()
		end,
	}
end

type Watch = { stop: () -> () }

local function vectorOf(value: any): { number }?
	if typeof(value) == "Vector3" then
		return { value.X, value.Y, value.Z }
	end
	return nil
end

-- watches our units and feeds the recorder. models already standing when it starts are left untagged
local function watchRecord(rec: recorder.Recorder): Watch
	local connections: { RBXScriptConnection } = {}
	local perModel: { [Instance]: { RBXScriptConnection } } = {}
	local known: { [Instance]: boolean } = {}
	-- queued (Phantom) models already waiting to turn real
	local pending: { [Instance]: boolean } = {}
	local scanning = true

	local function drop(model: Instance)
		for _, connection in perModel[model] or {} do
			connection:Disconnect()
		end
		perModel[model] = nil
	end

	local function sold(model: Instance)
		if rec:tagOf(model) then
			rec:sell(model)
		end
		drop(model)
	end

	local function track(model: Instance)
		local values = model:FindFirstChild("Values")
		local unitId = world.unitValue(model, "UnitID")
		local pos = vectorOf(world.unitValue(model, "HMRPOrigin"))
		if not values or type(unitId) ~= "string" or not pos then
			return
		end
		local slot = world.slotFor(unitId)
		rec:place(unitId, model, pos, slot and world.placeCost(slot))

		local list: { RBXScriptConnection } = {}
		perModel[model] = list

		-- the game's auto upgrade (Values attribute AutoUpgradePath, set by SetAutoUpgrade): its switch is a step,
		-- and the upgrades the game makes while it is on are marked auto, so playback flips the same switch
		-- and leaves those upgrades to the game instead of chasing each one
		local autoPath = world.gameAutoUpgradePath(model)
		if autoPath then
			rec:autoUpgrade(model, autoPath)
		end
		table.insert(
			list,
			values:GetAttributeChangedSignal("AutoUpgradePath"):Connect(function()
				local path = world.gameAutoUpgradePath(model)
				if path ~= autoPath then
					local was = autoPath
					autoPath = path
					-- the game turns it off by itself on a maxed path: that is not the player's switch
					if path == nil and was and world.upgradeCost(model, was) == nil then
						return
					end
					rec:autoUpgrade(model, path or 0)
				end
			end)
		)

		local upgrades = values:FindFirstChild("UpgradeValues")
		for path = 1, 2 do
			local counter = upgrades and upgrades:FindFirstChild("Path" .. path .. "Upgrades")
			if counter and counter:IsA("ValueBase") then
				local last = tonumber((counter :: any).Value) or 1
				table.insert(
					list,
					(counter :: any).Changed:Connect(function(value: any)
						local now = tonumber(value) or last
						for _ = last + 1, now do
							rec:upgrade(model, path, nil, autoPath ~= nil)
						end
						last = now
					end)
				)
			end
		end
		local targeting = values:FindFirstChild("Targeting")
		if targeting and targeting:IsA("ValueBase") then
			table.insert(
				list,
				(targeting :: any).Changed:Connect(function(mode: any)
					if type(mode) == "string" then
						rec:target(model, mode)
					end
				end)
			)
		end
		local soldValue = values:FindFirstChild("Sold")
		if soldValue and soldValue:IsA("ValueBase") then
			table.insert(
				list,
				(soldValue :: any).Changed:Connect(function(value: any)
					if value == true then
						sold(model)
					end
				end)
			)
		end
		table.insert(
			list,
			model.AncestryChanged:Connect(function()
				if model.Parent == nil and perModel[model] then
					sold(model)
				end
			end)
		)
	end

	local function consider(model: Instance)
		if known[model] or not model:IsA("Model") or not model:FindFirstChild("Values") then
			return
		end
		if not world.isMine(model) then
			return
		end
		if model:GetAttribute("Phantom") == true then
			-- queued until affordable: recorded once the server makes it real
			if pending[model] then
				return
			end
			pending[model] = true
			local waiting: RBXScriptConnection
			waiting = model:GetAttributeChangedSignal("Phantom"):Connect(function()
				if model:GetAttribute("Phantom") ~= true then
					waiting:Disconnect()
					pending[model] = nil
					consider(model)
				end
			end)
			table.insert(connections, waiting)
			return
		end
		-- its unit id and spot replicate a moment after the model: the scan comes back for it until they have
		if type(world.unitValue(model, "UnitID")) ~= "string" or typeof(world.unitValue(model, "HMRPOrigin")) ~= "Vector3" then
			return
		end
		known[model] = true
		track(model)
	end

	-- what stands now is untagged; actions on it count as untracked
	for _, model in world.myUnits() do
		known[model] = true
	end

	local units = workspace:FindFirstChild("Units")
	if units then
		table.insert(
			connections,
			units.DescendantAdded:Connect(function(child: Instance)
				if child:IsA("Model") then
					-- Values and its children replicate a moment after the model
					task.delay(0.1, function()
						sottoro.await.when(function()
							return child:FindFirstChild("Values") ~= nil
								and world.unitValue(child, "HMRPOrigin") ~= nil
								and world.unitValue(child, "PlayerID") ~= nil
						end, 3)
						consider(child)
					end)
				end
			end)
		)
	end

	---@note: a queued (Phantom) placement was never recorded: the ghost is not ours yet when it appears, and turning
	---real adds nothing new under workspace.Units, so the DescendantAdded watch never saw it. a scan of our units
	---twice a second records any unit that is real and untracked, however the game made it
	task.spawn(function()
		while scanning do
			for _, model in world.myUnits() do
				if not known[model] then
					consider(model)
				end
			end
			task.wait(0.5)
		end
	end)

	return {
		stop = function()
			scanning = false
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
			for model in perModel do
				drop(model)
			end
		end,
	}
end


-- reads what the game's placement code holds while a unit is being placed: the ghost model it moves with the mouse
-- (its root is the position PlaceUnit is sent), the slot number and the unit id. found by shape, not by index, so
-- a game update that reorders the upvalues does not break it
local function placingState(fn: any): (Vector3?, string?, string?)
	local getUpvalues = (debug :: any).getupvalues or getupvalues
	if type(getUpvalues) ~= "function" then
		return nil, nil, nil
	end
	local ok, upvalues = pcall(getUpvalues, fn)
	if not ok or type(upvalues) ~= "table" then
		return nil, nil, nil
	end
	local pos: Vector3?, slot: string?, unitId: string? = nil, nil, nil
	for _, value in upvalues do
		if typeof(value) == "Instance" and value:IsA("Model") then
			local root = value:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				pos = root.Position
			end
		elseif type(value) == "number" and slot == nil then
			slot = tostring(value)
		elseif type(value) == "string" and string.match(value, "^u%d%d%d%d%d%d$") then
			unitId = value
		end
	end
	return pos, slot, unitId
end

-- records by wrapping the game's own unit functions, the way the Anime Adventures recorder wraps its endpoint:
-- each action is kept the moment the player makes it, with what the game was sent. playback goes straight to the
-- remotes (world.place / world.upgrade ...), so it is never recorded. the game's own auto upgrade runs on the
-- server, so its upgrades are still read off the unit's counters. falls back to watching values when the game's
-- module is not there
function live.record(rec: recorder.Recorder): Watch
	local actions = world.unitActions()
	local patch = sottoro.patch
	if type(actions) ~= "table" or not patch then
		return watchRecord(rec)
	end
	local patches: { any } = {}
	local connections: { RBXScriptConnection } = {}
	-- models whose upgrade a hand call is making right now, so the counter watch does not count it twice
	local manual: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

	local function swap(owner: any, key: string, make: (original: any) -> any)
		if type(owner) == "table" and type(rawget(owner, key)) == "function" then
			local ok, made = pcall(patch.field, owner, key, make)
			if ok then
				table.insert(patches, made)
			end
		end
	end

	-- the server's auto upgrade: its switch is recorded by the hook, its upgrades from the counters
	local function watchCounters(model: Instance)
		if watched[model] then
			return
		end
		watched[model] = true
		local values = model:FindFirstChild("Values")
		local upgrades = values and values:FindFirstChild("UpgradeValues")
		for path = 1, 2 do
			local counter = upgrades and upgrades:FindFirstChild("Path" .. path .. "Upgrades")
			if counter and counter:IsA("ValueBase") then
				local last = tonumber((counter :: any).Value) or 1
				table.insert(
					connections,
					(counter :: any).Changed:Connect(function(value: any)
						local now = tonumber(value) or last
						if not manual[model] and world.gameAutoUpgradePath(model) ~= nil then
							for _ = last + 1, now do
								rec:upgrade(model, path, nil, true)
							end
						end
						last = now
					end)
				)
			end
		end
	end

	-- placing: the global attempt_to_place_unit in the module's environment (UnitGameplayActions:1098)
	local env = getfenv and pcall(getfenv, actions.upgrade_unit) and getfenv(actions.upgrade_unit)
	if type(env) == "table" then
		swap(env, "attempt_to_place_unit", function(original: any)
			return function(...: any)
				local pos, slot, unitId = placingState(original)
				local before: { [Instance]: boolean } = {}
				for _, model in world.myUnitsAndQueued() do
					before[model] = true
				end
				local results = table.pack(original(...))
				if pos and unitId then
					task.spawn(function()
						local found: Instance? = nil
						sottoro.await.when(function()
							for _, model in world.myUnitsAndQueued() do
								if not before[model] and world.unitValue(model, "UnitID") == unitId then
									local origin = world.unitValue(model, "HMRPOrigin")
									if typeof(origin) ~= "Vector3" or (origin - (pos :: Vector3)).Magnitude < 2 then
										found = model
										return true
									end
								end
							end
							return false
						end, 3)
						if found then
							local placed = found :: Instance
							local at = pos :: Vector3
							local slotInfo = world.slotFor(unitId :: string)
							rec:place(unitId :: string, placed, { at.X, at.Y, at.Z }, slotInfo and world.placeCost(slotInfo), world.isQueued(placed))
							watchCounters(placed)
						end
					end)
				end
				return table.unpack(results, 1, results.n)
			end
		end)
	end

	swap(actions, "upgrade_unit", function(original: any)
		return function(model: any, path: any, ...: any)
			local levels = {}
			if typeof(model) == "Instance" then
				manual[model] = true
				for p = 1, 2 do
					levels[p] = world.upgradeLevel(model, p)
				end
			end
			local cost = if typeof(model) == "Instance" and (path == 1 or path == 2)
				then world.upgradeCost(model, path)
				else nil
			local results = table.pack(original(model, path, ...))
			if typeof(model) == "Instance" then
				task.spawn(function()
					-- the counter replicates a moment after the answer
					sottoro.await.when(function()
						return world.upgradeLevel(model, 1) > levels[1] or world.upgradeLevel(model, 2) > levels[2]
					end, 1.5)
					for p = 1, 2 do
						for _ = levels[p] + 1, world.upgradeLevel(model, p) do
							rec:upgrade(model, p, cost, false)
						end
					end
					manual[model] = nil
				end)
			end
			return table.unpack(results, 1, results.n)
		end
	end)

	swap(actions, "sell_unit", function(original: any)
		return function(model: any, ...: any)
			local results = table.pack(original(model, ...))
			if typeof(model) == "Instance" then
				task.spawn(function()
					-- a confirm dialog sells later, through a second call; only a sale that happened counts
					if sottoro.await.when(function()
						return not world.alive(model)
					end, 1.5) then
						rec:sell(model)
					end
				end)
			end
			return table.unpack(results, 1, results.n)
		end
	end)

	swap(actions, "change_targeting", function(original: any)
		return function(model: any, ...: any)
			local before = typeof(model) == "Instance" and world.unitValue(model, "Targeting")
			local results = table.pack(original(model, ...))
			if typeof(model) == "Instance" then
				task.spawn(function()
					sottoro.await.when(function()
						return world.unitValue(model, "Targeting") ~= before
					end, 1.5)
					local mode = world.unitValue(model, "Targeting")
					if type(mode) == "string" and mode ~= before then
						rec:target(model, mode)
					end
				end)
			end
			return table.unpack(results, 1, results.n)
		end
	end)

	swap(actions, "set_auto_upgrade", function(original: any)
		return function(model: any, path: any, ...: any)
			local results = table.pack(original(model, path, ...))
			if typeof(model) == "Instance" then
				rec:autoUpgrade(model, if path == 1 or path == 2 then path else 0)
				watchCounters(model)
			end
			return table.unpack(results, 1, results.n)
		end
	end)

	-- the unit panel's auto ultimate button (UnitGameplayActions:1288 auto_use_ultimate(model, ultimateObject)) flips
	-- AutoUlt.<UserId>; what it ended up as is read back a moment later
	swap(actions, "auto_use_ultimate", function(original: any)
		return function(model: any, ultimate: any, ...: any)
			local results = table.pack(original(model, ultimate, ...))
			if typeof(model) == "Instance" and typeof(ultimate) == "Instance" then
				task.spawn(function()
					local folder = ultimate:FindFirstChild("AutoUlt")
					local mine = folder and folder:FindFirstChild(tostring(world.localPlayer().UserId))
					local before = mine and (mine :: any).Value
					sottoro.await.when(function()
						return mine ~= nil and (mine :: any).Value ~= before
					end, 1.5)
					local on = if mine then (mine :: any).Value == true else before ~= true
					rec:autoAbility(model, ultimate.Name, on)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
	end)

	swap(actions, "use_ultimate", function(original: any)
		return function(model: any, ultimate: any, ...: any)
			local results = table.pack(original(model, ultimate, ...))
			if typeof(model) == "Instance" and typeof(ultimate) == "Instance" then
				rec:ability(model, ultimate.Name)
			end
			return table.unpack(results, 1, results.n)
		end
	end)

	if #patches == 0 then
		return watchRecord(rec)
	end

	return {
		stop = function()
			for index = #patches, 1, -1 do
				pcall(patches[index].destroy, patches[index])
			end
			table.clear(patches)
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
		end,
	}
end

return live
end

__bundleModules["games/animecrossover/macro/library"] = function()
--!strict
-- the macros on disk and which one plays where. one json file per macro under <folder>/macros, so a
-- user can drop a file a friend sent straight into the folder; a bindings file maps a stage (level id)
-- or a mode to the macro that plays there
--
-- the lookup order when a run starts: the exact level, then the run's mode, then the default. that is
-- what makes "stage macros" work without the user picking a macro before every run

local format = __bundleRequire("games/animecrossover/macro/format")

local library = {}

type Files = {
	read: (path: string) -> string?,
	write: (path: string, contents: string) -> boolean,
	exists: (path: string) -> boolean,
	delete: (path: string) -> boolean,
	list: (folder: string) -> { string },
}

type Bindings = {
	-- level id -> macro name
	levels: { [string]: string },
	-- mode name (story, raid, portal, infinite, challenge, dungeon, contract, event) -> macro name
	modes: { [string]: string },
	default: string?,
}

type Library = {
	folder: string,
	names: (self: Library) -> { string },
	load: (self: Library, name: string) -> (format.Macro?, string?),
	save: (self: Library, macro: format.Macro) -> (boolean, string?),
	delete: (self: Library, name: string) -> boolean,
	rename: (self: Library, from: string, to: string) -> (boolean, string?),
	exists: (self: Library, name: string) -> boolean,
	import: (self: Library, text: string, name: string?) -> (format.Macro?, string?),
	export: (self: Library, name: string) -> (string?, string?),
	bindings: (self: Library) -> Bindings,
	bind: (self: Library, kind: "level" | "mode" | "default", key: string?, macroName: string?) -> (),
	pick: (self: Library, levelId: string?, mode: string?) -> (string?, string?),
}

type Fields = {
	folder: string,
	_files: Files,
	_json: format.Json,
	_bindings: Bindings?,
}

local Library = {}
Library.__index = Library

type Impl = typeof(setmetatable({} :: Fields, Library))

local MAX_NAME = 60

-- a macro name becomes a file name: anything outside a plain set is replaced, and it is trimmed
function library.cleanName(name: string): string
	local cleaned = string.gsub(name, "[^%w%s%-_%.%(%)]", "_")
	cleaned = string.gsub(cleaned, "^%s+", "")
	cleaned = string.gsub(cleaned, "%s+$", "")
	cleaned = string.gsub(cleaned, "^%.+", "_")
	if #cleaned > MAX_NAME then
		cleaned = string.sub(cleaned, 1, MAX_NAME)
	end
	return cleaned
end

function library.new(folder: string, files: Files, json: format.Json): Library
	local self: Fields = { folder = folder, _files = files, _json = json }
	return (setmetatable(self, Library) :: any) :: Library
end

local function macroPath(self: Impl, name: string): string
	return self.folder .. "/macros/" .. library.cleanName(name) .. ".json"
end

local function bindingsPath(self: Impl): string
	return self.folder .. "/bindings.json"
end

function Library.names(self: Impl): { string }
	local out = {}
	for _, path in self._files.list(self.folder .. "/macros") do
		local name = string.match(path, "([^/\\]+)%.json$")
		if name then
			table.insert(out, name)
		end
	end
	table.sort(out, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return out
end

function Library.exists(self: Impl, name: string): boolean
	return self._files.exists(macroPath(self, name))
end

function Library.load(self: Impl, name: string): (format.Macro?, string?)
	local text = self._files.read(macroPath(self, name))
	if not text then
		return nil, "no macro called " .. name
	end
	local macro, problem = format.decode(text, self._json)
	if not macro then
		return nil, name .. ": " .. tostring(problem)
	end
	-- the file name wins over the name inside, so a renamed file loads under its new name
	macro.name = name
	return macro, nil
end

function Library.save(self: Impl, macro: format.Macro): (boolean, string?)
	local name = library.cleanName(macro.name)
	if name == "" then
		return false, "the macro needs a name"
	end
	macro.name = name
	local problem = format.validate(macro)
	if problem then
		return false, problem
	end
	if not self._files.write(macroPath(self, name), format.encode(macro, self._json)) then
		return false, "the executor refused to write the file"
	end
	return true, nil
end

-- bindings that pointed at a deleted macro are dropped with it
local function forget(self: Impl, name: string)
	local bindings = self:bindings()
	for key, value in bindings.levels do
		if value == name then
			bindings.levels[key] = nil
		end
	end
	for key, value in bindings.modes do
		if value == name then
			bindings.modes[key] = nil
		end
	end
	if bindings.default == name then
		bindings.default = nil
	end
end

local function saveBindings(self: Impl)
	self._files.write(bindingsPath(self), self._json.encode(self:bindings()))
end

function Library.delete(self: Impl, name: string): boolean
	local ok = self._files.delete(macroPath(self, name))
	if ok then
		forget(self, name)
		saveBindings(self)
	end
	return ok
end

function Library.rename(self: Impl, from: string, to: string): (boolean, string?)
	local macro, problem = self:load(from)
	if not macro then
		return false, problem
	end
	local target = library.cleanName(to)
	if target == "" then
		return false, "the macro needs a name"
	end
	if self:exists(target) then
		return false, target .. " already exists"
	end
	macro.name = target
	local ok, why = self:save(macro)
	if not ok then
		return false, why
	end
	self._files.delete(macroPath(self, from))
	local bindings = self:bindings()
	for key, value in bindings.levels do
		if value == from then
			bindings.levels[key] = target
		end
	end
	for key, value in bindings.modes do
		if value == from then
			bindings.modes[key] = target
		end
	end
	if bindings.default == from then
		bindings.default = target
	end
	saveBindings(self)
	return true, nil
end

-- an import never overwrites: a clash gets " (2)", " (3)" ...
local function freeName(self: Impl, wanted: string): string
	local base = library.cleanName(wanted)
	if base == "" then
		base = "imported"
	end
	if not self:exists(base) then
		return base
	end
	local n = 2
	while self:exists(base .. " (" .. n .. ")") do
		n += 1
	end
	return base .. " (" .. n .. ")"
end

function Library.import(self: Impl, text: string, name: string?): (format.Macro?, string?)
	local macro, problem = format.decode(text, self._json)
	if not macro then
		return nil, problem
	end
	macro.name = freeName(self, if name and name ~= "" then name else macro.name)
	local ok, why = self:save(macro)
	if not ok then
		return nil, why
	end
	return macro, nil
end

function Library.export(self: Impl, name: string): (string?, string?)
	local macro, problem = self:load(name)
	if not macro then
		return nil, problem
	end
	return format.encode(macro, self._json), nil
end

function Library.bindings(self: Impl): Bindings
	if self._bindings then
		return self._bindings
	end
	local loaded: Bindings = { levels = {}, modes = {} }
	local text = self._files.read(bindingsPath(self))
	if text then
		local ok, value = pcall(self._json.decode, text)
		if ok and type(value) == "table" then
			if type(value.levels) == "table" then
				loaded.levels = value.levels
			end
			if type(value.modes) == "table" then
				loaded.modes = value.modes
			end
			if type(value.default) == "string" then
				loaded.default = value.default
			end
		end
	end
	self._bindings = loaded
	return loaded
end

-- macroName nil clears the binding
function Library.bind(self: Impl, kind: "level" | "mode" | "default", key: string?, macroName: string?)
	local bindings = self:bindings()
	if kind == "default" then
		bindings.default = macroName
	elseif kind == "level" and key then
		(bindings.levels :: any)[key] = macroName
	elseif kind == "mode" and key then
		(bindings.modes :: any)[key] = macroName
	end
	saveBindings(self)
end

-- the macro for this run and why it was chosen. a binding to a macro that no longer exists is passed
-- over, so a deleted file falls through to the next rule instead of failing the run
function Library.pick(self: Impl, levelId: string?, mode: string?): (string?, string?)
	local bindings = self:bindings()
	local byLevel = if levelId then bindings.levels[levelId] else nil
	if byLevel and self:exists(byLevel) then
		return byLevel, "stage " .. tostring(levelId)
	end
	local byMode = if mode then bindings.modes[mode] else nil
	if byMode and self:exists(byMode) then
		return byMode, "mode " .. tostring(mode)
	end
	local default = bindings.default
	if default and self:exists(default) then
		return default, "default"
	end
	return nil, nil
end

return library
end

__bundleModules["games/animecrossover/lobby/joiner"] = function()
--!strict
-- the Join tab: auto join from the lobby. story (progression or a picked stage, infinite stages included), raids,
-- elemental caverns, the challenge rift, daily / weekly challenges, the chaos boss and the infinity leaderboard
--
-- room modes are the game's room flow sped up: the character is put on a free room's HitBox instead of walking
-- there, then the room's pick and start buttons are sent. story is verified live 2026-11-28 on w01s01 Normal; every
-- other mode is mapped from the client but NOT live tested (the test account was under their level gates)

local sottoro = __bundleRequire("sottoro")
local rules = __bundleRequire("games/animecrossover/rules")
local world = __bundleRequire("games/animecrossover/world")
local debugLog = __bundleRequire("games/animecrossover/debug")

local await = sottoro.await

local joiner = {}

type Deps = {
	jobs: any,
	notify: (title: string, text: string) -> (),
	ready: (fn: () -> ()) -> (),
	-- true while another lobby feature (auto summon) needs the lobby; joining waits
	busy: (() -> boolean)?,
}

local JOB = "animecrossover/lobby/join"

-- seconds before a join fires (time to switch it off), between attempts, and per step of the room flow
local JOIN_DELAY = 5
local RETRY = 8
local ROOM_WAIT = 4
local TELEPORT_WAIT = 25

-- every difficulty any mode has, in order (story: Normal..Nightmare, raids: ..Hell, caverns: Normal/Hard/Nightmare)
local DIFFICULTIES = { "Normal", "Hard", "Extreme", "Nightmare", "Hell" }

-- an entry of the Join list and the mode it starts
type Target = {
	mode: string,
	stage: world.Stage?,
	raid: string?,
	element: string?,
}

-- the level each mode needs (PlayerLevelRequirements), checked before trying
local GATE: { [string]: string } = {
	Raid = "Raid",
	["Elemental Caverns"] = "ElementalCaverns",
	["Challenge Rift"] = "ChallengeRift",
	["Daily Challenge"] = "DailyChallenge",
	["Weekly Challenge"] = "DailyChallenge",
}

function joiner.build(boxes: { join: any, status: any }, deps: Deps): { destroy: () -> () }
	local join, status = boxes.join, boxes.status
	local inLobby = world.isLobby()

	-- one Join list: story progression, then every target the game has. its entry says the mode
	local stages = if inLobby then world.storyStages() else {}
	local labels: { string } = { "Story progression" }
	local targets: { [string]: Target } = { ["Story progression"] = { mode = "Story progression" } }
	for _, stage in stages do
		local label = string.format(
			"%s %s: %s",
			stage.worldName,
			if stage.infinite then "Infinite" else tostring(stage.number),
			stage.name
		)
		table.insert(labels, label)
		targets[label] = { mode = "Story stage", stage = stage }
	end
	for _, raid in if inLobby then world.raids() else {} do
		local label = "Raid: " .. raid.name
		table.insert(labels, label)
		targets[label] = { mode = "Raid", raid = raid.id }
	end
	for _, element in if inLobby then world.cavernElements() else {} do
		local label = "Elemental Cavern: " .. element
		table.insert(labels, label)
		targets[label] = { mode = "Elemental Caverns", element = element }
	end
	for _, mode in { "Challenge Rift", "Daily Challenge", "Weekly Challenge", "Chaos Boss", "Infinity Leaderboard" } do
		table.insert(labels, mode)
		targets[mode] = { mode = mode }
	end
	local difficulties = world.difficulties()

	join:toggle("enabled", {
		Text = "Auto join",
		Default = false,
		Tooltip = "Joins from the lobby a few seconds after it loads. Turn it off to stay in the lobby",
	})
	join:dropdown("target", {
		Text = "Join",
		Values = labels,
		Default = "Story progression",
		Tooltip = "Story progression plays the first stage you have not cleared, Normal everywhere first",
	})
	join:dropdown("difficulty", {
		Text = "Difficulty",
		Values = DIFFICULTIES,
		Default = "Normal",
		Tooltip = "Story progression: the highest to clear. Other modes: the one to play, or the nearest they have",
	})
	local statusLabel = status:label(if inLobby then "Idle" else "In a match", true)
	do
		-- every status line also goes to the debug log
		local inner = statusLabel
		statusLabel = {
			SetText = function(_self: any, text: string)
				debugLog.log("join", text)
				inner:SetText(text)
			end,
		} :: any
	end

	-- the difficulty a mode plays: the pick when the mode has it, else the hardest it has below the pick
	local function difficultyFor(available: { string }): string
		local wanted = join.options.difficulty.Value or "Normal"
		if table.find(available, wanted) then
			return wanted
		end
		local rank = table.find(DIFFICULTIES, wanted) or 1
		local best = available[1] or "Normal"
		for _, name in available do
			local at = table.find(DIFFICULTIES, name)
			if at and at <= rank then
				best = name
			end
		end
		return best
	end

	local function off(): boolean
		return not join.toggles.enabled.Value or not world.isLobby()
	end

	-- after a start, the teleport takes this script with it: still here after the wait means it did not go
	local function waitForTeleport(): boolean
		await.seconds(TELEPORT_WAIT, { abort = off })
		return off()
	end

	-- the room flow for every room mode: stand on a free room, send the pick, wait for the room to show it, start
	local function roomJoin(
		hubName: string,
		folderName: string,
		pick: () -> (),
		picked: (room: Instance) -> boolean,
		what: string
	): (boolean, string?)
		if world.chamber() == nil then
			local room = world.freeRoom(hubName, folderName)
			if not room then
				return false, "no free room"
			end
			world.enterRoom(room)
			local entered = await.when(function()
				if world.chamber() ~= nil then
					return true
				end
				-- the touch is read by the server's physics: stand on it again until it counts
				world.enterRoom(room)
				return false
			end, ROOM_WAIT, { abort = off })
			if not entered then
				return false, "the room did not take you"
			end
		end
		local room = world.chamber() :: Instance
		pick()
		local ok = await.when(function()
			return picked(room)
		end, ROOM_WAIT, { abort = off })
		if not ok then
			world.exitRoom()
			return false, what .. " was not accepted (locked?)"
		end
		statusLabel:SetText("Starting " .. what)
		world.startTeleport()
		if waitForTeleport() then
			return true, nil
		end
		world.exitRoom()
		return false, "the teleport did not start"
	end

	local function statusIs(code: number): (room: Instance) -> boolean
		return function(room: Instance): boolean
			return (world.roomStatus(room)) == code
		end
	end

	local function joinStory(stage: world.Stage, difficulty: string): (boolean, string?)
		return roomJoin("TeleportRoomStory", "Story", function()
			world.selectStage(stage, difficulty)
		end, function(room: Instance): boolean
			local code, stageId = world.roomStatus(room)
			return code == 2 and stageId == stage.id
		end, stage.name .. " (" .. stage.id .. ") on " .. difficulty)
	end

	local function chooseStory(target: Target): (world.Stage?, string?, string?)
		if target.stage then
			return target.stage, difficultyFor(difficulties), nil
		end
		local cleared = world.storyCleared()
		if not cleared then
			return nil, nil, "could not read your clears"
		end
		local upTo = difficultyFor(difficulties)
		local picked, difficulty = rules.nextStory(stages :: any, cleared, difficulties, upTo)
		if not picked then
			return nil, nil, "every stage is cleared up to " .. upTo
		end
		return picked :: any, difficulty, nil
	end

	-- one attempt at the picked mode; false and why when it did not go
	local function attempt(target: Target): (boolean, string?)
		local mode = target.mode
		local gate = GATE[mode]
		local need = gate and world.LEVEL_GATES[gate]
		local level = world.playerLevel()
		if need and level > 0 and level < need then
			return false, mode .. " needs level " .. need .. " (you are " .. level .. ")"
		end

		if mode == "Story progression" or mode == "Story stage" then
			local stage, difficulty, why = chooseStory(target)
			if not stage then
				return false, why
			end
			statusLabel:SetText("Joining " .. stage.name .. " (" .. stage.id .. ") on " .. tostring(difficulty))
			return joinStory(stage, difficulty :: string)
		elseif mode == "Raid" then
			local raidId = target.raid :: string
			if not world.raidOpen() then
				return false, "raids are closed right now"
			end
			local difficulty = difficultyFor(world.raidDifficulties())
			statusLabel:SetText("Joining raid " .. raidId .. " on " .. difficulty)
			return roomJoin("TeleportRoomRaid", "Raid", function()
				world.selectRaid(raidId, difficulty)
			end, statusIs(2), "raid " .. raidId .. " on " .. difficulty)
		elseif mode == "Elemental Caverns" then
			local element = target.element :: string
			local difficulty = difficultyFor(world.cavernDifficulties())
			statusLabel:SetText("Joining the " .. element .. " cavern on " .. difficulty)
			return roomJoin("TeleportRoomEleCaverns", "EleCaverns", function()
				world.selectCavern(element, difficulty)
			end, statusIs(2), element .. " cavern on " .. difficulty)
		elseif mode == "Challenge Rift" then
			local state = world.riftState()
			local reached = tonumber(state and state.ReachedFloor) or 1
			local floor = reached
			statusLabel:SetText("Entering rift floor " .. floor)
			world.enterRift(floor)
			if waitForTeleport() then
				return true, nil
			end
			return false, "the rift did not start"
		elseif mode == "Daily Challenge" or mode == "Weekly Challenge" then
			local which = if mode == "Daily Challenge" then "Daily" else "Weekly"
			statusLabel:SetText("Starting the " .. string.lower(which) .. " challenge")
			world.challengeParty("Create", which)
			await.seconds(1.5, { abort = off })
			world.challengeParty("Start")
			if waitForTeleport() then
				return true, nil
			end
			world.challengeParty("Leave")
			return false, "the challenge did not start (cleared today?)"
		elseif mode == "Chaos Boss" then
			statusLabel:SetText("Starting the chaos boss")
			world.startChaosBoss()
			if waitForTeleport() then
				return true, nil
			end
			return false, "the chaos boss did not start"
		elseif mode == "Infinity Leaderboard" then
			statusLabel:SetText("Starting the infinity leaderboard (solo)")
			world.startInfinityBoard()
			if waitForTeleport() then
				return true, nil
			end
			return false, "the leaderboard run did not start"
		end
		return false, "unknown mode " .. tostring(mode)
	end

	local function run()
		if off() then
			statusLabel:SetText(if world.isLobby() then "Idle" else "In a match")
			return
		end
		deps.jobs:run(JOB, function()
			await.when(function()
				return world.root() ~= nil
			end, 60, { abort = off })
			for left = JOIN_DELAY, 1, -1 do
				statusLabel:SetText("Joining in " .. left .. " s")
				if not await.seconds(1, { abort = off }) then
					statusLabel:SetText("Idle")
					return
				end
			end
			while not off() do
				if deps.busy and deps.busy() then
					statusLabel:SetText("Waiting for auto summon to finish")
					await.seconds(2, { abort = off })
				else
					local target = targets[join.options.target.Value or ""] or targets["Story progression"]
					local ok, problem = attempt(target)
					if not ok then
						statusLabel:SetText("Retrying: " .. tostring(problem))
						await.seconds(RETRY, { abort = off })
					end
				end
			end
		end)
	end

	join.toggles.enabled:OnChanged(function()
		if join.toggles.enabled.Value then
			run()
		else
			deps.jobs:cancel(JOB)
			statusLabel:SetText("Idle")
		end
	end)
	deps.ready(run)

	return {
		destroy = function()
			deps.jobs:cancel(JOB)
		end,
	}
end

return joiner
end

__bundleModules["games/animecrossover/run/automation"] = function()
--!strict
-- the Run tab: start the match, skip waves, and what to do when a run ends. StartNextWave:FireServer() both
-- readies wave 1 and votes to skip, exactly as the game's own Auto Start / Auto Skip settings send it
-- (StartNextWaveContext); the end choice is PostEndGameClient's "nextLevel" / "replay" / "backToLobby".
-- checked live 2026-11-28 on w01s01: start moved wave 0 -> 1, replay reset the match in place

local sottoro = __bundleRequire("sottoro")
local match = __bundleRequire("games/animecrossover/match")
local rules = __bundleRequire("games/animecrossover/rules")
local world = __bundleRequire("games/animecrossover/world")
local debugLog = __bundleRequire("games/animecrossover/debug")

local await = sottoro.await

local automation = {}

type Deps = {
	jobs: any,
	notify: (title: string, text: string) -> (),
	ready: (fn: () -> ()) -> (),
	match: match.Match?,
	-- true when the run should end in the lobby whatever the end action says (a wanted unit on the banner)
	wantsLobby: (() -> boolean)?,
}

local START_JOB = "animecrossover/run/start"
local SKIP_JOB = "animecrossover/run/skip"
local END_JOB = "animecrossover/run/end"
-- seconds between end votes, so a vote the server ignored is sent again
local END_RETRY = 6
local TICK = 0.5
-- fixed timings that used to be sliders: a few seconds to place before wave 1, a second before a skip vote, and a
-- moment on the results screen before the end vote
local START_DELAY = 2
local SKIP_DELAY = 1
local END_DELAY = 2
local OFF = "Do nothing"

function automation.build(boxes: { start: any }, deps: Deps): { destroy: () -> () }
	local start = boxes.start
	local finish = start
	local currentMatch = deps.match

	start:toggle("autoStart", { Text = "Auto start", Default = false, Tooltip = "Readies wave 1 by itself" })
	start:toggle("skip", { Text = "Auto skip waves", Default = false })
	start:dropdown("endAction", {
		Text = "When a run ends",
		Values = { OFF, table.unpack(rules.END_ACTIONS) },
		Default = OFF,
		Tooltip = "Next stage replays a stage you lost. The lobby lets Auto join pick the next one",
	})
	local finishLabel = finish:label("", true)

	local connections: { () -> () } = {}
	local ticking: thread? = nil

	local function runEnd(result: match.Result)
		local forLobby = deps.wantsLobby ~= nil and deps.wantsLobby()
		local action = start.options.endAction.Value
		local acting = type(action) == "string" and action ~= OFF
		if not acting and not forLobby then
			return
		end
		local choice = if forLobby
			then "backToLobby"
			else rules.endChoice({
				action = action :: string,
				won = result.won,
				hasNext = result.hasNext,
			})
		if not choice then
			return
		end
		debugLog.log("run", (if result.won then "won" else "lost") .. ", sending " .. tostring(choice))
		deps.jobs:run(END_JOB, function()
			local matchNow = currentMatch :: match.Match
			local runId = matchNow:runId()
			finishLabel:SetText(
				(if result.won then "Won" else "Lost")
					.. ", sending "
					.. choice
					.. (if forLobby then " (a wanted unit is on the banner)" else "")
			)
			await.seconds(END_DELAY)
			-- sent again until the run resets or the teleport takes us
			while (start.options.endAction.Value ~= OFF or forLobby) and matchNow:runId() == runId do
				world.endVote(choice)
				await.seconds(END_RETRY)
			end
		end)
	end

	local function tick()
		local matchNow = currentMatch
		if not matchNow then
			return
		end
		local wave = world.wave()
		if start.toggles.autoStart.Value and wave == 0 and world.voteOpen() and not deps.jobs:busy(START_JOB) then
			local runId = matchNow:runId()
			deps.jobs:run(START_JOB, function()
				await.seconds(START_DELAY, {
					abort = function()
						return not start.toggles.autoStart.Value
					end,
				})
				if start.toggles.autoStart.Value and world.wave() == 0 and matchNow:runId() == runId then
					world.startNextWave()
				end
				-- one vote per run start; the next run resets wave to 0
				await.when(function()
					return world.wave() > 0 or matchNow:runId() ~= runId
				end, 30)
			end)
		end
		if
			start.toggles.skip.Value
			and wave >= 1
			and world.voteOpen()
			and matchNow:result() == nil
			and not deps.jobs:busy(SKIP_JOB)
		then
			deps.jobs:run(SKIP_JOB, function()
				await.seconds(SKIP_DELAY)
				if world.wave() == wave and world.voteOpen() then
					world.startNextWave()
				end
				-- one vote per wave
				await.when(function()
					return world.wave() ~= wave
				end, 60)
			end)
		end
	end

	if currentMatch then
		table.insert(connections, currentMatch:onEnd(runEnd))
		ticking = task.spawn(function()
			while true do
				pcall(tick)
				task.wait(TICK)
			end
		end)
	else
		finishLabel:SetText("Works inside a match")
	end

	return {
		destroy = function()
			for _, disconnect in connections do
				disconnect()
			end
			if ticking and coroutine.status(ticking) ~= "dead" then
				pcall(task.cancel, ticking)
			end
			deps.jobs:cancel(START_JOB)
			deps.jobs:cancel(SKIP_JOB)
			deps.jobs:cancel(END_JOB)
		end,
	}
end

return automation
end

__bundleModules["games/animecrossover/autoplay/engine"] = function()
--!strict
-- the Autoplay tab (trimmed 2026-11-28: one point, spread and distance for every slot; spots that worked are always
-- reused, the most path in range always picked, placing always comes before upgrading): places the units in your hotbar around the enemy path and upgrades them, with no macro. each
-- hotbar slot has its own settings: how many, from which wave, where along the path (0% spawn .. 100% base), how
-- far off the path, priority, which upgrade path and how far. adapted from the Anime Adventures autoplay engine
--
-- where: one placement point for every slot (0% spawn .. 100% base) with a spread either side of it along the path,
-- or each slot's own point; the same % is laid on every enemy path and units go to the path with the fewest of
-- yours. a preview draws the point, the spread and the next spot in the world (parts with CanQuery off, so the
-- ground raycasts never hit them)
--
-- a spot is found by raycasting down onto ground the unit may stand on (PlaceGround / PlaceAir), outside the map's
-- no-place boxes, off the road and clear of other units, then sent with the game's own place call. spots that worked
-- are remembered per stage and slot and tried first next run. it stands down while a macro plays this run.
-- written 2026-11-28 from the game's placement code; NOT soak tested yet

local sottoro = __bundleRequire("sottoro")
local match = __bundleRequire("games/animecrossover/match")
local plan = __bundleRequire("games/animecrossover/autoplay/plan")
local world = __bundleRequire("games/animecrossover/world")
local debugLog = __bundleRequire("games/animecrossover/debug")

local services = sottoro.services

local engine = {}

-- one hotbar slot's autoplay settings
type SlotSettings = { on: boolean, count: number, priority: number, path: string, upgradeCap: number }

type Deps = {
	ui: any,
	jobs: any,
	notify: (title: string, text: string) -> (),
	match: match.Match?,
	folder: string,
	macroPlaying: () -> boolean,
}

local SLOTS = { "1", "2", "3", "4", "5", "6", "7" }
local UPGRADE_PATHS = { "Top, then bottom", "Bottom, then top", "Top", "Bottom" }
local TICK = 0.4
-- studs between samples of the path, how far the spot search reaches around the anchor and its ring step
local SAMPLE_STEP = 1
local SEARCH_REACH = 24
local SEARCH_STEP = 1.5
-- studs a spot keeps from other units, and from the road's centre line
local SPACING = 2.2
local ROAD_CLEARANCE = 2
local COVERAGE_TRIES = 40
-- studs searched around each anchor inside a spread, and the smallest gap between anchors (path fraction)
local ANCHOR_REACH = 8
local MIN_WINDOW_STEP = 0.02
-- a coverage spot or learned spot counts as inside the spread with this much slack (path fraction)
local WINDOW_SLACK = 0.02
local PREVIEW_EVERY = 1.5
-- how often the preview looks for a moved slider
local PREVIEW_TICK = 0.1
-- seconds a slider must rest before the next unit's spot is searched and drawn
local SPOT_SETTLE = 0.3
local PREVIEW_FOLDER = "AnimeCrossoverAutoplayPreview"
-- a unit refused this many times rests for REST seconds so the units behind it get their turn
local REFUSALS_BEFORE_REST = 6
local REST = 30

local function json(): any
	return services.get("HttpService")
end

local function pathOrder(setting: string?): { number }
	if setting == "Bottom, then top" then
		return { 2, 1 }
	elseif setting == "Top" then
		return { 1 }
	elseif setting == "Bottom" then
		return { 2 }
	end
	return { 1, 2 }
end

function engine.build(deps: Deps): { destroy: () -> () }
	local ui = deps.ui
	local currentMatch = deps.match

	local main = ui:groupbox("Autoplay", "left", "Autoplay", "bot")
	local status = ui:groupbox("Autoplay", "left", "Status", "activity")

	main:toggle("enabled", {
		Text = "Autoplay",
		Default = false,
		Tooltip = "Places and upgrades your hotbar units on its own. Stands down while a macro plays",
	})
	main:slider("point", {
		Text = "Placement point",
		Default = 40,
		Min = 0,
		Max = 100,
		Rounding = 0,
		Suffix = "%",
		Tooltip = "0 is where enemies spawn, 100 is your base. Laid on every enemy path",
	})
	main:slider("spread", {
		Text = "Spread along the path",
		Default = 10,
		Min = 0,
		Max = 50,
		Rounding = 0,
		Suffix = "%",
		Tooltip = "How far before and after the point units may go. 0 packs them around the point",
	})
	main:slider("distance", {
		Text = "Distance from path",
		Default = 3,
		Min = 1,
		Max = 20,
		Rounding = 0,
		Suffix = " studs",
	})
	main:toggle("preview", {
		Text = "Show where it places",
		Default = true,
		Tooltip = "Draws the point (white), the spread (blue) and the next unit's spot (green) on the map",
	})
	local statusLabel = status:label(if currentMatch then "Off" else "Works inside a match", true)
	do
		-- every status line also goes to the debug log
		local inner = statusLabel
		statusLabel = {
			SetText = function(_self: any, text: string)
				debugLog.log("autoplay", text)
				inner:SetText(text)
			end,
		} :: any
	end

	-- one Units card instead of a card per slot: pick a slot, and the controls below edit that slot's settings. each
	-- slot's settings are kept in <folder>/autoplay/slots.json; a slot nobody touched is used with these defaults
	local function defaults(slotKey: string): SlotSettings
		return {
			on = true,
			count = 10,
			priority = tonumber(slotKey) or 7,
			path = UPGRADE_PATHS[1],
			upgradeCap = 15,
		}
	end
	local slotsPath = deps.folder .. "/autoplay/slots.json"
	local slotStore = sottoro.files.detect()
	local slotSettings: { [string]: SlotSettings } = {}
	do
		local text = slotStore and slotStore.read(slotsPath)
		local ok, value = pcall(function()
			return if text then json():JSONDecode(text) else nil
		end)
		if ok and type(value) == "table" then
			for key, entry in value do
				if type(entry) == "table" then
					local base = defaults(tostring(key))
					for field, fallback in base do
						if type(entry[field]) ~= type(fallback) then
							entry[field] = fallback
						end
					end
					slotSettings[tostring(key)] = entry
				end
			end
		end
	end
	local function saveSlots()
		if slotStore then
			slotStore.write(slotsPath, json():JSONEncode(slotSettings))
		end
	end
	local function settingsOf(slotKey: string): SlotSettings
		local entry = slotSettings[slotKey]
		if not entry then
			entry = defaults(slotKey)
			slotSettings[slotKey] = entry
		end
		return entry
	end

	-- the shape the rest of the engine reads (settings.toggles.on.Value, settings.options.count.Value ...)
	local function config(slotKey: string): any?
		if not table.find(SLOTS, slotKey) then
			return nil
		end
		local entry = settingsOf(slotKey)
		return {
			toggles = { on = { Value = entry.on } },
			options = {
				count = { Value = entry.count },
				priority = { Value = entry.priority },
				path = { Value = entry.path },
				upgradeCap = { Value = entry.upgradeCap },
			},
		}
	end

	local units = ui:groupbox("Autoplay", "right", "Units", "box")
	local function slotLabels(): { string }
		local names: { [string]: string } = {}
		for _, slot in world.slots() do
			names[slot.key] = world.unitName(slot.unitId)
		end
		local out = {}
		for _, key in SLOTS do
			table.insert(out, "Slot " .. key .. (if names[key] then ": " .. names[key] else " (empty)"))
		end
		return out
	end
	local function pickedSlot(): string
		return string.match(tostring(units.options.slot.Value or ""), "^Slot (%d)") or "1"
	end
	units:dropdown("slot", { Text = "Slot", Values = slotLabels(), Default = slotLabels()[1], ignore = true })
	units:toggle("on", { Text = "Use this slot", Default = true, ignore = true })
	units:slider("count", {
		Text = "Place up to",
		Default = 10,
		Min = 0,
		Max = 10,
		Rounding = 0,
		Tooltip = "The game's own cap for the unit still applies",
	})
	units:slider("priority", {
		Text = "Priority",
		Default = 1,
		Min = 1,
		Max = 7,
		Rounding = 0,
		Tooltip = "Lower places and upgrades first",
	})
	units:dropdown("path", { Text = "Upgrade path", Values = UPGRADE_PATHS, Default = UPGRADE_PATHS[1], ignore = true })
	units:slider("upgradeCap", {
		Text = "Upgrade up to",
		Default = 15,
		Min = 0,
		Max = 15,
		Rounding = 0,
		Tooltip = "The highest upgrade per path. 0 never upgrades this slot",
	})

	-- the controls show the picked slot; a change goes into that slot's settings. sliders are polled, the rest
	-- report changes
	local showing = false
	-- the slot the controls show right now; only it takes their values
	local shownSlot: string? = nil
	local function showSlot()
		showing = true
		shownSlot = pickedSlot()
		local entry = settingsOf(shownSlot :: string)
		units.toggles.on:SetValue(entry.on)
		units.options.path:SetValue(entry.path)
		if units.options.count.SetValue then
			units.options.count:SetValue(entry.count)
			units.options.priority:SetValue(entry.priority)
			units.options.upgradeCap:SetValue(entry.upgradeCap)
		end
		showing = false
	end
	local function takeControls()
		if showing or shownSlot ~= pickedSlot() then
			return
		end
		local entry = settingsOf(shownSlot :: string)
		local changed = false
		local function take(field: string, value: any)
			if value ~= nil and entry[field] ~= value then
				(entry :: any)[field] = value
				changed = true
			end
		end
		take("on", units.toggles.on.Value)
		take("count", math.floor(tonumber(units.options.count.Value) or entry.count))
		take("priority", math.floor(tonumber(units.options.priority.Value) or entry.priority))
		take("path", units.options.path.Value)
		take("upgradeCap", math.floor(tonumber(units.options.upgradeCap.Value) or entry.upgradeCap))
		if changed then
			saveSlots()
		end
	end
	units.options.slot:OnChanged(showSlot)
	units.toggles.on:OnChanged(takeControls)
	units.options.path:OnChanged(takeControls)
	-- sliders: read every half second, so a drag lands in the slot it was made on
	local slotWatch = task.spawn(function()
		task.wait(1)
		showSlot()
		while true do
			task.wait(0.5)
			pcall(takeControls)
		end
	end)

	-- learned spots ----------------------------------------------------------------------------------------------

	local learned: { [string]: { plan.Point } } = {}
	local learnedFor: string? = nil

	local function learnedPath(stageId: string): string
		return deps.folder .. "/autoplay/" .. stageId .. ".json"
	end

	local function loadLearned(stageId: string)
		if learnedFor == stageId then
			return
		end
		learnedFor = stageId
		learned = {}
		local store = sottoro.files.detect()
		local text = store and store.read(learnedPath(stageId))
		if text then
			local ok, value = pcall(json().JSONDecode, json(), text)
			if ok and type(value) == "table" then
				learned = value
			end
		end
	end

	local function remember(stageId: string, slotKey: string, ground: Vector3)
		local list: { plan.Point } = learned[slotKey] or {}
		learned[slotKey] = list
		for _, existing in list do
			if math.abs(existing[1] - ground.X) < 0.5 and math.abs(existing[3] - ground.Z) < 0.5 then
				return
			end
		end
		table.insert(list, { ground.X, ground.Y, ground.Z })
		local store = sottoro.files.detect()
		if store then
			store.write(learnedPath(stageId), json():JSONEncode(learned))
		end
	end

	-- the loop ---------------------------------------------------------------------------------------------------

	-- ground spots the game refused this run, by "x:z" at half a stud
	local refused: { [string]: boolean } = {}
	-- slot key -> clock until which it is not placed, and its refusals since the last success
	local restingUntil: { [string]: number } = {}
	local refusals: { [string]: number } = {}
	-- model -> clock until which a refused upgrade is not picked again
	local upgradeRefusedUntil: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

	local function spotKey(pos: Vector3): string
		return math.floor(pos.X * 2) .. ":" .. math.floor(pos.Z * 2)
	end

	-- the point, spread and distance a slot places by
	local function placementOf(settings: any): (number, number, number)
		local spread = main.options.spread.Value / 100
		return main.options.point.Value / 100, spread, main.options.distance.Value
	end

	local function inWindow(samples: { plan.Sample }, pos: plan.Point, centre: number, spread: number): boolean
		return math.abs(plan.progressAt(samples, pos) - centre) <= spread + WINDOW_SLACK
	end

	-- the paths with the fewest of your units beside them first, so a two lane map gets both lanes covered
	local function pathsByLoad(paths: { { plan.Sample } }): { { plan.Sample } }
		if #paths <= 1 then
			return paths
		end
		local load: { [number]: number } = {}
		for _, model in world.myUnits() do
			local origin = world.unitValue(model, "HMRPOrigin")
			if typeof(origin) == "Vector3" then
				local point = { origin.X, origin.Y, origin.Z }
				local nearest, nearestDistance = 1, math.huge
				for index, samples in paths do
					local d = plan.distanceToPath(samples, point)
					if d < nearestDistance then
						nearest, nearestDistance = index, d
					end
				end
				load[nearest] = (load[nearest] or 0) + 1
			end
		end
		local order = {}
		for index in paths do
			table.insert(order, index)
		end
		table.sort(order, function(a, b)
			return (load[a] or 0) < (load[b] or 0)
		end)
		local out = {}
		for _, index in order do
			table.insert(out, paths[index])
		end
		return out
	end

	-- coverage spots cost a lot to score, so they are kept per path, range, distance and point for the run
	local coverageCache: { [string]: { plan.Point } } = {}

	local function findSpot(slot: world.Slot, settings: any, paths: { { plan.Sample } }): Vector3?
		local kind = world.placeType(slot)
		local taken = world.takenSpots()
		local centre, spread, distance = placementOf(settings)
		local function usable(pos: plan.Point): Vector3?
			local ground = world.groundAt(pos[1], pos[3], kind)
			if not ground or refused[spotKey(ground)] then
				return nil
			end
			local point = { ground.X, ground.Y, ground.Z }
			if not plan.clear(point, taken, SPACING) then
				return nil
			end
			for _, samples in paths do
				if plan.distanceToPath(samples, point) < ROAD_CLEARANCE then
					return nil
				end
			end
			if world.inNoPlaceBox(ground) then
				return nil
			end
			return ground
		end
		local range = world.unitRange(slot)
		local step = math.max(MIN_WINDOW_STEP, spread / 8)
		local reach = if spread > 0 then ANCHOR_REACH else SEARCH_REACH
		for _, samples in pathsByLoad(paths) do
			do
				for _, pos in learned[slot.key] or {} do
					if inWindow(samples, pos, centre, spread) then
						local ground = usable(pos)
						if ground then
							return ground
						end
					end
				end
			end
			if range > 0 then
				local key = table.concat({ tostring(samples), range, distance, centre }, ":")
				local spots = coverageCache[key]
				if not spots then
					spots = {}
					for _, pos in plan.coverageSpots(samples, range, distance, centre) do
						if inWindow(samples, pos, centre, spread) then
							table.insert(spots, pos)
						end
					end
					coverageCache[key] = spots
				end
				for index = 1, math.min(#spots, COVERAGE_TRIES) do
					local ground = usable(spots[index])
					if ground then
						return ground
					end
				end
			end
			for _, progress in plan.window(centre, spread, step) do
				local anchor = plan.at(samples, progress).pos
				for _, pos in plan.candidates(samples, anchor, distance, reach, SEARCH_STEP) do
					local ground = usable(pos)
					if ground then
						return ground
					end
				end
			end
		end
		return nil
	end

	local function countBySlot(): { [string]: number }
		local counts: { [string]: number } = {}
		for _, model in world.myUnits() do
			if world.alive(model) then
				local slotNumber = tostring(world.unitValue(model, "SlotNumber") or "")
				counts[slotNumber] = (counts[slotNumber] or 0) + 1
			end
		end
		return counts
	end

	-- one placement attempt: acted, a note for the status, and saving (coins are held back for a placement)
	local function tryPlace(paths: { { plan.Sample } }, stageId: string?): (boolean, string?, boolean)
		local slots = world.slots()
		table.sort(slots, function(a, b)
			local ca, cb = config(a.key), config(b.key)
			local pa = if ca then ca.options.priority.Value else 99
			local pb = if cb then cb.options.priority.Value else 99
			if pa ~= pb then
				return pa < pb
			end
			return a.key < b.key
		end)
		local counts = countBySlot()
		local wave = world.wave()
		local waitingOn: string? = nil
		for _, slot in slots do
			local settings = config(slot.key)
			if settings and settings.toggles.on.Value then
				-- the game's cap is what is placed plus what Placements still allows
				local cap = settings.options.count.Value
				if slot.cap > 0 then
					cap = math.min(cap, slot.cap)
				end
				local resting = (restingUntil[slot.key] or 0) > os.clock()
				if (counts[slot.key] or 0) < cap and not resting then
					local name = world.unitName(slot.unitId)
					local cost = world.placeCost(slot) or math.huge
					if world.money() < cost then
						waitingOn = waitingOn
							or (name .. ": coins " .. math.floor(world.money()) .. " / " .. math.ceil(cost))
						-- every slot gets its units before coins go to upgrades
						return false, waitingOn, true
					else
						local ground = findSpot(slot, settings, paths)
						if not ground then
							waitingOn = waitingOn or (name .. ": no free spot")
						else
							local spot = ground :: Vector3
							local model, why =
								world.place(slot, spot + Vector3.new(0, world.hmrpHeight(slot.unitId), 0))
							if model then
								refusals[slot.key] = 0
								if stageId then
									remember(stageId, slot.key, spot)
								end
								return true, "placed " .. name, false
							end
							-- "Cannot place more of this unit!" is the unit's cap, not the spot: no more this run (the
							-- slot's Placements value does not always show it, 3 placed and 1 left was refused live)
							local reason = string.lower(tostring(why))
							if string.find(reason, "place more", 1, true) then
								restingUntil[slot.key] = math.huge
								return true, name .. " is at its cap for this stage", false
							end
							refused[spotKey(spot)] = true
							refusals[slot.key] = (refusals[slot.key] or 0) + 1
							if refusals[slot.key] >= REFUSALS_BEFORE_REST then
								refusals[slot.key] = 0
								restingUntil[slot.key] = os.clock() + REST
							end
							return true, name .. " refused: " .. tostring(why), false
						end
					end
				end
			end
		end
		return false, waitingOn, false
	end

	local function tryUpgrade(): (boolean, string?)
		local wave = world.wave()
		local now = os.clock()
		local best: { model: Instance, path: number, cost: number, priority: number }? = nil
		for _, model in world.myUnits() do
			if world.alive(model) and (upgradeRefusedUntil[model] or 0) <= now then
				local settings = config(tostring(world.unitValue(model, "SlotNumber") or ""))
				if settings then
					local cap = settings.options.upgradeCap.Value
					for _, path in pathOrder(settings.options.path.Value) do
						local cost = world.upgradeCost(model, path)
						if cost and world.upgradeLevel(model, path) <= cap then
							local priority = settings.options.priority.Value
							local current = best
							if
								current == nil
								or priority < current.priority
								or (priority == current.priority and cost < current.cost)
							then
								best = { model = model, path = path, cost = cost, priority = priority }
							end
							-- the first open path of the setting is the one to work on
							break
						end
					end
				end
			end
		end
		if not best then
			return false, nil
		end
		local pick = best :: { model: Instance, path: number, cost: number, priority: number }
		local name = world.unitName(tostring(world.unitValue(pick.model, "UnitID")))
		if world.money() < pick.cost then
			return false, "upgrade " .. name .. ": coins " .. math.floor(world.money()) .. " / " .. math.ceil(pick.cost)
		end
		local ok, why = world.upgrade(pick.model, pick.path)
		if not ok then
			upgradeRefusedUntil[pick.model] = now + 20
			return false, "upgrade refused: " .. name .. " (" .. tostring(why) .. ")"
		end
		return true, "upgraded " .. name .. ", path " .. pick.path
	end

	local function pathsNow(): { { plan.Sample } }
		local out = {}
		for _, nodes in world.enemyPaths() do
			local samples = plan.resample(nodes, SAMPLE_STEP)
			if #samples > 1 then
				table.insert(out, samples)
			end
		end
		return out
	end

	local function off(): boolean
		return not main.toggles.enabled.Value
	end

	local function run()
		local matchNow = currentMatch :: match.Match
		local paths: { { plan.Sample } } = {}
		local runId = -1
		while not off() do
			if matchNow:runId() ~= runId then
				-- a replay or next stage: a new map, new refusals
				runId = matchNow:runId()
				paths = {}
				table.clear(coverageCache)
				table.clear(refused)
				table.clear(restingUntil)
				table.clear(refusals)
			end
			if matchNow:result() ~= nil then
				statusLabel:SetText("Waiting for the next run")
				task.wait(1)
			elseif deps.macroPlaying() then
				statusLabel:SetText("A macro is playing this run")
				task.wait(1)
			else
				if #paths == 0 then
					paths = pathsNow()
				end
				local stageId = world.bindingKey()
				if stageId then
					loadLearned(stageId)
				end
				local acted, note, saving = false, nil :: string?, false
				if #paths > 0 then
					acted, note, saving = tryPlace(paths, stageId)
				else
					note = "no enemy path found on this map"
				end
				if not acted and not saving then
					local upgraded, upgradeNote = tryUpgrade()
					acted = upgraded
					note = upgradeNote or note
				end
				statusLabel:SetText(
					"Wave " .. world.wave() .. ", coins " .. math.floor(world.money()) .. "\n" .. (note or "idle")
				)
				task.wait(if acted then TICK else TICK * 2)
			end
		end
		statusLabel:SetText("Off")
	end

	-- preview ----------------------------------------------------------------------------------------------------

	local previewFolder: Folder? = nil

	local function clearPreview()
		if previewFolder then
			previewFolder:Destroy()
			previewFolder = nil
		end
	end

	local function marker(parent: Instance, pos: Vector3, size: number, color: Color3, transparency: number)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Shape = Enum.PartType.Ball
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Transparency = transparency
		part.Size = Vector3.new(size, size, size)
		part.Position = pos
		part.Parent = parent
	end

	local WHITE, BLUE, GREEN = Color3.fromRGB(255, 255, 255), Color3.fromRGB(80, 160, 255), Color3.fromRGB(90, 230, 120)

	local function drawPreview(paths: { { plan.Sample } }, withSpot: boolean)
		local folder = Instance.new("Folder")
		folder.Name = PREVIEW_FOLDER
		local centre, spread = placementOf(nil)
		for _, samples in paths do
			for index, sample in samples do
				if index % 2 == 0 and math.abs(sample.progress - centre) <= spread then
					marker(folder, Vector3.new(sample.pos[1], sample.pos[2] + 0.5, sample.pos[3]), 0.6, BLUE, 0.35)
				end
			end
			local at = plan.at(samples, centre).pos
			marker(folder, Vector3.new(at[1], at[2] + 1, at[3]), 1.6, WHITE, 0.1)
		end
		-- the spot the next placement would take: the first slot, by priority, still short of its count. it costs
		-- a spot search, so it waits until a slider stops moving
		local slots = if withSpot then world.slots() else {}
		table.sort(slots, function(a, b)
			local ca, cb = config(a.key), config(b.key)
			return (if ca then ca.options.priority.Value else 99) < (if cb then cb.options.priority.Value else 99)
		end)
		local counts = countBySlot()
		for _, slot in slots do
			local settings = config(slot.key)
			if settings and settings.toggles.on.Value then
				-- the game's cap is what is placed plus what Placements still allows
				local cap = settings.options.count.Value
				if slot.cap > 0 then
					cap = math.min(cap, slot.cap)
				end
				if (counts[slot.key] or 0) < cap then
					local ground = findSpot(slot, settings, paths)
					if ground then
						marker(folder, ground + Vector3.new(0, 1, 0), 1.4, GREEN, 0.1)
					end
					break
				end
			end
		end
		-- the new markers go up before the old come down, so dragging a slider does not flicker
		folder.Parent = workspace
		local old = previewFolder
		previewFolder = folder
		if old then
			old:Destroy()
		end
	end

	local previewLoop: thread? = nil
	if currentMatch then
		previewLoop = task.spawn(function()
			local paths: { { plan.Sample } } = {}
			local runId = -1
			local drawnFor = ""
			local drawnAt = -math.huge
			local movedAt = -math.huge
			local spotDrawn = false
			while true do
				local matchNow = currentMatch :: match.Match
				if matchNow:runId() ~= runId then
					runId = matchNow:runId()
					paths = {}
				end
				if main.toggles.preview.Value then
					if #paths == 0 then
						paths = pathsNow()
					end
					-- live while a slider moves: a new point, spread or distance redraws at once; otherwise every
					-- PREVIEW_EVERY seconds for units placed in the meantime
					local settings = table.concat({
						main.options.point.Value,
						main.options.spread.Value,
						main.options.distance.Value,
					}, ":")
					local now = os.clock()
					if settings ~= drawnFor then
						-- moving: the point and spread follow the slider straight away
						drawnFor = settings
						drawnAt = now
						movedAt = now
						spotDrawn = false
						pcall(drawPreview, paths, false)
					elseif (not spotDrawn and now - movedAt >= SPOT_SETTLE) or now - drawnAt >= PREVIEW_EVERY then
						drawnAt = now
						spotDrawn = true
						pcall(drawPreview, paths, true)
					end
				else
					clearPreview()
					drawnFor = ""
				end
				task.wait(PREVIEW_TICK)
			end
		end)
	end

	local JOB = "animecrossover/autoplay"
	main.toggles.enabled:OnChanged(function()
		if main.toggles.enabled.Value and currentMatch then
			deps.jobs:run(JOB, run)
		elseif not main.toggles.enabled.Value then
			deps.jobs:cancel(JOB)
			statusLabel:SetText(if currentMatch then "Off" else "Works inside a match")
		end
	end)

	return {
		destroy = function()
			if coroutine.status(slotWatch) ~= "dead" then
				pcall(task.cancel, slotWatch)
			end
			deps.jobs:cancel(JOB)
			if previewLoop and coroutine.status(previewLoop) ~= "dead" then
				pcall(task.cancel, previewLoop)
			end
			clearPreview()
		end,
	}
end

return engine
end

__bundleModules["games/animecrossover/autoplay/plan"] = function()
--!strict
-- where auto play puts units, as plain math so it runs offline (copied from the Anime Adventures autoplay plan).
-- positions are { x, y, z } arrays
--
-- the enemy route is resampled into evenly spaced points with a progress from 0 (spawn) to 1 (base); a unit's
-- spot is picked around the point at its slot's path percent, at its distance from the path, nearest first

local plan = {}

type Point = { number }

type Sample = { pos: Point, progress: number }

local function dist2(a: Point, b: Point): number
	local dx, dz = a[1] - b[1], a[3] - b[3]
	return dx * dx + dz * dz
end

-- the lane's parts in walking order. names are "spawn", "1".."n", "final"
function plan.order(named: { [string]: Point }): { Point }
	local out = {}
	if named.spawn then
		table.insert(out, named.spawn)
	end
	local index = 1
	while named[tostring(index)] do
		table.insert(out, named[tostring(index)])
		index += 1
	end
	if named.final then
		table.insert(out, named.final)
	end
	return out
end

-- evenly spaced points along the polyline, every `step` studs
function plan.resample(nodes: { Point }, step: number): { Sample }
	local samples: { Sample } = {}
	if #nodes == 0 then
		return samples
	end
	local total = 0
	for i = 2, #nodes do
		total += math.sqrt(dist2(nodes[i - 1], nodes[i]))
	end
	if total == 0 then
		return { { pos = nodes[1], progress = 0 } }
	end
	local walked = 0
	table.insert(samples, { pos = nodes[1], progress = 0 })
	local nextAt = step
	for i = 2, #nodes do
		local a, b = nodes[i - 1], nodes[i]
		local length = math.sqrt(dist2(a, b))
		while length > 0 and nextAt <= walked + length do
			local t = (nextAt - walked) / length
			table.insert(samples, {
				pos = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t },
				progress = nextAt / total,
			})
			nextAt += step
		end
		walked += length
	end
	local last = nodes[#nodes]
	if samples[#samples].progress < 1 then
		table.insert(samples, { pos = last, progress = 1 })
	end
	return samples
end

function plan.at(samples: { Sample }, progress: number): Sample
	local best = samples[1]
	local bestGap = math.huge
	for _, sample in samples do
		local gap = math.abs(sample.progress - progress)
		if gap < bestGap then
			best = sample
			bestGap = gap
		end
	end
	return best
end

-- the progress (0 spawn .. 1 base) of the route point nearest pos
function plan.progressAt(samples: { Sample }, pos: Point): number
	local best, bestProgress = math.huge, 0
	for _, sample in samples do
		local d = dist2(sample.pos, pos)
		if d < best then
			best = d
			bestProgress = sample.progress
		end
	end
	return bestProgress
end

-- progress values from the centre outward across [centre - spread, centre + spread], clamped to the route:
-- centre first, then alternately later and earlier, `step` apart
function plan.window(centre: number, spread: number, step: number): { number }
	local out = { math.clamp(centre, 0, 1) }
	if spread <= 0 or step <= 0 then
		return out
	end
	local offset = step
	while offset <= spread + 1e-9 do
		for _, sign in { 1, -1 } do
			local value = centre + sign * offset
			if value >= 0 and value <= 1 then
				table.insert(out, value)
			end
		end
		offset += step
	end
	return out
end

-- how close a spot is to the route, in studs
function plan.distanceToPath(samples: { Sample }, pos: Point): number
	local best = math.huge
	for _, sample in samples do
		local d = dist2(sample.pos, pos)
		if d < best then
			best = d
		end
	end
	return math.sqrt(best)
end

-- spots around the anchor, nearest the wanted distance from the path first. rings every `step`
-- studs out to `reach`; each ring is walked in 16 directions. the caller checks each against the
-- game (ground, road, other units) and takes the first that holds
function plan.candidates(samples: { Sample }, anchor: Point, distance: number, reach: number, step: number): { Point }
	local scored: { { pos: Point, score: number } } = {}
	local ring = step
	while ring <= reach do
		local around = math.max(8, math.floor(2 * math.pi * ring / step))
		for k = 0, around - 1 do
			local angle = (k / around) * 2 * math.pi
			local pos = { anchor[1] + math.cos(angle) * ring, anchor[2], anchor[3] + math.sin(angle) * ring }
			local off = math.abs(plan.distanceToPath(samples, pos) - distance)
			-- keeping to the wanted distance matters more than staying close to the anchor
			table.insert(scored, { pos = pos, score = off * 3 + ring })
		end
		ring += step
	end
	table.sort(scored, function(a, b)
		return a.score < b.score
	end)
	local out = {}
	for _, entry in scored do
		table.insert(out, entry.pos)
	end
	return out
end

-- route samples within range of pos: how much of the path a unit standing there covers
function plan.coverage(samples: { Sample }, pos: Point, range: number): number
	local limit = range * range
	local count = 0
	for _, sample in samples do
		if dist2(sample.pos, pos) <= limit then
			count += 1
		end
	end
	return count
end

-- spots `distance` off the route, most route in `range` first; ties go to the spot nearest `bias`
-- (0 spawn .. 1 base). shielded or tanky waves want the unit where the path folds into its range
function plan.coverageSpots(samples: { Sample }, range: number, distance: number, bias: number): { Point }
	local scored: { { pos: Point, score: number, lean: number } } = {}
	local directions = 12
	for index = 1, #samples, 2 do
		local sample = samples[index]
		for k = 0, directions - 1 do
			local angle = (k / directions) * 2 * math.pi
			local pos = {
				sample.pos[1] + math.cos(angle) * distance,
				sample.pos[2],
				sample.pos[3] + math.sin(angle) * distance,
			}
			-- off the road by at least most of the wanted distance (another bend may run closer)
			if plan.distanceToPath(samples, pos) >= distance * 0.75 then
				table.insert(scored, {
					pos = pos,
					score = plan.coverage(samples, pos, range),
					lean = math.abs(sample.progress - bias),
				})
			end
		end
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.lean < b.lean
	end)
	local out = {}
	for _, entry in scored do
		table.insert(out, entry.pos)
	end
	return out
end

-- true when pos keeps `spacing` studs from every taken spot
function plan.clear(pos: Point, taken: { Point }, spacing: number): boolean
	local limit = spacing * spacing
	for _, other in taken do
		if dist2(pos, other) < limit then
			return false
		end
	end
	return true
end

type Upgradable = {
	key: any,
	-- lower goes first
	priority: number,
	cost: number?,
	level: number,
	cap: number,
	farm: boolean,
}

-- the next unit to upgrade. farms first when asked, then priority, then the cheapest. nil when every
-- unit is capped or maxed
function plan.nextUpgrade(units: { Upgradable }, farmsFirst: boolean): Upgradable?
	local best: Upgradable? = nil
	for _, unit in units do
		if unit.cost ~= nil and unit.level < unit.cap then
			if best == nil then
				best = unit
			else
				local current = best :: Upgradable
				local better = false
				if farmsFirst and unit.farm ~= current.farm then
					better = unit.farm
				elseif unit.priority ~= current.priority then
					better = unit.priority < current.priority
				else
					better = (unit.cost :: number) < (current.cost :: number)
				end
				if better then
					best = unit
				end
			end
		end
	end
	return best
end

return plan
end

return __bundleRequire("games/animecrossover/animecrossover")
