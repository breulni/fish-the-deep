# Architectuur

De server beslist alles. De client stuurt intenties en tekent wat de server vertelt.

```
src/shared/config     cijfers: Rarity, Zones, Species, Monsters, Mutations, Gear, Events, Skins (de lijsten staan in looks/), Products, ambience/<Zone>
src/shared/models     FishModels (meshes uit src/shared/assets/Fish.rbxm, mutaties in fish/Mutate), RodModels, BoatModels, BobberModels, Finish (materiaal, glans en bewegende kleuren van skins). Boten en hengels: onzichtbare natuurkunde plus schrijnwerk uit src/shared/assets/Gear*.rbxm (gemaakt door tools/studio/gear, zie save.luau); kleuren per rol in boats/Paint en RodModels
src/shared            FishMath (kansen, waarde), ReelSim (gevecht met een vis), MonsterSim (gevecht met een zeemonster), SkinNeeds (wat een verdiende skin vraagt), Levels, Format, WorldState
src/server/logic      pure spelregels op gewone tabellen, zonder Roblox-services; hier horen de unittests bij
src/server/services   een bestand per systeem met start(); Main.server start ze allemaal vanzelf
src/server/world      WorldKit (bouwhulp), WorldBuilder, zones/<ZoneId>, extras/<Naam>
src/client            Store, Api, Fishing (een visronde), MonsterFight (een gevecht met een monster), Controls (invoer)
src/client/world      3D-weergave, elk bestand met start() start vanzelf
src/client/ui         Kit (stijl), Icons, Rail, FishIcon, GearIcon, een bestand per scherm, elk bestand met start() start vanzelf
tests                 specs: lune run tools/test [filter]
tools                 testharnas, sync-server; tools/studio staat nooit in de gepubliceerde game
```

Een systeem toevoegen betekent een bestand toevoegen. Main.server, Main.client, Profiles, Router en PlayerData hoef je niet aan te passen.

## Regels voor code
- Tabs, regels tot 110 tekens, `stylua` en `selene` moeten schoon zijn. Tools staan in `~/.rokit/bin`.
- Kleine modules, Engelse namen, commentaar alleen voor het waarom. Teksten in de game kort en in eenvoudig Engels (spelers vanaf 9 jaar).
- Pure logica in `src/server/logic` krijgt tijd en toeval als argument, zodat tests ze sturen.
- Alles uit de client is verdacht: controleer type, NaN, bereik, bezit en herhaling. Een tabelindex met NaN geeft een error.
- Gebruik `task`, `:Once`, `Player:LoadCharacterAsync`, `UserInputService.PreferredInput`, Input Action System. Geen verouderde API's.
- Telefoons: weinig parts, geen schaduw op kleine parts, geen lus per vis per frame als een tween volstaat.

## Server
- `Router.on(action, handler(player, payload) -> ok, result|message)`. Payload is altijd een tabel, inhoud niet gecontroleerd.
- `Profiles.get(player) -> data, flags` (nil als niet geladen). Na elke wijziging `Profiles.changed(player)`; de client krijgt dan een nieuw "profile".
- `Profiles.addView(key, fn(data, flags, player))` voegt een berekend veld toe aan het profiel van de client.
- `Bus.on(event, fn(player, info))`: "loaded", "catch", "sell", "buy", "unlock", "level", "page". Velden staan in Bus.luau.
- `Net.push(player, channel, data)` en `Net.broadcast(channel, data)`.
- `flags`: doubleSell, vip, randomItemsRestricted.
- `player:GetAttribute("Crew")`: aantal mensen op dezelfde boot (BoatService), `"Title"`: titel boven het hoofd, `"Vip"`: boolean.
- Vorm van een save: `logic/PlayerData.template()`. Alle velden bestaan al. Zet een aantal op 0 in plaats van nil, want Reconcile vult ontbrekende sleutels weer aan.

