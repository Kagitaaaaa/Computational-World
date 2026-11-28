extends CanvasLayer

signal ui_closed

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

const TEX_BOX_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_red.png")
const TEX_BOX_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_green.png")
const TEX_ROOT_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_root_red.png")
const TEX_ROOT_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_root_green.png")

const COLOR_GREEN := Color(0.28, 0.94, 0.50, 1.0)
const COLOR_GREEN_TEXT := Color(0.54, 1.0, 0.68, 1.0)
const COLOR_CYAN := Color(0.28, 0.84, 0.96, 1.0)
const COLOR_CYAN_TEXT := Color(0.64, 0.95, 1.0, 1.0)
const COLOR_AMBER := Color(1.0, 0.74, 0.26, 1.0)
const COLOR_AMBER_TEXT := Color(1.0, 0.86, 0.48, 1.0)
const COLOR_RED := Color(0.92, 0.30, 0.28, 1.0)
const COLOR_RED_TEXT := Color(1.0, 0.54, 0.50, 1.0)
const COLOR_LOCKED_TEXT := Color(0.72, 0.78, 0.86, 0.92)
const COLOR_LOCKED_LINE := Color(0.38, 0.44, 0.54, 0.82)

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var main_panel: Control = $MainPanel
@onready var tree_area: Control = $MainPanel/TreeArea
@onready var root_box: NinePatchRect = $MainPanel/TreeArea/RootNode
@onready var root_lamp: Panel = $MainPanel/TreeArea/RootNode/LampRoot
@onready var root_title: Label = $MainPanel/TreeArea/RootNode/LabelRootTitle
@onready var root_sub: Label = $MainPanel/TreeArea/RootNode/LabelRootSub

@onready var branch1_box: NinePatchRect = $MainPanel/TreeArea/Branch1
@onready var branch1_lamp: Panel = $MainPanel/TreeArea/Branch1/Lamp
@onready var branch1_title: Label = $MainPanel/TreeArea/Branch1/LabelTitle
@onready var branch1_status: Label = $MainPanel/TreeArea/Branch1/LabelStatus
@onready var line_branch1: ColorRect = $MainPanel/TreeArea/LineDrop1

@onready var branch2_box: NinePatchRect = $MainPanel/TreeArea/Branch2
@onready var branch2_lamp: Panel = $MainPanel/TreeArea/Branch2/Lamp
@onready var branch2_title: Label = $MainPanel/TreeArea/Branch2/LabelTitle
@onready var branch2_status: Label = $MainPanel/TreeArea/Branch2/LabelStatus
@onready var line_branch2: ColorRect = $MainPanel/TreeArea/LineDrop2

@onready var branch3_box: NinePatchRect = $MainPanel/TreeArea/Branch3
@onready var branch3_lamp: Panel = $MainPanel/TreeArea/Branch3/Lamp
@onready var branch3_title: Label = $MainPanel/TreeArea/Branch3/LabelTitle
@onready var branch3_status: Label = $MainPanel/TreeArea/Branch3/LabelStatus
@onready var line_branch3: ColorRect = $MainPanel/TreeArea/LineDrop3

@onready var line_stem_root: ColorRect = $MainPanel/TreeArea/LineStemRoot
@onready var line_horiz: ColorRect = $MainPanel/TreeArea/LineHoriz
@onready var label_footer: Label = $MainPanel/LabelFooter

var _frame_open: int = -10
var _difficulty: String = "easy"
var _ui_built: bool = false

var _root_progress_segs: Array[Panel] = []
var _branch_ui: Dictionary = {}

var _order_bar_panel: PanelContainer = null
var _order_bar_hbox: HBoxContainer = null

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	if dim_overlay and not dim_overlay.gui_input.is_connected(_on_dim_overlay_gui_input):
		dim_overlay.gui_input.connect(_on_dim_overlay_gui_input)
	_bangun_tampilan_status()
	var mgr := ElevatorManager.get_manager(self)
	if mgr and not mgr.status_changed.is_connected(refresh_status):
		mgr.status_changed.connect(refresh_status)
	_sync_from_manager()

