extends Node2D

const PATH_DATA_PUZZLE = "res://resources/puzzle_data/lantai_2_pola.json"

@export_enum("easy", "medium", "hard") var tingkat_kesulitan: String = "easy"
@export_file("*.tscn") var scene_berikutnya: String = ""
@export var target_door_berikutnya: String = "Spawn_Masuk"
@export var acak_posisi_pintu_saat_ulang: bool = false

var soal_aktif: Dictionary = {}

func _ready() -> void:
	_atur_posisi_spawn_player()
	ScoreManager.mulai_stage("pola", tingkat_kesulitan)
	_muat_dan_pasang_soal()

func _atur_posisi_spawn_player() -> void:
	var player := get_node_or_null("Player") as CharacterBody2D
	var door_name: String = Global.target_door_name if Global.target_door_name != "" else "Spawn_Masuk"
	Global.target_door_name = ""
	
	if player:
		var target_marker := find_child(door_name, true, false) as Marker2D
		var base_pos: Vector2 = target_marker.global_position if target_marker else player.global_position
		# Mulai dari bagian bawah lorong tengah (y=696) lalu berjalan masuk ke ruangan (y=624)
		var pos_awal := Vector2(base_pos.x, 696.0)
		var pos_akhir := Vector2(base_pos.x, 624.0)
		Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.58)

func _muat_dan_pasang_soal() -> void:
	if Global.kesulitan_aktif_lantai_2 == tingkat_kesulitan and not Global.soal_aktif_lantai_2.is_empty():
		soal_aktif = Global.soal_aktif_lantai_2.duplicate(true)
		if acak_posisi_pintu_saat_ulang and soal_aktif.has("pilihan"):
			var pil: Array = soal_aktif["pilihan"].duplicate()
			pil.shuffle()
			soal_aktif["pilihan"] = pil
	else:
		var daftar_soal: Array = _baca_json_kesulitan(tingkat_kesulitan)
		if daftar_soal.is_empty():
			push_error("Data soal kosong untuk tingkat kesulitan: " + tingkat_kesulitan)
			return
		randomize()
		soal_aktif = daftar_soal[randi() % daftar_soal.size()].duplicate(true)
		Global.kesulitan_aktif_lantai_2 = tingkat_kesulitan
		Global.soal_aktif_lantai_2 = soal_aktif.duplicate(true)
	
	var hologram = get_node_or_null("Hologram")
	if hologram and hologram.has_method("atur_soal"):
		hologram.atur_soal(
			str(soal_aktif.get("judul", "Lengkapi Deret")),
			str(soal_aktif.get("deret", "")),
			str(soal_aktif.get("hint", ""))
		)
	
	var daftar_pintu: Array[Node] = _ambil_semua_pintu()
	var pilihan_jawaban: Array = soal_aktif.get("pilihan", [])
	
	for i in range(daftar_pintu.size()):
		var pintu = daftar_pintu[i]
		var teks_pilihan = str(pilihan_jawaban[i]) if i < pilihan_jawaban.size() else "?"
		if pintu.has_method("atur_jawaban"):
			pintu.atur_jawaban(teks_pilihan, self)
	
	print("[DEBUG LANTAI 2] Stage: %s | Deret: '%s' | Jawaban Pilihan Pintu: %s" % [
		tingkat_kesulitan.to_upper(),
		str(soal_aktif.get("deret", "")),
		str(pilihan_jawaban)
	])

func _ambil_semua_pintu() -> Array[Node]:
	var hasil: Array[Node] = []
	for child in get_children():
		if child is Area2D and String(child.name).begins_with("Pintu_"):
			hasil.append(child)
	hasil.sort_custom(func(a: Node, b: Node) -> bool:
		var num_a = int(String(a.name).replace("Pintu_", ""))
		var num_b = int(String(b.name).replace("Pintu_", ""))
		return num_a < num_b
	)
	return hasil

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

func periksa_jawaban(jawaban_dipilih: String, pintu_node: Area2D) -> void:
	var jawaban_benar = str(soal_aktif.get("jawaban", ""))
	
	if jawaban_dipilih == jawaban_benar:
		print("[DEBUG LANTAI 2] BENAR! Pintu '%s' memiliki jawaban yang tepat (%s)." % [
			pintu_node.name,
			jawaban_dipilih
		])
		ScoreManager.selesaikan_stage()
		
		Global.soal_aktif_lantai_2 = {}
		Global.kesulitan_aktif_lantai_2 = ""
		Global.target_door_name = target_door_berikutnya
		
		if scene_berikutnya != "":
			Global.transisi_ke_scene(scene_berikutnya, target_door_berikutnya, 0.38)
		else:
			print("[DEBUG LANTAI 2] Seluruh stage Lantai 2 selesai!")
	else:
		print("[DEBUG LANTAI 2] SALAH! Pintu '%s' bernilai '%s' (Jawaban seharusnya bukan itu). Mengulang stage %s dengan angka yang sama dan poin dikurangi!" % [
			pintu_node.name,
			jawaban_dipilih,
			tingkat_kesulitan.to_upper()
		])
		ScoreManager.catat_salah()
		Global.ulang_scene_dengan_transisi("Spawn_Masuk", 0.38)
