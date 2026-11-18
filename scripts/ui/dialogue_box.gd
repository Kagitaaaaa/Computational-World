extends CanvasLayer

signal dialog_dibuka
signal dialog_ditutup
signal dialog_selesai_ketik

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

var _sedang_tampil: bool = false
var _sedang_mengetik: bool = false
var _waktu_indikator: float = 0.0
var _tween_anim: Tween = null
var _callback_tutup: Callable = Callable()

var _left_char: String = ""
var _right_char: String = ""
var _active_slot: String = "" # "left", "right", or ""
var _active_voice: String = "mc"
var _voice_cooldown: float = 0.0
var _voice_seq_idx: int = 0

# Dukungan bawaan DialogueManager addon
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

func _process(delta: float) -> void:
	if not _sedang_tampil:
		return

	var dt := minf(delta, 0.05)
	if _voice_cooldown > 0.0:
		_voice_cooldown = maxf(0.0, _voice_cooldown - dt)

	if not _sedang_mengetik and label_indikator and label_indikator.visible:
		_waktu_indikator += dt * 4.0
		label_indikator.modulate.a = 0.4 + 0.6 * (0.5 + 0.5 * sin(_waktu_indikator))

func _on_started_typing() -> void:
	_sedang_mengetik = true
	_voice_cooldown = 0.0
	if label_indikator:
		label_indikator.visible = false

func _on_finished_typing() -> void:
	_sedang_mengetik = false
	if label_indikator:
		label_indikator.visible = true
	dialog_selesai_ketik.emit()

func _on_dialogue_spoke(letter: String, _letter_index: int, _speed: float) -> void:
	if not _sedang_mengetik or not _sedang_tampil:
		return
	if letter in [" ", "\n", "\t", ".", ",", "!", "?", ":", ";", "-", "\"", "'", "(", ")"]:
		return
	if _voice_cooldown <= 0.0:
		_mainkan_blip_suara()
		_voice_cooldown = VOICE_BLIP_INTERVAL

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
		if speaker_key == "mc":
			# Aturan wajib: MC selalu di KANAN; lawan bicara (jika ada) di KIRI dan menghitam
			_right_char = "mc"
			_active_slot = "right"
			if partner_key != "" and PORTRAITS.has(partner_key):
				_left_char = partner_key
		elif PORTRAITS.has(speaker_key):
			# Pembicara selain MC (Prof, Intan, Wielino, Reva, Bodyguard) selalu di KIRI; MC di KANAN menghitam
			_left_char = speaker_key
			_right_char = "mc"
			_active_slot = "left"
		elif partner_key == "mc":
			# Kasus khusus karakter tanpa splash art (misal Mamah di akhir prolog) berbicara ke MC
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
	tampilkan_dialog(nama_karakter, teks, Callable(), partner, show_portraits)
	await dialog_ditutup

func _rapikan_teks_dialog(raw: String) -> String:
	var s := raw.replace("{nama_mc}", Global.get_player_name())
	# Ganti tanda baca Unicode non-ASCII (seperti em-dash '—') dengan ASCII murni agar Pixeltype.ttf tidak fallback ke font sistem yang tinggi barisnya 2x lipat!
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
	_konfigurasi_potret(nama_karakter, partner, show_portraits)

	if label_nama:
		label_nama.text = nama_final

	if label_indikator:
		label_indikator.visible = false

	# Posisi tetap diam di bawah tanpa animasi naik turun, cukup fade-in halus
	if _tween_anim and _tween_anim.is_running():
		_tween_anim.kill()

	container_root.modulate.a = 0.0
	container_root.offset_top = OFFSET_TOP_NORMAL
	container_root.offset_bottom = OFFSET_BOTTOM_NORMAL

	_tween_anim = create_tween()
	_tween_anim.tween_property(container_root, "modulate:a", 1.0, 0.15)

	# Integrasi resmi DialogueManager
	if dialogue_label:
		dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dialogue_label.justification_flags = TextServer.JUSTIFICATION_NONE
		dialogue_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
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
	if not _sedang_tampil:
		return

	# Konsumsi seluruh input agar tidak tembus ke game, puzzle, atau kontrol lainnya
	get_viewport().set_input_as_handled()

	# Jika masih mengetik teks, pemain tidak bisa memencet apa pun (tidak bisa lewati/skip/tutup)
	if _sedang_mengetik:
		return

	# Hanya setelah selesai membaca: tap / klik kiri atau tombol konfirmasi untuk menutup
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tutup_dialog()
	elif event is InputEventScreenTouch and event.pressed:
		tutup_dialog()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_F, KEY_E, KEY_ESCAPE]:
			tutup_dialog()
