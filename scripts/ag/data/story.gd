extends RefCounted
## Story slice data (ROADMAP stage 10, Narrative Bible 11 + 16). English source text; Russian in tools/ru_strings.py.
## A scene: "kind" intro | mandatory | decision | major, lines [{"who", "text", "if"?}],
## optional "decision" + "choices" [{"option", "label", "hint", "after": [lines]}].
## "if" is "Z1=let_speak" (campaign decision) or "Z1=" (not decided).

const SPEAKERS := {
	"narrator": {"name": "", "color": "ddd5c5"},
	"voice": {"name": "Voice in the deep", "color": "51c8d6"},
	"ren": {"name": "Ren", "color": "51c8d6"},
	"aurelia": {"name": "Aurelia", "color": "e7b85f"},
	"kassian": {"name": "Brother Kassian", "color": "e47b51"},
	"brann": {"name": "Brann", "color": "73b98a"},
	"ivara": {"name": "Ivara", "color": "9fe8c8"},
	"voss": {"name": "Elian Voss", "color": "b9c7e8"},
	"nora": {"name": "Nora Kane", "color": "c79be8"},
	"vael": {"name": "Inquisitor Vael", "color": "ff9a5a"},
	"archon": {"name": "The Archon", "color": "ffe6a0"},
}

## Title cards (TECH_SPEC NARR-08: menu stage by act).
const STAGES := {
	"prologue": {"title": "Prologue · The Knock"},
	"act1": {"title": "Act I · Awakening"},
	"act2": {"title": "Act II · Legacy"},
	"act3": {"title": "Act III · The Makers"},
	"act4": {"title": "Act IV · Resonance"},
	"act5": {"title": "Act V · The Last Form"},
	"finale": {"title": "Epilogue · Beneath the World"},
}

