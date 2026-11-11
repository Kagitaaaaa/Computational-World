extends Node2D

const PATH_DATA_PUZZLE := "res://resources/puzzle_data/lantai_4_algoritma.json"

@export_enum("easy", "medium", "hard") var tingkat_kesulitan: String = "easy"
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

func _on_algorithm_failed() -> void:
	print("[DEBUG LANTAI 4] Eksekusi algoritma gagal! Mencatat penalti salah.")
	ScoreManager.catat_salah()

func _on_algorithm_solved() -> void:
	print("[DEBUG LANTAI 4] ALGORITMA BENAR! Memulai animasi bodyguard menghilang.")
	ScoreManager.selesaikan_stage()

	var player := get_node_or_null("Player") as CharacterBody2D
	if player:
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
		if player.has_node("AnimatedSprite2D") and "arah_terakhir" in player:
			player.get_node("AnimatedSprite2D").play("idle_" + str(player.get("arah_terakhir")))

	# Jeda singkat 0.2 detik setelah layar kembali ke ruangan
	await get_tree().create_timer(0.2).timeout

	# Jalankan animasi bodyguard menghilang secara perlahan
	if bodyguard_npc and is_instance_valid(bodyguard_npc):
		if bodyguard_npc.has_method("hilang_secara_perlahan"):
			await bodyguard_npc.hilang_secara_perlahan()
		elif bodyguard_npc.has_method("minggir_buka_jalan"):
			await bodyguard_npc.minggir_buka_jalan(true)

	# Buka kunci pintu kayu setelah bodyguard menghilang
	if pintu_kayu and pintu_kayu.has_method("set_unlocked"):
		pintu_kayu.set_unlocked(true, true)

	# Jeda sejenak 0.25 detik sebelum mengembalikan kontrol gerak
	await get_tree().create_timer(0.25).timeout

	# Kembalikan kemampuan bergerak ke player
	if player and is_instance_valid(player):
		player.set_physics_process(true)
	if arcade_obj and arcade_obj.has_method("set_player_frozen"):
		arcade_obj.set_player_frozen(false)

	print("[DEBUG LANTAI 4] Animasi selesai! Player dapat bergerak kembali.")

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

