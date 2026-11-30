extends SceneTree
## Gépi meccsek: szabályhibák keresése és az egyensúly mérése.
##   godot --headless --path . -s res://tests/egyensuly.gd

func _initialize() -> void:
	var hibak := 0
	for n in range(Szabaly.MIN_JATEKOS, Szabaly.MAX_JATEKOS + 1):
		var gyoz := {"szovetseg": 0, "kem": 0}
		var okok := {}
		var korok := 0
		var DB := 400
		for m in DB:
			var jk: Array = []
			for i in n:
				jk.append({"nev": "G%d" % i, "gep": true})
			var a := Szabaly.uj(jk, m * 7919 + n)
			var lepes := 0
			while a["nyertes"] == "" and lepes < 2000:
				var v := Szabaly.varunk(a)
				if v.is_empty():
					print("HIBA: senki nem lép, fázis=", a["fazis"])
					hibak += 1
					break
				var i: int = v[0]
				var mit := Szabaly.gep_lepes(a, i)
				var h := Szabaly.lep(a, i, mit)
				if h != "":
					print("HIBA: ", h, " ", mit, " fázis=", a["fazis"])
					hibak += 1
					break
				lepes += 1
			if a["nyertes"] == "":
				print("HIBA: nem ért véget")
				hibak += 1
				continue
			# JSON-on át is ugyanaz marad?
			var b: Variant = JSON.parse_string(JSON.stringify(a))
			if not b is Dictionary:
				hibak += 1
			gyoz[a["nyertes"]] += 1
			okok[a["ok"]] = int(okok.get(a["ok"], 0)) + 1
			korok += int(a["kor"])
		print("%d fő: szövetség %d%%, kém %d%%, átlag %.1f kör  %s" % [n, gyoz["szovetseg"] * 100 / DB,
			gyoz["kem"] * 100 / DB, korok / float(DB), okok])
	print("hibák: ", hibak)
	quit(1 if hibak > 0 else 0)
