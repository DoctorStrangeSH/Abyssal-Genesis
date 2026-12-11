extends RefCounted
## Abyssal Genesis definitions (vertical slice). Immutable data, read through registry.gd.
## Every id is permanent: "<kind>.<name>". Never reuse an id; renames go to RENAMED.
## Player-facing strings are English source keys, shown with Loc.t(...).
## Numbers are first-pass placeholders until stage 04 balance (GDD 4.1, 5, 6, 8; Narrative Bible 10).

const SCHEMA := 3

## old id -> new id, applied when loading saves (TECH_SPEC 2.4)
const RENAMED := {}

## Economy constants (GDD 5). Rates are per second.
const ECONOMY := {
	"start": {"resource.biomass": 120.0, "resource.energy": 40.0, "resource.genome": 20.0},
	"channel_cost": {"resource.biomass": 2},
	"core_hall_cap": 5,   # Design 5.3: the Core's hall holds this many structures; the rest of the dungeon must be used
	"reabsorb_refund": 0.5,        # share of the organ's cost returned when the player reabsorbs it
	"digest_speed": 3.0,           # body mass digested per second by one Stomach
	"regen_heal": 2.0,             # hp per second healed by Regenerative Tissue on each organ in range
	"regen_range": 3,              # cells (Chebyshev) from any cell of the tissue
	"regen_cost": 0.25,            # biomass per hp healed
	"impulse_base_cap": 3.0,
	"impulse_cap_per_node": 2.0,
}

## Bodies the Stomach can digest (combat adds these from stage 07; the sandbox drops them for testing).
const BODIES := {
	"body.pilgrim": {"name": "Pilgrim's remains", "mass": 30.0, "yield": {"resource.biomass": 30.0, "resource.genome": 6.0}},
	"body.knight": {"name": "Knight's remains", "mass": 45.0, "yield": {"resource.biomass": 40.0, "resource.genome": 8.0}},
	"body.burner": {"name": "Burner Priest's remains", "mass": 35.0, "yield": {"resource.biomass": 28.0, "resource.genome": 10.0}},
	"body.spore": {"name": "Spore-grown remains", "mass": 30.0, "yield": {"resource.biomass": 18.0, "resource.genome": 14.0}},
	"body.note": {"name": "Crystal shard", "mass": 5.0, "yield": {"resource.genome": 6.0}},
	"body.zealot": {"name": "Zealot's robe and hymnal", "mass": 30.0, "yield": {"resource.biomass": 22.0, "resource.genome": 12.0}},
	"body.echo": {"name": "A fading memory", "mass": 5.0, "yield": {"resource.genome": 8.0}},
	"body.brood": {"name": "Warm ash", "mass": 15.0, "yield": {"resource.biomass": 26.0, "resource.genome": 2.0}},
	"body.archivist": {"name": "Archivist's notes and robe", "mass": 30.0, "yield": {"resource.biomass": 20.0, "resource.genome": 14.0}},
	"body.sentinel": {"name": "Sentinel's brass shell", "mass": 40.0, "yield": {"resource.biomass": 20.0, "resource.genome": 16.0}},
	"body.seeker": {"name": "Seeker's remains", "mass": 25.0, "yield": {"resource.biomass": 22.0, "resource.genome": 8.0}},
}

const RESOURCES := {
	"resource.biomass": {"name": "Essence", "desc": "Magic drawn from the fallen and the old stones. Raises structures, summons creatures, mends walls."},
	"resource.energy": {"name": "Mana", "desc": "The Core's flow along the rune channels. Pays upkeep for structures, creatures and kept minds."},
	"resource.ore": {"name": "Deep Ore", "desc": "Heavy ore from the seams in the far halls. Strengthens structures and feeds the Rune Forge."},
	"resource.genome": {"name": "Evolution Shards", "desc": "Splinters of old magic. Spent on evolution traits, rituals and new creatures."},
}

const ORGANS := {
	"organ.heart": {
		"name": "Abyss Core", "desc": "The core of this sprout. If it shatters, the sprout fades.",
		"category": "central", "footprint": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"cost": {}, "hp": 400, "upkeep": {}, "produces": {"resource.energy": 4.0, "resource.biomass": 0.6},   # ore strengthens it further (Design 5.2)
		"storage": {"resource.biomass": 300, "resource.energy": 100, "resource.genome": 120, "resource.ore": 150},
		"needs_channel": false, "ability": "nightfall", "slots": 2, "rune_slots": 2, "socket": "guard", "resist": {}, "weak": {"holy": 0.25},
		"turret": {"range": 4.5, "damage": 7.0, "period": 1.0},   # Design 6.3: the Core's last stand (its hall holds few defenders)
	},
	"organ.stomach": {
		"name": "Soul Cauldron", "desc": "Turns the remains of the fallen into essence and evolution shards.",
		"category": "digestive", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 20}, "hp": 120, "upkeep": {"resource.energy": 0.5}, "produces": {},
		"needs_channel": true, "ability": "rapid_digest", "slots": 1, "rune_slots": 1, "socket": "craft", "resist": {"poison": 0.5}, "weak": {"fire": 0.25},
		"vein_bonus": {"resource.biomass": 0.6}, "vein_tissue": 4,   # Root Passages: an essence vein feeds the altar
	},
	"organ.incubator": {
		"name": "Summoning Gate", "desc": "Calls creatures out of essence and shards. Shows the likely traits of each summon.",
		"category": "production", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 30}, "hp": 100, "upkeep": {"resource.energy": 1.0}, "produces": {},
		"needs_channel": true, "ability": "urgent_brood", "slots": 1, "rune_slots": 2, "socket": "war", "resist": {}, "weak": {"fire": 0.25},
		"vein_bonus": {"resource.genome": 0.25}, "vein_tissue": 7,   # Mushroom Depths: spore caps feed the Gate
		"summoner": true,
	},
	# Design 5.4: nests decide which creatures a sprout can call at all
	"organ.hunter_nest": {
		"name": "Hunter's Nest", "desc": "Calls the hunters: Skeleton Warriors, Mimics, Wailing Skulls, Bone Reapers, Ember Salamanders, Kindred Echoes. Its brood comes faster and strikes harder.",
		"category": "production", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 45, "resource.genome": 10}, "hp": 140, "upkeep": {"resource.energy": 0.8}, "produces": {},
		"summoner": true, "rune_slots": 1, "socket": "war", "weak": {"fire": 0.25},
		"nest": ["species.devourer", "species.nerve_stalker", "species.skull", "species.reaper", "species.salamander", "species.echo_kin"],
		"nest_speed": 1.3, "born_atk": 0.15,
	},
	"organ.bone_cradle": {
		"name": "Bone Cradle", "desc": "Calls the guardians: Stone Golems, Brass Thralls, Crystal Sentinels, Lantern Sprites. Each call also takes deep ore; its brood is much tougher.",
		"category": "production", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 50, "resource.genome": 10}, "hp": 200, "upkeep": {"resource.energy": 0.8}, "produces": {},
		"summoner": true, "rune_slots": 1, "socket": "war",
		"nest": ["species.bone_crawler", "species.thrall", "species.crystal_guard", "species.lantern"],
		"nest_cost": {"resource.ore": 4}, "born_hp": 0.35,
	},
	# Design 5.8: risky machines (power with a price you see)
	"organ.sacrifice_altar": {
		"name": "Altar of Sacrifice", "desc": "Gives up one of your creatures standing beside it and returns twice what it cost to summon, and some mana. Your army grows thinner.",
		"category": "special", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 30, "resource.genome": 5}, "hp": 120, "upkeep": {"resource.energy": 0.2}, "produces": {},
		"sacrifice": {"radius": 3.0, "mult": 2.0, "mana": 15.0},
	},
	"organ.parasite_heart": {
		"name": "Parasite Heart", "desc": "Copies 60% of what the richest structure beside it makes. Eats essence all the time, even when there is nothing to copy.",
		"category": "special", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 40, "resource.genome": 10}, "hp": 100, "upkeep": {"resource.biomass": 0.8}, "produces": {},
		"parasite": 0.6,
	},
	"organ.guard_post": {
		"name": "Guard Post", "desc": "Calls up to three creatures into free posts in this hall. Never overrides your manual assignments.",
		"category": "defense", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 25}, "hp": 120, "upkeep": {"resource.energy": 0.3}, "produces": {},
		"guards": 3,
		"rune_slots": 1, "socket": "guard",
	},
	"organ.fungal_womb": {
		"name": "Fungal Womb", "desc": "Calls the spore folk: Puffcaps, Oozes, Soul Wisps. Each of its brood bursts into a poison cloud when it falls. Works half as fast again in the Mushroom Depths.",
		"category": "production", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 40, "resource.genome": 12}, "hp": 130, "upkeep": {"resource.energy": 0.7}, "produces": {},
		"summoner": true, "rune_slots": 1, "socket": "war", "weak": {"fire": 0.35},
		"nest": ["species.puffcap", "species.blood_tick", "species.lymphatic"],
		"nest_speed": 1.15, "born_burst": 18.0, "biome_bonus": {"biome.fungal": 1.5},
	},
	"organ.gene_chamber": {
		"name": "Genetic Chamber", "desc": "Creatures summoned at a Gate or nest within 2 cells of it are born 15% stronger: more health, harder blows.",
		"category": "production", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 40, "resource.genome": 15}, "hp": 110, "upkeep": {"resource.energy": 0.6}, "produces": {},
		"gene_boost": {"radius": 2.5, "mult": 0.15},
	},
	"organ.soul_well": {
		"name": "Soul Well", "desc": "Draws mana from your creatures resting within 3 cells: 0.12 a second for each, up to eight. Keep the army close to it.",
		"category": "production", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 30, "resource.genome": 6}, "hp": 90, "upkeep": {}, "produces": {},
		"soul_well": {"radius": 3.0, "mana": 0.12, "cap": 8},
		"rune_slots": 1, "socket": "craft",
	},
	"organ.spore_harvester": {
		"name": "Spore Harvester", "desc": "Gathers evolution shards from spores and spore caps within 2 cells. Worth building only where spores grow.",
		"category": "production", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 25}, "hp": 80, "upkeep": {"resource.energy": 0.2}, "produces": {},
		"spore_harvest": {"radius": 2.0, "per_cell": 0.03, "cap": 0.3},
	},
	"organ.alchemy_furnace": {
		"name": "Alchemy Furnace", "desc": "Burns deep ore and essence into a summoning draught: every Gate and nest summons a third faster while it works.",
		"category": "production", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 45, "resource.ore": 20}, "hp": 140, "upkeep": {"resource.ore": 0.12, "resource.biomass": 0.4}, "produces": {},
		"furnace": 0.33,
		"rune_slots": 1, "socket": "craft",
	},
	"organ.thorn_wall": {
		"name": "Thorn Wall", "desc": "A cheap, tough wall of bone thorns. Whoever strikes it is hurt by a third of the blow. It may narrow a hall but never close a passage.",
		"category": "defense", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 20}, "hp": 260, "upkeep": {}, "produces": {},
		"thorn_share": 0.35,
	},
	"organ.symbiont": {
		"name": "Ancient Symbiont", "desc": "The structures touching it work 40% better. At the start of every wave it feeds on one of them, taking a quarter of its health.",
		"category": "special", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 50, "resource.genome": 15}, "hp": 120, "upkeep": {"resource.energy": 0.3}, "produces": {},
		"symbiont": {"mult": 1.4, "bite": 0.25},
	},
	"organ.void_engine": {
		"name": "Void Engine", "desc": "Every second wave it pulls a creature of any line out of the void for free, even one you have not opened. The void answers too: two elite knights join that wave.",
		"category": "special", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 60, "resource.genome": 20, "resource.ore": 10}, "hp": 110, "upkeep": {"resource.energy": 0.8}, "produces": {},
		"void": {"period": 2, "elite": "enemy.knight", "elites": 2, "elite_hp": 1.5},
	},
	"organ.fusion_chamber": {
		"name": "Fusion Chamber", "desc": "Fuses the two strongest creatures of different lines within 3 cells into one hybrid: the first line's body, 60% of the second's health and strength, and its gifts (reach, cleave, wading).",
		"category": "special", "footprint": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		"cost": {"resource.biomass": 80, "resource.genome": 30, "resource.ore": 30}, "hp": 220, "upkeep": {"resource.energy": 0.6}, "produces": {},
		"fusion": {"radius": 3.0, "share": 0.6, "cost": {"resource.energy": 20.0, "resource.genome": 10.0}},
	},
	"organ.bone_turret": {
		"name": "Bone Turret", "desc": "Shoots the nearest invader within 4 cells. Guards a far hall when your creatures are busy elsewhere.",
		"category": "defense", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 35}, "hp": 160, "upkeep": {"resource.energy": 0.4}, "produces": {},
		"turret": {"range": 4.0, "damage": 9.0, "period": 1.4},
		"rune_slots": 1, "socket": "guard",
	},
	"organ.nerve_node": {
		"name": "Resonance Tower", "desc": "Generates magic impulses and extends the reach of your commands.",
		"category": "transport", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 15, "resource.genome": 5}, "hp": 70, "upkeep": {"resource.energy": 0.5},
		"produces": {"impulse": 0.2}, "needs_channel": true, "ability": "impulse_wave", "slots": 1, "rune_slots": 2, "socket": "guard",
		"resist": {}, "weak": {"holy": 0.25},
	},
	"organ.sensor": {
		"name": "Seer's Orb", "desc": "Foresees invasions and reveals nearby halls. Its Call chooses which faction you lure.",
		"category": "sensory", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 15}, "hp": 60, "upkeep": {"resource.energy": 0.5}, "produces": {},
		"needs_channel": true, "ability": "call", "slots": 1, "rune_slots": 1, "socket": "guard", "resist": {}, "weak": {"physical": 0.25},
	},
	"organ.voss_shard": {
		"name": "Voss-beta's fragment", "desc": "A speaking-stone with a piece of Elian Voss in it. It hums her notes and gives you mana. The Archivists want it more than any rune.",
		"category": "relic", "footprint": [Vector2i(0, 0)],
		"cost": {}, "hp": 220, "upkeep": {}, "produces": {"resource.energy": 0.7},
		"needs_channel": false, "slots": 0, "rune_slots": 0, "resist": {}, "weak": {},
	},
	"organ.mana_crystal": {
		"name": "Mana Crystal", "desc": "Draws mana from the deep. Grows half as strong again on a crystal vein.",
		"category": "energy", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 40}, "hp": 70, "upkeep": {}, "produces": {"resource.energy": 1.6},
		"vein_bonus": {"resource.energy": 0.8}, "vein_tissue": [1, 10],   # Catacombs: crystal vein; White Labs: an old battery
		"needs_channel": true, "ability": "", "slots": 1, "rune_slots": 1, "socket": "craft", "resist": {}, "weak": {"physical": 0.25},
	},
	"organ.ore_drill": {
		"name": "Deep Drill", "desc": "Stands on a seam of deep ore in a far hall and mines it until the seam runs dry.",
		"category": "extraction", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 30}, "hp": 140, "upkeep": {"resource.energy": 0.6}, "produces": {},
		"requires_tissue": 23, "ore_drill": true,
		"rune_slots": 1, "socket": "craft",
	},
	"organ.rune_forge": {
		"name": "Rune Forge", "desc": "Turns deep ore and mana into a new rune every little while.",
		"category": "production", "footprint": [Vector2i(0, 0), Vector2i(1, 0)],
		"cost": {"resource.biomass": 50}, "hp": 160, "upkeep": {"resource.energy": 0.4}, "produces": {},
		"rune_forge": true,
		"rune_slots": 1, "socket": "craft",
	},
	"organ.regen_tissue": {
		"name": "Fountain of Renewal", "desc": "Slowly mends structures and channels around it.",
		"category": "support", "footprint": [Vector2i(0, 0)],
		"cost": {"resource.biomass": 25}, "hp": 80, "upkeep": {"resource.energy": 0.5}, "produces": {},
		"needs_channel": true, "ability": "emergency_regen", "slots": 1, "rune_slots": 1, "socket": "guard", "resist": {}, "weak": {"fire": 0.5},
	},
}

