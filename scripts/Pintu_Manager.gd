extends Node2D

func _ready():
	if Global.target_door_name != "":
		var player = get_node_or_null("Player")
		# Mencari node Marker2D berdasarkan nama (bisa langsung di bawah root atau di dalam subfolder node)
		var target_marker = find_child(Global.target_door_name, true, false) as Marker2D
		
		if player and target_marker:
			player.global_position = target_marker.global_position
		elif not target_marker:
			push_warning("Marker2D tujuan tidak ditemukan di scene ini: " + Global.target_door_name)
		
		# Reset setelah digunakan agar tidak mengganggu spawn berikutnya
		Global.target_door_name = ""
