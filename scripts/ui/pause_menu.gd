extends CanvasLayer

@onready var hud_root: Control = $HUD
@onready var container_pause: MarginContainer = $HUD/TombolPauseContainer
@onready var btn_pause: Button = $HUD/TombolPauseContainer/BtnPause
@onready var container_hint: MarginContainer = $HUD/TombolHintContainer
@onready var btn_hint: Button = $HUD/TombolHintContainer/BtnHint
@onready var dialogue_box: CanvasLayer = $DialogueBox

@onready var dialog_pause: Control = $DialogPause
@onready var label_judul_lantai: Label = $DialogPause/Center/Panel/VBox/JudulLantai
@onready var btn_lanjut: Button = $DialogPause/Center/Panel/VBox/BarisTombol/BtnLanjut
@onready var btn_setting: Button = $DialogPause/Center/Panel/VBox/BarisTombol/BtnSetting
@onready var btn_keluar: Button = $DialogPause/Center/Panel/VBox/BarisTombol/BtnKeluar

@onready var popup_pengaturan: Control = $PopupPengaturan
@onready var popup_keluar: Control = $PopupKeluar
@onready var btn_tidak: Button = $PopupKeluar/Center/Susun/Tombol/BtnTidak
@onready var btn_ya: Button = $PopupKeluar/Center/Susun/Tombol/BtnYa

const LAYER_HUD_BELAKANG: int = 50
const LAYER_SAAT_PAUSE: int = 95

const WAKTU_TUNGGU_HINT: float = 12.0

var _sedang_pause: bool = false
var _sedang_dialog_hint: bool = false
var _sub_popup_aktif: Control = null
var _tween_popup: Tween = null
var _hud_aktif: bool = true

var _timer_hint: float = 0.0
var _hint_tersedia: bool = false
var _hint_sudah_kelap_kelip: bool = false
var _tween_kelap_kelip: Tween = null
var _scene_terakhir_hint: String = ""
var _kunci_hint_terakhir: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER_HUD_BELAKANG
	dialog_pause.visible = false
	popup_pengaturan.visible = false
	popup_keluar.visible = false

	if container_pause:
		container_pause.scale = Vector2(0.22, 0.22)
	if container_hint:
		container_hint.scale = Vector2(0.22, 0.22)
		container_hint.visible = false

	btn_pause.pressed.connect(_on_btn_pause_pressed)
	btn_lanjut.pressed.connect(_on_btn_lanjut_pressed)
	btn_setting.pressed.connect(_on_btn_setting_pressed)
	btn_keluar.pressed.connect(_on_btn_keluar_pressed)

	if btn_hint:
		btn_hint.pressed.connect(_on_btn_hint_pressed)

	if dialogue_box and dialogue_box.has_signal("dialog_ditutup"):
		dialogue_box.dialog_ditutup.connect(_on_dialog_hint_ditutup)

	var btn_tutup_setting := popup_pengaturan.get_node_or_null("Center/Susun/BtnTutup") as Button
	if btn_tutup_setting:
		btn_tutup_setting.pressed.connect(_on_tutup_sub_popup)

	btn_tidak.pressed.connect(_on_tutup_sub_popup)
	btn_ya.pressed.connect(_on_konfirmasi_keluar_ya)

	perbarui_visibilitas_scene()

func _apakah_ada_ui_interaksi_terbuka() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for node in tree.get_nodes_in_group("ui_popup_interaksi"):
		if is_instance_valid(node) and "visible" in node and node.visible:
			return true
	var cs := tree.current_scene
	if cs:
		for nama_ui in [
			"FuseboxUI", "KatrolUI", "DecompositionTreeUI",
			"hologram_detail", "BukuUI", "KomputerUI", "KeypadUI", "WhiteboardUI", "ArcadeUI", "CertificateUI"
		]:
			var found := cs.find_child(nama_ui, true, false)
			if found and "visible" in found and found.visible:
				return true
	return false

func _cari_node_ui(nama_ui: String) -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var cs := tree.current_scene
	if cs:
		var node := cs.find_child(nama_ui, true, false)
		if node:
			return node
	var root := tree.root
	if root:
		return root.find_child(nama_ui, true, false)
	return null

func _apakah_ui_terbuka(nama_ui: String) -> bool:
	var node := _cari_node_ui(nama_ui)
	return node != null and "visible" in node and bool(node.get("visible"))

