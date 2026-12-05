extends Control
## ÉBENKARIKA – menük, asztal, körök, animációk, online szoba.

const VERZIO := "1.0.7"
const GEP_NEVEK := ["Ködvári", "Mohos", "Csendes", "Fenyős", "Holdas", "Szirti", "Bükki"]
const CSET_DB := 6

var mod := ""                 # "helyi", "gazda", "vendeg"
var a: Dictionary = {}
var helyek: Array = []        # {tipus: ember/gep/tavoli/kiesett, nev, azon, kulcs}
var en := -1                  # online: az én helyem
var nezo := -1                # akinek a titkait mutatjuk (-1: senkiét)
var jatek_fut := false

var _kepernyo: Control
var _anim := false
var _latott := 0
var _gep_ido := 0.0
var _valasztas: Array = []
var _kiraly := false
var _kep_hasznal := false
var _edvin_mod := false
var _vege_mutatva := false
var _fedo: Control = null
var _fedo_kinek := -1
var _gazda_csend := 0.0
var _latott_gazda := {}
var _el_t := 0.0
var _kuldott_lepes := -1
var _auto := false             # próbafuttatás: a saját lépéseimet is a gép teszi meg
var _oktato: Node = null       # oktatóvideó-mód (scripts/oktato.gd)
var _ujra_frissit := false
var _fedo_gomb: Button = null
var _vissza_fv := Callable()   # a „vissza” gomb (Android) célja a menükben; üres: a főmenüben kilépés
var _szunet: Control = null
var _gen := 0                  # nő, ha az asztal megszűnik vagy újraépül: a félbemaradt animációk ebből látják

# asztal elemei
var _hatter: TextureRect
var _ut: Ut
var _helyek_sor: Control
var _hely_nodek: Array = []
var _veszely: VeszelyLap
var _kozep: Control
var _kozep_cim: Label
var _kozep_lapok: Array = []
var _naplo: RichTextLabel
var _szerep_kep: TextureRect
var _szerep_nev: Label
var _szerep_szoveg: RichTextLabel
var _kez: HBoxContainer
const KEZ_SZEL := 444.0   # a kézben lévő lapok sávja (330-tól a jobb oldali panelig)
var _akcio: VBoxContainer
var _ido: Label
var _cset_kinek: OptionButton


func _ready() -> void:
	Rajz.betuk()
	theme = _tema()
	Halo.uzenet.connect(_halo_uzenet)
	Halo.allapot_valtozott.connect(_halo_allapot)
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false   # az Android „vissza” gombját magunk kezeljük (_vissza)
	if bool(Adat.beall["teljes"]) and not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var args := OS.get_cmdline_user_args()
	for p in args:
		if p.begins_with("--kep="):
			_kepernyokep(p.trim_prefix("--kep="), args)
			return
		if p == "--proba-helyi":
			_helyi_proba()
			return
		if p.begins_with("--oktato="):
			_oktato_mod(p.trim_prefix("--oktato="))
			return
		if p.begins_with("--proba-gazda="):
			_halo_proba(p.trim_prefix("--proba-gazda="), true)
			return
		if p.begins_with("--proba-vendeg="):
			_halo_proba(p.trim_prefix("--proba-vendeg="), false)
			return
	_fomenu()


# ── Kinézet ────────────────────────────────────────────────

func _stilus(szin: Color, keret: Color, sarok := 8, vastag := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = szin
	s.border_color = keret
	s.set_border_width_all(vastag)
	s.set_corner_radius_all(sarok)
	s.set_content_margin_all(8)
	return s


## a görgethető, hosszú szövegek (szabály, napló, szerepleírás, a vége lista) betűmérete a beállított
## szövegméret szerint; a rögzített 1280×720-as asztal elrendezése nem nagyít (ott nem férne el)
func _sm(px: int) -> int:
	return roundi(px * float(Adat.beall["szoveg"]))


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = Rajz.szoveg_betu
	t.default_font_size = 20
	for o in ["Button", "OptionButton"]:
		t.set_stylebox("normal", o, _stilus(Color("2b1e14"), Color("8a6a2a")))
		t.set_stylebox("hover", o, _stilus(Color("45301c"), Color("e2c06b")))
		t.set_stylebox("pressed", o, _stilus(Color("1a110a"), Color("e2c06b")))
		t.set_stylebox("disabled", o, _stilus(Color(0.13, 0.1, 0.08, 0.8), Color("4a3d2c")))
		t.set_stylebox("focus", o, StyleBoxEmpty.new())
		t.set_color("font_color", o, Color("f1e2bd"))
		t.set_color("font_hover_color", o, Color("fff3d0"))
		t.set_color("font_disabled_color", o, Color("7d705c"))
		t.set_font("font", o, Rajz.cim_betu)
		t.set_font_size("font_size", o, 18)
	t.set_stylebox("panel", "PanelContainer", _stilus(Color(0.08, 0.055, 0.04, 0.9), Color("8a6a2a"), 12))
	t.set_stylebox("normal", "LineEdit", _stilus(Color("1a120c"), Color("6b5330")))
	t.set_stylebox("focus", "LineEdit", _stilus(Color("1a120c"), Color("e2c06b")))
	t.set_color("font_color", "LineEdit", Color("f1e2bd"))
	t.set_color("font_color", "Label", Color("f1e2bd"))
	t.set_color("default_color", "RichTextLabel", Color("eadbb8"))
	t.set_font("normal_font", "RichTextLabel", Rajz.szoveg_betu)
	t.set_font("italics_font", "RichTextLabel", Rajz.dolt_betu)
	t.set_font("bold_font", "RichTextLabel", Rajz.cim_betu)
	t.set_font_size("normal_font_size", "RichTextLabel", _sm(17))
	t.set_font_size("bold_font_size", "RichTextLabel", _sm(16))
	t.set_font_size("italics_font_size", "RichTextLabel", _sm(17))
	t.set_stylebox("panel", "PopupMenu", _stilus(Color("1f160e"), Color("8a6a2a")))
	return t


func _uj_kepernyo(hatter := true) -> Control:
	if _kepernyo:
		_kepernyo.queue_free()
	_fedo = null
	_vissza_fv = _fomenu
	_gen += 1
	_kepernyo = Control.new()
	_kepernyo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_kepernyo)
	if hatter:
		var h := TextureRect.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.texture = Rajz.kep("hatter")
		h.modulate = Color(0.75, 0.7, 0.65)
		_kepernyo.add_child(h)
		if h.texture == null:
			var cr := ColorRect.new()
			cr.set_anchors_preset(Control.PRESET_FULL_RECT)
			cr.color = Color("1b1410")
			_kepernyo.add_child(cr)
	return _kepernyo


func _panel(szulo: Control, szel := 480.0) -> VBoxContainer:
	var kozep := CenterContainer.new()
	kozep.set_anchors_preset(Control.PRESET_FULL_RECT)
	szulo.add_child(kozep)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = szel
	kozep.add_child(p)
	var m := MarginContainer.new()
	for o in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + o, 18)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v


