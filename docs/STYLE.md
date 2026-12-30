# Beeldstijl en geluid

Richting van de eigenaar (30 december 2026): *"Doe een serieuse focus op graphics & sound. Die maken ook de game. Zorg dat het er echt nice uitziet en niet de kindergame."* Dit gaat voor op "lage poly" in GAME.md.

## Richting: gestileerd realisme
Een avontuur op zee. Verweerd hout, nat touw, messing, roest, mos, echte rots en zand. Rijk licht: lage zon, nevel boven het water, warme lantaarns tegen een koele zee. Hoe dieper, hoe donkerder, vreemder en mooier. Denk aan een premium avonturengame, niet aan speelgoed.

**Wel:** natuurlijke verhoudingen, slijtage, textuur, asymmetrie, details op ooghoogte, een duidelijk silhouet, een blikvanger per zone, rust tussen de details.
**Niet:** gladde plastic blokken in felle kleuren, grote googly eyes, smileys, dikke zwarte randen, snoepkleuren, zwevende iconen, neon als gewone verf, letters in stripstijl. Geen bestaande merken of personages, geen kopie van Fisch.

## Kleur
- Boven water: zand, teerhout, leisteen, zeegroen, gebleekt linnen, één warm accent (lantaarn, zonsondergang).
- Diep: bijna zwart blauw en paars met spaarzaam, natuurlijk licht (bioluminescentie, kristal). Neon alleen voor wat echt licht geeft, en klein.
- Verzadiging laag houden. Alleen vissen, licht en zeldzaamheid mogen eruit springen.

## Modellen
- Maak objecten met `generate_mesh` (segmentation "none"). Zet in elke prompt: het object, het materiaal, de slijtage, "realistic, natural proportions, highly detailed game asset, no base". Begin de prompt met een unieke naam en een dubbele punt, bijvoorbeeld "ReefStall: ...", zodat je het model terugvindt in workspace.
- Driehoeken: klein object 500 tot 1.500, groot 3.000 tot 6.000, blikvanger tot 10.000. Hergebruik modellen met andere schaal en draaiing: dat kost bijna niets.
- Bekijk elk model van dichtbij. Lelijk of verkeerd? Opnieuw met een betere prompt.
- Bewaar met `tools/studio/export.luau` in `src/server/assets/<Bibliotheek>.rbxm` en plaats met `WorldKit.mesh(bibliotheek, naam, cframe, folder, opties)`. Waar je op loopt of tegenaan loopt krijgt collision "PreciseConvexDecomposition" of "Hull", de rest "Box" of false.
- Platte vlakken en vloeren: gewone parts met een echt materiaal (WoodPlanks, Slate, Rock, Concrete, Fabric, CorrodedMetal), nooit SmoothPlastic.
- Land en bodem: terrein (Sand, Rock, Slate, Ground, Grass, LeafyGrass, Mud, Basalt), met glooiing en overgangen, niet als blok.
- Grens per zone: 900 parts, 25 lampen, ongeveer 300.000 driehoeken in beeld.

## Letters en interface
- Koppen: Oswald (halfvet, hoofdletters voor korte titels). Lopende tekst en getallen: Montserrat (medium of halfvet).
- Donker, licht doorzichtig glas (bijna zwart blauw), dunne lijn in gebroken wit of messing, kleine ronding. Eén accentkleur per scherm. Kleur betekent iets: zeldzaamheid, geld, klaar om op te halen.
- Beweging kort en rustig (0,15 tot 0,25 s), geen stuiterende knoppen.

## Geluid
- Laag op laag: zee, wind, meeuwen, kraken van hout, regen, in de diepte dreunen en druppels. Muziek rustig en filmisch, niet vrolijk.
- Elk contact heeft een eigen, natuurlijk geluid: worp, plons, molen, lijn onder spanning, klap van een staart. Beloningen klinken warm en kort, geen kermis.

## Licht, lucht en water
- LightingStyle Realistic, zon laag (breedtegraad 28), echte wolken, zonnestralen, zachte verte. De vaste waarden staan in `src/client/world/Look.luau` (`Look.setup`), de standaardlook in `Look.DEFAULTS`.
- Een zone hoeft in `config/ambience/<Zone>.luau` alleen te zetten wat afwijkt. Sleutels: ambient, outdoor, brightness, fogColor, fogDecay, fogDensity, haze, glare, waterColor, waterTransparency, tint, saturation, contrast, bloom, rays, blur, clouds, cloudDensity, cloudColor, darkness.
- Water is donker en diep van kleur (standaard 14, 58, 72): de weerspiegeling van de lucht maakt het licht. Felle turkooizen waterkleuren worden plastic.
- Gouden uur rond 6 en 17:30, maannacht en regen mengt `Ambience.luau` erbij, minder sterk naarmate `darkness` hoger is.
