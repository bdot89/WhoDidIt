-- The coffee button in the header (UI.lua), offline: the real window files on OctoBG's stand-in client.
-- Run from the WhoDidIt folder:  ..\DmorphOcto\tools\LuaHost\bin\LuaHost.exe tests/coffee.lua
dofile("../OctoBG/tests/mock.lua")
-- what this client has and OctoBG's stand-in doesn't
do
  local mt = getmetatable(UIParent)
  local old = mt.__index
  mt.__index = function(w, k)
    if k == "SetGradientAlpha" then return function() end end
    return old(w, k)
  end
end
GetAddOnMetadata = GetAddOnMetadata or function() return "test" end
GetLocale = GetLocale or function() return "enUS" end
tinsert, tremove, floor, getn = table.insert, table.remove, math.floor, table.getn
for _, f in ipairs({ "Core.lua", "Locale.lua", "Locales/Window.lua", "Data.lua", "UI.lua" }) do dofile(f) end
local W, UI = WhoDidIt, WhoDidIt.UI
UI.Refresh = function() end   -- (the lists: not what this is about)
-- (the test program's Lua is newer than the game's: no "arg" table, so the same thing without it)
W.LF = function(q, a, b) return string.format(W.L(q), a, b) end
local n, bad = 0, 0
local function check(ok, what) n = n + 1 if not ok then bad = bad + 1 print("FAIL  " .. what) end end
local b, box, f = UI.coffeeBtn, UI.coffeeBox, UI.frame
local p = b.point
check(b.w == 22 and b.h == 22 and p[1] == "RIGHT" and p[3] == "LEFT" and p[4] < 0, "22 px, left of the close button")
local close = p[2]
check(close.point[1] == "TOPRIGHT" and b.level > close.level, "next to the X, above what's around it")
local fame = UI.ModeButton("fame")
check(fame.point[2] == b and fame.point[4] < 0, "Hall of Fame ends before it")
-- the tabs still fit: from the first one to the button
local tabs = 0
for i = 1, table.getn(UI.modeButtons) do tabs = tabs + UI.modeButtons[i].w + 4 end
check(tabs < f.w - 68, "the tabs leave it room")
check(io.open("media/coffee.tga", "rb") ~= nil and UI.COFFEE_ICON == "Interface\\AddOns\\WhoDidIt\\media\\coffee", "the picture is there")
check(not box.shown, "closed at the start")
f:Show() check(not box.shown, "opening the window doesn't open it")
local chat, printed = table.getn(Mock.chat), table.getn(Mock.printed)
local function click(x) Mock.Run(x, "OnClick", "LeftButton") end
click(b) check(box.shown and box.link:GetText() == "https://buymeacoffee.com/bdot89", "a click opens it, with the link")
click(b) check(not box.shown, "a second click closes it")
click(b) Mock.Run(box.link, "OnEscapePressed") check(not box.shown, "Escape closes it")
click(b) f:Hide() Mock.Run(box, "OnHide")   -- (the client tells the children too)
f:Show() check(not box.shown, "closed with the window, not back with it")
click(b) box.link:SetText("x") check(box.link:GetText() == UI.COFFEE, "the link can't be typed over")
CopyToClipboard = nil click(box.copy) check(box.said.text == "Press Ctrl+C, then paste it in your browser.", "without ClassicAPI: marked")
local got CopyToClipboard = function(t) got = t return string.len(t) end
click(box.copy) check(got == UI.COFFEE and box.said.text == "Copied. Paste it in your browser with Ctrl+V.", "with ClassicAPI: copied")
CopyToClipboard = function() error("no") end click(box.copy) check(string.find(box.said.text, "^Press"), "a failed copy says so")
-- the mouse over it: the big panel
local hv = UI.coffeeHover
if box.shown then click(b) end
Mock.Run(b, "OnEnter")
check(hv.shown and hv.lines[1].text == "Support our projects!" and hv.lines[1].font[2] == 22 and table.getn(hv.lines) == 10 and hv.lines[10].font[2] == 12, "the mouse over it shows the big panel")
check(hv.point[1] == "TOPRIGHT" and hv.point[2] == b and hv.point[3] == "BOTTOMRIGHT" and hv.w >= 330 and hv.h > 100, "under the button, right edges in line")
Mock.Run(b, "OnLeave") check(not hv.shown, "gone when the mouse leaves")
Mock.Run(b, "OnEnter") click(b) check(not hv.shown and box.shown, "a click: the link box in its place")
Mock.Run(b, "OnEnter") check(not hv.shown, "not over the open link box")
click(b) Mock.Run(b, "OnEnter") f:Hide() Mock.Run(hv, "OnHide") f:Show() check(not hv.shown, "gone with the window")
-- the active hours in the player's own clock, green while it is that time
do
  local was, loc, utc, mon = date, nil, nil, "12"
  date = function(q) return q == "%H:%M" and loc or q == "!%H:%M" and utc or q == "!%m" and mon or was(q) end
  local function is(l, u, m, text, green, what)
    loc, utc, mon = l, u, m
    local t, on = UI.CoffeeActive()
    check(string.find(t, text, 1, true) and (on and true or false) == green, what .. ": " .. t)
  end
  is("12:00", "12:00", "12", "all day, most of all 20:00 - 00:00", false, "UK winter noon")
  is("21:30", "21:30", "12", "all day, most of all 20:00 - 00:00", true, "UK winter evening")
  is("00:00", "00:00", "12", "most of all", false, "midnight is over")
  is("21:30", "20:30", "07", "all day, most of all 20:00 - 00:00", true, "UK summer evening")
  is("16:00", "21:00", "12", "all day, most of all 15:00 - 19:00", true, "New York")
  is("02:00", "20:30", "01", "all day, most of all 01:30 - 05:30", true, "India, half an hour off, next day")
  Mock.Run(b, "OnEnter") check(hv.lines[6].text == "About 530 hours of work on all my add-ons" and hv.lines[7].color[1] == 0.55, "the panel: hours, green in the active ones")
  loc, utc = "12:00", "12:00"
  Mock.Run(b, "OnEnter") check(hv.lines[7].color[1] == 1 and string.find(hv.lines[7].text, "most of all"), "worked out again at the next mouse-over: white")
  Mock.Run(b, "OnLeave")
  date = was
  check(UI.CoffeeActive() == "Active and replying all day", "no readable clock: no times")
end
click(b) check(box.w == 440 and box.h >= 210 and box.link.w == 312 and box.link.font[2] == 13, "the bigger link box") click(b)
check(table.getn(Mock.chat) == chat and table.getn(Mock.printed) == printed, "nothing in chat")
print("tabs " .. fame.w .. " wide")
print((bad == 0 and "ok" or "FAILED") .. "  " .. (n - bad) .. " of " .. n)
