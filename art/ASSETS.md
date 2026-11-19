# Art: what there is and how to replace it

Every picture is found by its file name (`scripts/systems/art.gd`). A `.png` beats the `.svg` of the same name, so real art drops in with no code change. The `.svg` files here are placeholders written by `python tools/make_art.py` (run from the project folder); running it again overwrites them, never the `.png` files.

## Shared style (for an image generator)

Flat paper cut-out, like a sticker: chunky simple shapes, a dark navy outline, a white paper edge all round, no shading, warm autumn colours. Transparent background (or flat magenta to cut out). One subject per picture, centred, nothing cropped.

## A. People who need help: `art/people/`

Four files each: `<id>_sick.png` and `<id>_happy.png` (face only, square), `<id>_sick_body.png` and `<id>_happy_body.png` (whole standing figure, about 200 x 380, feet at the bottom edge). "sick" means troubled, before they are helped.

| id | Who | Troubled | Happy |
|---|---|---|---|
| `woodcutter` | Big brown beard, red wool cap, red plaid shirt, axe | Blue with cold, hugging himself, axe leaning beside him | Rosy, a steaming bowl of stew in one hand, axe up |
| `farmer` | Hay farmer: wide straw hat, blue dungarees, freckles, pitchfork | Scratching his head, worried (his wagon wheel broke) | Grinning, arms up |
| `apple_grower` | Older woman: grey hair, red spotted headscarf, glasses, apron | Worried, basket of apples on her arm (her cat is stuck up a tree) | Holding her ginger cat |
| `stonemason` | Sturdy woman: grey cap, dusty leather apron, hammer | Freezing, teeth chattering, hugging herself | Warm, a hot mug of cider, hammer up |
| `pumpkin_grower` | Young man: curly black hair, round glasses, green dungarees | Sad, with an empty watering can (the patch is dry) | Hugging a great big pumpkin |
| `corn_farmer` | Tall: blue bandana, blond moustache, yellow checked shirt | Cross, shooing a crow | A corn cob in each hand |
| `rider` | The player: a girl in a teal open-face helmet with goggles, long brown hair, red scarf, teal jacket | (none) | `rider_happy`, `rider_happy_body` only |

## B. Items: `art/items/<id>.png`

Square icons, readable at 40 px.

- Things that help someone: `stew` (steaming iron pot), `wheel` (wooden wagon wheel), `milk` (bottle), `cider` (steaming mug), `water` (wooden bucket), `scarecrow`.
- More things that help someone (the bigger town): `eggs` (in a nest), `pancakes` (stack with syrup), `blanket` (folded, purple), `cake` (honey icing, a cherry), `book` (green garden book), `bouquet`.
- Building materials: `wood` (stack of logs), `hay` (bale), `apples` (crate), `stone` (grey blocks), `pumpkins`, `corn` (cobs).
- More building materials: `syrup` (maple syrup jug), `wool` (ball of yarn), `honey` (pot and dipper), `bricks` (red stack), `sunflowers`, `popcorn` (striped bucket).
- For the screen: `turbo` (lightning bolt, the boost meter), `home` (little house), `you` (the map arrow), `trailer`.

## C. Buildings: `art/buildings/<id>.png`

Square icons, shown grey until built: `workshop`, `barn` (red), `cider_mill`, `well` (stone), `market` (stall with a striped awning), `festival` (striped tent and bunting). Added for the bigger town: `coop` (hen house and hen), `pancake_house` (diner with a pancake sign), `weaver` (thatched cottage, ball of wool), `bakery` (pink, oven chimney, cake in the window), `school` (red, bell tower), `flower_shop` (green, striped awning, flowers out front).

## D. Passers-by and animals

`art/townsfolk/tf_NN_calm_body` and `_wave_body` (84 different people and two pairs of twins), `art/animals/` (dogs, cats, horses, side on, facing right, plus `_run`). Generated; replace any one by file name.

## E. Story pictures (optional): `art/cards/`

`<id>_before.png` and `<id>_after.png` (4:3) replace the figure on that person's story card; `intro.png` and `ending.png` likewise.
