# Creature evolutions

Evolutions are chosen for the individual survivor, using the XP that creature
already earns for a confirmed kill. The existing run-wide lineage branches and
Zero's growth path remain intact. Don't pay XP away, silently replace a saved
unit, or credit a hazard to everyone of the same species.

## First family: Ooze / Слайм

| Form | Tactic | Visual anchor |
| --- | --- | --- |
| Ember | Burn a small group after a splash | Magma folds and a breaking ember shell |
| Frost | Brief movement slow for choke-point defence | Low angular body with a frost crest |
| Corrosive | Open armoured enemies to allied attacks | Acid channels along a scalloped edge |
| Bastion | Intercept damage to nearby allies | Thick cushion with an outer shield rim |
| Storm | Burst damage that jumps across spaced enemies | Split silhouette with arcs between lobes |
| Spore | Short healing pulse after an offensive action | Cap-like lobes and a spore veil |
| Prism | Reduce the strongest visible foe’s next ordinary attack | Translucent facets with a shifting focal eye |
| Shade | Surprise flankers rather than hold the front | Thin low shadow that opens on a lunge |

Ember and Frost are distinct area reactions. Corrosive is the focused
anti-armour form: an attack can strip up to three armour for three seconds
without stacking, increasing damage from subsequent ordinary strikes. Storm
uses a nearest-neighbour arc (stable ties by UID), at most three targets and
30% less damage per jump. Bastion takes half of one hit on a nearby ally (up to 10 damage) and Spore
heals the most hurt nearby ally on a bite. Prism weakens the strongest nearby
foe’s next basic attack; Shade only pounces on an occupied foe, then briefly
hides. All eight have original six-state PNG atlases.
Don't make any effect a permanent stun or a universal best choice.

## Second family: Stone Golem / Каменный голем

Both permanent options unlock on 6 XP (two ordinary kills). Rampart chooses
team protection: its temporary barriers absorb up to 14 damage for 3 seconds
and do not stack, shield the caster, or displace existing shields. Faultline
trades the original stun for a narrow directional strike that can hit a second
rank and misses invaders on the flank. The Rampart has a crenellated frame and articulated shield; the Faultline
has a cleft crest, striking wedge and a matching ground fracture. Both use
authored six-row PNG atlases (idle, move, attack, hurt, death and skill).

## Third family: Skeleton Warrior / Воин-скелет

Both unlock after two ordinary kills. The Grave Captain's standard gives
nearby allies one stronger basic strike each. The Crypt Duelist defends only
itself and only briefly, taking a reduced nearby hit and replying to the
actual attacker. Two original Godot sprite sheets keep the Captain's
banner separate from the Duelist's low blade and hood without changing
the base Skeleton's unlock requirement.

## Fourth family: Mimic / Мимик

Both forms retain real chest disguise, stealth recovery, and a first strike.
Gilt Decoy can briefly draw one nearby committed invader off an ally or
structure, but never a boss or a fleeing enemy; it reveals its own body
without spending the first normal bite. Iron Snapper saves its spring bite
for a lone nearby target and hits harder from disguise, consuming that opener.
Both unlock at 6 personal XP, with separate closed-chest silhouettes,
seven animation rows and bespoke pixel effects. At 1× the two compact chests
are 18–19 pixels wide, compared with the Knight’s 21-pixel idle silhouette.
The full 32-pixel cells keep transparent padding around the artwork. Both
models show separate top, front, and side planes; wood braces and a handle
read as a traveling strongbox, while the iron lid uses mechanical tines.

## Coverage before closing the feature

Track each family across XP → choice → distinct play → distinct animation →
save/reload → real play. The existing lineup is Stone Golem, Ooze, Skeleton
Warrior, Mimic, Soul Wisp, Wailing Skull, Bone Reaper, Brass Thrall, Puffcap,
Lantern Sprite, Ember Salamander, Crystal Sentinel, Kindred Echo, and Zero.
Check Defs.SPECIES and the live roster before final sign-off so new allies are
not silently skipped. Each family needs distinct abilities and original PNG
silhouettes; target eight forms for Ooze, at least two directions for each
other family. Zero retains his own progression cadence. A roster entry alone
is not a completed form.

### Soul Wisp / Огонёк души: mechanics pass

The 2-attack support needs one confirmed personal finishing blow (3 XP), not
passive or shared experience. Its passive healing is unchanged. The Vigil
directs an emergency heal to the nearby ally with the lowest health fraction
once it reaches 35% or less. The Wayfinder instead clears a timed slow and
restores a small amount of health to each nearby affected ally. It cannot
clear stuns or help itself. Vigil carries a bronze lamp with a warm shutter
flare that travels to the healed ally; Wayfinder has asymmetric porcelain
fins and a rime fracture drawn only over each cleansed ally. Their six-row
atlases and eight separately timed effect cels stay compact at 1×. The
art direction remains in the evolution draft pending visual acceptance.

