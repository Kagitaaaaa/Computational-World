extends Node2D

const PATH_DATA_PUZZLE = "res://resources/puzzle_data/lantai_3_abstraksi.json"

@export_enum("easy", "medium", "hard") var tingkat_kesulitan: String = "easy"
@export_file("*.tscn") var scene_berikutnya: String = ""
@export var target_door_berikutnya: String = "Spawn_Masuk"

var soal_aktif: Dictionary = {}

@onready var whiteboard_obj = get_node_or_null("Whiteboard")
@onready var pc_obj = get_node_or_null("PCObject")
@onready var buku_obj = get_node_or_null("BukuObject")
@onready var keypad_obj = get_node_or_null("DoorKeypad")
@onready var security_door = get_node_or_null("SecurityDoor")
@onready var lift_obj = get_node_or_null("Lift")

func _ready() -> void:
	_atur_pintu_awal()
	_atur_posisi_spawn_player()
	ScoreManager.mulai_stage("abstraksi", tingkat_kesulitan)
	_muat_dan_pasang_soal()
	_hubungkan_sinyal()

func _atur_pintu_awal() -> void:
	if security_door:
		if security_door.has_method("set_unlocked"):
			security_door.set_unlocked(false, false)
		if scene_berikutnya != "":
			security_door.custom_target_scene = scene_berikutnya
			security_door.custom_target_door = target_door_berikutnya
	if lift_obj:
		lift_obj.always_unlocked = false
		lift_obj.set_unlocked(false, false)
		if scene_berikutnya != "":
			lift_obj.custom_target_scene = scene_berikutnya
			lift_obj.custom_target_door = target_door_berikutnya

func _atur_posisi_spawn_player() -> void:
	var player := get_node_or_null("Player") as CharacterBody2D
	var door_name: String = Global.target_door_name if Global.target_door_name != "" else "Spawn_Masuk"
	Global.target_door_name = ""

	if player:
		var target_marker := find_child(door_name, true, false) as Marker2D
		var base_pos: Vector2 = target_marker.global_position if target_marker else Vector2(640, 580)
		var pos_awal := Vector2(base_pos.x, 680.0)
		var pos_akhir := Vector2(base_pos.x, 580.0)
		Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.58)

func _muat_dan_pasang_soal() -> void:
	var daftar_soal: Array = _baca_json_kesulitan(tingkat_kesulitan)
	if daftar_soal.is_empty():
		push_error("Data soal kosong untuk tingkat kesulitan: " + tingkat_kesulitan)
		return

	randomize()
	soal_aktif = daftar_soal[randi() % daftar_soal.size()].duplicate(true)

	if whiteboard_obj and whiteboard_obj.has_method("atur_konten") and soal_aktif.has("papan_tulis"):
		var pt: Dictionary = soal_aktif["papan_tulis"]
		whiteboard_obj.atur_konten(str(pt.get("judul", "")), str(pt.get("isi", "")))

	if buku_obj and buku_obj.has_method("atur_konten") and soal_aktif.has("buku"):
		var bk: Dictionary = soal_aktif["buku"]
		buku_obj.atur_konten(
			str(bk.get("judul_halaman_1", "")), str(bk.get("isi_halaman_1", "")),
			str(bk.get("judul_halaman_2", "")), str(bk.get("isi_halaman_2", ""))
		)

	if pc_obj and pc_obj.has_method("atur_konten") and soal_aktif.has("komputer"):
		var pc: Dictionary = soal_aktif["komputer"]
		pc_obj.atur_konten(str(pc.get("judul", "")), str(pc.get("isi", "")))

	var pin: String = str(soal_aktif.get("pin", "1234"))
	if keypad_obj and keypad_obj.has_method("atur_pin"):
		keypad_obj.atur_pin(pin)

	print("[DEBUG LANTAI 3] Stage: %s | Target PIN: %s | Judul: %s" % [
		tingkat_kesulitan.to_upper(),
		pin,
		str(soal_aktif.get("judul", ""))
	])

func _hubungkan_sinyal() -> void:
	if keypad_obj:
		if not keypad_obj.pin_unlocked.is_connected(_on_pin_unlocked):
			keypad_obj.pin_unlocked.connect(_on_pin_unlocked)
		if not keypad_obj.pin_failed.is_connected(_on_pin_failed):
			keypad_obj.pin_failed.connect(_on_pin_failed)

func _on_pin_failed() -> void:
	print("[DEBUG LANTAI 3] Pemain memasukkan PIN salah! Mencatat penalti salah.")
	ScoreManager.catat_salah()

func _on_pin_unlocked() -> void:
	print("[DEBUG LANTAI 3] PIN BENAR! Pintu keamanan terbuka. Menyelesaikan stage.")
	ScoreManager.selesaikan_stage()
	if security_door and security_door.has_method("set_unlocked"):
		security_door.set_unlocked(true, true)
	if lift_obj and lift_obj.has_method("set_unlocked"):
		lift_obj.set_unlocked(true, true)

func _baca_json_kesulitan(kesulitan: String) -> Array:
	if not FileAccess.file_exists(PATH_DATA_PUZZLE):
		push_error("File puzzle tidak ditemukan: " + PATH_DATA_PUZZLE)
		return []
	var file = FileAccess.open(PATH_DATA_PUZZLE, FileAccess.READ)
	var isi_teks = file.get_as_text()
	file.close()

	var data = JSON.parse_string(isi_teks)
	if typeof(data) == TYPE_DICTIONARY and data.has(kesulitan):
		return data[kesulitan]
	return []
