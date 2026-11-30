class_name Rajz
extends RefCounted
## Képek betöltése (ha még nincs rajz, programból rajzolt helyettesítő) és a közös rajzoló segédek.

const ARANY := Color("e2c06b")
const ARANY_SOT := Color("8a6a2a")
const PERGAMEN := Color("e9dcb8")
const PERGAMEN_SOT := Color("b9a274")
const TINTA := Color("2a1d12")
const VER := Color("c0302a")
const SZEM_SZIN := Color("ff5a1f")
const JEL_SZIN := [Color("c94a3a"), Color("4f7a4a"), Color("e8c75a"), Color("3a2a44")]

static var _tar := {}
static var cim_betu: Font = null
static var szoveg_betu: Font = null
static var dolt_betu: Font = null


static func betuk() -> void:
	if cim_betu != null:
		return
	cim_betu = load("res://fonts/Cinzel.ttf")
	szoveg_betu = load("res://fonts/EBGaramond.ttf")
	dolt_betu = load("res://fonts/EBGaramond-Italic.ttf")


## art/<ut>.webp vagy .jpg vagy .png; ha nincs, null
static func kep(ut: String) -> Texture2D:
	if _tar.has(ut):
		return _tar[ut]
	var t: Texture2D = null
	for kit in [".webp", ".jpg", ".png"]:
		var p: String = "res://art/" + ut + str(kit)
		if ResourceLoader.exists(p):
			t = load(p)
			break
	_tar[ut] = t
	return t


static func szereplo_kep(sz: int) -> Texture2D:
	return kep("szereplo/%d" % sz)


# ── Jelek (harc, rejtőzés, fény, árnyék) ───────────────────────

static func jel(c: CanvasItem, tipus: int, kozep: Vector2, r: float, szin := Color(0, 0, 0, 0)) -> void:
	var sz: Color = JEL_SZIN[clampi(tipus, 0, 3)] if szin.a == 0.0 else szin
	match tipus:
		Szabaly.HARC:   # két keresztezett kard
			for s in [-1.0, 1.0]:
				var a := kozep + Vector2(-r * 0.75 * s, r * 0.75)
				var b := kozep + Vector2(r * 0.75 * s, -r * 0.8)
				c.draw_line(a, b, sz, maxf(r * 0.16, 2.0), true)
				var m := a.lerp(b, 0.22)
				var n := Vector2(b - a).normalized().orthogonal() * r * 0.28
				c.draw_line(m - n, m + n, sz.darkened(0.3), maxf(r * 0.12, 2.0), true)
		Szabaly.REJT:   # csuklyás köpeny
			var pts := PackedVector2Array([kozep + Vector2(0, -r), kozep + Vector2(r * 0.55, -r * 0.35),
				kozep + Vector2(r * 0.8, r * 0.9), kozep + Vector2(-r * 0.8, r * 0.9), kozep + Vector2(-r * 0.55, -r * 0.35)])
			c.draw_colored_polygon(pts, sz)
			c.draw_circle(kozep + Vector2(0, -r * 0.3), r * 0.3, sz.darkened(0.6))
		Szabaly.FENY:   # nyolcágú csillag
			var pts := PackedVector2Array()
			for i in 16:
				var sug := r if i % 2 == 0 else r * 0.4
				var sz2 := TAU * i / 16.0 - PI / 2
				pts.append(kozep + Vector2(cos(sz2), sin(sz2)) * sug)
			c.draw_colored_polygon(pts, sz)
			c.draw_circle(kozep, r * 0.22, Color(1, 1, 0.9))
		_:              # árnyék: sötét örvény vörös szemmel
			c.draw_circle(kozep, r, Color(0.08, 0.04, 0.1))
			for i in 3:
				c.draw_arc(kozep, r * (0.4 + i * 0.2), i * 1.3, i * 1.3 + 3.6, 24, Color(0.45, 0.2, 0.55, 0.8), maxf(r * 0.08, 1.5), true)
			szem(c, kozep, r * 0.55, true)


