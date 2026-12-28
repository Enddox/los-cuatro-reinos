class_name AdventureData
extends RefCounted

## Races, classes, attributes, derived stats, XP curve and abilities for the co-op adventure.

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

const GROWTH_BASE := 0.04
const GROWTH_PER_ATTRIBUTE := 0.01
const XP_BASE := 100.0
const XP_GROWTH := 1.5

const RACES: Array[Dictionary] = [
	{
		"name": "Humano", "desc": "Equilibrado: +1 Fuerza, +1 Destreza, +1 Inteligencia, +2 Suerte.",
		"attributes": {"strength": 1, "dexterity": 1, "intelligence": 1, "luck": 2},
	},
	{
		"name": "Elfo", "desc": "Ágil: +1 Fuerza, +2 Destreza, +1 Inteligencia, +1 Suerte.",
		"attributes": {"strength": 1, "dexterity": 2, "intelligence": 1, "luck": 1},
	},
	{
		"name": "Enano", "desc": "Robusto: +2 Fuerza, +1 Destreza, +2 Inteligencia.",
		"attributes": {"strength": 2, "dexterity": 1, "intelligence": 2, "luck": 0},
	},
	{
		"name": "Orco", "desc": "Feroz: +2 Fuerza, +2 Destreza, +1 Suerte.",
		"attributes": {"strength": 2, "dexterity": 2, "intelligence": 0, "luck": 1},
	},
]

const CLASS_ORDER: Array[int] = [
	TacticsGame.UnitClass.WARRIOR,
	TacticsGame.UnitClass.ARCHER,
	TacticsGame.UnitClass.MAGE,
	TacticsGame.UnitClass.ROGUE,
	TacticsGame.UnitClass.LANCER,
	TacticsGame.UnitClass.HEALER,
]

