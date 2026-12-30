# Logboek

## 30 december 2026
Project opgezet door Muse op basis van het grondige marktonderzoek van 29 december 2026, waar Fish the Deep nummer 4 was: verzamel-simulator met diepere wateren, bestiary en zeldzame zeemonsters. Vierde game naast Grow a Moon Farm, dat af is en op publicatie wacht tot het account op 1 januari 2027 twee dagen oud is, Last Train Through the Fog, dat bijna klaar is, en Tiny Heroes, Big Waves, dat als derde game start. De eigenaar wil in verschillende genres iets uitbrengen en gaat hard tijdens de dubbele-usage-periode tot 4 januari 2027. Onderscheid tegenover bestaande visgames: lichtgevende diepzee, duikplatforms, co-op boot en aquarium, geen kopie van Fisch. Eigen repo en eigen Studio-place, sprintmodus met subagents, fase-branches, alles zelf getest omdat de eigenaar niet voor zijn pc zit. Publiceren doet de eigenaar zelf.

### Fase 1: vissen dat meteen leuk is (30 december 2026)
**Studio.** De place heet Place1 en was een lege, niet-opgeslagen baseplate (PlaceId 0). Ik verwijderde Baseplate en SpawnLocation en zette deze instellingen: CharacterAutoLoads uit, streaming 128/768, FallenPartsDestroyHeight -600, scherm liggend, licht Soft. Er staat geen Rojo-plugin in Studio, dus scripts gaan erin met `lune run tools/serve` en `tools/studio/sync.luau`. `default.project.json` werkt daarnaast gewoon met Rojo. Andere places en repo's zijn niet aangeraakt.

**Subagents.** Vijftien bouwagents kregen vooraf vaste afspraken (`docs/ARCHITECTURE.md`) en elk een eigen worktree. Voor deze fase: Sunny Shallows (Sonnet), HUD/gevecht/vangstkaart/markt (Sonnet), vismodellen (Sonnet), hengels/effecten/geluid (Sonnet), weer en licht (Opus). De fundering (vangst, gevecht, opslag, winkel) schreef ik zelf. Daarna twee reviewagents (Opus) op server en client; hun bevindingen zijn verwerkt.

**Keuzes**
- De wereld wordt uit code gebouwd (`src/server/world`) in plaats van met de hand in Studio, zodat alles in git staat.
- Een beet start het gevecht vanzelf. De speler houdt ingedrukt om de balk te laten stijgen. De client stuurt alleen de momenten van indrukken en loslaten; de server speelt het gevecht na en beslist.
- De eerste vis is altijd een makkelijke Pebble Minnow met een beet binnen 2 seconden.
- Aankondigingen vanaf epic, en voor Crystal en Abyssal.
- Verkopen kan alleen binnen 40 studs van een markt. Epic en beter en mutaties worden standaard bewaard, zodat "Sell all" ze nooit verkoopt.
- De spelerslijst van Roblox staat uit: hij lag over de sluitknoppen en de questlijst. Hij staat nog in het Roblox-menu.
- Weer en dag/nacht zitten al in deze fase, omdat zonder licht per zone het water zwart was.

**Wat stuk ging en is opgelost**
- Legendary en secret waren niet te vangen en niets doen won 97% van de gewone vissen. Opnieuw afgesteld: niets doen wint nooit.
- Een klik op het water tijdens het wachten haalde de lijn in. Nu doet alleen de knop dat.
- Aas wisselen tussen worp en beet gaf gratis de snelheid van duur aas. Het aas ligt nu vast bij de worp.
- Een beet achter een open scherm was altijd verloren. Een beet sluit nu het scherm.
- Bij een DataStore-storing bleef een speler zonder personage hangen. Na 90 seconden volgt nu een duidelijke melding.
- Tijdens het testen sloot ik een keer alle lune-processen op de pc af in plaats van alleen het mijne. Dat kan een proces van een andere sessie geraakt hebben. Sindsdien stop ik alleen processen die ik zelf startte.

**Getest**
- 38 unittests geslaagd, ook NaN, vervalste gevechten en vreemde tabellen.
- Playtest als nieuwe speler (automatisch gespeeld door dezelfde clientcode): eerste vis na 5 s, eerste verkoop na 17 s, Coral Rod na 66 s. Een mens is trager; de rekenbot met een gemiddelde speler komt op 0,4, 1,4 en 1,5 minuten.
- Muis: werpen, verkopen en sluiten met echte klikken. Touch: hetzelfde plus ingedrukt houden in de simulator van een iPhone 7 (667 x 375).
- Output schoon, op de verwachte ProfileStore-melding na: in een niet-gepubliceerde place bestaat geen DataStore.
