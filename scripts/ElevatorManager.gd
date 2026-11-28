class_name ElevatorManager
extends Node2D

signal status_changed(power: bool, gear: bool, card: bool)
signal diagnosis_status_changed(checked: bool)
signal keycard_changed(owned: bool)
signal elevator_unlocked()
signal notification_requested(message: String, is_alert: bool)
signal banner_queue_finished()

const COLOR_BANNER_SUCCESS: Color = Color(0.48, 0.96, 0.54, 1.0)
const COLOR_BANNER_INFO: Color = Color(0.46, 0.92, 1.0, 1.0)
const COLOR_BANNER_ALERT: Color = Color(1.0, 0.28, 0.28, 1.0)
const COLOR_OUTLINE_NORMAL: Color = Color(0.08, 0.1, 0.14, 0.96)
const COLOR_OUTLINE_ALERT: Color = Color(0.18, 0.03, 0.04, 0.98)

@export_group("Status Sistem Pintu")
@export var diagnosis_checked: bool = false:
	set(value):
		if diagnosis_checked == value:
			return
		diagnosis_checked = value
		Global.lantai1_diagnosis_checked = value
		if not _sedang_memuat_state:
			diagnosis_status_changed.emit(diagnosis_checked)

@export var power_fixed: bool = false:
	set(value):
		if power_fixed == value:
			return
		power_fixed = value
		Global.lantai1_power_fixed = value
		_on_state_updated()

@export var gear_fixed: bool = false:
	set(value):
		if gear_fixed == value:
			return
		gear_fixed = value
		Global.lantai1_gear_fixed = value
		_on_state_updated()

@export var card_scanned: bool = false:
	set(value):
		if card_scanned == value:
			return
		card_scanned = value
		Global.lantai1_card_scanned = value
		_on_state_updated()

@export var has_keycard: bool = false:
	set(value):
		if has_keycard == value:
			return
		has_keycard = value
		Global.lantai1_has_keycard = value
		keycard_changed.emit(has_keycard)

@export_group("Konfigurasi Level")
@export_enum("tutorial", "easy", "medium", "hard") var tingkat_kesulitan: String = "easy"
@export_file("*.tscn") var scene_berikutnya: String = "res://scenes/levels/lantai_1_tutorial/pola_room.tscn"
@export var target_door_berikutnya: String = "Spawn_Masuk"
@export var node_lift_path: NodePath = NodePath("Lift")

var lift_terbuka: bool = false
var _sedang_memuat_state: bool = false
var _hud_layer: CanvasLayer = null
var _alert_ambience_rect: TextureRect = null
var _tween_alert_ambience: Tween = null
var _banner_selesai_holder: VBoxContainer = null
var _label_selesai_judul: Label = null
var _label_selesai_status: Label = null
var _label_selesai_subteks: Label = null
var _tween_banner_selesai: Tween = null
var _banner_queue: Array[Dictionary] = []
var _banner_aktif: Dictionary = {}
var _sedang_tampil_banner: bool = false

func _enter_tree() -> void:
	add_to_group("elevator_manager")

func _exit_tree() -> void:
	sembunyikan_banner_langsung()

func _ready() -> void:
	if Global.lantai1_kesulitan_aktif != tingkat_kesulitan:
		Global.reset_lantai_1(tingkat_kesulitan)

	_atur_posisi_spawn_player()
	ScoreManager.mulai_stage("dekomposisi", tingkat_kesulitan)
	_buat_toast_overlay()

	_sedang_memuat_state = true
	diagnosis_checked = Global.lantai1_diagnosis_checked
	power_fixed = Global.lantai1_power_fixed
	gear_fixed = Global.lantai1_gear_fixed
	has_keycard = Global.lantai1_has_keycard
	card_scanned = Global.lantai1_card_scanned
	lift_terbuka = Global.lantai1_lift_opened
	_sedang_memuat_state = false

	diagnosis_status_changed.emit(diagnosis_checked)
	status_changed.emit(power_fixed, gear_fixed, card_scanned)
	keycard_changed.emit(has_keycard)

	if is_all_fixed():
		_aktifkan_lift(not lift_terbuka)

	call_deferred("_cek_tutorial_masuk")

