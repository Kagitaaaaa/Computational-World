extends CanvasLayer

signal guide_closed

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

const COLOR_INK := Color(0.227, 0.133, 0.0, 1.0)
const COLOR_INK_SUB := Color(0.42, 0.25, 0.05, 1.0)
const COLOR_BORDER := Color(0.314, 0.173, 0.008, 1.0)
const COLOR_KEY_BG := Color(0.985, 0.945, 0.845, 1.0)
const COLOR_KEY_GOLD_BG := Color(0.995, 0.855, 0.36, 1.0)
const COLOR_KEY_ESC_BG := Color(0.91, 0.85, 0.74, 1.0)
const COLOR_ICON_DARK := Color(0.28, 0.16, 0.02, 1.0)
const COLOR_ICON_ACCENT := Color(0.76, 0.45, 0.04, 1.0)
const COLOR_ICON_GOLD := Color(0.95, 0.72, 0.10, 1.0)

@onready var root_control: Control = $Root
@onready var dim_overlay: ColorRect = $Root/BgGelap
@onready var center_box: CenterContainer = $Root/Center
@onready var btn_mengerti: Button = $Root/Center/Susun/BtnMengerti

@onready var key_up_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowUp/KeyUp
@onready var key_up_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowUp/KeyUp/Label
@onready var key_left_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/KeyLeft
@onready var key_left_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/KeyLeft/Label
@onready var key_down_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/KeyDown
@onready var key_down_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/KeyDown/Label
@onready var key_right_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/KeyRight
@onready var key_right_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/KeyRight/Label

@onready var arrow_up_icon: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/IconUpRow/ArrowUpIcon
@onready var arrow_left_icon: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/ArrowLeftIcon
@onready var arrow_right_icon: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/RowBot/ArrowRightIcon
@onready var arrow_down_icon: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColGerak/ClusterCenter/ClusterVBox/IconDownRow/ArrowDownIcon

@onready var key_sprint_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowSprint/KeySprint
@onready var key_sprint_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowSprint/KeySprint/Label
@onready var icon_sprint: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowSprint/IconSprint

@onready var key_action_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowAction/KeyAction
@onready var key_action_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowAction/KeyAction/Label
@onready var icon_action: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowAction/IconAction

@onready var key_hint_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowHint/KeyHint
@onready var key_hint_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowHint/KeyHint/Label
@onready var icon_hint: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowHint/IconHint

@onready var key_pause_panel: PanelContainer = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowPause/KeyPause
@onready var key_pause_label: Label = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowPause/KeyPause/Label
@onready var icon_pause: TextureRect = $Root/Center/Susun/Panel/VBox/ContentHBox/ColAksi/RowPause/IconPause

var _terbuka: bool = false
var _opened_ms: int = 0
var _tween_anim: Tween = null

func _ready() -> void:
	layer = 92
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_popup_interaksi")

	_siapkan_gaya_keycaps()
	_buat_ikon_pixel()
	perbarui_tampilan_kontrol()

	if btn_mengerti and not btn_mengerti.pressed.is_connected(_on_btn_mengerti_pressed):
		btn_mengerti.pressed.connect(_on_btn_mengerti_pressed)
	if Global.has_signal("kontrol_berubah") and not Global.kontrol_berubah.is_connected(perbarui_tampilan_kontrol):
		Global.kontrol_berubah.connect(perbarui_tampilan_kontrol)

