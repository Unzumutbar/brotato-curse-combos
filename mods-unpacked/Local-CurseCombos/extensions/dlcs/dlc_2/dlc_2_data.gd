extends "res://dlcs/dlc_2/dlc_2_data.gd"

# Curse Combos: mechanizing a cursed weapon.
# apply_meca_power rebuilds the weapon's stats (and structure effects) from the plain base weapon, which
# would throw the curse bonus away. The curse is put back on top, with the weapon's curse strength
# (curse_factor, the same value vanilla uses when it combines cursed weapons). Because the rebuild always
# starts from the base weapon, repeating this never stacks the curse.


# Mutation fruits only drop when a player has enough mutable gear; count the weapons the triple option adds.
func _has_enough_items_for_mutation_fruit() -> bool:
	if ._has_enough_items_for_mutation_fruit():
		return true

	if not RunData.has_method("ccm_get_mutation_pool"):
		return false

	for player_index in RunData.get_player_count():
		var count: = 0

		for item in RunData.ccm_get_mutation_pool(player_index):
			if not item is CharacterData:
				count += 1

		if count >= mutation_fruit_min_items:
			return true

	return false


func apply_meca_power(weapon: WeaponData, power: int) -> void:
	var effects_before: Array = weapon.effects.duplicate()
	.apply_meca_power(weapon, power)

	if weapon.is_cursed:
		_ccm_reapply_curse(weapon, effects_before)


func _ccm_reapply_curse(weapon: WeaponData, effects_before: Array) -> void:
	var modifier: float = weapon.curse_factor
	if modifier <= 0.0:
		return

	var dlc_1 = ItemService.get_dlc_data_by_id("abyssal_terrors")
	if dlc_1 == null:
		return

	# Without a base weapon vanilla rebuilt from the current (cursed) stats, so the curse is still there.
	var base_weapon: WeaponData = ItemService.get_base_weapon(weapon.my_id_hash)
	if base_weapon == null:
		return

	weapon.stats = dlc_1._boost_weapon_stats_damage(weapon.stats, modifier)

	var base_effects: Array = base_weapon.effects
	var new_effects: = []

	for i in weapon.effects.size():
		var effect = weapon.effects[i]
		# Only effects vanilla actually rebuilt from the base weapon lost their curse.
		var was_rebuilt: bool = (
			i < effects_before.size()
			and effect != effects_before[i]
			and i < base_effects.size()
			and base_effects[i].get_script() == effects_before[i].get_script()
		)
		new_effects.append(_ccm_curse_rebuilt_effect(effect, modifier, dlc_1) if was_rebuilt else effect)

	weapon.effects = new_effects


# Mirrors the structure branches of DLC1Data.curse_item.
func _ccm_curse_rebuilt_effect(effect, modifier: float, dlc_1):
	if effect is SpawnStructureEveryKilledEnemiesEffect:
		if effect.structure_effect == null or effect.structure_effect.stats == null:
			return effect
		var new_spawn_effect = effect.duplicate()
		var new_structure_effect = effect.structure_effect.duplicate()
		new_structure_effect.is_cursed = true
		new_structure_effect.stats = dlc_1._boost_weapon_stats_damage(effect.structure_effect.stats, modifier)
		new_spawn_effect.structure_effect = new_structure_effect
		return new_spawn_effect

	if not effect is StructureEffect or effect.stats == null:
		return effect

	var new_effect = effect.duplicate()
	new_effect.is_cursed = true

	if effect.spawn_cooldown > 0:
		new_effect.spawn_cooldown = WeaponService.apply_attack_speed_mod_to_cooldown(effect.spawn_cooldown, modifier)
	elif not effect.stats.scaling_stats.empty():
		new_effect.stats = dlc_1._boost_weapon_stats_damage(effect.stats, modifier)
	elif effect.effects.size() >= 1 and effect.effects[0] is BurningEffect:
		var new_burning_effect = effect.effects[0].duplicate()
		var new_burning_data = new_burning_effect.burning_data.duplicate()
		new_burning_data.scaling_stats = dlc_1._boost_scaling_sats(new_burning_data.scaling_stats, modifier)
		new_burning_effect.burning_data = new_burning_data
		var new_sub_effects = effect.effects.duplicate()
		new_sub_effects[0] = new_burning_effect
		new_effect.effects = new_sub_effects
	else:
		var stats = effect.stats.duplicate()
		stats.cooldown = WeaponService.apply_attack_speed_mod_to_cooldown(stats.cooldown / Utils.TICKS_PER_SECOND, modifier) * Utils.TICKS_PER_SECOND
		new_effect.stats = stats

	return new_effect