### Acties
| Actie | Payload | Wie |
|---|---|---|
| cast, cancelCast, reel | target / - / steps, toggles | FishingService (klaar) |
| monster | steps, presses (zie `MonsterSim.encode`) of cut = true | FishingService: speelt het gevecht na met `MonsterSim.replay` |
| sell, keep | ids? / id, keep | StoreService (klaar) |
| buyRod, buyBag, buyBait, buyBoat, unlockZone | id (bag: volgende tier) | StoreService (klaar) |
| equip | kind = rod, bait, boat, title; id | StoreService (klaar) |
| claimPage | zoneId | StoreService (klaar) |
| travel, dive | zoneId / - | TravelService (klaar) |
| claimQuest, swapQuest | slot = "story", 1, 2 of 3 (swap: alleen 1 tot 3) | QuestService |
| claimDaily, claimDailyQuest | - | DailyService |
| getTournament, claimTournament | - | TournamentService |
| spawnBoat, leaveBoat | - / - | BoatService |
| aquariumPlace, aquariumTake | id, slot / slot | AquariumService |
| aquariumBuySlot, aquariumBuyTheme, aquariumTheme | - / id / id | AquariumService |
| buyWithCoins | key uit Products of Skins | ShopService |
| equipSkin | kind = rod, boat, bobber of wake; id ("" = geen) | SkinService |
| devPurchase | key; alleen in Studio, alleen als id = 0 | ShopService |

## Client: Store-sleutels
- `profile`: de hele save zonder receipts, plus `flags`, `xpNeed`, `bagSize` en de velden hieronder. Elke keer een nieuwe tabel.
  - `questsView = { story = Quest?, hunts = { Quest, Quest, Quest } }`, `Quest = { id, text, hint?, progress, goal, reward = { coins, xp?, baits? = { Lucky = 2 } }, done }`
  - `dailyView = { canClaim, day = 1..7, streak, rewards = { { coins, baits? }, ... 7 } }`
  - `dailyQuestView = { text, progress, goal, reward, done, claimed, endsAt }` (endsAt in os.time)
  - `tournamentView = { week, endsAt, best, species, prize = { coins, baits }? }` (prize: klaar om op te halen)
- `fishing = { phase = "idle"|"casting"|"waiting"|"reel"|"monster"|"landing", target }`. Tijdens "reel" lees je live `Fishing.sim` (fish, bar, meter, inside, params.bar; 0 is onder, 1 is boven).
- `catch`: resultaat van een vangst `{ fish, value, isNew, newMutation, record, xp, level? }`. `escaped`: verandert als een vis ontsnapt.
- `cast` (van de server, voor iedereen): `{ userId, phase = "waiting"|"reel"|"monster"|"caught"|"slain"|"overboard"|"escaped"|"cancelled", target?, rod?, skin?, info? = { s, m } }`.
- `monsterBite` (van de server): `{ id, at, params, seed }`. `monster = { id, at }` zolang het gevecht loopt, lees live `MonsterFight.sim`. `monsterEnd`: "won", "lost", "fled" of "cut". `trophy`: resultaat van een winst.
- `announce = { text, color }` voor chat en banner. `arrived = { zoneId, deep, at }` na reizen (`at`: CFrame waar de camera heen draait).
- `toast`: via `Store.toast(text, "good"|"bad"|"info")`.
- `boat`: de boot waar deze speler op zit, `cardOpen`: de vangstkaart staat open, `bookView`: "chances" opent het boek op de kansen. Spelerattribuut `BoatOut`: je boot ligt in het water.
- `screen`: naam van het open scherm of nil: "Market", "Shop", "Book", "Quests", "Map", "Aquarium", "Daily", "Tournament", "Skins". Er is er hooguit een open. Open met `Store.set("screen", "Book")`, optioneel eerst `Store.set("shopTab", "Rods"|"Bait"|"Bags"|"Boats"|"Premium")`. Het tabblad Skins in de winkel opent het scherm "Skins".
- Skins: spelerattributen `RodSkin` en `BobberSkin`, op een bootmodel `Skin` en `Wake`. `world/SkinFx` tekent daar de bewegende kleuren, deeltjes en het spoor bij, alleen dichtbij. Een skin toevoegen is een regel in `config/looks`; de tests bewaken dat hij compleet is en een gratis weg heeft.
- `zone = { id, deep }`: waar deze speler nu is (Ambience zet dit).
- `Api.request(action, payload) -> ok, result`; `Api.try` toont een weigering vanzelf als toast.