static func get_manager(context: Node) -> ElevatorManager:
	if context == null or not context.is_inside_tree():
		return null
	return context.get_tree().get_first_node_in_group("elevator_manager") as ElevatorManager

func _atur_posisi_spawn_player() -> void:
	var root_scene: Node = self if get_node_or_null("Player") != null else get_parent()
	if root_scene == null:
		return
	var player := root_scene.get_node_or_null("Player") as CharacterBody2D
	if player == null:
		return

	var door_name: String = Global.target_door_name
	Global.target_door_name = ""
	var is_corridor: bool = root_scene.has_node("Pintu_2")

	if door_name != "":
		var target_marker := root_scene.find_child(door_name, true, false) as Marker2D
		if target_marker:
			var pos_akhir: Vector2 = target_marker.global_position
			if is_corridor and door_name.begins_with("Spawn_Pintu_"):
				Global.mainkan_animasi_masuk_player(player, pos_akhir + Vector2(0.0, -30.0), pos_akhir, "down", 0.45)
			else:
				Global.mainkan_animasi_masuk_player(player, pos_akhir + Vector2(0.0, 58.0), pos_akhir, "up", 0.58)
			return

	var spawn_masuk := root_scene.find_child("Spawn_Masuk", true, false) as Marker2D
	if spawn_masuk == null:
		spawn_masuk = root_scene.find_child("Spawn_Pintu_1", true, false) as Marker2D
	var dest_pos: Vector2 = spawn_masuk.global_position if spawn_masuk else player.global_position
	Global.mainkan_animasi_masuk_player(player, dest_pos + Vector2(0.0, 58.0), dest_pos, "up", 0.58)

func tandai_diagnosis_diperiksa() -> void:
	if diagnosis_checked:
		return
	diagnosis_checked = true

func cek_prasyarat_pintu_ruangan() -> bool:
	if not diagnosis_checked:
		tampilkan_banner_alert("CEK DIAGNOSIS DULU", "TERKUNCI", "Periksa Monitor Diagnosis di sebelah kiri pintu utama terlebih dahulu!")
		return false
	return true

func cek_prasyarat_katrol() -> bool:
	if tingkat_kesulitan == "hard" and not power_fixed:
		ScoreManager.catat_salah()
		tampilkan_banner_alert("DAYA BELUM AKTIF", "TERKUNCI", "Nyalakan Pusat Listrik (Pintu 1) sebelum menguji Mesin Katrol")
		return false
	return true

func set_power_fixed(value: bool = true) -> void:
	if value:
		Global.lantai1_power_error = false
	if power_fixed == value:
		return
	if value:
		tampilkan_banner_selesai("CABANG LISTRIK", "SELESAI")
	power_fixed = value

func set_power_error(value: bool) -> void:
	if Global.lantai1_power_error == value:
		return
	Global.lantai1_power_error = value
	if not _sedang_memuat_state:
		status_changed.emit(power_fixed, gear_fixed, card_scanned)

func set_gear_fixed(value: bool = true) -> void:
	if gear_fixed == value:
		return
	if value:
		tampilkan_banner_selesai("CABANG KATROL", "SELESAI")
	gear_fixed = value

func collect_keycard() -> void:
	if has_keycard:
		return
	has_keycard = true
	tampilkan_banner_selesai("KARTU AKSES", "SELESAI")

