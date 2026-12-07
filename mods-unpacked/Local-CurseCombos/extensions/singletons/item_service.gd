extends "res://singletons/item_service.gd"

# Curse Combos: which flavours may stack, how stacked weapons combine, and (optional) shop rolls.

const CCM_Settings = preload("res://mods-unpacked/Local-CurseCombos/ccm_settings.gd")

const CCM_FLAG_CURSED: = 1
const CCM_FLAG_MECA: = 2
const CCM_FLAG_MUTANT: = 4
# get_flavor() returns CCM_COMBO_FLAVOR | flags for gear with two or more flavours. Vanilla flavours are 0..3.
const CCM_COMBO_FLAVOR: = 16


# Vanilla: only plain gear can be cursed.
func can_item_be_cursed(item: ItemParentData) -> bool:
	if item.is_cursed or not (item.is_meca or item.is_mutant):
		return .can_item_be_cursed(item)

	# Mecha + mutated only ever exists on top of a curse, so there is nothing to add here.
	if item.is_meca and item.is_mutant:
		return false

	if item.is_meca:
		return CCM_Settings.curse_meca()

	return CCM_Settings.curse_mutated()


# Vanilla: cursed and Mecha gear can't be mutated (already mutated items can, again).
func can_item_be_mutated(item: ItemParentData) -> bool:
	if .can_item_be_mutated(item):
		return true

	# Refused for another reason than a flavour (blacklisted item): keep it refused.
	if not (item.is_cursed or item.is_meca):
		return false

	if item is WeaponData:
		# Weapons only enter the mutation pool through the optional triple combination.
		if not (CCM_Settings.triple() and item.is_cursed and item.is_meca and not item.is_mutant):
			return false
	elif item.is_meca or not CCM_Settings.curse_mutated():
		return false

	return _ccm_passes_vanilla_mutation_check(item)


# Runs the game's own check without the flavour part, so its item blacklist still applies.
func _ccm_passes_vanilla_mutation_check(item: ItemParentData) -> bool:
	var was_cursed: bool = item.is_cursed
	var was_meca: bool = item.is_meca
	item.is_cursed = false
	item.is_meca = false
	var result: bool = .can_item_be_mutated(item)
	item.is_cursed = was_cursed
	item.is_meca = was_meca
	return result


# Vanilla: cursed and mutated weapons can't become Mecha.
func can_weapon_be_mechanized(weapon) -> bool:
	if .can_weapon_be_mechanized(weapon):
		return true

	if not weapon is WeaponData or not weapon.is_cursed:
		return false

	# Cursed + Mecha + mutated weapons may keep upgrading their Mecha upgrades.
	if weapon.is_mutant:
		return CCM_Settings.triple() and weapon.is_meca

	return CCM_Settings.curse_meca()


func get_flavor(item: ItemParentData) -> int:
	var flags: = _ccm_flags(item)

	if flags == 0 or flags == CCM_FLAG_CURSED or flags == CCM_FLAG_MECA or flags == CCM_FLAG_MUTANT:
		return .get_flavor(item)

	return CCM_COMBO_FLAVOR | flags


# Two weapons can combine when one is plain, when one's flavours are a subset of the other's, or when the
# combined weapon would be a combination that is switched on (cursed + Mecha gives a cursed Mecha weapon).
# This also decides whether the shop lets you buy a weapon with full slots to combine it right away.
func are_flavors_compatible(a: int, b: int) -> bool:
	if a < CCM_COMBO_FLAVOR and b < CCM_COMBO_FLAVOR and .are_flavors_compatible(a, b):
		return true

	var flags_a: = _ccm_flavor_flags(a)
	var flags_b: = _ccm_flavor_flags(b)

	if flags_a == 0 or flags_b == 0:
		return true

	var shared: int = flags_a & flags_b
	if shared == flags_a or shared == flags_b:
		return true

	return _ccm_is_combo_allowed(flags_a | flags_b)


