extends Node

const KONFIG_KESULITAN = {
	"tutorial": {
		"poin_maksimal": 100,
		"penalti_waktu_per_detik": 0,
		"poin_minimal": 100,
		"penalti_clue": 0,
		"penalti_salah": 0
	},
	"easy": {
		"poin_maksimal": 100,
		"penalti_waktu_per_detik": 1,
		"poin_minimal": 20,
		"penalti_clue": 15,
		"penalti_salah": 15
	},
	"medium": {
		"poin_maksimal": 250,
		"penalti_waktu_per_detik": 2,
		"poin_minimal": 50,
		"penalti_clue": 40,
		"penalti_salah": 30
	},
	"hard": {
		"poin_maksimal": 500,
		"penalti_waktu_per_detik": 3,
		"poin_minimal": 100,
		"penalti_clue": 80,
		"penalti_salah": 50
	}
}

const KONFIG_CABANG = {
	"dekomposisi": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 42, "medium": 48, "hard": 54},
		"interval_detik_penalti": 2.0,
		"bobot_salah_default": 0.5
	},
	"pola": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 5, "medium": 6, "hard": 7},
		"interval_detik_penalti": 1.0,
		"bobot_salah_default": 1.0
	},
	"abstraksi": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 15, "medium": 20, "hard": 25},
		"interval_detik_penalti": 1.5,
		"bobot_salah_default": 1.0
	},
	"algoritma": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 15, "medium": 20, "hard": 25},
		"interval_detik_penalti": 1.5,
		"bobot_salah_default": 1.0
	}
}

var skor_ct: Dictionary = {
	"dekomposisi": 0,
	"pola": 0,
	"abstraksi": 0,
	"algoritma": 0
}

var poin_maks_terkumpul_ct: Dictionary = {
	"dekomposisi": 0,
	"pola": 0,
	"abstraksi": 0,
	"algoritma": 0
}

var persentase_ct: Dictionary = {
	"dekomposisi": 0.0,
	"pola": 0.0,
	"abstraksi": 0.0,
	"algoritma": 0.0
}

var timer_aktif: bool = false
var timer_dijeda_transisi: bool = false
var timer_dijeda_cutscene: bool = false
var cabang_aktif: String = ""
var kesulitan_aktif: String = ""
var waktu_berjalan: float = 0.0
var penalti_salah_terkumpul: int = 0
var penalti_clue_terkumpul: int = 0
var jumlah_salah: int = 0
var jumlah_clue: int = 0
var hint_dibuka: Dictionary = {}

var _akumulator_debug: float = 0.0
@export var cetak_debug_tiap_detik: bool = true

func _process(delta: float) -> void:
	if get_tree().paused or not timer_aktif or timer_dijeda_transisi or timer_dijeda_cutscene:
		return

	waktu_berjalan += delta
	_akumulator_debug += delta

	if cetak_debug_tiap_detik and _akumulator_debug >= 1.0:
		_akumulator_debug -= 1.0
		print("[DEBUG WAKTU & SKOR] Stage: %s (%s) | Waktu: %d dtk (Efektif Penalti: %d dtk) | Skor: %d Poin (%.1f%%) | Salah: %dx, Clue: %dx" % [
			cabang_aktif.to_upper(),
			kesulitan_aktif.to_upper(),
			int(waktu_berjalan),
			hitung_detik_efektif_penalti(),
			hitung_skor_saat_ini(),
			hitung_persentase_saat_ini(),
			jumlah_salah,
			jumlah_clue
		])

func set_jeda_transisi(dijeda: bool) -> void:
	timer_dijeda_transisi = dijeda

func set_jeda_cutscene(dijeda: bool) -> void:
	timer_dijeda_cutscene = dijeda

func batalkan_stage() -> void:
	timer_aktif = false
	timer_dijeda_transisi = false
	timer_dijeda_cutscene = false
	cabang_aktif = ""
	kesulitan_aktif = ""
	waktu_berjalan = 0.0
	_akumulator_debug = 0.0
	penalti_salah_terkumpul = 0
	penalti_clue_terkumpul = 0
	jumlah_salah = 0
	jumlah_clue = 0
	hint_dibuka.clear()

