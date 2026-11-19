extends CanvasLayer

signal puzzle_completed
signal ui_closed

enum SlotState {
	RUSTY = 0,
	EMPTY = 1,
	INSTALLED = 2,
}

const PATH_DATA_PUZZLE := "res://resources/puzzle_data/lantai_1_dekomposisi.json"
const DATA_PUZZLE_RES: JSON = preload(PATH_DATA_PUZZLE)
const TRAY_CENTER_X: float = 620.0
const TRAY_ROW_CY: Array[float] = [124.0, 248.0, 356.0]

const TEX_GEAR_RUSTY: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/gear_rusty.png")
const TEX_GEAR_NEW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/gear_new.png")
const TEX_GEAR_MED_RUSTY: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/gear_med_rusty.png")
const TEX_GEAR_MED_NEW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/gear_med_new.png")
const TEX_GEAR_SMALL_RUSTY: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/gear_small_rusty.png")
const TEX_GEAR_SMALL_NEW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/gear_small.png")
const TEX_AXLE_HIGHLIGHT: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/katrol/axle_highlight.png")

const SNAP_RADIUS: float = 110.0

const SLOT_DEFS: Array[Dictionary] = [
	{
		"name": "Roda Gigi Besar (Poros Tengah)",
		"short_label": "BESAR",
		"center": Vector2(240, 220),
		"topleft": Vector2(162, 142),
		"size": Vector2(156, 156),
		"hi_topleft": Vector2(152, 132),
		"hi_size": Vector2(176, 176),
		"tray_topleft": Vector2(566, 70),
		"tray_size": Vector2(108, 108),
		"rusty_tex": TEX_GEAR_RUSTY,
		"new_tex": TEX_GEAR_NEW,
		"rot_speed": 1.0,
	},
	{
		"name": "Roda Gigi Sedang (Poros Bawah)",
		"short_label": "SEDANG",
		"center": Vector2(340, 296),
		"topleft": Vector2(278, 234),
		"size": Vector2(124, 124),
		"hi_topleft": Vector2(268, 224),
		"hi_size": Vector2(144, 144),
		"tray_topleft": Vector2(575, 203),
		"tray_size": Vector2(90, 90),
		"rusty_tex": TEX_GEAR_MED_RUSTY,
		"new_tex": TEX_GEAR_MED_NEW,
		"rot_speed": -1.25,
	},
	{
		"name": "Roda Gigi Kecil (Poros Atas)",
		"short_label": "KECIL",
		"center": Vector2(152, 132),
		"topleft": Vector2(104, 84),
		"size": Vector2(96, 96),
		"hi_topleft": Vector2(94, 74),
		"hi_size": Vector2(116, 116),
		"tray_topleft": Vector2(584, 320),
		"tray_size": Vector2(72, 72),
		"rusty_tex": TEX_GEAR_SMALL_RUSTY,
		"new_tex": TEX_GEAR_SMALL_NEW,
		"rot_speed": -1.5,
	},
]

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var main_panel: Control = $MainPanel
@onready var board: Control = $MainPanel/KatrolBoard
@onready var axle_highlight: TextureRect = $MainPanel/KatrolBoard/AxleHighlight
@onready var gear_small_1: TextureRect = $MainPanel/KatrolBoard/GearSmall1
@onready var gear_small_2: TextureRect = $MainPanel/KatrolBoard/GearSmall2
@onready var pulley_wheel: TextureRect = $MainPanel/KatrolBoard/PulleyWheel
@onready var gear_rusty: TextureRect = $MainPanel/KatrolBoard/GearRusty
@onready var gear_new: TextureRect = $MainPanel/KatrolBoard/GearNew
@onready var label_tray: Label = $MainPanel/KatrolBoard/LabelTray
@onready var label_status: Label = $MainPanel/LabelStatus
@onready var label_header: Label = $MainPanel/TitlePlate/LabelHeader
@onready var btn_close: TextureButton = $MainPanel/BtnClose

