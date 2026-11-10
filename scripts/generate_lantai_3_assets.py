"""
Generator Aset Pixel-Art untuk Lantai 3 (Abstraksi - Ruang Arsip / Lab)
Diselaraskan 100% dengan art style Lantai 1 & Lantai 2:
- Map menggunakan profil dinding, baseboard metalik, border 14px, lantai biru-abu halus,
  bayangan ambient occlusion, dan void hitam pekat (0,0,0) yang sama persis dengan Map_Lantai 1.png.
- Objek dunia (Whiteboard, PC Desk, Bookshelf Silver, Wall Keypad, Security Door) menggunakan
  palet silver-steel laboratorium & outline pixel-art tajam yang selaras dengan objek Lantai 1.
"""

import os
import sys
from PIL import Image, ImageDraw, ImageChops, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lantai3_retro_world  # noqa: E402

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD_DIR = os.path.join(BASE_DIR, "assets", "puzzle", "puzzle_lantai_3", "world")
UI_DIR = os.path.join(BASE_DIR, "assets", "puzzle", "puzzle_lantai_3", "ui")

os.makedirs(WORLD_DIR, exist_ok=True)
os.makedirs(UI_DIR, exist_ok=True)


def save_pixel_art(img: Image.Image, folder: str, filename: str, scale: int = 1) -> None:
    if scale > 1:
        img = img.resize((img.width * scale, img.height * scale), Image.Resampling.NEAREST)
    path = os.path.join(folder, filename)
    img.save(path, "PNG", optimize=True)
    print(f"[OK] Saved: {path} ({img.width}x{img.height})")


def draw_bevel_box(
    draw: ImageDraw.ImageDraw,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    fill,
    outline,
    hi_top=None,
    sh_bot=None,
) -> None:
    draw.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)
    if hi_top and (x1 - x0) >= 2 and (y1 - y0) >= 2:
        draw.line([x0 + 1, y0 + 1, x1 - 1, y0 + 1], fill=hi_top)
        draw.line([x0 + 1, y0 + 1, x0 + 1, y1 - 1], fill=hi_top)
    if sh_bot and (x1 - x0) >= 2 and (y1 - y0) >= 2:
        draw.line([x0 + 1, y1 - 1, x1 - 1, y1 - 1], fill=sh_bot)
        draw.line([x1 - 1, y0 + 1, x1 - 1, y1 - 1], fill=sh_bot)


