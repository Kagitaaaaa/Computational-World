extends Node2D

@export var auto_y_sort: bool = true
@export var y_sort_baseline_offset: float = 28.0

var _player: CharacterBody2D = null

func _process(_delta: float) -> void:
	if not auto_y_sort:
		return
	if _player == null or not is_instance_valid(_player):
		var scene_root := get_tree().current_scene
		if scene_root:
			_player = scene_root.find_child("Player", true, false) as CharacterBody2D
	if _player:
		var y_kaki_player: float = _player.global_position.y + (105.0 * _player.scale.y)
		var y_alas_objek: float = global_position.y + (y_sort_baseline_offset * scale.y)
		z_index = 2 if y_kaki_player < y_alas_objek else 0

