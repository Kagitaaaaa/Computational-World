extends CanvasLayer

signal ui_closed
signal algorithm_solved
signal algorithm_failed

const TEX_MC_SHEET: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/mc_mini_4arah.png")
const TEX_ICONS_CMD: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/icon_perintah_sheet.png")
const TEX_BALOK: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/balok_rintangan.png")
const TEX_KUNCI: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/kunci_goal.png")
const TEX_BOARD_FRAME: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_board_frame.png")
const TEX_TILE_EVEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_tile_even.png")
const TEX_TILE_ODD: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_tile_odd.png")
const TEX_SLOT_EMPTY: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_slot_empty.png")
const TEX_SLOT_STEP: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_slot_step.png")
const TEX_SLOT_TURN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_slot_turn.png")
const TEX_SLOT_ACTIVE: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_slot_active.png")
const TEX_SCROLL_TRACK: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_scroll_track.png")
const TEX_SCROLL_GRAB: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/arcade_scroll_grab.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

const CELL_SIZE: float = 64.0
const SLOT_HEIGHT: float = 28.0
const SLOT_GAP: float = 4.0

const COLOR_CYAN := Color(0.28, 0.89, 0.94, 1.0)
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
const DIR_VEC: Dictionary = {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const TURN_LEFT: Dictionary = {"up": "left", "left": "down", "down": "right", "right": "up"}
const TURN_RIGHT: Dictionary = {"up": "right", "right": "down", "down": "left", "left": "up"}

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

@onready var _dim_overlay: ColorRect = $DimOverlay
@onready var _viewport_box: Control = $DimOverlay/CenterContainer/ArcadeViewport
@onready var _counter_label: Label = $DimOverlay/CenterContainer/ArcadeViewport/LeftQueuePanel/CounterBox/CounterLabel
@onready var _queue_scroll: ScrollContainer = $DimOverlay/CenterContainer/ArcadeViewport/LeftQueuePanel/QueueScroll
@onready var _queue_vbox: VBoxContainer = $DimOverlay/CenterContainer/ArcadeViewport/LeftQueuePanel/QueueScroll/QueueList
@onready var _map_clip: Control = $DimOverlay/CenterContainer/ArcadeViewport/RightMapPanel/MapViewport
@onready var _map_world: Control = $DimOverlay/CenterContainer/ArcadeViewport/RightMapPanel/MapViewport/MapWorld
@onready var _btn_zoom_out: Button = $DimOverlay/CenterContainer/ArcadeViewport/RightMapPanel/ZoomBar/BtnZoomOut
@onready var _btn_zoom_in: Button = $DimOverlay/CenterContainer/ArcadeViewport/RightMapPanel/ZoomBar/BtnZoomIn
@onready var _btn_zoom_fit: Button = $DimOverlay/CenterContainer/ArcadeViewport/RightMapPanel/ZoomBar/BtnZoomFit
@onready var _btn_forward: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnForward
@onready var _btn_backward: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnBackward
@onready var _btn_turn_left: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnTurnLeft
@onready var _btn_turn_right: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnTurnRight
@onready var _btn_run: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnRun
@onready var _btn_undo: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnUndo
@onready var _btn_reset: Button = $DimOverlay/CenterContainer/ArcadeViewport/BottomInputPanel/BtnReset

var _slot_rows: Array[Dictionary] = []
var _mc_sprite: TextureRect = null
var _ptr_sprite: TextureRect = null
var _key_sprite: TextureRect = null
var _tween_pan: Tween = null
var _tween_mc: Tween = null

var _tex_mc_dirs: Dictionary = {}
var _tex_ptr_dirs: Dictionary = {}
var _tex_cmd_icons: Dictionary = {}
var _sb_board_frame: StyleBoxTexture = null
var _sb_slot_empty: StyleBoxTexture = null
var _sb_slot_step: StyleBoxTexture = null
var _sb_slot_turn: StyleBoxTexture = null
var _sb_slot_active: StyleBoxTexture = null
var _sb_scroll_track: StyleBoxTexture = null
var _sb_scroll_grab: StyleBoxTexture = null

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	layer = 40
	visible = false
	_siapkan_atlas_aset()
	_siapkan_styles()
	_hubungkan_ui()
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

func _buat_sb_tex(tex: Texture2D, m_h: float = 6.0, m_v: float = 6.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = m_h
	sb.texture_margin_top = m_v
	sb.texture_margin_right = m_h
	sb.texture_margin_bottom = m_v
	sb.content_margin_left = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_bottom = 0.0
	return sb

func _siapkan_styles() -> void:
	_sb_board_frame = _buat_sb_tex(TEX_BOARD_FRAME, 8.0, 8.0)
	_sb_slot_empty = _buat_sb_tex(TEX_SLOT_EMPTY, 5.0, 5.0)
	_sb_slot_step = _buat_sb_tex(TEX_SLOT_STEP, 5.0, 5.0)
	_sb_slot_turn = _buat_sb_tex(TEX_SLOT_TURN, 5.0, 5.0)
	_sb_slot_active = _buat_sb_tex(TEX_SLOT_ACTIVE, 5.0, 5.0)
	_sb_scroll_track = _buat_sb_tex(TEX_SCROLL_TRACK, 4.0, 4.0)
	_sb_scroll_grab = _buat_sb_tex(TEX_SCROLL_GRAB, 4.0, 4.0)

func _hubungkan_ui() -> void:
	if _dim_overlay:
		_dim_overlay.gui_input.connect(_on_dim_overlay_gui_input)
	if _map_clip:
		_map_clip.gui_input.connect(_on_map_gui_input)
	if _queue_scroll:
		var vbar := _queue_scroll.get_v_scroll_bar()
		if vbar:
			vbar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			vbar.add_theme_stylebox_override("scroll", _sb_scroll_track)
			for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
				vbar.add_theme_stylebox_override(st, _sb_scroll_grab)
	if _btn_zoom_out:
		_btn_zoom_out.pressed.connect(func() -> void: _ubah_zoom(-ZOOM_STEP))
	if _btn_zoom_in:
		_btn_zoom_in.pressed.connect(func() -> void: _ubah_zoom(ZOOM_STEP))
	if _btn_zoom_fit:
		_btn_zoom_fit.pressed.connect(_reset_zoom_fit)
	var cmd_btns := {
		_btn_forward: CMD_FORWARD,
		_btn_backward: CMD_BACKWARD,
		_btn_turn_left: CMD_LEFT,
		_btn_turn_right: CMD_RIGHT,
	}
	for btn in cmd_btns.keys():
		if btn:
			(btn as Button).pressed.connect(_on_arrow_pressed.bind(str(cmd_btns[btn])))
	if _btn_run:
		_btn_run.pressed.connect(_on_run_pressed)
	if _btn_undo:
		_btn_undo.pressed.connect(_on_undo_pressed)
	if _btn_reset:
		_btn_reset.pressed.connect(_on_reset_pressed)

func _buat_panel(parent: Node, nama: String, pos: Vector2, sz: Vector2, sb: StyleBox) -> Panel:
	var p := Panel.new()
	if nama != "":
		p.name = nama
	p.position = pos
	p.size = sz
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p

func _buat_sprite_grid(parent: Node, nama: String, tex: Texture2D, pos: Vector2, sz: Vector2, stretch: TextureRect.StretchMode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var tex_rect := TextureRect.new()
	if nama != "":
		tex_rect.name = nama
	tex_rect.texture = tex
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = stretch
	tex_rect.position = pos
	tex_rect.size = sz
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tex_rect)
	return tex_rect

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
		row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_theme_stylebox_override("panel", _sb_slot_empty)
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

	var board_frame := _buat_panel(_map_world, "BoardFrame", Vector2(-4.0, -4.0), bsize + Vector2(8.0, 8.0), _sb_board_frame)
	board_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for r in range(grid_rows):
		for col in range(grid_cols):
			var tile_tex: Texture2D = TEX_TILE_EVEN if (r + col) % 2 == 0 else TEX_TILE_ODD
			_buat_sprite_grid(_map_world, "", tile_tex, Vector2(float(col) * CELL_SIZE, float(r) * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE), TextureRect.STRETCH_SCALE)

	for obs in obstacles:
		_buat_sprite_grid(_map_world, "", TEX_BALOK, _cell_rect(obs).position + Vector2(3.0, 3.0), Vector2(CELL_SIZE - 6.0, CELL_SIZE - 6.0), TextureRect.STRETCH_SCALE)

	var gr := _cell_rect(goal_pos)
	_key_sprite = _buat_sprite_grid(_map_world, "GoalKey", TEX_KUNCI, gr.position + Vector2(5.0, 5.0), Vector2(CELL_SIZE - 10.0, CELL_SIZE - 10.0))
	_key_sprite.pivot_offset = _key_sprite.size * 0.5

	_mc_sprite = _buat_sprite_grid(_map_world, "MiniMC", null, Vector2.ZERO, Vector2(50.0, 59.0))
	_ptr_sprite = _buat_sprite_grid(_map_world, "DirPointer", null, Vector2.ZERO, Vector2(28.0, 18.0))

	_perbarui_posisi_visual_mc(false)

func _hitung_target_posisi_mc(cell: Vector2i) -> Vector2:
	var r := _cell_rect(cell)
	return r.position + Vector2((CELL_SIZE - 50.0) * 0.5, CELL_SIZE - 62.0)

func _hitung_target_posisi_pointer(cell: Vector2i, arah: String) -> Vector2:
	var r := _cell_rect(cell)
	var center := r.position + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5)
	var v := _vektor_arah(arah)
	var ptr_offset := Vector2(float(v.x) * 32.0, float(v.y) * 33.0)
	return center + ptr_offset - Vector2(14.0, 9.0)

func _perbarui_posisi_visual_mc(pakai_tween: bool = false, durasi: float = 0.24) -> void:
	if _mc_sprite == null or _ptr_sprite == null:
		return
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

			var sb_slot: StyleBoxTexture = _sb_slot_active if is_active else (_sb_slot_turn if is_turn else _sb_slot_step)
			panel.add_theme_stylebox_override("panel", sb_slot)

			lbl_num.add_theme_color_override("font_color", COLOR_STEP_ACTIVE if is_active else Color(0.70, 0.88, 0.96, 1.0))
			ic.visible = true
			ic.texture = _tex_cmd_icons.get(int(meta.get("icon_col", 0)), null) as Texture2D
			lbl_cmd.text = str(meta.get("label", cmd))
			lbl_cmd.add_theme_color_override("font_color", COLOR_STEP_ACTIVE if is_active else Color.WHITE)
		else:
			panel.add_theme_stylebox_override("panel", _sb_slot_empty)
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

func _segar_urutan_reset() -> void:
	_counter_override_text = ""
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()

func _on_undo_pressed() -> void:
	if _is_running or _is_solved:
		return
	Global.mainkan_sfx_id("arcade_undo", -2.0)
	if not command_queue.is_empty():
		command_queue.pop_back()
	_segar_urutan_reset()

func _on_reset_pressed() -> void:
	if _is_running or _is_solved:
		return
	Global.mainkan_sfx_id("arcade_undo", -2.0)
	command_queue.clear()
	_segar_urutan_reset()

func _vektor_arah(arah: String) -> Vector2i:
	return DIR_VEC.get(arah, Vector2i(1, 0)) as Vector2i

func _putar_kiri(arah: String) -> String:
	return str(TURN_LEFT.get(arah, "up"))

func _putar_kanan(arah: String) -> String:
	return str(TURN_RIGHT.get(arah, "down"))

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
	if not is_inside_tree() or not _is_open or _ui_session_id != my_session:
		ScoreManager.set_jeda_cutscene(false)
		return

	var gagal := false
	for i in range(command_queue.size()):
		if not is_inside_tree() or not _is_open or _ui_session_id != my_session:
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

		if not is_inside_tree() or not _is_open or _ui_session_id != my_session:
			ScoreManager.set_jeda_cutscene(false)
			return
		if current_pos == goal_pos:
			break

	if not is_inside_tree() or not _is_open or _ui_session_id != my_session:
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
		if is_inside_tree() and _is_open and _ui_session_id == my_session:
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
		if not is_inside_tree() or _ui_session_id != my_session:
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
	if event.is_action_pressed("ui_cancel", false) or Global.apakah_event_tutup_ui_aksi(event, _frame_open):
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

func _simulasikan_antrean(cmds: Array[String]) -> Dictionary:
	var sim_pos: Vector2i = start_pos
	var sim_dir: String = start_dir
	for i in range(cmds.size()):
		var cmd: String = cmds[i]
		if cmd == CMD_LEFT:
			sim_dir = _putar_kiri(sim_dir)
		elif cmd == CMD_RIGHT:
			sim_dir = _putar_kanan(sim_dir)
		elif cmd == CMD_FORWARD or cmd == CMD_BACKWARD:
			var step_vec := _vektor_arah(sim_dir) * (-1 if cmd == CMD_BACKWARD else 1)
			var next_pos := sim_pos + step_vec
			if not _apakah_sel_valid(next_pos):
				return {"pos": sim_pos, "dir": sim_dir, "idx_tabrak": i, "sampai_goal": false}
			sim_pos = next_pos
		if sim_pos == goal_pos:
			return {"pos": sim_pos, "dir": sim_dir, "idx_tabrak": -1, "sampai_goal": true}
	return {"pos": sim_pos, "dir": sim_dir, "idx_tabrak": -1, "sampai_goal": false}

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
		return "Rute terpendek butuh [color=#ffff77]%d langkah[/color] (batas %d). Awali dengan: [color=#ffff77]%s[/color], lalu lanjutkan menuju Kunci Emas!" % [jalur_awal.size(), max_steps, cuplikan]

	var sim: Dictionary = _simulasikan_antrean(command_queue)
	if bool(sim["sampai_goal"]):
		return "Urutan %d langkahmu sudah tepat mencapai Kunci Emas! Langsung tekan tombol [color=#ffff77]> RUN[/color]!" % command_queue.size()

	var sim_pos: Vector2i = sim["pos"]
	var sim_dir: String = str(sim["dir"])
	var idx_tabrak: int = int(sim["idx_tabrak"])

	if idx_tabrak >= 0:
		var cmd_salah: String = _nama_singkat_cmd(command_queue[idx_tabrak])
		var jalur_perbaikan: Array[String] = _cari_jalur_terpendek(sim_pos, sim_dir)
		if not jalur_perbaikan.is_empty() and idx_tabrak + jalur_perbaikan.size() <= max_steps:
			var ambil_b: int = clampi(int(ceil(float(jalur_perbaikan.size()) * 0.6)), 2, 5)
			return "Langkah ke-%d ([color=#ff6666]%s[/color]) menabrak rintangan! Hapus sampai langkah ke-%d, lalu lanjutkan: [color=#ffff77]%s[/color] (sisa %d langkah)." % [
				idx_tabrak + 1, cmd_salah, idx_tabrak, _format_ringkas_perintah(jalur_perbaikan, ambil_b), jalur_perbaikan.size()
			]
		return "Langkah ke-%d ([color=#ff6666]%s[/color]) menabrak dan rutenya terlalu panjang. Tekan RESET lalu mulai dengan: [color=#ffff77]%s[/color] (optimal %d langkah)." % [
			idx_tabrak + 1, cmd_salah, _format_ringkas_perintah(jalur_awal, jumlah_awal_tampil), jalur_awal.size()
		]

	var jalur_lanjut: Array[String] = _cari_jalur_terpendek(sim_pos, sim_dir)
	var sisa_slot: int = max_steps - command_queue.size()
	if not jalur_lanjut.is_empty() and jalur_lanjut.size() <= sisa_slot:
		var ambil_c: int = clampi(int(ceil(float(jalur_lanjut.size()) * 0.6)), 2, 5)
		return "Urutan %d langkahmu aman! Dari posisi sekarang, lanjutkan: [color=#ffff77]%s[/color] (butuh %d langkah lagi dari %d slot tersisa)." % [
			command_queue.size(), _format_ringkas_perintah(jalur_lanjut, ambil_c), jalur_lanjut.size(), sisa_slot
		]

	return "Urutan %d langkahmu terlalu jauh untuk batas %d slot. Tekan RESET lalu mulai dengan: [color=#ffff77]%s[/color] (rute terpendek %d langkah)." % [
		command_queue.size(), max_steps, _format_ringkas_perintah(jalur_awal, jumlah_awal_tampil), jalur_awal.size()
	]
