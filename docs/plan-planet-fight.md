# Overdracht: Planet Fight

Dit document is geschreven voor wie in een nieuwe repository aan **Planet Fight** begint. Het vat samen
wat het idee is, wat er al bestaat en wat er bij Planet War geleerd is.

## Twee spellen

| | Planet War (deze repository) | Planet Fight (nieuwe repository) |
|---|---|---|
| Gevoel | Clash of Clans: lang, strategisch | Clash Royale: kort, snel, meteen actie |
| Duur van een match | een half uur tot 2 à 3 uur | enkele minuten, **maximaal 10** |
| Tempo | pauzeren, vertragen, versnellen, morgen verder spelen | één spelletje tussendoor |
| Diepgang | 12 gebouwen, 180 upgrades, onderzoek, klusjesmannen | weinig keuzes, elk meteen voelbaar |

Beide spellen vertellen hetzelfde: realiteiten botsen op elkaar en maar één planeet overleeft.
Planet Fight krijgt een eigen repository; aan Planet War verandert daarvoor niets.

## Vertrekpunt

De allereerste versie van Planet War had al het snelle gevoel. Ze staat in de geschiedenis van deze repository:
[commit `8b3570e`](https://github.com/Pieterrvds/planetwar/tree/8b3570e).
De commit erna, `7b28298`, voegt `.github/workflows/pages.yml` toe: die test het spel en zet het online bij elke push naar `main`.

```bash
git clone https://github.com/Pieterrvds/planetwar.git
git -C planetwar archive 7b28298 | tar -x -C <map-van-planet-fight>
```

Wat erin zit:

- één speler tegen één bot, staand scherm, aanraking: vegen om te draaien, knijpen om te zoomen;
- drie gebouwen: House (40 erts, 3 mensen extra), Solar (30 erts, 1 energie per seconde), Cannon (60 erts, 8 energie per schot, 8 seconden laden);
- mannetjes die zelf naar een bouwplaats lopen en bouwen, en anders erts delven;
- een FIRE-knop die met alle geladen kanonnen schiet; planeten met 100 leven en echte kraters;
- alle getallen op één plaats, `scripts/balance.gd`, en tests die zonder scherm hele matchen spelen.

## Wat de maker belangrijk vindt

- Eerst voor de gsm, staand, met grote knoppen.
- Alleen spelen tegen bots blijft altijd mogelijk. Daarnaast komt er samen spelen met een code: zie [plan-multiplayer.md](plan-multiplayer.md).
  Hou daar van bij het begin rekening mee: laat elke actie van een speler als een losse opdracht binnenkomen.
- Realistisch maar helder en kleurrijk: niet te kinderachtig en zeker niet te donker.
- Ronde, gedetailleerde mannetjes, geen hoekige blokjes. Ze mogen grappige geluidjes maken.
- Verschillen moeten groot en zichtbaar zijn: een verbeterd gebouw heeft een andere vorm en kleur.
- Uitgewerkte raketten met een goed geluid, kraters die passen bij de kracht van de inslag, trillen waar het kan.
- Nooit te veel geluiden tegelijk.
- Elke match moet als een andere wereld aanvoelen.
- Geen kopie van bestaande spellen of films: eigen namen en eigen beelden. Clash Royale is enkel een vergelijking voor het tempo.
- Eerst een voorstel, dan pas bouwen. Uitleg in het Nederlands, tekst in het spel in het Engels.

## Ideeën om mee te beginnen (nog niets beslist)

- Energie die vanzelf volloopt, zodat je om de paar seconden een keuze maakt.
- Voor de match een klein aantal gebouwen en wapens kiezen, in plaats van alles te kunnen bouwen.
- Meteen strijd, met een laatste minuut waarin alles dubbel zo snel gaat; daarna beslist wie de meeste schade deed.
- Zelf mikken: slepen naar een plek op de vijandelijke planeet.
- Eén groot moment per match, zoals een breuk in de realiteit of een superwapen.
- Een beloning of nieuwe planeet na elke gewonnen match.

## Wat je uit Planet War kan overnemen

De nieuwste code staat op `main`. Bruikbaar in een snel spel:

- `scripts/model_kit.gd`, `weapon_models.gd`, `building_models.gd`, `models.gd`: gebouwen, raketten en mannetjes, volledig in code gemaakt;
- `scripts/reality.gd`, `planet_terrain.gd` en `shaders/`: planeten, lucht en ruimte;
- `scripts/sound.gd` en `tools/make_sounds.py`: zelfgemaakte geluiden en een grens op het aantal tegelijk;
- `scripts/lotte.gd`: Lotte, de wetenschapster die de speler waarschuwt.

## Technische lessen

- Godot 4.7, GDScript, Compatibility-renderer, 720 × 1280. De webversie werkt zonder threads, anders weigert GitHub Pages ze.
- Trillen werkt niet in de browser van een iPhone, wel op Android.
- Houd de spelregels los van het beeld. Dan spelen tests in seconden hele matchen en zie je of een moeilijkheid eerlijk is.
- Het beeld bestaat grotendeels uit driehoeken van verre gebouwen en hun schaduwen: zet schaduwen op verre planeten uit.
- Maak na elke stap een schermbeeld en bekijk het; veel fouten zie je enkel zo.
- De lettertypes in `fonts/` hebben een open licentie; neem het licentiebestand mee.
