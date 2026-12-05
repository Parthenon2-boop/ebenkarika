class_name Szabaly
extends RefCounted
## ÉBENKARIKA – a teljes játékszabály és a gépi játékos (felület nélkül, tesztelhető).
##
## Rejtett árulós játék 4–7 főnek. A szövetség az Ébenkarikát viszi a Hamuhegyig (5 állomás);
## köztük 1 (6–7 főnél 2) Hollóköpenyes kém rejtőzik. Egy kör:
##   1. a vezető csapatot választ  →  2. mindenki szavaz rá  →  3. a csapat titokban lapot tesz be
##   4. a lapok összekeverve felfordulnak (siker vagy kudarc)  →  5. kör végi száműző szavazás.
## A szövetség nyer, ha a karika eléri a Hamuhegyet, vagy minden kémet száműztek.
## A kémek nyernek, ha a Vörös Szem sávja megtelik, vagy a gyűrűvivőt (Bodó) száműzik.
##
## Az állapot egyetlen JSON-ba írható szótár (mentés, online küldés); a véletlen is benne van.

const HARC := 0
const REJT := 1
const FENY := 2
const ARNYEK := 3          # csak a kémek tehetik be (árnyékjelvény elhasználásával)

const KEZ := 4             # lapok a kézben
const SZEM := {4: 5, 5: 5, 6: 8, 7: 9}   # ha a Szem eléri, a kémek nyernek
const ALLOMAS_DB := 5
const MIN_JATEKOS := 4
const MAX_JATEKOS := 7

# szereplők
const BODO := 0            # gyűrűvivő – mindig hű; egyszer: „felhúzza a karikát” (a feltétel teljesül, Szem +1)
const TOMZSI := 1          # egyszer: a csapatában egy árnyéklapot semlegesít
const EDVIN := 2           # egyszer: látomás – megtudja egy játékos oldalát
const ARAD := 3            # egyszer: vezetőként szavazás nélkül indítja a csapatát
const EZUSTIJ := 4         # mindig: a száműző szavazáson kettőt ér a szava
const VASSZAKALL := 5      # mindig: a harclapja kettőt ér
const BRONZPAJZS := 6      # egyszer: a csapatában a feltétel eggyel kisebb
const SZEREPLO_DB := 7
const EGYSZERI := [BODO, TOMZSI, EDVIN, ARAD, BRONZPAJZS]

const CSAPAT := {4: [2, 2, 3, 3, 3], 5: [2, 3, 2, 3, 3], 6: [2, 3, 3, 4, 4], 7: [2, 3, 3, 4, 4]}

# veszélyek: [fő jel, mellék jel (-1: nincs)]
const VESZELYEK := [
	[HARC, -1],     # 0 goblinhorda
	[REJT, FENY],   # 1 árnyéklidércek
	[FENY, HARC],   # 2 barlangi pók
	[HARC, REJT],   # 3 hegyi troll
	[REJT, HARC],   # 4 farkasfalka
	[FENY, REJT],   # 5 hóvihar a hágón
	[FENY, -1],     # 6 lápi lidércfények
	[HARC, FENY],   # 7 a tó mélyének szörnye
	[REJT, -1],     # 8 kémkedő hollók
	[REJT, FENY],   # 9 omladozó híd
	[HARC, REJT],   # 10 útonállók
	[FENY, HARC],   # 11 tűzféreg
]


# ── Véletlen (a szótárban tárolva, hogy mentés és online után is ugyanúgy folytatódjon) ──

static func _rnd(a: Dictionary, n: int) -> int:
	var s := (int(a["rng"]) * 1103515245 + 12345) % 2147483648
	a["rng"] = s
	return (s >> 8) % maxi(n, 1)


static func _kever(a: Dictionary, t: Array) -> void:
	for i in range(t.size() - 1, 0, -1):
		var j := _rnd(a, i + 1)
		var x = t[i]
		t[i] = t[j]
		t[j] = x


# ── Új játék ────────────────────────────────────────────────

