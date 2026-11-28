extends CanvasLayer

signal puzzle_completed
signal ui_closed

const PATH_DATA_PUZZLE := "res://resources/puzzle_data/lantai_1_dekomposisi.json"
const DATA_PUZZLE_RES: JSON = preload(PATH_DATA_PUZZLE)

const TEX_LED_OFF: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/fusebox/led_off.png")
const TEX_LED_ON: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/fusebox/led_on.png")
const TEX_LED_WARN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/fusebox/led_warn.png")
const TEX_BREAKER_OFF: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/fusebox/breaker_off.png")
const TEX_BREAKER_ON: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/fusebox/breaker_on.png")

const WIRE_TEXTURES: Dictionary = {
	"merah": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_merah.png"),
	"biru": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_biru.png"),
	"kuning": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_kuning.png"),
	"ungu": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_ungu.png"),
	"hijau": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_hijau.png")
}

const WIRE_BLANK_TEXTURES: Dictionary = {
	"merah": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_merah_blank.png"),
	"biru": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_biru_blank.png"),
	"kuning": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_kuning_blank.png"),
	"ungu": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_ungu_blank.png"),
	"hijau": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/wire_end_hijau_blank.png")
}

const SYMBOL_TEXTURES: Dictionary = {
	"segitiga": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/symbol_segitiga.png"),
	"silang": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/symbol_silang.png"),
	"lingkaran": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/symbol_lingkaran.png"),
	"bintang": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/symbol_bintang.png"),
	"wajik": preload("res://assets/puzzle/puzzle_lantai_1/fusebox/symbol_wajik.png")
}

const SYMBOL_LABELS: Dictionary = {
	"bintang": "BINTANG",
	"silang": "SILANG",
	"lingkaran": "LINGKARAN",
	"segitiga": "SEGITIGA",
	"wajik": "WAJIK"
}

const DIFFICULTY_LAYOUTS: Dictionary = {
	"tutorial": {
		"left": ["merah", "biru"],
		"right": ["merah", "biru"],
		"y_centers": [150.0, 290.0]
	},
	"easy": {
		"left": ["kuning", "biru", "merah"],
		"right": ["merah", "biru", "kuning"],
		"y_centers": [92.0, 220.0, 348.0]
	},
	"medium": {
		"left": ["kuning", "biru", "merah", "ungu"],
		"right": ["merah", "biru", "kuning", "ungu"],
		"y_centers": [74.0, 172.0, 270.0, 368.0]
	},
	"hard": {
		"left": [
			{"color": "merah", "symbol": "bintang"},
			{"color": "biru", "symbol": "segitiga"},
			{"color": "merah", "symbol": "silang"},
			{"color": "biru", "symbol": "wajik"},
			{"color": "merah", "symbol": "lingkaran"}
		],
		"right": [
			{"color": "biru", "symbol": "wajik"},
			{"color": "merah", "symbol": "lingkaran"},
			{"color": "merah", "symbol": "bintang"},
			{"color": "biru", "symbol": "segitiga"},
			{"color": "merah", "symbol": "silang"}
		],
		"y_centers": [62.0, 141.0, 220.0, 299.0, 378.0]
	}
}

const WIRE_COLORS: Dictionary = {
	"merah": {
		"main": Color(0.84, 0.19, 0.17, 1.0),
		"light": Color(0.98, 0.45, 0.36, 1.0),
		"outline": Color(0.22, 0.05, 0.06, 1.0)
	},
	"biru": {
		"main": Color(0.17, 0.33, 0.89, 1.0),
		"light": Color(0.45, 0.62, 1.0, 1.0),
		"outline": Color(0.06, 0.10, 0.32, 1.0)
	},
	"kuning": {
		"main": Color(0.94, 0.78, 0.16, 1.0),
		"light": Color(1.0, 0.94, 0.55, 1.0),
		"outline": Color(0.32, 0.24, 0.04, 1.0)
	},
	"ungu": {
		"main": Color(0.85, 0.25, 0.85, 1.0),
		"light": Color(0.98, 0.58, 0.98, 1.0),
		"outline": Color(0.28, 0.06, 0.30, 1.0)
	},
	"hijau": {
		"main": Color(0.16, 0.80, 0.58, 1.0),
		"light": Color(0.54, 0.98, 0.82, 1.0),
		"outline": Color(0.04, 0.26, 0.18, 1.0)
	}
}

