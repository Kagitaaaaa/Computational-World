extends CanvasLayer

signal dialog_dibuka
signal dialog_ditutup
signal dialog_selesai_ketik
signal pilihan_dipilih(indeks: int)

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

@onready var modal_blocker: ColorRect = get_node_or_null("ModalBlocker")
@onready var container_root: Control = $Container
@onready var panel_box: PanelContainer = $Container/PanelBox
@onready var avatar_left: TextureRect = get_node_or_null("Container/AvatarLeft")
@onready var avatar_right: TextureRect = get_node_or_null("Container/AvatarRight")
@onready var label_nama: Label = $Container/PanelBox/Margin/VBox/LabelNama
@onready var dialogue_label: DialogueLabel = $Container/PanelBox/Margin/VBox/LabelTeks
@onready var label_indikator: Label = $Container/Indikator
@onready var voice_player: AudioStreamPlayer = get_node_or_null("VoicePlayer")

const PORTRAITS: Dictionary = {
	"mc": preload("res://assets/characters/main_character/splash_art/mc_idle.png"),
	"prof": preload("res://assets/characters/side_characters_npc/professor/splash_art/prof_portrait_idle.png"),
	"intan": preload("res://assets/characters/side_characters_npc/resepsionis/splash_art/intan_idle.png"),
	"wielino": preload("res://assets/characters/side_characters_npc/npc/splash_art/wielino_idle.png"),
	"reva": preload("res://assets/characters/side_characters_npc/npc/splash_art/reva_idle.png"),
	"bodyguard": preload("res://assets/characters/side_characters_npc/bodyguard/splash_art/bodyguard_idle.png"),
}

const VOICE_BANKS: Dictionary = {
	"mc": [
		preload("res://assets/audio/sfx/voices/voice_mc_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_mc_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_mc_3.wav"),
	],
	"mc_thought": [
		preload("res://assets/audio/sfx/voices/voice_mc_thought_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_mc_thought_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_mc_thought_3.wav"),
	],
	"prof": [
		preload("res://assets/audio/sfx/voices/voice_prof_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_prof_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_prof_3.wav"),
	],
	"intan": [
		preload("res://assets/audio/sfx/voices/voice_intan_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_intan_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_intan_3.wav"),
	],
	"wielino": [
		preload("res://assets/audio/sfx/voices/voice_wielino_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_wielino_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_wielino_3.wav"),
	],
	"reva": [
		preload("res://assets/audio/sfx/voices/voice_reva_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_reva_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_reva_3.wav"),
	],
	"bodyguard": [
		preload("res://assets/audio/sfx/voices/voice_bodyguard_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_bodyguard_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_bodyguard_3.wav"),
	],
	"mamah": [
		preload("res://assets/audio/sfx/voices/voice_mamah_1.wav"),
		preload("res://assets/audio/sfx/voices/voice_mamah_2.wav"),
		preload("res://assets/audio/sfx/voices/voice_mamah_3.wav"),
	],
}

const COLOR_SPEAKING: Color = Color(1.0, 1.0, 1.0, 1.0)
const COLOR_DIMMED: Color = Color(0.42, 0.42, 0.46, 1.0)

const OFFSET_TOP_NORMAL: float = -195.0
const OFFSET_BOTTOM_NORMAL: float = -15.0
const VOICE_BLIP_INTERVAL: float = 0.056
const BASE_SECONDS_PER_STEP: float = 0.02
const BASE_SECONDS_PER_PAUSE: float = 0.25

var _sedang_tampil: bool = false
var _sedang_mengetik: bool = false
var _input_terjeda: bool = false
var _waktu_indikator: float = 0.0
var _tween_anim: Tween = null
var _callback_tutup: Callable = Callable()

var _auto_aktif: bool = false
var _speed_2x_aktif: bool = false
var _auto_timer: float = 0.0
var _teks_panjang_aktif: int = 0
var _control_bar: HBoxContainer = null
var _btn_speed: Button = null
var _btn_auto: Button = null
var _btn_skip: Button = null
var _sb_ctrl_normal: StyleBoxFlat = null
var _sb_ctrl_hover: StyleBoxFlat = null
var _sb_ctrl_active: StyleBoxFlat = null
var _sb_ctrl_disabled: StyleBoxFlat = null