const SPECIES := {
	"species.bone_crawler": {
		"name": "Stone Golem", "desc": "Carved from the dungeon's own stone. Holds a corridor while others strike.",
		"role": "defender", "stats": {"hp": 90, "atk": 6, "armor": 4, "speed": 0.6, "sight": 4.0, "upkeep": 0.3},
		"traits": ["trait.bone_armor"], "breed": {"kind": "egg", "time": 20.0, "cost": {"resource.biomass": 18}},
	},
	"species.blood_tick": {
		"name": "Ooze", "desc": "Drains life and poisons whatever it touches.",
		"role": "parasite", "stats": {"hp": 30, "atk": 4, "armor": 0, "speed": 1.2, "sight": 8.0, "upkeep": 0.1},
		"traits": ["trait.drain", "trait.infect"], "breed": {"kind": "division", "time": 10.0, "cost": {"resource.biomass": 8}},
	},
	"species.devourer": {
		"name": "Skeleton Warrior", "desc": "Finishes wounded enemies and heals on kills. Early trophies toughen it, but it does not replace a defender.",
		"role": "hunter", "stats": {"hp": 60, "atk": 12, "armor": 1, "speed": 1.0, "sight": 10.0, "upkeep": 0.4},
		"traits": ["trait.execute", "trait.grow_on_kill"], "breed": {"kind": "egg", "time": 25.0, "cost": {"resource.biomass": 25, "resource.genome": 5}},
	},
	"species.nerve_stalker": {
		"name": "Mimic", "desc": "A treasure chest until it bites. The first bite lands hardest.",
		"role": "ambusher", "stats": {"hp": 45, "atk": 10, "armor": 0, "speed": 1.1, "sight": 3.5, "upkeep": 0.3},
		"traits": ["trait.stealth", "trait.first_strike"], "breed": {"kind": "egg", "time": 22.0, "cost": {"resource.biomass": 20, "resource.genome": 8}},
	},
	"species.lymphatic": {
		"name": "Soul Wisp", "desc": "Heals wounded allies. Restoring 24 HP during a wave earns 3 XP once per wave.",
		"role": "support", "stats": {"hp": 50, "atk": 2, "armor": 1, "speed": 0.8, "sight": 6.0, "upkeep": 0.2},
		"traits": ["trait.heal_aura"], "breed": {"kind": "spore", "time": 18.0, "cost": {"resource.biomass": 15, "resource.genome": 3}},
	},
	# Opened by rooting a biome (campaign.rooted): each answers a problem that biome taught you.
	"species.skull": {
		"name": "Wailing Skull", "desc": "A floating skull that wails bolts of cold light from afar. Frail; keep it behind a Golem. Floats over water.",
		"role": "hunter", "stats": {"hp": 26, "atk": 7, "armor": 0, "speed": 1.1, "sight": 7.0, "upkeep": 0.25},
		"range": 3.5, "wades": true, "damage": "frost",
		"traits": [], "home": "organ.hunter_nest", "breed": {"kind": "spore", "time": 16.0, "cost": {"resource.biomass": 14, "resource.genome": 4}},
		"unlock": "biome.catacombs",
	},
	"species.reaper": {
		"name": "Bone Reaper", "desc": "A skeleton with a great scythe. Every swing cuts all invaders around its target. Slow.",
		"role": "hunter", "stats": {"hp": 75, "atk": 11, "armor": 2, "speed": 0.8, "sight": 6.0, "upkeep": 0.45},
		"cleave": 0.6,
		"traits": [], "home": "organ.hunter_nest", "breed": {"kind": "egg", "time": 26.0, "cost": {"resource.biomass": 28, "resource.genome": 8}},
		"unlock": "biome.roots",
	},
	"species.thrall": {
		"name": "Brass Thrall", "desc": "A Protocol Sentinel that now keeps your order. Heavy armour, wades through water at full speed; its blows stun whoever stands in water.",
		"role": "defender", "stats": {"hp": 110, "atk": 8, "armor": 5, "speed": 0.75, "sight": 4.5, "upkeep": 0.4},
		"wades": true, "shock_stun": 1.0, "damage": "lightning",
		"traits": [], "home": "organ.bone_cradle", "breed": {"kind": "egg", "time": 28.0, "cost": {"resource.biomass": 30, "resource.genome": 10}},
		"unlock": "biome.mines",
	},
	"species.puffcap": {
		"name": "Puffcap", "desc": "A small walking mushroom from Ivara's grottoes. Mends creatures near it, and its spores poison whatever it touches.",
		"role": "support", "stats": {"hp": 40, "atk": 3, "armor": 0, "speed": 0.8, "sight": 6.0, "upkeep": 0.2},
		"damage": "poison",
		"traits": ["trait.heal_aura", "trait.infect"], "home": "organ.fungal_womb", "breed": {"kind": "spore", "time": 18.0, "cost": {"resource.biomass": 16, "resource.genome": 5}},
		"unlock": "biome.fungal",
	},
	"species.lantern": {
		"name": "Lantern Sprite", "desc": "A spark from an old EDEN lamp. Throws lightning from afar and floats over water. Very frail.",
		"role": "hunter", "stats": {"hp": 24, "atk": 6, "armor": 0, "speed": 1.2, "sight": 7.5, "upkeep": 0.25},
		"range": 4.0, "wades": true, "damage": "lightning",
		"traits": [], "home": "organ.bone_cradle", "breed": {"kind": "spore", "time": 16.0, "cost": {"resource.biomass": 16, "resource.genome": 6}},
		"unlock": "biome.labs",
	},
	"species.salamander": {
		"name": "Ember Salamander", "desc": "Born in the ash. Walks through fire unharmed and bites with it.",
		"role": "hunter", "stats": {"hp": 55, "atk": 10, "armor": 1, "speed": 1.15, "sight": 7.0, "upkeep": 0.35},
		"fireproof": true, "damage": "fire",
		"traits": [], "home": "organ.hunter_nest", "breed": {"kind": "egg", "time": 22.0, "cost": {"resource.biomass": 22, "resource.genome": 6}},
		"unlock": "biome.ash",
	},
	"species.crystal_guard": {
		"name": "Crystal Sentinel", "desc": "A guardian grown from a singing crystal. The heaviest wall you can summon, and the slowest.",
		"role": "defender", "stats": {"hp": 130, "atk": 7, "armor": 6, "speed": 0.55, "sight": 4.5, "upkeep": 0.45},
		"damage": "frost",
		"traits": ["trait.bone_armor"], "home": "organ.bone_cradle", "breed": {"kind": "egg", "time": 30.0, "cost": {"resource.biomass": 32, "resource.genome": 10}},
		"unlock": "biome.crystal",
	},
	"species.echo_kin": {
		"name": "Kindred Echo", "desc": "One of the six hundred who chose to stay with you. Quick and unseen until it strikes.",
		"role": "ambusher", "stats": {"hp": 30, "atk": 9, "armor": 0, "speed": 1.5, "sight": 4.0, "upkeep": 0.2},
		"traits": ["trait.stealth", "trait.first_strike"], "home": "organ.hunter_nest", "breed": {"kind": "spore", "time": 14.0, "cost": {"resource.biomass": 12, "resource.genome": 6}},
		"unlock": "biome.nerve",
	},
}

## Zero (Ren): the unique avatar, not bred (Narrative Bible 6.2, GDD 6). Adapted from Fallen Below's Bone Warden:
## stats of Marrowgrave, growth from kills, Bone Storm as the active ability.
const ZERO := {
	"species.zero": {
		"name": "Zero", "desc": "A child's silhouette in a bone mask. He fights for you because he believes you are his younger brother.",
		"role": "avatar", "stats": {"hp": 70, "atk": 6, "armor": 0, "speed": 1.3, "sight": 9.0, "upkeep": 0.3},
		"traits": [], "embody_cost": {"resource.biomass": 40, "resource.genome": 10},
		"xp_per_kill": 4, "xp_levels": [10, 25, 45, 70, 100],
		"level_up": {"hp": 0.12, "atk": 1.0, "heal": 0.3},
		"storm": {"name": "Bone Storm", "desc": "Double damage to every invader next to Zero.", "cooldown": 20.0, "radius": 1.5, "mult": 2.0},
		"leash": 14.0,
	},
}

## Creature behaviour constants (GDD 6). Distances in cells, times in seconds.
const AI := {
	"move_speed": 2.0,         # cells per second at speed 1.0
	"attack_range": 1.5,
	"attack_period": 1.0,
	"repath": 1.0,
	"stuck_time": 4.0,         # no progress this long -> re-path, then drop the target
	"retreat_hp": 0.3,
	"recover_hp": 0.8,
	"recover_rate": 0.03,      # share of max hp per second while resting at home
	"defender_leash": 5.0,
	"alert_time": 3.0,         # an attacked organ calls defenders for this long
	"alert_radius": 10.0,
	"heal_rate": 4.0,          # Lymphatic: hp per second to one ally in range
	"heal_range": 2.0,
	"drain": 0.5,
	"infect_dps": 1.5,
	"infect_time": 4.0,
	"execute_below": 0.4,
	"execute_bonus": 0.5,
	"gorge_hp": 5.0,
	"gorge_cap": 30.0,  # permanent trophy HP, separate from level and gear
	"wisp_practice_hp": 24.0,  # actual restored health for one regular kill’s XP per wave
	"rehide_time": 5.0,
	"starve_dps": 1.0,
}

const TRAITS := {
	"trait.bone_armor": {"name": "Stone skin", "desc": "Physical damage taken is reduced."},
	"trait.drain": {"name": "Drain", "desc": "Heals for part of the damage dealt."},
	"trait.infect": {"name": "Poison", "desc": "Hits poison the target."},
	"trait.execute": {"name": "Execute", "desc": "Deals extra damage to wounded targets."},
	"trait.grow_on_kill": {"name": "Trophies", "desc": "A kill heals 5 HP. The first six kills also grant +5 maximum HP each."},
	"trait.stealth": {"name": "Disguise", "desc": "Looks like treasure until it attacks, unless the enemy can see hidden things."},
	"trait.first_strike": {"name": "Ambush", "desc": "The first attack from disguise deals double damage."},
	"trait.heal_aura": {"name": "Mending", "desc": "Heals nearby creatures and channels."},
	"trait.ash_carapace": {"name": "Ash Carapace", "desc": "A rare union of stone and ember: fire cannot harm it.", "effect": {"resist": {"fire": 0.5}}, "rare": true},
}

## Every mutation has a cost and a drawback (GDD 8). A mutation is applied to a line:
## a species strain (all living members and future broods) or an organ type (all such organs).
## "effect" applies to creatures, "organ_effect" to organs (with its own drawback text).
## "inherit": dominant = always passed to offspring, recessive = with GENETICS.recessive_chance.
const MUTATIONS := {
	"mutation.bone_plate": {"name": "Stone Plating", "desc": "+3 armour.", "drawback": "-15% speed.",
		"organ_desc": "Takes 30% less physical damage.", "organ_drawback": "+0.2 mana upkeep.",
		"targets": ["species", "organ"], "slots": 1, "cost": {"resource.genome": 10}, "inherit": "dominant",
		"requires": [], "excludes": ["mutation.swift_tendons"],
		"effect": {"armor": 3.0, "speed_mult": 0.85}, "organ_effect": {"resist": {"physical": 0.3}, "upkeep": 0.2}},
	"mutation.acid_blood": {"name": "Thorn Aura", "desc": "Attackers take 3 damage when they hit.", "drawback": "-10% maximum health.",
		"targets": ["species"], "slots": 1, "cost": {"resource.genome": 12}, "inherit": "dominant",
		"requires": [], "excludes": [], "effect": {"thorns": 3.0, "hp_mult": 0.9}},
	"mutation.fireproof_shell": {"name": "Ember Ward", "desc": "Fire damage halved.", "drawback": "Healing received -25%.",
		"organ_desc": "Fire damage halved.", "organ_drawback": "Healing received -25%.",
		"targets": ["species", "organ"], "slots": 1, "cost": {"resource.genome": 14}, "inherit": "dominant",
		"requires": [], "excludes": [],
		"effect": {"resist": {"fire": 0.5}, "heal_mult": 0.75}, "organ_effect": {"resist": {"fire": 0.5}, "heal_mult": 0.75}},
	"mutation.swift_tendons": {"name": "Wind Step", "desc": "+30% speed.", "drawback": "-1 armour.",
		"targets": ["species"], "slots": 1, "cost": {"resource.genome": 8}, "inherit": "recessive",
		"requires": [], "excludes": ["mutation.bone_plate"], "effect": {"speed_mult": 1.3, "armor": -1.0}},
	"mutation.spore_sac": {"name": "Frost Burst", "desc": "On death a burst of frost slows nearby invaders by half for 4 s.", "drawback": "+20% essence cost to summon.",
		"targets": ["species"], "slots": 1, "cost": {"resource.genome": 10}, "inherit": "recessive",
		"requires": [], "excludes": [], "effect": {"spores": true, "breed_cost_mult": 1.2}},
	"mutation.dark_sight": {"name": "Truesight", "desc": "Sees hidden enemies.", "drawback": "Takes +25% holy damage.",
		"targets": ["species"], "slots": 1, "cost": {"resource.genome": 9}, "inherit": "recessive",
		"requires": [], "excludes": [], "effect": {"sees_hidden": true, "weak": {"holy": 0.25}}},
	"mutation.regenerative_tissue": {"name": "Renewal", "desc": "Regenerates 1% health per second.", "drawback": "+0.3 mana upkeep.",
		"organ_desc": "Regenerates 1% health per second.", "organ_drawback": "+0.3 mana upkeep.",
		"targets": ["species", "organ"], "slots": 1, "cost": {"resource.genome": 12}, "inherit": "recessive",
		"requires": [], "excludes": [],
		"effect": {"regen": 0.01, "upkeep": 0.3}, "organ_effect": {"regen": 0.01, "upkeep": 0.3}},
	"mutation.dense_tissue": {"name": "Fortitude", "desc": "+25% maximum health.", "drawback": "-10% damage.",
		"organ_desc": "+25% maximum health.", "organ_drawback": "+0.2 mana upkeep.",
		"targets": ["species", "organ"], "slots": 1, "cost": {"resource.genome": 10}, "inherit": "dominant",
		"requires": [], "excludes": [],
		"effect": {"hp_mult": 1.25, "atk_mult": 0.9}, "organ_effect": {"hp_mult": 1.25, "upkeep": 0.2}},
	"mutation.nerve_insulation": {"name": "Rune Ward", "desc": "Immune to stun and the Executioner's dampening.", "drawback": "Magic impulses cost +1 on this target.",
		"organ_desc": "Immune to the Executioner's dampening.", "organ_drawback": "+0.2 mana upkeep.",
		"targets": ["species", "organ"], "slots": 1, "cost": {"resource.genome": 15}, "inherit": "recessive",
		"requires": [], "excludes": [],
		"effect": {"insulated": true, "impulse_cost": 1}, "organ_effect": {"insulated": true, "upkeep": 0.2}},
	"mutation.predator_instinct": {"name": "Hunter's Instinct", "desc": "+25% damage against invaders below half health.", "drawback": "Ignores calls to protect structures.",
		"targets": ["species"], "slots": 1, "cost": {"resource.genome": 11}, "inherit": "recessive",
		"requires": [], "excludes": [], "effect": {"predator": 0.25, "ignores_alarm": true}},
}

## Invasions of the slice (ROADMAP 08): preparation -> wave -> reward (1 of 3 runes) -> ... -> rooted.
## Wave budget grows with the wave number; the "events" RNG stream picks squads, entrances and rewards.
const WAVES := {
	"count": 6,
	"first_prep": 45.0,
	"prep": 30.0,
	"night_scale": 0.2,          # Design 6.2: in the playable run the night (prep) is 5x longer in real time: 2.5 min
	"budget_base": 24.0,
	"budget_per_wave": 16.0,
	"early_ramp": [1.0, 0.7, 0.85],
	"tutorial_waves": 4,         # Design 4.7: the first sprout of a new campaign: 4 waves and the boss
	"tutorial_budget": 0.8,
	"tutorial_boss": 0.6,        # hp and attack of the first boss of a new campaign   # waves 1..3 get this share of the per-wave growth: the sprout needs time to grow
	"spawn_gap": 1.4,
	"cost": {"enemy.pilgrim": 6.0, "enemy.burner": 11.0, "enemy.knight": 14.0},
	"from_wave": {"enemy.pilgrim": 1, "enemy.burner": 2, "enemy.knight": 2},
	"entrances_per_wave": [1, 1, 2, 2, 3, 3],
	"reward_runes": 3,
	"reward_essence": 35.0,
	"rune_weight": {"element": 10.0, "boost": 9.0, "summon": 4.0, "event": 6.0, "transform": 3.0, "craft": 7.0},
	"level2_chance_per_wave": 0.07,
	"boss": "boss.iron_executioner",   # the last wave of the slice
}

