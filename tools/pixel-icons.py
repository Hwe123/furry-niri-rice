#!/usr/bin/env python3
"""Furry Rice pixel icons: original 16x16 pixel art in a Terraria-like style.

Every icon is an ASCII grid (one char = one pixel, see PAL). The script adds the
shared style by itself: a dark outline around each layer, a soft highlight on the
top/left edge and a shade on the bottom/right edge. Output: PNG x4 (64x64), no
Pillow needed. Usage:  tools/pixel-icons.py [out_dir] [--sheet sheet.png]
"""
import os
import struct
import sys
import zlib

OUTLINE = (0x12, 0x10, 0x1a)
PAL = {
    "k": OUTLINE,
    "w": (0xf4, 0xf1, 0xe8), "g": (0xb8, 0xbc, 0xc8), "G": (0x7a, 0x7f, 0x8f), "d": (0x4a, 0x4d, 0x5c),
    "y": (0xf5, 0xc8, 0x42), "Y": (0xb0, 0x78, 0x18), "o": (0xff, 0x8a, 0x2a), "r": (0xe4, 0x3b, 0x44),
    "R": (0x9e, 0x1f, 0x2b), "p": (0xff, 0x7e, 0xb6), "v": (0xa3, 0x5b, 0xff), "b": (0x3a, 0x8e, 0xe6),
    "c": (0x7f, 0xdc, 0xff), "n": (0x2b, 0x3a, 0x78), "e": (0x5a, 0xc5, 0x4f), "E": (0x2f, 0x8a, 0x3a),
    "l": (0xb6, 0xff, 0x3b), "u": (0xa0, 0x64, 0x2d), "U": (0x6b, 0x3e, 0x1d), "s": (0xe8, 0xb0, 0x7a),
    "m": (0xff, 0xf3, 0xb0),
    # wifi arcs (recoloured for the signal levels)
    "A": (0x7f, 0xdc, 0xff), "B": (0x7f, 0xdc, 0xff), "C": (0x7f, 0xdc, 0xff), "D": (0x7f, 0xdc, 0xff),
}
FLAT = {"k"}          # never shaded


def mix(c, t, k):
    return tuple(round(a + (b - a) * k) for a, b in zip(c, t))


def parse(art):
    rows = [r for r in art.strip("\n").split("\n")]
    rows = [r.strip() for r in rows]
    w = max(len(r) for r in rows)
    return [r.ljust(w, ".") for r in rows]


def mirror(g):
    return [r[::-1] for r in g]


def flipv(g):
    return g[::-1]


def rot90(g):        # clockwise
    h, w = len(g), len(g[0])
    return ["".join(g[h - 1 - y][x] for y in range(h)) for x in range(w)]


def recolor(g, m):
    return ["".join(m.get(ch, ch) for ch in r) for r in g]


class Canvas:
    def __init__(self, n=16):
        self.n = n
        self.px = [[None] * n for _ in range(n)]

    def blit(self, grid, x=None, y=None, outline=True, shade=True):
        h, w = len(grid), len(grid[0])
        if x is None:
            x = (self.n - w) // 2
        if y is None:
            y = (self.n - h) // 2
        mask = set()
        for j, row in enumerate(grid):
            for i, ch in enumerate(row):
                if ch != "." and 0 <= x + i < self.n and 0 <= y + j < self.n:
                    mask.add((x + i, y + j))
        if outline:
            for (a, b) in mask:
                for da, db in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = (a + da, b + db)
                    if p not in mask and 0 <= p[0] < self.n and 0 <= p[1] < self.n:
                        self.px[p[1]][p[0]] = OUTLINE
        for j, row in enumerate(grid):
            for i, ch in enumerate(row):
                if ch == ".":
                    continue
                a, b = x + i, y + j
                if not (0 <= a < self.n and 0 <= b < self.n):
                    continue
                col = PAL[ch]
                if shade and ch not in FLAT:
                    tl = (a, b - 1) not in mask or (a - 1, b) not in mask
                    br = (a, b + 1) not in mask or (a + 1, b) not in mask
                    if tl and not br:
                        col = mix(col, (255, 255, 255), 0.32)
                    elif br and not tl:
                        col = mix(col, (0, 0, 0), 0.28)
                self.px[b][a] = col
        return self