var _left_char: String = ""
var _right_char: String = ""
var _active_slot: String = "" # "left", "right", or ""
var _active_voice: String = "mc"
var _voice_cooldown: float = 0.0
var _voice_seq_idx: int = 0

var _choice_box: VBoxContainer = null
var _choice_buttons: Array[Button] = []
var _daftar_pilihan_aktif: Array[String] = []
var _menunggu_pilihan: bool = false
var _pilihan_tampil: bool = false
var _indeks_pilihan: int = 0
var _hasil_pilihan: int = 0
var _sb_choice_normal: StyleBoxFlat = null
var _sb_choice_active: StyleBoxFlat = null
var _sb_choice_empty: StyleBoxEmpty = null

var dialogue_line: Variant:
	set(value):
		dialogue_line = value
		if value != null:
			var char_name: String = value.character if "character" in value and value.character != "" else "Prof. Reza Auditzy"
			var text_line: String = value.text if "text" in value else ""
			tampilkan_dialog(char_name, text_line)
		else:
			tutup_dialog()
	get:
		return dialogue_line

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 96
	visible = false
	if modal_blocker:
		modal_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if label_indikator:
		label_indikator.visible = false
	if _choice_box:
		_choice_box.visible = false
	_pilihan_tampil = false

	if voice_player:
		voice_player.bus = &"Voice"
		voice_player.max_polyphony = 4

	if dialogue_label:
		dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dialogue_label.justification_flags = TextServer.JUSTIFICATION_NONE
		dialogue_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		dialogue_label.started_typing.connect(_on_started_typing)
		dialogue_label.finished_typing.connect(_on_finished_typing)
		dialogue_label.spoke.connect(_on_dialogue_spoke)

	_siapkan_wadah_pilihan()
	_siapkan_bar_kontrol()

func _siapkan_bar_kontrol() -> void:
	_sb_ctrl_normal = StyleBoxFlat.new()
	_sb_ctrl_normal.bg_color = Color(0.05, 0.06, 0.09, 0.90)
	_sb_ctrl_normal.border_color = Color(0.84, 0.84, 0.88, 0.95)
	_sb_ctrl_normal.set_border_width_all(3)
	_sb_ctrl_normal.set_corner_radius_all(2)
	_sb_ctrl_normal.content_margin_left = 14.0
	_sb_ctrl_normal.content_margin_right = 14.0
	_sb_ctrl_normal.content_margin_top = 6.0
	_sb_ctrl_normal.content_margin_bottom = 6.0

	_sb_ctrl_hover = StyleBoxFlat.new()
	_sb_ctrl_hover.bg_color = Color(0.16, 0.13, 0.05, 0.96)
	_sb_ctrl_hover.border_color = Color(1.0, 0.86, 0.28, 1.0)
	_sb_ctrl_hover.set_border_width_all(3)
	_sb_ctrl_hover.set_corner_radius_all(2)
	_sb_ctrl_hover.content_margin_left = 14.0
	_sb_ctrl_hover.content_margin_right = 14.0
	_sb_ctrl_hover.content_margin_top = 6.0
	_sb_ctrl_hover.content_margin_bottom = 6.0

	_sb_ctrl_active = StyleBoxFlat.new()
	_sb_ctrl_active.bg_color = Color(0.98, 0.80, 0.18, 0.98)
	_sb_ctrl_active.border_color = Color(0.31, 0.17, 0.01, 1.0)
	_sb_ctrl_active.set_border_width_all(3)
	_sb_ctrl_active.set_corner_radius_all(2)
	_sb_ctrl_active.content_margin_left = 14.0
	_sb_ctrl_active.content_margin_right = 14.0
	_sb_ctrl_active.content_margin_top = 6.0
	_sb_ctrl_active.content_margin_bottom = 6.0

	_sb_ctrl_disabled = StyleBoxFlat.new()
	_sb_ctrl_disabled.bg_color = Color(0.06, 0.06, 0.08, 0.48)
	_sb_ctrl_disabled.border_color = Color(0.45, 0.45, 0.50, 0.45)
	_sb_ctrl_disabled.set_border_width_all(3)
	_sb_ctrl_disabled.set_corner_radius_all(2)
	_sb_ctrl_disabled.content_margin_left = 14.0
	_sb_ctrl_disabled.content_margin_right = 14.0
	_sb_ctrl_disabled.content_margin_top = 6.0
	_sb_ctrl_disabled.content_margin_bottom = 6.0

	_control_bar = HBoxContainer.new()
	_control_bar.name = "DialogueControlBar"
	_control_bar.anchor_left = 1.0
	_control_bar.anchor_right = 1.0
	_control_bar.anchor_top = 0.0
	_control_bar.anchor_bottom = 0.0
	_control_bar.offset_left = -388.0
	_control_bar.offset_top = 18.0
	_control_bar.offset_right = -22.0
	_control_bar.offset_bottom = 64.0
	_control_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_control_bar.alignment = BoxContainer.ALIGNMENT_END
	_control_bar.add_theme_constant_override("separation", 10)
	_control_bar.visible = false
	add_child(_control_bar)

	_btn_speed = _buat_tombol_kontrol("BtnSpeed2X", "2X", Vector2(78, 42))
	_btn_speed.pressed.connect(_on_btn_speed_pressed)
	_control_bar.add_child(_btn_speed)

	_btn_auto = _buat_tombol_kontrol("BtnAuto", "AUTO", Vector2(96, 42))
	_btn_auto.pressed.connect(_on_btn_auto_pressed)
	_control_bar.add_child(_btn_auto)

	_btn_skip = _buat_tombol_kontrol("BtnSkipDialog", "SKIP >>", Vector2(118, 42))
	_btn_skip.pressed.connect(_on_btn_skip_pressed)
	_control_bar.add_child(_btn_skip)

	_perbarui_tampilan_bar_kontrol()

