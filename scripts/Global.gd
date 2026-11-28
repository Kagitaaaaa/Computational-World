extends Node

signal kontrol_berubah

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")
const SCENE_PAUSE_MENU: PackedScene = preload("res://scenes/ui/pause_menu.tscn")
const PATH_PENGATURAN := "user://pengaturan.cfg"

const CONTROL_ACTIONS: Array[Dictionary] = [
	{"action": "move_up", "label": "ATAS", "default_key": KEY_W},
	{"action": "move_down", "label": "BAWAH", "default_key": KEY_S},
	{"action": "move_left", "label": "KIRI", "default_key": KEY_A},
	{"action": "move_right", "label": "KANAN", "default_key": KEY_D},
	{"action": "sprint", "label": "LARI", "default_key": KEY_SHIFT},
	{"action": "action", "label": "INTERAKSI", "default_key": KEY_F},
	{"action": "hint", "label": "HINT", "default_key": KEY_H},
]

const MOUSE_BIND_BASE: int = 100000000
const MOUSE_BUTTONS_ALLOWED: Array[int] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_RIGHT,
	MOUSE_BUTTON_MIDDLE,
	MOUSE_BUTTON_XBUTTON1,
	MOUSE_BUTTON_XBUTTON2,
]

const BUS_BGM := "BGM"
const BUS_BGM_DUCK := "BGM_Duck"
const BUS_AMBIENCE := "Ambience"
const BUS_SFX := "SFX"
const BUS_UI := "UI"
const BUS_VOICE := "Voice"

const BGM_MAIN_MENU: AudioStream = preload("res://assets/audio/bgm/bgm_main_menu.ogg")
const BGM_PROLOG_LOBBY: AudioStream = preload("res://assets/audio/bgm/bgm_prolog_lobby.ogg")
const BGM_LANTAI_DEKOMPOSISI: AudioStream = preload("res://assets/audio/bgm/bgm_lantai_dekomposisi.ogg")
const BGM_LANTAI_POLA: AudioStream = preload("res://assets/audio/bgm/bgm_lantai_pola.ogg")
const BGM_LANTAI_ABSTRAKSI: AudioStream = preload("res://assets/audio/bgm/bgm_lantai_abstraksi.ogg")
const BGM_LANTAI_ALGORITMA: AudioStream = preload("res://assets/audio/bgm/bgm_lantai_algoritma.ogg")
const BGM_LANTAI_HASIL: AudioStream = preload("res://assets/audio/bgm/bgm_lantai_hasil.ogg")

const AMB_LOBBY_ROOM: AudioStream = preload("res://assets/audio/ambience/amb_lobby_room.ogg")
const AMB_TECH_HUM: AudioStream = preload("res://assets/audio/ambience/amb_tech_hum.ogg")

const SFX_LOOP_GEAR_SPIN: AudioStream = preload("res://assets/audio/sfx/puzzle/sfx_gear_spin_loop.ogg")

const BGM_LOOP_OFFSETS: Dictionary = {
	"res://assets/audio/bgm/bgm_main_menu.ogg": 20.2,
	"res://assets/audio/bgm/bgm_prolog_lobby.ogg": 23.6,
}

const SFX_STREAMS: Dictionary = {
	"splash_wok": preload("res://assets/audio/sfx/ui/sfx_splash_wok.wav"),
	"ui_hover": preload("res://assets/audio/sfx/ui/sfx_ui_hover.wav"),
	"ui_click": preload("res://assets/audio/sfx/ui/sfx_ui_click.wav"),
	"ui_open": preload("res://assets/audio/sfx/ui/sfx_ui_open.wav"),
	"ui_close": preload("res://assets/audio/sfx/ui/sfx_ui_close.wav"),
	"ui_slider_tick": preload("res://assets/audio/sfx/ui/sfx_ui_slider_tick.wav"),
	"ui_hint": preload("res://assets/audio/sfx/ui/sfx_ui_hint.wav"),
	"stage_clear": preload("res://assets/audio/sfx/ui/sfx_stage_clear.wav"),
	"form_error": preload("res://assets/audio/sfx/ui/sfx_form_error.wav"),
	"test_submit": preload("res://assets/audio/sfx/ui/sfx_test_submit.wav"),
	"interact": preload("res://assets/audio/sfx/world/sfx_interact.wav"),
	"door_open": preload("res://assets/audio/sfx/world/sfx_door_open.wav"),
	"door_unlock": preload("res://assets/audio/sfx/world/sfx_door_unlock.wav"),
	"door_sliding": preload("res://assets/audio/sfx/world/sfx_door_sliding.wav"),
	"elevator_move": preload("res://assets/audio/sfx/world/sfx_elevator_move.wav"),
	"sofa_sit": preload("res://assets/audio/sfx/world/sfx_sofa_sit.wav"),
	"bodyguard_vanish": preload("res://assets/audio/sfx/world/sfx_bodyguard_vanish.wav"),
	"cert_throw": preload("res://assets/audio/sfx/world/sfx_cert_throw.wav"),
	"cert_land": preload("res://assets/audio/sfx/world/sfx_cert_land.wav"),
	"comic_shock": preload("res://assets/audio/sfx/world/sfx_comic_shock.wav"),
	"dramatic_dun": preload("res://assets/audio/sfx/world/sfx_dramatic_dun.wav"),
	"comic_prank": preload("res://assets/audio/sfx/world/sfx_comic_prank.wav"),
	"wire_grab": preload("res://assets/audio/sfx/puzzle/sfx_wire_grab.wav"),
	"wire_connect": preload("res://assets/audio/sfx/puzzle/sfx_wire_connect.wav"),
	"power_on": preload("res://assets/audio/sfx/puzzle/sfx_power_on.wav"),
	"gear_remove": preload("res://assets/audio/sfx/puzzle/sfx_gear_remove.wav"),
	"gear_install": preload("res://assets/audio/sfx/puzzle/sfx_gear_install.wav"),
	"keycard_pickup": preload("res://assets/audio/sfx/puzzle/sfx_keycard_pickup.wav"),
	"scanner_ok": preload("res://assets/audio/sfx/puzzle/sfx_scanner_ok.wav"),
	"scanner_denied": preload("res://assets/audio/sfx/puzzle/sfx_scanner_denied.wav"),
	"monitor_open": preload("res://assets/audio/sfx/puzzle/sfx_monitor_open.wav"),
	"hologram_on": preload("res://assets/audio/sfx/puzzle/sfx_hologram_on.wav"),
	"book_open": preload("res://assets/audio/sfx/puzzle/sfx_book_open.wav"),
	"pc_beep": preload("res://assets/audio/sfx/puzzle/sfx_pc_beep.wav"),
	"keypad_press": preload("res://assets/audio/sfx/puzzle/sfx_keypad_press.wav"),
	"answer_correct": preload("res://assets/audio/sfx/puzzle/sfx_answer_correct.wav"),
	"answer_wrong": preload("res://assets/audio/sfx/puzzle/sfx_answer_wrong.wav"),
	"arcade_cmd": preload("res://assets/audio/sfx/puzzle/sfx_arcade_cmd.wav"),
	"arcade_undo": preload("res://assets/audio/sfx/puzzle/sfx_arcade_undo.wav"),
	"arcade_step": preload("res://assets/audio/sfx/puzzle/sfx_arcade_step.wav"),
	"arcade_bump": preload("res://assets/audio/sfx/puzzle/sfx_arcade_bump.wav"),
	"arcade_win": preload("res://assets/audio/sfx/puzzle/sfx_arcade_win.wav"),
	"alarm_jumpscare": preload("res://assets/audio/sfx/alarm_jumpscare.wav"),
	"speaker_chime": preload("res://assets/audio/sfx/speaker_chime.wav"),
}