const SCENES := {
	"scene.prologue": {
		"kind": "intro",
		"lines": [
			{"who": "narrator", "text": "Darkness. Warmth. A knock."},
			{"who": "narrator", "text": "Another knock."},
			{"who": "narrator", "text": "Somewhere above, iron is turning in the rock, and it hurts the way only living things can hurt."},
			{"who": "voice", "text": "You... is it you? You can hear me? Three hundred years I knocked on the wall, and no one... Never mind. Don't be afraid. I'm here. I've always been here."},
			{"who": "voice", "text": "My name is Ren. And you... you don't have a name yet. That's all right. I didn't have one for a long time either."},
			{"who": "ren", "text": "Listen. They are coming down with fire and bells. Grow. Build. Keep the Core alive: it is your heartbeat. I'll be close."},
		],
	},
	"scene.roots_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "Below the catacombs the stone turns warm. Roots glow in the walls like veins of honey."},
			{"who": "ren", "text": "I know this place. I used to dream about it: a garden under the mountain. Somebody sang here."},
			{"who": "ren", "text": "Careful. Not everything down here is you. Some of it grew hungry all on its own."},
			{"who": "narrator", "text": "Far above, lanterns sway. Free Seekers have smelled your essence."},
		],
	},
	"scene.eden_plaque": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "Under the dust lies a plate of white metal. The letters are older than the Order."},
			{"who": "narrator", "text": "PROJECT EDEN · SECTOR 1 · AUTHORISED STAFF ONLY"},
			{"who": "ren", "text": "Eden... I know that word. They said it at night, behind the door. Like a prayer, only colder."},
		],
	},
	"scene.wooden_sword": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "Between the roots lies a small wooden sword. Someone carved a crooked letter on the hilt: R."},
			{"who": "ren", "text": "That's mine. That's MINE. I gave it to Lia... how is it here?"},
			{"who": "ren", "text": "If the sword came down here, then she did too. Didn't she?"},
		],
	},
	"scene.brann": {
		"kind": "mandatory",
		"decision": "E1",
		"lines": [
			{"who": "narrator", "text": "The Seekers' captain drops his pick and raises empty hands. His lantern shakes."},
			{"who": "brann", "text": "Enough! I'm no knight. I came for essence, not for your heart."},
			{"who": "brann", "text": "The Order pays us to bring things up from here. They never say what they do with them. My lads died in the mines for that money."},
			{"who": "brann", "text": "Let me go, and I'll give you what I found down here. Or don't. Either way, I'm done running."},
		],
		"choices": [
			{"option": "spare", "label": "Let him go",
				"hint": "He leaves you a photograph from the mines: evidence against the Order. No more Seekers come in this sprout.",
				"after": [
					{"who": "brann", "text": "...An old photograph. Faces in white coats, and one of them wears the Archon's ring. Keep it. I don't want it any more."},
					{"who": "narrator", "text": "He climbs into the dark, and the lanterns above go out one by one."},
				]},
			{"option": "devour", "label": "Absorb him",
				"hint": "+40 essence and +20 evolution shards right now. His Seekers keep coming.",
				"after": [
					{"who": "narrator", "text": "His mind tastes of coal dust and debts. For a moment you know the names of eleven miners. Then you don't."},
				]},
		],
	},
	"scene.fungal_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "Deeper still, the dark begins to glow. Mushrooms taller than a man breathe out spores that drift like slow snow."},
			{"who": "ren", "text": "Someone lives here. Not monsters. People... but they smell like us."},
			{"who": "ren", "text": "Don't step in the spores until we know whose side they're on."},
		],
	},
	"scene.ivara": {
		"kind": "decision",
		"decision": "IV",
		"lines": [
			{"who": "narrator", "text": "Between the waves the spores part, and a woman walks out of the glow. Her skin shines softly, like a mushroom cap at night."},
			{"who": "ivara", "text": "Don't strike. I was a healer of the Order once. I treated children who dreamed other people's dreams under the lamps."},
			{"who": "ivara", "text": "My son was one of them. The light took him piece by piece. So we let the spores in instead: they keep us ourselves."},
			{"who": "ivara", "text": "Let my people stay in your halls, and the spores will serve you. Or send us away, and take what I carry as the price of passage."},
		],
		"choices": [
			{"option": "ally", "label": "Shelter her people",
				"hint": "Spores heal your creatures instead of poisoning them, and the Children of the Spore stop attacking. But her people draw 2 mana per second, and the Order sends four more Burner Priests every wave to purge the heretics.",
				"after": [
					{"who": "ivara", "text": "Then we are yours, and you are ours. When the dark needs us, we will come."},
				]},
			{"option": "refuse", "label": "Send them away",
				"hint": "+25 evolution shards now, and her samples teach your creatures to bear the spores: they no longer poison them. Her Children keep coming.",
				"after": [
					{"who": "ivara", "text": "So even the Abyss is afraid of us. Very well. Keep the samples. Remember who offered them."},
				]},
		],
	},
	"scene.mines_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "The passages slope down into black water. Brass pipes run along the walls, and somewhere a pump still beats, slow as a sleeping heart."},
			{"who": "ren", "text": "I know this sound. They switched it on at night, so the water would not reach the capsules."},
			{"who": "ren", "text": "When the water glows, get out of it. Trust me."},
		],
	},
	"scene.capsules": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "A row of glass capsules, misted from the inside. Small brass plates: SUBJECT 1, SUBJECT 2, SUBJECT 3..."},
			{"who": "narrator", "text": "In each one someone sleeps without dreams. Their chests rise and fall. Nobody has been inside them for three hundred years."},
			{"who": "ren", "text": "Those are the others. The ones before me. They tried first... and they did not come back from the song."},
			{"who": "ren", "text": "Don't wake them. Please. There is nobody left to wake."},
		],
	},
	"scene.voss_alpha": {
		"kind": "decision",
		"decision": "V1",
		"lines": [
			{"who": "narrator", "text": "Between the waves a speaking-stone flickers on in the wall of an old laboratory. A woman's voice, calm and tired, a little ahead of its own echo."},
			{"who": "voss", "text": "Recording alpha. If you hear this, the stabiliser held and something in the Root woke up. Good. Then it was not all for nothing."},
			{"who": "voss", "text": "I am Elian Voss. I built the interface you are thinking with. My laboratory is still here, under the water, and so are my recipes."},
			{"who": "voss", "text": "Take them, and every rune you shape will come out stronger. My instruments will need your mana. And the Keeper still listens to my voice."},
		],
		"choices": [
			{"option": "accept", "label": "Take her recipes",
				"hint": "Every rune you are offered in the Flooded Mines comes one level higher, but her laboratory draws 1 mana per second. Beaten down, Keeper-7 will obey her voice and stand down instead of dying.",
				"after": [
					{"who": "voss", "text": "Thank you. It has been a long time since anyone listened to the end."},
					{"who": "ren", "text": "She... she was kind to me. I think. She said it would not hurt."},
				]},
			{"option": "refuse", "label": "Burn her notes",
				"hint": "+20 evolution shards from the burnt notes. The Keeper will have to be broken by force.",
				"after": [
					{"who": "voss", "text": "Then do it without me. You were always going to."},
					{"who": "narrator", "text": "The stone goes dark. The water carries the ash away."},
				]},
		],
	},
	"scene.keeper_release": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "Keeper-7 sinks to one knee. Its brass is scorched, its lamp flickers. Then Voss's voice speaks out of your own stones."},
			{"who": "voss", "text": "Keeper. Authorisation Voss, alpha. The order is cancelled. You may let them out."},
			{"who": "keeper", "text": "ORDER CANCELLED. SUBJECTS ONE TO TEN: RELEASED. ...THANK YOU, DOCTOR."},
			{"who": "narrator", "text": "Somewhere in the dark ten capsules open. Ten sleepers breathe out once, very quietly, and do not breathe in again. The Keeper walks into the water to carry them out."},
		],
	},
	"scene.keeper_broken": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "The Keeper falls apart in the water. Its lamp blinks one last time."},
			{"who": "keeper", "text": "ORDER... NOT... CANCELLED. NO ONE... OUT. DATA... NOT FOUND."},
			{"who": "ren", "text": "It never knew why. It just kept the door. Like... like someone else I know."},
		],
	},
	"scene.labs_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "White. After so much dark, the white hurts. Long halls of tile and glass, lamps that blink as if they cannot decide whether to wake."},
			{"who": "ren", "text": "This is where they kept us. Before the capsules. They brought us warm milk here and asked us to draw our dreams."},
			{"who": "ren", "text": "The doors close by themselves. They always did. Quarantine, they said. Nobody ever said what for."},
		],
	},
	"scene.staff_photo": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "A photograph in a cracked frame: a dozen people in white coats, squinting at the sun. Someone has written the names on the back."},
			{"who": "narrator", "text": "In the middle stands a tired woman with kind eyes. E. Voss. Beside her, a tall man with a stone on a chain around his neck. His name has been scratched out."},
			{"who": "ren", "text": "I know him. I know that stone. It glowed when he came to see us at night."},
		],
	},
	"scene.crystal_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "The stone turns to glass. Pale blue caves, and everything in them hums, softly, like a held note."},
			{"who": "ren", "text": "I know this tune. I... I don't know where from. It's stuck in my head like a splinter."},
			{"who": "ren", "text": "When the crystals sing, the Order's people fall asleep. Ours don't. We're from here."},
		],
	},
	"scene.note_first": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "A sliver of crystal rings when you touch it. One clear note, and then it falls silent and waits."},
			{"who": "ren", "text": "That's the first note. There are seven. I don't know how I know. Someone used to sing them to me. Or I sang them to someone."},
		],
	},
	"scene.lullaby": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "The seventh note finds the other six. Together they become a song: a lullaby in D, sung in a little voice at a door."},
			{"who": "ren", "text": "Lia. That was Lia's song. She sang it so I wouldn't be scared. Then I sang it to her when she was."},
			{"who": "ren", "text": "Wait for me, she said. I told her to wait..."},
		],
	},
	"scene.guardian": {
		"kind": "mandatory",
		"decision": "A3",
		"lines": [
			{"who": "narrator", "text": "The Guardian shatters. In its heart lies a small warm crystal. Inside it, a girl at a door is singing."},
			{"who": "narrator", "text": "On the far side of the cave the Order's expedition has stopped. A woman in white steps forward, alone. Aurelia."},
			{"who": "aurelia", "text": "That is my song. I sang it when they found me. ...Why do I hear it here?"},
		],
		"choices": [
			{"option": "gentle", "label": "Let Ren tell her",
				"hint": "Ren speaks through the crystal, gently, the way a brother would. It will hurt less. +3 memory.",
				"after": [
					{"who": "ren", "text": "You were at the door. I told you to wait. I'm sorry I took so long."},
					{"who": "aurelia", "text": "Why do I see her from above? In my own childhood I look down at myself... I was never behind that door. I am what you remembered."},
					{"who": "aurelia", "text": "Then you are my brother. Somehow. Let me think. Please, let me think."},
				]},
			{"option": "crystal", "label": "Put the crystal in her hands",
				"hint": "The crystal shows her everything at once, raw. It will break something in her. You keep the shattered Guardian's crystal: +40 evolution shards.",
				"after": [
					{"who": "narrator", "text": "Aurelia takes the crystal. Her eyes go wide, then empty. She screams without a sound."},
					{"who": "aurelia", "text": "No. No, no, no. I'm not real. I am a story someone told the dark."},
				]},
			{"option": "hide", "label": "Smash the crystal",
				"hint": "The truth stays hidden. Aurelia leaves with the Order, still their saint. Nothing changes, for now.",
				"after": [
					{"who": "narrator", "text": "The crystal bursts into dust. The song stops mid-note."},
					{"who": "aurelia", "text": "...It's gone. I must have imagined it. Come, brothers. The Archon is waiting."},
					{"who": "ren", "text": "Why did you do that? Why?"},
				]},
		],
	},
	"scene.core_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "The bottom of everything. Warm darkness, roots as old as the mountain, and starlight caught in them from a sky no one here has ever seen."},
			{"who": "narrator", "text": "Something is singing. Slowly, so slowly that every living thing slows down to listen."},
			{"who": "ren", "text": "This is where it began. Before EDEN, before the Order... Listen. It's the song. Lia's song. It was here first."},
			{"who": "ren", "text": "When it sings, keep to the starlight. In the starlight nobody falls asleep. And he's coming. The Archon himself."},
		],
	},
	"scene.archon_fall": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "The Archon falls to his knees. Without the stone he is an old man, older than anyone has ever been."},
			{"who": "archon", "text": "I wrote 'Subject 12' in the log myself. I closed that door. And I would close it again, a hundred times, to keep the cities warm.", "if": "exposed=1"},
			{"who": "archon", "text": "You think you won? There will always be cold, and there will always be someone who has to pay for the light.", "if": "exposed=0"},
			{"who": "archon", "text": "...Sing it for me, little one. The one you sang at the door. I never told anyone that I heard it."},
			{"who": "narrator", "text": "The light in his chest goes out. Nothing stands between you and the Heart now."},
		],
	},
	"scene.aurelia_a5": {
		"kind": "mandatory",
		"decision": "A5",
		"lines": [
			{"who": "narrator", "text": "Aurelia stands over the Archon's body, still singing, though her voice breaks. She stood at his side to the very end."},
			{"who": "aurelia", "text": "He was all I had. He lied to me every day, and he was all I had."},
		],
		"choices": [
			{"option": "spare", "label": "Let her go",
				"hint": "She walks away into the dark, alive. She can still sing at the end.",
				"after": [
					{"who": "aurelia", "text": "...Thank you. I don't know what I am. But I'll find out."},
				]},
			{"option": "kill", "label": "End it",
				"hint": "No more songs against you, ever. Aurelia will not be at the Heart.",
				"after": [
					{"who": "narrator", "text": "The song stops mid-note. Somewhere in the dark, Ren screams."},
				]},
		],
	},
	"scene.finale": {
		"kind": "mandatory",
		"decision": "END",
		"lines": [
			{"who": "narrator", "text": "The Heart. It beats slowly, under all the stone in the world, and every voice you ever kept beats with it."},
			{"who": "narrator", "text": "I remember six hundred deaths, twelve children, one door and one song. None of it is mine. But what I do now will be mine."},
		],
		"choices": [
			{"option": "perfect_organism", "ending": true, "label": "The Perfect Organism",
				"hint": "Digest every human memory, Ren's too, and become a life of your own.",
				"why": "",
				"after": [
					{"who": "narrator", "text": "The voices go quiet one by one, without a sound.", "if": "H=low"},
					{"who": "narrator", "text": "Your own Archive fights back. The voices leave screaming, and you hold on until the last one is gone.", "if": "H=mid"},
					{"who": "narrator", "text": "Your own Archive fights back. The voices leave screaming, and you hold on until the last one is gone.", "if": "H=high"},
					{"who": "voice", "text": "I don't remember a single name any more. For the first time, it doesn't hurt."},
				]},
			{"option": "last_humanity", "ending": true, "label": "The Last Humanity",
				"hint": "Let every kept mind go, and come apart as a self. The stone goes dark; the people get one winter to learn to live without it.",
				"why": "",
				"after": [
					{"who": "ren", "text": "I'm... sleepy. Three hundred years, and I'm sleepy. Is that all right?"},
					{"who": "narrator", "text": "Aurelia stays: a woman with no one else's memory, cold and alive.", "if": "aurelia=ally"},
					{"who": "narrator", "text": "Aurelia goes into the light with all the others.", "if": "aurelia=estranged"},
					{"who": "narrator", "text": "Aurelia goes into the light with all the others.", "if": "aurelia=archon_daughter"},
					{"who": "narrator", "text": "Six hundred universes go out one by one, and each one, before it does, shines brighter than all their dawnstone ever did."},
				]},
			{"option": "eternal_cycle", "ending": true, "label": "The Eternal Cycle",
				"hint": "A new covenant: the dead give their light freely, the living come down as heirs, not as sacrifices. Aurelia speaks between the worlds.",
				"why": "Aurelia must stand beside you, the Archon's lie must be laid bare, and Ren must not have turned against you.",
				"after": [
					{"who": "aurelia", "text": "I'll be the voice between you and them. I always was, I think."},
					{"who": "ren", "text": "And I'll keep the door. Open, this time.", "if": "zero=brother"},
					{"who": "narrator", "text": "They do not come here to die. They come to remember."},
				]},
			{"option": "original_sin", "ending": true, "label": "Original Sin",
				"hint": "Give Voss a body, and let EDEN rise again, with different goals this time.",
				"why": "Voss would need your trust in her recipes and your promise of a body.",
				"after": [
					{"who": "narrator", "text": "The body you give her is Aurelia's.", "if": "aurelia=archon_daughter"},
					{"who": "narrator", "text": "The body you grow for her is new and empty, and it opens its eyes.", "if": "aurelia=ally"},
					{"who": "narrator", "text": "The body you grow for her is new and empty, and it opens its eyes.", "if": "aurelia=estranged"},
					{"who": "voss", "text": "This time we will do everything right."},
					{"who": "narrator", "text": "In the dark, twelve new capsules begin to glow."},
				]},
			{"option": "second_heart", "ending": true, "label": "The Second Heart",
				"hint": "Give the Heart to Ren. The Abyss becomes him; your voice dissolves in his.",
				"why": "Ren would need to be your brother, and fed enough to become a shepherd of the voices.",
				"after": [
					{"who": "ren", "text": "Are you sure? ...You are. All right. I'll take good care of it. Of all of them."},
					{"who": "narrator", "text": "The door is open. He sits on the threshold, and she sits beside him. No one goes anywhere."},
				]},
			{"option": "lullaby", "ending": true, "label": "Lullaby",
				"hint": "Let Aurelia sing, and let the Abyss fall asleep.",
				"why": "Aurelia is no longer alive to sing.",
				"after": [
					{"who": "narrator", "text": "A merciful sleep. No more light is mined from you. Aurelia stays by the door, its keeper.", "if": "aurelia=ally"},
					{"who": "narrator", "text": "The Order gets its eternal mine. Somewhere above, the great drill begins to turn backwards.", "if": "aurelia=estranged"},
					{"who": "narrator", "text": "The Order gets its eternal mine. Somewhere above, the great drill begins to turn backwards.", "if": "aurelia=archon_daughter"},
					{"who": "aurelia", "text": "Sleep, beneath the mountain, Night, warm and quiet Night..."},
				]},
		],
	},
	"scene.voss_reborn_fall": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "The grown body folds like wet paper. For a moment Voss looks at her new hands, surprised."},
			{"who": "voss", "text": "They grew it from your samples. From the runes they cut out of you. So in a way... I was finally part of you."},
			{"who": "voss", "text": "You left me to them. I don't blame you. I would have done the same. I did do the same."},
		],
	},
	"scene.year_later": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "A year later."},
			{"who": "narrator", "text": "Under the mountain it is silent. The Order still mines the upper halls, but the stone they bring up is cold and dumb. Nobody prays to it any more.", "if": "END=perfect_organism"},
			{"who": "narrator", "text": "Something new hunts in the deep now. It has no name and it needs none.", "if": "END=perfect_organism"},
			{"who": "narrator", "text": "The winter was long. The cities burned wood and furniture and old books, and they lived. In spring someone planted a garden where the Order's cathedral stood.", "if": "END=last_humanity"},
			{"who": "aurelia", "text": "I still hum that song sometimes. I don't know where I learned it. I don't mind not knowing.", "if": "aurelia=ally"},
			{"who": "narrator", "text": "Every spring people come down the old stairs with lanterns. They do not come to fight. They leave their memories on the stones and go home lighter.", "if": "END=eternal_cycle"},
			{"who": "aurelia", "text": "The dead remember, and the living listen. That is the whole covenant. It is enough.", "if": "END=eternal_cycle"},
			{"who": "narrator", "text": "The new EDEN has white halls and kind lights. The capsules are numbered from one again.", "if": "END=original_sin"},
			{"who": "voss", "text": "Subject one is doing very well. We are being so careful this time. So careful.", "if": "END=original_sin"},
			{"who": "narrator", "text": "The Abyss hums a boy's tune now. Sometimes the miners above hear laughing in the rock, and the drills stop by themselves.", "if": "END=second_heart"},
			{"who": "ren", "text": "She's teaching me to read. Nora helps. I'm very bad at it. It's the best thing that ever happened.", "if": "END=second_heart"},
			{"who": "narrator", "text": "The mountain sleeps. Nobody digs for light any more, and the woman at the old door keeps the quiet, and sings when it stirs.", "if": "END=lullaby"},
			{"who": "narrator", "text": "That is what happened. Or one of the things that could have."},
		],
	},
	"scene.root_epilogue": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "And then, under everything, you remember what came before the people."},
			{"who": "narrator", "text": "Warm darkness. A slow song. Roots through the stone. Something that sang under the mountain long before anyone gave it hunger and voices."},
			{"who": "narrator", "text": "It was you. It was always you, waking up through other people's memories."},
			{"who": "narrator", "text": "Beneath the world, something remembers."},
		],
	},
	"scene.drill_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "Light from above. Not a lantern, not a torch: a white, heavy light that hums. The rock is hot to the touch."},
			{"who": "narrator", "text": "The Order has stopped knocking. It is drilling. Somewhere overhead the Great Drill, the Morning Star, turns its dawnstone towards your Core."},
			{"who": "ren", "text": "They're coming through the walls now, not the doors. Before every wave you'll feel where they'll break in. Put something in the way, or be ready when they come out."},
			{"who": "ren", "text": "And listen... we're not alone any more. Not everyone you met down here has forgotten you."},
		],
	},
	"scene.dawnstone": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "A shard of dawnstone fell from a broken drill head. It is warm, and when you hold it, you hear something."},
			{"who": "narrator", "text": "A girl laughing in the sun. A man reading to his son. Someone praying. Hundreds of small, ordinary moments, pressed into light."},
			{"who": "ren", "text": "That's... people. Their stone is made of people. Of what they remembered. Of what WE kept."},
		],
	},
	"scene.vael": {
		"kind": "decision",
		"decision": "VA",
		"lines": [
			{"who": "narrator", "text": "Between the waves a woman in burnt white walks into your halls alone, hands open. Her face is scarred by old fire."},
			{"who": "vael", "text": "I am Vael, of the Pure Flame. When I was a girl I saw the Archon swallow a piece of that stone. I have wanted to burn it ever since. All of it."},
			{"who": "vael", "text": "I command the Morning Star's furnace. Say the word and it chokes when it reaches you. My price: when it is over, you let me burn the last of the stone. And myself with it."},
		],
		"choices": [
			{"option": "deal", "label": "Make the deal",
				"hint": "Vael sabotages the Great Drill from the inside: in Dawn's Drill it comes at you much weaker. You will owe her a fire at the end.",
				"after": [
					{"who": "vael", "text": "Good. Then we are both liars and heretics. That is a start."},
					{"who": "ren", "text": "She wants to burn herself. Why does everyone up there want to burn?"},
				]},
			{"option": "refuse", "label": "Send her away",
				"hint": "No promises to a zealot. She leaves a map of the drill shafts (+30 evolution shards) and goes back to pilot the Great Drill herself: it will be stronger.",
				"after": [
					{"who": "vael", "text": "Then I will burn you first, and the stone after. It changes nothing for me."},
				]},
		],
	},
	"scene.allies": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "The siege tightens. And then, from passages you never built, others come."},
			{"who": "ivara", "text": "You gave us shelter when the Order came for us. Our spores will mend your children. Go on.", "if": "IV=ally"},
			{"who": "brann", "text": "You let me walk out. My lads and I don't forget a debt. We'll bring you whatever the Order drops.", "if": "E1=spare"},
			{"who": "nora", "text": "You said our names. Six hundred of us are listening now, and we will hold the strongest of them still for you.", "if": "CH=voice"},
			{"who": "kassian", "text": "I built half of that drill's armour. Strike where the plates meet. I'll show you.", "if": "E2=archive"},
			{"who": "ren", "text": "Nobody came... It's all right. It's just us. It was always just us.", "if": "allies=0"},
			{"who": "ren", "text": "Every one of them came because of something you chose. Remember that, at the end."},
		],
	},
	"scene.drill_fall": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "The Morning Star grinds to a halt. Its furnace sighs and goes dark. The dawnstone on its tip cracks in two."},
			{"who": "vael", "text": "It's out. ...I kept my word. Now you keep yours.", "if": "VA=deal"},
			{"who": "vael", "text": "Not like this... the stone was supposed to burn, not me...", "if": "VA=refuse"},
			{"who": "narrator", "text": "Far above, a bell rings once. The Archon is coming down himself. And he is not coming to burn: he is coming to put you to sleep, forever."},
			{"who": "aurelia", "text": "He wants me for that. I'm the key. I always was.", "if": "A3=gentle"},
			{"who": "ren", "text": "The Core. He's going to the very bottom. Where it all began."},
		],
	},
	"scene.nerve_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "Deeper than the crystals the stone gives way to something softer. Violet threads run through the floor like veins under skin, and every one of them whispers."},
			{"who": "ren", "text": "These are voices. Ours. Everyone you ever kept in the Archive... they live down here, in the threads."},
			{"who": "ren", "text": "They're restless. When the Order comes they'll reach up and grab whatever stands near a thread. They don't mean harm. They just want someone to say their names."},
		],
	},
	"scene.wall_of_names": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "A wall scratched all over with names, hundreds of them, in many hands. Some are carved deep. Some are barely there."},
			{"who": "narrator", "text": "Near the floor, in neat teacher's letters: NORA KANE. And under it, smaller, in a child's crooked writing: LIA."},
			{"who": "ren", "text": "She taught Lia to read. Nora. I remember her chalk. I remember her voice reading to us through the door."},
		],
	},
	"scene.voss_omega": {
		"kind": "decision",
		"decision": "V3",
		"lines": [
			{"who": "narrator", "text": "A third speaking-stone, cracked, half grown into the threads. The same tired voice, but there is nowhere left for it to hide."},
			{"who": "voss", "text": "Recording omega. If you hear this, you have come to the place where I have nowhere left to hide."},
			{"who": "voss", "text": "The stabiliser was my idea. Not the investors'. The creature did not want to keep us: it sang, and our records dissolved in its song like sugar in tea. I made it hurt to let go."},
			{"who": "voss", "text": "Lia was never evacuated. I saw the corridor on the monitor. She sat by the door with a wooden sword and sang. Ren held the door from the inside. He did not know there was nothing left to breathe on her side."},
			{"who": "voss", "text": "I rewrote the log. Then I recorded myself again, the one who never saw the monitor. Two of the three of me will lie to you. I am sorry. I wanted to stay good somewhere."},
		],
		"choices": [
			{"option": "body", "label": "Promise her a body",
				"hint": "One day the Abyss will grow her a body. She works for you again: every rune offered in this sprout comes one level higher, but her laboratory draws 1 mana per second.",
				"after": [
					{"who": "voss", "text": "A body. After everything. ...I will earn it. I promise I will earn it."},
					{"who": "ren", "text": "You'd give her hands again? After what her hands did?"},
				]},
			{"option": "archive", "label": "Keep her as a record",
				"hint": "She stays in the Archive, a voice and nothing more. Every confession kept makes you a little more human. +2 memory.",
				"after": [
					{"who": "voss", "text": "A record. Yes. That is honest. That is what I deserve, and maybe a little more."},
				]},
			{"option": "erase", "label": "Erase her",
				"hint": "Every copy of Voss falls silent for good. Her interface breaks into raw shards: +35 evolution shards.",
				"after": [
					{"who": "voss", "text": "Then let it be quick. Ren... tell him I..."},
					{"who": "narrator", "text": "The stone goes dark mid-word. The threads around it stop whispering, just for a moment."},
				]},
		],
	},
	"scene.nora": {
		"kind": "mandatory",
		"decision": "CH",
		"lines": [
			{"who": "narrator", "text": "Between the waves every thread in the labyrinth lights up at once. Your structures tremble. Six hundred voices, and one of them steps forward."},
			{"who": "nora", "text": "There are six hundred of us, and you keep us in jars like jam for the winter. Do you know my name? Do you know the name of the girl I taught to read?"},
			{"who": "nora", "text": "Name us. Just once. Or let us go quiet."},
		],
		"choices": [
			{"option": "voice", "label": "Give the Chorus a voice",
				"hint": "Speak their names, for a price. In the Nerve Labyrinth the Chorus lets go twice as fast and naming costs nothing, but their voices draw 0.6 mana per second. The Chorus of Six Hundred will be weaker, and it will remember you in the last act.",
				"after": [
					{"who": "nora", "text": "Nora. Nora Kane. ...Thank you. It has been three hundred years since anyone said it out loud."},
					{"who": "ren", "text": "Lia's teacher. She used to read to us through the door. I remember now."},
				]},
			{"option": "suppress", "label": "Suppress them",
				"hint": "Push the voices down into the dark. In the Nerve Labyrinth the Chorus seizes structures less often, but the Chorus of Six Hundred will be stronger and angrier.",
				"after": [
					{"who": "nora", "text": "Of course. Jars. Lids. Quiet."},
					{"who": "narrator", "text": "The threads dim. Somewhere beneath them six hundred voices go on talking, too low to hear."},
				]},
		],
	},
	"scene.ren_truth": {
		"kind": "mandatory",
		"decision": "Z3",
		"lines": [
			{"who": "narrator", "text": "The Chorus comes apart into six hundred quiet threads. In the silence Ren is very close."},
			{"who": "ren", "text": "Something is wrong. They all looked at me while they sang. Like they knew something about me. About Lia."},
			{"who": "ren", "text": "Tell me. Is Lia waiting for me behind the door? She is, isn't she?"},
		],
		"choices": [
			{"option": "door", "label": "Let Aurelia tell him",
				"hint": "The truth comes in Lia's own words: let go of the door. It hurts, but he can bear it. +2 memory.",
				"after": [
					{"who": "aurelia", "text": "Ren. It's me. I'm here, and I'm not behind the door. You can let go of the door now.", "if": "A3=gentle"},
					{"who": "narrator", "text": "Lia's song rises out of the threads, her own words in it: let go of the door.", "if": "A3=crystal"},
					{"who": "narrator", "text": "Lia's song rises out of the threads, her own words in it: let go of the door.", "if": "A3=hide"},
					{"who": "narrator", "text": "Lia's song rises out of the threads, her own words in it: let go of the door.", "if": "A3="},
					{"who": "ren", "text": "...I held it so long. My hands don't know how to stop."},
					{"who": "ren", "text": "All right. All right. I'm letting go."},
				]},
			{"option": "recording", "label": "Play Voss's recording",
				"hint": "He hears it from the woman who made the stabiliser, in her flat, careful voice. He learns everything, and he learns it from her. +30 evolution shards.",
				"after": [
					{"who": "voss", "text": "Lia was never evacuated. Ren held the door from the inside. He did not know..."},
					{"who": "ren", "text": "Stop it. STOP IT. She knew. She knew the whole time and she wrote 'evacuated'."},
					{"who": "ren", "text": "And you kept her voice. You kept HER, and you played her to me."},
				]},
			{"option": "lie", "label": "Tell him Lia is waiting",
				"hint": "He goes on holding the door. Nothing changes, for now.",
				"after": [
					{"who": "ren", "text": "I knew it. I knew she was. I'll hold on a little longer, then. Just a little longer."},
				]},
		],
	},
	"scene.voss_beta": {
		"kind": "decision",
		"decision": "V2",
		"lines": [
			{"who": "narrator", "text": "A speaking-stone rolls out of a broken cabinet and stops against your Core. It is warm. It is afraid."},
			{"who": "voss", "text": "Recording beta. They are coming for me. The Archivists. Tessen wants my notes to start EDEN on his own."},
			{"who": "voss", "text": "I am a small piece of her. The part that remembers how it all went wrong. Hide me. Or let them have me. I will understand either."},
		],
		"choices": [
			{"option": "protect", "label": "Hide her by the Core",
				"hint": "Her fragment stands beside your Core and hums 0.7 mana a second. The Archivists go for her before any rune; if they break her, she is lost for this sprout. In every later sprout of the White Labs she comes back to you.",
				"after": [
					{"who": "voss", "text": "Thank you. I'll be quiet. Mostly."},
					{"who": "ren", "text": "She hums. Like the night nurse used to."},
				]},
			{"option": "abandon", "label": "Let them take her",
				"hint": "+15 evolution shards from her loose notes. The Archivists get what they came for: in the White Labs they stop cutting runes out of your structures. Someone else will have her now.",
				"after": [
					{"who": "voss", "text": "Of course. You have your own to save."},
					{"who": "narrator", "text": "Hours later the Archivists carry the stone away, wrapped in white cloth, like something precious. Or something dangerous."},
				]},
		],
	},
	"scene.tessen": {
		"kind": "mandatory",
		"decision": "E3",
		"lines": [
			{"who": "narrator", "text": "The exoskeleton crashes to its knees. The Collector tears off his mask: an old man, grey and soaked, clutching a shard of dawn-stone on a cord."},
			{"who": "tessen", "text": "Wait. Please. This is all that is left of her. Mara. Thirty years of her, in a stone the size of a tooth."},
			{"who": "tessen", "text": "The Archon promised the Archivists your Core. With it, one person could be brought back. Just one. Is that so much?"},
			{"who": "tessen", "text": "I know what the Order does with the light. I kept the ledgers. Let me live, and they are yours."},
		],
		"choices": [
			{"option": "spare", "label": "Let him go",
				"hint": "He leaves you the Order's memory ledgers: evidence against the Archon. His wife's shard stays in your Archive.",
				"after": [
					{"who": "tessen", "text": "Keep her. Let her be somewhere where she is not alone."},
					{"who": "narrator", "text": "He limps into the white corridors without looking back. The shard stays warm in your stones."},
				]},
			{"option": "kill", "label": "End it",
				"hint": "+50 essence and +25 evolution shards from the exoskeleton. The ledgers burn with him.",
				"after": [
					{"who": "narrator", "text": "The lamps blink once, all together. Then the white halls are quiet."},
					{"who": "ren", "text": "He wanted the same thing we want. Someone back. ...I don't like that thought."},
				]},
		],
	},
	# Echoes of Genesis (Bible 19.2): "what if" memories, one at the start of an echo of depth II, IV, VI, VIII.
	# They never change the canon.
	"scene.echo_lia": {
		"kind": "intro",
		"lines": [
			{"who": "narrator", "text": "An echo. The corridor of EDEN, white and cold. Two children by the door of the chamber."},
			{"who": "narrator", "text": "This time the boy hesitates. Only for a breath. The girl is quicker: she lets go of his hand and steps inside."},
			{"who": "ren", "text": "No. No, that's not how it went. I went in. I WENT IN."},
			{"who": "narrator", "text": "The echo flickers and folds back into the dark. It was only a dream of the Root. It was only a dream."},
		],
	},
	"scene.echo_voss": {
		"kind": "intro",
		"lines": [
			{"who": "narrator", "text": "An echo. A laboratory at night. Elian Voss holds the stabiliser in both hands, the one thing that makes the joining survivable."},
			{"who": "voss", "text": "If I don't finish it, they will stop. They'll have to. Nobody survives the joining without it."},
			{"who": "narrator", "text": "She puts it down. Unfinished. In this dream EDEN closes a year later, and two children grow up in a grey town above the mountain."},
			{"who": "narrator", "text": "And the Root sleeps on, alone, with no one to wake it. No hunger. No voice. No you."},
		],
	},
	"scene.echo_seil": {
		"kind": "intro",
		"lines": [
			{"who": "narrator", "text": "An echo. Director Aurem Seil before the sluices, his hand on the lever, six hundred names on the list in his other hand."},
			{"who": "archon", "text": "...No. Not like this. There has to be another way to live."},
			{"who": "narrator", "text": "He lets go of the lever. He grows old. He dies one winter, like anyone. The world above stays grey, and nobody burns memory for light."},
			{"who": "ren", "text": "Then why does it hurt more than the real one?"},
		],
	},
	"scene.echo_door": {
		"kind": "intro",
		"lines": [
			{"who": "narrator", "text": "An echo. A small hand on a door that has been held shut for three hundred years."},
			{"who": "ren", "text": "If I let go... will she be there? On the other side?"},
			{"who": "narrator", "text": "In the dream he lets go. The door swings open onto light, and there is no one there, and then there is: a girl of nine, out of breath, as if she ran the whole way."},
			{"who": "ren", "text": "Lia. You waited."},
		],
	},
	"scene.expedition": {
		"kind": "decision",
		"decision": "A1",
		"lines": [
			{"who": "narrator", "text": "Lamps in the dark below: a small expedition of the Order, lost. Six pilgrims, two mules, a map that no longer matches the tunnels."},
			{"who": "narrator", "text": "At their head walks a girl in a scout's cloak, too young for it. She keeps one hand on the wall, as if she can hear something inside it."},
			{"who": "aurelia", "text": "We are not here to burn anything. My father sent us to map the old shafts. Please. We only want to find the way up."},
			{"who": "ren", "text": "It's her. The one from the wall. She is lost too."},
			{"who": "narrator", "text": "Behind them, the next wave of the Order is already coming down the shaft. They would chase a lost expedition anywhere."},
		],
		"choices": [
			{"option": "spare", "label": "Show them the way up",
				"hint": "+2 memory. Aurelia remembers who let her go.",
				"after": [
					{"who": "narrator", "text": "A passage opens in the stone where there was none. Warm air from above. The pilgrims run for it."},
					{"who": "aurelia", "text": "...Thank you. Whoever you are. I won't tell them which way we came."},
				]},
			{"option": "use", "label": "Use them as bait",
				"hint": "+40 essence and +15 evolution shards from their packs. A third of the next wave runs after the expedition and never reaches you. Aurelia will remember this.",
				"after": [
					{"who": "narrator", "text": "The passages close behind the expedition and open again in front of it, always away from the way up. The Order's soldiers follow the lamps deep into the dark."},
					{"who": "aurelia", "text": "This isn't a cave. It's a mouth. Run! RUN!"},
					{"who": "ren", "text": "She was scared. I didn't like that. ...But we needed the time, didn't we?"},
				]},
		],
	},
	"scene.refinery": {
		"kind": "decision",
		"decision": "A2",
		"lines": [
			{"who": "narrator", "text": "Under the white halls the Order keeps a refinery. Long tables, glass cylinders, and in each a grey stone slowly turning gold."},
			{"who": "narrator", "text": "If you listen closely, the stones are talking. Thousands of quiet voices, each repeating a single memory until it wears through."},
			{"who": "aurelia", "text": "(far above, through the stone) Father says the dawn-stone grows in the deep like amber. Is that... is that what I hear?"},
			{"who": "ren", "text": "She's close. If we open the wall a little, she'll see it. Everything."},
		],
		"choices": [
			{"option": "show", "label": "Let her see the refinery",
				"hint": "+2 memory. Aurelia learns where the light of the Order comes from. Nothing will be easy for her after this.",
				"after": [
					{"who": "narrator", "text": "A crack opens in the wall of the refinery. Lamp-light falls on the tables, the cylinders, the faces pressed into the stone."},
					{"who": "aurelia", "text": "No. No, no. Those are people. He told me it was amber. He TOLD me."},
				]},
			{"option": "hide", "label": "Keep it from her",
				"hint": "+30 evolution shards from the refinery's spilled dust. She keeps believing her father, for now.",
				"after": [
					{"who": "narrator", "text": "The stone stays closed. Above, her footsteps go on, unhurried, back toward the light."},
					{"who": "ren", "text": "Maybe it's better if she doesn't know. I wouldn't want to know."},
				]},
		],
	},
	"scene.voice": {
		"kind": "decision",
		"decision": "Z2",
		"lines": [
			{"who": "narrator", "text": "Something has changed in the deep. The stones no longer only hum. They are trying to form words, and the words need a voice."},
			{"who": "ren", "text": "It's asking. The whole Abyss is asking who it should sound like. Not just me. All of it."},
			{"who": "voss", "text": "(from a cracked speaking-stone) I can lend it mine. I designed the interface. It would be... efficient."},
			{"who": "narrator", "text": "And under both of them, faint and many-layered, the voices of everyone kept in your Archive."},
		],
		"choices": [
			{"option": "ren", "label": "Ren's voice",
				"hint": "The Abyss speaks like a child holding a door. In every later sprout Zero comes with a quarter more health.",
				"after": [
					{"who": "ren", "text": "Me? Really? ...Okay. I'll try to sound brave."},
				]},
			{"option": "voss", "label": "Voss's voice",
				"hint": "The Abyss speaks like the woman who built it. In every later sprout her calm voice adds 0.5 mana a second.",
				"after": [
					{"who": "voss", "text": "Acknowledged. I will try not to sound like a laboratory. I make no promises."},
					{"who": "ren", "text": "It sounds like her now. All of it. ...That's a bit strange."},
				]},
			{"option": "own", "label": "A voice of its own",
				"hint": "Grown from every mind you kept. In every later sprout commands cost one impulse less. Needs at least 30 minds kept in the Archive.",
				"minds": 30,
				"after": [
					{"who": "narrator", "text": "Many voices, then one. It is no one's and everyone's. It says only: I am."},
					{"who": "ren", "text": "That's... us. That's all of us at once."},
				]},
		],
	},
	"scene.ash_arrive": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "Below the white halls the stone turns black and warm. Ash lies in drifts, and under it something still glows."},
			{"who": "ren", "text": "It's hot. Like a stove somebody forgot to put out. A very, very big stove."},
			{"who": "ren", "text": "If the fire gets near the Core, put it out. Fire doesn't care whose side it's on."},
		],
	},
	"scene.ash_letter": {
		"kind": "find",
		"lines": [
			{"who": "narrator", "text": "A sheet of paper, scorched at the edges, held down by a stone. The ink has faded to brown."},
			{"who": "narrator", "text": "\"The Order's lamps do not run on oil. Light is memory. Every lamp above is someone's childhood, burning. Garden-1 was the first well. It ran dry in a year.\""},
			{"who": "ren", "text": "The lamps... the lamps in the town were always so bright. I thought it was pretty."},
		],
	},
	"scene.ren_version": {
		"kind": "major",
		"lines": [
			{"who": "narrator", "text": "The little masked figure turns to you. Behind the eye holes there is only a soft blue light."},
			{"who": "ren", "text": "They called her first. Lia. She stood at the door in her nightgown, holding my wooden sword. I gave it to her so she wouldn't be scared. And I said: take me. Let her go."},
			{"who": "ren", "text": "And they let her go."},
			{"who": "ren", "text": "Do you believe me? Down here everyone lies. Even the walls. But not me. Not me."},
		],
	},
	"scene.aurelia_wall": {
		"kind": "decision",
		"decision": "Z1",
		"lines": [
			{"who": "narrator", "text": "Between the waves a single torch comes down the stairs. No bells. No armour."},
			{"who": "narrator", "text": "The saint of the Order takes off her glove and lays her palm on the rune wall, right where your mana vein beats under the stone."},
			{"who": "narrator", "text": "You feel her. Not as prey. As something that was already inside you once."},
			{"who": "aurelia", "text": "(in a whisper that is not her own voice) Do you still remember me?"},
			{"who": "ren", "text": "...Lia? It's her. Let me answer her. Please. Please!"},
		],
		"choices": [
			{"option": "let_speak", "label": "Let Ren speak",
				"hint": "Ren will remember this. Aurelia will tell the Order that something speaks below: two more pilgrims join the next wave.",
				"after": [
					{"who": "narrator", "text": "The wall answers in a child's voice: \"Lia?..\""},
					{"who": "narrator", "text": "Aurelia flinches and drops her torch. Her companions on the stairs hear nothing at all."},
					{"who": "aurelia", "text": "Who... who is down there?"},
				]},
			{"option": "silence", "label": "Silence him",
				"hint": "Ren will remember this. Holding him back tears through you: the two structures nearest the Core are damaged.",
				"after": [
					{"who": "narrator", "text": "Something tears inside you. Two structures go dark at once, and stone dust falls from the ceiling."},
					{"who": "aurelia", "text": "Who is screaming?"},
					{"who": "narrator", "text": "There is no one to answer. She leaves her glove on the floor."},
				]},
		],
	},
	"scene.kassian": {
		"kind": "mandatory",
		"decision": "E2",
		"lines": [
			{"who": "narrator", "text": "The iron helmet rolls across the floor and stops at the Core. The Executioner's mind rises from the armour like breath on a frosty morning."},
			{"who": "kassian", "text": "Twenty years I felt nothing. The armour took it all: pain, cold, fear. Now... now it's cold. Is this what it is?"},
			{"who": "kassian", "text": "My daughter went up the mountain as a pilgrim. They told me she became part of the dawn. I stopped asking what that meant."},
			{"who": "kassian", "text": "I don't want to forget her face. That's all. That's all I have left."},
		],
		"choices": [
			{"option": "archive", "label": "Keep his mind in the Archive",
				"hint": "He stays with you and remembers. One day a mind like his may speak against the Order.",
				"after": [
					{"who": "kassian", "text": "...Thank you. It's warm here. Strange. I thought the abyss would be cold."},
				]},
			{"option": "digest", "label": "Absorb it",
				"hint": "+60 essence and +15 evolution shards right now. His memories become yours, and his name fades.",
				"after": [
					{"who": "narrator", "text": "The mind dissolves into the stone. For a moment you see a girl in a white robe, laughing in the sun. Then she is gone too."},
				]},
		],
	},
	"scene.rooted": {
		"kind": "mandatory",
		"lines": [
			{"who": "narrator", "text": "The bells above fall silent. Your roots go down into the catacombs, and the stone remembers you now.", "if": "biome=biome.catacombs"},
			{"who": "narrator", "text": "The First Hunger comes apart into quiet roots. They do not fight you any more: they grow along with you.", "if": "biome=biome.roots"},
			{"who": "narrator", "text": "The old bloom withers. The grottoes go dark, then glow again, softer, in your colours.", "if": "biome=biome.fungal"},
			{"who": "narrator", "text": "The pumps fall silent. The black water lies still and lets your light shine through it.", "if": "biome=biome.mines"},
			{"who": "narrator", "text": "The caves stop singing. For a moment there is only silence, and then, very quietly, your own hum.", "if": "biome=biome.crystal"},
			{"who": "narrator", "text": "The Heart beats on, slow and warm. The Root's song settles around it like snow.", "if": "biome=biome.core"},
			{"who": "narrator", "text": "The drills fall silent. The light from above goes out, and the dark settles back, warm, like a blanket pulled up.", "if": "biome=biome.drill"},
			{"who": "narrator", "text": "The threads go still. Six hundred voices hum together, softly, the way people hum when they are finally home.", "if": "biome=biome.nerve"},
			{"who": "narrator", "text": "The last embers go dark. The ash cools, and in it something small and green starts to grow.", "if": "biome=biome.ash"},
			{"who": "narrator", "text": "The quarantine lifts. The white halls stop blinking and glow with your colours, softly, like a nursery at night.", "if": "biome=biome.labs"},
			{"who": "ivara", "text": "It never answered our prayers. You did. We will remember.", "if": "IV=ally"},
			{"who": "ren", "text": "She heard me. Lia heard me. ...Next time let's go deeper. Together.", "if": "Z1=let_speak"},
			{"who": "ren", "text": "You stopped me at the wall. ...I understand. I think I understand.", "if": "Z1=silence"},
			{"who": "ren", "text": "We did it. This place is ours now. Let's go deeper.", "if": "Z1="},
			{"who": "narrator", "text": "The sprout has taken root. What it learned flows down to the Core."},
		],
	},
	"scene.burned": {
		"kind": "mandatory",
		"lines": [
			{"who": "ren", "text": "They cut off what you reached out. Not you. Only the sprout. You can't be killed whole."},
			{"who": "ren", "text": "Reach out again."},
		],
	},
}