## jatekosok: [{nev, gep}], 4–7 fő
static func uj(jatekosok: Array, mag: int) -> Dictionary:
	var n := jatekosok.size()
	var a := {"rng": posmod(mag, 2147483647) + 1, "allomas": 0, "szem": 0, "kor": 1,
		"fazis": "valaszt", "vezeto": 0, "csapat": [], "kiraly": false, "szavazat": {},
		"betett": {}, "felfedett": [], "eredmeny": "", "szamuz_szav": {}, "veszely": 0,
		"pakli": [], "dobott": [], "veszely_pakli": [], "nyertes": "", "ok": "",
		"naplo": [], "lepes": 0, "ido": 0.0, "gyanu": [], "jatekosok": [], "tortenet": []}
	# szereplők: Bodó mindig, a többi véletlen
	var tobbi: Array = range(1, SZEREPLO_DB)
	_kever(a, tobbi)
	var szereplok: Array = [BODO] + tobbi.slice(0, n - 1)
	_kever(a, szereplok)
	var kemszam := kemek_szama(n)
	var jelolt: Array = []
	for i in n:
		if szereplok[i] != BODO:
			jelolt.append(i)
	_kever(a, jelolt)
	var kemek: Array = jelolt.slice(0, kemszam)
	for i in n:
		var kem := i in kemek
		a["jatekosok"].append({"nev": str(jatekosok[i].get("nev", "?")), "gep": bool(jatekosok[i].get("gep", false)),
			"szereplo": szereplok[i], "kem": kem, "kez": [], "arnyek": arnyek_kezdo(n) if kem else 0,
			"hasznalt": false, "kint": false, "tud": {}})
		a["gyanu"].append(0.0)
	for k in kemek:   # a kémek ismerik egymást
		for m in kemek:
			if k != m:
				a["jatekosok"][k]["tud"][str(m)] = true
	for s in 3:
		for x in 20:
			a["pakli"].append(s)
	_kever(a, a["pakli"])
	for j in a["jatekosok"]:
		_feltolt(a, j)
	a["vezeto"] = _rnd(a, n)
	_uj_veszely(a)
	_naplo(a, {"t": "kezdet"})
	return a


static func szem_max(a: Dictionary) -> int:
	return SZEM[a["jatekosok"].size()]


static func kemek_szama(n: int) -> int:
	return 1 if n <= 5 else 2


static func arnyek_kezdo(n: int) -> int:
	return {4: 3, 5: 3, 6: 1, 7: 2}[n]


static func _feltolt(a: Dictionary, j: Dictionary) -> void:
	while j["kez"].size() < KEZ:
		if a["pakli"].is_empty():
			if a["dobott"].is_empty():
				return
			a["pakli"] = a["dobott"]
			a["dobott"] = []
			_kever(a, a["pakli"])
		j["kez"].append(a["pakli"].pop_back())


static func _uj_veszely(a: Dictionary) -> void:
	if a["veszely_pakli"].is_empty():
		a["veszely_pakli"] = range(VESZELYEK.size())
		_kever(a, a["veszely_pakli"])
	a["veszely"] = int(a["veszely_pakli"].pop_back())


static func _naplo(a: Dictionary, e: Dictionary) -> void:
	e["n"] = a["naplo"].size()
	a["naplo"].append(e)


## JSON után (mentés, online) a számok lebegőpontosak lesznek: visszaalakítjuk egésszé.
## A titkos történet (mi történt valójában): körönként ki milyen lapot tett be (árnyéklap, képesség),
## és a látomások igazsága. A gazda gyűjti; csak a játék végén kerül nyilvánosságra
## (a vége képernyő „Mi történt valójában?” listája).
static func _tortenet(a: Dictionary, e: Dictionary) -> void:
	e["kor"] = int(a["kor"])
	a["tortenet"].append(e)