var player_name: String = ""
var player_age: String = "18 Tahun"
var player_origin: String = "Sektor Pusat - Distrik 01"

var target_door_name: String = ""
var soal_aktif_lantai_2: Dictionary = {}
var kesulitan_aktif_lantai_2: String = ""
var camera_zoom: Vector2 = Vector2(0.85, 0.85)

var lantai1_kesulitan_aktif: String = ""
var lantai1_diagnosis_checked: bool = false
var lantai1_power_fixed: bool = false
var lantai1_gear_fixed: bool = false
var lantai1_has_keycard: bool = false
var lantai1_card_scanned: bool = false
var lantai1_lift_opened: bool = false
var lantai1_fusebox_layout: Dictionary = {}
var lantai1_katrol_layout: Dictionary = {}
var lantai1_fusebox_pairs: Dictionary = {} # int left_idx -> int right_idx
var lantai1_fusebox_breaker_on: bool = false
var lantai1_power_error: bool = false

var _dek_variasi_soal: Dictionary = {}
var _terakhir_variasi_soal: Dictionary = {}

var sedang_cutscene: bool = false
var _frame_tutup_dialog: int = -10
var _frame_tutup_popup: int = -10
var _skip_session_depth: int = 0
var _skip_sesi_aktif: bool = false
var _skip_custom_handler: Callable = Callable()
var main_menu_intro_dari_credits: bool = false
var main_menu_sertifikat_diperbarui: bool = false
var startup_intro_sudah_diputar: bool = false
var sedang_startup_splash: bool = false
var lewati_tutorial: bool = false

var tutorial_lorong_awal_done: bool = false
var tutorial_lorong_lift_done: bool = false
var tutorial_lorong_scanner_done: bool = false
var tutorial_room1_listrik_done: bool = false
var tutorial_room2_katrol_done: bool = false
var tutorial_room3_akses_done: bool = false
var tutorial_lorong_beres_done: bool = false
var tutorial_pola_masuk_done: bool = false
var tutorial_pola_hologram_done: bool = false
var tutorial_abstraksi_masuk_done: bool = false
var tutorial_algoritma_masuk_done: bool = false
var tutorial_algoritma_arcade_done: bool = false
var tutorial_lift1_done: bool = false
var tutorial_ui_diagnosis_done: bool = false
var tutorial_ui_fusebox_done: bool = false
var tutorial_ui_katrol_done: bool = false
var tutorial_ui_keycard_done: bool = false
var tutorial_ui_whiteboard_done: bool = false
var tutorial_ui_buku_done: bool = false
var tutorial_ui_komputer_done: bool = false
var tutorial_ui_keypad_done: bool = false

var _bgm_a: AudioStreamPlayer = null
var _bgm_b: AudioStreamPlayer = null
var _bgm_active_is_a: bool = true
var _tween_bgm: Tween = null

var _amb_a: AudioStreamPlayer = null
var _amb_b: AudioStreamPlayer = null
var _amb_active_is_a: bool = true
var _tween_amb: Tween = null

var _sfx_pool: Array[AudioStreamPlayer] = []
@warning_ignore("unused_private_class_variable")
var _sfx_pool_idx: int = 0
var _ui_pool: Array[AudioStreamPlayer] = []
@warning_ignore("unused_private_class_variable")
var _ui_pool_idx: int = 0
var _loop_players: Dictionary = {}

var _duck_dialog_aktif: bool = false
var _duck_pause_aktif: bool = false
var _tween_duck: Tween = null
var _tween_shake: Tween = null

var _transition_layer: CanvasLayer = null
var _banner_layer: CanvasLayer = null
var _banner_center: Control = null
var _pause_menu_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _banner_panel: Control = null
var _label_title: Label = null
var _label_subtitle: Label = null
var _tween_fade: Tween = null
var _tween_banner: Tween = null
var _last_scene_id: int = 0
var _sedang_transisi_manual: bool = false
var _volume: Dictionary = {BUS_BGM: 80.0, BUS_SFX: 80.0}
var _controls: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_siapkan_audio_bus()
	_siapkan_audio_players()
	_muat_pengaturan()
	_bangun_transition_ui()
	_bangun_pause_ui()
	_hubungkan_ducking_dialog()

func _exit_tree() -> void:
	for tw in [_tween_bgm, _tween_amb, _tween_duck, _tween_shake, _tween_fade, _tween_banner]:
		if tw and tw.is_running():
			tw.kill()
	for p: AudioStreamPlayer in [_bgm_a, _bgm_b, _amb_a, _amb_b] + _sfx_pool + _ui_pool:
		if p and is_instance_valid(p):
			p.stop()
			p.stream = null
	for k in _loop_players.keys():
		var lp := _loop_players.get(k) as AudioStreamPlayer
		if lp and is_instance_valid(lp):
			lp.stop()
			lp.stream = null
	_loop_players.clear()

func muat_data_json_kesulitan(path_json: String, fallback_res: JSON, kesulitan: String) -> Array:
	var data := _muat_dict_json(path_json, fallback_res)
	if data.is_empty():
		return []
	if data.has(kesulitan):
		var arr: Variant = data.get(kesulitan, [])
		if arr is Array:
			return (arr as Array).duplicate(true)
	return []

func muat_data_json_subgrup(path_json: String, fallback_res: JSON, subgrup: String, kesulitan: String) -> Array:
	var data := _muat_dict_json(path_json, fallback_res)
	if data.is_empty():
		return []
	var bag: Variant = data.get(subgrup, null)
	if typeof(bag) == TYPE_DICTIONARY and (bag as Dictionary).has(kesulitan):
		var arr: Variant = (bag as Dictionary).get(kesulitan, [])
		if arr is Array:
			return (arr as Array).duplicate(true)
	return []