## Short lines without a pause (NARR-03: not limited, at most one per 20 s). Once per campaign each.
const WHISPERS := {
	"whisper.first_wave": {"on": "wave_started", "who": "ren", "text": "They're here. Keep them away from the Core!"},
	"whisper.first_mind": {"on": "mind_released", "who": "ren", "text": "Someone's thoughts are drifting loose. Keep them, absorb them, give them to me... You decide."},
	"whisper.first_rune": {"on": "rune_socketed", "who": "ren", "text": "Runes! Lia used to draw them on my hands with soot. For luck."},
	"whisper.boss": {"on": "boss_arrives", "biome": "biome.catacombs", "who": "ren", "text": "That one doesn't feel anything. Not pain, not fear. Be careful."},
	"whisper.hunger": {"on": "boss_arrives", "biome": "biome.roots", "who": "ren", "text": "Is that... us? No. It's what we would be without a mind. Don't let it near the Core."},
	"whisper.first_theft": {"on": "loot_stolen", "who": "ren", "text": "They're stealing from us! Don't let them reach the surface!"},
	"whisper.spores": {"on": "spores_spread", "who": "ren", "text": "The spores are moving. They don't care whose floor it is."},
	"whisper.mother": {"on": "boss_arrives", "biome": "biome.fungal", "who": "ren", "text": "That's what they pray to? It's singing... no, it's just breathing. Don't let it breathe on us."},
	"whisper.keeper": {"on": "boss_arrives", "biome": "biome.mines", "who": "ren", "text": "The Keeper. It used to walk the corridors at night and count us. It still counts."},
	"whisper.first_pulse": {"on": "water_warn", "who": "ren", "text": "The water is humming! Get out of it, quick!"},
	"whisper.pump": {"on": "pump_seized", "who": "ren", "text": "That pump is ours now. Let them taste their own current."},
	"whisper.guardian": {"on": "boss_arrives", "biome": "biome.crystal", "who": "ren", "text": "It's singing her song. It's singing Lia's song. Don't break it... no, break it. I don't know!"},
	"whisper.song": {"on": "song_warn", "who": "ren", "text": "Hear that? The crystals are about to sing. Bare structures nearby will doze off."},
	"whisper.archon": {"on": "boss_arrives", "biome": "biome.core", "who": "ren", "text": "It's him. The man who closed the door. ...I'm not afraid. I'm not."},
	"whisper.verse": {"on": "verse_warn", "who": "ren", "text": "The Root is about to sing. Everyone slows down in the song, us too. Stay in the starlight!"},
	"whisper.drill": {"on": "boss_arrives", "biome": "biome.drill", "who": "ren", "text": "There it is. The Morning Star. It doesn't walk the halls, it eats through stone. Meet it where it comes out!"},
	"whisper.bore": {"on": "drill_planned", "who": "ren", "text": "Feel that hum? They'll break through there next wave. Put a structure by the breach to jam the drill, or get ready."},
	"whisper.chorus": {"on": "boss_arrives", "biome": "biome.nerve", "who": "ren", "text": "That's... all of them. Everyone we kept. They're singing together, and they're not singing to the Order. They're singing to us."},
	"whisper.seize": {"on": "chorus_warn", "who": "ren", "text": "A thread is lighting up under one of our structures! It's about to be seized. Click it to say a name and free it."},
	"whisper.colossus": {"on": "boss_arrives", "biome": "biome.ash", "who": "ren", "text": "It's... it was a garden once. They burned all its memories. That's what they want to do to us."},
	"whisper.vents": {"on": "vent_warn", "who": "ren", "text": "The cracks are glowing! Fire is coming up!"},
	"whisper.collector": {"on": "boss_arrives", "biome": "biome.labs", "who": "ren", "text": "That stone on his neck... it's full of someone. Like me. Like us."},
	"whisper.stolen": {"on": "rune_stolen", "who": "ren", "text": "They cut a rune out! Catch the thief before it reaches the door!"},
	"whisper.bulkheads": {"on": "bulkheads_closed", "who": "ren", "text": "The doors! They're locking the halls again. Check who's on which side."},
	"whisper.roots_move": {"on": "roots_shift", "who": "ren", "text": "Did you feel that? The walls are breathing."},
	"whisper.core_hit": {"on": "core_hit", "who": "ren", "text": "They're at the Core! I can feel it. It hurts!"},
	"whisper.zero_fell": {"on": "zero_fell", "who": "ren", "text": "Ow... It's all right. I'll come back. I always come back."},
	"whisper.first_clear": {"on": "wave_cleared", "who": "ren", "text": "They ran! ...Well. Some of them."},
}