var current_difficulty: String = "easy"
var required_replacements: int = 1
var slot_states: Array[int] = [SlotState.RUSTY, SlotState.INSTALLED, SlotState.INSTALLED]
var tray_used: Array[bool] = [false, false, false]
var _rusty_slots: Array[int] = [0]
var _tray_order: Array[int] = [0, 1, 2]
var _tray_home_positions: Array[Vector2] = [Vector2(566, 70), Vector2(575, 203), Vector2(584, 320)]
var _active_layout_id: String = ""

var slot_gear_nodes: Array[TextureRect] = []
var slot_hi_nodes: Array[TextureRect] = []
var tray_gear_nodes: Array[TextureRect] = []

var all_installed: bool = false
var _dragging_tray_idx: int = -1
var _selected_tray_idx: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _closing_after_win: bool = false
var _pulse_time: float = 0.0
var _frame_open: int = -10

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	if dim_overlay and not dim_overlay.gui_input.is_connected(_on_dim_overlay_gui_input):
		dim_overlay.gui_input.connect(_on_dim_overlay_gui_input)
	if btn_close and not btn_close.pressed.is_connected(close_ui):
		btn_close.pressed.connect(close_ui)

	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		current_difficulty = mgr.tingkat_kesulitan
	elif "lantai1_kesulitan_aktif" in Global and Global.lantai1_kesulitan_aktif != "":
		current_difficulty = Global.lantai1_kesulitan_aktif

	_setup_slot_nodes()
	_bangun_status_kesulitan()

func set_difficulty(diff: String) -> void:
	var norm := diff.to_lower()
	if norm not in ["tutorial", "easy", "medium", "hard"]:
		norm = "easy"
	var perlu_rebuild := (norm != current_difficulty or slot_gear_nodes.is_empty())
	if not perlu_rebuild and Global.lantai1_kesulitan_aktif == norm and Global.lantai1_katrol_layout.is_empty():
		perlu_rebuild = true
	if perlu_rebuild:
		current_difficulty = norm
		if is_node_ready():
			_setup_slot_nodes()
			_bangun_status_kesulitan()

func _ambil_konfig_katrol() -> Dictionary:
	if Global.lantai1_kesulitan_aktif == current_difficulty and not Global.lantai1_katrol_layout.is_empty():
		return Global.lantai1_katrol_layout
	var daftar: Array = Global.muat_data_json_subgrup(PATH_DATA_PUZZLE, DATA_PUZZLE_RES, "katrol", current_difficulty)
	var terpilih: Dictionary = {}
	if not daftar.is_empty():
		terpilih = Global.pilih_variasi_acak("lantai1_katrol_" + current_difficulty, daftar)
	else:
		var def_slots: Array = [0, 1] if current_difficulty == "medium" else ([0, 1, 2] if current_difficulty == "hard" else [0])
		terpilih = {"id": "default_" + current_difficulty, "rusty_slots": def_slots, "tray_order": [0, 1, 2]}
	if Global.lantai1_kesulitan_aktif == current_difficulty:
		Global.lantai1_katrol_layout = terpilih.duplicate(true)
	return terpilih

func _hitung_tray_home_positions() -> void:
	_tray_home_positions.resize(SLOT_DEFS.size())
	for row_idx in range(mini(_tray_order.size(), SLOT_DEFS.size())):
		var gear_idx: int = clampi(_tray_order[row_idx], 0, SLOT_DEFS.size() - 1)
		var g_size: Vector2 = SLOT_DEFS[gear_idx]["tray_size"]
		var cy: float = TRAY_ROW_CY[row_idx]
		_tray_home_positions[gear_idx] = Vector2(TRAY_CENTER_X - g_size.x * 0.5, cy - g_size.y * 0.5)