func _buat_style_box(bg: Color, border: Color, border_w: int = 2, pad_h: int = 0, pad_v: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	return sb

func _siapkan_lampu_persegi(lamp_panel: Panel) -> void:
	if lamp_panel == null or lamp_panel.has_node("LedFill"):
		return
	lamp_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.06, 0.09, 0.14, 1.0), Color(0.46, 0.54, 0.64, 1.0), 2))

	var fill := ColorRect.new()
	fill.name = "LedFill"
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.offset_left = 4.0
	fill.offset_top = 4.0
	fill.offset_right = -4.0
	fill.offset_bottom = -4.0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lamp_panel.add_child(fill)

	var hi := ColorRect.new()
	hi.name = "LedHi"
	hi.anchor_left = 0.0
	hi.anchor_right = 1.0
	hi.anchor_top = 0.0
	hi.anchor_bottom = 0.0
	hi.offset_left = 4.0
	hi.offset_top = 4.0
	hi.offset_right = -4.0
	hi.offset_bottom = 7.0
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lamp_panel.add_child(hi)

func _atur_warna_lampu_persegi(lamp_panel: Panel, state: String) -> void:
	if lamp_panel == null:
		return
	_siapkan_lampu_persegi(lamp_panel)
	var fill := lamp_panel.get_node_or_null("LedFill") as ColorRect
	var hi := lamp_panel.get_node_or_null("LedHi") as ColorRect
	match state:
		"green":
			lamp_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.06, 0.16, 0.10, 1.0), COLOR_GREEN, 2))
			if fill:
				fill.color = Color(0.20, 0.88, 0.44, 1.0)
			if hi:
				hi.color = Color(0.66, 1.0, 0.78, 0.92)
		"red":
			lamp_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.18, 0.06, 0.07, 1.0), COLOR_RED, 2))
			if fill:
				fill.color = Color(0.90, 0.24, 0.22, 1.0)
			if hi:
				hi.color = Color(1.0, 0.64, 0.60, 0.90)
		_:
			lamp_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.08, 0.10, 0.14, 1.0), COLOR_LOCKED_LINE, 2))
			if fill:
				fill.color = Color(0.20, 0.24, 0.31, 1.0)
			if hi:
				hi.color = Color(0.34, 0.40, 0.49, 0.70)