## Rune Fusion (docs/RUNES.md). A rune sits in a structure's socket and projects its effect onto
## creatures of the Abyss within the structure's aura (Gate runes follow the Gate's summons anywhere).
## "mana" is the upkeep per second per level. "lv" lists the per-level numbers used by rune_system.gd.
const RUNE_RULES := {
	"max_level": 3,
	"aura": {"organ.heart": 4.0, "organ.nerve_node": 6.0, "default": 3.0},
	"resonance_aura": 2.0,
	"chain_depth": 4,
	"tick_budget": 64,
	"rebirth_delay": 2.0,
	"rebirth_cost": 6.0,
	"summon_species": "species.devourer",
}

const RUNES := {
	"rune.fire": {"name": "Fire", "desc": "Hits set enemies ablaze: %s damage per second for 3 s.", "category": "element", "mana": 0.3, "lv": [2.0, 4.0, 6.0]},
	"rune.ice": {"name": "Ice", "desc": "Hits slow enemies by 40%% for %s s.", "category": "element", "mana": 0.3, "lv": [2.0, 3.0, 4.0]},
	"rune.lightning": {"name": "Lightning", "desc": "Hits leap to %s nearby enemies for 40%% damage.", "category": "element", "mana": 0.4, "lv": [1.0, 2.0, 3.0]},
	"rune.might": {"name": "Might", "desc": "+%s%% attack.", "category": "boost", "mana": 0.2, "lv": [15.0, 30.0, 45.0]},
	"rune.haste": {"name": "Haste", "desc": "+%s%% movement and attack speed.", "category": "boost", "mana": 0.2, "lv": [15.0, 30.0, 45.0]},
	"rune.ward": {"name": "Ward", "desc": "+%s armour.", "category": "boost", "mana": 0.2, "lv": [2.0, 4.0, 6.0]},
	"rune.mending": {"name": "Mending", "desc": "Restores %s%% health per second.", "category": "boost", "mana": 0.3, "lv": [1.0, 2.0, 3.0]},
	"rune.summon": {"name": "Summoning", "desc": "The structure calls a Skeleton Warrior every %s s, up to its level at once.", "category": "summon", "mana": 0.4, "lv": [24.0, 12.0, 8.0]},
	"rune.rebirth": {"name": "Rebirth", "desc": "A fallen creature rises once after 2 s with half health. Costs %s mana.", "category": "event", "mana": 0.3, "lv": [6.0, 6.0, 6.0]},
	"rune.sacrifice": {"name": "Sacrifice", "desc": "On death, bursts for %s damage to nearby enemies.", "category": "event", "mana": 0.2, "lv": [8.0, 16.0, 24.0]},
	"rune.accumulation": {"name": "Accumulation", "desc": "Each kill restores %s mana.", "category": "event", "mana": 0.2, "lv": [1.5, 3.0, 4.5]},
	"rune.spread": {"name": "Spread", "desc": "Burning, chill and poison from a hit also catch %s neighbouring enemy.", "category": "event", "mana": 0.3, "lv": [1.0, 2.0, 3.0]},
	"rune.resonance": {"name": "Resonance", "desc": "Other runes in this structure gain +1 level; its aura reaches %s cells further.", "category": "transform", "mana": 0.5, "lv": [2.0, 2.0, 2.0]},
	"rune.transmute": {"name": "Transmutation", "desc": "Healing above full health becomes a shield (up to %s%% health).", "category": "transform", "mana": 0.2, "lv": [25.0, 35.0, 50.0]},
	"rune.mirror": {"name": "Mirror", "desc": "Copies the strongest rune of the nearest structure within %s cells, one level lower (at least 1).", "category": "transform", "mana": 0.4, "lv": [6.0, 8.0, 10.0]},
	# Design 6.6: runes of the economy, for the sockets of production machines
	"rune.abundance": {"name": "Abundance", "desc": "The machine makes %s%% more.", "category": "craft", "mana": 0.2, "lv": [25.0, 45.0, 65.0]},
	"rune.thrift": {"name": "Thrift", "desc": "The machine's upkeep is %s%% lower.", "category": "craft", "mana": 0.1, "lv": [35.0, 55.0, 75.0]},
	"rune.vigil": {"name": "Vigil", "desc": "The machine mends %s health a second and takes a quarter less damage.", "category": "craft", "mana": 0.1, "lv": [2.0, 4.0, 6.0]},
}

## Design 6.6: every machine has one kind of socket, and a rune goes only where it works.
## war = Gates and nests (runes follow the creatures they call), guard = the Core and defences (an aura
## for creatures nearby; turrets use the elements too), craft = machines of the economy (runes on the machine).
const RUNE_SOCKETS := {
	"war": ["rune.fire", "rune.ice", "rune.lightning", "rune.might", "rune.haste", "rune.ward", "rune.mending",
		"rune.rebirth", "rune.sacrifice", "rune.accumulation", "rune.spread", "rune.resonance", "rune.transmute", "rune.mirror"],
	"guard": ["rune.fire", "rune.ice", "rune.lightning", "rune.might", "rune.haste", "rune.ward", "rune.mending",
		"rune.summon", "rune.sacrifice", "rune.resonance", "rune.transmute", "rune.mirror"],
	"craft": ["rune.abundance", "rune.thrift", "rune.vigil", "rune.resonance", "rune.mirror"],
}
const SOCKET_NAMES := {"war": "Gates and nests", "guard": "the Core and defences", "craft": "economy machines"}

## Two runes active on the same creature fuse (docs/RUNES.md 4). "glow" tints the creature.
const RECIPES := {
	"recipe.plasma": {"name": "Plasma Storm", "desc": "Lightning leaps set their targets ablaze.", "runes": ["rune.fire", "rune.lightning"], "glow": "#ff9a6a"},
	"recipe.rift": {"name": "Thermal Rift", "desc": "+50% damage to enemies that are both burning and slowed.", "runes": ["rune.fire", "rune.ice"], "glow": "#c58cff"},
	"recipe.static_frost": {"name": "Static Frost", "desc": "Lightning leaps one more time and chills its targets.", "runes": ["rune.ice", "rune.lightning"], "glow": "#9fe8ff"},
	"recipe.phoenix": {"name": "Phoenix Flame", "desc": "Rising again unleashes a wave of fire around the creature.", "runes": ["rune.fire", "rune.rebirth"], "glow": "#ffcf6a"},
	"recipe.bone_legion": {"name": "Bone Legion", "desc": "Summoned skeletons burst twice as hard when they fall.", "runes": ["rune.summon", "rune.sacrifice"], "glow": "#e8e0cc"},
	"recipe.undying": {"name": "The Undying", "desc": "Rebirth costs no mana.", "runes": ["rune.accumulation", "rune.rebirth"], "glow": "#8affc9"},
	"recipe.bulwark": {"name": "Living Bulwark", "desc": "Healing beyond full health becomes a shield.", "runes": ["rune.ward", "rune.mending"], "glow": "#a8ffb8"},
	"recipe.discharge": {"name": "Instant Discharge", "desc": "Lightning leaps one more time; the leaps hit harder.", "runes": ["rune.haste", "rune.lightning"], "glow": "#fff07a"},
	"recipe.wildfire": {"name": "Wildfire", "desc": "A burning enemy that dies sets its neighbours ablaze.", "runes": ["rune.fire", "rune.spread"], "glow": "#ff7a4a"},
	"recipe.last_blow": {"name": "Last Blow", "desc": "The death burst is twice as strong and stuns for 1 s.", "runes": ["rune.might", "rune.sacrifice"], "glow": "#ffd2d2"},
}

## Nerve-impulse commands (GDD 9). Reach: within `reach_heart` of the Heart or `reach_node` of a working Nerve Node.
const COMMANDS := {
	"command.focus": {"name": "Focus", "desc": "Creatures near the target attack it and nothing else.", "cost": 1, "cooldown": 2.0, "radius": 7.0, "time": 8.0},
	"command.protect": {"name": "Protect structure", "desc": "Creatures nearby rush to the structure and guard it.", "cost": 1, "cooldown": 4.0, "radius": 10.0, "time": 12.0},
	"command.seal": {"name": "Seal passage", "desc": "A stone wall rises and closes a passage for a while. Invaders must find another way.", "cost": 2, "cooldown": 6.0, "time": 10.0},
	"command.regen": {"name": "Emergency renewal", "desc": "Every working structure restores a fifth of its health at once.", "cost": 3, "cooldown": 30.0, "heal": 0.2, "biomass": 10},
}
const COMMAND_REACH := {"reach_heart": 8.0, "reach_node": 8.0}

## Minds of fallen sentient invaders (GDD 7). Each waits `time` seconds (paused time stops it) for a choice.
const MINDS := {
	"time": 10.0,
	"digest": {"resource.biomass": 10.0, "resource.genome": 5.0},
	"archive_upkeep": 0.2,      # energy per second for every mind kept in this sprout
	"zero_xp": 6,
	"zero_heal": 0.3,
}

## Inheritance rules (GDD 8). Deterministic given the "breeding" RNG stream; results become known recipes.
const GENETICS := {
	"strain_slots": 2,          # mutations per species line
	"zero_slots": 3,
	"recessive_chance": 0.5,
	"combos": [
		{"all": ["mutation.acid_blood", "mutation.regenerative_tissue"], "result": "defect.unstable_flesh", "chance": 1.0},
		{"all": ["mutation.bone_plate", "mutation.fireproof_shell"], "result": "trait.ash_carapace", "chance": 0.25},
	],
	# adaptation (GDD 8 "Адаптивная эволюция")
	"threat_window": 60.0,      # seconds of memory
	"threat_threshold": {"fire": 120.0, "holy": 150.0, "physical": 250.0, "swarm": 5.0},
	"threat_answers": {
		"fire": ["mutation.fireproof_shell"],
		"holy": ["mutation.dense_tissue", "mutation.nerve_insulation"],
		"physical": ["mutation.bone_plate", "mutation.dense_tissue"],
		"swarm": ["mutation.spore_sac", "mutation.acid_blood"],
	},
	"adapt_discount": 0.5,      # adaptations cost half of a deliberate mutation
	"proposal_time": 45.0,
	"reject_cooldown": 60.0,
}

const DEFECTS := {
	"defect.unstable_flesh": {"name": "Unstable Magic", "desc": "Thorns and renewal clash inside it: -20% maximum health.", "effect": {"hp_mult": 0.8}},
}

const FACTIONS := {
	"faction.order": {"name": "Order of Dawn", "desc": "They burn what they cannot understand and carry the light down into the dark."},
	"faction.seekers": {"name": "Free Seekers", "desc": "Treasure hunters from the town above. They do not come for faith: they come for your essence."},
	"faction.spore": {"name": "Children of the Spore", "desc": "Ivara's people. They let the spores in so they would never become light. They want to join the Abyss, not to burn it."},
	"faction.wild": {"name": "Wild Offshoots", "desc": "Parts of the Abyss that grew without a mind. Hungry, and they do not know you."},
	"faction.pure_flame": {"name": "Pure Flame", "desc": "The Order's zealots. They stop their ears with wax and sing hymns so they never hear the song of the deep."},
	"faction.brood": {"name": "Ash Brood", "desc": "Small hot things that crawl out of the ash. What the Abyss becomes when its memory is burned for fuel.",},
	"faction.archivists": {"name": "Archivists", "desc": "Scholars of the old EDEN records. They do not burn the Abyss: they take samples of it, and your runes are the finest samples of all."},
	"faction.chorus": {"name": "The Chorus", "desc": "Six hundred minds kept in the Archive of the deep. They remember everything, and they want to be heard."},
	"faction.protocol": {"name": "Protocol Wardens", "desc": "EDEN's old guardians of brass and runes. They still keep the last order: let no one out."},
}

const ENEMIES := {
	"enemy.pilgrim": {"name": "Pilgrim", "desc": "Scouts the halls. Brings a mind worth keeping.",
		"faction": "faction.order", "goal": "heart", "stats": {"hp": 40, "atk": 3, "armor": 0, "speed": 0.9, "sight": 5.0}, "damage": "physical", "body": "body.pilgrim",
		"counters": [], "sees_hidden": false, "sentient": true},
	"enemy.sapper": {"name": "Order Sapper", "desc": "Comes for the rune channels in your far halls and cuts them. The machines out there fall asleep.",
		"faction": "faction.order", "goal": "channel", "stats": {"hp": 45, "atk": 4, "armor": 0, "speed": 1.1, "sight": 5.0}, "damage": "physical", "body": "body.pilgrim",
		"counters": [], "sees_hidden": false, "sentient": true},
	"enemy.raider": {"name": "Order Raider", "desc": "Skips the Core and goes for the structures in your far halls.",
		"faction": "faction.order", "goal": "outpost", "stats": {"hp": 90, "atk": 11, "armor": 2, "speed": 0.95, "sight": 5.0}, "damage": "physical", "body": "body.knight",
		"counters": [], "sees_hidden": false, "sentient": true},
	"enemy.knight": {"name": "Knight", "desc": "Hallowed blade. Cuts organs open.",
		"faction": "faction.order", "goal": "organ", "stats": {"hp": 110, "atk": 12, "armor": 4, "speed": 0.7, "sight": 5.0}, "damage": "holy", "body": "body.knight",
		"counters": ["holy"], "sees_hidden": false, "sentient": true},
	"enemy.burner": {"name": "Burner Priest", "desc": "Sets organs alight. Sees what hides in the dark.",
		"faction": "faction.order", "goal": "organ", "stats": {"hp": 60, "atk": 8, "armor": 1, "speed": 0.8, "sight": 6.0}, "damage": "fire", "body": "body.burner",
		"counters": ["fire"], "sees_hidden": true, "sentient": true},
	"enemy.seeker": {"name": "Seeker", "desc": "Runs for your Soul Cauldron or the Core, grabs essence and flees for the exit. Catch them and the essence comes back.",
		"faction": "faction.seekers", "goal": "loot", "loot": 25.0, "stats": {"hp": 45, "atk": 4, "armor": 0, "speed": 1.25, "sight": 5.0}, "damage": "physical", "body": "body.seeker",
		"counters": [], "sees_hidden": false, "sentient": true},
	"enemy.brann": {"name": "Brann", "desc": "Captain of the Free Seekers. He does not fight to the death: beaten, he surrenders.",
		"faction": "faction.seekers", "goal": "loot", "loot": 40.0, "surrender": 0.35, "stats": {"hp": 180, "atk": 9, "armor": 2, "speed": 1.05, "sight": 5.0},
		"damage": "physical", "body": "body.seeker", "counters": [], "sees_hidden": false, "sentient": true},
	"enemy.spore_child": {"name": "Spore Child", "desc": "Glows with spores. When it falls it bursts into a new patch of spores.",
		"faction": "faction.spore", "goal": "organ", "stats": {"hp": 55, "atk": 6, "armor": 0, "speed": 0.95, "sight": 5.0}, "damage": "poison", "body": "body.spore",
		"counters": [], "sees_hidden": false, "sentient": true, "burst_spores": 1},
	"enemy.spore_bearer": {"name": "Spore Bearer", "desc": "Slow and huge. Plants spores behind every few steps; Burner Priests burn them away.",
		"faction": "faction.spore", "goal": "organ", "stats": {"hp": 150, "atk": 10, "armor": 2, "speed": 0.6, "sight": 5.0}, "damage": "poison", "body": "body.spore",
		"counters": [], "sees_hidden": false, "sentient": true, "plants_spores": 3},
	"enemy.offshoot": {"name": "Wild Offshoot", "desc": "A mindless sprout of the Abyss. Fast, frail, gnaws at structures. Leaves no mind and no remains.",
		"faction": "faction.wild", "goal": "organ", "stats": {"hp": 30, "atk": 6, "armor": 0, "speed": 1.35, "sight": 4.0}, "damage": "physical",
		"counters": [], "sees_hidden": false, "sentient": false},
	"enemy.note": {"name": "Crystal Note", "desc": "A ringing shard of the lullaby. While it stands, the Guardian is shielded.",
		"faction": "faction.pure_flame", "goal": "none", "stats": {"hp": 45, "atk": 0, "armor": 0, "speed": 0.0, "sight": 0.0}, "damage": "holy", "body": "body.note",
		"counters": [], "sees_hidden": false, "sentient": false, "deaf": true},
	"enemy.echo": {"name": "Memory Echo", "desc": "A memory that walked out of the Archive on its own. Fast and frail; when it fades, it clings to the nearest structure and seizes it for a few seconds.",
		"faction": "faction.chorus", "goal": "organ", "stats": {"hp": 38, "atk": 6, "armor": 0, "speed": 1.4, "sight": 5.0}, "damage": "physical", "body": "body.echo",
		"counters": [], "sees_hidden": true, "sentient": false, "haunt": {"range": 3.0, "time": 4.0}},
	"enemy.zealot": {"name": "Pure Flame Zealot", "desc": "Wax in the ears, a hymn on the lips: the song of the caves does not lull it. Fast and fierce.",
		"faction": "faction.pure_flame", "goal": "organ", "stats": {"hp": 75, "atk": 10, "armor": 1, "speed": 1.2, "sight": 5.0}, "damage": "holy", "body": "body.zealot",
		"counters": [], "sees_hidden": true, "sentient": true, "deaf": true},
	"enemy.brood": {"name": "Ash Brood", "desc": "A fast, frail thing of hot ash. Fire does not hurt it; when it falls, its cell bursts into flame.",
		"faction": "faction.brood", "goal": "organ", "stats": {"hp": 28, "atk": 5, "armor": 0, "speed": 1.4, "sight": 4.0}, "damage": "fire", "body": "body.brood",
		"counters": [], "sees_hidden": false, "sentient": false, "fireproof": true, "ignite_on_death": true},
	"enemy.archivist": {"name": "Archivist", "desc": "Goes for a structure with runes, cuts one rune out as a sample and runs for the exit with it. Kill it before it leaves and the rune comes back to your bag.",
		"faction": "faction.archivists", "goal": "sample", "stats": {"hp": 60, "atk": 5, "armor": 1, "speed": 1.15, "sight": 5.0}, "damage": "physical", "body": "body.archivist",
		"counters": [], "sees_hidden": true, "sentient": true},
	"enemy.sentinel": {"name": "Protocol Sentinel", "desc": "A brass guardian of the old mines. Wades through water at full speed and is never shocked by the current; its blows stun whoever stands in water.",
		"faction": "faction.protocol", "goal": "organ", "stats": {"hp": 100, "atk": 10, "armor": 3, "speed": 0.85, "sight": 5.0}, "damage": "lightning", "body": "body.sentinel",
		"counters": [], "sees_hidden": true, "sentient": false, "wades": true, "shock_stun": 0.8},
}

