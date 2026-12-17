# Art prompts (Google Flow / any image model)

How to use: paste **STYLE** first, then the subject line of one card. Keep STYLE the same for
every image so the whole set looks like one game. In Flow, after the first image you like,
add it as a reference ("ingredient") for the next ones so faces, colors and lighting stay consistent.

Output for every image:
- **Cards and commanders:** portrait 2:3 (e.g. 1024×1536), PNG. The hero fills the upper 70%;
  keep the bottom 25% calm (the card name and numbers go there).
- **Locations:** landscape 16:9 (e.g. 1536×864), PNG, no people in focus.
- File name = the id in the list (e.g. `rostam.png`, `damavand.png`).
- Put the files in a Google Drive folder named `hirtashk-art`; Claude downloads them from there.
- Check the image tool's terms allow commercial use, and add the tool name to docs/THIRD_PARTY.md.

## STYLE (cards and commanders)

```
Premium collectible card game splash art. Bold, stylized semi-realistic digital painting with clean
comic-book inking, dynamic heroic pose, strong readable silhouette, dramatic rim light and glowing
magical accents, high contrast, saturated colors. Persian mythic world: lapis blue, turquoise,
saffron gold and crimson, subtle Persian miniature and tile ornaments in the background.
The character leans toward the viewer and slightly breaks out of the scene for depth.
Teen-friendly, epic, no gore. No text, no letters, no logos, no frame, no border, no watermark.
Vertical 2:3 composition, character in the upper two-thirds, calm darker area at the bottom.
```

## STYLE (locations)

```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky,
volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian
ornamental details, sense of scale and adventure. No people in focus, no text, no logos, no border.
Wide 16:9 composition, simple centre so cards can sit on top.
```

## Cards

### Myth (Shahnameh)
- `rostam` — Rostam, legendary Persian champion: huge bearded warrior in a tiger-skin cloak over armor, leopard-head helmet, swinging an ox-headed mace, unstoppable.
- `rakhsh` — Rakhsh, Rostam's legendary rose-colored stallion, rearing up with fiery mane and armored barding, lightning in the hooves.
- `sohrab` — Sohrab, young fearless warrior, Rostam's son: bright armor, wind-swept hair, sword raised, proud and tragic look.
- `tahmineh` — Tahmineh, princess of Samangan: noble young woman in royal Persian robes with a jeweled crown, holding Rostam's armband, moonlit palace.
- `esfandiyar` — Esfandiyar, invulnerable bronze-armored prince glowing with holy light, spear in hand, golden aura.
- `fereydun` — Fereydun, the righteous king: crowned hero holding a cow-headed mace high, chains of a defeated serpent-king behind him.
- `kaveh` — Kaveh the blacksmith: muscular smith raising his leather apron on a spear as a glowing banner, sparks and hammer, crowd silhouettes behind.
- `arash` — Arash the archer on a mountain peak, drawing a giant glowing bow, the arrow streaking into the sunrise, determined.
- `simorgh` — The Simorgh, majestic giant mythical bird with turquoise, gold and crimson peacock-like feathers, wings spread, healing light.
- `divband` — Div-binder hero holding glowing enchanted chains that bind a shadowy horned demon (div), fierce and confident.
- `alborz_archer` — Young archer of the Alborz mountains, fur-lined cloak, bow drawn on a snowy cliff, eagle overhead.
- `ayyar` — Ayyar, nimble rogue hero in dark hooded clothes, twin daggers, leaping across rooftops at night, playful grin.
- `zurkhaneh_pahlavan` — Pahlavan of the zurkhaneh: strong athlete swinging heavy wooden meel clubs, dome of a traditional gym, drum light.

### Kings (ancient and later Iran)
- `kourosh` — Cyrus the Great, wise and calm Achaemenid king, simple crown, open hand with a glowing clay cylinder, Pasargadae columns.
- `dariush` — Darius the Great on a throne-like stance, tall crown, royal purple and gold robes, lion reliefs of Persepolis glowing behind.
- `ariobarzan` — Ariobarzanes defending a narrow mountain pass, spear and shield, heroic last stand, rocks and storm light.
- `javidan` — Immortal guard of the Achaemenid army: ornate robe, tall spear with golden apple butt, wicker shield, stern masked face.
- `parsi_archer` — Persian archer of ancient Persepolis: patterned robe, quiver, bow drawn, line of archers fading behind.
- `persepolis_architect` — Architect of Persepolis holding glowing blueprints and a measuring rod, giant columns being raised behind.
- `elephant_rider` — Armored war elephant with a rider on top, decorated saddle and banners, charging forward, dust clouds.
- `sasanian_rider` — Sasanian heavy cavalryman (clibanarius) in full mail on an armored horse, lance lowered, charging.
- `shapur` — Shapur, Sasanian king with a winged crown and globe, sword at his side, victorious rock relief style glow behind.
- `anushirvan` — Anushirvan the Just: kind king beside a bell of justice, crown with crescent, scales of justice glowing.
- `yaqub_leys` — Yaqub Leys, coppersmith who became a commander, simple armor, hammer and sword, desert fort behind.
- `shah_abbas` — Shah Abbas, Safavid king in a red turban with plumes, Naqsh-e Jahan square and turquoise domes behind.
- `nader_shah` — Nader Shah, fierce conqueror with a tall feathered cap, curved sword, horse and army banners behind.