func _ccm_is_combo_allowed(flags: int) -> bool:
	if flags == CCM_FLAG_CURSED | CCM_FLAG_MECA:
		return CCM_Settings.curse_meca()
	if flags == CCM_FLAG_CURSED | CCM_FLAG_MUTANT:
		return CCM_Settings.curse_mutated()
	if flags == CCM_FLAG_CURSED | CCM_FLAG_MECA | CCM_FLAG_MUTANT:
		return CCM_Settings.curse_meca() and CCM_Settings.triple()

	# Mecha + mutated without a curse never exists.
	return false


# Vanilla upgrades a combined weapon by one flavour only (curse wins), which would drop the Mecha upgrades.
# Combos get the curse upgrade first and the meca upgrade on top, so meca power, parts, rank and the chosen
# modules are carried over and the curse is not applied twice to the modules.
func get_combined_weapon(weapon_data: WeaponData, other_weapon, player_index: int) -> WeaponData:
	var flags: = _ccm_flags(weapon_data)
	if other_weapon != null:
		flags |= _ccm_flags(other_weapon)
	# Also when neither weapon is a combo on its own (cursed + Mecha): vanilla would drop the Mecha part.
	if not _ccm_has_several_flags(flags):
		return .get_combined_weapon(weapon_data, other_weapon, player_index)

	var result: WeaponData = weapon_data.upgrades_into
	var any_cursed: bool = weapon_data.is_cursed or (other_weapon != null and other_weapon.is_cursed)
	var any_meca: bool = weapon_data.is_meca or (other_weapon != null and other_weapon.is_meca)

	if any_cursed:
		result = _curse_upgrade(result, weapon_data, other_weapon, player_index)

	if any_meca:
		result = _meca_upgrade(result, weapon_data, other_weapon, player_index)

	return result


# Vanilla stops after the first DLC changed a shop item, so the shop never offers a cursed Mecha weapon.
func apply_item_effect_modifications(item: ItemParentData, player_index: int) -> ItemParentData:
	if not (
		CCM_Settings.shop_combos()
		and CCM_Settings.curse_meca()
		and item is WeaponData
		and ProgressData.is_curse_active()
		and ProgressData.is_evolution_active()
	):
		return .apply_item_effect_modifications(item, player_index)

	# Same order as vanilla: the DLC whose stat is higher rolls first.
	var ordered_ids: = ["primal_dread", "abyssal_terrors"]
	var stat_evolution = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
	var stat_curse = RunData.get_player_effect(Keys.stat_curse_hash, player_index)
	if stat_evolution < stat_curse:
		ordered_ids.invert()

	for dlc_id in ordered_ids:
		var dlc_data = get_dlc_data_by_id(dlc_id)
		if dlc_data == null:
			continue
		# Primal Dread's roll mechanizes without asking, so check first.
		if dlc_id == "primal_dread" and item.is_cursed and not can_weapon_be_mechanized(item):
			continue
		item = dlc_data.update_item_effects(item, player_index)

	return item


func _ccm_flags(item) -> int:
	var flags: = 0
	if item.is_cursed:
		flags |= CCM_FLAG_CURSED
	if item.is_meca:
		flags |= CCM_FLAG_MECA
	if item.is_mutant:
		flags |= CCM_FLAG_MUTANT
	return flags


func _ccm_flavor_flags(flavor: int) -> int:
	if flavor >= CCM_COMBO_FLAVOR:
		return flavor & (CCM_FLAG_CURSED | CCM_FLAG_MECA | CCM_FLAG_MUTANT)

	match flavor:
		ItemFlavor.CURSED:
			return CCM_FLAG_CURSED
		ItemFlavor.MECA:
			return CCM_FLAG_MECA
		ItemFlavor.MUTANT:
			return CCM_FLAG_MUTANT

	return 0


static func _ccm_has_several_flags(flags: int) -> bool:
	# More than one bit set.
	return flags != 0 and (flags & (flags - 1)) != 0