func _cimke(szulo: Node, s: String, meret := 20, kozepre := true, cim := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", meret)
	if cim:
		l.add_theme_font_override("font", Rajz.cim_betu)
		l.add_theme_color_override("font_color", Rajz.ARANY)
	if kozepre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	szulo.add_child(l)
	return l


func _gomb(szulo: Node, s: String, mit: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.pressed.connect(func():
		Hang.szol("kattint")
		mit.call())
	szulo.add_child(b)
	return b


func _sor(szulo: Node, felirat: String, elem: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	szulo.add_child(h)
	var l := _cimke(h, felirat, 19, false)
	l.custom_minimum_size.x = 170
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	elem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(elem)


func _valaszto(elemek: Array, kiv: int) -> OptionButton:
	var o := OptionButton.new()
	for e in elemek:
		o.add_item(str(e))
	o.select(kiv)
	return o


func _csuszka(ertek: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = ertek
	s.custom_minimum_size.x = 200
	return s


static func _ido_szoveg(mp: float) -> String:
	var m := int(mp) / 60
	return "%d:%02d" % [m, int(mp) % 60]


# ── Menük ──────────────────────────────────────────────────

func _fomenu(hiba := "") -> void:
	Halo.bezar()
	jatek_fut = false
	mod = ""
	var k := _uj_kepernyo()
	_vissza_fv = Callable()
	var v := _panel(k, 440)
	var cim := _cimke(v, Nyelv.t("cim"), 54, true, true)
	cim.add_theme_constant_override("outline_size", 8)
	cim.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_cimke(v, Nyelv.t("alcim"), 18).add_theme_font_override("font", Rajz.dolt_betu)
	if hiba != "":
		_cimke(v, hiba, 18).add_theme_color_override("font_color", Color("ff8a6a"))
	var sz := _gomb(v, Nyelv.t("szabaly"), _szabaly_menu)
	sz.add_theme_stylebox_override("normal", _stilus(Color("4a3416"), Color("e2c06b")))
	var mentett := Adat.mentett_jatek()
	if not mentett.is_empty():
		_gomb(v, Nyelv.t("folytat_online" if mentett.has("online") else "folytat"), _folytat)
	_gomb(v, Nyelv.t("uj_jatek"), _uj_jatek_menu)
	_gomb(v, Nyelv.t("online"), _online_menu)
	_gomb(v, Nyelv.t("stat"), _stat_menu)
	_gomb(v, Nyelv.t("beall"), _beall_menu)
	if not OS.has_feature("web"):
		_gomb(v, Nyelv.t("kilep"), func(): get_tree().quit())
	_cimke(v, "v" + VERZIO, 13).modulate = Color(1, 1, 1, 0.5)


func _szabaly_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 900)
	_cimke(v, Nyelv.t("szabaly"), 32, true, true)
	var g := ScrollContainer.new()
	g.custom_minimum_size = Vector2(860, 520)
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(g)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size.x = 840
	r.text = Nyelv.t("szabaly_szoveg")
	g.add_child(r)
	g.custom_minimum_size.y = 470
	# az oktatóvideó a honlapon van (a lap nyelvén mutatja a feliratot)
	_gomb(v, Nyelv.t("oktato_video"), func():
		OS.shell_open("https://parthenon2-boop.github.io/birodalom/ebenkarika.html?lang=%s#oktato-video" % Nyelv.aktualis))
	_gomb(v, Nyelv.t("vissza"), vissza if vissza.is_valid() else _fomenu)


func _uj_jatek_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 620)
	_cimke(v, Nyelv.t("uj_jatek"), 32, true, true)
	_cimke(v, Nyelv.t("uj_magyaraz"), 16)
	var sorok: Array = []
	for i in Szabaly.MAX_JATEKOS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		v.add_child(h)
		_cimke(h, "%d." % (i + 1), 19, false).custom_minimum_size.x = 30
		var tip := _valaszto([Nyelv.t("ember"), Nyelv.t("gep"), Nyelv.t("ures")], 0 if i == 0 else (1 if i < 5 else 2))
		tip.custom_minimum_size.x = 170
		h.add_child(tip)
		var n := LineEdit.new()
		n.max_length = 16
		n.text = Adat.nev() if i == 0 else GEP_NEVEK[i]
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		sorok.append([tip, n])
	var info := _cimke(v, "", 16)
	var indit := Button.new()
	var ellenoriz := func():
		var db := 0
		var ember := 0
		for s in sorok:
			if s[0].selected != 2:
				db += 1
			if s[0].selected == 0:
				ember += 1
		indit.disabled = db < Szabaly.MIN_JATEKOS or ember == 0
		info.text = Nyelv.t("letszam") % [db, Szabaly.kemek_szama(maxi(db, 4))] if db >= 4 else Nyelv.t("keves")
	for s in sorok:
		s[0].item_selected.connect(func(_x): ellenoriz.call())
	ellenoriz.call()
	indit.text = Nyelv.t("indit")
	indit.pressed.connect(func():
		helyek = []
		for s in sorok:
			if s[0].selected == 2:
				continue
			var nev: String = s[1].text.strip_edges()
			if nev == "":
				nev = GEP_NEVEK[helyek.size()]
			helyek.append({"tipus": "ember" if s[0].selected == 0 else "gep", "nev": nev.left(16), "azon": ""})
		if helyek[0]["tipus"] == "ember" and str(helyek[0]["nev"]) != Adat.nev():
			Adat.beall["nev"] = helyek[0]["nev"]
			Adat.ment_beall()
		mod = "helyi"
		_indit_uj())
	v.add_child(indit)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _beall_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 560)
	_cimke(v, Nyelv.t("beall"), 32, true, true)
	var nev := LineEdit.new()
	nev.max_length = 16
	nev.text = Adat.nev() if str(Adat.beall["nev"]).strip_edges() != "" or Fiok.nev != "" else ""   # alapból a fiók neve
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ny := _valaszto(Nyelv.NYELVEK.map(func(x): return Nyelv.NEVEK[x]), Nyelv.NYELVEK.find(Adat.beall["nyelv"]))
	_sor(v, Nyelv.t("nyelv"), ny)
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero())
	var h := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), h)
	h.value_changed.connect(func(x): Adat.beall["hang"] = x; Hang.szol("lap"))
	var tempok := [0.7, 1.0, 1.5]
	var te := _valaszto([Nyelv.t("lassu"), Nyelv.t("normal"), Nyelv.t("gyors")], maxi(tempok.find(float(Adat.beall["tempo"])), 1))
	_sor(v, Nyelv.t("tempo"), te)
	var meretek := [1.0, 1.25, 1.5]
	var sm := _valaszto(meretek.map(func(x): return "%d%%" % roundi(x * 100)), maxi(meretek.find(float(Adat.beall["szoveg"])), 0))
	_sor(v, Nyelv.t("szoveg_meret"), sm)
	var tk := CheckBox.new()
	tk.button_pressed = bool(Adat.beall["teljes"])
	tk.text = Nyelv.t("teljes")
	if not OS.has_feature("web"):
		v.add_child(tk)
	_gomb(v, Nyelv.t("ment"), func():
		Adat.beall["nev"] = nev.text.strip_edges().left(16)
		Adat.beall["nyelv"] = Nyelv.NYELVEK[ny.selected]
		Nyelv.aktualis = Adat.beall["nyelv"]
		Adat.beall["tempo"] = tempok[te.selected]
		Adat.beall["szoveg"] = meretek[sm.selected]
		theme = _tema()
		if not OS.has_feature("web") and tk.button_pressed != bool(Adat.beall["teljes"]):
			Adat.beall["teljes"] = tk.button_pressed
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tk.button_pressed else DisplayServer.WINDOW_MODE_WINDOWED)
		Adat.ment_beall()
		if vissza.is_valid():
			vissza.call()
		else:
			_fomenu())


func _stat_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 520)
	_cimke(v, Nyelv.t("stat"), 32, true, true)
	var s := Adat.stat
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	var sorok := [["s_jatszott", int(s["jatszott"])],
		["s_nyert", "%d (%d%%)" % [int(s["nyert"]), int(100.0 * s["nyert"] / maxf(s["jatszott"], 1))]],
		["s_hu", "%d / %d" % [int(s["hu_nyert"]), int(s["hu"])]],
		["s_kem", "%d / %d" % [int(s["kem_nyert"]), int(s["kem"])]],
		["s_szamuzott", int(s["szamuzott_kem"])],
		["s_kuldetes", "%d / %d" % [int(s["siker"]), int(s["kuldetes"])]],
		["s_arnyek", int(s["arnyek"])],
		["s_ido", _ido_szoveg(float(s["ido"]))]]
	for sor in sorok:
		_cimke(g, Nyelv.t(sor[0]), 19, false)
		var l := _cimke(g, str(sor[1]), 19, false)
		l.add_theme_color_override("font_color", Rajz.ARANY)
	var torol: Button
	torol = _gomb(v, Nyelv.t("stat_torol"), func():
		if torol.text != Nyelv.t("biztos"):
			torol.text = Nyelv.t("biztos")
		else:
			Adat.stat_torol()
			_stat_menu())
	_gomb(v, Nyelv.t("vissza"), _fomenu)


# ── Online szoba ───────────────────────────────────────────

func _online_menu() -> void:
	var v := _panel(_uj_kepernyo(), 500)
	_cimke(v, Nyelv.t("online"), 32, true, true)
	Fiok.beolvas()
	if not Fiok.belepve():
		_cimke(v, Nyelv.t("belepes_kell_web" if OS.has_feature("web") else "belepes_kell"), 17).custom_minimum_size.x = 460
		if OS.has_feature("web"):
			_gomb(v, Nyelv.t("belepes"), func(): JavaScriptBridge.eval("window.open('../../fiok.html', '_blank')", true))
		else:
			var fn := LineEdit.new()
			fn.placeholder_text = Nyelv.t("fioknev_email")
			v.add_child(fn)
			var jsz := LineEdit.new()
			jsz.placeholder_text = Nyelv.t("jelszo")
			jsz.secret = true
			v.add_child(jsz)
			var uz := _cimke(v, "", 15)
			var bg: Button
			bg = _gomb(v, Nyelv.t("belep_itt"), func():
				if fn.text.strip_edges() == "" or jsz.text == "":
					return
				bg.disabled = true
				uz.text = "…"
				Fiok.belep(fn.text.strip_edges(), jsz.text, func(hiba: String):
					if hiba == "":
						_online_menu()
					else:
						bg.disabled = false
						uz.text = Nyelv.t("belep_rossz" if hiba == "rossz" else "h_szerver")))
		_gomb(v, Nyelv.t("ujra_nez"), _online_menu)
		_gomb(v, Nyelv.t("vissza"), _fomenu)
		return
	if str(Adat.beall["nev"]).strip_edges() == "" and Fiok.nev != "":
		Adat.beall["nev"] = Fiok.nev.left(16)
		Adat.ment_beall()
	var nev := LineEdit.new()
	nev.max_length = 16
	nev.text = str(Adat.beall["nev"])
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ment := func():
		Adat.beall["nev"] = nev.text.strip_edges()
		Adat.ment_beall()
	_gomb(v, Nyelv.t("szoba_uj"), func():
		ment.call()
		_szoba_nyit())
	var kod := LineEdit.new()
	kod.max_length = 7
	kod.placeholder_text = "ABC234"
	_sor(v, Nyelv.t("kod"), kod)
	_gomb(v, Nyelv.t("szoba_be"), func():
		ment.call()
		if kod.text.strip_edges().replace("-", "").length() >= 6:
			_csatlakozas(kod.text))
	_gomb(v, Nyelv.t("vissza"), _fomenu)


## a szobakód a gazda kulcsából jön (lásd Halo.kod_kulcsbol)
func _szoba_nyit() -> void:
	mod = "gazda"
	en = 0
	jatek_fut = false
	helyek = [{"tipus": "ember", "nev": Adat.nev(), "azon": "", "kulcs": true}]
	_latott_gazda = {}
	_varakozo()
	await get_tree().process_frame
	Halo.csatlakozik(Halo.gazda_kulcs(), true)
	helyek[0]["azon"] = Halo.azon


## a mentett online játszma szobájának újranyitása (a gazda gépe összeomlott vagy kilépett):
## ugyanaz a kulcs, ugyanaz a szobakód; a vendégek ugyanazzal a kóddal térhetnek vissza
func _szoba_ujranyit(m: Dictionary) -> void:
	mod = "gazda"
	en = 0
	nezo = 0
	jatek_fut = false
	a = Szabaly.normalizal(m["a"])
	helyek = m["helyek"]
	for h in helyek:
		if h["tipus"] in ["tavoli", "kiesett"]:
			h["tipus"] = "kiesett"   # amíg vissza nem jön, a gép lép helyette
			h["kulcs"] = false
	_latott_gazda = {}
	_varakozo()
	await get_tree().process_frame
	var kod := Halo.gazda_kulcs(str(m["online"].get("rsa", "")))
	Halo.csatlakozik(kod, true)
	helyek[0]["azon"] = Halo.azon
	_vege_mutatva = false
	_latott = a["naplo"].size()
	_asztal()
	_naplo_ir(Nyelv.t("n_ujranyitva") % (kod.substr(0, 3) + "-" + kod.substr(3)), Rajz.ARANY)


