# Plan: samen spelen met een code

Geldt voor Planet War en voor Planet Fight. Alleen spelen tegen bots blijft in beide spellen bestaan zoals nu.
Dit is een ruwe lijn; er is nog niets van gebouwd.

## Voor de spelers

- Op het startscherm staan twee keuzes: **SINGLE PLAYER** en **PLAY WITH A FRIEND**.
- Eén speler maakt een match, kiest de vorm en krijgt een korte code. De anderen geven die in.
- Met een code hoeven de spelers niet op dezelfde wifi te zitten.
- Pauze en snelheid gelden voor alle spelers samen.
- Valt de verbinding weg, dan neemt een bot het even over tot de speler terug is.

## Drie vormen

| Vorm | Spelers | Hoe |
|---|---|---|
| **Samen één planeet** | 2 of 3 | Twee spelers delen één planeet, met samen één voorraad. De tegenstander is een derde speler of een bot |
| **Ieder een planeet** | 2 of 3 | Iedereen tegen iedereen. Lege plaatsen worden door bots gespeeld |
| **Team tegen bots** | 2 | Twee spelers met elk een planeet, samen tegen twee botplaneten |

Wat daarvoor nog moet veranderen in de regels:

- een match kent nu één speler en twee vijanden; dat worden planeten met een **team** en een lijst **spelers** per planeet;
- vier planeten tegelijk (team tegen bots) is één meer dan nu: nameten op de gsm;
- teamgenoten kunnen elkaar niet raken, en winnen als de laatste vijandelijke planeet valt.

Nog te kiezen: verdelen twee spelers op één planeet de taken (één bouwt, één vuurt), of mag iedereen alles?
Voorstel: iedereen mag alles, en je ziet met een kleurtje wat de ander aan het doen is.

## Technisch

- De website zelf (GitHub Pages) kan twee gsm's niet met elkaar verbinden. Er is een klein dienstje nodig dat de code
  bijhoudt en de spelers bij elkaar brengt. Dat kiest en betaalt de eigenaar van het spel; er bestaan gratis formules.
- Eén toestel rekent de match uit, het andere stuurt enkel opdrachten: bouwen, upgraden, mikken, vuren.
  De regels staan al los van het beeld (`War`, `Planet`, `Building`), dus een opdracht kan van een vinger, een bot of een andere speler komen.
- De toestand die nu bewaard wordt om morgen verder te spelen, is ook wat de tweede speler krijgt bij het begin of na een onderbreking.

## Volgorde

1. Begin met "ieder een planeet" voor twee spelers. De andere vormen bouwen daarop verder.
2. Planet Fight eerst als proef is het eenvoudigst: korte matchen en minder om door te sturen.
3. Daarna dezelfde aanpak in Planet War, met bewaren en verder spelen voor twee.
