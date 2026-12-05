extends SceneTree
## Gyors szabályteszt (a kiadás előtt is lefut):  godot --headless --path . -s res://tests/teszt.gd

var hibak := 0


func _ellenoriz(feltetel: bool, mi: String) -> void:
	if not feltetel:
		hibak += 1
		print("HIBA: ", mi)


func _initialize() -> void:
	# kiosztás
	for n in range(4, 8):
		var jk: Array = []
		for i in n:
			jk.append({"nev": "J%d" % i, "gep": true})
		var a := Szabaly.uj(jk, 1234 + n)
		var kemek := 0
		var bodo := 0
		for j in a["jatekosok"]:
			kemek += 1 if j["kem"] else 0
			if j["szereplo"] == Szabaly.BODO:
				bodo += 1
				_ellenoriz(not j["kem"], "Bodó nem lehet kém")
			_ellenoriz(j["kez"].size() == Szabaly.KEZ, "kézméret")
		_ellenoriz(kemek == Szabaly.kemek_szama(n), "kémek száma %d főnél" % n)
		_ellenoriz(bodo == 1, "egy Bodó")
	# szabálytalan lépések
	var jk4: Array = []
	for i in 4:
		jk4.append({"nev": "J%d" % i, "gep": false})
	var a := Szabaly.uj(jk4, 99)
	var v := int(a["vezeto"])
	var masik := (v + 1) % 4
	_ellenoriz(Szabaly.lep(a, masik, {"t": "csapat", "tagok": [masik, v]}) != "", "nem vezető nem választhat")
	_ellenoriz(Szabaly.lep(a, v, {"t": "csapat", "tagok": [v]}) == "rossz_meret", "rossz csapatméret")
	_ellenoriz(Szabaly.lep(a, v, {"t": "csapat", "tagok": [v, masik]}) == "", "jó csapat")
	_ellenoriz(a["fazis"] == "szavaz", "szavazás jön")
	for i in 4:
		Szabaly.lep(a, i, {"t": "szavaz", "igen": false})
	_ellenoriz(a["fazis"] == "valaszt" and a["szem"] == 1 and int(a["vezeto"]) == masik, "elutasítás: Szem +1, új vezető")
	# hű nem tehet árnyéklapot
	var hu := -1
	for i in 4:
		if not a["jatekosok"][i]["kem"]:
			hu = i
	Szabaly.lep(a, masik, {"t": "csapat", "tagok": [masik, hu] if hu != masik else [masik, (masik + 1) % 4]})
	for i in 4:
		Szabaly.lep(a, i, {"t": "szavaz", "igen": true})
	_ellenoriz(a["fazis"] == "kuldetes", "küldetés jön")
	_ellenoriz(Szabaly.lep(a, hu, {"t": "kartya", "k": -1}) != "" or not hu in a["csapat"], "hű nem árnyékolhat")
	# JSON-oda-vissza
	var b: Dictionary = Szabaly.normalizal(JSON.parse_string(JSON.stringify(a)))
	_ellenoriz(Szabaly.varunk(b) == Szabaly.varunk(a), "JSON után ugyanaz a várakozás")
	# szövegek
	for ny in Nyelv.NYELVEK:
		for k in Nyelv.SZ["hu"]:
			_ellenoriz(Nyelv.SZ[ny].has(k), "hiányzó szöveg: %s/%s" % [ny, k])
	# a felület szkriptjei betöltődnek
	for s in ["res://scripts/main.gd", "res://scripts/hely.gd", "res://scripts/lapgomb.gd", "res://scripts/ut.gd",
			"res://scripts/veszelylap.gd", "res://scripts/rajz.gd", "res://scripts/halo.gd"]:
		_ellenoriz(load(s) != null, "betöltés: " + s)
	# a titkos történet (a vége képernyő „Mi történt valójában?” listája): teljes gépi meccsek
	for mag in 40:
		var jk: Array = []
		for i in 4 + mag % 4:
			jk.append({"nev": "J%d" % i, "gep": true})
		var ta := Szabaly.uj(jk, 500 + mag)
		var lepes := 0
		while ta["nyertes"] == "" and lepes < 3000:
			for x in Szabaly.varunk(ta):
				Szabaly.lep(ta, x, Szabaly.gep_lepes(ta, x))
			lepes += 1
		var eredmenyek: Array = ta["naplo"].filter(func(e): return str(e["t"]) == "eredmeny")
		var kuldetesek := eredmenyek.size()
		var tort: Array = ta["tortenet"]
		var db := 0
		for t in tort:
			if str(t["t"]) == "kuldetes":
				db += 1
				var betett: Dictionary = t["betett"]
				var csapat: Array = t["csapat"]
				_ellenoriz(betett.size() == csapat.size(), "a csapat minden tagja betett egy lapot")
				var arnyek := 0
				for k in betett:
					_ellenoriz(int(k) in csapat, "csak csapattag tett be")
					if int(betett[k]["lap"]) == Szabaly.ARNYEK:
						arnyek += 1
						_ellenoriz(bool(ta["jatekosok"][int(k)]["kem"]), "árnyéklapot csak kém tehet")
				var naplo_e: Dictionary = eredmenyek[db - 1] if db <= eredmenyek.size() else {}
				_ellenoriz(not naplo_e.is_empty() and bool(naplo_e["siker"]) == bool(t["siker"]) and naplo_e["csapat"] == csapat,
					"a történet egyezik az eredménnyel")
				_ellenoriz(arnyek >= int(naplo_e.get("arnyek", 0)), "az árnyéklapok száma")
			elif str(t["t"]) == "latomas":
				_ellenoriz(bool(t["kem"]) == bool(ta["jatekosok"][int(t["cel"])]["kem"]), "a látomás igazsága")
		_ellenoriz(db == kuldetesek, "minden küldetés szerepel a történetben (%d)" % mag)
	_ellenoriz(Szabaly.normalizal({"jatekosok": [], "betett": {}, "szamuz_szav": {}}).get("tortenet") is Array, "régi mentés: üres történet")
	print("teszt kész, hibák: ", hibak)
	quit(1 if hibak > 0 else 0)