func _csatlakozas(kod: String) -> void:
	mod = "vendeg"
	helyek = []
	a = {}
	en = -1
	jatek_fut = false
	_gazda_csend = 0.0
	Halo.csatlakozik(kod)
	_varakozo()


func _varakozo() -> void:
	var v := _panel(_uj_kepernyo(), 420)
	_cimke(v, Nyelv.t("kapcsol"), 24)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _lobbi() -> void:
	var v := _panel(_uj_kepernyo(), 700)
	_cimke(v, Nyelv.t("kod_kuld" if mod == "gazda" else "varunk"), 18)
	var kl := _cimke(v, Halo.kod.substr(0, 3) + "-" + Halo.kod.substr(3), 46, true, true)
	kl.add_theme_color_override("font_color", Color("ffcf5a"))
	if mod == "gazda":
		_gomb(v, Nyelv.t("masol"), func(): DisplayServer.clipboard_set(Halo.kod))
	var racs := GridContainer.new()
	racs.columns = 2
	racs.add_theme_constant_override("h_separation", 40)
	v.add_child(racs)
	for i in Szabaly.MAX_JATEKOS:
		var s: String = Nyelv.t("ures")
		if i < helyek.size():
			s = str(helyek[i]["nev"])
			if helyek[i]["tipus"] == "gep":
				s += "  (%s)" % Nyelv.t("gep")
			elif not bool(helyek[i].get("kulcs", true)):
				s += "  …"
		_cimke(racs, "%d.  %s" % [i + 1, s], 19, false)
	if mod == "gazda":
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		_gomb(h, Nyelv.t("gep_be"), func():
			if helyek.size() < Szabaly.MAX_JATEKOS:
				helyek.append({"tipus": "gep", "nev": GEP_NEVEK[helyek.size()], "azon": "", "kulcs": true})
				_lobbi_kuld()
				_lobbi())
		_gomb(h, Nyelv.t("gep_ki"), func():
			for i in range(helyek.size() - 1, 0, -1):
				if helyek[i]["tipus"] == "gep":
					helyek.remove_at(i)
					break
			_lobbi_kuld()
			_lobbi())
		var kesz := true
		for x in helyek:
			if not bool(x.get("kulcs", true)):
				kesz = false
		var indit := _gomb(v, Nyelv.t("indit"), func():
			_indit_uj())
		indit.disabled = helyek.size() < Szabaly.MIN_JATEKOS or not kesz
		if helyek.size() < Szabaly.MIN_JATEKOS:
			_cimke(v, Nyelv.t("keves"), 15)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _helyek_lista() -> Array:
	return helyek.map(func(h): return {"nev": h["nev"], "tipus": h["tipus"], "azon": h["azon"], "kulcs": bool(h.get("kulcs", true))})


func _lobbi_kuld() -> void:
	Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})


func _halo_allapot(s: String) -> void:
	if s == "kesz":
		if mod == "gazda":
			if jatek_fut:
				_allapot_kuld()
			else:
				_lobbi_kuld()
				_lobbi()
		elif mod == "vendeg":
			Halo.kuld({"t": "be", "azon": Halo.azon, "nev": Adat.nev(), "v": Halo.PROTOKOLL})
	else:
		_fomenu(Nyelv.t("h_bontva" if s == "bontva" else "h_szerver"))


func _hely_azon(azon: String) -> int:
	for i in helyek.size():
		if azon != "" and str(helyek[i]["azon"]) == azon:
			return i
	return -1


## A gazdához a vendégek nyers üzenetei jönnek: a „be” csak helyet kér, a „kulcs” a vendég saját
## szobatitkával igazolt (Halo.vendeg_kulcs_fogad), a „lep” a hely bejegyzett kulcsával lezárt és
## sorszámozott lépés (Halo.vendeg_nyit) – csak ez utóbbi kettő számít jelenlétnek. A vendéghez csak
## a gazda aláírt üzenetei jutnak el (Halo.gazdatol).
func _halo_uzenet(m: Dictionary) -> void:
	var t := str(m.get("t", ""))
	var azon := str(m.get("azon", ""))
	if mod == "gazda":
		var i := _hely_azon(azon)
		match t:
			"be":
				if int(m.get("v", 0)) != Halo.PROTOKOLL:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_verzio"})
				elif i >= 0:
					if jatek_fut:
						Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})
						_allapot_kuld()
					else:
						_lobbi_kuld()
				elif not jatek_fut and helyek.size() < Szabaly.MAX_JATEKOS and azon.length() == 32:
					var n := str(m.get("nev", "")).strip_edges().left(16)
					helyek.append({"tipus": "tavoli", "nev": n if n != "" else Nyelv.t("jatekos"), "azon": azon, "kulcs": false})
					_latott_gazda[azon] = 0.0
					Hang.szol("kurt")
					_lobbi_kuld()
					_lobbi()
				else:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_tele"})
			"kulcs":
				if i >= 0 and helyek[i]["tipus"] in ["tavoli", "kiesett"] and Halo.vendeg_kulcs_fogad(azon, str(m.get("k", ""))):
					helyek[i]["kulcs"] = true
					_jelen(i)
					if jatek_fut:
						_allapot_kuld()
					else:
						_lobbi_kuld()
						_lobbi()
			"lep":
				if i < 0:
					return
				var lm := Halo.vendeg_nyit(azon, str(m.get("z", "")))
				if lm.is_empty():
					return
				_jelen(i)
				match str(lm.get("t", "")):
					"el":
						pass
					"cset":
						var k := int(lm.get("k", 0))
						var cel := int(lm.get("cel", -1))
						if jatek_fut and k >= 0 and k < CSET_DB and cel >= -1 and cel < helyek.size():
							_cset_mutat(i, k, cel)
							Halo.kuld({"t": "cset", "i": i, "k": k, "cel": cel})
					_:
						if jatek_fut:
							_lep(i, lm)
	elif mod == "vendeg":
		_gazda_csend = 0.0
		match t:
			"cset":
				if jatek_fut:
					_cset_mutat(int(m.get("i", -1)), int(m.get("k", 0)), int(m.get("cel", -1)))
			"nem":
				if azon == Halo.azon:
					_fomenu(Nyelv.t(str(m.get("ok", "h_tele"))))
			"lobbi":
				helyek = m.get("helyek", [])
				en = _hely_azon(Halo.azon)
				if en >= 0:
					var sajat: Dictionary = helyek[en]
					if not bool(sajat.get("kulcs", false)) or Halo.sajat_aes.is_empty():
						Halo.kuld({"t": "kulcs", "azon": Halo.azon, "k": Halo.vendeg_kulcs()})
				if not jatek_fut and en >= 0:
					_lobbi()
			"all":
				helyek = m.get("helyek", [])
				var i := _hely_azon(Halo.azon)
				if i < 0 or not m.get("a") is Dictionary:
					return
				en = i
				var uj: Dictionary = Szabaly.normalizal(m["a"])
				var titok := Halo.nyit(Halo.sajat_aes, str(m.get("titkok", {}).get(Halo.azon, "")))
				if not titok.is_empty():
					var j: Dictionary = uj["jatekosok"][en]
					for kk in ["kem", "tud", "kez", "arnyek", "hasznalt"]:
						if titok.has(kk):
							j[kk] = titok[kk]
					j["arnyek"] = int(j["arnyek"])
					j["kez"] = Array(j["kez"]).map(func(x): return int(x))
				var uj_jatek := not jatek_fut or int(uj.get("lepes", 0)) < int(a.get("lepes", 0))
				a = uj
				nezo = en
				if uj_jatek:
					_latott = maxi(a["naplo"].size() - 1, 0)
					_asztal()
				_ujra_frissit = true


## a gazdánál: a távoli játékos hiteles üzenetet küldött, tehát itt van
func _jelen(i: int) -> void:
	_latott_gazda[str(helyek[i]["azon"])] = 0.0
	if helyek[i]["tipus"] == "kiesett":
		helyek[i]["tipus"] = "tavoli"
		if jatek_fut:
			_naplo_ir(Nyelv.t("n_visszajott") % helyek[i]["nev"], Color("9fd27a"))


## a gazda mindenkinek elküldi az állapotot; a titkokat vendégenként a saját kulcsával zárja le
func _allapot_kuld() -> void:
	var nyilt := _nyilvanos_allapot()
	var titkok := {}
	for h in helyek:
		var az := str(h["azon"])
		if h["tipus"] in ["tavoli", "kiesett"] and Halo.vendeg_aes.has(az):
			var i := _hely_azon(az)
			var j: Dictionary = a["jatekosok"][i]
			titkok[az] = Halo.zar(Halo.vendeg_aes[az], {"kem": j["kem"], "tud": j["tud"], "kez": j["kez"],
				"arnyek": j["arnyek"], "hasznalt": j["hasznalt"]})
	Halo.kuld({"t": "all", "a": nyilt, "helyek": _helyek_lista(), "titkok": titkok})


func _nyilvanos_allapot() -> Dictionary:
	var m: Dictionary = a.duplicate(true)
	if m["nyertes"] != "":
		return m   # a játék végén minden kiderül (a titkos történettel együtt)
	m["tortenet"] = []
	m["rng"] = 0
	m["pakli"] = m["pakli"].map(func(_x): return 0)
	m["veszely_pakli"] = m["veszely_pakli"].map(func(_x): return 0)
	for j in m["jatekosok"]:
		if not j["kint"]:
			j["kem"] = false
			j["arnyek"] = 0
		j["tud"] = {}
		j["kez"] = j["kez"].map(func(_x): return 0)
	for k in m["betett"]:
		m["betett"][k] = {"lap": -9, "kep": false}
	if m["fazis"] == "szavaz":
		for k in m["szavazat"]:
			m["szavazat"][k] = true
	if m["fazis"] == "szamuz":
		for k in m["szamuz_szav"]:
			m["szamuz_szav"][k] = -1
	return m