## Schermindeling (ontwerp 1100 x 620, Kit.screen schaalt)
Een telefoon schaalt tot ongeveer 0,5: knoppen die je tijdens het spelen gebruikt zijn minstens 86 hoog, tekst minstens 22.
Links onder zit de duimstick, rechts onder de springknop (laat 190 x 190 vrij), bovenaan de Roblox-knoppen.
- Linksboven: een strook met munten, level en rugzak (Hud). Daaronder langs de linkerrand de menustrook (`Rail`): vakken 1 tot 6 menu (Hud), 7 geluid (SoundToggle), 8 uitnodigen (Invite). Op touch twee kolommen van 86 x 86, met de muis een kolom van 78 x 58. Geluid en uitnodigen verdwijnen tijdens een gevecht.
- Midden boven: zone en weer, daaronder de eventbalk (WeatherHud, tot y = 120). Toasts (Toasts) vanaf y = 128.
- Rechts, y 90 tot 300: questtracker (QuestTracker). Rechts onder, links van de springknop: grote werpknop (Hud).
- Midden onder: gekozen aas (Hud). Midden: gevecht (ReelView) en vangstkaart (CatchCard).
- Schermen openen in het midden via Kit.panel met Kit.backdrop, DisplayOrder 20; HUD is 5; ReelView 10; CatchCard 30.

## Stijl van de interface (docs/STYLE.md, uitgewerkt in Kit)
- Donker glas (`Kit.glass`, `Kit.card`), haarlijnen, hoeken van 4 tot 8, geen dikke randen. Koppen in Oswald (`Kit.title`), tekst en getallen in Montserrat (`Kit.label`).
- Een accent per scherm uit `Kit.accents`: brass (Shop, Market, Daily, Tournament, vangstkaart), sea (Book, Aquarium, boot), ember (Quests), moon (Map). Kleuren van zeldzaamheid staan daar los van.
- `Kit.button` met `Kind`: "primary" (een per scherm, in het accent), "plain", "glass" (op de wereld), "quiet", "tab", "danger". Tekst, soort en aan/uit wijzig je met `Kit.setButton`, het gekozen tabblad met `Kit.selectTab`.
- Aftellen in een open scherm: `Kit.everySecond(gui, fn)`, stopt vanzelf als het scherm sluit.
- Hoogte van knoppen in een paneel: `Kit.tall(muismaat)`; op touch wordt dat 86. Reageren op een ander invoerapparaat: `Kit.onInput`.
- `UIStroke` en `UITextSizeConstraint` tellen in echte pixels, `UIScale` verkleint ze niet. Gebruik daarom `Kit.line` voor een lijn van een echte pixel en `Kit.fit(label, max)` voor tekst die mag krimpen. `Kit.scale` bevat de schaal van nu.
- Iconen zijn lijntekeningen op een raster van 24 x 24 in `Icons.luau`, getekend met Path2D: `Kit.icon(parent, "fish", 28, kleur)`. Geen emoji en geen uploads.
- Tekst direct op de 3D-wereld krijgt `Kit.shade` (zachte schaduw), nooit een omlijning.
- Borden in de wereld: `WorldKit.sign` (3 parts per bord: plank en twee regels).