# ==============================================================================
# 1. WORLD ASSET: MAP LANTAI 3 (1280 x 720) — Selaras 100% dengan Map_Lantai 1.png
# ==============================================================================
def generate_map_lantai_3_easy() -> None:
    W, H = 1280, 720
    CUT_Y = 690  # Koridor bawah terpotong rapi ke hitam pekat pada y=690

    # Interior = seluruh area dalam ruangan (dinding atas + lantai + koridor bawah)
    MAIN_ROOM = (100, 54, 1180, 620)
    CORRIDOR = (540, 620, 740, H)
    INTERIOR = [MAIN_ROOM, CORRIDOR]

    BAND = 14
    BAND_COLORS = {
        1: (46, 54, 63),
        2: (46, 54, 63),
        3: (110, 118, 127),
        4: (158, 166, 175),
        5: (158, 166, 175),
        13: (98, 104, 110),
        14: (36, 40, 46),
    }
    BAND_FILL = (134, 142, 150)

    FLOOR = (180, 189, 197)
    SHADOW_SIDE = (165, 173, 181)
    SHADOW_TOP = (155, 163, 171)
    SHADOW_SIDE_PX = 16
    SHADOW_TOP_PX = 17

    # Profil vertikal dinding atas + baseboard metalik (total 166px: y=54..220)
    FACE_H = 147
    PROFILE = []
    PROFILE += [(150, 158, 168)]
    PROFILE += [(196, 203, 211)] * 2
    PROFILE += [(190, 197, 206)] * 8
    PROFILE += [(212, 218, 225)]
    PROFILE += [(227, 232, 238)] * (138 - 12)
    PROFILE += [(215, 220, 228)] * 6
    PROFILE += [(200, 206, 214)] * 3
    assert len(PROFILE) == FACE_H
    PROFILE += [(136, 144, 154)]
    PROFILE += [(98, 107, 117)] * 2
    PROFILE += [(162, 170, 180)] * 2
    PROFILE += [(142, 150, 160)] * 10
    PROFILE += [(124, 133, 142)]
    PROFILE += [(80, 90, 99)] * 2
    PROFILE += [(120, 129, 138)]
    WALL_TOTAL = len(PROFILE)  # 166 -> 54 + 166 = 220

    FACES = [(MAIN_ROOM[0], MAIN_ROOM[2], MAIN_ROOM[1])]

    def rect(draw: ImageDraw.ImageDraw, r, fill, grow: int = 0) -> None:
        x0, y0, x1, y1 = r
        draw.rectangle([x0 - grow, y0 - grow, x1 - 1 + grow, y1 - 1 + grow], fill=fill)

    def dilate(mask: Image.Image, n: int) -> Image.Image:
        for _ in range(n):
            mask = mask.filter(ImageFilter.MaxFilter(3))
        return mask

    # Background luar wajib hitam pekat (0,0,0) agar DarkOverlay.gd mendeteksi batas luar
    img = Image.new("RGB", (W, H), (0, 0, 0))
    d = ImageDraw.Draw(img)

    # 1) Sabuk border tembok 14px (dilukis dari jarak terluar ke dalam)
    for dist in range(BAND, 0, -1):
        c = BAND_COLORS.get(dist, BAND_FILL)
        for r in INTERIOR:
            rect(d, r, c, grow=dist)

    # 2) Lantai dasar interior
    for r in INTERIOR:
        rect(d, r, FLOOR)

    # Mask untuk dinding atas & lantai
    face_mask = Image.new("L", (W, H), 0)
    fd = ImageDraw.Draw(face_mask)
    for x0, x1, top in FACES:
        fd.rectangle([x0, top, x1 - 1, top + WALL_TOTAL - 1], fill=255)

    interior_mask = Image.new("L", (W, H), 0)
    idr = ImageDraw.Draw(interior_mask)
    for r in INTERIOR:
        rect(idr, r, 255)
    floor_mask = ImageChops.subtract(interior_mask, face_mask)
    nonfloor = ImageChops.invert(floor_mask)

    # 3) Ambient-occlusion lantai di dekat tembok samping/bawah & di bawah baseboard
    side = ImageChops.multiply(dilate(nonfloor, SHADOW_SIDE_PX), floor_mask)
    img.paste(SHADOW_SIDE, mask=side)

    top = ImageChops.multiply(dilate(face_mask, SHADOW_TOP_PX), floor_mask)
    img.paste(SHADOW_TOP, mask=top)

    # 4) Permukaan dinding atas + baseboard metalik
    for x0, x1, ty in FACES:
        for i, c in enumerate(PROFILE):
            d.line([(x0, ty + i), (x1 - 1, ty + i)], fill=c)

    # 5) Potong ujung bawah koridor menjadi hitam pekat
    d.rectangle([0, CUT_Y, W - 1, H - 1], fill=(0, 0, 0))

    save_pixel_art(img.convert("RGBA"), WORLD_DIR, "map_lantai_3_easy.png", scale=1)


