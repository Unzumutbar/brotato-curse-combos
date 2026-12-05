extends "res://singletons/run_data.gd"

# Curse Combos: keep the curse through better-tier mutations, and mutate weapons (optional triple).

const CCM_Settings = preload("res://mods-unpacked/Local-CurseCombos/ccm_settings.gd")


# A better-tier mutation swaps the item for a random item of the next tier. When the old item was cursed,
# the new one is cursed too, at least as strongly (like vanilla does when combining cursed weapons).
func _get_better_tier_mutation(item: ItemParentData, player_index: int, dlc_data):
	var replacement = ._get_better_tier_mutation(item, player_index, dlc_data)

	if replacement == null or not item.is_cursed or replacement.is_cursed:
		return replacement
	if not CCM_Settings.curse_mutated() or not ProgressData.is_curse_active():
		return replacement

	var dlc_1 = ItemService.get_dlc_data_by_id("abyssal_terrors")
	if dlc_1 == null:
		return replacement

	return dlc_1.curse_item(replacement, player_index, false, item.curse_factor)


# What mutation can hit: the player's mutable items plus, with the triple option, weapons that are cursed and
# mechanised. (Hooked here and not in PlayerRunData: RunData creates its players with the unextended class.)
func ccm_get_mutation_pool(player_index: int) -> Array:
	var pool: Array = players_data[player_index].get_list_of_items_that_can_get_mutated()
	pool.append_array(_ccm_get_mutable_weapons(player_index))
	return pool


func _ccm_get_mutable_weapons(player_index: int) -> Array:
	var result: = []

	if not CCM_Settings.triple():
		return result

	for weapon in players_data[player_index].weapons:
		if weapon.is_cursed and weapon.is_meca and not weapon.is_mutant and ItemService.can_item_be_mutated(weapon):
			result.push_back(weapon)

	return result


func has_mutatable_item(player_index: int) -> bool:
	return .has_mutatable_item(player_index) or not _ccm_get_mutable_weapons(player_index).empty()


func mutate_random_item(player_index: int):
	if not can_mutate_random_item(player_index) or _ccm_get_mutable_weapons(player_index).empty():
		return .mutate_random_item(player_index)

	return mutate_item(Utils.get_rand_element(ccm_get_mutation_pool(player_index)), player_index)


# Vanilla mutate_item swaps items with remove_item/add_item, which only work for items. Weapons (only in the
# pool with the triple option) are swapped in place instead, keeping their slot.
func mutate_item(item_to_mutate: ItemParentData, player_index: int):
	if not item_to_mutate is WeaponData:
		return .mutate_item(item_to_mutate, player_index)

	return _ccm_mutate_weapon(item_to_mutate, player_index)


# Same rules as an item mutation: remove a negative effect if the weapon has one, otherwise copy an effect
# into the Tumor. Either way the weapon is marked mutated (few weapons have a negative effect at all).
func _ccm_mutate_weapon(weapon: WeaponData, player_index: int):
	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")
	if dlc_data == null:
		return null

	var player_run_data = players_data[player_index]
	var index: int = player_run_data.weapons.find(weapon)
	if index < 0:
		return null

	var evolution_before: float = get_player_effect(Keys.stat_evolution_hash, player_index)
	_is_mutating = true
	var caps_before: = _get_item_cap_values(weapon, player_index)

	var mutated = dlc_data.mutant_item(weapon, player_index)
	if mutated == null:
		mutated = weapon.duplicate()
	mutated.is_mutant = true
	# Not copied by WeaponData.duplicate().
	mutated.dmg_dealt_last_wave = weapon.dmg_dealt_last_wave
	mutated.tracked_value = weapon.tracked_value
	mutated.tracked_value_added_this_wave = weapon.tracked_value_added_this_wave

	unapply_item_effects(weapon, player_index)
	player_run_data.weapons[index] = mutated
	_update_item_caches(mutated, player_index)
	apply_item_effects(mutated, player_index)
	update_sets(player_index)
	update_item_related_effects(player_index)
	LinkedStats.reset_player(player_index)
	_restore_cap_values(caps_before, player_index)
	player_run_data.recently_mutated.push_back(mutated)

	_add_mutation_to_tumor(dlc_data.last_copied_effect, player_index, dlc_data)
	dlc_data.last_copied_effect = null
	_is_mutating = false

	var evolution_change: float = get_player_effect(Keys.stat_evolution_hash, player_index) - evolution_before
	if evolution_change != 0:
		emit_signal("stat_added", Keys.stat_evolution_hash, evolution_change, 0.0, player_index)

	return mutated