func _kuld_lepes(lm: Dictionary) -> void:
	if en >= 0 and not Halo.sajat_aes.is_empty():
		Halo.kuld({"t": "lep", "azon": Halo.azon, "z": Halo.vendeg_zar(lm)})


# ── Játék indítása ─────────────────────────────────────────

func _indit_uj() -> void:
	var jk: Array = []
	for h in helyek:
		jk.append({"nev": h["nev"], "gep": h["tipus"] == "gep"})
	a = Szabaly.uj(jk, randi())
	_vege_mutatva = false
	if mod == "gazda":
		en = 0
		nezo = 0
		_allapot_kuld()
	else:
		nezo = _egyetlen_ember()
	_latott = a["naplo"].size()
	_asztal()
	_mentes()
	_szerep_bemutato()


func _folytat() -> void:
	var m := Adat.mentett_jatek()
	if m.is_empty():
		_fomenu()
		return
	if m.get("online") is Dictionary:
		Fiok.beolvas()
		if not Fiok.belepve():
			_online_menu()   # a szobához belépés kell; utána a főmenüből újra „Folytatás”
			return
		_szoba_ujranyit(m)
		return
	a = Szabaly.normalizal(m["a"])
	helyek = m["helyek"]
	mod = "helyi"
	_vege_mutatva = false
	nezo = _egyetlen_ember()
	_latott = a["naplo"].size()
	_asztal()


func _mentes() -> void:
	if not jatek_fut or a["nyertes"] != "":
		return
	if mod == "helyi":
		Adat.ment_jatek({"a": a, "helyek": helyek})
	elif mod == "gazda":
		# online: a gazda is ment (a szoba kulcsával), hogy összeomlás után ugyanazt a szobát nyithassa újra
		Adat.ment_jatek({"a": a, "helyek": helyek, "online": {"rsa": Halo.gazda_titkos_pem()}})


func _emberek() -> Array:
	var r: Array = []
	for i in helyek.size():
		if helyek[i]["tipus"] == "ember":
			r.append(i)
	return r


func _egyetlen_ember() -> int:
	var e := _emberek()
	return e[0] if e.size() == 1 else -1


func _helyi_ember(i: int) -> bool:
	if i < 0 or i >= helyek.size():
		return false
	if mod == "helyi":
		return helyek[i]["tipus"] == "ember"
	return i == en


## kinek a nevében lép a gép: gépi játékos, vagy kiesett online játékos (a gazdánál)
func _gepi(i: int) -> bool:
	var t: String = helyek[i]["tipus"]
	return t == "gep" or (mod == "gazda" and t == "kiesett") or (_auto and _helyi_ember(i))


# ── Az asztal ──────────────────────────────────────────────

func _asztal() -> void:
	jatek_fut = true
	_anim = false
	_valasztas = []
	_kiraly = false
	_kep_hasznal = false
	_edvin_mod = false
	var k := _uj_kepernyo()
	_hatter = k.get_child(0) as TextureRect
	if _hatter:
		_hatter.modulate = Color(0.55, 0.5, 0.48)
	# felső sáv
	_ut = Ut.new()
	_ut.position = Vector2(120, 6)
	_ut.size = Vector2(1040, 104)
	k.add_child(_ut)
	var szunet := Button.new()
	# a menü ikonja rajzolt (három vonal): a „≡” jel nincs meg minden betűben, és akkor a kódja (2261) látszana
	szunet.position = Vector2(12, 10)
	szunet.custom_minimum_size = Vector2(52, 44)
	szunet.tooltip_text = Nyelv.t("szunet")
	var ikon := Control.new()
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ikon.set_anchors_preset(Control.PRESET_FULL_RECT)
	ikon.draw.connect(func():
		for i in 3:
			ikon.draw_line(Vector2(15, 14 + i * 8), Vector2(37, 14 + i * 8), Rajz.ARANY, 3.0, true))
	szunet.add_child(ikon)
	szunet.pressed.connect(_szunet_menu)
	k.add_child(szunet)
	_ido = Label.new()
	_ido.position = Vector2(12, 60)
	_ido.add_theme_font_size_override("font_size", 16)
	k.add_child(_ido)
	# helyek
	_helyek_sor = Control.new()
	_helyek_sor.position = Vector2(0, 116)
	_helyek_sor.size = Vector2(1280, 200)
	k.add_child(_helyek_sor)
	_hely_nodek = []
	var n: int = a["jatekosok"].size()
	var x0 := 640.0 - (n * 158.0 - 8.0) / 2.0
	for i in n:
		var h := Hely.new()
		h.index = i
		h.position = Vector2(x0 + i * 158.0, 0)
		h.valasztva.connect(_hely_kattint)
		_helyek_sor.add_child(h)
		_hely_nodek.append(h)
	# veszély
	_veszely = VeszelyLap.new()
	_veszely.position = Vector2(16, 322)
	_veszely.size = Vector2(230, 212)
	k.add_child(_veszely)
	# közép: a küldetés lapjai és a felirat
	_kozep = Control.new()
	_kozep.position = Vector2(262, 322)
	_kozep.size = Vector2(560, 212)
	k.add_child(_kozep)
	var kp := Panel.new()
	kp.set_anchors_preset(Control.PRESET_FULL_RECT)
	kp.add_theme_stylebox_override("panel", _stilus(Color(0.05, 0.035, 0.025, 0.6), Color(0.55, 0.42, 0.2, 0.6), 12))
	kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kozep.add_child(kp)
	_kozep_cim = Label.new()
	_kozep_cim.position = Vector2(10, 6)
	_kozep_cim.size = Vector2(540, 40)
	_kozep_cim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kozep_cim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kozep_cim.add_theme_font_override("font", Rajz.cim_betu)
	_kozep_cim.add_theme_font_size_override("font_size", 19)
	_kozep_cim.add_theme_color_override("font_color", Rajz.ARANY)
	_kozep.add_child(_kozep_cim)
	_kozep_lapok = []
	# napló + üzenetek
	var np := PanelContainer.new()
	np.position = Vector2(838, 322)
	np.size = Vector2(426, 212)
	k.add_child(np)
	var nv := VBoxContainer.new()
	np.add_child(nv)
	_naplo = RichTextLabel.new()
	_naplo.bbcode_enabled = true
	_naplo.scroll_following = true
	_naplo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_naplo.add_theme_font_size_override("normal_font_size", _sm(15))
	_naplo.add_theme_font_size_override("bold_font_size", _sm(14))
	nv.add_child(_naplo)
	var cs := HBoxContainer.new()
	cs.add_theme_constant_override("separation", 4)
	nv.add_child(cs)
	_cset_kinek = OptionButton.new()
	_cset_kinek.add_theme_font_size_override("font_size", 13)
	_cset_kinek.custom_minimum_size.x = 92
	_cset_kinek.add_item(Nyelv.t("mindenki"))
	for i in n:
		_cset_kinek.add_item(str(a["jatekosok"][i]["nev"]))
	cs.add_child(_cset_kinek)
	var cm := MenuButton.new()
	cm.text = Nyelv.t("mondd")
	cm.flat = false
	cm.add_theme_font_size_override("font_size", 14)
	cm.add_theme_stylebox_override("normal", _stilus(Color("2b1e14"), Color("8a6a2a")))
	for c in CSET_DB:
		cm.get_popup().add_item(Nyelv.t("cs%d" % c), c)
	cm.get_popup().id_pressed.connect(_cset_kuld)
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cs.add_child(cm)
	# lent: szerep, kéz, teendő
	var sp := PanelContainer.new()
	sp.position = Vector2(16, 544)
	sp.size = Vector2(300, 168)
	k.add_child(sp)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	sp.add_child(sh)
	_szerep_kep = TextureRect.new()
	_szerep_kep.custom_minimum_size = Vector2(96, 140)
	_szerep_kep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_szerep_kep.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sh.add_child(_szerep_kep)
	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(sv)
	_szerep_nev = Label.new()
	_szerep_nev.add_theme_font_override("font", Rajz.cim_betu)
	_szerep_nev.add_theme_font_size_override("font_size", 17)
	_szerep_nev.add_theme_color_override("font_color", Rajz.ARANY)
	sv.add_child(_szerep_nev)
	_szerep_szoveg = RichTextLabel.new()
	_szerep_szoveg.bbcode_enabled = true
	_szerep_szoveg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_szerep_szoveg.add_theme_font_size_override("normal_font_size", _sm(14))
	_szerep_szoveg.add_theme_font_size_override("bold_font_size", _sm(13))
	sv.add_child(_szerep_szoveg)
	_kez = HBoxContainer.new()
	_kez.position = Vector2(330, 556)
	_kez.size = Vector2(KEZ_SZEL, 150)
	_kez.add_theme_constant_override("separation", 8)
	k.add_child(_kez)
	var ap := PanelContainer.new()
	ap.position = Vector2(784, 544)
	ap.size = Vector2(480, 168)
	k.add_child(ap)
	_akcio = VBoxContainer.new()
	_akcio.add_theme_constant_override("separation", 6)
	_akcio.alignment = BoxContainer.ALIGNMENT_CENTER
	ap.add_child(_akcio)
	_naplo_ir(Nyelv.t("n_kezdet") % [a["jatekosok"].size(), Szabaly.kemek_szama(a["jatekosok"].size())], Rajz.ARANY)
	_frissit()


func _naplo_ir(s: String, szin := Color("eadbb8")) -> void:
	if _naplo:
		_naplo.append_text("[color=#%s]%s[/color]\n" % [szin.to_html(false), s])


func _jnev(i: int) -> String:
	if i < 0 or i >= a["jatekosok"].size():
		return "?"
	return str(a["jatekosok"][i]["nev"])


