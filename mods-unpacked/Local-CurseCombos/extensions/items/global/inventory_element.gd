extends "res://items/global/inventory_element.gd"

# Curse Combos: vanilla shows a single flavour frame (curse wins). Gear with several flavours shows one frame
# per flavour, nested: curse outside, then mechanised, then mutated.

const CCM_INNER_FRAME_SCALE: = 0.84


func _ready() -> void:
	for frame in [_curse, _meca, _mutant]:
		if frame != null and not frame.is_connected("resized", self, "_ccm_center_pivot"):
			frame.connect("resized", self, "_ccm_center_pivot", [frame])


func set_element(item_data: Resource) -> void:
	.set_element(item_data)

	if not item_data is ItemParentData:
		return

	var shown: = []
	if item_data.is_cursed:
		shown.append(_curse)
	if item_data.is_meca:
		shown.append(_meca)
	if item_data.is_mutant:
		shown.append(_mutant)

	var frame_scale: = 1.0
	for frame in [_curse, _meca, _mutant]:
		frame.visible = shown.has(frame)
		frame.rect_scale = Vector2.ONE

	for frame in shown:
		_ccm_center_pivot(frame)
		frame.rect_scale = Vector2(frame_scale, frame_scale)
		frame_scale *= CCM_INNER_FRAME_SCALE


func _ccm_center_pivot(frame: Control) -> void:
	frame.rect_pivot_offset = frame.rect_size / 2.0
