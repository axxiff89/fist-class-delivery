# Fist Class Delivery

Beat'em up im **Seniorenheim der Dimensionen**: Die Bewohner von Haus Abendrot
holen sich ihre Puddinglieferung vom Konzern ZACK! zurück. Godot 4.8, Pixel-Art
in 640 × 360, lokaler Koop für 1 bis 4 Spieler.

Aktueller Stand: **spielbarer Slice-Ablauf** (Titel, Heldenauswahl, ein Level
mit fünf Abschnitten und Boss, Ergebnis mit Level-ups) mit Platzhaltergrafik.

## Starten

Projekt in Godot 4.8 öffnen und F5 drücken. Im Titel **Spielen** wählen
(Pfeile + Enter oder Steuerkreuz + A). In der **Heldenauswahl** tritt man auf
einem freien Gerät mit Angriff oder Sprung bei, wählt mit links/rechts ein
Kostüm und meldet sich mit Angriff bereit (Ausweichen = zurück/gehen). Sind
alle bereit, geht es los. Mitten im Level kann man jederzeit dazukommen.

**Esc** bzw. **Start** pausiert (Weiter, Optionen, Neu starten, Zum Titel);
das Pausemenü zeigt, wer pausiert hat. Wird ein Controller abgezogen oder
verliert das Fenster den Fokus, pausiert das Spiel von selbst. Im **Laden**
gibt es Kostüme und den Modifikator für Trinkgeld, in den **Optionen** Sprache
(Deutsch/Englisch), Vollbild, Lautstärken, Bildschirmwackeln (normal, schwach,
aus), Schadenszahlen und die **Tastenbelegung** (Tastatur und
Controller-Knöpfe, bei Doppelbelegung wird getauscht). Ohne gespeicherte Wahl richtet sich die
Sprache nach dem System (sonst Englisch).

| Aktion       | Tastatur              | Controller (Xbox-Namen) |
|--------------|-----------------------|-------------------------|
| Laufen       | WASD oder Pfeiltasten | Linker Stick, Steuerkreuz |
| Angriff      | J                     | X                       |
| Sprung       | K oder Leertaste      | A                       |
| Ausweichen   | L                     | B                       |
| Spezial      | I                     | Y                       |
| Super        | I + K                 | Y + A                   |
| Spott / Koop | O                     | RB                      |

Combo: Angriff mehrmals drücken. Beim vierten Schlag entscheidet die Richtung:
**vorwärts/neutral** schleudert weg, **oben** wirft hoch (Launcher),
**unten** schmettert zu Boden. In der Luft gibt es einen Sprungtritt.

- **Ausweichen:** Dash in Stick-Richtung (ohne Richtung nach hinten), die
  ersten 10 Frames unverwundbar. Geht auch aus dem Cancel-Fenster einer Combo.
- **Parieren:** Wer in den ersten 6 Frames des Dashs getroffen würde, pariert:
  kein Schaden, kurze Zeitlupe, der Angreifer taumelt lange (freier Konter).
- **Spezial:** Rundumschlag nach vorne und hinten, kostet 34 Energie, zu
  Beginn unverwundbar. Energie lädt sich langsam auf (blauer Balken, die
  weiße Markierung zeigt die Kosten). Auch als Combo-Abbruch nutzbar.
- **Greifen:** In einen Gegner hineinlaufen, der steht oder taumelt. Angriff =
  Knie-Stoß (nach 3 Stößen automatisch Wurf), Angriff + vorwärts/rückwärts =
  Wurf in diese Richtung. Geworfene Gegner treffen andere Gegner. Nach 2
  Sekunden reißt sich der Gegner los.
- **Super-Leiste (gelb):** füllt sich durch eigene Treffer (um den Schaden),
  Paraden (+20), erlittene Treffer (halber Schaden) und einen zu Ende
  gespielten Spott (+15). Voll: **Super „Expresslieferung“** mit Spezial +
  Sprung, ein unverwundbarer Sturmlauf, der Gegner mitreißt, und eine
  Druckwelle zum Schluss.
- **Spott / Koop-Taste:** allein ein Spott (verwundbar, füllt die Leiste).
  Neben einem Mitspieler:
  - drücken beide (innerhalb von 20 Frames): **High-Five**, die Energie wird
    gleichmäßig geteilt;
  - steht er normal da: **Teamwurf**, du hebst ihn hoch, Angriff wirft ihn in
    die Gegner (er landet unverletzt auf den Füßen, Sprung = abspringen);
  - liegt er am Boden („HILFE!“): **Wiederbeleben**, er steht mit halber
    Energie auf.
