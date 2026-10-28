class_name ElevatorManager
extends Node2D
## Mengelola status Dekomposisi Lantai 1 (Easy, Medium, Hard), sistem poin, dan kondisi menang.
##
## Memantau tiga status utama:
## - power_fixed  (Cabang 1: Panel Pusat Listrik di Room 1)
## - gear_fixed   (Cabang 2: Mesin Roda Gigi / Katrol di Room 2)
## - card_scanned (Cabang 3: Keycard dari Room 3 dipindai pada Scanner Lift)
## Ketika ketiganya bernilai true, indikator lampu di atas lift berubah menjadi
## hijau dan animasi pintu lift terbuka dijalankan.

signal status_changed(power: bool, gear: bool, card: bool)
signal keycard_changed(owned: bool)
signal elevator_unlocked()
signal notification_requested(message: String, is_alert: bool)

@export_group("Status Dekomposisi Lift")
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
@export_enum("easy", "medium", "hard") var tingkat_kesulitan: String = "easy"
@export_file("*.tscn") var scene_berikutnya: String = "res://scenes/levels/lantai_1_dekomposisi/main_room_medium.tscn"
@export var target_door_berikutnya: String = "Spawn_Masuk"
@export var node_lift_path: NodePath = NodePath("Lift")

var lift_terbuka: bool = false
var _sedang_memuat_state: bool = false

var _hud_layer: CanvasLayer = null
var _label_toast: Label = null
var _panel_toast: PanelContainer = null
var _tween_toast: Tween = null

func _enter_tree() -> void:
	add_to_group("elevator_manager")

func _ready() -> void:
	# Jika berpindah ke tingkat kesulitan baru (misal Easy -> Medium -> Hard), reset progres Lantai 1
	if Global.lantai1_kesulitan_aktif != tingkat_kesulitan:
		Global.reset_lantai_1(tingkat_kesulitan)
	
	_atur_posisi_spawn_player()
	ScoreManager.mulai_stage("dekomposisi", tingkat_kesulitan)
	_buat_toast_overlay()
	
	_sedang_memuat_state = true
	power_fixed = Global.lantai1_power_fixed
	gear_fixed = Global.lantai1_gear_fixed
	has_keycard = Global.lantai1_has_keycard
	card_scanned = Global.lantai1_card_scanned
	lift_terbuka = Global.lantai1_lift_opened
	_sedang_memuat_state = false
	
	status_changed.emit(power_fixed, gear_fixed, card_scanned)
	keycard_changed.emit(has_keycard)
	
	if is_all_fixed():
		_aktifkan_lift(not lift_terbuka)

static func get_manager(context: Node) -> ElevatorManager:
	if context == null or not context.is_inside_tree():
		return null
	var mgr := context.get_tree().get_first_node_in_group("elevator_manager") as ElevatorManager
	return mgr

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
			if is_corridor and door_name.begins_with("Spawn_Pintu_"):
				# Keluar dari pintu ruangan atas menuju koridor -> jalan turun
				var pos_akhir: Vector2 = target_marker.global_position
				var pos_awal: Vector2 = pos_akhir + Vector2(0.0, -30.0)
				Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "down", 0.45)
				return
			else:
				# Masuk dari lorong bawah (Spawn_Masuk di koridor atau Spawn_Pintu_1 di dalam Room 1/2/3)
				var pos_akhir: Vector2 = target_marker.global_position
				var pos_awal: Vector2 = pos_akhir + Vector2(0.0, 58.0)
				Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.58)
				return
	
	# Default saat baru masuk level dari awal (di lorong masuk bawah tengah)
	var spawn_masuk := root_scene.find_child("Spawn_Masuk", true, false) as Marker2D
	if spawn_masuk == null:
		spawn_masuk = root_scene.find_child("Spawn_Pintu_1", true, false) as Marker2D
	var dest_pos: Vector2 = spawn_masuk.global_position if spawn_masuk else player.global_position
	var start_pos: Vector2 = dest_pos + Vector2(0.0, 58.0)
	Global.mainkan_animasi_masuk_player(player, start_pos, dest_pos, "up", 0.58)

func set_power_fixed(value: bool = true) -> void:
	if power_fixed == value:
		return
	power_fixed = value
	if value:
		print("[DEKOMPOSISI %s - CABANG 1] Pusat Listrik berhasil diperbaiki!" % tingkat_kesulitan.to_upper())
		tampilkan_notifikasi("[✓] Cabang 1 Selesai: Pusat Listrik Aktif!", false)

func set_gear_fixed(value: bool = true) -> void:
	if gear_fixed == value:
		return
	gear_fixed = value
	if value:
		print("[DEKOMPOSISI %s - CABANG 2] Mesin Roda Gigi / Katrol berhasil diperbaiki!" % tingkat_kesulitan.to_upper())
		tampilkan_notifikasi("[✓] Cabang 2 Selesai: Roda Gigi Katrol Berputar!", false)

func collect_keycard() -> void:
	if has_keycard:
		return
	has_keycard = true
	print("[DEKOMPOSISI %s - CABANG 3] Kartu Akses (Keycard) diambil!" % tingkat_kesulitan.to_upper())
	tampilkan_notifikasi("[+] Kartu Akses Diambil! Gunakan pada Scanner di samping Lift.", false)