func _buat_tombol_kontrol(nama: String, teks: String, min_sz: Vector2) -> Button:
	var btn := Button.new()
	btn.name = nama
	btn.text = teks
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_PIXEL)
	btn.add_theme_font_size_override("font_size", 28)
	btn.add_theme_stylebox_override("focus", _sb_choice_empty)
	btn.add_to_group("dialog_passthrough_button")
	return btn

func _terapkan_gaya_tombol_kontrol(btn: Button, aktif: bool, nonaktif: bool = false) -> void:
	if btn == null:
		return
	btn.disabled = nonaktif
	if nonaktif:
		btn.add_theme_stylebox_override("normal", _sb_ctrl_disabled)
		btn.add_theme_stylebox_override("hover", _sb_ctrl_disabled)
		btn.add_theme_stylebox_override("pressed", _sb_ctrl_disabled)
		btn.add_theme_stylebox_override("disabled", _sb_ctrl_disabled)
		btn.add_theme_color_override("font_color", Color(0.62, 0.62, 0.66, 0.55))
		btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.62, 0.66, 0.55))
	elif aktif:
		btn.add_theme_stylebox_override("normal", _sb_ctrl_active)
		btn.add_theme_stylebox_override("hover", _sb_ctrl_active)
		btn.add_theme_stylebox_override("pressed", _sb_ctrl_active)
		btn.add_theme_color_override("font_color", Color(0.18, 0.10, 0.01, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(0.18, 0.10, 0.01, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.12, 0.06, 0.0, 1.0))
	else:
		btn.add_theme_stylebox_override("normal", _sb_ctrl_normal)
		btn.add_theme_stylebox_override("hover", _sb_ctrl_hover)
		btn.add_theme_stylebox_override("pressed", _sb_ctrl_active)
		btn.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.48, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.18, 0.10, 0.01, 1.0))

func _perbarui_tampilan_bar_kontrol() -> void:
	if _control_bar:
		_control_bar.visible = _sedang_tampil and not _input_terjeda
	if _btn_speed:
		_btn_speed.text = "2X ON" if _speed_2x_aktif else "2X"
		_terapkan_gaya_tombol_kontrol(_btn_speed, _speed_2x_aktif, false)
	if _btn_auto:
		_btn_auto.text = "AUTO ON" if _auto_aktif else "AUTO"
		_terapkan_gaya_tombol_kontrol(_btn_auto, _auto_aktif, _menunggu_pilihan)
	if _btn_skip:
		_btn_skip.text = "SKIP >>"
		_terapkan_gaya_tombol_kontrol(_btn_skip, false, _menunggu_pilihan)

