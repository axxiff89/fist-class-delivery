@tool
class_name FighterData
extends Resource
## Werte einer Figur (Held oder Gegner). Geschwindigkeiten in px/Tick.

@export var display_name: String = "Figur"
## Kurzbeschreibung für die Heldenauswahl.
@export var tagline: String = ""
@export var max_hp: int = 100

@export_group("Bewegung")
@export var walk_speed_x: float = 2.0
@export var walk_speed_y: float = 1.25
@export var air_speed_x: float = 2.2
@export var jump_velocity: float = 7.0
@export var gravity: float = 0.45

@export_group("Körper")
## Breite und Höhe der Hurtbox in Pixeln.
@export var body_width: int = 26
@export var body_height: int = 84
## Halbe Tiefe der Hurtbox (Teil des Tiefenbands).
@export var body_depth: int = 5
## Platzhalterfarbe, bis es Sprites gibt.
@export var color: Color = Color(0.85, 0.55, 0.3)
## Gewähltes Kostüm (Alpha 0 = keins, dann Spielerfarbe).
@export var costume_color: Color = Color(0, 0, 0, 0)
## Pixel-Art-Sprite-Sheet (leer = Platzhalter aus Rechtecken).
@export var sprite: SpriteSheetData
## Stimme für Sprechblasen (GameAudio.SPEAKERS, leer = stumm).
@export var voice: StringName = &""

@export_group("Angriffe")
@export var combo_start: AttackData
@export var air_attack: AttackData
## Spezialangriff (kostet Energie).
@export var special: AttackData
## Super-Angriff (Spezial + Sprung, kostet eine volle Super-Leiste).
@export var super_attack: AttackData
## Konter, der nach einer gelungenen Parade sofort folgt (Hildes Stricknadel).
@export var parry_counter: AttackData
## Während eigener Angriffe unterbrechen Treffer unter diesem Schaden nicht
## (0 = aus). Würfe, Hochwürfe und Umwerfer wirken immer.
@export var attack_armor: int = 0
## Zweiter Spezialangriff (Spezial + oben), wird per Level-up freigeschaltet.
@export var special_up: AttackData
## Segmente der Super-Leiste (jedes = ein Super).
@export var super_segments: int = 1

@export_group("Fortschritt")
## Stufenaufstiege dieses Helden (Stufe 2, 3, ...).
@export var level_ups: Array[LevelUpData] = []
## Kostüme (Farbvarianten), mit Trinkgeld freizuschalten.
@export var costumes: Array[CostumeData] = []

@export_group("Spott und Koop")
## Kann Spott und Koop-Moves (High-Five, Teamwurf, Wiederbeleben).
@export var can_coop: bool = false
@export var taunt_frames: int = 40
## Super-Leiste, wenn der Spott zu Ende gespielt wird.
@export var taunt_meter: int = 15
## Wirkung, wenn ein geworfener Mitspieler Gegner trifft.
@export var team_throw_attack: AttackData
@export var team_throw_speed: float = 6.0
@export var team_throw_lift: float = 3.5
## Dauer des Wiederbelebens in Frames.
@export var revive_frames: int = 45

@export_group("Energie")
@export var max_energy: int = 100
## Alle n Ticks +1 Energie.
@export var energy_regen_ticks: int = 5

@export_group("Ausweichen")
## Kann ausweichen und parieren.
@export var can_dodge: bool = false
@export var dodge_speed: float = 4.0
## Gesamtdauer des Dashs.
@export var dodge_frames: int = 20
## So viele Frames ab Start unverwundbar.
@export var dodge_invuln_frames: int = 10
## Trifft ein Angriff in den ersten n Frames des Dashs, wird pariert.
@export var parry_window: int = 6

@export_group("Greifen")
## Packt Gegner, in die man hineinläuft.
@export var can_grab: bool = false
## Zusätzliche Greifweite in Pixeln (Bruno packt aus der Distanz).
@export var grab_reach: int = 0
## Knie-Stoß im Griff (Angriff ohne Richtung).
@export var grab_strike: AttackData
## Wurf (Angriff + Richtung). Der geworfene Gegner trifft andere Gegner.
@export var throw_attack: AttackData

@export_group("Gegner")
## Schwebt in dieser Höhe (px), 0 = läuft am Boden. Treffer holen Flieger herunter.
@export var hover_height: int = 0
## Schwergewicht: Treffer machen nur Schaden, werfen aber nicht um und
## lassen sich nicht greifen (Boss).
@export var heavy: bool = false
## Nimmt nur so viel Prozent des Schadens (Fritz zu Fuß in Rage).
@export_range(10, 100) var damage_percent: int = 100
## Schaden durch Wurfgeschosse und Maschinen (Pakete, Kisten, Sortierarm)
## in Prozent. Bruno hat ein dickes Fell.
@export_range(10, 100) var hazard_damage_percent: int = 100
## Lässt beim K.o. mit dieser Wahrscheinlichkeit (Prozent) etwas fallen.
@export var drop_item: ItemData
@export_range(0, 100) var drop_percent: int = 0
## Aussehen für die Platzhalter-Grafik (z. B. &"forklift", &"shelf").
@export var look: StringName = &""
## Blockt Treffer von vorne (Schild), solange er steht oder läuft.
@export var front_guard: bool = false
## Wie lange ein geblockter Treffer ihn zurückwirft.
@export var block_frames: int = 12
## KI-Rolle: 0 = Nahkampf (holt Tokens, greift an), 1 = Unterstützer
## (hält Abstand, flieht, verstärkt Kollegen).
@export_enum("Nahkampf", "Unterstützer") var ai_role: int = 0
## Unterstützer: gewünschter Abstand zum nächsten Spieler und Fluchtdistanz (px).
@export var ai_keep_distance: int = 170
@export var ai_flee_range: int = 110
## Bleibt im sichtbaren Bild (flieht nicht aus dem Bildschirm).
@export var stay_on_screen: bool = false
## KI: Abstand zur Zielmitte, aus dem zugeschlagen wird (px).
@export var ai_strike_range: int = 36
## KI: Frames, bis er sich zum Spieler umdreht (0 = sofort).
@export var ai_turn_delay: int = 0

@export_group("Zu Boden")
@export var knockdown_frames: int = 36
@export var getup_frames: int = 24
