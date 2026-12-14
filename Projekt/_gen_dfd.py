#!/usr/bin/env python3
"""DFD – czytelne: rownolegle piony, bez krzywych sciezek."""

from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONT_B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def F(n, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, n)


def sz(draw, text, f):
    b = draw.textbbox((0, 0), text, font=f)
    return b[2] - b[0], b[3] - b[1]


def tcenter(draw, box, text, f):
    x0, y0, x1, y1 = box
    tw, th = sz(draw, text, f)
    draw.text(((x0 + x1 - tw) / 2, (y0 + y1 - th) / 2), text, font=f, fill="black")


def tlines(draw, box, text, f):
    lines = text.split("\n")
    hs = [sz(draw, ln, f)[1] for ln in lines]
    gap = 3
    total = sum(hs) + gap * (len(lines) - 1)
    y = (box[1] + box[3] - total) / 2
    for ln, h in zip(lines, hs):
        tw, _ = sz(draw, ln, f)
        draw.text(((box[0] + box[2] - tw) / 2, y), ln, font=f, fill="black")
        y += h + gap


def entity(draw, box, label, f):
    draw.rectangle(box, outline="black", width=3)
    tcenter(draw, box, label, f)


def process(draw, box, label, f):
    draw.rounded_rectangle(box, radius=14, outline="black", width=3)
    tlines(draw, box, label, f)


def store(draw, box, label, f):
    x0, y0, x1, y1 = box
    draw.line([(x0, y0), (x1, y0)], fill="black", width=3)
    draw.line([(x0, y1), (x1, y1)], fill="black", width=3)
    tcenter(draw, box, label, f)


def label_at(draw, x, y, text, f):
    tw, th = sz(draw, text, f)
    pad = 3
    draw.rectangle(
        [x - tw / 2 - pad, y - th / 2 - pad, x + tw / 2 + pad, y + th / 2 + pad],
        fill="white",
    )
    draw.text((x - tw / 2, y - th / 2), text, font=f, fill="black")


def arrow(draw, pts):
    draw.line(pts, fill="black", width=2)
    x1, y1 = pts[-2]
    x2, y2 = pts[-1]
    dx, dy = x2 - x1, y2 - y1
    L = max((dx * dx + dy * dy) ** 0.5, 1e-6)
    ux, uy = dx / L, dy / L
    px, py = -uy, ux
    ah = 12
    draw.polygon(
        [
            pts[-1],
            (x2 - ah * ux + 5.5 * px, y2 - ah * uy + 5.5 * py),
            (x2 - ah * ux - 5.5 * px, y2 - ah * uy - 5.5 * py),
        ],
        fill="black",
    )


def vert_pair(draw, x, y_top, y_bot, lab_down, lab_up, f, gap=28):
    """Dwie rownolegle strzalki pionowe: w dol i w gore."""
    arrow(draw, [(x - gap / 2, y_top), (x - gap / 2, y_bot)])
    arrow(draw, [(x + gap / 2, y_bot), (x + gap / 2, y_top)])
    mid = (y_top + y_bot) / 2
    if lab_down:
        label_at(draw, x - gap / 2 - 55, mid, lab_down, f)
    if lab_up:
        label_at(draw, x + gap / 2 + 50, mid, lab_up, f)


def make_kontekst(path):
    W, H = 1100, 800
    img = Image.new("RGB", (W, H), "white")
    d = ImageDraw.Draw(img)
    ft, ft_t, fl = F(20), F(22, True), F(15)

    d.text((30, 22), "DFD – diagram kontekstu", font=ft_t, fill="black")

    system = (420, 350, 680, 470)
    klient = (40, 370, 230, 450)
    recepcja = (440, 70, 660, 150)
    admin = (440, 650, 660, 730)

    process(d, system, "0\nsystem basenu", ft)
    entity(d, klient, "klient", ft)
    entity(d, recepcja, "recepcja", ft)
    entity(d, admin, "administrator", ft)

    # klient – poziomo
    arrow(d, [(230, 390), (420, 390)])
    label_at(d, 325, 368, "zapis, rezerwacja", fl)
    arrow(d, [(420, 430), (230, 430)])
    label_at(d, 325, 452, "zajecia, potwierdzenie", fl)

    # recepcja – pion, etykiety po lewej i prawej
    arrow(d, [(500, 150), (500, 350)])
    label_at(d, 360, 250, "klient, karnet, wejscie", fl)
    arrow(d, [(600, 350), (600, 150)])
    label_at(d, 720, 250, "potwierdzenie, decyzja", fl)

    # admin
    arrow(d, [(500, 650), (500, 470)])
    label_at(d, 360, 560, "kadry, dyzury", fl)
    arrow(d, [(600, 470), (600, 650)])
    label_at(d, 680, 560, "raport", fl)

    img.save(path)
    print("ok", path)


