extends Control

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")
const ANIM_BTN_SCRIPT: Script = preload("res://scripts/ui/AnimatedButton.gd")
const TEX_HIJAU_NORMAL: Texture2D = preload("res://assets/ui_ux/tombol/Btn_Hijau_Normal.png")
const TEX_HIJAU_HOVER: Texture2D = preload("res://assets/ui_ux/tombol/Btn_Hijau_Hover.png")
const TEX_HIJAU_PRESSED: Texture2D = preload("res://assets/ui_ux/tombol/Btn_Hijau_Pressed.png")
const TEX_KEYCAP_GOLD: Texture2D = preload("res://assets/ui_ux/controls/keycap_gold.png")
const TEX_SCROLL_TRACK: Texture2D = preload("res://assets/ui_ux/panel/scroll_track.png")
const TEX_SCROLL_GRAB_NORMAL: Texture2D = preload("res://assets/ui_ux/panel/scroll_grab_normal.png")
const TEX_SCROLL_GRAB_HOVER: Texture2D = preload("res://assets/ui_ux/panel/scroll_grab_hover.png")
const TEX_SCROLL_GRAB_PRESSED: Texture2D = preload("res://assets/ui_ux/panel/scroll_grab_pressed.png")

const COLOR_INK := Color(0.227, 0.133, 0.0, 1.0)
const COLOR_INK_SUB := Color(0.42, 0.25, 0.05, 1.0)
const COLOR_SHADOW := Color(0.0, 0.0, 0.0, 0.55)

@onready var scroll_konten: ScrollContainer = $Center/Susun/Panel/VBox/ScrollKonten
@onready var daftar_kontrol: VBoxContainer = $Center/Susun/Panel/VBox/ScrollKonten/MarginScroll/ListKonten/DaftarKontrol
@onready var label_info_kontrol: Label = $Center/Susun/Panel/VBox/ScrollKonten/MarginScroll/ListKonten/FooterKontrol/LabelInfoKontrol
@onready var btn_reset_kontrol: Button = $Center/Susun/Panel/VBox/ScrollKonten/MarginScroll/ListKonten/FooterKontrol/BtnResetKontrol
@onready var label_status_sertifikat: Label = get_node_or_null("Center/Susun/Panel/VBox/ScrollKonten/MarginScroll/ListKonten/BarisDataSertifikat/LabelStatusSertifikat")
@onready var btn_hapus_sertifikat: Button = get_node_or_null("Center/Susun/Panel/VBox/ScrollKonten/MarginScroll/ListKonten/BarisDataSertifikat/BtnHapusSertifikat")

var _aksi_menunggu: String = ""
var _tombol_aksi: Dictionary = {}
var _frame_mulai_tangkap: int = -10
var _waktu_mulai_tangkap_ms: int = 0
var _konfirmasi_hapus_aktif: bool = false
var _konfirmasi_hapus_expire_ms: int = 0

var _sb_hijau_normal: StyleBoxTexture
var _sb_hijau_hover: StyleBoxTexture
var _sb_hijau_pressed: StyleBoxTexture
var _sb_listen: StyleBoxTexture
var _sb_empty: StyleBoxEmpty

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_siapkan_style()
	_gaya_scrollbar()
	_bangun_daftar_kontrol()

	if btn_reset_kontrol:
		btn_reset_kontrol.set("skala_hover", 1.04)
		if not btn_reset_kontrol.pressed.is_connected(_on_reset_kontrol_pressed):
			btn_reset_kontrol.pressed.connect(_on_reset_kontrol_pressed)

	if btn_hapus_sertifikat:
		btn_hapus_sertifikat.set("skala_hover", 1.04)
		if not btn_hapus_sertifikat.pressed.is_connected(_on_hapus_sertifikat_pressed):
			btn_hapus_sertifikat.pressed.connect(_on_hapus_sertifikat_pressed)

	visibility_changed.connect(_on_visibility_changed)
	if Global.has_signal("kontrol_berubah") and not Global.kontrol_berubah.is_connected(_segarkan_tombol_kontrol):
		Global.kontrol_berubah.connect(_segarkan_tombol_kontrol)
	if ScoreManager.has_signal("sertifikat_berubah") and not ScoreManager.sertifikat_berubah.is_connected(_segarkan_status_sertifikat):
		ScoreManager.sertifikat_berubah.connect(_segarkan_status_sertifikat)

	_segarkan_tombol_kontrol()
	_segarkan_status_sertifikat()

