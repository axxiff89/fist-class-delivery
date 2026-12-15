@tool
class_name AttackData
extends Resource
## Ein Angriff als Daten. Neue Moves entstehen im Inspector, nicht im Code.
##
## Geschwindigkeiten in Pixel pro Tick (60 Ticks = 1 Sekunde). Sie werden beim
## Start eines Angriffs einmal in Festkomma-Zahlen umgerechnet.

@export var id: StringName = &"attack"
## Gesamtlänge in Frames (Anlauf + aktiv + Erholung).
@export var total_frames: int = 16
@export var hitboxes: Array[HitboxData] = []
## Luftangriff: endet bei der Landung.
@export var is_air: bool = false
## Energiekosten (für Spezialangriffe).
@export var energy_cost: int = 0
## Die ersten n Frames ist der Angreifer unverwundbar.
@export var invuln_frames: int = 0
## Durchbricht Schilde (Spezial, Super, Würfe).
@export var guard_break: bool = false
## Treffer füllen die Super-Leiste (bei Supers aus).
@export var builds_meter: bool = true

@export_group("Treffer")
@export var damage: int = 5
## Frames, die das Ziel nach dem Treffer handlungsunfähig ist.
@export var hitstun: int = 16
## Frames, die Angreifer und Ziel beim Treffer einfrieren.
@export_range(0, 20) var hitstop: int = 4
## Rückstoß in Blickrichtung des Angreifers (px/Tick).
@export var knockback_x: float = 1.0
## Wurf nach oben (px/Tick). Negativ schmettert Ziele in der Luft zu Boden.
@export var knockback_h: float = 0.0
## Ziel geht zu Boden, statt nur zu taumeln.
@export var knockdown: bool = false
## Bildschirmwackeln in Pixeln (0 = keins).
@export var screen_shake: int = 0
## Rückstoß weg vom Angreifer statt in seine Blickrichtung (für Rundumschläge).
@export var radial_knockback: bool = false
## Alle n Frames darf dasselbe Ziel erneut getroffen werden (0 = nur einmal).
@export var rehit_interval: int = 0

@export_group("Bewegung")
## Vorwärtsschritt während des Angriffs (px/Tick).
@export var move_x: float = 0.0
## Ab diesem Frame beginnt der Vorwärtsschritt (z. B. Anlauf vor einem Rammangriff).
@export var move_start: int = 0
## Wie viele Frames ab Start der Vorwärtsschritt dauert.
@export var move_frames: int = 0
## Zickzack in die Tiefe während der Bewegung (px/Tick, 0 = aus).
@export var move_zigzag: float = 0.0
## Frames je Zickzack-Richtung.
@export var zigzag_period: int = 12

@export_group("Geschoss")
## In diesem Frame wird ein Geschoss erzeugt (-1 = keins).
@export var projectile_frame: int = -1
## Wirkung beim Aufprall auf ein Ziel.
@export var projectile_impact: AttackData
## Wirkung, wenn ein Spieler es zurückgeschlagen hat (leer = projectile_impact).
@export var projectile_reflect: AttackData
@export var projectile_reflectable: bool = true
## Startpunkt relativ zur Figur (px, in Blickrichtung / über dem Boden).
@export var projectile_offset_x: int = 10
@export var projectile_offset_h: int = 0
## Startgeschwindigkeit (px/Tick, x in Blickrichtung) und Schwerkraft.
@export var projectile_vx: float = 2.0
@export var projectile_vh: float = 0.0
@export var projectile_gravity: float = 0.3
@export var projectile_size: int = 14
## Erscheint über dem nächsten Spieler (projectile_offset_h = Fallhöhe), statt geworfen zu werden.
@export var projectile_at_target: bool = false

@export_group("Verstärkung")
## In diesem Frame verstärkt der Angreifer einen Kollegen (-1 = nie).
@export var buff_frame: int = -1
## Dauer der Verstärkung in Ticks.
@export var buff_duration: int = 600
## Reichweite (px), in der ein Kollege gesucht wird.
@export var buff_range: int = 240

@export_group("Combo")
## Ab diesem Frame darf eine gepufferte Eingabe die nächste Stufe starten.
@export var cancel_start: int = 8
## Nächste Combo-Stufe ohne Richtung. Leer = Ende der Kette.
@export var next: AttackData
## Startet automatisch, wenn dieser Angriff endet (mehrteilige Moves).
@export var auto_next: AttackData
## Varianten je nach Richtung beim Drücken (leer = next).
@export var next_forward: AttackData
@export var next_up: AttackData
@export var next_down: AttackData


func first_active_frame() -> int:
	var first := total_frames
	if projectile_frame >= 0:
		first = projectile_frame
	if buff_frame >= 0:
		first = mini(first, buff_frame)
	for hb in hitboxes:
		first = mini(first, hb.frame_start)
	return first


func is_active(frame: int) -> bool:
	for hb in hitboxes:
		if hb.is_active(frame):
			return true
	return false