func _terapkan_kecepatan_ketik() -> void:
	if dialogue_label == null:
		return
	var mult: float = 0.45 if _speed_2x_aktif else 1.0
	dialogue_label.seconds_per_step = BASE_SECONDS_PER_STEP * mult
	dialogue_label.seconds_per_pause_step = BASE_SECONDS_PER_PAUSE * mult

func _hitung_jeda_auto() -> float:
	var dasar: float = clampf(0.85 + float(_teks_panjang_aktif) * 0.012, 1.05, 2.2)
	return dasar * (0.5 if _speed_2x_aktif else 1.0)

func _on_btn_speed_pressed() -> void:
	if not _sedang_tampil or _input_terjeda:
		return
	_speed_2x_aktif = not _speed_2x_aktif
	Global.mainkan_ui_sfx("ui_click", -4.0, 0.04)
	_terapkan_kecepatan_ketik()
	if _auto_aktif and not _sedang_mengetik and not _menunggu_pilihan:
		_auto_timer = minf(_auto_timer, _hitung_jeda_auto())
	_perbarui_tampilan_bar_kontrol()

func _on_btn_auto_pressed() -> void:
	if not _sedang_tampil or _input_terjeda or _menunggu_pilihan:
		return
	_auto_aktif = not _auto_aktif
	Global.mainkan_ui_sfx("ui_click", -4.0, 0.04)
	if _auto_aktif and not _sedang_mengetik:
		_auto_timer = _hitung_jeda_auto()
	else:
		_auto_timer = 0.0
	_perbarui_tampilan_bar_kontrol()

func _on_btn_skip_pressed() -> void:
	if not _sedang_tampil or _input_terjeda or _menunggu_pilihan:
		return
	Global.mainkan_ui_sfx("ui_click", -4.0, 0.03)
	if Global.has_method("minta_skip_dialog"):
		Global.minta_skip_dialog()
	else:
		tutup_dialog_cepat_skip()

func tutup_dialog_cepat_skip() -> void:
	if not _sedang_tampil:
		return
	_sedang_tampil = false
	_sedang_mengetik = false
	_auto_timer = 0.0
	_menunggu_pilihan = false
	_pilihan_tampil = false
	_daftar_pilihan_aktif.clear()
	if dialogue_label:
		dialogue_label.is_typing = false
	if voice_player and voice_player.playing:
		voice_player.stop()
	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()
	if _choice_box:
		_choice_box.visible = false
	if label_indikator:
		label_indikator.visible = false
	if _control_bar:
		_control_bar.visible = false
	if modal_blocker:
		modal_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	if _callback_tutup.is_valid():
		var cb: Callable = _callback_tutup
		_callback_tutup = Callable()
		cb.call()
	dialog_ditutup.emit()

func _siapkan_wadah_pilihan() -> void:
	_sb_choice_normal = StyleBoxFlat.new()
	_sb_choice_normal.bg_color = Color(0.04, 0.04, 0.06, 0.96)
	_sb_choice_normal.border_color = Color(0.82, 0.82, 0.85, 1.0)
	_sb_choice_normal.set_border_width_all(4)
	_sb_choice_normal.set_corner_radius_all(2)
	_sb_choice_normal.content_margin_left = 18.0
	_sb_choice_normal.content_margin_right = 18.0
	_sb_choice_normal.content_margin_top = 10.0
	_sb_choice_normal.content_margin_bottom = 10.0

	_sb_choice_active = StyleBoxFlat.new()
	_sb_choice_active.bg_color = Color(0.14, 0.11, 0.04, 0.98)
	_sb_choice_active.border_color = Color(1.0, 0.86, 0.24, 1.0)
	_sb_choice_active.set_border_width_all(4)
	_sb_choice_active.set_corner_radius_all(2)
	_sb_choice_active.content_margin_left = 18.0
	_sb_choice_active.content_margin_right = 18.0
	_sb_choice_active.content_margin_top = 10.0
	_sb_choice_active.content_margin_bottom = 10.0

	_sb_choice_empty = StyleBoxEmpty.new()

	_choice_box = VBoxContainer.new()
	_choice_box.name = "ChoiceBox"
	_choice_box.anchor_left = 0.0
	_choice_box.anchor_right = 1.0
	_choice_box.anchor_top = 0.0
	_choice_box.anchor_bottom = 0.0
	_choice_box.offset_left = 220.0
	_choice_box.offset_right = -220.0
	_choice_box.offset_top = -178.0
	_choice_box.offset_bottom = -14.0
	_choice_box.alignment = BoxContainer.ALIGNMENT_END
	_choice_box.z_index = 10
	_choice_box.visible = false
	_choice_box.add_theme_constant_override("separation", 10)
	container_root.add_child(_choice_box)