func _setup_slot_nodes() -> void:
	if board == null:
		return
	if not slot_gear_nodes.is_empty():
		return

	for legacy in [gear_small_1, gear_small_2, gear_rusty, gear_new, axle_highlight]:
		if legacy:
			legacy.visible = false
			legacy.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if label_tray:
		label_tray.position = Vector2(530, 18)
		label_tray.size = Vector2(180, 34)
		label_tray.text = "PILIH RODA GIGI"

	if pulley_wheel:
		pulley_wheel.pivot_offset = pulley_wheel.size * 0.5

	for i in range(SLOT_DEFS.size()):
		var def: Dictionary = SLOT_DEFS[i]

		var hi := TextureRect.new()
		hi.name = "SlotHighlight_%d" % i
		hi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hi.texture = TEX_AXLE_HIGHLIGHT
		hi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hi.stretch_mode = TextureRect.STRETCH_SCALE
		hi.position = def["hi_topleft"]
		hi.size = def["hi_size"]
		hi.pivot_offset = hi.size * 0.5
		hi.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hi.visible = false
		hi.gui_input.connect(_on_slot_hi_gui_input.bind(i))
		board.add_child(hi)
		slot_hi_nodes.append(hi)

		var gnode := TextureRect.new()
		gnode.name = "SlotGear_%d" % i
		gnode.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gnode.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gnode.stretch_mode = TextureRect.STRETCH_SCALE
		gnode.position = def["topleft"]
		gnode.size = def["size"]
		gnode.pivot_offset = gnode.size * 0.5
		gnode.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		gnode.gui_input.connect(_on_slot_gear_gui_input.bind(i))
		board.add_child(gnode)
		slot_gear_nodes.append(gnode)

	for i in range(SLOT_DEFS.size()):
		var def: Dictionary = SLOT_DEFS[i]
		var tnode := TextureRect.new()
		tnode.name = "TrayGear_%d" % i
		tnode.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tnode.texture = def["new_tex"]
		tnode.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tnode.stretch_mode = TextureRect.STRETCH_SCALE
		tnode.position = def["tray_topleft"]
		tnode.size = def["tray_size"]
		tnode.pivot_offset = tnode.size * 0.5
		tnode.mouse_default_cursor_shape = Control.CURSOR_DRAG
		tnode.gui_input.connect(_on_tray_gear_gui_input.bind(i))
		board.add_child(tnode)
		tray_gear_nodes.append(tnode)

func _bangun_status_kesulitan() -> void:
	var cfg: Dictionary = _ambil_konfig_katrol()
	_active_layout_id = str(cfg.get("id", current_difficulty))

	_rusty_slots.clear()
	for s in cfg.get("rusty_slots", [0]):
		var si: int = int(s)
		if si >= 0 and si < SLOT_DEFS.size() and not _rusty_slots.has(si):
			_rusty_slots.append(si)
	if _rusty_slots.is_empty():
		_rusty_slots = [0]

	_tray_order.clear()
	for t in cfg.get("tray_order", [0, 1, 2]):
		var ti: int = int(t)
		if ti >= 0 and ti < SLOT_DEFS.size() and not _tray_order.has(ti):
			_tray_order.append(ti)
	for fallback_i in range(SLOT_DEFS.size()):
		if not _tray_order.has(fallback_i):
			_tray_order.append(fallback_i)
	_hitung_tray_home_positions()

	required_replacements = _rusty_slots.size()

	if label_header:
		label_header.text = "CABANG 2: MESIN KATROL (%d RODA GIGI DIGANTI)" % required_replacements

	var mgr := ElevatorManager.get_manager(self)
	var sudah_selesai: bool = (mgr and mgr.gear_fixed) or Global.lantai1_gear_fixed
	all_installed = sudah_selesai

	slot_states = [SlotState.INSTALLED, SlotState.INSTALLED, SlotState.INSTALLED]
	tray_used = [false, false, false]
	if not sudah_selesai:
		for s_id in _rusty_slots:
			slot_states[s_id] = SlotState.RUSTY
	else:
		for s_id in _rusty_slots:
			tray_used[s_id] = true

	_dragging_tray_idx = -1
	_selected_tray_idx = -1
	_perbarui_visual_state()