static func normalizal(a: Dictionary) -> Dictionary:
	for k in ["rng", "allomas", "szem", "kor", "vezeto", "veszely", "lepes"]:
		a[k] = int(a.get(k, 0))
	for k in ["csapat", "felfedett", "pakli", "dobott", "veszely_pakli"]:
		a[k] = Array(a.get(k, [])).map(func(x): return int(x))
	for j in a["jatekosok"]:
		j["szereplo"] = int(j["szereplo"])
		j["arnyek"] = int(j.get("arnyek", 0))
		j["kez"] = Array(j.get("kez", [])).map(func(x): return int(x))
	for k in a["betett"]:
		if a["betett"][k] is Dictionary:
			a["betett"][k]["lap"] = int(a["betett"][k].get("lap", 0))
	for k in a["szamuz_szav"]:
		a["szamuz_szav"][k] = int(a["szamuz_szav"][k])
	a["gyanu"] = Array(a.get("gyanu", [])).map(func(x): return float(x))
	if not a.get("tortenet") is Array:
		a["tortenet"] = []
	return a


# ── Lekérdezések ────────────────────────────────────────────

static func elok(a: Dictionary) -> Array:
	var r: Array = []
	for i in a["jatekosok"].size():
		if not a["jatekosok"][i]["kint"]:
			r.append(i)
	return r


static func csapat_meret(a: Dictionary) -> int:
	var n: int = a["jatekosok"].size()
	return mini(CSAPAT[n][mini(int(a["allomas"]), ALLOMAS_DB - 1)], elok(a).size())


## [harc, rejt, fény] – ennyi kell a sikerhez
static func igeny(a: Dictionary) -> Array:
	var t := csapat_meret(a)
	var db := t if int(a["allomas"]) == ALLOMAS_DB - 1 else maxi(t - 1, 1)
	var v: Array = VESZELYEK[int(a["veszely"])]
	var r := [0, 0, 0]
	if int(v[1]) < 0:
		r[v[0]] = db
	else:
		r[v[0]] = ceili(db / 2.0)
		r[v[1]] = db - ceili(db / 2.0)
	return r


static func szereplo_benn(a: Dictionary, sz: int) -> int:
	for i in a["jatekosok"].size():
		if int(a["jatekosok"][i]["szereplo"]) == sz:
			return i
	return -1


## kiknek kell most lépniük
static func varunk(a: Dictionary) -> Array:
	match str(a["fazis"]):
		"valaszt":
			return [int(a["vezeto"])]
		"szavaz":
			return elok(a).filter(func(i): return not a["szavazat"].has(str(i)))
		"kuldetes":
			return a["csapat"].filter(func(i): return not a["betett"].has(str(i)))
		"szamuz":
			return elok(a).filter(func(i): return not a["szamuz_szav"].has(str(i)))
	return []


static func szavazat_ertek(a: Dictionary, i: int) -> int:
	return 2 if int(a["jatekosok"][i]["szereplo"]) == EZUSTIJ else 1


static func hasznalhato(a: Dictionary, i: int) -> bool:
	var j: Dictionary = a["jatekosok"][i]
	if j["kint"] or j["hasznalt"] or a["nyertes"] != "":
		return false
	match int(j["szereplo"]):
		EDVIN:
			return str(a["fazis"]) in ["valaszt", "szavaz", "szamuz"]
		ARAD:
			return str(a["fazis"]) == "valaszt" and int(a["vezeto"]) == i
		BODO, TOMZSI, BRONZPAJZS:
			return str(a["fazis"]) == "kuldetes" and i in a["csapat"] and not a["betett"].has(str(i))
	return false


# ── Lépések ─────────────────────────────────────────────────

