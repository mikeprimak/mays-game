class_name GameData
extends RefCounted
## Everything the game says and needs, in one readable place: the things,
## the six people of Harvest Town (each needs help twice, and gives a
## different building material each time), and the twelve buildings of your
## town.
##
## The chain: each building makes one thing; that thing helps one person;
## that person then gives a building material for ever; the material (with
## the earlier ones) builds the next building.
##
##   campfire      -> stew     -> Woodcutter     -> wood       -> Workshop
##   Workshop      -> wheel    -> Hay Farmer     -> hay        -> Barn
##   Barn          -> milk     -> Apple Grower   -> apples     -> Cider Mill
##   Cider Mill    -> cider    -> Stonemason     -> stone      -> Well
##   Well          -> water    -> Pumpkin Grower -> pumpkins   -> Market
##   Market        -> scarecrow-> Corn Farmer    -> corn       -> Chicken Coop
## and then everyone needs help a second time:
##   Chicken Coop  -> eggs     -> Woodcutter     -> syrup      -> Pancake House
##   Pancake House -> pancakes -> Hay Farmer     -> wool       -> Weaver's Cottage
##   Weaver        -> blanket  -> Apple Grower   -> honey      -> Bakery
##   Bakery        -> cake     -> Stonemason     -> bricks     -> School
##   School        -> book     -> Pumpkin Grower -> sunflowers -> Flower Shop
##   Flower Shop   -> bouquet  -> Corn Farmer    -> popcorn    -> Harvest Festival

## The building whose completion starts the second round of calls.
const SECOND_ROUND_AFTER := &"built_coop"


