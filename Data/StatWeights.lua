-- Enso · cuánto vale un punto de cada estadística (Mejoras en la subasta)
-- Datos propios de Enso, sin copiar de ningún addon: son un punto de partida
-- que se afina jugando. Las claves son las de GetItemStats; DPS_MELEE y
-- DPS_RANGED pesan ITEM_MOD_DAMAGE_PER_SECOND_SHORT según la ranura del arma.
local _, ns = ...

local STR, AGI = "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT"
local STA, INT = "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_INTELLECT_SHORT"
local SPI = "ITEM_MOD_SPIRIT_SHORT"
local AP, RAP = "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT"
local HIT, CRIT = "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_CRIT_RATING_SHORT"
local SP, HEAL = "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT"
local MP5 = "ITEM_MOD_MANA_REGENERATION_SHORT"
local DEF = "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT"
local DODGE, PARRY = "ITEM_MOD_DODGE_RATING_SHORT", "ITEM_MOD_PARRY_RATING_SHORT"
local BLOCK = "ITEM_MOD_BLOCK_RATING_SHORT"
local ARMOR = "RESISTANCE0_NAME"

ns.STAT_WEIGHTS = {
	arch = {
		MELEE_AGI = { [AGI] = 1, [STR] = 0.5, [AP] = 0.5, [STA] = 0.3, [HIT] = 1.2, [CRIT] = 1,
			DPS_MELEE = 2.5, [ARMOR] = 0.01 },
		MELEE_STR = { [STR] = 1, [AGI] = 0.6, [AP] = 0.5, [STA] = 0.3, [HIT] = 1.1, [CRIT] = 0.9,
			DPS_MELEE = 2.5, [ARMOR] = 0.01 },
		TANK = { [STA] = 1, [ARMOR] = 0.05, [DEF] = 1.2, [DODGE] = 1, [PARRY] = 0.8, [BLOCK] = 0.5,
			[STR] = 0.5, [AGI] = 0.6, [HIT] = 0.4, DPS_MELEE = 1 },
		CASTER = { [SP] = 1, [INT] = 0.6, [HIT] = 1, [CRIT] = 0.8, [SPI] = 0.3, [STA] = 0.3,
			[MP5] = 0.8, DPS_RANGED = 1 },
		HEALER = { [HEAL] = 1, [SP] = 0.5, [INT] = 0.6, [SPI] = 0.5, [MP5] = 1, [STA] = 0.3,
			[CRIT] = 0.4, DPS_RANGED = 0.5 },
		HUNTER = { [AGI] = 1, [RAP] = 0.5, [AP] = 0.4, [HIT] = 1.1, [CRIT] = 0.9, [STA] = 0.3,
			[INT] = 0.2, DPS_RANGED = 2, DPS_MELEE = 0.3 },
	},
	-- arquetipo de cada árbol de talentos, en el orden del juego
	trees = {
		WARRIOR = { "MELEE_STR", "MELEE_STR", "TANK" },
		PALADIN = { "HEALER", "TANK", "MELEE_STR" },
		HUNTER = { "HUNTER", "HUNTER", "HUNTER" },
		ROGUE = { "MELEE_AGI", "MELEE_AGI", "MELEE_AGI" },
		PRIEST = { "HEALER", "HEALER", "CASTER" },
		SHAMAN = { "CASTER", "MELEE_STR", "HEALER" },
		MAGE = { "CASTER", "CASTER", "CASTER" },
		WARLOCK = { "CASTER", "CASTER", "CASTER" },
		DRUID = { "CASTER", "MELEE_AGI", "HEALER" },
	},
	-- sin talentos (antes del nivel 10)
	general = {
		WARRIOR = "MELEE_STR", PALADIN = "MELEE_STR", HUNTER = "HUNTER", ROGUE = "MELEE_AGI",
		PRIEST = "CASTER", SHAMAN = "MELEE_STR", MAGE = "CASTER", WARLOCK = "CASTER", DRUID = "CASTER",
	},
	fallback = "MELEE_STR",
}