## Egy játékos lépése. Visszaad: "" ha rendben, különben a hiba kulcsa.
##  {"t":"csapat","tagok":[..],"kiraly":bool}  {"t":"szavaz","igen":bool}
##  {"t":"kartya","k":kézindex vagy -1 (árnyék),"kep":bool}  {"t":"szamuz","cel":index vagy -1}
##  {"t":"latomas","cel":index}
static func lep(a: Dictionary, i: int, m: Dictionary) -> String:
	if a["nyertes"] != "":
		return "vege"
	if i < 0 or i >= a["jatekosok"].size() or a["jatekosok"][i]["kint"]:
		return "nem_te"
	var j: Dictionary = a["jatekosok"][i]
	match str(m.get("t", "")):
		"latomas":
			if not hasznalhato(a, i) or int(j["szereplo"]) != EDVIN:
				return "nem_lehet"
			var cel := int(m.get("cel", -1))
			if cel < 0 or cel >= a["jatekosok"].size() or cel == i:
				return "nem_lehet"
			j["hasznalt"] = true
			j["tud"][str(cel)] = bool(a["jatekosok"][cel]["kem"])
			_naplo(a, {"t": "latomas", "ki": i, "cel": cel})
			_tortenet(a, {"t": "latomas", "ki": i, "cel": cel, "kem": bool(a["jatekosok"][cel]["kem"])})
		"csapat":
			if str(a["fazis"]) != "valaszt" or int(a["vezeto"]) != i:
				return "nem_te"
			var tagok: Array = []
			for x in m.get("tagok", []):
				var t := int(x)
				if t >= 0 and t < a["jatekosok"].size() and not a["jatekosok"][t]["kint"] and not t in tagok:
					tagok.append(t)
			if tagok.size() != csapat_meret(a):
				return "rossz_meret"
			tagok.sort()
			a["csapat"] = tagok
			a["szavazat"] = {}
			var kiraly: bool = bool(m.get("kiraly", false)) and int(j["szereplo"]) == ARAD and not j["hasznalt"]
			a["kiraly"] = kiraly
			_naplo(a, {"t": "csapat", "ki": i, "tagok": tagok, "kiraly": kiraly})
			if kiraly:
				j["hasznalt"] = true
				_indul(a)
			else:
				a["fazis"] = "szavaz"
		"szavaz":
			if str(a["fazis"]) != "szavaz" or a["szavazat"].has(str(i)):
				return "nem_te"
			a["szavazat"][str(i)] = bool(m.get("igen", true))
			if varunk(a).is_empty():
				_szavazas_vege(a)
		"kartya":
			if str(a["fazis"]) != "kuldetes" or not i in a["csapat"] or a["betett"].has(str(i)):
				return "nem_te"
			var k := int(m.get("k", 0))
			var lap: int
			if k < 0:
				if not j["kem"] or int(j["arnyek"]) <= 0:
					return "nem_lehet"
				j["arnyek"] = int(j["arnyek"]) - 1
				lap = ARNYEK
			else:
				if k >= j["kez"].size():
					return "nem_lehet"
				lap = int(j["kez"][k])
				j["kez"].remove_at(k)
			var kep := bool(m.get("kep", false)) and hasznalhato(a, i)
			if kep:
				j["hasznalt"] = true
			a["betett"][str(i)] = {"lap": lap, "kep": kep}
			_naplo(a, {"t": "betett", "ki": i})
			if varunk(a).is_empty():
				_kiertekel(a)
		"szamuz":
			if str(a["fazis"]) != "szamuz" or a["szamuz_szav"].has(str(i)):
				return "nem_te"
			var cel := int(m.get("cel", -1))
			if cel >= a["jatekosok"].size() or cel == i or (cel >= 0 and a["jatekosok"][cel]["kint"]):
				cel = -1
			a["szamuz_szav"][str(i)] = cel
			if varunk(a).is_empty():
				_szamuzes_vege(a)
		_:
			return "ismeretlen"
	a["lepes"] = int(a["lepes"]) + 1
	return ""


static func _szavazas_vege(a: Dictionary) -> void:
	var igen := 0
	var nem := 0
	for k in a["szavazat"]:
		if a["szavazat"][k]:
			igen += 1
		else:
			nem += 1
	var ok := igen > nem
	_naplo(a, {"t": "szavazas", "szav": a["szavazat"].duplicate(), "elfogadva": ok})
	# nyilvános gyanú: aki a gyűrűvivő csapatát leszavazta, kicsit gyanúsabb (később pontosítjuk)
	if ok:
		_indul(a)
	else:
		_szem(a, 1, "elutasitva")
		if a["nyertes"] == "":
			_kov_vezeto(a)
			a["fazis"] = "valaszt"
			a["csapat"] = []