func try_scan_card() -> bool:
	if card_scanned:
		tampilkan_banner_info("KARTU AKSES", "TERVERIFIKASI", "", 1.15)
		return true
	if not has_keycard:
		ScoreManager.catat_salah()
		tampilkan_banner_alert("AKSES DITOLAK", "TERKUNCI", "Ambil Kartu Akses di Ruang Otorisasi (Pintu 3)")
		return false
	if tingkat_kesulitan == "medium" and not power_fixed:
		ScoreManager.catat_salah()
		tampilkan_banner_alert("DAYA BELUM AKTIF", "TERKUNCI", "Selesaikan Pintu 1 (Pusat Listrik) sebelum memindai Kartu Akses")
		return false
	if tingkat_kesulitan == "hard" and (not power_fixed or not gear_fixed):
		ScoreManager.catat_salah()
		tampilkan_banner_alert("SISTEM BELUM SIAP", "TERKUNCI", "Selesaikan Pintu 1 (Listrik) & Pintu 2 (Katrol) sebelum otorisasi akhir")
		return false
	Global.mainkan_sfx_id("scanner_ok", 0.0)
	tampilkan_banner_selesai("CABANG AKSES", "SELESAI")
	card_scanned = true
	return true

func gunakan_hint(maks_clue: int = 2) -> bool:
	return ScoreManager.gunakan_clue(maks_clue)

func is_all_fixed() -> bool:
	return power_fixed and gear_fixed and card_scanned

func get_completed_count() -> int:
	return int(power_fixed) + int(gear_fixed) + int(card_scanned)

func _on_state_updated() -> void:
	if _sedang_memuat_state:
		return
	status_changed.emit(power_fixed, gear_fixed, card_scanned)
	if is_all_fixed() and not lift_terbuka:
		_aktifkan_lift(true)

func _aktifkan_lift(mainkan_animasi: bool = true) -> void:
	lift_terbuka = true
	Global.lantai1_lift_opened = true
	var lift_node := _temukan_node_lift()
	if lift_node and lift_node.has_method("set_unlocked"):
		lift_node.call("set_unlocked", true, mainkan_animasi)
	elevator_unlocked.emit()
	if mainkan_animasi:
		Global.mainkan_sfx_id("door_unlock", -1.0)
		tampilkan_banner_selesai("PINTU", "TERBUKA", 1.55)
		var root_scene := get_tree().current_scene
		if tingkat_kesulitan == "tutorial" and root_scene and root_scene.has_node("Pintu_2") and not Global.tutorial_lorong_beres_done:
			Global.tutorial_lorong_beres_done = true
			call_deferred("_jalankan_tutorial_lorong_beres")


func _dapatkan_player_aktif() -> CharacterBody2D:
	var root_scene := get_tree().current_scene
	if root_scene == null:
		return null
	return root_scene.find_child("Player", true, false) as CharacterBody2D


func _dapatkan_posisi_fokus(node_name: String, fallback_pos: Vector2, offset: Vector2 = Vector2.ZERO) -> Vector2:
	var root_scene := get_tree().current_scene
	if root_scene == null:
		return fallback_pos
	var node := root_scene.find_child(node_name, true, false) as Node2D
	if node == null:
		return fallback_pos
	if node.global_position.is_zero_approx():
		var sprite_child := node.get_node_or_null("Sprite2D") as Node2D
		if sprite_child:
			return sprite_child.global_position + offset
	return node.global_position + offset