- Wer im Koop keine Energie mehr hat, bleibt liegen, bis ihm jemand hilft.
  Liegen alle, stehen alle wieder auf (noch kein Game Over).

### Helden

| Held | Stil | Spezial | Spezial + oben (Stufe 3) | Super |
|------|------|---------|--------------------------|-------|
| **Oma Hilde**, 82 | schnell, 4er-Handtaschen-Combo, **Stricknadel-Konter** automatisch nach jeder Parade | Elektromobil-Ramme | Handtaschen-Propeller | „Kaffeefahrt“: Zickzack-Raserei, dann Heizdecken |
| **Bruno**, 47 | langsam und schwer, **greift aus der Distanz**, leichte Treffer unterbrechen seine Schläge nicht, Riesenschwung als Wurf | Bodenstampfer | Zirkus-Katapult | „Die Arie“: trifft alles im Bild |
| **Dex**, 79 | Allrounder, Kick-Combos mit Reichweite | Wheelie-Dash | Paket-Frisbee (Geschoss) | „Same-Day-Delivery“: Zickzack durch alle Gegner |

Held wählen in der Heldenauswahl mit oben/unten. Die alte Testfigur
(`test_hero.tres`) gibt es nur noch für die Tests. Neue Felder dafür:
`FighterData.parry_counter`, `attack_armor`, `grab_reach`, `tagline` und
`AttackData.move_zigzag`.

### Gegner

- **Packer:** Grund-Gegner in Gruppen, langsamer, angekündigter Schlag.
- **Kundenservice-Bot (ab Welle 2):** blockt Treffer von vorne mit dem Schild
  („Ihr Anruf ist uns wichtig!“) und dreht sich nur langsam um. Knacken: von
  hinten treffen, greifen, parieren (taumelnd blockt er nicht) oder Spezial,
  Super und Würfe (die durchbrechen den Schild).

- **Lieferdrohne (ab Welle 3):** schwebt über Kopfhöhe und wirft Pakete.
  Schläge am Boden erreichen sie nicht: Sprungtritt, Super oder das Paket mit
  einem Schlag **zurück an den Absender** schicken. Getroffen stürzt sie ab und
  steigt danach wieder auf.
- **Upselling-Verkäufer (ab Welle 4):** bleibt auf Abstand, flieht vor
  Spielern und verpasst Kollegen ein **Premium-Upgrade** (goldener Rahmen):
  50 % mehr Schaden und Panzerung gegen leichte Treffer (Jabs unterbrechen
  nicht mehr, Finisher, Spezial und Würfe schon). Zuerst ausschalten! Ein
  Treffer während des Anpreisens bricht das Upgrade ab.

### Boss: Fritz Gabelmann, Lagerleiter (Welle 5)

Drei Phasen, jeweils eine eigene `FighterData` (Wechsel bei 2/3 und 1/3 der
Lebensleiste, kurz unverwundbar, Leiste unten mit Phasen-Markierungen):

1. **Gabelstapler:** rammt quer durchs Bild, wenn man auf seiner Höhe steht
   (rechtzeitig in die Tiefe ausweichen), wirft auf kurze Distanz Paletten.
   Schwer: nicht greifbar, wird nicht umgeworfen, blockt vorne („VON
   HINTEN!“). Funken an den Gabeln kündigen die Ramme an; danach steht er
   gut 40 Frames still und ist von der Seite verwundbar.
2. **Hochregal:** fährt hoch an den Bildrand, lässt Kisten genau über einem
   Spieler fallen (roter Ring am Landepunkt, oder die Kiste zu ihm zurückschlagen)
   und ruft alle neun Sekunden Packer zur Verstärkung. Nach sechs Kisten ohne
   Treffer macht er „KAFFEEPAUSE!“: fünf Sekunden unten am Boden, angreifbar.
3. **Zu Fuß:** Stapler kaputt, Fritz kämpft mit dem Klemmbrett-Combo. Jetzt
   lässt er sich auch greifen und werfen. In Rage nimmt er nur 60 % Schaden,
   leichte Treffer unterbrechen ihn nicht, und wer Abstand hält, wird mit
   einem „WUTANFALL!“ quer durchs Bild überrannt.