func _bangun_tombol_pilihan() -> void:
	if _choice_box == null:
		return
	for c in _choice_box.get_children():
		_choice_box.remove_child(c)
		c.queue_free()
	_choice_buttons.clear()

	for i in range(_daftar_pilihan_aktif.size()):
		var btn := Button.new()
		btn.name = "BtnPilihan_%d" % i
		btn.custom_minimum_size = Vector2(0, 50)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_override("font", FONT_PIXEL)
		btn.add_theme_font_size_override("font_size", 32)
		btn.add_theme_stylebox_override("focus", _sb_choice_empty)
		var idx: int = i
		btn.mouse_entered.connect(func() -> void: _sorot_pilihan(idx, true))
		btn.pressed.connect(func() -> void: _konfirmasi_pilihan(idx))
		_choice_box.add_child(btn)
		_choice_buttons.append(btn)

	_indeks_pilihan = 0
	_perbarui_visual_pilihan()
	_pilihan_tampil = true
	_choice_box.visible = true
	_choice_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_choice_box, "modulate:a", 1.0, 0.14)

func _perbarui_visual_pilihan() -> void:
	for i in range(_choice_buttons.size()):
		var btn := _choice_buttons[i]
		var aktif := (i == _indeks_pilihan)
		var teks_asli := _daftar_pilihan_aktif[i] if i < _daftar_pilihan_aktif.size() else ""
		btn.text = ("> " + teks_asli) if aktif else ("  " + teks_asli)
		var sb: StyleBox = _sb_choice_active if aktif else _sb_choice_normal
		var fc: Color = Color(1.0, 0.94, 0.55, 1.0) if aktif else Color(0.95, 0.95, 0.97, 1.0)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", _sb_choice_active)
		btn.add_theme_stylebox_override("pressed", _sb_choice_active)
		btn.add_theme_color_override("font_color", fc)
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.55, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.98, 0.78, 1.0))

func _sorot_pilihan(idx: int, mainkan_sfx: bool) -> void:
	if not _pilihan_tampil or _choice_buttons.is_empty():
		return
	var baru := clampi(idx, 0, _choice_buttons.size() - 1)
	if baru != _indeks_pilihan:
		_indeks_pilihan = baru
		if mainkan_sfx:
			Global.mainkan_ui_sfx("ui_hover", -4.0, 0.03)
		_perbarui_visual_pilihan()

func _konfirmasi_pilihan(idx: int) -> void:
	if not _menunggu_pilihan or not _pilihan_tampil:
		return
	_hasil_pilihan = clampi(idx, 0, maxi(0, _daftar_pilihan_aktif.size() - 1))
	_menunggu_pilihan = false
	_pilihan_tampil = false
	_daftar_pilihan_aktif.clear()
	if _choice_box:
		_choice_box.visible = false
	pilihan_dipilih.emit(_hasil_pilihan)
	tutup_dialog()

func _process(delta: float) -> void:
	if not _sedang_tampil or _input_terjeda:
		return

	var dt := minf(delta, 0.05)
	if _voice_cooldown > 0.0:
		_voice_cooldown = maxf(0.0, _voice_cooldown - dt)

	if not _sedang_mengetik and label_indikator and label_indikator.visible:
		_waktu_indikator += dt * 4.0
		label_indikator.modulate.a = 0.4 + 0.6 * (0.5 + 0.5 * sin(_waktu_indikator))

	if _auto_aktif and not _sedang_mengetik and not _menunggu_pilihan:
		_auto_timer -= dt
		if _auto_timer <= 0.0:
			tutup_dialog()

func _on_started_typing() -> void:
	_sedang_mengetik = true
	_voice_cooldown = 0.0
	_auto_timer = 0.0
	if label_indikator:
		label_indikator.visible = false
	if _choice_box:
		_choice_box.visible = false
	_pilihan_tampil = false