func _cek_tutorial_masuk() -> void:
	if tingkat_kesulitan != "tutorial" or not is_inside_tree():
		return
	var root_scene := get_tree().current_scene
	if root_scene == null:
		return

	var di_lorong := root_scene.has_node("Pintu_2")
	var perlu_lorong := di_lorong and not Global.tutorial_lorong_awal_done
	var perlu_scanner := di_lorong and not perlu_lorong and has_keycard and not card_scanned and not Global.tutorial_lorong_scanner_done
	var perlu_listrik := root_scene.has_node("PanelListrik") and not Global.tutorial_room1_listrik_done
	var perlu_katrol := root_scene.has_node("MesinKatrol") and not Global.tutorial_room2_katrol_done
	var perlu_akses := root_scene.has_node("MejaKeycard") and not Global.tutorial_room3_akses_done
	if not (perlu_lorong or perlu_scanner or perlu_listrik or perlu_katrol or perlu_akses):
		return

	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)
	await get_tree().create_timer(0.64).timeout
	if not is_inside_tree():
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		return

	var player := _dapatkan_player_aktif()
	Global.bekukan_player_node(player, true)
	Global.mulai_sesi_dialog_bisa_skip()

	if perlu_lorong:
		Global.tutorial_lorong_awal_done = true
		var mon_target := _dapatkan_posisi_fokus("MonitorDiagnosis", Vector2(1076.0, 82.0), Vector2(45.0, 45.0))
		await Global.kamera_pan_zoom(player, mon_target, Vector2(1.22, 1.22), 0.75)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_percakapan([
			{"speaker": "Prof. Reza Auditzy", "text": "Halo {nama_mc}, dengar suaraku, kan? Aturan tes ini sederhana kok: kamu cukup terus maju melewati setiap ruangan sampai lantai terakhir."},
			{"speaker": "Prof. Reza Auditzy", "text": "Tapi sebelum bisa masuk ke pintu-pintu perbaikan di lorong ini, cek Monitor Diagnosis di sebelah kiri pintu utama dulu biar tahu bagian apa saja yang rusak!"},
		], player, false)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.kamera_kembali_ke_player(player, 0.65)
	elif perlu_scanner:
		Global.tutorial_lorong_scanner_done = true
		var scan_target := _dapatkan_posisi_fokus("ScannerLift", Vector2(1312.0, 48.0), Vector2(-10.0, 42.0))
		await Global.kamera_pan_zoom(player, scan_target, Vector2(1.25, 1.25), 0.75)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_percakapan([
			{"speaker": "Prof. Reza Auditzy", "text": "Mantap, Kartu Akses sudah ada di tanganmu! Tapi pintunya belum mengenalimu sebelum kartunya diverifikasi."},
			{"speaker": "Prof. Reza Auditzy", "text": "Sekarang arahkan langkahmu ke mesin Scanner Verifikasi di sebelah kanan pintu utama ini lalu pindai Kartu Akses tersebut!"},
		], player, false)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.kamera_kembali_ke_player(player, 0.65)
	elif perlu_listrik:
		Global.tutorial_room1_listrik_done = true
		var panel_pos := _dapatkan_posisi_fokus("PanelListrik", Vector2(531.0, 167.0), Vector2(0.0, 20.0))
		await Global.kamera_pan_zoom(player, panel_pos, Vector2(1.22, 1.22), 0.7)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_dialog_baris(
			"Prof. Reza Auditzy",
			"Untuk menyalakan panel listrik ini, kamu hanya perlu menyambungkan kabel-kabel yang putus sesuai warnanya, lalu tarik sakelar utamanya."
		)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.kamera_kembali_ke_player(player, 0.6)
	elif perlu_katrol:
		Global.tutorial_room2_katrol_done = true
		var katrol_pos := _dapatkan_posisi_fokus("MesinKatrol", Vector2(531.0, 167.0), Vector2(0.0, 20.0))
		await Global.kamera_pan_zoom(player, katrol_pos, Vector2(1.22, 1.22), 0.7)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_dialog_baris(
			"Prof. Reza Auditzy",
			"Mesin katrol ini macet karena roda giginya berkarat. Klik roda gigi yang berkarat untuk melepasnya, lalu pasang roda gigi baru yang ukurannya sesuai dengan porosnya."
		)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.kamera_kembali_ke_player(player, 0.6)
	elif perlu_akses:
		Global.tutorial_room3_akses_done = true
		var meja_pos := _dapatkan_posisi_fokus("MejaKeycard", Vector2(525.0, 366.0), Vector2(0.0, -15.0))
		await Global.kamera_pan_zoom(player, meja_pos, Vector2(1.22, 1.22), 0.7)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_dialog_baris(
			"Prof. Reza Auditzy",
			"Di ruangan ini, ambil Kartu Akses di atas meja, lalu bawa keluar kembali ke lorong untuk diverifikasi."
		)
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.kamera_kembali_ke_player(player, 0.6)

	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return
	Global.bekukan_player_node(player, false)
	ScoreManager.set_jeda_cutscene(false)
	Global.sedang_cutscene = false