def png(path, px, scale=4, bg=None):
    h, w = len(px), len(px[0])
    raw = bytearray()
    for y in range(h * scale):
        raw.append(0)
        for x in range(w * scale):
            c = px[y // scale][x // scale]
            if c is None:
                raw += bytes(bg + (255,)) if bg else b"\0\0\0\0"
            else:
                raw += bytes(c) + b"\xff"

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w * scale, h * scale, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)


A = {}   # name -> ASCII grid

A["paw"] = """
....y....y....
...yyy..yyy...
...yyy..yyy...
yy..y....y..yy
yyy........yyy
yyy..yyyy..yyy
.y..yyyyyy..y.
...yyyyyyyy...
..yyyyyyyyyy..
..yyyyyyyyyy..
..yyyyyyyyyy..
...yyy..yyy...
"""
A["sword"] = """
............gw
...........gwg
..........gwg.
.........gwg..
........gwg...
.......gwg....
......gwg.....
..y..gwg......
...ygwg.......
....yg........
...uyy........
..uu..y.......
.uu...........
yy............
"""
A["arrow_left"] = """
.....y......
....yy......
...yyy......
..yyyyyyyyyy
.yyyyyyyyyyy
..yyyyyyyyyy
...yyy......
....yy......
.....y......
"""
A["refresh"] = """
....eeeeee.e
..eeeeeeeeee
.eee....eeee
.ee....eeeee
ee..........
ee..........
ee........ee
ee........ee
.ee......ee.
.eee....eee.
..eeeeeeee..
....eeee....
"""
A["check"] = """
...........ee
..........eee
.........eee.
ee......eee..
eee....eee...
.eee..eee....
..eeeeee.....
...eeee......
....ee.......
"""
A["cross"] = """
rr......rr
rrr....rrr
.rrr..rrr.
..rrrrrr..
...rrrr...
...rrrr...
..rrrrrr..
.rrr..rrr.
rrr....rrr
rr......rr
"""
A["magnifier"] = """
...gggg.....
..gccccg....
.gcwccccg...
.gcwccccg...
.gccccccg...
.gccccccg...
..gccccg....
...gggguu...
.......uu...
........uu..
.........uu.
..........uu
"""
A["hourglass"] = """
yyyyyyyyyy
.uggggggu.
.u.ssss.u.
..u.ss.u..
...u..u...
...u..u...
..u.ss.u..
.u.ssss.u.
.ussssssu.
yyyyyyyyyy
"""
A["plus"] = """
...eeee...
...eeee...
...eeee...
eeeeeeeeee
eeeeeeeeee
eeeeeeeeee
eeeeeeeeee
...eeee...
...eeee...
...eeee...
"""
_arrow_down = """
....cccc....
....cccc....
....cccc....
....cccc....
.cccccccccc.
..cccccccc..
...cccccc...
....cccc....
.....cc.....
"""
_tray = """
g..........g
g..........g
gggggggggggg
"""
A["download"] = _arrow_down.strip("\n") + "\n" + _tray.strip("\n")
A["upload"] = "\n".join(flipv(parse(_arrow_down))) + "\n" + _tray.strip("\n")
A["film"] = """
dddddddddddddd
dwdwdwdwdwdwdd
dddddddddddddd
dbbbbbddbbbbbd
dbcwcbddbccbbd
dbccbbddbbcbbd
dbbbbbddbbbbbd
dddddddddddddd
dwdwdwdwdwdwdd
dddddddddddddd
"""
A["picture"] = """
uuuuuuuuuuuuuu
ucccccccccyycu
uccccccccyyyyu
ucccccccccyycu
uccccecccccccu
ucccEeeccccccu
uccEeeeecceccu
ucEeeeeeEeeecu
uEeeeeeeeeeeeu
uuuuuuuuuuuuuu
"""
A["palette"] = """
....ssssss....
..ssssssssss..
.ssrrssssbbss.
.ssrrssssbbss.
sssssssssssss.
sseesss..ssss.
sseesss..sss..
ssssssss.sss..
.ssyyssssss...
.ssyysssss....
..ssssss......
"""
A["eyedropper"] = """
..........dd
.........ddd
........dddd
.......gddd.
......cwg...
.....cwc....
....cwc.....
...cwc......
..ccc.......
.cc.........
c...........
"""
A["keyboard"] = """
dddddddddddddd
dggdggdggdgggd
dddddddddddddd
ddggdggdggdggd
dddddddddddddd
dgdggggggggdgd
dddddddddddddd
"""
A["lock"] = """
...gggg...
..gg..gg..
..g....g..
..g....g..
yyyyyyyyyy
yyyyyyyyyy
yyyykkyyyy
yyyykkyyyy
yyyyykyyyy
yyyyyyyyyy
"""
A["eye"] = """
....wwwwww....
..wwwwwwwwww..
.wwwwbbbbwwww.
wwwwbbkkbbwwww
wwwwbbkkbbwwww
.wwwwbbbbwwww.
..wwwwwwwwww..
....wwwwww....
"""
A["power"] = """
......rr......
..rr..rr..rr..
.rr...rr...rr.
rr....rr....rr
rr....rr....rr
rr..........rr
rr..........rr
.rr........rr.
..rrr....rrr..
....rrrrrr....
"""
A["door"] = """
.uuuuuuu.
uuUUUUUuu
uUuuuuuUu
uUuuuuuUu
uUUUUUUUu
uUuuuuuUu
uUuuuyuUu
uUuuuuuUu
uUUUUUUUu
uUuuuuuUu
uUuuuuuUu
uuuuuuuuu
"""
A["bell"] = """
.....yy.....
....yyyy....
...yyyyyy...
..yyyyyyyy..
..yyyyyyyy..
..yyyyyyyy..
.yyyyyyyyyy.
yyyyyyyyyyyy
yyyyyyyyyyyy
.....UU.....
"""
A["wifi"] = """
....AAAAAA....
..AAAAAAAAAA..
.AA........AA.
AA..BBBBBB..AA
...BBBBBBBB...
..BB......BB..
....CCCCCC....
...CC....CC...
......DD......
......DD......
"""
A["bt"] = """
.bbbbbbbbb.
bbbbbwbbbbb
bbbbbwwbbbb
bbwbbwbwbbb
bbbwbwwbbbb
bbbbwwbbbbb
bbbwbwwbbbb
bbwbbwbwbbb
bbbbbwwbbbb
bbbbbwbbbbb
.bbbbbbbbb.
"""
A["mic"] = """
...gggg...
..gggggg..
..gwgggg..
..gwgggg..
..gggggg..
u.gggggg.u
u..gggg..u
.u......u.
..uuuuuu..
....uu....
..uuuuuu..
"""
A["gamepad"] = """
..vvvv..vvvv..
.vvvvvvvvvvvv.
vvvwvvvvvvvrvv
vvwwwvvvvvyvgv
vvvwvvvvvvvevv
vvvvvvvvvvvvvv
vvvv......vvvv
.vv........vv.
"""
A["camera"] = """
....dddd......
gggggggggggggg
gdddgggggggyyg
ggggddddddgggg
gggddccccddggg
gggdccwcccdggg
gggdcccccbdggg
gggddcccbddggg
ggggddddddgggg
gggggggggggggg
"""
A["music"] = """
....vvvvvvv
....vvvvvvv
....v.....v
....v.....v
....v.....v
....v.....v
..vvv...vvv
.vvvv..vvvv
.vvvv..vvvv
..vv....vv.
"""
A["play"] = """
ee........
eeee......
eeeeee....
eeeeeeee..
eeeeeeeeee
eeeeeeeeee
eeeeeeee..
eeeeee....
eeee......
ee........
"""
A["pause"] = "\n".join(["yyy..yyy"] * 10)
A["stop"] = "\n".join(["rrrrrrrr"] * 8)
A["next"] = """
ee......yy
eeee....yy
eeeeee..yy
eeeeeee.yy
eeeeee..yy
eeee....yy
ee......yy
"""
A["clipboard"] = """
....gggg....
uuuggddgguuu
uwwwwwwwwwwu
uwwwwwwwwwwu
uwddddddwwwu
uwwwwwwwwwwu
uwdddddddwwu
uwwwwwwwwwwu
uwddddwwwwwu
uwwwwwwwwwwu
uuuuuuuuuuuu
"""
A["trash"] = """
....gggg....
gggggggggggg
............
.gggggggggg.
.ggdggdggdg.
.ggdggdggdg.
.ggdggdggdg.
.ggdggdggdg.
.ggdggdggdg.
..gggggggg..
"""
A["grid"] = "\n".join(["yyyyy.eeeee"] * 5 + ["..........."] + ["bbbbb.rrrrr"] * 5)
A["globe"] = """
....bbbb....
..bbeebbbb..
.bbeeeebbeb.
bbeeeebbbeeb
bbbeeebbbeeb
bbbbeebbbbeb
bbbbbbbeebbb
bbbbbbeeeebb
.bbbbbeeebb.
.bbbbbbeebb.
..bbbbbbbb..
....bbbb....
"""
A["doc"] = """
mmmmmmm...
mmmmmmms..
muuuummss.
mmmmmmmmmm
muuuuuuuum
mmmmmmmmmm
muuuuuuumm
mmmmmmmmmm
muuuuuuuum
mmmmmmmmmm
muuuuummmm
mmmmmmmmmm
"""
A["cpu"] = """
..y.y.y.y..
.ddddddddd.
ydgggggggdy
.dgcccccgd.
ydgcwcccgdy
.dgcccccgd.
ydgcccccgdy
.dgggggggd.
ydddddddddy
..y.y.y.y..
"""
A["ram"] = """
eeeeeeeeeeeeee
eddeddeddeddee
eddeddeddeddee
eddeddeddeddee
eeeeeeeeeeeeee
y.y.y.y.y.y.y.
"""
A["gpu"] = """
dddddddddddddd
ddggggddggggdd
dggrrggggrrggd
dggrrggggrrggd
ddggggddggggdd
dddddddddddddd
.yyyyyy.yyy...
"""
A["network"] = """
.....bbb.....
.....bbb.....
......g......
......g......
..ggggggggg..
..g.......g..
.bbb.....bbb.
.bbb.....bbb.
"""
A["thermometer"] = """
..gg..
.gwwg.
.gwwg.
.grrg.
.grrg.
.grrg.
.grrg.
grrrrg
grrrrg
.gggg.
"""
A["warning"] = """
......yy......
.....yyyy.....
.....ykky.....
....yykkyy....
....yykkyy....
...yyykkyyy...
...yyykkyyy...
..yyyyyyyyyy..
..yyyykkyyyy..
.yyyyykkyyyyy.
yyyyyyyyyyyyyy
"""
A["clock"] = """
...yyyyyy...
.yywwwwwwyy.
.ywwwwkwwwy.
ywwwwwkwwwwy
ywwwwwkwwwwy
ywwwwwkkkkwy
ywwwwwwwwwwy
ywwwwwwwwwwy
.ywwwwwwwwy.
.yywwwwwwyy.
...yyyyyy...
"""
A["calendar"] = """
..g......g..
rrgrrrrrrgrr
rrrrrrrrrrrr
wwwwwwwwwwww
wgwgwgwgwgww
wwwwwwwwwwww
wgwgwrwgwgww
wwwwwwwwwwww
wgwgwgwgwwww
wwwwwwwwwwww
"""
A["rocket"] = """
.....rr.....
....rrrr....
....gggg....
...gggggg...
...ggccgg...
...ggccgg...
...gggggg...
..rggggggr..
.rrggggggrr.
.rr.oyyo.rr.
.....oo.....
"""
A["sparkle"] = """
......y......
......y......
.....yyy.....
....yyyyy....
yyyyyywyyyyyy
....yyyyy....
.....yyy.....
......y......
..y...y......
.yyy.........
..y..........
"""
A["dice"] = """
wwwwwwwwww
wrrwwwwrrw
wrrwwwwrrw
wwwwwwwwww
wwwwrrwwww
wwwwrrwwww
wwwwwwwwww
wrrwwwwrrw
wrrwwwwrrw
wwwwwwwwww
"""
A["chevron"] = """
yy....
yyy...
.yyy..
..yyy.
...yyy
..yyy.
.yyy..
yyy...
yy....
"""
A["pin"] = """
..rrrrrr..
.rrrrrrrr.
rrrwwrrrrr
rrrwwrrrrr
rrrrrrrrrr
.rrrrrrrr.
..rrrrrr..
...rrrr...
....rr....
....rr....
"""
A["crosshair"] = """
.....e.....
...eeeee...
..e..e..e..
.e.......e.
.e...r...e.
eee.rrr.eee
.e...r...e.
.e.......e.
..e..e..e..
...eeeee...
.....e.....
"""
_cloud = """
......wwww....
..ww.wwwwww...
.wwwwwwwwwww..
.wwwwwwwwwwwww
wwwwwwwwwwwwww
wwwwwwwwwwwwww
.wwwwwwwwwwww.
"""
_cloud_small = """
.....www...
..ww.wwww..
.wwwwwwwww.
wwwwwwwwwww
wwwwwwwwwww
.wwwwwwwww.
"""
_sun_small = """
...yy...
.yyyyyy.
.yyyyyy.
yyyyyyyy
yyyyyyyy
.yyyyyy.
.yyyyyy.
...yy...
"""
_moon_small = """
..mmmm..
.mmm....
mmm.....
mmm.....
mmm.....
mmmm....
.mmmmmm.
..mmmm..
"""
_drops = """
.c...c...c...
.c...c...c...
.............
...c...c...c.
...c...c...c.
"""
_pour = """
b..b..b..b..b
b..b..b..b..b
.b..b..b..b..
.b..b..b..b..
"""
_flakes = """
.w...w...w.
www.www.www
.w...w...w.
"""
_bolt = """
....yy
...yy.
..yyyy
...yy.
..yy..
.yy...
"""
_fog = """
gggggggggg...
.............
..gggggggggg.
"""
A["lightning"] = """
.....yyyy
....yyyy.
...yyyy..
..yyyy...
.yyyyyyyy
....yyyy.
...yyyy..
..yyyy...
.yyy.....
yy.......
"""
A["wind"] = """
.........cc.
...........c
ccccccccccc.
............
cccccccccc..
..........c.
.........c..
............
cccccc......
"""
A["drop"] = """
...bb...
...bb...
..bbbb..
.bbbbbb.
.bwbbbb.
bwbbbbbb
bwbbbbbb
bbbbbbbb
.bbbbbb.
..bbbb..
"""
A["monitor"] = """
dddddddddddddd
dbbbbbbbbbbbbd
dbccbbbbbbbbbd
dbcbbbbbbbbbbd
dbbbbbbbbbbbbd
dbbbbbbbbbbbbd
dbbbbbbbbbbbbd
dddddddddddddd
.....gggg.....
...gggggggg...
"""
A["window"] = """
nnnnnnnnnnnnnn
nnnnnnnnnyynrn
nnnnnnnnnnnnnn
nccccccccccccn
nccccccccccccn
nccccccccccccn
nccccccccccccn
nccccccccccccn
nccccccccccccn
nnnnnnnnnnnnnn
"""
A["robot"] = """
.....yy.....
.....gg.....
.gggggggggg.
gggggggggggg
ggrrggggrrgg
ggrrggggrrgg
gggggggggggg
ggddddddddgg
gggggggggggg
.gggggggggg.
"""
A["branch"] = """
.ee.....ee.
.ee.....ee.
..g......g.
..g.....g..
..g...gg...
..g.gg.....
..gg.......
..g........
.ee........
.ee........
"""
A["undo"] = """
...y........
..yy........
.yyyyyyyy...
yyyyyyyyyyy.
.yy......yyy
..y.......yy
..........yy
.........yyy
......yyyyy.
......yyyy..
"""
A["blossom"] = """
..pp..pp..
.pppppppp.
pppppppppp
.pppyyppp.
pppyyyyppp
pppyyyyppp
.pppyyppp.
pppppppppp
.pppppppp.
..pp..pp..
"""
A["firework"] = """
y....r....v
.y...r...v.
..y..r..v..
...y...v...
...........
eee..w..ccc
...........
...p...b...
..p..o..b..
.p...o...b.
p....o....b
"""
A["rainbow"] = """
....rrrr....
..rroooorr..
.rooyyyyoor.
.royyeeyyor.
royeebbeeyor
roye....eyor
roye....eyor
roye....eyor
"""
A["bulb"] = """
...yyyy...
..yyyyyy..
.yywyyyyy.
.ywyyyyyy.
.yyyyyyyy.
..yyyyyy..
...yyyy...
...gggg...
...dddd...
....gg....
"""
A["flame"] = """
....r.....
...rr.....
...rrr..r.
..rrorr.rr
..rrooorrr
.rrooyoorr
.rroyyyorr
rrooyyyoor
rrooyyyoor
.rrooyoor.
..rrrrrr..
"""
A["move"] = """
.....y.....
....yyy....
...yyyyy...
.y...y...y.
yy...y...yy
yyyyyyyyyyy
yy...y...yy
.y...y...y.
...yyyyy...
....yyy....
.....y.....
"""
A["arrows_h"] = """
..y.......y..
.yy.......yy.
yyyyyyyyyyyyy
.yy.......yy.
..y.......y..
"""
A["app_epic"] = """
dddddddddddd
ddwwwwwwwddd
ddwwdddddddd
ddwwdddddddd
ddwwwwwwdddd
ddwwdddddddd
ddwwdddddddd
ddwwwwwwwddd
dddddddddddd
.dddddddddd.
...dddddd...
.....dd.....
"""
# ── programs (pixel takes on the apps, not copies of their logos) ──
A["app_brave"] = """
..oooooooo..
.oooooooooo.
oowwoooowwoo
oowwwoowwwoo
ooowwwwwwooo
oooowwwwoooo
.oooowwoooo.
..oooooooo..
...oooooo...
....oooo....
.....oo.....
"""
A["app_btop"] = """
dddddddddddddd
dkkkkkkkkkkkkd
dkkkkkkkkkeekd
dkkkkkkkkekkkd
dkkeekkkekkkkd
dkekkekekkkkkd
dekkkkeekkkkkd
dkkkkkkkkkkkkd
dddddddddddddd
"""
A["app_disk"] = """
gggggggggggggg
gddddddddddddg
gdwwwwwwwwwwdg
gddddddddddddg
gggggggggggggg
gggggggggggegg
gggggggggggggg
"""
A["app_cachyos"] = """
....ccccccc..
...ccccccc...
..ccc....e...
.ccc.........
.cc......ee..
.cc......ee..
.ccc.........
..ccc.....e..
...ccccccc...
....ccccccc..
"""
A["app_heroic"] = """
bbbbbbbbbbbb
bbbbbwwbbbbb
bbbbbwwbbbbb
bbbbbwwbbbbb
bbbyywwyybbb
bbbbbuubbbbb
.bbbbuubbbb.
..bbbbbbbb..
...bbbbbb...
.....bb.....
"""
A["app_macro"] = """
.dddddddddd.
dddddrrddddd
ddddrrrrdddd
dddrrrrrrddd
dddrrrrrrddd
ddddrrrrdddd
dddddrrddddd
dwdwdwdwdwdd
.dddddddddd.
"""
A["app_shelly"] = """
...pppppp...
..pspspspp..
.ppspspspsp.
.pspspspspp.
ppspspspspsp
.pspspspspp.
..ppspspp...
....pppp....
...pp..pp...
"""
A["app_noctalia"] = """
...vvvvvv...
.vvvvvvvvvv.
.vvvvmmvvvv.
vvvvmmvvvvvv
vvvmmvvvvwvv
vvvmmvvvvvvv
vvvmmmvvvvvv
vvvvmmmmvvvv
.vvvvmmvvvv.
.vvvvvvvvvv.
...vvvvvv...
"""
A["app_fortnite"] = """
..bbbbbbb...
.bbbbbbbbbb.
bb....uu..bb
b.....uu...b
......uu....
......uu....
......uu....
......uu....
......uu....
......uu....
"""
A["app_goverlay"] = """
dddddddddddd
dkkkkkkkkkkd
dkkkkkkkkykd
dkkkkkykkykd
dkkykkykkykd
dkkykkykkykd
dkkykkykkykd
dddddddddddd
"""
A["app_vim"] = """
.....ee.....
....eeee....
...eeeeee...
..ewweewwe..
.eewweewwee.
eeeewwwweeee
.eeeewweeee.
..eeeeeeee..
...eeeeee...
....eeee....
.....ee.....
"""
A["app_micro"] = """
dddddddddddddd
dkkkkkkkkkkkkd
dkvvvkyyyykkkd
dkkkeeeeekkkkd
dkkkcccckkkkkd
dkvvkyyykkkkkd
dkkkkkkkkkkkkd
dkwkkkkkkkkkkd
dddddddddddddd
"""
A["app_mpv"] = """
...vvvvvv...
.vvvvvvvvvv.
.vvvwvvvvvv.
vvvvwwvvvvvv
vvvvwwwvvvvv
vvvvwwwwvvvv
vvvvwwwvvvvv
vvvvwwvvvvvv
.vvvwvvvvvv.
.vvvvvvvvvv.
...vvvvvv...
"""
A["app_lutris"] = """
...oooooo...
.oooooooooo.
.oowwoooooo.
oooowwoooooo
oooowwoooooo
oooowwoooooo
oooowwoooooo
oooowwwwwooo
.ooowwwwwoo.
.oooooooooo.
...oooooo...
"""
A["app_nvidia"] = """
eeeeeeeeeeee
eeeeeeeeeeee
eeewwwwwweee
eewwkkkkwwee
ewwkkeekkwwe
ewwkkeekkwwe
eewwkkkkwwee
eeewwwwwweee
eeeeeeeeeeee
eeeeeeeeeeee
"""
A["app_octopi"] = """
...vvvvvv...
..vvvvvvvv..
.vvvvvvvvvv.
.vwkvvvvwkv.
.vkkvvvvkkv.
.vvvvvvvvvv.
.vvvvvvvvvv.
.v.vv.vv.vv.
v..v..v..v.v
"""
A["app_archive"] = """
uuuuuuuuuuuu
uUUUUyyUUUUu
uuuuuyyuuuuu
uuuuuyyuuuuu
uuuuuyyuuuuu
uUUUUUUUUUUu
uuuuuuuuuuuu
uuuuuuuuuuuu
uuuuuuuuuuuu
"""
A["app_meld"] = """
wwwwww.wwwwww
wddddw.wddddw
wwwwww.wwwwww
wrrrrw.weeeew
wwwwww.wwwwww
wddddw.wddddw
wwwwww.wwwwww
wrrrrw.weeeew
wwwwww.wwwwww
"""
A["app_roblox"] = """
...gggg.......
...ggggggg....
..gggggggggg..
..ggggddgggg..
.ggggdddgggg..
.gggggddggggg.
..gggggggggg..
....ggggggg...
.......gggg...
"""
A["app_wine"] = """
.gggggggg.
.grrrrrrg.
.grrrrrrg.
..grrrrg..
...gggg...
....gg....
....gg....
....gg....
..gggggg..
"""
_slash = """
rr..........
rrr.........
.rrr........
..rrr.......
...rrr......
....rrr.....
.....rrr....
......rrr...
.......rrr..
........rrr.
.........rrr
..........rr
"""


