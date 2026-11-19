extends Node2D

@export var y_sort_baseline_offset: float = 24.0

func _ready() -> void:
	_perbarui_y_sort()

func _perbarui_y_sort() -> void:
	var p: CharacterBody2D = null
	var parent := get_parent()
	if parent:
		p = parent.get_node_or_null("Player") as CharacterBody2D
	if p:
		var y_kaki_player: float = p.global_position.y + (105.0 * p.scale.y)
		var y_alas_objek: float = global_position.y + (y_sort_baseline_offset * scale.y)
		var pz: int = p.z_index
		z_index = (pz + 2) if y_kaki_player < y_alas_objek else (pz - 1)

func _process(_delta: float) -> void:
	_perbarui_y_sort()