## minden kijelzés az állapotból (és abból, hogy kinek a szemével nézünk)
func _frissit() -> void:
	if not jatek_fut or _ut == null:
		return
	var fazis := str(a["fazis"])
	var var_ra := Szabaly.varunk(a)
	var vege: bool = a["nyertes"] != ""
	_ut.beallit(int(a["allomas"]), int(a["szem"]), Szabaly.szem_max(a))
	_veszely.beallit(int(a["veszely"]), Szabaly.igeny(a), int(a["allomas"]))
	_ido.text = "%s\n%s" % [_ido_szoveg(float(a["ido"])), Nyelv.t("kor_n") % int(a["kor"])]
	var en_lepek := _en_lepek()
	for h: Hely in _hely_nodek:
		var i := h.index
		var j: Dictionary = a["jatekosok"][i]
		h.nev = str(j["nev"])
		h.szereplo = int(j["szereplo"])
		h.vezeto = int(a["vezeto"]) == i and not vege
		h.csapatban = i in a["csapat"] and fazis in ["szavaz", "kuldetes", "szamuz"]
		h.kint = j["kint"]
		h.gep = helyek[i]["tipus"] == "gep" if i < helyek.size() else false
		h.en = i == nezo
		h.soron = i in var_ra and not vege
		h.betett = fazis == "kuldetes" and a["betett"].has(str(i))
		h.szavazat = -1
		h.cel_jel = ""
		if fazis == "szavaz" and a["szavazat"].has(str(i)):
			h.szavazat = 2
		elif fazis == "szamuz" and a["szamuz_szav"].has(str(i)):
			h.szavazat = 2
		elif fazis in ["kuldetes", "szamuz"] and a["szavazat"].has(str(i)) and not a["kiraly"]:
			h.szavazat = 1 if a["szavazat"][str(i)] else 0
		if vege:
			h.oldal = 1 if j["kem"] else -1
		elif nezo >= 0:
			h.oldal = Szabaly.ismeri(a, nezo, i)
		else:
			h.oldal = (1 if j["kem"] else -1) if j["kint"] else 0
		h.kijelolheto = false
		h.kijelolt = false
		if en_lepek and not _anim:
			if _edvin_mod:
				h.kijelolheto = i != nezo and not j["kint"]
			elif fazis == "valaszt":
				h.kijelolheto = not j["kint"]
				h.kijelolt = i in _valasztas
			elif fazis == "szamuz":
				h.kijelolheto = i != nezo and not j["kint"]
		h.frissit()
	_kozep_frissit()
	_szerep_frissit()
	_kez_frissit()
	_akcio_frissit()


func _en_lepek() -> bool:
	return jatek_fut and nezo >= 0 and _helyi_ember(nezo) and nezo in Szabaly.varunk(a) and a["nyertes"] == "" \
		and _fedo == null and not _gepi(nezo)


func _kozep_frissit() -> void:
	if _anim:
		return
	var fazis := str(a["fazis"])
	var szoveg := ""
	match fazis:
		"valaszt":
			szoveg = Nyelv.t("k_valaszt") % [_jnev(int(a["vezeto"])), Szabaly.csapat_meret(a)]
		"szavaz":
			szoveg = Nyelv.t("k_szavaz") % ", ".join(a["csapat"].map(func(x): return _jnev(x)))
		"kuldetes":
			szoveg = Nyelv.t("k_kuldetes") % [a["betett"].size(), a["csapat"].size()]
		"szamuz":
			szoveg = Nyelv.t("k_szamuz")
		"vege":
			szoveg = Nyelv.t("gyoz_" + str(a["nyertes"]))
	_kozep_cim.text = szoveg
	var lapok: Array = []
	if fazis == "kuldetes":
		for k in a["betett"]:
			lapok.append(-1)
	elif fazis in ["szamuz", "vege"] and a["felfedett"].size() > 0:
		lapok = a["felfedett"]
	_kozep_lapok_rak(lapok)


func _kozep_lapok_rak(lapok: Array) -> void:
	for l in _kozep_lapok:
		l.queue_free()
	_kozep_lapok = []
	var n := lapok.size()
	var x0 := _kozep.size.x / 2 - (n * 108.0 - 8.0) / 2
	for k in n:
		var l := LapGomb.new()
		l.tipus = int(lapok[k])
		l.position = Vector2(x0 + k * 108.0, 60)
		_kozep.add_child(l)
		_kozep_lapok.append(l)


func _szerep_frissit() -> void:
	if nezo < 0:
		_szerep_kep.texture = null
		_szerep_nev.text = Nyelv.t("titkos")
		_szerep_szoveg.text = Nyelv.t("titkos_magyaraz")
		return
	var j: Dictionary = a["jatekosok"][nezo]
	var sz := int(j["szereplo"])
	_szerep_kep.texture = Rajz.kep("szereplo/kem") if j["kem"] and Rajz.kep("szereplo/kem") else Rajz.szereplo_kep(sz)
	_szerep_nev.text = Nyelv.t("sz%d" % sz)
	var s := ""
	if j["kem"]:
		s += "[color=#ff7a6a][b]%s[/b][/color]\n" % Nyelv.t("te_kem")
		var tarsak: Array = []
		for x in a["jatekosok"].size():
			if x != nezo and a["jatekosok"][x]["kem"]:
				tarsak.append(_jnev(x))
		if not tarsak.is_empty():
			s += Nyelv.t("kemtars") % ", ".join(tarsak) + "\n"
		s += Nyelv.t("arnyek_maradt") % int(j["arnyek"]) + "\n"
	else:
		s += "[color=#9fd27a][b]%s[/b][/color]\n" % Nyelv.t("te_hu")
	s += "[i]%s[/i]" % Nyelv.t("kep%d" % sz)
	if sz in Szabaly.EGYSZERI and j["hasznalt"]:
		s += " [color=#999]" + Nyelv.t("elhasznalva") + "[/color]"
	for k in j["tud"]:
		if int(k) != nezo and not j["kem"]:
			s += "\n" + (Nyelv.t("tudod_kem") if j["tud"][k] else Nyelv.t("tudod_hu")) % _jnev(int(k))
	_szerep_szoveg.text = s


func _kez_frissit() -> void:
	for c in _kez.get_children():
		c.queue_free()
	if nezo < 0:
		for x in Szabaly.KEZ:
			_kez.add_child(LapGomb.new())
		return
	var j: Dictionary = a["jatekosok"][nezo]
	var lehet := _en_lepek() and str(a["fazis"]) == "kuldetes" and not _anim
	for k in j["kez"].size():
		var l := LapGomb.new()
		l.tipus = int(j["kez"][k])
		l.valaszthato = lehet
		l.valasztva.connect(_kartya.bind(k))
		_kez.add_child(l)
	if j["kem"] and int(j["arnyek"]) > 0:
		var l := LapGomb.new()
		l.tipus = Szabaly.ARNYEK
		l.valaszthato = lehet
		l.tooltip_text = Nyelv.t("arnyek_tipp")
		l.valasztva.connect(_kartya.bind(-1))
		l.modulate = Color(1, 1, 1, 1.0 if lehet else 0.75)
		_kez.add_child(l)
	# ha több lap van, mint amennyi elfér (pl. a kém árnyéklapjával 5), a lapok egymásra csúsznak,
	# hogy ne lógjanak a jobb oldali panel alá
	var db := _kez.get_children().filter(func(c): return not c.is_queued_for_deletion()).size()
	var hely := (KEZ_SZEL - db * LapGomb.MERET.x) / maxf(db - 1, 1)
	_kez.add_theme_constant_override("separation", int(minf(8.0, hely)))


func _akcio_frissit() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	var fazis := str(a["fazis"])
	if a["nyertes"] != "":
		_cimke(_akcio, Nyelv.t("gyoz_" + str(a["nyertes"])), 20, true, true)
		return
	if not _en_lepek() or _anim:
		var var_ra := Szabaly.varunk(a)
		var nevek: Array = var_ra.map(func(x): return _jnev(x))
		_cimke(_akcio, Nyelv.t("varunk_ra") % ", ".join(nevek) if not nevek.is_empty() else "…", 17)
		# Edvin látomása bármikor (a saját körén kívül is), ha még megvan
		if nezo >= 0 and _helyi_ember(nezo) and Szabaly.hasznalhato(a, nezo) and int(a["jatekosok"][nezo]["szereplo"]) == Szabaly.EDVIN and not _anim:
			_edvin_gomb()
		return
	var j: Dictionary = a["jatekosok"][nezo]
	var sz := int(j["szereplo"])
	if _edvin_mod:
		_cimke(_akcio, Nyelv.t("edvin_valassz"), 18)
		_gomb(_akcio, Nyelv.t("megse"), func(): _edvin_mod = false; _frissit())
		return
	match fazis:
		"valaszt":
			var meret := Szabaly.csapat_meret(a)
			_cimke(_akcio, Nyelv.t("a_valaszt") % [meret, _valasztas.size(), meret], 18)
			if sz == Szabaly.ARAD and not j["hasznalt"]:
				var cb := CheckBox.new()
				cb.text = Nyelv.t("kiraly_szo")
				cb.button_pressed = _kiraly
				cb.toggled.connect(func(x): _kiraly = x)
				_akcio.add_child(cb)
			var b := _gomb(_akcio, Nyelv.t("indulas"), func():
				_lepes_kuld({"t": "csapat", "tagok": _valasztas.duplicate(), "kiraly": _kiraly})
				_valasztas = []
				_kiraly = false)
			b.disabled = _valasztas.size() != meret
		"szavaz":
			_cimke(_akcio, Nyelv.t("a_szavaz") % ", ".join(a["csapat"].map(func(x): return _jnev(x))), 18)
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_theme_constant_override("separation", 20)
			_akcio.add_child(h)
			_gomb(h, "  " + Nyelv.t("igen") + "  ", func(): _lepes_kuld({"t": "szavaz", "igen": true}))
			_gomb(h, "  " + Nyelv.t("nem") + "  ", func(): _lepes_kuld({"t": "szavaz", "igen": false}))
		"kuldetes":
			_cimke(_akcio, Nyelv.t("a_kuldetes"), 18)
			if Szabaly.hasznalhato(a, nezo) and sz in [Szabaly.BODO, Szabaly.TOMZSI, Szabaly.BRONZPAJZS]:
				var cb := CheckBox.new()
				cb.text = Nyelv.t("kep_hasznal") % Nyelv.t("kepnev%d" % sz)
				cb.button_pressed = _kep_hasznal
				cb.toggled.connect(func(x): _kep_hasznal = x)
				_akcio.add_child(cb)
		"szamuz":
			_cimke(_akcio, Nyelv.t("a_szamuz"), 18)
			_gomb(_akcio, Nyelv.t("senkit"), func(): _lepes_kuld({"t": "szamuz", "cel": -1}))
	if Szabaly.hasznalhato(a, nezo) and sz == Szabaly.EDVIN:
		_edvin_gomb()


