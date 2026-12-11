-- The loot threshold is the leader's: switching the loot method must pass it on (11 Dec 2026).
-- The 1.12 client sends 2 (green) when SetLootMethod gets no threshold.
local sent, threshold, master
RollFor = {
  getn = table.getn,
  target_name = function() return "Boss" end, target_dead = function() return false end,
  is_master_loot = function() return master end,
  table_contains_value = function(t, v) for _, x in pairs(t) do if x == v then return true end end return false end,
  api = { GetRealZoneText = function() return "Zone" end, GetLootThreshold = function() return threshold end,
    SetLootMethod = function(method, a, b) if method == "master" then sent = b or 2 else sent = a or 2 end end },
}
local dir = wdi_dir or "."
dofile(dir .. "/RollFor/src/AutoMasterLoot.lua")
dofile(dir .. "/RollFor/src/AutoGroupLoot.lua")
local config = { auto_master_loot = function() return true end, auto_group_loot = function() return true end }
local bosses = { Zone = { "Boss" } }
local me = { is_leader = function() return true end, get_name = function() return "Me" end }
for q = 2, 5 do
  threshold, sent, master = q, nil, false
  RollFor.AutoMasterLoot.new(config, bosses, me).on_player_target_changed()
  assert(sent == q, "master loot changed the threshold")
  sent, master = nil, true
  local g = RollFor.AutoGroupLoot.new({ get_items = function() return { 1 } end }, config, bosses, me)
  g.on_loot_opened() g.on_loot_slot_cleared()
  assert(sent == q, "group loot changed the threshold")
end
print("loot threshold: kept at every quality")