func mulai_stage(cabang: String, kesulitan: String) -> void:
	var key_kesulitan = kesulitan.to_lower()
	if not KONFIG_KESULITAN.has(key_kesulitan):
		push_warning("Kesulitan tidak dikenal di ScoreManager: " + kesulitan)
		key_kesulitan = "easy"

	if timer_aktif and cabang_aktif == cabang and kesulitan_aktif == key_kesulitan:
		print("==========================================================")
		print("[DEBUG SKOR] MELANJUTKAN / MENGULANG STAGE: %s - %s" % [cabang.to_upper(), key_kesulitan.to_upper()])
		print("[DEBUG SKOR] Waktu berjalan: %d dtk | Penalti Salah: -%d | Skor Saat Ini: %d Poin (%.1f%%)" % [
			int(waktu_berjalan),
			penalti_salah_terkumpul,
			hitung_skor_saat_ini(),
			hitung_persentase_saat_ini()
		])
		print("==========================================================")
		return

	cabang_aktif = cabang
	kesulitan_aktif = key_kesulitan
	waktu_berjalan = 0.0
	_akumulator_debug = 0.0
	penalti_salah_terkumpul = 0
	penalti_clue_terkumpul = 0
	jumlah_salah = 0
	jumlah_clue = 0
	hint_dibuka.clear()
	timer_aktif = true

	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var toleransi = _ambil_waktu_toleransi(cabang_aktif, kesulitan_aktif)
	var interval = _ambil_interval_penalti(cabang_aktif)
	print("==========================================================")
	print("[DEBUG SKOR] MULAI STAGE BARU: %s - %s" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper()])
	print("[DEBUG SKOR] Poin Maks: %d (100%%) | Toleransi Jalan: %d dtk | Penalti Waktu: -%d tiap %.1f dtk | Poin Min: %d (20%%)" % [
		cfg["poin_maksimal"],
		toleransi,
		cfg["penalti_waktu_per_detik"],
		interval,
		cfg["poin_minimal"]
	])
	print("==========================================================")

func _ambil_waktu_toleransi(cabang: String, kesulitan: String) -> int:
	if KONFIG_CABANG.has(cabang):
		var peta_tol: Dictionary = KONFIG_CABANG[cabang].get("waktu_toleransi_jalan", {})
		if peta_tol.has(kesulitan):
			return int(peta_tol[kesulitan])
	return 0

func _ambil_interval_penalti(cabang: String) -> float:
	if KONFIG_CABANG.has(cabang):
		return maxf(0.5, float(KONFIG_CABANG[cabang].get("interval_detik_penalti", 1.0)))
	return 1.0

func _ambil_bobot_salah_default(cabang: String) -> float:
	if KONFIG_CABANG.has(cabang):
		return float(KONFIG_CABANG[cabang].get("bobot_salah_default", 1.0))
	return 1.0

func hitung_detik_efektif_penalti() -> int:
	var toleransi: int = _ambil_waktu_toleransi(cabang_aktif, kesulitan_aktif)
	var detik_lewat: float = maxf(0.0, waktu_berjalan - float(toleransi))
	var interval: float = _ambil_interval_penalti(cabang_aktif)
	return int(floor(detik_lewat / interval))

func hitung_skor_saat_ini() -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var unit_waktu_penalti = hitung_detik_efektif_penalti()
	var total_penalti_waktu = unit_waktu_penalti * int(cfg["penalti_waktu_per_detik"])
	var skor_mentah = int(cfg["poin_maksimal"]) - total_penalti_waktu - penalti_salah_terkumpul - penalti_clue_terkumpul
	return maxi(int(cfg["poin_minimal"]), skor_mentah)

func hitung_persentase_saat_ini() -> float:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0.0
	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var maks = float(cfg["poin_maksimal"])
	if maks <= 0.0:
		return 0.0
	return snappedf((float(hitung_skor_saat_ini()) / maks) * 100.0, 0.1)

func catat_salah(bobot_kustom: float = -1.0) -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var bobot: float = bobot_kustom if bobot_kustom >= 0.0 else _ambil_bobot_salah_default(cabang_aktif)
	var penalti: int = maxi(1, int(round(float(cfg["penalti_salah"]) * bobot)))
	jumlah_salah += 1
	penalti_salah_terkumpul += penalti
	var skor_sekarang = hitung_skor_saat_ini()
	var persen_sekarang = hitung_persentase_saat_ini()

	print("----------------------------------------------------------")
	print("[DEBUG SKOR] LANGKAH / JAWABAN SALAH! (Kesalahan ke-%d)" % jumlah_salah)
	print("[DEBUG SKOR] Penalti Salah: -%d Poin | Total Penalti Salah: -%d Poin" % [penalti, penalti_salah_terkumpul])
	print("[DEBUG SKOR] Waktu Berjalan: %d dtk | Skor Tersisa: %d Poin (%.1f%%)" % [
		int(waktu_berjalan),
		skor_sekarang,
		persen_sekarang
	])
	print("----------------------------------------------------------")
	return skor_sekarang