static func _indul(a: Dictionary) -> void:
	a["fazis"] = "kuldetes"
	a["betett"] = {}


static func _kiertekel(a: Dictionary) -> void:
	var lapok: Array = []
	var kik := {}   # a titkos történethez: ki mit tett be
	var bodo_huz := false
	var tomzsi := false
	var pajzs := false
	var vas := szereplo_benn(a, VASSZAKALL)
	var van := [0, 0, 0]
	var arnyek := 0
	for k in a["betett"]:
		var b: Dictionary = a["betett"][k]
		var lap := int(b["lap"])
		lapok.append(lap)
		kik[str(k)] = {"lap": lap, "kep": bool(b["kep"])}
		var sz := int(a["jatekosok"][int(k)]["szereplo"])
		if b["kep"]:
			match sz:
				BODO: bodo_huz = true
				TOMZSI: tomzsi = true
				BRONZPAJZS: pajzs = true
		if lap == ARNYEK:
			arnyek += 1
		else:
			van[lap] += 2 if (lap == HARC and int(k) == vas) else 1
	_kever(a, lapok)
	var ig := igeny(a)
	if pajzs:   # a legnagyobb igényből levon egyet
		var mx := 0
		for s in 3:
			if ig[s] > ig[mx]:
				mx = s
		ig[mx] = maxi(ig[mx] - 1, 0)
	var hiany := 0
	for s in 3:
		hiany += maxi(ig[s] - van[s], 0)
	var semlegesitve := 0
	if tomzsi and arnyek > 0:
		arnyek -= 1
		semlegesitve = 1
	var teljesul := hiany == 0 or bodo_huz
	var siker := teljesul and arnyek == 0
	a["felfedett"] = lapok
	a["eredmeny"] = "siker" if siker else "kudarc"
	_tortenet(a, {"t": "kuldetes", "vezeto": int(a["vezeto"]), "csapat": a["csapat"].duplicate(), "betett": kik, "siker": siker})
	_naplo(a, {"t": "eredmeny", "siker": siker, "lapok": lapok, "arnyek": arnyek, "hiany": hiany,
		"semleges": semlegesitve, "bodo": bodo_huz, "pajzs": pajzs, "csapat": a["csapat"].duplicate()})
	_gyanu_kuldetes(a, lapok, ig, arnyek, siker)
	# a betett lapok a dobópaklira, a csapat visszahúz
	for l in lapok:
		if int(l) != ARNYEK:
			a["dobott"].append(l)
	for t in a["csapat"]:
		_feltolt(a, a["jatekosok"][t])
	if bodo_huz:
		_szem(a, 1, "bodo")
	if siker:
		a["allomas"] = int(a["allomas"]) + 1
		if int(a["allomas"]) >= ALLOMAS_DB:
			_vege(a, "szovetseg", "hamuhegy")
			return
	else:
		_szem(a, 1 + arnyek, "kudarc")
	if a["nyertes"] == "":
		a["fazis"] = "szamuz"
		a["szamuz_szav"] = {}