@export_enum("tutorial", "easy", "medium", "hard") var difficulty: String = "easy"

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var main_panel: Control = $MainPanel
@onready var board: Control = $MainPanel/FuseboxBoard
@onready var wire_canvas: Control = $MainPanel/FuseboxBoard/WireCanvas
@onready var breaker_btn: TextureButton = $MainPanel/FuseboxBoard/BreakerButton
@onready var breaker_led: TextureRect = $MainPanel/FuseboxBoard/LedBreaker
@onready var label_header: Label = $MainPanel/TitlePlate/LabelHeader
@onready var label_status: Label = $MainPanel/LabelStatus

var _left_items: Array[Dictionary] = []
var _right_items: Array[Dictionary] = []
var _pakai_simbol_khusus: bool = false
var _left_tips: Array[Vector2] = []
var _right_tips: Array[Vector2] = []
var _leds_left: Array[TextureRect] = []
var _leds_right: Array[TextureRect] = []
var _terms_left: Array[TextureRect] = []
var _terms_right: Array[TextureRect] = []
var _dynamic_container: Control = null
var _active_layout_id: String = ""

var _wire_pairs: Dictionary = {} # int left_idx -> int right_idx
var breaker_on: bool = false
var _power_error: bool = false
var _closing_after_win: bool = false
var _panel_base_x: float = 0.0
var _tween_shake: Tween = null

var _active_side: String = ""
var _active_index: int = -1
var _active_color: String = ""
var _active_key: String = ""
var _is_dragging: bool = false
var _mouse_board_pos: Vector2 = Vector2.ZERO
var _frame_open: int = -10

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	if main_panel:
		_panel_base_x = main_panel.position.x
	if dim_overlay and not dim_overlay.gui_input.is_connected(_on_dim_overlay_gui_input):
		dim_overlay.gui_input.connect(_on_dim_overlay_gui_input)
	for child_name in [
		"LedLeft0", "LedLeft1", "LedLeft2",
		"LedRight0", "LedRight1", "LedRight2",
		"TermLeft0", "TermLeft1", "TermLeft2",
		"TermRight0", "TermRight1", "TermRight2"
	]:
		var n := board.get_node_or_null(child_name) as CanvasItem
		if n:
			n.visible = false

	_dynamic_container = Control.new()
	_dynamic_container.name = "DynamicTerminals"
	_dynamic_container.size = board.size
	_dynamic_container.mouse_filter = Control.MOUSE_FILTER_PASS
	board.add_child(_dynamic_container)
	board.move_child(_dynamic_container, wire_canvas.get_index())

	if breaker_btn and not breaker_btn.pressed.is_connected(_on_breaker_pressed):
		breaker_btn.pressed.connect(_on_breaker_pressed)
	if wire_canvas and not wire_canvas.draw.is_connected(_on_wire_canvas_draw):
		wire_canvas.draw.connect(_on_wire_canvas_draw)

	_bangun_terminal_sesuai_kesulitan()

func set_difficulty(diff_baru: String) -> void:
	var key := diff_baru.to_lower()
	if not DIFFICULTY_LAYOUTS.has(key):
		key = "easy"
	var perlu_rebuild := (difficulty != key or _terms_left.is_empty())
	if not perlu_rebuild and Global.lantai1_kesulitan_aktif == key and Global.lantai1_fusebox_layout.is_empty():
		perlu_rebuild = true
	if perlu_rebuild:
		difficulty = key
		if is_node_ready():
			_bangun_terminal_sesuai_kesulitan()

func _normalisasi_item_kabel(entry: Variant) -> Dictionary:
	var warna: String = "merah"
	var simbol: String = ""
	if entry is Dictionary:
		var d: Dictionary = entry
		warna = str(d.get("color", "merah")).to_lower()
		simbol = str(d.get("symbol", "")).to_lower()
	else:
		warna = str(entry).to_lower()
	if not WIRE_COLORS.has(warna):
		warna = "merah"
	var kunci: String = "%s:%s" % [warna, simbol] if simbol != "" else warna
	var nama_simbol: String = str(SYMBOL_LABELS.get(simbol, simbol.to_upper()))
	var label_tampil: String = "%s [%s]" % [warna.to_upper(), nama_simbol] if simbol != "" else warna.to_upper()
	return {
		"key": kunci,
		"color": warna,
		"symbol": simbol,
		"symbol_label": nama_simbol,
		"label": label_tampil
	}

