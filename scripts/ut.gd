class_name Ut
extends Control
## Felső sáv: az öt állomás a karikával, mellette a Vörös Szem sávja.

var allomas := 0
var szem := 0
var szem_max := 7
var _karika_x := -1.0
var _villog := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func beallit(all: int, sz: int, mx: int) -> void:
	if sz > szem:
		_villog = 1.0
	allomas = all
	szem = sz
	szem_max = mx
	queue_redraw()


func _allomas_pont(i: int) -> Vector2:
	var szel := size.x - 290.0
	return Vector2(70 + i * (szel - 100) / 4.0, 44)


func _process(delta: float) -> void:
	var cel := _allomas_pont(mini(allomas, 4)).x - (70.0 if allomas == 0 else 0.0)
	if allomas >= Szabaly.ALLOMAS_DB:
		cel = _allomas_pont(4).x
	if _karika_x < 0:
		_karika_x = cel
	if absf(_karika_x - cel) > 0.5 or _villog > 0.0:
		_karika_x = lerpf(_karika_x, cel, minf(delta * 3.0, 1.0))
		_villog = maxf(_villog - delta * 0.8, 0.0)
		queue_redraw()


func _draw() -> void:
	Rajz.betuk()
	var hatter := StyleBoxFlat.new()
	hatter.bg_color = Color(0.07, 0.05, 0.04, 0.78)
	hatter.border_color = Rajz.ARANY_SOT
	hatter.set_border_width_all(2)
	hatter.set_corner_radius_all(12)
	draw_style_box(hatter, Rect2(Vector2.ZERO, size))
	# út
	var p0 := Vector2(18, 44)
	var pts := PackedVector2Array([p0])
	for i in 5:
		pts.append(_allomas_pont(i))
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := 10
		for k in n:
			if k % 2 == 0:
				draw_line(a.lerp(b, k / float(n)), a.lerp(b, (k + 1) / float(n)), Color(0.85, 0.7, 0.45, 0.7), 3)
	for i in 5:
		var p := _allomas_pont(i)
		var kesz := i < allomas
		var most := i == allomas
		var r := Rect2(p - Vector2(46, 30), Vector2(92, 56))
		var t := Rajz.kep("allomas/%d" % i)
		if t:
			Rajz.kep_rajzol(self, t, r, Color.WHITE if (kesz or most) else Color(0.55, 0.5, 0.45))
		else:
			draw_rect(r, Color(0.25, 0.2, 0.15) if not most else Color(0.4, 0.3, 0.15))
		draw_rect(r, Rajz.ARANY if most else (Color("8fc47a") if kesz else Rajz.ARANY_SOT), false, 3 if most else 1.5)
		if kesz:
			Rajz.pecset(self, r.end - Vector2(10, 10), 10, true)
		Rajz.szoveg(self, Vector2(p.x - 60, p.y + 46), Nyelv.t("all%d" % i), 14,
			Color("ffe9b0") if most else Color("cdb88e"), 120, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	Rajz.karika(self, Vector2(_karika_x, 44) + Vector2(0, -30), 10)
	# Szem
	var x0 := size.x - 268.0
	Rajz.szoveg(self, Vector2(x0, 20), Nyelv.t("szem_cim"), 14, Color("ff9a6a"), 258,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	var lep := 250.0 / szem_max
	for i in szem_max:
		var k := Vector2(x0 + 8 + lep * (i + 0.5), 52)
		Rajz.szem(self, k, minf(lep * 0.42, 15.0), i < szem)
	if _villog > 0.0:
		draw_rect(Rect2(x0, 4, 262, size.y - 8), Color(1, 0.3, 0.05, _villog * 0.35))