static func _szamuzes_vege(a: Dictionary) -> void:
	var pont := {}
	var ossz := 0
	for i in elok(a):
		ossz += szavazat_ertek(a, i)
	for k in a["szamuz_szav"]:
		var c := int(a["szamuz_szav"][k])
		if c >= 0:
			pont[c] = int(pont.get(c, 0)) + szavazat_ertek(a, int(k))
	var cel := -1
	for c in pont:
		if pont[c] * 2 > ossz:
			cel = int(c)
	_naplo(a, {"t": "szamuzes", "szav": a["szamuz_szav"].duplicate(), "cel": cel,
		"kem": bool(a["jatekosok"][cel]["kem"]) if cel >= 0 else false})
	_gyanu_szamuzes(a, cel)
	if cel >= 0:
		var j: Dictionary = a["jatekosok"][cel]
		j["kint"] = true
		if int(j["szereplo"]) == BODO:
			_vege(a, "kem", "bodo_ki")
			return
		if j["kem"]:
			var marad := 0
			for x in a["jatekosok"]:
				if x["kem"] and not x["kint"]:
					marad += 1
			if marad == 0:
				_vege(a, "szovetseg", "kemek_ki")
				return
		else:
			_szem(a, 1, "hu_ki")
			if a["nyertes"] != "":
				return
	# új kör
	a["kor"] = int(a["kor"]) + 1
	a["csapat"] = []
	a["betett"] = {}
	a["felfedett"] = []
	a["eredmeny"] = ""
	a["kiraly"] = false
	_uj_veszely(a)
	_kov_vezeto(a)
	a["fazis"] = "valaszt"


static func _kov_vezeto(a: Dictionary) -> void:
	var n: int = a["jatekosok"].size()
	var v := int(a["vezeto"])
	for _x in n:
		v = (v + 1) % n
		if not a["jatekosok"][v]["kint"]:
			break
	a["vezeto"] = v


static func _szem(a: Dictionary, db: int, ok: String) -> void:
	a["szem"] = mini(int(a["szem"]) + db, szem_max(a))
	_naplo(a, {"t": "szem", "db": db, "ok": ok, "szem": a["szem"]})
	if int(a["szem"]) >= szem_max(a):
		_vege(a, "kem", "szem")


static func _vege(a: Dictionary, ki: String, ok: String) -> void:
	a["nyertes"] = ki
	a["ok"] = ok
	a["fazis"] = "vege"
	_naplo(a, {"t": "vege", "nyertes": ki, "ok": ok})


# ── Nyilvános gyanú (amit bárki levonhat; a gépi játékosok ebből indulnak ki) ──

static func _gyanu_kuldetes(a: Dictionary, lapok: Array, ig: Array, arnyek: int, siker: bool) -> void:
	var gyanus: Array = a["csapat"].filter(func(t): return int(a["jatekosok"][t]["szereplo"]) != BODO)
	if gyanus.is_empty():
		return
	if siker:
		for t in gyanus:
			a["gyanu"][t] = float(a["gyanu"][t]) - 0.15
		return
	# fölösleges (nem kért, vagy a kérten felüli) lapok: csendes szabotázs gyanúja
	var marad: Array = ig.duplicate()
	var folos := 0
	for l in lapok:
		var lap := int(l)
		if lap == ARNYEK:
			continue
		if marad[lap] > 0:
			marad[lap] -= 1
		else:
			folos += 1
	var plusz := (arnyek * 1.0 + folos * 0.3) / gyanus.size()
	for t in gyanus:
		a["gyanu"][t] = float(a["gyanu"][t]) + plusz
	# aki megszavazta a bukott csapatot (és nem volt benne), kicsit gyanús
	for k in a["szavazat"]:
		if a["szavazat"][k] and not int(k) in a["csapat"] and arnyek > 0:
			a["gyanu"][int(k)] = float(a["gyanu"][int(k)]) + 0.1


static func _gyanu_szamuzes(a: Dictionary, cel: int) -> void:
	for k in a["szamuz_szav"]:
		var c := int(a["szamuz_szav"][k])
		if c < 0:
			continue
		var i := int(k)
		if int(a["jatekosok"][c]["szereplo"]) == BODO:
			a["gyanu"][i] = float(a["gyanu"][i]) + 1.5
		elif c == cel:
			a["gyanu"][i] = float(a["gyanu"][i]) + (-0.4 if a["jatekosok"][c]["kem"] else 0.4)


# ── Gépi játékos ────────────────────────────────────────────

