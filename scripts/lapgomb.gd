class_name LapGomb
extends Control
## Egy útlap (harc / rejtőzés / fény / árnyék), vagy a hátoldala (tipus = -1).

signal valasztva

const MERET := Vector2(100, 140)

var tipus := -1:
	set(v):
		tipus = v
		queue_redraw()
var valaszthato := false:
	set(v):
		valaszthato = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		queue_redraw()
var kijelolt := false:
	set(v):
		kijelolt = v
		queue_redraw()
var _folotte := false
var _emel := 0.0


func _init() -> void:
	custom_minimum_size = MERET
	size = MERET
	pivot_offset = MERET / 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _folotte = true)
	mouse_exited.connect(func(): _folotte = false)


func _process(delta: float) -> void:
	var cel := 10.0 if (valaszthato and _folotte) or kijelolt else 0.0
	if absf(_emel - cel) > 0.1:
		_emel = lerpf(_emel, cel, minf(delta * 12.0, 1.0))
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if valaszthato and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		valasztva.emit()


## megfordítás (a lap közepén elkeskenyedik és a másik oldalával nyílik ki)
func fordit(uj_tipus: int, ido := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, ido / 2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): tipus = uj_tipus)
	tw.tween_property(self, "scale:x", 1.0, ido / 2).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _draw() -> void:
	var r := Rect2(Vector2(0, -_emel), size)
	if kijelolt:
		draw_rect(r.grow(5), Color(1, 0.85, 0.4, 0.35), true)
	if tipus < 0:
		var t := Rajz.kep("lap/hat")
		Rajz.pergamen(self, r, true)
		if t:
			Rajz.kep_rajzol(self, t, r.grow(-5))
		else:
			Rajz.karika(self, r.get_center(), size.x * 0.22)
		return
	var sotet := tipus == Szabaly.ARNYEK
	Rajz.pergamen(self, r, sotet)
	var kep_r := Rect2(r.position + Vector2(7, 7), Vector2(size.x - 14, size.y * 0.62))
	var t := Rajz.kep("lap/" + ["harc", "rejt", "feny", "arnyek"][tipus])
	if t:
		Rajz.kep_rajzol(self, t, kep_r)
		draw_rect(kep_r, Rajz.ARANY_SOT, false, 1.5)
	else:
		draw_rect(kep_r, Color(Rajz.JEL_SZIN[tipus], 0.25))
		Rajz.jel(self, tipus, kep_r.get_center(), size.x * 0.26)
	Rajz.jel(self, tipus, r.position + Vector2(size.x / 2, size.y * 0.77), size.x * 0.1)
	Rajz.betuk()
	Rajz.szoveg(self, r.position + Vector2(0, size.y - 9), Nyelv.t("jel%d" % tipus), 15,
		Rajz.PERGAMEN if sotet else Rajz.TINTA, size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