func jalankan_tutorial_diagnosis_jika_perlu() -> void:
	if tingkat_kesulitan != "tutorial" or Global.tutorial_lorong_lift_done or not is_inside_tree():
		return
	Global.tutorial_lorong_lift_done = true
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)

	var player := _dapatkan_player_aktif()
	Global.bekukan_player_node(player, true)
	Global.mulai_sesi_dialog_bisa_skip()

	await Global.jalankan_percakapan([
		{"speaker": "Prof. Reza Auditzy", "text": "Nah, bagus! Setelah kamu memeriksa Monitor Diagnosis, akses ketiga ruangan perbaikan di lorong ini sekarang sudah terbuka."},
		{"speaker": "Prof. Reza Auditzy", "text": "Untuk membuka pintu otomatis utama, selesaikan tiga permasalahan berikut:"},
	], player, false)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	var p1_pos := _dapatkan_posisi_fokus("Pintu_1", Vector2(405.0, 235.0), Vector2(0.0, 12.0))
	await Global.kamera_pan_zoom(player, p1_pos, Vector2(1.18, 1.18), 0.75)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Pertama, Ruang Pusat Listrik di pintu kiri untuk memulihkan daya utama yang padam."
	)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	var p2_pos := _dapatkan_posisi_fokus("Pintu_2", Vector2(780.0, 235.0), Vector2(0.0, 12.0))
	await Global.kamera_pan_zoom(player, p2_pos, Vector2(1.18, 1.18), 0.7)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Kedua, Ruang Mesin Katrol di pintu tengah untuk memperbaiki penggerak pintu otomatis yang macet."
	)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	var p3_pos := _dapatkan_posisi_fokus("Pintu_3", Vector2(1660.0, 235.0), Vector2(0.0, 12.0))
	await Global.kamera_pan_zoom(player, p3_pos, Vector2(1.18, 1.18), 0.8)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Dan ketiga, Ruang Otorisasi Akses di pintu kanan untuk mendapatkan kartu akses keamanan pintu."
	)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.kamera_kembali_ke_player(player, 0.7)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Silakan jelajahi ketiga ruangan tersebut, kamu bebas ingin menyelesaikan yang mana terlebih dahulu!"
	)
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	Global.bekukan_player_node(player, false)
	ScoreManager.set_jeda_cutscene(false)
	Global.sedang_cutscene = false


func _jalankan_tutorial_lorong_beres() -> void:
	if not is_inside_tree():
		return
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)
	var player := _dapatkan_player_aktif()
	Global.bekukan_player_node(player, true)

	# Tunggu antrean banner selesai agar tidak bertabrakan dengan dialog.
	var batas_ms: int = Time.get_ticks_msec() + 5500
	while is_inside_tree() and (_sedang_tampil_banner or not _banner_queue.is_empty()) and Time.get_ticks_msec() < batas_ms:
		await get_tree().create_timer(0.12).timeout
	if not is_inside_tree():
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		return
	sembunyikan_banner_langsung()

	await get_tree().create_timer(0.18).timeout
	if not is_inside_tree():
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		return

	Global.mulai_sesi_dialog_bisa_skip()
	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Kerja bagus! Semua sistem sudah aktif dan terverifikasi. Pintu otomatis kini terbuka, silakan lanjut ke ruangan berikutnya!"
	)
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	Global.bekukan_player_node(player, false)
	ScoreManager.set_jeda_cutscene(false)
	Global.sedang_cutscene = false

func _temukan_node_lift() -> Node:
	if node_lift_path != NodePath("") and has_node(node_lift_path):
		return get_node(node_lift_path)
	if get_parent() and get_parent().has_node("Lift"):
		return get_parent().get_node("Lift")
	return get_tree().get_first_node_in_group("elevator_door")

func masuk_ke_lift() -> void:
	if not is_all_fixed():
		tampilkan_banner_alert("PINTU", "TERKUNCI", "Periksa Monitor Diagnosis di samping Pintu")
		return
	ScoreManager.selesaikan_stage()
	Global.target_door_name = target_door_berikutnya
	if scene_berikutnya != "":
		Global.transisi_ke_scene(scene_berikutnya, target_door_berikutnya, 0.45)

