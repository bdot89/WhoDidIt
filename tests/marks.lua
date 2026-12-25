-- Auto marker, offline: the real PackData.lua + Marks.lua against a small fake world (units by GUID, a
-- "server" that can lose marks). MARKS_FILE: another Marks.lua to run instead (to compare with an old one).
-- Run on DmorphOcto's LuaHost from the WhoDidIt folder:  ..\DmorphOcto\tools\LuaHost\bin\LuaHost.exe tests/marks.lua
local unpack = unpack
UNKNOWNOBJECT = "Unknown"
local now, zone, inst, units, icon, alias, raid, drop, mods = 0, "", "party", {}, {}, {}, 0, 0, false
local function U(u) if u == nil then return end
  local m = string.sub(u, 1, 4) == "mark" and tonumber(string.sub(u, 5))
  local g = m and icon[m] or alias[u] or u
  return units[g], g end
function UnitExists(u) local x, g = U(u) if x then return 1, g end end
function UnitName(u) local x = U(u) return x and x.name end
function UnitIsDead(u) local x = U(u) return x and x.dead end
function UnitCanAttack(_, u) local x = U(u) return x and not x.friend end
function UnitPlayerControlled(u) local x = U(u) return x and x.pet end
function UnitAffectingCombat(u) local x = U(u) return x and x.combat end
function UnitCreatureType(u) local x = U(u) return x and x.type or "Humanoid" end
function UnitClassification(u) local x = U(u) return x and x.cls or "elite" end
function UnitReaction(u) local x = U(u) return x and x.react or 2 end
function UnitPowerType(u) local x = U(u) return x and x.mana and 0 or 1 end
function UnitManaMax(u) local x = U(u) return x and x.mana and 1000 or 0 end
function UnitHealthMax(u) local x = U(u) return x and x.hp or 100 end
function UnitHealth(u) return UnitHealthMax(u) end
function UnitPosition(u) local x = U(u) if x and x.x then return x.x, x.y, x.z or 0 end end
function GetRaidTargetIndex(u) local _, g = U(u) for i = 1, 8 do if icon[i] == g then return i end end end
local sent = 0
function SetRaidTarget(u, m, loc)
  local _, g = U(u)
  sent = sent + 1
  if drop > 0 then drop = drop - 1 return end
  for i = 1, 8 do if icon[i] == g then icon[i] = nil end end
  if m > 0 then icon[m] = g end
