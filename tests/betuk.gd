extends SceneTree
## Van-e a felületen olyan karakter, ami hiányzik a játék betűiből? (akkor a Godot a kódját írja ki, pl. „2261”)
## godot --headless --path . -s res://tests/betuk.gd

func _init() -> void:
	var betuk := {"Cinzel": load("res://fonts/Cinzel.ttf"), "EBGaramond": load("res://fonts/EBGaramond.ttf"),
		"EBGaramond-Italic": load("res://fonts/EBGaramond-Italic.ttf")}
	var hiany := {}
	for ut in ["res://scripts/nyelv.gd", "res://scripts/main.gd", "res://scripts/hely.gd", "res://scripts/ut.gd",
			"res://scripts/veszelylap.gd", "res://scripts/lapgomb.gd", "res://scripts/oktato.gd"]:
		var s := FileAccess.get_file_as_string(ut)
		for i in s.length():
			var c := s.unicode_at(i)
			if c < 128 or hiany.has(c):
				continue
			for n in betuk:
				if not (betuk[n] as Font).has_char(c):
					hiany[c] = "%s  U+%04X  hiányzik: %s  (%s)" % [String.chr(c), c, n, ut.get_file()]
	for c in hiany:
		print(hiany[c])
	print("betűellenőrzés kész, hiányzó karakter: ", hiany.size())
	quit()