const BOSSES := {
	"boss.iron_executioner": {
		"name": "Iron Executioner", "desc": "Brother Kassian. His armour has not let him feel anything for twenty years.",
		"faction": "faction.order", "biome": "biome.catacombs", "stats": {"hp": 1200, "atk": 19, "armor": 8, "speed": 0.6, "sight": 5.0},
		"damage": "holy", "sentient": true, "goal": "organ",
		"phases": [
			{"hp_below": 1.0, "abilities": ["brand_organ"], "telegraph": 2.0, "title": "The Brand",
				"hint": "He marks a structure; two seconds later it burns. Renew it, shield it, or draw him away."},
			{"hp_below": 0.66, "abilities": ["brand_organ", "dampen_nerves"], "telegraph": 2.0, "title": "Dampening",
				"hint": "His armour silences runes around him. Creatures with Rune Ward keep theirs."},
			{"hp_below": 0.33, "abilities": ["unhelmed_fury"], "telegraph": 1.5, "title": "Unhelmed",
				"hint": "He throws off the helmet: weak armour, furious swings that hit everyone around him."},
		],
		"brand": {"cooldown": 6.5, "range": 5.0, "damage": 80.0},
		"dampen_radius": 4.0,
		"fury": {"armor": 2.0, "atk": 1.45, "speed": 1.3, "cleave": 0.5},
		"escort": ["enemy.knight", "enemy.knight", "enemy.burner", "enemy.burner", "enemy.pilgrim", "enemy.pilgrim"],
		"decision": "decision.E2",
	},
	"boss.first_hunger": {
		"name": "First Hunger", "desc": "A wild knot of roots and hunger that never grew a mind. It is what you would be without one.",
		"faction": "faction.wild", "biome": "biome.roots", "stats": {"hp": 1200, "atk": 22, "armor": 4, "speed": 0.75, "sight": 5.0},
		"damage": "physical", "sentient": false, "goal": "organ",
		"phases": [
			{"hp_below": 1.0, "abilities": ["devour"], "telegraph": 0.0, "title": "Gnawing",
				"hint": "It heals from every bite, of creatures and structures alike, and its roots lash everyone around. Strike it from many sides at once, or with fire and frost."},
			{"hp_below": 0.66, "abilities": ["devour", "sprout_offshoots"], "telegraph": 1.5, "title": "Offshoots",
				"hint": "It swells and sheds Wild Offshoots. Kill them before they reach your structures."},
			{"hp_below": 0.33, "abilities": ["starving"], "telegraph": 0.0, "title": "Starving",
				"hint": "It stops healing and rushes for the Core: faster, but easier to wound. Stand between it and the Core."},
		],
		"devour": {"heal": 0.2},
		"lash": 0.4,
		"offshoots": {"cooldown": 8.0, "count": 3},
		"starving": {"speed": 1.5, "atk": 1.3, "vuln": 1.35},
		"escort": ["enemy.offshoot", "enemy.offshoot", "enemy.offshoot", "enemy.offshoot", "enemy.seeker", "enemy.seeker", "enemy.knight", "enemy.knight", "enemy.burner"],
	},
	"boss.keeper": {
		"name": "Keeper-7", "desc": "EDEN's drowned guardian with a fragment of Voss in its core. Its last order is three hundred years old: let no one out.",
		"faction": "faction.protocol", "biome": "biome.mines", "stats": {"hp": 2150, "atk": 20, "armor": 5, "speed": 0.65, "sight": 6.0},
		"damage": "lightning", "sentient": true, "goal": "organ", "wades": true,
		"phases": [
			{"hp_below": 1.0, "abilities": ["flood"], "telegraph": 2.0, "title": "Quarantine",
				"hint": "It floods the halls where your creatures gather: the marked cells turn to water. Keep your creatures on dry stone or spread them out."},
			{"hp_below": 0.66, "abilities": ["flood", "surge"], "telegraph": 1.5, "title": "Current",
				"hint": "It sends current through the water it stands in. Every creature of yours in that water is shocked: get them out when the water glows."},
			{"hp_below": 0.33, "abilities": ["surge", "false_order"], "telegraph": 1.5, "title": "False Orders",
				"hint": "In Voss's voice it orders your creatures in the water to stand still. If you accepted Voss's recipes, wound it deeply and her voice will cancel its order."},
		],
		"flood": {"cooldown": 7.0, "range": 8.0, "radius": 1},
		"surge": {"cooldown": 6.0, "damage": 14.0, "stun": 1.0},
		"false_order": {"cooldown": 10.0, "range": 6.0, "stun": 2.5},
		"cancel_order": 0.25,
		"escort": ["enemy.sentinel", "enemy.sentinel", "enemy.sentinel", "enemy.seeker", "enemy.seeker", "enemy.knight", "enemy.burner"],
	},
	"boss.guardian": {
		"name": "Resonance Guardian", "desc": "A giant crystal that holds the last minutes of a little girl at a door. It sings her lullaby, and the song puts the deep to sleep.",
		"faction": "faction.pure_flame", "biome": "biome.crystal", "stats": {"hp": 2300, "atk": 18, "armor": 6, "speed": 0.5, "sight": 6.0},
		"damage": "holy", "sentient": false, "goal": "organ", "deaf": true,
		"phases": [
			{"hp_below": 1.0, "abilities": ["lullaby"], "telegraph": 2.0, "title": "Lullaby",
				"hint": "It sings: structures near it without runes fall asleep. Runed structures resist the song."},
			{"hp_below": 0.66, "abilities": ["lullaby", "note_shields"], "telegraph": 2.0, "title": "Note Shields",
				"hint": "Crystal notes ring around it: while any note stands, it takes almost no damage. Break the notes first."},
			{"hp_below": 0.33, "abilities": ["last_minutes"], "telegraph": 1.5, "title": "The Last Minutes",
				"hint": "The girl at the door is calling. Your creatures near it freeze to listen; strike between the verses."},
		],
		"lullaby": {"cooldown": 9.0, "range": 6.0, "sleep": 4.0},
		"note_shields": {"cooldown": 14.0, "notes": 3, "reduce": 0.85},
		"last_minutes": {"cooldown": 8.0, "range": 4.0, "stun": 2.0},
		"escort": ["enemy.zealot", "enemy.zealot", "enemy.zealot", "enemy.knight", "enemy.knight", "enemy.pilgrim", "enemy.burner"],
	},
	"boss.chorus": {
		"name": "Chorus of Six Hundred", "desc": "Every mind the Abyss ever kept, singing at once. It does not want the Core: it wants your structures to remember them.",
		"faction": "faction.chorus", "biome": "biome.nerve", "stats": {"hp": 2350, "atk": 16, "armor": 4, "speed": 0.55, "sight": 6.0},
		"damage": "physical", "sentient": false, "goal": "organ",
		"phases": [
			{"hp_below": 1.0, "abilities": ["mass_seize"], "telegraph": 2.0, "title": "Six Hundred Hands",
				"hint": "It reaches for the structures nearest to it and seizes them. Click a seized structure to name the voice inside it and set it free."},
			{"hp_below": 0.66, "abilities": ["mass_seize", "echoes"], "telegraph": 2.0, "title": "Echoes",
				"hint": "Memory echoes break away from it. When an echo fades it seizes the structure next to it: kill them away from your halls."},
			{"hp_below": 0.33, "abilities": ["mass_seize", "hunger_for_names"], "telegraph": 1.5, "title": "Hunger for Names",
				"hint": "Every structure it holds heals it. Name the seized structures, or it will never fall."},
		],
		"mass_seize": {"cooldown": 9.0, "range": 7.0, "count": 2, "time": 8.0},
		"echoes": {"cooldown": 10.0, "count": 3},
		"hunger_for_names": {"heal": 0.006},   # share of max health per second for each seized structure
		"voice_hp": 0.7, "suppress_hp": 1.3,   # decision CH: given a voice it is weaker, suppressed it is stronger
		"escort": ["enemy.echo", "enemy.echo", "enemy.echo", "enemy.echo", "enemy.brood", "enemy.brood", "enemy.knight", "enemy.burner"],
	},
	"boss.drill": {
		"name": "The Morning Star", "desc": "The Order's siege engine: a walking furnace with a dawnstone at its tip. It does not follow the passages: it makes them.",
		"faction": "faction.order", "biome": "biome.drill", "stats": {"hp": 2600, "atk": 24, "armor": 6, "speed": 0.45, "sight": 6.0},
		"damage": "fire", "sentient": false, "goal": "heart", "fireproof": true,
		"phases": [
			{"hp_below": 1.0, "abilities": ["bore"], "telegraph": 2.0, "title": "Boring",
				"hint": "It cuts a new tunnel straight towards the Core. The marked rock turns to passage: meet it where it comes out."},
			{"hp_below": 0.66, "abilities": ["bore", "dawnlight"], "telegraph": 2.0, "title": "Dawnlight",
				"hint": "The dawnstone on its tip flares up and burns every structure close to it. Keep your structures away from its path, or kill it fast."},
			{"hp_below": 0.33, "abilities": ["overheat"], "telegraph": 0.0, "title": "Overheat",
				"hint": "The engine runs red-hot: it moves and strikes faster, but its plates are open and it takes more damage. Throw everything at it."},
		],
		"bore": {"cooldown": 10.0, "length": 6},
		"dawnlight": {"cooldown": 9.0, "radius": 3.0, "damage": 0.18},
		"overheat": {"speed": 1.4, "atk": 1.2, "vuln": 1.3},
		"vael_deal_hp": 0.65, "vael_pilot_hp": 1.2, "kassian_armor": 3.0,
		"escort": ["enemy.knight", "enemy.knight", "enemy.zealot", "enemy.zealot", "enemy.burner", "enemy.archivist", "enemy.pilgrim"],
	},
	"boss.archon": {
		"name": "The Dawn Archon", "desc": "Aurem Sail, once a director of EDEN, now the Archon of the Dawn. Three hundred and eighty years old, kept alive by a dawnstone under his skin.",
		"faction": "faction.order", "biome": "biome.core", "stats": {"hp": 2200, "atk": 20, "armor": 6, "speed": 0.6, "sight": 7.0},
		"damage": "holy", "sentient": true, "goal": "heart", "radiant": true, "deaf": true,
		"phases": [
			{"hp_below": 1.0, "abilities": ["radiance"], "telegraph": 0.0, "title": "Radiance of the Stone",
				"hint": "The light of his stone burns everything of yours close to him, creatures and structures alike. Strike and step back; do not let him stand among your halls."},
			{"hp_below": 0.66, "abilities": ["radiance", "sunburst"], "telegraph": 2.0, "title": "Sunbursts",
				"hint": "He marks a structure. The blast hits creatures and structures in the circle. Spread out key buildings; renew the damaged ones after the hit."},
			{"hp_below": 0.33, "abilities": ["stone_out", "sunburst"], "telegraph": 1.5, "title": "The Stone Taken Out",
				"hint": "He pulls the stone from under his skin. No armour, terrible blows, and he ages before your eyes: every second costs him. Hold him off, and time will finish him."},
		],
		"radiance": {"range": 2.0, "dps": 3.0, "organ_dps": 0.006},
		"sunburst": {"cooldown": 8.0, "range": 8.0, "radius": 2.0, "organ_damage": 0.2, "damage": 18.0},
		"stone_out": {"atk": 1.5, "speed": 1.2, "age": 0.012},
		"aurelia_song": {"cooldown": 12.0, "radius": 5.0, "sleep": 4.0},
		"escort": ["enemy.knight", "enemy.knight", "enemy.zealot", "enemy.zealot", "enemy.burner", "enemy.pilgrim"],
	},
	"boss.voss_reborn": {
		"name": "Voss Reborn", "desc": "The Archivists grew Elian Voss a body from your own stolen samples. She remembers how the interface was written, and she rewrites it.",
		"faction": "faction.archivists", "biome": "biome.drill", "stats": {"hp": 1400, "atk": 14, "armor": 3, "speed": 0.7, "sight": 7.0},
		"damage": "poison", "sentient": true, "goal": "organ",
		"phases": [
			{"hp_below": 1.0, "abilities": ["rewrite"], "telegraph": 1.5, "title": "Rewriting",
				"hint": "She rewrites the creatures around her: they slow down and their own code eats at them. Spread out; do not crowd around her."},
			{"hp_below": 0.5, "abilities": ["rewrite", "assistants"], "telegraph": 1.5, "title": "Assistants",
				"hint": "Archivists come to her call. They go for your runes: catch them before they reach the door."},
			{"hp_below": 0.2, "abilities": ["unstable"], "telegraph": 0.0, "title": "An Unstable Body",
				"hint": "The grown body is failing her: faster, and much easier to wound."},
		],
		"rewrite": {"cooldown": 7.0, "radius": 3.0, "slow": 5.0, "infect": 6.0},
		"assistants": {"cooldown": 12.0, "count": 2},
		"unstable": {"speed": 1.3, "vuln": 1.4},
		"escort": [],
	},
	"boss.void_king": {
		"name": "The Void King", "desc": "Ren, grown up in the dark without a brother. He learned everything from you, and he copies everything you have.",
		"faction": "faction.wild", "biome": "biome.core", "stats": {"hp": 1700, "atk": 18, "armor": 3, "speed": 0.8, "sight": 7.0},
		"damage": "physical", "sentient": true, "goal": "heart", "radiant": true,
		"phases": [
			{"hp_below": 1.0, "abilities": ["mirror"], "telegraph": 0.0, "title": "The Mirror",
				"hint": "He copies your creatures: every few seconds one of them comes out of the dark on his side. The more you have, the more he takes."},
			{"hp_below": 0.2, "abilities": ["child"], "telegraph": 0.0, "title": "A Child Again",
				"hint": "He is nine years old again and asks you to open the door. He no longer fights back."},
		],
		"mirror": {"cooldown": 9.0},
		"escort": [],
	},
	"boss.colossus": {
		"name": "Ash Colossus", "desc": "The walking remains of Garden-1, burned for its memory until only heat was left. What the Abyss becomes if it is mined out.",
		"faction": "faction.brood", "biome": "biome.ash", "stats": {"hp": 2400, "atk": 22, "armor": 4, "speed": 0.6, "sight": 6.0},
		"damage": "fire", "sentient": false, "goal": "organ", "fireproof": true,
		"phases": [
			{"hp_below": 1.0, "abilities": ["ash_rain"], "telegraph": 0.0, "title": "Ash Rain",
				"hint": "Every blow you land shakes off ash that crawls away as Brood. Few strong hits beat many weak ones; frost slows it."},
			{"hp_below": 0.66, "abilities": ["ash_rain", "burning_trail"], "telegraph": 0.0, "title": "Burning",
				"hint": "It sets the floor alight wherever it walks. Quench the fire behind it, or fight it from the side."},
			{"hp_below": 0.33, "abilities": ["eruption"], "telegraph": 2.0, "title": "Eruption",
				"hint": "It glows and erupts: everything around it bursts into flame. Pull back when it glows, strike when it cools."},
		],
		"ash_rain": {"cooldown": 1.2},
		"eruption": {"cooldown": 8.0, "radius": 2},
		"weak": {"frost": 0.35},
		"escort": ["enemy.brood", "enemy.brood", "enemy.brood", "enemy.brood", "enemy.burner", "enemy.burner", "enemy.knight"],
	},
	"boss.tessen": {
		"name": "The Collector", "desc": "Magister Tessen of the Archivists in an EDEN exoskeleton. Around his neck, a shard of dawn-stone with his wife's memory. He wants one universe back, whatever it costs.",
		"faction": "faction.archivists", "biome": "biome.labs", "stats": {"hp": 2200, "atk": 19, "armor": 5, "speed": 0.75, "sight": 6.0},
		"damage": "physical", "sentient": true, "goal": "organ", "spare_at": 0.12,
		"phases": [
			{"hp_below": 1.0, "abilities": ["sample"], "telegraph": 2.0, "title": "Sampling",
				"hint": "He marks a structure with runes; two seconds later he cuts a rune out of it. Pull your creatures onto him or let him hit an empty structure."},
			{"hp_below": 0.66, "abilities": ["sample", "lockdown"], "telegraph": 1.5, "title": "Lockdown",
				"hint": "He seals the bulkheads of the hall where your creatures gather and calls Archivists. Keep some creatures outside that hall."},
			{"hp_below": 0.33, "abilities": ["shard"], "telegraph": 0.0, "title": "The Shard",
				"hint": "The shard on his neck burns: every rune he has stolen makes him stronger. Kill him and they all come back."},
		],
		"sample": {"cooldown": 8.0, "range": 6.0, "damage": 40.0},
		"lockdown": {"cooldown": 14.0, "time": 7.0, "archivists": 2},
		"shard": {"atk_per_rune": 0.15},
		"escort": ["enemy.archivist", "enemy.archivist", "enemy.archivist", "enemy.sentinel", "enemy.knight", "enemy.knight", "enemy.burner"],
	},
	"boss.plague_mother": {
		"name": "Mother of Plague", "desc": "The old bloom at the heart of the grottoes. The Children of the Spore pray to it; Ivara fears it.",
		"faction": "faction.spore", "biome": "biome.fungal", "stats": {"hp": 2050, "atk": 21, "armor": 4, "speed": 0.7, "sight": 6.0},
		"damage": "poison", "sentient": true, "goal": "organ",
		"phases": [
			{"hp_below": 1.0, "abilities": ["spore_cloud"], "telegraph": 2.0, "title": "Spore Cloud",
				"hint": "She throws spores where your creatures crowd: a circle shows where. Spread out, or step out of it."},
			{"hp_below": 0.66, "abilities": ["spore_cloud", "enthrall"], "telegraph": 2.0, "title": "Enthralled",
				"hint": "Your creatures standing on spores fall under her spell and fight for her for a while. Ivara's allies are immune."},
			{"hp_below": 0.33, "abilities": ["bloom"], "telegraph": 1.5, "title": "Bloom",
				"hint": "She takes root and calls Spore Children. On spores she heals, unless she is burning: fire runes stop it."},
		],
		"cloud": {"cooldown": 7.0, "range": 7.0, "radius": 1.6, "dps": 5.0, "time": 4.0},
		"enthrall": {"cooldown": 12.0, "time": 3.0},
		"bloom": {"heal": 0.01, "cooldown": 7.0, "count": 2},
		"escort": ["enemy.spore_child", "enemy.spore_child", "enemy.spore_child", "enemy.spore_bearer", "enemy.knight", "enemy.burner"],
	},
}