func _bangun_tampilan_status() -> void:
	if _ui_built or root_box == null or main_panel == null:
		return
	_ui_built = true

	_siapkan_lampu_persegi(root_lamp)

	var seg_x0: float = 94.0
	for i in range(3):
		var seg := Panel.new()
		seg.name = "RootProgressSeg_%d" % (i + 1)
		seg.position = Vector2(seg_x0 + i * 44.0, 56.0)
		seg.size = Vector2(36.0, 14.0)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg.add_theme_stylebox_override("panel", _buat_style_box(Color(0.10, 0.14, 0.22, 0.95), Color(0.45, 0.56, 0.70, 0.9), 2))
		root_box.add_child(seg)
		_root_progress_segs.append(seg)

	var defs := [
		{"id": 1, "box": branch1_box, "lamp": branch1_lamp, "title": branch1_title, "status": branch1_status},
		{"id": 2, "box": branch2_box, "lamp": branch2_lamp, "title": branch2_title, "status": branch2_status},
		{"id": 3, "box": branch3_box, "lamp": branch3_lamp, "title": branch3_title, "status": branch3_status},
	]
	for d in defs:
		var b_id: int = int(d["id"])
		var box: NinePatchRect = d["box"]
		var lamp: Panel = d["lamp"]
		var lbl_title: Label = d["title"]
		var lbl_status: Label = d["status"]
		if box == null:
			continue
		_siapkan_lampu_persegi(lamp)

		var num_panel := PanelContainer.new()
		num_panel.name = "StepNumBox"
		num_panel.position = Vector2(20.0, 18.0)
		num_panel.size = Vector2(32.0, 28.0)
		num_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.08, 0.15, 0.24, 0.95), COLOR_CYAN, 2))
		box.add_child(num_panel)

		var num_lbl := Label.new()
		num_lbl.name = "LabelNum"
		num_lbl.add_theme_font_override("font", FONT_PIXEL)
		num_lbl.add_theme_font_size_override("font_size", 22)
		num_lbl.add_theme_color_override("font_color", COLOR_CYAN_TEXT)
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.text = str(b_id)
		num_panel.add_child(num_lbl)

		var card_tag: PanelContainer = null
		if b_id == 3:
			card_tag = PanelContainer.new()
			card_tag.name = "CardTag"
			card_tag.position = Vector2(148.0, 18.0)
			card_tag.size = Vector2(76.0, 28.0)
			card_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_tag.add_theme_stylebox_override("panel", _buat_style_box(Color(0.06, 0.18, 0.26, 0.95), COLOR_CYAN, 2))
			card_tag.visible = false
			box.add_child(card_tag)

			var card_lbl := Label.new()
			card_lbl.add_theme_font_override("font", FONT_PIXEL)
			card_lbl.add_theme_font_size_override("font_size", 18)
			card_lbl.add_theme_color_override("font_color", COLOR_CYAN_TEXT)
			card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			card_lbl.text = "+ KARTU"
			card_tag.add_child(card_lbl)

		var lbl_room := Label.new()
		lbl_room.name = "LabelRoom"
		lbl_room.position = Vector2(18.0, 120.0)
		lbl_room.size = Vector2(208.0, 26.0)
		lbl_room.add_theme_font_override("font", FONT_PIXEL)
		lbl_room.add_theme_font_size_override("font_size", 21)
		lbl_room.add_theme_color_override("font_color", Color(0.68, 0.86, 0.96, 1.0))
		lbl_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_room.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(lbl_room)

		var status_pill := Panel.new()
		status_pill.name = "StatusPill"
		status_pill.position = Vector2(24.0, 158.0)
		status_pill.size = Vector2(196.0, 36.0)
		status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_pill.add_theme_stylebox_override("panel", _buat_style_box(Color(0.08, 0.12, 0.18, 0.94), COLOR_RED, 2))
		box.add_child(status_pill)

		if lbl_status:
			box.move_child(lbl_status, box.get_child_count() - 1)
			lbl_status.position = Vector2(28.0, 160.0)
			lbl_status.size = Vector2(188.0, 32.0)
			lbl_status.add_theme_font_size_override("font_size", 22)

		_branch_ui[b_id] = {
			"box": box,
			"lamp": lamp,
			"title": lbl_title,
			"room": lbl_room,
			"status": lbl_status,
			"status_pill": status_pill,
			"num_panel": num_panel,
			"num_lbl": num_lbl,
			"card_tag": card_tag,
		}

	var bottom_wrap := CenterContainer.new()
	bottom_wrap.name = "OrderBottomWrap"
	bottom_wrap.position = Vector2(36.0, 476.0)
	bottom_wrap.size = Vector2(888.0, 56.0)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_panel.add_child(bottom_wrap)

	_order_bar_panel = PanelContainer.new()
	_order_bar_panel.name = "OrderBottomBar"
	_order_bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order_bar_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.05, 0.09, 0.15, 0.95), Color(0.22, 0.44, 0.60, 0.85), 2, 20, 10))
	bottom_wrap.add_child(_order_bar_panel)

	_order_bar_hbox = HBoxContainer.new()
	_order_bar_hbox.name = "OrderRow"
	_order_bar_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_order_bar_hbox.add_theme_constant_override("separation", 12)
	_order_bar_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order_bar_panel.add_child(_order_bar_hbox)