func _buat_sb_tex(tex: Texture2D, margin_top: float = 3.0, margin_bottom: float = 11.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 6.0
	sb.texture_margin_top = 12.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 15.0
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = margin_top
	sb.content_margin_bottom = margin_bottom
	return sb

func _buat_sb_keycap(tex: Texture2D, pad_h: float = 14.0, pad_top: float = 4.0, pad_bot: float = 8.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8.0
	sb.texture_margin_top = 8.0
	sb.texture_margin_right = 8.0
	sb.texture_margin_bottom = 12.0
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_top
	sb.content_margin_bottom = pad_bot
	return sb

func _buat_sb_scroll(tex: Texture2D) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 5.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 5.0
	return sb

func _siapkan_style() -> void:
	_sb_hijau_normal = _buat_sb_tex(TEX_HIJAU_NORMAL, 3.0, 11.0)
	_sb_hijau_hover = _buat_sb_tex(TEX_HIJAU_HOVER, 3.0, 11.0)
	_sb_hijau_pressed = _buat_sb_tex(TEX_HIJAU_PRESSED, 6.0, 6.0)
	_sb_listen = _buat_sb_keycap(TEX_KEYCAP_GOLD)
	_sb_empty = StyleBoxEmpty.new()

func _gaya_scrollbar() -> void:
	if scroll_konten == null:
		return
	var vbar := scroll_konten.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 18.0
	vbar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	vbar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var styles := {
		"scroll": TEX_SCROLL_TRACK,
		"grabber": TEX_SCROLL_GRAB_NORMAL,
		"grabber_highlight": TEX_SCROLL_GRAB_HOVER,
		"grabber_pressed": TEX_SCROLL_GRAB_PRESSED,
	}
	for k in styles.keys():
		vbar.add_theme_stylebox_override(str(k), _buat_sb_scroll(styles[k] as Texture2D))

func _terapkan_gaya_keycap(btn: Button, menunggu: bool) -> void:
	btn.add_theme_stylebox_override("focus", _sb_empty)
	if menunggu:
		btn.add_theme_stylebox_override("normal", _sb_listen)
		btn.add_theme_stylebox_override("hover", _sb_listen)
		btn.add_theme_stylebox_override("pressed", _sb_listen)
		btn.add_theme_stylebox_override("hover_pressed", _sb_listen)
		btn.add_theme_color_override("font_color", COLOR_INK)
		btn.add_theme_color_override("font_hover_color", COLOR_INK)
		btn.add_theme_color_override("font_pressed_color", COLOR_INK)
		btn.add_theme_color_override("font_hover_pressed_color", COLOR_INK)
		btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		btn.add_theme_constant_override("shadow_offset_y", 0)
	else:
		btn.add_theme_stylebox_override("normal", _sb_hijau_normal)
		btn.add_theme_stylebox_override("hover", _sb_hijau_hover)
		btn.add_theme_stylebox_override("pressed", _sb_hijau_pressed)
		btn.add_theme_stylebox_override("hover_pressed", _sb_hijau_pressed)
		btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		btn.add_theme_color_override("font_pressed_color", Color(0.92, 0.92, 0.92, 1))
		btn.add_theme_color_override("font_hover_pressed_color", Color(0.92, 0.92, 0.92, 1))
		btn.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
		btn.add_theme_constant_override("shadow_offset_x", 0)
		btn.add_theme_constant_override("shadow_offset_y", 3)

func _bangun_daftar_kontrol() -> void:
	if daftar_kontrol == null:
		return
	for c in daftar_kontrol.get_children():
		c.queue_free()
	_tombol_aksi.clear()

	for item in Global.CONTROL_ACTIONS:
		var act: String = str(item["action"])
		var label_teks: String = str(item["label"])

		var row := HBoxContainer.new()
		row.name = "Baris_" + act
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 18)
		daftar_kontrol.add_child(row)

		var lbl := Label.new()
		lbl.name = "Label"
		lbl.text = label_teks
		lbl.custom_minimum_size = Vector2(210, 46)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FONT_PIXEL)
		lbl.add_theme_font_size_override("font_size", 40)
		lbl.add_theme_color_override("font_color", COLOR_INK)
		row.add_child(lbl)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spacer)

		var btn := Button.new()
		btn.name = "BtnKey_" + act
		btn.custom_minimum_size = Vector2(220, 48)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.add_theme_font_override("font", FONT_PIXEL)
		btn.add_theme_font_size_override("font_size", 36)
		btn.set_script(ANIM_BTN_SCRIPT)
		btn.set("skala_hover", 1.04)
		_terapkan_gaya_keycap(btn, false)
		btn.pressed.connect(_mulai_tangkap_tombol.bind(act))
		row.add_child(btn)
		_tombol_aksi[act] = btn

