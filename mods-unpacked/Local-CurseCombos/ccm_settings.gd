extends Reference

# Read-only access to the switches of Local-CurseCombos for the script extensions.
# The mod's main node lives at /root/ModLoader/Local-CurseCombos (ModLoader adds every mod_main there).
# If it cannot be found, the defaults below apply.

const MOD_NODE_PATH: = "/root/ModLoader/Local-CurseCombos"


static func _mod():
	var tree = Engine.get_main_loop()
	if tree == null or not tree is SceneTree:
		return null
	return tree.root.get_node_or_null(MOD_NODE_PATH)


# Non-weapon items can be cursed and mutated.
static func curse_mutated() -> bool:
	var mod = _mod()
	return true if mod == null else bool(mod.allow_curse_mutated)


# Weapons can be cursed and mechanised.
static func curse_meca() -> bool:
	var mod = _mod()
	return true if mod == null else bool(mod.allow_curse_meca)


# Weapons that are cursed and mechanised can also be mutated.
static func triple() -> bool:
	var mod = _mod()
	return false if mod == null else bool(mod.allow_triple)


# The shop may roll weapons that are cursed and mechanised in one go.
static func shop_combos() -> bool:
	var mod = _mod()
	return false if mod == null else bool(mod.shop_rolls_combos)