func tampilkan_banner_selesai(judul: String, status: String = "SELESAI", durasi_hold: float = 1.45, subteks: String = "") -> void:
	_antrekan_banner({
		"judul": judul,
		"status": status,
		"subteks": subteks,
		"tipe": "success",
		"durasi_hold": durasi_hold,
		"sfx": "stage_clear",
	})

func tampilkan_banner_info(judul: String, status: String, subteks: String = "", durasi_hold: float = 1.2) -> void:
	_antrekan_banner({
		"judul": judul,
		"status": status,
		"subteks": subteks,
		"tipe": "info",
		"durasi_hold": durasi_hold,
		"sfx": "",
	})

func tampilkan_banner_alert(judul: String, status: String, subteks: String = "", durasi_hold: float = 1.35) -> void:
	var pesan_gabung := "%s - %s%s" % [judul, status, (": " + subteks) if subteks != "" else ""]
	notification_requested.emit(pesan_gabung, true)
	_antrekan_banner({
		"judul": judul,
		"status": status,
		"subteks": subteks,
		"tipe": "alert",
		"durasi_hold": durasi_hold,
		"sfx": "scanner_denied",
	})

func tampilkan_notifikasi(pesan: String, is_alert: bool = false) -> void:
	notification_requested.emit(pesan, is_alert)
	var bersih := pesan.replace("[!]", "").replace("[★]", "").strip_edges()
	if is_alert:
		tampilkan_banner_alert("PERINGATAN", "TERKUNCI", bersih)
	else:
		tampilkan_banner_info("STATUS SISTEM", bersih.to_upper(), "", 1.35)

func _antrekan_banner(item: Dictionary) -> void:
	if _banner_selesai_holder == null or _label_selesai_judul == null or _label_selesai_status == null:
		return
	var tipe: String = str(item.get("tipe", "success"))
	if tipe == "alert":
		# Segarkan alert aktif langsung tanpa menumpuk antrean.
		if _sedang_tampil_banner and str(_banner_aktif.get("tipe", "")) == "alert":
			if _tween_banner_selesai and _tween_banner_selesai.is_running():
				_tween_banner_selesai.kill()
			_sedang_tampil_banner = false
			_tampilkan_banner_sekarang(item)
			return
		for i in range(_banner_queue.size() - 1, -1, -1):
			if str(_banner_queue[i].get("tipe", "")) == "alert":
				_banner_queue.remove_at(i)
	_banner_queue.append(item)
	if not _sedang_tampil_banner:
		_proses_antrean_banner()

func _proses_antrean_banner() -> void:
	if _banner_queue.is_empty():
		_sedang_tampil_banner = false
		_banner_aktif = {}
		banner_queue_finished.emit()
		return
	var next_item: Dictionary = _banner_queue.pop_front()
	_tampilkan_banner_sekarang(next_item)