def build():
    out = {}
    for name, art in A.items():
        if name.startswith("_"):
            continue
        out[name] = Canvas().blit(parse(art))
    g = {k: parse(v) for k, v in A.items()}
    del out["sword"]
    out["swords"] = Canvas().blit(g["sword"], 1, 1).blit(mirror(g["sword"]), 1, 1)
    out["app_faugus"] = Canvas().blit(recolor(g["gamepad"], {"v": "b"}))
    out["arrow_up"] = Canvas().blit(rot90(g["arrow_left"]))
    out["arrow_right"] = Canvas().blit(mirror(g["arrow_left"]))
    out["prev"] = Canvas().blit(mirror(g["next"]))
    out["arrows_v"] = Canvas().blit(rot90(g["arrows_h"]))
    grey = {"A": "d", "B": "d", "C": "d", "D": "d"}
    out["wifi_1"] = Canvas().blit(recolor(g["wifi"], {"A": "d", "B": "d", "C": "d"}))
    out["wifi_2"] = Canvas().blit(recolor(g["wifi"], {"A": "d", "B": "d"}))
    out["wifi_3"] = Canvas().blit(recolor(g["wifi"], {"A": "d"}))
    sl = parse(_slash)
    for base, src in (("wifi_off", recolor(g["wifi"], grey)), ("bt_off", recolor(g["bt"], {"b": "d"})),
                      ("mic_off", g["mic"]), ("bell_off", g["bell"]), ("eye_off", g["eye"])):
        out[base] = Canvas().blit(src).blit(sl)
    cloud, cs = parse(_cloud), parse(_cloud_small)
    out["cloud"] = Canvas().blit(cloud)
    out["partly_cloudy"] = Canvas().blit(parse(_sun_small), 1, 1).blit(cs, 4, 7)
    out["partly_night"] = Canvas().blit(parse(_moon_small), 1, 1).blit(cs, 4, 7)
    out["rain"] = Canvas().blit(cloud, 1, 1).blit(parse(_drops), 1, 10)
    out["pour"] = Canvas().blit(recolor(cloud, {"w": "g"}), 1, 1).blit(parse(_pour), 1, 10)
    out["snow"] = Canvas().blit(cloud, 1, 1).blit(parse(_flakes), 2, 11)
    out["storm"] = Canvas().blit(recolor(cloud, {"w": "G"}), 1, 1).blit(parse(_bolt), 6, 9)
    out["fog"] = Canvas().blit(cloud, 1, 1).blit(parse(_fog), 1, 10)
    return out


def main():
    args = sys.argv[1:]
    sheet = None
    if "--sheet" in args:
        i = args.index("--sheet")
        sheet = args[i + 1]
        del args[i:i + 2]
    out_dir = args[0] if args else os.path.join(os.path.dirname(__file__), "..", "config/quickshell/furry/assets/terraria")
    icons = build()
    for name, cv in sorted(icons.items()):
        png(os.path.join(out_dir, name + ".png"), cv.px)
    if sheet:   # a contact sheet to look at: 10 per row, on the panel blue
        names = sorted(icons)
        cols = 10
        rows = (len(names) + cols - 1) // cols
        cell = 18
        big = [[(0x22, 0x2c, 0x54)] * (cols * cell) for _ in range(rows * cell)]
        for k, name in enumerate(names):
            ox, oy = (k % cols) * cell + 1, (k // cols) * cell + 1
            for y in range(16):
                for x in range(16):
                    c = icons[name].px[y][x]
                    if c:
                        big[oy + y][ox + x] = c
        png(sheet, big, scale=4)
        print("\n".join(f"{k:3d} {n}" for k, n in enumerate(names)))
    print(len(icons), "icons ->", os.path.normpath(out_dir))


if __name__ == "__main__":
    main()