func _edvin_gomb() -> void:
	_gomb(_akcio, Nyelv.t("latomas_gomb"), func():
		_edvin_mod = true
		_frissit())


func _hely_kattint(i: int) -> void:
	if not _en_lepek() and not _edvin_mod:
		return
	Hang.szol("kattint")
	if _edvin_mod:
		_edvin_mod = false
		_lepes_kuld({"t": "latomas", "cel": i})
		return
	match str(a["fazis"]):
		"valaszt":
			if i in _valasztas:
				_valasztas.erase(i)
			elif _valasztas.size() < Szabaly.csapat_meret(a):
				_valasztas.append(i)
			_frissit()
		"szamuz":
			_lepes_kuld({"t": "szamuz", "cel": i})


func _kartya(k: int) -> void:
	if not _en_lepek() or str(a["fazis"]) != "kuldetes":
		return
	_lepes_kuld({"t": "kartya", "k": k, "kep": _kep_hasznal})
	_kep_hasznal = false


## egy saját (emberi) lépés: helyben/gazdaként azonnal, vendégként a gazdának küldve
func _lepes_kuld(lm: Dictionary) -> void:
	if nezo < 0:
		return
	if mod == "vendeg":
		_kuld_lepes(lm)
		_akcio_frissit_var()
		return
	_lep(nezo, lm)
	# több ember egy gépen: a titkos lépés után eltakarjuk a lapokat
	if mod == "helyi" and _emberek().size() > 1 and lm["t"] != "latomas":
		nezo = -1
	_frissit()


func _akcio_frissit_var() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	_cimke(_akcio, "…", 20)


func _lep(i: int, lm: Dictionary) -> void:
	var h := Szabaly.lep(a, i, lm)
	if h != "":
		return
	if lm.get("t", "") == "kartya":
		Hang.szol("lap")
	elif lm.get("t", "") == "szavaz" or lm.get("t", "") == "szamuz":
		Hang.szol("szavaz", randf_range(0.9, 1.1))
	if mod == "gazda":
		_allapot_kuld()
	_mentes()
	_ujra_frissit = true


# ── Események animálása ────────────────────────────────────

