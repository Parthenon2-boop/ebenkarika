extends CanvasLayer
## Oktatóvideó-mód:  godot --path . --write-movie oktato.avi --fixed-fps 30 -- --oktato=hu
## A gép végigjátszik egy játszmát (a „te” helyeden is), és a fontos pillanatokban megáll,
## hogy felirattal elmagyarázza a szabályt. Beszéd nincs, csak a játék zenéje és hangjai.

const SZOVEG := {
	"hu": {
		"te": "Te",
		"intro": "Ébenkarika – rejtett árulós kártyajáték 4–7 játékosnak",
		"szerep": "Mindenki kap egy szereplőt, egyedi képességgel. A szereplő nyilvános – az, hogy hű vagy-e, titok.",
		"ut": "A szövetség az Ébenkarikát öt állomáson át a Hamuhegyig viszi, hogy a tűzbe vesse.",
		"kem": "Csakhogy köztük 1–2 Hollóköpenyes kém rejtőzik. A kémek ismerik egymást, a hűek senkit sem.",
		"veszely": "Minden állomáson veszély vár. A veszélylap mutatja, milyen lapok kellenek a sikerhez.",
		"csapat": "1. A vezető (korona) annyi társat választ, amennyit az állomás kér.",
		"szavazas": "2. Mindenki szavaz a csapatra. Ha a többség elutasítja, a Vörös Szem egyet lép, és új vezető jön.",
		"betett": "3. A csapat tagjai titokban betesznek egy-egy lapot: Harc, Rejtőzés vagy Fény. A kém árnyéklapot is tehet.",
		"eredmeny": "4. A lapok összekeverve fordulnak fel. Siker, ha megvan minden kért lap, és nincs köztük árnyék.",
		"szamuzes": "5. A kör végén mindenki megnevez valakit – vagy senkit. Akit a többség megnevez, száműzik, és kiderül, ki volt.",
		"szem": "Kudarc, elutasított csapat vagy egy hű száműzése esetén a Vörös Szem közelebb kerül a karikához.",
		"tovabb": "És így tovább, amíg valamelyik oldal nem nyer…",
		"gyozelem": "A szövetség nyer, ha a karika eléri a Hamuhegyet, vagy minden kémet száműztek. A kémek nyernek, ha megtelik a Szem sávja, vagy a gyűrűvivőt száműzik.",
		"outro": "Játssz gép ellen, egy gépen többen vagy online – a böngészőben, telefonon vagy a ParthLauncherrel!",
	},
	"en": {
		"te": "You",
		"intro": "Ébenkarika – a hidden traitor card game for 4–7 players",
		"szerep": "Everyone gets a character with a unique ability. The character is public – whether you are loyal is a secret.",
		"ut": "The fellowship carries the Ebon Ring across five stations to the Ash Mountain, to cast it into the fire.",
		"kem": "But one or two Raven-cloaked spies hide among them. The spies know each other; the loyal know no one.",
		"veszely": "Every station holds a peril. The peril card shows which cards are needed to succeed.",
		"csapat": "1. The leader (crown) picks as many companions as the station requires.",
		"szavazas": "2. Everyone votes on the team. If the majority rejects it, the Red Eye moves one step and a new leader comes.",
		"betett": "3. Team members secretly play one card each: Battle, Stealth or Light. A spy may play a shadow card too.",
		"eredmeny": "4. The cards are shuffled and revealed. Success if every required card is there and there is no shadow.",
		"szamuzes": "5. At the end of the round everyone names someone – or no one. Whoever the majority names is banished and revealed.",
		"szem": "A failed quest, a rejected team or banishing a loyal player brings the Red Eye closer to the ring.",
		"tovabb": "And so on, until one side wins…",
		"gyozelem": "The fellowship wins if the ring reaches the Ash Mountain or every spy is banished. The spies win if the Eye track fills up or the ring-bearer is banished.",
		"outro": "Play against the computer, with friends on one device or online – in the browser, on your phone or with ParthLauncher!",
	},
	"de": {
		"te": "Du",
		"intro": "Ébenkarika – ein Kartenspiel mit verborgenem Verräter für 4–7 Spieler",
		"szerep": "Jeder bekommt eine Figur mit einer besonderen Fähigkeit. Die Figur ist öffentlich – ob du treu bist, bleibt geheim.",
		"ut": "Die Gemeinschaft trägt den Ebenholzring über fünf Stationen zum Aschenberg, um ihn ins Feuer zu werfen.",
		"kem": "Doch ein oder zwei Spione im Rabenmantel verbergen sich unter ihnen. Die Spione kennen einander, die Treuen niemanden.",
		"veszely": "An jeder Station lauert eine Gefahr. Die Gefahrenkarte zeigt, welche Karten für den Erfolg nötig sind.",
		"csapat": "1. Der Anführer (Krone) wählt so viele Gefährten, wie die Station verlangt.",
		"szavazas": "2. Alle stimmen über das Team ab. Lehnt die Mehrheit ab, rückt das Rote Auge einen Schritt vor, und ein neuer Anführer kommt.",
		"betett": "3. Die Teammitglieder legen verdeckt je eine Karte: Kampf, Verbergen oder Licht. Ein Spion darf auch eine Schattenkarte legen.",
		"eredmeny": "4. Die Karten werden gemischt aufgedeckt. Erfolg, wenn jede verlangte Karte da ist und kein Schatten dabei ist.",
		"szamuzes": "5. Am Ende der Runde nennt jeder jemanden – oder niemanden. Wen die Mehrheit nennt, wird verbannt und enthüllt.",
		"szem": "Ein gescheiterter Auftrag, ein abgelehntes Team oder die Verbannung eines Treuen bringt das Rote Auge näher an den Ring.",
		"tovabb": "Und so weiter, bis eine Seite gewinnt…",
		"gyozelem": "Die Gemeinschaft gewinnt, wenn der Ring den Aschenberg erreicht oder alle Spione verbannt sind. Die Spione gewinnen, wenn die Leiste des Auges voll ist oder der Ringträger verbannt wird.",
		"outro": "Spiel gegen den Computer, zu mehreren an einem Gerät oder online – im Browser, auf dem Handy oder mit dem ParthLauncher!",
	},
}

