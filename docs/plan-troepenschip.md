# Het troepenschip (versie 3)

> **Gebouwd in versie 3.** Dit plan blijft staan als achtergrond. Wat anders werd dan gepland:
> de oversteek duurt 45 tot 70 seconden, een schip vertrekt met minstens 2 soldaten (dat is meteen je lokvogel),
> een schip dat terugkeert kan sneller en gratis opnieuw vertrekken, en een planeet zet na elke raid meer wachters in.
> De juiste getallen staan in `RAID` in `scripts/balance.gd`.

Een groot, duur en traag schip vol soldaten. Landt het, dan is dat een ramp voor de
vijand. Daarom is het onderweg het belangrijkste doelwit van het hele spel.

Alle getallen hieronder zijn een eerste voorstel. Ze worden bijgesteld met de simulatie.

## 1. Vrijspelen en bouwen

- Nieuw gebouw: **Launch Pad**. Te bouwen vanaf Weapons-onderzoek tier 3 en met minstens
  één Military Base.
- Op de Launch Pad bouw je het schip zelf. Dat kost veel ore en energie en duurt enkele
  minuten. Iedereen kan zien dat het in aanbouw is, dus de vijand kan de Launch Pad
  beschieten voor het schip klaar is.
- Eén schip tegelijk per planeet.

## 2. Inladen

- Je kiest met een schuif hoeveel soldaten meegaan.
- Soldaten aan boord bedienen je kanonnen niet meer. Veel soldaten meesturen betekent dus
  een sterke landing, maar een zwakkere verdediging thuis.
- Je kiest de landingsplaats door op de vijandelijke planeet te tikken.

## 3. De oversteek

- Het schip vliegt traag: ongeveer 60 tot 90 seconden, zichtbaar voor iedereen.
- Het heeft een eigen health bar. Hoe meer schade, hoe minder soldaten er levend aankomen.
- Kapot onderweg: alles aan boord is verloren.

| Wie | Keuze | Wat het kost |
|---|---|---|
| Verdediger | Wapens op het schip richten | De planeet van de aanvaller krijgt rust |
| Verdediger | Op de planeet blijven vuren | Het schip komt misschien door |
| Aanvaller | Meevuren als afleiding | Kost energie die je ook voor schilden nodig hebt |
| Aanvaller | Leeg schip als lokvogel | Duur, maar trekt al het vuur weg |

Lasers raken het schip gemakkelijker, kanonnen doen meer schade.

## 4. De grondoorlog

- De soldaten stappen uit en trekken naar het dichtstbijzijnde gebouw. Ze schieten op
  soldaten van de verdediger en daarna op gebouwen.
- De verdediger zet zijn eigen soldaten in. Een Military Base dicht bij de landingsplaats
  helpt, dus de plaats van je bases wordt belangrijk.
- Schildkoepels houden schoten tegen, maar geen soldaten.

### De raid

- Voor het vertrek kies je de opdracht:
  - **Sabotage**: één gebouw naar keuze uitschakelen. Het moet daarna hersteld worden.
  - **Steal ore**: zoveel ore meenemen als de soldaten kunnen dragen.
- Is de opdracht klaar, dan lopen de soldaten terug naar het schip en vliegen ze naar huis.
  Wie overleeft, is weer beschikbaar. Gestolen ore telt pas als het schip thuis landt.
- De verdediger kan ook het vertrekkende schip nog neerschieten.

## 5. Omgekeerd

- Vijanden sturen ook schepen naar jou en naar elkaar. Lotte waarschuwt je zodra er een
  vertrekt.
- Moeilijkere tegenstanders kiezen zelf wanneer ze op een schip richten.

## 6. Volgorde van bouwen

1. Launch Pad en schip bouwen, met inladen
2. De vlucht, met health bar en richten op het schip
3. De landing en het gevecht op de grond
4. Vijanden die schepen sturen en neerschieten
5. Geluid, animatie en balans

## Beslist

- Overlevende soldaten keren terug.
- Planeten veroveren kan niet: twee planeten tegelijk beheren is te complex, en wie voorstaat wordt dan alleen maar sterker.
  De raid komt in de plaats.