func _segarkan_tombol_kontrol() -> void:
	for act in _tombol_aksi.keys():
		var btn := _tombol_aksi[act] as Button
		if btn == null:
			continue
		if _aksi_menunggu == str(act):
			btn.text = "TEKAN / KLIK"
			btn.add_theme_font_size_override("font_size", 28)
			_terapkan_gaya_keycap(btn, true)
		else:
			var nama_btn := Global.ambil_nama_tombol(str(act))
			btn.text = nama_btn
			if nama_btn.length() >= 10:
				btn.add_theme_font_size_override("font_size", 28)
			elif nama_btn.length() >= 7:
				btn.add_theme_font_size_override("font_size", 32)
			else:
				btn.add_theme_font_size_override("font_size", 36)
			_terapkan_gaya_keycap(btn, false)

func _mulai_tangkap_tombol(action_name: String) -> void:
	_aksi_menunggu = action_name
	_frame_mulai_tangkap = Engine.get_process_frames()
	_waktu_mulai_tangkap_ms = Time.get_ticks_msec()
	_segarkan_tombol_kontrol()
	if label_info_kontrol:
		label_info_kontrol.text = "Tekan keyboard / klik mouse (ESC batal)..."
		label_info_kontrol.add_theme_color_override("font_color", Color(0.55, 0.26, 0.0, 1.0))

func sedang_menunggu_tombol() -> bool:
	return _aksi_menunggu != ""

func batal_tangkap_tombol() -> void:
	if _aksi_menunggu == "":
		return
	_aksi_menunggu = ""
	_segarkan_tombol_kontrol()
	if label_info_kontrol:
		label_info_kontrol.text = "Klik tombol untuk ubah kontrol (keyboard / mouse)"
		label_info_kontrol.add_theme_color_override("font_color", COLOR_INK_SUB)

func _on_reset_kontrol_pressed() -> void:
	_aksi_menunggu = ""
	Global.reset_kontrol_default()
	_segarkan_tombol_kontrol()
	if label_info_kontrol:
		label_info_kontrol.text = "Kontrol dikembalikan ke default!"
		label_info_kontrol.add_theme_color_override("font_color", Color(0.14, 0.44, 0.16, 1.0))

func _segarkan_status_sertifikat() -> void:
	_konfirmasi_hapus_aktif = false
	var punya: bool = ScoreManager.has_method("apakah_punya_sertifikat_tersimpan") and ScoreManager.apakah_punya_sertifikat_tersimpan()
	if label_status_sertifikat:
		if punya:
			var arsip: Dictionary = ScoreManager.ambil_data_sertifikat_terakhir()
			var nama: String = str(arsip.get("nama_pemain", "")).strip_edges()
			label_status_sertifikat.text = "Sertifikat tersimpan (%s)" % (nama if nama != "" else "Peserta")
			label_status_sertifikat.add_theme_color_override("font_color", COLOR_INK)
		else:
			label_status_sertifikat.text = "Belum ada sertifikat tersimpan"
			label_status_sertifikat.add_theme_color_override("font_color", COLOR_INK_SUB)
	if btn_hapus_sertifikat:
		btn_hapus_sertifikat.disabled = not punya
		btn_hapus_sertifikat.modulate = Color.WHITE if punya else Color(0.65, 0.65, 0.65, 0.65)
		btn_hapus_sertifikat.text = "HAPUS DATA"