Besiegt: „PUDDING GERETTET!“. Die Boss-Logik liegt in `boss_brain.gd`.

### Level: Mega-Verteilzentrum

Fünf Abschnitte (`data/levels/distribution_center.tres`). Man läuft nach
rechts („LOS ▶“), bis die Kamera die Arena am Ende des Abschnitts erreicht.
Dort bleibt sie stehen, bis alle Wellen besiegt sind. Zurück scrollt sie nie.

1. **Laderampe:** nur Packer, zum Warmwerden.
2. **Förderband-Halle:** Das Band trägt alle mit, die darauf stehen. Liegende
   Gegner, die es an den linken Bildrand trägt, gehen **ab in den Versand**
   (sofort K.o.). Würfe aufs Band werden gezählt (für spätere Lieferaufträge).
3. **Sortieranlage:** Zwei Greifarme zielen auf zufällige Figuren, Spieler wie
   Gegner. Rote Markierung am Boden, dann packt der Arm zu: rechtzeitig weg
   oder Gegner hineinlocken.
4. **Lastenaufzug:** Gegner springen von oben ins Bild.
5. **Verladehof:** Bosskampf gegen Fritz Gabelmann.

Abschnitte und Wellen sind Daten (`LevelData`, `SectionData`, `WaveData`), neue
Level brauchen keinen Code. Das alte Endlos-Wellen-System gibt es weiter
(`waves_enabled`), die Tests nutzen es.

### Leben und Game over

Jeder Spieler hat 3 Leben (Herzen unter der Leiste). Wer ohne Energie
zu Boden geht, während ein Mitspieler steht, wartet auf Wiederbelebung und
verliert kein Leben. Liegen alle, steht jeder mit einem übrigen Leben wieder
auf (kurz unverwundbar), wer keins mehr hat, ist raus. Ist niemand mehr übrig:
**Lieferung gescheitert**. Weitermachen gibt allen wieder 3 Leben, halbiert
aber das Trinkgeld des Levels; alternativ Neu starten oder Zum Titel.

### Schwierigkeit nach Spielerzahl

- **Solo:** 20 % weniger Schaden und höchstens 3 Gegner je Welle.
- **Koop:** Gegner haben je weiterem Spieler 40 % mehr Lebensenergie,
  Fritz 60 % (`World.ENEMY_HP_PER_PLAYER`, `BOSS_HP_PER_PLAYER`).
- Gegner suchen sich Angriffs- und Warteplätze immer im Bild; ist neben dem
  Helden am Rand kein Platz, gehen sie auf die andere Seite.

### Fortschritt: Erfahrung, Stufen, Trinkgeld

- **Erfahrung** pro Level: K.o. 10, Parade 15, Bandwurf/Versand je 5, Stilpunkte
  (jeder Treffer zählt so viel wie die laufende Combo, max. 20) / 10, dazu 40
  je erledigtem Lieferauftrag.
- **Stufen** pro Held (Slice: 1 bis 4, ab 400/1200/2600 Erfahrung; ein Solo-Durchgang bringt etwa 600-800): Stufe 2
  +20 Lebensenergie, Stufe 3 **Paketschleuder** (Spezial + oben), Stufe 4
  zweites Segment der Super-Leiste. Als Daten in `FighterData.level_ups`.
- **Trinkgeld:** 2 pro K.o., 50 für den Boss, Extra für **Lieferaufträge**
  (ein Abschnitt ohne Schaden, 20er-Combo, 5 Gegner aufs Förderband). Zu
  Levelbeginn stehen sie einige Sekunden groß oben im Bild.
- Damit kauft man **Kostüme** (2 pro Held) und den Modifikator
  **Zerbrechliche Ware** (jeder Treffer tödlich, Boss nimmt dreifachen
  Schaden). Kaufen im **Laden** im Titelmenü.
- Combo-Zähler mit Wertung D bis S, Ergebnisbildschirm am Levelende.
- Feindliche Geschosse (Kisten, Pakete, Paletten) zeigen ihren Landepunkt
  mit einem blinkenden roten Ring (`Projectile.predict_landing`). Effekt-Texte,
  die gleichzeitig entstehen, stapeln sich statt sich zu überdecken.
- Gespeichert wird in `user://progress.cfg` (`src/meta/progress.gd`). Der
  Fortschritt baut vor dem Level nur die `FighterData`, die Simulation bleibt
  deterministisch.