var m: Node                 # a főjelenet (main.gd)
var nyelv := "hu"
var _volt := {}             # mely magyarázat hangzott már el
var _panel: PanelContainer
var _cimke: Label
var _foglalt := false


func _init(fo: Node, ny: String) -> void:
	m = fo
	nyelv = ny if SZOVEG.has(ny) else "hu"
	layer = 100


func t(k: String) -> String:
	return str(SZOVEG[nyelv][k])


func _ready() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.035, 0.025, 0.88)
	sb.border_color = Rajz.ARANY_SOT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.position = Vector2(110, 600)
	_panel.size = Vector2(1060, 100)
	_panel.custom_minimum_size = Vector2(1060, 0)
	_panel.modulate.a = 0.0
	add_child(_panel)
	_cimke = Label.new()
	_cimke.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cimke.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cimke.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cimke.add_theme_font_override("font", Rajz.szoveg_betu)
	_cimke.add_theme_font_size_override("font_size", 27)
	_cimke.add_theme_color_override("font_color", Color("f3e6c4"))
	_panel.add_child(_cimke)


## felirat megjelenítése: beúszik, kitart (a hosszához igazítva), kiúszik
func felirat(k: String, ido := 0.0) -> void:
	while _foglalt:               # egyszerre csak egy felirat
		await get_tree().process_frame
	_foglalt = true
	await _mutat(k, ido)
	_foglalt = false


func _mutat(k: String, ido: float) -> void:
	var s := t(k)
	_cimke.text = s
	_panel.size = Vector2(1060, 0)
	await get_tree().process_frame
	_panel.position.y = 708 - _panel.size.y
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.35)
	await tw.finished
	await get_tree().create_timer(ido if ido > 0.0 else clampf(1.6 + s.length() * 0.055, 3.2, 8.5)).timeout
	tw = create_tween()
	tw.tween_property(_panel, "modulate:a", 0.0, 0.35)
	await tw.finished


## a főjelenet hívja minden esemény animálása előtt; az első előfordulásnál megáll és magyaráz
func esemeny_elott(e: Dictionary) -> void:
	var tip := str(e.get("t", ""))
	if tip in ["csapat", "szavazas", "betett", "eredmeny", "szamuzes", "szem"] and not _volt.has(tip):
		_volt[tip] = true
		await felirat(tip)
	if tip == "szamuzes" and not _volt.has("tovabb"):
		_volt["tovabb"] = true
		# az első kör után már gyorsabban megy
		await get_tree().create_timer(0.1).timeout
		Adat.beall["tempo"] = 2.2
		felirat("tovabb")


## a játszma vége után
func vege() -> void:
	await get_tree().create_timer(2.0).timeout
	await felirat("gyozelem")
	await felirat("outro")
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func indit() -> void:
	await get_tree().create_timer(0.8).timeout
	await felirat("intro", 3.8)
	m.indit_oktato(t("te"))
	m.jatek_fut = false          # amíg a bevezető szól, áll a játék
	await get_tree().create_timer(3.0).timeout
	await felirat("szerep")
	await felirat("ut")
	await felirat("kem")
	await felirat("veszely")
	m.jatek_fut = true