func _on_finished_typing() -> void:
	_sedang_mengetik = false
	if _menunggu_pilihan and not _daftar_pilihan_aktif.is_empty():
		if label_indikator:
			label_indikator.visible = false
		_auto_timer = 0.0
		_bangun_tombol_pilihan()
	else:
		if label_indikator:
			label_indikator.visible = true
		if _auto_aktif:
			_auto_timer = _hitung_jeda_auto()
	_perbarui_tampilan_bar_kontrol()
	dialog_selesai_ketik.emit()

func _on_dialogue_spoke(letter: String, _letter_index: int, _speed: float) -> void:
	if not _sedang_mengetik or not _sedang_tampil or _input_terjeda:
		return
	if letter in [" ", "\n", "\t", ".", ",", "!", "?", ":", ";", "-", "\"", "'", "(", ")"]:
		return
	if _voice_cooldown <= 0.0:
		_mainkan_blip_suara()
		_voice_cooldown = VOICE_BLIP_INTERVAL * (0.65 if _speed_2x_aktif else 1.0)

func _mainkan_blip_suara() -> void:
	if voice_player == null:
		return
	var bank: Array = VOICE_BANKS.get(_active_voice, VOICE_BANKS.get("mc", []))
	if bank.is_empty():
		return
	_voice_seq_idx = (_voice_seq_idx + 1) % bank.size()
	var clip: AudioStream = bank[_voice_seq_idx] as AudioStream
	if clip == null:
		return
	voice_player.stream = clip
	voice_player.volume_db = -7.0 if _active_voice == "mc_thought" else -3.0
	voice_player.pitch_scale = randf_range(0.95, 1.05)
	voice_player.play()

func start(with_dialogue_resource: Variant = null, cue: String = "", extra_game_states: Array = []) -> void:
	if with_dialogue_resource != null and with_dialogue_resource.has_method("get_next_dialogue_line"):
		var line = await with_dialogue_resource.get_next_dialogue_line(cue, extra_game_states)
		if line:
			dialogue_line = line
			return
	tutup_dialog()

func apakah_tampil() -> bool:
	return _sedang_tampil

func set_input_terjeda(terjeda: bool) -> void:
	_input_terjeda = terjeda
	if dialogue_label:
		dialogue_label.process_mode = Node.PROCESS_MODE_DISABLED if terjeda else Node.PROCESS_MODE_INHERIT
	if terjeda and voice_player and voice_player.playing:
		voice_player.stop()
	_perbarui_tampilan_bar_kontrol()

func tutup_dialog_paksa() -> void:
	var sempat_tampil := _sedang_tampil or visible
	_sedang_tampil = false
	_sedang_mengetik = false
	_auto_timer = 0.0
	_input_terjeda = false
	_menunggu_pilihan = false
	_pilihan_tampil = false
	_daftar_pilihan_aktif.clear()
	_callback_tutup = Callable()
	if dialogue_label:
		dialogue_label.process_mode = Node.PROCESS_MODE_INHERIT
		dialogue_label.is_typing = false
	if voice_player and voice_player.playing:
		voice_player.stop()
	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()
	if _choice_box:
		_choice_box.visible = false
	if label_indikator:
		label_indikator.visible = false
	if _control_bar:
		_control_bar.visible = false
	if modal_blocker:
		modal_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	if sempat_tampil:
		dialog_ditutup.emit()

func _apakah_di_atas_tombol_passthrough(pos: Vector2) -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for node in tree.get_nodes_in_group("dialog_passthrough_button"):
		if node is Control and is_instance_valid(node) and node.is_visible_in_tree():
			if (node as Control).get_global_rect().has_point(pos):
				return true
	return false

static func resolve_character_key(raw_speaker: String) -> String:
	var n := raw_speaker.strip_edges().to_lower()
	if n == "" or n == "mc" or n.begins_with("mc ") or n.begins_with("mc("):
		return "mc"
	var p_name := ""
	if not Engine.is_editor_hint():
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.root:
			var g := tree.root.get_node_or_null("Global")
			if g != null:
				p_name = str(g.get("player_name")).strip_edges().to_lower()
	if p_name != "" and (n == p_name or n.begins_with(p_name + " (")):
		return "mc"
	if "prof" in n:
		return "prof"
	if "intan" in n or "resepsionis" in n:
		return "intan"
	if "wielino" in n or "peserta pria" in n:
		return "wielino"
	if "reva" in n or "peserta wanita" in n:
		return "reva"
	if "bodyguard" in n:
		return "bodyguard"
	if "mamah" in n:
		return "mamah"
	return ""