func _dapatkan_tipe_lantai() -> String:
	var cs := get_tree().current_scene
	if cs == null:
		return ""
	var sp := cs.scene_file_path.to_lower()
	if "pola" in sp:
		return "lantai_2"
	elif "abstraksi" in sp:
		return "lantai_3"
	elif "algoritma" in sp:
		return "lantai_4"
	elif "dekomposisi" in sp or "room_1" in sp or "room_2" in sp or "room_3" in sp or "main_room" in sp:
		return "lantai_1"
	return ""

func _apakah_tampilan_puzzle_khusus_terbuka() -> bool:
	var tipe := _dapatkan_tipe_lantai()
	match tipe:
		"lantai_1":
			var cs := get_tree().current_scene
			var sp := cs.scene_file_path.to_lower() if cs else ""
			if "room_1" in sp or "room_2" in sp or "room_3" in sp or "main_room" in sp:
				return true
			return _apakah_ui_terbuka("DecompositionTreeUI") or _apakah_ui_terbuka("FuseboxUI") or _apakah_ui_terbuka("KatrolUI")
		"lantai_2":
			return true
		"lantai_3":
			return true
		"lantai_4":
			return true
		_:
			return false

func _apakah_puzzle_selesai() -> bool:
	var cs := get_tree().current_scene
	if cs == null:
		return false

	var tipe := _dapatkan_tipe_lantai()
	match tipe:
		"lantai_1":
			if _apakah_ui_terbuka("DecompositionTreeUI"):
				return Global.lantai1_lift_opened
			if _apakah_ui_terbuka("FuseboxUI"):
				return Global.lantai1_power_fixed
			if _apakah_ui_terbuka("KatrolUI"):
				return Global.lantai1_gear_fixed
			return Global.lantai1_lift_opened
		"lantai_2":
			return Global.soal_aktif_lantai_2.is_empty() and Global.kesulitan_aktif_lantai_2 == ""
		"lantai_3":
			var sec_door := cs.find_child("SecurityDoor", true, false)
			if sec_door:
				if "is_open" in sec_door and sec_door.is_open:
					return true
				if "is_unlocked" in sec_door and sec_door.is_unlocked:
					return true
			return false
		"lantai_4":
			var pk := cs.find_child("PintuKayu", true, false)
			if pk:
				if "is_open" in pk and pk.is_open:
					return true
				if "is_unlocked" in pk and pk.is_unlocked:
					return true
			return false

	return false

func _process(delta: float) -> void:
	if _sedang_pause:
		if layer != LAYER_SAAT_PAUSE:
			layer = LAYER_SAAT_PAUSE
		return
	if layer != LAYER_HUD_BELAKANG:
		layer = LAYER_HUD_BELAKANG

	var cs := get_tree().current_scene
	var sp := cs.scene_file_path if cs else ""
	var sp_lower := sp.to_lower()
	var di_main_menu := sp == "" or sp_lower.ends_with("main_menu.tscn") or sp_lower.ends_with("prolog_scene.tscn") or sp_lower.ends_with("credit_scene.tscn")

	if di_main_menu or _sedang_pause:
		if container_hint:
			container_hint.visible = false
		_hentikan_kelap_kelip()
		return

	var tampilan_khusus_terbuka := _apakah_tampilan_puzzle_khusus_terbuka()
	var puzzle_selesai := _apakah_puzzle_selesai()

	if not tampilan_khusus_terbuka or puzzle_selesai:
		_hint_tersedia = false
		_timer_hint = 0.0
		_hint_sudah_kelap_kelip = false
		_hentikan_kelap_kelip()
		_perbarui_tombol_hud()
		return

	var info_cur := _dapatkan_info_hint()
	var kunci_cur := str(info_cur.get("kunci", ""))

	if sp != _scene_terakhir_hint or kunci_cur != _kunci_hint_terakhir:
		_scene_terakhir_hint = sp
		_kunci_hint_terakhir = kunci_cur
		_timer_hint = 0.0
		_hint_sudah_kelap_kelip = false
		_hentikan_kelap_kelip()
		if ScoreManager.has_method("apakah_hint_sudah_dibuka") and ScoreManager.apakah_hint_sudah_dibuka(kunci_cur):
			_hint_tersedia = true
		else:
			_hint_tersedia = false

	var sudah_beli: bool = ScoreManager.has_method("apakah_hint_sudah_dibuka") and ScoreManager.apakah_hint_sudah_dibuka(kunci_cur)
	if sudah_beli:
		_hint_tersedia = true
	else:
		if not _hint_tersedia:
			_timer_hint += delta
			if _timer_hint >= WAKTU_TUNGGU_HINT:
				_hint_tersedia = true
				if not _hint_sudah_kelap_kelip:
					_hint_sudah_kelap_kelip = true
					_mainkan_animasi_kelap_kelip()

	_perbarui_tombol_hud()