func _muat_dict_json(path_json: String, fallback_res: JSON) -> Dictionary:
	var data: Variant = null
	if FileAccess.file_exists(path_json):
		var file := FileAccess.open(path_json, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				data = parsed
	if typeof(data) != TYPE_DICTIONARY and fallback_res != null and typeof(fallback_res.data) == TYPE_DICTIONARY:
		data = (fallback_res.data as Dictionary).duplicate(true)
	if typeof(data) == TYPE_DICTIONARY:
		return data as Dictionary
	push_error("File/resource puzzle tidak valid atau tidak ditemukan: " + path_json)
	return {}

func pilih_variasi_acak(kunci_grup: String, daftar: Array) -> Dictionary:
	if daftar.is_empty():
		return {}
	if daftar.size() == 1:
		return (daftar[0] as Dictionary).duplicate(true)

	var dek: Array = _dek_variasi_soal.get(kunci_grup, [])
	if dek.is_empty():
		randomize()
		var indeks_baru: Array = []
		for i in range(daftar.size()):
			indeks_baru.append(i)
		indeks_baru.shuffle()
		var terakhir: int = int(_terakhir_variasi_soal.get(kunci_grup, -1))
		if indeks_baru.size() > 1 and int(indeks_baru[0]) == terakhir:
			var swap_idx: int = 1 + (randi() % (indeks_baru.size() - 1))
			var tmp: int = int(indeks_baru[0])
			indeks_baru[0] = indeks_baru[swap_idx]
			indeks_baru[swap_idx] = tmp
		dek = indeks_baru

	var idx_terpilih: int = clampi(int(dek.pop_front()), 0, daftar.size() - 1)
	_dek_variasi_soal[kunci_grup] = dek
	_terakhir_variasi_soal[kunci_grup] = idx_terpilih
	return (daftar[idx_terpilih] as Dictionary).duplicate(true)

func _siapkan_audio_players() -> void:
	if _bgm_a == null:
		_bgm_a = AudioStreamPlayer.new()
		_bgm_a.name = "GlobalBGMPlayerA"
		_bgm_a.bus = &"BGM_Duck"
		_bgm_a.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_bgm_a)
	if _bgm_b == null:
		_bgm_b = AudioStreamPlayer.new()
		_bgm_b.name = "GlobalBGMPlayerB"
		_bgm_b.bus = &"BGM_Duck"
		_bgm_b.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_bgm_b)
	if _amb_a == null:
		_amb_a = AudioStreamPlayer.new()
		_amb_a.name = "GlobalAmbiencePlayerA"
		_amb_a.bus = &"Ambience"
		_amb_a.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_amb_a)
	if _amb_b == null:
		_amb_b = AudioStreamPlayer.new()
		_amb_b.name = "GlobalAmbiencePlayerB"
		_amb_b.bus = &"Ambience"
		_amb_b.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_amb_b)
	if _sfx_pool.is_empty():
		for i in range(8):
			var p := AudioStreamPlayer.new()
			p.name = "GlobalSFXPool_%d" % i
			p.bus = &"SFX"
			p.max_polyphony = 2
			add_child(p)
			_sfx_pool.append(p)
	if _ui_pool.is_empty():
		for i in range(6):
			var p := AudioStreamPlayer.new()
			p.name = "GlobalUIPool_%d" % i
			p.bus = &"UI"
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			p.max_polyphony = 2
			add_child(p)
			_ui_pool.append(p)