## Wereld
Alles wordt uit code gebouwd, zodat het in git staat. Modellen staan als meshbibliotheek in `src/server/assets` en `src/shared/assets` (.rbxm). StreamingTargetRadius is 560: korter dan de afstand tussen twee zones, anders tekent een telefoon er twee tegelijk. Zee: y = 0, bodem y = -40, zones liggen langs -Z met 760 studs ertussen (`Zones.center`). De diepe gebieden liggen los op `Zones.deepCenter` met een eigen wateroppervlak op y = -300.
- `zones/<ZoneId>.luau` geeft `{ build = function(folder, center, deepCenter) }`. Bouw alleen in `folder`.
- Vaarroute: |x| < 45 blijft vrij van vaste objecten, van zone tot zone (in Sunny Shallows vanaf z = 40 naar -Z).
- Verplicht per zone: `WorldKit.arrival(...)` (naam "Arrival", voorkant naar het water, water binnen 25 studs), een kraam met tag "Market" en `WorldKit.station(part, "Market", "Sell", "Fish Market")`, een part met tag "BoatDock" en attribuut ZoneId op waterhoogte met de voorkant naar open water en 16 x 30 studs vrij, trapjes of hellingen zodat je uit het water komt.
- Diepe zones ook: arrival met naam "DeepArrival" in het diepe gebied, daar een Market, en twee duikklokken: part met tag "DiveBell", attributen ZoneId en Down (true boven, false beneden) en een ProximityPrompt met attribuut Action = "dive".
- Decor boven water waar geworpen wordt: `WorldKit.decor` (CanQuery uit), anders blokkeert het de lijn. Budget per zone: 900 parts, 25 lampen.
- Reserveringen in Sunny Shallows: x 120 tot 320, z -80 tot 200 is voor de aquariumhal (extras/AquariumHall). Part met tag "TournamentBoard" (12 x 8) voor de ranglijst.
- Licht per zone: `src/shared/config/ambience/<ZoneId>.luau`:
  `{ surface = Look, deep = Look? }`, `Look = { ambient, outdoor, brightness, fogColor, fogDensity (0..1), haze (0..10), waterColor, waterTransparency, tint, saturation, contrast, bloom (0..2), darkness (0..1: hoeveel de zon genegeerd wordt) }`.

## Geluid
Audio API, alleen op de client. `client/world/Sound` is de enige deur: `play`, `playAt`, `plop`, `fish`, `mode`, `setMode` ("all", "noMusic", "off"). Het werk zit in `client/world/audio/`:
- `Mixer`: bussen wereld en effecten (via galm), ambience, muziek, interface; daarna compressor, limiter en luidspreker. `setSpace` kiest de ruimte (open, bos, kloof, grot, hal, onder water), `duck` maakt plaats voor een gevecht of grote vangst. 3D-geluid heeft een eigen luisteraar met eigen groep, zodat de luisteraar van de engine het niet dubbel laat horen.
- `Voices`: speelt af, hooguit 24 tegelijk. `shared/VoicePool` beslist wie moet wijken.
- `Soundscape`: lagen, losse details, onweer en muziek. `shared/SoundScape` kiest ze per zone, tijd en weer. Regen 's nachts of op de Trench telt als storm.
- `WorldSources`: steigers, kramen, duikklokken, aquarium en boten, gevonden via hun tag.
- `FishingSound` en `InterfaceSound`: luisteren naar de Store. Formules voor molen, lijn en plons: `shared/FishingFeel`.

Een geluid toevoegen: bestand in `shared/config/Sounds.files` met titel, uitgever en gemeten `level`, daarna een naam met de gewenste sterkte `loud` in `shots`, `layers` of `sources`. Alleen Roblox, ProSoundEffects en APMOfficial.

## Testen
- `lune run tools/test [filter]` draait alle specs buiten Studio.
- Studio: `lune run tools/serve <poort>` en dan de puller uit `tools/studio/sync.luau`.
- Speeltest zonder handen: `ReplicatedStorage.DevClient:Invoke("fish", 3, 60)` op de client, `ServerStorage.Dev:Invoke("unlockAll")` op de server.
