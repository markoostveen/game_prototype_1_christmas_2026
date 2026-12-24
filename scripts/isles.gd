class_name Isles
extends RefCounted
## The inhabited islands, one per entry of DB.REGIONS, and what their people say.

const HOME := -1
## Where each island lies, in cells of WorldData.SIZE metres around home. Cells are the unit because the sea is tiled with them.
const CELLS := [Vector2i(2, 1), Vector2i(2, -1), Vector2i(0, 2), Vector2i(0, -2), Vector2i(-2, 1), Vector2i(-2, -1)]
const SEA := 7                    # the sea reaches this many cells from home on each side
## eat = meals a minute, gift = hearts in each thank-you post, grow = meals that add one house
const LIST := [
	{"style": 0, "icon": "carrot", "eat": 3.0, "gift": 8, "grow": 8.0, "theme": {"sandy": 1.0}, "weather": "", "walls": ["fff4e0", "cfe8f2", "ffe3c7"], "roofs": ["e8705a", "3f8fb8", "f0a04b"],
		"names": ["Marina", "Finn", "Pip", "Coral", "Otto", "Minnow", "Shelly", "Barnaby", "Skip", "Perla", "Gil", "Dot", "Morgan"],
		"local": ["The fish still have not returned our calls.", "You can hear your rockets over the waves, you know.", "I found a shell that sounds like soup."]},
	{"style": 1, "icon": "soup", "eat": 8.0, "gift": 20, "grow": 87.0, "theme": {"bias": -0.12}, "weather": "rain", "walls": ["c8705a", "e0b45c", "6f9aa8"], "roofs": ["46505e", "5a4a5e", "3d5a66"],
		"names": ["Winnie", "Brolly", "Tam", "Agnes", "Puddle", "Bix", "Nell", "Oswald", "Wee Jo", "Hattie", "Moss", "Ivy", "Clem"],
		"local": ["Lovely weather. For soup.", "It stopped raining once. We did not care for it.", "My umbrella has an umbrella."]},
	{"style": 2, "icon": "bread", "eat": 16.0, "gift": 40, "grow": 287.0, "theme": {"bias": 0.2}, "weather": "", "walls": ["f6e2b8", "efd0a0", "fbeed0"], "roofs": ["c98440", "a9652b", "d9a35a"],
		"names": ["Rolf", "Brioche", "Bun", "Challah", "Rye", "Muffin", "Poppy", "Baguetta", "Crispin", "Dough", "Sally", "Kaiser", "Nan"],
		"local": ["We judge people by their crusts. Yours is excellent.", "Smell that? Me neither, until your bread came.", "Everyone here kneads somebody."]},
	{"style": 3, "icon": "cheese", "eat": 30.0, "gift": 75, "grow": 547.0, "theme": {"cold": 1.0, "yard": ["e9f0f5", "d3e2ea"]}, "weather": "snow", "walls": ["9a6a45", "b07a4d", "85583b"], "roofs": ["e8f1f7", "dbe8f2", "eef5fa"],
		"names": ["Astrid", "Gouda", "Nib", "Sven", "Brie", "Olle", "Freja", "Havarti", "Lumi", "Ragna", "Emmen", "Tilde", "Bjorn"],
		"local": ["Long forks are a way of life.", "The snow is free. Please take some home.", "My beard froze. It is a scarf now."]},
	{"style": 4, "icon": "pizza", "eat": 55.0, "gift": 140, "grow": 1317.0, "theme": {"bias": -0.42}, "weather": "petals", "walls": ["f3d9c0", "e9a98c", "f7eedd"], "roofs": ["c8453a", "4f8a56", "d9803a"],
		"names": ["Gia", "Marco", "Olive", "Basilio", "Pepper", "Nino", "Funghi", "Rosa", "Dina", "Enzo", "Capri", "Lello", "Zia"],
		"local": ["Pineapple? We are holding a vote. Again.", "Folded or flat? Answer carefully.", "My cousin lives upstairs. All of them do."]},
	{"style": 5, "icon": "feast", "eat": 90.0, "gift": 230, "grow": 5817.0, "theme": {}, "weather": "", "walls": ["fff1d6", "cfe0f0", "f6cfc0"], "roofs": ["a06be0", "2f9bd8", "e2504c"],
		"names": ["Amara", "Kenji", "Lucia", "Tariq", "Noor", "Ravi", "Zoe", "Mateo", "Suri", "Kofi", "Elin", "Bao", "Ines"],
		"local": ["Everyone came here to eat together. So we built a longer table.", "I speak nine languages and I am hungry in all of them.", "Somebody should put a feast on that table."]},
]

const JOB_LINES := {
	"baker": ["Fresh today! Well, freshly landed.", "I sort it, stack it and only nibble a little."],
	"farmer": ["Small garden, big plans.", "Carrots grow better when you compliment them."],
	"cook": ["Stir, taste, stir. Mostly taste.", "This pot has never been washed. That is the secret."],
	"carpenter": ["Another house! More rockets, more neighbours.", "Measure twice, snack once."],
	"porter": ["Lift with the knees, dream with the stomach.", "I can carry a whole crate. Watch me when the rocket comes!"],
	"elder": ["In my day we had one carrot. We named it Gerald.", "Sit with me a while. The benches are for that."],
	"musician": ["Come back in the evening, we dance by the fire.", "I know three songs. They are all about lunch."],
	"gardener": ["Hush, the tulips are thinking.", "Water, sun, gossip. Flowers need all three."],
	"sweeper": ["Crumbs everywhere! Best problem we ever had.", "Swept the plaza twice. It is a good plaza."],
	"postie": ["Letters for everyone! Mostly thank-you notes. For you.", "I know every door by its knock."],
	"kid": ["Tag! You're it!", "Is that your bird? Can I have a bird?", "When I grow up I will be a rocket.", "I ate SO much."],
}
const HUNGRY := ["My tummy is making whale noises.", "The pantry echoes. We tried.", "Do you think a rocket will come today?", "I dreamed about lunch again.", "We are down to sharing the memory of soup."]
const FED := ["Did you see the rocket? Of course you did, you sent it!", "Seconds! We had SECONDS!", "You are the one from the factory! Thank you, truly.", "The whole island smells of %s."]
const CHAT := ["Did you hear?", "No!", "Ha ha!", "Really?", "Lovely day", "Mmm", "And then...", "Oh dear", "Soup!", "Same time tomorrow?", "You look well", "Shh!"]
const CHAT_HUNGRY := ["Hungry?", "Always", "Soon...", "Look up!", "Any news?", "Not yet"]


static func title(i: int) -> String: return "Home" if i < 0 else DB.REGIONS[i].name
static func seed_of(home_seed: int, i: int) -> int: return (home_seed * 7 + (i + 1) * 1013 + 5) & 0x7fffffff


## Which island owns this point: HOME, a region index, or -2 for open sea.
static func at(x: float, z: float) -> int:
	var c := Vector2i(roundi(x / WorldData.SIZE), roundi(z / WorldData.SIZE))
	return HOME if c == Vector2i.ZERO else (CELLS.find(c) if c in CELLS else -2)


static func centre(i: int) -> Vector3:
	return Vector3.ZERO if i < 0 else Vector3(CELLS[i].x, 0, CELLS[i].y) * WorldData.SIZE
