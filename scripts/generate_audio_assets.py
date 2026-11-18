"""Audio asset converter, normalizer, and procedural synthesizer for Computational World.

1. Converts, trims, normalizes (true peak <= -1.5 dBTP), and renames existing BGM/SFX
   sources into standardized `assets/audio/` paths:
   - BGM / looping tracks: OGG Vorbis, 48 kHz stereo
   - SFX: WAV PCM 16-bit, 48 kHz
2. Synthesizes missing retro/pixel-art BGM, ambience, UI SFX, and gameplay/puzzle SFX
   with bar-aligned seamless loops (wrapped delay/echo) and consistent loudness.
"""

from __future__ import annotations

import math
import os
import random
import shutil
import struct
import subprocess
import tempfile
import wave

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(BASE_DIR, "assets", "audio")
BGM_DIR = os.path.join(AUDIO_DIR, "bgm")
AMB_DIR = os.path.join(AUDIO_DIR, "ambience")
SFX_UI_DIR = os.path.join(AUDIO_DIR, "sfx", "ui")
SFX_PLAYER_DIR = os.path.join(AUDIO_DIR, "sfx", "player")
SFX_WORLD_DIR = os.path.join(AUDIO_DIR, "sfx", "world")
SFX_PUZZLE_DIR = os.path.join(AUDIO_DIR, "sfx", "puzzle")

SR = 48000
MAX_PEAK_LINEAR = 10.0 ** (-1.5 / 20.0)  # -1.5 dBTP headroom

SRC_BGM_DIR = r"d:\Download\drive-download-20261117T173857Z-1-001"
SRC_SFX_DIR = r"d:\Download\drive-download-20261117T173905Z-1-001"


def get_ffmpeg() -> str:
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    try:
        import imageio_ffmpeg

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception as exc:
        raise RuntimeError(
            "ffmpeg tidak ditemukan di PATH dan imageio-ffmpeg belum terpasang."
        ) from exc


def ensure_dirs() -> None:
    for d in [
        BGM_DIR,
        AMB_DIR,
        SFX_UI_DIR,
        SFX_PLAYER_DIR,
        SFX_WORLD_DIR,
        SFX_PUZZLE_DIR,
    ]:
        os.makedirs(d, exist_ok=True)


def run_ffmpeg(ffmpeg_exe: str, args: list[str]) -> None:
    cmd = [ffmpeg_exe, "-y", "-hide_banner", "-loglevel", "error"] + args
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        raise RuntimeError(f"ffmpeg gagal ({' '.join(args)}):\n{res.stderr}")


def decode_to_wav_48k(ffmpeg_exe: str, src: str, dst_wav: str, mono: bool = False) -> None:
    ch = "1" if mono else "2"
    run_ffmpeg(
        ffmpeg_exe,
        ["-i", src, "-ar", str(SR), "-ac", ch, "-c:a", "pcm_s16le", dst_wav],
    )


def read_wav_float(path: str) -> tuple[list[list[float]], int]:
    with wave.open(path, "rb") as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        sr = wf.getframerate()
        nf = wf.getnframes()
        raw = wf.readframes(nf)
    if sw != 2:
        raise ValueError(f"Expected 16-bit WAV at {path}, got {sw * 8}-bit")
    vals = struct.unpack(f"<{nf * ch}h", raw)
    channels = [[0.0] * nf for _ in range(ch)]
    inv = 1.0 / 32767.0
    for i in range(nf):
        for c in range(ch):
            channels[c][i] = vals[i * ch + c] * inv
    return channels, sr


def write_wav_float(path: str, channels: list[list[float]], sr: int = SR) -> None:
    ch = len(channels)
    nf = len(channels[0]) if ch > 0 else 0
    frames = bytearray(nf * ch * 2)
    idx = 0
    for i in range(nf):
        for c in range(ch):
            v = max(-1.0, min(1.0, channels[c][i]))
            struct.pack_into("<h", frames, idx, int(round(v * 32767.0)))
            idx += 2
    with wave.open(path, "wb") as wf:
        wf.setnchannels(ch)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(bytes(frames))