### Modern era (constitution and after)
- `amir_kabir` — Amir Kabir, reformer chancellor in a 19th-century Qajar coat and hat, holding a book, Dar ul-Funun school building glowing.
- `qaem_magham` — Qaem-Magham Farahani, Qajar statesman and poet with a quill, elegant calligraphy swirling as light.
- `sattar_khan` — Sattar Khan, national hero of the constitutional revolution, bandolier, rifle, mustache, Tabriz rooftops.
- `bagher_khan` — Bagher Khan, comrade of Sattar Khan, sturdy fighter with a rifle and cartridge belts, Tabriz bazaar arches.
- `mashruteh_fadai` — Young constitutionalist volunteer with a rifle and a flag-like banner (no real flag symbols), brave and hopeful.
- `mirza_kuchak_khan` — Mirza Kuchak Khan, leader of the Jangal movement, long hair and beard, rifle, misty green Gilan forest.
- `jangali_fighter` — Jangali forest fighter in simple clothes and cap, rifle, moving through misty rain-soaked forest.
- `raisali_delvari` — Raisali Delvari, southern freedom fighter, keffiyeh-style scarf, rifle, Bushehr coast and palm trees.
- `tangestani_rifleman` — Tangestani rifleman crouching behind palm trunks on a hot southern coast, rifle aimed.
- `bibi_maryam` — Bibi Maryam Bakhtiari, brave tribal noblewoman in Bakhtiari dress, rifle on shoulder, Zagros mountains.
- `chapar` — Chapar, royal courier galloping at full speed with a message scroll, dust trail, road station behind.
- `topchi` — Qajar-era artillery gunner firing a bronze cannon, smoke and sparks, determined face.
- `takhti` — Gholamreza Takhti, legendary wrestler and champion of chivalry, kind strong face, wrestling outfit, golden glow.

## Commanders (portrait, more regal and calm than cards)
- `hirtashk` — Hirtashk, young hero from Shahnameh lore, the player's avatar: teen warrior with a turquoise scarf, light armor, holding a sealed letter, confident smile.
- `gordafarid` — Gordafarid, warrior heroine in armor with long hair from under the helmet, bow and spear, castle wall behind.
- `zal` — Zal, wise white-haired hero raised by the Simorgh, holding a glowing feather, Simorgh's wing behind.
- `pourya_vali` — Pourya-ye Vali, legendary wrestler-poet, humble robe over a strong body, rosary and calm eyes.
- `artemisia` — Artemisia, ancient Carian naval commander, bronze armor, standing on a ship's prow, sea and sails.

## Locations (use the location STYLE)
- `damavand` — Mount Damavand, snow-capped volcano above clouds at sunrise.
- `takht_jamshid` — Persepolis ruins at golden hour, great stairway and columns, long shadows.
- `bisotun` — Bisotun cliff with ancient rock reliefs, mountain road, dramatic clouds.
- `arg_bam` — Arg-e Bam mud-brick citadel in the desert at sunset, warm orange light.
- `kavir_lut` — Lut desert, giant wind-carved kaluts, starry sky and heat haze.
- `gilan_forest` — Misty green Hyrcanian forest of Gilan, rain, moss and light rays.
- `persian_gulf` — Persian Gulf coast, turquoise water, dhow boats, palm trees, bright sun.
- `tange_pars` — Narrow mountain pass of Pars, steep cliffs, storm light.
- `white_div_cave` — Dark mythic cave of the White Div, glowing eyes in the darkness, torches, bones (no gore).

## Card back and UI (optional)
- `card_back` — Ornate card back: Persian tile pattern in lapis and gold around a glowing Simorgh emblem, symmetric (use the card STYLE without a character).
- `menu_bg` — Vertical 9:16 menu background: Simorgh flying over Damavand at dawn, space at the top for the game title.