func _tampilkan_banner_sekarang(item: Dictionary) -> void:
	if _banner_selesai_holder == null or _label_selesai_judul == null or _label_selesai_status == null:
		return
	_sedang_tampil_banner = true
	_banner_aktif = item

	var tipe: String = str(item.get("tipe", "success"))
	var is_alert: bool = (tipe == "alert")
	var judul: String = str(item.get("judul", ""))
	var status: String = str(item.get("status", ""))
	var subteks: String = str(item.get("subteks", ""))
	var durasi_hold: float = float(item.get("durasi_hold", 1.45))
	var sfx_id: String = str(item.get("sfx", ""))

	_label_selesai_judul.text = judul
	_label_selesai_status.text = status
	if _label_selesai_subteks:
		_label_selesai_subteks.text = subteks
		_label_selesai_subteks.visible = (subteks != "")

	var warna_judul: Color = Color(1.0, 0.92, 0.92, 1.0) if is_alert else Color.WHITE
	var warna_status: Color = COLOR_BANNER_ALERT if is_alert else (COLOR_BANNER_INFO if tipe == "info" else COLOR_BANNER_SUCCESS)
	var warna_outline: Color = COLOR_OUTLINE_ALERT if is_alert else COLOR_OUTLINE_NORMAL
	var warna_sub: Color = Color(1.0, 0.88, 0.88, 1.0) if is_alert else Color(0.90, 0.98, 0.92, 1.0)

	_label_selesai_judul.add_theme_color_override("font_color", warna_judul)
	_label_selesai_judul.add_theme_color_override("font_outline_color", warna_outline)
	_label_selesai_status.add_theme_color_override("font_color", warna_status)
	_label_selesai_status.add_theme_color_override("font_outline_color", warna_outline)
	if _label_selesai_subteks:
		_label_selesai_subteks.add_theme_color_override("font_color", warna_sub)
		_label_selesai_subteks.add_theme_color_override("font_outline_color", warna_outline)

	if sfx_id == "stage_clear":
		Global.mainkan_ui_sfx("stage_clear", -2.0)
	elif sfx_id != "":
		Global.mainkan_sfx_id(sfx_id, 0.0)

	if is_alert:
		_picu_ambience_merah()
		Global.guncang_kamera_aktif(0.14, 5.5)

	if _tween_banner_selesai and _tween_banner_selesai.is_running():
		_tween_banner_selesai.kill()

	_banner_selesai_holder.visible = true
	_banner_selesai_holder.modulate.a = 0.0
	_banner_selesai_holder.reset_size()
	_banner_selesai_holder.pivot_offset = _banner_selesai_holder.size * 0.5
	_banner_selesai_holder.scale = Vector2(0.92, 0.92)

	var hold_aktual: float = minf(durasi_hold, 1.25) if not _banner_queue.is_empty() else durasi_hold
	var fade_in: float = 0.16 if is_alert else 0.28
	var fade_out: float = 0.30 if not _banner_queue.is_empty() else 0.38

	_tween_banner_selesai = create_tween()
	_tween_banner_selesai.tween_property(_banner_selesai_holder, "modulate:a", 1.0, fade_in).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_banner_selesai.parallel().tween_property(_banner_selesai_holder, "scale", Vector2.ONE, fade_in + 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_banner_selesai.tween_interval(hold_aktual)
	_tween_banner_selesai.tween_property(_banner_selesai_holder, "modulate:a", 0.0, fade_out).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_banner_selesai.tween_callback(func() -> void:
		if is_instance_valid(_banner_selesai_holder):
			_banner_selesai_holder.visible = false
	)
	_tween_banner_selesai.tween_interval(0.08)
	_tween_banner_selesai.tween_callback(_proses_antrean_banner)

func _picu_ambience_merah() -> void:
	if _alert_ambience_rect == null:
		return
	if _tween_alert_ambience and _tween_alert_ambience.is_running():
		_tween_alert_ambience.kill()
	_alert_ambience_rect.visible = true
	_alert_ambience_rect.modulate.a = 0.0
	_tween_alert_ambience = create_tween()
	_tween_alert_ambience.tween_property(_alert_ambience_rect, "modulate:a", 1.0, 0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_alert_ambience.tween_property(_alert_ambience_rect, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_alert_ambience.tween_callback(func() -> void:
		if is_instance_valid(_alert_ambience_rect):
			_alert_ambience_rect.visible = false
	)

func sembunyikan_banner_langsung() -> void:
	_banner_queue.clear()
	_banner_aktif = {}
	_sedang_tampil_banner = false
	if _tween_banner_selesai and _tween_banner_selesai.is_running():
		_tween_banner_selesai.kill()
	if _banner_selesai_holder:
		_banner_selesai_holder.visible = false
		_banner_selesai_holder.modulate.a = 0.0
		_banner_selesai_holder.scale = Vector2.ONE
	if _tween_alert_ambience and _tween_alert_ambience.is_running():
		_tween_alert_ambience.kill()
	if _alert_ambience_rect:
		_alert_ambience_rect.visible = false
		_alert_ambience_rect.modulate.a = 0.0

func apakah_banner_aktif() -> bool:
	return _sedang_tampil_banner

func dapatkan_banner_aktif() -> Dictionary:
	return _banner_aktif.duplicate()

func dapatkan_jumlah_antrean_banner() -> int:
	return _banner_queue.size()

func _buat_toast_overlay() -> void:
	if _hud_layer != null:
		return
	var font_pixel: Font = load("res://assets/fonts/Pixeltype.ttf")
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ElevatorToastHUD"
	_hud_layer.layer = 20
	add_child(_hud_layer)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	grad.colors = PackedColorArray([
		Color(0.88, 0.08, 0.10, 0.10),
		Color(0.86, 0.06, 0.09, 0.24),
		Color(0.82, 0.04, 0.07, 0.56),
	])
	var vig_tex := GradientTexture2D.new()
	vig_tex.gradient = grad
	vig_tex.fill = GradientTexture2D.FILL_RADIAL
	vig_tex.fill_from = Vector2(0.5, 0.5)
	vig_tex.fill_to = Vector2(1.0, 0.5)
	vig_tex.width = 256
	vig_tex.height = 256

	_alert_ambience_rect = TextureRect.new()
	_alert_ambience_rect.name = "AlertRedAmbience"
	_alert_ambience_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alert_ambience_rect.texture = vig_tex
	_alert_ambience_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_alert_ambience_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_alert_ambience_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alert_ambience_rect.visible = false
	_alert_ambience_rect.modulate.a = 0.0
	_hud_layer.add_child(_alert_ambience_rect)

	var center_wrap := CenterContainer.new()
	center_wrap.name = "BannerCenterWrap"
	center_wrap.anchor_left = 0.0
	center_wrap.anchor_right = 1.0
	center_wrap.anchor_top = 0.26
	center_wrap.anchor_bottom = 0.62
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(center_wrap)

	_banner_selesai_holder = VBoxContainer.new()
	_banner_selesai_holder.name = "BannerSelesaiHolder"
	_banner_selesai_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_selesai_holder.add_theme_constant_override("separation", 2)
	_banner_selesai_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_selesai_holder.visible = false
	_banner_selesai_holder.modulate.a = 0.0
	center_wrap.add_child(_banner_selesai_holder)

	_label_selesai_judul = Label.new()
	_label_selesai_judul.name = "LabelJudul"
	if font_pixel:
		_label_selesai_judul.add_theme_font_override("font", font_pixel)
	_label_selesai_judul.add_theme_font_size_override("font_size", 62)
	_label_selesai_judul.add_theme_color_override("font_color", Color.WHITE)
	_label_selesai_judul.add_theme_constant_override("outline_size", 8)
	_label_selesai_judul.add_theme_color_override("font_outline_color", COLOR_OUTLINE_NORMAL)
	_label_selesai_judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_selesai_judul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_selesai_judul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_selesai_holder.add_child(_label_selesai_judul)

	_label_selesai_status = Label.new()
	_label_selesai_status.name = "LabelStatus"
	if font_pixel:
		_label_selesai_status.add_theme_font_override("font", font_pixel)
	_label_selesai_status.add_theme_font_size_override("font_size", 82)
	_label_selesai_status.add_theme_color_override("font_color", COLOR_BANNER_SUCCESS)
	_label_selesai_status.add_theme_constant_override("outline_size", 10)
	_label_selesai_status.add_theme_color_override("font_outline_color", COLOR_OUTLINE_NORMAL)
	_label_selesai_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_selesai_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_selesai_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_selesai_holder.add_child(_label_selesai_status)

	_label_selesai_subteks = Label.new()
	_label_selesai_subteks.name = "LabelSubteks"
	if font_pixel:
		_label_selesai_subteks.add_theme_font_override("font", font_pixel)
	_label_selesai_subteks.add_theme_font_size_override("font_size", 30)
	_label_selesai_subteks.add_theme_color_override("font_color", Color(1.0, 0.88, 0.88, 1.0))
	_label_selesai_subteks.add_theme_constant_override("outline_size", 7)
	_label_selesai_subteks.add_theme_color_override("font_outline_color", COLOR_OUTLINE_NORMAL)
	_label_selesai_subteks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_selesai_subteks.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_selesai_subteks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_selesai_subteks.visible = false
	_banner_selesai_holder.add_child(_label_selesai_subteks)