func _buat_chip_urutan(teks: String, bg: Color, border: Color, text_col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", _buat_style_box(bg, border, 2, 12, 4))
	var lbl := Label.new()
	lbl.add_theme_font_override("font", FONT_PIXEL)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = teks
	pc.add_child(lbl)
	return pc

func _buat_label_simbol(teks: String, col: Color, fsize: int = 24) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_override("font", FONT_PIXEL)
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = teks
	return lbl

func _perbarui_bar_urutan(power_ok: bool, gear_ok: bool, card_ok: bool) -> void:
	if _order_bar_hbox == null or _order_bar_panel == null:
		return
	for ch in _order_bar_hbox.get_children():
		ch.queue_free()

	var all_ok := power_ok and gear_ok and card_ok
	if all_ok:
		_order_bar_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.05, 0.16, 0.10, 0.95), COLOR_GREEN, 2, 22, 10))
		_order_bar_hbox.add_child(_buat_label_simbol("[OK]  SEMUA SISTEM AKTIF  -  SILAKAN LEWATI PINTU OTOMATIS", COLOR_GREEN_TEXT, 24))
		if label_footer:
			label_footer.text = "SEMUA SISTEM AKTIF - SILAKAN LEWATI PINTU OTOMATIS"
		return

	if _difficulty == "hard":
		_order_bar_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.06, 0.09, 0.15, 0.95), COLOR_AMBER, 2, 20, 10))
		_order_bar_hbox.add_child(_buat_label_simbol("URUTAN :", COLOR_AMBER_TEXT, 22))
		_order_bar_hbox.add_child(_buat_chip_tahap(1, "LISTRIK", power_ok, true))
		_order_bar_hbox.add_child(_buat_label_simbol("->", COLOR_GREEN_TEXT if power_ok else COLOR_AMBER_TEXT, 26))
		_order_bar_hbox.add_child(_buat_chip_tahap(2, "KATROL", gear_ok, power_ok))
		_order_bar_hbox.add_child(_buat_label_simbol("->", COLOR_GREEN_TEXT if (power_ok and gear_ok) else COLOR_LOCKED_TEXT, 26))
		_order_bar_hbox.add_child(_buat_chip_tahap(3, "AKSES", card_ok, power_ok and gear_ok))
		if label_footer:
			label_footer.text = "URUTAN: 1 LISTRIK -> 2 KATROL -> 3 AKSES"
	elif _difficulty == "medium":
		var bar_border := COLOR_CYAN if power_ok else COLOR_AMBER
		_order_bar_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.06, 0.09, 0.15, 0.95), bar_border, 2, 20, 10))
		_order_bar_hbox.add_child(_buat_label_simbol("URUTAN :", COLOR_AMBER_TEXT if not power_ok else COLOR_CYAN_TEXT, 22))
		_order_bar_hbox.add_child(_buat_chip_tahap(1, "LISTRIK", power_ok, true))
		_order_bar_hbox.add_child(_buat_label_simbol("->", COLOR_GREEN_TEXT if power_ok else COLOR_AMBER_TEXT, 26))
		_order_bar_hbox.add_child(_buat_chip_tahap(3, "AKSES", card_ok, power_ok))
		_order_bar_hbox.add_child(_buat_label_simbol("|", COLOR_LOCKED_LINE, 24))
		_order_bar_hbox.add_child(_buat_chip_tahap(2, "KATROL", gear_ok, true))
		if label_footer:
			label_footer.text = "URUTAN: 1 LISTRIK -> 3 AKSES | 2 KATROL"
	else:
		_order_bar_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.05, 0.09, 0.15, 0.95), Color(0.24, 0.62, 0.78, 0.9), 2, 22, 10))
		_order_bar_hbox.add_child(_buat_label_simbol("URUTAN :", Color(0.70, 0.86, 0.96, 1.0), 22))
		_order_bar_hbox.add_child(_buat_chip_urutan("BEBAS", Color(0.06, 0.16, 0.24, 0.96), COLOR_CYAN, COLOR_CYAN_TEXT))
		_order_bar_hbox.add_child(_buat_label_simbol("-", COLOR_LOCKED_LINE, 22))
		_order_bar_hbox.add_child(_buat_label_simbol("Kerjakan Pintu 1, 2, dan 3 dari mana saja", Color(0.76, 0.88, 0.96, 1.0), 22))
		if label_footer:
			label_footer.text = "URUTAN: BEBAS"

