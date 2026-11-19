extends CanvasLayer

signal ui_closed
signal algorithm_solved
signal algorithm_failed

const TEX_MC_SHEET: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/mc_mini_4arah.png")
const TEX_ICONS_CMD: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/icon_perintah_sheet.png")
const TEX_TILE_GRID: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/tile_lantai_grid.png")
const TEX_BALOK: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/balok_rintangan.png")
const TEX_KUNCI: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/kunci_goal.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

const CELL_SIZE: float = 64.0
const SLOT_HEIGHT: float = 28.0
const SLOT_GAP: float = 4.0

const COLOR_CYAN := Color(0.28, 0.89, 0.94, 1.0)
const COLOR_CYAN_SOFT := Color(0.18, 0.56, 0.68, 1.0)
const COLOR_BG_BEZEL := Color(0.07, 0.10, 0.17, 1.0)
const COLOR_BG_PANEL := Color(0.04, 0.07, 0.13, 1.0)
const COLOR_BG_MAP := Color(0.03, 0.06, 0.12, 1.0)
const COLOR_SLOT_EMPTY := Color(0.05, 0.09, 0.15, 1.0)
const COLOR_SLOT_STEP := Color(0.07, 0.16, 0.27, 1.0)
const COLOR_SLOT_TURN := Color(0.14, 0.12, 0.28, 1.0)
const COLOR_STEP_ACTIVE := Color(1.0, 0.92, 0.36, 1.0)
const COLOR_STEP_ERROR := Color(1.0, 0.36, 0.36, 1.0)
const COLOR_STEP_SUCCESS := Color(0.32, 1.0, 0.56, 1.0)

const CMD_FORWARD := "MOVE FORWARD"
const CMD_BACKWARD := "MOVE BACKWARD"
const CMD_LEFT := "TURN LEFT"
const CMD_RIGHT := "TURN RIGHT"

const CMD_META: Dictionary = {
	CMD_FORWARD: {"label": "MAJU", "icon_col": 0, "is_turn": false},
	CMD_BACKWARD: {"label": "MUNDUR", "icon_col": 1, "is_turn": false},
	CMD_LEFT: {"label": "P. KIRI", "icon_col": 2, "is_turn": true},
	CMD_RIGHT: {"label": "P. KANAN", "icon_col": 3, "is_turn": true},
}

const ZOOM_STEP: float = 0.18
const MAX_ZOOM: float = 2.20

var grid_cols: int = 5
var grid_rows: int = 5
var start_pos: Vector2i = Vector2i(2, 2)
var start_dir: String = "right"
var goal_pos: Vector2i = Vector2i(4, 0)
var obstacles: Array[Vector2i] = [
	Vector2i(2, 0),
	Vector2i(0, 2),
	Vector2i(3, 3)
]
var max_steps: int = 12

var command_queue: Array[String] = []
var current_pos: Vector2i = Vector2i(2, 2)
var current_dir: String = "right"

var _is_open: bool = false
var _frame_open: int = -10
var _is_running: bool = false
var _is_solved: bool = false
var _ui_session_id: int = 0
var _active_line_idx: int = -1
var _counter_override_text: String = ""
var _counter_override_color: Color = COLOR_CYAN

var _fit_zoom: float = 1.0
var _zoom_scale: float = 1.0
var _pan_offset: Vector2 = Vector2.ZERO
var _is_dragging_map: bool = false

var _viewport_box: Control = null
var _counter_label: Label = null
var _queue_scroll: ScrollContainer = null
var _queue_vbox: VBoxContainer = null
var _slot_rows: Array[Dictionary] = []

var _map_clip: Control = null
var _map_world: Control = null
var _mc_sprite: TextureRect = null
var _ptr_sprite: TextureRect = null
var _key_sprite: TextureRect = null
var _tween_pan: Tween = null
var _tween_mc: Tween = null

var _btn_forward: Button = null
var _btn_backward: Button = null
var _btn_turn_left: Button = null
var _btn_turn_right: Button = null
var _btn_run: Button = null
var _btn_undo: Button = null
var _btn_reset: Button = null

var _tex_mc_dirs: Dictionary = {}
var _tex_ptr_dirs: Dictionary = {}
var _tex_cmd_icons: Dictionary = {}

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	layer = 40
	visible = false
	_siapkan_atlas_aset()
	_bangun_ui()
	_bangun_slot_urutan()
	_reset_ke_posisi_awal()
	_gambar_ulang_grid()
	_reset_zoom_fit()
	_perbarui_tampilan_terminal()

func _siapkan_atlas_aset() -> void:
	var arah_keys: Array[String] = ["down", "up", "left", "right"]
	for i in range(4):
		var k: String = arah_keys[i]
		var at_mc := AtlasTexture.new()
		at_mc.atlas = TEX_MC_SHEET
		at_mc.region = Rect2(i * 64, 0, 64, 76)
		_tex_mc_dirs[k] = at_mc

		var at_ptr := AtlasTexture.new()
		at_ptr.atlas = TEX_MC_SHEET
		at_ptr.region = Rect2(i * 64, 76, 64, 36)
		_tex_ptr_dirs[k] = at_ptr

	for col in range(4):
		var at_cmd := AtlasTexture.new()
		at_cmd.atlas = TEX_ICONS_CMD
		at_cmd.region = Rect2(col * 48, 0, 48, 48)
		_tex_cmd_icons[col] = at_cmd