const BIOMES := {
	"biome.catacombs": {"name": "Forgotten Catacombs", "desc": "Bone, candles and narrow passages. The old bones are minerals.",
		"act": 1, "boss_id": "boss.iron_executioner", "factions": ["faction.order"], "tiles": "", "rule": "veins"},
	"biome.roots": {"name": "Root Passages", "desc": "Living tunnels of glowing roots. The walls grow: passages close and open between waves.",
		"act": 1, "boss_id": "boss.first_hunger", "factions": ["faction.order", "faction.seekers", "faction.wild"], "tiles": "roots", "rule": "roots",
		"requires": "biome.catacombs",
		"waves": {
			"cost": {"enemy.offshoot": 3.0, "enemy.pilgrim": 6.0, "enemy.seeker": 7.0, "enemy.burner": 11.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.offshoot": 2, "enemy.pilgrim": 1, "enemy.seeker": 1, "enemy.burner": 2, "enemy.knight": 2},
			"budget_base": 36.0, "budget_per_wave": 23.0,
		}},
	"biome.fungal": {"name": "Mushroom Depths", "desc": "Glowing grottoes where spores drift like snow. The spores spread between waves: they poison the Order, and the Abyss too, unless Ivara is your ally.",
		"act": 2, "boss_id": "boss.plague_mother", "factions": ["faction.order", "faction.spore"], "tiles": "fungal", "rule": "spores",
		"requires": "biome.roots",
		"waves": {
			"cost": {"enemy.pilgrim": 6.0, "enemy.spore_child": 8.0, "enemy.burner": 13.0, "enemy.knight": 14.0, "enemy.spore_bearer": 16.0},
			"from_wave": {"enemy.pilgrim": 1, "enemy.spore_child": 1, "enemy.burner": 2, "enemy.knight": 3, "enemy.spore_bearer": 3},
			"budget_base": 28.0, "budget_per_wave": 34.0,
		}},
	"biome.mines": {"name": "Flooded Mines", "desc": "Black water and rusted brass. The water spreads between waves, and the Protocol's pumps send current through it: seize the pumps and the current is yours.",
		"act": 2, "boss_id": "boss.keeper", "factions": ["faction.order", "faction.seekers", "faction.protocol"], "tiles": "mines", "rule": "water",
		"requires": "biome.roots",
		"waves": {
			"cost": {"enemy.pilgrim": 6.0, "enemy.seeker": 7.0, "enemy.burner": 11.0, "enemy.sentinel": 12.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.pilgrim": 1, "enemy.seeker": 1, "enemy.sentinel": 2, "enemy.burner": 2, "enemy.knight": 3},
			"budget_base": 34.0, "budget_per_wave": 45.0,
		}},
	"biome.crystal": {"name": "Crystal Caves", "desc": "Pale blue caves that hum. In every wave the crystals sing: invaders fall asleep, runed structures shine brighter, bare ones doze off.",
		"act": 4, "boss_id": "boss.guardian", "factions": ["faction.pure_flame", "faction.order"], "tiles": "crystal", "rule": "resonance",
		"requires": "biome.labs|biome.ash",
		"waves": {
			"cost": {"enemy.pilgrim": 6.0, "enemy.zealot": 12.0, "enemy.burner": 11.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.pilgrim": 1, "enemy.zealot": 2, "enemy.burner": 2, "enemy.knight": 3},
			"budget_base": 30.0, "budget_per_wave": 50.0,
		}},
	"biome.nerve": {"name": "Nerve Labyrinth", "desc": "Violet halls threaded with living memory. The Chorus of minds you keep reaches up through the threads and seizes structures; name them, or build away from the threads.",
		"act": 4, "boss_id": "boss.chorus", "factions": ["faction.chorus", "faction.brood", "faction.order"], "tiles": "nerve", "rule": "chorus",
		"requires": "biome.crystal",
		"waves": {
			"cost": {"enemy.echo": 4.0, "enemy.brood": 3.0, "enemy.pilgrim": 6.0, "enemy.burner": 11.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.echo": 1, "enemy.brood": 1, "enemy.pilgrim": 1, "enemy.burner": 2, "enemy.knight": 2},
			"budget_base": 38.0, "budget_per_wave": 62.0,
		}},
	"biome.drill": {"name": "Dawn's Drill", "desc": "Red-hot iron and light from above. Before every wave the Order's drills choose where to break through; plug the breach with a structure or defend the new tunnel. Old allies may stand with you.",
		"act": 5, "boss_id": "boss.drill", "factions": ["faction.order", "faction.pure_flame", "faction.archivists"], "tiles": "drill", "rule": "drill",
		"requires": "biome.nerve",
		"waves": {
			"cost": {"enemy.pilgrim": 6.0, "enemy.archivist": 9.0, "enemy.zealot": 10.0, "enemy.burner": 11.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.pilgrim": 1, "enemy.zealot": 2, "enemy.archivist": 2, "enemy.burner": 2, "enemy.knight": 3},
			"budget_base": 38.0, "budget_per_wave": 62.0,
		}},
	"biome.core": {"name": "Primordial Core", "desc": "Warm darkness, roots and starlight: the bottom of everything. The Root sings in verses, and everything alive slows down, invaders most of all, except in the starlight. The Archon comes here himself.",
		"act": 5, "boss_id": "boss.archon", "factions": ["faction.order", "faction.pure_flame"], "tiles": "core", "rule": "root_song",
		"requires": "biome.drill",
		"waves": {
			"cost": {"enemy.pilgrim": 6.0, "enemy.archivist": 9.0, "enemy.zealot": 10.0, "enemy.burner": 11.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.pilgrim": 1, "enemy.zealot": 2, "enemy.archivist": 2, "enemy.burner": 2, "enemy.knight": 3},
			"budget_base": 30.0, "budget_per_wave": 48.0,
		}},
	"biome.ash": {"name": "Ash Depths", "desc": "Hot ash and red light. Fire runs over the floor and burns friend and foe alike; quench it for mana, or let it eat the invaders.",
		"act": 3, "boss_id": "boss.colossus", "factions": ["faction.brood", "faction.order"], "tiles": "ash", "rule": "fire",
		"requires": "biome.labs",
		"waves": {
			"cost": {"enemy.brood": 3.0, "enemy.pilgrim": 6.0, "enemy.burner": 9.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.brood": 1, "enemy.pilgrim": 1, "enemy.burner": 1, "enemy.knight": 2},
			"budget_base": 34.0, "budget_per_wave": 40.0,
		}},
	"biome.labs": {"name": "White Labs", "desc": "Clinical white halls of EDEN under flickering light. The old quarantine seals halls between waves; seize a terminal and you choose which.",
		"act": 3, "boss_id": "boss.tessen", "factions": ["faction.archivists", "faction.protocol", "faction.order"], "tiles": "labs", "rule": "quarantine",
		"requires": "biome.fungal|biome.mines",
		"waves": {
			"cost": {"enemy.pilgrim": 6.0, "enemy.archivist": 9.0, "enemy.burner": 11.0, "enemy.sentinel": 12.0, "enemy.knight": 14.0},
			"from_wave": {"enemy.pilgrim": 1, "enemy.archivist": 1, "enemy.sentinel": 2, "enemy.burner": 2, "enemy.knight": 3},
			"budget_base": 36.0, "budget_per_wave": 47.0,
		}},
}

## Crystal Caves rule (resonance_system.gd): singing crystals (T_SING) sing during waves (telegraphed). Around
## each one: invaders are lulled (stunned) unless deaf; your structures with runes are tuned (rune aura +2);
## your structures without runes fall asleep for a few seconds. Your creatures belong to the deep and only listen.
## One of the seven notes of the lullaby (T_NOTE) lies in every sprout's map: click it to keep it.
const RESONANCE := {
	"period": 10.0, "telegraph": 1.5, "radius": 3.0, "lull": 1.5, "tune": 5.0, "tune_aura": 2.0, "sleep": 3.0, "notes": 7,
}

## Nerve Labyrinth rule (chorus_system.gd): during waves, every `period` s (after `telegraph`) the Chorus seizes one
## structure within `reach` of a living thread for `hold` s; clicking it names the voice (`name_cost` mana) and frees it.
## Invaders on a thread move at `slow`. Decision CH: voice = holds x`voice_hold`, free naming, -`voice_upkeep` mana/s;
## suppress = the period x`suppress_period`.
const CHORUS := {
	"period": 12.0, "telegraph": 2.0, "reach": 2.0, "hold": 8.0, "name_cost": 12.0, "slow": 0.6,
	"voice_upkeep": 0.6, "voice_hold": 0.5, "suppress_period": 1.6,
}

## Primordial Core rule (root_song.gd): during waves the Root sings a verse every `period` s (after `telegraph`) for
## `verse` s: invaders move and strike at `slow` speed (your creatures at `slow_own`: the Root knows its own) unless within `light` cells of starlit roots (T_STAR) or "radiant".
const ROOT_SONG := {"period": 14.0, "telegraph": 2.0, "verse": 5.0, "slow": 0.5, "slow_own": 0.75, "light": 1.6}

## Dawn's Drill rule (drill_system.gd): in preparation the drills plan a straight tunnel (at most `max_len` rock cells)
## from the map edge to the hall nearest the Core (random among the `choices` best). At the wave it opens as a new
## entrance and half the wave uses it, unless a structure stands within one cell of the breach: then it jams and that
## structure loses `jam_damage` of its health. Allies: Ivara heals your creatures (`ivara_regen` of max hp per s),
## Brann's Seekers bring `brann_essence` each wave, the named Chorus stuns the strongest invader every `chorus_period` s.
const DRILL := {
	"max_len": 9, "choices": 3, "jam_damage": 0.4,
	"ivara_regen": 0.01, "brann_essence": 35.0, "chorus_period": 15.0, "chorus_stun": 3.0,
}

## Ash Depths rule (fire_spread.gd): fire on the floor (grid.fire = seconds left) spreads to neighbours and
## burns everyone standing in it (not the fireproof Brood, Colossus and Burner Priests) and structures on it.
## Ember vents flare up during waves (telegraphed); Burner Priests light the floor as they walk; Brood burst
## into flame when they fall. Click a burning cell to quench it for mana; structures with an Ice rune quench
## the fire in their aura. Ash heaps (T_ASH) burn longer.
const FIRE := {
	"burn_time": 6.0, "ash_burn_time": 10.0, "spread_chance": 0.035, "ash_spread_chance": 0.3,
	"unit_dps": 4.0, "organ_dps": 6.0, "vent_period": 11.0, "vent_telegraph": 2.0, "vent_radius": 1,
	"quench_cost": 4.0, "quench_radius": 1, "burner_every": 3,
}

## White Labs rule (quarantine_system.gd): between waves the old quarantine plans to seal the bulkheads of a few
## halls when the next wave starts (shown in preparation). Sealed bulkheads block everyone until the wave is over.
## The plan never cuts an entrance off the Core. A quarantine terminal next to one of your working structures
## lets you rewrite the plan: click a hall's doorway in preparation to seal it or to keep it open.
const QUARANTINE := {
	"halls_base": 1, "halls_per_wave": 0.34, "halls_max": 3,
}

## Flooded Mines rule (water_system.gd): water spreads from the pools between waves (planned and shown in
## preparation; channels and structures dam it). Water slows everyone but Wardens. Protocol pumps send current
## through their connected water every few seconds of a wave: everyone in it is shocked. A pump next to one of your
## working structures is seized: its current strikes only invaders. Lightning runes arc through water.
const WATER := {
	"seed_pools": 3, "pumps": 3, "spread_base": 4, "spread_per_wave": 1.0,
	"slow": 0.7, "pulse_period": 9.0, "telegraph": 1.5, "pulse_damage": 8.0, "pulse_stun": 0.6,
	"seized_mult": 1.5, "arc_range": 4.0, "arc_share": 0.5, "arc_max": 4,
}

## Mushroom Depths rule: spores spread over the floor between waves (planned and shown in preparation).
## On spores: invaders are poisoned and slowed; your creatures too, unless you are allied with Ivara (then they heal).
## Burner Priests burn spores where they walk. Every invader that dies on spores gives evolution shards.
const SPORES := {
	"seed_patches": 4, "spread_base": 6, "spread_per_wave": 1.0,
	"order_dps": 2.5, "order_slow": 0.75, "abyss_dps": 0.4, "ally_heal": 0.4,
	"death_shards": 3.0, "burn_radius": 1,
}

## Root Passages rule: between waves roots grow over some passages and wither away from others.
## The plan for the next wave is shown during preparation; it happens when the wave starts.
const ROOTS := {
	"grow_base": 2, "grow_per_wave": 0.5, "wither": 2,
}

## Key story decisions (Narrative Bible 14.1). Options must match tools/narrative_check.py.
## Story slice pacing and decision effects (Narrative Bible 11, TECH_SPEC NARR-03).
const STORY := {
	"major_per_sprout": 2,
	"whisper_gap": 20.0,          # seconds of game time between whispers
	"whisper_time": 6.0,          # how long a whisper stays on screen
	"aurelia_after_wave": 3,      # Aurelia comes to the wall in the preparation after this wave
	"let_speak_extra": ["enemy.pilgrim", "enemy.pilgrim"],
	"silence_damage": 0.4,        # share of max health lost by the two structures nearest the Core
	"kassian_digest": {"resource.biomass": 60.0, "resource.genome": 15.0},
	"ivara_after_wave": 2,        # Ivara comes in the preparation after this wave of the Mushroom Depths
	"ivara_refuse": {"resource.genome": 25.0},
	"ivara_upkeep": 2.0,          # allied: mana per second her people draw
	"ivara_burners": 4,
	"voss_after_wave": 2,         # Voss-alpha speaks in the preparation after this wave of the Flooded Mines
	"voss_upkeep": 1.0,           # accepted: mana per second her laboratory draws
	"voss_refuse": {"resource.genome": 20.0},
	"tessen_kill": {"resource.biomass": 50.0, "resource.genome": 25.0},
	"voss_beta_after_wave": 1,    # White Labs: Voss-beta asks for shelter in the preparation after this wave (V2)
	"voss_abandon": {"resource.genome": 15.0},
	"a3_crystal": {"resource.genome": 40.0},
	"voss_omega_after_wave": 2,   # Nerve Labyrinth: Voss-omega's confession in the preparation after this wave (V3)
	"v3_archive_memory": 2,
	"v3_erase": {"resource.genome": 35.0},
	"nora_after_wave": 4,         # Nerve Labyrinth: Nora Kane speaks for the Chorus after this wave (CH)
	"vael_after_wave": 2,         # Dawn's Drill: Vael offers her deal in the preparation after this wave (VA)
	"allies_after_wave": 3,       # Dawn's Drill: who came to the siege (shown once)
	"vael_refuse": {"resource.genome": 30.0},
	"z3_door_memory": 2,
	"z3_recording": {"resource.genome": 30.0},
	"a3_gentle_memory": 3,           # allied: the Order sends this many more Burner Priests per wave to purge the heretics
	"expedition_after_wave": 3,   # Act II (Mushroom Depths or Flooded Mines): Aurelia's lost expedition (A1)
	"a1_spare_memory": 2,
	"a1_use": {"resource.biomass": 40.0, "resource.genome": 15.0},
	"a1_bait_share": 3,           # bait: every third enemy of the next wave chases the expedition instead
	"refinery_after_wave": 3,     # Act III (White Labs or Ash Depths): the dawn-stone refinery (A2)
	"a2_show_memory": 2,
	"a2_hide": {"resource.genome": 30.0},
	"voice_after_wave": 4,        # Act III: whose voice the Abyss takes (Z2)
	"z2_own_minds": 30,           # minds kept in the Archive needed for a voice of its own (Bible 6)
	"z2_ren_zero_hp": 25,         # % health for Zero in later sprouts
	"z2_voss_mana": 0.5,
	"z2_own_impulse": 1,
	"brann_wave": 3,              # Brann leads this wave of the Root Passages (while E1 is open)
	"brann_devour": {"resource.biomass": 40.0, "resource.genome": 20.0},
	"tendency": {"h_mid": 0.25, "h_high": 0.6, "zf_balanced": 0.1, "zf_gorged": 0.4},
}

## Design 4.4 (relic_system.gd): relics are found in a sprout and last until it ends, like items in a roguelike.
## Sources: a relic option among the rewards after waves in `RELIC_WAVES`, and Vault halls. "icon" = a sprite id.
const RELICS := {
	"relic.thick_moss": {"name": "Thick Moss", "desc": "Every structure has a quarter more health.", "icon": "organ.regen_tissue"},
	"relic.hungry_altar": {"name": "Hungry Cauldron", "desc": "Soul Cauldrons work half again as fast.", "icon": "organ.stomach"},
	"relic.lantern_eye": {"name": "Lantern Eye", "desc": "You see every coming wave in full, even without a Seer's Orb.", "icon": "organ.sensor"},
	"relic.twin_gate": {"name": "Twin Gate", "desc": "Summoning takes a third less time.", "icon": "organ.incubator"},
	"relic.old_bones": {"name": "Old Bones", "desc": "Your creatures have a fifth more health.", "icon": "species.devourer"},
	"relic.mana_spring": {"name": "Mana Spring", "desc": "+1.5 mana per second.", "icon": "organ.mana_crystal"},
	"relic.trap_oil": {"name": "Machine Oil", "desc": "The old EDEN machinery in your halls strikes twice as hard.", "icon": "tile.pump"},
	"relic.vein_compass": {"name": "Vein Compass", "desc": "Halls of veins give twice as much essence.", "icon": "tile.vein"},
	"relic.glass_rune": {"name": "Glass Rune", "desc": "Every rune you are offered comes one level higher.", "icon": "tile.crystal"},
	"relic.grave_bell": {"name": "Grave Bell", "desc": "Every invader who dies gives 3 evolution shards.", "icon": "tile.relic"},
	"relic.iron_will": {"name": "Iron Will", "desc": "The Core has two fifths more health.", "icon": "organ.heart"},
	"relic.shrine_key": {"name": "Shrine Key", "desc": "Shrines give a level III rune instead.", "icon": "tile.ruin"},
}
const RELIC_WAVES := [2, 5]      # a relic is one of the reward options after these waves

## Design 4.4: a sprout may begin under an omen (from the second sprout of a campaign on): a twist with a price.
const OMENS := {
	"omen.blood_moon": {"name": "Blood Moon", "desc": "Waves are a quarter stronger, but every reward offers one more choice."},
	"omen.dry_veins": {"name": "Dry Veins", "desc": "-1 mana per second, but the Core has one more rune socket."},
	"omen.old_blood": {"name": "Old Blood", "desc": "Your creatures are hardier (+15% health) but summoning is a quarter slower."},
	"omen.quiet_order": {"name": "Quiet Order", "desc": "Waves are weaker, but rewards offer one choice fewer."},
	"omen.lost_relic": {"name": "A Lost Relic", "desc": "You begin with a relic, but waves are a tenth stronger."},
}
const OMEN_CHANCE := 0.7

## Echoes of Genesis (Narrative Bible 19.2): after any ending the Root dreams its memory again, with distortions.
## Depth N carries every distortion up to N; rooting a sprout at depth N opens depth N+1 and gives extra memory.
const ECHO := {
	"memory_per_depth": 2,
	"memories": {2: "scene.echo_lia", 4: "scene.echo_voss", 6: "scene.echo_seil", 8: "scene.echo_door"},
	"memory_titles": {"scene.echo_lia": "What if Lia stepped in", "scene.echo_voss": "What if Voss put the stabiliser down",
		"scene.echo_seil": "What if Seil let go of the lever", "scene.echo_door": "What if Ren let go of the door"},
	"distortions": [
		{"name": "The Order remembers", "desc": "Waves are a fifth stronger.", "mods": {"echo_budget_pct": 20}},
		{"name": "Heavy stones", "desc": "Structures cost a quarter more upkeep.", "mods": {"echo_upkeep_pct": 25}},
		{"name": "Thin rewards", "desc": "Rewards offer one choice fewer.", "mods": {"reward_extra": -1}},
		{"name": "Hardened pilgrims", "desc": "Invaders have a fifth more health.", "mods": {"echo_enemy_hp_pct": 20}},
		{"name": "Knights of the echo", "desc": "Two elite knights join every wave.", "mods": {"echo_elites": 2}},
		{"name": "A brittle Core", "desc": "The Core has a quarter less health.", "mods": {"echo_core_pct": -25}},
		{"name": "Hungry lines", "desc": "Creatures cost a third more mana to keep.", "mods": {"echo_creature_upkeep_pct": 33}},
		{"name": "Echoes of the bosses", "desc": "Bosses have a third more health.", "mods": {"echo_boss_hp_pct": 33}},
		{"name": "The Order remembers everything", "desc": "Waves are a fifth stronger again.", "mods": {"echo_budget_pct": 20}},
		{"name": "The night under the mountain", "desc": "Invaders have a fifth more health again, and rewards one choice fewer.", "mods": {"echo_enemy_hp_pct": 20, "reward_extra": -1}},
	],
}

## Design 4.5: the Grimoire. In a gated campaign memory can open things early (or open relics for the pool) instead
## of waiting for Defs.PROGRESSION. "opens" ids go into campaign.unlocked; relic ids listed here stay out of the
## relic pool until bought.
const GRIMOIRE := {
	"grim.sensor": {"opens": ["organ.sensor"], "cost": 6},
	"grim.devourer": {"opens": ["species.devourer"], "cost": 6},
	"grim.stalker": {"opens": ["species.nerve_stalker"], "cost": 10},
	"grim.nerve_node": {"opens": ["organ.nerve_node"], "cost": 12},
	"grim.regen": {"opens": ["organ.regen_tissue"], "cost": 12},
	"grim.wisp": {"opens": ["species.lymphatic"], "cost": 12},
	"grim.relics_halls": {"name": "Relics of the Halls", "opens": ["relic.vein_compass", "relic.trap_oil", "relic.shrine_key"], "cost": 10},
	"grim.relics_war": {"name": "Relics of War", "opens": ["relic.grave_bell", "relic.glass_rune", "relic.iron_will"], "cost": 14},
}

## Design 4.3 (hall_system.gd): what claimed halls give. A hall is claimed while one of your structures stands in it.
## Design 5.2 (far resources): deep ore lies only in seams two or more halls away from the Core.
const ORE := {
	"seams": 3, "min_distance": 18.0, "stock": 160.0, "drill_rate": 0.5,
	"upgrade": [{}, {"resource.ore": 20, "resource.biomass": 30}, {"resource.ore": 45, "resource.biomass": 60}],
	"level_mult": [1.0, 1.5, 2.0], "level_hp": [1.0, 1.4, 1.8],
	"forge_period": 40.0, "forge_cost": {"resource.ore": 12, "resource.energy": 10},
}

## Design 5.5: the set of machines a sprout takes with it. The base kit is always at hand; of the rest only
## `slots` come along, the others turn up as blueprints among the rewards of `blueprint_waves`.
const LOADOUT := {
	"base": ["organ.stomach", "organ.incubator"],
	"pool": ["organ.mana_crystal", "organ.nerve_node", "organ.ore_drill", "organ.sensor", "organ.hunter_nest",
		"organ.bone_cradle", "organ.bone_turret", "organ.guard_post", "organ.regen_tissue", "organ.rune_forge",
		"organ.sacrifice_altar", "organ.parasite_heart", "organ.fungal_womb", "organ.gene_chamber",
		"organ.soul_well", "organ.spore_harvester", "organ.alchemy_furnace", "organ.thorn_wall",
		"organ.symbiont", "organ.void_engine", "organ.fusion_chamber"],
	"slots": 5,
	"blueprint_waves": [1, 3, 5],
}

## Design 6.4: quirks. Every creature is born with 0-2 random quirks — good, bad or both at once — so two
## golems are never quite the same and choosing who holds the gate matters. Effects use the mutation keys.
const QUIRKS := {
	"chances": [0.3, 0.55, 0.15],   # no quirk / one / two
	"pool": {
		"quirk.thick": {"name": "Thick-skinned", "desc": "+20% health.", "good": true, "effect": {"hp_mult": 1.2}},
		"quirk.fierce": {"name": "Fierce", "desc": "+20% strength.", "good": true, "effect": {"atk_mult": 1.2}},
		"quirk.quick": {"name": "Quick", "desc": "+20% speed.", "good": true, "effect": {"speed_mult": 1.2}},
		"quirk.stony": {"name": "Stony", "desc": "+2 armour.", "good": true, "effect": {"armor": 2.0}},
		"quirk.mending": {"name": "Self-mending", "desc": "Heals 1 health a second.", "good": true, "effect": {"regen_flat": 1.0}},
		"quirk.emberproof": {"name": "Emberproof", "desc": "Fire hurts it 40% less.", "good": true, "effect": {"resist": {"fire": 0.4}}},
		"quirk.frail": {"name": "Frail", "desc": "-20% health.", "good": false, "effect": {"hp_mult": 0.8}, "excludes": ["quirk.thick"]},
		"quirk.timid": {"name": "Timid", "desc": "-15% strength.", "good": false, "effect": {"atk_mult": 0.85}, "excludes": ["quirk.fierce"]},
		"quirk.sluggish": {"name": "Sluggish", "desc": "-15% speed.", "good": false, "effect": {"speed_mult": 0.85}, "excludes": ["quirk.quick"]},
		"quirk.lightshy": {"name": "Light-shy", "desc": "Holy light hurts it 30% more.", "good": false, "effect": {"weak": {"holy": 0.3}}},
		"quirk.glutton": {"name": "Glutton", "desc": "Eats 0.15 more mana a second.", "good": false, "effect": {"upkeep": 0.15}},
		"quirk.berserk": {"name": "Berserk", "desc": "+35% strength, -15% health.", "good": true, "bad": true, "effect": {"atk_mult": 1.35, "hp_mult": 0.85}},
		"quirk.hulking": {"name": "Hulking", "desc": "+30% health, -20% speed.", "good": true, "bad": true, "effect": {"hp_mult": 1.3, "speed_mult": 0.8}},
	},
}

## Design 6.7: tasks of the day (task_system.gd). "need" grows by "per_day" each day.
const TASKS := {
	"night": {
		"t.summon": {"name": "Call reinforcements", "desc": "Summon %d creatures before dawn.", "kind": "count", "stat": "creatures_born", "need": 2, "per_day": 0, "reward": {"resource.biomass": 30.0}},
		"t.garrison": {"name": "Hold the road", "desc": "Move a creature to another hall before dawn. Click the creature, then the hall.", "kind": "count", "stat": "garrison_moves", "need": 1, "reward": {"resource.genome": 8.0}},
		"t.rune": {"name": "Set a rune", "desc": "Set a rune into a machine before dawn.", "kind": "count", "stat": "runes_socketed", "need": 1, "reward": {"resource.biomass": 25.0}},
		"t.build": {"name": "Grow the dungeon", "desc": "Build %d structures before dawn.", "kind": "count", "stat": "organs_built", "need": 1, "reward": {"resource.genome": 6.0}},
	},
	"day": {
		"t.kill": {"name": "Thin their ranks", "desc": "Defeat %d invaders today.", "kind": "count", "stat": "invaders_killed", "need": 6, "per_day": 2, "reward": {"resource.genome": 10.0}},
		"t.noloss": {"name": "Not one lost", "desc": "Get through the day without losing a creature.", "kind": "no_loss", "stat": "creatures_lost", "reward": {"rune": 1}},
		"t.core": {"name": "Untouched", "desc": "Keep the Core above %d%% health all day.", "kind": "core", "need": 80, "reward": {"resource.biomass": 40.0}},
		"t.skills": {"name": "Show what they can do", "desc": "Your creatures use their abilities %d times today.", "kind": "count", "stat": "skills_used", "need": 5, "per_day": 1, "reward": {"resource.genome": 10.0}},
	},
}

## Design 6.5: creatures grow with every kill. Level 3 = veteran (a crown), level 5 = elder (a crown and an aura,
## abilities recharge faster). Zero keeps his own growth (Defs.ZERO).
const GROWTH := {"xp_per_kill": 3, "xp_boss": 12, "levels": [5, 12, 22, 35],
	"per_level": {"hp": 0.1, "atk": 0.08}, "elder_skill_cd": 0.7}

## Design 6.5: fallen invaders may drop things your creatures can wear (two slots each). Items stay in the run;
## a creature that dies leaves its items in the bag.
const ITEMS := {
	"item.rusty_blade": {"name": "Rusty Blade", "desc": "+15% strength.", "rarity": "common", "effect": {"atk_mult": 1.15}},
	"item.bone_buckler": {"name": "Bone Buckler", "desc": "+2 armour.", "rarity": "common", "effect": {"armor": 2.0}},
	"item.pilgrim_boots": {"name": "Pilgrim's Boots", "desc": "+15% speed.", "rarity": "common", "effect": {"speed_mult": 1.15}},
	"item.waxed_cloak": {"name": "Waxed Cloak", "desc": "Fire hurts 30% less.", "rarity": "common", "effect": {"resist": {"fire": 0.3}}},
	"item.healing_moss": {"name": "Healing Moss", "desc": "Heals 0.8 health a second.", "rarity": "common", "effect": {"regen_flat": 0.8}},
	"item.iron_ring": {"name": "Iron Ring", "desc": "+12% health.", "rarity": "common", "effect": {"hp_mult": 1.12}},
	"item.knight_sword": {"name": "Knight's Sword", "desc": "+30% strength.", "rarity": "rare", "effect": {"atk_mult": 1.3}},
	"item.holy_plate": {"name": "Holy-forged Plate", "desc": "+4 armour; holy light hurts 25% less.", "rarity": "rare", "effect": {"armor": 4.0, "resist": {"holy": 0.25}}},
	"item.burner_brand": {"name": "Burner's Brand", "desc": "+20% strength; fire hurts 40% less.", "rarity": "rare", "effect": {"atk_mult": 1.2, "resist": {"fire": 0.4}}},
	"item.spiked_collar": {"name": "Spiked Collar", "desc": "Whoever strikes it takes 3 damage.", "rarity": "rare", "effect": {"thorns": 3.0}},
	"item.swift_charm": {"name": "Swift Charm", "desc": "The ability recharges 25% faster.", "rarity": "rare", "effect": {}, "skill_cd": 0.75},
	"item.moss_heart": {"name": "Heart of Moss", "desc": "+10% health; heals 2 a second.", "rarity": "rare", "effect": {"hp_mult": 1.1, "regen_flat": 2.0}},
	"item.executioner_axe": {"name": "Executioner's Axe", "desc": "+60% strength, -10% speed.", "rarity": "legendary", "effect": {"atk_mult": 1.6, "speed_mult": 0.9}},
	"item.archon_halo": {"name": "Halo of Dawn", "desc": "+40% health, heals 2 a second; holy light hurts half as much.", "rarity": "legendary", "effect": {"hp_mult": 1.4, "regen_flat": 2.0, "resist": {"holy": 0.5}}},
	"item.crown_deep": {"name": "Crown of the Deep", "desc": "+25% health, strength and speed; the ability recharges 20% faster.", "rarity": "legendary", "effect": {"hp_mult": 1.25, "atk_mult": 1.25, "speed_mult": 1.25}, "skill_cd": 0.8},
}
const LOOT := {"chance": 0.08, "by_enemy": {"enemy.knight": 0.18, "enemy.raider": 0.2, "enemy.burner": 0.12, "enemy.zealot": 0.12},
	"elite": 0.5, "rarity": {"common": 70.0, "rare": 26.0, "legendary": 4.0}, "slots": 2}

## Design 6.4: every line has its own ability. It fires by itself in battle when it is ready (cooldown, seconds).
const SKILLS := {
	"species.bone_crawler": {"name": "Ground Slam", "desc": "Stuns every invader next to it for 1.5 s.", "kind": "slam", "cd": 10.0, "radius": 1.6, "time": 1.5, "mult": 0.5},
	"species.blood_tick": {"name": "Acid Spray", "desc": "Poisons its target and everyone around it.", "kind": "acid", "cd": 8.0, "radius": 1.6, "mult": 0.6},
	"species.devourer": {"name": "Lunge", "desc": "A savage blow for double damage.", "kind": "lunge", "cd": 8.0, "mult": 2.0},
	"species.nerve_stalker": {"name": "Snap", "desc": "Bites twice in one breath.", "kind": "double", "cd": 7.0},
	"species.lymphatic": {"name": "Soul Mend", "desc": "Heals every creature within 2.5 cells for 18.", "kind": "mend", "cd": 9.0, "radius": 2.5, "amount": 18.0},
	"species.skull": {"name": "Wail", "desc": "A cold bolt that leaps to two more invaders.", "kind": "chain", "cd": 9.0, "count": 2, "mult": 0.8},
	"species.reaper": {"name": "Harvest", "desc": "A full turn of the scythe: every invader around takes 1.5x damage.", "kind": "spin", "cd": 10.0, "radius": 1.7, "mult": 1.5},
	"species.thrall": {"name": "Shock", "desc": "Stuns its target and everyone next to it for 1 s.", "kind": "shock", "cd": 10.0, "radius": 1.5, "time": 1.0, "mult": 0.5},
	"species.puffcap": {"name": "Spore Puff", "desc": "Heals creatures and poisons invaders within 2 cells.", "kind": "spore", "cd": 10.0, "radius": 2.0, "amount": 10.0},
	"species.lantern": {"name": "Flash", "desc": "Blinds every invader around its target for 1.2 s.", "kind": "flash", "cd": 12.0, "radius": 2.0, "time": 1.2},
	"species.salamander": {"name": "Flame Breath", "desc": "Burns its target and everyone next to it.", "kind": "breath", "cd": 9.0, "radius": 1.5, "mult": 1.2},
	"species.crystal_guard": {"name": "Crystal Ward", "desc": "Shields every creature within 2 cells for 25 damage.", "kind": "ward", "cd": 14.0, "radius": 2.0, "amount": 25.0},
	"species.echo_kin": {"name": "Fade", "desc": "Vanishes again; its next bite strikes from hiding.", "kind": "fade", "cd": 12.0},
}

## Design 6.3: garrisons. Every creature belongs to a hall and fights only there. A hall holds as many creatures
## as its size allows; the Core's hall holds very few and takes no Gates or nests, so the dungeon must be held
## hall by hall. Creatures that find no room wait in reserve (they only defend themselves).
const GARRISON := {"small": 4, "medium": 6, "large": 9, "core": 3, "medium_area": 50, "large_area": 90,
	"home_atk": 0.25, "home_guard": 0.2,   # home ground: +25% damage dealt, -20% damage taken in its own hall
	"reach_out": 1.5}   # a garrison may hit an enemy this far outside its hall (doorways)

## Design 5.13: evolution branches. When a line's creatures have killed `kills` invaders in a sprout, the
## line may take one branch for the rest of the sprout: every creature of the line, alive or to come.
const BRANCHES := {
	"kills": 6,
	"options": {
		"branch.bulwark": {"name": "Bulwark", "desc": "+40% health and +2 armour, but a tenth slower.", "effect": {"hp_mult": 1.4, "armor": 2.0, "speed_mult": 0.9}},
		"branch.fury": {"name": "Fury", "desc": "+35% strength, but a fifth less health.", "effect": {"atk_mult": 1.35, "hp_mult": 0.8}},
		"branch.swift": {"name": "Swift", "desc": "A third faster, and they heal 1% of their health a second.", "effect": {"speed_mult": 1.33, "regen": 0.01}},
	},
}

## Personal forms are chosen with individual XP, independent of lineage bonuses.
const EVOLUTIONS := {
	"species.zero": {
		"xp": 8,
		"forms": {
			"form.threshold_keeper": {"name": "Threshold Keeper", "color": "dbbd88",
				"skill": {"name": "Keep the Gate", "desc": "Press Q to shield one ally being targeted nearby, prioritizing the most injured. Absorbs up to 18 damage over 3 seconds. Cannot shield Ren.", "kind": "ren_guard", "cd": 20.0, "radius": 2.8, "amount": 18.0, "time": 3.0}},
			"form.broken_vigil": {"name": "Broken Vigil", "color": "c0abc2",
				"skill": {"name": "Sentence of Bone", "desc": "Press Q to deal triple attack damage to the enemy with the most maximum health within 1.8 tiles. Hits only one enemy and cannot strike through walls.", "kind": "ren_sentence", "cd": 20.0, "radius": 1.8, "mult": 3.0}},
		},
	},
	"species.echo_kin": {
		"xp": 6,
		"forms": {
			"form.veil_courier": {"name": "Veil Courier", "color": "a9b8ad",
				"skill": {"name": "Silk Passage", "desc": "Reveals itself to speed up one nearby retreating ally by 40% for 2.5 seconds. Does not move the ally or change its target.", "kind": "echo_courier", "cd": 7.0, "radius": 2.2, "time": 2.5}},
			"form.mirror_lancer": {"name": "Mirror Lancer", "color": "b9a2c6",
				"skill": {"name": "Split the Rank", "desc": "After revealing itself, strikes through its current melee target to hit one enemy directly behind it. Does not stun.", "kind": "echo_rank", "cd": 7.0, "radius": 3.2, "mult": 1.65}},
		},
	},
	"species.crystal_guard": {
		"xp": 6,
		"forms": {
			"form.vault_buttress": {"name": "Vault Buttress", "color": "a9bfc4",
				"skill": {"name": "Crystal Stitch", "desc": "Restores 18 health to one nearby structure below 45% health if an invader targets it. Cannot repair the Core.", "kind": "crystal_stitch", "cd": 10.0, "radius": 2.0, "amount": 18.0, "threshold": 0.45}},
			"form.fracture_prism": {"name": "Fracture Prism", "color": "c1b2dc",
				"skill": {"name": "Shatter the Frost", "desc": "Strikes one slowed enemy within reach for heavy frost damage, ending that slow in exchange. Does not stun.", "kind": "crystal_shatter", "cd": 8.0, "radius": 1.65, "mult": 2.9}},
		},
	},
	"species.salamander": {
		"xp": 6,
		"forms": {
			"form.kiln_crest": {"name": "Kiln Crest", "color": "db9b74",
				"skill": {"name": "Drink the Embers", "desc": "Puts out the fire under one nearby allied structure or, if injured, beneath itself. Restores up to 14 health. Only one tile is quenched.", "kind": "sal_quench", "cd": 8.0, "radius": 1.6, "amount": 14.0}},
			"form.ash_needle": {"name": "Ash Needle", "color": "e8c092",
				"skill": {"name": "Ash Dart", "desc": "Fires at its current target just beyond bite range if that enemy is going after an allied structure. Needs a clear path and never stuns or sets the floor on fire.", "kind": "sal_dart", "cd": 7.0, "radius": 3.3, "mult": 1.8}},
		},
	},
	"species.lantern": {
		"xp": 6,
		"forms": {
			"form.shutter_lamp": {"name": "Shutter Lantern", "color": "dbb588",
				"skill": {"name": "Close the Shutter", "desc": "When a nearby invader targets it, closes the shutter for 2.2 seconds. It absorbs up to 12 damage from the next hostile hit; it does not protect from hazards.", "kind": "lamp_shutter", "cd": 8.0, "radius": 2.4, "time": 2.2, "amount": 12.0}},
			"form.arc_cage": {"name": "Arc Cage", "color": "a9c5d5",
				"skill": {"name": "Crossfire Arc", "desc": "Discharges at its current target if an ally is also engaging that enemy from within its own attack range. Needs a clear path from both attackers. Does not stun.", "kind": "lamp_crossfire", "cd": 7.0, "radius": 4.0, "mult": 2.3}},
		},
	},
	"species.puffcap": {
		"xp": 3,
		"forms": {
			"form.dew_shelf": {"name": "Dew Shelf", "color": "a9c7a6",
				"skill": {"name": "Clear Dew", "desc": "Cleanses infection from up to two nearby allies and restores 8 health to each. Does not cleanse itself or remove burns and stuns.", "kind": "puff_clear", "cd": 8.0, "radius": 2.25, "count": 2, "amount": 8.0}},
			"form.ink_spore": {"name": "Ink Spore", "color": "d0a6b0",
				"skill": {"name": "Ink Bloom", "desc": "Bursts the spores on one infected enemy when another enemy is beside it. Both take poison damage; the bloom hits at most three enemies and cannot cross walls.", "kind": "puff_bloom", "cd": 7.0, "radius": 2.5, "burst": 1.25, "count": 3, "mult": 2.5}},
		},
	},
	"species.thrall": {
		"xp": 6,
		"forms": {
			"form.drydock_sentinel": {"name": "Drydock Sentinel", "color": "c2a678",
				"skill": {"name": "Anchor Plates", "desc": "When two nearby invaders target it on dry ground, locks its feet for 2.4 seconds. Physical hits from invaders deal 35% less damage to it while braced. It can still strike.", "kind": "thrall_anchor", "cd": 9.0, "radius": 1.7, "count": 2, "time": 2.4, "reduction": 0.35}},
			"form.flood_coil": {"name": "Flood Coil", "color": "8bcac5",
				"skill": {"name": "Flood Discharge", "desc": "While standing in water, sends a lightning pulse into up to three nearby invaders in the same connected water. Dry and separated tiles stay safe. The pulse does not stun.", "kind": "thrall_flood", "cd": 9.0, "radius": 2.8, "count": 3, "mult": 1.15}},
		},
	},
	"species.reaper": {
		"xp": 6,
		"forms": {
			"form.cairn_harvester": {"name": "Cairn Harvester", "color": "d9a782",
				"skill": {"name": "Gather the Last", "desc": "Finishes one nearby enemy below 30% health with a heavy blow. Restores 12 health only if that blow kills. Does not target bosses.", "kind": "reaper_gather", "cd": 9.0, "radius": 1.5, "mult": 2.0, "critical": 0.3, "heal": 12.0}},
			"form.chain_scythe": {"name": "Chain Scythe", "color": "9cb6b2",
				"skill": {"name": "Grave Hook", "desc": "Hooks one enemy just beyond reach and pulls it up to 0.9 cells closer. Does not pass walls, organs or sealed tiles. Cannot move bosses or rooted enemies.", "kind": "reaper_hook", "cd": 10.0, "radius": 2.75, "mult": 0.7, "pull": 0.9}},
		},
	},
	"species.skull": {
		"xp": 6,
		"forms": {
			"form.ivory_lookout": {"name": "Ivory Lookout", "color": "e6cd91",
				"skill": {"name": "Far Toll", "desc": "Fires a heavy frost bolt at the weakest visible invader between 4 and 5.5 cells away. Never spends the shot on a nearby target.", "kind": "skull_far_toll", "cd": 8.0, "radius": 5.5, "mult": 1.9, "minimum": 4.0}},
			"form.ossuary_bell": {"name": "Ossuary Bell", "color": "95bbc9",
				"skill": {"name": "Break the Press", "desc": "When two or more invaders crowd one nearby ally, strikes up to three of those attackers with frost. Never hits the ally.", "kind": "skull_break_press", "cd": 9.0, "radius": 1.35, "mult": 1.0, "ally_range": 3.5, "count": 3}},
		},
	},
	"species.lymphatic": {
		# A low-damage support only needs one confirmed personal kill.
		"xp": 3,
		"forms": {
			"form.vigil_wisp": {"name": "Vigil Wisp", "color": "ffe2a0",
				"skill": {"name": "Last Light", "desc": "Heals the most critically wounded nearby ally for 26 once its health reaches 35% or less. Does not target the caster.", "kind": "wisp_vigil", "cd": 10.0, "radius": 2.4, "amount": 26.0, "critical": 0.35}},
			"form.wayfinder_wisp": {"name": "Wayfinder Wisp", "color": "a6e2d9",
				"skill": {"name": "Clear Passage", "desc": "Removes slowing effects from nearby allies other than the caster and restores 8 health to each affected ally. Does not remove stuns.", "kind": "wisp_clear", "cd": 8.0, "radius": 2.8, "amount": 8.0}},
		},
	},
	"species.nerve_stalker": {
		"xp": 6,
		"forms": {
			"form.gilt_decoy": {"name": "Gilt Decoy", "color": "dbb478",
				"skill": {"name": "False Treasure", "desc": "Lures one nearby invader away from its target for up to 1.2 seconds. It cannot lure bosses or fleeing enemies.", "kind": "mimic_lure", "cd": 9.0, "radius": 2.0, "time": 1.2}},
			"form.iron_snapper": {"name": "Iron Snapper", "color": "9dd2c6",
				"skill": {"name": "Spring Jaw", "desc": "Bites an isolated enemy in close range. The bite deals more damage from disguise. Other enemies near the target prevent the cast.", "kind": "mimic_snap", "cd": 8.0, "radius": 1.2, "mult": 1.25, "ambush_mult": 1.55}},
		},
	},
	"species.devourer": {
		"xp": 6,
		"forms": {
			"form.grave_captain": {"name": "Grave Captain", "color": "dbb685",
				"skill": {"name": "Rally the Line", "desc": "Rallies nearby allies for 3 seconds. Each ally's next basic strike against an invader deals 25% more damage.", "kind": "grave_rally", "cd": 8.0, "radius": 2.4, "time": 3.0, "bonus": 0.25}},
			"form.crypt_duelist": {"name": "Crypt Duelist", "color": "b7d4da",
				"skill": {"name": "Silent Riposte", "desc": "Readies a parry for 2 seconds. Reduces the next nearby enemy hit by 30% and counters its attacker.", "kind": "crypt_parry", "cd": 8.5, "radius": 1.8, "time": 2.0, "reduction": 0.30, "mult": 0.9}},
		},
	},
	"species.bone_crawler": {
		"xp": 6,
		"forms": {
			"form.rampart_golem": {"name": "Rampart Golem", "color": "a9d8bd",
				"skill": {"name": "Brace the Line", "desc": "When threatened, gives nearby allies a temporary barrier. It does not shield itself.", "kind": "rampart", "cd": 10.0, "radius": 2.2, "amount": 14.0, "time": 3.0}},
			"form.faultline_golem": {"name": "Faultline Golem", "color": "ecc082",
				"skill": {"name": "Fault Line", "desc": "Strikes enemies in a narrow line through the target, including those behind it.", "kind": "faultline", "cd": 9.0, "radius": 3.4, "width": 0.6, "mult": 1.15}},
		},
	},
	"species.blood_tick": {
		"xp": 6,
		"forms": {
			"form.ember_ooze": {"name": "Ember Ooze", "color": "ecab72",
				"skill": {"name": "Cinder Splash", "desc": "Splashes fire across clustered enemies and burns survivors for 2 seconds.", "kind": "ember_splash", "cd": 8.0, "radius": 1.65, "mult": 0.8, "burn": 2.0}},
			"form.frost_ooze": {"name": "Frost Ooze", "color": "9be0f2",
				"skill": {"name": "Frost Lock", "desc": "Slows enemies near the target for 2 seconds. It does not stun them.", "kind": "frost_lock", "cd": 8.0, "radius": 1.4, "mult": 0.45, "time": 2.0}},
			"form.corrosive_ooze": {"name": "Corrosive Ooze", "color": "a9d788",
				"skill": {"name": "Etching Bite", "desc": "Strips up to 3 armour from one foe for 3 seconds. Repeated bites refresh, not stack.", "kind": "corrosive_bite", "cd": 7.0, "radius": 0.7, "time": 3.0, "strip": 3.0, "mult": 0.4}},
			"form.prism_ooze": {"name": "Prism Ooze", "color": "a9d9cf",
				"skill": {"name": "Split the Blow", "desc": "Refracts the strongest nearby foe's next basic attack, reducing its damage by 35% for up to 3 seconds.", "kind": "prism_focus", "cd": 8.0, "radius": 2.8, "time": 3.0, "reduction": 0.35}},
			"form.shade_ooze": {"name": "Shade Ooze", "color": "b3a5db",
				"skill": {"name": "Flanking Bite", "desc": "Strikes a foe already attacking something else, then disappears for a short moment.", "kind": "shade_bite", "cd": 7.0, "radius": 1.0, "pause": 0.8, "mult": 1.8}},
			"form.bastion_ooze": {"name": "Bastion Ooze", "color": "a9b5b4",
				"skill": {"name": "Take the Hit", "desc": "For 3 seconds, intercepts half of the next hostile hit on a nearby ally, up to 10 damage.", "kind": "jelly_guard", "cd": 8.0, "radius": 1.8, "time": 3.0, "amount": 10.0}},
			"form.spore_ooze": {"name": "Spore Ooze", "color": "e6ad99",
				"skill": {"name": "Bloom Bite", "desc": "Bites an enemy and heals the most injured nearby ally for up to 8 health.", "kind": "bloom_bite", "cd": 7.0, "radius": 2.4, "amount": 8.0, "mult": 0.75}},
			"form.storm_ooze": {"name": "Storm Ooze", "color": "e6ce91",
				"skill": {"name": "Living Arc", "desc": "Lightning weakens with each jump. A burning first target allows a third jump instead of two.", "kind": "storm_arc", "cd": 7.5, "radius": 2.8, "jumps": 2, "fire_jumps": 1, "mult": 0.95, "falloff": 0.7}},
		},
	},
}

## Design 5.7: threats to the far halls. They join a wave only when you have structures (or channels) outside
## the Core's hall; their cost comes out of the wave's budget.
const RAIDS := {
	"enemy.sapper": {"from_wave": 4, "cost": 8.0, "needs": "channel", "cut_time": 1.5},
	"enemy.raider": {"from_wave": 5, "cost": 13.0, "needs": "outpost"},
}

## Design 5.6: role synergies, readable at a glance (creature_system.synergy_mult).
const SYNERGY := {
	"pack": 0.15,          # a hunter with another hunter within `radius` strikes harder
	"shield_wall": 0.15,   # a creature within `radius` of a defender takes less damage (not the defender itself)
	"sapped": 0.2,         # an invader bitten by a parasite takes more damage for `sapped_time`
	"radius": 2.5,
	"sapped_time": 3.0,
}

## Design 5.4: machines work better in the hall kind that suits them (multiplies `economy.level_mult`).
const HALL_AFFINITY := {
	"organ.ore_drill": {"vein": 1.3}, "organ.mana_crystal": {"vein": 1.25},
	"organ.stomach": {"crypt": 1.25}, "organ.bone_cradle": {"crypt": 1.25}, "organ.hunter_nest": {"crypt": 1.25},
	"organ.rune_forge": {"shrine": 1.3}, "organ.bone_turret": {"trap": 1.25},
	"organ.soul_well": {"crypt": 1.3}, "organ.alchemy_furnace": {"vein": 1.25}, "organ.thorn_wall": {"trap": 1.3},
}

# Fortification is local: one operational Guard Post, no stacking, never in the Core hall.
const OUTPOST_GUARD := [0.0, 0.18, 0.30]
# From Act II the Core cannon gains a quarter of the ordinary weapon bonus from structural levels.
const CORE_LATE_TURRET_LEVEL_SHARE := 0.25

const HALLS := {"vein_rate": 1.5, "crypt_digest": 2.0, "trap_period": 3.0, "trap_damage": 14.0, "shrine_level": 2, "vault_guard_hp": 2.5}

## Design 4.2: what a new campaign (flag "gated") opens step by step, so the first sprout is not a wall of buttons.
## A rule opens the thing when ANY of its conditions holds: "sprouts" sprouts played, or "rooted" biome rooted.
## Not listed = open from the start. Creatures with their own "unlock" biome keep it (Defs.SPECIES).
const PROGRESSION := {
	"organ.sensor": {"sprouts": 1},
	"organ.rune_forge": {"sprouts": 1},
	"organ.guard_post": {"sprouts": 1},
	"organ.sacrifice_altar": {"sprouts": 2},
	"organ.soul_well": {"sprouts": 1},
	"organ.thorn_wall": {"sprouts": 1},
	"organ.spore_harvester": {"sprouts": 3, "rooted": "biome.roots"},
	"organ.alchemy_furnace": {"sprouts": 3},
	"organ.symbiont": {"sprouts": 4},
	"organ.void_engine": {"sprouts": 5},
	"organ.fusion_chamber": {"sprouts": 6, "rooted": "biome.labs"},
	"organ.gene_chamber": {"sprouts": 3},
	"organ.fungal_womb": {"sprouts": 4, "rooted": "biome.roots"},
	"organ.parasite_heart": {"sprouts": 3},
	"organ.hunter_nest": {"sprouts": 2, "rooted": "biome.catacombs"},
	"organ.bone_cradle": {"sprouts": 3, "rooted": "biome.roots"},
	"organ.nerve_node": {"sprouts": 2, "rooted": "biome.catacombs"},
	"organ.regen_tissue": {"sprouts": 3, "rooted": "biome.roots"},
	"species.devourer": {"sprouts": 1},
	"species.nerve_stalker": {"sprouts": 2, "rooted": "biome.catacombs"},
	"species.lymphatic": {"sprouts": 3, "rooted": "biome.roots"},
}

## The Sleep between sprouts (ROADMAP stage 11): memory earned by a sprout buys lasting gifts.
## Each gift changes how the next sprout opens, so the choice is visible in the first minute.
const SLEEP := {
	"memory_per_wave": 1,
	"memory_rooted": 4,
	"memory_lost_share": 0.5,   # Design 6.1: a lost run keeps half of its wave memory
	# Three branches; every further level of a gift costs "step" more memory (cost + step * level).
	"branches": ["roots", "runes", "creatures"],
	"branch_names": {"roots": "The Core and its halls", "runes": "Runes", "creatures": "Creatures"},
	"gifts": {
		"sleep.deep_roots": {"name": "Deep Roots", "desc": "+40 essence at the start of every sprout.", "cost": 6, "step": 4, "max": 3, "essence": 40.0, "branch": "roots"},
		"sleep.mana_well": {"name": "Mana Well", "desc": "+0.5 mana per second, all sprout long.", "cost": 8, "step": 6, "max": 3, "mana": 0.5, "branch": "roots"},
		"sleep.thick_core": {"name": "Thick Crystal", "desc": "+25% health for the Core.", "cost": 8, "step": 4, "max": 2, "hp": 0.25, "branch": "roots"},
		"sleep.iron_bark": {"name": "Stone Memory", "desc": "+15% health for every structure you build.", "cost": 10, "step": 6, "max": 2, "hp": 0.15, "branch": "roots"},
		"sleep.old_rune": {"name": "Remembered Rune", "desc": "Your first rune is offered at level II.", "cost": 8, "step": 0, "max": 1, "branch": "runes"},
		"sleep.rune_memory": {"name": "Pocketful of Runes", "desc": "Every sprout starts with a random rune in your bag.", "cost": 10, "step": 8, "max": 2, "branch": "runes"},
		"sleep.wide_choice": {"name": "Wider Dreams", "desc": "Rewards offer 4 runes instead of 3.", "cost": 12, "step": 0, "max": 1, "branch": "runes"},
		"sleep.core_socket": {"name": "Third Socket", "desc": "The Core holds one more rune.", "cost": 18, "step": 0, "max": 1, "branch": "runes"},
		"sleep.early_ren": {"name": "Ren Wakes Early", "desc": "Ren comes with the sprout: Zero starts summoned, for free.", "cost": 10, "step": 0, "max": 1, "branch": "creatures"},
		"sleep.quick_gates": {"name": "Open Gates", "desc": "Summoning takes 15% less time.", "cost": 8, "step": 6, "max": 2, "time": 0.15, "branch": "creatures"},
		"sleep.hardy_lines": {"name": "Hardy Lines", "desc": "+10% health for every creature you summon.", "cost": 10, "step": 6, "max": 2, "hp": 0.1, "branch": "creatures"},
		"sleep.wide_set": {"name": "A Wider Set", "desc": "Every sprout takes one more machine with it.", "cost": 12, "step": 8, "max": 2, "branch": "roots"},
		"sleep.deep_memory": {"name": "Deep Memory", "desc": "+2 memory from every sprout, rooted or burned.", "cost": 12, "step": 0, "max": 1, "memory": 2, "branch": "creatures"},
	},
}

## Design 6.9: the Bestiary. A line of creatures learns from its kills across the whole campaign; once it has
## killed enough, memory buys it a rank that every next run keeps.
const BESTIARY := {
	"ranks": [
		{"name": "Blooded", "desc": "+15% health for every creature of this line.", "kills": 4, "cost": 6, "hp_mult": 1.15},
		{"name": "Seasoned", "desc": "+15% attack for every creature of this line.", "kills": 15, "cost": 10, "atk_mult": 1.15},
		{"name": "Awakened", "desc": "Its ability recharges 30% faster, and the line takes on a new, gilded look.", "kills": 40, "cost": 16, "skill_cd": 0.7},
	],
	# Design 6.9 memory rework: what a run is remembered for
	"memory_per_task": 1,
	"memory_per_boss": 2,
}

const DECISIONS := {
	"decision.Z1": {"name": "Aurelia at the wall", "act": 1, "options": ["let_speak", "silence"]},
	"decision.E1": {"name": "Brann's surrender", "act": 1, "options": ["spare", "devour"]},
	"decision.IV": {"name": "Ivara's people", "act": 2, "options": ["ally", "refuse"]},
	"decision.V1": {"name": "Voss's recipes", "act": 2, "options": ["accept", "refuse"]},
	"decision.V2": {"name": "Voss-beta's fragment", "act": 3, "options": ["protect", "abandon"]},
	"decision.A3": {"name": "How Aurelia learns the truth", "act": 4, "options": ["gentle", "crystal", "hide"]},
	"decision.V3": {"name": "Voss after her confession", "act": 4, "options": ["body", "archive", "erase"]},
	"decision.CH": {"name": "The Chorus", "act": 4, "options": ["voice", "suppress"]},
	"decision.VA": {"name": "Vael's deal", "act": 5, "options": ["deal", "refuse"]},
	"decision.A5": {"name": "Aurelia at the Archon's side", "act": 5, "options": ["spare", "kill"]},
	"decision.END": {"name": "The choice at the Heart", "act": 5, "options": ["perfect_organism", "last_humanity", "eternal_cycle", "original_sin", "second_heart", "lullaby"]},
	"decision.Z3": {"name": "How Ren learns the truth", "act": 4, "options": ["door", "recording", "lie"]},
	"decision.E3": {"name": "Magister Tessen", "act": 3, "options": ["spare", "kill"]},
	"decision.E2": {"name": "Kassian's mind", "act": 1, "options": ["archive", "digest"]},
}