func _resolve_voice_key(speaker_key: String, raw_speaker: String) -> String:
	var lower := raw_speaker.to_lower()
	if speaker_key == "mc" and "dalam hati" in lower:
		return "mc_thought"
	if VOICE_BANKS.has(speaker_key):
		return speaker_key
	return "mc"

func _konfigurasi_potret(speaker_raw: String, partner_raw: String, show_portraits: bool) -> void:
	var speaker_key := resolve_character_key(speaker_raw)
	var partner_key := resolve_character_key(partner_raw) if partner_raw.strip_edges() != "" else ""
	_active_voice = _resolve_voice_key(speaker_key, speaker_raw)

	_left_char = ""
	_right_char = ""
	_active_slot = ""

	if show_portraits:
		# MC selalu di kanan; lawan bicara di kiri.
		if speaker_key == "mc":
			_right_char = "mc"
			_active_slot = "right"
			if partner_key != "" and PORTRAITS.has(partner_key):
				_left_char = partner_key
		elif PORTRAITS.has(speaker_key):
			_left_char = speaker_key
			_right_char = "mc"
			_active_slot = "left"
		elif partner_key == "mc":
			# Karakter tanpa splash art (misal Mamah) tetap tampilkan MC di kanan.
			_right_char = "mc"
			_active_slot = ""

	if avatar_left:
		avatar_left.visible = _left_char != "" and PORTRAITS.has(_left_char)
		avatar_left.modulate = COLOR_SPEAKING if _active_slot == "left" else COLOR_DIMMED
	if avatar_right:
		avatar_right.visible = _right_char != "" and PORTRAITS.has(_right_char)
		avatar_right.modulate = COLOR_SPEAKING if _active_slot == "right" else COLOR_DIMMED

	_perbarui_tekstur_potret()

func _perbarui_tekstur_potret() -> void:
	if avatar_left and avatar_left.visible:
		avatar_left.texture = PORTRAITS.get(_left_char, null) as Texture2D
	if avatar_right and avatar_right.visible:
		avatar_right.texture = PORTRAITS.get(_right_char, null) as Texture2D

func tampilkan_dialog_async(nama_karakter: String = "Prof. Reza Auditzy", teks: String = "", partner: String = "", show_portraits: bool = true) -> void:
	_menunggu_pilihan = false
	_pilihan_tampil = false
	_daftar_pilihan_aktif.clear()
	tampilkan_dialog(nama_karakter, teks, Callable(), partner, show_portraits)
	await dialog_ditutup

func tampilkan_pilihan_async(nama_karakter: String, teks: String, pilihan: Array[String], partner: String = "", show_portraits: bool = true) -> int:
	_hasil_pilihan = 0
	_daftar_pilihan_aktif = pilihan.duplicate()
	_menunggu_pilihan = not _daftar_pilihan_aktif.is_empty()
	_pilihan_tampil = false
	_indeks_pilihan = 0
	tampilkan_dialog(nama_karakter, teks, Callable(), partner, show_portraits)
	await dialog_ditutup
	return _hasil_pilihan

func _rapikan_teks_dialog(raw: String) -> String:
	var s := raw.replace("{nama_mc}", Global.get_player_name())
	# Ganti tanda baca non-ASCII agar Pixeltype.ttf tidak fallback ke font sistem.
	s = s.replace("—", " - ").replace("–", " - ").replace("―", " - ").replace("−", "-")
	s = s.replace("…", "...").replace("“", "\"").replace("”", "\"").replace("‘", "'").replace("’", "'")
	s = s.replace("\r\n", " ").replace("\r", " ").replace("\n", " ").replace("\t", " ")
	s = s.strip_edges()
	while "  " in s:
		s = s.replace("  ", " ")
	return s

