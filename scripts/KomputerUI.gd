extends CanvasLayer

signal ui_closed

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var main_panel: TextureRect = $DimOverlay/MainPanel
@onready var label_judul: Label = $DimOverlay/MainPanel/LabelJudul
@onready var text_isi: RichTextLabel = $DimOverlay/MainPanel/TextIsi

var _is_open: bool = false
var _frame_open: int = -10

func _ready() -> void:
	add_to_group("ui_popup_interaksi")
	visible = false
	if dim_overlay and not dim_overlay.gui_input.is_connected(_on_dim_overlay_gui_input):
		dim_overlay.gui_input.connect(_on_dim_overlay_gui_input)

func atur_konten(judul: String, isi: String) -> void:
	if label_judul:
		var bersih := judul.strip_edges()
		label_judul.text = bersih if bersih.begins_with(">") else "> " + bersih
	if text_isi:
		text_isi.text = isi

func open_ui() -> void:
	visible = true
	_is_open = true
	_frame_open = Engine.get_process_frames()
	ScoreManager.picu_mulai_waktu_stage("KomputerUI")
	Global.mainkan_sfx_id("pc_beep", -2.0)
	if Global.apakah_lantai_tutorial() and not Global.tutorial_ui_komputer_done:
		Global.tutorial_ui_komputer_done = true
		call_deferred("_jalankan_tutorial_interface")

func _jalankan_tutorial_interface() -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_inside_tree() or not _is_open:
		return
	await Global.jalankan_percakapan([
		["Prof. Reza Auditzy", "Layar komputer ini berisi log sistem dan pesan pengawas. Saring info teknis yang tidak dibutuhkan dan catat angka untuk Digit Keempat PIN!"]
	], null, true)

func close_ui() -> void:
	if not _is_open:
		return
	Global.tandai_popup_ditutup()
	Global.mainkan_ui_sfx("ui_close", -2.0)
	_is_open = false
	visible = false
	ui_closed.emit()

func _on_dim_overlay_gui_input(event: InputEvent) -> void:
	if not _is_open or not Global.boleh_interaksi():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if main_panel == null or not main_panel.get_global_rect().has_point(event.global_position):
			get_viewport().set_input_as_handled()
			close_ui()

func _input(event: InputEvent) -> void:
	if not _is_open or not Global.boleh_interaksi():
		return
	if event.is_action_pressed("ui_cancel", false) or (event.is_action_pressed("action", false) and Engine.get_process_frames() > _frame_open):
		get_viewport().set_input_as_handled()
		close_ui()
