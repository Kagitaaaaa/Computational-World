extends CanvasLayer

signal ui_closed
signal algorithm_solved
signal algorithm_failed

const TEX_FRAME_GANDA: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/frame_layar_ganda.png")
const TEX_PANAH_SHEET: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/btn_panah_sheet.png")
const TEX_KONTROL_SHEET: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/ui/btn_kontrol_sheet.png")
const TEX_MC_SHEET: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/mc_mini_4arah.png")
const TEX_TILE_GRID: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/tile_lantai_grid.png")
const TEX_BALOK: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/balok_rintangan.png")
const TEX_KUNCI: Texture2D = preload("res://assets/puzzle/puzzle_lantai_4/grid/kunci_goal.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

# Koordinat tepat 5x5 sel di dalam kanvas 1024x576 (selaras 100% dengan frame_layar_ganda.png)
const COL_LEFT_X: Array[float] = [558.0, 625.0, 694.0, 759.0, 823.0]
const COL_WIDTH: Array[float] = [64.0, 66.0, 63.0, 62.0, 61.0]
const ROW_TOP_Y: Array[float] = [108.0, 171.0, 235.0, 302.0, 366.0]
const ROW_HEIGHT: Array[float] = [61.0, 61.0, 64.0, 62.0, 32.0]

const COLOR_CYAN_CRT := Color(0.24, 0.98, 0.98, 1.0)
const COLOR_CYAN_DIM := Color(0.18, 0.82, 0.86, 0.92)
const COLOR_STEP_ACTIVE := Color(1.0, 0.95, 0.35, 1.0)
const COLOR_STEP_ERROR := Color(1.0, 0.36, 0.36, 1.0)
const COLOR_STEP_SUCCESS := Color(0.32, 1.0, 0.56, 1.0)

const CMD_FORWARD := "MOVE FORWARD"
const CMD_BACKWARD := "MOVE BACKWARD"
const CMD_LEFT := "TURN LEFT"
const CMD_RIGHT := "TURN RIGHT"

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
var _is_running: bool = false
var _is_solved: bool = false
var _active_line_idx: int = -1
var _status_override_text: String = ""
var _status_override_color: Color = COLOR_CYAN_CRT

var _viewport_box: Control = null
var _terminal_lines: Array[Label] = []
var _status_label: Label = null
var _grid_items_layer: Control = null
var _mc_sprite: TextureRect = null
var _ptr_sprite: TextureRect = null
var _key_sprite: TextureRect = null
var _obstacle_nodes: Array[Control] = []

var _btn_up: TextureButton = null
var _btn_down: TextureButton = null
var _btn_left: TextureButton = null
var _btn_right: TextureButton = null
var _btn_run: TextureButton = null
var _btn_undo: TextureButton = null
var _btn_reset: TextureButton = null

var _tex_mc_dirs: Dictionary = {}
var _tex_ptr_dirs: Dictionary = {}

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	layer = 40
	visible = false
	_siapkan_atlas_karakter()
	_bangun_ui()
	_reset_ke_posisi_awal()
	_gambar_ulang_grid()
	_perbarui_tampilan_terminal()

func _siapkan_atlas_karakter() -> void:
	# Baris atas mc_mini_4arah.png (y=0..76): 0=down, 1=up, 2=left, 3=right
	# Baris bawah mc_mini_4arah.png (y=76..112): panah 0=down, 1=up, 2=left, 3=right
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

func _buat_atlas_panah(col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = TEX_PANAH_SHEET
	at.region = Rect2(col * 80, row * 76, 80, 76)
	return at

func _buat_atlas_kontrol(col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = TEX_KONTROL_SHEET
	at.region = Rect2(col * 244, row * 80, 244, 80)
	return at

func _bangun_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.name = "DimOverlay"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	dim.add_child(center)

	# Kanvas 1024 x 576 persis sesuai ukuran referensi media_1794324523125_5d9948fe.jpg
	_viewport_box = Control.new()
	_viewport_box.name = "ArcadeViewport"
	_viewport_box.custom_minimum_size = Vector2(1024, 576)
	_viewport_box.size = Vector2(1024, 576)
	_viewport_box.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(_viewport_box)

	# 1. Bingkai CRT Ganda (Kiri & Kanan)
	var frame_rect := TextureRect.new()
	frame_rect.name = "DualCRTFrame"
	frame_rect.texture = TEX_FRAME_GANDA
	frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_rect.position = Vector2.ZERO
	frame_rect.size = Vector2(1024, 576)
	frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport_box.add_child(frame_rect)

	# 2. Layar Terminal Kiri (5 baris instruksi bernomor 01: .. 05:)
	var term_box := Control.new()
	term_box.name = "TerminalLines"
	term_box.position = Vector2(154, 124)
	term_box.size = Vector2(310, 178)
	term_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport_box.add_child(term_box)

	_terminal_lines.clear()
	for i in range(5):
		var lbl := Label.new()
		lbl.name = "Line_%d" % (i + 1)
		lbl.position = Vector2(0, i * 33.0)
		lbl.size = Vector2(310, 32)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FONT_PIXEL)
		lbl.add_theme_font_size_override("font_size", 34)
		lbl.add_theme_color_override("font_color", COLOR_CYAN_CRT)
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.22, 0.28, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		term_box.add_child(lbl)
		_terminal_lines.append(lbl)

	# Label status umpan balik (di bagian atas tengah antar layar saat jalan/berhasil/gagal)
	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.position = Vector2(112, 34)
	_status_label.size = Vector2(800, 34)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_override("font", FONT_PIXEL)
	_status_label.add_theme_font_size_override("font_size", 28)
	_status_label.add_theme_color_override("font_color", COLOR_CYAN_CRT)
	_viewport_box.add_child(_status_label)

	# 3. Empat Tombol Panah di Bawah Layar Kiri ([⬆], [⬇], [⬅], [➡])
	_btn_up = _buat_tombol_panah("BtnUp", Vector2(134, 326), 0, CMD_FORWARD)
	_btn_down = _buat_tombol_panah("BtnDown", Vector2(222, 326), 1, CMD_BACKWARD)
	_btn_left = _buat_tombol_panah("BtnLeft", Vector2(309, 326), 2, CMD_LEFT)
	_btn_right = _buat_tombol_panah("BtnRight", Vector2(396, 326), 3, CMD_RIGHT)

	# 4. Tiga Tombol Kontrol Kapsul di Bawah ([▶ RUN], [↩ UNDO], [↻ RESET])
	_btn_run = _buat_tombol_kontrol("BtnRun", Vector2(127, 443), 0, _on_run_pressed)
	_btn_undo = _buat_tombol_kontrol("BtnUndo", Vector2(391, 443), 1, _on_undo_pressed)
	_btn_reset = _buat_tombol_kontrol("BtnReset", Vector2(654, 443), 2, _on_reset_pressed)

	# 5. Layer Objek Grid Kanan (Balok Rintangan, Kunci Emas, Mini-MC, Panah Arah)
	_grid_items_layer = Control.new()
	_grid_items_layer.name = "GridItemsLayer"
	_grid_items_layer.position = Vector2.ZERO
	_grid_items_layer.size = Vector2(1024, 576)
	_grid_items_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport_box.add_child(_grid_items_layer)

	# Tombol Tutup kecil di pojok kanan atas
	var btn_close := Button.new()
	btn_close.name = "BtnClose"
	btn_close.text = "[ESC] TUTUP"
	btn_close.position = Vector2(888, 28)
	btn_close.size = Vector2(116, 34)
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.add_theme_font_override("font", FONT_PIXEL)
	btn_close.add_theme_font_size_override("font_size", 22)
	btn_close.add_theme_color_override("font_color", COLOR_CYAN_CRT)
	btn_close.pressed.connect(close_ui)
	_viewport_box.add_child(btn_close)

func _buat_tombol_panah(nama: String, pos: Vector2, col_idx: int, cmd: String) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = nama
	btn.position = pos
	btn.size = Vector2(80, 76)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.focus_mode = Control.FOCUS_NONE
	btn.texture_normal = _buat_atlas_panah(col_idx, 0)
	btn.texture_hover = _buat_atlas_panah(col_idx, 1)
	btn.texture_pressed = _buat_atlas_panah(col_idx, 2)
	btn.pressed.connect(_on_arrow_pressed.bind(cmd))
	_viewport_box.add_child(btn)
	return btn

func _buat_tombol_kontrol(nama: String, pos: Vector2, col_idx: int, callback: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.name = nama
	btn.position = pos
	btn.size = Vector2(244, 80)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.focus_mode = Control.FOCUS_NONE
	btn.texture_normal = _buat_atlas_kontrol(col_idx, 0)
	btn.texture_hover = _buat_atlas_kontrol(col_idx, 1)
	btn.texture_pressed = _buat_atlas_kontrol(col_idx, 2)
	btn.pressed.connect(callback)
	_viewport_box.add_child(btn)
	return btn

func konfigurasi_puzzle(data: Dictionary) -> void:
	if data.has("grid_size") and data["grid_size"] is Array and data["grid_size"].size() >= 2:
		grid_cols = int(data["grid_size"][0])
		grid_rows = int(data["grid_size"][1])
	if data.has("start_pos") and data["start_pos"] is Array and data["start_pos"].size() >= 2:
		start_pos = Vector2i(int(data["start_pos"][0]), int(data["start_pos"][1]))
	if data.has("start_dir"):
		start_dir = str(data["start_dir"]).to_lower()
	if data.has("goal_pos") and data["goal_pos"] is Array and data["goal_pos"].size() >= 2:
		goal_pos = Vector2i(int(data["goal_pos"][0]), int(data["goal_pos"][1]))
	if data.has("max_steps"):
		max_steps = maxi(5, int(data["max_steps"]))

	obstacles.clear()
	if data.has("obstacles") and data["obstacles"] is Array:
		for item in data["obstacles"]:
			if item is Array and item.size() >= 2:
				obstacles.append(Vector2i(int(item[0]), int(item[1])))

	command_queue.clear()
	_reset_ke_posisi_awal()
	if is_inside_tree():
		_gambar_ulang_grid()
		_perbarui_tampilan_terminal()

func open_ui() -> void:
	visible = true
	_is_open = true
	Global.mainkan_sfx_id("pc_beep", -2.0)
	_is_running = false
	_active_line_idx = -1
	_status_override_text = ""
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()
	if Global.apakah_lantai_tutorial() and not Global.tutorial_algoritma_arcade_done:
		Global.tutorial_algoritma_arcade_done = true
		call_deferred("_jalankan_tutorial_arcade")


func _jalankan_tutorial_arcade() -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not _is_open:
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		return
	await Global.jalankan_percakapan([
		{"speaker": "Prof. Reza Auditzy", "text": "Kamu lihat karakter mini bergambar dirimu di layar itu? Kamu harus menyusun urutan perintah langkah demi langkah untuk mengarahkannya mengambil Kunci Emas."},
		{"speaker": "Prof. Reza Auditzy", "text": "Perhatikan panah di bawah kaki karaktermu - itu menunjukkan arah kemana karaktermu menghadap saat ini."},
		{"speaker": "Prof. Reza Auditzy", "text": "Dan perhatikan juga angka 0/? di bagian atas yang menunjukkan batas maksimal langkah yang boleh kamu gunakan. Susun langkahmu dengan presisi!"},
		{"speaker": "Prof. Reza Auditzy", "text": "Gunakan tombol panah di kiri bawah untuk menambahkan perintah langkah, lalu tekan tombol hijau untuk menjalankan simulasinya!"},
	], null, true)
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)

func close_ui() -> void:
	if not _is_open:
		return
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_is_open = false
	_is_running = false
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	visible = false
	ui_closed.emit()

func _cell_rect(cell: Vector2i) -> Rect2:
	var cx: int = clampi(cell.x, 0, COL_LEFT_X.size() - 1)
	var cy: int = clampi(cell.y, 0, ROW_TOP_Y.size() - 1)
	return Rect2(COL_LEFT_X[cx], ROW_TOP_Y[cy], COL_WIDTH[cx], ROW_HEIGHT[cy])

func _cell_center(cell: Vector2i) -> Vector2:
	var r := _cell_rect(cell)
	# Untuk baris ke-4 yang lebih pendek di bagian bawah layar CRT, pusatkan secara proporsional
	return r.position + r.size * 0.5

func _gambar_ulang_grid() -> void:
	if _grid_items_layer == null:
		return
	for c in _grid_items_layer.get_children():
		c.queue_free()
	_obstacle_nodes.clear()

	# 1. Pasang balok rintangan (balok_rintangan.png)
	for obs in obstacles:
		var r := _cell_rect(obs)
		var blk := TextureRect.new()
		blk.texture = TEX_BALOK
		blk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		blk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		blk.stretch_mode = TextureRect.STRETCH_SCALE
		blk.position = r.position
		blk.size = Vector2(r.size.x, 62.0 if obs.y < 4 else r.size.y)
		blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid_items_layer.add_child(blk)
		_obstacle_nodes.append(blk)

	# 2. Pasang kunci emas (kunci_goal.png)
	var gr := _cell_rect(goal_pos)
	_key_sprite = TextureRect.new()
	_key_sprite.name = "GoalKey"
	_key_sprite.texture = TEX_KUNCI
	_key_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_key_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_key_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_key_sprite.size = Vector2(70, 70)
	_key_sprite.position = gr.position + (Vector2(gr.size.x, 62.0) - _key_sprite.size) * 0.5
	_key_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_items_layer.add_child(_key_sprite)

	# 3. Pasang Mini-MC (mc_mini_4arah.png)
	_mc_sprite = TextureRect.new()
	_mc_sprite.name = "MiniMC"
	_mc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mc_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mc_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mc_sprite.size = Vector2(64, 76)
	_mc_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_items_layer.add_child(_mc_sprite)

	# 4. Pasang Panah Penunjuk Arah Putih (dir_pointer dari mc_mini_4arah.png)
	_ptr_sprite = TextureRect.new()
	_ptr_sprite.name = "DirPointer"
	_ptr_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ptr_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ptr_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ptr_sprite.size = Vector2(64, 36)
	_ptr_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_items_layer.add_child(_ptr_sprite)

	_perbarui_posisi_visual_mc(false)

func _hitung_target_posisi_mc(cell: Vector2i) -> Vector2:
	var r := _cell_rect(cell)
	# Di referensi (sel 2,2: x=694..757, y=235..299), Mini-MC (64x76) berada tepat di (694, 224)
	return Vector2(r.position.x + (r.size.x - 64.0) * 0.5, r.position.y - 11.0)

func _hitung_target_posisi_pointer(cell: Vector2i, arah: String) -> Vector2:
	var mc_pos := _hitung_target_posisi_mc(cell)
	var center_mc := mc_pos + Vector2(32.0, 43.0)
	var offset := Vector2.ZERO
	match arah:
		"right":
			offset = Vector2(49.0, 0.0)
		"left":
			offset = Vector2(-49.0, 0.0)
		"up":
			offset = Vector2(0.0, -48.0)
		"down":
			offset = Vector2(0.0, 46.0)
	return center_mc + offset - Vector2(32.0, 18.0)

func _perbarui_posisi_visual_mc(pakai_tween: bool = false, durasi: float = 0.24) -> void:
	if _mc_sprite == null or _ptr_sprite == null:
		return
	# Saat diam di posisi awal, gunakan pose menghadap depan (persis gambar referensi!)
	# Saat berjalan menuju atas/kiri/kanan, gunakan frame arah yang sesuai dari mc_mini_4arah.png
	var mc_key: String = "down" if not _is_running else current_dir
	_mc_sprite.texture = _tex_mc_dirs.get(mc_key, _tex_mc_dirs["down"])
	_ptr_sprite.texture = _tex_ptr_dirs.get(current_dir, _tex_ptr_dirs["right"])

	var target_mc := _hitung_target_posisi_mc(current_pos)
	var target_ptr := _hitung_target_posisi_pointer(current_pos, current_dir)

	if pakai_tween and is_inside_tree():
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_mc_sprite, "position", target_mc, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_ptr_sprite, "position", target_ptr, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_mc_sprite.position = target_mc
		_ptr_sprite.position = target_ptr

func _reset_ke_posisi_awal() -> void:
	current_pos = start_pos
	current_dir = start_dir
	if _mc_sprite:
		_mc_sprite.modulate = Color.WHITE
	if _key_sprite:
		_key_sprite.visible = true
		_key_sprite.scale = Vector2.ONE

func _perbarui_tampilan_terminal() -> void:
	if _terminal_lines.is_empty():
		return

	# Hitung window 5 baris agar selalu menampilkan 01: .. 05: atau mengikuti scroll
	var total_cmd := command_queue.size()
	var start_idx := 0
	if _is_running and _active_line_idx >= 0:
		start_idx = maxi(0, _active_line_idx - 2)
		if start_idx + 5 > maxi(5, total_cmd):
			start_idx = maxi(0, maxi(5, total_cmd) - 5)
	else:
		if total_cmd > 5:
			start_idx = total_cmd - 5

	for i in range(5):
		var cmd_idx := start_idx + i
		var line_num := cmd_idx + 1
		var cmd_str: String = command_queue[cmd_idx] if cmd_idx < total_cmd else ""
		var lbl := _terminal_lines[i]
		lbl.text = "%02d: %s" % [line_num, cmd_str] if cmd_str != "" else "%02d:" % line_num

		if _is_running and cmd_idx == _active_line_idx:
			lbl.add_theme_color_override("font_color", COLOR_STEP_ACTIVE)
		elif cmd_str != "":
			lbl.add_theme_color_override("font_color", COLOR_CYAN_CRT)
		else:
			lbl.add_theme_color_override("font_color", COLOR_CYAN_DIM)

	if _status_label:
		if _status_override_text != "":
			_status_label.text = _status_override_text
			_status_label.add_theme_color_override("font_color", _status_override_color)
		else:
			_status_label.text = "SUSUN LANGKAH MENUJU KUNCI (%d/%d LANGKAH)" % [command_queue.size(), max_steps]
			_status_label.add_theme_color_override("font_color", COLOR_CYAN_CRT)

func _on_arrow_pressed(cmd: String) -> void:
	if _is_running or _is_solved:
		return
	if command_queue.size() >= max_steps:
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		_status_override_text = "BATAS MAKSIMAL %d INSTRUKSI TERCAPAI!" % max_steps
		_status_override_color = COLOR_STEP_ERROR
		_perbarui_tampilan_terminal()
		return
	Global.mainkan_sfx_id("arcade_cmd", -2.0, 0.04)
	_status_override_text = ""
	command_queue.append(cmd)
	_perbarui_tampilan_terminal()

func _on_undo_pressed() -> void:
	if _is_running or _is_solved:
		return
	Global.mainkan_sfx_id("arcade_undo", -2.0)
	_status_override_text = ""
	if not command_queue.is_empty():
		command_queue.pop_back()
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()

func _on_reset_pressed() -> void:
	if _is_running or _is_solved:
		return
	Global.mainkan_sfx_id("arcade_undo", -2.0)
	_status_override_text = ""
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
		_status_override_text = "TAMBAHKAN INSTRUKSI PANAH TERLEBIH DAHULU!"
		_status_override_color = COLOR_STEP_ERROR
		_perbarui_tampilan_terminal()
		return

	_is_running = true
	_active_line_idx = -1
	_status_override_text = "MENJALANKAN SIMULASI..."
	_status_override_color = COLOR_STEP_ACTIVE
	_reset_ke_posisi_awal()
	_perbarui_posisi_visual_mc(false)
	_perbarui_tampilan_terminal()

	await get_tree().create_timer(0.22).timeout
	if not _is_open:
		return

	var gagal := false
	for i in range(command_queue.size()):
		if not _is_open:
			return
		_active_line_idx = i
		var cmd: String = command_queue[i]
		_perbarui_tampilan_terminal()

		if cmd == CMD_LEFT:
			current_dir = _putar_kiri(current_dir)
			Global.mainkan_sfx_id("arcade_step", -2.0, 0.05)
			_perbarui_posisi_visual_mc(true, 0.22)
			await get_tree().create_timer(0.30).timeout
		elif cmd == CMD_RIGHT:
			current_dir = _putar_kanan(current_dir)
			Global.mainkan_sfx_id("arcade_step", -2.0, 0.05)
			_perbarui_posisi_visual_mc(true, 0.22)
			await get_tree().create_timer(0.30).timeout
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
			_perbarui_posisi_visual_mc(true, 0.28)
			await get_tree().create_timer(0.34).timeout

		if current_pos == goal_pos:
			break

	if not _is_open:
		return

	if not gagal and current_pos == goal_pos:
		_is_solved = true
		_is_running = false
		Global.mainkan_sfx_id("arcade_win", 0.0)
		_status_override_text = "SIMULASI BERHASIL! KUNCI DITEMUKAN!"
		_status_override_color = COLOR_STEP_SUCCESS
		_perbarui_tampilan_terminal()
		if _key_sprite:
			var tw := create_tween()
			tw.tween_property(_key_sprite, "scale", Vector2(1.25, 1.25), 0.18)
			tw.tween_property(_key_sprite, "modulate:a", 0.0, 0.22)
		algorithm_solved.emit()
		await get_tree().create_timer(0.95).timeout
		if _is_open:
			close_ui()
	else:
		_is_running = false
		_active_line_idx = -1
		if gagal:
			_status_override_text = "MENABRAK RINTANGAN / BATAS ARENA! COBA LAGI."
		else:
			_status_override_text = "BELUM MENCAPAI KUNCI EMAS! PERBAIKI INSTRUKSI."
		_status_override_color = COLOR_STEP_ERROR
		_perbarui_tampilan_terminal()
		if not gagal:
			Global.mainkan_sfx_id("answer_wrong", -1.0)
		algorithm_failed.emit()
		await get_tree().create_timer(0.75).timeout
		if _is_open and not _is_running:
			_reset_ke_posisi_awal()
			_perbarui_posisi_visual_mc(true, 0.22)

func _animasi_tabrakan(arah_tabrak: Vector2i) -> void:
	if _mc_sprite == null:
		return
	var pos_asal := _mc_sprite.position
	var dorong := Vector2(arah_tabrak.x * 14.0, arah_tabrak.y * 14.0)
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
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_ui()
		return
	if _is_running or _is_solved:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				get_viewport().set_input_as_handled()
				_on_arrow_pressed(CMD_FORWARD)
			KEY_DOWN, KEY_S:
				get_viewport().set_input_as_handled()
				_on_arrow_pressed(CMD_BACKWARD)
			KEY_LEFT, KEY_A:
				get_viewport().set_input_as_handled()
				_on_arrow_pressed(CMD_LEFT)
			KEY_RIGHT, KEY_D:
				get_viewport().set_input_as_handled()
				_on_arrow_pressed(CMD_RIGHT)
			KEY_BACKSPACE:
				get_viewport().set_input_as_handled()
				_on_undo_pressed()
			KEY_R:
				get_viewport().set_input_as_handled()
				_on_reset_pressed()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_viewport().set_input_as_handled()
				_on_run_pressed()

