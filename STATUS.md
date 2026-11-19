# Harvest Helper — where things stand

19 November 2026 (first session, then made bigger the same day: twelve buildings, two materials per person, riding on after the end). Built from the House Call code (`C:\Users\avoca\doctor-helping-people`): same engine, same HUD, cards, map, controls and way of building everything in code. This file records what the game is, how to run it, and what was decided without being asked.

## The game

A sunny fall afternoon in farm country. You ride a motorcycle with a little trailer between two towns:

- **Harvest Town** (west): six people at the ends of its lanes each need help.
- **Your town** (east): a tent and a campfire on a green, and twelve staked-out plots round a big loop of roads.

Each building makes one thing; that thing helps one person; that person then gives a building material for ever; the material builds the next building. Everyone is helped twice and gives a different material each time. The second round of calls starts when the Chicken Coop is built.

| Pick up | Helps the | Who then gives | Which builds (cost) |
|---|---|---|---|
| Hot Stew (your campfire) | Woodcutter | Wood | Workshop (3 wood) |
| Wagon Wheel | Hay Farmer | Hay | Barn (2 wood, 3 hay) |
| Milk | Apple Grower | Apples | Cider Mill (2 wood, 3 apples) |
| Hot Cider | Stonemason | Stone | Well (4 stone, 1 wood) |
| Water | Pumpkin Grower | Pumpkins | Market (2 wood, 2 stone, 3 pumpkins) |
| Scarecrow | Corn Farmer | Corn | Chicken Coop (3 corn, 2 wood, 1 hay) |
| Eggs | Woodcutter | Maple Syrup | Pancake House (3 syrup, 2 wood, 1 stone) |
| Pancakes | Hay Farmer | Wool | Weaver's Cottage (3 wool, 2 wood, 1 hay) |
| Woolly Blanket | Apple Grower | Honey | Bakery (3 honey, 2 apples, 2 stone) |
| Honey Cake | Stonemason | Bricks | School (4 bricks, 2 wood) |
| Garden Book | Pumpkin Grower | Sunflowers | Flower Shop (3 sunflowers, 2 bricks, 1 wood) |
| Bouquet | Corn Farmer | Popcorn | Harvest Festival (3 popcorn, 2 sunflowers, 2 honey, 2 pumpkins) |

The Festival brings up the celebration screen; "Keep driving" closes it and you can ride round the finished town (the pause menu still has "Start again"). All of this is one file: `scripts/data/game_data.gd`.

How it plays:

- Drive through a floating thing to load it. Stop in a person's glowing circle to talk to them or help them. Stop in the blue circle at the next plot to unload.
- Once helped, a person's pile floats on the lane beside them (their second pile a little further along). Driving through it loads just what the next building still needs, as far as the trailer (6 slots) has room. It never runs out. The last two buildings need more than one trailer-load, and earlier materials are needed again, so there are trips back.
- Each helped person also gives advice: what their material is for and who to help next.
- The list (top-left) shows what is being built and how much is at the plot, then the people met. The map shows your town, the plot to build on next (pulsing), people once met, and piles once they exist.

## How to run it

- Engine: Godot 4.7.1 at `C:\Godot\Godot_v4.7.1-stable_win64.exe`. Import `project.godot` from this folder, press **F5**.
- Controls are House Call's: W/S/A/D or arrows, Space turbo, Shift drift, Esc pause; gamepad X go, A brake, B turbo, D-pad or stick steer.

Automated check (Git Bash, about a minute):

```
/c/Godot/Godot_v4.7.1-stable_win64_console.exe --headless --path . -- --smoke
```

It drives with simulated input (start, stew, brake, steer), rides the roads from your town to the Woodcutter and home by the dirt track, then plays the whole game ring to ring and prints `SMOKE PASS`. It passed at this stopping point.

Screenshots: `... --path . -- --shot=C:/file.png` with `--at=x,z,degrees`, `--top=780` (map from above), `--stage=N` (first N people helped and buildings built), `--card=farmer[:after]`, `--plot=barn[:built]`, `--win`, `--bag`, `--look=120,7,2.5` (the bike close up). See the top of `scripts/dev/dev_runner.gd`.

After adding pictures or sounds outside the editor, run `... --headless --path . --import` once.

## Decided without being asked

- **The chain above**: who needs what, what each gives, the building order and costs. "Each person gives two things" was read as: each person is helped twice, and gives a different material each time.
- **A fixed order.** Everyone can be met from the start, but each can only be helped once the building before is up.
- **Piles load only what the next building needs.** This keeps the trailer from filling with the wrong thing. The other choice is to load freely and let the player manage it.
- **Trailer of 6** (House Call's bag was 4), and a full trailer refuses more rather than dropping the oldest.
- **Names**: the game is "Harvest Helper", the towns "Harvest Town" and "My Town". People are called by their job, as in House Call.
- **The creek can be splashed through anywhere** (slow and slippery); the covered bridge and the ford are the easy ways.
- **Lighting numbers are low** (sun 0.4, ambient 0.3) because this renderer lights brightly; they were set by screenshot.

## Not done, or not checked

- **Nobody has driven it by hand.** The check proves the roads can be ridden and the game can be finished; how the bike feels, how long the rides feel, and whether a child finds each person are untested.
- **The sounds have not been heard.** The engine, rev, skid and thud are synthesized (`python tools/make_sounds.py`); only their levels were checked.
- **No frame-rate measurement** on the Intel GPU for this map.
- The pictures are generated placeholders (`python tools/make_art.py`, list in `art/ASSETS.md`), in the same style as House Call's. The rider's picture (teal suit) does not match the 3D rider (red jacket, cream helmet).
- No title screen, no saving.
- Nothing is committed to git yet (the folder is an empty repository).

## Where things are

| File | What it does |
|---|---|
| `scripts/data/game_data.gd` | All the content: things, people, buildings, every line of text. |
| `scripts/systems/rules.gd` | What happens at each ring. |
| `scripts/autoload/game_state.gd` | The trailer, who is helped, what is built, what the plot has. |
| `scenes/level/town.gd` | The whole map. Ring positions are `RING_POS` at the top; buildings are the `_make_*` functions. |
| `scenes/rings/ring.gd` | People's circles, plots, floating things and piles. |
| `scenes/bike/` | The bike controller, its model and trailer, sound, chase camera. |
| `scenes/ui/` | HUD and story cards, map, celebration, gamepad picture. |
| `scripts/dev/dev_runner.gd` | The automated check and screenshots. |