func _buat_panel_style(bg: Color, border: Color, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	return sb

func _terapkan_style_tombol(btn: Button, normal_bg: Color, hover_bg: Color, press_bg: Color, border_col: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _buat_panel_style(normal_bg, border_col, 2))
	btn.add_theme_stylebox_override("hover", _buat_panel_style(hover_bg, border_col.lightened(0.18), 2))
	btn.add_theme_stylebox_override("pressed", _buat_panel_style(press_bg, border_col, 2))
	btn.add_theme_stylebox_override("disabled", _buat_panel_style(normal_bg.darkened(0.4), border_col.darkened(0.4), 2))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _bangun_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.name = "DimOverlay"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_overlay_gui_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	dim.add_child(center)

	# Kanvas 1040x616 tanpa header judul dan tanpa tombol keluar (tutup via Esc)
	_viewport_box = Control.new()
	_viewport_box.name = "ArcadeViewport"
	_viewport_box.custom_minimum_size = Vector2(1040, 616)
	_viewport_box.size = Vector2(1040, 616)
	_viewport_box.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(_viewport_box)

	var outer_frame := Panel.new()
	outer_frame.name = "OuterBezel"
	outer_frame.position = Vector2(8, 8)
	outer_frame.size = Vector2(1024, 600)
	outer_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_frame.add_theme_stylebox_override("panel", _buat_panel_style(COLOR_BG_BEZEL, COLOR_CYAN, 2))
	_viewport_box.add_child(outer_frame)

	# 1. Panel Kiri: Khusus Output Urutan Langkah (x = 22..304, y = 22..486)
	var left_panel := Panel.new()
	left_panel.name = "LeftQueuePanel"
	left_panel.position = Vector2(22, 22)
	left_panel.size = Vector2(282, 464)
	left_panel.add_theme_stylebox_override("panel", _buat_panel_style(COLOR_BG_PANEL, COLOR_CYAN_SOFT, 2))
	_viewport_box.add_child(left_panel)

	var counter_box := Panel.new()
	counter_box.name = "CounterBox"
	counter_box.position = Vector2(12, 10)
	counter_box.size = Vector2(258, 32)
	counter_box.add_theme_stylebox_override("panel", _buat_panel_style(Color(0.06, 0.14, 0.23, 1.0), COLOR_CYAN, 2))
	left_panel.add_child(counter_box)

	_counter_label = Label.new()
	_counter_label.name = "CounterLabel"
	_counter_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_counter_label.add_theme_font_override("font", FONT_PIXEL)
	_counter_label.add_theme_font_size_override("font_size", 26)
	_counter_label.add_theme_color_override("font_color", COLOR_CYAN)
	counter_box.add_child(_counter_label)

	_queue_scroll = ScrollContainer.new()
	_queue_scroll.name = "QueueScroll"
	_queue_scroll.position = Vector2(12, 50)
	_queue_scroll.size = Vector2(258, 404)
	_queue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_panel.add_child(_queue_scroll)

	_queue_vbox = VBoxContainer.new()
	_queue_vbox.name = "QueueList"
	_queue_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue_vbox.add_theme_constant_override("separation", int(SLOT_GAP))
	_queue_scroll.add_child(_queue_vbox)

	# 2. Panel Kanan: Visual Labirin Dinamis + Zoomable (x = 316..1018, y = 22..486)
	var right_frame := Panel.new()
	right_frame.name = "RightMapPanel"
	right_frame.position = Vector2(316, 22)
	right_frame.size = Vector2(702, 464)
	right_frame.add_theme_stylebox_override("panel", _buat_panel_style(COLOR_BG_MAP, COLOR_CYAN, 2))
	_viewport_box.add_child(right_frame)

	_map_clip = Control.new()
	_map_clip.name = "MapViewport"
	_map_clip.position = Vector2(2, 2)
	_map_clip.size = Vector2(698, 460)
	_map_clip.clip_contents = true
	_map_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_clip.gui_input.connect(_on_map_gui_input)
	right_frame.add_child(_map_clip)

	_map_world = Control.new()
	_map_world.name = "MapWorld"
	_map_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_clip.add_child(_map_world)

	# Kontrol zoom minimal di pojok kanan bawah panel labirin (-, +, 1:1)
	var zoom_row := HBoxContainer.new()
	zoom_row.name = "ZoomBar"
	zoom_row.position = Vector2(580, 424)
	zoom_row.size = Vector2(110, 30)
	zoom_row.add_theme_constant_override("separation", 4)
	right_frame.add_child(zoom_row)

	_buat_tombol_zoom(zoom_row, "BtnZoomOut", "-", func() -> void: _ubah_zoom(-ZOOM_STEP))
	_buat_tombol_zoom(zoom_row, "BtnZoomIn", "+", func() -> void: _ubah_zoom(ZOOM_STEP))
	_buat_tombol_zoom(zoom_row, "BtnZoomFit", "1:1", _reset_zoom_fit)

	# 3. Bar Bawah Full: Input Pergerakan & Tombol Kontrol (x = 22..1018, y = 498..598)
	var bottom_panel := Panel.new()
	bottom_panel.name = "BottomInputPanel"
	bottom_panel.position = Vector2(22, 498)
	bottom_panel.size = Vector2(996, 100)
	bottom_panel.add_theme_stylebox_override("panel", _buat_panel_style(Color(0.05, 0.09, 0.15, 1.0), COLOR_CYAN, 2))
	_viewport_box.add_child(bottom_panel)

	_btn_forward = _buat_tombol_perintah(bottom_panel, "BtnForward", Vector2(14, 10), CMD_FORWARD, Color(0.09, 0.30, 0.45), Color(0.14, 0.42, 0.62), Color(0.28, 0.89, 0.94))
	_btn_backward = _buat_tombol_perintah(bottom_panel, "BtnBackward", Vector2(174, 10), CMD_BACKWARD, Color(0.09, 0.30, 0.45), Color(0.14, 0.42, 0.62), Color(0.28, 0.89, 0.94))
	_btn_turn_left = _buat_tombol_perintah(bottom_panel, "BtnTurnLeft", Vector2(334, 10), CMD_LEFT, Color(0.21, 0.19, 0.43), Color(0.30, 0.27, 0.58), Color(0.61, 0.57, 1.0))
	_btn_turn_right = _buat_tombol_perintah(bottom_panel, "BtnTurnRight", Vector2(494, 10), CMD_RIGHT, Color(0.21, 0.19, 0.43), Color(0.30, 0.27, 0.58), Color(0.61, 0.57, 1.0))

	var div := ColorRect.new()
	div.position = Vector2(658, 12)
	div.size = Vector2(3, 76)
	div.color = Color(0.18, 0.37, 0.50, 1.0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(div)

	_btn_run = _buat_tombol_aksi(bottom_panel, "BtnRun", "> RUN", Vector2(676, 10), Vector2(306, 36), Color(0.08, 0.56, 0.34), Color(0.12, 0.68, 0.42), Color(0.38, 1.0, 0.66), _on_run_pressed)
	_btn_undo = _buat_tombol_aksi(bottom_panel, "BtnUndo", "<- UNDO", Vector2(676, 53), Vector2(148, 37), Color(0.10, 0.37, 0.74), Color(0.15, 0.47, 0.86), Color(0.43, 0.73, 1.0), _on_undo_pressed)
	_btn_reset = _buat_tombol_aksi(bottom_panel, "BtnReset", "O RESET", Vector2(834, 53), Vector2(148, 37), Color(0.72, 0.42, 0.07), Color(0.84, 0.52, 0.12), Color(1.0, 0.78, 0.34), _on_reset_pressed)

func _buat_tombol_zoom(parent: HBoxContainer, nama: String, teks: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.name = nama
	btn.text = teks
	btn.custom_minimum_size = Vector2(34, 30)
	btn.add_theme_font_override("font", FONT_PIXEL)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color(0.86, 0.97, 1.0))
	_terapkan_style_tombol(btn, Color(0.06, 0.14, 0.23, 0.92), Color(0.12, 0.26, 0.40, 0.95), Color(0.04, 0.10, 0.18, 0.95), COLOR_CYAN_SOFT)
	btn.pressed.connect(cb)
	parent.add_child(btn)

func _buat_tombol_perintah(parent: Control, nama: String, pos: Vector2, cmd: String, bg_norm: Color, bg_hov: Color, border_col: Color) -> Button:
	var meta: Dictionary = CMD_META.get(cmd, {})
	var btn := Button.new()
	btn.name = nama
	btn.position = pos
	btn.size = Vector2(148, 80)
	_terapkan_style_tombol(btn, bg_norm, bg_hov, bg_norm.darkened(0.25), border_col)
	btn.pressed.connect(_on_arrow_pressed.bind(cmd))
	parent.add_child(btn)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vbox)

	var ic := TextureRect.new()
	ic.texture = _tex_cmd_icons.get(int(meta.get("icon_col", 0)), null) as Texture2D
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ic.custom_minimum_size = Vector2(30, 30)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(ic)

	var lbl := Label.new()
	lbl.text = str(meta.get("label", cmd))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_PIXEL)
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lbl)
	return btn