func _perbarui_tombol_hud() -> void:
	if btn_pause:
		var blokir_hud := _sedang_dialog_hint or Global.sedang_cutscene or Global.apakah_dialog_aktif()
		btn_pause.disabled = blokir_hud
		btn_pause.mouse_filter = Control.MOUSE_FILTER_IGNORE if blokir_hud else Control.MOUSE_FILTER_STOP

	if container_hint:
		var tampilan_khusus_terbuka := _apakah_tampilan_puzzle_khusus_terbuka()
		var puzzle_selesai := _apakah_puzzle_selesai()
		container_hint.visible = _hud_aktif and not _sedang_pause and _hint_tersedia and tampilan_khusus_terbuka and not puzzle_selesai and not Global.sedang_cutscene

	if btn_hint:
		var blokir_hint := _sedang_dialog_hint or Global.sedang_cutscene or Global.apakah_dialog_aktif()
		btn_hint.disabled = blokir_hint
		btn_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE if blokir_hint else Control.MOUSE_FILTER_STOP

func _mainkan_animasi_kelap_kelip() -> void:
	if container_hint == null or btn_hint == null:
		return
	Global.mainkan_ui_sfx("ui_hint", -2.0)
	if _tween_kelap_kelip and _tween_kelap_kelip.is_running():
		_tween_kelap_kelip.kill()

	container_hint.visible = true
	btn_hint.modulate = Color(2.5, 2.5, 1.8, 1.0)
	container_hint.scale = Vector2(0.24, 0.24)

	_tween_kelap_kelip = create_tween()
	for i in range(4):
		_tween_kelap_kelip.tween_property(btn_hint, "modulate", Color(1.0, 1.0, 1.0, 0.4), 0.14)
		_tween_kelap_kelip.tween_property(btn_hint, "modulate", Color(2.2, 2.2, 1.6, 1.0), 0.14)

	_tween_kelap_kelip.tween_property(container_hint, "scale", Vector2(0.22, 0.22), 0.16)
	_tween_kelap_kelip.chain().tween_callback(func():
		_mulai_denyut_berkelanjutan()
	)

func _mulai_denyut_berkelanjutan() -> void:
	if not _hint_tersedia or _sedang_dialog_hint or container_hint == null or btn_hint == null:
		return
	if _tween_kelap_kelip and _tween_kelap_kelip.is_running():
		_tween_kelap_kelip.kill()
	_tween_kelap_kelip = create_tween().set_loops()
	_tween_kelap_kelip.tween_property(btn_hint, "modulate", Color(1.4, 1.4, 1.1, 1.0), 0.6).set_trans(Tween.TRANS_SINE)
	_tween_kelap_kelip.tween_property(btn_hint, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.6).set_trans(Tween.TRANS_SINE)

func _hentikan_kelap_kelip() -> void:
	if _tween_kelap_kelip and _tween_kelap_kelip.is_running():
		_tween_kelap_kelip.kill()
	if btn_hint:
		btn_hint.modulate = Color.WHITE
	if container_hint:
		container_hint.scale = Vector2(0.22, 0.22)