func _buat_chip_tahap(num: int, nama: String, selesai: bool, terbuka: bool) -> PanelContainer:
	if selesai:
		return _buat_chip_urutan("[OK] %d %s" % [num, nama], Color(0.06, 0.20, 0.12, 0.96), COLOR_GREEN, COLOR_GREEN_TEXT)
	elif terbuka:
		return _buat_chip_urutan("%d %s" % [num, nama], Color(0.06, 0.16, 0.24, 0.96), COLOR_CYAN, COLOR_CYAN_TEXT)
	return _buat_chip_urutan("%d %s" % [num, nama], Color(0.10, 0.11, 0.16, 0.95), COLOR_LOCKED_LINE, COLOR_LOCKED_TEXT)

func _deteksi_kesulitan() -> String:
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		_difficulty = mgr.tingkat_kesulitan
	elif Global.lantai1_kesulitan_aktif != "":
		_difficulty = Global.lantai1_kesulitan_aktif
	else:
		_difficulty = "easy"
	return _difficulty

func open_ui() -> void:
	_deteksi_kesulitan()
	_sync_from_manager()
	visible = true
	_frame_open = Engine.get_process_frames()
	ScoreManager.picu_mulai_waktu_stage("DecompositionTreeUI")
	Global.mainkan_sfx_id("monitor_open", -2.0)
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_diagnosis_done:
		Global.tutorial_ui_diagnosis_done = true
		call_deferred("_jalankan_tutorial_interface")

func _jalankan_tutorial_interface() -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not visible:
		return
	await Global.jalankan_percakapan([
		["Prof. Reza Auditzy", "Layar monitor ini menunjukkan status tiga sistem penggerak pintu otomatis. Selesaikan semuanya hingga hijau agar pintu utama terbuka!"]
	], null, true)

func close_ui() -> void:
	if not visible:
		return
	Global.tandai_popup_ditutup()
	Global.mainkan_ui_sfx("ui_close", -2.0)
	visible = false
	ui_closed.emit()

func _on_dim_overlay_gui_input(event: InputEvent) -> void:
	if not visible or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if main_panel == null or not main_panel.get_global_rect().has_point(event.global_position):
			get_viewport().set_input_as_handled()
			close_ui()

func _input(event: InputEvent) -> void:
	if not visible or not Global.boleh_interaksi():
		return
	if event.is_action_pressed("ui_cancel", false) or Global.apakah_event_tutup_ui_aksi(event, _frame_open):
		get_viewport().set_input_as_handled()
		close_ui()

func _sync_from_manager() -> void:
	_deteksi_kesulitan()
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		refresh_status(mgr.power_fixed, mgr.gear_fixed, mgr.card_scanned)
	else:
		refresh_status(Global.lantai1_power_fixed, Global.lantai1_gear_fixed, Global.lantai1_card_scanned)

