class_name AdventureData
extends RefCounted

## Races, classes and fixed stat blocks for the co-op adventure mode.

enum Race { HUMANO, ELFO, ENANO, ORCO }

const MAX_PLAYERS := 4
const AI_OWNER_ID := 0
const DEFAULT_COMPANION_RACE := Race.ELFO
const DEFAULT_COMPANION_CLASS := 1 # Arquero
# Extra local ally bots beyond the first configurable one (preset loadouts).
const BOT_LOADOUTS: Array[Dictionary] = [
	{"race": Race.ELFO, "unit_class": TacticsGame.UnitClass.ARCHER},
	{"race": Race.ENANO, "unit_class": TacticsGame.UnitClass.WARRIOR},
	{"race": Race.HUMANO, "unit_class": TacticsGame.UnitClass.MAGE},
]

const RACES: Array[Dictionary] = [
	{"name": "Humano", "desc": "Equilibrado: +2 PV, +1 ATQ, +1 INIC.", "hp": 2, "atk": 1, "def": 0, "move": 0, "init": 1},
	{"name": "Elfo", "desc": "Certero y ágil: +2 ATQ, -2 PV, +2 INIC.", "hp": -2, "atk": 2, "def": 0, "move": 0, "init": 2},
	{"name": "Enano", "desc": "Robusto y lento: +4 PV, +1 DEF, -1 MOV.", "hp": 4, "atk": 0, "def": 1, "move": -1, "init": 0},
	{"name": "Orco", "desc": "Feroz: +2 PV, +2 ATQ, -1 DEF, -1 INIC.", "hp": 2, "atk": 2, "def": -1, "move": 0, "init": -1},
]

const CLASS_ORDER: Array[int] = [
	TacticsGame.UnitClass.WARRIOR,
	TacticsGame.UnitClass.ARCHER,
	TacticsGame.UnitClass.MAGE,
]

const CLASS_STATS: Dictionary = {
	TacticsGame.UnitClass.WARRIOR: {
		"hp": 24, "atk": 9, "def": 3, "move": 4, "min": 1, "max": 1, "init": 10,
		"desc": "Cuerpo a cuerpo (alcance 1).",
	},
	TacticsGame.UnitClass.ARCHER: {
		"hp": 18, "atk": 8, "def": 1, "move": 4, "min": 1, "max": 3, "init": 14,
		"desc": "A distancia (alcance 3, también adyacente).",
	},
	TacticsGame.UnitClass.MAGE: {
		"hp": 14, "atk": 7, "def": 0, "move": 4, "min": 1, "max": 2, "init": 12,
		"desc": "Magia (alcance 1-2). Puede invocar Espíritus.",
	},
}

const ABILITY_TARGET_SELF := "self"
const ABILITY_TARGET_ENEMY := "enemy"
const ABILITY_TARGET_TILE := "tile"

const ABILITIES: Dictionary = {
	TacticsGame.UnitClass.WARRIOR: [
		{
			"id": "second_wind", "name": "Segundo aliento",
			"desc": "Recupera 6 PV. Gasta la acción del turno.",
			"target": "self", "heal": 6,
		},
	],
	TacticsGame.UnitClass.ARCHER: [
		{
			"id": "precise_shot", "name": "Disparo certero",
			"desc": "Ataca a un enemigo en alcance 3 con +2 de daño e ignora DEF. Gasta la acción.",
			"target": "enemy", "bonus": 2, "ignore_def": true,
		},
	],
	TacticsGame.UnitClass.MAGE: [
		{
			"id": "summon_spirit", "name": "Invocar Espíritu",
			"desc": "Invoca un Espíritu en una casilla adyacente libre (máx. 2 por dueño). Gasta la acción.",
			"target": "tile",
		},
	],
}

const SUMMON_STATS := {"hp": 10, "atk": 5, "def": 1, "move_range": 4, "min_range": 1, "max_range": 1, "initiative": 13}
const SUMMON_NAME := "Espíritu"
const MAX_SUMMONS_PER_OWNER := 2
# Reserved for out-of-battle recruitment (see todo.md); recruiting does not happen mid-combat.
const MERCENARY_STATS := {"hp": 16, "atk": 7, "def": 2, "move_range": 4, "min_range": 1, "max_range": 1, "initiative": 11}
const MERCENARY_NAME := "Mercenario"


static func race_name(race: int) -> String:
	if race < 0 or race >= RACES.size():
		return "?"
	return String(RACES[race]["name"])


static func race_desc(race: int) -> String:
	if race < 0 or race >= RACES.size():
		return ""
	return String(RACES[race]["desc"])


static func class_desc(unit_class: int) -> String:
	var stats: Dictionary = CLASS_STATS.get(unit_class, CLASS_STATS[TacticsGame.UnitClass.WARRIOR])
	return String(stats["desc"])


static func hero_stats(race: int, unit_class: int) -> Dictionary:
	var base: Dictionary = CLASS_STATS.get(unit_class, CLASS_STATS[TacticsGame.UnitClass.WARRIOR])
	var bonus: Dictionary = RACES[clampi(race, 0, RACES.size() - 1)]
	return {
		"hp": maxi(1, int(base["hp"]) + int(bonus["hp"])),
		"atk": maxi(1, int(base["atk"]) + int(bonus["atk"])),
		"def": maxi(0, int(base["def"]) + int(bonus["def"])),
		"move_range": maxi(2, int(base["move"]) + int(bonus["move"])),
		"min_range": int(base["min"]),
		"max_range": int(base["max"]),
		"initiative": maxi(1, int(base.get("init", 10)) + int(bonus.get("init", 0))),
	}


static func hero_label(race: int, unit_class: int) -> String:
	return "%s %s" % [race_name(race), TacticsGame.class_name_for(unit_class)]


static func abilities_for(unit_class: int) -> Array:
	return ABILITIES.get(unit_class, [])


static func find_ability(unit_class: int, ability_id: String) -> Dictionary:
	for ability_variant in abilities_for(unit_class):
		var ability: Dictionary = ability_variant
		if String(ability.get("id", "")) == ability_id:
			return ability
	return {}


static func ability_name(unit_class: int, ability_id: String) -> String:
	var ability := find_ability(unit_class, ability_id)
	if ability.is_empty():
		return ability_id
	return String(ability.get("name", ability_id))


static func apply_hero_stats(unit: TacticsUnit, race: int, unit_class: int) -> void:
	unit.race = race
	apply_stats(unit, hero_stats(race, unit_class))


static func apply_stats(unit: TacticsUnit, stats: Dictionary) -> void:
	unit.max_hp = int(stats["hp"])
	unit.hp = unit.max_hp
	unit.atk = int(stats["atk"])
	unit.def = int(stats["def"])
	unit.move_range = int(stats["move_range"])
	unit.min_range = int(stats["min_range"])
	unit.max_range = int(stats["max_range"])
	unit.move_left = unit.move_range
	unit.attacked = false
	unit.initiative = int(stats.get("initiative", 10))