func _on_hapus_sertifikat_pressed() -> void:
	var punya: bool = ScoreManager.has_method("apakah_punya_sertifikat_tersimpan") and ScoreManager.apakah_punya_sertifikat_tersimpan()
	if not punya:
		_segarkan_status_sertifikat()
		return
	var now_ms := Time.get_ticks_msec()
	if not _konfirmasi_hapus_aktif or now_ms > _konfirmasi_hapus_expire_ms:
		_konfirmasi_hapus_aktif = true
		_konfirmasi_hapus_expire_ms = now_ms + 4500
		Global.mainkan_ui_sfx("ui_click", -2.0)
		if btn_hapus_sertifikat:
			btn_hapus_sertifikat.text = "YAKIN HAPUS?"
		if label_status_sertifikat:
			label_status_sertifikat.text = "Klik lagi untuk menghapus arsip sertifikat permanen!"
			label_status_sertifikat.add_theme_color_override("font_color", Color(0.68, 0.12, 0.12, 1.0))
		return
	_konfirmasi_hapus_aktif = false
	if ScoreManager.has_method("hapus_sertifikat_terakhir"):
		ScoreManager.hapus_sertifikat_terakhir()
	Global.mainkan_ui_sfx("ui_close", -1.5)
	_segarkan_status_sertifikat()
	if label_status_sertifikat:
		label_status_sertifikat.text = "Arsip sertifikat berhasil dihapus!"
		label_status_sertifikat.add_theme_color_override("font_color", Color(0.14, 0.44, 0.16, 1.0))

func _on_visibility_changed() -> void:
	if not visible:
		batal_tangkap_tombol()
		_konfirmasi_hapus_aktif = false
	else:
		if scroll_konten:
			scroll_konten.scroll_vertical = 0
		_segarkan_tombol_kontrol()
		_segarkan_status_sertifikat()
		if label_info_kontrol:
			label_info_kontrol.text = "Klik tombol untuk ubah kontrol (keyboard / mouse)"
			label_info_kontrol.add_theme_color_override("font_color", COLOR_INK_SUB)

func _selesaikan_tangkap_binding(binding_code: int) -> void:
	var hasil: Dictionary = Global.ubah_tombol_kontrol(_aksi_menunggu, binding_code)
	_aksi_menunggu = ""
	_segarkan_tombol_kontrol()
	if bool(hasil.get("ok", false)):
		Global.mainkan_ui_sfx("ui_click", -1.0)
		if label_info_kontrol:
			label_info_kontrol.text = str(hasil.get("pesan", "Kontrol disimpan!"))
			label_info_kontrol.add_theme_color_override("font_color", Color(0.14, 0.44, 0.16, 1.0))
	else:
		Global.mainkan_ui_sfx("form_error", -2.0)
		if label_info_kontrol:
			label_info_kontrol.text = str(hasil.get("pesan", "Tombol tidak valid!"))
			label_info_kontrol.add_theme_color_override("font_color", Color(0.68, 0.12, 0.12, 1.0))

func _input(event: InputEvent) -> void:
	if not visible or _aksi_menunggu == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ek := event as InputEventKey
		get_viewport().set_input_as_handled()
		var phys: int = int(ek.physical_keycode) if ek.physical_keycode != KEY_NONE else int(ek.keycode)
		if phys == KEY_ESCAPE or ek.keycode == KEY_ESCAPE:
			Global.mainkan_ui_sfx("ui_close", -3.0)
			batal_tangkap_tombol()
			return
		_selesaikan_tangkap_binding(phys)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return
		get_viewport().set_input_as_handled()
		if Engine.get_process_frames() <= _frame_mulai_tangkap or (Time.get_ticks_msec() - _waktu_mulai_tangkap_ms) < 120:
			return
		if mb.button_index in Global.MOUSE_BUTTONS_ALLOWED:
			_selesaikan_tangkap_binding(Global.encode_mouse_button(mb.button_index))
		else:
			Global.mainkan_ui_sfx("form_error", -2.0)
			if label_info_kontrol:
				label_info_kontrol.text = "Tombol mouse ini tidak didukung!"
				label_info_kontrol.add_theme_color_override("font_color", Color(0.68, 0.12, 0.12, 1.0))