func _buat_tombol_aksi(parent: Control, nama: String, teks: String, pos: Vector2, sz: Vector2, bg_norm: Color, bg_hov: Color, border_col: Color, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = nama
	btn.text = teks
	btn.position = pos
	btn.size = sz
	btn.add_theme_font_override("font", FONT_PIXEL)
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", Color.WHITE)
	_terapkan_style_tombol(btn, bg_norm, bg_hov, bg_norm.darkened(0.25), border_col)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn

func _bangun_slot_urutan() -> void:
	if _queue_vbox == null:
		return
	for c in _queue_vbox.get_children():
		c.queue_free()
	_slot_rows.clear()

	for i in range(max_steps):
		var row := PanelContainer.new()
		row.name = "Slot_%02d" % (i + 1)
		row.custom_minimum_size = Vector2(246, SLOT_HEIGHT)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_stylebox_override("panel", _buat_panel_style(COLOR_SLOT_EMPTY, Color(0.13, 0.23, 0.34, 1.0), 1))
		_queue_vbox.add_child(row)

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		row.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
		margin.add_child(hbox)

		var lbl_num := Label.new()
		lbl_num.text = "%02d" % (i + 1)
		lbl_num.custom_minimum_size = Vector2(26, 0)
		lbl_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_num.add_theme_font_override("font", FONT_PIXEL)
		lbl_num.add_theme_font_size_override("font_size", 21)
		lbl_num.add_theme_color_override("font_color", Color(0.35, 0.50, 0.65, 1.0))
		hbox.add_child(lbl_num)

		var ic := TextureRect.new()
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ic.custom_minimum_size = Vector2(18, 18)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.visible = false
		hbox.add_child(ic)

		var lbl_cmd := Label.new()
		lbl_cmd.text = ""
		lbl_cmd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_cmd.add_theme_font_override("font", FONT_PIXEL)
		lbl_cmd.add_theme_font_size_override("font_size", 22)
		lbl_cmd.add_theme_color_override("font_color", Color.WHITE)
		hbox.add_child(lbl_cmd)

		_slot_rows.append({
			"panel": row,
			"num": lbl_num,
			"icon": ic,
			"label": lbl_cmd,
		})

func konfigurasi_puzzle(data: Dictionary) -> void:
	if data.has("grid_size") and data["grid_size"] is Array and data["grid_size"].size() >= 2:
		grid_cols = maxi(3, int(data["grid_size"][0]))
		grid_rows = maxi(3, int(data["grid_size"][1]))
	if data.has("start_pos") and data["start_pos"] is Array and data["start_pos"].size() >= 2:
		start_pos = Vector2i(int(data["start_pos"][0]), int(data["start_pos"][1]))
	if data.has("start_dir"):
		start_dir = str(data["start_dir"]).to_lower()
	if data.has("goal_pos") and data["goal_pos"] is Array and data["goal_pos"].size() >= 2:
		goal_pos = Vector2i(int(data["goal_pos"][0]), int(data["goal_pos"][1]))
	if data.has("max_steps"):
		max_steps = maxi(4, int(data["max_steps"]))

	obstacles.clear()
	if data.has("obstacles") and data["obstacles"] is Array:
		for item in data["obstacles"]:
			if item is Array and item.size() >= 2:
				obstacles.append(Vector2i(int(item[0]), int(item[1])))

	command_queue.clear()
	_ui_session_id += 1
	_is_running = false
	_is_solved = false
	_counter_override_text = ""
	_reset_ke_posisi_awal()
	if is_inside_tree():
		_bangun_slot_urutan()
		_gambar_ulang_grid()
		_reset_zoom_fit()
		_perbarui_tampilan_terminal()

func open_ui() -> void:
	_ui_session_id += 1
	visible = true
	_is_open = true
	_frame_open = Engine.get_process_frames()
	ScoreManager.picu_mulai_waktu_stage("ArcadeUI")
	Global.mainkan_sfx_id("pc_beep", -2.0)
	_is_running = false
	_active_line_idx = -1
	_counter_override_text = ""
	_reset_ke_posisi_awal()
	_gambar_ulang_grid()
	_reset_zoom_fit()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()
	if Global.apakah_lantai_tutorial() and not Global.tutorial_algoritma_arcade_done:
		Global.tutorial_algoritma_arcade_done = true
		call_deferred("_jalankan_tutorial_arcade")

func _jalankan_tutorial_arcade() -> void:
	if not is_inside_tree():
		return
	var my_session: int = _ui_session_id
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not _is_open or _ui_session_id != my_session:
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		return
	await Global.jalankan_percakapan([
		{"speaker": "Prof. Reza Auditzy", "text": "Kamu lihat karakter mini di layar labirin sebelah kanan itu? Susun urutan langkah untuk mengarahkannya mengambil Kunci Emas."},
		{"speaker": "Prof. Reza Auditzy", "text": "Panah kuning di sisi karakter menunjukkan arah hadapnya saat ini, dan petanya bisa kamu zoom dengan scroll mouse atau Ctrl +/-."},
		{"speaker": "Prof. Reza Auditzy", "text": "Urutan perintah serta batas maksimal langkahmu tampil rapi di panel kiri."},
		{"speaker": "Prof. Reza Auditzy", "text": "Gunakan tombol di bagian bawah (MAJU, MUNDUR, P. KIRI, P. KANAN), lalu tekan RUN untuk menjalankan simulasinya!"},
	], null, true)
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)

