class_name I18n
extends RefCounted
## Texte auf Deutsch und Englisch. Der deutsche Text ist der Schlüssel
## (wie bei gettext): tr("Spielen") liefert auf Englisch "Play" und auf
## Deutsch den Schlüssel selbst. Neue Texte: hier die englische Fassung
## ergänzen, sonst erscheint auch im Englischen der deutsche Text.

const EN := {
	# Menüs
	"Haus Abendrot liefert zurück.": "Sunset Manor delivers back.",
	"Trinkgeld: %d": "Tips: %d",
	"Spielen": "Play",
	"Laden": "Shop",
	"Optionen": "Options",
	"Beenden": "Quit",
	"LADEN": "SHOP",
	"%d Trinkgeld": "%d tips",
	"angezogen": "wearing",
	"gekauft": "owned",
	"an": "on",
	"aus": "off",
	"Zurück": "Back",
	"Kaufen, anziehen oder ein- und ausschalten: Enter / A": "Buy, wear or toggle: Enter / A",
	"OPTIONEN": "OPTIONS",
	"Sprache: %s": "Language: %s",
	"Vollbild: %s": "Fullscreen: %s",
	"Musik: %s": "Music: %s",
	"Effekte: %s": "Sound effects: %s",
	"Bildschirmwackeln: %s": "Screen shake: %s",
	"Schadenszahlen: %s": "Damage numbers: %s",
	"schwach": "low",
	"ROLLATOR!": "WALKER!",
	"EILPAKET!": "EXPRESS PARCEL!",
	"PUDDING! +%d": "PUDDING! +%d",
	"KAPUTT!": "BROKEN!",
	"DOPPELPACK!": "TWO-PACK!",
	"JONGLAGE x%d": "JUGGLE x%d",
	"Tastenbelegung": "Controls",
	"TASTENBELEGUNG": "CONTROLS",
	"Tastatur  ·  Controller": "Keyboard  ·  Controller",
	"Standard wiederherstellen": "Restore defaults",
	"Aktion wählen, dann neue Taste oder Controller-Knopf drücken.": "Pick an action, then press a new key or controller button.",
	"Neue Taste oder Knopf für „%s“ drücken … (Esc: abbrechen)": "Press a new key or button for \"%s\" … (Esc: cancel)",
	"Links": "Left",
	"Rechts": "Right",
	"Hoch": "Up",
	"Runter": "Down",
	"Angriff": "Attack",
	"Sprung": "Jump",
	"Ausweichen": "Dodge",
	"Spezial": "Special",
	"Spott / Koop": "Taunt / Co-op",
	"Leertaste": "Space",
	"Stick / Steuerkreuz": "Stick / D-pad",
	"P%d hat pausiert": "P%d paused the game",
	"Controller von P%d getrennt": "P%d's controller disconnected",
	"Spiel im Hintergrund": "Game in background",
	"normal": "normal",
	"PAUSE": "PAUSED",
	"Weiter": "Resume",
	"Neu starten": "Restart",
	"Zum Titel": "Title screen",
	"Nochmal": "Again",
	"WER LIEFERT HEUTE?": "WHO'S DELIVERING TODAY?",
	"J / X: beitreten": "J / X: join",
	"Stufe %d": "Level %d",
	"Standard": "Default",
	"BEREIT!": "READY!",
	"Angriff: bereit": "Attack: ready",
	"Ausweichen: gehen": "Dodge: leave",
	"Bald im Heim: Oma Hilde, Bruno, Dex": "Moving in soon: Granny Hilde, Bruno, Dex",
	"Modifikator: %s": "Modifier: %s",
	"Los geht's!": "Here we go!",
	"Esc: zurück": "Esc: back",
	# Daten
	"Oma Hilde": "Granny Hilde",
	"Bruno": "Bruno",
	"Dex": "Dex",
	"Schnell und technisch": "Fast and technical",
	"Packt aus der Distanz": "Grabs from a distance",
	"Allrounder mit Reichweite": "All-rounder with reach",
	"Rallye-Overall": "Rally Overalls",
	"Sonntagsstaat": "Sunday Best",
	"Zirkusfrack": "Circus Tailcoat",
	"Opern-Smoking": "Opera Tuxedo",
	"Mitarbeiter des Monats": "Employee of the Month",
	"Nachtkurier": "Night Courier",
	"+30 Lebensenergie": "+30 health",
	"Neuer Move: Handtaschen-Propeller (Spezial + oben)": "New move: Handbag Propeller (Special + up)",
	"Neuer Move: Zirkus-Katapult (Spezial + oben)": "New move: Circus Catapult (Special + up)",
	"Neuer Move: Paket-Frisbee (Spezial + oben)": "New move: Parcel Frisbee (Special + up)",
	"Oben/unten: Held   Links/rechts: Kostüm": "Up/down: hero   Left/right: costume",
	"Testfigur": "Test Dummy",
	"Rallye-Rot": "Rally Red",
	"Nachtschicht": "Night Shift",
	"Zerbrechliche Ware": "Fragile Goods",
	"Ein Treffer, alles kaputt. Auch du.": "One hit and it's broken. You too.",
	"Laderampe": "Loading Dock",
	"Förderband-Halle": "Conveyor Hall",
	"Sortieranlage": "Sorting Plant",
	"Lastenaufzug": "Freight Elevator",
	"Verladehof": "Loading Yard",
	"Ein Abschnitt ganz ohne Schaden": "Clear a section without taking damage",
	"Eine 20er-Combo": "Land a 20-hit combo",
	"5 Gegner aufs Förderband werfen": "Throw 5 enemies onto the conveyor",
	"+20 Lebensenergie": "+20 health",
	"Neuer Move: Paketschleuder (Spezial + oben)": "New move: Parcel Launcher (Special + up)",
	"Zweites Segment der Super-Leiste": "Second super meter segment",
	# HUD
	"P%d  Beitreten:": "P%d  Join:",
	"J / X-Taste drücken": "Press J / X",
	"P%d %s St.%d": "P%d %s Lv.%d",
	"Tastatur": "Keyboard",
	"SUPER!": "SUPER!",
	"%d TREFFER %s": "%d HITS %s",
	"FRITZ GABELMANN, LAGERLEITER": "FRITZ FORKMANN, WAREHOUSE BOSS",
	"PUDDING GERETTET!": "PUDDING SAVED!",
	"Welle %d": "Wave %d",
	"Abschnitt %d/%d %s   Welle %d/%d": "Section %d/%d %s   Wave %d/%d",
	"LOS ▶": "GO ▶",
	"%s   Gegner %d   Angriffs-Tokens %d/%d": "%s   Enemies %d   Attack tokens %d/%d",
	"F1 Hitboxen%s  F2 Pause  F3 Einzelbild  F5 Neustart": "F1 Hitboxes%s  F2 Pause  F3 Step  F5 Restart",
	" an": " on",
	"LIEFERUNG ABGESCHLOSSEN": "DELIVERY COMPLETE",
	"K.o.: %d   Paraden: %d": "KOs: %d   Parries: %d",
	"Längste Combo: %d %s": "Longest combo: %d %s",
	"Bandwürfe: %d   Versandt: %d": "Belt throws: %d   Shipped: %d",
	"Erfahrung: +%d": "XP: +%d",
	"Trinkgeld: +%d": "Tips: +%d",
	"STUFE %d ERREICHT!": "LEVEL %d REACHED!",
	"noch %d bis Stufe %d": "%d more to level %d",
	"Trinkgeld gesamt: %d": "Total tips: %d",
	# Kulisse
	"WARENEINGANG": "GOODS IN",
	"ETAGE %d ▲": "FLOOR %d ▲",
	# Rufe im Spiel
	"EXPRESSLIEFERUNG!": "EXPRESS DELIVERY!",
	"HIGH FIVE!": "HIGH FIVE!",
	"WIEDER DA!": "BACK ON MY FEET!",
	"Ihr Anruf ist uns wichtig!": "Your call is important to us!",
	"Bitte warten …": "Please hold …",
	"Kein Anschluss!": "Number not available!",
	"Haben Sie es neu gestartet?": "Have you tried restarting?",
	"PREMIUM!": "PREMIUM!",
	"Jetzt mit Turbo!": "Now with turbo!",
	"Nur heute!": "Today only!",
	"Plus-Abo aktiviert!": "Plus plan activated!",
	"AB INS HOCHREGAL!": "UP THE HIGH RACK!",
	"VON HINTEN!": "FROM BEHIND!",
	"LIEFERAUFTRÄGE – Bonus-Trinkgeld": "DELIVERY ORDERS – bonus tips",
	"Gabeln blocken – von hinten angreifen!": "Forks block – attack from behind!",
	"KAFFEEPAUSE!": "COFFEE BREAK!",
	"WUTANFALL!": "TANTRUM!",
	"DER STAPLER IST HIN!": "THE FORKLIFT IS TOAST!",
	"VERSTÄRKUNG ZU MIR!": "BACKUP, NOW!",
	"ZURÜCK AN ABSENDER!": "RETURN TO SENDER!",
	"TEAMWURF!": "TEAM THROW!",
	"GESCHAFFT!": "CLEARED!",
	"LIEFERUNG GESCHEITERT": "DELIVERY FAILED",
	"Zustellung nicht möglich. Eine Benachrichtigungskarte liegt im Briefkasten.": "Delivery not possible. A notice has been left in your mailbox.",
	"Weitermachen halbiert das Trinkgeld dieses Levels.": "Continuing halves the tips for this level.",
	"Weitermachen": "Continue",
	"NOCH %d LEBEN": "%d LIVES LEFT",
	"LETZTES LEBEN!": "LAST LIFE!",
	"RAUS": "OUT",
	"Weitergemacht: %d× (Trinkgeld halbiert)": "Continued: %d× (tips halved)",
	"VERTEILZENTRUM GESCHAFFT!": "DISTRIBUTION CENTER CLEARED!",
	"LIEFERAUFTRAG: %s": "DELIVERY ORDER: %s",
	"+%d TRINKGELD": "+%d TIPS",
	"AB IN DEN VERSAND!": "SHIPPED!",
	"AUFS BAND!": "ON THE BELT!",
	"SORTIERT!": "SORTED!",
}

static var _translation: Translation


## Sprache setzen: "de", "en" oder "" (Systemsprache, sonst Englisch).
static func setup(lang: String) -> void:
	if _translation == null:
		_translation = Translation.new()
		_translation.locale = "en"
		# Deutsch = Schlüssel. Eigene Übersetzung, damit Godot nicht auf die
		# Ersatzsprache (Englisch) ausweicht.
		var de := Translation.new()
		de.locale = "de"
		for k in EN:
			_translation.add_message(k, EN[k])
			de.add_message(k, k)
		TranslationServer.add_translation(_translation)
		TranslationServer.add_translation(de)
	if lang == "":
		lang = "de" if OS.get_locale_language() == "de" else "en"
	TranslationServer.set_locale(lang)


## Fehlende Übersetzungen (für den Test): Schlüssel, die es nicht gibt.
static func missing(keys: Array) -> Array:
	var out := []
	for k in keys:
		if not EN.has(k):
			out.append(k)
	return out