### Wailing Skull / Воющий череп

Both forms unlock at 6 personal XP. The Ivory Lookout keeps a separate frost
shot for a target between 4 and 5.5 cells (lowest remaining health first).
The Ossuary Bell needs two or more invaders converging on one nearby ally;
it hits at most three of that ally's closest attackers instead of bouncing to
unrelated targets. Both abilities respect the garrison and closed walls, and
neither stuns. Basic ranged attacks are unchanged. The draft includes two
six-row PNG atlases and eight bespoke cels for each impact.

### Bone Reaper / Костяной жнец

At 6 personal XP, Cairn Harvester replaces the circular skill with a finishing
strike on one non-boss below 30% health. Only an actual kill by that strike
restores 12 HP; absorbed damage or a nonlethal hit does not heal. Chain Scythe
replaces that skill with a hook for its existing target just beyond melee reach:
up to 0.9 tile, no stun, and no movement through walls, organs, or blocking
tiles, or of bosses, rooted, hidden, or fleeing targets. Both retain ordinary
cleave and have distinct six-row silhouettes and timed raster effects.

### Brass Thrall / Латунный слуга

Both shapes unlock at 6 personal XP and preserve ordinary strikes. Drydock
Sentinel braces only when at least two nearby enemies are targeting it on
dry ground: it can still attack but cannot move for 2.4 s, and takes 35% less
physical damage from invaders. Flood Coil instead deals damage to up to three
nearby visible foes standing in its connected, unblocked body of water.
Dry tiles, isolated pools and allies are excluded; the pulse does not stun.
Its local connectivity respects barriers without changing existing pumps.

### Puffcap / Пухлошляпка

Both variants unlock after 3 personal XP (one confirmed kill). Ordinary contact
infection and the healing aura are unchanged. Dew Shelf removes infection from
up to two in-range allies, prioritizing lower health fractions and restoring 8
health each; burns, stuns and its own infection are untouched. Ink Spore needs
an already-infected enemy with another nearby; it bursts up to three targets
through open floor and credits any kills to this Puffcap normally. No infection
is spread by the bloom itself. The shelf fungus and the ink cap have distinct
compact PNG silhouettes, with separate dew and ink impact cels.

### Lantern Sprite / Фонарный дух

Both forms unlock at 6 personal XP. They keep the normal ranged lightning
attack and water movement; the personal technique replaces the base Flash.
Shutter Lantern briefly closes a visible brass panel when a nearby enemy
targets it; the next hostile unit hit loses up to 12 damage. Hazards do not
consume the 2.2-second defence. Arc Cage discharges at a target that an ally
is already engaging in its own attack range, with a clear path for both.
The arc is credited to the Lantern and does not stun or transfer XP.

### Ember Salamander / Огненная саламандра

Both forms unlock at 6 personal XP and keep their ordinary fiery bite and
terrain fire immunity. Kiln Crest consumes fire on one nearby building tile
(first priority) or its own tile if wounded. The skill restores up to 14 HP,
never clears adjacent tiles, and does not charge the player's quench cost.
Ash Needle attacks its current target just beyond bite range if that invader
is targeting an existing allied structure. Closed terrain and fleeing enemies
are excluded; the dart does not stun or set the floor on fire.

### Crystal Sentinel / Кристальный страж

Both take 6 personal XP and keep their heavy body and normal frost strike.
Vault Buttress repairs 18 HP on one nearby endangered structure below 45%,
provided an invader targets it; the Core is never repaired. The lowest
remaining health ratio wins among reachable structures. Fracture Prism
trades an existing movement slow on one enemy for a strong frost strike,
prioritizing the longest remaining slow. It does not stun or add a new slow.

### Kindred Echo / Родное эхо

Both forms require 6 personal XP. Basic attacks, starting concealment and the
first-strike trait remain. Veil Courier trades its own concealment and opening
strike to give the nearest retreating ally in clear reach +40% movement for
2.5 seconds, only while that ally is retreating; neither redirects nor moves
that ally. Mirror Lancer fights visibly: when a foe is aligned behind its
current melee target, it lands a double thrust with no new crowd control.
Both use compact, separate PNG pose sets and raster ability cels.

### Zero (Ren) / Рен

Two personal finishing blows (8 combat XP) enable a single form in the
roster. Feeding Minds still advances Ren's separate level, not the combat
unlock; older saves use their existing personal kills. Both forms replace
the manual [Q] Bone Storm without resetting cooldown or changing the summon
cost, basic combat, or death. The Threshold Keeper shields one endangered
nearby ally (18 damage for 3 seconds, no stack or self-shield); Broken Vigil
trades area damage for a precise triple-strength strike against the enemy
with the greatest maximum health nearby. Both decline invalid casts
without spending the cooldown. The two PNG poses keep the bone mask and
use a broad gilded guard silhouette versus a cracked mask and crooked blade.