Gegner unterscheiden sich nur über Daten (`FighterData`: `front_guard`,
`hover_height`, `ai_role`, `ai_strike_range`, `ai_turn_delay`; Geschosse über die
`projectile_*`-Felder in `AttackData`), die KI in `enemy_brain.gd` ist dieselbe.

Debug-Tasten: **F1** Hitboxen/Hurtboxen und Tiefenbänder, **F2** Pause,
**F3** ein Frame weiter, **F5** Neustart, **F6** Boss sofort holen.

## Spielbarer Build

Nach jedem Merge auf `main` baut `.github/workflows/build.yml` Windows- und
Linux-Versionen (ein Programm, Daten eingebettet) und legt sie im Release
**spieltest** ab: Repo-Seite → Releases → „Spieltest-Build“. Die ZIPs
enthalten `LIESMICH.txt` mit Steuerung. Lokal geht es mit installierten
Export-Vorlagen (Godot 4.8) so:

```sh
godot --headless --path . --export-release "Windows" build/windows/FistClassDelivery.exe
godot --headless --path . --export-release "Linux" build/linux/FistClassDelivery.x86_64
```

`tests/` und `tools/` landen nicht im Build. macOS fehlt noch (braucht
Signierung/Notarisierung, kommt mit der Steam-Vorbereitung).

## Pixel-Art

Alle Helden, Gegner und Boss Fritz Gabelmann haben echte Sprite-Sheets. Regeln aus dem Design-Dokument: 640x360, Figuren 80-96 px hoch,
höchstens 24 Farben pro Figur, farbiger dunkler Umriss, Licht von oben links,
Kostüme per Paletten-Tausch.

```sh
python3 tools/sprites/make_hilde.py      # braucht Pillow
python3 tools/sprites/make_bruno.py
python3 tools/sprites/make_dex.py
python3 tools/sprites/make_enemies.py    # Packer, Verkäufer, Bot, Drohne
python3 tools/sprites/make_fritz.py      # drei Sheets, eins pro Bossphase
godot --headless --path . --script res://tools/generate_data.gd
```

- `tools/sprites/make_hilde.py` zeichnet Hilde aus Körperteilen und Posen
  (96x96 pro Bild, Fußpunkt 48/92) und schreibt `assets/sprites/hilde.png`
  sowie `hilde.json` (Animationstabelle, Kostümfarben).
- `tools/sprites/make_bruno.py` macht dasselbe für Bruno, den Zirkusgorilla
  (128x128, Fußpunkt 64/124, Senffarbene Strickjacke als Kostümfarbe, eigene
  Animationen für Stampfer, Katapult, Arie, Umarmung und Riesenschwung).
- `tools/sprites/make_dex.py`: Dex, Fahrradkurier mit Kappe, Schnurrbart und
  Kuriertasche (112x112, Fußpunkt 56/108, Kurierjacke als Kostümfarbe). Tritte
  statt Schläge, Wheelie-Dash und Same-Day-Super auf dem Rennrad,
  Paket-Frisbee und „Unterschrift hier!“.
- `tools/sprites/make_enemies.py`: die ZACK!-Leute, alle mit Konzern-Rot als
  Erkennungsfarbe. Packer (Warnweste, Kappe, Bart), Upselling-Verkäufer
  (Anzug, Headset, Tablet, Sprechblase mit %), Kundenservice-Bot
  (Bildschirmgesicht mit Warteschleifen-Note, Schild, eigene Block-Animation)
  und Lieferdrohne (drehende Rotoren, Paket in der Klaue).
- `tools/sprites/make_fritz.py`: Fritz Gabelmann (Halbglatze, Riesen-Schnurrbart,
  Weste als Kostümfarbe, ZACK!-Krawatte) mit einem Sheet pro Phase:
  `fritz_forklift` (144x144, Gabelstapler mit Rammen und Palettenwurf),
  `fritz_shelf` (oben im Hochregal, eigene Animation `break` für die
  Kaffeepause; das Regal selbst zeichnet `FighterView`) und `fritz_foot`
  (Klemmbrett-Combo und Wutanfall `rage`). Beim Phasenwechsel tauscht
  `FighterView` das Sheet.