## mandulavágású szem; tele = izzik
static func szem(c: CanvasItem, kozep: Vector2, r: float, tele: bool) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(kozep + Vector2(cos(t) * r, sin(t) * r * 0.45 * absf(sin(t)) * 1.6))
	if tele:
		c.draw_circle(kozep, r * 1.05, Color(1, 0.35, 0.05, 0.18))
		c.draw_colored_polygon(pts, Color("ff7a1f"))
		c.draw_circle(kozep, r * 0.32, Color("ffd36a"))
		c.draw_line(kozep - Vector2(0, r * 0.3), kozep + Vector2(0, r * 0.3), Color(0.05, 0, 0), maxf(r * 0.12, 1.5))
	else:
		pts.append(pts[0])
		c.draw_polyline(pts, Color(0.55, 0.42, 0.3, 0.8), maxf(r * 0.09, 1.2), true)


## az Ébenkarika
static func karika(c: CanvasItem, kozep: Vector2, r: float) -> void:
	c.draw_circle(kozep, r * 1.5, Color(1, 0.6, 0.2, 0.15))
	c.draw_arc(kozep, r, 0, TAU, 40, Color(0.05, 0.04, 0.05), r * 0.38, true)
	c.draw_arc(kozep, r * 1.15, -2.3, -1.2, 12, Color(0.9, 0.75, 0.5, 0.8), maxf(r * 0.08, 1.2), true)
	c.draw_arc(kozep, r * 0.8, 0.5, 2.6, 16, Color(1, 0.4, 0.1, 0.6), maxf(r * 0.06, 1.0), true)


static func korona(c: CanvasItem, kozep: Vector2, r: float) -> void:
	var pts := PackedVector2Array([kozep + Vector2(-r, r * 0.6), kozep + Vector2(-r, -r * 0.2), kozep + Vector2(-r * 0.5, r * 0.15),
		kozep + Vector2(0, -r * 0.7), kozep + Vector2(r * 0.5, r * 0.15), kozep + Vector2(r, -r * 0.2), kozep + Vector2(r, r * 0.6)])
	c.draw_colored_polygon(pts, ARANY)
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), ARANY_SOT, 1.5, true)


static func pecset(c: CanvasItem, kozep: Vector2, r: float, igen: bool) -> void:
	c.draw_circle(kozep, r, Color("2f6b3a") if igen else Color("8e2320"))
	c.draw_arc(kozep, r * 0.82, 0, TAU, 24, Color(1, 1, 1, 0.35), 1.5, true)
	if igen:
		c.draw_polyline(PackedVector2Array([kozep + Vector2(-r * 0.45, 0), kozep + Vector2(-r * 0.1, r * 0.35), kozep + Vector2(r * 0.5, -r * 0.4)]), Color.WHITE, maxf(r * 0.2, 2.0), true)
	else:
		c.draw_line(kozep + Vector2(-r * 0.4, -r * 0.4), kozep + Vector2(r * 0.4, r * 0.4), Color.WHITE, maxf(r * 0.2, 2.0), true)
		c.draw_line(kozep + Vector2(r * 0.4, -r * 0.4), kozep + Vector2(-r * 0.4, r * 0.4), Color.WHITE, maxf(r * 0.2, 2.0), true)


## pergamen lap kerettel
static func pergamen(c: CanvasItem, r: Rect2, sotet := false) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2a1c") if sotet else PERGAMEN
	sb.border_color = ARANY_SOT if not sotet else ARANY
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(2, 3)
	c.draw_style_box(sb, r)
	var bel := r.grow(-6)
	c.draw_rect(bel, Color(ARANY_SOT, 0.6) if not sotet else Color(ARANY, 0.35), false, 1.0)


static func szoveg(c: CanvasItem, hol: Vector2, s: String, meret: int, szin: Color, szel := -1.0,
		igazit := HORIZONTAL_ALIGNMENT_CENTER, betu: Font = null) -> void:
	betuk()
	var f: Font = betu if betu != null else szoveg_betu
	c.draw_string(f, hol, s, igazit, szel, meret, szin)


static func kep_rajzol(c: CanvasItem, t: Texture2D, r: Rect2, modul := Color.WHITE, fuggoleges := 0.12) -> void:
	# kitölti a téglalapot az arány megtartásával (a túllógó részt levágja). Függőlegesen nem középről
	# vágunk, hanem a kép teteje felé igazítva (0 = a teteje marad meg), hogy a fejek ne lógjanak le.
	var ts := t.get_size()
	var ar := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var meret := r.size / ar
	var forras := Rect2(Vector2((ts.x - meret.x) / 2.0, (ts.y - meret.y) * fuggoleges), meret)
	c.draw_texture_rect_region(t, r, forras, modul)