func try_scan_card() -> bool:
	if card_scanned:
		tampilkan_notifikasi("Otorisasi Kartu Akses sudah terverifikasi.", false)
		return true
	if not has_keycard:
		ScoreManager.catat_salah()
		print("[SCANNER LIFT] Akses ditolak: Pemain belum memiliki Keycard.")
		tampilkan_notifikasi("[!] Akses Terkunci: Ambil Kartu Akses di Ruang Otorisasi (Pintu 3) terlebih dahulu!", true)
		return false
	card_scanned = true
	print("[DEKOMPOSISI %s - CABANG 3] Kartu Akses berhasil dipindai pada Scanner Lift!" % tingkat_kesulitan.to_upper())
	tampilkan_notifikasi("[✓] Cabang 3 Selesai: Otorisasi Kartu Akses Terbuka!", false)
	return true

## Fungsi siap pakai untuk sistem Clue/Hint Lantai 1 (memotong poin sesuai kesulitan: Easy -15, Medium -40, Hard -80)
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
	print("==========================================================")
	print("[ELEVATOR MANAGER - %s] SEMUA CABANG DEKOMPOSISI SELESAI (3/3)!" % tingkat_kesulitan.to_upper())
	print("  - Cabang 1 (Pusat Listrik) : AKTIF")
	print("  - Cabang 2 (Roda Gigi)     : AKTIF")
	print("  - Cabang 3 (Kartu Akses)   : TERVERIFIKASI")
	print("  -> Indikator lampu Lift menjadi HIJAU & Pintu Lift Terbuka!")
	print("==========================================================")
	
	var lift_node := _temukan_node_lift()
	if lift_node and lift_node.has_method("set_unlocked"):
		lift_node.call("set_unlocked", true, mainkan_animasi)
	
	elevator_unlocked.emit()
	if mainkan_animasi:
		tampilkan_notifikasi("[★] DEKOMPOSISI BERHASIL! Semua masalah teratasi — Pintu Lift Terbuka!", false)

func _temukan_node_lift() -> Node:
	if node_lift_path != NodePath("") and has_node(node_lift_path):
		return get_node(node_lift_path)
	if get_parent() and get_parent().has_node("Lift"):
		return get_parent().get_node("Lift")
	return get_tree().get_first_node_in_group("elevator_door")

func masuk_ke_lift() -> void:
	if not is_all_fixed():
		tampilkan_notifikasi("[!] Lift masih mati! Periksa Monitor Diagnosis di samping Lift.", true)
		return
	ScoreManager.selesaikan_stage()
	Global.target_door_name = target_door_berikutnya
	if scene_berikutnya != "":
		Global.transisi_ke_scene(scene_berikutnya, target_door_berikutnya, 0.45)

func tampilkan_notifikasi(pesan: String, is_alert: bool = false) -> void:
	notification_requested.emit(pesan, is_alert)
	if _label_toast == null or _panel_toast == null:
		return
	_label_toast.text = pesan
	var style := _panel_toast.get_theme_stylebox("panel") as StyleBoxFlat
	if style:
		if is_alert:
			style.border_color = Color(0.95, 0.28, 0.25, 1.0)
			_label_toast.modulate = Color(1.0, 0.82, 0.82, 1.0)
		else:
			style.border_color = Color(0.23, 0.82, 0.94, 1.0)
			_label_toast.modulate = Color(0.88, 0.98, 1.0, 1.0)
	_panel_toast.visible = true
	_panel_toast.modulate.a = 1.0
	if _tween_toast and _tween_toast.is_running():
		_tween_toast.kill()
	_tween_toast = create_tween()
	_tween_toast.tween_interval(3.0)
	_tween_toast.tween_property(_panel_toast, "modulate:a", 0.0, 0.45)
	_tween_toast.tween_callback(func(): _panel_toast.visible = false)

func _buat_toast_overlay() -> void:
	if _hud_layer != null:
		return
	var font_pixel: Font = load("res://assets/fonts/Pixeltype.ttf")
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ElevatorToastHUD"
	_hud_layer.layer = 5
	add_child(_hud_layer)
	
	_panel_toast = PanelContainer.new()
	_panel_toast.name = "ToastPanel"
	_panel_toast.anchors_preset = Control.PRESET_CENTER_BOTTOM
	_panel_toast.anchor_left = 0.5
	_panel_toast.anchor_right = 0.5
	_panel_toast.anchor_top = 1.0
	_panel_toast.anchor_bottom = 1.0
	_panel_toast.offset_left = -380
	_panel_toast.offset_right = 380
	_panel_toast.offset_top = -76
	_panel_toast.offset_bottom = -24
	_panel_toast.visible = false
	
	var sb_toast := StyleBoxFlat.new()
	sb_toast.bg_color = Color(0.05, 0.1, 0.18, 0.94)
	sb_toast.border_width_left = 2
	sb_toast.border_width_top = 2
	sb_toast.border_width_right = 2
	sb_toast.border_width_bottom = 2
	sb_toast.border_color = Color(0.23, 0.82, 0.94, 1.0)
	sb_toast.corner_radius_top_left = 4
	sb_toast.corner_radius_top_right = 4
	sb_toast.corner_radius_bottom_left = 4
	sb_toast.corner_radius_bottom_right = 4
	sb_toast.content_margin_left = 16
	sb_toast.content_margin_right = 16
	sb_toast.content_margin_top = 10
	sb_toast.content_margin_bottom = 8
	_panel_toast.add_theme_stylebox_override("panel", sb_toast)
	_hud_layer.add_child(_panel_toast)
	
	_label_toast = Label.new()
	if font_pixel:
		_label_toast.add_theme_font_override("font", font_pixel)
	_label_toast.add_theme_font_size_override("font_size", 28)
	_label_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_panel_toast.add_child(_label_toast)