# ==============================================================================
# 7. UI ASSETS: TOMBOL CLOSE & POPUP FRAMES (Selaras dengan UI Lantai 1)
# ==============================================================================
def generate_btn_close() -> None:
    w, h = 22, 22
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    OUTLINE = (42, 14, 18, 255)
    RED_HI = (252, 118, 118, 255)
    RED_BASE = (224, 56, 56, 255)
    RED_DARK = (168, 32, 36, 255)

    draw_bevel_box(
        draw, 1, 1, w - 2, h - 2, fill=RED_BASE, outline=OUTLINE, hi_top=RED_HI, sh_bot=RED_DARK
    )

    # Silang X putih tebal dengan bayangan
    for i in range(6, 16):
        for dx, dy in [(0, 0), (1, 0), (0, 1)]:
            draw.point((i + dx, i + dy + 1), fill=RED_DARK)
            draw.point((w - 1 - i - dx, i + dy + 1), fill=RED_DARK)
    for i in range(6, 16):
        for dx, dy in [(0, 0), (1, 0), (0, 1)]:
            draw.point((i + dx, i + dy), fill=(255, 255, 255, 255))
            draw.point((w - 1 - i - dx, i + dy), fill=(255, 255, 255, 255))

    save_pixel_art(img, UI_DIR, "btn_close.png", scale=2)


def generate_popup_whiteboard() -> None:
    w, h = 430, 270
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    OUTLINE = (28, 36, 46, 255)
    FRAME_HI = (228, 234, 242, 255)
    FRAME_MID = (182, 192, 204, 255)
    FRAME_DARK = (126, 136, 150, 255)

    draw_bevel_box(
        draw, 2, 2, w - 3, h - 3, fill=FRAME_MID, outline=OUTLINE, hi_top=FRAME_HI, sh_bot=FRAME_DARK
    )
    draw.rectangle([14, 14, w - 15, h - 20], fill=(246, 249, 252, 255), outline=OUTLINE)
    draw.line([15, 15, w - 16, 15], fill=(220, 228, 236, 255))

    # Garis pembatas header catatan
    draw.line([28, 44, w - 29, 44], fill=(186, 198, 212, 255))
    draw.line([28, 45, w - 29, 45], fill=(214, 222, 232, 255))

    # Baut sudut
    for cx, cy in [(7, 7), (w - 9, 7), (7, h - 9), (w - 9, h - 9)]:
        draw.rectangle([cx, cy, cx + 2, cy + 2], fill=(96, 106, 120, 255))

    save_pixel_art(img, UI_DIR, "popup_whiteboard.png", scale=2)


def generate_popup_pc() -> None:
    w, h = 430, 270
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    OUTLINE = (20, 26, 34, 255)
    BEZEL_HI = (146, 158, 174, 255)
    BEZEL_MID = (92, 104, 120, 255)
    BEZEL_DARK = (56, 66, 80, 255)

    draw_bevel_box(
        draw, 2, 2, w - 3, h - 3, fill=BEZEL_MID, outline=OUTLINE, hi_top=BEZEL_HI, sh_bot=BEZEL_DARK
    )
    draw.rectangle([16, 16, w - 17, h - 26], fill=(14, 26, 34, 255), outline=OUTLINE)
    draw.rectangle([20, 20, w - 21, h - 30], fill=(18, 34, 44, 255))

    # Scanlines halus pada layar
    for sy in range(22, h - 30, 3):
        draw.line([21, sy, w - 22, sy], fill=(15, 29, 38, 255))

    # Header bar terminal
    draw.rectangle([24, 24, w - 25, 30], fill=(32, 78, 96, 255))
    draw.line([28, 52, w - 29, 52], fill=(46, 168, 108, 255))

    # Indikator LED bawah monitor
    draw.rectangle([w - 42, h - 16, w - 32, h - 12], fill=(64, 236, 128, 255), outline=OUTLINE)

    save_pixel_art(img, UI_DIR, "popup_pc.png", scale=2)


