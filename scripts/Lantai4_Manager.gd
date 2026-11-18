extends Node2D

const PATH_DATA_PUZZLE := "res://resources/puzzle_data/lantai_4_algoritma.json"

@export_enum("tutorial", "easy", "medium", "hard") var tingkat_kesulitan: String = "easy"
@export_file("*.tscn") var scene_berikutnya: String = ""
@export var target_door_berikutnya: String = "Spawn_Masuk"

var soal_aktif: Dictionary = {}

@onready var arcade_obj = get_node_or_null("ArcadeCabinet")
@onready var bodyguard_npc = get_node_or_null("BodyguardNPC")
@onready var pintu_kayu = get_node_or_null("PintuKayu")

func _ready() -> void:
	_atur_pintu_awal()
	_atur_posisi_spawn_player()
	ScoreManager.mulai_stage("algoritma", tingkat_kesulitan)
	_muat_dan_pasang_soal()
	_hubungkan_sinyal()
	call_deferred("_cek_tutorial_algoritma_masuk")


func _cek_tutorial_algoritma_masuk() -> void:
	if tingkat_kesulitan != "tutorial" or Global.tutorial_algoritma_masuk_done or not is_inside_tree():
		return
	Global.tutorial_algoritma_masuk_done = true
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)

	await get_tree().create_timer(0.62).timeout
	if not is_inside_tree():
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		return

	var player := get_node_or_null("Player") as CharacterBody2D
	Global.bekukan_player_node(player, true)

	var bodyguard := find_child("BodyguardNPC", true, false) as Node2D
	var arcade := find_child("ArcadeCabinet", true, false) as Node2D
	var bg_pos: Vector2 = bodyguard.global_position if bodyguard else Vector2(895.0, 420.0)
	var arc_pos: Vector2 = arcade.global_position if arcade else Vector2(563.0, 390.0)

	await Global.kamera_pan_zoom(player, bg_pos, Vector2(1.28, 1.28), 0.7)
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	await Global.kamera_pan_zoom(player, arc_pos, Vector2(1.28, 1.28), 0.7)
	if not is_inside_tree():
		return

	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Ini adalah ruangan ujian terakhir! Petugas keamanan di depan pintu itu tidak akan mengizinkanmu lewat sebelum kamu menyelesaikan simulasi di Mesin Arcade tersebut."
	)
	if not is_inside_tree():
		return

	await Global.kamera_kembali_ke_player(player, 0.65)
	if not is_inside_tree():
		return

	Global.bekukan_player_node(player, false)
	ScoreManager.set_jeda_cutscene(false)
	Global.sedang_cutscene = false

func _atur_pintu_awal() -> void:
	if pintu_kayu:
		if pintu_kayu.has_method("set_unlocked"):
			pintu_kayu.set_unlocked(false, false)
		if scene_berikutnya != "":
			pintu_kayu.custom_target_scene = scene_berikutnya
			pintu_kayu.custom_target_door = target_door_berikutnya

func _atur_posisi_spawn_player() -> void:
	var player := get_node_or_null("Player") as CharacterBody2D
	var door_name: String = Global.target_door_name if Global.target_door_name != "" else "Spawn_Masuk"
	Global.target_door_name = ""

	if player:
		var target_marker := find_child(door_name, true, false) as Marker2D
		var base_pos: Vector2 = target_marker.global_position if target_marker else Vector2(624, 595)
		var pos_awal := Vector2(base_pos.x, base_pos.y + 62.0)
		var pos_akhir := base_pos
		Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.55)

func _muat_dan_pasang_soal() -> void:
	var daftar_soal: Array = _baca_json_kesulitan(tingkat_kesulitan)
	if daftar_soal.is_empty():
		push_error("Data soal kosong untuk Lantai 4 tingkat kesulitan: " + tingkat_kesulitan)
		return

	randomize()
	soal_aktif = daftar_soal[randi() % daftar_soal.size()].duplicate(true)
	if arcade_obj and arcade_obj.has_method("konfigurasi_puzzle"):
		arcade_obj.konfigurasi_puzzle(soal_aktif)

	print("[DEBUG LANTAI 4] Stage: %s | Judul: %s" % [
		tingkat_kesulitan.to_upper(),
		str(soal_aktif.get("judul", ""))
	])

func _hubungkan_sinyal() -> void:
	if arcade_obj:
		if arcade_obj.has_signal("algorithm_solved") and not arcade_obj.algorithm_solved.is_connected(_on_algorithm_solved):
			arcade_obj.algorithm_solved.connect(_on_algorithm_solved)
		if arcade_obj.has_signal("algorithm_failed") and not arcade_obj.algorithm_failed.is_connected(_on_algorithm_failed):
			arcade_obj.algorithm_failed.connect(_on_algorithm_failed)
	if bodyguard_npc and bodyguard_npc.has_signal("bodyguard_departed") and not bodyguard_npc.bodyguard_departed.is_connected(_on_bodyguard_departed):
		bodyguard_npc.bodyguard_departed.connect(_on_bodyguard_departed)

func _on_algorithm_failed() -> void:
	print("[DEBUG LANTAI 4] Eksekusi algoritma gagal! Mencatat penalti salah.")
	ScoreManager.catat_salah()

func _on_algorithm_solved() -> void:
	print("[DEBUG LANTAI 4] ALGORITMA BENAR! Pemain kini dapat berbicara dengan Bodyguard untuk membuka jalan.")
	ScoreManager.selesaikan_stage()

	if bodyguard_npc and is_instance_valid(bodyguard_npc) and bodyguard_npc.has_method("tandai_task_selesai"):
		bodyguard_npc.tandai_task_selesai()
	else:
		_on_bodyguard_departed()

	# Kembalikan kemampuan bergerak ke player agar bisa menghampiri Bodyguard
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	var player := get_node_or_null("Player") as CharacterBody2D
	Global.bekukan_player_node(player, false)
	if arcade_obj and arcade_obj.has_method("set_player_frozen"):
		arcade_obj.set_player_frozen(false)

func _on_bodyguard_departed() -> void:
	if pintu_kayu and pintu_kayu.has_method("set_unlocked"):
		pintu_kayu.set_unlocked(true, true)

func _baca_json_kesulitan(kesulitan: String) -> Array:
	if not FileAccess.file_exists(PATH_DATA_PUZZLE):
		push_error("File puzzle tidak ditemukan: " + PATH_DATA_PUZZLE)
		return []
	var file := FileAccess.open(PATH_DATA_PUZZLE, FileAccess.READ)
	var isi_teks := file.get_as_text()
	file.close()

	var data = JSON.parse_string(isi_teks)
	if typeof(data) == TYPE_DICTIONARY and data.has(kesulitan):
		return data[kesulitan]
	return []

