import math
import os
import struct
import wave
from PIL import Image

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UPLOAD_DIR = r"C:/Users/ASUS/.gemini/antigravity/brain/2dea773c-2573-4b15-b0f2-49e204714c85/.user_uploaded"

OUT_MC = os.path.join(BASE_DIR, "assets/characters/main_character/splash_art")
OUT_NPC = os.path.join(BASE_DIR, "assets/characters/side_characters_npc/npc/splash_art")
OUT_RESEP = os.path.join(BASE_DIR, "assets/characters/side_characters_npc/resepsionis/splash_art")
OUT_BG = os.path.join(BASE_DIR, "assets/characters/side_characters_npc/bodyguard/splash_art")
OUT_PROF = os.path.join(BASE_DIR, "assets/characters/side_characters_npc/professor/splash_art")
OUT_VOICES = os.path.join(BASE_DIR, "assets/audio/sfx/voices")

CANVAS_W = 320
CANVAS_H = 360


def ensure_dirs() -> None:
    for d in [OUT_MC, OUT_NPC, OUT_RESEP, OUT_BG, OUT_PROF, OUT_VOICES]:
        os.makedirs(d, exist_ok=True)


def split_dual_pose(path: str):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    col_ne = [any(im.getpixel((x, y))[3] > 0 for y in range(h)) for x in range(w)]
    spans = []
    cur = None
    for x, ne in enumerate(col_ne):
        if ne and cur is None:
            cur = x
        elif not ne and cur is not None:
            spans.append((cur, x))
            cur = None
    if cur is not None:
        spans.append((cur, w))
    assert len(spans) == 2, f"Expected 2 poses in {path}, got {spans}"

    b1 = im.crop((spans[0][0], 0, spans[0][1], h)).getbbox()
    b1 = (spans[0][0] + b1[0], b1[1], spans[0][0] + b1[2], b1[3])
    b2 = im.crop((spans[1][0], 0, spans[1][1], h)).getbbox()
    b2 = (spans[1][0] + b2[0], b2[1], spans[1][0] + b2[2], b2[3])
    return im.crop(b1), im.crop(b2)


def place_on_canvas(pose: Image.Image, dx: int = 0, dy: int = 0, top_y: int = 16) -> Image.Image:
    canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
    ox = (CANVAS_W - pose.width) // 2 + dx
    oy = top_y + dy
    # Paste crop so anything below CANVAS_H (hidden behind PanelBox anyway) clips cleanly
    canvas.paste(pose, (ox, oy))
    return canvas


def save_png(im: Image.Image, path: str) -> None:
    im.save(path, "PNG")
    print(f"[OK] {os.path.relpath(path, BASE_DIR)} ({im.size[0]}x{im.size[1]})")


def build_portraits() -> None:
    # (source_file, out_dir, prefix, top_y)
    specs = [
        ("media_1794932887740_da5ef78b.png", OUT_MC, "mc", 14),
        ("media_1794932887729_cca9a3b3.png", OUT_NPC, "wielino", 18),
        ("media_1794932887758_2580fad5.png", OUT_NPC, "reva", 16),
        ("media_1794933560419_75f49db2.png", OUT_RESEP, "intan", 20),
        ("media_1794932887748_dd39f9e1.png", OUT_BG, "bodyguard", 24),
    ]

    for fname, out_dir, prefix, top_y in specs:
        idle_pose, _ = split_dual_pose(os.path.join(UPLOAD_DIR, fname))
        idle_canvas = place_on_canvas(idle_pose, dx=0, dy=0, top_y=top_y)
        save_png(idle_canvas, os.path.join(out_dir, f"{prefix}_idle.png"))

    # Standardize Prof Reza Auditzy onto the exact same 320x360 canvas so sizing matches 1:1
    src = Image.open(os.path.join(OUT_PROF, "prof_avatar_idle.png")).convert("RGBA")
    scaled = src.resize((int(round(src.width * 0.90)), int(round(src.height * 0.90))), Image.LANCZOS)
    canvas = place_on_canvas(scaled, dx=0, dy=0, top_y=18)
    save_png(canvas, os.path.join(OUT_PROF, "prof_portrait_idle.png"))


def soft_pulse(phase: float, duty: float = 0.38, softness: float = 0.25) -> float:
    # Smooth band-limited-style pulse between -1 and 1 (reduces harsh digital buzz)
    # Mix fundamental + smoothed odd/even harmonics
    s = 0.0
    for k in range(1, 7):
        amp = (1.0 / (k ** (1.0 + softness))) * math.sin(math.pi * k * duty)
        s += amp * math.sin(2.0 * math.pi * k * phase)
    return s