def generate_popup_book() -> None:
    w, h = 430, 270
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    OUTLINE = (42, 26, 16, 255)
    COVER_BASE = (128, 68, 36, 255)
    COVER_HI = (164, 94, 52, 255)
    COVER_DARK = (88, 44, 22, 255)
    PAPER = (248, 240, 220, 255)
    PAPER_SH = (226, 214, 188, 255)
    LINE_COL = (232, 222, 200, 255)

    draw_bevel_box(
        draw, 4, 6, w - 5, h - 5, fill=COVER_BASE, outline=OUTLINE, hi_top=COVER_HI, sh_bot=COVER_DARK
    )

    mid = w // 2
    # Halaman kiri & kanan
    draw.rectangle([16, 14, mid - 3, h - 15], fill=PAPER, outline=OUTLINE)
    draw.rectangle([mid + 3, 14, w - 17, h - 15], fill=PAPER, outline=OUTLINE)

    # Bayangan lipatan tengah buku
    draw.rectangle([mid - 9, 15, mid - 3, h - 16], fill=PAPER_SH)
    draw.rectangle([mid + 3, 15, mid + 9, h - 16], fill=PAPER_SH)
    draw.rectangle([mid - 2, 12, mid + 2, h - 13], fill=COVER_DARK, outline=OUTLINE)

    # Garis-garis halus kertas jurnal
    for py in range(44, h - 24, 12):
        draw.line([26, py, mid - 14, py], fill=LINE_COL)
        draw.line([mid + 14, py, w - 27, py], fill=LINE_COL)

    # Pita pembatas buku merah
    draw.rectangle([mid - 3, h - 14, mid + 3, h - 2], fill=(204, 48, 48, 255), outline=OUTLINE)

    save_pixel_art(img, UI_DIR, "popup_book.png", scale=2)


def generate_popup_keypad_and_buttons() -> None:
    w, h = 260, 300
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    OUTLINE = (26, 34, 44, 255)
    BODY_HI = (224, 232, 240, 255)
    BODY_MID = (176, 186, 198, 255)
    BODY_DARK = (118, 128, 142, 255)

    draw_bevel_box(
        draw, 2, 2, w - 3, h - 3, fill=BODY_MID, outline=OUTLINE, hi_top=BODY_HI, sh_bot=BODY_DARK
    )
    draw.rectangle([12, 12, w - 13, h - 13], outline=BODY_DARK)

    # Baut sudut
    for cx, cy in [(7, 7), (w - 11, 7), (7, h - 11), (w - 11, h - 11)]:
        draw.rectangle([cx, cy, cx + 3, cy + 3], fill=(92, 102, 116, 255), outline=OUTLINE)

    # Slot status atas
    draw.rectangle([25, 21, w - 26, 40], fill=(28, 36, 46, 255), outline=OUTLINE)

    # Layar LCD
    draw.rectangle([25, 44, w - 26, 88], fill=(16, 30, 38, 255), outline=OUTLINE)
    draw.rectangle([28, 47, w - 29, 85], fill=(22, 42, 52, 255))

    # Area tombol bawah
    draw.rectangle([38, 108, w - 39, h - 20], fill=(138, 148, 162, 255), outline=OUTLINE)

    save_pixel_art(img, UI_DIR, "popup_keypad.png", scale=2)

    # Tombol Keypad (Normal, Hover, Pressed)
    bw, bh = 49, 32
    states = {
        "keypad_btn_normal.png": ((224, 230, 238, 255), (246, 250, 255, 255), (158, 168, 182, 255)),
        "keypad_btn_hover.png": ((242, 246, 252, 255), (255, 255, 255, 255), (182, 192, 206, 255)),
        "keypad_btn_pressed.png": ((168, 178, 192, 255), (138, 148, 162, 255), (210, 218, 228, 255)),
    }
    for fname, (fill_c, hi_c, sh_c) in states.items():
        bimg = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
        bdraw = ImageDraw.Draw(bimg)
        draw_bevel_box(
            bdraw, 1, 1, bw - 2, bh - 2, fill=fill_c, outline=OUTLINE, hi_top=hi_c, sh_bot=sh_c
        )
        save_pixel_art(bimg, UI_DIR, fname, scale=2)


if __name__ == "__main__":
    print("=== Regenerating Harmonized Lantai 3 Assets ===")
    generate_map_lantai_3_easy()
    lantai3_retro_world.generate_all(WORLD_DIR)
    generate_btn_close()
    generate_popup_whiteboard()
    generate_popup_pc()
    generate_popup_book()
    generate_popup_keypad_and_buttons()
    print("=== Done! ===")
