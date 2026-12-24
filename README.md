# Planet War

A 3D strategy game for phones, made with [Godot 4.7](https://godotengine.org).
Realities are colliding and only one planet survives.

![Planet War](docs/screenshot.png)

**[Play it in your browser](https://pieterrvds.github.io/planetwar/)**, on a phone or a computer.

## Playing

You get some quiet minutes to build. Then reality tears open and the first enemy planet breaks through,
and later a second one. There are twelve enemy planets, each with its own look and strength, and every
match brings two others. The planets drift towards each other. If more than one is left when they collide,
the strongest survives.

- **Swipe** to turn your planet, **pinch** to zoom (mouse: drag and scroll wheel).
- Tap **BUILD**, choose a building and tap a ring. **FIND** lists everything you own and turns your planet to it. Tap a building to see its health, upgrade it,
  call the handyman or sell it.
- **Tap an enemy planet** to fly there, then tap the spot your weapons should hit. **MAP** shows everyone.
- **SHIELD** raises your domes, **FIRE** shoots with everything that is loaded, **AUTO** keeps firing.
- **Raids**: build a Launch Pad (Weapons research tier 3 and a Military Base), order the troopship and tap **PLAN A RAID**.
  Choose sabotage or stealing ore, how many soldiers go and which building they visit. The survivors fly home, and
  stolen ore counts when they land. An enemy troopship is on its way? Tap the red bar and all your weapons aim at it.
- The **handyman button** next to the clock shows who is free, how long a job still takes and what is damaged,
  with a button to repair everything.
- The **speed button** goes from 0.25x and 0.5x, which is slow motion, to 3x.
- Tap an asteroid for ore, or swipe it to throw it at your target.
- Lotte, your scientist, warns you when something is about to happen.

Buildings need ground. A Wind Turbine or a small Cannon fits almost anywhere, a Reactor covers as much as
three Habitats, and great cannons, lasers, towers and solar fields grow with their first upgrade path.
A planet holds up to 54 buildings on almost 200 spots, so no two worlds look the same.
Rivers run from the mountains to the sea and roads grow between your buildings. Zoom in to see what your
people are wearing.

A match takes 20 minutes, 1 hour or 3 hours. It is saved on your device all the time, so you can stop and
continue tomorrow.

| Building | What it does |
|---|---|
| Habitat | People live here. They build and dig up ore |
| Mine | Ore, day and night |
| Solar Array, Wind Turbine, Reactor | Energy for shots and shields. A destroyed reactor explodes |
| Cannon, Laser | Your weapons. Soldiers operate them |
| Warship | Sails around your oceans while it fires, so it is hard to hit. Weapons research allows a bigger fleet |
| Military Base | Soldiers, and with Weapons Factory tier 3 a silo for a nuclear missile |
| Launch Pad | Builds the troopship that takes your soldiers to another planet and back |
| Shield Dome | Protects everything close to it, but does not stop soldiers. The Radius path makes it bigger |
| Handyman Hut | A handyman who walks around and repairs damage |
| Lab | Research that unlocks tiers 3, 4 and 5. With Ballistics tier 3 it can start the nuclear program |

Every building has three upgrade paths of five tiers. You can follow two paths, and only one past tier 2.
Every path has its own colour and shape, so you can see from space what you have.

## Opening the project

1. Download Godot 4.7 (standard version) from [godotengine.org](https://godotengine.org/download).
2. Choose **Import** and select `project.godot`.
3. Press **F5** to play.

## Where to find things

| File | Contents |
|---|---|
| `scripts/balance.gd` | Prices, speeds, damage, match lengths and difficulty. Start here to tune the game |
| `scripts/upgrades.gd` | All 195 upgrades |
| `scripts/reality.gd` | The name, colours and strength of each planet |
| `scripts/building_models.gd`, `weapon_models.gd`, `raid_models.gd`, `models.gd` | The buildings, the weapons and rockets, the troopship, the people and trees |
| `scripts/war.gd`, `planet.gd`, `building.gd` | The rules of the match. They know nothing about the screen |
| `scripts/raid.gd`, `trooper.gd` | A raid: the flight, the fight on the ground and the way home |
| `scripts/bot.gd` | The computer opponents |
| `scripts/breach.gd` | The tear in reality |
| `scripts/lotte.gd` | What Lotte says, and when |
| `scripts/main.gd`, `hud.gd`, `menus.gd` | Touch controls, buttons and menus |
| `tools/` | Scripts that make the sounds (`make_sounds.py`, `make_assets.py`), textures and Lotte's portrait |

## Tests and web version

```bash
godot --headless --path . -s tests/match_test.gd
godot --headless --path . -s tests/balance_test.gd
mkdir -p build/web && godot --headless --path . --export-release Web build/web/index.html
```

`match_test.gd -- _ships _nuclear` runs only those tests. `balance_test.gd` plays whole matches. Add `-- <length> <difficulty> <matches> <first match>` to play only some, for
example `-- 0 1 4` for four quick matches on normal.

Every push to `main` runs the tests and puts the newest version online with GitHub Pages
(`.github/workflows/pages.yml`).

The font is Saira Semi Condensed, under the SIL Open Font License (`fonts/OFL.txt`).
