# Plan: samen spelen met een code

Geldt voor Planet War en voor Planet Fight. Alleen spelen tegen bots blijft in beide spellen bestaan zoals nu.
Dit is een ruwe lijn; er is nog niets van gebouwd.

## Voor de spelers

- Op het startscherm staan twee keuzes: **SINGLE PLAYER** en **PLAY WITH A FRIEND**.
- Eén speler maakt een match en krijgt een korte code. De ander geeft die in en is de vijandelijke planeet.
- Met een code hoeven de spelers niet op dezelfde wifi te zitten.
- In Planet War kan de derde planeet een bot blijven. Pauze en snelheid gelden dan voor beide spelers samen.
- Valt de verbinding weg, dan neemt een bot het even over tot de speler terug is.

## Technisch

- De website zelf (GitHub Pages) kan twee gsm's niet met elkaar verbinden. Er is een klein dienstje nodig dat de code
  bijhoudt en de spelers bij elkaar brengt. Dat kiest en betaalt de eigenaar van het spel; er bestaan gratis formules.
- Eén toestel rekent de match uit, het andere stuurt enkel opdrachten: bouwen, upgraden, mikken, vuren.
  De regels staan al los van het beeld (`War`, `Planet`, `Building`), dus een opdracht kan van een vinger, een bot of een andere speler komen.
- De toestand die nu bewaard wordt om morgen verder te spelen, is ook wat de tweede speler krijgt bij het begin of na een onderbreking.

## Volgorde

1. Planet Fight eerst als proef is het eenvoudigst: korte matchen en minder om door te sturen.
2. Daarna dezelfde aanpak in Planet War, met bewaren en verder spelen voor twee.
