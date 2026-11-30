class_name VeszelyLap
extends Control
## Az aktuális veszély: kép, név, és hogy milyen lapokból hány kell.

var veszely := 0
var igeny := [0, 0, 0]
var allomas := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func beallit(v: int, ig: Array, all: int) -> void:
	veszely = v
	igeny = ig
	allomas = all
	queue_redraw()


func _draw() -> void:
	Rajz.betuk()
	var r := Rect2(Vector2.ZERO, size)
	Rajz.pergamen(self, r, true)
	var kep_r := Rect2(10, 34, size.x - 20, size.y - 92)
	Rajz.szoveg(self, Vector2(0, 26), Nyelv.t("v%d" % veszely), 18, Rajz.ARANY, size.x,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	var t := Rajz.kep("veszely/%d" % veszely)
	if t:
		Rajz.kep_rajzol(self, t, kep_r)
	else:
		draw_rect(kep_r, Color(0.2, 0.08, 0.06))
		Rajz.szem(self, kep_r.get_center(), 30, true)
	draw_rect(kep_r, Rajz.ARANY_SOT, false, 1.5)
	# igény
	var jelek: Array = []
	for s in 3:
		for k in int(igeny[s]):
			jelek.append(s)
	var y := size.y - 34.0
	Rajz.szoveg(self, Vector2(0, y - 4), Nyelv.t("kell"), 14, Color("cdb88e"), size.x)
	var w := 30.0
	var x0 := size.x / 2 - jelek.size() * w / 2 + w / 2
	for k in jelek.size():
		draw_circle(Vector2(x0 + k * w, y + 16), 13, Color(0.9, 0.85, 0.7))
		Rajz.jel(self, jelek[k], Vector2(x0 + k * w, y + 16), 9)