def make_poziom0(path):
    W, H = 1560, 760
    img = Image.new("RGB", (W, H), "white")
    d = ImageDraw.Draw(img)
    ft, ft_t, fl, fs = F(17), F(22, True), F(13), F(14)

    d.text((28, 10), "DFD – poziom 0", font=ft_t, fill="black")

    # 6 procesow w rzedzie
    xs = [130, 380, 630, 880, 1130, 1380]
    pw, ph = 200, 74
    py = 280
    names = [
        "1.0\nklienci i karnety",
        "2.0\nwejscia",
        "3.0\nzajecia i zapisy",
        "4.0\nrezerwacje torow",
        "5.0\nkadry",
        "6.0\nraporty",
    ]
    # cennik/terminy z kontekstu (admin) wchodza w 1.0 i 3.0 – dopisek przy procesie
    procs = []
    for x, name in zip(xs, names):
        box = (x - pw / 2, py, x + pw / 2, py + ph)
        procs.append(box)
        process(d, box, name, fs)

    # aktorzy – szerokie, zeby pokrywaly oba procesy pod spodem
    eh = 58
    ay = 90
    pairs = [(0, 1, "recepcja"), (2, 3, "klient"), (4, 5, "administrator")]
    actors = {}
    for i, j, name in pairs:
        # od lewego procesu do prawego (+ margines)
        x0 = xs[i] - 50
        x1 = xs[j] + 50
        box = (x0, ay, x1, ay + eh)
        actors[name] = box
        entity(d, box, name, ft)

    # magazyny
    sw, sh = 155, 44
    sy = 620
    store_x = {
        "D1": xs[0] - 75,
        "D2": xs[0] + 75,
        "D3": xs[1],
        "D4": xs[2],
        "D5": xs[3],
        "D6": xs[4],
    }
    store_lab = {
        "D1": "D1 klienci",
        "D2": "D2 karnety",
        "D3": "D3 wejscia",
        "D4": "D4 zajecia/zapisy",
        "D5": "D5 rezerwacje",
        "D6": "D6 kadry",
    }
    stores = {}
    for k, x in store_x.items():
        box = (x - sw / 2, sy, x + sw / 2, sy + sh)
        stores[k] = box
        store(d, box, store_lab[k], fs)

    # === aktor <-> proces: rownolegle piony ===
    # recepcja – 1.0
    vert_pair(d, xs[0], actors["recepcja"][3], py, "sprzedaz", "potwierdzenie", fl)
    # recepcja – 2.0
    vert_pair(d, xs[1], actors["recepcja"][3], py, "wejscie", "decyzja", fl)
    # klient – 3.0
    vert_pair(d, xs[2], actors["klient"][3], py, "zapis", "lista zajec", fl)
    # klient – 4.0
    vert_pair(d, xs[3], actors["klient"][3], py, "rezerwacja", "potwierdzenie", fl)
    # admin – 5.0 (tylko w dol)
    arrow(d, [(xs[4] - 14, actors["administrator"][3]), (xs[4] - 14, py)])
    label_at(d, xs[4] - 85, 155, "kadry, dyzury", fl)
    # admin – 6.0
    vert_pair(d, xs[5], actors["administrator"][3], py, "zakres", "raport", fl)

    # === proces -> magazyn ===
    # 1.0 -> D1, D2
    arrow(d, [(xs[0] - 40, py + ph), (xs[0] - 40, 480), (store_x["D1"], 480), (store_x["D1"], sy)])
    label_at(d, xs[0] - 100, 460, "zapis", fl)
    arrow(d, [(xs[0] + 40, py + ph), (xs[0] + 40, 510), (store_x["D2"], 510), (store_x["D2"], sy)])
    label_at(d, xs[0] + 115, 490, "zapis/odczyt", fl)

    # 2.0 -> D3 + odczyt D2
    arrow(d, [(xs[1], py + ph), (xs[1], 480), (store_x["D3"], 480), (store_x["D3"], sy)])
    label_at(d, xs[1] + 55, 460, "zapis", fl)
    arrow(d, [(xs[1] - 55, py + ph), (xs[1] - 55, 550), (store_x["D2"] + 35, 550), (store_x["D2"] + 35, sy)])
    label_at(d, xs[1] - 110, 530, "odczyt", fl)

    # 3.0 -> D4 (prosto w dol)
    arrow(d, [(xs[2], py + ph), (store_x["D4"], sy)])
    label_at(d, xs[2] + 75, 480, "zapis/odczyt", fl)

    # 4.0 -> D5
    arrow(d, [(xs[3], py + ph), (store_x["D5"], sy)])
    label_at(d, xs[3] + 75, 480, "zapis/odczyt", fl)

    # 5.0 -> D6
    arrow(d, [(xs[4], py + ph), (store_x["D6"], sy)])
    label_at(d, xs[4] - 85, 480, "zapis/odczyt", fl)

    # 6.0 – jasna notatka zamiast 6 strzalek do magazynow
    lines = ["bierze dane z D1–D6", "(do raportu)"]
    gap = 3
    widths = [sz(d, ln, fl)[0] for ln in lines]
    heights = [sz(d, ln, fl)[1] for ln in lines]
    tw, th = max(widths), sum(heights) + gap
    nx, ny = xs[5] - tw / 2, py + ph + 28
    d.rectangle([nx - 10, ny - 6, nx + tw + 10, ny + th + 6], outline="black", width=2, fill="white")
    y = ny
    for ln, w, h in zip(lines, widths, heights):
        d.text((xs[5] - w / 2, y), ln, font=fl, fill="black")
        y += h + gap
    d.line([(xs[5], py + ph), (xs[5], ny - 6)], fill="black", width=2)

    img.save(path)
    print("ok", path)


if __name__ == "__main__":
    make_kontekst("dfd_kontekst.png")
    make_poziom0("dfd_poziom0.png")