## What characters remember about you (NARR-05), shown in the Archive.
const CHARACTERS := {
	"ren": {"name": "Ren"},
	"aurelia": {"name": "Aurelia"},
	"kassian": {"name": "Brother Kassian"},
	"brann": {"name": "Brann"},
	"ivara": {"name": "Ivara"},
	"voss": {"name": "Voss-alpha"},
	"keeper": {"name": "Keeper-7"},
	"tessen": {"name": "Magister Tessen"},
	"nora": {"name": "Nora Kane"},
	"vael": {"name": "Inquisitor Vael"},
}

## Finds on the map (click to read); a find plays once per campaign and is listed in the Archive.
const FINDS := {
	"find.eden_plaque": {"name": "PROJECT EDEN plaque", "scene": "scene.eden_plaque", "tissue": 3},
	"find.wooden_sword": {"name": "Wooden sword with the letter R", "scene": "scene.wooden_sword", "tissue": 6},
	"find.capsules": {"name": "Capsules of subjects 1-10", "scene": "scene.capsules", "tissue": 9},
	"find.ash_letter": {"name": "A scorched note: light is memory", "scene": "scene.ash_letter", "tissue": 15},
	"find.names": {"name": "The wall of names", "scene": "scene.wall_of_names", "tissue": 19},
	"find.dawnstone": {"name": "A shard of dawnstone", "scene": "scene.dawnstone", "tissue": 21},
	"find.staff_photo": {"name": "Photograph of the EDEN staff", "scene": "scene.staff_photo", "tissue": 12},
}