## Mit tud i a j játékosról: 1 = biztosan kém, -1 = biztosan hű, 0 = nem tudja
static func ismeri(a: Dictionary, i: int, j: int) -> int:
	if i == j:
		return 1 if a["jatekosok"][i]["kem"] else -1
	var jj: Dictionary = a["jatekosok"][j]
	if int(jj["szereplo"]) == BODO:
		return -1
	if jj["kint"]:   # a száműzött oldala kiderül
		return 1 if jj["kem"] else -1
	var tud: Dictionary = a["jatekosok"][i]["tud"]
	if tud.has(str(j)):
		return 1 if tud[str(j)] else -1
	return 0


## i szemszögéből mennyire gyanús j
static func gyanu_szerint(a: Dictionary, i: int, j: int) -> float:
	match ismeri(a, i, j):
		1: return 99.0
		-1: return -99.0
	return float(a["gyanu"][j])


static func gep_lepes(a: Dictionary, i: int) -> Dictionary:
	var j: Dictionary = a["jatekosok"][i]
	var kem: bool = j["kem"]
	var fazis := str(a["fazis"])
	# Edvin látomása: a legjobb jelöltre, amint van gyanús
	if hasznalhato(a, i) and int(j["szereplo"]) == EDVIN and not kem and fazis in ["valaszt", "szamuz"]:
		var cel := -1
		for x in elok(a):
			if ismeri(a, i, x) == 0 and (cel < 0 or float(a["gyanu"][x]) > float(a["gyanu"][cel])):
				cel = x
		if cel >= 0 and (float(a["gyanu"][cel]) > 0.25 or int(a["allomas"]) >= 2):
			return {"t": "latomas", "cel": cel}
	match fazis:
		"valaszt":
			return _gep_csapat(a, i, kem)
		"szavaz":
			return {"t": "szavaz", "igen": _gep_szavaz(a, i, kem)}
		"kuldetes":
			return _gep_kartya(a, i, kem)
		"szamuz":
			return {"t": "szamuz", "cel": _gep_szamuz(a, i, kem)}
	return {}


static func _gep_csapat(a: Dictionary, i: int, kem: bool) -> Dictionary:
	var meret := csapat_meret(a)
	var tobbi: Array = elok(a).filter(func(x): return x != i)
	var kulcs := {}
	for x in tobbi:
		if kem:
			# a kém „ártatlannak látszó” csapatot rak össze: a nyilvános gyanú szerint, társát ritkán viszi
			var g := float(a["gyanu"][x])
			if a["jatekosok"][x]["kem"]:
				g += 0.6 if _rnd(a, 10) < 7 else -1.0
			kulcs[x] = g + _rnd(a, 100) * 0.003
		else:
			kulcs[x] = gyanu_szerint(a, i, x) + _rnd(a, 100) * 0.002
	tobbi.sort_custom(func(p, q): return kulcs[p] < kulcs[q])
	var tagok: Array = [i] + tobbi.slice(0, meret - 1)
	var kiraly := false
	if int(a["jatekosok"][i]["szereplo"]) == ARAD and not a["jatekosok"][i]["hasznalt"]:
		if kem:
			kiraly = int(a["allomas"]) >= 2
		else:
			kiraly = int(a["szem"]) >= szem_max(a) - 2 or int(a["allomas"]) >= 3
	return {"t": "csapat", "tagok": tagok, "kiraly": kiraly}


static func _gep_szavaz(a: Dictionary, i: int, kem: bool) -> bool:
	var csapat: Array = a["csapat"]
	if kem:
		for t in csapat:
			if a["jatekosok"][t]["kem"]:
				return true
		if int(a["szem"]) >= szem_max(a) - 1:
			return false     # egy elutasítás és a Szem győz
		return _rnd(a, 100) < 40
	if int(a["vezeto"]) == i:
		return true
	if int(a["szem"]) >= szem_max(a) - 1:
		return true          # a hű játékos nem kockáztatja a Szemet
	var legrosszabb := -99.0
	for t in csapat:
		if t != i:
			legrosszabb = maxf(legrosszabb, gyanu_szerint(a, i, t))
	# kívülállóknál is van-e nála gyanúsabb? Ha a csapat tisztább a többinél, mehet.
	var kint_min := 99.0
	for x in elok(a):
		if not x in csapat and x != i:
			kint_min = minf(kint_min, gyanu_szerint(a, i, x))
	if legrosszabb >= 50.0:
		return false
	return legrosszabb < 0.55 or legrosszabb <= kint_min + 0.05


