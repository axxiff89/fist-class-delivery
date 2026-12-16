class_name Progress
extends RefCounted
## Spielfortschritt über Level hinweg: Erfahrung und Stufe pro Held,
## Trinkgeld, gekaufte Kostüme und Modifikatoren. Wird als ConfigFile
## gespeichert. Nichts davon ist Teil der deterministischen Simulation:
## Vor dem Level wird daraus nur die FighterData des Helden gebaut.

const DEFAULT_PATH := "user://progress.cfg"
## Benötigte Erfahrung für Stufe 1, 2, 3, 4.
## Ein Solo-Durchgang bringt etwa 450-600; Stufe 4 nach rund fünf Läufen.
const LEVEL_XP: Array[int] = [0, 400, 1200, 2600]
## Erfahrung je erledigtem Lieferauftrag (für jeden Spieler).
const ORDER_XP := 40
const MODIFIERS := {
	&"fragile": {"name": "Zerbrechliche Ware", "text": "Ein Treffer, alles kaputt. Auch du.", "price": 150},
}

## Hausverbesserungen von Haus Abendrot: drei Zweige mit je drei Stufen.
## Eine Stufe braucht die vorige desselben Zweigs.
const BRANCHES := ["Pflege", "Werkstatt", "Kiosk"]
const UPGRADES := {
	&"stockings": {"branch": 0, "tier": 1, "price": 60, "name": "Stützstrümpfe", "text": "+15 Energie für alle Helden."},
	&"spare_pudding": {"branch": 0, "tier": 2, "price": 140, "name": "Notfallpudding", "text": "In jedem Abschnitt liegt ein Pudding mehr."},
	&"second_wind": {"branch": 0, "tier": 3, "price": 260, "name": "Zweite Luft", "text": "Ein Leben mehr pro Level."},
	&"oiled_joints": {"branch": 1, "tier": 1, "price": 80, "name": "Geölte Gelenke", "text": "Energie für Spezialangriffe lädt ein Viertel schneller."},
	&"duct_tape": {"branch": 1, "tier": 2, "price": 140, "name": "Panzertape", "text": "Gegenstände halten 3 Schläge länger."},
	&"hearing_aid": {"branch": 1, "tier": 3, "price": 260, "name": "Turbo-Hörgerät", "text": "Die Super-Leiste füllt sich 25 % schneller."},
	&"piggy_bank": {"branch": 2, "tier": 1, "price": 100, "name": "Sparschwein", "text": "+20 % Trinkgeld."},
	&"lost_found": {"branch": 2, "tier": 2, "price": 140, "name": "Fundbüro", "text": "Packer lassen öfter Pakete fallen (+15 %)."},
	&"regulars": {"branch": 2, "tier": 3, "price": 260, "name": "Stammkundschaft", "text": "Start mit halb voller Super-Leiste."},
}

var tips: int = 0
var owned_upgrades: Array[StringName] = []
## Held -> Erfahrung
var hero_xp: Dictionary = {}
## Held -> gekaufte Kostüm-IDs
var owned_costumes: Dictionary = {}
## Held -> gewähltes Kostüm ("" = Standard)
var selected_costume: Dictionary = {}
var owned_modifiers: Array[StringName] = []
var active_modifiers: Array[StringName] = []
## Einstellungen: Sprache ("" = Systemsprache), Vollbild und Lautstärken (%).
var language: String = ""
var fullscreen: bool = false
var music_volume: int = 80
var sfx_volume: int = 100
## Bildschirmwackeln: 0 aus, 1 schwach, 2 normal.
var screen_shake: int = 2
var damage_numbers: bool = true
var voice_volume: int = 100
## Sprechblasen der Helden im Kampf.
var hero_barks: bool = true
## Tastenbelegung (Aktion -> Tasten) und Controller-Knöpfe; leer = Standard.
var key_bindings: Dictionary = {}
var pad_bindings: Dictionary = {}
## Stufen, durch die die Lautstärke-Knöpfe schalten.
const VOLUME_STEPS: Array[int] = [100, 80, 60, 40, 20, 0]


static func hero_key(d: FighterData) -> String:
	if d.resource_path != "":
		return d.resource_path.get_file().get_basename()
	return d.display_name


static func level_for_xp(xp: int) -> int:
	var lvl := 1
	for i in LEVEL_XP.size():
		if xp >= LEVEL_XP[i]:
			lvl = i + 1
	return lvl


