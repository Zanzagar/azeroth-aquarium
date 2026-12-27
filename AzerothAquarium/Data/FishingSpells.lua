-- Spell IDs named "Fishing" on skill line 356 in WoW Forever build 1.60.1.71139's client tables
-- (docs/research/forever-api.md summary, from wago.tools SkillLineAbility for product wowf).
-- Two rank chains exist; which one a cast actually carries is a capture question (the probe
-- records UNIT_SPELLCAST_SENT, whose spellID is plain on Forever).
local _, ns = ...

ns.FISHING_SPELLS = {
  [7620] = true, [7731] = true, [7732] = true, [18248] = true,               -- classic rank chain
  [1240948] = true, [1240959] = true, [1240970] = true, [1240983] = true,    -- second chain
}

-- Those of them that throw a line: they summon the bobber (SpellEffect 50, object 35591), ask for a fishing pole in the hand
-- (SpellEquippedItems: class 2, subclass 20) and last 30 s. The second chain opens the recipe window instead (effect 47).
-- wago.tools rows of build 1.60.1.71619: docs/research/fishing-ui-addons.md sections 10 and 11. The fishing row
-- (Adapters/Line.lua) asks for a cast. "While fishing" (K46) still counts all eight until P52 is answered.
ns.FISHING_CASTS = { [7620] = true, [7731] = true, [7732] = true, [18248] = true }