- `tools/sprites/pixel_kit.py` enthält das Gemeinsame: Teile-Leinwand mit
  Schattierung und Umriss, Gelenke, liegende Posen und das Schreiben von
  Sheet und JSON. Neue Figuren brauchen nur Materialien, Zeichenfunktion und
  Posen.
- **Zwischenbilder:** `write_sheet` ergänzt aus den Posen (`lerp_pose`)
  automatisch Bilder: Angriffe mit drei Posen werden zu fünf (Ausholen,
  Schwung, Treffer, Nachschwung, Erholung), der Sprung bekommt einen
  Scheitelpunkt, Ausweichen Ein- und Ausgang, die Landung ein Abfedern.
- **Silhouetten:** Vor dem Umriss werden Kerben gefüllt und lose Einzelpixel
  entfernt; Teile vor gleichfarbigen Teilen (Arm vor der Jacke) bekommen
  ringsum eine dunkle Kante.
- `generate_data.gd` macht daraus `data/sprites/hilde_sprite.tres`
  (`SpriteSheetData`) und legt fest, welcher Angriff welche Animation nutzt.
- `SpriteSheetData.frame_for(fighter)` wählt das Bild aus dem Zustand der
  Simulation (Angriffe mit fünf Bildern: Ausholen bis 2/3 des Anlaufs,
  Schwung, Treffer, Nachschwung, Erholung; drei Bilder gehen weiterhin). `FighterView` zeigt es als
  `Sprite2D`; `src/game/shaders/palette_swap.gdshader` tauscht die drei
  Strickjacken-Töne gegen die Kostümfarbe und lässt die Figur bei Treffern
  aufblitzen.
- Später kann ein von Hand gezeichnetes Sheet (z. B. aus Aseprite) dieselbe
  JSON-Tabelle nutzen, der Rest bleibt gleich.

## Sound

Alles Platzhalter im Chiptune-Stil, berechnet aus Wellenformen (keine fremden
Samples): 29 Effekte, drei Musikschleifen (Menü, Level, Boss) und
Brabbel-Stimmen für Hilde, Bruno, Dex, Fritz und Schwester Gerda.

```sh
python3 tools/sounds/make_sounds.py      # braucht numpy
```

- Schreibt `assets/sounds/<name>.wav`. Echte Sounds können die Dateien später
  unter denselben Namen ersetzen.
- `src/game/game_audio.gd` hört nur zu: Ereignisse der Simulation (Treffer,
  Parade, K.o., Trinkgeld, Boss ...) und Zustandswechsel der Figuren (Sprung,
  Schlag, Landung, Ausweichen) werden zu Sounds. Die Simulation bleibt
  unberührt. Musik wechselt je nach Bildschirm und Boss.
- **Abmischung:** Der Generator normiert jeden Effekt auf eine Ziel-Lautheit
  (`LOUDNESS` in `make_sounds.py`): Treffer und K.o. vorne, Schwung, Sprung,
  Landung und Menü-Klicks leise. Im Spiel: Busse `Music`, `SFX` und `Voice`;
  die Musik weicht lauten Effekten aus (Kompressor mit Sidechain auf `SFX`),
  auf `Master` sitzt ein Limiter. Höchstens zwei gleiche Effekte gleichzeitig,
  bei vollen Stimmen verdrängen wichtige Effekte (K.o., Super) unwichtige.
  Musikwechsel werden übergeblendet.
- **Stimmen:** Drei Silben je Figur (`voice_<wer>_0..2`, Formant-Synthese),
  `GameAudio.say()` reiht sie in wechselnder Tonhöhe aneinander, Fragen und
  Ausrufe gehen am Ende hoch. Zwischenszenen und Sprechblasen sprechen so.
- **Heldensprüche:** `Story.HERO_LINES` je Held und Anlass (Levelstart, K.o.,
  Super, wenig Leben, wiederbelebt, Pudding, Rollator, Teamtreffer, Leben
  verloren, Boss, Sieg). Abstand mindestens 200 Ticks, je Held 540; häufige
  Anlässe nur ab und zu. Abschaltbar in den Optionen.
- Lautstärken für Musik, Effekte und Stimmen in den Optionen (gespeichert).

## Laden und Hausverbesserungen

Der Laden hat drei Seiten: **Kostüme** (vier je Held, Paletten-Tausch),
**Haus Abendrot** (Freischaltbaum) und **Extras** (Modifikatoren). Der
Freischaltbaum (`Progress.UPGRADES`) hat drei Zweige mit je drei Stufen,
jede Stufe braucht die vorige:

| Pflege | Werkstatt | Kiosk |
|---|---|---|
| Stützstrümpfe: +15 Energie (60) | Geölte Gelenke: Energie ¼ schneller (80) | Sparschwein: +20 % Trinkgeld (100) |
| Notfallpudding: ein Pudding mehr je Abschnitt (140) | Panzertape: Gegenstände +3 Schläge (140) | Fundbüro: Pakete +15 % (140) |
| Zweite Luft: +1 Leben (260) | Turbo-Hörgerät: Super-Leiste +25 % (260) | Stammkundschaft: Start mit halber Super-Leiste (260) |

Wirkung: `Progress.build_hero` (Energie, Energie-Aufladung) und
`Progress.apply_upgrades(world)` vor dem Level (Leben, Pudding, Gegenstände,
Super-Leiste, Pakete); das Sparschwein greift bei der Abrechnung.

## Story

`src/game/story.gd` enthält alle Texte (Deutsch als Schlüssel, Englisch in
`I18n`): die Zwischenszene vor dem Level im Gemeinschaftsraum von Haus
Abendrot (Schwester Gerda verkündet: kein Pudding), die Abschluss-Szene nach
Fritz (Verladehof, dann Pudding für alle und ein Ausblick) und Fritz' Sprüche
im Bosskampf (Auftritt, Phasenwechsel, Kaffeepause, Wutanfall, wenn er trifft
oder getroffen wird, kurz vor Schluss). `CutsceneView` zeigt Szenen mit
Hintergrund, Porträt aus dem Sprite-Sheet und Schreibmaschinen-Text; Angriff
blättert, Esc/Start überspringt. Neu starten zeigt die Intro-Szene nicht
noch einmal.

## Gegenstände und Teamtreffer

