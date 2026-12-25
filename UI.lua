--[[--------------------------------------------------------------------
	WhoDidIt - window
----------------------------------------------------------------------]]

local W = WhoDidIt
local UI = {}
W.UI = UI

local floor = math.floor
local getn = table.getn
local FmtTime = W.FmtTime
local FmtNum = W.FmtNum

local WIDTH, HEIGHT = 940, 562
local LEFTW = 230
local ROWH, NROWS = 16, 21
local FROWH, FROWS = 30, 10

UI.tab = "summary"
UI.meter = "dmg"
UI.selIdx = 1
UI.detail = nil; UI.cause = nil
UI.liveRec = nil

local RESULT = {
	KILL  = "|cff33ff33KILL|r",
	WIPE  = "|cffff3333WIPE|r",
	RESET = "|cffff9933RESET|r",
	LIVE  = "|cff33ccffLIVE|r",
}

local KIND_COLOR = {
	death = "|cffff4444", aggro = "|cffff9933", avoid = "|cffffff55", kill = "|cff33ff33",
	pull = "|cff33ccff", enrage = "|cffff55ff", mc = "|cffcc77ff", cast = "|cff999999",
	tranq = "|cffaad372", interrupt = "|cffff7755", fail = "|cffff5555", boss = "|cffcccccc",
	debuff = "|cffcc99ff", info = "|cff888888", wipe = "|cffff3333", taunt = "|cffffaa55",
	save = "|cff33ff33",
}


------------------------------------------------------------------ the look

-- Flat dark panels and buttons with crisp 1-pixel borders, in the house style of the
-- maintainer's other add-ons (DMorph, OctoBG): near-black panels, neutral grey lines,
-- near-white labels, and one accent - WhoDidIt's gold - for what's hovered and picked.
-- WHITE8X8 is a plain white square in the client (Interface\Buttons\WHITE8X8.blp).
UI.FLAT = "Interface\\Buttons\\WHITE8X8"
UI.COL = {
	frame = { 0.045, 0.045, 0.055, 0.97 }, frameEdge = { 0.21, 0.21, 0.25, 1 },
	panel = { 0.075, 0.075, 0.09, 0.92 },  panelEdge = { 0.16, 0.16, 0.19, 1 },
	btn   = { 0.12, 0.12, 0.145, 0.96 },   btnEdge   = { 0.23, 0.23, 0.27, 1 },
	sel   = { 1, 0.78, 0.25, 1 },          selEdge   = { 0.55, 0.44, 0.18, 1 },
	hover = { 1, 0.82, 0.3, 0.13 },        title     = { 0.075, 0.075, 0.09, 1 },
	text  = { 0.88, 0.88, 0.91 },          dim       = { 0.5, 0.5, 0.55 },
}
-- WhoDidIt's font: Fira Sans Condensed (SIL Open Font Licence, Fonts\OFL.txt), regular for
-- text, semibold for the gold titles and button labels, one size up from WoW's own
-- (it's narrower). Copies of the WoW font objects WhoDidIt uses; without CreateFont
-- on this client the WoW ones stay.
UI.FONT = "Interface\\AddOns\\WhoDidIt\\Fonts\\FiraSansCondensed-Regular.ttf"
UI.FONT_BOLD = "Interface\\AddOns\\WhoDidIt\\Fonts\\FiraSansCondensed-SemiBold.ttf"
UI.FONTS = {}
if CreateFont then
	for _, name in ipairs({ "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge",
		"GameFontHighlight", "GameFontHighlightSmall", "GameFontDisable", "GameFontDisableSmall" }) do
		local base = getglobal(name)
		if base and base.GetFont then
			local _, size, flags = base:GetFont()
			local fo = CreateFont("WhoDidIt" .. name)
			fo:SetFont(string.find(name, "Normal") and UI.FONT_BOLD or UI.FONT, (size or 12) + 1, flags or "")
			if base.GetTextColor then
				local r, g, b = base:GetTextColor()
				fo:SetTextColor(r or 1, g or 1, b or 1)
			end
			UI.FONTS[name] = "WhoDidIt" .. name
		end
	end
end
-- smaller still, for a translated button label that doesn't fit (UI.Fit)
if CreateFont then
	for _, name in ipairs({ "GameFontNormalSmall", "GameFontHighlightSmall", "GameFontDisableSmall" }) do
		local base = getglobal(UI.FONTS[name] or name)
		if base and base.GetFont then
			local p, size, flags = base:GetFont()
			local fo = CreateFont("WhoDidItTiny" .. name)
			fo:SetFont(p, (size or 11) - 1.5, flags or "")
			if base.GetTextColor then
				local r, g, b = base:GetTextColor()
				fo:SetTextColor(r or 1, g or 1, b or 1)
			end
			UI.FONTS["Tiny" .. name] = "WhoDidItTiny" .. name
		end
	end
end
-- button labels: semibold, near white (white on hover and while picked), grey when off; in
-- three sizes - normal, the panels' small buttons, and tiny for a translation that doesn't
-- fit (UI.Fit). Without CreateFont the WoW fonts stay (gold labels, as before 1.30).
UI.FIT = {
	{ "GameFontNormal", "GameFontHighlight", "GameFontDisable" },
	{ "GameFontNormalSmall", "GameFontHighlightSmall", "GameFontDisableSmall" },
	{ "TinyGameFontNormalSmall", "TinyGameFontHighlightSmall", "TinyGameFontDisableSmall" },
}
if CreateFont then
	for lv = 1, 3 do
		local base = getglobal(UI.FONTS[UI.FIT[lv][1]] or UI.FIT[lv][1])
		local _, size, flags
		if base and base.GetFont then _, size, flags = base:GetFont() end
		if size then
			local names = {}
			for k, col in ipairs({ UI.COL.text, { 1, 1, 1 }, UI.COL.dim }) do
				local name = "WhoDidItBtn" .. lv .. "_" .. k
				local fo = CreateFont(name)
				fo:SetFont(UI.FONT_BOLD, size, flags or "")
				fo:SetTextColor(col[1], col[2], col[3])
				if fo.SetShadowColor then fo:SetShadowColor(0, 0, 0, 0.9) end
				if fo.SetShadowOffset then fo:SetShadowOffset(1, -1) end
				UI.FONTS[name] = name
				names[k] = name
			end
			UI.FIT[lv] = names
		end
	end
end
-- a button's label font, at size level 1 / 2 / 3
function UI.BtnFont(b, lv)
	local set = UI.FIT[lv] or UI.FIT[1]
	local n, h, d = getglobal(UI.FONTS[set[1]] or set[1]), getglobal(UI.FONTS[set[2]] or set[2]), getglobal(UI.FONTS[set[3]] or set[3])
	if n and b.SetTextFontObject then b:SetTextFontObject(n) end
	if h and b.SetHighlightFontObject then b:SetHighlightFontObject(h) end
	if d and b.SetDisabledFontObject then b:SetDisabledFontObject(d) end
	b.wdiLevel = lv
	return b
end
-- Fira Sans (Locale.lua swaps UI.FONT for Chinese / Korean; the flags' names keep Fira)
UI.FIRA = UI.FONT
-- every button in the window (UI.Fit shrinks a translated label that's too wide)
UI.allBtns = {}
-- a font template name / font object: WhoDidIt's copy when there is one
function UI.F(name) return UI.FONTS[name] or name end
function UI.FO(name) return getglobal(UI.FONTS[name] or name) end

-- a font string that shows what it's given in the player's language (fixed texts
-- are translated, anything else stays as it is)
function UI.SinkText(fs)
	local setText = fs.SetText
	fs.SetText = function(self, t) return setText(self, W.L(t)) end
end

function UI.Flat(fr, bg, edge)
	fr:SetBackdrop({ bgFile = UI.FLAT, edgeFile = UI.FLAT, tile = false, edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	fr:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
	fr:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4])
end

-- a WoW panel button made flat: its red art hidden, a dark fill, a thin border, a soft
-- gold wash on hover, and (UI.SkinSelect) a gold line along the bottom while it's picked
function UI.Skin(b)
	if not b or b.wdiSkin then return b end
	b.wdiSkin = true
	tinsert(UI.allBtns, b)
	-- labels are given in English; the button shows them in the player's language
	local setText = b.SetText
	b.SetText = function(self, t) return setText(self, W.L(t)) end
	local hidden = 0
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
		local t = b[get] and b[get](b)
		if t then t:SetAlpha(0); hidden = hidden + 1 end
	end
	if hidden == 0 then
		-- no Get...Texture on this client: take the art away instead
		pcall(b.SetNormalTexture, b, "")
		pcall(b.SetPushedTexture, b, "")
		pcall(b.SetDisabledTexture, b, "")
	end
	if b.GetHighlightTexture then
		-- the hover wash: a flat colour on the highlight texture (pfUI's buttons, this client)
		b:SetHighlightTexture(UI.FLAT)
		local h = b:GetHighlightTexture()
		if h then
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
			h:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
			h:SetTexture(UI.COL.hover[1], UI.COL.hover[2], UI.COL.hover[3], UI.COL.hover[4])
		end
	end
	-- picked: a 2-pixel gold line inside the bottom edge
	b.wdiMark = b:CreateTexture(nil, "OVERLAY")
	b.wdiMark:SetTexture(UI.COL.sel[1], UI.COL.sel[2], UI.COL.sel[3], 1)
	b.wdiMark:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
	b.wdiMark:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
	b.wdiMark:SetHeight(2)
	b.wdiMark:Hide()
	UI.Flat(b, UI.COL.btn, UI.COL.btnEdge)
	UI.BtnFont(b, 1)
	return b
end
-- the picked one of a row (a tab, a view): the gold line, a gold-tinted edge, the wash kept on
function UI.SkinSelect(b, on)
	if b.wdiSkin then
		if not b.wdiBare then
			local e = on and UI.COL.selEdge or UI.COL.btnEdge
			b:SetBackdropBorderColor(e[1], e[2], e[3], e[4])
		end
		if on then b.wdiMark:Show() else b.wdiMark:Hide() end
	end
	if on then b:LockHighlight() else b:UnlockHighlight() end
end
-- no fill and no edge, only the label (the main tabs in the title bar): the wash on hover
-- and the gold line under the picked one
function UI.Bare(b)
	b:SetBackdropColor(0, 0, 0, 0)
	b:SetBackdropBorderColor(0, 0, 0, 0)
	b.wdiBare = true
	return b
end
-- a flat close button for WhoDidIt's windows (in place of the client's red one); a red wash
-- on hover, and it hides its window
function UI.CloseButton(parent, x, y)
	local c = CreateFrame("Button", nil, parent)
	c:SetWidth(20)
	c:SetHeight(20)
	c:SetPoint("TOPRIGHT", parent, "TOPRIGHT", x or -6, y or -6)
	UI.Flat(c, UI.COL.btn, UI.COL.btnEdge)
	local hl = c:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	hl:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
	hl:SetTexture(0.85, 0.2, 0.2, 0.55)
	c.x = c:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlight"))
	c.x:SetPoint("CENTER", c, "CENTER", 0, 1)
	c.x:SetText("\195\151")   -- (U+00D7, the multiplication sign: in Fira Sans and the Noto subsets)
	c:SetScript("OnClick", function() this:GetParent():Hide() end)
	return c
end

------------------------------------------------------------------ list widget

local function CreateList(parent, nrows, rowh, width)
	local L = CreateFrame("Frame", nil, parent)
	L:SetWidth(width)
	L:SetHeight(nrows * rowh)
	L.nrows, L.rowh, L.offset, L.data, L.rows = nrows, rowh, 0, {}, {}
	local rowW = width - 18
	L.rowW = rowW

	local function wheel()
		L:Scroll(arg1 > 0 and -3 or 3)
	end
	L:EnableMouseWheel(true)
	L:SetScript("OnMouseWheel", wheel)

	for i = 1, nrows do
		local b = CreateFrame("Button", nil, L)
		b:SetWidth(rowW)
		b:SetHeight(rowh)
		b:SetPoint("TOPLEFT", L, "TOPLEFT", 0, -(i - 1) * rowh)
		b:EnableMouseWheel(true)
		b:SetScript("OnMouseWheel", wheel)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")

		b.stripe = b:CreateTexture(nil, "BACKGROUND")
		b.stripe:SetAllPoints(b)

		-- a picture behind the row (d.art), e.g. a raid's loading screen on a run header
		b.art = b:CreateTexture(nil, "BACKGROUND")
		b.art:SetAllPoints(b)
		b.art:Hide()

		b.bar = b:CreateTexture(nil, "BORDER")
		b.bar:SetTexture(UI.FLAT)
		b.bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -1)
		b.bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 1)
		b.bar:Hide()

		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints(b)
		hl:SetTexture(1, 1, 1, 0.08)

		b.r = b:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
		b.r:SetPoint("RIGHT", b, "RIGHT", -4, 0)
		b.r:SetJustifyH("RIGHT")

		b.l = b:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
		b.l:SetPoint("LEFT", b, "LEFT", 4, 0)
		b.l:SetJustifyH("LEFT")
		b.l:SetHeight(rowh)

		b:SetScript("OnEnter", function() UI.RowEnter(this) end)
		b:SetScript("OnLeave", function() W.TT:Hide() end)
		b:SetScript("OnClick", function()
			local d = this.d
			if not (d and d.click) then return end
			-- x = where on the row it was clicked, so a row can tell its columns apart
			local cx = GetCursorPosition()
			local x = cx / this:GetEffectiveScale() - (this:GetLeft() or 0)
			d.click(d, arg1, x)
		end)
		L.rows[i] = b
	end

	local s = CreateFrame("Slider", nil, L)
	s:SetOrientation("VERTICAL")
	s:SetWidth(14)
	s:SetPoint("TOPRIGHT", L, "TOPRIGHT", 0, 0)
	s:SetPoint("BOTTOMRIGHT", L, "BOTTOMRIGHT", 0, 0)
	s:SetWidth(8)
	UI.Flat(s, { 0, 0, 0, 0.3 }, { 0.14, 0.14, 0.17, 1 })
	s:SetThumbTexture(UI.FLAT)
	local thumb = s:GetThumbTexture()
	if thumb then
		thumb:SetVertexColor(0.42, 0.42, 0.47, 0.95)
		thumb:SetWidth(6)
		thumb:SetHeight(24)
	end
	s:SetMinMaxValues(0, 0)
	s:SetValueStep(1)
	s:SetValue(0)
	s:SetScript("OnValueChanged", function()
		if L.updating then return end
		L.offset = floor(this:GetValue() + 0.5)
		L:Refresh()
	end)
	L.slider = s

	function L:MaxOffset()
		return math.max(0, getn(self.data) - self.nrows)
	end

	function L:SetData(data, keepOffset)
		self.data = data or {}
		if not keepOffset then self.offset = 0 end
		if self.offset > self:MaxOffset() then self.offset = self:MaxOffset() end
		self:Refresh()
	end

	function L:Scroll(delta)
		local o = self.offset + delta
		if o < 0 then o = 0 end
		if o > self:MaxOffset() then o = self:MaxOffset() end
		self.offset = o
		self:Refresh()
	end

	function L:Refresh()
		local max = self:MaxOffset()
		self.updating = true
		self.slider:SetMinMaxValues(0, max)
		self.slider:SetValue(self.offset)
		self.updating = false
		if max == 0 then self.slider:Hide() else self.slider:Show() end
		for i = 1, self.nrows do
			local b = self.rows[i]
			local d = self.data[self.offset + i]
			b.d = d
			if d then
				b.c = b.c or {}
				local ncols = d.cols and getn(d.cols) or 0
				if ncols > 0 then
					-- table row: every cell on a fixed column
					b.l:SetText("")
					b.r:SetText("")
					for j = 1, ncols do
						local c = d.cols[j]
						local fs = b.c[j]
						if not fs then
							fs = b:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
							fs:SetHeight(self.rowh)
							b.c[j] = fs
						end
						fs:ClearAllPoints()
						fs:SetPoint("LEFT", b, "LEFT", c[1], 0)
						fs:SetWidth(c[2])
						fs:SetJustifyH(c[4] or "LEFT")
						fs:SetText(W.L(c[3] or ""))
						fs:Show()
					end
				else
					b.r:SetText(W.L(d.r or ""))
					b.l:SetText(W.L(d.l or ""))
					-- d.indent: start the text further in (fights under their raid run)
					b.l:ClearAllPoints()
					b.l:SetPoint("LEFT", b, "LEFT", 4 + (d.indent or 0), 0)
					local rw = (d.r and d.r ~= "") and (b.r:GetStringWidth() + 12) or 0
					b.l:SetWidth(self.rowW - rw - 8 - (d.indent or 0))
				end
				-- d.art = { path, alpha, left, right, top, bottom } (tex coords crop the picture)
				if d.art and d.art[1] then
					b.art:SetTexture(d.art[1])
					b.art:SetTexCoord(d.art[3] or 0, d.art[4] or 1, d.art[5] or 0, d.art[6] or 1)
					b.art:SetAlpha(d.art[2] or 0.35)
					b.art:Show()
				else
					b.art:Hide()
				end
				for j = ncols + 1, getn(b.c) do b.c[j]:Hide() end
				-- raid mark icons: d.icons = { { x, mark }, ... }
				b.ic = b.ic or {}
				local nic = d.icons and getn(d.icons) or 0
				for j = 1, nic do
					local tex = b.ic[j]
					if not tex then
						tex = b:CreateTexture(nil, "OVERLAY")
						tex:SetTexture(W.Marks and W.Marks.Sheet and W.Marks.Sheet() or "Interface\\TargetingFrame\\UI-RaidTargetingIcons")
						tex:SetWidth(14)
						tex:SetHeight(14)
						b.ic[j] = tex
					end
					local m = d.icons[j][2]
					local cx, cy = math.mod(m - 1, 4), floor((m - 1) / 4)
					tex:SetTexCoord(cx * 0.25, cx * 0.25 + 0.25, cy * 0.25, cy * 0.25 + 0.25)
					tex:ClearAllPoints()
					tex:SetPoint("LEFT", b, "LEFT", d.icons[j][1], 0)
					tex:Show()
				end
				for j = nic + 1, getn(b.ic) do b.ic[j]:Hide() end
				-- icon cells (the Consumes grid): d.grid = { { x, state, icon, title, tip, text }, ... }
				b.g = b.g or {}
				local ng = d.grid and getn(d.grid) or 0
				for j = 1, ng do
					if not b.g[j] then b.g[j] = UI.GridCell(b, self.rowh - 4, wheel) end
					UI.SetGridCell(b.g[j], d.grid[j], b)
				end
				for j = ng + 1, getn(b.g) do b.g[j]:Hide() end
				if d.bar then
					-- (flat now: the glossy status bar art showed about 3/4 of its colour)
					b.bar:SetWidth(math.max(1, self.rowW * math.min(1, d.bar)))
					b.bar:SetVertexColor(d.cr or 0.5, d.cg or 0.5, d.cb or 0.5, (d.ba or 0.45) * 0.75)
					b.bar:Show()
				else
					b.bar:Hide()
				end
				if d.sel then
					b.stripe:SetTexture(1, 0.78, 0.25, 0.16)
				elseif d.head then
					b.stripe:SetTexture(0.16, 0.16, 0.2, 0.9)
				elseif math.mod(self.offset + i, 2) == 0 then
					b.stripe:SetTexture(1, 1, 1, 0.035)
				else
					b.stripe:SetTexture(0, 0, 0, 0)
				end
				b:Show()
			else
				b:Hide()
			end
		end
	end

	return L
end

-- one icon cell of a grid row: coloured edge, icon, hover tooltip; a click
-- counts as a click on its row
UI.GRID_LOOK = {   -- edge r, g, b, a, then fill r, g, b
	ok   = { 0.25, 0.75, 0.3, 1,    0.06, 0.12, 0.06 },
	miss = { 0.85, 0.15, 0.15, 1,   0.32, 0.04, 0.04 },
	unk  = { 0.5, 0.5, 0.55, 1,     0.12, 0.12, 0.14 },
	na   = { 0.2, 0.2, 0.24, 0.8,   0.07, 0.07, 0.09 },
	ready = { 1, 0.82, 0, 1,        0.2, 0.16, 0.02 },   -- off cooldown when they died
}
function UI.GridCell(row, size, wheel)
	local c = CreateFrame("Button", nil, row)
	c:SetWidth(size)
	c:SetHeight(size)
	c.edge = c:CreateTexture(nil, "BACKGROUND")
	c.edge:SetAllPoints(c)
	c.fill = c:CreateTexture(nil, "BORDER")
	c.fill:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	c.fill:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
	-- same set-up as the raid-mark icons (fixed size, OVERLAY), which draw fine
	c.icon = c:CreateTexture(nil, "OVERLAY")
	c.icon:SetWidth(size - 4)
	c.icon:SetHeight(size - 4)
	c.icon:SetPoint("CENTER", c, "CENTER", 0, 0)
	-- the X / ? / - mark sits on its own layer above the icon
	c.top = CreateFrame("Frame", nil, c)
	c.top:SetAllPoints(c)
	c.txt = c.top:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormal"))
	c.txt:SetPoint("CENTER", c, "CENTER", 0, 0)
	c.num = c.top:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	c.num:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
	local hl = c:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(c)
	hl:SetTexture(1, 1, 1, 0.18)
	c:EnableMouseWheel(true)
	c:SetScript("OnMouseWheel", wheel)
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c:SetScript("OnClick", function()
		local d = this:GetParent().d
		if d and d.click then d.click(d, arg1, 0) end
	end)
	c:SetScript("OnEnter", function()
		local g = this.g
		if not g then return end
		W.TT:SetOwner(this, "ANCHOR_RIGHT")
		W.TT:SetText(W.L(g[4] or ""), 1, 0.82, 0)
		for i = 1, getn(g[5] or {}) do W.TT:AddLine(W.LT(g[5][i]), 0.9, 0.9, 0.9, 1) end
		W.TT:Show()
	end)
	c:SetScript("OnLeave", function() W.TT:Hide() end)
	return c
end

function UI.SetGridCell(c, g, row)
	c.g = g
	local k = UI.GRID_LOOK[g[2]] or UI.GRID_LOOK.na
	c.edge:SetTexture(k[1], k[2], k[3], k[4])
	c.fill:SetTexture(k[5], k[6], k[7], 1)
	if g[3] then
		c.icon:SetTexture(g[3])
		c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- a missing one: the icon of what's needed, faded red under the X;
		-- off cooldown at death: faded under a yellow !
		if g[2] == "ready" then
			c.icon:SetVertexColor(1, 1, 0.6)
			c.icon:SetAlpha(0.45)
		elseif g[2] == "miss" then
			c.icon:SetVertexColor(1, 0.35, 0.35)
			c.icon:SetAlpha(0.5)
		else
			c.icon:SetVertexColor(1, 1, 1)
			c.icon:SetAlpha(1)
		end
		c.icon:Show()
	else
		c.icon:Hide()
	end
	c.txt:SetText(g[6] or "")
	c.num:SetText(g[7] and tostring(g[7]) or "")
	c:ClearAllPoints()
	c:SetPoint("LEFT", row, "LEFT", g[1], 0)
	c:Show()
end

function UI.RowEnter(b)
	local d = b.d
	if not d or not (d.tip or d.link) then return end
	W.TT:SetOwner(b, "ANCHOR_RIGHT")
	if d.link then
		-- an item: its real tooltip, then our lines under it
		W.TT:SetHyperlink(d.link)
		for i = 1, getn(d.tip or {}) do
			if type(d.tip[i]) == "string" and d.tip[i] ~= "" then W.TT:AddLine(W.LT(d.tip[i]), 0.9, 0.9, 0.9, 1) end
		end
		W.TT:Show()
		return
	end
	W.TT:SetText(W.LT(d.tipTitle or d.l or ""), 1, 0.82, 0, 1)
	for i = 1, getn(d.tip) do
		local line = d.tip[i]
		if type(line) == "table" then
			W.TT:AddDoubleLine(W.LT(line[1]), W.L(line[2]), 0.9, 0.9, 0.9, 1, 1, 1)
		elseif line and line ~= "" then
			W.TT:AddLine(W.LT(line), 0.9, 0.9, 0.9, 1)
		end
	end
	W.TT:Show()
end

------------------------------------------------------------------ frame
--
--  +-------------------------------------------------------------+
--  | WhoDidIt  mods                                        [x]   |  title bar
--  | +-----------+ +-------------------------------+-----------+ |
--  | | Encounters| | title / info / verdict        | shout btns| |  header
--  | |  list     | +-------------------------------+-----------+ |
--  | |           | [tab][tab][tab][tab][tab][tab]                |  tabs
--  | |           | +-------------------------------------------+ |
--  | |           | |  content list                             | |  content
--  | | [btn][btn]| +-------------------------------------------+ |
--  | | [btn][btn]| [meter modes / hint]               [Report]   |  bottom bar
--  | +-----------+                                               |
--  +-------------------------------------------------------------+

local PAD, GAP = 10, 8
local TOP = -58   -- under the title bar's two rows
local RX = PAD + LEFTW + GAP
local RW = WIDTH - RX - PAD
local HEADH = 78
local HEADW = RW - 24
local TABY = TOP - HEADH - 6
local TABH = 22
local CONTY = TABY - TABH - 4
local CONTH = HEIGHT + CONTY - 38
local BW = floor((LEFTW - 22) / 2)

local f = CreateFrame("Frame", "WhoDidItFrame", UIParent)
f:SetWidth(WIDTH)
f:SetHeight(HEIGHT)
f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
f:SetFrameStrata("HIGH")
f:SetToplevel(true)
f:SetMovable(true)
f:EnableMouse(true)
f:SetClampedToScreen(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", function() this:StartMoving() end)
f:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
UI.Flat(f, UI.COL.frame, UI.COL.frameEdge)
f:Hide()
UI.frame = f
tinsert(UISpecialFrames, "WhoDidItFrame")

-- WhoDidIt's colours in a 2-pixel line along the very top (red into gold, like its name)
UI.brandLine = f:CreateTexture(nil, "OVERLAY")
UI.brandLine:SetTexture(UI.FLAT)
UI.brandLine:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
UI.brandLine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
UI.brandLine:SetHeight(2)
if UI.brandLine.SetGradientAlpha then
	UI.brandLine:SetGradientAlpha("HORIZONTAL", 1, 0.33, 0.33, 0.95, 1, 0.82, 0, 0.95)
else
	UI.brandLine:SetVertexColor(1, 0.82, 0, 0.9)
end
local titleBar = f:CreateTexture(nil, "ARTWORK")
titleBar:SetTexture(UI.FLAT)
titleBar:SetVertexColor(UI.COL.title[1], UI.COL.title[2], UI.COL.title[3], UI.COL.title[4])
titleBar:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -5)
titleBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, -5)
titleBar:SetHeight(24)
-- a thin line under the title bar
local titleLine = f:CreateTexture(nil, "ARTWORK")
titleLine:SetTexture(UI.FLAT)
titleLine:SetVertexColor(UI.COL.frameEdge[1], UI.COL.frameEdge[2], UI.COL.frameEdge[3], 1)
titleLine:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", 0, 0)
titleLine:SetPoint("TOPRIGHT", titleBar, "BOTTOMRIGHT", 0, 0)
titleLine:SetHeight(1)
-- the second row: auto-loot and the add-on lights, on the right
local statusBar = f:CreateTexture(nil, "ARTWORK")
statusBar:SetTexture(1, 1, 1, 0.03)
statusBar:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", 0, -2)
statusBar:SetPoint("TOPRIGHT", titleBar, "BOTTOMRIGHT", 0, -2)
statusBar:SetHeight(20)

local title = f:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormalLarge"))
title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 4, -10)
title:SetText("|cffff5555Who|cffffd100DidIt|r")

local version = f:CreateFontString(nil, "OVERLAY", UI.F("GameFontDisableSmall"))
version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 4, 1)
version:SetText("v" .. W.version)

local envText = f:CreateFontString(nil, "OVERLAY", UI.F("GameFontDisableSmall"))
-- the add-on lights: on the left, under the title
envText:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 4, -38)
envText:SetJustifyH("LEFT")

local close = UI.CloseButton(f, -7, -7)

-- auto master looting: on/off at a glance, click to pick who gets the loot
local amlBtn = UI.Skin(CreateFrame("Button", nil, f, "UIPanelButtonTemplate"))
amlBtn:SetWidth(118)
amlBtn:SetHeight(18)
-- (placed under Hall of Fame, the same width, once the tab buttons exist - see below)
UI.BtnFont(amlBtn, 2)
amlBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
amlBtn:SetScript("OnClick", function()
	if not W.AutoML then W.Print(W.RESTART_MSG) return end
	if arg1 == "RightButton" then W.AutoML:SetOn(not W.AutoML:On()) else W.AutoML:TogglePanel(this) end
end)
amlBtn:SetScript("OnEnter", function()
	local A = W.AutoML
	W.TT:SetOwner(this, "ANCHOR_BOTTOMLEFT")
	W.TT:SetText(W.L("Auto master looting"), 1, 0.82, 0)
	if not A then W.TT:AddLine(W.L("Restart WoW to load it."), 1, 0.5, 0.5) W.TT:Show() return end
	W.TT:AddLine(W.L(A:On() and "|cff33ff33On|r - while you're the master looter, greys, whites and greens are handed out as soon as you open a corpse."
		or "|cffff5555Off|r - loot is handed out by hand as normal."), 0.9, 0.9, 0.9, 1)
	W.TT:AddLine(W.LF("Loot goes to: |cffffffff%s|r", A.Who(A:Target())), 0.9, 0.9, 0.9)
	W.TT:AddLine(W.LF("If your bags are full: |cffffffff%s|r", A:Backup() or W.L("nobody")), 0.9, 0.9, 0.9)
	W.TT:AddLine(W.L("Epics are never handed out - you get a warning and a sound."), 0.6, 0.6, 0.6, 1)
	W.TT:AddLine(W.L("Click: choose who gets the loot   Right-click: on / off"), 0.6, 0.6, 0.6)
	W.TT:Show()
end)
amlBtn:SetScript("OnLeave", function() W.TT:Hide() end)

function UI:UpdateAML()
	local A = W.AutoML
	if not A then amlBtn:SetText(W.L("|cff888888Auto-loot: ?|r")) return end
	local who = A:Target()
	amlBtn:SetText(A:On() and (W.L("Auto-loot: |cff33ff33ON|r") .. (who and ("|cffffffff > " .. string.sub(who, 1, 8) .. "|r") or "")) or W.L("Auto-loot: |cff888888off|r"))
end

-- the language flags, left of Auto-loot. Hover: the language's name (in its own
-- font). A click asks once more, in that language; a second click switches it
-- (the UI reloads: only the chosen language's texts are kept, Locale.lua).
-- No Locale.lua (updated, then only /reload): no flags until WoW restarts.
if W.Locale then
	local Loc = W.Locale
	local n = getn(Loc.LANGS)
	local FW, FH, GAP = 18, 12, 4
	local bar = CreateFrame("Frame", nil, f)
	bar:SetWidth(n * (FW + GAP) - GAP)
	bar:SetHeight(FH + 4)
	bar:SetPoint("RIGHT", amlBtn, "LEFT", -12, 0)
	local label = bar:CreateFontString(nil, "OVERLAY")
	label:SetPoint("RIGHT", bar, "LEFT", -8, 0)
	label:SetJustifyH("RIGHT")
	UI.flagBar, UI.flagBtns = bar, {}
	local pending, pendingAt
	local function say(L, text, r, g, b)
		label:SetFont(L.font or UI.FIRA, 11, "")
		label:SetTextColor(r, g, b)
		label:SetText(text)
	end
	-- the chosen flag bright with a gold edge, the others dimmed; its name beside them
	function UI.FlagIdle()
		pending = nil
		for i = 1, getn(UI.flagBtns) do
			local b = UI.flagBtns[i]
			local on = (b.lang.code == Loc.lang)
			b.tex:SetAlpha(on and 1 or 0.45)
			if on then b.edge:SetTexture(UI.COL.sel[1], UI.COL.sel[2], UI.COL.sel[3], 1) else b.edge:SetTexture(0, 0, 0, 0.9) end
		end
		say(Loc.BY[Loc.lang], Loc.BY[Loc.lang].name, 0.55, 0.55, 0.55)
	end
	for i = 1, n do
		local b = CreateFrame("Button", nil, bar)
		b:SetWidth(FW)
		b:SetHeight(FH)
		b:SetPoint("LEFT", bar, "LEFT", (i - 1) * (FW + GAP), 2)
		b.edge = b:CreateTexture(nil, "BACKGROUND")
		b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
		b.edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
		b.tex = b:CreateTexture(nil, "ARTWORK")
		b.tex:SetAllPoints(b)
		b.tex:SetTexture(Loc.Flag(Loc.LANGS[i].code))
		b.lang = Loc.LANGS[i]
		b:SetScript("OnEnter", function()
			this.tex:SetAlpha(1)
			if not pending then say(this.lang, this.lang.name, 1, 1, 1) end
		end)
		b:SetScript("OnLeave", function() if not pending then UI.FlagIdle() end end)
		b:SetScript("OnClick", function()
			local code = this.lang.code
			if code == Loc.lang then UI.FlagIdle() return end
			if pending == code and GetTime() - pendingAt < 8 then Loc.Set(code) return end
			UI.FlagIdle()
			pending, pendingAt = code, GetTime()
			this.tex:SetAlpha(1)
			say(this.lang, this.lang.confirm, 1, 0.82, 0)
		end)
		UI.flagBtns[i] = b
	end
	-- a click that wasn't followed by a second one: back to normal after a while
	W:Every(1, function() if pending and GetTime() - pendingAt > 8 then UI.FlagIdle() end end)
	UI.FlagIdle()
end

local function panel(x, y, w, h)
	local p = CreateFrame("Frame", nil, f)
	p:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
	p:SetWidth(w)
	p:SetHeight(h)
	UI.Flat(p, UI.COL.panel, UI.COL.panelEdge)
	return p
end

local function button(parent, text, w, h)
	local b = UI.Skin(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"))
	b:SetWidth(w)
	b:SetHeight(h or 20)
	b:SetText(text)
	return b
end

-- tooltip on hover; lines may be a function returning lines
local function tooltip(b, titleText, lines, anchor)
	b:SetScript("OnEnter", function()
		W.TT:SetOwner(this, anchor or "ANCHOR_RIGHT")
		W.TT:SetText(W.L(titleText), 1, 0.82, 0)
		local l = (type(lines) == "function") and lines() or lines
		for i = 1, getn(l) do W.TT:AddLine(W.LT(l[i]), 0.9, 0.9, 0.9, 1) end
		W.TT:Show()
	end)
	b:SetScript("OnLeave", function() W.TT:Hide() end)
end

------------------------------------------------------------------ the coffee button

-- Left of the X: the same icon (media\coffee.tga), place, words and link as in the maintainer's other
-- add-ons (OctoBG, UpsiUI, DMorph): change them together. A click opens a small box with a short text and
-- the link; nothing opens, prints or posts by itself. The game can't open a browser, so the link is copied
-- (ClassicAPI's CopyToClipboard) or marked for Ctrl+C.
UI.COFFEE = "https://buymeacoffee.com/bdot89"
UI.COFFEE_ICON = "Interface\\AddOns\\WhoDidIt\\media\\coffee"
-- When the maintainer is around most, in hours of UTC (winter; an hour earlier in summer), shown in the
-- player's own clock. Worked out on this PC: nothing is asked or sent. The same hours in every add-on.
UI.COFFEE_FROM, UI.COFFEE_TO = 20, 24
-- the line about it, and true while it is that time now
function UI.CoffeeActive()
	local mon = tonumber(date("!%m") or "")
	local _, _, h, m = string.find(date("%H:%M") or "", "^(%d+):(%d+)")
	local _, _, uh, um = string.find(date("!%H:%M") or "", "^(%d+):(%d+)")
	if not (h and uh and mon) then return W.L("Active and replying all day") end
	local mine = h * 60 + m
	local off = mine - (uh * 60 + um) - ((mon > 3 and mon < 11) and 60 or 0)
	local from = math.mod(UI.COFFEE_FROM * 60 + off + 2880, 1440)
	local to = math.mod(UI.COFFEE_TO * 60 + off + 2880, 1440)
	local function clock(t) return string.format("%02d:%02d", floor(t / 60), math.mod(t, 60)) end
	local on = math.mod(mine - from + 1440, 1440) < math.mod(to - from + 1440, 1440)
	return W.LF("Active and replying all day, most of all %s - %s", clock(from), clock(to)), on
end
-- the maintainer's words for the mouse-over: { text, size, r, g, b, room above }
-- (a function gives its own text, green while its second answer is true)
UI.COFFEE_HOVER = {
	{ "Support our projects!", 22, 1, 0.87, 0 },
	{ "Support your future!", 18, 1, 1, 1 },
	{ "Highly active!", 15, 0.55, 0.9, 0.55, 8 },
	{ "Fast response to requests!", 15, 0.55, 0.9, 0.55 },
	{ "Even faster bug fixing!", 15, 0.55, 0.9, 0.55 },
	{ "About 530 hours of work on all my add-ons", 15, 1, 1, 1, 8 },
	{ UI.CoffeeActive, 15, 1, 1, 1 },
	{ "Look at our page for future projects!", 15, 1, 0.87, 0, 8 },
	{ "WhoDidIt is free and stays free.", 12, 0.75, 0.77, 0.82, 8 },
	{ "Click if you would like to support it.", 12, 0.75, 0.77, 0.82 },
}
do
	local b = CreateFrame("Button", nil, f)
	b:SetWidth(22)
	b:SetHeight(22)
	b:SetPoint("RIGHT", close, "LEFT", -6, 0)
	b:SetFrameLevel(close:GetFrameLevel() + 1)
	local t = b:CreateTexture(nil, "ARTWORK")
	t:SetTexture(UI.COFFEE_ICON)
	t:SetAllPoints(b)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(UI.COFFEE_ICON)
	hl:SetAllPoints(b)
	hl:SetBlendMode("ADD")
	hl:SetAlpha(0.35)
	UI.coffeeBtn = b

	-- the mouse over it: a big panel of its own (the game tooltip's fonts stay as they are)
	local hover = CreateFrame("Frame", nil, f)
	hover:SetFrameStrata("TOOLTIP")
	hover:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -6)
	UI.Flat(hover, { UI.COL.panel[1], UI.COL.panel[2], UI.COL.panel[3], 1 }, UI.COL.frameEdge)
	hover:Hide()
	UI.coffeeHover = hover
	local big = hover:CreateTexture(nil, "ARTWORK")
	big:SetTexture(UI.COFFEE_ICON)
	big:SetWidth(56)
	big:SetHeight(56)
	big:SetPoint("TOPLEFT", hover, "TOPLEFT", 14, -14)
	hover.lines = {}
	for i = 1, getn(UI.COFFEE_HOVER) do hover.lines[i] = hover:CreateFontString(nil, "OVERLAY") end
	-- laid out at every mouse-over: the hours change with the clock, the words and their font with the language
	function UI.CoffeeHover()
		local y, wide = -14, 0
		for i = 1, getn(UI.COFFEE_HOVER) do
			local l, fs = UI.COFFEE_HOVER[i], hover.lines[i]
			local x = (i <= 2) and 82 or 14
			local words, on = l[1], nil
			if type(words) == "function" then words, on = words() else words = W.L(words) end
			y = y - (l[6] or 0)
			fs:SetFont(UI.FONT_BOLD, l[2], "")
			if on then fs:SetTextColor(0.55, 0.9, 0.55) else fs:SetTextColor(l[3], l[4], l[5]) end
			fs:SetShadowColor(0, 0, 0, 0.9)
			fs:SetShadowOffset(1, -1)
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", hover, "TOPLEFT", x, y)
			fs:SetText(words)
			wide = math.max(wide, x + (fs:GetStringWidth() or 0))
			y = y - l[2] - 7
			if i == 2 and y > -76 then y = -76 end   -- below the icon
		end
		hover:SetWidth(math.max(330, wide + 14))
		hover:SetHeight(8 - y)
		hover:Show()
	end
	hover:SetScript("OnHide", function() this:Hide() end)   -- (closed with the window: not back with it)
	b:SetScript("OnEnter", function() if not UI.coffeeBox:IsShown() then UI.CoffeeHover() end end)
	b:SetScript("OnLeave", function() hover:Hide() end)

	local box = CreateFrame("Frame", nil, f)
	box:SetFrameStrata("FULLSCREEN_DIALOG")
	box:SetWidth(440)
	box:SetHeight(210)
	box:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -6)
	box:EnableMouse(true)
	UI.Flat(box, { UI.COL.panel[1], UI.COL.panel[2], UI.COL.panel[3], 1 }, UI.COL.frameEdge)
	box:Hide()
	UI.coffeeBox = box
	local icon = box:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(UI.COFFEE_ICON)
	icon:SetWidth(40)
	icon:SetHeight(40)
	icon:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -10)
	local head = box:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormalLarge"))
	head:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	head:SetText("Enjoying WhoDidIt?")
	local text = box:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
	text:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -60)
	text:SetWidth(412)
	text:SetJustifyH("LEFT")
	text:SetText("I make my add-ons in my free time, and they are free and will stay free. If they make your game better, a coffee helps me keep building and fixing them. Thank you for your support!")

	local link = CreateFrame("EditBox", nil, box)
	link:SetAutoFocus(false)
	link:SetWidth(312)   -- the whole address has to fit: its start scrolled away at 220 px
	link:SetHeight(24)
	link:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 14, 34)
	link:SetFontObject(UI.FO("GameFontHighlightSmall"))
	link:SetTextInsets(6, 6, 0, 0)
	UI.Flat(link, UI.COL.frame, UI.COL.btnEdge)
	link:SetText(UI.COFFEE)
	link:SetScript("OnTextChanged", function()   -- to copy from, not to type in
		if this:GetText() ~= UI.COFFEE then
			this:SetText(UI.COFFEE)
			this:HighlightText()
		end
	end)
	link:SetScript("OnEscapePressed", function() box:Hide() end)
	box.link = link
	local said = box:CreateFontString(nil, "OVERLAY", UI.F("GameFontDisableSmall"))
	said:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 14, 12)
	box.said = said
	local copy = button(box, "Copy link", 92, 24)
	copy:SetPoint("LEFT", link, "RIGHT", 8, 0)
	copy:SetScript("OnClick", function()
		local ok, n = false, nil
		if CopyToClipboard then ok, n = pcall(CopyToClipboard, UI.COFFEE) end
		link:SetFocus()
		link:HighlightText()
		said:SetText(W.L((ok and n and n ~= 0) and "Copied. Paste it in your browser with Ctrl+V."
			or "Press Ctrl+C, then paste it in your browser."))
	end)
	box.copy = copy
	box:SetScript("OnHide", function()
		link:ClearFocus()
		this:Hide()   -- closed together with the window: not open again with it
	end)
	b:SetScript("OnClick", function()
		if box:IsShown() then box:Hide() return end
		hover:Hide()
		said:SetText(W.L("Copy the link and open it in your browser."))
		-- (sized here: the language and its font are known by now)
		head:SetFont(UI.FONT_BOLD, 20, "")
		text:SetFont(UI.FONT, 14, "")
		link:SetFont(UI.FONT, 13, "")
		said:SetFont(UI.FONT, 13, "")
		box:Show()
		-- (a translation can need another line)
		box:SetHeight(math.max(210, 60 + (text:GetHeight() or 0) + 74))
		UI.Fit(copy)
	end)
end

-- "Posts to: Raid" for the tooltips
function UI.PostsTo() return W.LF("|cff888888Posts to: %s|r", W.Shout:ChannelLabel()) end

-- "  - 23 online" after the add-on lights (W.Board's count of WhoDidIt users on the realm)
function UI.OnlineText()
	local B = W.Board
	if not (B and B.OnlineCount) or not (WhoDidItDB and WhoDidItDB.opts.shareBoard) then return "" end
	return "   |cff666666-|r  |cff888888" .. W.LF("%s online", B.OnlineCount()) .. "|r"
end

-- the add-on lights in the title bar: hover explains them, click = ClassicAPI guide
do
	local hover = CreateFrame("Button", nil, f)
	hover:SetPoint("TOPLEFT", envText, "TOPLEFT", -2, 3)
	hover:SetPoint("BOTTOMRIGHT", envText, "BOTTOMRIGHT", 2, -3)
	hover:SetScript("OnClick", function() W:ClassicApiInfo() end)
	tooltip(hover, "Add-ons WhoDidIt uses", function()
		local e = W.env
		local function st(v, yes, no) return v and ("|cff33ff33" .. W.L(yes) .. "|r") or W.L(no) end
		local B = W.Board
		local l = {
			(B and B.OnlineCount) and (W.LF("|cffffffff%s|r WhoDidIt users online on %s (%s)", B.OnlineCount(), B.Realm(), W.L(B.Faction()))
				.. W.L("|cff888888 - heard on WhoDidIt's hidden channel in the last 25 min; players with sharing off aren't counted|r")) or " ",
			" ",
			"Nampower: " .. st(e.nampower, "found", "|cffff5555missing - only deaths are tracked|r"),
			"SuperWoW: " .. st(e.superwow, "found", "|cffff5555missing - most tracking is off|r"),
			W.L("Threat") .. ": " .. st(e.twthreat or WhoDidItDB.opts.queryThreat, "on", "|cffff5555off|r"),
			"ClassicAPI: " .. st(e.classicapi, "found", "|cff999999not installed (optional)|r"),
			" ",
		}
		if e.classicapi then
			tinsert(l, "|cff33ff33ClassicAPI adds:|r")
		else
			tinsert(l, "|cffffd100Optional - WhoDidIt works fine without it. ClassicAPI would add:|r")
		end
		for i = 1, getn(W.CAPI_PERKS) do tinsert(l, "|cff33ff33+|r " .. W.L(W.CAPI_PERKS[i])) end
		if not e.classicapi then
			tinsert(l, " ")
			tinsert(l, "|cffffd100To get it:|r exit WoW and double-click tools\\Install-ClassicAPI.cmd in the WhoDidIt folder.")
			tinsert(l, "|cff888888Click for the details in chat.|r")
		end
		return l
	end, "ANCHOR_BOTTOMLEFT")
end

local function cycle(list, cur)
	for i = 1, getn(list) do
		if list[i] == cur then return list[i + 1] or list[1] end
	end
	return list[1]
end

------------------------------------------------------------------ left: encounters

local left = panel(PAD, TOP, LEFTW, HEIGHT + TOP - PAD)

local leftHead = left:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormal"))
leftHead:SetPoint("TOPLEFT", left, "TOPLEFT", 10, -9)
leftHead:SetText("Encounters")

local leftCount = left:CreateFontString(nil, "OVERLAY", UI.F("GameFontDisableSmall"))
leftCount:SetPoint("TOPRIGHT", left, "TOPRIGHT", -10, -11)
leftCount:SetJustifyH("RIGHT")

local fightList = CreateList(left, FROWS, FROWH, LEFTW - 12)
fightList:SetPoint("TOPLEFT", left, "TOPLEFT", 6, -28)

-- Rankings: Raids or 5-mans, in place of the list's title
do
	local w = floor((LEFTW - 20) / 2)
	UI.kindBtns = {}
	local defs = {
		{ false, "Raids", { "Raid rankings: boss kill times and full clears of every guild,\nfrom Chronicle, through the maintainer's master feed." } },
		{ true, "5-mans", { "5-man rankings: the fastest groups through each level-60 dungeon,\nfirst pull to the last boss. Click a group for its run:\nmembers, boss splits and deaths. Name your group when it finishes." } },
	}
	for i = 1, getn(defs) do
		local d = defs[i]
		local b = button(left, d[2], w, 20)
		b:SetPoint("TOPLEFT", left, "TOPLEFT", 8 + (i - 1) * (w + 4), -5)
		b.five = d[1]
		b:SetScript("OnClick", function()
			UI.rk.five = this.five or nil
			UI.rk.boss = nil; UI.rk.log = nil; UI.rk.run = nil; UI.rk.web = nil
			UI:Refresh()
		end)
		tooltip(b, d[2], d[3])
		b:Hide()
		UI.kindBtns[i] = b
	end
end

--[[ the panel under the list - the same on every tab:
	  [ Post to: Raid                ]   <- where WhoDidIt posts (every tab)
	  [ row 4 ]  [ row 4 ]               <- this tab's buttons (2 x 4 grid)
	  ...
	  [ row 1 ]  [ row 1 ]                                                    ]]
local sep = left:CreateTexture(nil, "ARTWORK")
sep:SetTexture(1, 1, 1, 0.12)
sep:SetHeight(1)
sep:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 132)
sep:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 132)

-- smaller text, so labels like "Auto shout-outs: smart" fit
local function smallText(b)
	return UI.BtnFont(b, 2)
end

-- 2 x 4 button grid, row 1 at the bottom
local function gridButton(text, row, col)
	local b = smallText(button(left, text, BW, 20))
	b:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8 + (col - 1) * (BW + 6), 8 + (row - 1) * 24)
	return b
end

-- where WhoDidIt posts: one selector, same place on every tab
local chanBtn = smallText(button(left, "Post to: Raid", BW * 2 + 6, 20))
chanBtn:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 8 + 4 * 24)
chanBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
chanBtn:SetScript("OnClick", function()
	W.Shout:CycleChannel(arg1 == "RightButton")
	UI:Refresh()
end)
tooltip(chanBtn, "Post to", function()
	return {
		"Where everything WhoDidIt posts goes: fight summaries, Report, Name & Shame,\nBig Them Up, shout-outs, kill and clear banter, and the rival watch.",
		W.LF("Now: |cffffffff%s|r", W.Shout:ChannelLabel()),
		"Click: next channel   Right-click: previous",
		"Raid, Raid Warning, Party, Guild, Officer, Say, Yell, Only me (a preview just for you).",
		"|cff888888A custom channel: /wdi channel <name>. If you're not in the group or guild it names, posts show only to you.|r",
	}
end)

-- Fights tab
local shameBtn  = gridButton("|cffff5555Name & Shame|r", 4, 1)
local praiseBtn = gridButton("|cff33ff33Big Them Up|r", 4, 2)
local annBtn    = gridButton("Auto summary: me", 3, 1)
local autoBtn   = gridButton("Shout-outs: off", 3, 2)
local trashBtn  = gridButton("Track trash: off", 2, 1)
local demoBtn   = gridButton("|cff33ccffDemo fight|r", 2, 2)
local delBtn    = gridButton("Delete fight", 1, 1)
local clearBtn  = gridButton("Clear all fights", 1, 2)

StaticPopupDialogs["WHODIDIT_CLEAR"] = {
	text = "Delete ALL saved WhoDidIt fights?",
	button1 = YES, button2 = NO,
	OnAccept = function()
		WhoDidItDB.fights = {}
		UI.selIdx = 1
		UI:Refresh()
	end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

StaticPopupDialogs["WHODIDIT_DELETE"] = {
	text = "Delete this fight?\n\n%s",
	button1 = YES, button2 = NO,
	OnAccept = function()
		if UI.selIdx and UI.selIdx > 0 and WhoDidItDB.fights[UI.selIdx] then
			tremove(WhoDidItDB.fights, UI.selIdx)
			if UI.selIdx > getn(WhoDidItDB.fights) then UI.selIdx = getn(WhoDidItDB.fights) end
			if UI.selIdx < 1 then UI.selIdx = 1 end
			UI.detail = nil; UI.cause = nil
			UI:Refresh()
		end
	end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
delBtn:SetScript("OnClick", function()
	local rec = UI.selIdx and UI.selIdx > 0 and WhoDidItDB.fights[UI.selIdx]
	if rec then W.ShowPopup("WHODIDIT_DELETE", (rec.enc or "?") .. " " .. W.L(rec.result or "") .. "  " .. (rec.date or "")) end
end)
tooltip(delBtn, "Delete fight", { "Delete the fight selected in the list above. Asks first." })

clearBtn:SetScript("OnClick", function() W.ShowPopup("WHODIDIT_CLEAR") end)
tooltip(clearBtn, "Clear all fights", { "Delete every saved fight. Asks first." })

trashBtn:SetScript("OnClick", function()
	WhoDidItDB.opts.trackTrash = not WhoDidItDB.opts.trackTrash
	UI:Refresh()
end)
tooltip(trashBtn, "Track trash", { "On: elite trash pulls are recorded and analysed too.", "Off: raid bosses only (recommended)." })

annBtn:SetScript("OnClick", function()
	WhoDidItDB.opts.announce = cycle({ "self", "channel", "off" }, WhoDidItDB.opts.announce)
	UI:Refresh()
end)
tooltip(annBtn, "Auto summary after each fight", function()
	return {
		"A summary after every boss fight: kill or wipe, time, deaths, why, who's to blame.",
		W.LF("on - a short two-line post to %s (one post, even with shout-outs on)", W.Shout:ChannelLabel()),
		"me - the full summary in your own chat, nobody else sees it",

		"off - nothing",
		"|cff888888Click to change. Report (bottom right) posts the full report any time.|r",
	}
end)

autoBtn:SetScript("OnClick", function()
	WhoDidItDB.opts.autoShout = cycle({ "off", "smart", "shame", "praise", "both" }, WhoDidItDB.opts.autoShout)
	UI:Refresh()
end)
tooltip(autoBtn, "Auto shout-outs after each fight", function()
	return {
		"A short post by itself after each fight - two lines:\nafter a wipe: why, and the top 3 to blame; after a kill: MVP, top damage and heals.",
		"off - never   smart / both - every fight   shame - wipes only   praise - kills only",
		"With Auto summary on as well, it's still one post, not two.",
		"|cff888888Name & Shame / Big Them Up (above) post the longer versions.|r",
		W.LF("|cff888888Posts to: %s. Demo fights only post to your own chat.|r", W.Shout:ChannelLabel()),
	}
end)

demoBtn:SetScript("OnClick", function()
	if IsShiftKeyDown() then W.Demo:Live() else W.Demo:Instant() end
end)
tooltip(demoBtn, "Demo / test mode", {
	"Click: add two scripted sample fights (a messy wipe and a kill) that use every feature - deaths, aggro, mechanics, threat, meters, shout-outs.",
	"Shift-click: watch the wipe play out live at 4x speed.",
	"|cff888888Automatic posts after demo fights stay in your chat. Clicking Report / Name & Shame / Big Them Up posts for real, tagged DEMO. /wdi demo clear removes them.|r",
})

------------------------------------------------------------------ right: header

local header = panel(RX, TOP, RW, HEADH)

local rTitle = header:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormalLarge"))
rTitle:SetPoint("TOPLEFT", header, "TOPLEFT", 10, -9)
rTitle:SetWidth(HEADW)
rTitle:SetHeight(18)
rTitle:SetJustifyH("LEFT")

local rInfo = header:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
rInfo:SetPoint("TOPLEFT", rTitle, "BOTTOMLEFT", 0, -3)
rInfo:SetWidth(HEADW)
rInfo:SetHeight(12)
rInfo:SetJustifyH("LEFT")

local rVerdict = header:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
rVerdict:SetPoint("TOPLEFT", rInfo, "BOTTOMLEFT", 0, -5)
rVerdict:SetWidth(HEADW)
rVerdict:SetHeight(28)
rVerdict:SetJustifyH("LEFT")
rVerdict:SetJustifyV("TOP")

UI.headArt = header:CreateTexture(nil, "BACKGROUND")
UI.headArt:SetPoint("TOPLEFT", header, "TOPLEFT", 4, -4)
UI.headArt:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -4, 4)
UI.headArt:Hide()
UI.headShade = header:CreateTexture(nil, "BORDER")
UI.headShade:SetPoint("TOPLEFT", header, "TOPLEFT", 4, -4)
UI.headShade:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -4, 4)
UI.headShade:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
if UI.headShade.SetGradientAlpha then
	UI.headShade:SetGradientAlpha("HORIZONTAL", 0, 0, 0, 0.9, 0, 0, 0, 0.2)
else
	UI.headShade:SetVertexColor(0, 0, 0, 0.6)
end
UI.headShade:Hide()
-- the header shows the raid it's about (nil: plain)
function UI.SetHeaderArt(zone)
	local a = zone and UI.ZoneArt(zone)
	if a then
		UI.headArt:SetTexture(a[1])
		UI.headArt:SetTexCoord(0, 1, 0.40, 0.58)
		UI.headArt:SetAlpha(0.6)
		UI.headArt:Show()
		UI.headShade:Show()
	else
		UI.headArt:Hide()
		UI.headShade:Hide()
	end
end

-- RollForML: where soft-res sheets are made, with a copy box for the link
local SR_SITE = "https://raidres.fly.dev"
local srCopy = button(header, "Copy link", 84, 20)
srCopy:SetPoint("TOPRIGHT", header, "TOPRIGHT", -10, -10)
srCopy:SetScript("OnClick", function()
	W:CopyLink("Soft-res sheets", SR_SITE)
end)
tooltip(srCopy, "raidres.fly.dev", { "The website where you make the soft-res sheet: raiders pick their items there,\nthen you use its RollFor export to import the sheet here.",
	"Click: copies the link (with ClassicAPI straight to your clipboard,\notherwise a box opens with it selected - press Ctrl+C)." }, "ANCHOR_LEFT")
local srSite = header:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormal"))
srSite:SetPoint("RIGHT", srCopy, "LEFT", -8, 0)
srSite:SetText("|cffaaaaaaSoft-res sheets:|r  |cffffd100raidres.fly.dev|r")
srCopy:Hide()
srSite:Hide()

local function finishedRec()
	local rec = UI:Current()
	if not rec or rec.result == "LIVE" then W.Print("Pick a finished fight first.") return nil end
	return rec
end

-- Name & Shame / Big Them Up live in the panel under the fight list
shameBtn:SetScript("OnClick", function()
	local rec = finishedRec()
	if rec then W.Shout:Shame(rec) end
end)
tooltip(shameBtn, "Name & Shame", function()
	return {
		"Post this fight's hall of shame: Most to blame, Threat Junkie, Floor Inspector,\nFire Enthusiast, Bomb Squad, AFK Award, Participation Trophy, plus two bonus awards\n(Glass Cannon, Potion Hoarder, Splattered...). Award names change every post.",
		"Shame one player: Shift-click their name anywhere in the window.",
		UI.PostsTo(),
	}
end)
praiseBtn:SetScript("OnClick", function()
	local rec = finishedRec()
	if rec then W.Shout:Praise(rec) end
end)
tooltip(praiseBtn, "Big Them Up", function()
	return {
		"Post this fight's stars: Damage King, Top Healer, Iron Wall, Kick Master,\nCleanser, Tranq Sniper, Never Stops, everyone who played flawlessly, plus two bonus\nawards (Biggest Hit, Crit Machine, Last One Standing...). Award names change every post.",
		"Big up one player: Alt-click their name anywhere in the window.",
		UI.PostsTo(),
	}
end)

------------------------------------------------------------------ right: tabs + content

local TABS = {
	{ id = "summary",  text = "Summary",  tip = { "The short version: why the fight was lost (or how it was won),\nthe main causes ranked, the blame board and the top heroes." } },
	{ id = "deaths",   text = "Deaths",   tip = { "Every death in order, with what killed them.", "Hover one for the last seconds before it, click it for the full recap." } },
	{ id = "mistakes", text = "Mistakes", tip = { "Everything WhoDidIt counted against someone: standing in fire,\npulling aggro, missed interrupts... with the blame points for each." } },
	{ id = "heroes",   text = "Heroes",   tip = { "The plays that saved someone: clutch heals, shields, taunts,\nbattle res, dispels and more." } },
	{ id = "threat",   text = "Threat",   tip = { "Every time the boss changed target, who it went for and their threat %,\nplus each player's highest threat. Keep the boss targeted to record it." } },
	{ id = "meters",   text = "Meters",   tip = { "Damage, healing, damage taken, activity and utility for the fight.", "Damage and healing also show crit % and the biggest hit.", "Hover a player for every spell: total, share, hits, crit % and biggest.", "Pick one with the buttons at the bottom." } },
	{ id = "timeline", text = "Timeline", tip = { "Everything that happened, second by second." } },
}
local TABW = floor((RW - (getn(TABS) - 1) * 4) / getn(TABS))
UI.tabButtons = {}
for i = 1, getn(TABS) do
	local t = TABS[i]
	local b = button(f, t.text, TABW, TABH)
	b:SetPoint("TOPLEFT", f, "TOPLEFT", RX + (i - 1) * (TABW + 4), TABY)
	b.id = t.id
	b:SetScript("OnClick", function()
		UI.tab = this.id
		UI.detail = nil; UI.cause = nil
		UI.tl = nil   -- the Timeline tab button shows everyone
		UI:Refresh()
	end)
	if t.tip then tooltip(b, t.text, t.tip) end
	UI.tabButtons[i] = b
end

local content = panel(RX, CONTY, RW, CONTH)
local mainList = CreateList(content, NROWS, ROWH, RW - 10)
mainList:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -6)

-- Consumes tab: a grid like DopingControl's - taller rows, a column per
-- consumable slot, and a column header that stays put while you scroll
UI.CG = {
	ROWH = 26, NAME = 6, ROLE = 120, X = 178, STEP = 30, READY = 540, USED = 588,
	COLS = {   -- label, name, slots (or "WPN"), what counts
		{ "FLK", "Flask", { FLASK = true }, "Titans, Supreme Power, Distilled Wisdom..." },
		{ "FOD", "Food", { FOOD = true, ALC = true }, "Well Fed and the other food buffs, drinks" },
		{ "AP", "Attack power", { AP = true }, "Juju Might, Winterfall Firewater" },
		{ "STR", "Strength", { STR = true }, "Elixir of Giants, Juju Power" },
		{ "AGI", "Agility", { AGI = true }, "Elixir of the Mongoose, Greater Agility" },
		{ "SP", "Spell power", { GAE = true, SCHOOL = true, DREAMT = true, SHARD = true }, "Greater Arcane Elixir, Firepower, Shadow / Frost Power, Dreamshard" },
		{ "MP5", "Mana regen", { MP5 = true }, "Mageblood" },
		{ "ARM", "Armor", { ARM = true }, "Elixir of Superior / Greater Defense" },
		{ "STA", "Stamina / health", { HPELX = true, ZANZA = true }, "Elixir of Fortitude, Spirit of Zanza" },
		{ "BLS", "Blasted Lands", { BL = true }, "R.O.I.D.S., Scorpok, Rage of Ages, Lung Juice, Cerebral Cortex..." },
		{ "PROT", "Protection potion", { PROT = true }, "Fire / Nature / Frost / Shadow / Arcane Protection" },
		{ "WPN", "Weapon", "WPN", "Oil or sharpening / weight stone; shamans: their weapon imbue" },
	},
}
local consList = CreateList(content, floor(NROWS * ROWH / UI.CG.ROWH) - 1, UI.CG.ROWH, RW - 10)
consList:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -6 - UI.CG.ROWH)
consList:Hide()
-- the grid's column header: fixed above the rows; its labels follow the
-- view (Buffs: a column per consumable slot, Used: a column per kind of item)
do
	local CG = UI.CG
	local h = CreateFrame("Frame", nil, content)
	h:SetWidth(RW - 28)
	h:SetHeight(CG.ROWH - 2)
	h:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -6)
	local bg = h:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(h)
	bg:SetTexture(0.25, 0.25, 0.32, 0.55)
	local function label(x, w)
		local b = CreateFrame("Button", nil, h)
		b:SetWidth(w)
		b:SetHeight(CG.ROWH - 2)
		b:SetPoint("LEFT", h, "LEFT", x, 0)
		b.fs = b:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormalSmall"))
		b.fs:SetAllPoints(b)
		b.fs:SetJustifyH("CENTER")
		b:SetScript("OnEnter", function()
			if not this.tipTitle then return end
			W.TT:SetOwner(this, "ANCHOR_TOP")
			W.TT:SetText(W.L(this.tipTitle), 1, 0.82, 0)
			for i = 1, getn(this.tip or {}) do W.TT:AddLine(W.LT(this.tip[i]), 0.9, 0.9, 0.9, 1) end
			W.TT:Show()
		end)
		b:SetScript("OnLeave", function() W.TT:Hide() end)
		return b
	end
	-- Buffs / Used: which grid the tab shows
	local function toggle(x, text, view, tip)
		local b = smallText(button(h, text, 50, 18))
		b:SetPoint("LEFT", h, "LEFT", x, 0)
		b:SetScript("OnClick", function() UI.consView = view; UI:Refresh() end)
		tooltip(b, text, tip, "ANCHOR_TOP")
		return b
	end
	h.buffs = toggle(4, "Buffs", "buffs", { "Consumable buffs at the pull, per slot, and what each role was missing." })
	h.used = toggle(58, "Used", "used", { "Every potion, rune, tea, healthstone, bandage and bomb used during the fight." })
	h.role = label(CG.ROLE, 52)
	h.cols = {}
	for i = 1, 12 do h.cols[i] = label(CG.X + (i - 1) * CG.STEP, CG.STEP) end
	h.ready = label(CG.READY, 44)
	h.usedCol = label(CG.USED, 54)
	consList.head = h
	h:Hide()
end

-- fill the header for a view: cols = { { label, name, what }, ... }, then the two end columns
function UI.SetGridHead(cols, endA, endB)
	local h = consList.head
	local key = UI.consView or "buffs"
	UI.SkinSelect(h.used, key == "used"); UI.SkinSelect(h.buffs, key ~= "used")
	h.role.fs:SetText(W.L("ROLE"))
	h.role.tipTitle, h.role.tip = "Role", { "Tank, healer, melee, ranged or caster - from what they did in the fight." }
	for i = 1, getn(h.cols) do
		local b, c = h.cols[i], cols[i]
		if c then
			b.fs:SetText(W.L(c[1]))
			b.tipTitle, b.tip = c[2], c[3]
			b:Show()
		else
			b:Hide()
		end
	end
	h.ready.fs:SetText(W.L(endA[1])); h.ready.tipTitle, h.ready.tip = endA[2], endA[3]
	h.usedCol.fs:SetText(W.L(endB[1])); h.usedCol.tipTitle, h.usedCol.tip = endB[2], endB[3]
end

-- the Consumes grid replaces the normal list while that tab is open
function UI.ShowGrid(on)
	if on then
		mainList:Hide()
		consList:Show()
		consList.head:Show()
	else
		consList:Hide()
		consList.head:Hide()
		mainList:Show()
	end
end

------------------------------------------------------------------ bottom bar

local METERS = {
	{ id = "dmg",   text = "Damage",   tip = { "Damage done, per second and share of the raid's total." } },
	{ id = "heal",  text = "Healing",  tip = { "Healing done (without overhealing), per second and share." } },
	{ id = "taken", text = "Taken",    tip = { "Damage taken - who soaked the most." } },
	{ id = "act",   text = "Activity", tip = { "How much of their time alive each player spent casting, swinging or healing.", "Low activity = standing around." } },
	{ id = "util",  text = "Utility",  tip = { "Interrupts, dispels, tranquilizing shots and items used." } },
}
UI.meterButtons = {}
for i = 1, getn(METERS) do
	local m = METERS[i]
	local b = button(f, m.text, 78, 20)
	b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", RX + (i - 1) * 82, PAD)
	b.id = m.id
	b:SetScript("OnClick", function()
		UI.meter = this.id
		UI:Refresh()
	end)
	if m.tip then tooltip(b, m.text, m.tip) end
	UI.meterButtons[i] = b
end

-- per-tab post buttons in the bottom bar (they replace the hint line)
local ACTIONS = {
	consumes = {
		{ "Post summary", function(rec) W.Shout:Consumes(rec, "summary") end,
		  "Flask / food / elixir counts, protection potions, items used and the most prepared players." },
		{ "Post missing", function(rec) W.Shout:Consumes(rec, "missing") end,
		  "Who was missing what their role needs: flask, food, role elixir, weapon oil / stone." },
		{ "Post everyone", function(rec) W.Shout:Consumes(rec, "full") end,
		  "One line per player: every consumable buff they had and every item they used. Long!" },
		{ "Check raid now", function() W.Cons:Check(IsShiftKeyDown()) end,
		  "Scan everyone's buffs right now (before the pull) and list who's missing what their role needs. Only you see it - Shift-click to post it. Also runs by itself on every ready check.",
		  true },
		{ "Open DopingControl", function() W.Cons:OpenFull() end,
		  "Opens DopingControl, the full raid check (built in): every consumable, class buff, debuff, resistance, hit cap and enchant, per player, with icons. Also /dc.",
		  true, true, true },
	},
	mistakes = {
		{ "Post mistakes", function(rec) W.Shout:Mistakes(rec) end,
		  "The blame board and the biggest mistakes, with their times and points." },
		{ "Name & Shame", function(rec) W.Shout:Shame(rec) end,
		  "The hall of shame: the top 3 to blame and the awards (Threat Junkie, Floor Inspector...)." },
	},
	heroes = {
		{ "Post heroes", function(rec) W.Shout:Heroes(rec) end,
		  "The hero board and the biggest game-saving plays, with their times and points." },
		{ "Big Them Up", function(rec) W.Shout:Praise(rec) end,
		  "The stars of the fight: Damage King, Top Healer, Iron Wall, Kick Master..." },
	},
}
UI.actionButtons = {}
for tab, list in pairs(ACTIONS) do
	UI.actionButtons[tab] = {}
	for i = 1, getn(list) do
		local a = list[i]
		local big = a[6]   -- the one that opens a whole addon: wider, at the right end, green
		local b = button(f, big and ("|cffffffff" .. a[1] .. "|r") or a[1], big and 140 or 104, 20)
		if big then
			-- left of the Report button (96 wide, at the bottom right corner)
			b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD - 96 - 6, PAD)
			UI.Flat(b, { 0.06, 0.24, 0.1, 0.96 }, { 0.25, 0.85, 0.35, 1 })
		else
			b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", RX + (i - 1) * 108, PAD)
		end
		local fn, live, nopost = a[2], a[4], a[5]
		b:SetScript("OnClick", function()
			if live then fn() return end   -- works on the raid right now, not a saved fight
			local rec = finishedRec()
			if rec then fn(rec) end
		end)
		tooltip(b, a[1], function()
			if nopost then return { a[3] } end
			return { a[3], W.LF(live and "|cff888888Shift-click posts to: %s  (coloured, like every WhoDidIt post)|r" or "|cff888888Posts to: %s  (coloured, like every WhoDidIt post)|r", W.Shout:ChannelLabel()) }
		end, "ANCHOR_TOP")
		b:Hide()
		tinsert(UI.actionButtons[tab], b)
	end
end

local hintText = f:CreateFontString(nil, "OVERLAY", UI.F("GameFontDisableSmall"))
hintText:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", RX + 4, PAD + 6)
hintText:SetJustifyH("LEFT")
for _, fs in ipairs({ leftHead, leftCount, rTitle, rInfo, rVerdict, hintText }) do UI.SinkText(fs) end

local reportBtn = button(f, "Report", 96, 20)
reportBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, PAD)
reportBtn:SetScript("OnClick", function()
	local rec = finishedRec()
	if rec then W:Report(rec) end
end)
tooltip(reportBtn, "Report", function()
	return { "Post the fight summary, top causes and blame board.", UI.PostsTo() }
end, "ANCHOR_LEFT")

local HINTS = {
	summary  = "Click a cause for details  -  click a name to see it in your chat (Ctrl post, Shift shame, Alt praise)",
	deaths   = "Hover a death for its recap  -  click it for the full timeline",
	mistakes = "Click a mistake to see it in your chat (Ctrl-click: post it)  -  hover for advice",
	threat   = "Click a name to open their timeline at that moment  -  keep the boss targeted for threat %",
	timeline = "Everything that happened, in order  -  click a name for that player's timeline at that moment",
	consumes = "Buffs / Used (top left) switch the grid  -  hover a square for details  -  red X = their role needs it  -  click a group to fold it",
	heroes   = "Click a name or a game-saving moment to see it in your chat (Ctrl-click: post it)  -  hover for details",
}

------------------------------------------------------------------ data helpers

------------------------------------------------------------------ modes: Fights / Rankings / Logs

UI.mode = "fights"
UI.rk = { view = "kills" }   -- rankings state: view, realm, faction, inst, boss

local MODES = {
	{ id = "fights",   text = "Fights"   },
	{ id = "consumes", text = "Consumes" },   -- the selected fight's Consumes view (it isn't a fight tab any more)
	{ id = "rankings", text = "Rankings" },
	{ id = "logs",     text = "Chronicle Logs" },
	{ id = "marks",    text = "Auto Marker"   },
	{ id = "loot",     text = "RollForML" },
	{ id = "fame",     text = "Hall of Fame" },
}
UI.modeButtons = {}
for i = 1, getn(MODES) do
	local m = MODES[i]
	-- sized to the label, one after another
	local b = UI.Bare(UI.Skin(CreateFrame("Button", "WhoDidItMode" .. i, f, "UIPanelButtonTemplate")))
	b:SetHeight(20)
	b:SetText(m.text)
	local label = getglobal("WhoDidItMode" .. i .. "Text")
	local tw = label and label:GetStringWidth() or 0
	if not tw or tw < 10 then tw = string.len(m.text) * 7 end
	b.tw = tw
	b.id = m.id
	b:SetScript("OnClick", function() UI:SetMode(this.id) end)
	UI.modeButtons[i] = b
end
function UI.ModeButton(id)
	for i = 1, getn(UI.modeButtons) do
		if UI.modeButtons[i].id == id then return UI.modeButtons[i] end
	end
end
-- all the same width; Hall of Fame on its own at the far right, by the close button
-- (again once the labels are translated: UI.Relabel)
function UI.LayoutModes()
	local n, w = getn(UI.modeButtons), 60
	for i = 1, n do
		local label = getglobal("WhoDidItMode" .. i .. "Text")
		local tw = label and label:GetStringWidth()
		if tw and tw >= 10 then UI.modeButtons[i].tw = tw end
		w = math.max(w, floor(UI.modeButtons[i].tw + 24))
	end
	local startX = PAD + 4 + title:GetStringWidth() + 4 + version:GetStringWidth() + 16
	local room = WIDTH - 68 - startX - 12 - (n - 1) * 4
	w = math.min(w, floor(room / n))
	for i = 1, n do
		local b = UI.modeButtons[i]
		b:SetWidth(w)
		b:ClearAllPoints()
		if b.id == "fame" then
			b:SetPoint("RIGHT", UI.coffeeBtn, "LEFT", -6, 0)
			-- Auto-loot sits right under Hall of Fame, lined up with it
			amlBtn:ClearAllPoints()
			amlBtn:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -4)
			amlBtn:SetWidth(w)
		elseif i == 1 then
			b:SetPoint("LEFT", version, "RIGHT", 16, 0)
		else
			b:SetPoint("LEFT", UI.modeButtons[i - 1], "RIGHT", 4, 0)
		end
	end
end
UI.LayoutModes()
tooltip(UI.ModeButton("consumes"), "Consumes", { "Each player's flask, elixirs, food and protection potions in the selected fight,\nand every potion, rune and healthstone they used. Check raid now scans the raid before a pull,\nand |cff33ff33Open DopingControl|r opens the full raid check (buffs, debuffs, resistances, hit, enchants)." })
tooltip(UI.ModeButton("fights"), "Fights", { "Every recorded fight: why it went wrong, deaths, mistakes, heroes, meters, consumes." })
tooltip(UI.ModeButton("rankings"), "Rankings", { "Boss kill times and full clears: yours, your guild's and every guild on the server (from Chronicle),\nand 5-man dungeon runs." })
tooltip(UI.ModeButton("logs"), "Chronicle Logs", { "Chronicle combat logging (built in): start, stop, save, archive and delete\nthe log you upload to chronicleclassic.com." })
tooltip(UI.ModeButton("marks"), "Auto Marker", { "Auto marking: every saved pack of mobs and the marks they get, smart marks for tricky fights,\nand quick save - mark mobs in game, click Save marks as pack." })
tooltip(UI.ModeButton("loot"), "RollForML", { "Soft-res master looting with RollFor (built in): import the soft-res sheet, roll and award items,\nsee who won what, and a step-by-step guide." })
tooltip(UI.ModeButton("fame"), "Hall of Fame", { "Every fight adds up: the biggest heroes and the Hall of Shame of all time,\nwith every clutch play and every mistake, their points, and the best plays and worst blunders ever." })

-- a row of buttons in the tab strip, used by Rankings and Logs
local function stripButtons(defs)
	local n = getn(defs)
	local w = floor((RW - (n - 1) * 4) / n)
	local list = {}
	for i = 1, n do
		local d = defs[i]
		local b = button(f, d[1], w, TABH)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", RX + (i - 1) * (w + 4), TABY)
		b:SetScript("OnClick", d[2])
		if d[3] then tooltip(b, d[1], d[3]) end
		b:Hide()
		list[i] = b
	end
	return list
end

local function cycleList(list, cur)
	for i = 1, getn(list) do
		if list[i] == cur then return list[i + 1] or list[1] end
	end
	return list[1]
end

UI.rankButtons = stripButtons({
	{ "Kill times", function()
		if UI.rk.five then UI.rk.fv = nil else UI.rk.view = "kills" end
		UI.rk.boss = nil; UI.rk.log = nil; UI.rk.run = nil; UI.rk.web = nil
		UI:Refresh()
	  end },
	{ "Full clears", function()
		if UI.rk.five then UI.rk.fv = "mine" else UI.rk.view = "clears" end
		UI.rk.boss = nil; UI.rk.log = nil; UI.rk.run = nil; UI.rk.web = nil
		UI:Refresh()
	  end },
	{ "Realm", function()
		local list = UI.rk.five and W.Runs:Realms() or W.Board:Realms()
		tinsert(list, 2, W.Board.ALL)   -- your realm, then all realms together, then the rest
		UI.rk.realm = cycleList(list, UI.rk.realm or W.Board.Realm())
		UI.rk.boss = nil; UI.rk.log = nil; UI.rk.run = nil
		UI:Refresh()
	  end, { "Your realm, then all realms together (compare against every guild), then each other realm." } },
	{ "Faction", function()
		local mine = W.Board.Faction()
		local other = (mine == "Horde") and "Alliance" or "Horde"
		UI.rk.faction = cycleList({ mine, "All", other }, UI.rk.faction or mine)
		UI:Refresh()
	  end, { "Your faction first, then everyone, then the other faction." } },
})

-- the first two say what they do in Raids or in 5-mans
do
	local function tip2(b, a, al, c, cl)
		b:SetScript("OnEnter", function()
			W.TT:SetOwner(this, "ANCHOR_RIGHT")
			W.TT:SetText(W.L(UI.rk.five and c or a), 1, 0.82, 0)
			local l = UI.rk.five and cl or al
			for i = 1, getn(l) do W.TT:AddLine(W.LT(l[i]), 0.9, 0.9, 0.9, 1) end
			W.TT:Show()
		end)
		b:SetScript("OnLeave", function() W.TT:Hide() end)
	end
	tip2(UI.rankButtons[1], "Kill times", { "Best kill time on every boss: you, your guild and the realm." },
		"Leaderboard", { "The fastest groups through this dungeon: first pull to the last boss.", "Click a group to see its run." })
	tip2(UI.rankButtons[2], "Full clears", { "Fastest full clear of the instance: first combat inside to the last boss.", "Optional bosses aren't required." },
		"Your runs", { "Every 5-man run you've finished, newest first (not only the bests)." })
end

UI.logButtons = stripButtons({
	{ "Start logging", function()
		if W.Logs:Enabled() then W.Logs:Stop() else W.Logs:Start() end
		UI:Refresh()
	  end, { "Start Chronicle combat logging, or stop it and save everything to the log file." } },
	{ "Save now", function() W.Logs:Save(); UI:Refresh() end,
	  { "Write everything logged so far to the log file (logging keeps going)." } },
	{ "Archive log", function() W.Logs:Archive(); UI:Refresh() end,
	  { "Save, then move the current log to a backup file and start a fresh one.", "Do this between raid lockouts." } },
	{ "|cffff5555Delete log|r", function() W.Logs:Delete() end,
	  { "Delete the current log file and anything unsaved (Chronicle asks first)." } },
})

UI.mk = {}   -- marks view state: zone, pack, showHidden

UI.markButtons = stripButtons({
	{ "|cff33ff33Save marks as pack|r", function() W.Marks:QuickSave() end,
	  { "Save the mobs that have raid marks right now as a pack - with their marks.",
	    "1. Mark the mobs in game (right-click a portrait > Raid Target Icon).",
	    "2. Click this and type a name (Enter saves).",
	    "Saving with an existing pack's name updates that pack.",
	    "|cff888888Keybind: Esc > Key Bindings > WhoDidIt|r" } },
	{ "Mark target's pack", function() W.Marks:MarkGroup(); UI:Refresh() end,
	  { "Mark every mob in the pack of the mob under your mouse (or your target).",
	    "Or hold Shift + Ctrl (or Alt) and move the mouse over a mob." } },
	{ "Mark next pack", function() W.Marks:MarkNext(); UI:Refresh() end,
	  { "Mark the next pack along the route in this zone (the order in the list)." } },
	{ "|cffff5555Clear marks|r", function() W.Marks:ClearMarks() end, { "Remove every raid mark." } },
	{ "Auto marking", function()
		local o = WhoDidItDB.marks.opts
		o.enabled = not o.enabled
		UI:Refresh()
	  end, { "Switch all auto marking on or off: mouseover marking and smart marks.", "Keys and buttons still work when it's off." } },
})

-- marks toggles take the place of the fight buttons while in Marks
local mouseBtn  = gridButton("Mouseover", 3, 1)
local smartBtn  = gridButton("Smart marks", 3, 2)
local hiddenBtn = gridButton("Hidden", 2, 1)
local findBtn   = gridButton("Find target", 2, 2)
-- learn packs in game (MarkLearn.lua): note mobs while on, then make packs
local learnBtn  = gridButton("Learn: off", 4, 1)
local buildBtn  = gridButton("Make packs", 4, 2)
learnBtn:SetScript("OnClick", function()
	if not (W.Marks and W.Marks.Learn) then W.Print(W.RESTART_MSG) return end
	W.Marks.Learn:Set(not W.Marks.Learn:On())
	UI:Refresh()
end)
buildBtn:SetScript("OnClick", function()
	if not (W.Marks and W.Marks.Learn) then W.Print(W.RESTART_MSG) return end
	W.Marks.Learn:Build(UI.mk.zone or GetRealZoneText())
	UI:Refresh()
end)
tooltip(learnBtn, "Learn packs", function()
	local L = W.Marks and W.Marks.Learn
	local zone = UI.mk.zone or GetRealZoneText()
	return { "On: in a raid, every mob you see is noted with where it stands\n(out of combat, so it's where it spawned). Walk through the raid once -\na normal clear does it - then click Make packs.",
		" ",
		W.LF("Noted in %s: |cffffffff%s|r mobs", zone, L and L:Count(zone) or 0),
		"|cff888888Only WhoDidIt's own data: nothing from other addons.|r" }
end, "ANCHOR_TOP")
tooltip(buildBtn, "Make packs", { "Groups the mobs noted in this zone into packs: mobs within 12 yards of\neach other are one pack. Marks: healers and casters first, then the toughest -\nskull, cross, square, moon... Saved as your own packs (\"Learned 01 - ...\"),\nreplacing earlier learned ones. Change any mark by hand.",
	"|cff888888/wdi marks build 15 uses a 15 yard gap. /wdi marks export writes them for the download.|r" })
local hereBtn   = gridButton("This zone", 1, 1)
local kindBtn   = gridButton("Mark same kind", 1, 2)
mouseBtn:SetScript("OnClick", function()
	local o = WhoDidItDB.marks.opts
	o.mouseover = not o.mouseover
	UI:Refresh()
end)
smartBtn:SetScript("OnClick", function()
	local o = WhoDidItDB.marks.opts
	o.smart = not o.smart
	o.smartAsked = true   -- chosen here: no need to ask in the next raid
	UI:Refresh()
end)
hiddenBtn:SetScript("OnClick", function()
	UI.mk.showHidden = not UI.mk.showHidden
	UI:Refresh()
end)
findBtn:SetScript("OnClick", function()
	local ok, guid = UnitExists("target")
	local zone = GetRealZoneText()
	local name = ok and W.Marks:Find(zone, guid)
	if name then UI:ShowPack(zone, name) else W.Print("Your target isn't in a saved pack.") end
end)
hereBtn:SetScript("OnClick", function()
	UI.mk.zone = GetRealZoneText()
	UI.mk.pack = nil
	UI:Refresh()
end)
kindBtn:SetScript("OnClick", function() W.Marks:MarkType() end)
tooltip(mouseBtn, "Mouseover marking", { "Hold Shift + Ctrl (or Shift + Alt) and move the mouse over a mob to mark its whole pack." })
tooltip(smartBtn, "Smart marks", { "Automatic marks for fights where fixed packs can't work: adds that respawn with new\nGUIDs, Buru's eggs, the biggest Core Hound, KT's soldiers, Solnius' adds and more.",
	"Switch single ones off in the list under each zone." })
tooltip(hiddenBtn, "Hidden packs", { "Show the built-in packs you've hidden, so you can bring them back." })
tooltip(findBtn, "Find target's pack", { "Open the pack your target belongs to." })
tooltip(hereBtn, "This zone", { "Jump back to the zone you're in." })
tooltip(kindBtn, "Mark same kind", { "Mark every mob nearby of the same kind as your target, closest first (/wdi marks type)." })
local markOnly = { mouseBtn, smartBtn, hiddenBtn, findBtn, hereBtn, kindBtn, learnBtn, buildBtn }
for i = 1, getn(markOnly) do markOnly[i]:Hide() end

UI.lt = { section = "guide" }   -- loot view state

UI.lootButtons = stripButtons({
	{ "|cff33ff33Import soft-res|r", function() W.Loot:Key("softres_toggle") end,
	  { "Open RollFor's soft-res import window (/sr).",
	    "Paste the data from raidres.fly.dev > RollFor export > Copy RollFor data to clipboard, then click Import!" } },
	{ "Check soft-res", function() W.Loot:Run("SRC", ""); UI.lt.section = "softres"; UI:Refresh() end,
	  { "List who in the raid hasn't soft-reserved yet (/src).", "The Soft-res page shows everyone's items." } },
	{ "Winners", function() W.Loot:Key("winners_toggle") end,
	  { "RollFor's winners window: every item given out, with filters and sorting (/rfw)." } },
	{ "RollFor options", function() W.Loot:Key("options_toggle") end,
	  { "RollFor's own options window, with every setting (/rfo)." } },
	{ "Post how to roll", function() W.Loot:Run("HTR", "") end,
	  function() return { "Tell the raid how to roll (/htr):", W.Loot:HowToRoll(), "|cff888888Change the numbers on the Settings page.|r" } end },
})

-- Hall of Fame: the running tally of every fight
UI.fame = { view = "hero" }   -- view: hero / blame / plays / blunders; who = a player's page
UI.fameButtons = stripButtons({
	{ "|cff33ff33Heroes|r", function() UI.fame.view = "hero"; UI.fame.who = nil; UI:Refresh() end,
	  { "Everyone's hero points from every fight: clutch heals, shields, taunts,\nbattle res, dispels, interrupts... and how often they were MVP." } },
	{ "|cffff5555Hall of Shame|r", function() UI.fame.view = "blame"; UI.fame.who = nil; UI:Refresh() end,
	  { "Everyone's blame points from every fight: standing in fire, pulling aggro,\nbombing the raid, idling... and how often they were most to blame." } },
	{ "Best plays", function() UI.fame.view = "plays"; UI.fame.who = nil; UI:Refresh() end,
	  { "The biggest single game-saving plays of all time." } },
	{ "Worst blunders", function() UI.fame.view = "blunders"; UI.fame.who = nil; UI:Refresh() end,
	  { "The most costly single mistakes of all time." } },
})

-- loot quick actions take the place of the fight buttons while in Loot
local finishBtn = gridButton("Finish roll", 3, 1)
local cancelBtn = gridButton("|cffff5555Cancel roll|r", 3, 2)
local srsBtn    = gridButton("SR items", 2, 1)
local sroBtn    = gridButton("Fix SR names", 2, 2)
local mlBtn     = gridButton("Auto ML", 1, 1)
local glBtn     = gridButton("Auto group", 1, 2)
-- RollFor on / off (it clashes with EPGP loot addons): takes effect with a UI reload
UI.rfBtn = gridButton("RollFor: on", 4, 1)
UI.rfBtn:SetScript("OnClick", function() W.Loot:SetOff(not W.Loot:WillBeOff()); UI:Refresh() end)
tooltip(UI.rfBtn, "RollFor on / off", function()
	return { "Switch the built-in RollFor off when it clashes with another loot addon\n(an EPGP addon, for example). Off, it doesn't start at all: no loot window\nof its own, no rolls, no /rf, no minimap button. The game's loot window\nand master looting stay as they are, for the other addon.", " ", "Takes effect with a UI reload (it offers one).", "|cff888888Also /wdi rollfor on|off.|r" }
end, "ANCHOR_TOP")
finishBtn:SetScript("OnClick", function() W.Loot:Run("FR", "") end)
cancelBtn:SetScript("OnClick", function() W.Loot:Run("CR", "") end)
srsBtn:SetScript("OnClick", function() W.Loot:Run("SRS", "") end)
sroBtn:SetScript("OnClick", function() W.Loot:Run("SRO", "") end)
mlBtn:SetScript("OnClick", function() W.Loot:Toggle("auto-master-loot"); UI:Refresh() end)
glBtn:SetScript("OnClick", function() W.Loot:Toggle("auto-group-loot"); UI:Refresh() end)
tooltip(finishBtn, "Finish roll", { "End the current roll now instead of waiting for the timer (/fr)." })
tooltip(cancelBtn, "Cancel roll", { "Stop the current roll without a winner (/cr)." })
tooltip(srsBtn, "Soft-reserved items", { "List every soft-reserved item and who reserved it, in chat (/srs)." })
tooltip(sroBtn, "Fix soft-res names", { "Match players whose name on the soft-res sheet doesn't match their character (/sro).",
	"RollFor fixes simple typos by itself." })
tooltip(mlBtn, "Auto master loot", { "When you target a boss, the raid switches to master loot\nwith you as the looter. You must be raid leader." })
tooltip(glBtn, "Auto group loot", { "When everything in the boss's loot has been given out,\nthe raid switches back to group loot for the trash.", "Use it with Auto ML: master loot for bosses, group loot in between." })
local lootOnly = { finishBtn, cancelBtn, srsBtn, sroBtn, mlBtn, glBtn, UI.rfBtn }
for i = 1, getn(lootOnly) do lootOnly[i]:Hide() end

-- Rankings tab: banter and rival watch take the place of the fight buttons
local banterKillBtn  = gridButton("Kill banter", 4, 1)
local banterClearBtn = gridButton("Clear banter", 4, 2)
local rivalBtn       = gridButton("Rival alerts", 3, 1)
local banterTestBtn  = gridButton("Test banter", 3, 2)
local postRivalBtn   = gridButton("Post rivals", 2, 1)
local postBoardBtn   = gridButton("Post standings", 2, 2)
banterKillBtn:SetScript("OnClick", function()
	WhoDidItDB.opts.banterKills = not WhoDidItDB.opts.banterKills
	UI:Refresh()
end)
banterClearBtn:SetScript("OnClick", function()
	WhoDidItDB.opts.banterClears = not WhoDidItDB.opts.banterClears
	UI:Refresh()
end)
rivalBtn:SetScript("OnClick", function()
	WhoDidItDB.opts.rivalAlerts = not WhoDidItDB.opts.rivalAlerts
	UI:Refresh()
end)
banterTestBtn:SetScript("OnClick", function() W.Board:BanterTest() end)
postRivalBtn:SetScript("OnClick", function() W.Board:PostRivals(UI.rk.inst) end)
postBoardBtn:SetScript("OnClick", function()
	local B = W.Board
	local realm, zone = UI.rk.realm or B.Realm(), UI.rk.inst
	local line
	if UI.rk.boss then line = B:TopLine("kills", UI.rk.boss, realm, UI.rk.faction)
	elseif UI.rk.view == "clears" then line = B:TopLine("clears", zone, realm, UI.rk.faction)
	else line = B:StandingsLine(zone, realm) end
	if line then W:ConfirmSend({ line }, nil, B:ChatColours()) else W.Print("Nothing to post for this board yet.") end
end)
local function banterTip(what)
	return function()
		return {
			W.LF("After every %s, post one fun line about our time. It picks from:", W.L(what)),
			"- our own best (new record, or how much slower)",
			W.LF("- the other guilds on %s (passed them, still behind, #1)", W.Board.RealmLabel(W.Board.Realm())),
			"- the other realms' fastest (\"faster than anyone on N'Zoth (PvE)\")",
			"- anyone who recently beat us (revenge, or still chasing them)",
			"It mocks us when we're slow and bigs us up when we're fast.",
			W.LF("|cff888888Posts to: %s. With several WhoDidIt users in the raid only one posts.|r", W.Shout:ChannelLabel()),
		}
	end
end
tooltip(banterKillBtn, "Kill banter", banterTip("boss kill"))
tooltip(banterClearBtn, "Clear banter", banterTip("full clear"))
tooltip(rivalBtn, "Rival alerts", function()
	return {
		W.LF("Watches for new times (from Chronicle, through the master feed) that beat\nour guild's best - on %s or the fastest on another realm.", W.Board.Realm()),
		"On: when the raid enters that instance, post who beat us and taunt us to win it back.",
		"Off: they're still listed under Rival watch, but nothing is posted.",
		UI.PostsTo(),
	}
end)
tooltip(banterTestBtn, "Test banter", { "Show a random banter line for a made-up kill, in your own chat only." })
tooltip(postRivalBtn, "Post rivals", function()
	return { W.LF("Post who has beaten our times in %s recently, with a taunt.", UI.rk.inst or W.L("this instance")),
		UI.PostsTo() }
end)
tooltip(postBoardBtn, "Post standings", function()
	return { "Post what you're looking at:",
		"- a boss's leaderboard: its top 3 (and our place)",
		"- Full clears: the instance's top 3 clears",
		"- Kill times: on how many bosses we're #1, and who has the rest",
		W.LF("|cff888888Uses the Realm button: your realm, or All realms to compare across %s.|r", W.L(W.Board.ServerName())),
		UI.PostsTo() }
end)
-- Rankings: the sync helper's progress bar, and Sync now
local syncBar = CreateFrame("Button", nil, left)
syncBar:SetWidth(BW * 2 + 6)
syncBar:SetHeight(28)
syncBar:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 8 + 5 * 24 + 2)
do
	local bg = syncBar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(syncBar)
	bg:SetTexture(0, 0, 0, 0.5)
	syncBar.fill = syncBar:CreateTexture(nil, "BORDER")
	syncBar.fill:SetTexture(UI.FLAT)
	syncBar.fill:SetPoint("TOPLEFT", syncBar, "TOPLEFT", 1, -1)
	syncBar.fill:SetPoint("BOTTOMLEFT", syncBar, "BOTTOMLEFT", 1, 1)
	syncBar.top = syncBar:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
	syncBar.top:SetPoint("TOPLEFT", syncBar, "TOPLEFT", 5, -3)
	syncBar.top:SetPoint("TOPRIGHT", syncBar, "TOPRIGHT", -5, -3)
	syncBar.top:SetJustifyH("LEFT")
	syncBar.bot = syncBar:CreateFontString(nil, "OVERLAY", UI.F("GameFontDisableSmall"))
	syncBar.bot:SetPoint("BOTTOMLEFT", syncBar, "BOTTOMLEFT", 5, 3)
	syncBar.bot:SetPoint("BOTTOMRIGHT", syncBar, "BOTTOMRIGHT", -5, 3)
	syncBar.bot:SetJustifyH("LEFT")
	local hl = syncBar:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(syncBar)
	hl:SetTexture(1, 1, 1, 0.08)
end
local syncBtn = gridButton("|cff33ff33Sync now|r", 1, 1)
local function syncNow()
	local B = W.Board
	local st = B:SyncStatus()
	if not (st and st.alive) then
		if not (B.CanMaster and B.CanMaster()) then
			W.Print(W.LF("Your raid times come from %s's feed - they arrive and update by themselves while they're online. Nothing to do.", B.chronFrom or (B.master and B.master.name) or W.L("the master")))
		else
			W.Print("The sync helper isn't running on this PC. Double-click |cffffd100tools\\AutoSync-On.cmd|r once: it then runs in the background and starts by itself with Windows.")
		end
		return
	end
	if st.state == "running" then W.Print("A sync is already running - see the bar on the Rankings tab.") return end
	if B:RequestSync() then
		W.Print("Asked the sync helper to sync now. The bar on the Rankings tab shows how it's going.")
	else
		W.Print("Couldn't ask the sync helper (needs Nampower's file access).")
	end
	UI:UpdateSync()
end
syncBtn:SetScript("OnClick", syncNow)
local masterBtn = gridButton("Master: off", 1, 2)
masterBtn:SetScript("OnClick", function()
	local o = WhoDidItDB.opts
	o.master = not o.master
	if o.master and not (W.Board and W.Board.chronRaw) then
		W.Print("Master is on, but there's nothing to send yet: it sends the times the sync helper writes on this PC (tools\\WhoDidIt-Sync.cmd).")
	elseif o.master then
		W.Print("Master on: while you're online, every WhoDidIt user on " .. W.Board.Realm() .. " gets your raid times - they don't need the sync helper.")
	end
	UI:Refresh()
end)
tooltip(masterBtn, "Master feed", function()
	local B, o = W.Board, WhoDidItDB.opts
	local c = B and B.chron
	local have = B and B.chronRaw and not B.chronFeed
	local G, Wh, D, OK, NO = "|cffffd100", "|cffffffff", "|cff888888", "|cff33ff33", "|cffff7777"
	return {
		Wh .. "You feed everyone else the raid times.|r",
		" ",
		G .. "What it does|r",
		"While you're online, your WhoDidIt sends the",
		"Chronicle raid times to " .. Wh .. "every WhoDidIt user|r",
		"on " .. Wh .. (B and B.Realm() or "your realm") .. "|r. They need " .. Wh .. "nothing but the addon|r,",
		"and they keep what they get.",
		" ",
		G .. "How it sends|r",
		"- " .. Wh .. "First time:|r everything (about 15 min)",
		"- " .. Wh .. "After that:|r only what changed (seconds)",
		"- " .. Wh .. "Raid details:|r when someone opens a raid",
		" ",
		G .. "Other realms|r",
		"Log into your master character on that realm.",
		"This setting and the sync file are shared",
		"by all your characters.",
		" ",
		G .. "Right now|r",
		"Master: " .. (o.master and (OK .. "on|r") or (NO .. "off|r")) .. "   Sharing: " .. (o.shareBoard and (OK .. "on|r") or (NO .. "off|r")),
		"Times to send: " .. (have and (OK .. "yes|r" .. ((c and c.synced) and (", synced " .. B.Ago(c.synced)) or ""))
			or (NO .. "none|r - run the sync helper")),
		" ",
		D .. "Only your master characters can feed: everyone|r",
		D .. "else's WhoDidIt ignores anyone else. Reaches|r",
		D .. "your own realm and faction only. Everyone else|r",
		D .. "leaves this off and just receives.|r" }
end, "ANCHOR_TOP")
syncBar:SetScript("OnClick", syncNow)
local function syncTip()
	if not (W.Board and W.Board.CanMaster and W.Board.CanMaster()) then
		return { "Every guild's kill and clear times come from Chronicle (chronicleclassic.com).",
			"WhoDidIt comes with every guild's times as of its last update, and\nthe maintainer's master feed adds newer ones in game while they're\nonline, within minutes. Nothing to install or run." }
	end
	local l = { "Every guild's kill and clear times come from Chronicle (chronicleclassic.com).",
		"Your sync helper fetches them in the background (AutoSync) every 30 minutes,",
		"and once a week puts them into the download by itself (Publish-RaidTimes).",
		"|cffffd100Sync now|r asks it to sync straight away.",
		" ",
		"|cffffd100Master on:|r while you're online, everyone's WhoDidIt gets them from you.",
		"Updates go out at most once an hour and carry only the times that changed;",
		"a full copy (only for players without the built-in times) at most every 30 minutes.",
		" ",
		"So fresh installs start with recent times; |cffffd100Publish-RaidTimes.cmd|r does it now." }
	return l
end
tooltip(syncBtn, "Sync now", syncTip, "ANCHOR_TOP")
tooltip(syncBar, "Chronicle sync", syncTip, "ANCHOR_TOP")

-- fill the bar from the helper's status file
function UI:UpdateSync()
	local B = W.Board
	if not B then return end
	local st = B:SyncStatus()
	local c = B.chron
	local w = BW * 2 + 4
	local function bar(frac, r, g, b) syncBar.fill:SetWidth(math.max(1, w * math.min(1, frac))); syncBar.fill:SetVertexColor(r, g, b, 0.55) end
	local function ago(t) local m = floor((time() - t) / 60); return (m < 1) and "just now" or (m < 120 and (m .. " min ago") or (floor(m / 60) .. " h ago")) end
	masterBtn:SetText("Master: " .. (WhoDidItDB.opts.master and "|cff33ff33on|r" or "off"))
	local fs = B.FeedStatus and B:FeedStatus()
	-- only the maintainer's characters get the master switch, Sync now and the helper's
	-- bar; players see the bar only while raid times are arriving
	if B.CanMaster and B.CanMaster() then
		masterBtn:Show(); syncBtn:Show(); syncBar:Show()
	else
		masterBtn:Hide(); syncBtn:Hide()
		if fs and not fs.master then syncBar:Show() else syncBar:Hide() return end
	end
	if fs and not fs.master then
		bar((fs.total > 0) and (fs.got / fs.total) or 0.05, 0.2, 0.55, 1)
		syncBar.top:SetText(W.LF("|cff66ccffReceiving raid times|r from %s", fs.from or "?"))
		syncBar.bot:SetText(W.LF("%s / %s messages - about %s min", fs.got, fs.total, math.max(1, floor((fs.total - fs.got) * 1.6 / 60 + 0.5))))
		return
	elseif fs and fs.master then
		bar((fs.total > 0) and (fs.got / fs.total) or 0.05, 0.85, 0.65, 0.1)
		syncBar.top:SetText("|cffffd100Master:|r sending raid times")
		syncBar.bot:SetText(fs.got .. " / " .. fs.total .. " messages to everyone on the realm")
		return
	elseif c and B.chronFeed then
		bar(1, 0.15, 0.55, 0.85)
		syncBar.top:SetText("|cff66ccffRaid times from " .. (B.chronFrom or "the master") .. "|r")
		local live = B.master and (GetTime() - B.master.at) < 150
		syncBar.bot:SetText("synced " .. ago(c.synced or 0) .. (live and " - they're online, updates are live" or " - updates when they're online"))
		return
	end
	if not (B.CanMaster and B.CanMaster()) then return end   -- (players: nothing more to show)
	if not ReadCustomFile then
		bar(1, 0.6, 0.15, 0.15)
		syncBar.top:SetText("|cffff7777Needs Nampower|r")
		syncBar.bot:SetText("to read the Chronicle times")
	elseif not st then
		bar(0, 0.6, 0.15, 0.15)
		syncBar.top:SetText(c and ("|cffffd100Synced " .. ago(c.synced or 0) .. "|r") or "|cffff7777Never synced on this PC|r")
		syncBar.bot:SetText("run tools\\AutoSync-On.cmd once")
	elseif not st.alive then
		bar(1, 0.35, 0.35, 0.35)
		syncBar.top:SetText("|cffff9933Sync helper isn't running|r")
		syncBar.bot:SetText((c and c.synced) and ("last sync " .. ago(c.synced) .. " - starts within 15 min (AutoSync)") or "run tools\\AutoSync-On.cmd once")
	elseif st.state == "running" then
		local frac = (st.total > 0) and (st.done / st.total) or 0.05
		bar(frac, 0.2, 0.55, 1)
		syncBar.top:SetText("|cff66ccffSyncing|r " .. st.what .. ((st.total > 0) and (" " .. st.done .. "/" .. st.total) or ""))
		local left = (st.eta > 90) and ("about " .. floor(st.eta / 60 + 0.5) .. " min left") or ((st.eta > 0) and "less than 2 min left" or "working...")
		syncBar.bot:SetText("step " .. st.step .. " of " .. st.steps .. "  -  " .. left)
	elseif st.state == "error" then
		bar(1, 0.7, 0.15, 0.15)
		syncBar.top:SetText("|cffff7777Last sync failed|r - retries by itself")
		syncBar.bot:SetText(st.what)
	else
		bar(1, 0.15, 0.7, 0.2)
		local asked = B.asked and (time() - B.asked) < 30
		syncBar.top:SetText("|cff33ff33Up to date|r" .. ((c and c.synced) and (" - synced " .. ago(c.synced)) or ""))
		local nxt = st.next - time()
		syncBar.bot:SetText(asked and "starting a sync..." or ("next sync in " .. math.max(0, floor(nxt / 60 + 0.5)) .. " min - click to sync now"))
	end
	-- a sync just finished: load the new times now rather than within the minute
	if UI.syncState == "running" and st and st.state ~= "running" then
		B:LoadChronicle()
		if B.CheckRivals then B:CheckRivals() end
		UI.syncState = st.state
		UI:Refresh()
		return
	end
	UI.syncState = st and st.state
end
W:Every(3, function()
	if UI.mode == "rankings" and f:IsVisible() then   -- (the bar may be hidden until times arrive)
		UI:UpdateSync()
		-- no times yet: refresh the "getting the raid times" panel too
		if W.Board and not W.Board.chron then UI:Refresh() end
	end
end)

local rankOnly = { banterKillBtn, banterClearBtn, rivalBtn, banterTestBtn, postRivalBtn, postBoardBtn, syncBar, syncBtn, masterBtn }
for i = 1, getn(rankOnly) do rankOnly[i]:Hide() end

-- Rankings > 5-mans: sharing, naming your group, and (the maintainer) the website
-- export, in place of the raid banter buttons
do
	local share = gridButton("Sharing: on", 4, 1)
	local name = gridButton("Name my group", 4, 2)
	local web = gridButton("|cff66ccffWebsite|r", 3, 1)
	local post = gridButton("Post top 3", 3, 2)
	share:SetScript("OnClick", function()
		W.Runs:Slash(W.Runs.On() and "off" or "on")
	end)
	tooltip(share, "Share 5-man runs", function()
		return { W.LF("On: when your group finishes a dungeon, its run (group name, members\nand classes, time, deaths, boss splits) goes to every WhoDidIt user on\n%s, so the 5-man boards fill up across the realm.", W.Board.Realm()),
			"Off: your runs stay on your PC, and while you're in a group, nobody's\nWhoDidIt shares that group's run.",
			" ",
			W.LF("Now: %s", W.L(W.Runs.On() and "|cff33ff33on|r" or "|cffff9933off|r")) .. "   |cff888888(/wdi 5man on|off)|r" }
	end, "ANCHOR_TOP")
	name:SetScript("OnClick", function()
		local _, gk, n = W.Runs.Group()
		if not gk or n < 2 then W.Print("Be in a group to name it (or rename a group from one of its runs).") return end
		W:Prompt("Name your group (2-24 characters)\n|cff888888Remembered for these players; their runs show under it.|r",
			W.Runs:GroupName(gk) or "", function(text) W.Runs:Rename(gk, text) end)
	end)
	tooltip(name, "Name my group", { "Give the group you're in now a name for the 5-man boards.",
		"It's asked for when your group first finishes a dungeon; this renames it,\nand your group's runs are shared again under the new name." }, "ANCHOR_TOP")
	web:SetScript("OnClick", function()
		UI.rk.web = not UI.rk.web or nil
		UI.rk.run = nil
		UI:Refresh()
	end)
	tooltip(web, "Website export", { "Only on your master characters: what the sync helper exports for",
		"the website (every raid time and 5-man run, as one JSON file),", "and whether the upload to www.errorguild.com is set up." }, "ANCHOR_TOP")
	post:SetScript("OnClick", function()
		local line = W.Runs:TopLine(UI.rk.dg, UI.rk.realm or W.Board.Realm(), UI.rk.faction)
		if not line then W.Print("No runs on this board yet.") return end
		-- group names come from other players: you see the exact text before it goes out
		W:ConfirmSend({ line }, IsControlKeyDown() and "SELF" or nil)
	end)
	tooltip(post, "Post top 3", function()
		return { "Post this dungeon's three fastest groups (you see the text first).",
			W.LF("|cff888888Ctrl-click: only you see it.  Posts to: %s|r", W.Shout:ChannelLabel()) }
	end, "ANCHOR_TOP")
	local list = { share, name, web, post }
	for i = 1, getn(list) do list[i]:Hide() end
	local raidOnly = { banterKillBtn, banterClearBtn, rivalBtn, banterTestBtn, postRivalBtn, postBoardBtn }

	-- (called by ApplyMode) Raids / 5-mans at the top of the list; the buttons that fit the view
	function UI.ApplyFive()
		local rk = (UI.mode == "rankings" and W.Board ~= nil and W.Runs ~= nil)
		local five = rk and UI.rk.five and true or false
		for i = 1, getn(UI.kindBtns) do
			local b = UI.kindBtns[i]
			if rk then b:Show() else b:Hide() end
			UI.SkinSelect(b, (b.five and true or false) == five)
		end
		if rk then leftHead:Hide(); leftCount:Hide() else leftHead:Show(); leftCount:Show() end
		for i = 1, getn(list) do list[i]:Hide() end
		if not five then return end
		for i = 1, getn(raidOnly) do raidOnly[i]:Hide() end
		share:Show(); name:Show(); post:Show()
		share:SetText(W.LF("Sharing: %s", W.L(W.Runs.On() and "|cff33ff33on|r" or "|cffff9933off|r")))
		if W.Board.CanMaster and W.Board.CanMaster() then web:Show(); UI.SkinSelect(web, UI.rk.web and true or false) end
	end
end

-- Hall of Fame: post what's on screen, points per fight, start over
local famePostBtn  = gridButton("Post this board", 4, 1)
local famePerBtn   = gridButton("Per fight: off", 4, 2)
local fameResetBtn = gridButton("|cffff5555Reset tally|r", 1, 2)
local fameTestBtn  = gridButton("Clear test data", 1, 1)
fameTestBtn:SetScript("OnClick", function()
	if W.Career and W.Career.HasTest() then W.Career:ClearTest(); UI:Refresh() end
end)
famePostBtn:SetScript("OnClick", function()
	local C, v = W.Career, UI.fame.view
	local ch = IsControlKeyDown() and "SELF" or nil
	if not C then return end
	if UI.fame.who then C:Post(C:PlayerLines(UI.fame.who), ch)
	elseif v == "plays" then C:Post(C:MomentLines(false, 3), ch)
	elseif v == "blunders" then C:Post(C:MomentLines(true, 3), ch)
	else C:Post(C:BoardLines(v, UI.fame.per, 5, UI.fame.role), ch) end
end)
famePerBtn:SetScript("OnClick", function() UI.fame.per = not UI.fame.per; UI:Refresh() end)
fameResetBtn:SetScript("OnClick", function()
	W:Prompt("Clear the whole Hall of Fame tally?\n|cff888888Every real player's points start again from zero. Type |cffffd100RESET|cff888888 to confirm.|r", "",
		function(text) if string.upper(text or "") == "RESET" then W.Career:Reset(); UI:Refresh() end end)
end)
tooltip(famePostBtn, "Post this board", function()
	return { "Post what you're looking at: the top 5 heroes or the Hall of Shame,\nthe top 3 plays or blunders, or a player's record.",
		W.LF("|cff888888Ctrl-click: only you see it.  Posts to: %s|r", W.Shout:ChannelLabel()) }
end)
tooltip(famePerBtn, "Per fight", { "Off: total points (rewards turning up).", "On: points per fight, so a raider with fewer fights can top it\n(only players with 3 or more fights are listed)." })
tooltip(fameResetBtn, "Reset tally", { "Clear every real player's Hall of Fame points and start again.", "Asks first. Test data is cleared separately." })
tooltip(fameTestBtn, "Clear test data", { "Demo fights add to the Hall of Fame as test data, marked |cff33ccff(test)|r,\nso you can try it out. This removes all of it; real fights stay." })
-- the guild's Hall of Fame (GuildFame.lua) or only your own fights; Share with guild
UI.fameScopeBtn = gridButton("Showing: guild", 3, 1)
UI.fameShareBtn = gridButton("|cff33ff33Share with guild|r", 3, 2)
-- the boards for one role at a time: tanks and healers score in their own ways, DPS in theirs
UI.fameRoleBtn = gridButton("Role: all", 2, 1)
UI.fameRoleBtn:SetScript("OnClick", function()
	local nextRole = { tank = "heal", heal = "dps", dps = nil }
	if UI.fame.role then UI.fame.role = nextRole[UI.fame.role] else UI.fame.role = "tank" end
	UI.fame.who = nil
	UI:Refresh()
end)
tooltip(UI.fameRoleBtn, "Role", { "Show everyone, or only the tanks, the healers or the DPS\n(the role each player plays most) on the Heroes and Shame boards.",
	"Tanks and healers earn hero points for taunts and saving heals, DPS for damage\nand interrupts, so each role is easiest to compare with itself." }, "ANCHOR_TOP")
UI.fameScopeBtn:SetScript("OnClick", function()
	UI.fame.scope = (UI.FameScope() == "guild") and "mine" or "guild"
	UI.fame.who = nil
	UI:Refresh()
end)
UI.fameShareBtn:SetScript("OnClick", function()
	if W.GuildFame then W.GuildFame:Share() else W.Print(W.RESTART_MSG) end
	UI:Refresh()
end)
tooltip(UI.fameScopeBtn, "Guild or mine", function()
	local g = W.GuildFame and W.GuildFame.Guild()
	return { W.LF("|cffffd100Guild|r: every fight a member of %s recorded with WhoDidIt,\nalso raids you weren't in. The same fight recorded by several members counts once.", g or W.L("the guild you're in")),
		"|cffffd100Mine|r: only the fights your own WhoDidIt recorded.",
		" ",
		"|cff888888Change guild and the guild view shows that guild's, as its members share it.|r" }
end, "ANCHOR_TOP")
tooltip(UI.fameShareBtn, "Share with guild", function()
	local GF = W.GuildFame
	local on = GF and GF.On()
	return { "Sends your new fights to the guild members online and gets theirs:\nevery WhoDidIt online compares what it has and sends what the others are missing.",
		"It also happens by itself a little after you log in, and after every fight.",
		" ",
		W.LF("Your fights: %s", W.L(on and "|cff33ff33shared|r" or ((WhoDidItDB.opts.gfame == false) and "|cffff9933not shared|r (click to be asked again)" or "|cffffd100not asked yet|r (click)"))),
		"|cff888888Hidden guild addon channel: nothing shows in chat. No programs, nothing in the background.|r" }
end, "ANCHOR_TOP")
-- guild when you're in one, unless you picked Mine
function UI.FameScope()
	if UI.fame.scope == "mine" or not (W.GuildFame and W.GuildFame.Guild()) then return "mine" end
	return "guild"
end
local fameOnly = { famePostBtn, famePerBtn, fameResetBtn, fameTestBtn, UI.fameScopeBtn, UI.fameShareBtn, UI.fameRoleBtn }
for i = 1, getn(fameOnly) do fameOnly[i]:Hide() end

-- show the controls that belong to the current mode
function UI:ApplyMode()
	local fights = (UI.mode == "fights")
	local function vis(b, on) if on then b:Show() else b:Hide() end end
	for i = 1, getn(UI.modeButtons) do
		local b = UI.modeButtons[i]
		local cur = (UI.mode == "fights" and UI.tab == "consumes") and "consumes" or UI.mode
		UI.SkinSelect(b, b.id == cur)
	end
	for i = 1, getn(UI.tabButtons) do vis(UI.tabButtons[i], fights) end
	for i = 1, getn(UI.rankButtons) do vis(UI.rankButtons[i], UI.mode == "rankings") end
	for i = 1, getn(UI.logButtons) do vis(UI.logButtons[i], UI.mode == "logs") end
	local marks = (UI.mode == "marks" and W.Marks ~= nil)
	for i = 1, getn(UI.markButtons) do vis(UI.markButtons[i], marks) end
	for i = 1, getn(markOnly) do vis(markOnly[i], marks) end
	local loot = (UI.mode == "loot" and W.Loot ~= nil)
	for i = 1, getn(UI.lootButtons) do vis(UI.lootButtons[i], loot) end
	for i = 1, getn(lootOnly) do vis(lootOnly[i], loot) end
	local fame = (UI.mode == "fame" and W.Career ~= nil)
	for i = 1, getn(UI.fameButtons) do vis(UI.fameButtons[i], fame) end
	for i = 1, getn(fameOnly) do vis(fameOnly[i], fame) end
	vis(srCopy, loot)
	vis(srSite, loot)
	local fightOnly = { shameBtn, praiseBtn, reportBtn, delBtn, clearBtn, trashBtn, annBtn, autoBtn, demoBtn }
	for i = 1, getn(fightOnly) do vis(fightOnly[i], fights) end
	for i = 1, getn(rankOnly) do vis(rankOnly[i], UI.mode == "rankings" and W.Board ~= nil) end
	UI.ApplyFive()
	local o = WhoDidItDB.opts
	banterKillBtn:SetText(W.LF("Kill banter: %s", W.L(o.banterKills and "|cff33ff33on|r" or "|cffff5555off|r")))
	banterClearBtn:SetText(W.LF("Clear banter: %s", W.L(o.banterClears and "|cff33ff33on|r" or "|cffff5555off|r")))
	rivalBtn:SetText(W.LF("Rival alerts: %s", W.L(o.rivalAlerts and "|cff33ff33on|r" or "|cffff5555off|r")))
	chanBtn:SetText(W.LF("Post to: |cffffffff%s|r", W.Shout:ChannelLabel()))
	if not fights then
		for i = 1, getn(UI.meterButtons) do UI.meterButtons[i]:Hide() end
		for _, list in pairs(UI.actionButtons) do
			for i = 1, getn(list) do list[i]:Hide() end
		end
	end
end

function UI:SetMode(mode)
	if mode == "consumes" then
		UI.tab = "consumes"; UI.detail = nil; UI.cause = nil
		mode = "fights"
	elseif mode == "fights" and UI.tab == "consumes" then
		UI.tab = "summary"
	end
	UI.mode = mode
	UI.rk.boss = nil; UI.rk.log = nil; UI.rk.run = nil; UI.rk.web = nil
	if mode == "rankings" and W.Board then W.Board:LoadChronicle() end
	UI:Open()
end

function UI:Current()
	if UI.selIdx == 0 then
		if W.Tracker.fight then
			if not UI.liveRec then UI.liveRec = W.Analyzer:Build(W.Tracker.fight, false) end
			return UI.liveRec
		end
		UI.selIdx = 1
	end
	return WhoDidItDB.fights[UI.selIdx]
end

local function row(l, r, extra)
	local d = extra or {}
	d.l = l
	d.r = r
	return d
end

local function head(rows, text)
	tinsert(rows, { l = "|cffffd100" .. text .. "|r", head = true })
end

local function pct(v) return floor((v or 0) * 100 + 0.5) .. "%" end

-- a paragraph that takes several rows (rows clip, they don't wrap): one text with
-- line breaks, so each language breaks its own lines
function UI.Para(rows, text, colour)
	for line in string.gfind(W.L(text), "[^\n]+") do tinsert(rows, { l = (colour or "") .. line .. (colour and "|r" or "") }) end
end
-- "Flask, Food": each one translated
function UI.LJoin(list, sep)
	local out = {}
	for i = 1, getn(list or {}) do out[i] = W.L(list[i]) end
	return table.concat(out, sep or ", ")
end

-- table rows: cells on fixed columns so everything lines up.
-- spec = { { width, "LEFT" | "RIGHT" | "CENTER" }, ... } (main list: ~570px)
local function cells(spec, values, extra)
	local d = extra or {}
	local c, x = {}, 4
	for i = 1, getn(spec) do
		c[i] = { x, spec[i][1], values[i] or "", spec[i][2] }
		x = x + spec[i][1] + 6
	end
	d.cols = c
	return d
end

-- the column titles row
local function colHead(rows, spec, titles)
	local v = {}
	for i = 1, getn(titles) do v[i] = "|cffffd100" .. titles[i] .. "|r" end
	tinsert(rows, cells(spec, v, { head = true }))
end

-- which column of a cells() row x falls in (x from a row click)
local function colAt(spec, x)
	local left = 4
	for i = 1, getn(spec) do
		local right = left + spec[i][1] + 6
		if x and x < right then return i end
		left = right
	end
	return getn(spec)
end

-- column layouts used by more than one tab (widths add up to ~566px)
local BLAME_SPEC = { { 24, "RIGHT" }, { 110, "LEFT" }, { 370, "LEFT" }, { 44, "RIGHT" } }        -- # / player / reason / points
local TIMED_SPEC = { { 40, "RIGHT" }, { 470, "LEFT" }, { 44, "RIGHT" } }                        -- time / text / points
local RECAP_SPEC = { { 44, "RIGHT" }, { 200, "LEFT" }, { 150, "LEFT" }, { 70, "RIGHT" }, { 60, "RIGHT" } }
local DEATH_SPEC = { { 40, "RIGHT" }, { 96, "LEFT" }, { 246, "LEFT" }, { 110, "LEFT" }, { 50, "RIGHT" } }
local MISTAKE_SPEC = { { 40, "RIGHT" }, { 78, "LEFT" }, { 390, "LEFT" }, { 40, "RIGHT" } }
local AGGRO_SPEC = { { 40, "RIGHT" }, { 130, "LEFT" }, { 100, "LEFT" }, { 100, "LEFT" }, { 46, "RIGHT" }, { 116, "RIGHT" } }
local PEAK_SPEC = { { 24, "RIGHT" }, { 150, "LEFT" }, { 80, "RIGHT" }, { 70, "RIGHT" } }
local METER_SPEC = { { 24, "RIGHT" }, { 140, "LEFT" }, { 50, "LEFT" }, { 80, "RIGHT" }, { 70, "RIGHT" }, { 60, "RIGHT" }, { 54, "RIGHT" }, { 74, "RIGHT" }, { 56, "RIGHT" } }
local ACT_SPEC = { { 24, "RIGHT" }, { 140, "LEFT" }, { 50, "LEFT" }, { 80, "RIGHT" }, { 70, "RIGHT" }, { 60, "RIGHT" } }
local UTIL_SPEC = { { 24, "RIGHT" }, { 140, "LEFT" }, { 50, "LEFT" }, { 60, "RIGHT" }, { 60, "RIGHT" }, { 60, "RIGHT" }, { 60, "RIGHT" } }
local ROLE_SHORT = { tank = "Tank", heal = "Healer", dps = "DPS" }
local TL_SPEC = { { 40, "RIGHT" }, { 520, "LEFT" } }

-- common column colours
local C_TIME  = "|cffffffff"   -- times / numbers
local C_DIM   = "|cff888888"   -- dates, secondary text
local C_YOU   = "|cff66ccff"
local C_GUILD = "|cff33ff33"

local function stripColors(s)
	s = string.gsub(s or "", "|c%x%x%x%x%x%x%x%x", "")
	s = string.gsub(s, "|r", "")
	return s
end

-- post one mistake / game-saving moment: click = a preview in your own chat,
-- Ctrl-click = the Post to channel
local function postMoment(rec, kind, t, text, pts)
	local lines = {
		W.Analyzer.ChatHeader(kind, rec),
		(t and (FmtTime(t) .. " - ") or "") .. stripColors(text) .. (pts and pts ~= 0 and ("  (" .. pts .. ")") or ""),
	}
	W:Send(lines, (not IsControlKeyDown()) and "SELF" or nil, W.Shout.ClassMap(rec))
end

local function momentTip(tip, what)
	local out = {}
	for i = 1, getn(tip or {}) do out[i] = tip[i] end
	tinsert(out, " ")
	tinsert(out, "|cff888888Click: see it in your own chat first|r")
	tinsert(out, W.LF("|cff33ff33Ctrl-click: post this %s to %s|r", W.L(what), W.Shout:ChannelLabel()))
	return out
end

------------------------------------------------------------------ tab builders

function UI:FightRows()
	local rows = {}
	local live = W.Tracker.fight
	if live then
		tinsert(rows, row(
			W.L("|cff33ccffLIVE|r") .. "  " .. live.enc .. "\n|cff888888" .. W.LF("%s so far", FmtTime(GetTime() - live.t0)) .. "|r",
			"",
			{ sel = (UI.selIdx == 0), click = function() UI.selIdx = 0; UI.detail = nil; UI.cause = nil; UI.liveRec = nil; UI:Refresh() end }))
	end
	local fights = WhoDidItDB.fights
	local runs = UI.FightRuns(fights)
	UI.runOpen = UI.runOpen or {}
	for r = 1, getn(runs) do
		local run = runs[r]
		local open = UI.runOpen[run.key]
		if open == nil then
			-- the newest run, and the one holding the selected fight, start unfolded
			open = (r == 1)
			for j = 1, getn(run.idx) do if run.idx[j] == UI.selIdx then open = true end end
		end
		tinsert(rows, UI.RunHeader(run, open))
		if open then
			for j = 1, getn(run.idx) do
				local i = run.idx[j]
				local rec, idx = fights[i], i
				local nd = getn(rec.deaths or {})
				tinsert(rows, row(
					rec.enc .. "\n|cff888888" .. string.sub(rec.date or "", 12) .. "  " .. FmtTime(rec.dur) .. "  " .. W.LF("%s dead", nd) .. "|r",
					RESULT[rec.result] or rec.result,
					{ indent = 10, sel = (UI.selIdx == i), click = function() UI.selIdx = idx; UI.detail = nil; UI.cause = nil; UI:Refresh() end,
					  tip = { rec.zone or "", rec.verdict or "" }, tipTitle = rec.enc }))
			end
		end
	end
	if getn(rows) == 0 then
		tinsert(rows, row("|cff888888No fights recorded yet.\nPull a boss!|r"))
	end
	return rows
end

------------------------------------------------------------------ raid runs

-- a fight's start in minutes, from its real time (rec.at) or its date text
function UI.FightMinute(rec)
	if rec.at then return floor(rec.at / 60) end
	local _, _, y, mo, d, h, mi = string.find(rec.date or "", "(%d+)-(%d+)-(%d+) (%d+):(%d+)")
	if not y then return 0 end
	y, mo = tonumber(y), tonumber(mo)
	-- days since 1970 (civil calendar)
	if mo <= 2 then y = y - 1 end
	local era = floor(y / 400)
	local yoe = y - era * 400
	local mp = math.mod(mo + 9, 12)
	local doy = floor((153 * mp + 2) / 5) + tonumber(d) - 1
	local doe = yoe * 365 + floor(yoe / 4) - floor(yoe / 100) + doy
	local days = era * 146097 + doe - 719468
	return days * 1440 + tonumber(h) * 60 + tonumber(mi)
end

-- fights (newest first) grouped into raid runs: the same raid, no more than
-- 3 hours between one fight and the next. Demo fights are one run of their own.
-- Both Karazhan towers say "Tower of Karazhan" (Data.lua D.sharedZones): a boss
-- says which tower a fight was in; a fight no boss list knows goes with the fights
-- around it.
function UI.FightRuns(fights)
	local runs, cur = {}, nil
	for i = 1, getn(fights) do
		local rec = fights[i]
		local real = rec.demo and "Demo" or (rec.zone or "?")
		local zone = real
		if W.Data.sharedZones[real] then
			local def = W.Data.encounters[rec.enc or ""]
			if def then
				zone = def.zone
			elseif cur and cur.real == real then
				zone = cur.zone
			else
				for j = i + 1, getn(fights) do
					if fights[j].zone ~= real then break end
					local d2 = W.Data.encounters[fights[j].enc or ""]
					if d2 then zone = d2.zone break end
				end
			end
		end
		local m = UI.FightMinute(rec)
		if not cur or cur.zone ~= zone or (cur.firstMin - (m + floor((rec.dur or 0) / 60))) > 180 then
			cur = { zone = zone, real = real, idx = {}, firstMin = m, lastMin = m + floor((rec.dur or 0) / 60), demo = rec.demo }
			tinsert(runs, cur)
		end
		tinsert(cur.idx, i)
		cur.firstMin = m   -- going back in time: the run started at its oldest fight
		cur.first = rec
		cur.last = cur.last or rec
	end
	for r = 1, getn(runs) do
		local run = runs[r]
		run.key = run.zone .. "|" .. (run.first.date or "")
	end
	return runs
end

-- 1:02:03 / 41:23
function UI.Clock(secs)
	secs = floor(secs or 0)
	if secs >= 3600 then return string.format("%d:%02d:%02d", floor(secs / 3600), floor(math.mod(secs, 3600) / 60), math.mod(secs, 60)) end
	return string.format("%d:%02d", floor(secs / 60), math.mod(secs, 60))
end

-- "   #3 of 40 since 6 Oct, #9 all time": where a kill (or, clear = true, the run's full
-- clear) would rank on your realm's board if it were uploaded to Chronicle
function UI.WouldRankText(rec, clear)
	local B = W.Board
	if not B or not B.WouldRank or rec.demo or (not clear and rec.result ~= "KILL") then return "" end
	local p2, of2, p1, of1
	if clear then
		if not rec.clear then return "" end
		p2, of2, p1, of1 = B:WouldRank("clears", rec.clearZone or rec.zone, rec.clear)
	else
		p2, of2, p1, of1 = B:WouldRank("kills", rec.enc, floor((rec.dur or 0) * 10 + 0.5) / 10)
	end
	if not p2 then return "" end
	local s = (of2 > 0) and W.LF("#%s of %s since %s", p2, of2, W.L(W.Data.SCALING.short)) or ""
	if of1 > 0 then s = s .. ((s ~= "") and ", " or "") .. W.LF("#%s all time", p1) end
	return "   |cffffd100" .. s .. "|r|cffaaaaaa" .. W.LF(" on %s if uploaded", B.Realm()) .. "|r"
end

-- the last boss of a full clear: the official time and its rank, under the verdict
function UI.ClearText(rec, newLine)
	if not rec.clear then return "" end
	return (newLine and "\n" or "   ") .. W.LF("|cff66ccffFull clear %s|r", UI.Clock(rec.clear)) .. UI.WouldRankText(rec, true)
end

-- the header of one run: the raid, when, bosses down, wipes, how long; click folds it
function UI.RunHeader(run, open)
	local fights = WhoDidItDB.fights
	local kills, wipes, killed = 0, 0, {}
	local list = {}
	for j = getn(run.idx), 1, -1 do   -- oldest first, for the tooltip
		local rec = fights[run.idx[j]]
		if rec.result == "KILL" then kills = kills + 1; killed[rec.enc] = true else wipes = wipes + 1 end
		tinsert(list, (string.sub(rec.date or "", 12)) .. "  " .. rec.enc .. "  " .. FmtTime(rec.dur) .. "  " .. W.L(RESULT[rec.result] or rec.result or ""))
	end
	-- line 1: the raid and how many of its full-clear bosses are down ("Molten Core  9/10")
	local need = W.Data.clears[run.zone]
	local progress, nDown = "", 0
	if need then
		for i = 1, getn(need) do if killed[need[i]] then nDown = nDown + 1 end end
		progress = "  " .. ((nDown == getn(need)) and "|cff33ff33" or "|cffffffff") .. nDown .. "/" .. getn(need) .. "|r"
	end
	local span = (run.lastMin or 0) - (run.firstMin or 0)
	local clearRec
	for j = 1, getn(run.idx) do
		local r = fights[run.idx[j]]
		if r.clear and (not clearRec or r.clear < clearRec.clear) then clearRec = r end
	end
	local title = run.demo and W.L("Demo fights") or (W.Data.instanceTitle[run.zone] or run.zone)
	local when = string.sub(run.first.date or "", 6, 10) .. " " .. string.sub(run.first.date or "", 12)
	-- line 2, in words: when, kills, wipes, and how long (the official clear time when it was one)
	local long = (span > 0) and ("|cffaaaaaa" .. ((span >= 60) and W.LF("%sh %s", floor(span / 60), string.format("%02d", math.mod(span, 60))) or W.LF("%s min", span)) .. "|r") or ""
	-- (today's runs show the time, older ones the date: the line stays short; both are in the tooltip)
	local today = string.sub(run.first.date or "", 1, 10) == date("%Y-%m-%d")
	local shortWhen = today and string.sub(run.first.date or "", 12) or string.sub(run.first.date or "", 6, 10)
	-- (about 30 characters fit: a full clear shows its time instead of the wipes and the span)
	local killsTxt = W.LF((kills == 1) and "|cff33ff33%s|r|cffaaaaaa kill|r" or "|cff33ff33%s|r|cffaaaaaa kills|r", kills)
	local line2
	if clearRec then
		line2 = "|cffaaaaaa" .. shortWhen .. "|r  |cff66ccff" .. W.LF("clear %s", UI.Clock(clearRec.clear)) .. "|r  " .. killsTxt
	else
		line2 = "|cffaaaaaa" .. shortWhen .. "|r  " .. killsTxt
			.. ((wipes > 0) and (" " .. W.LF((wipes == 1) and "|cffff5555%s|r|cffaaaaaa wipe|r" or "|cffff5555%s|r|cffaaaaaa wipes|r", wipes)) or "")
			.. "  " .. long
	end
	-- the tooltip says what each number is
	local key = {}
	if need then tinsert(key, W.LF("|cffffffff%s/%s|r bosses of the full clear killed", nDown, getn(need))) end
	tinsert(key, W.LF((kills == 1) and "|cff33ff33%s|r boss kill" or "|cff33ff33%s|r boss kills", kills) .. ((wipes > 0) and (", " .. W.LF((wipes == 1) and "|cffff5555%s|r wipe or reset" or "|cffff5555%s|r wipes or resets", wipes)) or ""))
	if clearRec then
		tinsert(key, W.LF("|cff66ccffFull clear in %s|r (first pull to the last boss)", UI.Clock(clearRec.clear)) .. UI.WouldRankText(clearRec, true))
	elseif span > 0 then
		tinsert(key, W.LF("|cffaaaaaa%s min|r from the first boss fight to the last", span))
	end
	tinsert(key, " ")
	for i = getn(key), 1, -1 do tinsert(list, 1, key[i]) end
	tinsert(list, " ")
	tinsert(list, W.L(open and "|cff888888Click to fold this run.|r" or "|cff888888Click to unfold this run.|r"))
	return row("|cffffd100" .. title .. "|r" .. progress .. "\n" .. line2, open and "|cffffd100-|r" or "|cffffd100+|r",
		{ head = true, art = UI.ZoneArt(run.zone), tipTitle = title .. "  " .. when, tip = list,
		  click = function() UI.runOpen[run.key] = not open; UI:Refresh() end })
end

-- a raid's picture for its run header: the first of these the game has (see
-- /wdi art); nil = none, the header is plain
-- names from the client's own file lists (8 Oct 2026; ZG, MC, BWL, Naxx, ES and Karazhan also
-- checked in game with /wdi art). The first that loads is used; none = a plain header.
do   -- (a block: UI.lua is near Lua 5.0's 200 file-level locals)
local LS = "Interface\\Glues\\LoadingScreens\\"
UI.ART = {
	["Zul'Gurub"]               = { LS .. "LoadScreenZulGurub" },
	["Molten Core"]             = { LS .. "LoadScreenMoltenCore" },
	["Blackwing Lair"]          = { LS .. "LoadScreenBlackwingLair" },
	["Naxxramas"]               = { LS .. "LoadScreenNaxxramas" },
	["Emerald Sanctum"]         = { LS .. "LoadScreenEmeraldSanctum" },
	["Tower of Karazhan"]       = { LS .. "LoadScreenKarazhan" },
	["Lower Tower of Karazhan"] = { LS .. "LoadScreenKarazhan" },
	["Upper Tower of Karazhan"] = { LS .. "LoadScreenKarazhan" },
	["Onyxia's Lair"]           = { LS .. "LoadScreenRaid" },   -- vanilla gave her lair no picture of its own: the general raid one
	["Ruins of Ahn'Qiraj"]      = { LS .. "LoadScreenAhnQiraj20man" },
	["Ahn'Qiraj"]               = { LS .. "LoadScreenAhnQiraj40man" },
}
-- 5-man dungeons by "5:" .. key (Data.lua D.DUNGEONS names each one's loading screen;
-- the general dungeon one if the game hasn't got it)
for i = 1, getn(W.Data.DUNGEONS or {}) do
	local d = W.Data.DUNGEONS[i]
	UI.ART["5:" .. d.key] = { LS .. d.art, LS .. "LoadScreenDungeon" }
end
end
UI.artOK = {}
-- the first path the game can load; SetTexture says whether it could
function UI.FirstArt(paths)
	if not UI.artTest then UI.artTest = UIParent:CreateTexture(nil, "BACKGROUND") end
	for i = 1, getn(paths) do
		local p = paths[i]
		if UI.artOK[p] == nil then UI.artOK[p] = UI.artTest:SetTexture(p) and true or false end
		if UI.artOK[p] then return p end
	end
end
function UI.ZoneArt(zone)
	local paths = UI.ART[zone or ""]
	local p = paths and UI.FirstArt(paths)
	-- the middle band of the picture, faded: text stays readable over it
	if p then return { p, 0.4, 0, 1, 0.38, 0.62 } end
end

-- /wdi art: every candidate picture side by side, to see which the game has
function UI.ArtProbe()
	local fr = UI.artFrame
	if not fr then
		fr = CreateFrame("Frame", "WhoDidItArtProbe", UIParent)
		fr:SetWidth(860); fr:SetHeight(520)
		fr:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		fr:SetFrameStrata("DIALOG")
		fr:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
		fr:EnableMouse(true)
		local close = CreateFrame("Button", nil, fr, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -6, -6)
		local title = fr:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormal"))
		title:SetPoint("TOP", fr, "TOP", 0, -16)
		title:SetText("WhoDidIt artwork check - screenshot this for the maintainer")
		UI.artFrame = fr
		local all, seen = {}, {}
		for _, paths in pairs(UI.ART) do
			for i = 1, getn(paths) do if not seen[paths[i]] then seen[paths[i]] = true; tinsert(all, paths[i]) end end
		end
		table.sort(all)
		local lines = {}
		for i = 1, getn(all) do
			local col, rowN = math.mod(i - 1, 5), floor((i - 1) / 5)
			local tex = fr:CreateTexture(nil, "ARTWORK")
			tex:SetWidth(160); tex:SetHeight(80)
			tex:SetPoint("TOPLEFT", fr, "TOPLEFT", 18 + col * 166, -40 - rowN * 98)
			local ok = tex:SetTexture(all[i])
			local fs = fr:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
			fs:SetWidth(160)
			fs:SetPoint("TOP", tex, "BOTTOM", 0, -1)
			local short = string.gsub(all[i], "^.*\\", "")
			fs:SetText((ok and "|cff33ff33" or "|cffff5555") .. short .. "|r")
			tinsert(lines, (ok and "ok   " or "no   ") .. all[i])
		end
		if WriteCustomFile then pcall(WriteCustomFile, "WhoDidIt_ArtProbe.txt", table.concat(lines, "\n") .. "\n", "w") end
	end
	fr:Show()
end

------------------------------------------------------------------ clicking a player's name

local POST_LABEL = {
	blame = "their blame breakdown", hero = "their game-saving plays",
	stats = "their stats", consumes = "their consumables",
}

local function toggleTank(name)
	if WhoDidItDB.tanks[name] then
		WhoDidItDB.tanks[name] = nil
		W.Print(W.LF("%s is no longer marked as a tank.", name))
	else
		WhoDidItDB.tanks[name] = true
		W.Print(W.LF("%s marked as a tank (applies to new fights).", name))
	end
	UI:Refresh()
end

-- the same on every player row: click posts, ctrl previews, shift shames,
-- alt praises, right-click toggles tank
local function playerClick(kind)
	return function(d, button)
		if not d.name then return end
		if button == "RightButton" then
			toggleTank(d.name)
			return
		end
		local rec = UI:Current()
		if not rec or rec.result == "LIVE" then
			W.Print("Wait for the fight to finish before posting.")
			return
		end
		if IsShiftKeyDown() then
			W.Shout:Shame(rec, d.name)
		elseif IsAltKeyDown() then
			W.Shout:Praise(rec, d.name)
		elseif IsControlKeyDown() then
			W.Shout:PlayerPost(rec, d.name, kind)             -- post on purpose
		else
			W.Shout:PlayerPost(rec, d.name, kind, "SELF")     -- plain click: your own chat
		end
	end
end

-- copies a tooltip and appends the click legend
local function withLegend(lines, kind)
	local tip = {}
	for i = 1, getn(lines or {}) do tip[i] = lines[i] end
	tinsert(tip, " ")
	tinsert(tip, W.LF("|cffffd100Click|r  see %s in your own chat", W.L(POST_LABEL[kind])))
	tinsert(tip, W.LF("|cffffd100Ctrl-click|r  post it to %s", W.Shout:ChannelLabel()))
	tinsert(tip, "|cffffd100Shift-click|r  Name & Shame them")
	tinsert(tip, "|cffffd100Alt-click|r  Big them up")
	tinsert(tip, "|cffffd100Right-click|r  mark / unmark as a tank")
	return tip
end

function UI:SummaryRows(rec)
	local rows = {}
	head(rows, rec.result == "KILL" and "How did it go?" or (rec.result == "LIVE" and "So far" or "Why did it go wrong?"))
	if getn(rec.causes) == 0 then
		tinsert(rows, row("|cff888888No raid-wide problems detected.|r"))
	end
	for i = 1, math.min(7, getn(rec.causes)) do
		local c = rec.causes[i]
		local tip = {}
		for j = 1, getn(c.tip or {}) do tip[j] = c.tip[j] end
		tinsert(tip, "|cff888888Click for the full breakdown|r")
		local idx = i
		tinsert(rows, row((i == 1 and "|cffff5555" or "|cffff9933") .. W.LT(c.text) .. "|r",
			c.detail and "|cff888888details >|r" or nil,
			{ tip = tip, tipTitle = "Cause",
			  click = function() UI.cause = idx; UI:Refresh() end }))
	end

	head(rows, "Who did it? (blame points)")
	local maxPts = rec.blame[1] and rec.blame[1].pts or 1
	if maxPts <= 0 then maxPts = 1 end
	local shown = 0
	if getn(rec.blame) > 0 then colHead(rows, BLAME_SPEC, { "#", "Player", "Main reason", "Points" }) end
	for i = 1, getn(rec.blame) do
		local b = rec.blame[i]
		if shown >= 15 then break end
		shown = shown + 1
		local why = string.gsub(W.LT(b.reasons[1] or ""), "^" .. b.name .. " ", "")
		if getn(b.reasons) > 1 then why = why .. C_DIM .. W.LF("  (+%s more)", getn(b.reasons) - 1) .. "|r" end
		tinsert(rows, cells(BLAME_SPEC,
			{ C_DIM .. i .. ".|r", W.CName(b.name, b.class), "|cffcccccc" .. why .. "|r", "|cffff7777" .. string.format("%.1f", b.pts) .. "|r" },
			{ bar = b.pts / maxPts, cr = 0.9, cg = 0.15, cb = 0.15, ba = 0.3,
			  tip = withLegend(b.reasons, "blame"), tipTitle = W.LF("%s - %s blame points", b.name, b.pts),
			  name = b.name, click = playerClick("blame") }))
	end
	if shown == 0 then tinsert(rows, row("|cff33ff33Nobody - well played.|r")) end

	if rec.heroes and getn(rec.heroes) > 0 then
		head(rows, "Heroes (see the Heroes tab)")
		for i = 1, math.min(3, getn(rec.heroes)) do
			local h = rec.heroes[i]
			local why = string.gsub(W.LT(h.list[1] or ""), "^" .. h.name .. " ", "")
			tinsert(rows, cells(BLAME_SPEC,
				{ C_DIM .. i .. ".|r", W.CName(h.name, h.class), "|cffcccccc" .. why .. "|r", C_GUILD .. string.format("%.1f", h.pts) .. "|r" },
				{ tip = withLegend(h.list, "hero"), tipTitle = W.LF("%s - hero points", h.name),
				  name = h.name, click = playerClick("hero") }))
		end
	end

	if getn(rec.notes) > 0 then
		head(rows, "Raid notes")
		for i = 1, getn(rec.notes) do
			local n = rec.notes[i]
			tinsert(rows, row("|cffcccccc" .. W.LT(n.text) .. "|r", nil, { tip = n.tip, tipTitle = n.text }))
		end
	end

	head(rows, "Data sources")
	local e = rec.env or {}
	local function yn(v) return W.L(v and "|cff33ff33on|r" or "|cffff3333off|r") end
	tinsert(rows, row("Nampower " .. yn(e.nampower) .. "    SuperWoW " .. yn(e.superwow) .. "    " .. W.L("Threat data") .. " " .. yn(e.threat)))
	local tanks = {}
	for n in pairs(WhoDidItDB.tanks) do tinsert(tanks, n) end
	tinsert(rows, row(W.LF("|cff888888Tanks set: %s   (/wdi tank <name>, or right-click a name in Meters)|r", getn(tanks) > 0 and table.concat(tanks, ", ") or W.L("auto-detect"))))
	return rows
end

-- click-through view for one "why did it go wrong" cause
function UI:CauseRows(rec, idx)
	local rows = {}
	local c = rec.causes[idx]
	tinsert(rows, row("|cffffd100<< Back to summary|r", nil, { head = true, click = function() UI.cause = nil; UI:Refresh() end }))
	if not c then return rows end
	tinsert(rows, row("|cffff7777" .. W.LT(c.text) .. "|r"))
	if not c.detail then
		tinsert(rows, row("|cff888888No breakdown stored for this fight (it was recorded by an older version).|r"))
		for j = 1, getn(c.tip or {}) do tinsert(rows, row(W.LT(c.tip[j]))) end
		return rows
	end
	for j = 1, getn(c.detail) do
		local src = c.detail[j]
		-- copy: saved rows must never get functions attached
		local d = { l = W.LT(src.l), r = W.LT(src.r), head = src.head }
		if src.death and rec.deaths[src.death] then
			local dd = rec.deaths[src.death]
			d.tip = { W.LF("Open %s's death recap", dd.name) }
			d.click = function()
				UI.tab = "deaths"
				UI.cause = nil
				UI.detail = dd
				UI:Refresh()
			end
		end
		tinsert(rows, d)
	end
	return rows
end

-- frozen at the moment of death: what was off cooldown (could have saved
-- them) and what wasn't. {} for fights from before this was recorded.
function UI.ReadyLines(d)
	local out = {}
	if not d or not d.ready then return out end
	if getn(d.ready) > 0 then
		tinsert(out, "|cffffd100Off cooldown when they died - could have saved them:|r")
		for i = 1, getn(d.ready) do
			local r = d.ready[i]
			tinsert(out, "   |cffffff66" .. r[1] .. "|r" .. (r[3] and (" |cff888888(" .. r[3] .. ")|r") or ""))
		end
	end
	for i = 1, getn(d.cooling or {}) do
		local c = d.cooling[i]
		tinsert(out, "|cff888888" .. W.LF("On cooldown: %s", c[1]) .. (c[3] and (" " .. W.LF("(used %s)", c[3])) or "") .. ", " .. W.LF("%ss left", c[2]) .. "|r")
	end
	if getn(out) > 0 then
		tinsert(out, "|cff888888Not seen used within its cooldown. They may not have had it with them.|r")
	end
	return out
end

local function recapTip(d)
	local tip = {}
	for i = 1, getn(d.lines) do
		local l = d.lines[i]
		local dt = W.LF("%.1fs", l.t - d.t)
		local hp = (l.hp and l.hm and l.hm > 0) and (" |cff888888" .. floor(l.hp / l.hm * 100) .. "%|r") or ""
		local txt
		if l.k == "heal" then
			txt = "|cff33ff33+" .. FmtNum(l.a) .. "|r " .. (l.sp or "") .. " (" .. (l.s or "?") .. ")"
		elseif l.k == "debuff" then
			txt = "|cffcc99ff" .. W.LF("gains %s", l.sp or "") .. ((l.a and l.a > 1) and (" (" .. l.a .. ")") or "") .. "|r"
		elseif l.k == "item" then
			txt = "|cff66ccff" .. W.LF("used %s", l.sp or "") .. "|r"
		elseif l.k == "buff" then
			txt = "|cffffcc66" .. W.LF("gains %s", l.sp or "") .. "|r"
		else
			txt = "|cffff5555-" .. FmtNum(l.a) .. (l.c and "*" or "") .. "|r " .. (l.sp or "") .. " (" .. (l.s or "?") .. ")" .. (l.x == "crushing" and (" |cffff9933" .. W.L("crushing") .. "|r") or "")
		end
		tinsert(tip, { dt .. "  " .. txt, hp })
	end
	tinsert(tip, " ")
	tinsert(tip, W.LF("5s before death: %s taken, %s healed (%s heals)", FmtNum(d.dmg5), FmtNum(d.heal5), d.nheal or 0))
	if d.debuffs and getn(d.debuffs) > 0 then tinsert(tip, W.LF("Debuffs: %s", table.concat(d.debuffs, ", "))) end
	tinsert(tip, W.LF("Consumables/items used this fight: %s", d.cons or 0))
	if d.hadAggro then tinsert(tip, W.LF("Had aggro on %s", d.hadAggro)) end
	local rl = UI.ReadyLines(d)
	if getn(rl) > 0 then tinsert(tip, " ") end
	for i = 1, getn(rl) do tinsert(tip, rl[i]) end
	tinsert(tip, "|cff888888Click for the full recap|r")
	return tip
end

function UI:DeathRows(rec)
	local rows = {}
	if UI.detail then
		local d = UI.detail
		tinsert(rows, row("|cffffd100<< Back to deaths|r", nil, { head = true, click = function() UI.detail = nil; UI:Refresh() end }))
		tinsert(rows, row(W.LF("%s died at %s - %s", W.CName(d.name, d.class), FmtTime(d.t), W.LT(d.text)), nil, { head = true }))
		local rl = UI.ReadyLines(d)
		for i = 1, getn(rl) do tinsert(rows, row(rl[i])) end
		colHead(rows, RECAP_SPEC, { "Time", "What happened", "From", "Amount", "Health" })
		for i = 1, getn(d.lines) do
			local l = d.lines[i]
			local hpf = (l.hp and l.hm and l.hm > 0) and (l.hp / l.hm) or nil
			local what, from, amt = "", "", ""
			if l.k == "heal" then
				what = C_GUILD .. (l.sp or "") .. "|r"
				from = l.s or "?"
				amt = C_GUILD .. "+" .. FmtNum(l.a) .. (l.c and "*" or "") .. "|r"
			elseif l.k == "debuff" then
				what = "|cffcc99ff" .. W.LF("gains %s", l.sp or "") .. ((l.a and l.a > 1) and (" (" .. l.a .. ")") or "") .. "|r"
			elseif l.k == "item" then
				what = C_YOU .. W.LF("used %s", l.sp or "") .. "|r"
			elseif l.k == "buff" then
				what = "|cffffcc66" .. W.LF("gains %s", l.sp or "") .. "|r"
			else
				what = "|cffff7777" .. (l.sp or "") .. "|r" .. (l.x == "crushing" and (" |cffff9933" .. W.L("crushing") .. "|r") or "")
				from = l.s or "?"
				amt = "|cffff5555-" .. FmtNum(l.a) .. (l.c and "*" or "") .. "|r"
			end
			tinsert(rows, cells(RECAP_SPEC,
				{ C_DIM .. W.LF("%.1fs", l.t - d.t) .. "|r", what, "|cffcccccc" .. from .. "|r", amt, hpf and (C_TIME .. pct(hpf) .. "|r") or "" },
				{ bar = hpf, cr = 0.1, cg = 0.75, cb = 0.1, ba = 0.3 }))
		end
		if getn(d.lines) == 0 then tinsert(rows, row("|cff888888No combat events recorded before this death.|r")) end
		return rows
	end

	if getn(rec.deaths) == 0 then
		tinsert(rows, row("|cff33ff33Nobody died.|r"))
		return rows
	end
	colHead(rows, DEATH_SPEC, { "Time", "Player", "Cause", "Killing blow", "Amount" })
	for i = 1, getn(rec.deaths) do
		local d = rec.deaths[i]
		local col = d.late and "|cff777777" or ((d.kind == "avoid" or d.kind == "aggro" or d.kind == "splash") and "|cffff7777" or "|cffdddddd")
		local dd = d
		tinsert(rows, cells(DEATH_SPEC,
			{ C_DIM .. FmtTime(d.t) .. "|r",
			  W.CName(d.name, d.class),
			  col .. W.LT(d.text) .. (d.late and (" " .. W.L("(after wipe)")) or "") .. "|r",
			  "|cffaaaaaa" .. (d.killer or "") .. "|r",
			  d.killAmt and ("|cffff5555" .. FmtNum(d.killAmt) .. "|r") or "" },
			{ tip = recapTip(d), tipTitle = W.LF("%s died at %s", d.name, FmtTime(d.t)),
			  click = function() UI.detail = dd; UI:Refresh() end }))
	end
	return rows
end

-- the same layout as the Heroes tab: a board with bars, then every moment, then what counts
function UI:MistakeRows(rec)
	local rows = {}

	head(rows, "Blame board")
	local bl = rec.blame or {}
	local max = bl[1] and bl[1].pts or 1
	if max <= 0 then max = 1 end
	if getn(bl) == 0 then
		tinsert(rows, row("|cff33ff33Nobody to blame - well played.|r"))
	else
		colHead(rows, BLAME_SPEC, { "#", "Player", "Worst mistake", "Points" })
	end
	for i = 1, getn(bl) do
		local b = bl[i]
		local why = string.gsub(W.LT(b.reasons[1] or ""), "^" .. b.name .. " ", "")
		if getn(b.reasons) > 1 then why = why .. C_DIM .. W.LF("  (+%s more)", getn(b.reasons) - 1) .. "|r" end
		tinsert(rows, cells(BLAME_SPEC,
			{ C_DIM .. i .. ".|r", W.CName(b.name, b.class), "|cffdddddd" .. why .. "|r",
			  "|cffff7777" .. string.format("%.1f", b.pts) .. "|r" },
			{ bar = b.pts / max, cr = 0.9, cg = 0.15, cb = 0.15, ba = 0.25, tip = withLegend(b.reasons, "blame"),
			  tipTitle = W.LF("%s - %s blame points", b.name, b.pts), name = b.name, click = playerClick("blame") }))
	end

	head(rows, "Mistakes")
	if getn(rec.findings) == 0 then
		tinsert(rows, row("|cff33ff33No mistakes found.|r"))
	else
		colHead(rows, MISTAKE_SPEC, { "Time", "Type", "What happened", "Points" })
	end
	for i = 1, getn(rec.findings) do
		local fd = rec.findings[i]
		local who = fd.who and rec.players[fd.who]
		local text = "|cffdddddd" .. W.LT(fd.text) .. "|r"
		if fd.who and who then
			local s, e = string.find(text, fd.who, 1, true)
			if s then text = string.sub(text, 1, s - 1) .. W.CName(fd.who, who.class) .. "|cffdddddd" .. string.sub(text, e + 1) end
		end
		tinsert(rows, cells(MISTAKE_SPEC,
			{ fd.t and (C_DIM .. FmtTime(fd.t) .. "|r") or (C_DIM .. "-|r"),
			  "|cffffd100" .. W.L(fd.cat) .. "|r",
			  text,
			  fd.pts > 0 and ("|cffff7777+" .. fd.pts .. "|r") or (C_DIM .. W.L("info") .. "|r") },
			{ tip = momentTip(fd.tip, "mistake"), tipTitle = stripColors(fd.text),
			  click = function()
				postMoment(rec, "MISTAKE", fd.t, "[" .. W.L(fd.cat) .. "] " .. W.LT(fd.text), (fd.pts > 0) and W.LF("+%s blame points", fd.pts) or nil)
			  end }))
	end

	head(rows, "What counts")
	UI.Para(rows, "Pulling aggro off the tank, standing in avoidable damage, bombing other raiders with a debuff,\ndying to a mechanic, missing interrupts and dispels, low activity or DPS, and opening on the boss\nbefore the tank. Hover a mistake for what to do instead.", C_DIM)
	return rows
end

local VERDICT = {
	pulled   = "|cffff5555pulled aggro|r",
	pull     = "|cffff9933opened on boss|r",
	tank     = "|cff888888tank|r",
	taunt    = "|cff888888taunt / rescue|r",
	inherit  = "|cff888888after holder died|r",
	mechanic = "|cff888888boss mechanic|r",
}

function UI:ThreatRows(rec)
	local rows = {}
	head(rows, "Who the boss attacked")
	if getn(rec.aggro) == 0 then
		tinsert(rows, row("|cff888888No boss target changes recorded (needs SuperWoW).|r"))
	end
	if getn(rec.aggro) > 0 then colHead(rows, AGGRO_SPEC, { "Time", "Boss", "Attacked", "Took it from", "Threat", "Why" }) end
	for i = 1, getn(rec.aggro) do
		local a = rec.aggro[i]
		local from = a.from and rec.players[a.from]
		tinsert(rows, cells(AGGRO_SPEC,
			{ C_DIM .. FmtTime(a.t) .. "|r",
			  "|cffdddddd" .. a.boss .. "|r",
			  W.CName(a.to, a.class),
			  a.from and W.CName(a.from, from and from.class) or (C_DIM .. "-|r"),
			  a.perc and (((a.perc >= 100) and "|cffff5555" or C_TIME) .. math.floor(a.perc + 0.5) .. "%|r") or "",
			  VERDICT[a.verdict] or "" },
				{ tipTitle = W.LF("%s at %s", a.boss, FmtTime(a.t)),
			  tip = { W.LF("Detected by: %s", W.L(a.how == "melee" and "boss melee swing" or "boss target")), a.perc and W.LF("Threat at the time: %s%%", math.floor(a.perc + 0.5)) or "No threat reading at the time",
			          " ", W.LF("|cff33ff33Click a name: their timeline, at %s|r", FmtTime(a.t)),
			          "|cff888888(" .. W.LF("Attacked = %s", a.to) .. (a.from and (", " .. W.LF("Took it from = %s", a.from)) or "") .. ")|r" },
			  click = function(d, btn, x)
				local col = colAt(AGGRO_SPEC, x)
				UI:ShowTimeline((col == 4 and a.from) or a.to, a.t)
			  end }))
	end

	head(rows, "Peak threat (% of the aggro holder)")
	local list = {}
	for name, t in pairs(rec.threat) do tinsert(list, { name, t }) end
	table.sort(list, function(a, b) return a[2].perc > b[2].perc end)
	if getn(list) == 0 then
		tinsert(rows, row("|cff888888No threat data. Target the boss during the fight - threat comes from the Turtle server for your target.|r"))
	end
	if getn(list) > 0 then colHead(rows, PEAK_SPEC, { "#", "Player", "Peak threat", "When" }) end
	for i = 1, getn(list) do
		local name, t = list[i][1], list[i][2]
		local r, g, b = W.ClassRGB(t.class)
		local col = t.perc >= 100 and "|cffff5555" or (t.perc >= 90 and "|cffff9933" or C_TIME)
		tinsert(rows, cells(PEAK_SPEC,
			{ C_DIM .. i .. ".|r", W.CName(name, t.class), col .. t.perc .. "%|r", C_DIM .. FmtTime(t.t) .. "|r" },
			{ bar = t.perc / 130, cr = r, cg = g, cb = b, ba = 0.3, tipTitle = name,
			  tip = { W.LF("Highest threat: %s%% of the aggro holder, at %s", t.perc, FmtTime(t.t)), W.LF("|cff33ff33Click: %s's timeline at that moment|r", name) },
			  click = function() UI:ShowTimeline(name, t.t) end }))
	end
	return rows
end

function UI:MeterRows(rec)
	local rows = {}
	local mode = UI.meter
	local list = {}
	for name, p in pairs(rec.players) do
		local v
		if mode == "dmg" then v = p.dmg
		elseif mode == "heal" then v = p.heal
		elseif mode == "taken" then v = p.taken
		elseif mode == "act" then v = p.act or 0
		else v = (p.kicks or 0) + (p.dispels or 0) + (p.tranqs or 0) + (p.cons or 0) end
		if v and v > 0 then tinsert(list, { name = name, p = p, v = v }) end
	end
	table.sort(list, function(a, b) return a.v > b.v end)
	local max = list[1] and list[1].v or 1
	if mode == "act" then max = 1 end
	if getn(list) == 0 then tinsert(rows, row("|cff888888No data.|r")) end
	local total = 0
	for i = 1, getn(list) do total = total + list[i].v end
	if total <= 0 then total = 1 end
	local spec = (mode == "act") and ACT_SPEC or ((mode == "util") and UTIL_SPEC or METER_SPEC)
	if getn(list) > 0 then
		if mode == "act" then
			colHead(rows, spec, { "#", "Player", "Role", "Active", "Alive", "Deaths" })
		elseif mode == "util" then
			colHead(rows, spec, { "#", "Player", "Role", "Kicks", "Dispels", "Tranqs", "Items" })
		else
			colHead(rows, spec, { "#", "Player", "Role", "Total", "Per sec", "Share", "Crit", "Biggest", "Deaths" })
		end
	end

	for i = 1, getn(list) do
		local it = list[i]
		local p = it.p
		local r, g, b = W.ClassRGB(p.class)
		local tip
		local alive = (p.alive and p.alive > 0) and p.alive or rec.dur
		local role = C_DIM .. (ROLE_SHORT[p.role] or "") .. "|r"
		local deaths = ((p.deaths or 0) > 0) and ("|cffff5555" .. p.deaths .. "|r") or (C_DIM .. "-|r")
		local vals = { C_DIM .. i .. ".|r", W.CName(it.name, p.class), role }
		if mode == "dmg" or mode == "heal" or mode == "taken" then
			local vc = (mode == "heal") and C_GUILD or ((mode == "taken") and "|cffff7777" or C_TIME)
			tinsert(vals, vc .. FmtNum(it.v) .. "|r")
			tinsert(vals, C_TIME .. FmtNum(it.v / alive) .. "|r")
			tinsert(vals, "|cffaaaaaa" .. pct(it.v / total) .. "|r")
			-- crit rate and biggest single hit / heal (fights recorded from v1.4.1 on)
			local hits = (mode == "dmg" and p.dHits) or (mode == "heal" and p.hHits) or nil
			local big = (mode == "dmg" and p.dMax) or (mode == "heal" and p.hMax) or nil
			local crits = (mode == "dmg" and p.dCrits) or (mode == "heal" and p.hCrits) or 0
			tinsert(vals, (hits and hits > 0) and (C_TIME .. pct(crits / hits) .. "|r") or (C_DIM .. "-|r"))
			tinsert(vals, (big and big > 0) and ("|cffffffff" .. FmtNum(big) .. "|r") or (C_DIM .. "-|r"))
			tinsert(vals, deaths)
			local src = (mode == "dmg" and p.ds) or (mode == "heal" and p.hs) or p.ts
			tip = {}
			if src and src[1] and src[1][3] then
				tinsert(tip, { C_DIM .. "Spell|r", C_DIM .. "total   share   hits   crit   biggest|r" })
			end
			for j = 1, getn(src or {}) do
				local s = src[j]
				local right = FmtNum(s[2]) .. "  " .. pct(s[2] / it.v)
				if s[3] and s[3] > 0 then
					right = right .. C_DIM .. "   " .. s[3] .. "x   " .. pct((s[4] or 0) / s[3]) .. "   " .. FmtNum(s[5] or 0) .. "|r"
				end
				tinsert(tip, { s[1], right })
			end
			if big and big > 0 then
				local sp = (mode == "dmg") and p.dMaxSp or p.hMaxSp
				tinsert(tip, { W.L(mode == "heal" and "Biggest heal" or "Biggest hit"), FmtNum(big) .. (sp and ("  (" .. sp .. ")") or "") })
			end
			if mode == "dmg" then tinsert(tip, { "Damage to bosses", FmtNum(p.boss) }) end
		elseif mode == "act" then
			local ac = (it.v >= 0.85) and C_GUILD or ((it.v >= 0.6) and C_TIME or "|cffff9933")
			tinsert(vals, ac .. pct(it.v) .. "|r")
			tinsert(vals, C_DIM .. FmtTime(alive) .. "|r")
			tinsert(vals, deaths)
			tip = { "Share of their time alive spent casting / swinging / healing.", W.LF("Alive: %s", FmtTime(alive)) }
		else
			local function n(x, c) return ((x or 0) > 0) and (c .. x .. "|r") or (C_DIM .. "-|r") end
			tinsert(vals, n(p.kicks, C_TIME))
			tinsert(vals, n(p.dispels, C_TIME))
			tinsert(vals, n(p.tranqs, C_TIME))
			tinsert(vals, n(p.cons, C_YOU))
			tip = {}
			for j = 1, getn(p.consList or {}) do tinsert(tip, { p.consList[j][1], p.consList[j][2] .. "x" }) end
		end
		tinsert(tip, " ")
		tinsert(tip, W.LF("Role: %s", W.L(ROLE_SHORT[p.role] or p.role or "?")) .. (WhoDidItDB.tanks[it.name] and (" " .. W.L("(marked tank)")) or "") .. "   " .. W.LF("Deaths: %s", p.deaths or 0))
		if (p.aggro or 0) > 0 then tinsert(tip, W.LF("Held boss aggro for %s", FmtTime(p.aggro))) end
		tip = withLegend(tip, "stats")
		tinsert(rows, cells(spec, vals,
			{ bar = it.v / max, cr = r, cg = g, cb = b, ba = 0.3, tip = tip, tipTitle = it.name, name = it.name, click = playerClick("stats") }))
	end
	return rows
end

local USED_COL = { Mana = "66aaff", Health = "33ff33", Protection = "ff6666", Other = "dddddd" }
-- role groups in the Consumes grid, top to bottom
local CONS_GROUPS = {
	{ "tank", "TANKS", "c79c6e" }, { "healer", "HEALERS", "33ff99" }, { "melee", "MELEE", "ff6666" },
	{ "ranged", "RANGED", "abd473" }, { "caster", "CASTERS", "69ccf0" }, { "other", "OTHERS", "aaaaaa" },
}

-- one grid cell: { x, state, icon, title, tip, text }
local function consCell(rec, p, name, c, ctx)
	local Cons, CG = W.Cons, UI.CG
	local col = CG.COLS[c]
	local x = CG.X + (c - 1) * CG.STEP + 4
	local title = W.L(col[2]) .. " - " .. W.CName(name, p.class)
	local X = "|cffff4444X|r"
	local missing = ctx.missAt[c] and { W.LF("|cffff7777Missing|r - a %s should have: %s", ctx.roleText, W.L(ctx.missAt[c])) }
	if col[3] == "WPN" then
		-- the main hand: oil / stone / imbue (read separately from buffs)
		if p.wpn and ctx.missAt[c] then
			return { x, "miss", ctx.missIcon[c], title, { W.LF("|cffff7777Wrong one|r - a %s should have: %s", ctx.roleText, W.L(ctx.missAt[c])),
				W.LF("Has: %s", (type(p.wpn) == "string") and p.wpn or "?") }, X }
		elseif p.wpn then
			return { x, "ok", Cons.WeaponIcon(p.wpn), title, { (type(p.wpn) == "string") and p.wpn or "Something on their main hand" } }
		elseif missing then
			return { x, "miss", ctx.missIcon[c], title, missing, X }
		elseif p.wpn == nil and ctx.expected[c] then
			return { x, "unk", nil, title, { "Couldn't see their weapon (out of range, or no SuperWoW)." }, "|cffcccccc?|r" }
		end
		return { x, "na", nil, title, { ctx.expected[c] and "Nothing on their main hand." or W.LF("Not expected for a %s.", ctx.roleText) }, C_DIM .. "-|r" }
	end
	local have = ctx.inCol[c]
	if have then
		local tip = {}
		for k = 1, getn(have) do
			local bf = have[k]
			tinsert(tip, "|cff33ff33" .. bf[1] .. "|r  " .. C_DIM .. ((bf[3] and bf[3] > 0) and W.LF("gained %s into the fight", FmtTime(bf[3])) or W.L("had it at the pull")) .. "|r")
		end
		return { x, "ok", W.Cons.Icon(have[1][1]), title, tip }
	elseif ctx.unread then
		return { x, "unk", nil, title, { "Out of range at the pull - can't tell, so not counted." }, "|cffcccccc?|r" }
	elseif missing then
		return { x, "miss", ctx.missIcon[c], title, missing, X }
	end
	return { x, "na", nil, title, { ctx.expected[c] and "Not needed: they covered it with another buff." or W.LF("Not expected for a %s.", ctx.roleText) }, C_DIM .. "-|r" }
end

function UI:ConsumeRows(rec)
	local rows = {}
	if not W.Cons then
		tinsert(rows, row(W.LF("|cffff7777To finish updating: %s.|r", W.L(W.RESTART_HINT))))
		return rows
	end
	if UI.consView == "used" then return UI:UsedRows(rec) end
	local Cons, CG = W.Cons, UI.CG
	local nCols = getn(CG.COLS)
	do
		local hdr = {}
		for i = 1, getn(UI.CG.COLS) do
			local c = UI.CG.COLS[i]
			hdr[i] = { c[1], c[2], { c[4], " ", "|cff40bf4dGreen|r  they had it (hover for which one)",
				"|cffd92626Red X|r  their role needs it and they didn't have it", "|cff888888-|r  not expected for their role",
				"|cff888888?|r  out of range at the pull - not counted" } }
		end
		UI.SetGridHead(hdr, { "READY", "Ready", { "Must-haves they had, out of what their role needs.", "Green = everything. Flasks only count in the big raids." } },
			{ "USED", "Used", { "Items used during the fight - click Used (top left) for every item." } })
	end
	local slotCol = {}
	for i = 1, nCols do
		if type(CG.COLS[i][3]) == "table" then
			for s in pairs(CG.COLS[i][3]) do slotCol[s] = i end
		end
	end
	UI.consFold = UI.consFold or {}

	-- every player: grid cells, ready count, items used, tooltip
	local groups, missCount, nPlayers, anyBuffs = {}, {}, 0, false
	local usedTotals = { Mana = 0, Health = 0, Protection = 0, Other = 0 }
	for name, p in pairs(rec.players) do
		nPlayers = nPlayers + 1
		if p.cbuffs then anyBuffs = true end
		local role = Cons.Role(p) or "other"
		local needs = Cons.Needs(p, rec.zone)
		local ctx = { roleText = W.L(string.lower(Cons.ROLE_TEXT[role] or "raider")), unread = (needs == nil),
			inCol = {}, missAt = {}, missIcon = {}, expected = {} }
		local cb = p.cbuffs or {}
		for j = 1, getn(cb) do
			local c = slotCol[W.Data.consumeSlot[cb[j][1]] or ""]
			if c then
				ctx.inCol[c] = ctx.inCol[c] or {}
				tinsert(ctx.inCol[c], cb[j])
			end
		end
		-- an unmet need shows in the column of its first slot
		local met, total = 0, 0
		for j = 1, getn(needs or {}) do
			local nd = needs[j]
			local c = nCols
			if type(nd[2]) == "table" then
				c = slotCol[nd[2][1]]
				for k = 1, getn(nd[2]) do if slotCol[nd[2][k]] then ctx.expected[slotCol[nd[2][k]]] = true end end
			else
				ctx.expected[nCols] = true
			end
			total = total + 1
			if nd[3] then
				met = met + 1
			elseif c then
				ctx.missAt[c] = nd[1]
				ctx.missIcon[c] = Cons.NeedIcon(nd)
			end
		end
		local grid = {}
		for c = 1, nCols do
			local cell = consCell(rec, p, name, c, ctx)
			if cell[2] == "miss" then missCount[c] = (missCount[c] or 0) + 1 end
			tinsert(grid, cell)
		end

		-- items used, and the row tooltip
		local used = p.used
		if not used then
			used = {}
			for j = 1, getn(p.consList or {}) do used[j] = { p.consList[j][1], p.consList[j][2], "Other" } end
		end
		local nUsed, tip = 0, {}
		for j = 1, getn(used) do
			local u = used[j]
			nUsed = nUsed + u[2]
			usedTotals[u[3]] = (usedTotals[u[3]] or 0) + u[2]
			tinsert(tip, { W.LF("used %s", "|cff" .. (USED_COL[u[3]] or "ffffff") .. u[1] .. "|r"), u[2] .. "x" })
		end
		if ctx.unread then
			tinsert(tip, 1, C_DIM .. "Out of range at the pull - can't say what they had, so they're not counted as missing anything.|r")
		elseif met < total then
			tinsert(tip, 1, W.LF("|cffff7777Missing for a %s: %s|r", ctx.roleText, UI.LJoin(Cons.Missing(p, rec.zone))))
		else
			tinsert(tip, 1, W.LF("|cff33ff33Has everything a %s needs.|r", ctx.roleText))
		end
		tip = withLegend(tip, "consumes")

		local ready
		if ctx.unread then ready = C_DIM .. "--|r"
		elseif total == 0 then ready = C_DIM .. "-|r"
		else ready = ((met == total) and "|cff33ff33" or "|cffff5555") .. met .. "/" .. total .. "|r" end
		local g = CONS_GROUPS[getn(CONS_GROUPS)]
		for j = 1, getn(CONS_GROUPS) do if CONS_GROUPS[j][1] == role then g = CONS_GROUPS[j] end end
		local grp = groups[g[1]]
		if not grp then
			grp = { n = 0, ready = 0, unread = 0, list = {} }
			groups[g[1]] = grp
		end
		grp.n = grp.n + 1
		if ctx.unread then grp.unread = grp.unread + 1 elseif met == total then grp.ready = grp.ready + 1 end
		tinsert(grp.list, {
			name = name, gaps = ctx.unread and -1 or (total - met),
			d = {
				cols = {
					{ CG.NAME, 110, W.CName(name, p.class), "LEFT" },
					{ CG.ROLE, 52, "|cff" .. g[3] .. W.L(string.upper(Cons.ROLE_TEXT[role] or "?")) .. "|r", "CENTER" },
					{ CG.READY, 44, ready, "CENTER" },
					{ CG.USED, 54, (nUsed > 0) and (C_YOU .. nUsed .. "|r") or (C_DIM .. "0|r"), "CENTER" },
				},
				grid = grid, tip = tip, tipTitle = W.LF("%s - consumables", name), name = name, click = playerClick("consumes"),
			},
		})
	end
	if nPlayers == 0 then
		tinsert(rows, row("|cff888888No players recorded.|r"))
		return rows
	end

	-- the slacker check (click to post) and items used
	local slack, unknown = Cons.Slackers(rec)
	local stip = { "Each role's must-haves: flask (big raids), food, the role's elixir and a weapon oil / stone\n(shamans: Rockbiter on tanks, Windfury on melee) - the red X cells below." }
	if getn(slack) > 0 then
		tinsert(stip, " ")
		local order, gr = Cons.ByNeed(slack)
		for i = 1, getn(order) do tinsert(stip, W.LF("|cffff7777No %s:|r %s", W.L(order[i]), table.concat(gr[order[i]], ", "))) end
	end
	if unknown > 0 then tinsert(stip, C_DIM .. W.LF("%s out of range at the pull - not counted", unknown) .. "|r") end
	tinsert(stip, W.LF("|cffffd100Click: see it in your chat   Ctrl-click: post it (%s)|r", W.Shout:ChannelLabel()))
	tinsert(rows, row(W.L("|cffffd100Missing something:|r") .. "  "
		.. ((getn(slack) == 0) and (C_GUILD .. W.L("nobody") .. "|r") or ("|cffff7777" .. W.LF("%s of %s", getn(slack), nPlayers) .. "|r"))
		.. ((unknown > 0) and (C_DIM .. "  " .. W.LF("(%s out of range)", unknown) .. "|r") or "") .. C_DIM .. "  " .. W.L("- click to see, Ctrl-click to post") .. "|r",
		W.L("Used:") .. "  |cff" .. USED_COL.Mana .. W.LF("%s mana", usedTotals.Mana) .. "|r   |cff" .. USED_COL.Health .. W.LF("%s health", usedTotals.Health) .. "|r   |cff"
		.. USED_COL.Protection .. W.LF("%s prot", usedTotals.Protection) .. "|r   |cff" .. USED_COL.Other .. W.LF("%s other", usedTotals.Other) .. "|r",
		{ tipTitle = "Slacker check", tip = stip, click = function() W.Shout:Consumes(rec, "missing", (not IsControlKeyDown()) and "SELF" or nil) end }))
	if not anyBuffs then
		tinsert(rows, row("|cff888888This fight was recorded by an older version - only items used are available.|r"))
	end

	-- role groups: gaps first, out of range last; click a group to fold it
	for gi = 1, getn(CONS_GROUPS) do
		local g = CONS_GROUPS[gi]
		local grp = groups[g[1]]
		if grp then
			local readable = grp.n - grp.unread
			local folded = UI.consFold[g[1]]
			tinsert(rows, { head = true,
				cols = { { CG.NAME, 600, (folded and "|cffaaaaaa+|r  " or "|cffaaaaaa-|r  ") .. "|cff" .. g[3] .. W.L(g[2]) .. "|r   "
					.. ((grp.ready == readable) and "|cff33ff33" or "|cffff7777") .. W.LF("%s/%s ready", grp.ready, readable) .. "|r"
					.. ((grp.unread > 0) and (C_DIM .. "   - " .. W.LF("%s out of range", grp.unread) .. "|r") or ""), "LEFT" } },
				tipTitle = g[2], tip = { W.L(folded and "Click to show this group." or "Click to hide this group.") },
				click = function() UI.consFold[g[1]] = not UI.consFold[g[1]]; UI:Refresh() end })
			if not folded then
				table.sort(grp.list, function(a, b)
					if a.gaps ~= b.gaps then return a.gaps > b.gaps end
					return a.name < b.name
				end)
				for i = 1, getn(grp.list) do tinsert(rows, grp.list[i].d) end
			end
		end
	end

	-- how many were missing each slot
	local foot = { { CG.NAME, 160, C_DIM .. "Missing per slot|r", "LEFT" } }
	for c = 1, nCols do
		local n = missCount[c] or 0
		tinsert(foot, { CG.X + (c - 1) * CG.STEP, CG.STEP, (n > 0) and ("|cffff5555" .. n .. "|r") or (C_DIM .. "0|r"), "CENTER" })
	end
	tinsert(rows, { head = true, cols = foot, tipTitle = "Missing per slot", tip = { "How many players were missing their role's must-have in each column." } })
	return rows
end

-- Consumes tab, "Used" view: every item used in the fight, a column per kind
-- (first match wins, so the more specific kinds come first)
local IC = "Interface\\Icons\\"
UI.USED_COLS = {
	{ "PROT", "Protection potions", { "Protection" }, IC .. "INV_Potion_24" },
	{ "HS", "Healthstones", { "Healthstone" }, IC .. "INV_Stone_04" },
	{ "HP", "Healing potions", { "Healing Potion", "Healing Draught", "Rejuvenation", "Whipper Root" }, IC .. "INV_Potion_54" },
	{ "GEM", "Mana gems", { "Mana Gem", "Mana Jade", "Mana Citrine", "Mana Ruby", "Mana Agate" }, IC .. "INV_Misc_Gem_Ruby_01" },
	{ "MANA", "Mana potions", { "Mana Potion", "Restore Mana" }, IC .. "INV_Potion_76" },
	{ "RUNE", "Runes", { "Demonic Rune", "Dark Rune", "Rune of" }, IC .. "INV_Misc_Rune_04" },
	{ "TEA", "Tea", { "Tea" }, IC .. "INV_Drink_Milk_05" },
	{ "BAND", "Bandages", { "Bandage", "First Aid" }, IC .. "INV_Misc_Bandage_12" },
	{ "BOOM", "Explosives", { "Sapper", "Dynamite", "Grenade", "Bomb", "Explosive" }, IC .. "Spell_Fire_SelfDestruct" },
	{ "UTIL", "Other potions", { "Free Action", "Living Action", "Invulnerability", "Restorative", "Stoneshield", "Mighty Rage", "Swiftness", "Potion" }, IC .. "INV_Potion_04" },
	{ "OTH", "Everything else", nil, IC .. "INV_Misc_Bag_10" },
}

local function usedCol(item)
	local cols = UI.USED_COLS
	for i = 1, getn(cols) - 1 do
		for j = 1, getn(cols[i][3]) do
			if string.find(item, cols[i][3][j], 1, true) then return i end
		end
	end
	return getn(cols)
end

function UI:UsedRows(rec)
	local rows = {}
	local Cons, CG, cols = W.Cons, UI.CG, UI.USED_COLS
	UI.consFold = UI.consFold or {}
	local n = getn(cols)
	local hdr = {}
	for i = 1, n do
		local pats = cols[i][3] and table.concat(cols[i][3], ", ") or W.L("anything not in the other columns")
		hdr[i] = { cols[i][1], cols[i][2], { W.LF("Items whose name has: %s", pats), " ", "The number is how many they used. Hover a square for the items." } }
	end
	UI.SetGridHead(hdr, { "TOTAL", "Total", { "Every item they used during the fight." } },
		{ "DIED", "Died", { "When they died. The row is frozen at that moment: a |cffffd100yellow !|r square was\noff cooldown and unused - it could have saved them. Hover the name for their class cooldowns too." } })
	-- each player's first death (the frozen snapshot), and the columns it lights up
	local deathOf = {}
	for i = 1, getn(rec.deaths or {}) do
		local d = rec.deaths[i]
		if not d.late and not deathOf[d.name] then deathOf[d.name] = d end
	end
	local readyCol = {}
	for i = 1, n do
		if cols[i][1] == "HP" then readyCol[i] = "potion" elseif cols[i][1] == "HS" then readyCol[i] = "healthstone" end
	end
	local groups, totals, nPlayers, all = {}, {}, 0, 0
	for name, p in pairs(rec.players) do
		nPlayers = nPlayers + 1
		local role = Cons.Role(p) or "other"
		local used = p.used
		if not used then
			used = {}
			for j = 1, getn(p.consList or {}) do used[j] = { p.consList[j][1], p.consList[j][2], "Other" } end
		end
		local per, sum = {}, 0
		local tip = {}
		for j = 1, getn(used) do
			local u = used[j]
			local c = usedCol(u[1])
			per[c] = per[c] or { n = 0, items = {} }
			per[c].n = per[c].n + u[2]
			tinsert(per[c].items, u[1] .. "  |cffffffffx" .. u[2] .. "|r")
			sum = sum + u[2]
			tinsert(tip, { u[1], "x" .. u[2] })
		end
		all = all + sum
		if getn(tip) == 0 then tip = { C_DIM .. "Used nothing this fight.|r" } end
		local dd = deathOf[name]
		local readyKind, nReady = {}, 0
		if dd then
			tinsert(tip, 1, W.LF("|cffff5555Died at %s|r - %s", FmtTime(dd.t), W.LT(dd.text or "")))
			local rl = UI.ReadyLines(dd)
			for j = 1, getn(rl) do tinsert(tip, 1 + j, rl[j]) end
			for j = 1, getn(dd.ready or {}) do
				readyKind[dd.ready[j][2]] = dd.ready[j][1]
				nReady = nReady + 1
			end
		end
		tip = withLegend(tip, "consumes")
		local grid = {}
		for c = 1, n do
			local x = CG.X + (c - 1) * CG.STEP + 4
			local title = W.L(cols[c][2]) .. " - " .. W.CName(name, p.class)
			local rk = readyCol[c] and readyKind[readyCol[c]]
			if per[c] then
				totals[c] = (totals[c] or 0) + per[c].n
				local items = per[c].items
				if rk then
					items = { unpack(items) }
					tinsert(items, W.LF("|cffffd100Off cooldown again when they died at %s.|r", FmtTime(dd.t)))
				end
				tinsert(grid, { x, "ok", cols[c][4], title, items, nil, per[c].n })
			elseif rk then
				tinsert(grid, { x, "ready", cols[c][4], title, { W.LF("|cffffd100Off cooldown when they died at %s|r", FmtTime(dd.t)),
					(readyCol[c] == "potion") and "No potion used in the 2 minutes before - a healing or protection potion could have saved them."
						or "No healthstone used in the 2 minutes before - it could have saved them.",
					C_DIM .. "They may not have had one with them.|r" }, "|cffffd100!|r" })
			else
				tinsert(grid, { x, "na", nil, title, { "None used." }, C_DIM .. "-|r" })
			end
		end
		local g = CONS_GROUPS[getn(CONS_GROUPS)]
		for j = 1, getn(CONS_GROUPS) do if CONS_GROUPS[j][1] == role then g = CONS_GROUPS[j] end end
		local grp = groups[g[1]]
		if not grp then
			grp = { n = 0, sum = 0, list = {} }
			groups[g[1]] = grp
		end
		grp.n = grp.n + 1
		grp.sum = grp.sum + sum
		tinsert(grp.list, { name = name, sum = sum, d = {
			cols = {
				{ CG.NAME, 110, W.CName(name, p.class), "LEFT" },
				{ CG.ROLE, 52, "|cff" .. g[3] .. W.L(string.upper(Cons.ROLE_TEXT[role] or "?")) .. "|r", "CENTER" },
				{ CG.READY, 44, (sum > 0) and (C_YOU .. sum .. "|r") or (C_DIM .. "0|r"), "CENTER" },
				{ CG.USED, 54, dd and ("|cffff5555" .. FmtTime(dd.t) .. "|r" .. ((nReady > 0) and " |cffffd100!|r" or "")) or "", "CENTER" },
			},
			grid = grid, tip = tip, tipTitle = W.LF("%s - used in the fight", name) .. (dd and (" " .. W.L("(frozen at death)")) or ""), name = name, click = playerClick("consumes"),
		} })
	end
	if nPlayers == 0 then
		tinsert(rows, row("|cff888888No players recorded.|r"))
		return rows
	end

	-- one line with the raid's totals (click to post the consumes summary)
	local bits = {}
	for c = 1, n do
		if totals[c] then tinsert(bits, "|cffffffff" .. totals[c] .. "|r " .. W.L(string.lower(cols[c][2]))) end
	end
	tinsert(rows, row(W.L("|cffffd100Used in the fight:|r") .. "  " .. ((all > 0) and table.concat(bits, C_DIM .. ",|r  ") or (C_DIM .. W.L("nothing") .. "|r")),
		C_DIM .. "click to see, Ctrl-click to post|r", { tipTitle = "Items used", tip = { "Every potion, rune, tea, healthstone, bandage and bomb the raid used.",
			W.LF("|cffffd100Click: the consumes summary in your chat   Ctrl-click: post it (%s)|r", W.Shout:ChannelLabel()) },
			click = function() W.Shout:Consumes(rec, "summary", (not IsControlKeyDown()) and "SELF" or nil) end }))

	for gi = 1, getn(CONS_GROUPS) do
		local g = CONS_GROUPS[gi]
		local grp = groups[g[1]]
		if grp then
			local folded = UI.consFold[g[1]]
			tinsert(rows, { head = true,
				cols = { { CG.NAME, 600, (folded and "|cffaaaaaa+|r  " or "|cffaaaaaa-|r  ") .. "|cff" .. g[3] .. W.L(g[2]) .. "|r   "
					.. W.LF("|cff66ccff%s|r|cff888888 items used by %s|r", grp.sum, grp.n), "LEFT" } },
				tipTitle = g[2], tip = { W.L(folded and "Click to show this group." or "Click to hide this group.") },
				click = function() UI.consFold[g[1]] = not UI.consFold[g[1]]; UI:Refresh() end })
			if not folded then
				table.sort(grp.list, function(a, b)
					if a.sum ~= b.sum then return a.sum > b.sum end
					return a.name < b.name
				end)
				for i = 1, getn(grp.list) do tinsert(rows, grp.list[i].d) end
			end
		end
	end

	local foot = { { CG.NAME, 160, C_DIM .. "Raid total|r", "LEFT" } }
	for c = 1, n do
		local t = totals[c] or 0
		tinsert(foot, { CG.X + (c - 1) * CG.STEP, CG.STEP, (t > 0) and ("|cffffffff" .. t .. "|r") or (C_DIM .. "0|r"), "CENTER" })
	end
	tinsert(foot, { CG.READY, 44, C_YOU .. all .. "|r", "CENTER" })
	tinsert(rows, { head = true, cols = foot, tipTitle = "Raid total", tip = { "How many of each the whole raid used." } })
	return rows
end

-- class-colour every raid member's name inside a sentence
local function colorNames(text, rec)
	return (string.gsub(text or "", "([^%s%p%d]+)", function(w)
		local p = rec.players[w]
		if p then return W.CName(w, p.class) end
		-- Lua 5.0 replaces the match with "" when the callback returns nil
		return w
	end))
end
UI.ColorNames = colorNames

-- colour a sentence, picking the colour back up after every coloured name
local function tint(text, col)
	return col .. (string.gsub(text, "|r", "|r" .. col)) .. "|r"
end

-- a game-saving moment's kind, from how it's worded (the Type column)
local SAVE_TYPES = W.Data.saveTypes
local function saveType(text)
	for i = 1, getn(SAVE_TYPES) do
		if string.find(text or "", SAVE_TYPES[i][1], 1, true) then return SAVE_TYPES[i][2] end
	end
	return "Save"
end

function UI:HeroRows(rec)
	local rows = {}
	if not rec.saves then
		tinsert(rows, row("|cff888888This fight was recorded by an older version - no hero data.|r"))
		return rows
	end
	head(rows, "Hero board")
	local hs = rec.heroes or {}
	local max = hs[1] and hs[1].pts or 1
	if max <= 0 then max = 1 end
	if getn(hs) == 0 then
		tinsert(rows, row("|cff888888No game-saving plays detected this fight.|r"))
	else
		colHead(rows, BLAME_SPEC, { "#", "Player", "Best moment", "Points" })
	end
	for i = 1, getn(hs) do
		local h = hs[i]
		local why = string.gsub(W.LT(h.list[1] or ""), "^" .. h.name .. " ", "")
		if getn(h.list) > 1 then why = why .. C_DIM .. "  (+" .. (getn(h.list) - 1) .. " more)|r" end
		tinsert(rows, cells(BLAME_SPEC,
			{ C_DIM .. i .. ".|r", W.CName(h.name, h.class), tint(colorNames(why, rec), "|cffdddddd"),
			  C_GUILD .. string.format("%.1f", h.pts) .. "|r" },
			{ bar = h.pts / max, cr = 0.15, cg = 0.8, cb = 0.3, ba = 0.25, tip = withLegend(h.list, "hero"),
			  tipTitle = W.LF("%s - %s hero points", h.name, h.pts), name = h.name, click = playerClick("hero") }))
	end

	head(rows, "Game-saving moments")
	if getn(rec.saves) == 0 then
		tinsert(rows, row("|cff888888Nothing this time.|r"))
	else
		colHead(rows, MISTAKE_SPEC, { "Time", "Type", "What happened", "Points" })
	end
	for i = 1, getn(rec.saves) do
		local s = rec.saves[i]
		tinsert(rows, cells(MISTAKE_SPEC,
			{ s.t and (C_DIM .. FmtTime(s.t) .. "|r") or (C_DIM .. "-|r"),
			  C_GUILD .. W.L(saveType(s.text)) .. "|r",
			  tint(colorNames(W.LT(s.text), rec), "|cffdddddd"),
			  C_GUILD .. "+" .. s.pts .. "|r" },
			{ tip = momentTip(s.tip, "game-saving moment"), tipTitle = "Game-saving moment",
			  click = function() postMoment(rec, "HERO MOMENT", s.t, W.LT(s.text), W.LF("+%s hero points", s.pts)) end }))
	end

	head(rows, "What counts")
	UI.Para(rows, "Heals that land on someone under 20% who then lives, shields that soak a killing blow, taunts that\nrescue a player from the boss, Lay on Hands / BoP, battle res, Innervate on a low-mana healer,\ndispelling mind control, interrupts, fast tranqs and last-second potions or cooldowns.", C_DIM)
	return rows
end

-- open the Timeline on one player, scrolled to a moment (from Threat and elsewhere)
function UI:ShowTimeline(who, t)
	UI.tab = "timeline"
	UI.detail = nil; UI.cause = nil
	UI.tl = { who = who, t = t, fight = UI.selIdx, scroll = true }
	UI:Refresh()
end

-- does a timeline line mention this player (as a whole word)?
local function mentions(text, name)
	local s, e = string.find(text or "", name, 1, true)
	while s do
		local before, after = string.sub(text, s - 1, s - 1), string.sub(text, e + 1, e + 1)
		if not string.find(before, "%a") and not string.find(after, "%a") then return true end
		s, e = string.find(text, name, e + 1, true)
	end
	return false
end

-- which player's name in a timeline line was clicked: the names in the line
-- (in order), measured with a hidden font string in the row's font
local measure
local function nameAt(text, rec, x)
	local found = {}
	for name in pairs(rec.players) do
		local s, e = string.find(text, name, 1, true)
		while s do
			local before, after = string.sub(text, s - 1, s - 1), string.sub(text, e + 1, e + 1)
			if not string.find(before, "%a") and not string.find(after, "%a") then
				tinsert(found, { name, s, e })
				break
			end
			s, e = string.find(text, name, e + 1, true)
		end
	end
	if getn(found) == 0 then return nil end
	table.sort(found, function(a, b) return a[2] < b[2] end)
	if not measure then
		measure = f:CreateFontString(nil, "OVERLAY", UI.F("GameFontHighlightSmall"))
		measure:Hide()
	end
	local function width(s)
		measure:SetText(s)
		return measure:GetStringWidth() or 0
	end
	if x then
		for i = 1, getn(found) do
			local n = found[i]
			local left = width(string.sub(text, 1, n[2] - 1))
			local right = width(string.sub(text, 1, n[3]))
			if x >= left - 3 and x <= right + 3 then return n[1] end
		end
	end
	return found[1][1]   -- not on a name: the first player in the line
end

function UI:TimelineRows(rec)
	local rows = {}
	local tl = rec.timeline or {}
	if getn(tl) == 0 then
		tinsert(rows, row("|cff888888Nothing recorded.|r"))
		return rows
	end
	local focus = UI.tl
	if focus and focus.fight ~= UI.selIdx then focus = nil; UI.tl = nil end
	local who = focus and focus.who
	if focus then
		local p = who and rec.players[who]
		local at = focus.t and (C_DIM .. "  - " .. W.LF("focused on %s", FmtTime(focus.t)) .. "|r") or ""
		local title = who and (W.LF("Timeline for %s", W.CName(who, p and p.class)) .. at) or (W.L("Everyone") .. at)
		tinsert(rows, row("|cffffd100" .. title .. "|r", "|cffffd100" .. (who and "show everyone  >" or "show everything, unfocused  >") .. "|r",
			{ head = true, click = function()
				if UI.tl and UI.tl.who then UI.tl.who = nil; UI.tl.scroll = true else UI.tl = nil end
				UI:Refresh()
			  end }))
	end
	colHead(rows, TL_SPEC, { "Time", "Event" })
	local best, bestGap
	for i = 1, getn(tl) do
		local l = tl[i]
		if not who or mentions(l.x, who) then
			local line, t = W.LT(l.x or ""), l.t
			tinsert(rows, cells(TL_SPEC, { C_DIM .. FmtTime(l.t) .. "|r", tint(colorNames(line, rec), KIND_COLOR[l.k] or "|cffffffff") },
				{ tipTitle = FmtTime(l.t), tip = { line, " ", W.LF("|cff33ff33Click a name: that player's full timeline, at %s|r", FmtTime(l.t)) },
				  click = function(d, btn, x)
					-- the text column starts after the time column (4 + 40 + 6)
					local name = nameAt(line, rec, x and (x - 50))
					if name then UI:ShowTimeline(name, t) end
				  end }))
			if focus and focus.t then
				local gap = math.abs((l.t or 0) - focus.t)
				if not bestGap or gap < bestGap then best, bestGap = getn(rows), gap end
			end
		end
	end
	if who and best == nil and getn(rows) <= 2 then
		tinsert(rows, row(C_DIM .. W.LF("Nothing on the timeline mentions %s. Click \"show everyone\" above.", who) .. "|r"))
	end
	-- the moment you came for: highlighted, and scrolled into view once
	if best then
		rows[best].sel = true
		if focus.scroll then UI.tlScrollTo = best end
		focus.scroll = nil
	end
	return rows
end

------------------------------------------------------------------ refresh

------------------------------------------------------------------ Rankings view

local lastModeKey
local FAC_COL = { Alliance = "|cff3399ff", Horde = "|cffff4444", Mixed = "|cffcc77ff" }
local FAC_TAG = { Alliance = "A", Horde = "H", Mixed = "M" }

local function facTag(fac)
	return (FAC_COL[fac] or "|cffaaaaaa") .. (FAC_TAG[fac] or "?") .. "|r"
end
local function rkRealm() return UI.rk.realm or W.Board.Realm() end
local function rkFaction() return UI.rk.faction or W.Board.Faction() end
local function instTitle(zone) return W.Data.instanceTitle[zone] or zone end

-- an instance's encounters: the clear list first, then optional ones
local function instBosses(zone)
	local list, have = {}, {}
	local need = W.Data.clears[zone] or {}
	for i = 1, getn(need) do
		tinsert(list, need[i])
		have[need[i]] = true
	end
	local extra = {}
	for enc, def in pairs(W.Data.encounters) do
		if def.zone == zone and not have[enc] then tinsert(extra, enc) end
	end
	-- bosses only Chronicle knows (Turtle's custom ones, Karazhan...)
	local chron = W.Board:ChronBosses(zone)
	for i = 1, getn(chron) do
		if not have[chron[i]] then tinsert(extra, chron[i]) end
	end
	table.sort(extra)
	for i = 1, getn(extra) do
		if not have[extra[i]] then
			tinsert(list, extra[i])
			have[extra[i]] = true
		end
	end
	return list
end

-- the raid scaling change (Data.lua D.SCALING): Rankings shows all times, with
-- the ones from before it marked *, or only the times since (the "+" boards)
function UI.RkKind(kind) return (UI.rk.era == "post") and (kind .. "+") or kind end
function UI.PreMark(rec) return (rec and W.Board.PrePatch(rec)) and " |cffff9933*|r" or "" end
function UI.PreTip(rec)
	if not (rec and W.Board.PrePatch(rec)) then return " " end
	return W.LF("|cffff9933* Set before %s.|r Raids under 30 now have it harder, so it isn't directly comparable.", W.L(W.Data.SCALING.name))
end

local RANK_COL = { "|cffffd100", "|cffd0d0d0", "|cffe08a3c" }   -- gold, silver, bronze
local FAC_BAR = { Alliance = { 0.2, 0.5, 1 }, Horde = { 0.9, 0.2, 0.2 }, Mixed = { 0.65, 0.35, 0.9 } }

local function rankTxt(i, suffix)
	return (RANK_COL[i] or "|cffaaaaaa") .. "#" .. i .. "|r" .. (suffix or "")
end

-- guild names in their faction's colour
local function facName(g, fac, mine)
	if mine then return "|cffffd100" .. g .. "|r" end
	return (FAC_COL[fac] or "|cffdddddd") .. g .. "|r"
end

local KILL_SPEC = { { 150, "LEFT" }, { 58, "RIGHT" }, { 58, "RIGHT" }, { 34, "RIGHT" }, { 62, "RIGHT" }, { 58, "RIGHT" }, { 104, "LEFT" } }
local LB_SPEC = { { 28, "RIGHT" }, { 14, "CENTER" }, { 176, "LEFT" }, { 86, "LEFT" }, { 50, "RIGHT" }, { 70, "RIGHT" }, { 104, "RIGHT" } }
local LB_SPEC_ALL = { { 28, "RIGHT" }, { 14, "CENTER" }, { 120, "LEFT" }, { 76, "LEFT" }, { 70, "LEFT" }, { 40, "RIGHT" }, { 70, "RIGHT" }, { 100, "RIGHT" } }

-- the ranked leaderboard for one boss or one instance's clears, every
-- time compared with your guild's ("1:38.6 faster" / "3:51.1 slower")
local function boardRows(rows, realm, faction, kind, key, myGuild)
	local B = W.Board
	local list = B:Board(realm, UI.RkKind(kind), key, faction)
	if getn(list) == 0 then
		if UI.rk.era == "post" then
			tinsert(rows, row(C_DIM .. W.LF("No times since %s yet (%s). Switch to All times at the top.", W.L(W.Data.SCALING.short), W.L(W.Data.SCALING.name)) .. "|r"))
			return
		end
		UI.Para(rows, "No times yet. Yours show up when you get one,\nor when the raid times arrive from the master feed.", C_DIM)
		return
	end
	local home = B.Realm()
	local mine = myGuild and B:GuildBest(home, UI.RkKind(kind), key, myGuild)
	local best = list[1][2].t
	local allRealms = (realm == B.ALL)
	local spec = allRealms and LB_SPEC_ALL or LB_SPEC
	if allRealms then
		colHead(rows, spec, { "#", "", "Guild", "Realm", "Date", "Raid", "Time", "vs your guild" })
	else
		colHead(rows, spec, { "#", "", "Guild", "Date", "Raid", "Time", "vs your guild" })
	end
	for i = 1, getn(list) do
		local g, rec, rlm = list[i][1], list[i][2], list[i][3]
		local isMine = (g == myGuild and rlm == home)
		local cmp = ""
		if isMine then
			cmp = "|cffffd100your guild|r"
		elseif mine then
			local d = rec.t - mine.t
			cmp = (d < 0) and ("|cffff5555" .. W.LF("%s faster", B.Fmt(-d)) .. "|r") or ("|cff33ff33" .. W.LF("%s slower", B.Fmt(d)) .. "|r")
		elseif i > 1 then
			cmp = C_DIM .. "+" .. B.Fmt(rec.t - best) .. "|r"
		end
		local vals = { rankTxt(i), facTag(rec.f), facName(g, rec.f, isMine) }
		if allRealms then tinsert(vals, C_DIM .. rlm .. "|r") end
		tinsert(vals, C_DIM .. B.Date(rec.d) .. "|r" .. UI.PreMark(rec))
		tinsert(vals, (rec.n and rec.n > 0) and (C_DIM .. rec.n .. "|r") or "")
		tinsert(vals, C_TIME .. B.Fmt(rec.t) .. "|r")
		tinsert(vals, cmp)
		local c = FAC_BAR[rec.f] or { 0.5, 0.5, 0.5 }
		tinsert(rows, cells(spec, vals,
			{ sel = isMine, bar = best / rec.t, ba = 0.16, cr = c[1], cg = c[2], cb = c[3], tipTitle = g,
			  tip = rec.chron and {
			          W.LF("|cffffd100From Chronicle|r (chronicleclassic.com) - %s", B.Date(rec.d)),
			          W.LF("Realm: %s   Faction: %s", B.RealmLabel(rlm), W.L(rec.f or "?")) .. ((rec.f == "Mixed") and (" " .. W.L("(cross-faction raid)")) or ""),
			          "|cff33ff33Click: open this raid - every boss kill, wipes, and the Chronicle link|r",
			          UI.PreTip(rec),
			      } or {
			          W.LF("Recorded %s", B.Date(rec.d)) .. (rec.by and (" " .. W.LF("by %s", rec.by)) or "") .. "   " .. W.LF("Realm: %s", rlm or "?"),
			          rec.net and "Shared by a WhoDidIt user (self-reported)" or "Recorded by your WhoDidIt",
			          "|cff888888Click: what's known about this time|r",
			          UI.PreTip(rec),
			      },
			  click = function()
				UI.rk.log = { slug = rec.slug, guild = g, realm = rlm, rec = rec, kind = kind, key = key }
				UI:Refresh()
			  end }))
	end
end

-- "your best" / "your guild" rows above a leaderboard
local PIN_SPEC = { { 180, "LEFT" }, { 70, "RIGHT" }, { 80, "LEFT" }, { 222, "LEFT" } }

local function pinRows(rows, realm, faction, kind, key, guild)
	local B = W.Board
	local mine = B:MyBest(kind, key)
	tinsert(rows, cells(PIN_SPEC, {
		C_YOU .. W.L((kind == "kills") and "Your best kill" or "Your best clear") .. "|r",
		mine and (C_TIME .. B.Fmt(mine.t) .. "|r" .. UI.PreMark(mine)) or (C_DIM .. "-|r"),
		"",
		mine and (C_DIM .. B.Date(mine.d) .. ((mine.g and mine.g ~= "") and ("  " .. W.LF("with %s", mine.g)) or "") .. "|r") or (C_DIM .. W.L("none yet") .. "|r"),
	}, mine and mine.slug and {
		tipTitle = "Your best", tip = { "Click: open that raid" },
		click = function() UI.rk.log = { slug = mine.slug, guild = mine.g or "?", realm = B.Realm(), rec = mine, kind = kind, key = key }; UI:Refresh() end } or nil))
	if guild then
		local ek = UI.RkKind(kind)
		local g = B:GuildBest(realm, ek, key, guild)
		local rank, of = B:Rank(realm, ek, key, guild, faction)
		local top = B:Board(realm, ek, key, faction)[1]
		local note = ""
		if g and top and top[2] ~= g then
			note = "|cffff7777" .. W.LF("%s behind", B.Fmt(g.t - top[2].t)) .. "|r " .. facName(top[1], top[2].f)
		elseif g and rank == 1 then
			note = "|cffffd100fastest on the board|r"
		end
		tinsert(rows, cells(PIN_SPEC, {
			C_GUILD .. guild .. "|r",
			g and (C_TIME .. B.Fmt(g.t) .. "|r" .. UI.PreMark(g)) or (C_DIM .. "-|r"),
			rank and (rankTxt(rank) .. C_DIM .. " " .. W.LF("of %s", of) .. "|r") or (g and (C_DIM .. B.Realm() .. "|r") or ""),
			g and note or (C_DIM .. W.L((kind == "kills") and "no kill yet" or "no clear yet") .. "|r"),
		}, g and {
			tipTitle = guild, tip = { "Click: open the raid this time came from" },
			click = function() UI.rk.log = { slug = g.slug, guild = guild, realm = B.Realm(), rec = g, kind = kind, key = key }; UI:Refresh() end } or nil))
	end
end

-- "Rival watch": who recently beat our times here (click one to taunt the raid with it)
local function rivalRows(rows, zone, kind, key)
	local B = W.Board
	if not B.Rivals then return end
	local list = B:Rivals(zone, kind, key)
	head(rows, W.L("Rival watch") .. "  " .. C_DIM .. W.L("(beat our time in the last 3 weeks - click one to post a taunt)") .. "|r")
	if getn(list) == 0 then
		tinsert(rows, row(C_DIM .. "Nobody has beaten our times here recently. New Chronicle times are checked every minute.|r"))
		return
	end
	for i = 1, getn(list) do
		local e = list[i]
		local who = facName(e.g, nil) .. ((e.realm ~= B.Realm()) and (C_DIM .. W.LF(" of %s", B.RealmLabel(e.realm)) .. "|r") or "")
		local what = (e.kind == "clears") and W.L("the clear") or e.key
		tinsert(rows, row(who .. "  |cffdddddd" .. what .. "|r  " .. C_TIME .. B.Fmt(e.t) .. "|r  " .. C_DIM .. W.L("vs our") .. "|r " .. C_GUILD .. B.Fmt(e.cur or e.ours) .. "|r",
			C_DIM .. B.Ago(e.d) .. "|r  |cffffd100" .. W.L("taunt >") .. "|r",
			{ tipTitle = "Rival watch", tip = { B:RivalText(e), " ", W.LF("Click: see it in your chat.  Ctrl-click: post it with a taunt to %s.", W.Shout:ChannelLabel()) },
			  click = function() B:PostRivals(zone, { e }, (not IsControlKeyDown()) and "SELF" or nil) end }))
	end
end

function UI:RankNavRows(realm)
	local B = W.Board
	local rows = {}
	local guild = B.MyGuild()
	local run = B:CurrentRun()
	local zones = B:Zones()
	local home = B.Realm()
	for i = 1, getn(zones) do
		local zone = zones[i]
		local me = B:MyBest("clears", zone)
		local ck = UI.RkKind("clears")
		local g = guild and B:GuildBest(home, ck, zone, guild)
		local top = B:Board(realm, ck, zone, "All")[1]
		local rank, of
		if g then rank, of = B:Rank(realm, ck, zone, guild, "All") end
		local right = ""
		if run and run.zone == zone then
			right = "|cff33ccffrun|r"
		elseif rank then
			right = rankTxt(rank, "|cff777777/" .. of .. "|r")
		end
		local nRivals = B.Rivals and getn(B:Rivals(zone)) or 0
		if nRivals > 0 then right = "|cffff5555! |r" .. right end
		local line2
		if g then
			line2 = "|cff33ff33" .. B.Fmt(g.t) .. "|r" .. UI.PreMark(g)
			if top and top[2] ~= g then line2 = line2 .. "  |cff888888#1 " .. B.Fmt(top[2].t) .. "|r" .. UI.PreMark(top[2]) end
		elseif top then
			line2 = "|cff888888#1 " .. B.Fmt(top[2].t) .. "|r" .. UI.PreMark(top[2]) .. "  |cff888888" .. top[1] .. "|r"
		else
			line2 = "|cff555555" .. W.L("no times yet") .. "|r"
		end
		tinsert(rows, row("|cffffffff" .. instTitle(zone) .. "|r\n" .. line2, right,
			{ sel = (UI.rk.inst == zone), art = UI.ZoneArt(zone),
			  bar = (g and top) and (top[2].t / g.t) or nil, ba = 0.28, cr = 0.15, cg = 0.75, cb = 0.3,
			  tipTitle = instTitle(zone),
			  tip = {
			      W.LF("Your guild: %s", g and (B.Fmt(g.t) .. (rank and ("  #" .. rank .. " " .. W.LF("of %s", of)) or ("  (" .. W.LF("on %s", home) .. ")"))) or W.L("no clear yet")),
			      W.LF("You: %s", me and B.Fmt(me.t) or W.L("no clear yet")),
			      "#1: " .. (top and (B.Fmt(top[2].t) .. "  " .. top[1]) or "-"),
			      (nRivals > 0) and ("|cffff5555! " .. W.LF((nRivals == 1) and "%s recent time beat ours here - see Rival watch" or "%s recent times beat ours here - see Rival watch", nRivals) .. "|r") or " ",
			      "|cff888888The green bar is how close your guild is to #1.|r",
			  },
			  click = function() UI.rk.inst = zone; UI.rk.boss = nil; UI.rk.log = nil; UI:Refresh() end }))
	end
	return rows
end

function UI:RankKillRows(realm, faction, zone)
	local B = W.Board
	local rows = {}
	local guild = B.MyGuild()
	local spec = KILL_SPEC
	colHead(rows, spec, { "Boss", "You", "Guild", "Rank", "Gap to #1", "#1", "Held by" })
	local bosses = instBosses(zone)
	for i = 1, getn(bosses) do
		local enc = bosses[i]
		local kk = UI.RkKind("kills")
		local top = B:Board(realm, kk, enc, faction)[1]
		local mine = B:MyBest("kills", enc)
		local g = guild and B:GuildBest(realm, kk, enc, guild)
		local rank = g and B:Rank(realm, kk, enc, guild, faction)
		local gap = ""
		if g and top and top[2] ~= g then
			gap = "|cffff7777+" .. B.Fmt(g.t - top[2].t) .. "|r"
		elseif g and rank == 1 then
			gap = "|cffffd100fastest|r"
		end
		local beaten = B.Rivals and B:Rivals(nil, "kills", enc)[1]
		tinsert(rows, cells(spec, {
				(beaten and "|cffff5555! |r" or "") .. "|cffffffff" .. enc .. "|r",
				mine and (C_YOU .. B.Fmt(mine.t) .. "|r" .. UI.PreMark(mine)) or (C_DIM .. "-|r"),
				g and (C_GUILD .. B.Fmt(g.t) .. "|r" .. UI.PreMark(g)) or (C_DIM .. "-|r"),
				rank and rankTxt(rank) or "",
				gap,
				top and (C_TIME .. B.Fmt(top[2].t) .. "|r" .. UI.PreMark(top[2])) or (C_DIM .. "-|r"),
				top and facName(top[1], top[2].f, top[1] == guild and top[3] == B.Realm()) or "",
			},
			{ click = function()
				-- Shift-click: straight to the #1's raid
				if IsShiftKeyDown() and top then
					UI.rk.log = { slug = top[2].slug, guild = top[1], realm = top[3], rec = top[2], kind = "kills", key = enc }
				else
					UI.rk.boss = enc
				end
				UI:Refresh()
			  end,
			  bar = (g and top) and (top[2].t / g.t) or nil, ba = 0.2, cr = 0.15, cg = 0.75, cb = 0.3,
			  tip = { "you = your best kill (WhoDidIt or Chronicle)",
			          "guild = your guild's best, its rank and how far behind #1 it is",
			          W.LF("#1 = the fastest guild (%s, %s)", W.L(realm), W.L(faction)),
			          beaten and ("|cffff5555! " .. B:RivalText(beaten) .. "|r") or " ",
			          W.LF("|cffff9933*|r = set before %s", W.L(W.Data.SCALING.name)),
			          "|cff888888Click: the full leaderboard (click a guild there to open its raid)|r",
			          "|cff888888Shift-click: open the #1 guild's raid|r" },
			  tipTitle = enc }))
	end
	rivalRows(rows, zone)
	return rows
end

function UI:RankBossRows(realm, faction, enc)
	local B = W.Board
	local rows = {}
	local guild = B.MyGuild()
	tinsert(rows, row("|cffffd100<< Back to all bosses|r", nil, { head = true, click = function() UI.rk.boss = nil; UI.rk.log = nil; UI:Refresh() end }))
	head(rows, W.LF("%s on %s", enc, W.L(realm)) .. "  |cff888888(" .. W.L(faction) .. ")|r")
	pinRows(rows, realm, faction, "kills", enc, guild)
	head(rows, "Leaderboard")
	boardRows(rows, realm, faction, "kills", enc, guild)
	rivalRows(rows, nil, "kills", enc)
	return rows
end

function UI:RankClearRows(realm, faction, zone)
	local B = W.Board
	local rows = {}
	local guild = B.MyGuild()
	local need = W.Data.clears[zone] or {}
	head(rows, W.LF("Full clears of %s", instTitle(zone)))
	pinRows(rows, realm, faction, "clears", zone, guild)
	local run = B:CurrentRun()
	if run and run.zone == zone then
		local done = 0
		for i = 1, getn(need) do if run.kills[need[i]] then done = done + 1 end end
		tinsert(rows, cells(PIN_SPEC, {
			"|cff33ccffRun in progress|r",
			C_TIME .. B.Fmt(time() - run.start) .. "|r",
			C_TIME .. done .. "|r" .. C_DIM .. " / " .. getn(need) .. "|r",
			C_DIM .. "bosses down so far|r",
		}))
	end
	head(rows, "Leaderboard")
	boardRows(rows, realm, faction, "clears", zone, guild)
	head(rows, "Counts as a full clear")
	local parts = {}
	for i = 1, getn(need) do
		local killed = run and run.zone == zone and run.kills[need[i]]
		tinsert(parts, (killed and "|cff33ff33" or "|cffaaaaaa") .. need[i] .. "|r")
	end
	local line = {}
	for i = 1, getn(parts) do
		tinsert(line, parts[i])
		if getn(line) == 4 or i == getn(parts) then
			tinsert(rows, row(table.concat(line, ", ")))
			line = {}
		end
	end
	rivalRows(rows, nil, "clears", zone)
	return rows
end

-- one guild's raid: every boss kill from its Chronicle log, against our times
local LOG_SPEC = { { 20, "RIGHT" }, { 168, "LEFT" }, { 64, "RIGHT" }, { 66, "RIGHT" }, { 40, "RIGHT" }, { 100, "RIGHT" }, { 70, "RIGHT" } }

local function clock(secs)
	if not secs then return "-" end
	secs = floor(secs)
	if secs >= 3600 then return string.format("%d:%02d:%02d", floor(secs / 3600), floor(math.mod(secs, 3600) / 60), math.mod(secs, 60)) end
	return string.format("%d:%02d", floor(secs / 60), math.mod(secs, 60))
end

-- who was in a raid, and one of: damage, healing, deaths (the download has this for the top raids)
function UI:RaidStatRows(rows, slug)
	local st = W.Board:RaidStats(slug)
	if not st then
		if slug then tinsert(rows, row(C_DIM .. W.L("Player details are in the download for each board's top raids. The rest is on Chronicle.") .. "|r")) end
		return
	end
	if UI.rk.statFor ~= slug then UI.rk.statFor, UI.rk.statBoss = slug, nil end   -- (a boss picked in another raid)
	local view = UI.rk.stat or "d"
	local LABEL = { d = "Damage", h = "Healing", x = "Deaths" }
	local function pick()
		if not UI.statMenu then UI.statMenu = CreateFrame("Frame", "WhoDidItStatMenu", UIParent, "UIDropDownMenuTemplate") end
		UIDropDownMenu_Initialize(UI.statMenu, function()
			for _, k in ipairs({ "d", "h", "x" }) do
				local key = k
				UIDropDownMenu_AddButton({ text = W.L(LABEL[k]), checked = (view == k), func = function() UI.rk.stat = key; UI:Refresh() end })
			end
		end, "MENU")
		ToggleDropDownMenu(1, nil, UI.statMenu, "cursor")
	end
	tinsert(rows, row("|cffffd100" .. W.L("Players") .. "|r  " .. C_DIM .. "(" .. W.L("the whole raid, trash included; pets not counted") .. ")|r",
		"|cffffd100" .. W.L(LABEL[view]) .. "  v|r", { head = true, click = pick, tipTitle = LABEL[view], tip = { "Click to choose what to show" } }))
	local CL = W.Runs and W.Runs.CLASS_OF or {}
	if view == "x" then
		local class = {}
		for i = 1, getn(st.players) do class[st.players[i].n] = CL[st.players[i].c] end
		local DSPEC = { { 170, "LEFT" }, { 44, "RIGHT" }, { 130, "LEFT" }, { 200, "LEFT" } }
		if getn(st.deaths) == 0 then tinsert(rows, row(C_DIM .. W.L("none yet") .. "|r")) return end
		colHead(rows, DSPEC, { "Boss", "Time", "Player", "Killed by" })
		for i = 1, getn(st.deaths) do
			local d = st.deaths[i]
			if not UI.rk.statBoss or d.boss == UI.rk.statBoss then
			tinsert(rows, cells(DSPEC, { "|cffdddddd" .. d.boss .. "|r", C_DIM .. clock(d.at) .. "|r", W.CName(d.n, class[d.n]), "|cffff7777" .. d.by .. "|r" }))
			end
		end
		return
	end
	local list = {}
	for i = 1, getn(st.players) do tinsert(list, st.players[i]) end
	table.sort(list, function(a, b) return a[view] > b[view] end)
	local top = (list[1] and list[1][view] > 0) and list[1][view] or 1
	local PSPEC = { { 20, "RIGHT" }, { 170, "LEFT" }, { 90, "RIGHT" }, { 60, "RIGHT" } }
	colHead(rows, PSPEC, { "#", "Player", LABEL[view], "%" })
	local total = 0
	for i = 1, getn(list) do total = total + math.max(0, list[i][view]) end
	for i = 1, getn(list) do
		local p, v = list[i], list[i][view]
		tinsert(rows, cells(PSPEC, { C_DIM .. i .. ".|r", W.CName(p.n, CL[p.c]), C_TIME .. FmtNum(v) .. "|r",
			C_DIM .. ((total > 0) and floor(v / total * 100 + 0.5) or 0) .. "%|r" }, { bar = math.max(0, v) / top, ba = 0.2, cr = 0.2, cg = 0.6, cb = 1 }))
	end
end

function UI:RankLogRows()
	local B = W.Board
	local L = UI.rk.log
	local rec = L.rec or {}
	local rows = {}
	local back = UI.rk.boss and W.LF("<< Back to the %s leaderboard", UI.rk.boss) or W.L("<< Back to the leaderboard")
	tinsert(rows, row("|cffffd100" .. back .. "|r", nil, { head = true, click = function() UI.rk.log = nil; UI:Refresh() end }))
	local log = B:Log(L.slug)
	local guild = B.MyGuild()
	local home = B.Realm()
	local mine = (L.guild == guild and L.realm == home)
	local zone = (log and log.zone) or B:KeyZone(L.kind, L.key) or UI.rk.inst

	head(rows, facName(L.guild, rec.f, mine) .. "  |cffffffff" .. instTitle(zone) .. "|r  " .. C_DIM .. B.Date(rec.d) .. "|r")
	tinsert(rows, row("Realm", "|cffcc99ff" .. B.RealmLabel(L.realm) .. "|r"))
	tinsert(rows, row("Faction  /  raid size", "|cffffffff" .. W.L(rec.f or "?") .. "|r" .. C_DIM .. "  /  |r" .. C_TIME .. W.LF("%s|r players", (log and log.n) or rec.n or "?")))
	local place, of = B:Place(L.realm, L.kind, L.key, rec.t or 0)
	tinsert(rows, row((L.kind == "clears") and "Full clear" or W.LF("%s kill", L.key),
		C_TIME .. B.Fmt(rec.t) .. "|r  " .. rankTxt(place) .. C_DIM .. " " .. W.LF("of %s on %s", of, L.realm) .. "|r"))
	if L.slug then
		local url = B.LogURL(L.slug)
		tinsert(rows, row(W.L("Chronicle log") .. "  " .. C_DIM .. url .. "|r", "|cffffd100copy link  >|r",
			{ tipTitle = "Chronicle log", tip = { "Opens a box with the link selected: press Ctrl+C, then paste it in your browser." },
			  click = function() W:CopyLink(W.LF("Chronicle log for %s", L.guild), url) end }))
	end

	UI:RaidStatRows(rows, L.slug)
	if not log then
		head(rows, "Boss kills in this raid")
		if L.slug then
			if B.chronFeed and B.master and B:AskLog(L.slug) then
				tinsert(rows, row(C_DIM .. W.LF("Asked %s for this raid's boss list - it appears here in a few seconds.", B.master.name) .. "|r"))
			elseif B.chronFeed then
				tinsert(rows, row(C_DIM .. W.LF("This raid's boss list comes from %s - open it again while they're online.", B.chronFrom or W.L("the master")) .. "|r"))
			else
				tinsert(rows, row(C_DIM .. "This raid's boss list isn't here yet. It's asked for from the master feed while the master is online.|r"))
			end
		else
			tinsert(rows, row(C_DIM .. (rec.net and (W.L("Shared by a WhoDidIt user") .. (rec.by and (" (" .. rec.by .. ")") or "") .. W.L(" - there's no Chronicle log for it."))
				or W.L("Recorded by your WhoDidIt - there's no Chronicle log for it.")) .. "|r"))
		end
		return rows
	end

	local total, wipes = 0, 0
	for i = 1, getn(log.kills) do wipes = wipes + (log.kills[i].w or 0) end
	local last = log.kills[getn(log.kills)]
	head(rows, W.L("Boss kills in this raid") .. "  " .. C_DIM .. "(" .. W.LF("%s kills", getn(log.kills)) .. ((wipes > 0) and (", " .. W.LF("%s wipes", wipes)) or "")
		.. ((last and last.a) and (", " .. W.LF("%s start to last kill", clock(last.a))) or "") .. W.L(" - click a boss for its deaths") .. ")|r")
	colHead(rows, LOG_SPEC, { "#", "Boss", "Kill", "Into raid", "Wipes", mine and "vs our best" or "vs our guild", "Rank" })
	for i = 1, getn(log.kills) do
		local k = log.kills[i]
		local ours = guild and B:GuildBest(home, "kills", k.n, guild)
		local cmp = C_DIM .. "-|r"
		if ours and k.s then
			local d = k.s - ours.t
			if math.abs(d) < 0.05 then cmp = "|cffffd100our best|r"
			elseif d < 0 then cmp = "|cffff7777" .. W.LF("%s faster", B.Fmt(-d)) .. "|r"
			else cmp = C_GUILD .. W.LF("%s slower", B.Fmt(d)) .. "|r" end
		end
		local kp, kof = B:Place(log.realm or L.realm, "kills", k.n, k.s or 0)
		local isKey = (L.kind == "kills" and k.n == L.key)
		local boss = k.n
		tinsert(rows, cells(LOG_SPEC,
			{ C_DIM .. i .. ".|r", (isKey and "|cffffd100" or "|cffffffff") .. k.n .. "|r", C_TIME .. B.Fmt(k.s) .. "|r",
			  k.a and (C_DIM .. clock(k.a) .. "|r") or (C_DIM .. "-|r"),
			  (k.w and k.w > 0) and ("|cffff7777" .. k.w .. "|r") or (C_DIM .. "-|r"),
			  cmp, rankTxt(kp) .. C_DIM .. "/" .. kof .. "|r" },
			{ sel = isKey, tipTitle = k.n,
			  tip = { W.LF("Killed in %s", B.Fmt(k.s)) .. (k.a and (", " .. W.LF("%s into the raid", clock(k.a))) or "")
			            .. ((k.w and k.w > 0) and (" " .. W.LF((k.w == 1) and "after %s wipe" or "after %s wipes", k.w)) or ""),
			          ours and W.LF("Our guild's best: %s", B.Fmt(ours.t)) or "Our guild has no kill yet",
			          W.LF("That time would be #%s of %s on %s", kp, kof, log.realm or L.realm),
			          "|cff888888Click: deaths on this boss.  Shift-click: its leaderboard|r" },
			  click = function()
				  -- stays in this raid: its deaths on that boss. Shift-click: the boss's leaderboard
				  if IsShiftKeyDown() then UI.rk.log = nil; UI.rk.boss = boss
				  else UI.rk.stat = "x"; UI.rk.statBoss = (UI.rk.statBoss ~= boss) and boss or nil end
				  UI:Refresh()
			  end }))
	end
	return rows
end

function UI:RefreshRankings()
	if UI.rk.five and W.Runs then return UI:RefreshRuns() end
	local B = W.Board
	local realm, faction = rkRealm(), rkFaction()
	UI.rankButtons[1]:SetText("Kill times")
	UI.rankButtons[2]:SetText("Full clears")
	if not UI.rk.inst then
		UI.rk.inst = B.RunZone(GetRealZoneText()) or W.Data.clearOrder[1]
	end
	local zone = UI.rk.inst
	leftHead:SetText("Instances")
	leftCount:SetText(W.L(realm))
	fightList:SetData(UI:RankNavRows(realm), true)

	UI.rankButtons[3]:SetText(W.LF("Realm: %s", W.L(realm)))
	UI.rankButtons[4]:SetText(W.LF("Faction: %s", W.L(faction)))
	if UI.rk.view == "kills" then
		UI.SkinSelect(UI.rankButtons[1], true); UI.SkinSelect(UI.rankButtons[2], false)
	else
		UI.SkinSelect(UI.rankButtons[2], true); UI.SkinSelect(UI.rankButtons[1], false)
	end

	local guilds = {}
	local all = B:Board(realm, "clears", zone, "All")
	for i = 1, getn(all) do guilds[all[i][1]] = true end
	local bosses = instBosses(zone)
	for i = 1, getn(bosses) do
		all = B:Board(realm, "kills", bosses[i], "All")
		for j = 1, getn(all) do guilds[all[j][1]] = true end
	end
	local ng = 0
	for _ in pairs(guilds) do ng = ng + 1 end

	local c = B.chron
	local chron
	local st = B.SyncStatus and B:SyncStatus()
	if st and st.alive and st.state == "running" and B.CanMaster and B.CanMaster() then
		chron = "|cff66ccffChronicle syncing (see the bar, bottom left)|r"
	elseif c and c.synced and B.chronFeed then
		local mins = floor((time() - c.synced) / 60)
		chron = W.LF("Chronicle via %s (%s)", B.chronFrom or W.L("the master"), mins < 2 and W.L("just synced") or (mins < 120 and W.LF("%s min ago", mins) or W.LF("%s h ago", floor(mins / 60))))
	elseif c and c.synced then
		local mins = floor((time() - c.synced) / 60)
		chron = "Chronicle " .. ((c.status ~= "ok") and ("|cffffd100" .. (c.status or "") .. "|r") or (mins < 2 and W.L("just synced") or W.LF("%s min ago", mins)))
	else
		chron = W.L("|cffff9933Chronicle times: waiting for the master feed|r")
	end
	UI:UpdateSync()
	rTitle:SetText(instTitle(zone) .. "  |cff888888" .. W.L(UI.rk.view == "kills" and "kill times" or "full clears") .. "|r")
	UI.SetHeaderArt(zone)
	rInfo:SetText("|cffaaaaaa" .. W.L(realm) .. "   |   " .. W.L(faction) .. "   |   " .. W.LF("%s guild(s)", ng) .. "   |   " .. chron
		.. "   |   " .. W.LF("sharing %s", W.L(WhoDidItDB.opts.shareBoard and "on" or "off")) .. "|r")
	local guild = B.MyGuild()
	local verdict
	if guild then
		local g = B:GuildBest(realm, "clears", zone, guild)
		if g then
			local rank, of = B:Rank(realm, "clears", zone, guild, "All")
			local top = B:Board(realm, "clears", zone, "All")[1]
			verdict = W.LF("|cff33ff33%s|r best clear |cffffffff%s|r", guild, B.Fmt(g.t)) .. "  "
			if rank then
				verdict = verdict .. rankTxt(rank) .. " " .. ((realm == B.ALL) and W.LF("of %s on all realms", of) or W.LF("of %s on %s", of, realm))
			else
				verdict = verdict .. "|cff888888(" .. W.LF("on %s", B.Realm()) .. ")|r"
			end
			if top and top[2] ~= g then
				verdict = verdict .. "  |cffff7777" .. W.LF("%s behind", B.Fmt(g.t - top[2].t)) .. "|r |cffffffff" .. top[1] .. "|r"
			end
		else
			verdict = W.LF("|cff33ff33%s|r has no full clear recorded here yet.", guild)
		end
	else
		verdict = W.L("You're not in a guild - your own times still count as personal bests.")
	end
	local pbc = B:MyBest("clears", zone)
	verdict = verdict .. "\n" .. W.L("|cff66ccffYour best clear:|r") .. " " .. (pbc and B.Fmt(pbc.t) or W.L("none yet"))
	rVerdict:SetText(verdict)

	local rows
	if UI.rk.log then rows = UI:RankLogRows()
	elseif UI.rk.boss then rows = UI:RankBossRows(realm, faction, UI.rk.boss)
	elseif UI.rk.view == "kills" then rows = UI:RankKillRows(realm, faction, zone)
	else rows = UI:RankClearRows(realm, faction, zone) end
	-- all times (marked * before the raid scaling change), or only the times since
	if not UI.rk.log then
		local S = W.Data.SCALING
		local post = (UI.rk.era == "post")
		local short, sname = W.L(S.short), W.L(S.name)
		tinsert(rows, 1, row(W.L("|cffffd100Times:|r") .. "  " .. (post and ("|cff888888" .. W.L("All times") .. "|r  |cffffffff< " .. W.LF("Since %s", short) .. " >|r")
				or ("|cffffffff< " .. W.L("All times") .. " >|r  |cff888888" .. W.LF("Since %s", short) .. "|r")),
			post and (C_DIM .. W.LF("only since %s", sname) .. "|r") or ("|cffff9933*|r " .. C_DIM .. W.LF("= before %s", sname) .. "|r"),
			{ tipTitle = W.LF("Raid scaling change, %s", short),
			  tip = { W.L(S.what), "Times set before it aren't directly comparable with times since.",
			          " ",
			          "|cffffd100All times|r: every best, the ones from before marked |cffff9933*|r",
			          W.LF("|cffffd100Since %s|r: only times set since the change, ranked on their own", short),
			          " ",
			          "|cff33ff33Click to switch.|r" },
			  click = function() UI.rk.era = (UI.rk.era ~= "post") and "post" or nil; UI:Refresh() end }))
	end
	-- no Chronicle times yet: say what's happening and how the sharing works, on top
	if not B.chron and not UI.rk.log then
		local top = UI:FeedPanel()
		for i = 1, getn(rows) do tinsert(top, rows[i]) end
		rows = top
	end

	hintText:SetText("Click a guild's time to open their raid.  Clears: first combat to the last boss.  |cffff5555!|r = beaten recently.")
	hintText:Show()
	local key = "rk" .. realm .. faction .. zone .. UI.rk.view .. tostring(UI.rk.era) .. tostring(UI.rk.boss) .. (UI.rk.log and (UI.rk.log.guild .. tostring(UI.rk.log.slug)) or "")
	mainList:SetData(rows, key == lastModeKey)
	lastModeKey = key
end

------------------------------------------------------------------ Rankings > 5-mans
-- The same layout as the raids: dungeons on the left (with their loading
-- screens), the fastest groups on the right; click a group for its run.

do   -- (a block: UI.lua is near Lua 5.0's 200 file-level locals)
local RUN_SPEC = { { 24, "RIGHT" }, { 120, "LEFT" }, { 262, "LEFT" }, { 62, "LEFT" }, { 40, "RIGHT" }, { 52, "RIGHT" }, { 56, "RIGHT" } }
local RUN_SPEC_ALL = { { 24, "RIGHT" }, { 112, "LEFT" }, { 196, "LEFT" }, { 66, "LEFT" }, { 62, "LEFT" }, { 36, "RIGHT" }, { 52, "RIGHT" }, { 52, "RIGHT" } }
local MEM_SPEC = { { 20, "RIGHT" }, { 150, "LEFT" }, { 90, "LEFT" }, { 300, "LEFT" } }
local SPLIT_SPEC = { { 20, "RIGHT" }, { 230, "LEFT" }, { 70, "RIGHT" }, { 70, "RIGHT" }, { 130, "RIGHT" } }
local MINE_SPEC = { { 70, "LEFT" }, { 150, "LEFT" }, { 140, "LEFT" }, { 40, "RIGHT" }, { 56, "RIGHT" }, { 80, "RIGHT" } }

-- "Name, Name, Name" in class colours, and the members
local function memText(m)
	local list = W.Runs.Members(m) or {}
	local out = {}
	for i = 1, getn(list) do tinsert(out, W.CName(list[i].n, list[i].c)) end
	return table.concat(out, ", "), list
end

local function className(c)
	c = c or "?"
	return string.upper(string.sub(c, 1, 1)) .. string.lower(string.sub(c, 2))
end

-- the run in progress, if it's in this dungeon's zone
local function inProgress(dg)
	local r = W.Runs:Current()
	if r and r.zone and string.find(dg.title, r.zone, 1, true) then return r end
end

local function openRun(key, gk, rec, rlm)
	UI.rk.run = { key = key, gk = gk, rec = rec, realm = rlm }
	UI.rk.web = nil
	UI:Refresh()
end

function UI:RunNavRows(realm)
	local R, D = W.Runs, W.Data
	local rows = {}
	for i = 1, getn(D.DUNGEONS) do
		local dg = D.DUNGEONS[i]
		local key = dg.key
		local list = R:Board(realm, key, "All")
		local top = list[1]
		local mine = R:MyBest(key)
		local right = ""
		if inProgress(dg) then
			right = "|cff33ccffrun|r"
		elseif mine then
			local place, of = R:Place(realm, key, mine.t)
			right = rankTxt(place, "|cff777777/" .. of .. "|r")
		elseif getn(list) > 0 then
			right = "|cff777777" .. getn(list) .. "|r"
		end
		local line2
		if mine then
			line2 = C_GUILD .. R.Fmt(mine.t) .. "|r"
			if top and top[2].t < mine.t then line2 = line2 .. "  |cff888888#1 " .. R.Fmt(top[2].t) .. "|r" end
		elseif top then
			line2 = "|cff888888#1 " .. R.Fmt(top[2].t) .. "  " .. top[2].g .. "|r"
		else
			line2 = "|cff555555" .. W.L("no runs yet") .. "|r"
		end
		tinsert(rows, row("|cffffffff" .. dg.title .. "|r\n" .. line2, right,
			{ sel = (UI.rk.dg == key), art = UI.ZoneArt("5:" .. key),
			  bar = (mine and top) and (top[2].t / mine.t) or nil, ba = 0.28, cr = 0.15, cg = 0.75, cb = 0.3,
			  tipTitle = dg.title,
			  tip = {
			      W.LF("You: %s", mine and (R.Fmt(mine.t) .. "  " .. W.LF("with %s", mine.g)) or W.L("no run yet")),
			      "#1: " .. (top and (R.Fmt(top[2].t) .. "  " .. top[2].g) or "-"),
			      W.LF("Groups on the board: %s", getn(list)),
			      W.LF("|cff888888Ends when %s dies.|r", table.concat(dg.final, W.L(" or "))),
			  },
			  click = function() UI.rk.dg = key; UI.rk.run = nil; UI.rk.web = nil; UI.rk.fv = nil; UI:Refresh() end }))
	end
	return rows
end

-- the leaderboard of one dungeon
function UI:RunBoardRows(realm, faction, key)
	local R, D = W.Runs, W.Data
	local dg = D.DUNGEON[key]
	local rows = {}
	local mine = R:MyBest(key)
	tinsert(rows, cells(PIN_SPEC, {
		C_YOU .. "Your best run|r",
		mine and (C_TIME .. R.Fmt(mine.t) .. "|r") or (C_DIM .. "-|r"),
		mine and (rankTxt((R:Place(realm, key, mine.t))) .. C_DIM .. " " .. W.LF("of %s", getn(R:Board(realm, key, "All"))) .. "|r") or "",
		mine and (C_DIM .. W.Board.Date(mine.d) .. "  " .. W.LF("with %s", "|r|cffffd100" .. mine.g) .. "|r") or (C_DIM .. W.L("none yet") .. "|r"),
	}, mine and { tipTitle = "Your best run", tip = { "Click: open that run" },
		click = function() openRun(key, mine.gk, mine, mine.realm or realm) end } or nil))
	local r = inProgress(dg)
	if r then
		local down = 0
		for i = 1, getn(dg.bosses) do if r.k[dg.bosses[i]] then down = down + 1 end end
		tinsert(rows, cells(PIN_SPEC, {
			"|cff33ccffRun in progress|r",
			C_TIME .. R.Fmt(time() - r.at) .. "|r",
			C_TIME .. down .. "|r" .. C_DIM .. " / " .. getn(dg.bosses) .. "|r",
			C_DIM .. W.LF((r.x == 1) and "bosses down, %s death" or "bosses down, %s deaths", r.x or 0) .. "|r",
		}))
	end
	head(rows, "Fastest groups")
	local list = R:Board(realm, key, faction)
	if getn(list) == 0 then
		UI.Para(rows, W.LF("No runs yet. A run counts from the first pull after zoning in to %s,\nfor groups of up to %s. Runs arrive from WhoDidIt users on the realm as they finish.", table.concat(dg.final, W.L(" or ")), dg.max or D.GROUP_MAX), C_DIM)
	else
		local all = (realm == W.Board.ALL)
		local spec = all and RUN_SPEC_ALL or RUN_SPEC
		if all then
			colHead(rows, spec, { "#", "Group", "Members", "Realm", "Date", "Dth", "Time", "vs #1" })
		else
			colHead(rows, spec, { "#", "Group", "Members", "Date", "Deaths", "Time", "vs #1" })
		end
		local best = list[1][2].t
		for i = 1, getn(list) do
			local gk, rec, rlm = list[i][1], list[i][2], list[i][3]
			local isMine = R.HasMember(rec)
			local mt = memText(rec.m)
			local vals = { rankTxt(i), (isMine and "|cffffd100" or ((rec.f == "Horde") and "|cffff7777" or "|cff77aaff")) .. rec.g .. "|r", mt }
			if all then tinsert(vals, C_DIM .. rlm .. "|r") end
			tinsert(vals, C_DIM .. W.Board.Date(rec.d) .. "|r")
			tinsert(vals, ((rec.x or 0) > 0) and ("|cffff7777" .. rec.x .. "|r") or (C_DIM .. "0|r"))
			tinsert(vals, C_TIME .. R.Fmt(rec.t) .. "|r")
			tinsert(vals, (i > 1) and (C_DIM .. "+" .. R.Fmt(rec.t - best) .. "|r") or "|cffffd100fastest|r")
			tinsert(rows, cells(spec, vals,
				{ sel = isMine, bar = best / rec.t, ba = 0.16, cr = 0.2, cg = 0.6, cb = 1, tipTitle = rec.g,
				  tip = { mt, " ",
				          W.LF((rec.x == 1) and "%s on %s, %s death, %s players" or "%s on %s, %s deaths, %s players", R.Fmt(rec.t), W.Board.Date(rec.d), rec.x or 0, rec.n or "?"),
				          rec.net and W.LF("Shared by %s (self-reported)", rec.by or W.L("a WhoDidIt user")) or "Recorded by your WhoDidIt",
				          "|cff33ff33Click: the whole run - members, boss splits, deaths|r" },
				  click = function() openRun(key, gk, rec, rlm) end }))
		end
	end
	head(rows, W.L("Bosses") .. "  " .. C_DIM .. W.LF("(the run ends when %s dies)", table.concat(dg.final, W.L(" or "))) .. "|r")
	local line = {}
	for i = 1, getn(dg.bosses) do
		local b = dg.bosses[i]
		local isFinal = D.DUNGEON_FINAL[b] == key
		local killed = r and r.k[b]
		tinsert(line, (isFinal and "|cffffd100" or (killed and "|cff33ff33" or "|cffaaaaaa")) .. b .. "|r")
		if getn(line) == 4 or i == getn(dg.bosses) then
			tinsert(rows, row(table.concat(line, ", ")))
			line = {}
		end
	end
	return rows
end

-- one run: the group, the time, every boss split
function UI:RunDetailRows()
	local R, D = W.Runs, W.Data
	local run = UI.rk.run
	local rec, key = run.rec, run.key
	local dg = D.DUNGEON[key]
	local rows = {}
	tinsert(rows, row("|cffffd100" .. W.L((UI.rk.fv == "mine") and "<< Back to your runs" or "<< Back to the leaderboard") .. "|r", nil,
		{ head = true, click = function() UI.rk.run = nil; UI:Refresh() end }))
	local isMine = R.HasMember(rec)
	local out = run.gk and R:Withdrawn(run.realm, key, run.gk, rec.t)
	head(rows, (isMine and "|cffffd100" or "|cffffffff") .. rec.g .. "|r  |cffffffff" .. dg.title .. "|r  " .. C_DIM .. W.Board.Date(rec.d) .. "|r")
	local place, of = R:Place(run.realm, key, rec.t)
	tinsert(rows, row(W.L("Time") .. "  " .. C_DIM .. W.LF("(first pull to %s)", table.concat(dg.final, " / ")) .. "|r",
		C_TIME .. R.Fmt(rec.t) .. "|r  " .. (out and ("|cffff7777" .. W.L("withdrawn") .. "|r")
			or (rankTxt(place) .. C_DIM .. " " .. W.LF("of %s on %s", of, run.realm) .. "|r"))))
	tinsert(rows, row("Deaths", ((rec.x or 0) > 0) and ("|cffff7777" .. rec.x .. "|r") or "|cff33ff33none|r"))
	tinsert(rows, row("Realm  /  faction", "|cffcc99ff" .. W.Board.RealmLabel(run.realm) .. "|r" .. C_DIM .. "  /  |r|cffffffff" .. W.L(rec.f or "?") .. "|r"))
	tinsert(rows, row("Recorded", C_DIM .. (rec.net and W.LF("shared by %s (self-reported)", rec.by or W.L("a WhoDidIt user"))
		or W.L("by your WhoDidIt")) .. (rec.priv and W.L(" - kept on your PC") or "") .. "|r"))
	if isMine and run.gk then
		tinsert(rows, row("Your group", "|cffffd100rename it  >|r",
			{ tipTitle = "Rename this group", tip = { "Renames it on every board and shares its runs again under the new name." },
			  click = function()
				W:Prompt(W.LF("New name for |cffffd100%s|r (2-24 characters)", rec.g), rec.g, function(text)
					if W.Runs:Rename(run.gk, text) then UI.rk.run = nil; UI:Refresh() end
				end)
			  end }))
	end
	-- a time the timer got wrong: a member takes it off the boards (asks first)
	if out then
		tinsert(rows, row("Withdrawn", "|cffff7777" .. W.LF("off the boards since %s, withdrawn by %s", W.Board.Date(out.at), W.L(out.by or "?")) .. "|r"))
	elseif isMine and run.gk then
		tinsert(rows, row("Wrong time?", "|cffff7777withdraw this run  >|r",
			{ tipTitle = "Withdraw this run", tip = { "Takes it off the 5-man boards: yours and those of the WhoDidIt users on your realm.",
				"Only a member of the group can. For a time the timer got wrong.", "Asks first. It can't be undone." },
			  click = function() R:AskWithdraw(run.realm, key, run.gk, rec) end }))
	end

	local _, list = memText(rec.m)
	head(rows, W.L("The group") .. "  " .. C_DIM .. "(" .. W.LF("%s players", getn(list)) .. ")|r")
	for i = 1, getn(list) do
		local p = list[i]
		tinsert(rows, cells(MEM_SPEC, { C_DIM .. i .. ".|r", W.CName(p.n, p.c) .. ((p.n == UnitName("player")) and (C_DIM .. "  " .. W.L("(you)") .. "|r") or ""),
			W.CName(W.L(className(p.c)), p.c), "" }))
	end

	local splits = R.Splits(rec, key)
	head(rows, "Boss splits")
	if getn(splits) == 0 then
		tinsert(rows, row(C_DIM .. "No splits for this run (they stay home when a run's message would be too long).|r"))
		return rows
	end
	-- against your best run here, boss by boss
	local myBest = R:MyBest(key)
	local mySplit = {}
	if myBest and myBest ~= rec then
		local ms = R.Splits(myBest, key)
		for i = 1, getn(ms) do mySplit[ms[i].name] = ms[i].at end
	end
	colHead(rows, SPLIT_SPEC, { "#", "Boss", "Into run", "Since last", next(mySplit) and "vs your best" or "" })
	local prev = 0
	for i = 1, getn(splits) do
		local s = splits[i]
		local cmp = ""
		local mine = mySplit[s.name]
		if mine then
			local d = s.at - mine
			cmp = (d < 0) and ("|cffff7777" .. W.LF("%s faster", R.Fmt(-d)) .. "|r") or (C_GUILD .. W.LF("%s slower", R.Fmt(d)) .. "|r")
		end
		local isFinal = D.DUNGEON_FINAL[s.name] == key
		tinsert(rows, cells(SPLIT_SPEC, { C_DIM .. i .. ".|r", (isFinal and "|cffffd100" or "|cffffffff") .. s.name .. "|r",
			C_TIME .. clock(s.at) .. "|r", C_DIM .. "+" .. clock(s.at - prev) .. "|r", cmp }))
		prev = s.at
	end
	return rows
end

-- every run you've finished, newest first
function UI:MyRunRows(realm)
	local R, D = W.Runs, W.Data
	local rows = {}
	local mine = R:MyRuns()
	head(rows, W.L("Your 5-man runs") .. "  " .. C_DIM .. W.LF("(%s, newest first - click one for its splits)", getn(mine)) .. "|r")
	if getn(mine) == 0 then
		tinsert(rows, row(C_DIM .. "None yet. Finish a level-60 dungeon (to its last boss) and it shows up here.|r"))
		return rows
	end
	colHead(rows, MINE_SPEC, { "Date", "Dungeon", "Group", "Deaths", "Time", "Rank" })
	for i = 1, getn(mine) do
		local e = mine[i]
		local dg = D.DUNGEON[e.k]
		if dg then
			local place, of = R:Place(e.realm or realm, e.k, e.t)
			tinsert(rows, cells(MINE_SPEC, { C_DIM .. W.LDate("%d %b %H:%M", e.d) .. "|r", "|cffffffff" .. dg.title .. "|r", "|cffffd100" .. e.g .. "|r",
				((e.x or 0) > 0) and ("|cffff7777" .. e.x .. "|r") or (C_DIM .. "0|r"), (e.wd and C_DIM or C_TIME) .. R.Fmt(e.t) .. "|r",
				e.wd and ("|cffff7777" .. W.L("withdrawn") .. "|r") or (rankTxt(place) .. C_DIM .. "/" .. of .. "|r") },
				{ sel = (e.k == UI.rk.dg), tipTitle = dg.title, tip = { (memText(e.m)), "|cff888888Click: the whole run|r" },
				  click = function() openRun(e.k, e.gk, e, e.realm or realm) end }))
		end
	end
	return rows
end

-- the master's website export (tools\WhoDidIt-Sync.ps1 writes the status):
--   WDIWEB|1|<exported>|<raid times>|<5-man runs>|<upload: off|ok|error>|<uploaded>|<message>|<site>
function UI:WebRows()
	local rows = {}
	local R = W.Runs
	local st
	if ReadCustomFile then
		local ok, s = pcall(ReadCustomFile, "WhoDidIt_WebStatus.txt")
		if ok and type(s) == "string" and string.sub(s, 1, 7) == "WDIWEB|" then
			local p = {}
			for part in string.gfind((string.gsub(s, "[\r\n]", "")) .. "|", "([^|]*)|") do tinsert(p, part) end
			st = { at = tonumber(p[3]), raids = tonumber(p[4]) or 0, runs = tonumber(p[5]) or 0, up = p[6] or "off",
				upAt = tonumber(p[7]), msg = p[8] or "", site = (p[9] and p[9] ~= "") and p[9] or nil }
		end
	end
	local site = (st and st.site) or "https://www.errorguild.com"
	head(rows, "Website  " .. C_DIM .. "(only on your master characters)|r")
	tinsert(rows, row("Every raid time and 5-man run, as one JSON file the website can show.", nil))
	tinsert(rows, row(C_DIM .. "The sync helper writes it after every sync (every 30 minutes).|r", nil))
	head(rows, "Export")
	if not st then
		tinsert(rows, row("Last export", "|cffff9933none yet|r"))
		tinsert(rows, row(C_DIM .. "It's written with the next sync.|r", nil))
	else
		tinsert(rows, row("Last export", C_TIME .. W.Board.Ago(st.at) .. "|r" .. C_DIM .. "  (" .. date("%d %b %H:%M", st.at or 0) .. ")|r"))
		tinsert(rows, row("In it", C_TIME .. st.raids .. "|r" .. C_DIM .. " raid times,  |r" .. C_TIME .. st.runs .. "|r" .. C_DIM .. " 5-man runs|r"))
	end
	tinsert(rows, row("File", C_DIM .. "WoW\\CustomData\\WhoDidIt_Website.json|r"))
	tinsert(rows, row("Your 5-man boards for it", "|cffffd100write now  >|r",
		{ tipTitle = "5-man runs", tip = { "Your WhoDidIt writes its 5-man boards to CustomData\\WhoDidIt_Runs.txt",
			"5 minutes after they change. The export and the daily download update take",
			"every run, with the members' names. Click to write them now." },
		  click = function() R:WriteFile(); W.Print("5-man boards written to CustomData\\WhoDidIt_Runs.txt - in the export after the next sync.") end }))
	head(rows, "Upload to the website")
	if not st or st.up == "off" then
		tinsert(rows, row("Upload", "|cff888888off|r"))
		tinsert(rows, row(C_DIM .. "When the site is ready: copy tools\\website.example.json to tools\\website.json,|r", nil))
		tinsert(rows, row(C_DIM .. "put in the site's upload address and key, and set \"enabled\": true. The helper uploads after each sync.|r", nil))
	elseif st.up == "ok" then
		tinsert(rows, row("Upload", "|cff33ff33ok|r" .. C_DIM .. "  " .. W.Board.Ago(st.upAt) .. "|r"))
	else
		tinsert(rows, row("Upload", "|cffff7777failed|r" .. C_DIM .. "  " .. W.Board.Ago(st.upAt) .. " - retries next sync|r"))
		if st.msg ~= "" then tinsert(rows, row(C_DIM .. st.msg .. "|r", nil)) end
	end
	tinsert(rows, row("Site  " .. C_DIM .. site .. "|r", "|cffffd100copy link  >|r",
		{ tipTitle = "Website", tip = { "Opens a box with the link selected: press Ctrl+C, then paste it in your browser." },
		  click = function() W:CopyLink("Website", site) end }))
	return rows
end

function UI:RefreshRuns()
	local R, D = W.Runs, W.Data
	local realm, faction = rkRealm(), rkFaction()
	if not D.DUNGEON[UI.rk.dg or ""] then
		-- the dungeon you're in, else the first
		UI.rk.dg = D.DUNGEONS[1].key
		local z = GetRealZoneText() or ""
		for i = 1, getn(D.DUNGEONS) do
			if z ~= "" and string.find(D.DUNGEONS[i].title, z, 1, true) then UI.rk.dg = D.DUNGEONS[i].key break end
		end
	end
	local key = UI.rk.dg
	local dg = D.DUNGEON[key]
	fightList:SetData(UI:RunNavRows(realm), true)

	UI.rankButtons[1]:SetText("Leaderboard")
	UI.rankButtons[2]:SetText("Your runs")
	UI.rankButtons[3]:SetText(W.LF("Realm: %s", W.L(realm)))
	UI.rankButtons[4]:SetText(W.LF("Faction: %s", W.L(faction)))
	UI.SkinSelect(UI.rankButtons[1], UI.rk.fv ~= "mine")
	UI.SkinSelect(UI.rankButtons[2], UI.rk.fv == "mine")
	UI:UpdateSync()

	local list = R:Board(realm, key, faction)
	rTitle:SetText(dg.title .. "  |cff888888" .. W.L((UI.rk.fv == "mine") and "your runs" or "5-man runs") .. "|r")
	UI.SetHeaderArt("5:" .. key)
	rInfo:SetText("|cffaaaaaa" .. W.L(realm) .. "   |   " .. W.L(faction) .. "   |   " .. W.LF("%s group(s)", getn(list)) .. "   |   "
		.. W.LF("sharing 5-man runs %s", W.L((R.On() and WhoDidItDB.opts.shareBoard) and "on" or "|cffff9933off|r")) .. "|r")
	local mine = R:MyBest(key)
	local verdict
	if mine then
		local place, of = R:Place(realm, key, mine.t)
		verdict = W.LF("|cff66ccffYour best:|r |cffffffff%s|r with |cffffd100%s|r", R.Fmt(mine.t), mine.g) .. "  " .. rankTxt(place) .. " " .. W.LF("of %s", of)
		local top = R:Board(realm, key, "All")[1]
		if top and top[2].t < mine.t then verdict = verdict .. "  |cffff7777" .. W.LF("%s behind", R.Fmt(mine.t - top[2].t)) .. "|r |cffffffff" .. top[2].g .. "|r" end
	else
		verdict = W.L("|cff66ccffYour best:|r none yet.")
	end
	verdict = verdict .. "\n|cff888888" .. W.LF("First pull after zoning in to %s, up to %s players.", table.concat(dg.final, " / "), dg.max or D.GROUP_MAX) .. "|r"
	rVerdict:SetText(verdict)

	local rows
	if UI.rk.web then rows = UI:WebRows()
	elseif UI.rk.run then rows = UI:RunDetailRows()
	elseif UI.rk.fv == "mine" then rows = UI:MyRunRows(realm)
	else rows = UI:RunBoardRows(realm, faction, key) end
	hintText:SetText("Click a group for its run.  A run: first pull after zoning in to the last boss.  Name your group when it finishes.")
	hintText:Show()
	local k = "r5" .. realm .. faction .. key .. tostring(UI.rk.fv) .. tostring(UI.rk.web) .. (UI.rk.run and (tostring(UI.rk.run.gk) .. UI.rk.run.key) or "")
	mainList:SetData(rows, k == lastModeKey)
	lastModeKey = k
end
end

------------------------------------------------------------------ Logs view

local function onOff(v) return W.L(v and "|cff33ff33on|r" or "|cff888888off|r") end

function UI:LogNavRows()
	local rows = {}
	local hist = W.Logs.history
	if getn(hist) == 0 then
		tinsert(rows, row("|cff888888Nothing saved yet\nthis session.|r"))
	end
	for i = 1, math.min(12, getn(hist)) do
		local h = hist[i]
		tinsert(rows, row(h[3] .. "\n|cff888888" .. h[1] .. "|r", W.LF("|cffffffff%s|r lines", FmtNum(h[2]))))
	end
	return rows
end

function UI:LogRows()
	local L = W.Logs
	local rows = {}
	if not L:Available() then

		head(rows, "The Chronicle logger didn't load")
		tinsert(rows, row("WhoDidIt has Chronicle's logger (|cffffd100ChronicleCompanion|r) built in - it writes the logs you upload to chronicleclassic.com."))
		tinsert(rows, row(W.LF("Its files are missing or didn't load: %s, then %s.", W.L(W.SYNC_HOWTO), W.L(W.RESTART_HINT))))
		return rows
	end
	local opts = WhoDidItDB.opts
	local file = L:File() or "?"
	local src = L:Source()
	head(rows, "Status")
	tinsert(rows, row("Chronicle logging", L:Enabled() and "|cff33ff33ON|r" or "|cffff5555OFF|r"))
	if src == "builtin" then
		tinsert(rows, row("Logger", W.L("|cff33ff33built into WhoDidIt|r") .. "  |cffffffffv" .. (L:Version() or "?") .. "|r"
			.. (WDI_CHRON_DATE and ("  |cff888888" .. WDI_CHRON_DATE .. "|r") or ""),
			{ tipTitle = "Built-in Chronicle logger", tip = {
				"ChronicleCompanion by Emyrk, from github.com/Emyrk/ChronicleCompanion.",
				"Ships with WhoDidIt at the version the maintainer tested; newer ones come with WhoDidIt updates.",
				(WhoDidItDB.opts.chronUse == true) and "You said yes to logging raids." or "Logs nothing until you say yes (asked in your first raid, or Start logging).",
				W.LF("Commit: %s", string.sub(WDI_CHRON_COMMIT or "?", 1, 7)) } }))
	elseif WDI_CHRON_VERSION then
		tinsert(rows, row("Logger", W.L("|cffffd100ChronicleCompanion addon|r") .. "  |cffffffffv" .. (L:Version() or "?") .. "|r  |cff888888" .. W.LF("built-in v%s takes over after /reload", WDI_CHRON_VERSION) .. "|r"))
	else
		tinsert(rows, row("Logger", W.L("|cffffd100ChronicleCompanion addon|r") .. "  |cffffffffv" .. (L:Version() or "?") .. "|r"))
	end
	tinsert(rows, row("Log file", (L.target and L.cur and ("|cffffd100" .. W.LF("log %d", L.cur.n) .. "|r  ") or "")
		.. "|cffffffff" .. W.L("WoW folder") .. "\\CustomData\\" .. file .. "|r"))
	tinsert(rows, row("Lines logged but not saved yet", "|cffffffff" .. FmtNum(L:Unsaved()) .. "|r"))
	tinsert(rows, row("Saved by WhoDidIt this session",
		W.LF("|cffffffff%s|r lines", FmtNum(L.savedLines)) .. (L.lastSave and ("  |cff888888" .. W.LF("last %s", L.lastSave) .. "|r") or "")))
	tinsert(rows, row("File access (Nampower)", WriteCustomFile and "|cff33ff33ok|r" or "|cffff5555missing - logs can't be written|r"))

	head(rows, W.L("Automatic logging") .. "  |cff888888" .. W.L("(click to switch on / off)") .. "|r")
	local function toggle(label, value, fn, tip)
		tinsert(rows, row(label, onOff(value), { click = function() fn(); UI:Refresh() end, tip = { tip }, tipTitle = label }))
	end
	toggle("Start logging when I enter a raid", L:Setting("autoEnableInRaid"),
		function() L:ToggleSetting("autoEnableInRaid") end, "Chronicle setting.")
	toggle("Start logging when I enter a dungeon", L:Setting("autoEnableInDungeon"),
		function() L:ToggleSetting("autoEnableInDungeon") end, "Chronicle setting.")
	toggle("Save after every combat", L:Setting("autoCombatSave"),
		function() L:ToggleSetting("autoCombatSave") end, "Chronicle setting: writes the log to disk whenever you leave combat.")
	toggle("Start logging when a boss is pulled", opts.chronStartOnPull,
		function() opts.chronStartOnPull = not opts.chronStartOnPull end, "WhoDidIt: a safety net in case logging was off when the boss was pulled.")
	toggle("Save after every boss fight", opts.chronSaveOnFight,
		function() opts.chronSaveOnFight = not opts.chronSaveOnFight end, "WhoDidIt: writes the log to disk after every kill or wipe.")
	toggle("One log file per realm", L:Setting("includeRealmInFilename"),
		function() L:ToggleSetting("includeRealmInFilename") end, "Chronicle setting: adds the realm to the file name.")
	if src == "builtin" then
		toggle("Own numbered file for every raid and 5-man run", opts.chronSplit ~= false,
			function() opts.chronSplit = (opts.chronSplit == false) end,
			"WhoDidIt: raids and 5-mans never mix, and entering a raid tells you its file. Off: everything goes into one file, Chronicle's way.")
	end

	head(rows, "Uploading to Chronicle")
	tinsert(rows, row("1.  After the raid click |cffffd100Stop & save|r (or |cffffd100Save now|r)."))
	tinsert(rows, row("2.  Open |cffffd100chronicleclassic.com|r and click |cffffd100Upload|r."))
	-- (a Log Format left on "WoW Forever" fails with "no realm info found in log (format v22-cleu)")
	tinsert(rows, row("     Server |cffffd100OctoWoW|r, Log Format |cffffd1001.12a · ChronicleCompanion|r, not WoW Forever (it then says |cffffffffUploading as 1.12a-cc-addon|r)."))
	tinsert(rows, row(W.LF("3.  Choose |cffffffffWoW folder\\CustomData\\%s|r.", file)))
	if L:SplitOn() then
		tinsert(rows, row("4.  Every raid and 5-man run has its own numbered file (below), so nothing needs archiving."))
		local recent = L:Recent()
		if table.getn(recent) > 0 then
			head(rows, "Your log files")
			for i = 1, math.min(10, table.getn(recent)) do
				local r = recent[i]
				tinsert(rows, row("|cffffd100" .. string.format("%03d", r.n) .. "|r  " .. (r.zone or "?") .. "  |cff888888" .. W.LDate("%d %b %H:%M", r.at or 0) .. "|r",
					"|cffffffff" .. (r.file or "?") .. "|r  |cff888888" .. W.LF("%s lines", FmtNum(r.lines or 0)) .. "|r"))
			end
		end
	else
		tinsert(rows, row("4.  Before your next lockout, |cffffd100Archive log|r or |cffffd100Delete log|r so raids don't mix."))
	end
	tinsert(rows, row("|cff888888Addons can't reach the internet, so the upload itself is done on the website.|r"))
	return rows
end

function UI:RefreshLogs()
	local L = W.Logs
	leftHead:SetText("Saved this session")
	leftCount:SetText("")
	fightList:SetData(UI:LogNavRows(), true)
	UI.logButtons[1]:SetText(L:Enabled() and "|cffff5555Stop & save|r" or "|cff33ff33Start logging|r")
	if L:Available() then
		rTitle:SetText(W.L("Chronicle Logs") .. "  " .. W.L(L:Enabled() and "|cff33ff33ON - logging|r" or "|cffff5555OFF|r"))
		rInfo:SetText("|cffaaaaaaCustomData\\" .. (L:File() or "?") .. "   |   " .. W.LF("%s unsaved lines", FmtNum(L:Unsaved())) .. "|r")
	else
		rTitle:SetText("Chronicle Logs  |cffff5555Chronicle logger not found|r")
		rInfo:SetText("|cffaaaaaaIts files are missing: download WhoDidIt again|r")
	end
	rVerdict:SetText("Upload the log at |cffffd100chronicleclassic.com|r after your raid.\n|cff888888Addons can't reach the internet, so uploading happens on the website.|r")
	hintText:SetText("Click an option to switch it on or off.  Hover the buttons for details.")
	hintText:Show()
	local key = "logs"
	mainList:SetData(UI:LogRows(), key == lastModeKey)
	lastModeKey = key
end

------------------------------------------------------------------ Marks view

local PACK_SPEC = { { 176, "LEFT" }, { 118, "LEFT" }, { 40, "RIGHT" }, { 60, "RIGHT" }, { 124, "LEFT" } }
local MOB_SPEC  = { { 16, "LEFT" }, { 62, "LEFT" }, { 170, "LEFT" }, { 58, "RIGHT" }, { 70, "RIGHT" }, { 150, "LEFT" } }
local CUR_SPEC  = { { 120, "LEFT" }, { 440, "LEFT" } }
local SRC_TEXT  = {
	builtin = "|cff888888built in|r", yours = "|cff33ff33yours|r", edited = "|cffffd100yours (edited)|r",
	live = "|cff66ccffbuilt in, this pull|r", hidden = "|cff666666hidden|r",
}

-- distinct marks (skull first), mob count, mobs alive in range
local function packInfo(pack)
	local marks, have, total, near = {}, {}, 0, 0
	for g, m in pairs(pack.mobs) do
		total = total + 1
		if m > 0 and not have[m] then have[m] = true; tinsert(marks, m) end
		if UnitExists(g) and not UnitIsDead(g) then near = near + 1 end
	end
	table.sort(marks, function(a, b) return a > b end)
	return marks, total, near
end

function UI:ShowPack(zone, name)
	UI.mk.zone, UI.mk.pack = zone, name
	UI:SetMode("marks")
end

function UI:MarksChanged()
	if f:IsVisible() and UI.mode == "marks" then UI:Refresh() end
end

-- left column: the zone you're in, zones with your packs, then the rest
function UI:MarkNavRows()
	local M = W.Marks
	local here = GetRealZoneText()
	local mine = WhoDidItDB.marks.packs
	local list = { here }
	local zones = M:Zones()
	for pass = 1, 2 do
		for i = 1, getn(zones) do
			local z = zones[i]
			if z ~= here and ((pass == 1) == (mine[z] ~= nil)) then tinsert(list, z) end
		end
	end
	local rows = {}
	for i = 1, getn(list) do
		local z = list[i]
		local n, yours = getn(M:PackNames(z)), 0
		for _ in pairs(mine[z] or {}) do yours = yours + 1 end
		local zz = z
		tinsert(rows, row(
			"|cffffffff" .. z .. "|r" .. (z == here and ("  |cff33ff33" .. W.L("(here)") .. "|r") or "")
				.. "\n" .. C_DIM .. W.LF((n == 1) and "%s pack" or "%s packs", n) .. "|r" .. (yours > 0 and ("  " .. C_GUILD .. W.LF("%s yours", yours) .. "|r") or ""),
			nil,
			{ sel = (z == UI.mk.zone), click = function() UI.mk.zone = zz; UI.mk.pack = nil; UI.mk.keys = nil; UI:Refresh() end }))
	end
	return rows
end

-- a zone: what's marked now (quick save), its packs, its smart marks
function UI:ZoneRows(zone)
	local M = W.Marks
	local rows = {}
	tinsert(rows, row(W.L("|cffffd100Keys:|r") .. "  " .. UI.KeySummary(), "|cffffd100change  >|r",
		{ tipTitle = "Auto Marker keys", tip = { "Click to change the keys for marking a pack, the next pack,\nsaving and clearing marks, and what you hold to mark by mouseover." },
		  click = function() UI.mk.keys = true; UI:Refresh() end }))
	if zone == GetRealZoneText() then
		local cur = M:CurrentMarks()
		head(rows, "Marked right now")
		if getn(cur) == 0 then
			tinsert(rows, row(C_DIM .. "No mobs marked. Mark a pack in game (right-click a portrait > Raid Target Icon), then save it here.|r"))
		else
			local icons, parts = {}, {}
			for i = 1, getn(cur) do
				tinsert(icons, { 4 + (i - 1) * 15, cur[i][2] })
				tinsert(parts, cur[i][3])
			end
			tinsert(rows, cells(CUR_SPEC, { "", C_GUILD .. W.LF("Click to save these %s as a pack", getn(cur)) .. "|r  " .. C_DIM .. table.concat(parts, ", ") .. "|r" },
				{ icons = icons, sel = true, click = function() M:QuickSave() end,
				  tipTitle = "Save as a pack", tip = { "Saves these mobs with their marks. You'll be asked for a name.", "Use an existing pack's name to update it." } }))
		end
	end

	local names = M:PackNames(zone)
	head(rows, W.LF("Packs in %s", zone) .. "  " .. C_DIM .. W.L("(click to open  -  Shift-click to mark it now)") .. "|r")
	if getn(names) == 0 then
		tinsert(rows, row(C_DIM .. "No packs here yet. Mark the mobs of a pack, then click Save marks as pack.|r"))
	else
		colHead(rows, PACK_SPEC, { "Pack", "Marks", "Mobs", "In range", "Source" })
	end
	for i = 1, getn(names) do
		local name = names[i]
		local pack, src = M:Pack(zone, name)
		local marks, total, near = packInfo(pack)
		local icons = {}
		for k = 1, math.min(8, getn(marks)) do tinsert(icons, { 186 + (k - 1) * 15, marks[k] }) end
		local isLast = (M.last[zone] == name)
		tinsert(rows, cells(PACK_SPEC,
			{ (isLast and "|cffffd100>|r " or "") .. "|cffffffff" .. name .. "|r",
			  (getn(marks) == 0) and (C_DIM .. "no marks|r") or "",
			  C_TIME .. total .. "|r",
			  near > 0 and (C_GUILD .. near .. " / " .. total .. "|r") or (C_DIM .. "-|r"),
			  SRC_TEXT[src] or "" },
			{ icons = icons, bar = (near > 0) and (near / total) or nil, cr = 0.2, cg = 0.8, cb = 0.2, ba = 0.14,
			  tipTitle = name, tip = { "Click: open the pack  -  see every mob and edit it", "Shift-click: mark it now",
			    (near > 0) and W.LF("%s of its %s mobs are in range", near, total) or "None of its mobs are in range" },
			  click = function()
				if IsShiftKeyDown() then
					M:MarkPack(pack)
					M.last[zone] = name
				else
					UI.mk.pack = name
				end
				UI:Refresh()
			  end }))
	end

	if UI.mk.showHidden then
		head(rows, W.L("Hidden built-in packs") .. "  " .. C_DIM .. W.L("(click to bring one back)") .. "|r")
		local all, n = M:PackNames(zone, true), 0
		for i = 1, getn(all) do
			local name = all[i]
			if M:IsHidden(zone, name) then
				n = n + 1
				tinsert(rows, row(C_DIM .. name .. "|r", C_GUILD .. "restore|r", { click = function() M:Restore(zone, name); UI:Refresh() end }))
			end
		end
		if n == 0 then tinsert(rows, row(C_DIM .. "None hidden here.|r")) end
	end

	local rules = M:RulesFor(zone)
	local o = WhoDidItDB.marks.opts
	head(rows, W.L("Smart marks") .. "  " .. C_DIM .. W.L("(click to switch on / off)") .. "|r" .. ((o.smart and o.enabled) and "" or ("  |cffff5555" .. W.L("all off") .. "|r")))
	if getn(rules) == 0 then
		tinsert(rows, row(C_DIM .. "None in this zone. They run in Naxx, AQ, MC, BWL, ZG, Onyxia, Emerald Sanctum, Karazhan, Timbermaw, BRD, DM and UBRS.|r"))
	end
	for i = 1, getn(rules) do
		local r = rules[i]
		local key = r.key
		tinsert(rows, row("|cffffffff" .. W.L(r.label) .. "|r  " .. C_DIM .. W.L(r.desc) .. "|r", onOff(WhoDidItDB.marks.smart[key] ~= false),
			{ tipTitle = r.label, tip = { r.desc }, click = function() M:ToggleRule(key); UI:Refresh() end }))
	end

	head(rows, "Built-in packs")
	local info = M.dataInfo
	if info then
		tinsert(rows, row(W.LF("From |cffffd100AutoMarker|r %s", info.version or "?") .. "  " .. C_DIM .. W.L("(by Weird Vibes, github.com/MarcelineVQ/AutoMarker)") .. "|r",
			W.LF("|cffffffff%s|r packs, |cffffffff%s|r mobs", info.packs, info.mobs) .. "  " .. C_DIM .. (info.date or "") .. "|r",
			{ tipTitle = "Built-in packs", tip = { "They ship with WhoDidIt (PackData.lua): AutoMarker's raid pack data, credited.", "Your own packs are saved separately and never overwritten." } }))
	else
		tinsert(rows, row(W.LF("|cffff7777Missing.|r PackData.lua isn't loaded: %s, then %s.", W.L(W.SYNC_HOWTO), W.L(W.RESTART_HINT)) .. "  " .. C_DIM .. W.L("Your own packs work without it.") .. "|r"))
	end
	return rows
end

-- one pack: actions, then every mob with its mark
function UI:PackRows(zone, name)
	local M = W.Marks
	local rows = {}
	tinsert(rows, row("|cff66ccff" .. W.LF("<  Back to all packs in %s", zone) .. "|r", nil, { click = function() UI.mk.pack = nil; UI:Refresh() end }))
	local pack, src = M:Pack(zone, name)
	if not pack then
		tinsert(rows, row(C_DIM .. "This pack doesn't exist any more.|r"))
		return rows
	end
	local here = (zone == GetRealZoneText())
	head(rows, name .. "   " .. W.L(SRC_TEXT[src] or ""))
	local function action(label, hint, fn)
		tinsert(rows, row(label, C_DIM .. hint .. "|r", { click = function() fn(); UI:Refresh() end }))
	end
	action(C_GUILD .. "Mark this pack now|r", "every mob of it that's in range", function()
		M:MarkPack(pack)
		M.last[zone] = name
	end)
	action("|cffffd100Save my current marks into this pack|r", "adds the mobs you've marked, or updates their marks", function()
		if not here then W.Print(W.LF("Go to %s first.", zone)) return end
		M:Save(zone, name, M:CurrentMarks())
	end)
	action("|cffffd100Add my target|r", "with the mark it has now (or none)", function()
		if not here then W.Print(W.LF("Go to %s first.", zone)) return end
		M:AddTarget(zone, name)
	end)
	action("|cffffffffRename|r", "", function()
		M:Prompt(W.LF("Rename pack |cffffd100%s|r", name), name, function(new)
			if M:Rename(zone, name, new) then UI:ShowPack(zone, string.gsub(new, "^%s*(.-)%s*$", "%1")) end
		end)
	end)
	if src == "edited" then
		action("|cffff9933Restore the built-in version|r", "drops your changes to it", function() M:Restore(zone, name) end)
	elseif src == "builtin" or src == "live" then
		action("|cffff5555Hide this pack|r", "it's built in: bring it back with Hidden", function() M:Delete(zone, name); UI.mk.pack = nil end)
	else
		action("|cffff5555Delete this pack|r", "", function() M:Delete(zone, name); UI.mk.pack = nil end)
	end

	head(rows, W.L("Mobs") .. "  " .. C_DIM .. W.L("(click a mob to pick its mark, right-click to take it out)") .. "|r")
	colHead(rows, MOB_SPEC, { "", "Mark", "Mob", "NPC", "Status", "GUID" })
	local list = {}
	for g, m in pairs(pack.mobs) do tinsert(list, { g, m, M:MobName(pack, g) }) end
	-- a fixed order (by name), so rows never jump while you change marks
	table.sort(list, function(a, b)
		if a[3] ~= b[3] then return a[3] < b[3] end
		return a[1] < b[1]
	end)
	for i = 1, getn(list) do
		local g, m, who = list[i][1], list[i][2], list[i][3]
		local status
		if not UnitExists(g) then status = C_DIM .. "not here|r"
		elseif UnitIsDead(g) then status = "|cffaa6666dead|r"
		elseif m > 0 and GetRaidTargetIndex(g) == m then status = C_GUILD .. "marked|r"
		else status = "|cff66ccffin range|r" end
		local tip = { "Click: pick its mark from all eight (or none)", "Right-click: take it out of the pack" }
		if src == "builtin" or src == "live" then tinsert(tip, C_DIM .. "Changing a built-in pack saves your own copy of it.|r") end
		tinsert(rows, cells(MOB_SPEC,
			{ "", m > 0 and M.MarkText(m) or (C_DIM .. "none|r"), "|cffffffff" .. who .. "|r", C_DIM .. (M.NpcHex(g) or "") .. "|r", status, C_DIM .. g .. "|r" },
			{ icons = (m > 0) and { { 5, m } } or nil, tipTitle = who, tip = tip,
			  click = function(d, btn)
				if btn == "RightButton" then
					M:RemoveMob(zone, name, g)
					UI:Refresh()
				else
					M:PickMark(m, function(nm) M:SetMobMark(zone, name, g, nm); UI:Refresh() end,
						function() M:RemoveMob(zone, name, g); UI:Refresh() end, who)
				end
			  end }))
	end
	if getn(list) == 0 then tinsert(rows, row(C_DIM .. "No mobs in this pack.|r")) end
	return rows
end

local MODE_TEXT = {
	raid = "|cff33ff33Everyone sees your marks|r (you're lead / assist)",
	["local"] = "|cffff9933Only you see your marks|r - you aren't lead or assist",
	solo = "|cffaaaaaaSolo: your marks are only visible to you|r",
	nosuperwow = "|cffff5555SuperWoW isn't loaded - marking can't work|r",
}

function UI:RefreshMarks()
	local M = W.Marks
	local here = GetRealZoneText()
	UI.mk.zone = UI.mk.zone or here
	local zone = UI.mk.zone
	local o = WhoDidItDB.marks.opts

	leftHead:SetText("Zones")
	leftCount:SetText("")
	fightList:SetData(UI:MarkNavRows(), true)
	UI.markButtons[5]:SetText(W.LF("Auto marking: %s", W.L(o.enabled and "|cff33ff33on|r" or "|cffff5555off|r")))
	mouseBtn:SetText(W.LF("Mouseover: %s", W.L(o.mouseover and "|cff33ff33on|r" or "|cffff5555off|r")))
	learnBtn:SetText(W.LF("Learn: %s", W.L(o.learn and "|cff33ff33on|r" or "off")))
	smartBtn:SetText(W.LF("Smart: %s", W.L(o.smart and "|cff33ff33on|r" or "|cffff5555off|r")))
	hiddenBtn:SetText(W.LF("Hidden: %s", W.L(UI.mk.showHidden and "shown" or "off")))

	local names = M:PackNames(zone)
	local yours = 0
	for _ in pairs(WhoDidItDB.marks.packs[zone] or {}) do yours = yours + 1 end
	rTitle:SetText(W.L("Auto Marker") .. "  |cffffffff" .. zone .. "|r")
	UI.SetHeaderArt(zone)
	rInfo:SetText(W.L(MODE_TEXT[M:MarkMode()] or "") .. "   |cff888888|   " .. W.LF("%s packs", getn(names)) .. (yours > 0 and (", " .. W.LF("%s yours", yours)) or "") .. "|r")
	if M.standDown then
		rVerdict:SetText("|cffff9933The separate AutoMarker addon is still loaded, so WhoDidIt is standing by.|r\n|cff888888It has been switched off - /reload and WhoDidIt takes over.|r")
	else
		rVerdict:SetText(W.L("|cffffd100Quick save:|r mark the mobs in game, click |cff33ff33Save marks as pack|r, type a name, Enter.") .. "\n"
			.. W.LF("|cffffd100Mark a pack:|r hold %s over a mob", W.L(M.MouseModLabel())) .. UI.KeyHint("WHODIDIT_MARKPACK", W.L(", press "))
			.. W.L(", or click |cffffd100Mark target's pack|r."))
	end
	hintText:SetText(UI.mk.pack and "Click a mob to pick its mark  -  right-click to take it out" or "Click a pack to open it  -  Shift-click a pack to mark it now")
	hintText:Show()
	local rows = (UI.mk.keys and UI:MarkKeyRows()) or (UI.mk.pack and UI:PackRows(zone, UI.mk.pack)) or UI:ZoneRows(zone)
	local key = "marks|" .. zone .. "|" .. (UI.mk.pack or "") .. (UI.mk.keys and "|keys" or "")
	mainList:SetData(rows, key == lastModeKey)
	lastModeKey = key
end

------------------------------------------------------------------ Auto Marker keys

UI.MARK_KEYS = {
	{ "WHODIDIT_MARKPACK", "Mark the pack under the mouse (or your target's)" },
	{ "WHODIDIT_MARKNEXT", "Mark the next pack along the route" },
	{ "WHODIDIT_SAVEMARKS", "Save the current marks as a pack" },
	{ "WHODIDIT_CLEARMARKS", "Clear all raid marks" },
}
-- a binding's key as the game writes it ("Shift-F"), or nil
function UI.KeyText(binding)
	local k = GetBindingKey(binding)
	return k and GetBindingText(k, "KEY_") or nil
end
-- ", press F" when the binding has a key, "" when it hasn't
function UI.KeyHint(binding, before)
	local k = UI.KeyText(binding)
	return k and (before .. "|cffffffff" .. k .. "|r") or ""
end
function UI.KeySummary()
	local parts = {}
	local short = { WHODIDIT_MARKPACK = "pack", WHODIDIT_MARKNEXT = "next", WHODIDIT_SAVEMARKS = "save", WHODIDIT_CLEARMARKS = "clear" }
	for i = 1, getn(UI.MARK_KEYS) do
		local b = UI.MARK_KEYS[i][1]
		local k = UI.KeyText(b)
		tinsert(parts, W.L(short[b]) .. " " .. (k and ("|cffffffff" .. k .. "|r") or "|cff666666-|r"))
	end
	return table.concat(parts, "  ") .. "   |cff888888" .. W.L("mouseover:") .. "|r |cffffffff" .. W.L(W.Marks.MouseModLabel()) .. "|r"
end

function UI:MarkKeyRows()
	local rows = {}
	tinsert(rows, row("|cffffd100<< Back to the packs|r", nil, { head = true, click = function() UI.mk.keys = nil; UI:Refresh() end }))
	head(rows, W.L("Keys") .. "  " .. C_DIM .. W.L("(click one, then press the key you want - with Shift / Ctrl / Alt if you like)") .. "|r")
	for i = 1, getn(UI.MARK_KEYS) do
		local b, label = UI.MARK_KEYS[i][1], W.L(UI.MARK_KEYS[i][2])
		local k = UI.KeyText(b)
		tinsert(rows, row(label, k and ("|cffffffff" .. k .. "|r  |cffffd100" .. W.L("change") .. "|r") or ("|cff666666" .. W.L("not set") .. "|r  |cffffd100" .. W.L("set") .. "|r"),
			{ tipTitle = label, tip = { "Click, then press the key (Esc: cancel, Backspace: no key).", "Saved like the game's own key bindings (Esc > Key Bindings > WhoDidIt)." },
			  click = function() UI.CaptureKey(b, label) end }))
	end
	head(rows, "Mouseover marking")
	tinsert(rows, row("Hold exactly this and move the mouse over a mob to mark its whole pack", "|cffffffff" .. W.L(W.Marks.MouseModLabel()) .. "|r",
		{ tipTitle = "Mouseover marking", tip = { "Build it from the rows below: any of Shift, Ctrl and Alt, plus a mouse button if you like.",
		  "Only exactly this combo marks, so a spell on Ctrl + 1 won't set off a Ctrl + Alt marker.", "Mouseover marking itself is switched on and off bottom left." } }))
	local K = W.Marks.MouseKeys()
	local function on(v) return v and ("|cff33ff33" .. W.L("on") .. "|r") or ("|cff888888" .. W.L("off") .. "|r") end
	for _, kk in ipairs({ { "shift", "Shift" }, { "ctrl", "Ctrl" }, { "alt", "Alt" } }) do
		local key, label = kk[1], kk[2]
		tinsert(rows, row("   " .. W.L(label), on(K[key]) .. "  |cffffd100" .. W.L("change") .. "|r",
			{ tipTitle = label, tip = { "Click to add or take this key out of the combo." },
			  click = function() W.Marks.ToggleMouseKey(key); UI:Refresh() end }))
	end
	tinsert(rows, row("   " .. W.L("Mouse button"), "|cffffffff" .. W.L(W.Marks.MOUSE_BUTTON_LABEL[K.button or ""] or "none") .. "|r  |cffffd100" .. W.L("next") .. "|r",
		{ tipTitle = "Mouse button", tip = { "Click to switch: none, Middle, Mouse 4, Mouse 5, Right.",
		  "With a button, you hold it too while the mouse is over the mob - nothing marks by accident when you cast." },
		  click = function() W.Marks.NextMouseButton(); UI:Refresh() end }))
	tinsert(rows, row(C_DIM .. "A key that did something else before does this now; Esc > Key Bindings puts it back.|r"))
	return rows
end

-- wait for one key (with its modifiers) and bind it
function UI.CaptureKey(binding, label)
	local cf = UI.keyCapture
	if not cf then
		cf = CreateFrame("Frame", "WhoDidItKeyCapture", UIParent)
		cf:SetWidth(380)
		cf:SetHeight(64)
		cf:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
		cf:SetFrameStrata("DIALOG")
		UI.Flat(cf, UI.COL.panel, UI.COL.panelEdge)
		cf:EnableKeyboard(true)
		cf.text = cf:CreateFontString(nil, "OVERLAY", UI.F("GameFontNormal"))
		cf.text:SetPoint("CENTER", cf, "CENTER", 0, 0)
		cf.text:SetWidth(360)
		cf:SetScript("OnKeyUp", function() UI.KeyCaptured(arg1) end)
		cf:Hide()
		UI.keyCapture = cf
	end
	cf.binding, cf.label = binding, label
	cf.text:SetText(W.LF("Press the key for |cffffffff%s|r", label) .. "\n" .. W.L("|cff888888(with Shift / Ctrl / Alt if you like)   Esc: cancel   Backspace: no key|r"))
	cf:Show()
end

function UI.KeyCaptured(key)
	local cf = UI.keyCapture
	if not cf or not cf:IsShown() or not key then return end
	if key == "ALT" or key == "CTRL" or key == "SHIFT" then return end   -- (a modifier on its own: wait for the key)
	if key == "ESCAPE" then cf:Hide() return end
	local b = cf.binding
	local k1, k2 = GetBindingKey(b)
	if k1 then SetBinding(k1) end
	if k2 then SetBinding(k2) end
	if key == "BACKSPACE" then
		SaveBindings(GetCurrentBindingSet())
		W.Print(W.LF("%s: no key now.", cf.label))
	else
		local new = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
		if SetBinding(new, b) then
			SaveBindings(GetCurrentBindingSet())
			W.Print(cf.label .. ": |cffffd100" .. GetBindingText(new, "KEY_") .. "|r  " .. W.L("|cff888888(if that key did something else, it does this now - Esc > Key Bindings puts it back)|r"))
		else
			if k1 then SetBinding(k1, b) end   -- (couldn't: the old keys stay)
			if k2 then SetBinding(k2, b) end
			SaveBindings(GetCurrentBindingSet())
			W.Print(W.LF("That key can't be used - %s keeps its key.", cf.label))
		end
	end
	cf:Hide()
	UI:Refresh()
end

------------------------------------------------------------------ Loot view

local SR_SPEC    = { { 120, "LEFT" }, { 110, "LEFT" }, { 254, "LEFT" }, { 60, "RIGHT" } }
local AWARD_SPEC = { { 24, "RIGHT" }, { 226, "LEFT" }, { 120, "LEFT" }, { 110, "LEFT" }, { 60, "RIGHT" } }
local CMD_SPEC   = { { 130, "LEFT" }, { 430, "LEFT" } }
local QUALITY_COL = { [0] = "|cff9d9d9d", "|cffffffff", "|cff1eff00", "|cff0070dd", "|cffa335ee", "|cffff8000" }
local ROLL_TEXT = { MainSpec = "main spec", OffSpec = "off spec", Transmog = "transmog", SoftRes = "soft-res",
	RR = "raid roll", RaidRoll = "raid roll", InstaRaidRoll = "raid roll" }

local function itemText(id)
	local name, _, quality = GetItemInfo(id or 0)
	if not name then return C_DIM .. W.LF("item %s", tostring(id)) .. "|r" end
	return (QUALITY_COL[quality] or "|cffffffff") .. name .. "|r"
end

-- one step of the guide: a number, its lines (rows clip, so lines stay short), and optionally something to click
local function step(rows, n, lines, click, hint)
	local d = click and function() click(); UI:Refresh() end
	-- (a line may break into more rows in another language: "\n" in its translation)
	local all = {}
	for i = 1, getn(lines) do
		for part in string.gfind(W.L(lines[i]), "[^\n]+") do tinsert(all, part) end
	end
	for i = 1, getn(all) do
		local first = (i == 1)
		tinsert(rows, row((first and ("|cffffd100" .. n .. ".|r  ") or "      ") .. all[i],
			(first and hint) and (C_GUILD .. W.L(hint) .. "  >|r") or nil,
			d and { click = d, tipTitle = W.LF("Step %s", n), tip = { W.LF("Click to %s.", W.L(hint)) } } or nil))
	end
end

function UI:LootGuideRows()
	local Lt = W.Loot
	local rows = {}
	head(rows, "Before the raid: soft-res")
	step(rows, 1, { "Make a soft-res sheet at |cffffd100raidres.fly.dev|r and share the link.",
		"Raiders pick the items they want." },
		function() W:CopyLink("Soft-res sheets", "https://raidres.fly.dev") end, "copy link")
	step(rows, 2, { "Lock the sheet, click |cffffd100RollFor export|r, then |cffffd100Copy RollFor data to clipboard|r." })
	step(rows, 3, { "Click |cff33ff33Import soft-res|r, paste with Ctrl+V, click |cffffd100Import!|r" },
		function() Lt:Key("softres_toggle") end, "open it")
	step(rows, 4, { "See who hasn't soft-reserved on the |cffffd100Soft-res|r page." },
		function() UI.lt.section = "softres" end, "show it")
	step(rows, 5, { "A name on the sheet doesn't match a character? Fix it here." },
		function() Lt:Run("SRO", "") end, "fix names")

	head(rows, "In the raid")
	step(rows, 6, { "Be raid leader. With |cffffd100Auto ML|r on, targeting a boss turns on master loot (you).",
		"With |cffffd100Auto group|r on, it goes back to group loot once the boss is looted empty." },
		function() UI.lt.section = "settings" end, "settings")
	step(rows, 7, { W.LF("Tell the raid how to roll: |cffffffff%s|r", Lt:HowToRoll()) },
		function() Lt:Run("HTR", "") end, "post it")
	step(rows, 8, { "Want different numbers, e.g. transmog on |cffffffff/roll 69|r? Change them in Settings." },
		function() UI.lt.section = "settings" end, "settings")

	head(rows, "When loot drops")
	step(rows, 9, { "Loot the boss. RollFor's loot window lists every item and who reserved it." })
	step(rows, 10, { "Click an item, then |cffffd100Roll|r. Soft-reserved: only those players roll.",
		"Not reserved: everyone rolls, and main spec beats off spec." })
	step(rows, 11, { "Ties re-roll by themselves. When it's done, click |cffffd100Award|r next to\nthe winner and confirm - the item goes straight to them." })
	step(rows, 12, { "Two of the same item? Both are rolled together; the top two rolls win." })
	step(rows, 13, { "Trash and greens: |cffffd100Raid roll|r gives the item to a random raider." })
	step(rows, 14, { "Gave it to the wrong person? Trade it on - RollFor updates its winners." })
	step(rows, 15, { "Everything given out is on the |cffffd100Loot given|r page." },
		function() UI.lt.section = "given" end, "show it")

	head(rows, W.L("Commands") .. "  " .. C_DIM .. W.L("(shift-click an item into chat after the command)") .. "|r")
	local cmds = {
		{ "/rf <item> [secs]", "roll an item (from the loot window or your bags)" },
		{ "/rf 2x<item>", "roll two of the same item - the top two rolls win" },
		{ "/arf <item>", "everyone may roll, even if it's soft-reserved" },
		{ "/rr  /irr <item>", "raid roll an item  /  instant raid roll" },
		{ "/fr  /cr", "finish the roll early  /  cancel it" },
		{ "/srs  /src  /sro", "reserved items  /  who hasn't reserved  /  fix names" },
		{ "/sr  /rfw  /rfo", "import window  /  winners window  /  RollFor options" },
		{ "/rf config", "every RollFor setting (/rf config help explains them)" },
	}
	for i = 1, getn(cmds) do tinsert(rows, cells(CMD_SPEC, { "|cffffd100" .. cmds[i][1] .. "|r", "|cffdddddd" .. cmds[i][2] .. "|r" })) end
	tinsert(rows, row(C_DIM .. "Keys for RollFor's windows: Esc > Key Bindings > RollFor.|r"))
	return rows
end

function UI:LootSoftResRows()
	local Lt = W.Loot
	local rows = {}
	local sr = Lt:SoftRes()
	if not sr then
		head(rows, "No soft-res sheet imported")
		tinsert(rows, row("Click |cff33ff33Import soft-res|r at the top and paste the data from raidres.fly.dev.",
			C_GUILD .. "open it  >|r", { click = function() Lt:Key("softres_toggle") end }))
		tinsert(rows, row(C_DIM .. "The How it works page explains each step.|r"))
		return rows
	end
	local roster = Lt:Roster()
	local inGroup = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
	local reserved = {}
	head(rows, W.L("Soft-res sheet") .. " " .. (sr.id and ("|cffffffff" .. sr.id .. "|r ") or "") .. C_DIM .. "(" .. table.concat(sr.instances, ", ") .. ")|r   "
		.. W.LF("|cffffffff%s|r players, |cffffffff%s|r items", getn(sr.players), sr.items))
	colHead(rows, SR_SPEC, { "Player", "Spec", "Reserved", "In raid" })
	for i = 1, getn(sr.players) do
		local p = sr.players[i]
		local here = roster[string.lower(p.name)]
		reserved[string.lower(p.name)] = true
		local names, tip = {}, {}
		for j = 1, getn(p.items) do tinsert(names, itemText(p.items[j])) end
		tinsert(tip, " ")
		tinsert(tip, W.LF("Reserved by |cffffffff%s|r", p.name) .. (p.role ~= "" and (" (" .. W.L(Lt.RoleText(p.role)) .. ")") or ""))
		if getn(p.items) > 1 then tinsert(tip, W.LF("Also: %s", table.concat(names, ", ", 2))) end
		tinsert(rows, cells(SR_SPEC,
			{ here and W.CName(here.name, here.class) or ("|cffdddddd" .. p.name .. "|r"),
			  C_DIM .. W.L(Lt.RoleText(p.role)) .. "|r",
			  table.concat(names, ", "),
			  here and (C_GUILD .. "yes|r") or (inGroup and "|cffff7777not here|r" or C_DIM .. "-|r") },
			{ tipTitle = p.name, tip = tip, link = Lt.ItemLink(p.items[1]) }))
	end
	if inGroup then
		local missing = {}
		for key, who in pairs(roster) do
			if not reserved[key] then tinsert(missing, W.CName(who.name, who.class)) end
		end
		table.sort(missing)
		head(rows, W.L("In the raid without a soft-res") .. "  " .. C_DIM .. "(" .. getn(missing) .. ")|r")
		if getn(missing) == 0 then
			tinsert(rows, row(C_GUILD .. "Everyone has soft-reserved.|r"))
		else
			-- six names a row: rows clip rather than wrap
			for i = 1, getn(missing), 6 do
				local part = {}
				for j = i, math.min(i + 5, getn(missing)) do tinsert(part, missing[j]) end
				tinsert(rows, row(table.concat(part, ", ")))
			end
			tinsert(rows, row("|cffffd100Post the missing players and the sheet link to the raid|r", C_GUILD .. "post it  >|r",
				{ click = function() Lt:Run("SRC", "a") end, tipTitle = "Post to raid", tip = { "/src a" } }))
		end
	end
	tinsert(rows, row(C_DIM .. "Names that don't match a character: Fix SR names (/sro).|r"))
	tinsert(rows, row(C_DIM .. "Importing a new sheet replaces this one.|r"))
	return rows
end

function UI:LootGivenRows()
	local Lt = W.Loot
	local rows = {}
	local list = Lt:Awarded()
	head(rows, W.L("Loot given") .. "  " .. C_DIM .. W.L("(newest first, from RollFor - the Winners window has filters)") .. "|r")
	if getn(list) == 0 then
		tinsert(rows, row(C_DIM .. "Nothing awarded yet. Items you award with RollFor show up here.|r"))
		return rows
	end
	colHead(rows, AWARD_SPEC, { "#", "Item", "Winner", "How", "Roll" })
	for i = 1, getn(list) do
		local a = list[i]
		local name, _, quality = GetItemInfo(a.item_id or 0)
		local item = name and ((QUALITY_COL[quality or a.quality] or "|cffffffff") .. name .. "|r") or (a.item_link or itemText(a.item_id))
		tinsert(rows, cells(AWARD_SPEC,
			{ C_DIM .. i .. ".|r", item, W.CName(a.player_name or "?", a.player_class),
			  "|cffdddddd" .. W.L(ROLL_TEXT[a.roll_type or ""] or ROLL_TEXT[a.rolling_strategy or ""] or (a.roll_type or "awarded")) .. "|r"
			    .. ((a.plus_one and (" " .. C_GUILD .. "+1|r")) or ""),
			  a.winning_roll and (C_TIME .. a.winning_roll .. "|r") or (C_DIM .. "-|r") },
			{ link = Lt.ItemLink(a.item_link) or Lt.ItemLink(a.item_id), tip = { " ", W.LF("Given to |cffffffff%s|r", a.player_name or "?") } }))
	end
	return rows
end

function UI:LootSettingsRows()
	local Lt = W.Loot
	local rows = {}
	local function add(label, value, summary, tipTitle, tip, click)
		local extra = { tipTitle = tipTitle, tip = tip, click = function() click(); UI:Refresh() end }
		tinsert(rows, row("|cffffffff" .. W.L(label) .. "|r", value, extra))
		if summary then
			tinsert(rows, row("      " .. C_DIM .. W.L(summary) .. "|r", nil, { tipTitle = tipTitle, tip = tip, click = extra.click }))
		end
	end

	-- the numbers raiders type
	head(rows, W.L("Roll numbers") .. "  " .. C_DIM .. W.L("(click one to change it)") .. "|r")
	for i = 1, getn(Lt.ROLLS) do
		local r = Lt.ROLLS[i]
		local n = Lt:RollNumber(r)
		local off = (r.cmd == "tmog" and not Lt:TmogOn())
		local title = W.LF("%s roll", W.L(r.label))
		add(title, off and (C_DIM .. W.L("off") .. "|r") or ("|cffffd100" .. Lt.RollCommand(n) .. "|r"),
			W.LF("Raiders type %s (1 to %s)", Lt.RollCommand(n), n) .. (n ~= r.default and ("  -  " .. W.LF("normally %s", Lt.RollCommand(r.default))) or ""),
			title, { W.LF("The number raiders roll to %s: they type %s.", W.L(string.lower(r.label)), Lt.RollCommand(n)),
				"Click to change it, e.g. transmog on /roll 69.", "Each roll type needs its own number.",
				C_DIM .. "/rf config " .. r.cmd .. " <number>|r" },
			function() Lt:AskRollNumber(r) end)
	end
	add("Transmog rolls", onOff(Lt:TmogOn()), "Let raiders roll for transmog as well as main and off spec.",
		"Transmog rolls", { "On: raiders can roll for an item's look (lowest priority).", "Off: only main spec and off spec rolls.",
			C_DIM .. "/rf config tmog|r" }, function() Lt:ToggleTmog() end)
	add("Roll time", "|cffffd100" .. W.LF("%s sec", Lt:RollTime()) .. "|r", "How long raiders get to roll (4 to 15 seconds).",
		"Roll time", { "How long each roll stays open. You can always end it early with Finish roll.",
			C_DIM .. "/rf config default-rolling-time <seconds>|r" }, function() Lt:AskRollTime() end)
	tinsert(rows, row(C_DIM .. W.LF("Raiders see: %s", Lt:HowToRoll()) .. "|r", "|cffffd100reset to 100 / 99 / 98  >|r",
		{ tipTitle = "Reset roll numbers", tip = { "Back to /roll for main spec, /roll 99 off spec, /roll 98 transmog." },
		  click = function() Lt:ResetRollNumbers(); UI:Refresh() end }))

	-- on / off settings, in groups
	for g = 1, getn(Lt.SETTINGS) do
		local group = Lt.SETTINGS[g]
		head(rows, W.L(group.title) .. "  " .. C_DIM .. W.L("(click to switch on / off)") .. "|r")
		for i = 1, getn(group.intro or {}) do tinsert(rows, row("|cffdddddd" .. group.intro[i] .. "|r")) end
		for i = 1, getn(group.items) do
			local s = group.items[i]
			local cmd = s[2]
			local tip = {}
			for j = 1, getn(s[5]) do tinsert(tip, s[5][j]) end
			tinsert(tip, C_DIM .. "/rf config " .. cmd .. "|r")
			add(s[3], onOff(Lt:Setting(s[1])), s[4], s[3], tip, function() Lt:Toggle(cmd) end)
		end
	end

	head(rows, "For your raiders")
	local ptip = { "When you start a roll, raiders with RollFor (or WhoDidIt) get a window to roll from.",
		"Off - nobody gets it", "Eligible - only players who may roll on the item", "Always - everyone", C_DIM .. "Click to change.|r" }
	add("Roll window for raiders", "|cffffd100" .. W.L(Lt:RollPopup()) .. "|r", "Raiders with RollFor or WhoDidIt get a window to roll from.",
		"Roll window for raiders", ptip, function() Lt:CycleRollPopup() end)
	add("Who has RollFor?", "|cffffd100check  >|r", "Ask the raid who has RollFor or WhoDidIt, and which version.",
		"Who has RollFor", { "Lists everyone in the raid with RollFor (or WhoDidIt) and their version, in chat." },
		function() Lt:Run("RF", "versioncheck") end)

	head(rows, "More")
	add("RollFor's own options window", "|cffffd100open  >|r", "Every RollFor setting, including quick award keys and winners filters.",
		"RollFor options", { "RollFor's own options window (/rfo). Hover each option there for what it does." },
		function() Lt:Key("options_toggle") end)
	add("Every setting in chat", "|cffffd100print  >|r", nil, "Print settings", { "Prints all of RollFor's settings in chat (/rf config)." },
		function() Lt:Run("RF", "config") end)
	return rows
end

local LOOT_SECTIONS = {
	{ "guide",    "How it works",  "Start here: step by step" },
	{ "softres",  "Soft-res",      nil },
	{ "given",    "Loot given",    nil },
	{ "settings", "Settings",      "Roll numbers and every option" },
}

function UI:LootNavRows()
	local Lt = W.Loot
	local rows = {}
	local sr = Lt:SoftRes()
	local given = getn(Lt:Awarded())
	for i = 1, getn(LOOT_SECTIONS) do
		local s = LOOT_SECTIONS[i]
		local sub = s[3]
		if s[1] == "softres" then
			sub = sr and W.LF("%s players, %s items", getn(sr.players), sr.items) or "nothing imported yet"
		elseif s[1] == "given" then
			sub = W.LF((given == 1) and "%s item awarded" or "%s items awarded", given)
		end
		local id = s[1]
		tinsert(rows, row("|cffffffff" .. W.L(s[2]) .. "|r\n" .. C_DIM .. W.L(sub) .. "|r", nil,
			{ sel = (UI.lt.section == id), click = function() UI.lt.section = id; UI:Refresh() end }))
	end
	return rows
end

local METHOD_TEXT = { freeforall = "Free for all", roundrobin = "Round robin", group = "Group loot", needbeforegreed = "Need before greed" }

function UI:RefreshLoot()
	local Lt = W.Loot
	leftHead:SetText("RollForML")
	leftCount:SetText("")
	fightList:SetData(UI:LootNavRows(), true)
	mlBtn:SetText(W.LF("Auto ML: %s", W.L(Lt:Setting("auto_master_loot") ~= false and "|cff33ff33on|r" or "|cffff5555off|r")))
	glBtn:SetText(W.LF("Auto group: %s", W.L(Lt:Setting("auto_group_loot") and "|cff33ff33on|r" or "|cffff5555off|r")))
	local willOff = Lt:WillBeOff()
	UI.rfBtn:SetText(W.LF("RollFor: %s", W.L(willOff and "|cffff9933off|r" or "|cff33ff33on|r")) .. ((willOff ~= Lt:Off()) and " |cffffd100*|r" or ""))

	local src = Lt:Source()
	if Lt:Off() then
		rTitle:SetText("RollForML  |cffff9933RollFor is switched off|r")
		rInfo:SetText("|cffaaaaaaSo it doesn't clash with another loot addon (an EPGP addon, for example): it didn't start this session.|r")
		rVerdict:SetText(W.L(willOff and "Click |cffffd100RollFor: off|r (bottom left) or type |cffffd100/wdi rollfor on|r to switch it back on." or "|cffffd100Switched back on|r - it starts after a UI reload.")
			.. "\n" .. W.L("|cff888888The game's loot window and master looting work as usual for the other addon.|r"))
	elseif not src then
		rTitle:SetText("RollForML  |cffff5555RollFor didn't load|r")
		rInfo:SetText("|cffaaaaaa" .. W.LF("Its files are missing: %s", W.L(W.SYNC_HOWTO)) .. "|r")
		rVerdict:SetText(W.L("RollFor ships with WhoDidIt.") .. "\n"
			.. (WDI_ROLLFOR_VERSION and ("|cffff7777" .. W.LF("v%s is there: %s.", WDI_ROLLFOR_VERSION, W.L(W.RESTART_HINT)) .. "|r") or W.L("|cff888888The guide below works without it.|r")))
	else
		rTitle:SetText("RollForML  |cffffffffRollFor v" .. (Lt:Version() or "?") .. "|r  "
			.. W.L(src == "builtin" and "|cff33ff33built in|r" or "|cffffd100separate addon|r"))
		local inGroup = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
		local method, looter = Lt:LootMethod()
		local me = UnitName("player")
		local info
		if not inGroup then
			info = W.L("|cffaaaaaaNot in a group|r")
		elseif method == "master" then
			info = W.LF("Master loot: %s", (looter == me) and W.L("|cff33ff33you|r") or ("|cffffffff" .. (looter or "?") .. "|r"))
		else
			info = "|cffff9933" .. W.L(METHOD_TEXT[method or ""] or (method or "?")) .. "|r" .. W.L(" - not master loot")
		end
		local sr = Lt:SoftRes()
		info = info .. "   |cff888888|   " .. W.LF("soft-res: %s", sr and W.LF("%s players", getn(sr.players)) or W.L("none")) .. "|r"
		rInfo:SetText(info)
		local nextStep
		if WDI_ROLLFOR_SKIP then
			nextStep = "|cffff9933The separate RollFor is still running - /reload and WhoDidIt takes over.|r"
		elseif not sr then
			nextStep = "|cffffd100Next:|r import the soft-res sheet - click |cff33ff33Import soft-res|r."
		elseif not inGroup then
			nextStep = "|cffffd100Next:|r form the raid - the soft-res sheet is ready."
		elseif method ~= "master" then
			nextStep = Lt:IsLeader() and "|cffffd100Next:|r target a boss - Auto master loot turns master loot on."
				or "|cffffd100Next:|r ask the raid leader for master loot, with you as looter."
		elseif looter ~= me then
			nextStep = "|cffaaaaaa" .. W.LF("%s is master looter - you roll from the roll window.", looter or W.L("Someone")) .. "|r"
		else
			nextStep = "|cff33ff33Ready.|r Loot a boss - RollFor's loot window does the rest."
		end
		rVerdict:SetText(W.L(nextStep) .. "\n|cff888888" .. W.LF("Raiders roll: %s.", Lt:HowToRoll()) .. "|r")
	end
	hintText:SetText("Hover anything to see what it does  -  click gold lines and values to use or change them")
	hintText:Show()

	local s = UI.lt.section
	local rows
	if s == "softres" then rows = UI:LootSoftResRows()
	elseif s == "given" then rows = UI:LootGivenRows()
	elseif s == "settings" then rows = UI:LootSettingsRows()
	else rows = UI:LootGuideRows() end
	local key = "loot|" .. s
	mainList:SetData(rows, key == lastModeKey)
	lastModeKey = key
end

-- Board.lua / Logs.lua didn't load (the game wasn't restarted after an update)
function UI:RefreshMissing()
	for i = 1, getn(UI.rankButtons) do UI.rankButtons[i]:Hide() end
	for i = 1, getn(UI.logButtons) do UI.logButtons[i]:Hide() end
	for i = 1, getn(UI.markButtons) do UI.markButtons[i]:Hide() end
	for i = 1, getn(markOnly) do markOnly[i]:Hide() end
	srCopy:Hide()
	srSite:Hide()
	for i = 1, getn(UI.lootButtons) do UI.lootButtons[i]:Hide() end
	for i = 1, getn(lootOnly) do lootOnly[i]:Hide() end
	local titles = { logs = "Chronicle Logs", marks = "Auto Marker", loot = "RollForML", fame = "Hall of Fame" }
	leftHead:SetText(titles[UI.mode] or "Rankings")
	leftCount:SetText("")
	fightList:SetData({})
	rTitle:SetText("Restart WoW to finish updating")
	rInfo:SetText("|cffaaaaaaNew WhoDidIt files aren't loaded yet|r")
	rVerdict:SetText(W.CAPI and "|cffff7777Type /reload to load the new files.|r\n|cff888888ClassicAPI is installed, so a /reload picks up new addon files.|r"
		or "|cffff7777Exit the game completely and start it again.|r\n|cff888888A /reload isn't enough: WoW only picks up new addon files at start-up.|r")
	hintText:SetText("")
	local rows = {}
	head(rows, "Why")
	tinsert(rows, row("This update added new parts of WhoDidIt (Rankings, Chronicle logs, auto marking, master looting)."))
	tinsert(rows, row("WoW reads each addon's file list once, when the game starts - /reload only re-runs files it already knows."))
	tinsert(rows, row("Fights still work normally until then: click |cffffd100Fights|r in the title bar."))
	lastModeKey = nil
	mainList:SetData(rows)
end

------------------------------------------------------------------ Rankings: waiting for the raid times

-- shown on Rankings while there are no Chronicle times yet: where they'll
-- come from, how far along it is, and what the sharing does and doesn't do
function UI:FeedPanel()
	local B = W.Board
	local rows = {}
	local o = WhoDidItDB.opts
	local realm = B.Realm()
	local names = B.MasterList and B.MasterList() or {}
	local who = (getn(names) > 0) and table.concat(names, " / ") or nil
	-- (the maintainer has dozens of characters: a few names and how many more)
	if getn(names) > 4 then who = names[1] .. " / " .. names[2] .. " / " .. names[3] .. " " .. W.LF("+%d more", getn(names) - 3) end
	local fs = B.FeedStatus and B:FeedStatus()
	local m = B.master and (GetTime() - B.master.at) < 150 and B.master or nil

	head(rows, "Getting every guild's raid times")
	if not o.shareBoard then
		tinsert(rows, row("|cffff9933Sharing is off|r, so the raid times can't reach you.", C_DIM .. "/wdi share on|r"))
	elseif o.noFeed then
		tinsert(rows, row("|cffff9933You switched the feed off|r (/wdi feed off).", C_DIM .. "/wdi feed on|r"))
	elseif fs and not fs.master and fs.total > 0 then
		-- seconds per message as they're really arriving (the master paces itself for the server's chat limit)
		local per = (fs.t0 and fs.got >= 10) and ((GetTime() - fs.t0) / fs.got) or 1.6
		local left = math.max(1, floor((fs.total - fs.got) * per / 60 + 0.5))
		tinsert(rows, row(W.LF("|cff66ccffReceiving them from %s|r - the boards fill in when it's done.", fs.from or "?"),
			C_TIME .. floor(fs.got / fs.total * 100) .. "%|r  " .. C_DIM .. W.LF("about %s min left", left) .. "|r",
			{ bar = fs.got / fs.total, cr = 0.2, cg = 0.55, cb = 1, ba = 0.45 }))
		tinsert(rows, row(C_DIM .. W.LF("%s of %s messages. Keep playing as normal - it comes in quietly in the background.", fs.got, fs.total) .. "|r"))
	elseif m then
		tinsert(rows, row(W.LF("|cff33ff33%s is online|r with times from %s. Your WhoDidIt is asking for them.", m.name, B.Ago(m.synced)),
			C_DIM .. "starts within a minute|r"))
		tinsert(rows, row(C_DIM .. "The first copy takes about 15 minutes; after that only changes are sent (seconds). If a full copy went out just before you logged in, the next one can take up to half an hour.|r"))
	elseif who then
		tinsert(rows, row(W.LF("Waiting for |cffffd100%s|r to come online on %s.", who, realm),
			C_DIM .. "nothing to do|r"))
		tinsert(rows, row(C_DIM .. "The raid times come from their WhoDidIt. When they log in, yours notices within a minute and they arrive by themselves.|r"))
	else
		tinsert(rows, row(W.LF("No master on %s yet, so the raid times can't arrive in game here.", realm),
			C_DIM .. "or run the helper|r"))
	end

	head(rows, "How the sharing works")
	local function info(a, b) tinsert(rows, row("|cffffd100" .. W.L(a) .. "|r  " .. C_DIM .. W.L(b) .. "|r")) end
	info("What arrives:", "guild names, raid and boss names, kill and clear times, dates, raid sizes and Chronicle log links.")
	info("", "Nothing about any player - no characters, no gear, nothing personal.")
	info("What you send:", "only a short request (\"send me what's new since ...\"). Nothing about you, your character or your PC.")
	info("Who from:", W.LF("only %s. Anyone else trying to send times is ignored.", who or W.L("the WhoDidIt maintainer's characters")))
	info("Where it goes:", "saved with your WhoDidIt settings on your PC, so Rankings is full next login, even when they're offline.")
	info("Never posted:", "other guilds' names never go into chat by themselves; anything you post shows you the text first.")
	info("Live:", "after the first copy, new times arrive within minutes of being uploaded to Chronicle, while they're online.")
	info("Your choice:", "/wdi feed off ignores the feed. Nothing to install or run either way.")
	head(rows, "Times recorded in game")
	return rows
end

------------------------------------------------------------------ Hall of Fame

-- # / player / points / plays or mistakes / fights / mostly / MVP or worst / last seen
local FAME_SPEC = { { 22, "RIGHT" }, { 112, "LEFT" }, { 58, "RIGHT" }, { 50, "RIGHT" }, { 44, "RIGHT" }, { 140, "LEFT" }, { 52, "RIGHT" }, { 70, "RIGHT" } }
-- # / points / player / what / boss and date
local MOMENT_SPEC = { { 22, "RIGHT" }, { 40, "RIGHT" }, { 96, "LEFT" }, { 300, "LEFT" }, { 120, "LEFT" } }

-- "Heal x12 (31 pts)" lines for a tooltip, biggest first
local function kindLines(t, colour)
	local list = {}
	for k, v in pairs(t or {}) do tinsert(list, { k, v[1], v[2] }) end
	table.sort(list, function(a, b) return a[3] > b[3] end)
	local out = {}
	for i = 1, getn(list) do
		tinsert(out, { colour .. W.L(list[i][1]) .. "|r", list[i][2] .. "x   " .. W.LF("%s pts", list[i][3]) })
	end
	return out
end

-- a moment without its player's name in front ("healed X..." not "Bob healed X...")
local function momentText(m)
	return (string.gsub(W.LT(m.text or ""), "^" .. (m.who or "") .. " ", ""))
end

local function momentRows(rows, list, blunder, who)
	local C = W.Career
	local shown = 0
	colHead(rows, MOMENT_SPEC, { "#", "Pts", "Player", blunder and "Blunder" or "Play", "Boss / date" })
	for i = 1, getn(list) do
		local m = list[i]
		if not who or m.who == who then
			shown = shown + 1
			local col = blunder and "|cffff7777" or "|cff33ff33"
			tinsert(rows, cells(MOMENT_SPEC,
				{ C_DIM .. shown .. ".|r", col .. (blunder and "-" or "+") .. m.pts .. "|r", W.CName(m.who or "?", m.class) .. (m.test and (" |cff33ccff" .. W.L("(test)") .. "|r") or ""),
				  momentText(m), "|cffffd100" .. (m.enc or "?") .. "|r " .. C_DIM .. (m.when or "") .. "|r" },
				{ tipTitle = W.L(blunder and "Blunder" or "Play") .. ": " .. W.L(m.kind or ""), tip = { m.text or "", " ",
					(m.enc or "?") .. ", " .. (m.when or "?"), "|cffffd100Click|r  see it in your chat   |cffffd100Ctrl-click|r  post it",
					W.LF("|cffffd100Right-click|r  %s's record", m.who or "?") },
				  click = function(d, button)
					if button == "RightButton" then UI.fame.who = m.who; UI:Refresh() return end
					C:Post({ C:MomentLine(m, nil, blunder) }, (not IsControlKeyDown()) and "SELF" or nil)
				  end }))
			if who and shown >= 5 then break end
		end
	end
	if shown == 0 then tinsert(rows, row(C_DIM .. "Nothing yet.|r")) end
end

function UI:FameBoardRows(kind)
	local C = W.Career
	local d = C.View()
	local rows = {}
	local hero = (kind == "hero")
	local list = C:Board(kind, UI.fame.per, nil, UI.fame.role)
	head(rows, W.L(hero and "Hall of Fame - the biggest heroes" or "Hall of Shame - the biggest liabilities") .. (UI.fame.per and ("  " .. W.L("(points per fight, 3+ fights)")) or ""))
	if getn(list) == 0 then
		tinsert(rows, row(C_DIM .. ((d.fights + d.testFights) == 0 and W.L(d.guild and "Nothing from the guild yet. Fights arrive as members with WhoDidIt record them and come online - Share with guild asks now."
				or "Nothing counted yet. Every fight you save adds to it (demo fights too, marked test).")
			or W.L(hero and (UI.fame.per and "Nobody has hero points yet with 3 or more fights." or "Nobody has hero points yet.")
				or (UI.fame.per and "Nobody has blame points yet with 3 or more fights." or "Nobody has blame points yet."))) .. "|r"))
		return rows
	end
	colHead(rows, FAME_SPEC, { "#", "Player", "Points", hero and "Plays" or "Errors", "Fights", "Mostly", hero and "MVP" or "Worst", "Last seen" })
	local max = list[1].v > 0 and list[1].v or 1
	local pc = hero and C_GUILD or "|cffff7777"
	for i = 1, getn(list) do
		local it, p = list[i], list[i].p
		local r, g, b = W.ClassRGB(p.class)
		local top = C.TopKind(hero and p.hk or p.mk)
		local tip = {
			{ "Fights", p.fights .. "  (" .. W.LF("%s kills, %s deaths", p.kills, p.deaths) .. ")" },
			{ "Hero", W.LF("%s pts from %s plays", p.hero, p.saves) .. ((p.mvp > 0) and (", " .. W.LF("MVP %sx", p.mvp)) or "") },
			{ "Shame", W.LF("%s pts from %s mistakes", p.blame, p.mistakes) .. ((p.worst > 0) and (", " .. W.LF("most to blame %sx", p.worst)) or "") },
			" ",
			"|cffffd100" .. W.L(hero and "Plays by kind" or "Mistakes by kind") .. "|r",
		}
		local kl = kindLines(hero and p.hk or p.mk, hero and "|cff33ff33" or "|cffff7777")
		for j = 1, getn(kl) do tinsert(tip, kl[j]) end
		tinsert(tip, " ")
		tinsert(tip, "|cffffd100Click|r  their record in your chat   |cffffd100Ctrl-click|r  post it")
		tinsert(tip, "|cffffd100Right-click|r  open their record")
		local name = it.name
		tinsert(rows, cells(FAME_SPEC,
			{ C_DIM .. i .. ".|r", W.CName(name, p.class) .. (p.test and (" |cff33ccff" .. W.L("(test)") .. "|r") or ""), pc .. it.v .. "|r",
			  C_TIME .. (hero and p.saves or p.mistakes) .. "|r", C_DIM .. p.fights .. "|r",
			  top and ("|cffcccccc" .. W.L(top) .. "|r") or (C_DIM .. "-|r"),
			  ((hero and p.mvp or p.worst) > 0) and (C_YOU .. (hero and p.mvp or p.worst) .. "x|r") or (C_DIM .. "-|r"),
			  C_DIM .. (p.last or "") .. "|r" },
			{ bar = it.v / max, cr = r, cg = g, cb = b, ba = 0.3, tip = tip, tipTitle = name .. (p.test and (" " .. W.L("(test - from a demo fight)")) or "") .. " - " .. W.L("Hall of Fame"), name = name,
			  click = function(dd, button)
				if button == "RightButton" then UI.fame.who = name; UI:Refresh() return end
				C:Post(C:PlayerLines(name), (not IsControlKeyDown()) and "SELF" or nil)
			  end }))
	end
	return rows
end

function UI:FamePlayerRows(name)
	local C = W.Career
	local d = C.View()
	local p = d.players[name]
	local rows = {}
	tinsert(rows, row("|cffffd100< Back to the board|r", nil, { click = function() UI.fame.who = nil; UI:Refresh() end }))
	if not p then
		tinsert(rows, row(C_DIM .. W.LF("%s has no all-time record yet.", name) .. "|r"))
		return rows
	end
	local function per(v) return floor(v / math.max(1, p.fights) * 10 + 0.5) / 10 end
	head(rows, "|cffffd100" .. W.LF("%s's record  -  %s fights, %s kills, %s deaths", W.CName(name, p.class) .. (p.test and (" |cff33ccff" .. W.L("(test)") .. "|r") or "") .. "|cffffd100", p.fights, p.kills, p.deaths) .. "|r")
	tinsert(rows, row(C_GUILD .. W.L("Hero") .. "|r   " .. W.LF("%s pts from %s plays", p.hero, p.saves) .. ((p.mvp > 0) and ("   - " .. W.LF("MVP of %s fights", p.mvp)) or ""),
		C_DIM .. W.LF("%s a fight", per(p.hero)) .. "|r", { tipTitle = "Hero", tip = { "Points for game-saving plays: clutch heals, shields, taunts,\nbattle res, dispels, interrupts, surviving..." } }))
	tinsert(rows, row("|cffff7777" .. W.L("Shame") .. "|r   " .. W.LF("%s pts from %s mistakes", p.blame, p.mistakes) .. ((p.worst > 0) and ("   - " .. W.LF("most to blame in %s fights", p.worst)) or ""),
		C_DIM .. W.LF("%s a fight", per(p.blame)) .. "|r", { tipTitle = "Shame", tip = { "Points for mistakes: standing in fire, pulling aggro,\nbombing the raid, idling, low DPS..." } }))
	tinsert(rows, row(W.L("|cffffd100Click here to see this record in your chat|r") .. " " .. C_DIM .. W.L("(Ctrl-click: post it)") .. "|r", nil,
		{ click = function() C:Post(C:PlayerLines(name), (not IsControlKeyDown()) and "SELF" or nil) end }))
	head(rows, "Plays by kind")
	local hk = kindLines(p.hk, "|cff33ff33")
	if getn(hk) == 0 then tinsert(rows, row(C_DIM .. "None yet.|r")) end
	for i = 1, getn(hk) do tinsert(rows, row(hk[i][1], hk[i][2])) end
	head(rows, "Mistakes by kind")
	local mk = kindLines(p.mk, "|cffff7777")
	if getn(mk) == 0 then tinsert(rows, row(C_DIM .. "None yet.|r")) end
	for i = 1, getn(mk) do tinsert(rows, row(mk[i][1], mk[i][2])) end
	head(rows, "Their best plays")
	momentRows(rows, d.moments, false, name)
	head(rows, "Their worst blunders")
	momentRows(rows, d.blunders, true, name)
	return rows
end

function UI:RefreshFame()
	local C = W.Career
	local scope = UI.FameScope()
	C.scope = scope
	local d = C.View()
	local v = UI.fame.view
	-- left: everyone in the tally, click for their record
	local names = {}
	for name in pairs(d.players) do tinsert(names, name) end
	table.sort(names)
	leftHead:SetText("Raiders")
	leftCount:SetText(getn(names) .. "")
	local left = {}
	for i = 1, getn(names) do
		local name, p = names[i], d.players[names[i]]
		tinsert(left, { l = W.CName(name, p.class) .. (p.test and (" |cff33ccff" .. W.L("(test)") .. "|r") or ""), r = C_GUILD .. p.hero .. "|r " .. C_DIM .. "/|r |cffff7777" .. p.blame .. "|r",
			sel = (UI.fame.who == name), tipTitle = name, tip = { W.LF("Hero %s pts  /  Shame %s pts", p.hero, p.blame), "Click: open their record" },
			click = function() UI.fame.who = name; UI:Refresh() end })
	end
	if getn(left) == 0 then left = { { l = C_DIM .. "Nobody yet|r" } } end
	fightList:SetData(left, true)

	for i = 1, getn(UI.fameButtons) do
		local b = UI.fameButtons[i]
		local on = (not UI.fame.who) and ((i == 1 and v == "hero") or (i == 2 and v == "blame") or (i == 3 and v == "plays") or (i == 4 and v == "blunders"))
		UI.SkinSelect(b, on)
	end
	famePerBtn:SetText(W.LF("Per fight: %s", W.L(UI.fame.per and "|cff33ff33on|r" or "off")))
	UI.fameRoleBtn:SetText(W.LF("Role: %s", UI.fame.role and ("|cffffd100" .. W.L(C.ROLE_LABEL[UI.fame.role]) .. "|r") or W.L("all")))
	fameTestBtn:SetText(C.HasTest() and "|cff33ccffClear test data|r" or "|cff777777No test data|r")
	UI.fameScopeBtn:SetText(W.LF("Showing: %s", W.L((scope == "guild") and "|cff33ff33guild|r" or "|cffffd100mine|r")))
	if scope == "guild" then fameResetBtn:Hide(); fameTestBtn:Hide() else fameResetBtn:Show(); fameTestBtn:Show() end
	if W.GuildFame and W.GuildFame.Guild() then UI.fameShareBtn:Show() else UI.fameShareBtn:Hide() end

	local titles = { hero = "|cff33ff33Heroes|r", blame = "|cffff5555Hall of Shame|r", plays = "Best plays", blunders = "Worst blunders" }
	rTitle:SetText(W.L("Hall of Fame") .. "  " .. (UI.fame.who and W.CName(UI.fame.who, d.players[UI.fame.who] and d.players[UI.fame.who].class) or W.L(titles[v]))
		.. ((scope == "guild") and ("  |cff33ff33<" .. d.guild .. ">|r") or ("  |cff888888" .. W.L("(your fights)") .. "|r")))
	if scope == "guild" then
		local GF = W.GuildFame
		rInfo:SetText("|cffaaaaaa" .. W.LF("Since %s", d.since) .. "   |   " .. W.LF("%s fights from %s member(s) with WhoDidIt", d.fights, d.recorders or 0) .. "   |   "
			.. W.LF("%s raiders", getn(names)) .. "   |   " .. W.LF("your fights %s", GF.On() and W.L("shared") or ("|cffff9933" .. W.L("not shared") .. "|cffaaaaaa")) .. "|r")
		rVerdict:SetText(W.L("Every fight a guild member records adds here, also raids you weren't in. The same fight counts once.") .. "\n"
			.. W.L("|cff888888Members swap fights when they're online together: at login, after each fight, and with |cff33ff33Share with guild|cff888888.|r"))
	else
		rInfo:SetText("|cffaaaaaa" .. W.LF("Since %s", d.since) .. "   |   " .. W.LF("%s fights counted", d.fights)
			.. ((d.testFights > 0) and ("  |cff33ccff" .. W.LF("+ %s test", d.testFights) .. "|cffaaaaaa") or "") .. "   |   " .. W.LF("%s raiders", getn(names)) .. "|r")
		rVerdict:SetText("Every fight your WhoDidIt saved adds its hero and blame points here, for good - even after the fight itself is deleted.\n|cff888888Demo fights count as |cff33ccfftest|cff888888 data - |cffffd100Clear test data|cff888888 (bottom left) removes them. Click any line to post it.|r")
	end
	hintText:SetText("Click a line to see it in your chat  -  Ctrl-click: post it  -  right-click a player for their record")
	hintText:Show()

	local rows
	if UI.fame.who then rows = UI:FamePlayerRows(UI.fame.who)
	elseif v == "plays" or v == "blunders" then
		rows = {}
		head(rows, (v == "plays") and "The biggest game-saving plays of all time" or "The most costly mistakes of all time")
		momentRows(rows, (v == "plays") and d.moments or d.blunders, v == "blunders")
	else rows = UI:FameBoardRows(v) end
	local key = "fame" .. scope .. v .. tostring(UI.fame.who) .. tostring(UI.fame.per)
	mainList:SetData(rows, key == lastModeKey)
	lastModeKey = key
end

local lastTab
-- refresh, then shrink any translated button label that doesn't fit
function UI:Refresh()
	UI:RefreshNow()
	if W.Locale and W.Locale.lang ~= "en" then UI.FitAll() end
end
function UI:RefreshNow()
	if not f:IsVisible() then return end
	UI.ShowGrid(false)   -- only the Consumes tab uses the grid
	local db = WhoDidItDB

	local e = W.env
	-- the add-on lights: a coloured dot (green on, red off, grey optional and missing) and a quiet name
	local function yn(v, n, optional)
		return (v and "|cff44dd66" or (optional and "|cff666670" or "|cffee4444")) .. "\226\128\162|r |cff9a9aa4" .. n .. "|r"
	end
	envText:SetText(yn(e.nampower, "Nampower") .. "   " .. yn(e.superwow, "SuperWoW") .. "   " .. yn(e.twthreat or db.opts.queryThreat, W.L("Threat"))
		.. "   " .. yn(e.classicapi, "ClassicAPI", true) .. UI.OnlineText())
	UI:UpdateAML()
	UI.SetHeaderArt(nil)   -- each tab sets its own

	UI:ApplyMode()
	if UI.mode == "fame" then
		if W.Career then return UI:RefreshFame() end
		return UI:RefreshMissing()
	end
	if UI.mode ~= "fights" and not (W.Board and W.Logs and W.Marks and W.Loot) then return UI:RefreshMissing() end
	if UI.mode == "rankings" then return UI:RefreshRankings() end
	if UI.mode == "logs" then return UI:RefreshLogs() end
	if UI.mode == "marks" then return UI:RefreshMarks() end
	if UI.mode == "loot" then return UI:RefreshLoot() end
	lastModeKey = nil
	leftHead:SetText("Encounters")

	trashBtn:SetText(W.LF("Track trash: %s", W.L(db.opts.trackTrash and "|cff33ff33on|r" or "off")))
	local ann = db.opts.announce
	annBtn:SetText(W.LF("Auto summary: %s", W.L(ann == "channel" and "|cff33ff33on|r" or (ann == "self" and "me" or "off"))))
	autoBtn:SetText(W.LF("Shout-outs: %s", (db.opts.autoShout or "off") == "off" and W.L("off") or ("|cff33ff33" .. W.L(db.opts.autoShout) .. "|r")))
	local n = getn(db.fights)
	leftCount:SetText(W.LF("%s saved", n))

	fightList:SetData(UI:FightRows(), true)

	for i = 1, getn(UI.tabButtons) do
		local b = UI.tabButtons[i]
		UI.SkinSelect(b, b.id == UI.tab)
	end
	for i = 1, getn(UI.meterButtons) do
		local b = UI.meterButtons[i]
		if UI.tab == "meters" then b:Show() else b:Hide() end
		UI.SkinSelect(b, b.id == UI.meter)
	end
	for tab, list in pairs(UI.actionButtons) do
		for i = 1, getn(list) do
			if tab == UI.tab then list[i]:Show() else list[i]:Hide() end
		end
	end
	if UI.tab == "meters" or UI.actionButtons[UI.tab] then
		hintText:Hide()
	else
		hintText:SetText(HINTS[UI.tab] or "")
		hintText:Show()
	end

	local rec = UI:Current()
	if not rec then
		rTitle:SetText("No fight selected")
		rInfo:SetText("|cffaaaaaaNothing recorded yet|r")
		rVerdict:SetText("|cff888888Pull a raid boss, or click |cff33ccffDemo fight|cff888888 (bottom-left) to try every feature.|r")
		mainList:SetData(UI:EmptyRows())
		return
	end

	rTitle:SetText(rec.enc .. "  " .. W.L(RESULT[rec.result] or rec.result) .. (rec.demo and ("  |cff33ccff" .. W.L("(demo)") .. "|r") or "") .. UI.WouldRankText(rec))
	UI.SetHeaderArt(not rec.demo and rec.zone or nil)
	local info = { rec.zone or "", rec.date or "", W.LF("Duration %s", FmtTime(rec.dur)), W.LF("Deaths %s", getn(rec.deaths)) }
	if rec.healMana then tinsert(info, W.LF("Healer mana at wipe %s", pct(rec.healMana))) end
	rInfo:SetText("|cffaaaaaa" .. table.concat(info, "   |   ") .. "|r")
	local culprit = ""
	if rec.culprit then
		local b = rec.blame[1]
		culprit = "\n" .. W.L("|cffffd100Most to blame:|r") .. " " .. W.CName(b.name, b.class) .. " |cffaaaaaa(" .. W.LF("%s pts", b.pts) .. ")|r"
	end
	rVerdict:SetText((rec.result == "KILL" and "|cff33ff33" or "|cffff7777") .. W.LT(rec.verdict or "") .. "|r" .. culprit .. UI.ClearText(rec, culprit == ""))

	local rows
	if UI.tab == "summary" and UI.cause then rows = UI:CauseRows(rec, UI.cause)
	elseif UI.tab == "summary" then rows = UI:SummaryRows(rec)
	elseif UI.tab == "deaths" then rows = UI:DeathRows(rec)
	elseif UI.tab == "mistakes" then rows = UI:MistakeRows(rec)
	elseif UI.tab == "threat" then rows = UI:ThreatRows(rec)
	elseif UI.tab == "meters" then rows = UI:MeterRows(rec)
	elseif UI.tab == "consumes" then rows = UI:ConsumeRows(rec)
	elseif UI.tab == "heroes" then rows = UI:HeroRows(rec)
	else rows = UI:TimelineRows(rec) end

	local key = UI.tab .. (UI.tab == "meters" and UI.meter or "") .. tostring(UI.selIdx) .. tostring(UI.detail) .. tostring(UI.cause)
		.. ((UI.tab == "timeline" and UI.tl) and (tostring(UI.tl.who) .. tostring(UI.tl.t)) or "")
	if UI.tab == "consumes" then
		UI.ShowGrid(true)
		consList:SetData(rows, key == lastTab)
	else
		mainList:SetData(rows, key == lastTab)
	end
	lastTab = key
	-- a focused timeline: put the moment a few rows from the top
	if UI.tlScrollTo then
		local off = math.max(0, math.min(mainList:MaxOffset(), UI.tlScrollTo - 4))
		UI.tlScrollTo = nil
		mainList.offset = off
		mainList:Refresh()
	end
end

------------------------------------------------------------------ hooks from the tracker

function UI:Toggle()
	if f:IsVisible() then
		f:Hide()
	else
		if W.Tracker.fight then UI.selIdx = 0 end
		UI.liveRec = nil
		f:Show()   -- (OnShow refreshes it)
	end
end

function UI:Open()
	if f:IsVisible() then UI:Refresh() else f:Show() end   -- (OnShow refreshes it)
end

function UI:ShowFight(idx)
	UI.selIdx = idx
	UI.detail = nil; UI.cause = nil
	UI.tab = "summary"
	UI:Open()
end

function UI:EmptyRows()
	local rows = {}
	head(rows, "Getting started")
	tinsert(rows, row("Fights are recorded automatically when your group engages a raid boss."))
	tinsert(rows, row("|cff33ccffDemo fight|r (bottom-left) adds two sample fights so you can try every tab right now."))
	tinsert(rows, row("Shift-click |cff33ccffDemo fight|r to watch a fight being analysed live."))
	tinsert(rows, row(" "))
	head(rows, "Before your first raid")
	tinsert(rows, row("Mark your main tanks:  |cffffd100/wdi tank <name>|r  (or right-click a name in Meters)"))
	tinsert(rows, row("Pick where posts go with the |cffffd100Post to|r button (bottom left), or |cffffd100/wdi channel <name>|r"))
	tinsert(rows, row("Keep the boss targeted during the fight so threat % gets recorded."))
	tinsert(rows, row(" "))
	head(rows, "Your setup")
	local e = W.env
	local function yn(v) return W.L(v and "|cff33ff33found|r" or "|cffff3333missing|r") end
	tinsert(rows, row("Nampower: " .. yn(e.nampower) .. "     SuperWoW: " .. yn(e.superwow) .. "     TWThreat: " .. W.L(e.twthreat and "|cff33ff33found|r" or "|cff888888not loaded (server queries used)|r")))
	local miss = W.MissingExtras()
	if getn(miss) > 0 then
		tinsert(rows, row(W.L("|cffff9933Missing from your WhoDidIt folder:|r") .. " " .. UI.LJoin(miss)))
		tinsert(rows, row("   " .. W.LF("To fix it, %s, then %s.", W.L(W.SYNC_HOWTO), W.L(W.RESTART_HINT))))
	else
		tinsert(rows, row(W.L("Built in (raid packs, Chronicle logger, RollFor, DopingControl): |cff33ff33all there|r") .. "  " .. C_DIM .. W.L("raid times come from the master feed") .. "|r"))
	end
	tinsert(rows, row("ClassicAPI: " .. W.L(e.classicapi and "|cff33ff33found|r" or "|cff999999not installed - optional extra, /wdi classicapi shows what it adds and how to get it|r"),
		nil, { click = function() W:ClassicApiInfo() end }))
	tinsert(rows, row("|cff888888All commands: /wdi help|r"))
	return rows
end

function UI:OnFightStart()
	if f:IsVisible() then
		UI.selIdx = 0
		UI.liveRec = nil
		UI:Refresh()
	end
end

function UI:OnFightEnd()
	UI.liveRec = nil
	if UI.selIdx == 0 then UI.selIdx = 1 end
	if not f:IsVisible() then return end
	UI.detail = nil; UI.cause = nil
	UI:Refresh()
end

f:SetScript("OnShow", function() UI:Refresh() end)

-- The window is built in English while the files load; the language is only known
-- at ADDON_LOADED (Locale.lua), which calls this: every label and button gets its
-- translation, the mode buttons are laid out again and the flags show the language.
function UI.Relabel()
	local function walk(fr)
		local kind = fr.GetObjectType and fr:GetObjectType()
		if kind == "Button" and fr.GetText then
			local t = fr:GetText()
			if t then fr:SetText(W.L(t)) end
		end
		local regions = { fr:GetRegions() }
		for i = 1, getn(regions) do
			local r = regions[i]
			if r.GetObjectType and r:GetObjectType() == "FontString" then
				local t = r:GetText()
				if t then r:SetText(W.L(t)) end
			end
		end
		local kids = { fr:GetChildren() }
		for i = 1, getn(kids) do walk(kids[i]) end
	end
	walk(f)
	UI.LayoutModes()
	UI.FlagIdle()
end

-- a translated label wider than its button: the next smaller font, then the
-- smallest (English labels fit; this only runs for the other languages)
-- (UI.FIT, the three label sizes, is with the fonts at the top)
function UI.Fit(b)
	if not (b.GetTextWidth and b.SetTextFontObject) then return end
	local room = b:GetWidth() - 8
	local start = b.wdiLevel or 1
	for lv = start, 3 do
		local set = UI.FIT[lv]
		local fo = UI.FONTS[set[1]] and getglobal(UI.FONTS[set[1]])
		if fo then
			b:SetTextFontObject(fo)
			if b.SetHighlightFontObject then b:SetHighlightFontObject(UI.FO(set[2])) end
			if b.SetDisabledFontObject then b:SetDisabledFontObject(UI.FO(set[3])) end
			if (b:GetTextWidth() or 0) <= room then return end
		end
	end
end
function UI.FitAll()
	if not f:IsVisible() then return end
	for i = 1, getn(UI.allBtns) do
		local b = UI.allBtns[i]
		if b:IsVisible() then UI.Fit(b) end
	end
end

-- live view: rebuild the in-progress report while it's on screen. That's the most expensive
-- thing WhoDidIt does mid-fight (the whole analysis, then every row), so the next rebuild
-- waits 40 times as long as the last one took (at most 2.5% of the time) and never comes
-- sooner than 1.5s after it
UI.liveNext = 0
W:Every(0.25, function()
	if not f:IsVisible() then return end
	local now = GetTime()
	if now < UI.liveNext then return end
	local clock = debugprofilestop
	local t0 = clock and clock()
	if UI.mode == "logs" or UI.mode == "marks" or UI.mode == "loot" then
		UI:Refresh()   -- unsaved line count / mobs in range and current marks
	elseif UI.mode == "fights" and W.Tracker.fight then
		if UI.selIdx == 0 then UI.liveRec = W.Analyzer:Build(W.Tracker.fight, false) end
		UI:Refresh()
	end
	local took = t0 and (clock() - t0) / 1000 or 0
	UI.liveNext = now + math.max(1.5, took * 40)
end)