end
function GetNumRaidMembers() return raid end
function GetNumPartyMembers() return 0 end
function IsRaidLeader() return true end IsRaidOfficer = IsRaidLeader IsPartyLeader = IsRaidLeader
function GetRealZoneText() return zone end function GetSubZoneText() return "" end
function IsInInstance() return inst ~= "none", inst end
function GetTime() return now end function IsAddOnLoaded() end
function CheckInteractDistance() return true end function SendAddonMessage() end
function IsShiftKeyDown() return mods end function IsControlKeyDown() return mods end function IsAltKeyDown() end
date = os.date
StaticPopupDialogs, SlashCmdList = {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
UIErrorsFrame = DEFAULT_CHAT_FRAME
function getglobal(n) return _G[n] end

local handlers, timers, said
local function load()
  handlers, timers, said = {}, {}, ""
  units, icon, alias, raid, drop, mods = { player = { name = "Me", x = 0, y = 0, friend = true } }, {}, {}, 0, 0, false
  WhoDidItDB = { marks = { opts = { smart = true, smartAsked = true, mouseover = true } } }
  WhoDidIt = { env = { superwow = true }, Data = { DUNGEON_BOSS = { ["The Boss"] = true } },
    L = function(s) return s end, LF = string.format, Print = function(s) said = s end, CanLead = function() return true end,
    On = function(_, e, f) handlers[e] = handlers[e] or {} table.insert(handlers[e], f) end,
    Every = function(_, i, f) table.insert(timers, { i = i, at = now + i, f = f }) end }
  dofile("PackData.lua")
  dofile(os.getenv("MARKS_FILE") or "Marks.lua")
  for _, f in ipairs(handlers.ADDON_LOADED) do f("WhoDidIt") end
  return WhoDidIt.Marks
end
local function fire(e, a) for _, f in ipairs(handlers[e] or {}) do f(a) end end
local function run(sec) local stop = now + sec
  while now < stop do now = now + 0.05 for _, t in ipairs(timers) do if now >= t.at then t.at = now + t.i t.f() end end end end
local function spawn(g, u) units[g] = u fire("UNIT_MODEL_CHANGED", g) return g end
local function hover(g) alias.mouseover = g fire("UPDATE_MOUSEOVER_UNIT") end
local bad, count = 0, 0
local function check(ok, what) count = count + 1 if not ok then bad = bad + 1 print("FAIL  " .. what) end end
local function G(entry, n) return string.format("0xF130%06X%06X", entry, n) end

-- 1. every pack that ships: hovering any of its mobs puts its marks up, also right after another pack's fight
do
  local M = load()
  local packs, wrong = 0, 0
  for pass = 1, 2 do
    for _, p in ipairs(WDI_MARKDATA.packs) do
      zone = p[1] if zone ~= M.zone then fire("ZONE_CHANGED_NEW_AREA") end
      -- (marks of the pack before are still up on mobs that stayed alive)
      local want, first = {}, nil
      for j = 1, table.getn(p[3]), 3 do
        local g = p[3][j]
        units[g] = units[g] or { name = p[3][j + 1 + 1], x = 0, y = 0 }
        local name, pack = M:Find(zone, g)
        if name == p[2] then want[g] = pack.mobs[g] first = first or g end
      end
      if first then
        packs = packs + 1
        fire("PLAYER_REGEN_ENABLED")
        mods = true hover(first) run(3) mods = false hover(nil) run(0.3)
        local per = {}
        for g, m in pairs(want) do if m > 0 then per[m] = (per[m] or 0) + 1 end end
        for g, m in pairs(want) do
          if m > 0 and per[m] == 1 and GetRaidTargetIndex(g) ~= m then wrong = wrong + 1 print("   " .. p[1] .. " / " .. p[2] .. " " .. g .. " wants " .. m .. " has " .. (GetRaidTargetIndex(g) or "none")) break end
        end
      end
    end
  end
  print("packs marked: " .. packs .. ", wrong: " .. wrong)
  check(wrong == 0, "every shipped pack gets its marks")
end

-- 2. a 5-man, which has no data: the pack, and only the pack
local function dungeon()
  local M = load() zone = "Scholomance" inst = "party" fire("PLAYER_ENTERING_WORLD")
  local p = {
    a = spawn(G(1, 1), { name = "Skeletal Guardian", x = 0, y = 20, hp = 500 }),
    b = spawn(G(2, 2), { name = "Dark Caster", x = 5, y = 22, hp = 300, mana = true }),
    c = spawn(G(3, 3), { name = "Shadow Priest", x = 9, y = 25, hp = 300, mana = true }),
    d = spawn(G(4, 4), { name = "Corpse", x = 12, y = 30, hp = 50, cls = "normal" }),
    boss = spawn(G(5, 5), { name = "The Boss", x = 3, y = 24, hp = 9000 }),
    rat = spawn(G(6, 6), { name = "Rat", x = 2, y = 21, type = "Critter" }),
    far = spawn(G(7, 7), { name = "Skeletal Guardian", x = 0, y = 45, hp = 500 }),
    pet = spawn("0xF140000008000008", { name = "Wolf", x = 1, y = 20, pet = true }) }
  return M, p
end
local I = GetRaidTargetIndex
do
  local M, p = dungeon()
  mods = true hover(p.a) run(1)
  check(I(p.c) == 8 and I(p.b) == 7 and I(p.a) == 6 and I(p.d) == 5 and I(p.boss) == 4, "5-man: healer, caster, melee, weak one, boss")
  check(not I(p.rat) and not I(p.far) and not I(p.pet), "5-man: no critter, no pet, not the next pack")
  -- the keys after the mouse
  M, p = dungeon() hover(p.a) run(1) check(not I(p.a), "nothing without the keys")
  mods = true run(0.3) check(I(p.c) == 8, "keys pressed while already over the mob")
  -- marks that get lost on the way
  M, p = dungeon() drop = 5 mods = true hover(p.a) run(3) check(I(p.c) == 8 and I(p.boss) == 4, "lost marks are sent again")
  local s = sent run(5) check(sent == s, "and then it stops")
  -- the next pack while the last one's marks are still on living mobs, after a fight ended
  mods = false run(0.2) fire("PLAYER_REGEN_ENABLED") mods = true hover(p.far) run(1) check(I(p.far) == 8, "skull moves on to the next pack")
  -- a fight: icons on fought mobs outside the pack stay, the pack gets the free ones
  M, p = dungeon() units[p.far].combat = true icon[8] = p.far mods = true hover(p.a) run(1)
  check(I(p.far) == 8 and I(p.c) == 7 and I(p.b) == 6, "an icon in a fight is not taken by the mouse")
  -- hand-set marks: the mouse leaves them, the key doesn't
  M, p = dungeon() icon[5] = p.c mods = true hover(p.a) run(1) check(I(p.c) == 5 and I(p.b) == 8, "mouse keeps a hand-set mark")
  mods = false M:MarkGroup() run(1) check(I(p.c) == 8, "the key marks the pack anew")
  -- someone changes a mark right after: not fought over
  icon[8] = nil icon[1] = p.c run(5) check(I(p.c) == 1, "a mark changed by hand stays")
  M, p = dungeon() alias.target = p.a hover(nil) M:MarkNext() run(1) check(I(p.c) == 8, "next pack in a 5-man: the closest")
  units[p.a].combat, units[p.far].combat = true, true M:ClearMarks() hover(p.a) M:MarkGroup() run(1)
  check(I(p.a) and I(p.far) and not I(p.b), "in a fight: the mobs that are fighting")
  M, p = dungeon() inst = "none" mods = true hover(p.a) run(1) check(not I(p.a), "outside instances the mouse marks saved packs only") inst = "party"
end
-- 3. late names and zones
do
  local M = load() zone = "Blackwing Lair" fire("PLAYER_ENTERING_WORLD")
  local g = spawn(G(0x2A5A, 1), { name = "Unknown" }) run(2) units[g].name = "Lord Victor Nefarius" run(1)
  check(I(g) == 2, "smart mark once the name is known")
  M = load() zone = "Blackrock Mountain" fire("PLAYER_ENTERING_WORLD")
  g = spawn(G(0x2A5A, 1), { name = "Lord Victor Nefarius" }) zone = "Blackwing Lair" run(1.5)
  check(I(g) == 2, "smart mark when the zone name comes late")
  M = load() zone = "Somewhere" local q = WDI_MARKDATA.packs[20]
  units[q[3][1]] = { name = "x", x = 0, y = 0 } check(M:Find(zone, q[3][1]) == q[2], "pack found under another zone's name")
end
-- 3b. WhoDidIt's own marks over the shipped data (M.FIXES): every one lands, each icon once per pack
if not os.getenv("MARKS_FILE") then
  local M, n = load(), 0
  for z, packs in pairs(M.FIXES) do for name, marks in pairs(packs) do
    local icons = {}
    for g, m in pairs(M.builtin[z][name].mobs) do
      check(marks[g] == m and not icons[m], "fix " .. name .. " " .. g) icons[m] = true n = n + 1
    end
    for g in pairs(marks) do check(M.builtin[z][name].mobs[g], "fix for a mob not in " .. name) end
  end end
  print("own marks over the data: " .. n)
end
-- 4. looking around against the real packs: LEARNED_FILE has positions noted in game (marks.learned)
if os.getenv("LEARNED_FILE") then
  dofile(os.getenv("LEARNED_FILE"))
  for z, seen in pairs(LEARNED) do
    local M = load() zone = "x" inst = "raid"
    for g, r in pairs(seen) do spawn(g, { name = r.n, x = r.x, y = r.y, z = r.z, hp = r.hp, mana = r.m }) end
    local n, full, extra, miss = 0, 0, 0, 0
    for _, p in ipairs(WDI_MARKDATA.packs) do
      local set, size, all = {}, 0, true
      for j = 1, table.getn(p[3]), 3 do set[p[3][j]] = true size = size + 1 if not seen[p[3][j]] then all = false end end
      if p[1] == z and all and size > 1 then
        n = n + 1
        local got, x = 0, 0
        for _, e in ipairs(M:PackAround(p[3][1])) do if set[e.g] then got = got + 1 else x = x + 1 end end
        if got >= math.min(size, 8) then full = full + 1 else miss = miss + 1 end
        if x > 0 then extra = extra + 1 end
        if os.getenv("VERBOSE") then print("   ", p[2], "size " .. size, "found " .. got, "others " .. x) end
      end
    end
    print(z .. ": " .. n .. " packs with positions, whole pack found " .. full .. ", with neighbours " .. extra)
  end
end
print((bad == 0 and "ok" or "FAILED") .. "  " .. (count - bad) .. " of " .. count)