func refresh_status(power_ok: bool, gear_ok: bool, card_ok: bool) -> void:
	if not is_node_ready():
		return
	_deteksi_kesulitan()
	var mgr := ElevatorManager.get_manager(self)
	var punya_kartu: bool = mgr.has_keycard if mgr else Global.lantai1_has_keycard
	var all_ok: bool = power_ok and gear_ok and card_ok

	if root_box:
		root_box.texture = TEX_ROOT_GREEN if all_ok else TEX_ROOT_RED
	if root_lamp:
		_atur_warna_lampu_persegi(root_lamp, "green" if all_ok else "red")
	if root_title:
		root_title.text = "PINTU TERBUKA" if all_ok else "PINTU TERKUNCI"
		root_title.add_theme_color_override("font_color", COLOR_GREEN_TEXT if all_ok else Color(1.0, 0.92, 0.72, 1.0))
	if root_sub:
		var selesai_count: int = int(power_ok) + int(gear_ok) + int(card_ok)
		root_sub.text = "%d / 3 AKTIF" % selesai_count
		root_sub.add_theme_color_override("font_color", COLOR_GREEN_TEXT if all_ok else Color(0.80, 0.90, 0.98, 1.0))

	var status_arr := [power_ok, gear_ok, card_ok]
	var ready_arr := [
		not power_ok,
		(not gear_ok) and (_difficulty != "hard" or power_ok),
		(not card_ok) and (_apakah_akses_siap(power_ok, gear_ok)),
	]
	for i in range(_root_progress_segs.size()):
		var seg: Panel = _root_progress_segs[i]
		if status_arr[i]:
			seg.add_theme_stylebox_override("panel", _buat_style_box(COLOR_GREEN, COLOR_GREEN_TEXT, 2))
		elif ready_arr[i]:
			seg.add_theme_stylebox_override("panel", _buat_style_box(Color(0.32, 0.14, 0.14, 0.95), COLOR_RED, 2))
		else:
			seg.add_theme_stylebox_override("panel", _buat_style_box(Color(0.10, 0.13, 0.20, 0.95), COLOR_LOCKED_LINE, 2))

	if line_stem_root:
		line_stem_root.color = COLOR_GREEN if all_ok else COLOR_CYAN
	if line_horiz:
		line_horiz.color = COLOR_GREEN if all_ok else COLOR_CYAN

	_perbarui_cabang(1, power_ok, true, false, power_ok, gear_ok)
	_perbarui_cabang(2, gear_ok, (_difficulty != "hard" or power_ok), false, power_ok, gear_ok)
	_perbarui_cabang(3, card_ok, _apakah_akses_siap(power_ok, gear_ok), punya_kartu, power_ok, gear_ok)
	_perbarui_bar_urutan(power_ok, gear_ok, card_ok)

func _apakah_akses_siap(power_ok: bool, gear_ok: bool) -> bool:
	if _difficulty == "medium":
		return power_ok
	if _difficulty == "hard":
		return power_ok and gear_ok
	return true