func _buat_style_keycap(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = COLOR_BORDER
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 2.0
	return sb

func _siapkan_gaya_keycaps() -> void:
	var sb_move := _buat_style_keycap(COLOR_KEY_BG)
	var sb_gold := _buat_style_keycap(COLOR_KEY_GOLD_BG)
	var sb_esc := _buat_style_keycap(COLOR_KEY_ESC_BG)

	for p: PanelContainer in [key_up_panel, key_left_panel, key_down_panel, key_right_panel, key_sprint_panel]:
		if p:
			p.add_theme_stylebox_override("panel", sb_move)
	for p: PanelContainer in [key_action_panel, key_hint_panel]:
		if p:
			p.add_theme_stylebox_override("panel", sb_gold)
	if key_pause_panel:
		key_pause_panel.add_theme_stylebox_override("panel", sb_esc)

func _buat_tekstur_dari_pola(pola: Array[String], palet: Dictionary, skala: int = 3) -> ImageTexture:
	var h: int = pola.size()
	var w: int = pola[0].length() if h > 0 else 1
	var img := Image.create(w * skala, h * skala, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var row: String = pola[y]
		for x in range(mini(w, row.length())):
			var ch: String = row[x]
			if palet.has(ch):
				var col: Color = palet[ch]
				for sy in range(skala):
					for sx in range(skala):
						img.set_pixel(x * skala + sx, y * skala + sy, col)
	return ImageTexture.create_from_image(img)

func _buat_ikon_pixel() -> void:
	var palet_panah := {"#": COLOR_INK_SUB}
	var palet_aksi := {
		"#": COLOR_ICON_DARK,
		"a": COLOR_ICON_ACCENT,
		"g": COLOR_ICON_GOLD,
	}

	if arrow_up_icon:
		arrow_up_icon.texture = _buat_tekstur_dari_pola([
			"...#...",
			"..###..",
			".#####.",
			"#######",
		], palet_panah, 3)

	if arrow_down_icon:
		arrow_down_icon.texture = _buat_tekstur_dari_pola([
			"#######",
			".#####.",
			"..###..",
			"...#...",
		], palet_panah, 3)

	if arrow_left_icon:
		arrow_left_icon.texture = _buat_tekstur_dari_pola([
			"...#",
			"..##",
			".###",
			"####",
			".###",
			"..##",
			"...#",
		], palet_panah, 3)

	if arrow_right_icon:
		arrow_right_icon.texture = _buat_tekstur_dari_pola([
			"#...",
			"##..",
			"###.",
			"####",
			"###.",
			"##..",
			"#...",
		], palet_panah, 3)

	if icon_sprint:
		icon_sprint.texture = _buat_tekstur_dari_pola([
			"....###..",
			"...#gg#..",
			"..#gg#...",
			".#gggg#..",
			".####g#..",
			"...#g#...",
			"..#g#....",
			"..##.....",
		], palet_aksi, 3)

	if icon_action:
		icon_action.texture = _buat_tekstur_dari_pola([
			"..#####..",
			".#ggggg#.",
			"#g#ggg#g#",
			"#ggggggg#",
			".#ggggg#.",
			"..##g##..",
			"..#g#....",
			"..##.....",
		], palet_aksi, 3)

	if icon_hint:
		icon_hint.texture = _buat_tekstur_dari_pola([
			"..#####..",
			".#ggggg#.",
			"#gg#ggg#.",
			"#gggggg#.",
			".#gggg#..",
			"..#aa#...",
			"..####...",
			"...##....",
		], palet_aksi, 3)

	if icon_pause:
		icon_pause.texture = _buat_tekstur_dari_pola([
			".###.###.",
			".#a#.#a#.",
			".#a#.#a#.",
			".#a#.#a#.",
			".#a#.#a#.",
			".#a#.#a#.",
			".#a#.#a#.",
			".###.###.",
		], palet_aksi, 3)

func _atur_teks_keycap(lbl: Label, panel: PanelContainer, teks: String, is_cluster: bool) -> void:
	if lbl == null:
		return
	var bersih := teks.strip_edges().to_upper()
	if bersih == "":
		bersih = "?"
	lbl.text = bersih
	var panjang := bersih.length()
	if is_cluster:
		if panjang <= 1:
			lbl.add_theme_font_size_override("font_size", 36)
			if panel:
				panel.custom_minimum_size = Vector2(64, 54)
		elif panjang <= 4:
			lbl.add_theme_font_size_override("font_size", 26)
			if panel:
				panel.custom_minimum_size = Vector2(74, 54)
		elif panjang <= 7:
			lbl.add_theme_font_size_override("font_size", 22)
			if panel:
				panel.custom_minimum_size = Vector2(82, 54)
		else:
			lbl.add_theme_font_size_override("font_size", 18)
			if panel:
				panel.custom_minimum_size = Vector2(92, 54)
	else:
		if panjang <= 2:
			lbl.add_theme_font_size_override("font_size", 34)
		elif panjang <= 5:
			lbl.add_theme_font_size_override("font_size", 28)
		elif panjang <= 8:
			lbl.add_theme_font_size_override("font_size", 23)
		else:
			lbl.add_theme_font_size_override("font_size", 21)
		if panel:
			panel.custom_minimum_size = Vector2(124, 48)

func perbarui_tampilan_kontrol() -> void:
	_atur_teks_keycap(key_up_label, key_up_panel, Global.ambil_nama_tombol("move_up"), true)
	_atur_teks_keycap(key_left_label, key_left_panel, Global.ambil_nama_tombol("move_left"), true)
	_atur_teks_keycap(key_down_label, key_down_panel, Global.ambil_nama_tombol("move_down"), true)
	_atur_teks_keycap(key_right_label, key_right_panel, Global.ambil_nama_tombol("move_right"), true)

	_atur_teks_keycap(key_sprint_label, key_sprint_panel, Global.ambil_nama_tombol("sprint"), false)
	_atur_teks_keycap(key_action_label, key_action_panel, Global.ambil_nama_tombol("action"), false)
	_atur_teks_keycap(key_hint_label, key_hint_panel, Global.ambil_nama_tombol("hint"), false)
	_atur_teks_keycap(key_pause_label, key_pause_panel, "ESC", false)

func apakah_terbuka() -> bool:
	return _terbuka

func tampilkan_panduan() -> void:
	perbarui_tampilan_kontrol()
	_terbuka = true
	_opened_ms = Time.get_ticks_msec()
	visible = true
	Global.mainkan_ui_sfx("ui_open", -2.0)

	if root_control:
		root_control.modulate.a = 0.0
	if center_box:
		center_box.pivot_offset = get_viewport().get_visible_rect().size * 0.5
		center_box.scale = Vector2(0.86, 0.86)

	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()
	_tween_anim = create_tween().set_parallel(true)
	_tween_anim.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if root_control:
		_tween_anim.tween_property(root_control, "modulate:a", 1.0, 0.18)
	if center_box:
		_tween_anim.tween_property(center_box, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if btn_mengerti:
		btn_mengerti.focus_mode = Control.FOCUS_ALL
		btn_mengerti.grab_focus()

func tampilkan_panduan_async() -> void:
	tampilkan_panduan()
	await guide_closed

func tutup_panduan() -> void:
	if not _terbuka:
		return
	_terbuka = false
	Global.mainkan_ui_sfx("ui_close", -2.0)
	Global.tandai_popup_ditutup()

	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()
	_tween_anim = create_tween().set_parallel(true)
	_tween_anim.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if root_control:
		_tween_anim.tween_property(root_control, "modulate:a", 0.0, 0.14)
	if center_box:
		_tween_anim.tween_property(center_box, "scale", Vector2(0.92, 0.92), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_anim.chain().tween_callback(func() -> void:
		visible = false
		guide_closed.emit()
	)

func _on_btn_mengerti_pressed() -> void:
	tutup_panduan()

func _input(event: InputEvent) -> void:
	if not _terbuka:
		return
	if Time.get_ticks_msec() - _opened_ms < 280:
		if event is InputEventKey or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE] or event.is_action_pressed("action", false):
			get_viewport().set_input_as_handled()
			tutup_panduan()
	elif event is InputEventMouseButton and event.pressed and event.button_index != MOUSE_BUTTON_LEFT:
		if event.is_action_pressed("action", false):
			get_viewport().set_input_as_handled()
			tutup_panduan()