func _on_btn_hint_pressed() -> void:
	if _sedang_pause or _sedang_dialog_hint or not _hint_tersedia:
		return

	_hentikan_kelap_kelip()

	var info := _dapatkan_info_hint()
	var kunci := str(info.get("kunci", "umum"))
	var teks := str(info.get("teks", ""))

	# Hint navigasi gratis; hint spesifik puzzle hanya memotong skor sekali per stasiun.
	var gratis: bool = ScoreManager.has_method("apakah_hint_gratis") and ScoreManager.apakah_hint_gratis(kunci)
	if not gratis:
		if ScoreManager.has_method("gunakan_hint_berkunci"):
			ScoreManager.gunakan_hint_berkunci(kunci)
		elif ScoreManager.has_method("gunakan_clue"):
			ScoreManager.gunakan_clue()
	elif ScoreManager.has_method("gunakan_hint_berkunci"):
		ScoreManager.gunakan_hint_berkunci(kunci)

	_bekukan_player(true)
	_sedang_dialog_hint = true
	ScoreManager.set_jeda_cutscene(true)

	if dialogue_box and dialogue_box.has_method("tampilkan_dialog"):
		dialogue_box.tampilkan_dialog("Prof. Reza Auditzy", teks, _on_dialog_hint_ditutup)
	else:
		_sedang_dialog_hint = false
		if not Global.sedang_cutscene:
			ScoreManager.set_jeda_cutscene(false)
		_bekukan_player(false)

func _on_dialog_hint_ditutup() -> void:
	if not _sedang_dialog_hint:
		return
	_sedang_dialog_hint = false
	if not Global.sedang_cutscene:
		ScoreManager.set_jeda_cutscene(false)
	_bekukan_player(false)

func _bekukan_player(bekukan: bool) -> void:
	var cs := get_tree().current_scene
	if cs == null:
		return
	var player := cs.find_child("Player", true, false) as CharacterBody2D
	if player:
		if bekukan:
			player.velocity = Vector2.ZERO
			player.set_physics_process(false)
			if player.has_node("AnimatedSprite2D") and "arah_terakhir" in player:
				player.get_node("AnimatedSprite2D").play("idle_" + str(player.get("arah_terakhir")))
		else:
			# Biarkan player tetap beku jika popup UI puzzle masih terbuka.
			if _apakah_ada_ui_interaksi_terbuka():
				return
			player.set_physics_process(true)