def tri_wave(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * abs(p - 0.5) - 1.0


def synthesize_blip(
    dur: float,
    f_start: float,
    f_end: float,
    mode: str,
    vib_hz: float = 0.0,
    vib_depth: float = 0.0,
    amp: float = 0.42,
    sample_rate: int = 44100,
):
    n = int(sample_rate * dur)
    samples = []
    phase = 0.0
    for i in range(n):
        t = i / sample_rate
        u = t / dur
        # Smooth click-free envelope (4ms attack, cosine/exp release)
        attack = min(1.0, t / 0.004)
        release = math.cos(min(1.0, max(0.0, (u - 0.55) / 0.45)) * (math.pi * 0.5)) ** 1.4
        env = attack * release

        freq = f_start + (f_end - f_start) * (u ** 0.85)
        if vib_hz > 0.0:
            freq *= 1.0 + vib_depth * math.sin(2.0 * math.pi * vib_hz * t)
        phase += freq / sample_rate

        if mode == "mc":
            raw = 0.55 * tri_wave(phase) + 0.45 * soft_pulse(phase, duty=0.35, softness=0.45)
        elif mode == "mc_thought":
            raw = 0.65 * math.sin(2.0 * math.pi * phase) + 0.35 * tri_wave(phase)
        elif mode == "prof":
            raw = 0.50 * tri_wave(phase) + 0.35 * soft_pulse(phase, duty=0.42, softness=0.55) + 0.15 * math.sin(2.0 * math.pi * phase * 2.0)
        elif mode == "wielino":
            # Relaxed chill gamer voice (like Sans/low pulse-tri blend)
            raw = 0.45 * tri_wave(phase) + 0.55 * soft_pulse(phase, duty=0.28, softness=0.75)
        elif mode == "bodyguard":
            # Deep gruff rumble
            raw = (
                0.55 * soft_pulse(phase, duty=0.32, softness=0.30)
                + 0.30 * tri_wave(phase)
                + 0.25 * math.sin(2.0 * math.pi * phase * 0.5)
            )
        elif mode == "intan":
            # Bright cheerful young female chime-talk
            raw = (
                0.58 * math.sin(2.0 * math.pi * phase)
                + 0.30 * tri_wave(phase)
                + 0.12 * math.sin(2.0 * math.pi * phase * 2.0)
            )
        elif mode == "reva":
            # Warm smooth alto female
            raw = (
                0.52 * tri_wave(phase)
                + 0.34 * math.sin(2.0 * math.pi * phase)
                + 0.14 * soft_pulse(phase, duty=0.45, softness=0.80)
            )
        else:  # mamah
            raw = 0.60 * math.sin(2.0 * math.pi * phase) + 0.30 * tri_wave(phase) + 0.10 * math.sin(2.0 * math.pi * phase * 2.0)

        samples.append(raw * env)

    peak = max(1e-6, max(abs(x) for x in samples))
    return [max(-0.98, min(0.98, (x / peak) * amp)) for x in samples]


def write_wav_mono(path: str, samples, sample_rate: int = 44100) -> None:
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        frames = bytearray()
        for s in samples:
            frames += struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767.0))
        wf.writeframes(bytes(frames))
    print(f"[OK] {os.path.relpath(path, BASE_DIR)} ({len(samples)/sample_rate*1000:.1f} ms)")


def build_voice_sfx() -> None:
    # 3 distinct natural syllable variations per character (Deltarune-inspired speech blips)
    voices = {
        "mc": [
            (0.050, 245.0, 272.0, 0.44),
            (0.048, 258.0, 278.0, 0.44),
            (0.052, 236.0, 256.0, 0.44),
        ],
        "mc_thought": [
            (0.044, 255.0, 268.0, 0.28),
            (0.042, 266.0, 274.0, 0.28),
            (0.046, 248.0, 258.0, 0.28),
        ],
        "prof": [
            (0.052, 218.0, 206.0, 0.42),
            (0.050, 226.0, 214.0, 0.42),
            (0.054, 210.0, 202.0, 0.42),
        ],
        "wielino": [
            (0.054, 192.0, 178.0, 0.44),
            (0.056, 184.0, 172.0, 0.44),
            (0.052, 198.0, 186.0, 0.44),
        ],
        "bodyguard": [
            (0.062, 114.0, 96.0, 0.50),
            (0.064, 108.0, 92.0, 0.50),
            (0.060, 118.0, 100.0, 0.50),
        ],
        "intan": [
            (0.046, 412.0, 460.0, 0.38),
            (0.045, 428.0, 474.0, 0.38),
            (0.048, 396.0, 442.0, 0.38),
        ],
        "reva": [
            (0.050, 336.0, 354.0, 0.40),
            (0.048, 348.0, 364.0, 0.40),
            (0.052, 326.0, 342.0, 0.40),
        ],
        "mamah": [
            (0.054, 294.0, 316.0, 0.38),
            (0.052, 306.0, 324.0, 0.38),
            (0.056, 286.0, 304.0, 0.38),
        ],
    }

    for char_key, variants in voices.items():
        for idx, (dur, f0, f1, amp) in enumerate(variants, start=1):
            samples = synthesize_blip(dur=dur, f_start=f0, f_end=f1, mode=char_key, amp=amp)
            write_wav_mono(os.path.join(OUT_VOICES, f"voice_{char_key}_{idx}.wav"), samples)


def main() -> None:
    print("=== Generating Dialogue Portraits & Deltarune Voice Blip SFX ===")
    ensure_dirs()
    build_portraits()
    build_voice_sfx()
    print("=== Done! ===")


if __name__ == "__main__":
    main()

