# Planet War

A 3D strategy game for phones, made with [Godot 4.7](https://godotengine.org).
Realities are colliding and only one planet survives.

![Planet War](docs/screenshot.png)

**[Play it in your browser](https://pieterrvds.github.io/planetwar/)**, on a phone or a computer.

## Playing

You get a few quiet minutes to build. Then reality tears open and the first enemy planet breaks through,
and later a second one. The planets drift towards each other. If more than one is left when they collide,
the strongest survives.

- **Swipe** to turn your planet, **pinch** to zoom (mouse: drag and scroll wheel).
- Tap **BUILD**, choose a building and tap a ring. Tap a building to see its health, upgrade it,
  call the handyman or sell it.
- **Tap an enemy planet** to fly there, then tap the spot your weapons should hit. **MAP** shows everyone.
- **SHIELD** raises your domes, **FIRE** shoots with everything that is loaded, **AUTO** keeps firing.
- Tap an asteroid for ore, or swipe it to throw it at your target.
- Lotte, your scientist, warns you when something is about to happen.

A match takes 20 minutes, 1 hour or 3 hours. It is saved on your device all the time, so you can stop and
continue tomorrow.

| Building | What it does |
|---|---|
| Habitat | People live here. They build and dig up ore |
| Mine | Ore, day and night |
| Solar Array, Wind Turbine, Reactor | Energy for shots and shields. A destroyed reactor explodes |
| Cannon, Laser | Your weapons. Soldiers operate them |
| Military Base | Soldiers |
| Shield Dome | Protects everything close to it |
| Handyman Hut | A handyman who walks around and repairs damage |
| Lab | Research that unlocks tiers 3, 4 and 5 |

Every building has three upgrade paths of five tiers. You can follow two paths, and only one past tier 2.

## Opening the project

1. Download Godot 4.7 (standard version) from [godotengine.org](https://godotengine.org/download).
2. Choose **Import** and select `project.godot`.
3. Press **F5** to play.

## Where to find things

| File | Contents |
|---|---|
| `scripts/balance.gd` | Prices, speeds, damage, match lengths and difficulty. Start here to tune the game |
| `scripts/upgrades.gd` | All 165 upgrades |
| `scripts/reality.gd` | The name and colours of each planet |
| `scripts/models.gd` | The buildings, people and trees |
| `scripts/war.gd`, `planet.gd`, `building.gd` | The rules of the match. They know nothing about the screen |
| `scripts/bot.gd` | The computer opponents |
| `scripts/breach.gd` | The tear in reality |
| `scripts/lotte.gd` | What Lotte says, and when |
| `scripts/main.gd`, `hud.gd`, `menus.gd` | Touch controls, buttons and menus |
| `tools/` | Scripts that make the sounds, textures and Lotte's portrait |

## Tests and web version

```bash
godot --headless --path . -s tests/match_test.gd
godot --headless --path . -s tests/balance_test.gd
mkdir -p build/web && godot --headless --path . --export-release Web build/web/index.html
```

`balance_test.gd` plays whole matches. Add `-- <length> <difficulty> <matches>` to play only some, for
example `-- 0 1 4` for four quick matches on normal.

Every push to `main` runs the tests and puts the newest version online with GitHub Pages
(`.github/workflows/pages.yml`).

The font is Saira Semi Condensed, under the SIL Open Font License (`fonts/OFL.txt`).