func open_ui() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		if mgr.tingkat_kesulitan != current_difficulty or (Global.lantai1_kesulitan_aktif == current_difficulty and Global.lantai1_katrol_layout.is_empty()):
			set_difficulty(mgr.tingkat_kesulitan)
		elif Global.lantai1_kesulitan_aktif == current_difficulty and not Global.lantai1_katrol_layout.is_empty() and str(Global.lantai1_katrol_layout.get("id", "")) != _active_layout_id:
			_bangun_status_kesulitan()
	if (mgr and mgr.gear_fixed) or Global.lantai1_gear_fixed:
		all_installed = true
		slot_states = [SlotState.INSTALLED, SlotState.INSTALLED, SlotState.INSTALLED]
	_dragging_tray_idx = -1
	_selected_tray_idx = -1
	_perbarui_visual_state()
	visible = true
	_frame_open = Engine.get_process_frames()
	ScoreManager.picu_mulai_waktu_stage("KatrolUI")
	Global.mainkan_ui_sfx("ui_open", -2.0)
	if all_installed:
		Global.mainkan_sfx_loop("gear_spin", Global.SFX_LOOP_GEAR_SPIN, -7.0, &"SFX")
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_katrol_done:
		Global.tutorial_ui_katrol_done = true
		call_deferred("_jalankan_tutorial_interface")


func _jalankan_tutorial_interface() -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not visible:
		return
	await Global.jalankan_percakapan([
		["Prof. Reza Auditzy", "Klik roda gigi yang berkarat di tengah mesin untuk melepasnya, lalu tarik atau pasang roda gigi baru dari baki kanan yang ukurannya sesuai ke poros yang menyala biru!"]
	], null, true)

func close_ui() -> void:
	if not visible:
		return
	Global.tandai_popup_ditutup()
	Global.hentikan_sfx_loop("gear_spin", 0.15)
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_dragging_tray_idx = -1
	_selected_tray_idx = -1
	visible = false
	ui_closed.emit()

func _on_dim_overlay_gui_input(event: InputEvent) -> void:
	if not visible or _closing_after_win or _dragging_tray_idx != -1 or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if main_panel == null or not main_panel.get_global_rect().has_point(event.global_position):
			get_viewport().set_input_as_handled()
			close_ui()

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta * 4.0

	for i in range(slot_hi_nodes.size()):
		var hi: TextureRect = slot_hi_nodes[i]
		if hi and hi.visible:
			hi.rotation += delta * 0.85
			var alpha_pulse: float = 0.65 + 0.35 * sin(_pulse_time + float(i) * 0.8)
			hi.modulate = Color(1.0, 1.0, 1.0, alpha_pulse)

	if all_installed:
		var kec: float = 2.2 * delta
		for i in range(slot_gear_nodes.size()):
			var gnode: TextureRect = slot_gear_nodes[i]
			if gnode and gnode.visible:
				var mult: float = float(SLOT_DEFS[i]["rot_speed"])
				gnode.rotation += kec * mult
		if pulley_wheel:
			pulley_wheel.rotation -= kec * 1.25

func _input(event: InputEvent) -> void:
	if not visible or not Global.boleh_interaksi():
		return
	if not _closing_after_win and (event.is_action_pressed("ui_cancel", false) or (event.is_action_pressed("action", false) and Engine.get_process_frames() > _frame_open)):
		get_viewport().set_input_as_handled()
		close_ui()
		return
	if all_installed or _closing_after_win:
		return
	if event is InputEventMouseMotion and _dragging_tray_idx != -1:
		var tnode: TextureRect = tray_gear_nodes[_dragging_tray_idx]
		if tnode:
			var target_pos: Vector2 = board.get_local_mouse_position() - _drag_offset
			tnode.position = target_pos.clamp(Vector2(0, 0), board.size - tnode.size)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _dragging_tray_idx != -1:
			var idx_drag: int = _dragging_tray_idx
			_dragging_tray_idx = -1
			var tnode: TextureRect = tray_gear_nodes[idx_drag]
			var center_gear: Vector2 = tnode.position + tnode.size * 0.5
			var near_slot: int = _cari_poros_terdekat(center_gear)
			if near_slot != -1:
				_coba_pasang_gear_ke_poros(idx_drag, near_slot)
			else:
				_kembalikan_gear_ke_baki(idx_drag)