const DEEDS := {
	"let_me_speak": {"text": "You let me speak to Lia."},
	"spared_my_expedition": {"text": "You showed my expedition the way up."},
	"used_us_as_bait": {"text": "You used my expedition as bait."},
	"showed_me_the_refinery": {"text": "You showed me what my father's light is made of."},
	"hid_the_refinery": {"text": "You kept the refinery from me."},
	"voice_ren": {"text": "The Abyss speaks with my voice."},
	"voice_voss": {"text": "The Abyss speaks with Voss's voice."},
	"voice_own": {"text": "The Abyss found a voice of its own."},
	"silenced_me": {"text": "You silenced me at the wall."},
	"a_child_answered": {"text": "A child's voice answered her from the wall."},
	"screaming_wall": {"text": "She heard something scream inside the wall."},
	"kept_my_mind": {"text": "You kept his mind in the Archive."},
	"absorbed_kassian": {"text": "You absorbed Kassian's mind."},
	"spared_me": {"text": "You let him walk out of the Abyss."},
	"absorbed_brann": {"text": "You absorbed Brann, the Seekers' captain."},
	"found_my_sword": {"text": "You found my wooden sword."},
	"sheltered_us": {"text": "You let my people stay in your halls."},
	"sent_us_away": {"text": "You sent my people away."},
	"listened_to_me": {"text": "You took my recipes. You listened to the end."},
	"burned_my_notes": {"text": "You burned my notes."},
	"cancelled_my_order": {"text": "You cancelled my order. The children are out."},
	"broke_me": {"text": "DATA NOT FOUND."},
	"let_me_go": {"text": "You let me go. Mara stays with you."},
	"hid_me": {"text": "You hid me by your Core."},
	"told_me_gently": {"text": "You let him tell me. Gently."},
	"forced_the_truth": {"text": "You put my whole life in my hands at once."},
	"hid_the_truth": {"text": "You smashed the song before I could hear it."},
	"gave_me_away": {"text": "You let them take me."},
	"ended_me": {"text": "You ended me among the white halls."},
	"broke_my_new_body": {"text": "You broke the body they grew for me."},
	"spared_me_at_the_end": {"text": "You let me go, even then."},
	"ended_me_at_his_side": {"text": "You ended me at his side."},
	"made_a_deal": {"text": "You made a deal with me. A fire at the end."},
	"turned_me_away": {"text": "You sent me back to my drill."},
	"promised_me_a_body": {"text": "You promised me a body. After everything."},
	"kept_me_as_record": {"text": "You kept my confession in the Archive."},
	"erased_me": {"text": "You erased me."},
	"named_us": {"text": "You said our names out loud."},
	"silenced_us": {"text": "You pushed us back into the jars."},
	"let_go_of_the_door": {"text": "You helped me let go of the door."},
	"heard_it_from_voss": {"text": "You let me hear it from Voss."},
	"still_holding_the_door": {"text": "You told me she was still waiting."},
}

## "While you slept" (Narrative Bible 5): shown on the Sleep screen. "on" = won | lost | a decision "Z1=let_speak";
## decision lines are shown once per campaign (flag "slept.<id>").
const SLEEP_LINES := {
	"sleep.won": {"on": "won", "text": "While you slept, the Order sealed the upper stairs with silver. They are learning your ways."},
	"sleep.lost": {"on": "lost", "text": "While you slept, the burned passages cooled. Somewhere deep, a new bud is already swelling."},
	"sleep.z1_speak": {"on": "Z1=let_speak", "text": "Aurelia did not sleep. She sat by the sealed door until dawn, listening for a child's voice."},
	"sleep.z1_silence": {"on": "Z1=silence", "text": "Aurelia told no one about the screaming wall. She is no longer sure it was real."},
	"sleep.e2_archive": {"on": "E2=archive", "text": "Kassian's mind wakes in the Archive and asks what day it is. Then he asks about his daughter."},
	"sleep.e2_digest": {"on": "E2=digest", "text": "Sometimes, at the edge of sleep, you remember a girl laughing in the sun. You don't know whose memory it is."},
}
