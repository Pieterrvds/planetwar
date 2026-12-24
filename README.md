# Planet War

A cartoonish low-poly 3D strategy game for phones, made with [Godot 4.7](https://godotengine.org).
Realities are colliding and only one planet survives.

![Planet War](docs/screenshot.png)

**[Play it in your browser](https://pieterrvds.github.io/planetwar/)**, on a phone or a computer.

## Playing

- **Swipe** to turn your planet, **pinch** to zoom (mouse: drag and scroll wheel).
- Tap **House**, **Solar** or **Cannon**, then tap a yellow ring. Your people walk over and build it.
- Tap **FIRE** to shoot with every loaded cannon. Each shot costs energy.
- Bring the enemy planet to zero before it does the same to you.

| Building | Cost | What it does |
|---|---|---|
| House | 40 ore | 3 more people. Everyone who is not building digs up ore |
| Solar | 30 ore | 1 energy per second |
| Cannon | 60 ore | Shoots for 8 energy, reloads in 8 seconds |

## Opening the project

1. Download Godot 4.7 (standard version) from [godotengine.org](https://godotengine.org/download).
2. Choose **Import** and select `project.godot`.
3. Press **F5** to play.

## Where to find things

| File | Contents |
|---|---|
| `scripts/balance.gd` | All prices, speeds, damage and bot difficulty. Start here to tune the game |
| `scripts/reality.gd` | The colours of each planet |
| `scripts/models.gd` | The buildings, people and trees |
| `scripts/planet.gd`, `planet_terrain.gd` | How a planet works and what its ground looks like |
| `scripts/bot.gd` | The computer opponent |
| `scripts/main.gd`, `hud.gd` | Touch controls, match flow, buttons and menus |

## Tests and web version

```bash
godot --headless --path . -s tests/balance_test.gd
godot --headless --path . -s tests/restart_test.gd
mkdir -p build/web && godot --headless --path . --export-release Web build/web/index.html
```

Every push to `main` runs the tests and puts the newest version online with GitHub Pages
(`.github/workflows/pages.yml`).

The font is Lilita One, under the SIL Open Font License (`fonts/OFL.txt`).