func gunakan_clue(maks_clue: int = 2) -> bool:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return false
	if jumlah_clue >= maks_clue:
		print("[DEBUG SKOR] Clue sudah mencapai batas maksimal (%d/%d)!" % [jumlah_clue, maks_clue])
		return false

	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var penalti = int(cfg["penalti_clue"])
	jumlah_clue += 1
	penalti_clue_terkumpul += penalti
	var skor_sekarang = hitung_skor_saat_ini()
	var persen_sekarang = hitung_persentase_saat_ini()

	print("----------------------------------------------------------")
	print("[DEBUG SKOR] CLUE DIGUNAKAN (%d/%d) | Penalti Clue: -%d Poin | Skor Sekarang: %d Poin (%.1f%%)" % [
		jumlah_clue,
		maks_clue,
		penalti,
		skor_sekarang,
		persen_sekarang
	])
	print("----------------------------------------------------------")
	return true

func apakah_hint_sudah_dibuka(kunci: String) -> bool:
	return hint_dibuka.get(kunci, false)

func gunakan_hint_berkunci(kunci: String) -> bool:
	if apakah_hint_sudah_dibuka(kunci):
		print("[DEBUG SKOR] Hint '%s' sudah pernah dibuka. Tidak ada pengurangan poin tambahan." % kunci)
		return false
	hint_dibuka[kunci] = true
	var berhasil := gunakan_clue(99)
	print("[DEBUG SKOR] Membuka hint baru '%s'. Poin berkurang: %s" % [kunci, str(berhasil)])
	return true

func reset_hint_terbuka() -> void:
	hint_dibuka.clear()

func selesaikan_stage() -> int:
	timer_aktif = false
	var cfg = KONFIG_KESULITAN.get(kesulitan_aktif, KONFIG_KESULITAN["easy"])
	var skor_akhir = hitung_skor_saat_ini()
	var persen_stage = hitung_persentase_saat_ini()
	var poin_maks_stage = int(cfg["poin_maksimal"])

	if kesulitan_aktif != "tutorial" and skor_ct.has(cabang_aktif):
		skor_ct[cabang_aktif] += skor_akhir
		poin_maks_terkumpul_ct[cabang_aktif] += poin_maks_stage
		var total_maks: int = int(poin_maks_terkumpul_ct[cabang_aktif])
		if total_maks > 0:
			persentase_ct[cabang_aktif] = snappedf((float(skor_ct[cabang_aktif]) / float(total_maks)) * 100.0, 0.1)

	var detik_akhir = int(floor(waktu_berjalan))
	var unit_efektif = hitung_detik_efektif_penalti()
	var total_penalti_waktu = unit_efektif * int(cfg["penalti_waktu_per_detik"])

	print("==========================================================")
	print("[DEBUG SKOR] STAGE SELESAI: %s - %s" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper()])
	print("  - Poin Dasar (Maks)    : %d Poin (100%%)" % poin_maks_stage)
	print("  - Waktu Total          : %d detik (Efektif Kena Penalti: %d unit -> -%d Poin)" % [detik_akhir, unit_efektif, total_penalti_waktu])
	print("  - Jumlah Salah         : %dx (Penalti Salah: -%d Poin)" % [jumlah_salah, penalti_salah_terkumpul])
	print("  - Penggunaan Clue      : %dx (Penalti Clue: -%d Poin)" % [jumlah_clue, penalti_clue_terkumpul])
	print("  - SKOR STAGE INI       : +%d Poin (%.1f%%)" % [skor_akhir, persen_stage])
	print("  - TOTAL %s : %d / %d Poin (%.1f%%)" % [
		cabang_aktif.to_upper(),
		skor_ct.get(cabang_aktif, 0),
		poin_maks_terkumpul_ct.get(cabang_aktif, 0),
		persentase_ct.get(cabang_aktif, 0.0)
	])
	print("  - Rekap Poin CT        : %s" % str(skor_ct))
	print("  - Rekap Persentase CT  : %s" % str(persentase_ct))
	print("==========================================================")

	cabang_aktif = ""
	kesulitan_aktif = ""
	return skor_akhir

func ambil_persentase_ct(cabang: String) -> float:
	return float(persentase_ct.get(cabang.to_lower(), 0.0))

func ambil_ringkasan_semua_ct() -> Dictionary:
	var hasil: Dictionary = {}
	for k in skor_ct.keys():
		hasil[k] = {
			"poin": skor_ct[k],
			"poin_maksimal": poin_maks_terkumpul_ct.get(k, 0),
			"persentase": persentase_ct.get(k, 0.0)
		}
	return hasil