static func _gep_kartya(a: Dictionary, i: int, kem: bool) -> Dictionary:
	var j: Dictionary = a["jatekosok"][i]
	var ig := igeny(a)
	var sz := int(j["szereplo"])
	var kep := false
	if hasznalhato(a, i):
		var all := int(a["allomas"])
		match sz:
			BODO:
				kep = (all == ALLOMAS_DB - 1 or (all >= 2 and _rnd(a, 3) == 0)) and int(a["szem"]) < szem_max(a) - 1
			BRONZPAJZS:
				kep = not kem and all >= 2
			TOMZSI:
				if not kem:
					for t in a["csapat"]:
						if t != i and gyanu_szerint(a, i, t) > 0.45:
							kep = true
					kep = kep or all == ALLOMAS_DB - 1
	if kem and int(j["arnyek"]) > 0:
		var kemek_csapatban: Array = a["csapat"].filter(func(t): return a["jatekosok"][t]["kem"])
		var en_elso: bool = kemek_csapatban[0] == i
		var esely := 30 if int(a["allomas"]) == 0 else 80
		if int(a["allomas"]) >= ALLOMAS_DB - 1 or int(a["szem"]) >= szem_max(a) - 2:
			esely = 100
		if (en_elso or int(a["allomas"]) >= ALLOMAS_DB - 1) and _rnd(a, 100) < esely:
			return {"t": "kartya", "k": -1, "kep": false}
	var kez: Array = j["kez"]
	var legjobb := 0
	var pont := -99
	for k in kez.size():
		var p: int = ig[int(kez[k])]
		if kem:
			p = -p   # a kém, ha nem árnyékol, csendben rossz lapot tesz (de nem mindig)
			if _rnd(a, 100) < 45:
				p = -p
		if p > pont:
			pont = p
			legjobb = k
	return {"t": "kartya", "k": legjobb, "kep": kep}


static func _gep_szamuz(a: Dictionary, i: int, kem: bool) -> int:
	var jeloltek: Array = elok(a).filter(func(x): return x != i)
	if kem:
		# ha a kémek szavazata egyedül többség, a gyűrűvivő megy
		var kem_pont := 0
		var ossz := 0
		for x in elok(a):
			ossz += szavazat_ertek(a, x)
			if a["jatekosok"][x]["kem"]:
				kem_pont += szavazat_ertek(a, x)
		var bodo := szereplo_benn(a, BODO)
		if kem_pont * 2 > ossz and bodo >= 0 and not a["jatekosok"][bodo]["kint"]:
			return bodo
		var cel := -1
		for x in jeloltek:
			if a["jatekosok"][x]["kem"] or int(a["jatekosok"][x]["szereplo"]) == BODO:
				continue
			if cel < 0 or float(a["gyanu"][x]) > float(a["gyanu"][cel]):
				cel = x
		return cel if cel >= 0 and float(a["gyanu"][cel]) > 0.5 else -1
	var best := -1
	var masodik := -99.0
	for x in jeloltek:
		var g := gyanu_szerint(a, i, x)
		if g <= -50.0:
			continue
		if best < 0 or g > gyanu_szerint(a, i, best):
			if best >= 0:
				masodik = gyanu_szerint(a, i, best)
			best = x
		else:
			masodik = maxf(masodik, g)
	if best < 0:
		return -1
	var gb := gyanu_szerint(a, i, best)
	if gb >= 50.0:
		return best
	return best if gb > 0.9 and gb - masodik >= 0.25 else -1