static func build() -> LevelConfig:
	# Things that help someone.
	var stew := _item(&"stew", "Hot Stew", "a pot of hot stew", Color("d9783a"))
	var wheel := _item(&"wheel", "Wagon Wheel", "a new wagon wheel", Color("b8864a"))
	var milk := _item(&"milk", "Milk", "a bottle of fresh milk", Color("8fc4f0"))
	var cider := _item(&"cider", "Hot Cider", "a mug of hot apple cider", Color("e8a03a"))
	var water := _item(&"water", "Water", "a big bucket of water", Color("5aa8e8"))
	var scarecrow := _item(&"scarecrow", "Scarecrow", "a scarecrow", Color("e8c25a"))
	var eggs := _item(&"eggs", "Eggs", "a basket of fresh eggs", Color("f0d2a8"))
	var pancakes := _item(&"pancakes", "Pancakes", "a tall stack of pancakes", Color("e8b05a"))
	var blanket := _item(&"blanket", "Woolly Blanket", "a woolly blanket", Color("9a7ad8"))
	var cake := _item(&"cake", "Honey Cake", "a honey cake", Color("f6c33c"))
	var book := _item(&"book", "Garden Book", "a book about gardening", Color("3f9a5a"))
	var bouquet := _item(&"bouquet", "Bouquet", "a bouquet of flowers", Color("ff7fb0"))
	# Building materials.
	var wood := _item(&"wood", "Wood", "", Color("a8683a"), true)
	var hay := _item(&"hay", "Hay", "", Color("f0c84a"), true)
	var apples := _item(&"apples", "Apples", "", Color("e23b3b"), true)
	var stone := _item(&"stone", "Stone", "", Color("9aa0ac"), true)
	var pumpkins := _item(&"pumpkins", "Pumpkins", "", Color("f08a24"), true)
	var corn := _item(&"corn", "Corn", "", Color("ffd23c"), true)
	var syrup := _item(&"syrup", "Maple Syrup", "", Color("c8762a"), true)
	var wool := _item(&"wool", "Wool", "", Color("f2ead8"), true)
	var honey := _item(&"honey", "Honey", "", Color("f6b21e"), true)
	var bricks := _item(&"bricks", "Bricks", "", Color("c9553a"), true)
	var sunflowers := _item(&"sunflowers", "Sunflowers", "", Color("ffc81e"), true)
	var popcorn := _item(&"popcorn", "Popcorn", "", Color("fff3c4"), true)

	var level := LevelConfig.new()

	level.patients = [
		_person(&"woodcutter", &"woodcutter", "Woodcutter", Color(0.55, 0.3, 0.2), stew, wood,
			"The Woodcutter is so cold and hungry that he can't lift his axe!",
			"Brrr! My tummy is rumbling. If only I had something hot to eat...",
			"Bring the Woodcutter some hot stew from the campfire in your town!",
			"Mmm! That warmed me right up. Take all the wood you want!",
			"Drive through the Woodcutter's log pile for WOOD. It never runs out!",
			"Wood builds almost everything. Start with a workshop! The Hay Farmer's wagon is broken, and a workshop could make him a new wheel.",
			"You warmed up the Woodcutter with hot stew!"),
		_person(&"farmer", &"farmer", "Hay Farmer", Color(0.75, 0.6, 0.2), wheel, hay,
			"The Hay Farmer's wagon wheel snapped in two. All his hay is stuck in the field!",
			"Oh dear, oh dear. I need a new wagon wheel, and I can't make one myself.",
			"Bring the Hay Farmer a wagon wheel. A workshop in your town could make one!",
			"Good as new! Help yourself to my hay, any time.",
			"Drive through the Hay Farmer's bale for HAY. It never runs out!",
			"With wood and hay you can build a barn. A barn has a cow, and a cow gives milk. The Apple Grower's cat loves milk!",
			"You fixed the Hay Farmer's wagon with a new wheel!"),
		_person(&"apple_grower", &"apple_grower", "Apple Grower", Color(0.75, 0.25, 0.25), milk, apples,
			"The Apple Grower's cat climbed the tallest apple tree and won't come down!",
			"Here, kitty kitty! Oh, she only ever comes for a saucer of milk.",
			"Bring the Apple Grower some milk for her cat. A barn in your town would have a cow!",
			"Down she comes! Thank you, dear. Take all the apples you like!",
			"Drive through the Apple Grower's basket for APPLES. They never run out!",
			"Apples make lovely hot cider, if you build a cider mill. The Stonemason gets ever so cold up at the windy quarry.",
			"You got the Apple Grower's cat down with some milk!"),
		_person(&"stonemason", &"stonemason", "Stonemason", Color(0.5, 0.52, 0.58), cider, stone,
			"The Stonemason is freezing in the windy quarry. Her hands are too cold to hold the chisel!",
			"B-b-brrr! S-something hot to drink would be w-wonderful.",
			"Bring the Stonemason some hot cider. A cider mill in your town could make it!",
			"Ahh, warm to my toes! Take all the stone you can carry.",
			"Drive through the Stonemason's stone pile for STONE. It never runs out!",
			"Stone makes a fine, deep well. The Pumpkin Grower's patch is as dry as dust. Fresh water would save it!",
			"You warmed up the Stonemason with hot cider!"),
		_person(&"pumpkin_grower", &"pumpkin_grower", "Pumpkin Grower", Color(0.9, 0.5, 0.15), water, pumpkins,
			"It hasn't rained for weeks. The Pumpkin Grower's pumpkins are wilting!",
			"My poor pumpkins are so thirsty. I need a big bucket of water.",
			"Bring the Pumpkin Grower some water. A well in your town would have plenty!",
			"Look at them perk up! Take as many pumpkins as you want.",
			"Drive through the Pumpkin Grower's pumpkins for PUMPKINS. They never run out!",
			"Every town needs a market! A market can sell scarecrows, and the Corn Farmer could really use one.",
			"You watered the Pumpkin Grower's thirsty pumpkins!"),
		_person(&"corn_farmer", &"corn_farmer", "Corn Farmer", Color(0.85, 0.75, 0.2), scarecrow, corn,
			"Crows are gobbling up all the Corn Farmer's corn!",
			"Shoo! Shoo! Oh, they aren't scared of me one bit. I need a scarecrow!",
			"Bring the Corn Farmer a scarecrow. A market in your town would sell one!",
			"Ha! Look at those crows go! Take all the corn you like.",
			"Drive through the Corn Farmer's corn for CORN. It never runs out!",
			"Chickens love corn! Build a chicken coop in your town and you'll have fresh eggs. I hear the Woodcutter is looking for some.",
			"You scared the crows away with a scarecrow!"),

		# The second round: once the chicken coop is up, everyone has a new problem.
		_person(&"woodcutter2", &"woodcutter", "Woodcutter", Color(0.55, 0.3, 0.2), eggs, syrup,
			"The Woodcutter wants to cook pancakes for the whole town, but he has no eggs!",
			"I've got flour, I've got a pan... but not one single egg!",
			"Bring the Woodcutter some eggs. A chicken coop in your town would have plenty!",
			"Eggs! Wonderful! Have some of my maple syrup. I tap it from these very trees.",
			"Drive through the Woodcutter's syrup for MAPLE SYRUP. It never runs out!",
			"What goes with maple syrup? Pancakes! Build a pancake house. The Hay Farmer works so hard he forgets to eat.",
			"You brought the Woodcutter eggs for his pancakes!"),
		_person(&"farmer2", &"farmer", "Hay Farmer", Color(0.75, 0.6, 0.2), pancakes, wool,
			"The Hay Farmer has been shearing sheep since sunrise. He's too hungry to go on!",
			"So... many... sheep. I haven't had a bite to eat all day.",
			"Bring the Hay Farmer some pancakes. A pancake house in your town would make them!",
			"Delicious! Now I can finish. Take all the wool you want!",
			"Drive through the Hay Farmer's wool for WOOL. It never runs out!",
			"Wool can be woven into warm blankets, if your town has a weaver. The Apple Grower is worried about her bees in the cold.",
			"You fed the hungry Hay Farmer a stack of pancakes!"),
		_person(&"apple_grower2", &"apple_grower", "Apple Grower", Color(0.75, 0.25, 0.25), blanket, honey,
			"The nights are getting cold, and the Apple Grower's beehives are shivering!",
			"My poor little bees! They need something warm wrapped round their hive.",
			"Bring the Apple Grower a woolly blanket. A weaver in your town could make one!",
			"Snug as a bug! The bees say thank you, with honey.",
			"Drive through the Apple Grower's honey for HONEY. It never runs out!",
			"Honey makes the best cakes. Build a bakery! It's the Stonemason's birthday soon, and nobody has baked her a cake.",
			"You wrapped the Apple Grower's beehives in a warm blanket!"),
		_person(&"stonemason2", &"stonemason", "Stonemason", Color(0.5, 0.52, 0.58), cake, bricks,
			"It's the Stonemason's birthday, and nobody remembered!",
			"Not one card. Not one candle. Oh well... back to work, I suppose.",
			"Bring the Stonemason a honey cake. A bakery in your town could bake one!",
			"For me? Oh, you remembered! Have some of my bricks. I baked them myself!",
			"Drive through the Stonemason's bricks for BRICKS. They never run out!",
			"Bricks build a fine, strong school. A school has books, and the Pumpkin Grower wants to learn to grow something new.",
			"You brought the Stonemason a birthday cake!"),
		_person(&"pumpkin_grower2", &"pumpkin_grower", "Pumpkin Grower", Color(0.9, 0.5, 0.15), book, sunflowers,
			"The Pumpkin Grower wants to grow sunflowers, but doesn't know how!",
			"I planted the seeds upside down again. If only I had a book about it...",
			"Bring the Pumpkin Grower a garden book. A school in your town would have one!",
			"Aha! Roots go DOWN. Look at them grow! Take as many as you like.",
			"Drive through the Pumpkin Grower's sunflowers for SUNFLOWERS. They never run out!",
			"Flowers this pretty deserve a flower shop. The Corn Farmer needs a present for his grandma!",
			"You taught the Pumpkin Grower to grow sunflowers!"),
		_person(&"corn_farmer2", &"corn_farmer", "Corn Farmer", Color(0.85, 0.75, 0.2), bouquet, popcorn,
			"It's the Corn Farmer's grandma's birthday, and he forgot to get her a present!",
			"Grandma loves flowers. But all I grow is corn, corn, corn!",
			"Bring the Corn Farmer a bouquet. A flower shop in your town would have one!",
			"She'll love them! Here, I've been popping corn all morning.",
			"Drive through the Corn Farmer's popcorn for POPCORN. It never runs out!",
			"Popcorn, flowers, honey, pumpkins... now you have everything for a Harvest Festival! Build it, and all of us will come to your town.",
			"You found a birthday present for the Corn Farmer's grandma!"),
	]
	for i in range(6, level.patients.size()):
		level.patients[i].requires_change = SECOND_ROUND_AFTER

	level.buildings = [
		_building(&"workshop", "Workshop", Color(0.6, 0.42, 0.25), [wood, wood, wood], wheel,
			"A workshop, for making and mending things.",
			"Your town has its first building!",
			"The Workshop made a WAGON WHEEL. Pick it up outside, and take it to someone who needs it!"),
		_building(&"barn", "Barn", Color(0.7, 0.2, 0.15), [wood, wood, hay, hay, hay], milk,
			"A big red barn, with a cow in it.",
			"Moo! A cow has moved into your barn.",
			"The Barn has fresh MILK. Pick it up outside!"),
		_building(&"cider_mill", "Cider Mill", Color(0.75, 0.5, 0.2), [wood, wood, apples, apples, apples], cider,
			"A mill that presses apples into cider.",
			"The cider press is turning!",
			"The Cider Mill made HOT CIDER. Pick it up outside!"),
		_building(&"well", "Well", Color(0.55, 0.6, 0.68), [stone, stone, stone, stone, wood], water,
			"A deep stone well, full of fresh water.",
			"Splash! Your town has fresh water.",
			"The Well has a bucket of WATER. Pick it up beside it!"),
		_building(&"market", "Market", Color(0.3, 0.55, 0.75), [wood, wood, stone, stone, pumpkins, pumpkins, pumpkins], scarecrow,
			"A market, where everyone comes to shop.",
			"The market is open!",
			"The Market sells a SCARECROW. Pick it up outside!"),
		_building(&"coop", "Chicken Coop", Color(0.9, 0.75, 0.3), [corn, corn, corn, wood, wood, hay], eggs,
			"A cosy coop full of clucking chickens.",
			"Cluck cluck! And listen: everyone in Harvest Town needs your help again!",
			"The Chicken Coop has fresh EGGS. Pick them up outside!"),
		_building(&"pancake_house", "Pancake House", Color(0.85, 0.45, 0.3), [syrup, syrup, syrup, wood, wood, stone], pancakes,
			"A pancake house, with syrup on every table.",
			"The griddle is hot!",
			"The Pancake House made PANCAKES. Pick them up outside!"),
		_building(&"weaver", "Weaver's Cottage", Color(0.45, 0.6, 0.8), [wool, wool, wool, wood, wood, hay], blanket,
			"A cottage with a loom, for weaving wool.",
			"Clickety-clack goes the loom!",
			"The Weaver made a WOOLLY BLANKET. Pick it up outside!"),
		_building(&"bakery", "Bakery", Color(0.9, 0.6, 0.65), [honey, honey, honey, apples, apples, stone, stone], cake,
			"A bakery, smelling of honey and apples.",
			"The oven is warm!",
			"The Bakery baked a HONEY CAKE. Pick it up outside!"),
		_building(&"school", "School", Color(0.75, 0.25, 0.2), [bricks, bricks, bricks, bricks, wood, wood], book,
			"A red brick school, with a bell and a library.",
			"Ding dong! School is open.",
			"The School has a GARDEN BOOK. Pick it up outside!"),
		_building(&"flower_shop", "Flower Shop", Color(0.4, 0.7, 0.45), [sunflowers, sunflowers, sunflowers, bricks, bricks, wood], bouquet,
			"A flower shop, bright with sunflowers.",
			"Your town is in bloom!",
			"The Flower Shop made a BOUQUET. Pick it up outside!"),
		_building(&"festival", "Harvest Festival", Color(0.95, 0.6, 0.2), [popcorn, popcorn, popcorn, sunflowers, sunflowers, honey, honey, pumpkins, pumpkins], null,
			"A Harvest Festival, with everyone invited!",
			"", ""),
	]

	# Where the helping things are picked up: the campfire, then one outside
	# each building that makes something.
	level.shops = [_shop(&"camp", "Campfire", stew, &"", level.patients)]
	for building in level.buildings:
		if building.product != null:
			level.shops.append(_shop(StringName("%s_out" % building.id), building.display_name, building.product,
					building.change_id(), level.patients))
	return level


