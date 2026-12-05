extends Node

# Curse Combos
#
# Vanilla Brotato keeps the three item flavours apart: a cursed item can't be mutated or turned Mecha, and a
# mutated or Mecha item can't be cursed. This mod lifts that:
#   - Cursed + Mutated   (non-weapon items; mutation only ever targets items)
#   - Cursed + Mecha (weapons; only weapons can become Mecha)
#   - optional: Cursed + Mecha + Mutated (weapons; mutation may then also pick cursed Mecha weapons)
#
# It also keeps the combinations intact where the game would lose one of them (combining weapons,
# mechanizing a cursed weapon, cursing a Mecha weapon, better-tier mutations).

const MOD_ID: = "Local-CurseCombos"
const MOD_DIR: = "res://mods-unpacked/Local-CurseCombos/"
const MOD_OPTIONS_PATH: = "/root/ModLoader/Oudstand-ModOptions/ModOptions"
const OPTION_IDS: = ["allow_curse_mutated", "allow_curse_meca", "allow_triple", "shop_rolls_combos"]

# Read by the extensions through ccm_settings.gd. Defaults apply when ModOptions is not installed.
var allow_curse_mutated: = true
var allow_curse_meca: = true
var allow_triple: = false
var shop_rolls_combos: = false

var _mod_options = null


func _init() -> void:
	var extensions_dir: String = MOD_DIR + "extensions/"
	var extensions: = [
		"singletons/item_service.gd",
		"singletons/run_data.gd",
		"dlcs/dlc_1/dlc_1_data.gd",
		"dlcs/dlc_2/dlc_2_data.gd",
		"items/global/inventory_element.gd"
	]
	for path in extensions:
		ModLoaderMod.install_script_extension(extensions_dir + path)
	_load_translations()
	ModLoaderLog.info("Init", MOD_ID)


# translations/curse_combos.csv: first column is the key, the header row names the locales.
# Loaded at runtime so the CSV can be edited without the Godot editor.
# The file is read in one go: looping on File.eof_reached() hangs the game when a read from the mod zip
# fails (the flag then keeps flipping), e.g. while Steam is replacing the zip during an update.
func _load_translations() -> void:
	var file: = File.new()
	if file.open(MOD_DIR + "translations/curse_combos.csv", File.READ) != OK:
		ModLoaderLog.error("Translations not found", MOD_ID)
		return
	var text: = file.get_as_text()
	file.close()

	var rows: = _parse_csv(text)
	if rows.size() < 2:
		ModLoaderLog.error("Translations could not be read", MOD_ID)
		return

	var header: Array = rows[0]
	var translations: = []
	for column in range(1, header.size()):
		var translation: = Translation.new()
		translation.locale = header[column].strip_edges()
		translations.append(translation)

	for row_index in range(1, rows.size()):
		var row: Array = rows[row_index]
		if row.size() < 2 or row[0].strip_edges() == "":
			continue
		for column in range(1, min(row.size(), header.size())):
			if row[column] != "":
				translations[column - 1].add_message(row[0].strip_edges(), row[column])

	var locales: = []
	for translation in translations:
		TranslationServer.add_translation(translation)
		locales.append("%s (%d)" % [translation.locale, translation.get_message_count()])
	ModLoaderLog.info("Translations: %s" % PoolStringArray(locales).join(", "), MOD_ID)


# Minimal CSV: commas separate fields, double quotes wrap fields that contain commas, quotes or line breaks,
# "" inside quotes is a quote. One pass over the text, so it always ends.
static func _parse_csv(text: String) -> Array:
	var rows: = []
	var row: = []
	var field: = ""
	var in_quotes: = false
	var i: = 0
	var length: = text.length()

	while i < length:
		var c: = text[i]
		if in_quotes:
			if c == "\"":
				if i + 1 < length and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					in_quotes = false
			else:
				field += c
		elif c == "\"":
			in_quotes = true
		elif c == ",":
			row.append(field)
			field = ""
		elif c == "\n" or c == "\r":
			if c == "\r" and i + 1 < length and text[i + 1] == "\n":
				i += 1
			row.append(field)
			rows.append(row)
			row = []
			field = ""
		else:
			field += c
		i += 1

	if field != "" or not row.empty():
		row.append(field)
		rows.append(row)

	return rows


func _ready() -> void:
	call_deferred("_register_mod_options")
	call_deferred("_check_extensions")


func _register_mod_options() -> void:
	_mod_options = get_node_or_null(MOD_OPTIONS_PATH)
	if _mod_options == null:
		ModLoaderLog.info("ModOptions not installed, using defaults: %s" % _describe(), MOD_ID)
		return

	if not _mod_options.get_registered_mods().has(MOD_ID):
		_mod_options.register_mod_options(MOD_ID, {
			"tab_title": "CCM_TAB",
			"options": [
				{
					"type": "toggle",
					"id": "allow_curse_mutated",
					"label": "CCM_CURSE_MUTATED",
					"default": true
				},
				{
					"type": "toggle",
					"id": "allow_curse_meca",
					"label": "CCM_CURSE_MECA",
					"default": true
				},
				{
					"type": "toggle",
					"id": "allow_triple",
					"label": "CCM_TRIPLE",
					"default": false
				},
				{
					"type": "toggle",
					"id": "shop_rolls_combos",
					"label": "CCM_SHOP_COMBOS",
					"default": false
				}
			],
			"info_text": "CCM_INFO"
		})

	for option_id in OPTION_IDS:
		var value = _mod_options.get_value(MOD_ID, option_id)
		if value != null:
			set(option_id, bool(value))

	if not _mod_options.is_connected("config_changed", self, "_on_config_changed"):
		_mod_options.connect("config_changed", self, "_on_config_changed")

	ModLoaderLog.info("Settings: %s" % _describe(), MOD_ID)


func _on_config_changed(mod_id: String, option_id: String, new_value) -> void:
	if mod_id != MOD_ID or not OPTION_IDS.has(option_id):
		return
	set(option_id, bool(new_value))
	ModLoaderLog.info("Settings: %s" % _describe(), MOD_ID)


func _describe() -> String:
	return "curse+mutated=%s, curse+Mecha=%s, curse+Mecha+mutated=%s, shop combos=%s" % [
		allow_curse_mutated, allow_curse_meca, allow_triple, shop_rolls_combos
	]


# Logs whether every hook is live, so a game update that breaks one shows up in modloader.log.
func _check_extensions() -> void:
	var checks: = {
		"ItemService": ItemService.has_method("_ccm_flags"),
		"RunData": RunData.has_method("ccm_get_mutation_pool")
	}
	var dlc_1 = ItemService.get_dlc_data_by_id("abyssal_terrors")
	var dlc_2 = ItemService.get_dlc_data_by_id("primal_dread")
	checks["Abyssal Terrors data"] = dlc_1 != null and dlc_1.has_method("_ccm_keep_meca_state")
	checks["Primal Dread data"] = dlc_2 != null and dlc_2.has_method("_ccm_reapply_curse")

	var missing: = []
	for key in checks:
		if not checks[key]:
			missing.append(key)

	if missing.empty():
		ModLoaderLog.success("All hooks active", MOD_ID)
	else:
		ModLoaderLog.warning("Hooks NOT active for: %s (DLC not owned, or a game update changed things)" % PoolStringArray(missing).join(", "), MOD_ID)
