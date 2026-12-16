class_name Story
extends RefCounted
## Texte der Zwischenszenen und Fritz' Sprüche im Bosskampf.
## Deutsch ist der Schlüssel, die englische Fassung steht in I18n.

const NAMES := {
	&"gerda": "Schwester Gerda",
	&"hilde": "Oma Hilde",
	&"bruno": "Bruno",
	&"dex": "Dex",
	&"fritz": "Fritz Gabelmann",
}

## Vor dem Level: Gemeinschaftsraum im Haus Abendrot.
const INTRO := [
	{"who": &"gerda", "place": &"home", "text": "Meine Damen und Herren, ich muss Ihnen leider eine traurige Mitteilung machen."},
	{"who": &"gerda", "place": &"home", "text": "Die Puddinglieferung … ist heute nicht gekommen."},
	{"who": &"hilde", "place": &"home", "text": "Kein Pudding? An einem Donnerstag?"},
	{"who": &"bruno", "place": &"home", "text": "Uuh-uuh. (Bruno verschränkt sehr enttäuscht die Arme.)"},
	{"who": &"dex", "place": &"home", "text": "Laut Sendungsverfolgung liegt er im ZACK!-Verteilzentrum. Status: „Zustellung irgendwann“."},
	{"who": &"hilde", "place": &"home", "text": "Irgendwann ist kein Liefertermin. Holt eure Jacken."},
	{"who": &"gerda", "place": &"home", "text": "Der Fahrstuhl fährt heute wieder in alle Dimensionen. Bitte festhalten und nicht drängeln!"},
]

## Nach dem Boss: erst im Verladehof, dann zurück im Haus Abendrot.
const OUTRO := [
	{"who": &"fritz", "place": &"yard", "text": "Na schön! Nehmt euren Pudding. Aber ich brauche eine Unterschrift!"},
	{"who": &"dex", "place": &"yard", "text": "Unterschrift hier. Und hier. Und … ach, behalten Sie den Kuli."},
	{"who": &"gerda", "place": &"home", "text": "Pudding für alle! Vanille, Schoko und … was ist das für einer?"},
	{"who": &"hilde", "place": &"home", "text": "Pudding aus der Dimension nebenan. Schmeckt nach Donnerstag."},
	{"who": &"bruno", "place": &"home", "text": "Uuh! (Bruno nimmt sich drei.)"},
	{"who": &"gerda", "place": &"home", "text": "Übrigens: Morgen kommt die Lieferung mit den Gebissen. Angeblich auch von ZACK!."},
	{"who": &"hilde", "place": &"home", "text": "… Holt eure Jacken."},
]

## Fritz' Sprüche. Schlüssel = Anlass.
const FRITZ_LINES := {
	&"intro": ["Wer hat Sie reingelassen? Das ist ein Sperrbereich!"],
	&"phase2": ["Ab ins Hochregal! Da oben gilt MEINE Hausordnung!"],
	&"phase3": ["Mein Stapler! Der war noch nicht abbezahlt!"],
	&"coffee": ["Gesetzliche Pause! Paragraf 4, Absatz Kaffee!", "Erst der Kaffee, dann die Kundschaft."],
	&"rage": ["JETZT REICHT'S! Ich eskaliere das an die Zentrale!"],
	&"hit": ["Zustellung fehlgeschlagen!", "Bitte hier unterschreiben … im Liegen!", "Retoure!",
		"Express heißt nicht höflich!", "Annahme verweigert? Abgelehnt!"],
	&"hurt": ["Das kommt in meinen Bericht!", "Ich hab Rücken!", "Das ist Sachbeschädigung!"],
	&"low": ["Ich … ich rufe meinen Vorgesetzten!"],
	&"defeat": ["Na gut … Pudding gegen Unterschrift …"],
}


static func fritz_line(occasion: StringName, pick: int) -> String:
	var lines: Array = FRITZ_LINES.get(occasion, [])
	if lines.is_empty():
		return ""
	return lines[absi(pick) % lines.size()]