func _pastikan_loop_stream(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif stream is AudioStreamOggVorbis:
		var ogg := stream as AudioStreamOggVorbis
		ogg.loop = true
		var rp: String = ogg.resource_path
		if BGM_LOOP_OFFSETS.has(rp):
			ogg.loop_offset = float(BGM_LOOP_OFFSETS[rp])

func _bgm_aktif() -> AudioStreamPlayer:
	return _bgm_a if _bgm_active_is_a else _bgm_b

func _bgm_cadangan() -> AudioStreamPlayer:
	return _bgm_b if _bgm_active_is_a else _bgm_a

func _amb_aktif() -> AudioStreamPlayer:
	return _amb_a if _amb_active_is_a else _amb_b

func _amb_cadangan() -> AudioStreamPlayer:
	return _amb_b if _amb_active_is_a else _amb_a

func mainkan_bgm(stream: AudioStream = null, volume_db: float = -3.0, crossfade_dur: float = 0.9) -> void:
	if _bgm_a == null:
		_siapkan_audio_players()
	var target_stream := stream if stream != null else BGM_PROLOG_LOBBY
	if target_stream == null:
		return
	_pastikan_loop_stream(target_stream)

	var aktif := _bgm_aktif()
	var cadangan := _bgm_cadangan()
	if aktif and aktif.stream == target_stream and aktif.playing:
		# Jangan potong crossfade BGM yang sedang berjalan.
		if _tween_bgm and _tween_bgm.is_running():
			return
		if not is_equal_approx(aktif.volume_db, volume_db):
			var tw_vol := create_tween()
			tw_vol.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw_vol.tween_property(aktif, "volume_db", volume_db, 0.35)
		return

	if _tween_bgm and _tween_bgm.is_running():
		_tween_bgm.kill()

	_bgm_active_is_a = not _bgm_active_is_a
	cadangan.stream = target_stream
	var target_lin: float = db_to_linear(volume_db)
	if crossfade_dur <= 0.0 or not aktif.playing:
		aktif.stop()
		if crossfade_dur <= 0.0:
			cadangan.volume_db = volume_db
			cadangan.play()
			return
		cadangan.volume_linear = 0.0001
		cadangan.play()
		var dur_in := minf(1.2, crossfade_dur)
		_tween_bgm = create_tween()
		_tween_bgm.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_tween_bgm.tween_method(
			func(u: float) -> void:
				if is_instance_valid(cadangan):
					cadangan.volume_linear = maxf(0.0001, target_lin * sin(u * PI * 0.5)),
			0.0, 1.0, dur_in
		)
		return

	# Equal-power crossfade (cos/sin) agar volume tidak turun di tengah transisi.
	var old_player := aktif
	var new_player := cadangan
	var start_old_lin: float = db_to_linear(old_player.volume_db)
	new_player.volume_linear = 0.0001
	new_player.play()
	_tween_bgm = create_tween()
	_tween_bgm.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_bgm.tween_method(
		func(u: float) -> void:
			var ang := u * PI * 0.5
			if is_instance_valid(old_player):
				old_player.volume_linear = maxf(0.0001, start_old_lin * cos(ang))
			if is_instance_valid(new_player):
				new_player.volume_linear = maxf(0.0001, target_lin * sin(ang)),
		0.0, 1.0, crossfade_dur
	)
	_tween_bgm.tween_callback(func() -> void:
		if is_instance_valid(old_player):
			old_player.stop()
		if is_instance_valid(new_player):
			new_player.volume_db = volume_db
	)

func hentikan_bgm(fade_dur: float = 0.4) -> void:
	if _tween_bgm and _tween_bgm.is_running():
		_tween_bgm.kill()
	var aktif := _bgm_aktif()
	var cadangan := _bgm_cadangan()
	if cadangan and cadangan.playing:
		cadangan.stop()
	if aktif == null or not aktif.playing:
		return
	if fade_dur <= 0.0:
		aktif.stop()
		return
	_tween_bgm = create_tween()
	_tween_bgm.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_bgm.tween_property(aktif, "volume_db", -42.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_bgm.tween_callback(aktif.stop)

func mainkan_ambience(stream: AudioStream, volume_db: float = -6.0, crossfade_dur: float = 1.1) -> void:
	if _amb_a == null:
		_siapkan_audio_players()
	if stream == null:
		hentikan_ambience(crossfade_dur)
		return
	_pastikan_loop_stream(stream)

	var aktif := _amb_aktif()
	var cadangan := _amb_cadangan()
	if aktif and aktif.stream == stream and aktif.playing:
		return

	if _tween_amb and _tween_amb.is_running():
		_tween_amb.kill()

	_amb_active_is_a = not _amb_active_is_a
	cadangan.stream = stream
	cadangan.volume_db = -40.0
	cadangan.play()
	_tween_amb = create_tween().set_parallel(true)
	_tween_amb.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if aktif.playing:
		_tween_amb.tween_property(aktif, "volume_db", -42.0, crossfade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_amb.tween_property(cadangan, "volume_db", volume_db, crossfade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_amb.chain().tween_callback(aktif.stop)

func hentikan_ambience(fade_dur: float = 0.5) -> void:
	if _tween_amb and _tween_amb.is_running():
		_tween_amb.kill()
	var aktif := _amb_aktif()
	var cadangan := _amb_cadangan()
	if cadangan and cadangan.playing:
		cadangan.stop()
	if aktif == null or not aktif.playing:
		return
	if fade_dur <= 0.0:
		aktif.stop()
		return
	_tween_amb = create_tween()
	_tween_amb.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_amb.tween_property(aktif, "volume_db", -42.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_amb.tween_callback(aktif.stop)

func _ambil_player_dari_pool(pool: Array[AudioStreamPlayer], idx_ref: String) -> AudioStreamPlayer:
	for p in pool:
		if is_instance_valid(p) and not p.playing:
			return p
	var idx: int = int(get(idx_ref)) % pool.size()
	set(idx_ref, (idx + 1) % pool.size())
	return pool[idx]

func mainkan_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if _sfx_pool.is_empty():
		_siapkan_audio_players()
	if stream == null or _sfx_pool.is_empty():
		return
	var p := _ambil_player_dari_pool(_sfx_pool, "_sfx_pool_idx")
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()

func mainkan_sfx_id(id: String, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	var stream: AudioStream = SFX_STREAMS.get(id, null) as AudioStream
	if stream == null:
		return
	var pitch := 1.0 if pitch_jitter <= 0.0 else randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	mainkan_sfx(stream, volume_db, pitch)

func mainkan_ui_sfx(id: String, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	if _ui_pool.is_empty():
		_siapkan_audio_players()
	var stream: AudioStream = SFX_STREAMS.get(id, null) as AudioStream
	if stream == null or _ui_pool.is_empty():
		return
	var p := _ambil_player_dari_pool(_ui_pool, "_ui_pool_idx")
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 if pitch_jitter <= 0.0 else randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()

func mainkan_sfx_loop(key: String, stream: AudioStream, volume_db: float = -6.0, bus_name: StringName = &"SFX") -> void:
	if stream == null:
		return
	_pastikan_loop_stream(stream)
	var p: AudioStreamPlayer = _loop_players.get(key, null) as AudioStreamPlayer
	if p == null or not is_instance_valid(p):
		p = AudioStreamPlayer.new()
		p.name = "LoopSFX_" + key
		add_child(p)
		_loop_players[key] = p
	p.bus = bus_name
	p.stream = stream
	p.volume_db = volume_db
	if not p.playing:
		p.play()

func hentikan_sfx_loop(key: String, fade_dur: float = 0.2) -> void:
	var p: AudioStreamPlayer = _loop_players.get(key, null) as AudioStreamPlayer
	if p == null or not is_instance_valid(p) or not p.playing:
		return
	if fade_dur <= 0.0:
		p.stop()
		return
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(p, "volume_db", -42.0, fade_dur)
	tw.tween_callback(p.stop)

func _siapkan_audio_bus() -> void:
	var definisi := [
		[BUS_BGM, &"Master"],
		[BUS_BGM_DUCK, &"BGM"],
		[BUS_AMBIENCE, &"BGM"],
		[BUS_SFX, &"Master"],
		[BUS_UI, &"SFX"],
		[BUS_VOICE, &"SFX"],
	]
	for item in definisi:
		var nama: String = item[0]
		var target_send: StringName = item[1]
		if AudioServer.get_bus_index(nama) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, nama)
			AudioServer.set_bus_send(idx, target_send)

func _hubungkan_ducking_dialog() -> void:
	var db := dapatkan_dialogue_box()
	if db == null:
		return
	if db.has_signal("dialog_dibuka") and not db.dialog_dibuka.is_connected(_on_dialog_dibuka_duck):
		db.dialog_dibuka.connect(_on_dialog_dibuka_duck)
	if db.has_signal("dialog_ditutup") and not db.dialog_ditutup.is_connected(_on_dialog_ditutup_duck):
		db.dialog_ditutup.connect(_on_dialog_ditutup_duck)

func _on_dialog_dibuka_duck() -> void:
	atur_duck_bgm(true)

func _on_dialog_ditutup_duck() -> void:
	atur_duck_bgm(false)

func atur_duck_bgm(aktif: bool, durasi: float = 0.25) -> void:
	_duck_dialog_aktif = aktif
	_perbarui_duck_bus(durasi)

func atur_duck_pause(aktif: bool, durasi: float = 0.2) -> void:
	_duck_pause_aktif = aktif
	_perbarui_duck_bus(durasi)

func _perbarui_duck_bus(durasi: float = 0.25) -> void:
	var idx := AudioServer.get_bus_index(BUS_BGM_DUCK)
	if idx == -1:
		return
	var target_db := (-5.5 if _duck_dialog_aktif else 0.0) + (-3.0 if _duck_pause_aktif else 0.0)
	var from_db := AudioServer.get_bus_volume_db(idx)
	if _tween_duck and _tween_duck.is_running():
		_tween_duck.kill()
	if durasi <= 0.0:
		AudioServer.set_bus_volume_db(idx, target_db)
		return
	_tween_duck = create_tween()
	_tween_duck.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_duck.tween_method(
		func(db: float) -> void: AudioServer.set_bus_volume_db(idx, db),
		from_db,
		target_db,
		durasi
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func ambil_volume(bus_name: String) -> float:
	return _volume.get(bus_name, 80.0)

func atur_volume(bus_name: String, persen: float) -> void:
	persen = clampf(persen, 0.0, 100.0)
	_volume[bus_name] = persen
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var gain := clampf(persen / 100.0, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, gain <= 0.0)
	if gain > 0.0:
		AudioServer.set_bus_volume_linear(idx, gain * gain)

func guncang_kamera_aktif(durasi: float = 0.24, kekuatan: float = 6.5) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_2d()
	if cam == null or not is_instance_valid(cam):
		return
	if _tween_shake and _tween_shake.is_running():
		_tween_shake.kill()
	var fase := {"t": 0.0}
	_tween_shake = create_tween()
	_tween_shake.set_ignore_time_scale(true)
	_tween_shake.tween_method(
		func(u: float) -> void:
			if not is_instance_valid(cam):
				return
			fase["t"] = float(fase["t"]) + 0.42
			var decay := (1.0 - u) * (1.0 - u)
			var tt := float(fase["t"])
			cam.offset = Vector2(
				kekuatan * decay * sin(tt * 1.7),
				kekuatan * 0.7 * decay * sin(tt * 2.3)
			),
		0.0,
		1.0,
		durasi
	)
	_tween_shake.tween_callback(func() -> void:
		if is_instance_valid(cam):
			cam.offset = Vector2.ZERO
	)

func _perbarui_audio_untuk_scene(scene_path: String) -> void:
	var sp := scene_path.to_lower()
	if sp == "":
		return
	if sp.ends_with("main_menu.tscn"):
		if not sedang_startup_splash:
			mainkan_bgm(BGM_MAIN_MENU, -3.0, 0.9)
		hentikan_ambience(0.5)
	elif sp.ends_with("prolog_scene.tscn"):
		hentikan_bgm(0.2)
		hentikan_ambience(0.2)
	elif sp.ends_with("lobby_room.tscn"):
		mainkan_bgm(BGM_PROLOG_LOBBY, -3.0, 1.0)
		mainkan_ambience(AMB_LOBBY_ROOM, -6.0, 1.1)
	elif "dekomposisi" in sp or "room_1_" in sp or "room_2_" in sp or "room_3_" in sp or sp.ends_with("main_room.tscn"):
		mainkan_bgm(BGM_LANTAI_DEKOMPOSISI, -4.0, 1.1)
		mainkan_ambience(AMB_TECH_HUM, -6.0, 1.1)
	elif "pola_room.tscn" in sp:
		mainkan_bgm(BGM_LANTAI_POLA, -4.0, 1.1)
		mainkan_ambience(AMB_TECH_HUM, -6.0, 1.1)
	elif "abstraksi_room.tscn" in sp:
		mainkan_bgm(BGM_LANTAI_ABSTRAKSI, -4.0, 1.1)
		mainkan_ambience(AMB_TECH_HUM, -6.0, 1.1)
	elif "algoritma_room.tscn" in sp:
		mainkan_bgm(BGM_LANTAI_ALGORITMA, -4.0, 1.1)
		mainkan_ambience(AMB_TECH_HUM, -6.0, 1.1)
	elif "hasil_room.tscn" in sp or "lantai_5" in sp:
		mainkan_bgm(BGM_LANTAI_HASIL, -3.0, 1.1)
		mainkan_ambience(AMB_LOBBY_ROOM, -7.0, 1.1)
	elif "credit_scene.tscn" in sp:
		mainkan_bgm(BGM_LANTAI_HASIL, -3.5, 0.9)
		hentikan_ambience(0.6)
	elif "lift_room.tscn" in sp:
		mainkan_ambience(AMB_LOBBY_ROOM, -6.0, 1.0)
		var aktif := _bgm_aktif()
		if aktif == null or not aktif.playing:
			mainkan_bgm(BGM_PROLOG_LOBBY, -4.0, 1.0)

func simpan_pengaturan() -> void:
	var cfg := ConfigFile.new()
	for nama in _volume:
		cfg.set_value("audio", nama, _volume[nama])
	for item in CONTROL_ACTIONS:
		var act: String = str(item["action"])
		cfg.set_value("controls", act, int(_controls.get(act, int(item["default_key"]))))
	cfg.save(PATH_PENGATURAN)

func encode_mouse_button(btn_index: int) -> int:
	return MOUSE_BIND_BASE + btn_index

func is_mouse_binding(code: int) -> bool:
	return code > MOUSE_BIND_BASE and (code - MOUSE_BIND_BASE) in MOUSE_BUTTONS_ALLOWED

func decode_mouse_button(code: int) -> int:
	return code - MOUSE_BIND_BASE

func _muat_pengaturan() -> void:
	var cfg := ConfigFile.new()
	var ok := cfg.load(PATH_PENGATURAN) == OK
	for nama in _volume.keys():
		atur_volume(nama, cfg.get_value("audio", nama, _volume[nama]) if ok else _volume[nama])
	_controls.clear()
	for item in CONTROL_ACTIONS:
		var act: String = str(item["action"])
		var def_key: int = int(item["default_key"])
		var saved_key: int = int(cfg.get_value("controls", act, def_key)) if ok else def_key
		if not is_mouse_binding(saved_key) and (saved_key <= 0 or saved_key == KEY_ESCAPE or saved_key == KEY_UNKNOWN or saved_key == KEY_META):
			saved_key = def_key
		_controls[act] = saved_key
		_terapkan_tombol_ke_inputmap(act, saved_key)

func _terapkan_tombol_ke_inputmap(action_name: String, binding_code: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var hapus: Array[InputEvent] = []
	for ev in InputMap.action_get_events(action_name):
		if ev == null or ev is InputEventKey or ev is InputEventMouseButton:
			hapus.append(ev)
	for ev in hapus:
		if ev != null:
			InputMap.action_erase_event(action_name, ev)
	if is_mouse_binding(binding_code):
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = decode_mouse_button(binding_code) as MouseButton
		InputMap.action_add_event(action_name, mouse_ev)
	else:
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = binding_code as Key
		key_ev.keycode = KEY_NONE
		InputMap.action_add_event(action_name, key_ev)

func ambil_keycode_kontrol(action_name: String) -> int:
	if _controls.has(action_name):
		return int(_controls[action_name])
	for item in CONTROL_ACTIONS:
		if str(item["action"]) == action_name:
			return int(item["default_key"])
	return KEY_NONE

func apakah_tombol_mouse_kiri(action_name: String) -> bool:
	return ambil_keycode_kontrol(action_name) == encode_mouse_button(MOUSE_BUTTON_LEFT)

func apakah_klik_ui_hud_atau_tombol() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var hovered := vp.gui_get_hovered_control()
	if hovered != null and is_instance_valid(hovered):
		if hovered is BaseButton or hovered is LineEdit or hovered is TextEdit or hovered is Slider or hovered is ScrollBar:
			return true
	return false

func apakah_aksi_ditekan_dunia() -> bool:
	if not Input.is_action_just_pressed("action"):
		return false
	if apakah_tombol_mouse_kiri("action") and apakah_klik_ui_hud_atau_tombol():
		return false
	return true

func apakah_event_tutup_ui_aksi(event: InputEvent, frame_buka: int) -> bool:
	if Engine.get_process_frames() <= frame_buka:
		return false
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		return false
	return event.is_action_pressed("action", false)

func ambil_nama_tombol(action_name: String) -> String:
	return nama_keycode_singkat(ambil_keycode_kontrol(action_name))

func nama_keycode_singkat(code: int) -> String:
	if is_mouse_binding(code):
		match decode_mouse_button(code):
			MOUSE_BUTTON_LEFT: return "KLIK KIRI"
			MOUSE_BUTTON_RIGHT: return "KLIK KANAN"
			MOUSE_BUTTON_MIDDLE: return "KLIK TGH"
			MOUSE_BUTTON_XBUTTON1: return "MOUSE 4"
			MOUSE_BUTTON_XBUTTON2: return "MOUSE 5"
			_: return "MOUSE"
	match code:
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_SPACE: return "SPASI"
		KEY_ENTER, KEY_KP_ENTER: return "ENTER"
		KEY_TAB: return "TAB"
		KEY_BACKSPACE: return "BKSP"
		KEY_CAPSLOCK: return "CAPS"
		KEY_INSERT: return "INS"
		KEY_DELETE: return "DEL"
		KEY_HOME: return "HOME"
		KEY_END: return "END"
		KEY_PAGEUP: return "PGUP"
		KEY_PAGEDOWN: return "PGDN"
		KEY_PRINT: return "PRTSC"
		KEY_SCROLLLOCK: return "SCRLK"
		KEY_PAUSE: return "PAUSE"
		KEY_NUMLOCK: return "NUMLK"
		KEY_UP: return "UP"
		KEY_DOWN: return "DOWN"
		KEY_LEFT: return "LEFT"
		KEY_RIGHT: return "RIGHT"
		KEY_KP_0: return "NUM 0"
		KEY_KP_1: return "NUM 1"
		KEY_KP_2: return "NUM 2"
		KEY_KP_3: return "NUM 3"
		KEY_KP_4: return "NUM 4"
		KEY_KP_5: return "NUM 5"
		KEY_KP_6: return "NUM 6"
		KEY_KP_7: return "NUM 7"
		KEY_KP_8: return "NUM 8"
		KEY_KP_9: return "NUM 9"
		KEY_KP_ADD: return "NUM +"
		KEY_KP_SUBTRACT: return "NUM -"
		KEY_KP_MULTIPLY: return "NUM *"
		KEY_KP_DIVIDE: return "NUM /"
		KEY_KP_PERIOD: return "NUM ."
		KEY_MINUS: return "-"
		KEY_EQUAL: return "="
		KEY_BRACKETLEFT: return "["
		KEY_BRACKETRIGHT: return "]"
		KEY_BACKSLASH: return "\\"
		KEY_SEMICOLON: return ";"
		KEY_APOSTROPHE: return "'"
		KEY_COMMA: return ","
		KEY_PERIOD: return "."
		KEY_SLASH: return "/"
		KEY_QUOTELEFT: return "`"
		_:
			var s := OS.get_keycode_string(code as Key).strip_edges().to_upper()
			return s if s != "" else "?"

func format_prompt_aksi() -> String:
	return "[Tekan %s]" % ambil_nama_tombol("action")

func ubah_tombol_kontrol(action_name: String, binding_code: int) -> Dictionary:
	var valid_action := false
	for item in CONTROL_ACTIONS:
		if str(item["action"]) == action_name:
			valid_action = true
			break
	if not valid_action:
		return {"ok": false, "pesan": "Aksi tidak dikenal!"}
	var valid_mouse := is_mouse_binding(binding_code)
	if not valid_mouse and (binding_code <= 0 or binding_code in [KEY_NONE, KEY_UNKNOWN, KEY_ESCAPE, KEY_META]):
		return {"ok": false, "pesan": "Tombol tersebut tidak dapat digunakan!"}

	var old_key: int = ambil_keycode_kontrol(action_name)
	if old_key == binding_code:
		return {"ok": true, "swapped_label": "", "pesan": "Tombol tetap %s." % nama_keycode_singkat(binding_code)}

	var swapped_label := ""
	for item in CONTROL_ACTIONS:
		var other_act: String = str(item["action"])
		if other_act != action_name and ambil_keycode_kontrol(other_act) == binding_code:
			_controls[other_act] = old_key
			_terapkan_tombol_ke_inputmap(other_act, old_key)
			swapped_label = str(item["label"])
			break

	_controls[action_name] = binding_code
	_terapkan_tombol_ke_inputmap(action_name, binding_code)
	simpan_pengaturan()
	kontrol_berubah.emit()
	if swapped_label != "":
		return {
			"ok": true,
			"swapped_label": swapped_label,
			"pesan": "Disimpan! Ditukar dengan %s." % swapped_label
		}
	return {"ok": true, "swapped_label": "", "pesan": "Kontrol diperbarui: %s" % nama_keycode_singkat(binding_code)}

func reset_kontrol_default() -> void:
	for item in CONTROL_ACTIONS:
		var act: String = str(item["action"])
		var def_key: int = int(item["default_key"])
		_controls[act] = def_key
		_terapkan_tombol_ke_inputmap(act, def_key)
	simpan_pengaturan()
	kontrol_berubah.emit()

func _bangun_pause_ui() -> void:
	if _pause_menu_layer == null:
		_pause_menu_layer = SCENE_PAUSE_MENU.instantiate()
		add_child(_pause_menu_layer)

func _process(_delta: float) -> void:
	var cur := get_tree().current_scene
	if cur == null:
		return
	var cur_id := cur.get_instance_id()
	if cur_id != _last_scene_id:
		_last_scene_id = cur_id
		var sp := cur.scene_file_path
		_perbarui_audio_untuk_scene(sp)
		if _pause_menu_layer and _pause_menu_layer.has_method("perbarui_visibilitas_scene"):
			_pause_menu_layer.perbarui_visibilitas_scene(sp)
		if not _sedang_transisi_manual and sp != "" and not sp.ends_with("main_menu.tscn") and not sp.ends_with("prolog_scene.tscn") and not sp.ends_with("credit_scene.tscn"):
			_mainkan_fade_masuk_dan_judul(sp)

func get_player_name() -> String:
	var n := player_name.strip_edges()
	return n if n != "" else "Peserta"

func reset_progres_baru() -> void:
	player_name = ""
	player_age = "18 Tahun"
	player_origin = "Sektor Pusat - Distrik 01"
	target_door_name = ""
	soal_aktif_lantai_2 = {}
	kesulitan_aktif_lantai_2 = ""
	reset_lantai_1("")
	sedang_cutscene = false
	_frame_tutup_dialog = -10
	_frame_tutup_popup = -10
	reset_skip_dialog()
	main_menu_sertifikat_diperbarui = false
	lewati_tutorial = false
	tutorial_lorong_awal_done = false
	tutorial_lorong_lift_done = false
	tutorial_lorong_scanner_done = false
	tutorial_room1_listrik_done = false
	tutorial_room2_katrol_done = false
	tutorial_room3_akses_done = false
	tutorial_lorong_beres_done = false
	tutorial_pola_masuk_done = false
	tutorial_pola_hologram_done = false
	tutorial_abstraksi_masuk_done = false
	tutorial_algoritma_masuk_done = false
	tutorial_algoritma_arcade_done = false
	tutorial_lift1_done = false
	tutorial_ui_diagnosis_done = false
	tutorial_ui_fusebox_done = false
	tutorial_ui_katrol_done = false
	tutorial_ui_keycard_done = false
	tutorial_ui_whiteboard_done = false
	tutorial_ui_buku_done = false
	tutorial_ui_komputer_done = false
	tutorial_ui_keypad_done = false
	if ScoreManager.has_method("reset_semua_skor"):
		ScoreManager.reset_semua_skor()
	else:
		ScoreManager.batalkan_stage()


func apakah_lantai_tutorial() -> bool:
	var cs := get_tree().current_scene
	if cs and "lantai_1_tutorial" in cs.scene_file_path.to_lower():
		return true
	return lantai1_kesulitan_aktif == "tutorial"

func reset_lantai_1(kesulitan_baru: String = "") -> void:
	lantai1_kesulitan_aktif = kesulitan_baru
	lantai1_diagnosis_checked = false
	lantai1_power_fixed = false
	lantai1_gear_fixed = false
	lantai1_has_keycard = false
	lantai1_card_scanned = false
	lantai1_lift_opened = false
	lantai1_fusebox_layout = {}
	lantai1_katrol_layout = {}
	lantai1_fusebox_pairs = {}
	lantai1_fusebox_breaker_on = false
	lantai1_power_error = false

func _bangun_transition_ui() -> void:
	if _transition_layer != null:
		return
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "GlobalTransitionLayer"
	_transition_layer.layer = 100
	add_child(_transition_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.add_child(_fade_rect)

	_banner_layer = CanvasLayer.new()
	_banner_layer.name = "GlobalBannerLayer"
	_banner_layer.layer = 5
	add_child(_banner_layer)

	var center_box := CenterContainer.new()
	center_box.name = "BannerCenter"
	center_box.anchor_left = 0.0
	center_box.anchor_right = 1.0
	center_box.anchor_top = 0.34
	center_box.anchor_bottom = 0.54
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_layer.add_child(center_box)
	_banner_center = center_box

	var vbox := VBoxContainer.new()
	vbox.name = "BannerPanel"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	vbox.modulate.a = 0.0
	vbox.visible = false
	center_box.add_child(vbox)
	_banner_panel = vbox

	_label_title = Label.new()
	_label_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_title.add_theme_font_override("font", FONT_PIXEL)
	_label_title.add_theme_font_size_override("font_size", 64)
	_label_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_label_title.add_theme_color_override("font_shadow_color", Color(0.16, 0.19, 0.25, 0.92))
	_label_title.add_theme_constant_override("shadow_offset_x", 3)
	_label_title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(_label_title)

	_label_subtitle = Label.new()
	_label_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_subtitle.add_theme_font_override("font", FONT_PIXEL)
	_label_subtitle.add_theme_font_size_override("font_size", 36)
	_label_subtitle.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_label_subtitle.add_theme_color_override("font_shadow_color", Color(0.16, 0.19, 0.25, 0.92))
	_label_subtitle.add_theme_constant_override("shadow_offset_x", 2)
	_label_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	vbox.add_child(_label_subtitle)

func transisi_ke_scene(scene_path: String, door_target: String = "", durasi_fade: float = 0.38, warna_fade: Color = Color.BLACK) -> void:
	if scene_path == "":
		return
	reset_skip_dialog()
	_sedang_transisi_manual = true
	ScoreManager.set_jeda_transisi(true)
	var emgr := get_tree().get_first_node_in_group("elevator_manager")
	if emgr and emgr.has_method("sembunyikan_banner_langsung"):
		emgr.sembunyikan_banner_langsung()
	if _pause_menu_layer and _pause_menu_layer.has_method("atur_hud_aktif"):
		_pause_menu_layer.atur_hud_aktif(false)
	if door_target != "":
		target_door_name = door_target

	if _tween_fade and _tween_fade.is_running():
		_tween_fade.kill()
	_fade_rect.color = Color(warna_fade.r, warna_fade.g, warna_fade.b, 0.0)
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade_rect, "color:a", 1.0, durasi_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween_fade.finished

	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame

	for k in _loop_players.keys():
		hentikan_sfx_loop(str(k), 0.1)
	if get_tree().current_scene:
		_last_scene_id = get_tree().current_scene.get_instance_id()
	_perbarui_audio_untuk_scene(scene_path)
	_sedang_transisi_manual = false
	ScoreManager.set_jeda_transisi(false)
	if _pause_menu_layer and _pause_menu_layer.has_method("perbarui_visibilitas_scene"):
		_pause_menu_layer.perbarui_visibilitas_scene(scene_path)
	_mainkan_fade_masuk_dan_judul(scene_path, durasi_fade)

func ulang_scene_dengan_transisi(door_target: String = "Spawn_Masuk", durasi_fade: float = 0.38) -> void:
	_sedang_transisi_manual = true
	ScoreManager.set_jeda_transisi(true)
	var emgr := get_tree().get_first_node_in_group("elevator_manager")
	if emgr and emgr.has_method("sembunyikan_banner_langsung"):
		emgr.sembunyikan_banner_langsung()
	if _pause_menu_layer and _pause_menu_layer.has_method("atur_hud_aktif"):
		_pause_menu_layer.atur_hud_aktif(false)
	if door_target != "":
		target_door_name = door_target

	var sp: String = get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	if _tween_fade and _tween_fade.is_running():
		_tween_fade.kill()
	_fade_rect.color.a = 0.0
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade_rect, "color:a", 1.0, durasi_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween_fade.finished

	get_tree().reload_current_scene()
	await get_tree().process_frame
	await get_tree().process_frame

	if get_tree().current_scene:
		_last_scene_id = get_tree().current_scene.get_instance_id()
		if sp == "":
			sp = get_tree().current_scene.scene_file_path
	_sedang_transisi_manual = false
	ScoreManager.set_jeda_transisi(false)
	if _pause_menu_layer and _pause_menu_layer.has_method("perbarui_visibilitas_scene"):
		_pause_menu_layer.perbarui_visibilitas_scene(sp)
	_mainkan_fade_masuk_dan_judul(sp, durasi_fade)

func mainkan_animasi_masuk_player(player: CharacterBody2D, pos_awal: Vector2, pos_akhir: Vector2, arah: String = "up", durasi: float = 0.55) -> void:
	if player == null or not is_instance_valid(player):
		return
	ScoreManager.set_jeda_transisi(true)
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.global_position = pos_awal
	if "arah_terakhir" in player:
		player.set("arah_terakhir", arah)

	var p_col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if p_col:
		p_col.disabled = true

	var anim := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim:
		anim.speed_scale = 1.0
		anim.play("move_" + arah)

	var tw := player.create_tween()
	tw.tween_property(player, "global_position", pos_akhir, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished

	ScoreManager.set_jeda_transisi(false)
	if not is_instance_valid(player):
		return
	if anim:
		anim.play("idle_" + arah)
	if p_col:
		p_col.disabled = false
	if not sedang_cutscene:
		player.set_physics_process(true)

func _mainkan_fade_masuk_dan_judul(scene_path: String, durasi_fade: float = 0.42) -> void:
	if _fade_rect == null:
		return
	if _tween_fade and _tween_fade.is_running():
		_tween_fade.kill()
	_fade_rect.color.a = 1.0
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade_rect, "color:a", 0.0, durasi_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var info := _dapatkan_info_judul_scene(scene_path)
	var judul: String = info.get("title", "")
	if judul != "":
		tampilkan_judul_ruangan(judul, info.get("subtitle", ""))

func tampilkan_judul_ruangan(judul: String, subjudul: String = "") -> void:
	if _banner_panel == null or _label_title == null:
		return
	_label_title.text = judul.to_upper()
	if _label_subtitle:
		_label_subtitle.text = subjudul
		_label_subtitle.visible = (subjudul != "")

	if _tween_banner and _tween_banner.is_running():
		_tween_banner.kill()

	_banner_panel.visible = true
	_banner_panel.modulate.a = 0.0
	_tween_banner = create_tween()
	_tween_banner.tween_interval(0.12)
	_tween_banner.tween_property(_banner_panel, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_banner.tween_interval(1.6)
	_tween_banner.tween_property(_banner_panel, "modulate:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_banner.tween_callback(func(): _banner_panel.visible = false)

func atur_banner_tersembunyi_saat_pause(sembunyikan: bool) -> void:
	if _banner_center:
		_banner_center.visible = not sembunyikan

func dapatkan_dialogue_box() -> CanvasLayer:
	if _pause_menu_layer:
		var db := _pause_menu_layer.get_node_or_null("DialogueBox") as CanvasLayer
		if db:
			return db
	return null

func apakah_dialog_aktif() -> bool:
	var db := dapatkan_dialogue_box()
	if db and db.has_method("apakah_tampil"):
		return db.apakah_tampil()
	return false

func tandai_popup_ditutup() -> void:
	_frame_tutup_popup = Engine.get_process_frames()

func boleh_interaksi() -> bool:
	if sedang_cutscene or apakah_dialog_aktif():
		return false
	var frame := Engine.get_process_frames()
	return (frame - _frame_tutup_dialog) > 2 and (frame - _frame_tutup_popup) > 2

func bekukan_player_node(player: CharacterBody2D, bekukan: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	if bekukan:
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
		var anim := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim and "arah_terakhir" in player:
			var is_sit: bool = bool(player.get("is_sitting")) if "is_sitting" in player else false
			if not is_sit:
				anim.play("idle_" + str(player.get("arah_terakhir")))
	else:
		var is_sit: bool = bool(player.get("is_sitting")) if "is_sitting" in player else false
		if not is_sit:
			player.set_physics_process(true)

func mulai_sesi_dialog_bisa_skip() -> void:
	if _skip_session_depth == 0:
		_skip_sesi_aktif = false
	_skip_session_depth += 1

func akhiri_sesi_dialog_bisa_skip() -> void:
	_skip_session_depth = maxi(0, _skip_session_depth - 1)
	if _skip_session_depth == 0:
		_skip_sesi_aktif = false

func reset_skip_dialog() -> void:
	_skip_session_depth = 0
	_skip_sesi_aktif = false
	_skip_custom_handler = Callable()

func apakah_skip_dialog_aktif() -> bool:
	return _skip_sesi_aktif

func daftar_handler_skip_khusus(cb: Callable) -> void:
	_skip_custom_handler = cb

func hapus_handler_skip_khusus(cb: Callable = Callable()) -> void:
	if not cb.is_valid() or _skip_custom_handler == cb:
		_skip_custom_handler = Callable()

func minta_skip_dialog() -> void:
	if _skip_custom_handler.is_valid():
		_skip_custom_handler.call()
		return
	_skip_sesi_aktif = true
	var db := dapatkan_dialogue_box()
	if db and db.has_method("tutup_dialog_cepat_skip"):
		db.tutup_dialog_cepat_skip()
	elif db and db.has_method("tutup_dialog_paksa"):
		db.tutup_dialog_paksa()

func tunggu_cutscene(durasi: float) -> void:
	if _skip_sesi_aktif or durasi <= 0.0 or not is_inside_tree():
		return
	await get_tree().create_timer(durasi).timeout

func jalankan_dialog_baris(speaker: String, text: String, partner: String = "", show_portraits: bool = true) -> void:
	if _skip_sesi_aktif:
		return
	var db := dapatkan_dialogue_box()
	if db == null or not db.has_method("tampilkan_dialog_async"):
		return
	ScoreManager.set_jeda_cutscene(true)
	await db.tampilkan_dialog_async(speaker, text, partner, show_portraits)
	_frame_tutup_dialog = Engine.get_process_frames()
	ScoreManager.set_jeda_cutscene(false)

func jalankan_dialog_pilihan(speaker: String, text: String, pilihan: Array[String], partner: String = "", show_portraits: bool = true) -> int:
	# Pilihan wajib tidak boleh terlewati oleh skip sesi sebelumnya.
	_skip_sesi_aktif = false
	var db := dapatkan_dialogue_box()
	if db == null or not db.has_method("tampilkan_pilihan_async"):
		return 0
	ScoreManager.set_jeda_cutscene(true)
	var hasil: int = await db.tampilkan_pilihan_async(speaker, text, pilihan, partner, show_portraits)
	_frame_tutup_dialog = Engine.get_process_frames()
	ScoreManager.set_jeda_cutscene(false)
	return hasil

func _deteksi_partner_percakapan(lines: Array) -> String:
	for entry in lines:
		var sp := ""
		if entry is Array and entry.size() >= 1:
			sp = str(entry[0])
		elif entry is Dictionary:
			sp = str(entry.get("speaker", ""))
		var lower := sp.strip_edges().to_lower()
		if lower == "" or lower == "mc" or lower.begins_with("mc ") or lower.begins_with("mc("):
			continue
		if "prof" in lower or "intan" in lower or "resepsionis" in lower or "wielino" in lower or "peserta pria" in lower or "reva" in lower or "peserta wanita" in lower or "bodyguard" in lower:
			return sp
	return ""

func jalankan_percakapan(lines: Array, player: CharacterBody2D = null, kelola_cutscene: bool = true, partner: String = "") -> void:
	if lines.is_empty():
		return
	mulai_sesi_dialog_bisa_skip()
	if kelola_cutscene:
		sedang_cutscene = true
		ScoreManager.set_jeda_cutscene(true)
		if player:
			bekukan_player_node(player, true)

	var partner_aktif := partner if partner != "" else _deteksi_partner_percakapan(lines)
	for entry in lines:
		if not is_inside_tree() or _skip_sesi_aktif:
			break
		if entry is Array and entry.size() >= 2:
			await jalankan_dialog_baris(str(entry[0]), str(entry[1]), partner_aktif, true)
		elif entry is Dictionary:
			await jalankan_dialog_baris(str(entry.get("speaker", "Prof. Reza Auditzy")), str(entry.get("text", "")), partner_aktif, true)

	_frame_tutup_dialog = Engine.get_process_frames()
	akhiri_sesi_dialog_bisa_skip()
	if kelola_cutscene:
		sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		if player and is_instance_valid(player):
			bekukan_player_node(player, false)

func kamera_pan_zoom(player: CharacterBody2D, target_global_pos: Vector2, target_zoom: Vector2, durasi: float = 0.75) -> void:
	if _skip_sesi_aktif or player == null or not is_instance_valid(player):
		return
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var tw := cam.create_tween().set_parallel(true)
	tw.tween_property(cam, "global_position", target_global_pos, durasi).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "zoom", target_zoom, durasi).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func kamera_kembali_ke_player(player: CharacterBody2D, durasi: float = 0.65) -> void:
	if player == null or not is_instance_valid(player):
		return
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	if _skip_sesi_aktif or durasi <= 0.0:
		cam.position = Vector2.ZERO
		cam.zoom = camera_zoom
		return
	var tw := cam.create_tween().set_parallel(true)
	tw.tween_property(cam, "global_position", player.global_position, durasi).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "zoom", camera_zoom, durasi).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if is_instance_valid(cam):
		cam.position = Vector2.ZERO
		cam.zoom = camera_zoom

func _dapatkan_info_judul_scene(scene_path: String) -> Dictionary:
	var sp_lower := scene_path.to_lower()
	var fname := sp_lower.get_file()

	var floor_title := "LANTAI 1 - TUTORIAL"
	if "lantai_1_tutorial" in sp_lower:
		floor_title = "LANTAI 1 - TUTORIAL"
	elif "lantai_2_easy" in sp_lower:
		floor_title = "LANTAI 2 - EASY"
	elif "lantai_3_medium" in sp_lower:
		floor_title = "LANTAI 3 - MEDIUM"
	elif "lantai_4_hard" in sp_lower:
		floor_title = "LANTAI 4 - HARD"
	elif "lantai_5" in sp_lower:
		floor_title = "LANTAI 5 - EVALUASI"

	if fname == "prolog_scene.tscn":
		return {"title": "", "subtitle": ""}
	elif fname == "lobby_room.tscn":
		return {"title": "GEDUNG PUSAT", "subtitle": "Lobi Resepsionis"}
	elif fname == "hasil_room.tscn":
		return {"title": "LANTAI 5 - EVALUASI", "subtitle": "Ruang Pengumuman Hasil"}
	elif fname == "main_room.tscn":
		return {"title": floor_title, "subtitle": "Tahap 1: Dekomposisi (Lorong Utama)"}
	elif fname == "room_1_listrik.tscn" or fname.begins_with("room_1_"):
		return {"title": floor_title, "subtitle": "Tahap 1: Ruang Pusat Listrik"}
	elif fname == "room_2_katrol.tscn" or fname.begins_with("room_2_"):
		return {"title": floor_title, "subtitle": "Tahap 1: Ruang Mesin Katrol"}
	elif fname == "room_3_akses.tscn" or fname.begins_with("room_3_"):
		return {"title": floor_title, "subtitle": "Tahap 1: Ruang Otorisasi Akses"}
	elif fname == "pola_room.tscn":
		return {"title": floor_title, "subtitle": "Tahap 2: Pengenalan Pola"}
	elif fname == "abstraksi_room.tscn":
		return {"title": floor_title, "subtitle": "Tahap 3: Abstraksi (Ruang Arsip)"}
	elif fname == "algoritma_room.tscn":
		return {"title": floor_title, "subtitle": "Tahap 4: Algoritma (Mesin Arcade)"}
	elif fname == "lift_room.tscn":
		return {"title": floor_title, "subtitle": "Ruang Lift - Menuju Lantai Berikutnya"}

	return {"title": "", "subtitle": ""}