## Erfahrung bis zur nächsten Stufe (0 = Höchststufe).
static func xp_to_next(xp: int) -> int:
	var lvl := level_for_xp(xp)
	if lvl >= LEVEL_XP.size():
		return 0
	return LEVEL_XP[lvl] - xp


func xp_of(base: FighterData) -> int:
	return hero_xp.get(hero_key(base), 0)


func level_of(base: FighterData) -> int:
	return level_for_xp(xp_of(base))


## Held mit allen freigeschalteten Stufen und Kostüm (Standard: das gewählte,
## &"" = ohne Kostüm, sonst ein gekauftes).
func build_hero(base: FighterData, costume: StringName = &"?") -> FighterData:
	var d: FighterData = base.duplicate()
	var lvl := level_of(base)
	for lu in base.level_ups:
		if lu.level > lvl:
			continue
		d.max_hp += lu.max_hp_bonus
		if lu.special_up != null:
			d.special_up = lu.special_up
		if lu.super_segments > 0:
			d.super_segments = lu.super_segments
	if has_upgrade(&"stockings"):
		d.max_hp += 15
	if has_upgrade(&"oiled_joints"):
		d.energy_regen_ticks = maxi(1, d.energy_regen_ticks * 3 / 4)
	if costume == &"?":
		costume = selected_costume.get(hero_key(base), &"")
	var c := find_costume(base, costume) if owns_costume(base, costume) else null
	if c != null:
		d.costume_color = c.color
	return d


func find_costume(base: FighterData, id: StringName) -> CostumeData:
	for c in base.costumes:
		if c.id == id:
			return c
	return null


func owns_costume(base: FighterData, id: StringName) -> bool:
	return id in owned_costumes.get(hero_key(base), [])


func buy_costume(base: FighterData, id: StringName) -> bool:
	var c := find_costume(base, id)
	if c == null or owns_costume(base, id) or tips < c.price:
		return false
	tips -= c.price
	var key := hero_key(base)
	var list: Array = owned_costumes.get(key, [])
	list.append(id)
	owned_costumes[key] = list
	return true


func select_costume(base: FighterData, id: StringName) -> bool:
	if id != &"" and not owns_costume(base, id):
		return false
	selected_costume[hero_key(base)] = id
	return true


func has_upgrade(id: StringName) -> bool:
	return id in owned_upgrades


## Vorige Stufe desselben Zweigs (oder &"" für Stufe 1).
static func upgrade_requirement(id: StringName) -> StringName:
	var u: Dictionary = UPGRADES[id]
	for other in UPGRADES:
		if UPGRADES[other].branch == u.branch and UPGRADES[other].tier == u.tier - 1:
			return other
	return &""


func can_buy_upgrade(id: StringName) -> bool:
	if not UPGRADES.has(id) or has_upgrade(id) or tips < UPGRADES[id].price:
		return false
	var req := upgrade_requirement(id)
	return req == &"" or has_upgrade(req)


func buy_upgrade(id: StringName) -> bool:
	if not can_buy_upgrade(id):
		return false
	tips -= UPGRADES[id].price
	owned_upgrades.append(id)
	return true


## Hausverbesserungen, die im Level wirken, an die Welt geben (vor dem Start).
func apply_upgrades(world: World, pudding: ItemData) -> void:
	world.extra_lives = 1 if has_upgrade(&"second_wind") else 0
	world.bonus_item = pudding if has_upgrade(&"spare_pudding") else null
	world.item_bonus_uses = 3 if has_upgrade(&"duct_tape") else 0
	world.meter_percent = 125 if has_upgrade(&"hearing_aid") else 100
	world.drop_bonus = 15 if has_upgrade(&"lost_found") else 0
	world.start_meter_percent = 50 if has_upgrade(&"regulars") else 0


func buy_modifier(id: StringName) -> bool:
	if not MODIFIERS.has(id) or id in owned_modifiers or tips < MODIFIERS[id].price:
		return false
	tips -= MODIFIERS[id].price
	owned_modifiers.append(id)
	return true


func set_modifier(id: StringName, on: bool) -> bool:
	if on and not id in owned_modifiers:
		return false
	active_modifiers.erase(id)
	if on:
		active_modifiers.append(id)
	return true