- **Gegenstände** (`ItemData`, `Item`, Daten in `data/items/`): Angriff hebt
  auf, solange man darauf steht. Rollator (Rammen + Überkopf-Schlag, bricht
  Fritz' Gabel-Block, hält 6 Schläge), Eilpaket (kurzer Schlag, hält 3) und
  Pudding (heilt sofort 40). Spezial wirft den Gegenstand als Geschoss. Wer
  getroffen wird, lässt ihn fallen. Abschnitte legen Gegenstände in die Arena
  (`SectionData.items`), Packer lassen zu 20 % ein Eilpaket fallen.
- **Doppelpack:** Trifft ein zweiter Held dasselbe Ziel innerhalb von 20 Ticks
  nach dem ersten, gibt es halben Zusatzschaden und Super-Leiste für beide
  (Abklingzeit 30 Ticks je Ziel, zählt als XP).
- **Jonglage:** Meldung bei 3, 5, 8, 12 und 20 Treffern in der Luft; die
  längste Jonglage steht in der Statistik.

## Treffer-Feedback

Reine Darstellung in `EffectsView` und `main.gd`, die Simulation bleibt
deterministisch. Treffer-Ereignisse tragen Schaden, Richtung, K.o. und ob der
Schlag schwer war. Daraus werden: Funken und Splitter in Schlagrichtung
(prallen am Boden ab), Tempolinien bei schweren Schlägen, Schadenszahlen
(schnelle Folgetreffer auf dasselbe Ziel werden addiert, Treffer auf Helden
rot), Kamera-Rückstoß in Schlagrichtung plus Wackeln, Zittern des Ziels im
Hitstop, Staubwolken beim Aufschlagen und beim K.o. Styroporflocken mit einem
kurzen Standbild (4 Frames, bei Fritz 8).

## Probelauf mit Bots

```sh
godot --headless --path . --script res://tools/playtest/run_playtest.gd
godot --headless --path . --script res://tools/playtest/run_playtest.gd -- 0 v   # nur Hilde, mit Boss-Verlauf
godot --headless --path . --script res://tools/playtest/run_playtest.gd -- 1 x 10  # Bruno, 10 Seeds
```

`PlaytestBot` (tools/playtest/playtest_bot.gd) spielt einen Helden wie ein
durchschnittlicher Mensch: läuft zum nächsten Gegner, haut Combos, nutzt Spezial
und Super, weicht aus, geht Schilden und dem Stapler aus dem Weg, schlägt Kisten
zurück und belebt Mitspieler. Der Probelauf spielt das Verteilzentrum mit
mehreren Helden-Kombinationen und Seeds durch und meldet Dauer je Abschnitt,
Bossphasen, verlorene Leben, Game over, K.o.s, Combos und wer am meisten
trifft (auch als JSON). Er läuft in der CI mit, damit Abstürze auffallen.

## Tests

```sh
godot --headless --import --path .
godot --headless --path . --script res://tests/run_tests.gd
```

Die Tests laufen auch automatisch bei jedem Pull Request (GitHub Actions).

## Aufbau

```
src/sim/    Simulation: deterministisch, ohne Nodes und ohne Godot-Physik
  world.gd          Ein tick() = 1/60 s. Treffer, Kamera, Gegnerwellen, Prüfsumme
  fighter.gd        Figur: Zustände, Bewegung (x, Tiefe y, Höhe h), Combo, Puffer
  enemy_brain.gd    Gegner-KI, drückt dieselben "Tasten" wie ein Spieler
  boss_brain.gd     Boss-KI (erbt von EnemyBrain): Phasen, Verstärkung
  attack_tokens.gd  Begrenzt gleichzeitige Angreifer (1 + Spielerzahl)
  attack_data.gd, hitbox_data.gd, fighter_data.gd   Resources für den Inspector
  input_bits.gd     Eingabe eines Ticks als Bitmaske
  projectile.gd     Geschosse (Pakete), zurückschlagbar
  level_data.gd, section_data.gd, wave_data.gd   Level als Daten
  grab_arm.gd       Greifarm der Sortieranlage
  det_rng.gd        Deterministischer Zufall (xorshift32)
src/meta/   Fortschritt (Erfahrung, Trinkgeld, Kostüme), gespeichert als ConfigFile
src/game/   Darstellung und Geräte: Szene, Eingabe, Sprites und Platzhalter, HUD,
            Menüs (menus.gd, lobby_view.gd), Texte DE/EN (i18n.gd). Neue Texte:
            tr("Deutscher Text") und englische Fassung in i18n.gd, ein Test
            prüft, dass keine fehlt.
data/       Angriffe, Figuren und Sprite-Tabellen als .tres (im Inspector bearbeiten)
assets/     Sprite-Sheets
tests/      Headless-Tests
tools/      generate_data.gd hat die Start-Daten erzeugt (überschreibt sie!),
            sprites/ erzeugt die Pixel-Art
```

### Regeln der Simulation

- **Festkomma:** Positionen und Geschwindigkeiten sind Ganzzahlen, 256 Subpixel
  = 1 Pixel. Float-Werte aus Resources werden einmal gerundet. So rechnet jeder
  Rechner exakt gleich; die Prüfsumme `World.checksum()` macht das testbar.
- **Nur InputBits rein:** Die Simulation kennt keine Geräte. Gleicher Seed und
  gleiche Eingaben ergeben denselben Verlauf (Grundlage für Replays und
  Rollback-Netcode).
- **Tiefenband:** Ein Treffer zählt nur, wenn sich Hitbox und Hurtbox in x und
  Höhe überlappen und der Tiefenabstand höchstens `hitbox.depth +
  body_depth` beträgt.
- **Hitstop:** Angreifer und Ziel frieren `hitstop` Frames ein. Der
  Eingabepuffer altert dabei nicht, gedrückte Tasten gehen also nicht verloren.
- **Eingabepuffer:** Angriff und Sprung bleiben 8 Frames gespeichert. Die
  nächste Combo-Stufe startet ab `cancel_start` des laufenden Angriffs.
- **Zeitlupe:** Nach einer Parade wird 36 Ticks lang nur jeder zweite Tick
  simuliert. Eingaben werden trotzdem jeden Tick gepuffert.
- **Luft-Combos:** Jeder Treffer in der Luft erhöht die Fallgeschwindigkeit
  um 15 %, damit es keine Endlos-Combos gibt.

### Neuen Angriff anlegen

1. Im Dateisystem-Dock `data/attacks/` einen Angriff duplizieren.
2. Frames, Hitboxen (Frame-Bereich, Position, Größe, Tiefe), Schaden, Hitstun,
   Hitstop und Rückstoß im Inspector einstellen.
3. Bei einem bestehenden Angriff unter *Combo* als `next`, `next_up`,
   `next_down` oder `next_forward` eintragen, oder in einer FighterData als
   `combo_start`/`air_attack`.
