-- Spell IDs named "Fishing" on skill line 356 in WoW Forever build 1.60.1.71139's client tables
-- (docs/research/forever-api.md summary, from wago.tools SkillLineAbility for product wowf).
-- Two rank chains exist; which one a cast actually carries is a capture question (the probe
-- records UNIT_SPELLCAST_SENT, whose spellID is plain on Forever).
local _, ns = ...

ns.FISHING_SPELLS = {
  [7620] = true, [7731] = true, [7732] = true, [18248] = true,               -- classic rank chain
  [1240948] = true, [1240959] = true, [1240970] = true, [1240983] = true,    -- second chain
}