func _perbarui_cabang(
	branch_id: int,
	selesai: bool,
	terbuka: bool,
	punya_kartu: bool,
	power_ok: bool,
	_gear_ok: bool
) -> void:
	var ui: Dictionary = _branch_ui.get(branch_id, {})
	if ui.is_empty():
		return

	var box: NinePatchRect = ui["box"]
	var lamp: Panel = ui["lamp"]
	var lbl_title: Label = ui["title"]
	var lbl_room: Label = ui["room"]
	var lbl_status: Label = ui["status"]
	var status_pill: Panel = ui["status_pill"]
	var num_panel: PanelContainer = ui["num_panel"]
	var num_lbl: Label = ui["num_lbl"]
	var card_tag: PanelContainer = ui["card_tag"]
	var line_drop: ColorRect = [line_branch1, line_branch2, line_branch3][branch_id - 1]

	var power_err: bool = (branch_id == 1 and not selesai and Global.lantai1_power_error)

	if box:
		box.texture = TEX_BOX_GREEN if selesai else TEX_BOX_RED
		box.modulate = Color.WHITE if (selesai or terbuka) else Color(0.84, 0.87, 0.93, 0.92)
	if lamp:
		if selesai:
			_atur_warna_lampu_persegi(lamp, "green")
		elif terbuka:
			_atur_warna_lampu_persegi(lamp, "red")
		else:
			_atur_warna_lampu_persegi(lamp, "off")
	if line_drop:
		if selesai:
			line_drop.color = COLOR_GREEN
		elif power_err:
			line_drop.color = COLOR_RED
		elif terbuka:
			line_drop.color = COLOR_CYAN if _difficulty == "hard" else COLOR_RED
		else:
			line_drop.color = COLOR_LOCKED_LINE

	if num_panel and num_lbl:
		if selesai:
			num_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.08, 0.24, 0.14, 0.96), COLOR_GREEN, 2))
			num_lbl.add_theme_color_override("font_color", COLOR_GREEN_TEXT)
		elif not terbuka:
			num_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.12, 0.13, 0.18, 0.95), COLOR_AMBER, 2))
			num_lbl.add_theme_color_override("font_color", COLOR_AMBER_TEXT)
		else:
			num_panel.add_theme_stylebox_override("panel", _buat_style_box(Color(0.07, 0.16, 0.25, 0.96), COLOR_CYAN, 2))
			num_lbl.add_theme_color_override("font_color", COLOR_CYAN_TEXT)

	if card_tag:
		card_tag.visible = (branch_id == 3 and punya_kartu and not selesai)

	var judul_arr := {1: "LISTRIK", 2: "KATROL", 3: "AKSES"}
	if lbl_title:
		lbl_title.text = str(judul_arr.get(branch_id, "SISTEM"))

	if lbl_room:
		if branch_id == 1:
			lbl_room.text = "Pintu 1"
		elif branch_id == 2:
			lbl_room.text = "Pintu 2"
		else:
			if selesai:
				lbl_room.text = "Scanner Kanan"
			elif punya_kartu:
				lbl_room.text = "Scan di Kanan"
			else:
				lbl_room.text = "Pintu 3 + Scanner"

	var status_teks := "BELUM"
	var pill_bg := Color(0.22, 0.07, 0.08, 0.94)
	var pill_border := COLOR_RED
	var pill_text_col := COLOR_RED_TEXT

	if selesai:
		status_teks = "SELESAI"
		pill_bg = Color(0.06, 0.22, 0.12, 0.95)
		pill_border = COLOR_GREEN
		pill_text_col = COLOR_GREEN_TEXT
	elif power_err:
		status_teks = "CEK KABEL"
		pill_bg = Color(0.28, 0.06, 0.07, 0.96)
		pill_border = COLOR_RED
		pill_text_col = COLOR_RED_TEXT
	elif not terbuka:
		if branch_id == 2:
			status_teks = "BUTUH #1"
		elif _difficulty == "medium":
			status_teks = "BUTUH #1"
		else:
			status_teks = "BUTUH #2" if power_ok else "BUTUH #1 & #2"
		pill_bg = Color(0.14, 0.11, 0.06, 0.95)
		pill_border = COLOR_AMBER
		pill_text_col = COLOR_AMBER_TEXT
	elif branch_id == 3 and punya_kartu:
		status_teks = "PINDAI KARTU"
		pill_bg = Color(0.06, 0.18, 0.26, 0.95)
		pill_border = COLOR_CYAN
		pill_text_col = COLOR_CYAN_TEXT
	elif _difficulty == "hard":
		status_teks = "SIAP"
		pill_bg = Color(0.06, 0.18, 0.26, 0.95)
		pill_border = COLOR_CYAN
		pill_text_col = COLOR_CYAN_TEXT

	if status_pill:
		status_pill.add_theme_stylebox_override("panel", _buat_style_box(pill_bg, pill_border, 2))
	if lbl_status:
		lbl_status.text = status_teks
		lbl_status.add_theme_color_override("font_color", pill_text_col)

func dapatkan_hint_spesifik() -> String:
	_deteksi_kesulitan()
	if not Global.lantai1_power_fixed and Global.lantai1_power_error:
		return "Indikator [color=#ff6666]Cabang 1: LISTRIK[/color] masih merah (CEK KABEL)! Masuk kembali ke [color=#ffff77]Pintu 1 (Panel Listrik)[/color], matikan atau lepas kabel yang keliru, lalu samakan warna serta simbolnya sebelum menyalakan sakelar."
	match _difficulty:
		"hard":
			return "Urutan wajib di lorong ini: [color=#ffff77]1. Pusat Listrik (Pintu 1) -> 2. Mesin Katrol (Pintu 2) -> 3. Scan Kartu Akses (Pintu 3 + Scanner)[/color]!"
		"medium":
			return "Aturan lorong ini: [color=#ffff77]Pusat Listrik (Pintu 1)[/color] harus aktif terlebih dahulu sebelum [color=#ffff77]Scanner Kartu Akses[/color] dapat memverifikasi kartu!"
		_:
			return "Selesaikan ketiga tugas di [color=#ffff77]Pintu 1 (Listrik)[/color], [color=#ffff77]Pintu 2 (Katrol)[/color], dan [color=#ffff77]Pintu 3 + Scanner[/color] dengan urutan bebas!"
