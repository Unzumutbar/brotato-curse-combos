extends "res://dlcs/dlc_1/dlc_1_data.gd"

# Curse Combos: cursing a mechanised weapon.
# The curse boosts every effect, which would also inflate the meca parts counter (refunded on dismantle)
# and the +1 Evolution marker of mechanised weapons; both are put back. The weapon's stats are then rebuilt
# as "mechanised base stats + curse", the same way mechanising a cursed weapon does it (see dlc_2_data.gd).


func curse_item(item_data: ItemParentData, player_index: int, turn_randomization_off: bool = false, min_modifier: float = 0.0) -> ItemParentData:
	var cursed = .curse_item(item_data, player_index, turn_randomization_off, min_modifier)

	if cursed != null and cursed != item_data and item_data is WeaponData and item_data.is_meca:
		_ccm_keep_meca_state(item_data, cursed)

	return cursed


func _ccm_keep_meca_state(before: WeaponData, cursed: WeaponData) -> void:
	var meca_parts: int = ItemService.get_meca_parts(before)
	var evolution_marker = null

	# Weapons have no Evolution effect of their own; on a mechanised weapon it is the meca marker.
	for effect in before.effects:
		if effect.key_hash == Keys.stat_evolution_hash:
			evolution_marker = effect.value
			break

	for effect in cursed.effects:
		if effect.key_hash == Keys.empty_hash and effect.text_key == ItemService.MECA_PARTS_TEXT_KEY:
			effect.value = meca_parts
		elif effect.key_hash == Keys.stat_evolution_hash and evolution_marker != null:
			effect.value = evolution_marker

	var dlc_2 = ItemService.get_dlc_data_by_id("primal_dread")
	if dlc_2 != null:
		dlc_2.apply_meca_power(cursed, dlc_2.get_meca_power(before))