func _ambil_konfig_kabel() -> Dictionary:
	if Global.lantai1_kesulitan_aktif == difficulty and not Global.lantai1_fusebox_layout.is_empty():
		return Global.lantai1_fusebox_layout
	var daftar: Array = Global.muat_data_json_subgrup(PATH_DATA_PUZZLE, DATA_PUZZLE_RES, "fusebox", difficulty)
	var terpilih: Dictionary = {}
	if not daftar.is_empty():
		terpilih = Global.pilih_variasi_acak("lantai1_fusebox_" + difficulty, daftar)
	else:
		terpilih = (DIFFICULTY_LAYOUTS.get(difficulty, DIFFICULTY_LAYOUTS["easy"]) as Dictionary).duplicate(true)
	if Global.lantai1_kesulitan_aktif == difficulty:
		Global.lantai1_fusebox_layout = terpilih.duplicate(true)
	return terpilih

func _buat_overlay_simbol(simbol: String, sisi: String) -> TextureRect:
	var overlay := TextureRect.new()
	overlay.name = "SymbolOverlay"
	overlay.texture = SYMBOL_TEXTURES.get(simbol, SYMBOL_TEXTURES["bintang"]) as Texture2D
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay.flip_h = (sisi == "right")
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(80.0, 32.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return overlay

func _bangun_terminal_sesuai_kesulitan() -> void:
	if _dynamic_container == null:
		return
	for c in _dynamic_container.get_children():
		c.queue_free()

	_leds_left.clear()
	_leds_right.clear()
	_terms_left.clear()
	_terms_right.clear()
	_left_tips.clear()
	_right_tips.clear()
	_left_items.clear()
	_right_items.clear()
	_wire_pairs.clear()
	_pakai_simbol_khusus = false

	var cfg: Dictionary = _ambil_konfig_kabel()
	_active_layout_id = str(cfg.get("id", difficulty))
	for entry in cfg["left"]:
		var item := _normalisasi_item_kabel(entry)
		_left_items.append(item)
		if str(item["symbol"]) != "":
			_pakai_simbol_khusus = true
	for entry in cfg["right"]:
		var item := _normalisasi_item_kabel(entry)
		_right_items.append(item)
		if str(item["symbol"]) != "":
			_pakai_simbol_khusus = true

	var y_list: Array = cfg["y_centers"]
	var total: int = mini(y_list.size(), mini(_left_items.size(), _right_items.size()))

	for i in range(total):
		var yc: float = float(y_list[i])
		var item_l: Dictionary = _left_items[i]
		var item_r: Dictionary = _right_items[i]
		var col_l: String = str(item_l["color"])
		var col_r: String = str(item_r["color"])
		var sym_l: String = str(item_l["symbol"])
		var sym_r: String = str(item_r["symbol"])

		var led_l := TextureRect.new()
		led_l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		led_l.texture = TEX_LED_OFF
		led_l.position = Vector2(16, yc - 36)
		led_l.size = Vector2(32, 20)
		led_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dynamic_container.add_child(led_l)
		_leds_left.append(led_l)

		var led_r := TextureRect.new()
		led_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		led_r.texture = TEX_LED_OFF
		led_r.position = Vector2(492, yc - 36)
		led_r.size = Vector2(32, 20)
		led_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dynamic_container.add_child(led_r)
		_leds_right.append(led_r)

		var term_l := TextureRect.new()
		term_l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		term_l.texture = WIRE_BLANK_TEXTURES[col_l] if sym_l != "" else WIRE_TEXTURES[col_l]
		term_l.position = Vector2(8, yc - 16)
		term_l.size = Vector2(80, 32)
		term_l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: int = i
		term_l.gui_input.connect(func(ev: InputEvent): _on_terminal_gui_input(ev, "left", idx))
		if sym_l != "":
			term_l.add_child(_buat_overlay_simbol(sym_l, "left"))
		_dynamic_container.add_child(term_l)
		_terms_left.append(term_l)
		_left_tips.append(Vector2(84, yc))

		var term_r := TextureRect.new()
		term_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		term_r.texture = WIRE_BLANK_TEXTURES[col_r] if sym_r != "" else WIRE_TEXTURES[col_r]
		term_r.flip_h = true
		term_r.position = Vector2(456, yc - 16)
		term_r.size = Vector2(80, 32)
		term_r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		term_r.gui_input.connect(func(ev: InputEvent): _on_terminal_gui_input(ev, "right", idx))
		if sym_r != "":
			term_r.add_child(_buat_overlay_simbol(sym_r, "right"))
		_dynamic_container.add_child(term_r)
		_terms_right.append(term_r)
		_right_tips.append(Vector2(464, yc))

	if label_header:
		if _pakai_simbol_khusus:
			label_header.text = "CABANG 1: PANEL LISTRIK [%d KABEL - WARNA & SIMBOL]" % total
		else:
			label_header.text = "CABANG 1: PANEL LISTRIK [%d KABEL]" % total

	_muat_state_dari_global()
	_perbarui_visual()

func open_ui() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		if mgr.tingkat_kesulitan != difficulty or (Global.lantai1_kesulitan_aktif == difficulty and Global.lantai1_fusebox_layout.is_empty()):
			set_difficulty(mgr.tingkat_kesulitan)
		elif Global.lantai1_kesulitan_aktif == difficulty and not Global.lantai1_fusebox_layout.is_empty() and str(Global.lantai1_fusebox_layout.get("id", "")) != _active_layout_id:
			_bangun_terminal_sesuai_kesulitan()

	_muat_state_dari_global()
	_active_side = ""
	_active_index = -1
	_active_color = ""
	_active_key = ""
	_is_dragging = false
	_perbarui_visual()
	visible = true
	_frame_open = Engine.get_process_frames()
	ScoreManager.picu_mulai_waktu_stage("FuseboxUI")
	Global.mainkan_ui_sfx("ui_open", -2.0)
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_fusebox_done:
		Global.tutorial_ui_fusebox_done = true
		call_deferred("_jalankan_tutorial_interface")

func _jalankan_tutorial_interface() -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not visible:
		return
	await Global.jalankan_percakapan([
		["Prof. Reza Auditzy", "Klik terminal kabel di sebelah kiri, lalu hubungkan ke terminal di sebelah kanan yang warna dan simbolnya sama. Jika ada yang keliru, klik lagi kabelnya untuk melepas. Setelah semua kabel tersambung, tekan sakelar utama ke posisi ON untuk menguji daya!"]
	], null, true)

func close_ui() -> void:
	if not visible:
		return
	Global.tandai_popup_ditutup()
	_active_side = ""
	_active_index = -1
	_active_color = ""
	_active_key = ""
	_is_dragging = false
	if wire_canvas:
		wire_canvas.queue_redraw()
	visible = false
	Global.mainkan_ui_sfx("ui_close", -2.0)
	ui_closed.emit()

func _on_dim_overlay_gui_input(event: InputEvent) -> void:
	if not visible or _closing_after_win or _is_dragging or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if main_panel == null or not main_panel.get_global_rect().has_point(event.global_position):
			get_viewport().set_input_as_handled()
			close_ui()

func _input(event: InputEvent) -> void:
	if not visible or not Global.boleh_interaksi():
		return
	if not _closing_after_win and (event.is_action_pressed("ui_cancel", false) or Global.apakah_event_tutup_ui_aksi(event, _frame_open)):
		get_viewport().set_input_as_handled()
		close_ui()
		return
	if event is InputEventMouseMotion and _active_side != "":
		_mouse_board_pos = board.get_local_mouse_position()
		wire_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _is_dragging and _active_side != "":
			_mouse_board_pos = board.get_local_mouse_position()
			var target := _cari_terminal_di_posisi(_mouse_board_pos)
			if not target.is_empty() and target["side"] != _active_side:
				_coba_sambungkan(_active_side, _active_index, str(target["side"]), int(target["index"]))
				_batal_pilihan_aktif()
			else:
				_is_dragging = false
			wire_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if _active_side != "":
			_batal_pilihan_aktif()

func _on_terminal_gui_input(event: InputEvent, side: String, index: int) -> void:
	if _closing_after_win or _apakah_sudah_selesai() or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		var terhubung: bool = _is_left_connected(index) if side == "left" else _is_right_connected(index)
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if terhubung:
				_batal_pilihan_aktif()
				_putuskan_sambungan_sisi(side, index)
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return

		var item: Dictionary = _left_items[index] if side == "left" else _right_items[index]
		var wire_key: String = str(item["key"])
		var wire_label: String = str(item["label"])

		if _active_side == "":
			if terhubung:
				_putuskan_sambungan_sisi(side, index)
				return
			_matikan_sakelar_karena_edit()
			Global.mainkan_sfx_id("wire_grab", -2.0, 0.05)
			_active_side = side
			_active_index = index
			_active_color = str(item["color"])
			_active_key = wire_key
			_is_dragging = true
			_mouse_board_pos = board.get_local_mouse_position()
			_set_status(
				"Menarik kabel %s... Klik atau lepas pada terminal di sisi seberang!" % wire_label,
				Color(0.75, 0.95, 1.0)
			)
			_perbarui_sorotan_terminal()
			wire_canvas.queue_redraw()
		elif _active_side == side:
			if terhubung:
				_batal_pilihan_aktif()
				_putuskan_sambungan_sisi(side, index)
				return
			Global.mainkan_sfx_id("wire_grab", -2.0, 0.05)
			_active_index = index
			_active_color = str(item["color"])
			_active_key = wire_key
			_is_dragging = true
			_mouse_board_pos = board.get_local_mouse_position()
			_set_status(
				"Menarik kabel %s... Klik atau lepas pada terminal di sisi seberang!" % wire_label,
				Color(0.75, 0.95, 1.0)
			)
			_perbarui_sorotan_terminal()
			wire_canvas.queue_redraw()
		else:
			_coba_sambungkan(_active_side, _active_index, side, index)
			_batal_pilihan_aktif()

func _cari_terminal_di_posisi(pos_board: Vector2) -> Dictionary:
	for i in range(_terms_left.size()):
		var rect_l := Rect2(_terms_left[i].position - Vector2(8, 6), _terms_left[i].size + Vector2(16, 12))
		if rect_l.has_point(pos_board):
			return {"side": "left", "index": i}
		var rect_r := Rect2(_terms_right[i].position - Vector2(8, 6), _terms_right[i].size + Vector2(16, 12))
		if rect_r.has_point(pos_board):
			return {"side": "right", "index": i}
	return {}

func _cari_index_kanan_berdasar_kunci(wire_key: String) -> int:
	for j in range(_right_items.size()):
		if str(_right_items[j]["key"]) == wire_key:
			return j
	return -1

func _apakah_sudah_selesai() -> bool:
	var mgr := ElevatorManager.get_manager(self)
	return (mgr != null and mgr.power_fixed) or Global.lantai1_power_fixed

func _is_left_connected(left_idx: int) -> bool:
	return _wire_pairs.has(left_idx)

func _find_left_for_right(right_idx: int) -> int:
	for k in _wire_pairs.keys():
		if int(_wire_pairs[k]) == right_idx:
			return int(k)
	return -1

func _is_right_connected(right_idx: int) -> bool:
	return _find_left_for_right(right_idx) != -1

func _is_pair_correct(left_idx: int) -> bool:
	if not _wire_pairs.has(left_idx) or left_idx < 0 or left_idx >= _left_items.size():
		return false
	var right_idx: int = int(_wire_pairs[left_idx])
	if right_idx < 0 or right_idx >= _right_items.size():
		return false
	return str(_left_items[left_idx]["key"]) == str(_right_items[right_idx]["key"])

func _simpan_state_ke_global() -> void:
	if Global.lantai1_kesulitan_aktif == difficulty or Global.lantai1_kesulitan_aktif == "":
		Global.lantai1_fusebox_pairs = _wire_pairs.duplicate(true)
		Global.lantai1_fusebox_breaker_on = breaker_on
		Global.lantai1_power_error = _power_error

func _muat_state_dari_global() -> void:
	_wire_pairs.clear()
	if _apakah_sudah_selesai():
		for i in range(_left_items.size()):
			var idx_r: int = _cari_index_kanan_berdasar_kunci(str(_left_items[i]["key"]))
			if idx_r >= 0:
				_wire_pairs[i] = idx_r
		breaker_on = true
		_power_error = false
		return

	var dipakai_kanan: Dictionary = {}
	for k in Global.lantai1_fusebox_pairs.keys():
		var l_idx: int = int(k)
		var r_idx: int = int(Global.lantai1_fusebox_pairs[k])
		if l_idx >= 0 and l_idx < _left_items.size() and r_idx >= 0 and r_idx < _right_items.size() and not dipakai_kanan.has(r_idx):
			_wire_pairs[l_idx] = r_idx
			dipakai_kanan[r_idx] = true
	breaker_on = Global.lantai1_fusebox_breaker_on
	_power_error = Global.lantai1_power_error

func _matikan_sakelar_karena_edit() -> void:
	if breaker_on and not _apakah_sudah_selesai():
		breaker_on = false
		_power_error = false
		var mgr := ElevatorManager.get_manager(self)
		if mgr:
			mgr.set_power_error(false)
		else:
			Global.lantai1_power_error = false
		_simpan_state_ke_global()

func _putuskan_sambungan_sisi(side: String, index: int) -> bool:
	var left_idx: int = index if side == "left" else _find_left_for_right(index)
	if left_idx == -1 or not _wire_pairs.has(left_idx):
		return false
	_wire_pairs.erase(left_idx)
	_matikan_sakelar_karena_edit()
	_simpan_state_ke_global()
	Global.mainkan_sfx_id("wire_grab", -2.5, 0.06)
	_perbarui_visual()
	_set_status(
		"Sambungan kabel dilepas! Hubungkan ulang pasangan kabel lalu nyalakan Sakelar Utama. (%d/%d)" % [
			_hitung_kabel_tersambung(), _left_items.size()
		],
		Color(0.75, 0.95, 1.0)
	)
	return true

func _coba_sambungkan(side_a: String, idx_a: int, side_b: String, idx_b: int) -> void:
	if side_a == side_b:
		return
	var left_idx: int = idx_a if side_a == "left" else idx_b
	var right_idx: int = idx_b if side_a == "left" else idx_a
	if left_idx < 0 or left_idx >= _left_items.size() or right_idx < 0 or right_idx >= _right_items.size():
		return

	_matikan_sakelar_karena_edit()
	var old_left_for_right: int = _find_left_for_right(right_idx)
	if old_left_for_right != -1 and old_left_for_right != left_idx:
		_wire_pairs.erase(old_left_for_right)
	_wire_pairs[left_idx] = right_idx
	_simpan_state_ke_global()

	var item_left: Dictionary = _left_items[left_idx]
	var item_right: Dictionary = _right_items[right_idx]
	Global.mainkan_sfx_id("wire_connect", -1.0, 0.04)
	_perbarui_visual()
	if _semua_kabel_tersambung():
		_set_status(
			"Seluruh %d kabel tersambung! Klik Sakelar Utama (Breaker) ke posisi ON untuk menguji daya." % _left_items.size(),
			Color(0.55, 0.96, 0.72)
		)
	else:
		_set_status(
			"Kabel %s -> %s terpasang (%d/%d). Klik kabel terpasang untuk melepas." % [
				str(item_left["label"]), str(item_right["label"]), _hitung_kabel_tersambung(), _left_items.size()
			],
			Color(0.75, 0.95, 1.0)
		)

func _batal_pilihan_aktif() -> void:
	_active_side = ""
	_active_index = -1
	_active_color = ""
	_active_key = ""
	_is_dragging = false
	_perbarui_sorotan_terminal()
	if wire_canvas:
		wire_canvas.queue_redraw()

func _semua_kabel_tersambung() -> bool:
	return not _left_items.is_empty() and _wire_pairs.size() >= _left_items.size()

func _semua_kabel_benar() -> bool:
	if not _semua_kabel_tersambung():
		return false
	for i in range(_left_items.size()):
		if not _is_pair_correct(i):
			return false
	return true

func _hitung_kabel_tersambung() -> int:
	return _wire_pairs.size()

func _guncang_panel_salah() -> void:
	if main_panel == null:
		return
	if _tween_shake and _tween_shake.is_running():
		_tween_shake.kill()
	main_panel.position.x = _panel_base_x
	_tween_shake = create_tween()
	_tween_shake.tween_property(main_panel, "position:x", _panel_base_x - 8.0, 0.05)
	_tween_shake.tween_property(main_panel, "position:x", _panel_base_x + 8.0, 0.05)
	_tween_shake.tween_property(main_panel, "position:x", _panel_base_x - 5.0, 0.04)
	_tween_shake.tween_property(main_panel, "position:x", _panel_base_x, 0.04)

func _on_breaker_pressed() -> void:
	if _closing_after_win or _apakah_sudah_selesai() or not Global.boleh_interaksi():
		return
	var mgr := ElevatorManager.get_manager(self)

	if breaker_on:
		breaker_on = false
		_power_error = false
		_simpan_state_ke_global()
		if mgr:
			mgr.set_power_error(false)
		else:
			Global.lantai1_power_error = false
		Global.mainkan_ui_sfx("ui_click", -2.0)
		_perbarui_visual()
		_set_status(
			"Sakelar Utama dimatikan (OFF). Klik terminal kabel yang keliru untuk melepas dan menyambungkannya ulang.",
			Color(0.82, 0.93, 1.0)
		)
		return

	if _semua_kabel_benar():
		breaker_on = true
		_power_error = false
		_closing_after_win = true
		_simpan_state_ke_global()
		Global.mainkan_sfx_id("power_on", 0.0)
		_perbarui_visual()
		_set_status(
			"[✓] SAKELAR UTAMA ON: PUSAT LISTRIK AKTIF! Menutup panel...",
			Color(0.45, 1.0, 0.62)
		)

		puzzle_completed.emit()

		await get_tree().create_timer(0.75).timeout
		if not is_inside_tree():
			return
		_closing_after_win = false
		close_ui()
		if mgr:
			mgr.set_power_fixed(true)
		else:
			Global.lantai1_power_fixed = true
			Global.lantai1_power_error = false
	else:
		breaker_on = true
		_power_error = true
		_simpan_state_ke_global()
		ScoreManager.catat_salah()
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		if mgr:
			mgr.set_power_error(true)
		else:
			Global.lantai1_power_error = true
		_perbarui_visual()
		_guncang_panel_salah()
		if not _semua_kabel_tersambung():
			_set_status(
				"[!] Sakelar ON, tetapi arus gagal mengalir! Masih ada kabel yang belum tersambung. Matikan sakelar atau klik kabel untuk mengubah.",
				Color(1.0, 0.48, 0.45)
			)
		else:
			_set_status(
				"[!] Sakelar ON, tetapi arus gagal mengalir! Indikator tetap merah - cek sambungan kabel (klik kabel untuk melepas) atau matikan sakelar.",
				Color(1.0, 0.48, 0.45)
			)

func _perbarui_sorotan_terminal() -> void:
	for i in range(_terms_left.size()):
		var active_l: bool = (_active_side == "left" and _active_index == i)
		var active_r: bool = (_active_side == "right" and _active_index == i)
		_terms_left[i].modulate = Color(1.25, 1.25, 1.25) if active_l else (Color(0.88, 1.0, 0.88) if _is_left_connected(i) else Color.WHITE)
		_terms_right[i].modulate = Color(1.25, 1.25, 1.25) if active_r else (Color(0.88, 1.0, 0.88) if _is_right_connected(i) else Color.WHITE)

func _perbarui_visual() -> void:
	if not is_node_ready():
		return
	var sudah_aktif: bool = _apakah_sudah_selesai() or _closing_after_win
	for i in range(_terms_left.size()):
		var tex_l: Texture2D = TEX_LED_OFF
		var tex_r: Texture2D = TEX_LED_OFF
		if sudah_aktif:
			tex_l = TEX_LED_ON
			tex_r = TEX_LED_ON
		elif breaker_on and _power_error:
			tex_l = TEX_LED_WARN if _is_left_connected(i) else TEX_LED_OFF
			tex_r = TEX_LED_WARN if _is_right_connected(i) else TEX_LED_OFF
		if _leds_left[i]:
			_leds_left[i].texture = tex_l
		if _leds_right[i]:
			_leds_right[i].texture = tex_r

	if breaker_btn:
		breaker_btn.texture_normal = TEX_BREAKER_ON if breaker_on else TEX_BREAKER_OFF
	if breaker_led:
		if sudah_aktif:
			breaker_led.texture = TEX_LED_ON
			breaker_led.modulate = Color.WHITE
		elif breaker_on and _power_error:
			breaker_led.texture = TEX_LED_WARN
			breaker_led.modulate = Color(1.0, 0.38, 0.38, 1.0)
		else:
			breaker_led.texture = TEX_LED_OFF
			breaker_led.modulate = Color.WHITE

	if sudah_aktif and not _closing_after_win:
		_set_status("[✓] PUSAT LISTRIK AKTIF: Cabang 1 telah diselesaikan.", Color(0.45, 1.0, 0.62))
	elif breaker_on and _power_error and not _closing_after_win:
		_set_status(
			"[!] Sakelar ON, tetapi arus gagal mengalir! Indikator tetap merah - cek sambungan kabel atau matikan sakelar.",
			Color(1.0, 0.48, 0.45)
		)
	elif _semua_kabel_tersambung() and not _closing_after_win:
		_set_status("Seluruh kabel tersambung! Klik Sakelar Utama (Breaker) di kanan untuk posisi ON!", Color(0.55, 0.96, 0.72))
	elif _active_side == "" and not _closing_after_win:
		if _pakai_simbol_khusus:
			_set_status("Mode Hard: beberapa kabel berwarna sama! Cocokkan WARNA & SIMBOL, lalu nyalakan Sakelar Utama.", Color(1.0, 0.92, 0.58))
		else:
			_set_status("Sambungkan %d pasang kabel sesuai warna & simbolnya, lalu nyalakan Sakelar Utama!" % _left_items.size(), Color(0.82, 0.93, 1.0))

	_perbarui_sorotan_terminal()
	if wire_canvas:
		wire_canvas.queue_redraw()

func _set_status(teks: String, warna: Color) -> void:
	if label_status:
		label_status.text = teks
		label_status.modulate = warna

func _on_wire_canvas_draw() -> void:
	for left_key in _wire_pairs.keys():
		var idx_l: int = int(left_key)
		var idx_r: int = int(_wire_pairs[left_key])
		if idx_l >= 0 and idx_l < _left_items.size() and idx_l < _left_tips.size() and idx_r >= 0 and idx_r < _right_tips.size():
			_gambar_kabel_melengkung(_left_tips[idx_l], _right_tips[idx_r], str(_left_items[idx_l]["color"]), false)

	if _active_side != "" and _active_index >= 0 and _active_color != "":
		var start_pos: Vector2 = _left_tips[_active_index] if _active_side == "left" else _right_tips[_active_index]
		var end_pos: Vector2 = _mouse_board_pos.clamp(Vector2(16, 16), Vector2(540, 424))
		_gambar_kabel_melengkung(start_pos, end_pos, _active_color, true)

func _gambar_kabel_melengkung(p0: Vector2, p1: Vector2, color_name: String, sedang_ditarik: bool) -> void:
	var cfg: Dictionary = WIRE_COLORS.get(color_name, WIRE_COLORS["merah"])
	var pts := PackedVector2Array()
	var steps: int = 24
	var sag: float = 24.0 if not sedang_ditarik else 16.0
	for s in range(steps + 1):
		var t: float = float(s) / float(steps)
		var pos: Vector2 = p0.lerp(p1, t)
		pos.y += sin(t * PI) * sag
		pos = Vector2(round(pos.x / 2.0) * 2.0, round(pos.y / 2.0) * 2.0)
		pts.append(pos)

	if pts.size() >= 2:
		wire_canvas.draw_polyline(pts, cfg["outline"], 14.0, false)
		wire_canvas.draw_polyline(pts, cfg["main"], 8.0, false)
		var pts_hi := PackedVector2Array()
		for p in pts:
			pts_hi.append(p + Vector2(0, -2))
		wire_canvas.draw_polyline(pts_hi, cfg["light"], 3.0, false)

func dapatkan_hint_spesifik() -> String:
	if _apakah_sudah_selesai():
		return "Panel listrik sudah aktif! Tutup panel ini lalu kembali ke lorong utama untuk tugas berikutnya."
	var pasangan_salah: Array[String] = []
	var pasangan_belum: Array[String] = []
	for idx_l in range(_left_items.size()):
		var item_l: Dictionary = _left_items[idx_l]
		var wire_key: String = str(item_l["key"])
		var idx_r_benar: int = _cari_index_kanan_berdasar_kunci(wire_key)
		if idx_r_benar < 0:
			continue
		if _wire_pairs.has(idx_l):
			if not _is_pair_correct(idx_l):
				pasangan_salah.append("%s (kiri baris %d -> kanan baris %d)" % [str(item_l["label"]), idx_l + 1, idx_r_benar + 1])
		else:
			pasangan_belum.append("%s (kiri baris %d -> kanan baris %d)" % [str(item_l["label"]), idx_l + 1, idx_r_benar + 1])

	if not pasangan_salah.is_empty():
		var daftar_salah: Array[String] = []
		for i in range(mini(pasangan_salah.size(), 2)):
			daftar_salah.append(pasangan_salah[i])
		var ekor_salah: String = " dan %d kabel lainnya" % (pasangan_salah.size() - 2) if pasangan_salah.size() > 2 else ""
		return "Ada %d sambungan kabel yang keliru! Lepas kabel yang salah lalu pasangkan [color=#ffff77]%s[/color]%s, kemudian nyalakan Sakelar Utama!" % [
			pasangan_salah.size(),
			", ".join(daftar_salah),
			ekor_salah
		]
	if not pasangan_belum.is_empty():
		var daftar_tampil: Array[String] = []
		for i in range(mini(pasangan_belum.size(), 2)):
			daftar_tampil.append(pasangan_belum[i])
		var ekor: String = " dan %d kabel lainnya" % (pasangan_belum.size() - 2) if pasangan_belum.size() > 2 else ""
		return "Masih ada %d kabel belum tersambung. Hubungkan [color=#ffff77]%s[/color]%s, lalu tekan Sakelar Utama ke ON!" % [
			pasangan_belum.size(),
			", ".join(daftar_tampil),
			ekor
		]
	return "Semua %d kabel sudah tersambung dengan benar! Langkah terakhir: klik [color=#ffff77]Sakelar Utama (Breaker)[/color] di sisi kanan panel ke posisi ON." % _left_items.size()
