extends CanvasLayer

signal form_submitted(nama_mc: String)

@onready var paper_rect: TextureRect = $DimOverlay/MainPaper
@onready var input_nama: LineEdit = $DimOverlay/MainPaper/NamaInput
@onready var label_error: Label = $DimOverlay/MainPaper/LabelError

var _terbuka: bool = false
var _tween_pop: Tween = null

func _ready() -> void:
	layer = 92
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if label_error:
		label_error.visible = false
	if input_nama and not input_nama.text_submitted.is_connected(_on_text_submitted):
		input_nama.text_submitted.connect(_on_text_submitted)

func open_form() -> void:
	_terbuka = true
	visible = true
	Global.mainkan_ui_sfx("ui_open", -2.0)
	if label_error:
		label_error.visible = false
	if input_nama:
		input_nama.text = Global.player_name

	if paper_rect:
		paper_rect.pivot_offset = paper_rect.size * 0.5
		paper_rect.scale = Vector2(0.92, 0.92)
		paper_rect.modulate.a = 0.0
		if _tween_pop and _tween_pop.is_running():
			_tween_pop.kill()
		_tween_pop = create_tween().set_parallel(true)
		_tween_pop.tween_property(paper_rect, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_pop.tween_property(paper_rect, "modulate:a", 1.0, 0.18)

	await get_tree().process_frame
	if is_inside_tree() and input_nama:
		input_nama.grab_focus()
		input_nama.caret_column = input_nama.text.length()

func _on_text_submitted(_new_text: String) -> void:
	_submit_form()

func _submit_form() -> void:
	if not _terbuka:
		return
	var nama_bersih := input_nama.text.strip_edges() if input_nama else ""
	if nama_bersih == "":
		Global.mainkan_ui_sfx("form_error", -1.0)
		if label_error:
			label_error.text = "Nama lengkap tidak boleh kosong!"
			label_error.visible = true
		if input_nama:
			var orig_pos := input_nama.position.x
			var tw := create_tween()
			tw.tween_property(input_nama, "position:x", orig_pos - 8.0, 0.05)
			tw.tween_property(input_nama, "position:x", orig_pos + 8.0, 0.05)
			tw.tween_property(input_nama, "position:x", orig_pos, 0.05)
			input_nama.grab_focus()
		return

	Global.player_name = nama_bersih
	Global.mainkan_ui_sfx("ui_click", 0.0)
	_terbuka = false
	visible = false
	form_submitted.emit(Global.player_name)

func _input(event: InputEvent) -> void:
	if not _terbuka:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_submit_form()
