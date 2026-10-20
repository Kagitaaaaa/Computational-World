extends Node

const KONFIG_KESULITAN = {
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

var skor_ct: Dictionary = {
	"dekomposisi": 0,
	"pola": 0,
	"abstraksi": 0,
	"algoritma": 0
}

var timer_aktif: bool = false
var cabang_aktif: String = ""
var kesulitan_aktif: String = ""
var waktu_berjalan: float = 0.0
var penalti_salah_terkumpul: int = 0
var penalti_clue_terkumpul: int = 0
var jumlah_salah: int = 0
var jumlah_clue: int = 0

var _akumulator_debug: float = 0.0
@export var cetak_debug_tiap_detik: bool = true

func _process(delta: float) -> void:
	if not timer_aktif:
		return
	
	waktu_berjalan += delta
	_akumulator_debug += delta
	
	if cetak_debug_tiap_detik and _akumulator_debug >= 1.0:
		_akumulator_debug -= 1.0
		print("[DEBUG WAKTU & SKOR] Stage: %s (%s) | Waktu: %d dtk | Estimasi Skor Saat Ini: %d Poin (Salah: %dx, Clue: %dx)" % [
			cabang_aktif.to_upper(),
			kesulitan_aktif.to_upper(),
			int(waktu_berjalan),
			hitung_skor_saat_ini(),
			jumlah_salah,
			jumlah_clue
		])

func mulai_stage(cabang: String, kesulitan: String) -> void:
	var key_kesulitan = kesulitan.to_lower()
	if not KONFIG_KESULITAN.has(key_kesulitan):
		push_warning("Kesulitan tidak dikenal di ScoreManager: " + kesulitan)
		key_kesulitan = "easy"
	
	if timer_aktif and cabang_aktif == cabang and kesulitan_aktif == key_kesulitan:
		print("==========================================================")
		print("[DEBUG SKOR] MENGULANG STAGE: %s - %s" % [cabang.to_upper(), key_kesulitan.to_upper()])
		print("[DEBUG SKOR] Waktu tetap berjalan: %d detik | Penalti Salah: -%d | Skor Saat Ini: %d Poin" % [
			int(waktu_berjalan),
			penalti_salah_terkumpul,
			hitung_skor_saat_ini()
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
	timer_aktif = true
	
	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	print("==========================================================")
	print("[DEBUG SKOR] MULAI STAGE BARU: %s - %s" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper()])
	print("[DEBUG SKOR] Poin Maks: %d | Penalti Waktu: -%d/dtk | Penalti Salah: -%d | Poin Min: %d" % [
		cfg["poin_maksimal"],
		cfg["penalti_waktu_per_detik"],
		cfg["penalti_salah"],
		cfg["poin_minimal"]
	])
	print("==========================================================")

func hitung_skor_saat_ini() -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var detik_berjalan = int(floor(waktu_berjalan))
	var total_penalti_waktu = detik_berjalan * int(cfg["penalti_waktu_per_detik"])
	var skor_mentah = int(cfg["poin_maksimal"]) - total_penalti_waktu - penalti_salah_terkumpul - penalti_clue_terkumpul
	return maxi(int(cfg["poin_minimal"]), skor_mentah)

func catat_salah() -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	var cfg = KONFIG_KESULITAN[kesulitan_aktif]
	var penalti = int(cfg["penalti_salah"])
	jumlah_salah += 1
	penalti_salah_terkumpul += penalti
	var skor_sekarang = hitung_skor_saat_ini()
	
	print("----------------------------------------------------------")
	print("[DEBUG SKOR] JAWABAN SALAH! (Percobaan salah ke-%d)" % jumlah_salah)
	print("[DEBUG SKOR] Penalti Salah: -%d Poin | Total Penalti Salah: -%d Poin" % [penalti, penalti_salah_terkumpul])
	print("[DEBUG SKOR] Waktu Berjalan: %d dtk | Skor Tersisa: %d Poin (Batas Bawah: %d Poin)" % [
		int(waktu_berjalan),
		skor_sekarang,
		cfg["poin_minimal"]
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
	
	print("----------------------------------------------------------")
	print("[DEBUG SKOR] CLUE DIGUNAKAN (%d/%d) | Penalti Clue: -%d Poin | Skor Sekarang: %d Poin" % [
		jumlah_clue,
		maks_clue,
		penalti,
		skor_sekarang
	])
	print("----------------------------------------------------------")
	return true

func selesaikan_stage() -> int:
	timer_aktif = false
	var skor_akhir = hitung_skor_saat_ini()
	if skor_ct.has(cabang_aktif):
		skor_ct[cabang_aktif] += skor_akhir
	
	var cfg = KONFIG_KESULITAN.get(kesulitan_aktif, KONFIG_KESULITAN["easy"])
	var detik_akhir = int(floor(waktu_berjalan))
	var total_penalti_waktu = detik_akhir * int(cfg["penalti_waktu_per_detik"])
	
	print("==========================================================")
	print("[DEBUG SKOR] STAGE SELESAI: %s - %s" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper()])
	print("  - Poin Dasar (Maks) : %d Poin" % cfg["poin_maksimal"])
	print("  - Waktu Selesai     : %d detik (Penalti Waktu: -%d Poin)" % [detik_akhir, total_penalti_waktu])
	print("  - Jumlah Salah      : %dx (Penalti Salah: -%d Poin)" % [jumlah_salah, penalti_salah_terkumpul])
	print("  - Penggunaan Clue   : %dx (Penalti Clue: -%d Poin)" % [jumlah_clue, penalti_clue_terkumpul])
	print("  - SKOR STAGE INI    : +%d Poin" % skor_akhir)
	print("  - TOTAL SKOR %s : %d Poin" % [cabang_aktif.to_upper(), skor_ct.get(cabang_aktif, 0)])
	print("  - Rekap Semua CT    : %s" % str(skor_ct))
	print("==========================================================")
	
	cabang_aktif = ""
	kesulitan_aktif = ""
	return skor_akhir