func _esemeny(e: Dictionary) -> void:
	var g := _gen
	var tempo := float(Adat.beall["tempo"])
	match str(e.get("t", "")):
		"csapat":
			Hang.szol("dob")
			var tagok: Array = e["tagok"]
			_naplo_ir(Nyelv.t("n_csapat") % [_jnev(int(e["ki"])), ", ".join(tagok.map(func(x): return _jnev(int(x))))])
			for t in tagok:
				var h: Hely = _hely_nodek[int(t)]
				var tw := create_tween()
				tw.tween_property(h, "scale", Vector2(1.08, 1.08), 0.15)
				tw.tween_property(h, "scale", Vector2.ONE, 0.2)
			if e.get("kiraly", false):
				_naplo_ir(Nyelv.t("n_kiraly"), Rajz.ARANY)
				await _felirat(Nyelv.t("kiraly_szo_cim"), Rajz.ARANY, 1.4 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
			else:
				await _var(0.5 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
		"szavazas":
			var szav: Dictionary = e["szav"]
			var igen := 0
			for k in szav:
				var h: Hely = _hely_nodek[int(k)]
				h.szavazat = 1 if szav[k] else 0
				h.queue_redraw()
				if szav[k]:
					igen += 1
				Hang.szol("szavaz", 1.15 if szav[k] else 0.8)
				await _var(0.18 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
			var ok: bool = e["elfogadva"]
			_naplo_ir(Nyelv.t("n_elfogadva" if ok else "n_elutasitva") % [igen, szav.size() - igen], Color("9fd27a") if ok else Color("ff8a6a"))
			await _felirat(Nyelv.t("elfogadva" if ok else "elutasitva"), Color("9fd27a") if ok else Color("ff8a6a"), 1.3 / tempo)
			if g != _gen:
				return   # közben elhagyták az asztalt
		"betett":
			var h: Hely = _hely_nodek[int(e["ki"])]
			var l := LapGomb.new()
			l.tipus = -1
			_kepernyo.add_child(l)   # az asztallal együtt szűnik meg, ha közben kilépnek
			l.global_position = h.global_position + Vector2(25, 30)
			l.scale = Vector2(0.6, 0.6)
			var cel := _kozep.global_position + Vector2(_kozep.size.x / 2 - 50, 60)
			var tw := create_tween().set_parallel()
			tw.tween_property(l, "global_position", cel, 0.45 / tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(l, "scale", Vector2.ONE, 0.45 / tempo)
			tw.tween_property(l, "rotation", randf_range(-0.15, 0.15), 0.45 / tempo)
			await tw.finished
			if g != _gen:
				return   # közben elhagyták az asztalt
			l.queue_free()
		"eredmeny":
			var lapok: Array = e["lapok"]
			var hatok: Array = []
			for x in lapok:
				hatok.append(-1)
			_kozep_lapok_rak(hatok)
			_kozep_cim.text = Nyelv.t("felfordul")
			await _var(0.5 / tempo)
			if g != _gen:
				return   # közben elhagyták az asztalt
			for k in lapok.size():
				Hang.szol("fordit", randf_range(0.95, 1.08))
				await (_kozep_lapok[k] as LapGomb).fordit(int(lapok[k]), 0.35 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
				if int(lapok[k]) == Szabaly.ARNYEK:
					Hang.szol("hollo")
					_razkodas(_kozep_lapok[k])
				await _var(0.25 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
			var siker: bool = e["siker"]
			var reszlet: Array = []
			if int(e.get("arnyek", 0)) > 0:
				reszlet.append(Nyelv.t("r_arnyek") % int(e["arnyek"]))
			if int(e.get("hiany", 0)) > 0 and not e.get("bodo", false):
				reszlet.append(Nyelv.t("r_hiany") % int(e["hiany"]))
			if int(e.get("semleges", 0)) > 0:
				reszlet.append(Nyelv.t("r_tomzsi"))
			if e.get("bodo", false):
				reszlet.append(Nyelv.t("r_bodo"))
			if e.get("pajzs", false):
				reszlet.append(Nyelv.t("r_pajzs"))
			Hang.szol("siker" if siker else "kudarc")
			_naplo_ir((Nyelv.t("n_siker") if siker else Nyelv.t("n_kudarc")) + (" (" + "; ".join(reszlet) + ")" if not reszlet.is_empty() else ""),
				Color("9fd27a") if siker else Color("ff8a6a"))
			_kozep_cim.text = "; ".join(reszlet)
			await _felirat(Nyelv.t("siker" if siker else "kudarc"), Color("9fd27a") if siker else Color("ff6a4a"), 2.0 / tempo)
			if g != _gen:
				return   # közben elhagyták az asztalt
		"szem":
			Hang.szol("szem")
			_ut.beallit(int(a["allomas"]), int(e["szem"]), Szabaly.szem_max(a))
			_naplo_ir(Nyelv.t("n_szem") % [int(e["szem"]), Szabaly.szem_max(a)], Color("ff9a6a"))
			await _var(0.7 / tempo)
			if g != _gen:
				return   # közben elhagyták az asztalt
		"latomas":
			Hang.szol("latomas")
			_naplo_ir(Nyelv.t("n_latomas") % [_jnev(int(e["ki"])), _jnev(int(e["cel"]))], Color("b9a7ff"))
			if int(e["ki"]) == nezo and _helyi_ember(nezo):
				var kem: bool = a["jatekosok"][nezo]["tud"].get(str(int(e["cel"])), false)
				await _felirat(Nyelv.t("latomas_ered") % [_jnev(int(e["cel"])), Nyelv.t("kem_rov" if kem else "hu_rov")],
					Color("ff7a6a") if kem else Color("9fd27a"), 2.0 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
		"szamuzes":
			var szav: Dictionary = e["szav"]
			var db := {}
			for k in szav:
				var c := int(szav[k])
				if c >= 0:
					db[c] = int(db.get(c, 0)) + Szabaly.szavazat_ertek(a, int(k))
					_naplo_ir(Nyelv.t("n_szamuz_szav") % [_jnev(int(k)), _jnev(c)], Color("cdb88e"))
			for h: Hely in _hely_nodek:
				h.szavazat = -1
				h.cel_jel = str(db[h.index]) if db.has(h.index) else ""
				h.queue_redraw()
			Hang.szol("szavaz")
			await _var(1.0 / tempo)
			if g != _gen:
				return   # közben elhagyták az asztalt
			var cel := int(e["cel"])
			if cel >= 0:
				Hang.szol("gong")
				var kem: bool = e["kem"]
				_naplo_ir(Nyelv.t("n_szamuzve") % [_jnev(cel), Nyelv.t("kem_volt" if kem else "hu_volt")], Color("ff8a6a") if not kem else Color("9fd27a"))
				_razkodas(_hely_nodek[cel])
				await _felirat(Nyelv.t("szamuzve_cim") % _jnev(cel) + "\n" + Nyelv.t("kem_volt" if kem else "hu_volt"),
					Color("9fd27a") if kem else Color("ff8a6a"), 2.2 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
			else:
				_naplo_ir(Nyelv.t("n_senki"), Color("cdb88e"))
				await _var(0.6 / tempo)
				if g != _gen:
					return   # közben elhagyták az asztalt
			for h: Hely in _hely_nodek:
				h.cel_jel = ""
		"vege":
			pass
	if _ut:
		_frissit()


func _var(mp: float) -> void:
	await get_tree().create_timer(maxf(mp, 0.01)).timeout


func _felirat(s: String, szin: Color, ido: float) -> void:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Rajz.cim_betu)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", szin)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.size = Vector2(1280, 160)
	l.position = Vector2(0, 340)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.6, 0.6)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.chain().tween_interval(maxf(ido - 0.6, 0.2))
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	await tw.finished
	l.queue_free()


func _razkodas(c: Control) -> void:
	var p := c.position
	var tw := create_tween()
	for k in 5:
		tw.tween_property(c, "position", p + Vector2(randf_range(-6, 6), randf_range(-3, 3)), 0.04)
	tw.tween_property(c, "position", p, 0.05)


# ── Üzenetek (gyors mondatok) ─────────────────────────────

func _cset_kuld(k: int) -> void:
	var ki := nezo
	if ki < 0 and mod != "helyi":
		ki = en
	if ki < 0 and not _emberek().is_empty():
		ki = _emberek()[0]
	if ki < 0:
		return
	var cel := _cset_kinek.selected - 1
	if mod == "vendeg":
		_kuld_lepes({"t": "cset", "k": k, "cel": cel})   # a gazda hitelesíti és továbbküldi
		return
	_cset_mutat(ki, k, cel)
	if mod == "gazda":
		Halo.kuld({"t": "cset", "i": ki, "k": k, "cel": cel})


func _cset_mutat(i: int, k: int, cel: int) -> void:
	if i < 0 or not jatek_fut:
		return
	var s := Nyelv.t("cs%d" % k)
	if cel >= 0:
		s = _jnev(cel) + ", " + s.left(1).to_lower() + s.substr(1)
	_naplo_ir("[b]%s:[/b] „%s”" % [_jnev(i), s], Color("f6e7c4"))
	Hang.szol("kattint", 1.3)
	if i < _hely_nodek.size():
		var b := Label.new()
		b.text = s
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color("2a1d12"))
		var sb := _stilus(Color("f1e2bd"), Color("8a6a2a"), 10)
		b.add_theme_stylebox_override("normal", sb)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 150
		var h: Hely = _hely_nodek[i]
		b.position = h.global_position + Vector2(0, -10)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		var tw := create_tween()
		tw.tween_property(b, "position:y", b.position.y - 14, 2.4)
		tw.parallel().tween_property(b, "modulate:a", 0.0, 0.6).set_delay(1.8)
		tw.tween_callback(b.queue_free)


## a gépi játékosok néha megszólalnak (csak hangulat)
func _gep_beszel(i: int, lm: Dictionary) -> void:
	if randf() > 0.45:
		return
	var k := -1
	var cel := -1
	match str(lm.get("t", "")):
		"szamuz":
			if int(lm["cel"]) >= 0:
				k = 0
				cel = int(lm["cel"])
		"szavaz":
			if not lm["igen"] and randf() < 0.5:
				k = 5
	if k >= 0:
		_cset_mutat(i, k, cel)
		if mod == "gazda":
			Halo.kuld({"t": "cset", "i": i, "k": k, "cel": cel})


# ── Fő ciklus ──────────────────────────────────────────────

func _process(delta: float) -> void:
	if mod == "vendeg" and Halo.aktiv:
		_gazda_csend += delta
		if _gazda_csend > 30.0:
			_fomenu(Nyelv.t("h_gazda"))
			return
		# jelenlét: hitelesen (a saját kulcsommal), hogy a gazda ne higgye, hogy kiestem
		_el_t += delta
		if _el_t > 6.0:
			_el_t = 0.0
			_kuld_lepes({"t": "el"})
	if mod == "gazda" and Halo.aktiv:
		_el_t += delta
		if _el_t > 4.0:
			_el_t = 0.0
			Halo.kuld({"t": "el"})
			for h in helyek:
				if h["tipus"] in ["tavoli", "kiesett"]:
					var az := str(h["azon"])
					_latott_gazda[az] = float(_latott_gazda.get(az, 0.0)) + 4.0
					if h["tipus"] == "tavoli" and jatek_fut and float(_latott_gazda[az]) > 30.0:
						h["tipus"] = "kiesett"
						_naplo_ir(Nyelv.t("n_kiesett") % h["nev"], Color("ff8a6a"))
	if not jatek_fut or _ut == null:
		return
	if a["nyertes"] == "":
		a["ido"] = float(a["ido"]) + delta
	if _anim:
		return
	# új események animálása
	if _latott < a["naplo"].size():
		_anim = true
		_frissit()
		var e: Dictionary = a["naplo"][_latott]
		_latott += 1
		var g := _gen
		if _oktato != null:
			await _oktato.esemeny_elott(e)
			if g != _gen:
				return
		await _esemeny(e)
		if g != _gen:
			return   # közben elhagyták az asztalt (vagy új játék kezdődött): a régi csomópontok már nincsenek
		_anim = false
		_frissit()
		return
	if _ujra_frissit:
		_ujra_frissit = false
		_frissit()
	if a["nyertes"] != "":
		if not _vege_mutatva:
			_vege_mutatva = true
			_vege_kepernyo()
			if _oktato != null:
				_oktato.vege()
		return
	if mod == "vendeg":
		_auto_lepes(delta)
		return
	# gépi játékosok (egyenként, emberi tempóban)
	var var_ra := Szabaly.varunk(a)
	for i in var_ra:
		if _gepi(i):
			_gep_ido += delta
			var kell := (0.35 if str(a["fazis"]) in ["szavaz", "szamuz"] else 1.0) / float(Adat.beall["tempo"])
			if _gep_ido >= kell:
				_gep_ido = 0.0
				var lm := Szabaly.gep_lepes(a, i)
				_lep(i, lm)
				if helyek[i]["tipus"] == "gep":
					_gep_beszel(i, lm)
			return
	_gep_ido = 0.0
	# több ember egy gépen: a következő embernek át kell adni a gépet
	if mod == "helyi" and _emberek().size() > 1 and _fedo == null:
		for i in var_ra:
			if _helyi_ember(i):
				if nezo != i:
					_atadas(i)
				return


func _auto_lepes(delta: float) -> void:
	if not _auto or en < 0 or not en in Szabaly.varunk(a):
		return
	_gep_ido += delta
	if _gep_ido < 0.3 or _kuldott_lepes == int(a["lepes"]):
		return
	_gep_ido = 0.0
	_kuldott_lepes = int(a["lepes"])
	_kuld_lepes(Szabaly.gep_lepes(a, en))


## eltakarja a képernyőt, amíg a következő játékos át nem veszi a gépet
func _atadas(i: int) -> void:
	nezo = -1
	_frissit()
	_fedo = ColorRect.new()
	(_fedo as ColorRect).color = Color(0.03, 0.02, 0.02, 0.97)
	_fedo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fedo)
	var v := _panel(_fedo, 520)
	_cimke(v, Nyelv.t("atadas") % _jnev(i), 30, true, true)
	_cimke(v, Nyelv.t("atadas_magyaraz"), 17)
	_fedo_gomb = _gomb(v, Nyelv.t("en_vagyok") % _jnev(i), func():
		_fedo.queue_free()
		_fedo = null
		nezo = i
		Hang.szol("csengo")
		_frissit())


func _szerep_bemutato() -> void:
	# egyetlen helyi ember: megmutatjuk a szerepét (több embernél az átadáskor látja)
	if nezo < 0:
		return
	var j: Dictionary = a["jatekosok"][nezo]
	Hang.szol("kurt")
	var szoveg := Nyelv.t("sz%d" % int(j["szereplo"])) + "\n" + Nyelv.t("te_kem" if j["kem"] else "te_hu")
	_felirat(szoveg, Color("ff7a6a") if j["kem"] else Color("9fd27a"), 2.6)


func _vege_kepernyo() -> void:
	var gyoz := str(a["nyertes"])
	Hang.szol("gyozelem" if gyoz == "szovetseg" else "hollo")
	if mod != "vendeg":
		Adat.torol_mentes()
	if mod == "helyi":
		var e := _emberek()
		if not e.is_empty():
			Adat.meccs_vege(a, e[0])
	else:
		Adat.meccs_vege(a, en)
	var gen := _gen
	await _var(1.5)
	if gen != _gen:
		return   # közben elhagyták az asztalt
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.6)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var v := _panel(f, 640)
	_cimke(v, Nyelv.t("gyoz_" + gyoz), 36, true, true).add_theme_color_override("font_color", Color("9fd27a") if gyoz == "szovetseg" else Color("ff7a6a"))
	_cimke(v, Nyelv.t("ok_" + str(a["ok"])), 19)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	v.add_child(g)
	for i in a["jatekosok"].size():
		var j: Dictionary = a["jatekosok"][i]
		_cimke(g, str(j["nev"]), 18, false)
		_cimke(g, Nyelv.t("sz%d" % int(j["szereplo"])), 17, false)
		var l := _cimke(g, Nyelv.t("kem_rov" if j["kem"] else "hu_rov"), 17, false)
		l.add_theme_color_override("font_color", Color("ff7a6a") if j["kem"] else Color("9fd27a"))
	_igazsag(v)
	_cimke(v, Nyelv.t("jatekido") % _ido_szoveg(float(a["ido"])), 16)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if mod != "vendeg":
		_gomb(h, Nyelv.t("ujra"), func():
			f.queue_free()
			_indit_uj())
	_gomb(h, Nyelv.t("fomenu"), _fomenu)


## „Mi történt valójában?” – körönként ki milyen lapot tett be (az árnyéklapokkal), és a látomások
func _igazsag(v: VBoxContainer) -> void:
	var tort: Array = a.get("tortenet", [])
	_cimke(v, Nyelv.t("igazsag"), 21, true, true).add_theme_color_override("font_color", Rajz.ARANY)
	var g := ScrollContainer.new()
	g.custom_minimum_size = Vector2(600, 190)
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(g)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size.x = 580
	r.add_theme_font_size_override("normal_font_size", _sm(15))
	r.add_theme_font_size_override("bold_font_size", _sm(15))
	g.add_child(r)
	var sorok: Array = []
	for e in tort:
		match str(e.get("t", "")):
			"kuldetes":
				var siker := bool(e["siker"])
				sorok.append("[b]%s[/b]" % Nyelv.t("t_kor") % [int(e["kor"]), _jnev(int(e["vezeto"])),
					"[color=#%s]%s[/color]" % ["9fd27a" if siker else "ff7a6a", Nyelv.t("t_siker" if siker else "t_kudarc")]])
				var reszek: Array = []
				var betett: Dictionary = e["betett"]
				for k in betett:
					var lap := int(betett[k]["lap"])
					var s := "%s: " % _jnev(int(k))
					s += "[color=#ff7a6a][b]%s[/b][/color]" % Nyelv.t("jel3") if lap == Szabaly.ARNYEK else Nyelv.t("jel%d" % lap)
					if bool(betett[k].get("kep", false)):
						s += " (%s)" % Nyelv.t("t_kepesseg")
					reszek.append(s)
				sorok.append("    " + "  ·  ".join(reszek))
			"latomas":
				var kem := bool(e["kem"])
				sorok.append("    " + Nyelv.t("t_latomas") % [_jnev(int(e["ki"])), _jnev(int(e["cel"])),
					"[color=#%s]%s[/color]" % ["ff7a6a" if kem else "9fd27a", Nyelv.t("kem_rov" if kem else "hu_rov")]])
	if sorok.is_empty():
		sorok.append(Nyelv.t("t_ures"))
	r.text = "\n".join(sorok)


func _szunet_menu() -> void:
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.7)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	_szunet = f
	var v := _panel(f, 420)
	_cimke(v, Nyelv.t("szunet"), 30, true, true)
	_gomb(v, Nyelv.t("folytat"), func(): f.queue_free())
	_gomb(v, Nyelv.t("szabaly"), func():
		var r := ColorRect.new()
		r.color = Color(0, 0, 0, 0.85)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.add_child(r)
		var v2 := _panel(r, 900)
		var g := ScrollContainer.new()
		g.custom_minimum_size = Vector2(860, 560)
		v2.add_child(g)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.custom_minimum_size.x = 840
		rt.text = Nyelv.t("szabaly_szoveg")
		g.add_child(rt)
		_gomb(v2, Nyelv.t("vissza"), func(): r.queue_free()))
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero(); Adat.ment_beall())
	var hs := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), hs)
	hs.value_changed.connect(func(x): Adat.beall["hang"] = x; Adat.ment_beall())
	_gomb(v, Nyelv.t("ment_kilep") if mod != "vendeg" else Nyelv.t("kilep_jatek"), func():
		_mentes()
		f.queue_free()
		_fomenu())


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and e is InputEventKey and (e as InputEventKey).keycode == KEY_ESCAPE:
		if jatek_fut or _vissza_fv.is_valid():
			_vissza()   # Esc: mint a „vissza”, de a főmenüből nem lép ki


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_vissza()