func _cari_poros_terdekat(pos: Vector2) -> int:
	var best_idx: int = -1
	var best_dist: float = SNAP_RADIUS
	for i in range(SLOT_DEFS.size()):
		var d: float = pos.distance_to(SLOT_DEFS[i]["center"])
		if d <= best_dist:
			best_dist = d
			best_idx = i
	return best_idx

func _hitung_slot_selesai() -> int:
	var count: int = 0
	for s_id in _rusty_slots:
		if slot_states[s_id] == SlotState.INSTALLED:
			count += 1
	return count

func _ada_poros_kosong() -> bool:
	for i in range(SLOT_DEFS.size()):
		if slot_states[i] == SlotState.EMPTY:
			return true
	return false

func _on_slot_gear_gui_input(event: InputEvent, slot_idx: int) -> void:
	if all_installed or _closing_after_win:
		return
	if slot_states[slot_idx] != SlotState.RUSTY:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		slot_states[slot_idx] = SlotState.EMPTY
		Global.mainkan_sfx_id("gear_remove", -1.0, 0.05)
		_perbarui_visual_state()
		var def: Dictionary = SLOT_DEFS[slot_idx]
		_set_status(
			"%s dilepas! Pilih & tarik %s yang sesuai dari baki kanan!" % [String(def["name"]), String(def["name"])],
			Color(0.67, 0.95, 1.0)
		)

func _on_tray_gear_gui_input(event: InputEvent, tray_idx: int) -> void:
	if all_installed or _closing_after_win or tray_used[tray_idx]:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not _ada_poros_kosong():
			ScoreManager.catat_salah()
			Global.mainkan_sfx_id("answer_wrong", -2.0)
			_set_status(
				"[!] Lepas Roda Gigi Berkarat di mesin terlebih dahulu dengan mengkliknya!",
				Color(1.0, 0.48, 0.45)
			)
			for i in range(slot_gear_nodes.size()):
				if slot_states[i] == SlotState.RUSTY:
					var gnode: TextureRect = slot_gear_nodes[i]
					if gnode:
						var tw := create_tween()
						tw.tween_property(gnode, "rotation", deg_to_rad(-8.0), 0.05)
						tw.tween_property(gnode, "rotation", deg_to_rad(8.0), 0.05)
						tw.tween_property(gnode, "rotation", 0.0, 0.05)
			return

		_selected_tray_idx = tray_idx
		_dragging_tray_idx = tray_idx
		Global.mainkan_ui_sfx("ui_click", -2.0, 0.04)
		var tnode: TextureRect = tray_gear_nodes[tray_idx]
		board.move_child(tnode, board.get_child_count() - 1)
		_drag_offset = board.get_local_mouse_position() - tnode.position
		_perbarui_visual_state()
		_set_status(
			"Memilih %s, tarik atau klik pada poros berukuran %s yang menyala biru!" % [
				String(SLOT_DEFS[tray_idx]["name"]),
				String(SLOT_DEFS[tray_idx]["short_label"])
			],
			Color(0.67, 0.95, 1.0)
		)

func _on_slot_hi_gui_input(event: InputEvent, slot_idx: int) -> void:
	if all_installed or _closing_after_win:
		return
	if slot_states[slot_idx] != SlotState.EMPTY:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _selected_tray_idx != -1:
			_coba_pasang_gear_ke_poros(_selected_tray_idx, slot_idx)
		else:
			_set_status(
				"Klik atau tarik Roda Gigi Baru yang sesuai dari baki kanan terlebih dahulu!",
				Color(0.67, 0.95, 1.0)
			)

