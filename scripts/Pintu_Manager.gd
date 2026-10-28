extends Node2D

func _ready() -> void:
	var player := get_node_or_null("Player") as CharacterBody2D
	var door_name: String = Global.target_door_name if Global.target_door_name != "" else "Spawn_Masuk"
	Global.target_door_name = ""
	
	if player:
		var target_marker := find_child(door_name, true, false) as Marker2D
		var pos_akhir: Vector2 = target_marker.global_position if target_marker else player.global_position
		var pos_awal: Vector2 = pos_akhir + Vector2(0.0, 58.0)
		Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.58)
