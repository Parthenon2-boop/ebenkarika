class_name Hely
extends Control
## Egy játékos helye az asztalnál: portré, név, szereplő, jelzések.

signal valasztva(index: int)

const MERET := Vector2(150, 196)

var index := 0
var nev := ""
var szereplo := 0
var vezeto := false
var csapatban := false
var kijelolheto := false
var kijelolt := false
var szavazat := -1        # -1 nincs, 0 nem, 1 igen, 2 szavazott (rejtett)
var betett := false
var kint := false
var oldal := 0            # amit a néző tud: 1 kém, -1 hű, 0 nem tudja
var en := false
var gep := false
var soron := false        # rá várunk
var cel_jel := ""         # a száműző szavazásnál: ide mutató szavazatok
var _t := 0.0
var _folotte := false


func _init() -> void:
	custom_minimum_size = MERET
	size = MERET
	pivot_offset = MERET / 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _folotte = true; queue_redraw())
	mouse_exited.connect(func(): _folotte = false; queue_redraw())


func _process(delta: float) -> void:
	if soron or kijelolheto:
		_t += delta
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if kijelolheto and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		valasztva.emit(index)


func frissit() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if kijelolheto else Control.CURSOR_ARROW
	queue_redraw()


func _draw() -> void:
	Rajz.betuk()
	var r := Rect2(Vector2.ZERO, size)
	var keret := Rajz.ARANY_SOT
	if vezeto:
		keret = Rajz.ARANY
	if csapatban:
		keret = Color("9fd27a")
	if kijelolt:
		keret = Color("ffe08a")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.05, 0.88)
	sb.border_color = keret
	sb.set_border_width_all(4 if (kijelolt or csapatban) else 2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 6
	if soron:
		sb.shadow_color = Color(1, 0.8, 0.3, 0.35 + 0.25 * sin(_t * 4.0))
		sb.shadow_size = 12
	if kijelolheto and _folotte:
		sb.bg_color = Color(0.25, 0.18, 0.08, 0.92)
	draw_style_box(sb, r)
	var kep_r := Rect2(8, 8, size.x - 16, 118)
	var t := Rajz.szereplo_kep(szereplo)
	var modul := Color(0.35, 0.35, 0.35) if kint else Color.WHITE
	if t:
		Rajz.kep_rajzol(self, t, kep_r, modul)
	else:
		draw_rect(kep_r, Color.from_hsv(szereplo / 7.0, 0.35, 0.35).lerp(Color.BLACK, 0.4 if kint else 0.0))
		Rajz.szoveg(self, kep_r.position + Vector2(0, 80), Nyelv.t("sz%d" % szereplo).left(1), 64,
			Color(1, 1, 1, 0.5), kep_r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	draw_rect(kep_r, Color(Rajz.ARANY_SOT, 0.9), false, 1.5)
	# név és szereplő
	var nev_szin := Color("ffe9b0") if en else Color("f3e6cc")
	Rajz.szoveg(self, Vector2(4, 146), nev, 18, nev_szin, size.x - 8,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	Rajz.szoveg(self, Vector2(4, 166), Nyelv.t("sz%d" % szereplo), 15, Color("cdb88e"), size.x - 8,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.dolt_betu)
	if gep:
		Rajz.szoveg(self, Vector2(4, 186), Nyelv.t("gep_rov"), 12, Color(0.75, 0.7, 0.6, 0.8), size.x - 8)
	# jelzések a portrén
	if vezeto:
		Rajz.korona(self, Vector2(26, 24), 13)
	if csapatban:
		Rajz.karika(self, Vector2(size.x - 26, 24), 9)
	if betett:
		var lr := Rect2(size.x - 40, 70, 26, 36)
		Rajz.pergamen(self, lr, true)
	if szavazat == 2:
		draw_circle(Vector2(size.x - 24, 112), 11, Color(0.3, 0.25, 0.2))
		Rajz.szoveg(self, Vector2(size.x - 35, 118), "?", 16, Color.WHITE, 22)
	elif szavazat >= 0:
		Rajz.pecset(self, Vector2(size.x - 24, 112), 13, szavazat == 1)
	if oldal != 0:
		var sz := Color("b8352c") if oldal == 1 else Color("4f9a58")
		var cr := Rect2(8, 98, 74, 24)
		draw_rect(cr, Color(sz, 0.9))
		Rajz.szoveg(self, cr.position + Vector2(0, 18), Nyelv.t("kem_rov" if oldal == 1 else "hu_rov"), 14,
			Color.WHITE, cr.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.cim_betu)
	if kint:
		draw_line(kep_r.position, kep_r.end, Color(0.7, 0.1, 0.1, 0.8), 4)
		draw_line(Vector2(kep_r.end.x, kep_r.position.y), Vector2(kep_r.position.x, kep_r.end.y), Color(0.7, 0.1, 0.1, 0.8), 4)
	if cel_jel != "":
		var cr := Rect2(size.x / 2 - 30, 52, 60, 28)
		draw_rect(cr, Color(0.5, 0.05, 0.05, 0.85))
		Rajz.szoveg(self, cr.position + Vector2(0, 21), cel_jel, 17, Color.WHITE, cr.size.x)