const CLASS_STATS: Dictionary = {
	TacticsGame.UnitClass.WARRIOR: {
		"hp": 24, "atk": 9, "def": 3, "move": 4, "min": 1, "max": 1,
		"primary_attribute": "strength",
		"attributes": {"strength": 2, "dexterity": 1, "intelligence": 1, "luck": 1},
		"desc": "Cuerpo a cuerpo (alcance 1).",
	},
	TacticsGame.UnitClass.ARCHER: {
		"hp": 18, "atk": 8, "def": 1, "move": 4, "min": 1, "max": 3,
		"primary_attribute": "dexterity",
		"attributes": {"strength": 1, "dexterity": 2, "intelligence": 1, "luck": 1},
		"desc": "A distancia (alcance 3, también adyacente).",
	},
	TacticsGame.UnitClass.MAGE: {
		"hp": 14, "atk": 7, "def": 0, "move": 4, "min": 1, "max": 2,
		"primary_attribute": "intelligence",
		"attributes": {"strength": 1, "dexterity": 1, "intelligence": 2, "luck": 1},
		"desc": "Magia (alcance 1-2). Puede invocar Espíritus.",
	},
	TacticsGame.UnitClass.ROGUE: {
		"hp": 16, "atk": 8, "def": 1, "move": 4, "min": 1, "max": 1,
		"primary_attribute": "dexterity",
		"attributes": {"strength": 1, "dexterity": 2, "intelligence": 1, "luck": 1},
		"desc": "Cuerpo a cuerpo (alcance 1). Ataque furtivo que ignora DEF.",
	},
	TacticsGame.UnitClass.LANCER: {
		"hp": 22, "atk": 9, "def": 2, "move": 4, "min": 1, "max": 2,
		"primary_attribute": "strength",
		"attributes": {"strength": 2, "dexterity": 1, "intelligence": 1, "luck": 1},
		"desc": "Lanza (alcance 2). Golpea desde la segunda fila.",
	},
	TacticsGame.UnitClass.HEALER: {
		"hp": 16, "atk": 6, "def": 1, "move": 4, "min": 1, "max": 2,
		"primary_attribute": "intelligence",
		"attributes": {"strength": 0, "dexterity": 2, "intelligence": 2, "luck": 1},
		"desc": "Apoyo (alcance 1-2). Cura a la Healer y a aliados cercanos.",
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
	TacticsGame.UnitClass.ROGUE: [
		{
			"id": "backstab", "name": "Ataque furtivo",
			"desc": "Ataca a un enemigo adyacente con +3 de daño e ignora DEF. Gasta la acción.",
			"target": "enemy", "bonus": 3, "ignore_def": true,
		},
	],
	TacticsGame.UnitClass.LANCER: [
		{
			"id": "lance_thrust", "name": "Estocada",
			"desc": "Ataca a un enemigo en alcance 2 con +2 de daño. Gasta la acción.",
			"target": "enemy", "bonus": 2,
		},
	],
	TacticsGame.UnitClass.HEALER: [
		{
			"id": "prayer", "name": "Plegaria",
			"desc": "Cura 5 PV a la Healer y a sus aliados a 2 casillas o menos. Gasta la acción.",
			"target": "self", "heal": 5, "allies": true, "radius": 2,
		},
	],
}

const SUMMON_ATTRIBUTES := {"strength": 2, "dexterity": 2, "intelligence": 1, "luck": 1}
const SUMMON_STATS := {
	"hp": 10, "atk": 5, "def": 1, "move_range": 4, "min_range": 1, "max_range": 1,
	"attributes": SUMMON_ATTRIBUTES,
}
const SUMMON_NAME := "Espíritu"
const MAX_SUMMONS_PER_OWNER := 2
# Reserved for out-of-battle recruitment (see todo.md); recruiting does not happen mid-combat.
const MERCENARY_ATTRIBUTES := {"strength": 2, "dexterity": 1, "intelligence": 1, "luck": 1}
const MERCENARY_STATS := {
	"hp": 16, "atk": 7, "def": 2, "move_range": 4, "min_range": 1, "max_range": 1,
	"attributes": MERCENARY_ATTRIBUTES,
}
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


static func race_attributes(race: int) -> Dictionary:
	var entry: Dictionary = RACES[clampi(race, 0, RACES.size() - 1)]
	var raw: Dictionary = entry.get("attributes", {})
	var result: Dictionary = {}
	for attribute in DiceRoll.ATTRIBUTES:
		result[attribute] = int(raw.get(attribute, 0))
	return result


static func class_attributes(unit_class: int) -> Dictionary:
	var entry: Dictionary = CLASS_STATS.get(unit_class, CLASS_STATS[TacticsGame.UnitClass.WARRIOR])
	var raw: Dictionary = entry.get("attributes", {})
	var result: Dictionary = {}
	for attribute in DiceRoll.ATTRIBUTES:
		result[attribute] = int(raw.get(attribute, 0))
	return result


static func hero_attributes(race: int, unit_class: int) -> Dictionary:
	var race_attrs := race_attributes(race)
	var class_attrs := class_attributes(unit_class)
	var result: Dictionary = {}
	for attribute in DiceRoll.ATTRIBUTES:
		result[attribute] = int(race_attrs[attribute]) + int(class_attrs[attribute])
	return result


static func primary_attribute(unit_class: int) -> String:
	var entry: Dictionary = CLASS_STATS.get(unit_class, CLASS_STATS[TacticsGame.UnitClass.WARRIOR])
	return String(entry.get("primary_attribute", "strength"))


static func raw_hero_stats(race: int, unit_class: int, level: int = 1) -> Dictionary:
	var base: Dictionary = CLASS_STATS.get(unit_class, CLASS_STATS[TacticsGame.UnitClass.WARRIOR])
	var attrs := hero_attributes(race, unit_class)
	var steps := float(maxi(1, level) - 1)
	var strength := float(attrs["strength"])
	var dexterity := float(attrs["dexterity"])
	var primary := primary_attribute(unit_class)
	var primary_value := float(attrs.get(primary, 0))
	var hp1 := float(base["hp"]) + strength * 2.0
	var atk1 := float(base["atk"]) + primary_value
	var def1 := maxf(1.0, float(base["def"]) + dexterity)
	var move1 := int(base["move"]) + (1 if int(attrs["dexterity"]) >= 4 else 0)
	var hp_pct := GROWTH_BASE + strength * GROWTH_PER_ATTRIBUTE
	var atk_pct := GROWTH_BASE + primary_value * GROWTH_PER_ATTRIBUTE
	var def_pct := GROWTH_BASE + dexterity * GROWTH_PER_ATTRIBUTE
	return {
		"hp": hp1 * pow(1.0 + hp_pct, steps),
		"atk": atk1 * pow(1.0 + atk_pct, steps),
		"def": def1 * pow(1.0 + def_pct, steps),
		"move_range": move1,
		"min_range": int(base["min"]),
		"max_range": int(base["max"]),
	}


static func hero_stats(race: int, unit_class: int, level: int = 1) -> Dictionary:
	var raw := raw_hero_stats(race, unit_class, level)
	return {
		"hp": maxi(1, roundi(float(raw["hp"]))),
		"atk": maxi(1, roundi(float(raw["atk"]))),
		"def": maxi(1, roundi(float(raw["def"]))),
		"move_range": int(raw["move_range"]),
		"min_range": int(raw["min_range"]),
		"max_range": int(raw["max_range"]),
	}


static func xp_for_next_level(level: int) -> int:
	return maxi(1, roundi(XP_BASE * pow(XP_GROWTH, float(maxi(1, level) - 1))))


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


static func apply_hero_stats(unit: TacticsUnit, race: int, unit_class: int, level: int = 1, xp: int = 0) -> void:
	unit.race = race
	unit.level = maxi(1, level)
	unit.xp = maxi(0, xp)
	apply_stats(unit, hero_stats(race, unit_class, unit.level), hero_attributes(race, unit_class))


static func apply_stats(unit: TacticsUnit, stats: Dictionary, attributes: Dictionary = {}) -> void:
	var attrs: Dictionary = attributes
	if attrs.is_empty():
		attrs = stats.get("attributes", {})
	for attribute in DiceRoll.ATTRIBUTES:
		if attrs.has(attribute):
			unit.set_attribute(attribute, int(attrs[attribute]))
	unit.max_hp = maxi(1, int(stats["hp"]))
	unit.hp = unit.max_hp
	unit.atk = maxi(1, int(stats["atk"]))
	unit.def = maxi(1, int(stats["def"]))
	unit.move_range = maxi(1, int(stats["move_range"]))
	unit.min_range = int(stats["min_range"])
	unit.max_range = int(stats["max_range"])
	unit.move_left = unit.move_range
	unit.attacked = false