func close_ui() -> void:
	if not _is_open:
		return
	_ui_session_id += 1
	Global.tandai_popup_ditutup()
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_is_open = false
	_is_running = false
	_is_dragging_map = false
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	visible = false
	ui_closed.emit()

func _on_dim_overlay_gui_input(event: InputEvent) -> void:
	if not _is_open or _is_dragging_map or _is_running or _is_solved:
		return
	if Global.apakah_dialog_aktif() or Global.sedang_cutscene or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _viewport_box == null or not _viewport_box.get_global_rect().has_point(event.global_position):
			get_viewport().set_input_as_handled()
			close_ui()

func _board_pixel_size() -> Vector2:
	return Vector2(float(grid_cols) * CELL_SIZE, float(grid_rows) * CELL_SIZE)

func _cell_rect(cell: Vector2i) -> Rect2:
	var cx: int = clampi(cell.x, 0, grid_cols - 1)
	var cy: int = clampi(cell.y, 0, grid_rows - 1)
	return Rect2(float(cx) * CELL_SIZE, float(cy) * CELL_SIZE, CELL_SIZE, CELL_SIZE)

func _gambar_ulang_grid() -> void:
	if _map_world == null:
		return
	for c in _map_world.get_children():
		c.queue_free()

	var bsize: Vector2 = _board_pixel_size()
	_map_world.size = bsize

	var board_frame := Panel.new()
	board_frame.name = "BoardFrame"
	board_frame.position = Vector2(-4.0, -4.0)
	board_frame.size = bsize + Vector2(8.0, 8.0)
	board_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_frame.add_theme_stylebox_override("panel", _buat_panel_style(Color(0.04, 0.09, 0.17, 1.0), COLOR_CYAN, 2))
	_map_world.add_child(board_frame)

	for r in range(grid_rows):
		for col in range(grid_cols):
			var tile := Panel.new()
			tile.position = Vector2(float(col) * CELL_SIZE, float(r) * CELL_SIZE)
			tile.size = Vector2(CELL_SIZE, CELL_SIZE)
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var col_bg := Color(0.06, 0.17, 0.28, 1.0) if (r + col) % 2 == 0 else Color(0.05, 0.14, 0.24, 1.0)
			tile.add_theme_stylebox_override("panel", _buat_panel_style(col_bg, Color(0.18, 0.50, 0.66, 1.0), 1))
			_map_world.add_child(tile)

	for obs in obstacles:
		var r := _cell_rect(obs)
		var blk := TextureRect.new()
		blk.texture = TEX_BALOK
		blk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		blk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		blk.stretch_mode = TextureRect.STRETCH_SCALE
		blk.position = r.position + Vector2(3.0, 3.0)
		blk.size = Vector2(CELL_SIZE - 6.0, CELL_SIZE - 6.0)
		blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_world.add_child(blk)

	var gr := _cell_rect(goal_pos)
	_key_sprite = TextureRect.new()
	_key_sprite.name = "GoalKey"
	_key_sprite.texture = TEX_KUNCI
	_key_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_key_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_key_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_key_sprite.size = Vector2(CELL_SIZE - 10.0, CELL_SIZE - 10.0)
	_key_sprite.position = gr.position + Vector2(5.0, 5.0)
	_key_sprite.pivot_offset = _key_sprite.size * 0.5
	_key_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_world.add_child(_key_sprite)

	_mc_sprite = TextureRect.new()
	_mc_sprite.name = "MiniMC"
	_mc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mc_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mc_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mc_sprite.size = Vector2(50.0, 59.0)
	_mc_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_world.add_child(_mc_sprite)

	_ptr_sprite = TextureRect.new()
	_ptr_sprite.name = "DirPointer"
	_ptr_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ptr_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ptr_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ptr_sprite.size = Vector2(28.0, 18.0)
	_ptr_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_world.add_child(_ptr_sprite)

	_perbarui_posisi_visual_mc(false)

func _hitung_target_posisi_mc(cell: Vector2i) -> Vector2:
	var r := _cell_rect(cell)
	return r.position + Vector2((CELL_SIZE - 50.0) * 0.5, CELL_SIZE - 62.0)

func _hitung_target_posisi_pointer(cell: Vector2i, arah: String) -> Vector2:
	var r := _cell_rect(cell)
	var center := r.position + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5)
	var v := _vektor_arah(arah)
	var offset := Vector2(float(v.x) * 32.0, float(v.y) * 33.0)
	return center + offset - Vector2(14.0, 9.0)