static func _item(id: StringName, display_name: String, given: String, color: Color, material: bool = false) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = display_name
	item.given_name = given
	item.color = color
	item.is_material = material
	return item


static func _person(id: StringName, person: StringName, display_name: String, color: Color, needs: ItemData, gives: ItemData,
		symptom: String, hint: String, todo: String, thanks: String, material_text: String, advice: String,
		helped: String) -> PatientData:
	var p := PatientData.new()
	p.id = id
	p.person = person
	p.display_name = display_name
	p.color = color
	p.location_ring_id = person
	p.required_items = [needs]
	p.material = gives
	p.symptom_text = symptom
	p.hint_text = hint
	p.todo_text = todo
	p.thank_you_text = thanks
	p.material_text = material_text
	p.advice_text = advice
	p.helped_text = helped
	return p


static func _building(id: StringName, display_name: String, color: Color, cost: Array[ItemData], product: ItemData,
		about: String, built: String, product_text: String) -> BuildingData:
	var b := BuildingData.new()
	b.id = id
	b.display_name = display_name
	b.color = color
	b.cost = cost
	b.product = product
	b.about_text = about
	b.built_text = built
	b.product_text = product_text
	return b


static func _shop(id: StringName, display_name: String, item: ItemData, requires: StringName,
		patients: Array[PatientData]) -> ShopData:
	var s := ShopData.new()
	s.id = id
	s.display_name = display_name
	s.item = item
	s.requires_change = requires
	for p in patients:
		if p.required_items.has(item):
			s.for_patient = p.id
	return s
