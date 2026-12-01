extends CanvasLayer

signal guide_closed

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")
const TEX_KEYCAP_CREAM: Texture2D = preload("res://assets/ui_ux/controls/keycap_cream.png")
const TEX_KEYCAP_GOLD: Texture2D = preload("res://assets/ui_ux/controls/keycap_gold.png")
const TEX_KEYCAP_STONE: Texture2D = preload("res://assets/ui_ux/controls/keycap_stone.png")
const TEX_ICON_UP: Texture2D = preload("res://assets/ui_ux/controls/icon_arrow_up.png")
const TEX_ICON_DOWN: Texture2D = preload("res://assets/ui_ux/controls/icon_arrow_down.png")
const TEX_ICON_LEFT: Texture2D = preload("res://assets/ui_ux/controls/icon_arrow_left.png")
const TEX_ICON_RIGHT: Texture2D = preload("res://assets/ui_ux/controls/icon_arrow_right.png")
const TEX_ICON_SPRINT: Texture2D = preload("res://assets/ui_ux/controls/icon_sprint.png")
const TEX_ICON_ACTION: Texture2D = preload("res://assets/ui_ux/controls/icon_action.png")
const TEX_ICON_HINT: Texture2D = preload("res://assets/ui_ux/controls/icon_hint.png")
const TEX_ICON_PAUSE: Texture2D = preload("res://assets/ui_ux/controls/icon_pause.png")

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

func _buat_style_keycap(tex: Texture2D) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8.0
	sb.texture_margin_top = 8.0
	sb.texture_margin_right = 8.0
	sb.texture_margin_bottom = 12.0
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 4.0
	return sb

func _siapkan_gaya_keycaps() -> void:
	var sb_move := _buat_style_keycap(TEX_KEYCAP_CREAM)
	var sb_gold := _buat_style_keycap(TEX_KEYCAP_GOLD)
	var sb_esc := _buat_style_keycap(TEX_KEYCAP_STONE)

	for p: PanelContainer in [key_up_panel, key_left_panel, key_down_panel, key_right_panel, key_sprint_panel]:
		if p:
			p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			p.add_theme_stylebox_override("panel", sb_move)
	for p: PanelContainer in [key_action_panel, key_hint_panel]:
		if p:
			p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			p.add_theme_stylebox_override("panel", sb_gold)
	if key_pause_panel:
		key_pause_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		key_pause_panel.add_theme_stylebox_override("panel", sb_esc)

func _buat_ikon_pixel() -> void:
	var specs: Array = [
		[arrow_up_icon, TEX_ICON_UP],
		[arrow_down_icon, TEX_ICON_DOWN],
		[arrow_left_icon, TEX_ICON_LEFT],
		[arrow_right_icon, TEX_ICON_RIGHT],
		[icon_sprint, TEX_ICON_SPRINT],
		[icon_action, TEX_ICON_ACTION],
		[icon_hint, TEX_ICON_HINT],
		[icon_pause, TEX_ICON_PAUSE],
	]
	for item in specs:
		var node := item[0] as TextureRect
		if node:
			node.texture = item[1] as Texture2D

func _atur_teks_keycap(lbl: Label, panel: PanelContainer, teks: String, is_cluster: bool) -> void:
	if lbl == null:
		return
	var bersih := teks.strip_edges().to_upper()
	if bersih == "":
		bersih = "?"
	lbl.text = bersih
	var panjang := bersih.length()
	var fsize := 21
	var psize := Vector2(124, 48)
	if is_cluster:
		fsize = 36 if panjang <= 1 else (26 if panjang <= 4 else (22 if panjang <= 7 else 18))
		psize = Vector2(64 if panjang <= 1 else (74 if panjang <= 4 else (82 if panjang <= 7 else 92)), 54)
	else:
		fsize = 34 if panjang <= 2 else (28 if panjang <= 5 else (23 if panjang <= 8 else 21))
	lbl.add_theme_font_size_override("font_size", fsize)
	if panel:
		panel.custom_minimum_size = psize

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