## Ergebnis eines geschafften Levels verbuchen. heroes[slot] = Basis-Daten
## des Helden in diesem Slot (null = kein Spieler).
## Gibt je Spieler ein Dictionary für den Ergebnisbildschirm zurück.
func award(world: World, heroes: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var order_xp := world.orders_completed() * ORDER_XP
	for slot in World.MAX_PLAYERS:
		var st := world.stats[slot]
		var base: FighterData = heroes[slot] if slot < heroes.size() else null
		if st == null or base == null:
			continue
		var key := hero_key(base)
		var old_xp: int = hero_xp.get(key, 0)
		var gained := st.xp() + order_xp
		hero_xp[key] = old_xp + gained
		# Jedes Weitermachen halbiert das Trinkgeld dieses Levels.
		var earned := st.tips >> mini(world.continues, 8)
		if has_upgrade(&"piggy_bank"):
			earned = earned * 120 / 100
		tips += earned
		var old_lvl := level_for_xp(old_xp)
		var new_lvl := level_for_xp(old_xp + gained)
		var unlocked: Array[String] = []
		for lu in base.level_ups:
			if lu.level > old_lvl and lu.level <= new_lvl:
				unlocked.append(lu.text)
		out.append({"slot": slot, "hero": base.display_name, "stats": st, "xp": gained,
			"tips": earned, "old_level": old_lvl, "level": new_lvl, "unlocked": unlocked,
			"total_xp": old_xp + gained})
	return out


func save(path: String = DEFAULT_PATH) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("wallet", "tips", tips)
	cfg.set_value("heroes", "xp", hero_xp)
	cfg.set_value("costumes", "owned", owned_costumes)
	cfg.set_value("costumes", "selected", selected_costume)
	cfg.set_value("modifiers", "owned", owned_modifiers)
	cfg.set_value("upgrades", "owned", owned_upgrades)
	cfg.set_value("modifiers", "active", active_modifiers)
	cfg.set_value("settings", "language", language)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "damage_numbers", damage_numbers)
	cfg.set_value("settings", "voice_volume", voice_volume)
	cfg.set_value("settings", "hero_barks", hero_barks)
	cfg.set_value("controls", "keys", key_bindings)
	cfg.set_value("controls", "pad", pad_bindings)
	return cfg.save(path)


static func load_from(path: String = DEFAULT_PATH) -> Progress:
	var p := Progress.new()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return p
	p.tips = cfg.get_value("wallet", "tips", 0)
	p.hero_xp = cfg.get_value("heroes", "xp", {})
	p.owned_costumes = cfg.get_value("costumes", "owned", {})
	p.selected_costume = cfg.get_value("costumes", "selected", {})
	p.owned_modifiers.assign(cfg.get_value("modifiers", "owned", []))
	p.owned_upgrades.assign(cfg.get_value("upgrades", "owned", []))
	p.active_modifiers.assign(cfg.get_value("modifiers", "active", []))
	p.language = cfg.get_value("settings", "language", "")
	p.fullscreen = cfg.get_value("settings", "fullscreen", false)
	p.music_volume = cfg.get_value("settings", "music_volume", 80)
	p.sfx_volume = cfg.get_value("settings", "sfx_volume", 100)
	p.screen_shake = clampi(cfg.get_value("settings", "screen_shake", 2), 0, 2)
	p.damage_numbers = cfg.get_value("settings", "damage_numbers", true)
	p.voice_volume = cfg.get_value("settings", "voice_volume", 100)
	p.hero_barks = cfg.get_value("settings", "hero_barks", true)
	p.key_bindings = cfg.get_value("controls", "keys", {})
	p.pad_bindings = cfg.get_value("controls", "pad", {})
	return p


## Belegung in den Router übernehmen (fehlende Aktionen = Standard).
func apply_bindings(router: InputRouter) -> void:
	router.keys = InputRouter.default_keys()
	router.pad = InputRouter.default_pad()
	for a in key_bindings:
		if router.keys.has(StringName(a)):
			router.keys[StringName(a)] = (key_bindings[a] as Array).duplicate()
	for a in pad_bindings:
		if router.pad.has(StringName(a)):
			router.pad[StringName(a)] = int(pad_bindings[a])


## Belegung aus dem Router merken.
func store_bindings(router: InputRouter) -> void:
	key_bindings = {}
	for a: StringName in router.keys:
		key_bindings[String(a)] = (router.keys[a] as Array).duplicate()
	pad_bindings = {}
	for a: StringName in router.pad:
		pad_bindings[String(a)] = router.pad[a]


## Nächste Lautstärke-Stufe (100 -> 80 -> ... -> 0 -> 100).
static func next_volume(v: int) -> int:
	for step in VOLUME_STEPS:
		if step < v:
			return step
	return VOLUME_STEPS[0]