func _coba_pasang_gear_ke_poros(tray_idx: int, slot_idx: int) -> void:
	if slot_states[slot_idx] == SlotState.RUSTY:
		ScoreManager.catat_salah()
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		_kembalikan_gear_ke_baki(tray_idx)
		_set_status(
			"[!] Poros tersebut masih terhalang roda gigi berkarat! Klik roda gigi berkarat untuk melepasnya dulu.",
			Color(1.0, 0.48, 0.45)
		)
		return

	if slot_states[slot_idx] == SlotState.INSTALLED:
		_kembalikan_gear_ke_baki(tray_idx)
		_set_status(
			"[!] Poros tersebut sudah memiliki roda gigi yang bagus! Pasang pada poros yang menyala biru.",
			Color(1.0, 0.78, 0.45)
		)
		return

	if tray_idx != slot_idx:
		ScoreManager.catat_salah()
		Global.mainkan_sfx_id("answer_wrong", -2.0)
		_kembalikan_gear_ke_baki(tray_idx)
		_set_status(
			"[!] Ukuran tidak cocok! %s hanya pas dipasang pada poros %s!" % [
				String(SLOT_DEFS[tray_idx]["name"]),
				String(SLOT_DEFS[tray_idx]["short_label"])
			],
			Color(1.0, 0.48, 0.45)
		)
		return

	slot_states[slot_idx] = SlotState.INSTALLED
	tray_used[tray_idx] = true
	Global.mainkan_sfx_id("gear_install", -1.0, 0.04)
	_selected_tray_idx = -1
	_dragging_tray_idx = -1

	var tnode: TextureRect = tray_gear_nodes[tray_idx]
	if tnode:
		tnode.position = _tray_home_positions[tray_idx]

	var gnode: TextureRect = slot_gear_nodes[slot_idx]
	if gnode:
		gnode.scale = Vector2(0.7, 0.7)
		var tw := create_tween()
		tw.tween_property(gnode, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var done_count: int = _hitung_slot_selesai()
	if done_count >= required_replacements:
		all_installed = true
		_closing_after_win = true
		Global.mainkan_sfx_loop("gear_spin", Global.SFX_LOOP_GEAR_SPIN, -7.0, &"SFX")
		Global.mainkan_sfx_id("answer_correct", -1.0)
		_perbarui_visual_state()
		_set_status(
			"[✓] SEMUA RODA GIGI TERPASANG SESUAI UKURAN (%d/%d): MESIN KATROL BERPUTAR!" % [done_count, required_replacements],
			Color(0.45, 1.0, 0.62)
		)
		var mgr := ElevatorManager.get_manager(self)
		puzzle_completed.emit()

		await get_tree().create_timer(1.15).timeout
		_closing_after_win = false
		close_ui()
		if mgr:
			mgr.set_gear_fixed(true)
		else:
			Global.lantai1_gear_fixed = true
	else:
		_perbarui_visual_state()
		_set_status(
			"[✓] %s terpasang (%d/%d)! Lepas & ganti roda gigi berkarat berikutnya." % [
				String(SLOT_DEFS[slot_idx]["name"]),
				done_count,
				required_replacements
			],
			Color(0.67, 0.95, 1.0)
		)

func _kembalikan_gear_ke_baki(tray_idx: int) -> void:
	if tray_idx < 0 or tray_idx >= tray_gear_nodes.size():
		return
	var tnode: TextureRect = tray_gear_nodes[tray_idx]
	var target_pos: Vector2 = _tray_home_positions[tray_idx]
	var tw := create_tween()
	tw.tween_property(tnode, "position", target_pos, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_perbarui_visual_state()

func _perbarui_visual_state() -> void:
	if not is_node_ready() or slot_gear_nodes.is_empty():
		return

	for i in range(SLOT_DEFS.size()):
		var def: Dictionary = SLOT_DEFS[i]
		var gnode: TextureRect = slot_gear_nodes[i]
		var hi: TextureRect = slot_hi_nodes[i]
		var st: int = slot_states[i]

		if st == SlotState.RUSTY:
			gnode.visible = true
			gnode.texture = def["rusty_tex"]
			gnode.position = def["topleft"]
			gnode.size = def["size"]
			gnode.mouse_filter = Control.MOUSE_FILTER_STOP
			gnode.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			hi.visible = false
			hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif st == SlotState.EMPTY:
			gnode.visible = false
			gnode.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hi.visible = true
			hi.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			gnode.visible = true
			gnode.texture = def["new_tex"]
			gnode.position = def["topleft"]
			gnode.size = def["size"]
			gnode.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hi.visible = false
			hi.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for i in range(tray_gear_nodes.size()):
		var tnode: TextureRect = tray_gear_nodes[i]
		tnode.visible = true
		if _dragging_tray_idx != i:
			tnode.position = _tray_home_positions[i]
		if tray_used[i]:
			tnode.modulate = Color(0.55, 0.6, 0.68, 0.28)
			tnode.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif _selected_tray_idx == i:
			tnode.modulate = Color(1.2, 1.25, 1.3, 1.0)
			tnode.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			tnode.modulate = Color.WHITE
			tnode.mouse_filter = Control.MOUSE_FILTER_STOP

	if all_installed and not _closing_after_win:
		_set_status("[✓] MESIN KATROL NORMAL: Seluruh roda gigi telah berputar.", Color(0.45, 1.0, 0.62))
	elif not _closing_after_win and _selected_tray_idx == -1:
		var done_count: int = _hitung_slot_selesai()
		if _ada_poros_kosong():
			_set_status(
				"Tarik Roda Gigi Baru dari baki kanan yang UKURANNYA SESUAI ke poros yang menyala biru! (%d/%d)" % [done_count, required_replacements],
				Color(0.67, 0.95, 1.0)
			)
		else:
			_set_status(
				"Langkah 1: Klik Roda Gigi Berkarat untuk melepasnya, lalu ganti dengan ukuran yang sesuai! (%d/%d)" % [done_count, required_replacements],
				Color(0.82, 0.93, 1.0)
			)

func _set_status(teks: String, warna: Color) -> void:
	if label_status:
		label_status.text = teks
		label_status.modulate = warna

func dapatkan_hint_spesifik() -> String:
	if all_installed:
		return "Semua roda gigi sudah terpasang dan berputar normal! Tutup panel lalu kembali ke lorong utama."
	var slot_kosong: Array[int] = []
	var slot_karat: Array[int] = []
	for si in _rusty_slots:
		if si < 0 or si >= slot_states.size():
			continue
		if slot_states[si] == SlotState.EMPTY:
			slot_kosong.append(si)
		elif slot_states[si] == SlotState.RUSTY:
			slot_karat.append(si)
	var total_sisa: int = slot_kosong.size() + slot_karat.size()
	if not slot_kosong.is_empty():
		var si: int = slot_kosong[0]
		var def: Dictionary = SLOT_DEFS[si]
		var baris_baki: int = _tray_order.find(si) + 1
		return "Poros [color=#ffff77]%s[/color] sudah kosong! Pasang roda gigi [color=#ffff77]%s[/color] dari [color=#ffff77]baki kanan urutan ke-%d dari atas[/color] (sisa %d poros)." % [
			str(def["name"]),
			str(def["short_label"]),
			maxi(1, baris_baki),
			total_sisa
		]
	if not slot_karat.is_empty():
		var si2: int = slot_karat[0]
		var def2: Dictionary = SLOT_DEFS[si2]
		var baris_baki2: int = _tray_order.find(si2) + 1
		return "Tersisa %d poros berkarat. Klik [color=#ffff77]%s[/color] untuk melepasnya, lalu ganti dengan roda gigi [color=#ffff77]%s (baki kanan urutan ke-%d dari atas)[/color]!" % [
			total_sisa,
			str(def2["name"]),
			str(def2["short_label"]),
			maxi(1, baris_baki2)
		]
	return "Cocokkan ukuran setiap roda gigi baru di baki kanan dengan poros yang menyala biru!"