def trim_and_normalize_sfx(
    channels: list[list[float]],
    sr: int = SR,
    target_rms_db: float = -18.0,
    max_peak_db: float = -1.5,
    lead_thresh_db: float = -50.0,
    trail_thresh_db: float = -54.0,
    pad_lead_ms: float = 2.0,
    pad_trail_ms: float = 14.0,
    fade_in_ms: float = 2.0,
    fade_out_ms: float = 12.0,
) -> list[list[float]]:
    ch = len(channels)
    nf = len(channels[0])
    if nf == 0:
        return channels

    lead_thr = 10.0 ** (lead_thresh_db / 20.0)
    trail_thr = 10.0 ** (trail_thresh_db / 20.0)

    first = 0
    while first < nf and max(abs(channels[c][first]) for c in range(ch)) < lead_thr:
        first += 1
    if first >= nf:
        first = 0

    last = nf - 1
    while last > first and max(abs(channels[c][last]) for c in range(ch)) < trail_thr:
        last -= 1

    start = max(0, first - int(sr * pad_lead_ms / 1000.0))
    end = min(nf, last + 1 + int(sr * pad_trail_ms / 1000.0))
    sliced = [c[start:end] for c in channels]
    n = len(sliced[0])
    if n == 0:
        return sliced

    # Remove DC offset
    for c in range(ch):
        mean = sum(sliced[c]) / n
        sliced[c] = [x - mean for x in sliced[c]]

    # Measure active RMS (frames above -42 dB relative to peak)
    peak = max(max(abs(x) for x in c) for c in sliced)
    if peak < 1e-6:
        return sliced

    active_sq = []
    act_thr = peak * 0.04
    for i in range(n):
        amp = max(abs(sliced[c][i]) for c in range(ch))
        if amp >= act_thr:
            for c in range(ch):
                active_sq.append(sliced[c][i] * sliced[c][i])
    rms = math.sqrt(sum(active_sq) / len(active_sq)) if active_sq else peak * 0.3

    target_rms = 10.0 ** (target_rms_db / 20.0)
    max_peak = 10.0 ** (max_peak_db / 20.0)
    gain = min(target_rms / max(rms, 1e-6), max_peak / peak)

    for c in range(ch):
        sliced[c] = [x * gain for x in sliced[c]]

    fi = min(n // 4, int(sr * fade_in_ms / 1000.0))
    fo = min(n // 3, int(sr * fade_out_ms / 1000.0))
    for i in range(fi):
        w = i / max(1, fi)
        for c in range(ch):
            sliced[c][i] *= w
    for i in range(fo):
        w = (fo - i) / max(1, fo)
        for c in range(ch):
            sliced[c][n - 1 - i] *= w
    return sliced


def encode_ogg_loudnorm(
    ffmpeg_exe: str,
    src_path: str,
    dst_ogg: str,
    target_lufs: float = -20.0,
    tp_db: float = -1.5,
    trim_silence: bool = True,
    fade_edge_ms: int = 12,
) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        raw_wav = os.path.join(tmp, "raw.wav")
        norm_wav = os.path.join(tmp, "norm.wav")

        vf = ["aresample=48000"]
        if trim_silence:
            vf.append(
                "silenceremove=start_periods=1:start_duration=0:start_threshold=-55dB,"
                "areverse,silenceremove=start_periods=1:start_duration=0:start_threshold=-55dB,areverse"
            )
        vf.append(f"loudnorm=I={target_lufs}:TP={tp_db}:LRA=9")
        run_ffmpeg(
            ffmpeg_exe,
            ["-i", src_path, "-af", ",".join(vf), "-ar", str(SR), "-ac", "2", "-c:a", "pcm_s16le", norm_wav],
        )

        channels, sr = read_wav_float(norm_wav)
        n = len(channels[0])
        edge = min(n // 10, int(sr * fade_edge_ms / 1000.0))
        for i in range(edge):
            w = 0.5 - 0.5 * math.cos(math.pi * i / max(1, edge))
            for c in range(2):
                channels[c][i] *= w
                channels[c][n - 1 - i] *= w

        # Final hard ceiling guard
        peak = max(max(abs(x) for x in c) for c in channels)
        ceil_lin = 10.0 ** (tp_db / 20.0)
        if peak > ceil_lin:
            scale = ceil_lin / peak
            for c in range(2):
                channels[c] = [x * scale for x in channels[c]]

        write_wav_float(raw_wav, channels, sr)
        run_ffmpeg(
            ffmpeg_exe,
            ["-i", raw_wav, "-c:a", "libvorbis", "-q:a", "5", "-ar", str(SR), "-ac", "2", dst_ogg],
        )
    print(f"[OGG] {os.path.relpath(dst_ogg, BASE_DIR)} ({n / SR:.2f}s)")


def convert_single_sfx(
    ffmpeg_exe: str,
    src_path: str,
    dst_wav: str,
    mono: bool = False,
    target_rms_db: float = -18.0,
    max_peak_db: float = -1.5,
    lead_thresh_db: float = -50.0,
    trail_thresh_db: float = -54.0,
) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        raw_wav = os.path.join(tmp, "decoded.wav")
        decode_to_wav_48k(ffmpeg_exe, src_path, raw_wav, mono=mono)
        channels, sr = read_wav_float(raw_wav)
        clean = trim_and_normalize_sfx(
            channels,
            sr=sr,
            target_rms_db=target_rms_db,
            max_peak_db=max_peak_db,
            lead_thresh_db=lead_thresh_db,
            trail_thresh_db=trail_thresh_db,
        )
        write_wav_float(dst_wav, clean, sr)
    dur = len(clean[0]) / SR
    print(f"[WAV] {os.path.relpath(dst_wav, BASE_DIR)} ({dur:.3f}s)")


def process_existing_assets(ffmpeg_exe: str) -> None:
    print("=== 1. Converting & Normalizing Existing Audio Assets ===")

    # BGM: Beyond the Journey & Cozy Little Thoughts
    beyond_src = os.path.join(SRC_BGM_DIR, "Beyond the Journey - usesuno.com.mp3")
    if os.path.exists(beyond_src):
        encode_ogg_loudnorm(
            ffmpeg_exe,
            beyond_src,
            os.path.join(BGM_DIR, "bgm_main_menu.ogg"),
            target_lufs=-20.0,
            tp_db=-1.5,
            trim_silence=True,
            fade_edge_ms=15,
        )

    cozy_src = os.path.join(SRC_BGM_DIR, "Cozy Little Thoughts - usesuno.com V2.mp3")
    if os.path.exists(cozy_src):
        encode_ogg_loudnorm(
            ffmpeg_exe,
            cozy_src,
            os.path.join(BGM_DIR, "bgm_prolog_lobby.ogg"),
            target_lufs=-20.0,
            tp_db=-1.5,
            trim_silence=True,
            fade_edge_ms=15,
        )

    # Footsteps: synthesize 4 natural, warm indoor-sneaker footsteps (soft rubber tap + cushioned thud)
    synth_indoor_sneaker_footsteps()

    # Gears: split 12.23s recording into short install clack + seamless 1.8s spin loop
    gear_src = os.path.join(SRC_SFX_DIR, "suara gerigi.wav")
    if os.path.exists(gear_src):
        with tempfile.TemporaryDirectory() as tmp:
            dec = os.path.join(tmp, "gear_dec.wav")
            decode_to_wav_48k(ffmpeg_exe, gear_src, dec, mono=False)
            ch, sr = read_wav_float(dec)

            # Short install clack: 0.21s .. 0.65s
            i0 = int(0.21 * sr)
            i1 = int(0.66 * sr)
            install_ch = trim_and_normalize_sfx(
                [ch[0][i0:i1], ch[1][i0:i1]],
                sr=sr,
                target_rms_db=-17.0,
                max_peak_db=-1.5,
                fade_in_ms=4.0,
                fade_out_ms=35.0,
            )
            install_dst = os.path.join(SFX_PUZZLE_DIR, "sfx_gear_install.wav")
            write_wav_float(install_dst, install_ch, sr)
            print(f"[WAV] {os.path.relpath(install_dst, BASE_DIR)} ({len(install_ch[0])/sr:.3f}s)")

            # Seamless spin loop (~1.8s) using equal-power crossfade overlap
            loop_len = int(1.8 * sr)
            xfade = int(0.22 * sr)
            seg_start = int(0.8 * sr)
            out_l = [0.0] * loop_len
            out_r = [0.0] * loop_len
            for i in range(loop_len):
                out_l[i] = ch[0][seg_start + i]
                out_r[i] = ch[1][seg_start + i]
            # Blend tail from before seg_start into beginning for seamless wrap
            for i in range(xfade):
                t = i / xfade
                w_in = math.sin(t * math.pi * 0.5)
                w_out = math.cos(t * math.pi * 0.5)
                tail_idx = seg_start + loop_len + i
                out_l[i] = out_l[i] * w_in + ch[0][tail_idx] * w_out
                out_r[i] = out_r[i] * w_in + ch[1][tail_idx] * w_out

            loop_wav = os.path.join(tmp, "gear_loop.wav")
            write_wav_float(loop_wav, [out_l, out_r], sr)
            encode_ogg_loudnorm(
                ffmpeg_exe,
                loop_wav,
                os.path.join(SFX_PUZZLE_DIR, "sfx_gear_spin_loop.ogg"),
                target_lufs=-20.0,
                tp_db=-1.5,
                trim_silence=False,
                fade_edge_ms=0,
            )

    sfx_mappings = [
        ("interact.wav", os.path.join(SFX_WORLD_DIR, "sfx_interact.wav"), False, -18.0),
        ("buka pintu.mp3", os.path.join(SFX_WORLD_DIR, "sfx_door_open.wav"), False, -17.0),
        ("kunci pintu kebuka.wav", os.path.join(SFX_WORLD_DIR, "sfx_door_unlock.wav"), False, -17.0),
        ("elevate.wav", os.path.join(SFX_WORLD_DIR, "sfx_elevator_move.wav"), False, -17.0),
        ("nyalain listrik.wav", os.path.join(SFX_PUZZLE_DIR, "sfx_power_on.wav"), False, -17.0),
        ("nyambungin kabel.wav", os.path.join(SFX_PUZZLE_DIR, "sfx_wire_connect.wav"), False, -18.0),
        ("benar.mp3", os.path.join(SFX_PUZZLE_DIR, "sfx_answer_correct.wav"), False, -17.0),
        ("salah.mp3", os.path.join(SFX_PUZZLE_DIR, "sfx_answer_wrong.wav"), False, -17.0),
        ("nyerahin hasil tes.wav", os.path.join(SFX_UI_DIR, "sfx_test_submit.wav"), True, -18.0),
    ]
    for src_name, dst_path, is_mono, tgt_rms in sfx_mappings:
        full_src = os.path.join(SRC_SFX_DIR, src_name)
        if os.path.exists(full_src):
            convert_single_sfx(
                ffmpeg_exe,
                full_src,
                dst_path,
                mono=is_mono,
                target_rms_db=tgt_rms,
                max_peak_db=-1.5,
            )


# ---------------------------------------------------------------------------
# Procedural Synthesis Helpers (Warm Retro / Pixel-Art Palette)
# ---------------------------------------------------------------------------

def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def synth_indoor_sneaker_footsteps() -> None:
    """Slice 4 real footstep clips from assets/audio/sfx/player/footstep_source.wav."""
    src_path = os.path.join(SFX_PLAYER_DIR, "footstep_source.wav")
    if os.path.isfile(src_path):
        with wave.open(src_path, "rb") as wf:
            sr_f = wf.getframerate()
            nf_f = wf.getnframes()
            sw_f = wf.getsampwidth()
            raw_f = wf.readframes(nf_f)
        if sw_f == 3:
            samples = [int.from_bytes(raw_f[i * 3:i * 3 + 3], "little", signed=True) / 8388608.0 for i in range(nf_f)]
        else:
            samples = [struct.unpack_from("<h", raw_f, i * 2)[0] / 32768.0 for i in range(nf_f)]
        idx1 = next(i for i in range(int(0.60 * sr_f), int(0.75 * sr_f)) if abs(samples[i]) > 0.008) - int(0.0025 * sr_f)
        idx2 = next(i for i in range(int(2.10 * sr_f), int(2.25 * sr_f)) if abs(samples[i]) > 0.008) - int(0.0025 * sr_f)

        def _make_clip(start_idx: int, dur_s: float, pitch_factor: float, target_peak: float):
            n_out = int(dur_s * sr_f)
            clip = []
            for i in range(n_out):
                src_pos = start_idx + i * pitch_factor
                i0 = int(src_pos)
                frac = src_pos - i0
                v = (samples[i0] * (1.0 - frac) + samples[i0 + 1] * frac) if (i0 + 1 < nf_f) else 0.0
                t = i / sr_f
                env = min(1.0, t / 0.002) * min(1.0, (dur_s - t) / 0.030)
                clip.append(v * env)
            pk = max(abs(x) for x in clip) or 1.0
            scale = target_peak / pk
            return [max(-1.0, min(1.0, x * scale)) for x in clip]

        for fname, st, dur_s, pf, pk_t in [
            ("sfx_footstep_01.wav", idx1, 0.21, 1.00, 0.50),
            ("sfx_footstep_02.wav", idx2, 0.22, 1.00, 0.50),
            ("sfx_footstep_03.wav", idx1, 0.21, 0.98, 0.47),
            ("sfx_footstep_04.wav", idx2, 0.22, 1.02, 0.48),
        ]:
            c = _make_clip(st, dur_s, pf, pk_t)
            out_p = os.path.join(SFX_PLAYER_DIR, fname)
            with wave.open(out_p, "wb") as wf_out:
                wf_out.setnchannels(1)
                wf_out.setsampwidth(2)
                wf_out.setframerate(sr_f)
                wf_out.writeframes(b"".join(struct.pack("<h", int(round(x * 32767.0))) for x in c))
        return


def warm_pluck(t: float, freq: float, dur: float, bright: float = 0.6) -> float:
    if t < 0.0 or t > dur:
        return 0.0
    env = min(1.0, t / 0.008) * math.exp(-t * (4.2 / max(0.15, dur))) * min(1.0, (dur - t) / 0.025)
    h2 = bright * 0.35 * math.exp(-t * 9.0)
    h3 = bright * 0.14 * math.exp(-t * 14.0)
    w = 2.0 * math.pi * freq * t
    return (math.sin(w) + h2 * math.sin(2.0 * w) + h3 * math.sin(3.0 * w)) * env


def soft_pad_tone(t: float, freq: float, dur: float) -> tuple[float, float]:
    if t < 0.0 or t > dur:
        return 0.0, 0.0
    atk = min(1.0, t / 0.18)
    rel = min(1.0, (dur - t) / 0.22)
    env = atk * rel
    w1 = 2.0 * math.pi * freq * 1.002 * t
    w2 = 2.0 * math.pi * freq * 0.998 * t
    l = (0.65 * math.sin(w1) + 0.25 * math.sin(2.0 * w1) + 0.10 * math.sin(w2)) * env
    r = (0.65 * math.sin(w2) + 0.25 * math.sin(2.0 * w2) + 0.10 * math.sin(w1)) * env
    return l, r


def soft_bass(t: float, freq: float, dur: float) -> float:
    if t < 0.0 or t > dur:
        return 0.0
    env = min(1.0, t / 0.012) * math.exp(-t * 3.0) * min(1.0, (dur - t) / 0.02)
    w = 2.0 * math.pi * freq * t
    return (0.72 * math.sin(w) + 0.28 * math.sin(2.0 * w) * math.exp(-t * 6.0)) * env


def soft_kick(t: float) -> float:
    if t < 0.0 or t > 0.18:
        return 0.0
    f = 48.0 + 95.0 * math.exp(-t * 38.0)
    env = min(1.0, t / 0.004) * math.exp(-t * 18.0)
    return math.sin(2.0 * math.pi * f * t) * env * 0.45


def soft_hat(t: float, rng: random.Random, dur: float = 0.045) -> float:
    if t < 0.0 or t > dur:
        return 0.0
    env = math.exp(-t * 70.0) * min(1.0, t / 0.002)
    return (rng.uniform(-1.0, 1.0) - rng.uniform(-1.0, 1.0)) * 0.5 * env * 0.12


def apply_loop_delay_stereo(buf_l: list[float], buf_r: list[float], delay_sec: float, feedback: float = 0.22) -> None:
    n = len(buf_l)
    d = int(delay_sec * SR)
    d_r = int(delay_sec * 1.33 * SR)
    for i in range(n):
        buf_l[(i + d) % n] += buf_r[i] * feedback
        buf_r[(i + d_r) % n] += buf_l[i] * feedback * 0.8


def save_synth_ogg(ffmpeg_exe: str, buf_l: list[float], buf_r: list[float], dst_ogg: str, lufs: float) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        raw_wav = os.path.join(tmp, "synth.wav")
        write_wav_float(raw_wav, [buf_l, buf_r], SR)
        encode_ogg_loudnorm(
            ffmpeg_exe,
            raw_wav,
            dst_ogg,
            target_lufs=lufs,
            tp_db=-1.5,
            trim_silence=False,
            fade_edge_ms=0,
        )


def save_synth_wav(buf_l: list[float], buf_r: list[float] | None, dst_wav: str, rms_db: float = -18.0, peak_db: float = -1.5) -> None:
    channels = [buf_l] if buf_r is None else [buf_l, buf_r]
    clean = trim_and_normalize_sfx(
        channels,
        sr=SR,
        target_rms_db=rms_db,
        max_peak_db=peak_db,
        lead_thresh_db=-62.0,
        trail_thresh_db=-64.0,
        pad_lead_ms=1.0,
        pad_trail_ms=8.0,
        fade_in_ms=2.0,
        fade_out_ms=10.0,
    )
    write_wav_float(dst_wav, clean, SR)
    print(f"[WAV] {os.path.relpath(dst_wav, BASE_DIR)} ({len(clean[0])/SR:.3f}s)")


def synth_bgm_dekomposisi(ffmpeg_exe: str) -> None:
    # 100 BPM, 8 bars (32 beats = 19.20s): calm technical puzzle focus
    bpm = 100.0
    beat = 60.0 / bpm
    n = int(round(32 * beat * SR))
    buf_l = [0.0] * n
    buf_r = [0.0] * n
    rng = random.Random(101)

    chords = [
        (57, 60, 64, 67),  # Am7
        (53, 57, 60, 64),  # Fmaj7
        (50, 53, 57, 60),  # Dm7
        (52, 55, 59, 64),  # Em7
    ]
    bass_roots = [45, 41, 38, 40]
    arp_pat = [0, 1, 2, 3, 2, 1, 2, 3]

    for bar in range(8):
        c = chords[bar % 4]
        root = bass_roots[bar % 4]
        bar_t = bar * 4.0 * beat
        bar_i0 = int(bar_t * SR)
        bar_dur = 4.0 * beat
        for k in range(int(bar_dur * SR)):
            t = k / SR
            idx = (bar_i0 + k) % n
            for note in c:
                pl, pr = soft_pad_tone(t, midi_to_hz(note), bar_dur)
                buf_l[idx] += pl * 0.065
                buf_r[idx] += pr * 0.065

        for step in range(8):
            st = bar_t + step * 0.5 * beat
            i0 = int(st * SR)
            note = c[arp_pat[step]] + (12 if step % 4 == 3 else 0)
            dur = 0.45 * beat
            pan = 0.38 if step % 2 == 0 else 0.62
            for k in range(int(dur * SR)):
                v = warm_pluck(k / SR, midi_to_hz(note), dur, bright=0.45) * 0.14
                idx = (i0 + k) % n
                buf_l[idx] += v * (1.0 - pan)
                buf_r[idx] += v * pan

            if step in (0, 3, 4, 6):
                bdur = 0.5 * beat
                for k in range(int(bdur * SR)):
                    v = soft_bass(k / SR, midi_to_hz(root), bdur) * 0.22
                    idx = (i0 + k) % n
                    buf_l[idx] += v
                    buf_r[idx] += v

            if step % 2 == 0:
                for k in range(int(0.05 * SR)):
                    h = soft_hat(k / SR, rng)
                    idx = (i0 + k) % n
                    buf_l[idx] += h
                    buf_r[idx] += h

    apply_loop_delay_stereo(buf_l, buf_r, 0.375 * beat, feedback=0.18)
    save_synth_ogg(ffmpeg_exe, buf_l, buf_r, os.path.join(BGM_DIR, "bgm_lantai_dekomposisi.ogg"), -20.5)


def synth_bgm_pola(ffmpeg_exe: str) -> None:
    # 110 BPM, 8 bars (~17.45s): crystalline hologram pattern theme
    bpm = 110.0
    beat = 60.0 / bpm
    n = int(round(32 * beat * SR))
    buf_l = [0.0] * n
    buf_r = [0.0] * n

    chords = [
        (60, 64, 67, 71),  # Cmaj7
        (57, 60, 64, 67),  # Am7
        (55, 59, 62, 67),  # G6
        (53, 57, 60, 64),  # Fmaj7
    ]
    melody = [72, 76, 79, 76, 74, 72, 71, 74]

    for bar in range(8):
        c = chords[bar % 4]
        bar_t = bar * 4.0 * beat
        bar_i0 = int(bar_t * SR)
        bar_dur = 4.0 * beat
        for k in range(int(bar_dur * SR)):
            t = k / SR
            idx = (bar_i0 + k) % n
            for note in c:
                pl, pr = soft_pad_tone(t, midi_to_hz(note), bar_dur)
                buf_l[idx] += pl * 0.055
                buf_r[idx] += pr * 0.055

        for step in range(8):
            st = bar_t + step * 0.5 * beat
            i0 = int(st * SR)
            m_note = melody[(step + bar) % len(melody)]
            dur = 0.42 * beat
            pan = 0.35 if step % 2 == 0 else 0.65
            for k in range(int(dur * SR)):
                v = warm_pluck(k / SR, midi_to_hz(m_note), dur, bright=0.75) * 0.13
                idx = (i0 + k) % n
                buf_l[idx] += v * (1.0 - pan)
                buf_r[idx] += v * pan
            if step in (0, 2, 4, 6):
                b_note = c[0] - 12
                bdur = 0.48 * beat
                for k in range(int(bdur * SR)):
                    v = soft_bass(k / SR, midi_to_hz(b_note), bdur) * 0.18
                    idx = (i0 + k) % n
                    buf_l[idx] += v
                    buf_r[idx] += v

    apply_loop_delay_stereo(buf_l, buf_r, 0.5 * beat, feedback=0.25)
    save_synth_ogg(ffmpeg_exe, buf_l, buf_r, os.path.join(BGM_DIR, "bgm_lantai_pola.ogg"), -20.5)


def synth_bgm_abstraksi(ffmpeg_exe: str) -> None:
    # 96 BPM, 8 bars (20.0s): investigative archive / detective vibe
    bpm = 96.0
    beat = 60.0 / bpm
    n = int(round(32 * beat * SR))
    buf_l = [0.0] * n
    buf_r = [0.0] * n
    rng = random.Random(303)

    chords = [
        (50, 53, 57, 60),  # Dm7
        (55, 58, 62, 65),  # Gm7
        (57, 60, 64, 67),  # Am7
        (53, 57, 60, 64),  # Fmaj7
    ]
    roots = [38, 43, 45, 41]

    for bar in range(8):
        c = chords[bar % 4]
        root = roots[bar % 4]
        bar_t = bar * 4.0 * beat
        bar_i0 = int(bar_t * SR)
        bar_dur = 4.0 * beat
        for k in range(int(bar_dur * SR)):
            t = k / SR
            idx = (bar_i0 + k) % n
            for note in c:
                pl, pr = soft_pad_tone(t, midi_to_hz(note), bar_dur)
                buf_l[idx] += pl * 0.068
                buf_r[idx] += pr * 0.068

        for q in range(4):
            qt = bar_t + q * beat
            i0 = int(qt * SR)
            bnote = root if q in (0, 2) else root + 7
            for k in range(int(0.8 * beat * SR)):
                v = soft_bass(k / SR, midi_to_hz(bnote), 0.8 * beat) * 0.22
                idx = (i0 + k) % n
                buf_l[idx] += v
                buf_r[idx] += v
            if q in (1, 3):
                pnote = c[(q + bar) % 4] + 12
                for k in range(int(0.6 * beat * SR)):
                    v = warm_pluck(k / SR, midi_to_hz(pnote), 0.6 * beat, bright=0.35) * 0.14
                    idx = (i0 + k) % n
                    buf_l[idx] += v * 0.45
                    buf_r[idx] += v * 0.55
            for k in range(int(0.05 * SR)):
                h = soft_hat(k / SR, rng) * 0.8
                idx = (i0 + int(0.5 * beat * SR) + k) % n
                buf_l[idx] += h
                buf_r[idx] += h

    apply_loop_delay_stereo(buf_l, buf_r, 0.75 * beat, feedback=0.20)
    save_synth_ogg(ffmpeg_exe, buf_l, buf_r, os.path.join(BGM_DIR, "bgm_lantai_abstraksi.ogg"), -20.5)


def synth_bgm_algoritma(ffmpeg_exe: str) -> None:
    # 124 BPM, 8 bars (~15.48s): retro arcade chiptune climax
    bpm = 124.0
    beat = 60.0 / bpm
    n = int(round(32 * beat * SR))
    buf_l = [0.0] * n
    buf_r = [0.0] * n
    rng = random.Random(404)

    prog = [
        (45, (69, 72, 76)),  # Am
        (41, (65, 69, 72)),  # F
        (48, (72, 76, 79)),  # C
        (43, (67, 71, 74)),  # G
    ]
    lead = [76, 79, 81, 79, 76, 74, 72, 74, 76, 79, 84, 83, 81, 79, 76, 72]

    for bar in range(8):
        root, arp = prog[bar % 4]
        bar_t = bar * 4.0 * beat
        for step in range(8):
            st = bar_t + step * 0.5 * beat
            i0 = int(st * SR)
            # Driving octave bass
            bnote = root if step % 2 == 0 else root + 12
            bdur = 0.42 * beat
            for k in range(int(bdur * SR)):
                v = soft_bass(k / SR, midi_to_hz(bnote), bdur) * 0.25
                idx = (i0 + k) % n
                buf_l[idx] += v
                buf_r[idx] += v
            # Crisp arcade arp
            anote = arp[step % 3]
            adur = 0.35 * beat
            for k in range(int(adur * SR)):
                v = warm_pluck(k / SR, midi_to_hz(anote), adur, bright=0.85) * 0.11
                idx = (i0 + k) % n
                buf_l[idx] += v * 0.65
                buf_r[idx] += v * 0.35
            # Lead melody
            lnote = lead[(bar * 2 + step // 2) % len(lead)]
            if step % 2 == 0:
                ldur = 0.7 * beat
                for k in range(int(ldur * SR)):
                    v = warm_pluck(k / SR, midi_to_hz(lnote), ldur, bright=0.95) * 0.14
                    idx = (i0 + k) % n
                    buf_l[idx] += v * 0.4
                    buf_r[idx] += v * 0.6
            # Kick on beats 0, 2, 4, 6; hat on offbeats
            if step % 2 == 0:
                for k in range(int(0.18 * SR)):
                    v = soft_kick(k / SR) * 0.65
                    idx = (i0 + k) % n
                    buf_l[idx] += v
                    buf_r[idx] += v
            else:
                for k in range(int(0.045 * SR)):
                    h = soft_hat(k / SR, rng)
                    idx = (i0 + k) % n
                    buf_l[idx] += h
                    buf_r[idx] += h

    apply_loop_delay_stereo(buf_l, buf_r, 0.5 * beat, feedback=0.16)
    save_synth_ogg(ffmpeg_exe, buf_l, buf_r, os.path.join(BGM_DIR, "bgm_lantai_algoritma.ogg"), -19.5)


def synth_bgm_hasil(ffmpeg_exe: str) -> None:
    """76 BPM, 8 bars (~25.26s): warm, peaceful, reflective executive-room evaluation BGM."""
    bpm = 76.0
    beat = 60.0 / bpm
    n = int(round(32 * beat * SR))
    buf_l = [0.0] * n
    buf_r = [0.0] * n

    # Warm, soothing major-7th / add9 progression: Fmaj7 -> Em7 -> Dm9 -> Cmaj7 (then Fmaj7 -> G6 -> Em7 -> Am9)
    chords = [
        (53, 57, 60, 64, 67),  # Fmaj9
        (52, 55, 59, 62, 67),  # Em7
        (50, 53, 57, 60, 64),  # Dm9
        (48, 52, 55, 59, 62),  # Cmaj9
        (53, 57, 60, 64, 69),  # Fmaj7(13)
        (55, 59, 62, 64, 67),  # G6
        (52, 55, 59, 62, 64),  # Em7(add11)
        (57, 60, 64, 67, 71),  # Am9
    ]
    bass_roots = [41, 40, 38, 36, 41, 43, 40, 45]
    bell_melody = [
        72, 76, 79, 76, 74, 71, 67, 71,
        69, 72, 76, 74, 72, 67, 64, 67,
        69, 72, 77, 76, 74, 71, 67, 74,
        76, 74, 72, 71, 69, 72, 76, 72,
    ]

    for bar in range(8):
        c = chords[bar]
        root = bass_roots[bar]
        bar_t = bar * 4.0 * beat
        bar_i0 = int(bar_t * SR)
        bar_dur = 4.0 * beat

        # Lush warm stereo pad
        for k in range(int(bar_dur * SR)):
            t = k / SR
            idx = (bar_i0 + k) % n
            for note in c:
                pl, pr = soft_pad_tone(t, midi_to_hz(note), bar_dur)
                buf_l[idx] += pl * 0.062
                buf_r[idx] += pr * 0.062

        # Gentle Rhodes/celesta arpeggio & peaceful melody (8 eighth-notes per bar)
        for step in range(8):
            st = bar_t + step * 0.5 * beat
            i0 = int(st * SR)
            arp_note = c[step % len(c)]
            arp_dur = 0.65 * beat
            pan = 0.36 if step % 2 == 0 else 0.64
            for k in range(int(arp_dur * SR)):
                v = warm_pluck(k / SR, midi_to_hz(arp_note), arp_dur, bright=0.25) * 0.10
                idx = (i0 + k) % n
                buf_l[idx] += v * (1.0 - pan)
                buf_r[idx] += v * pan

            # Expressive slow bell melody on beats 0, 1.5, 2, 3
            if step in (0, 3, 4, 6):
                m_note = bell_melody[(bar * 4 + (step // 2)) % len(bell_melody)]
                mdur = 0.95 * beat
                for k in range(int(mdur * SR)):
                    v = warm_pluck(k / SR, midi_to_hz(m_note), mdur, bright=0.38) * 0.12
                    idx = (i0 + k) % n
                    buf_l[idx] += v * 0.52
                    buf_r[idx] += v * 0.48

            # Warm sustained bass on beat 0 and beat 2
            if step in (0, 4):
                b_note = root if step == 0 else root + 7
                bdur = 1.8 * beat
                for k in range(int(bdur * SR)):
                    v = soft_bass(k / SR, midi_to_hz(b_note), bdur) * 0.19
                    idx = (i0 + k) % n
                    buf_l[idx] += v
                    buf_r[idx] += v

    apply_loop_delay_stereo(buf_l, buf_r, 0.5 * beat, feedback=0.26)
    save_synth_ogg(ffmpeg_exe, buf_l, buf_r, os.path.join(BGM_DIR, "bgm_lantai_hasil.ogg"), -20.5)


def synth_ambience(ffmpeg_exe: str) -> None:
    dur = 8.0
    n = int(dur * SR)

    # amb_lobby_room.ogg: gentle filtered indoor air tone
    rng1 = random.Random(501)
    l1 = [0.0] * n
    r1 = [0.0] * n
    lp_l = 0.0
    lp_r = 0.0
    for i in range(n):
        t = i / SR
        lp_l = 0.985 * lp_l + 0.015 * rng1.uniform(-1.0, 1.0)
        lp_r = 0.985 * lp_r + 0.015 * rng1.uniform(-1.0, 1.0)
        mod = 0.85 + 0.15 * math.sin(2.0 * math.pi * t / dur)
        hum = 0.018 * math.sin(2.0 * math.pi * 60.0 * t)
        l1[i] = lp_l * mod * 0.25 + hum
        r1[i] = lp_r * mod * 0.25 + hum
    # Smooth wrap blend on first 0.2s
    wrap = int(0.2 * SR)
    for i in range(wrap):
        w = i / wrap
        l1[i] = l1[i] * w + l1[n - wrap + i] * (1.0 - w)
        r1[i] = r1[i] * w + r1[n - wrap + i] * (1.0 - w)
    save_synth_ogg(ffmpeg_exe, l1, r1, os.path.join(AMB_DIR, "amb_lobby_room.ogg"), -30.0)

    # amb_tech_hum.ogg: subtle server/machinery hum + soft harmonic shimmer
    rng2 = random.Random(502)
    l2 = [0.0] * n
    r2 = [0.0] * n
    lp_l = 0.0
    lp_r = 0.0
    for i in range(n):
        t = i / SR
        lp_l = 0.978 * lp_l + 0.022 * rng2.uniform(-1.0, 1.0)
        lp_r = 0.978 * lp_r + 0.022 * rng2.uniform(-1.0, 1.0)
        hum = (
            0.030 * math.sin(2.0 * math.pi * 55.0 * t)
            + 0.016 * math.sin(2.0 * math.pi * 110.0 * t + 0.4)
            + 0.008 * math.sin(2.0 * math.pi * 220.0 * t)
        )
        pulse = 0.8 + 0.2 * math.sin(2.0 * math.pi * 2.0 * t / dur)
        l2[i] = lp_l * 0.18 + hum * pulse
        r2[i] = lp_r * 0.18 + hum * (1.8 - pulse) * 0.5
    for i in range(wrap):
        w = i / wrap
        l2[i] = l2[i] * w + l2[n - wrap + i] * (1.0 - w)
        r2[i] = r2[i] * w + r2[n - wrap + i] * (1.0 - w)
    save_synth_ogg(ffmpeg_exe, l2, r2, os.path.join(AMB_DIR, "amb_tech_hum.ogg"), -29.0)


def synth_missing_sfx() -> None:
    print("=== 2b. Synthesizing Missing UI, World & Puzzle SFX ===")
    rng = random.Random(777)

    # UI SFX
    def make_mono_tone(dur: float, fn) -> list[float]:
        n = int(dur * SR)
        return [fn(i / SR, dur) for i in range(n)]

    # sfx_ui_hover: soft 40ms wooden pip
    s = make_mono_tone(0.042, lambda t, d: warm_pluck(t, 760.0 + 180.0 * (t / d), d, 0.25))
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_ui_hover.wav"), rms_db=-24.0, peak_db=-8.0)

    # sfx_ui_click: crisp 70ms tactile click
    s = make_mono_tone(0.075, lambda t, d: warm_pluck(t, 520.0 * math.exp(-t * 14.0) + 260.0, d, 0.55))
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_ui_click.wav"), rms_db=-19.0, peak_db=-3.0)

    # sfx_ui_open: warm ascending chime
    s = make_mono_tone(
        0.18,
        lambda t, d: warm_pluck(t, 523.25, 0.12, 0.4) * 0.7
        + (warm_pluck(t - 0.055, 783.99, 0.12, 0.5) if t >= 0.055 else 0.0),
    )
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_ui_open.wav"), rms_db=-19.0, peak_db=-3.0)

    # sfx_ui_close: soft descending chime
    s = make_mono_tone(
        0.15,
        lambda t, d: warm_pluck(t, 659.25, 0.10, 0.3) * 0.65
        + (warm_pluck(t - 0.045, 440.0, 0.10, 0.3) if t >= 0.045 else 0.0),
    )
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_ui_close.wav"), rms_db=-20.0, peak_db=-4.0)

    # sfx_ui_slider_tick: tiny 28ms tick
    s = make_mono_tone(0.028, lambda t, d: math.sin(2.0 * math.pi * 920.0 * t) * math.exp(-t * 120.0))
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_ui_slider_tick.wav"), rms_db=-22.0, peak_db=-6.0)

    # sfx_ui_hint: friendly two-tone bell chime
    s = make_mono_tone(
        0.38,
        lambda t, d: warm_pluck(t, 880.0, 0.26, 0.3) * 0.6
        + (warm_pluck(t - 0.09, 1174.66, 0.28, 0.35) if t >= 0.09 else 0.0),
    )
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_ui_hint.wav"), rms_db=-18.0, peak_db=-2.0)

    # sfx_stage_clear: uplifting 4-note celebratory fanfare (C5-E5-G5-C6)
    notes_sc = [(0.0, 523.25, 0.16), (0.09, 659.25, 0.16), (0.18, 783.99, 0.18), (0.28, 1046.50, 0.68)]
    dur_sc = 1.02
    sc_l = [0.0] * int(dur_sc * SR)
    sc_r = [0.0] * int(dur_sc * SR)
    for st, freq, nd in notes_sc:
        i0 = int(st * SR)
        for k in range(int(nd * SR)):
            v = warm_pluck(k / SR, freq, nd, 0.55) * 0.45
            sc_l[i0 + k] += v
            sc_r[i0 + k] += v * 0.92
    save_synth_wav(sc_l, sc_r, os.path.join(SFX_UI_DIR, "sfx_stage_clear.wav"), rms_db=-17.0, peak_db=-1.5)

    # sfx_form_error: short double buzz
    s = make_mono_tone(
        0.22,
        lambda t, d: (
            (math.sin(2.0 * math.pi * 185.0 * t) + 0.4 * math.sin(2.0 * math.pi * 277.0 * t))
            * (math.exp(-t * 25.0) if t < 0.09 else math.exp(-(t - 0.10) * 22.0))
        ),
    )
    save_synth_wav(s, None, os.path.join(SFX_UI_DIR, "sfx_form_error.wav"), rms_db=-18.0, peak_db=-2.0)

    # World SFX
    # sfx_door_sliding: pneumatic metal slide hiss + soft latch thud
    n_ds = int(0.75 * SR)
    ds_l = [0.0] * n_ds
    ds_r = [0.0] * n_ds
    lp = 0.0
    for i in range(n_ds):
        t = i / SR
        lp = 0.86 * lp + 0.14 * rng.uniform(-1.0, 1.0)
        hiss_env = math.sin(min(1.0, t / 0.58) * math.pi) ** 1.2 if t < 0.58 else 0.0
        whir = math.sin(2.0 * math.pi * (140.0 + 90.0 * math.sin(min(1.0, t / 0.55) * math.pi)) * t) * hiss_env * 0.22
        thud = soft_kick(t - 0.52) * 0.8 if t >= 0.52 else 0.0
        val = lp * hiss_env * 0.48 + whir + thud
        ds_l[i] = val
        ds_r[i] = val * 0.95
    save_synth_wav(ds_l, ds_r, os.path.join(SFX_WORLD_DIR, "sfx_door_sliding.wav"), rms_db=-18.0, peak_db=-1.5)

    # sfx_sofa_sit: soft cushioned thump + fabric brush
    n_sf = int(0.28 * SR)
    sf = [0.0] * n_sf
    lp = 0.0
    for i in range(n_sf):
        t = i / SR
        lp = 0.90 * lp + 0.10 * rng.uniform(-1.0, 1.0)
        brush = lp * math.exp(-t * 16.0) * 0.35
        thump = math.sin(2.0 * math.pi * (95.0 * math.exp(-t * 15.0) + 42.0) * t) * math.exp(-t * 18.0) * 0.55
        sf[i] = brush + thump
    save_synth_wav(sf, None, os.path.join(SFX_WORLD_DIR, "sfx_sofa_sit.wav"), rms_db=-19.0, peak_db=-3.0)

    # sfx_bodyguard_vanish: airy descending/rising shimmer dissolve
    n_bv = int(0.90 * SR)
    bv_l = [0.0] * n_bv
    bv_r = [0.0] * n_bv
    lp = 0.0
    for i in range(n_bv):
        t = i / SR
        u = t / 0.90
        lp = 0.88 * lp + 0.12 * rng.uniform(-1.0, 1.0)
        env = math.sin(u * math.pi) ** 1.1
        f = 320.0 + 620.0 * (u ** 1.4)
        shimmer = math.sin(2.0 * math.pi * f * t) * 0.25 + math.sin(2.0 * math.pi * (f * 1.5) * t) * 0.12
        bv_l[i] = (lp * 0.4 + shimmer) * env
        bv_r[i] = (lp * 0.4 - shimmer * 0.85) * env
    save_synth_wav(bv_l, bv_r, os.path.join(SFX_WORLD_DIR, "sfx_bodyguard_vanish.wav"), rms_db=-18.5, peak_db=-2.0)

    # sfx_cert_throw: crisp paper flutter + airy whoosh arc across the desk
    n_ct = int(0.36 * SR)
    ct_l = [0.0] * n_ct
    ct_r = [0.0] * n_ct
    lp_c = 0.0
    prev_c = 0.0
    for i in range(n_ct):
        t = i / SR
        u = t / 0.36
        w_n = rng.uniform(-1.0, 1.0)
        lp_c = 0.74 * lp_c + 0.26 * w_n
        bp_c = lp_c - 0.86 * prev_c
        prev_c = lp_c
        flutter = 0.65 + 0.35 * math.sin(2.0 * math.pi * 24.0 * t)
        env = math.sin(u * math.pi) ** 1.15
        glide = math.sin(2.0 * math.pi * (340.0 + 280.0 * math.sin(u * math.pi)) * t) * 0.18
        val = (bp_c * flutter * 0.65 + glide) * env
        ct_l[i] = val * (0.65 - 0.25 * u)
        ct_r[i] = val * (0.35 + 0.25 * u)
    save_synth_wav(ct_l, ct_r, os.path.join(SFX_WORLD_DIR, "sfx_cert_throw.wav"), rms_db=-18.0, peak_db=-2.0)

    # sfx_cert_land: crisp paper settle tap + warm golden chord shimmer
    n_cl = int(0.52 * SR)
    cl_l = [0.0] * n_cl
    cl_r = [0.0] * n_cl
    lp_l = 0.0
    for i in range(n_cl):
        t = i / SR
        lp_l = 0.82 * lp_l + 0.18 * rng.uniform(-1.0, 1.0)
        tap = lp_l * math.exp(-t * 48.0) * 0.55 + soft_kick(t) * 0.35
        chime = (
            warm_pluck(t, 523.25, 0.45, 0.4) * 0.32
            + (warm_pluck(t - 0.04, 659.25, 0.44, 0.4) * 0.32 if t >= 0.04 else 0.0)
            + (warm_pluck(t - 0.08, 783.99, 0.42, 0.45) * 0.36 if t >= 0.08 else 0.0)
            + (warm_pluck(t - 0.12, 1046.50, 0.38, 0.5) * 0.40 if t >= 0.12 else 0.0)
        )
        cl_l[i] = tap + chime * 0.95
        cl_r[i] = tap * 0.92 + chime
    save_synth_wav(cl_l, cl_r, os.path.join(SFX_WORLD_DIR, "sfx_cert_land.wav"), rms_db=-17.5, peak_db=-1.8)

    # Puzzle SFX
    # sfx_wire_grab: light terminal plug pick
    s = make_mono_tone(0.11, lambda t, d: warm_pluck(t, 420.0 + 220.0 * (t / d), d, 0.6))
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_wire_grab.wav"), rms_db=-19.0, peak_db=-3.0)

    # sfx_gear_remove: metallic unlatch clank
    s = make_mono_tone(
        0.26,
        lambda t, d: (
            warm_pluck(t, 280.0, 0.16, 0.9) * 0.5
            + warm_pluck(t, 445.0, 0.18, 0.7) * 0.4
            + soft_kick(t) * 0.4
        ),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_gear_remove.wav"), rms_db=-18.0, peak_db=-2.0)

    # sfx_keycard_pickup: bright sparkling chime
    s = make_mono_tone(
        0.45,
        lambda t, d: warm_pluck(t, 783.99, 0.22, 0.4) * 0.6
        + (warm_pluck(t - 0.06, 1046.5, 0.24, 0.4) * 0.7 if t >= 0.06 else 0.0)
        + (warm_pluck(t - 0.12, 1567.98, 0.30, 0.5) * 0.8 if t >= 0.12 else 0.0),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_keycard_pickup.wav"), rms_db=-17.5, peak_db=-2.0)

    # sfx_scanner_ok: clean dual verification beep
    s = make_mono_tone(
        0.38,
        lambda t, d: (
            warm_pluck(t, 880.0, 0.11, 0.2) if t < 0.11 else (warm_pluck(t - 0.13, 1318.51, 0.23, 0.2) if t >= 0.13 else 0.0)
        ),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_scanner_ok.wav"), rms_db=-17.5, peak_db=-2.0)

    # sfx_scanner_denied: low access-denied double buzz
    s = make_mono_tone(
        0.35,
        lambda t, d: (
            (warm_pluck(t, 165.0, 0.12, 0.9) if t < 0.12 else (warm_pluck(t - 0.15, 146.8, 0.18, 0.9) if t >= 0.15 else 0.0))
        ),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_scanner_denied.wav"), rms_db=-17.5, peak_db=-2.0)

    # sfx_monitor_open: digital CRT power-on chirp
    s = make_mono_tone(0.26, lambda t, d: warm_pluck(t, 330.0 + 550.0 * (t / d), d, 0.45))
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_monitor_open.wav"), rms_db=-18.5, peak_db=-2.5)

    # sfx_hologram_on: sci-fi harmonic shimmer
    n_hg = int(0.48 * SR)
    hg_l = [0.0] * n_hg
    hg_r = [0.0] * n_hg
    for i in range(n_hg):
        t = i / SR
        u = t / 0.48
        env = min(1.0, t / 0.04) * math.exp(-t * 4.5) * min(1.0, (0.48 - t) / 0.04)
        f = 440.0 + 360.0 * math.sin(u * math.pi * 0.5)
        hg_l[i] = (math.sin(2.0 * math.pi * f * t) + 0.5 * math.sin(2.0 * math.pi * f * 1.503 * t)) * env
        hg_r[i] = (math.sin(2.0 * math.pi * (f * 1.004) * t) + 0.5 * math.sin(2.0 * math.pi * f * 1.497 * t)) * env
    save_synth_wav(hg_l, hg_r, os.path.join(SFX_PUZZLE_DIR, "sfx_hologram_on.wav"), rms_db=-18.5, peak_db=-2.0)

    # sfx_book_open: organic paper page flip
    n_bk = int(0.28 * SR)
    bk = [0.0] * n_bk
    lp = 0.0
    prev = 0.0
    for i in range(n_bk):
        t = i / SR
        w = rng.uniform(-1.0, 1.0)
        lp = 0.72 * lp + 0.28 * w
        hp = lp - prev
        prev = lp
        env = (math.sin(min(1.0, t / 0.14) * math.pi) * 0.8 + math.sin(min(1.0, max(0.0, t - 0.08) / 0.16) * math.pi) * 0.6)
        bk[i] = hp * env
    save_synth_wav(bk, None, os.path.join(SFX_PUZZLE_DIR, "sfx_book_open.wav"), rms_db=-19.0, peak_db=-3.0)

    # sfx_pc_beep: classic computer terminal boot chirp
    s = make_mono_tone(
        0.24,
        lambda t, d: warm_pluck(t, 660.0, 0.09, 0.5) if t < 0.09 else (warm_pluck(t - 0.10, 990.0, 0.12, 0.4) if t >= 0.10 else 0.0),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_pc_beep.wav"), rms_db=-18.5, peak_db=-2.5)

    # sfx_keypad_press: crisp digital keypad pip
    s = make_mono_tone(
        0.09,
        lambda t, d: (math.sin(2.0 * math.pi * 697.0 * t) + math.sin(2.0 * math.pi * 1209.0 * t))
        * 0.5 * min(1.0, t / 0.004) * math.exp(-t * 36.0),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_keypad_press.wav"), rms_db=-18.5, peak_db=-2.5)

    # Arcade SFX
    # sfx_arcade_cmd: retro blip
    s = make_mono_tone(0.085, lambda t, d: warm_pluck(t, 587.33 + 180.0 * (t / d), d, 0.8))
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_arcade_cmd.wav"), rms_db=-18.5, peak_db=-2.5)

    # sfx_arcade_undo: descending blip
    s = make_mono_tone(0.11, lambda t, d: warm_pluck(t, 520.0 - 220.0 * (t / d), d, 0.7))
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_arcade_undo.wav"), rms_db=-18.5, peak_db=-2.5)

    # sfx_arcade_step: short 8-bit hop/turn
    s = make_mono_tone(0.075, lambda t, d: warm_pluck(t, 392.0 + 120.0 * (t / d), d, 0.75))
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_arcade_step.wav"), rms_db=-19.0, peak_db=-3.0)

    # sfx_arcade_bump: retro obstacle crash
    s = make_mono_tone(
        0.26,
        lambda t, d: (soft_kick(t) + warm_pluck(t, 130.0 * math.exp(-t * 6.0), d, 0.95) * 0.6),
    )
    save_synth_wav(s, None, os.path.join(SFX_PUZZLE_DIR, "sfx_arcade_bump.wav"), rms_db=-17.0, peak_db=-1.5)

    # sfx_arcade_win: 8-bit arpeggio victory jingle
    notes_aw = [(0.0, 523.25, 0.11), (0.07, 659.25, 0.11), (0.14, 783.99, 0.11), (0.21, 1046.50, 0.14), (0.31, 1318.51, 0.45)]
    dur_aw = 0.80
    aw_l = [0.0] * int(dur_aw * SR)
    aw_r = [0.0] * int(dur_aw * SR)
    for st, freq, nd in notes_aw:
        i0 = int(st * SR)
        for k in range(int(nd * SR)):
            v = warm_pluck(k / SR, freq, nd, 0.85) * 0.45
            aw_l[i0 + k] += v
            aw_r[i0 + k] += v * 0.95
    save_synth_wav(aw_l, aw_r, os.path.join(SFX_PUZZLE_DIR, "sfx_arcade_win.wav"), rms_db=-17.0, peak_db=-1.5)


def generate_missing_assets(ffmpeg_exe: str) -> None:
    print("=== 2a. Synthesizing Missing BGM & Ambience ===")
    synth_bgm_dekomposisi(ffmpeg_exe)
    synth_bgm_pola(ffmpeg_exe)
    synth_bgm_abstraksi(ffmpeg_exe)
    synth_bgm_algoritma(ffmpeg_exe)
    synth_bgm_hasil(ffmpeg_exe)
    synth_ambience(ffmpeg_exe)
    synth_missing_sfx()


def verify_loudness_report(ffmpeg_exe: str) -> None:
    print("=== 3. Audio Loudness & True Peak Audit ===")
    for root, _, files in os.walk(AUDIO_DIR):
        for fn in sorted(files):
            if not fn.endswith((".ogg", ".wav")):
                continue
            p = os.path.join(root, fn)
            rel = os.path.relpath(p, BASE_DIR)
            if fn.endswith(".ogg"):
                res = subprocess.run(
                    [ffmpeg_exe, "-hide_banner", "-nostats", "-i", p, "-vn", "-af", "ebur128=peak=true:framelog=quiet", "-f", "null", "-"],
                    capture_output=True,
                    text=True,
                )
                lufs = "?"
                tp = "?"
                for line in res.stderr.splitlines():
                    if "I:" in line and "LUFS" in line:
                        lufs = line.strip()
                    if "Peak:" in line and "dBFS" in line:
                        tp = line.strip()
                print(f"  {rel:52s} | {lufs} | {tp}")
            else:
                with wave.open(p, "rb") as wf:
                    ch, sw, sr, nf = wf.getnchannels(), wf.getsampwidth(), wf.getframerate(), wf.getnframes()
                    raw = wf.readframes(nf)
                vals = struct.unpack(f"<{nf * ch}h", raw)
                pk = max((abs(v) for v in vals), default=0) / 32767.0
                pk_db = 20 * math.log10(pk) if pk > 0 else -99.0
                print(f"  {rel:52s} | {ch}ch {sw*8}bit {sr}Hz | {nf/sr:.3f}s | peak={pk_db:5.1f} dBFS")


def main() -> None:
    ensure_dirs()
    ffmpeg_exe = get_ffmpeg()
    process_existing_assets(ffmpeg_exe)
    generate_missing_assets(ffmpeg_exe)
    verify_loudness_report(ffmpeg_exe)
    print("=== Done! ===")


if __name__ == "__main__":
    main()