func _format_nama_pembicara(nama_karakter: String) -> String:
	var nama_tampil := nama_karakter.replace("{nama_mc}", Global.get_player_name())
	var nama_input := Global.player_name.strip_edges()
	if nama_input != "":
		if nama_tampil == "MC":
			return nama_input
		elif nama_tampil == "MC (Dalam Hati)":
			return "%s (Dalam Hati)" % nama_input
	return nama_tampil

func tampilkan_dialog(nama_karakter: String = "Prof. Reza Auditzy", teks: String = "", on_tutup: Callable = Callable(), partner: String = "", show_portraits: bool = true) -> void:
	_sedang_tampil = true
	visible = true
	if modal_blocker:
		modal_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_callback_tutup = on_tutup
	_waktu_indikator = 0.0
	_sedang_mengetik = true
	_voice_cooldown = 0.0

	var teks_final := _rapikan_teks_dialog(teks)
	var nama_final := _format_nama_pembicara(nama_karakter)
	_teks_panjang_aktif = teks_final.length()
	_auto_timer = 0.0
	_konfigurasi_potret(nama_karakter, partner, show_portraits)

	if label_nama:
		label_nama.text = nama_final

	if label_indikator:
		label_indikator.visible = false
	if _choice_box:
		_choice_box.visible = false
	_pilihan_tampil = false
	_perbarui_tampilan_bar_kontrol()

	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()

	container_root.modulate.a = 0.0
	container_root.offset_top = OFFSET_TOP_NORMAL
	container_root.offset_bottom = OFFSET_BOTTOM_NORMAL

	_tween_anim = create_tween()
	_tween_anim.tween_property(container_root, "modulate:a", 1.0, 0.15)

	if dialogue_label:
		dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dialogue_label.justification_flags = TextServer.JUSTIFICATION_NONE
		dialogue_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		_terapkan_kecepatan_ketik()
		var line := DialogueLine.new()
		line.character = nama_final
		line.text = teks_final
		dialogue_label.dialogue_line = line
		dialogue_label.type_out()

	dialog_dibuka.emit()

func lewati_ketik() -> void:
	if _sedang_mengetik and dialogue_label:
		dialogue_label.skip_typing()
		_on_finished_typing()

func tutup_dialog() -> void:
	if not _sedang_tampil:
		return
	Global.mainkan_ui_sfx("ui_click", -5.0, 0.04)
	_sedang_tampil = false
	_sedang_mengetik = false
	_auto_timer = 0.0
	_menunggu_pilihan = false
	_pilihan_tampil = false
	_daftar_pilihan_aktif.clear()
	if _choice_box:
		_choice_box.visible = false
	if _control_bar:
		_control_bar.visible = false
	if modal_blocker:
		modal_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()

	_tween_anim = create_tween()
	_tween_anim.tween_property(container_root, "modulate:a", 0.0, 0.12)
	_tween_anim.chain().tween_callback(func():
		visible = false
		if _callback_tutup.is_valid():
			var cb: Callable = _callback_tutup
			_callback_tutup = Callable()
			cb.call()
		dialog_ditutup.emit()
	)

func _input(event: InputEvent) -> void:
	if not _sedang_tampil or _input_terjeda:
		return

	if (event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch) and _apakah_di_atas_tombol_passthrough(event.position):
		return

	# Jangan serap event mouse saat tombol pilihan sedang tampil.
	if _menunggu_pilihan:
		if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch:
			return
		get_viewport().set_input_as_handled()
		if _sedang_mengetik or not _pilihan_tampil:
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var total := _choice_buttons.size()
			if total <= 0:
				return
			if event.keycode == KEY_UP or event.is_action_pressed("move_up", false):
				_sorot_pilihan((_indeks_pilihan - 1 + total) % total, true)
			elif event.keycode == KEY_DOWN or event.is_action_pressed("move_down", false):
				_sorot_pilihan((_indeks_pilihan + 1) % total, true)
			elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F, KEY_E] or event.is_action_pressed("action", false):
				_konfirmasi_pilihan(_indeks_pilihan)
		return

	get_viewport().set_input_as_handled()

	# Blokir skip/tutup selama teks masih diketik.
	if _sedang_mengetik:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tutup_dialog()
	elif event is InputEventScreenTouch and event.pressed:
		tutup_dialog()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_F, KEY_E, KEY_ESCAPE] or event.is_action_pressed("action", false):
			tutup_dialog()