func _dapatkan_info_hint() -> Dictionary:
	var cs := get_tree().current_scene
	if cs == null:
		return {"kunci": "umum", "teks": "Jelajahi ruangan dan selesaikan rintangan di lantai ini!"}

	var tipe := _dapatkan_tipe_lantai()

	if tipe == "lantai_1":
		if _apakah_ui_terbuka("DecompositionTreeUI"):
			var dt_ui := _cari_node_ui("DecompositionTreeUI")
			var teks_dt := "Periksa status 3 sistem pada Monitor Diagnosis untuk membuka pintu otomatis."
			if dt_ui and dt_ui.has_method("dapatkan_hint_spesifik"):
				teks_dt = str(dt_ui.dapatkan_hint_spesifik())
			return {
				"kunci": "lantai_1_umum",
				"teks": teks_dt
			}
		elif _apakah_ui_terbuka("FuseboxUI"):
			var fb_ui := _cari_node_ui("FuseboxUI")
			var teks_fb := "Hubungkan setiap kabel kiri ke terminal kanan yang warnanya sama, lalu tarik sakelar utama ke ON!"
			if fb_ui and fb_ui.has_method("dapatkan_hint_spesifik"):
				teks_fb = str(fb_ui.dapatkan_hint_spesifik())
			return {
				"kunci": "lantai_1_listrik",
				"teks": teks_fb
			}
		elif _apakah_ui_terbuka("KatrolUI"):
			var kt_ui := _cari_node_ui("KatrolUI")
			var teks_kt := "Klik roda gigi berkarat untuk melepasnya, lalu pasang roda gigi pengganti sesuai ukuran porosnya!"
			if kt_ui and kt_ui.has_method("dapatkan_hint_spesifik"):
				teks_kt = str(kt_ui.dapatkan_hint_spesifik())
			return {
				"kunci": "lantai_1_katrol",
				"teks": teks_kt
			}
		else:
			var sp_l1 := cs.scene_file_path.to_lower()
			var diff_l1 := Global.lantai1_kesulitan_aktif if Global.lantai1_kesulitan_aktif != "" else "easy"
			var key_aksi := Global.ambil_nama_tombol("action")
			var key_hint := Global.ambil_nama_tombol("hint")
			var teks_nav := ""
			if "room_1" in sp_l1:
				if not Global.lantai1_power_fixed:
					if Global.lantai1_power_error:
						teks_nav = "Indikator listrik masih merah! Dekati [color=#ffff77]Panel Listrik[/color] lalu gunakan [color=#ffff77]%s[/color], matikan atau lepas kabel yang keliru, samakan warna serta simbolnya, lalu nyalakan Sakelar Utama." % key_aksi
					else:
						teks_nav = "Dekati [color=#ffff77]Panel Listrik[/color] di dinding atas lalu gunakan [color=#ffff77]%s[/color]. Tekan [color=#ffff77]%s[/color] saat panel terbuka untuk melihat pasangan kabel yang perlu disambung!" % [key_aksi, key_hint]
				else:
					teks_nav = "Panel Listrik sudah aktif! Keluar lewat pintu bawah ke lorong utama untuk melanjutkan tugas lain."
			elif "room_2" in sp_l1:
				if not Global.lantai1_gear_fixed:
					if diff_l1 == "hard" and not Global.lantai1_power_fixed:
						teks_nav = "Pada level Hard, [color=#ffff77]Mesin Katrol membutuhkan suplai daya listrik[/color]. Kembali ke lorong dan selesaikan [color=#ffff77]Pintu 1 (Panel Listrik)[/color] terlebih dahulu!"
					else:
						teks_nav = "Dekati [color=#ffff77]Mesin Katrol[/color] di atas ruangan lalu gunakan [color=#ffff77]%s[/color]. Tekan [color=#ffff77]%s[/color] saat panel terbuka untuk melihat urutan roda gigi di baki kanan!" % [key_aksi, key_hint]
				else:
					teks_nav = "Mesin Katrol sudah berputar normal! Keluar lewat pintu bawah untuk kembali ke lorong utama."
			elif "room_3" in sp_l1:
				if not Global.lantai1_has_keycard and not Global.lantai1_card_scanned:
					teks_nav = "Ambil [color=#ffff77]Kartu Akses (Keycard)[/color] di ruangan ini dengan tombol [color=#ffff77]%s[/color], lalu pindai di Scanner sebelah kanan pintu utama lorong!" % key_aksi
				else:
					if (diff_l1 == "medium" or diff_l1 == "hard") and not Global.lantai1_power_fixed:
						teks_nav = "Kartu Akses sudah di tanganmu! Nyalakan terlebih dahulu [color=#ffff77]Pusat Listrik (Pintu 1)[/color] sebelum memindai kartu di Scanner."
					elif diff_l1 == "hard" and not Global.lantai1_gear_fixed:
						teks_nav = "Kartu Akses sudah di tanganmu! Selesaikan terlebih dahulu [color=#ffff77]Mesin Katrol (Pintu 2)[/color] sebelum otorisasi akhir di Scanner."
					else:
						teks_nav = "Kartu Akses sudah di tanganmu! Kembali ke lorong utama dan pindai di [color=#ffff77]Scanner sebelah kanan pintu utama[/color]."
			else:
				if not Global.lantai1_diagnosis_checked:
					teks_nav = "Periksa [color=#ffff77]Monitor Diagnosis[/color] di sebelah kiri pintu utama terlebih dahulu untuk mengecek kerusakan dan membuka akses ketiga ruangan!"
				else:
					var sisa_tugas: Array[String] = []
					if not Global.lantai1_power_fixed:
						sisa_tugas.append("Pintu 1 (Panel Listrik - Cek Kabel)" if Global.lantai1_power_error else "Pintu 1 (Panel Listrik)")
					if not Global.lantai1_gear_fixed:
						if diff_l1 == "hard" and not Global.lantai1_power_fixed:
							sisa_tugas.append("Pintu 2 (Mesin Katrol - butuh Listrik)")
						else:
							sisa_tugas.append("Pintu 2 (Mesin Katrol)")
					if not Global.lantai1_card_scanned:
						var butuh_prasyarat := ""
						if diff_l1 == "medium" and not Global.lantai1_power_fixed:
							butuh_prasyarat = " - butuh Listrik"
						elif diff_l1 == "hard" and (not Global.lantai1_power_fixed or not Global.lantai1_gear_fixed):
							butuh_prasyarat = " - butuh Listrik & Katrol"
						if Global.lantai1_has_keycard:
							sisa_tugas.append("Scanner kanan Pintu (pindai Keycard%s)" % butuh_prasyarat)
						else:
							sisa_tugas.append("Pintu 3 (ambil Keycard%s)" % butuh_prasyarat)
					if sisa_tugas.is_empty():
						teks_nav = "Semua 3 tugas sudah selesai dan pintu utama terbuka! Dekati pintu otomatis di tengah atas lalu gunakan [color=#ffff77]%s[/color]." % key_aksi
					else:
						var info_urutan := ""
						if diff_l1 == "hard":
							info_urutan = " Perhatikan urutan prasyarat: [color=#ffff77]Listrik -> Katrol -> Scan Akses[/color]."
						elif diff_l1 == "medium":
							info_urutan = " Ingat: [color=#ffff77]Scanner Akses membutuhkan Listrik menyala[/color]."
						teks_nav = "Tugas tersisa di lorong ini: [color=#ffff77]%s[/color].%s" % [", ".join(sisa_tugas), info_urutan]
			return {
				"kunci": "lantai_1_umum",
				"teks": teks_nav
			}

	elif tipe == "lantai_2":
		var deret: String = str(Global.soal_aktif_lantai_2.get("deret", ""))
		var hint_pola: String = str(Global.soal_aktif_lantai_2.get("hint", ""))
		var kunci_pola: String = "lantai_2_pola_" + deret
		var teks_pola := ""
		if hint_pola != "":
			teks_pola = "Perhatikan keteraturan deret bilangannya: [color=#ffff77]" + hint_pola + "[/color] Pilih pintu dengan angka yang benar!"
		else:
			teks_pola = "Perhatikan keteraturan selisih angka di hologram, lalu pilih pintu dengan angka berikutnya!"
		return {
			"kunci": kunci_pola,
			"teks": teks_pola
		}

	elif tipe == "lantai_3":
		var soal_l3: Dictionary = {}
		if "soal_aktif" in cs and cs.get("soal_aktif") is Dictionary:
			soal_l3 = cs.get("soal_aktif") as Dictionary
		var hints_l3: Dictionary = soal_l3.get("hints", {}) as Dictionary
		var hint_ringkas_l3: String = str(soal_l3.get("hint", ""))

		if _apakah_ui_terbuka("WhiteboardUI"):
			var teks_wb: String = str(hints_l3.get("papan_tulis", ""))
			if teks_wb == "":
				teks_wb = hint_ringkas_l3 if hint_ringkas_l3 != "" else "Fokus pada syarat Digit Pertama di Papan Tulis dan abaikan angka teknis pengalih!"
			return {
				"kunci": "lantai_3_papan_tulis",
				"teks": teks_wb
			}
		elif _apakah_ui_terbuka("BukuUI"):
			var teks_bk: String = str(hints_l3.get("buku", ""))
			if teks_bk == "":
				teks_bk = hint_ringkas_l3 if hint_ringkas_l3 != "" else "Cek halaman kiri untuk Digit Kedua dan halaman kanan untuk Digit Ketiga!"
			return {
				"kunci": "lantai_3_buku",
				"teks": teks_bk
			}
		elif _apakah_ui_terbuka("KomputerUI"):
			var teks_pc: String = str(hints_l3.get("komputer", ""))
			if teks_pc == "":
				teks_pc = hint_ringkas_l3 if hint_ringkas_l3 != "" else "Catat status aktif di bagian atas komputer dan ambil syarat Digit Keempat di bagian bawah!"
			return {
				"kunci": "lantai_3_pc",
				"teks": teks_pc
			}
		elif _apakah_ui_terbuka("KeypadUI"):
			var teks_kp: String = str(hints_l3.get("keypad", ""))
			if teks_kp == "":
				teks_kp = hint_ringkas_l3 if hint_ringkas_l3 != "" else "Gabungkan Digit 1 (Papan Tulis), Digit 2 & 3 (Buku), serta Digit 4 (Komputer) secara berurutan!"
			return {
				"kunci": "lantai_3_keypad",
				"teks": teks_kp
			}
		else:
			return {
				"kunci": "lantai_3_umum",
				"teks": "Periksa 3 sumber kode: [color=#ffff77]Papan Tulis (Digit 1), Buku di rak (Digit 2 & 3), dan Komputer di kiri (Digit 4 + status aktif)[/color]. Buka salah satunya lalu tekan [color=#ffff77]%s[/color] untuk petunjuk khusus soal ini!" % Global.ambil_nama_tombol("hint")
			}

	elif tipe == "lantai_4":
		if _apakah_ui_terbuka("ArcadeUI"):
			var arc_ui := _cari_node_ui("ArcadeUI")
			var teks_arc := "Susun perintah langkah demi langkah agar karakter mini mengambil Kunci Emas tanpa menabrak rintangan!"
			if arc_ui and arc_ui.has_method("dapatkan_hint_spesifik"):
				teks_arc = str(arc_ui.dapatkan_hint_spesifik())
			return {
				"kunci": "lantai_4_algo",
				"teks": teks_arc
			}
		var bg := cs.find_child("BodyguardNPC", true, false)
		if bg and "_task_selesai" in bg and bool(bg.get("_task_selesai")):
			return {
				"kunci": "lantai_4_bodyguard",
				"teks": "Simulasi Arcade sudah selesai! Temui petugas keamanan di depan pintu sebelah kanan."
			}
		return {
			"kunci": "lantai_4_umum",
			"teks": "Dekati [color=#ffff77]Mesin Arcade[/color] di tengah ruangan lalu gunakan [color=#ffff77]%s[/color]. Jika bingung menyusun arah, tekan [color=#ffff77]%s[/color] saat layar Arcade terbuka untuk petunjuk langkah rute terpendek!" % [Global.ambil_nama_tombol("action"), Global.ambil_nama_tombol("hint")]
		}

	return {
		"kunci": "umum",
		"teks": "Jelajahi ruangan dan perhatikan petunjuk visual di sekitarmu untuk memecahkan puzzle!"
	}