func _perbarui_posisi_visual_mc(pakai_tween: bool = false, durasi: float = 0.24) -> void:
	if _mc_sprite == null or _ptr_sprite == null:
		return
	# Selalu tampilkan sprite 4 arah sesuai arah hadap MC sebenarnya (termasuk saat diam)
	_mc_sprite.texture = _tex_mc_dirs.get(current_dir, _tex_mc_dirs["down"]) as Texture2D
	_ptr_sprite.texture = _tex_ptr_dirs.get(current_dir, _tex_ptr_dirs["right"]) as Texture2D

	var target_mc := _hitung_target_posisi_mc(current_pos)
	var target_ptr := _hitung_target_posisi_pointer(current_pos, current_dir)

	if pakai_tween and is_inside_tree():
		if _tween_mc and _tween_mc.is_running():
			_tween_mc.kill()
		_tween_mc = create_tween().set_parallel(true)
		_tween_mc.tween_property(_mc_sprite, "position", target_mc, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween_mc.tween_property(_ptr_sprite, "position", target_ptr, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if _zoom_scale > _fit_zoom + 0.05:
			_pusatkan_kamera_ke_mc(durasi)
	else:
		_mc_sprite.position = target_mc
		_ptr_sprite.position = target_ptr

func _reset_zoom_fit() -> void:
	if _map_clip == null or _map_world == null:
		return
	var avail := _map_clip.size - Vector2(44.0, 44.0)
	var bsize := _board_pixel_size()
	_fit_zoom = clampf(minf(avail.x / maxf(1.0, bsize.x), avail.y / maxf(1.0, bsize.y)), 0.45, 1.45)
	_zoom_scale = _fit_zoom
	_pan_offset = Vector2.ZERO
	_terapkan_transform_map(0.0)

func _ubah_zoom(delta: float, pivot_local: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if _map_clip == null or _map_world == null:
		return
	var min_z: float = minf(0.45, _fit_zoom * 0.75)
	var old_zoom: float = _zoom_scale
	var new_zoom: float = clampf(old_zoom + delta, min_z, MAX_ZOOM)
	if is_equal_approx(old_zoom, new_zoom):
		return

	if pivot_local.x < 0.0:
		pivot_local = _map_clip.size * 0.5

	var world_pt: Vector2 = (pivot_local - _map_world.position) / maxf(0.01, old_zoom)
	_zoom_scale = new_zoom
	var desired_pos: Vector2 = pivot_local - world_pt * _zoom_scale
	var centered_pos: Vector2 = (_map_clip.size - _board_pixel_size() * _zoom_scale) * 0.5
	_pan_offset = desired_pos - centered_pos
	_terapkan_transform_map(0.08)

func _pusatkan_kamera_ke_mc(durasi: float = 0.22) -> void:
	if _map_clip == null:
		return
	var scaled_board: Vector2 = _board_pixel_size() * _zoom_scale
	var centered_pos: Vector2 = (_map_clip.size - scaled_board) * 0.5
	var mc_local: Vector2 = _cell_rect(current_pos).get_center()
	var desired_pos: Vector2 = (_map_clip.size * 0.5) - mc_local * _zoom_scale
	_pan_offset = desired_pos - centered_pos
	_terapkan_transform_map(durasi)

func _terapkan_transform_map(durasi: float = 0.0) -> void:
	if _map_clip == null or _map_world == null:
		return
	var scaled_board: Vector2 = _board_pixel_size() * _zoom_scale
	var view_size: Vector2 = _map_clip.size
	var centered_pos: Vector2 = (view_size - scaled_board) * 0.5

	var max_pan_x: float = maxf(0.0, (scaled_board.x - view_size.x) * 0.5 + 32.0)
	var max_pan_y: float = maxf(0.0, (scaled_board.y - view_size.y) * 0.5 + 32.0)
	_pan_offset.x = clampf(_pan_offset.x, -max_pan_x, max_pan_x) if scaled_board.x > view_size.x - 24.0 else 0.0
	_pan_offset.y = clampf(_pan_offset.y, -max_pan_y, max_pan_y) if scaled_board.y > view_size.y - 24.0 else 0.0

	var target_pos: Vector2 = centered_pos + _pan_offset
	if durasi > 0.0 and is_inside_tree():
		if _tween_pan and _tween_pan.is_running():
			_tween_pan.kill()
		_tween_pan = create_tween().set_parallel(true)
		_tween_pan.tween_property(_map_world, "scale", Vector2(_zoom_scale, _zoom_scale), durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween_pan.tween_property(_map_world, "position", target_pos, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_map_world.scale = Vector2(_zoom_scale, _zoom_scale)
		_map_world.position = target_pos

func _on_map_gui_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			get_viewport().set_input_as_handled()
			_ubah_zoom(ZOOM_STEP, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			get_viewport().set_input_as_handled()
			_ubah_zoom(-ZOOM_STEP, mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging_map = mb.pressed
			if mb.pressed:
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _is_dragging_map:
		var mm := event as InputEventMouseMotion
		_pan_offset += mm.relative
		_terapkan_transform_map(0.0)
		get_viewport().set_input_as_handled()

func _reset_ke_posisi_awal() -> void:
	current_pos = start_pos
	current_dir = start_dir
	if _mc_sprite:
		_mc_sprite.modulate = Color.WHITE
	if _key_sprite:
		_key_sprite.visible = true
		_key_sprite.scale = Vector2.ONE
		_key_sprite.modulate.a = 1.0

func _perbarui_tampilan_terminal() -> void:
	var total_cmd: int = command_queue.size()
	for i in range(_slot_rows.size()):
		var slot: Dictionary = _slot_rows[i]
		var panel := slot["panel"] as PanelContainer
		var lbl_num := slot["num"] as Label
		var ic := slot["icon"] as TextureRect
		var lbl_cmd := slot["label"] as Label

		if i < total_cmd:
			var cmd: String = command_queue[i]
			var meta: Dictionary = CMD_META.get(cmd, {})
			var is_active: bool = (_is_running and i == _active_line_idx)
			var is_turn: bool = bool(meta.get("is_turn", false))

			var bg_col: Color = Color(0.28, 0.24, 0.07, 1.0) if is_active else (COLOR_SLOT_TURN if is_turn else COLOR_SLOT_STEP)
			var bdr_col: Color = COLOR_STEP_ACTIVE if is_active else (Color(0.61, 0.57, 1.0, 1.0) if is_turn else COLOR_CYAN)
			panel.add_theme_stylebox_override("panel", _buat_panel_style(bg_col, bdr_col, 2 if is_active else 1))

			lbl_num.add_theme_color_override("font_color", COLOR_STEP_ACTIVE if is_active else Color(0.70, 0.88, 0.96, 1.0))
			ic.visible = true
			ic.texture = _tex_cmd_icons.get(int(meta.get("icon_col", 0)), null) as Texture2D
			lbl_cmd.text = str(meta.get("label", cmd))
			lbl_cmd.add_theme_color_override("font_color", COLOR_STEP_ACTIVE if is_active else Color.WHITE)
		else:
			panel.add_theme_stylebox_override("panel", _buat_panel_style(COLOR_SLOT_EMPTY, Color(0.13, 0.23, 0.34, 1.0), 1))
			lbl_num.add_theme_color_override("font_color", Color(0.32, 0.46, 0.60, 1.0))
			ic.visible = false
			lbl_cmd.text = ""

	if _queue_scroll and not _slot_rows.is_empty():
		var target_idx: int = _active_line_idx if (_is_running and _active_line_idx >= 0) else maxi(0, total_cmd - 1)
		if target_idx < _slot_rows.size():
			var target_y: int = int(float(target_idx) * (SLOT_HEIGHT + SLOT_GAP))
			var view_h: int = int(_queue_scroll.size.y)
			if target_y < _queue_scroll.scroll_vertical:
				_queue_scroll.scroll_vertical = target_y
			elif target_y + int(SLOT_HEIGHT) > _queue_scroll.scroll_vertical + view_h:
				_queue_scroll.scroll_vertical = maxi(0, target_y + int(SLOT_HEIGHT) - view_h + 6)

	if _counter_label:
		if _counter_override_text != "":
			_counter_label.text = _counter_override_text
			_counter_label.add_theme_color_override("font_color", _counter_override_color)
		else:
			_counter_label.text = "%02d / %02d" % [total_cmd, max_steps]
			_counter_label.add_theme_color_override("font_color", COLOR_CYAN)

func _on_arrow_pressed(cmd: String) -> void:
	if _is_running or _is_solved:
		return
	if command_queue.size() >= max_steps:
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		_counter_override_text = "PENUH (%02d/%02d)" % [command_queue.size(), max_steps]
		_counter_override_color = COLOR_STEP_ERROR
		_perbarui_tampilan_terminal()
		return
	Global.mainkan_sfx_id("arcade_cmd", -2.0, 0.04)
	_counter_override_text = ""
	command_queue.append(cmd)
	_perbarui_tampilan_terminal()

func _on_undo_pressed() -> void:
	if _is_running or _is_solved:
		return
	Global.mainkan_sfx_id("arcade_undo", -2.0)
	_counter_override_text = ""
	if not command_queue.is_empty():
		command_queue.pop_back()
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()

func _on_reset_pressed() -> void:
	if _is_running or _is_solved:
		return
	Global.mainkan_sfx_id("arcade_undo", -2.0)
	_counter_override_text = ""
	command_queue.clear()
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()

func _vektor_arah(arah: String) -> Vector2i:
	match arah:
		"up":
			return Vector2i(0, -1)
		"down":
			return Vector2i(0, 1)
		"left":
			return Vector2i(-1, 0)
		"right":
			return Vector2i(1, 0)
	return Vector2i(1, 0)

func _putar_kiri(arah: String) -> String:
	match arah:
		"up":
			return "left"
		"left":
			return "down"
		"down":
			return "right"
		"right":
			return "up"
	return "up"

func _putar_kanan(arah: String) -> String:
	match arah:
		"up":
			return "right"
		"right":
			return "down"
		"down":
			return "left"
		"left":
			return "up"
	return "down"

func _apakah_sel_valid(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= grid_cols or cell.y < 0 or cell.y >= grid_rows:
		return false
	if obstacles.has(cell):
		return false
	return true

func _on_run_pressed() -> void:
	if _is_running or _is_solved:
		return
	if command_queue.is_empty():
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		_counter_override_text = "KOSONG!"
		_counter_override_color = COLOR_STEP_ERROR
		_perbarui_tampilan_terminal()
		return

	var my_session: int = _ui_session_id
	_is_running = true
	ScoreManager.set_jeda_cutscene(true)
	_active_line_idx = -1
	_counter_override_text = "BERJALAN..."
	_counter_override_color = COLOR_STEP_ACTIVE
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()

	await get_tree().create_timer(0.20).timeout
	if not _is_open or _ui_session_id != my_session:
		ScoreManager.set_jeda_cutscene(false)
		return

	var gagal := false
	for i in range(command_queue.size()):
		if not _is_open or _ui_session_id != my_session:
			ScoreManager.set_jeda_cutscene(false)
			return
		_active_line_idx = i
		var cmd: String = command_queue[i]
		_perbarui_tampilan_terminal()

		if cmd == CMD_LEFT:
			current_dir = _putar_kiri(current_dir)
			Global.mainkan_sfx_id("arcade_step", -2.0, 0.05)
			_perbarui_posisi_visual_mc(true, 0.20)
			await get_tree().create_timer(0.26).timeout
		elif cmd == CMD_RIGHT:
			current_dir = _putar_kanan(current_dir)
			Global.mainkan_sfx_id("arcade_step", -2.0, 0.05)
			_perbarui_posisi_visual_mc(true, 0.20)
			await get_tree().create_timer(0.26).timeout
		elif cmd == CMD_FORWARD or cmd == CMD_BACKWARD:
			var step_vec := _vektor_arah(current_dir)
			if cmd == CMD_BACKWARD:
				step_vec = -step_vec
			var next_pos := current_pos + step_vec
			if not _apakah_sel_valid(next_pos):
				gagal = true
				Global.mainkan_sfx_id("arcade_bump", 0.0)
				Global.guncang_kamera_aktif(0.24, 6.5)
				await _animasi_tabrakan(step_vec)
				break
			current_pos = next_pos
			Global.mainkan_sfx_id("arcade_step", -2.0, 0.05)
			_perbarui_posisi_visual_mc(true, 0.24)
			await get_tree().create_timer(0.30).timeout

		if not _is_open or _ui_session_id != my_session:
			ScoreManager.set_jeda_cutscene(false)
			return
		if current_pos == goal_pos:
			break

	if not _is_open or _ui_session_id != my_session:
		ScoreManager.set_jeda_cutscene(false)
		return

	if not gagal and current_pos == goal_pos:
		_is_solved = true
		_is_running = false
		Global.mainkan_sfx_id("arcade_win", 0.0)
		_counter_override_text = "BERHASIL!"
		_counter_override_color = COLOR_STEP_SUCCESS
		_perbarui_tampilan_terminal()
		if _key_sprite:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(_key_sprite, "scale", Vector2(1.25, 1.25), 0.18)
			tw.tween_property(_key_sprite, "modulate:a", 0.0, 0.22)
		algorithm_solved.emit()
		await get_tree().create_timer(0.95).timeout
		if _is_open and _ui_session_id == my_session:
			close_ui()
	else:
		_is_running = false
		_active_line_idx = -1
		_counter_override_text = "NABRAK!" if gagal else "BELUM SAMPAI!"
		_counter_override_color = COLOR_STEP_ERROR
		_perbarui_tampilan_terminal()
		if not gagal:
			Global.mainkan_sfx_id("answer_wrong", -1.0)
		algorithm_failed.emit()
		await get_tree().create_timer(0.70).timeout
		if _ui_session_id != my_session:
			return
		ScoreManager.set_jeda_cutscene(false)
		if _is_open and not _is_running and _ui_session_id == my_session:
			_reset_ke_posisi_awal()
			_perbarui_posisi_visual_mc(true, 0.22)

func _animasi_tabrakan(arah_tabrak: Vector2i) -> void:
	if _mc_sprite == null:
		return
	var pos_asal := _mc_sprite.position
	var dorong := Vector2(float(arah_tabrak.x) * 14.0, float(arah_tabrak.y) * 14.0)
	_mc_sprite.modulate = COLOR_STEP_ERROR
	var tw := create_tween()
	tw.tween_property(_mc_sprite, "position", pos_asal + dorong, 0.10)
	tw.tween_property(_mc_sprite, "position", pos_asal - dorong * 0.4, 0.08)
	tw.tween_property(_mc_sprite, "position", pos_asal, 0.08)
	await tw.finished
	if _mc_sprite:
		_mc_sprite.modulate = Color.WHITE

func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if Global.apakah_dialog_aktif() or Global.sedang_cutscene or not Global.boleh_interaksi():
		return
	if event.is_action_pressed("ui_cancel", false) or (event.is_action_pressed("action", false) and Engine.get_process_frames() > _frame_open):
		get_viewport().set_input_as_handled()
		close_ui()
		return

	if event is InputEventKey and event.pressed:
		var ek := event as InputEventKey
		if ek.ctrl_pressed:
			if ek.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
				get_viewport().set_input_as_handled()
				_ubah_zoom(ZOOM_STEP)
				return
			elif ek.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
				get_viewport().set_input_as_handled()
				_ubah_zoom(-ZOOM_STEP)
				return
			elif ek.keycode in [KEY_0, KEY_KP_0]:
				get_viewport().set_input_as_handled()
				_reset_zoom_fit()
				return

	if _is_running or _is_solved:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ek2 := event as InputEventKey
		if ek2.ctrl_pressed:
			return
		if event.is_action_pressed("move_up", false) or ek2.keycode == KEY_UP:
			get_viewport().set_input_as_handled()
			_on_arrow_pressed(CMD_FORWARD)
		elif event.is_action_pressed("move_down", false) or ek2.keycode == KEY_DOWN:
			get_viewport().set_input_as_handled()
			_on_arrow_pressed(CMD_BACKWARD)
		elif event.is_action_pressed("move_left", false) or ek2.keycode == KEY_LEFT:
			get_viewport().set_input_as_handled()
			_on_arrow_pressed(CMD_LEFT)
		elif event.is_action_pressed("move_right", false) or ek2.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_on_arrow_pressed(CMD_RIGHT)
		elif ek2.keycode == KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			_on_undo_pressed()
		elif ek2.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_on_reset_pressed()
		elif ek2.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			_on_run_pressed()

func _nama_singkat_cmd(cmd: String) -> String:
	var meta: Dictionary = CMD_META.get(cmd, {})
	return str(meta.get("label", cmd))

func _format_ringkas_perintah(cmds: Array[String], jumlah_ambil: int) -> String:
	var batas: int = mini(cmds.size(), maxi(1, jumlah_ambil))
	var bagian: Array[String] = []
	var i: int = 0
	while i < batas:
		var cmd: String = cmds[i]
		var ulang: int = 1
		while i + ulang < batas and cmds[i + ulang] == cmd:
			ulang += 1
		var lbl: String = _nama_singkat_cmd(cmd)
		if ulang > 1:
			bagian.append("%s (%dx)" % [lbl, ulang])
		else:
			bagian.append(lbl)
		i += ulang
	return " -> ".join(bagian)

func _cari_jalur_terpendek(awal_pos: Vector2i, awal_dir: String) -> Array[String]:
	if awal_pos == goal_pos:
		return []
	var kunci_awal: String = "%d,%d,%s" % [awal_pos.x, awal_pos.y, awal_dir]
	var antrian: Array[Dictionary] = [{"pos": awal_pos, "dir": awal_dir, "kunci": kunci_awal}]
	var visited: Dictionary = {kunci_awal: true}
	var parent_map: Dictionary = {}
	var head: int = 0
	var kunci_tujuan: String = ""

	while head < antrian.size():
		var cur: Dictionary = antrian[head]
		head += 1
		var p: Vector2i = cur["pos"]
		var d: String = str(cur["dir"])
		var k_cur: String = str(cur["kunci"])

		var kandidat: Array[Dictionary] = [
			{"cmd": CMD_FORWARD, "pos": p + _vektor_arah(d), "dir": d, "cek_sel": true},
			{"cmd": CMD_BACKWARD, "pos": p - _vektor_arah(d), "dir": d, "cek_sel": true},
			{"cmd": CMD_LEFT, "pos": p, "dir": _putar_kiri(d), "cek_sel": false},
			{"cmd": CMD_RIGHT, "pos": p, "dir": _putar_kanan(d), "cek_sel": false}
		]
		for cand in kandidat:
			var np: Vector2i = cand["pos"]
			if bool(cand["cek_sel"]) and not _apakah_sel_valid(np):
				continue
			var nd: String = str(cand["dir"])
			var nk: String = "%d,%d,%s" % [np.x, np.y, nd]
			if visited.has(nk):
				continue
			visited[nk] = true
			parent_map[nk] = {"prev": k_cur, "cmd": str(cand["cmd"])}
			if np == goal_pos:
				kunci_tujuan = nk
				break
			antrian.append({"pos": np, "dir": nd, "kunci": nk})
		if kunci_tujuan != "":
			break

	if kunci_tujuan == "":
		return []
	var hasil: Array[String] = []
	var jejak: String = kunci_tujuan
	while jejak != kunci_awal and parent_map.has(jejak):
		var info: Dictionary = parent_map[jejak]
		hasil.append(str(info["cmd"]))
		jejak = str(info["prev"])
	hasil.reverse()
	return hasil

func dapatkan_hint_spesifik() -> String:
	if _is_solved:
		return "Simulasi arcade sudah berhasil! Tutup layar ini lalu bicara dengan petugas keamanan di sebelah kanan."

	var jalur_awal: Array[String] = _cari_jalur_terpendek(start_pos, start_dir)
	if jalur_awal.is_empty():
		return "Amati arah hadap karakter mini dan cari jalur bebas balok rintangan menuju Kunci Emas."

	var jumlah_awal_tampil: int = clampi(int(ceil(float(jalur_awal.size()) * 0.55)), 2, 5)
	if jalur_awal.size() <= 3:
		jumlah_awal_tampil = maxi(1, jalur_awal.size() - 1)

	if command_queue.is_empty():
		var cuplikan: String = _format_ringkas_perintah(jalur_awal, jumlah_awal_tampil)
		return "Rute terpendek butuh [color=#ffff77]%d langkah[/color] (batas %d). Awali dengan: [color=#ffff77]%s[/color], lalu lanjutkan menuju Kunci Emas!" % [
			jalur_awal.size(),
			max_steps,
			cuplikan
		]

	# Simulasikan urutan perintah pemain saat ini
	var sim_pos: Vector2i = start_pos
	var sim_dir: String = start_dir
	var idx_tabrak: int = -1
	var sampai_goal: bool = false
	for i in range(command_queue.size()):
		var cmd: String = command_queue[i]
		if cmd == CMD_LEFT:
			sim_dir = _putar_kiri(sim_dir)
		elif cmd == CMD_RIGHT:
			sim_dir = _putar_kanan(sim_dir)
		elif cmd == CMD_FORWARD or cmd == CMD_BACKWARD:
			var step_vec := _vektor_arah(sim_dir)
			if cmd == CMD_BACKWARD:
				step_vec = -step_vec
			var next_pos := sim_pos + step_vec
			if not _apakah_sel_valid(next_pos):
				idx_tabrak = i
				break
			sim_pos = next_pos
		if sim_pos == goal_pos:
			sampai_goal = true
			break

	if sampai_goal:
		return "Urutan %d langkahmu sudah tepat mencapai Kunci Emas! Langsung tekan tombol [color=#ffff77]> RUN[/color]!" % command_queue.size()

	if idx_tabrak >= 0:
		var cmd_salah: String = _nama_singkat_cmd(command_queue[idx_tabrak])
		var jalur_perbaikan: Array[String] = _cari_jalur_terpendek(sim_pos, sim_dir)
		if not jalur_perbaikan.is_empty() and idx_tabrak + jalur_perbaikan.size() <= max_steps:
			var ambil_b: int = clampi(int(ceil(float(jalur_perbaikan.size()) * 0.6)), 2, 5)
			var teks_b: String = _format_ringkas_perintah(jalur_perbaikan, ambil_b)
			return "Langkah ke-%d ([color=#ff6666]%s[/color]) menabrak rintangan! Hapus sampai langkah ke-%d, lalu lanjutkan: [color=#ffff77]%s[/color] (sisa %d langkah)." % [
				idx_tabrak + 1,
				cmd_salah,
				idx_tabrak,
				teks_b,
				jalur_perbaikan.size()
			]
		var cuplikan_reset: String = _format_ringkas_perintah(jalur_awal, jumlah_awal_tampil)
		return "Langkah ke-%d ([color=#ff6666]%s[/color]) menabrak dan rutenya terlalu panjang. Tekan RESET lalu mulai dengan: [color=#ffff77]%s[/color] (optimal %d langkah)." % [
			idx_tabrak + 1,
			cmd_salah,
			cuplikan_reset,
			jalur_awal.size()
		]

	var jalur_lanjut: Array[String] = _cari_jalur_terpendek(sim_pos, sim_dir)
	var sisa_slot: int = max_steps - command_queue.size()
	if not jalur_lanjut.is_empty() and jalur_lanjut.size() <= sisa_slot:
		var ambil_c: int = clampi(int(ceil(float(jalur_lanjut.size()) * 0.6)), 2, 5)
		var teks_c: String = _format_ringkas_perintah(jalur_lanjut, ambil_c)
		return "Urutan %d langkahmu aman! Dari posisi sekarang, lanjutkan: [color=#ffff77]%s[/color] (butuh %d langkah lagi dari %d slot tersisa)." % [
			command_queue.size(),
			teks_c,
			jalur_lanjut.size(),
			sisa_slot
		]

	var cuplikan_ulang: String = _format_ringkas_perintah(jalur_awal, jumlah_awal_tampil)
	return "Urutan %d langkahmu terlalu jauh untuk batas %d slot. Tekan RESET lalu mulai dengan: [color=#ffff77]%s[/color] (rute terpendek %d langkah)." % [
		command_queue.size(),
		max_steps,
		cuplikan_ulang,
		jalur_awal.size()
	]
