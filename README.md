# Spellbound Academy · Beta 0.3.0

The campus also leads to the Book of Legends, trophy titles, the backpack, potion brewing and six Word Trials. Discover 41 creatures and listen to their names. Defeating enemies yields ingredients. Use Potions & Companion before choosing a combat action. One potion is allowed per turn and one companion skill per battle. Word Trials give gold before enrolment and also award XP after the three classroom words.

Explore Academy opens the library, spell tower, nursery, vault, bedroom and adventure gate. Use the arrow keys and Enter or click a building. Switch bedrooms with the theme button. Each region has its own music, with a mute button on campus.

The grimoire tracks missed words and awards 50 gold for each set of 25 mastered words. Try the Cursed Desert, Mushroom Grove and Clockwork City for new guardians, treasure and room decorations.

A local British English spelling adventure for Godot 4.4.1. On this Linux machine, launch Spellbound Academy - Aprendices or run `./aprendices.sh`. The launcher keeps six independent local save slots. Running `./jugar.sh` or the editor uses Godot's default save directory.

## Save slots

Select one of the six slots. New game starts the spelling trial with a hooded apprentice. Continue resumes a saved adventure. Choose character changes the appearance without losing progress. Reset character keeps the name and appearance and clears everything else in the selected slot. Delete save frees that slot. Both actions require confirmation.

## Academy

Choose an apprentice and Grade 6 or 7. Listen to the word, type it and press Enter to check. Press Enter again to continue. Repeat and Hear a sentence are free. Three correct answers unlock character selection, naming and the map. During the trial, even a returning apprentice wears the hood. Select the portrait to change your appearance and the name to switch profiles. Each correct answer earns 10 gold and 15 XP. There are 180 words per grade. Missed words return later in the session.

## New apprentices and guardians

Choose Elf or Gnome alongside the four original portraits. Each trail has a guardian before its boss. The Forest Spider, Skeleton Guard, Frost Wolf, Lava Bat and Shadow Wraith award gold and XP. Defeat the main enemy to open the next region or earn a cloak.

## Pet Nursery

Select Pet Nursery under Adventure Map. Your first egg is free. Extra eggs cost 40 gold each. Existing owners of the Snowy Owl collectible can claim its egg for free. Each correct Academy answer gives the active pet one point. Name or rename any egg or companion with Name or Rename. Eggs hatch automatically at 5 points. At 15 and 30 points growth pauses until you select Evolve. Choose Nature for the Emerald Dragon, Ice for the Snowy Owl or Fire for the Ember Fox. Listen to the spell, type the word and press Enter. Incorrect attempts cost nothing. You do not need to buy an item or spend mana. Older saves keep their existing growth stages. Switch companions in the nursery without losing progress. Eggs have no combat effect.

| Companion | Baby | Young | Adult |
|---|---|---|---|
| Emerald Dragon | +2 damage | +4 damage | +6 damage |
| Snowy Owl | Blocks 1 damage | Blocks 2 damage | Blocks 3 damage |
| Ember Fox | Restores 2 HP | Restores 4 HP | Restores 6 HP |

Dragon damage applies to attacks and fireballs. The owl shields against counterattacks. The fox heals after a correct answer if the apprentice survives the turn.

## Gear and adventures

Open the backpack to preview, buy and equip items. Each profile saves one weapon, one suit of armour and one cloak. After three correct answers, open Adventure Map. Clear each encounter to reveal the next region. Leaving for the map ends the current battle.

Battles start at 60 HP and 2 mana, or 3 with the Star Cloak. A fireball deals 25 base damage and healing restores up to 20 HP. Both cost one mana only on a correct answer. A successful healing spell prevents a counterattack. Battle rewards increase from 20 gold and 30 XP to 40 gold and 50 XP.

## Local development

Run `./test.sh` to validate the audio bank, game flow, progression, pets, equipment and battles with disposable saves. Keep existing Spanish save identifiers for backwards compatibility. All player-facing text is in English.

The Archmage uses Piper's northern_english_male model without pitch shifting. The apprentice uses Alba. The word bank works offline. Personalised messages require the Python environment at ~/.local/opt/spellbound/voice/v/bin/python with piper_tts and the northern_english_male.onnx and .onnx.json files in ~/.local/opt/spellbound/voice/. To regenerate the wizard bank, run tools/welcome.py --bank with this interpreter, then python3 tools/refresh_speech.py . and ./jugar.sh --headless --import. The archived voice experiments are not part of this pipeline.

The wizard reads one-syllable prompts more slowly than full sentences. Run tools/pet_audio.py with the voice interpreter to rebuild the six spell words and the hatching and evolution sounds.

### Companion powers in battle

Hatched companions act automatically. Wild Vines strikes alongside a successful attack or fireball, Frost Ward intercepts counterattacks, and Healing Flame restores health after a correct answer if the apprentice survives. The animation shows the actual extra damage, protection or healing, accounting for remaining health and armour. When there is no benefit, the pet stays idle. Baby, young and adult pets have distinct casting poses. The elemental sound cues can be regenerated with tools/power_audio.py using NumPy.

### Enemy powers

Each region has its own counterattack, casting pose, motion and sound. The Forest Slime spits venom bubbles, the Tower Goblin launches a boulder, the Ice Golem raises glacier spikes, the Fire Salamander breathes fire and the Amethyst Dragon summons violet lightning. These elemental attacks keep the established damage rules. The damage number shows health lost after armour and Frost Ward, before the fox heals. A successful healing spell or defeating the enemy prevents a counterattack. Return to the map to stop a battle and its audio.

Run tools/enemy_audio.py with NumPy to rebuild the five original sound cues. tests/enemy_attack_test.gd checks the battle logic and tests/enemy_fx_test.gd verifies the animation timeline.

## Elemental magic · Beta 0.1.0

Open Shop & Equipment and choose Spells or Staves. Each matching staff adds six damage to its spell. Fireball, ice, earth, water, light, lightning, nature and healing each have a separate animation and sound. Run python3 tools/spell_audio.py with NumPy and SciPy to regenerate the eight cues.

Ice, Light and Lightning charge at the tip of the equipped weapon. Ice shatters into shards, Light projects a golden beam through spinning rings and Lightning arcs around the apprentice before striking. Each sound lasts 1.86 seconds and the health bar updates on impact.

Nature Spell costs 40 gold and uses one mana on a correct answer. Its roots deal 19 damage and prevent the counterattack. The Nature Staff costs 55 gold and raises the damage to 25. Against the Ice Golem these values rise to 29 and 35. All six apprentices can wield the staff.

For a fresh Linux installation, set GODOT to the path of a Godot 4.4.1 executable and run ./jugar.sh. The first launch imports the local assets.

## Exploring the seven illustrated trails

Select a neighbouring stop or use the arrow keys and Enter. In all seven regions, accept the quest, spell a word, recognise the Echo Keeper’s spoken word, defeat the first attacker, unlock the chest with two different words, spell another word, find the Rune Weaver’s missing letter, survive a second ambush and defeat the guardian to reach the boss. Continue moves one stop at a time. Leaving a challenge unfinished keeps the next stop locked.

Each chest awards a decoration and a permanent relic after two correct words. Relics appear on your apprentice and stack with worn gear. The Briar Bracer and Ember Belt add 2 and 3 to basic attacks. The Tower Pauldron adds 1 defence, the Glacier Pendant adds 1 mana and the Midnight Crown adds 1 defence and 1 mana. Earlier opened chests count automatically.

Run `web/export_web.sh HEAD /path/to/output` with Godot 4.7.2 and its Web templates. The export recalculates speech animation for the selected revision and verifies the main files before copying them to the destination.