func atur_hud_aktif(aktif: bool) -> void:
	_hud_aktif = aktif
	if not aktif and _sedang_pause:
		_tutup_pause_segera()
	if hud_root:
		hud_root.visible = aktif and not _sedang_pause

func perbarui_visibilitas_scene(scene_path: String = "") -> void:
	var sp := scene_path
	if sp == "" and get_tree().current_scene:
		sp = get_tree().current_scene.scene_file_path
	var sp_lower := sp.to_lower()
	var non_gameplay := sp == "" or sp_lower.ends_with("main_menu.tscn") or sp_lower.ends_with("prolog_scene.tscn") or sp_lower.ends_with("credit_scene.tscn")
	atur_hud_aktif(not non_gameplay)

func _apakah_tombol_pause_ditekan(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		return true
	if InputMap.has_action("pause") and event.is_action_pressed("pause"):
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not _hud_aktif or _sedang_pause or _sedang_dialog_hint or Global.sedang_cutscene or Global.apakah_dialog_aktif():
		return
	if _apakah_tombol_pause_ditekan(event):
		get_viewport().set_input_as_handled()
		buka_pause()

func _input(event: InputEvent) -> void:
	if _sedang_pause:
		if _sub_popup_aktif == popup_pengaturan and popup_pengaturan and popup_pengaturan.has_method("sedang_menunggu_tombol") and popup_pengaturan.sedang_menunggu_tombol():
			return
		if _apakah_tombol_pause_ditekan(event):
			get_viewport().set_input_as_handled()
			if _sub_popup_aktif != null:
				_on_tutup_sub_popup()
			else:
				lanjutkan_permainan()
		return

	if not _hud_aktif or _sedang_dialog_hint or Global.sedang_cutscene or Global.apakah_dialog_aktif():
		return
	if InputMap.has_action("hint") and event.is_action_pressed("hint", false):
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if _apakah_ada_ui_interaksi_terbuka() or Global.apakah_klik_ui_hud_atau_tombol():
				return
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		if _apakah_tampilan_puzzle_khusus_terbuka() and not _apakah_puzzle_selesai():
			get_viewport().set_input_as_handled()
			_hint_tersedia = true
			_on_btn_hint_pressed()

func _on_btn_pause_pressed() -> void:
	if not _sedang_pause and not _sedang_dialog_hint:
		buka_pause()

func buka_pause() -> void:
	if not _hud_aktif or _sedang_pause or _sedang_dialog_hint or Global.sedang_cutscene or Global.apakah_dialog_aktif():
		return
	_sedang_pause = true
	_sub_popup_aktif = null
	layer = LAYER_SAAT_PAUSE
	if Global.has_method("atur_banner_tersembunyi_saat_pause"):
		Global.atur_banner_tersembunyi_saat_pause(true)
	Global.atur_duck_pause(true)
	get_tree().paused = true

	_perbarui_teks_info_lantai()

	if hud_root:
		hud_root.visible = false
	popup_pengaturan.visible = false
	popup_keluar.visible = false

	_animasi_buka(dialog_pause)

func lanjutkan_permainan() -> void:
	if not _sedang_pause:
		return
	Global.mainkan_ui_sfx("ui_close", -2.0)
	Global.atur_duck_pause(false)
	_sedang_pause = false
	_sub_popup_aktif = null

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()

	var isi: Control = dialog_pause.get_node("Center")
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(dialog_pause, "modulate:a", 0.0, 0.12)
	_tween_popup.tween_property(isi, "scale", Vector2(0.9, 0.9), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_popup.chain().tween_callback(func():
		dialog_pause.visible = false
		popup_pengaturan.visible = false
		popup_keluar.visible = false
		layer = LAYER_HUD_BELAKANG
		if Global.has_method("atur_banner_tersembunyi_saat_pause"):
			Global.atur_banner_tersembunyi_saat_pause(false)
		if hud_root:
			hud_root.visible = _hud_aktif
		get_tree().paused = false
	)

func _tutup_pause_segera() -> void:
	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_sedang_pause = false
	_sub_popup_aktif = null
	Global.atur_duck_pause(false, 0.0)
	layer = LAYER_HUD_BELAKANG
	if Global.has_method("atur_banner_tersembunyi_saat_pause"):
		Global.atur_banner_tersembunyi_saat_pause(false)
	dialog_pause.visible = false
	popup_pengaturan.visible = false
	popup_keluar.visible = false
	get_tree().paused = false

func _on_btn_lanjut_pressed() -> void:
	lanjutkan_permainan()

func _on_btn_setting_pressed() -> void:
	if _sub_popup_aktif != null:
		return
	_sub_popup_aktif = popup_pengaturan
	dialog_pause.visible = false
	_animasi_buka(popup_pengaturan)

func _on_btn_keluar_pressed() -> void:
	if _sub_popup_aktif != null:
		return
	_sub_popup_aktif = popup_keluar
	dialog_pause.visible = false
	_animasi_buka(popup_keluar)

func _on_tutup_sub_popup() -> void:
	if _sub_popup_aktif == null:
		return
	Global.mainkan_ui_sfx("ui_close", -2.0)
	var popup_lama := _sub_popup_aktif
	_sub_popup_aktif = null
	if popup_lama == popup_pengaturan and Global.has_method("simpan_pengaturan"):
		Global.simpan_pengaturan()

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	var isi_lama: Control = popup_lama.get_node("Center")
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(popup_lama, "modulate:a", 0.0, 0.10)
	_tween_popup.tween_property(isi_lama, "scale", Vector2(0.9, 0.9), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_popup.chain().tween_callback(func():
		popup_lama.visible = false
		if _sedang_pause:
			_animasi_buka(dialog_pause)
	)

func _on_konfirmasi_keluar_ya() -> void:
	_tutup_pause_segera()
	if ScoreManager.has_method("batalkan_stage"):
		ScoreManager.batalkan_stage()
	else:
		ScoreManager.timer_aktif = false
	if Global.has_method("reset_lantai_1"):
		Global.reset_lantai_1()
	Global.soal_aktif_lantai_2 = {}
	Global.kesulitan_aktif_lantai_2 = ""
	if Global.has_method("transisi_ke_scene"):
		Global.transisi_ke_scene("res://scenes/ui/main_menu.tscn", "", 0.38)
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _animasi_buka(target_popup: Control) -> void:
	Global.mainkan_ui_sfx("ui_open", -2.0)
	var isi: Control = target_popup.get_node("Center")
	isi.pivot_offset = get_viewport().get_visible_rect().size / 2.0
	target_popup.visible = true
	target_popup.modulate.a = 0.0
	isi.scale = Vector2(0.85, 0.85)

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(target_popup, "modulate:a", 1.0, 0.15)
	_tween_popup.tween_property(isi, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _perbarui_teks_info_lantai() -> void:
	var sp := ""
	if get_tree().current_scene:
		sp = get_tree().current_scene.scene_file_path
	var judul := "LANTAI PERMAINAN"
	if Global.has_method("_dapatkan_info_judul_scene"):
		var info: Dictionary = Global._dapatkan_info_judul_scene(sp)
		var t: String = info.get("title", "")
		if t != "":
			judul = t.to_upper()
	if label_judul_lantai:
		label_judul_lantai.text = judul
