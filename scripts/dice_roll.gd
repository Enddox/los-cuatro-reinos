class_name DiceRoll
extends RefCounted

## d20 attribute rolls, passive values and difficulty constants.
## Active rolls use d20 + attribute with a cap of 20. Passive defence is 10 + attribute.

const SIDES := 20
const MAX_TOTAL := 20
const DC_EASY := 10
const DC_NORMAL := 12
const DC_HARD := 15
const DC_VERY_HARD := 18
const ATTRIBUTES: Array[String] = ["strength", "dexterity", "intelligence", "luck"]
const ATTRIBUTE_LABELS: Dictionary = {
	"strength": "Fuerza",
	"dexterity": "Destreza",
	"intelligence": "Inteligencia",
	"luck": "Suerte",
}


static func roll_d20(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(1, SIDES)


static func total_with_attribute(die: int, attribute_value: int) -> int:
	return mini(MAX_TOTAL, maxi(1, die) + maxi(0, attribute_value))


static func passive_value(attribute_value: int) -> int:
	return 10 + maxi(0, attribute_value)


static func roll_with_attribute(rng: RandomNumberGenerator, attribute_value: int) -> Dictionary:
	var die := roll_d20(rng)
	return {
		"die": die,
		"modifier": maxi(0, attribute_value),
		"total": total_with_attribute(die, attribute_value),
	}


static func is_critical_success(die: int) -> bool:
	return die == SIDES


static func is_critical_failure(die: int) -> bool:
	return die <= 1


static func _roll_die_for(unit: TacticsUnit, rng: RandomNumberGenerator, provider: Callable, is_reroll: bool) -> int:
	if provider.is_valid():
		return clampi(int(provider.call(unit, is_reroll)), 1, SIDES)
	return roll_d20(rng)


static func _roll_entry(unit: TacticsUnit, die: int, tie_round: int) -> Dictionary:
	return {
		"unit_id": unit.id,
		"die": die,
		"modifier": unit.dexterity,
		"total": unit.order_total,
		"tie_round": tie_round,
	}


## Rolls d20 + Destreza for every candidate once and rerolls only tied units until the
## order is unique. Mutates each unit's order fields and returns the chronological roll log.
static func roll_order(candidates: Array, rng: RandomNumberGenerator, provider: Callable = Callable()) -> Array[Dictionary]:
	var log: Array[Dictionary] = []
	if candidates.is_empty():
		return log
	for candidate in candidates:
		var unit := candidate as TacticsUnit
		if unit == null:
			continue
		unit.order_tie_rerolls = 0
		unit.order_die = _roll_die_for(unit, rng, provider, false)
		unit.order_modifier = unit.dexterity
		unit.order_total = total_with_attribute(unit.order_die, unit.dexterity)
		log.append(_roll_entry(unit, unit.order_die, 0))
	var guard := 0
	while guard < 128:
		guard += 1
		var by_total: Dictionary = {}
		for candidate in candidates:
			var unit := candidate as TacticsUnit
			if unit == null:
				continue
			if not by_total.has(unit.order_total):
				by_total[unit.order_total] = []
			(by_total[unit.order_total] as Array).append(unit)
		var had_tie := false
		for total_variant in by_total.keys():
			var tied: Array = by_total[total_variant]
			if tied.size() <= 1:
				continue
			had_tie = true
			for tied_unit_variant in tied:
				var tied_unit := tied_unit_variant as TacticsUnit
				if tied_unit == null:
					continue
				tied_unit.order_die = _roll_die_for(tied_unit, rng, provider, true)
				tied_unit.order_modifier = tied_unit.dexterity
				tied_unit.order_total = total_with_attribute(tied_unit.order_die, tied_unit.dexterity)
				tied_unit.order_tie_rerolls += 1
				log.append(_roll_entry(tied_unit, tied_unit.order_die, guard))
		if not had_tie:
			break
	return log


static func sort_units_by_order(candidates: Array) -> Array[int]:
	var units: Array[TacticsUnit] = []
	for candidate in candidates:
		var unit := candidate as TacticsUnit
		if unit != null:
			units.append(unit)
	units.sort_custom(func(a: TacticsUnit, b: TacticsUnit) -> bool:
		if a.order_total != b.order_total:
			return a.order_total > b.order_total
		if a.team != b.team:
			return a.team < b.team
		return a.id < b.id
	)
	var ids: Array[int] = []
	for unit in units:
		ids.append(unit.id)
	return ids