## az Android „vissza” gombja: játék közben a szünet menü (vagy annak bezárása), a játék végén
## a főmenü, a menükben egy képernyővel vissza, a főmenüben kilépés
func _vissza() -> void:
	if jatek_fut:
		if is_instance_valid(_szunet) and not _szunet.is_queued_for_deletion():
			_szunet.queue_free()
			_szunet = null
		elif a.get("nyertes", "") != "" and _vege_mutatva:
			_fomenu()
		else:
			_szunet_menu()
	elif _vissza_fv.is_valid():
		_vissza_fv.call()
	else:
		get_tree().quit()


# ── Fejlesztői segédek ─────────────────────────────────────

## --kep=fajl.png [--asztal] [--lepes=N] [--szoveg=1.5]: képernyőkép a menüről vagy egy félig lejátszott asztalról
func _kepernyokep(fajl: String, args: PackedStringArray) -> void:
	Adat.mappa = "user://proba_"
	for p in args:
		if p.begins_with("--szoveg="):
			Adat.beall["szoveg"] = float(p.trim_prefix("--szoveg="))
			theme = _tema()
	if "--asztal" in args:
		var lepes := 25
		for p in args:
			if p.begins_with("--lepes="):
				lepes = int(p.trim_prefix("--lepes="))
		mod = "helyi"
		helyek = [{"tipus": "ember", "nev": "Játékos", "azon": ""}]
		for n in 5:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 1], "azon": ""})
		_indit_uj()
		var x := 0
		while x < lepes and a["nyertes"] == "":
			var v := Szabaly.varunk(a)
			if v.is_empty():
				break
			Szabaly.lep(a, v[0], Szabaly.gep_lepes(a, v[0]))
			x += 1
		_latott = a["naplo"].size()
		_frissit()
	elif "--szabaly" in args:
		_szabaly_menu()
	elif "--uj" in args:
		_uj_jatek_menu()
	else:
		_fomenu()
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png(fajl)
	get_tree().quit()


## --oktato=hu|en|de: felirattal magyarázott, gép által végigjátszott játszma (oktatóvideóhoz)
func _oktato_mod(ny: String) -> void:
	Adat.mappa = "user://oktato_"
	Nyelv.aktualis = ny if ny in Nyelv.NYELVEK else "hu"
	Adat.beall["tempo"] = 0.75
	Adat.beall["segit"] = false
	_fomenu()
	_oktato = load("res://scripts/oktato.gd").new(self, Nyelv.aktualis)
	add_child(_oktato)
	_oktato.indit()


func indit_oktato(nev: String) -> void:
	mod = "helyi"
	_auto = true
	helyek = [{"tipus": "ember", "nev": nev, "azon": ""}]
	for n in 4:
		helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 1], "azon": ""})
	seed(20261130)
	_indit_uj()


## --proba-helyi: két ember egy gépen + három gép; az emberek lépéseit a felület útján (kattintás,
## gomb) teszi meg a próba, és közben képernyőképeket ment (user://proba_*.png)
func _helyi_proba() -> void:
	Adat.mappa = "user://proba_h_"
	Adat.beall["tempo"] = 4.0
	mod = "helyi"
	helyek = [{"tipus": "ember", "nev": "Anna", "azon": ""}, {"tipus": "ember", "nev": "Bence", "azon": ""}]
	for n in 3:
		helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": ""})
	_indit_uj()
	var fedok := 0
	var kepek := 0
	var t := 0.0
	var utolso_fazis := ""
	while t < 300.0 and not _vege_mutatva:
		await get_tree().create_timer(0.15).timeout
		t += 0.15
		if _fedo != null and _fedo_gomb != null:
			fedok += 1
			if kepek < 1:
				kepek += 1
				get_viewport().get_texture().get_image().save_png("user://proba_fedo.png")
			_fedo_gomb.pressed.emit()
			continue
		if not _en_lepek() or _anim:
			continue
		var lm := Szabaly.gep_lepes(a, nezo)
		var fazis := str(a["fazis"])
		if fazis != utolso_fazis:
			utolso_fazis = fazis
			get_viewport().get_texture().get_image().save_png("user://proba_%s.png" % fazis)
		match str(lm.get("t", "")):
			"latomas":
				_edvin_mod = true
				_hely_kattint(int(lm["cel"]))
			"csapat":
				for x in lm["tagok"]:
					_hely_kattint(int(x))
				_kiraly = bool(lm.get("kiraly", false))
				_lepes_kuld({"t": "csapat", "tagok": _valasztas.duplicate(), "kiraly": _kiraly})
				_valasztas = []
			"kartya":
				_kep_hasznal = bool(lm.get("kep", false))
				_kartya(int(lm["k"]))
			"szamuz":
				if int(lm["cel"]) >= 0:
					_hely_kattint(int(lm["cel"]))
				else:
					_lepes_kuld(lm)
			_:
				_lepes_kuld(lm)
	await get_tree().create_timer(2.5).timeout
	get_viewport().get_texture().get_image().save_png("user://proba_vege.png")
	print("[proba-helyi] vege: ", a.get("nyertes", "?"), " ok=", a.get("ok", ""), " lepes=", a.get("lepes", -1),
		" atadasok=", fedok, " ido=", int(t))
	get_tree().quit()


## --proba-gazda=x / --proba-vendeg=x (--jelzo=ws://127.0.0.1:27031/): két példány önjáró online meccse.
## A szobakód a gazda kulcsából jön: a gazda kiírja a user://proba_kod.txt fájlba, a vendég onnan olvassa.
func _halo_proba(_kod: String, gazda: bool) -> void:
	Adat.mappa = "user://proba_%s_" % ("g" if gazda else "v")
	Halo.eszkoz_titok = ("proba_" + ("g" if gazda else "v")).sha256_buffer()
	Adat.beall["nev"] = "Gazda" if gazda else "Vendeg"
	Adat.beall["tempo"] = 3.0
	_auto = true
	var kod_fajl := "user://proba_kod.txt"
	if gazda:
		await _szoba_nyit()
		var f := FileAccess.open(kod_fajl, FileAccess.WRITE)
		f.store_string(Halo.kod)
		f.close()
		while helyek.size() < 2 or not bool(helyek[1].get("kulcs", false)):
			await get_tree().create_timer(0.5).timeout
		for n in 3:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": "", "kulcs": true})
		_indit_uj()
	else:
		var kezd := Time.get_unix_time_from_system()
		while (not FileAccess.file_exists(kod_fajl) or FileAccess.get_modified_time(kod_fajl) < int(kezd) - 1
				or FileAccess.get_file_as_string(kod_fajl).strip_edges().length() != 6):
			await get_tree().create_timer(0.5).timeout
		_csatlakozas(FileAccess.get_file_as_string(kod_fajl).strip_edges())
	var t := 0.0
	while t < 240.0:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		if jatek_fut and a.get("nyertes", "") != "" and not _anim and _latott >= a["naplo"].size():
			break
	print("[proba] ", "gazda" if gazda else "vendeg", " vege: ", a.get("nyertes", "?"), " lepes=", a.get("lepes", -1),
		" allomas=", a.get("allomas", -1), " szem=", a.get("szem", -1), " en=", en)
	get_tree().quit()
