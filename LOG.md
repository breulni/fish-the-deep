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

### Fase 2: verzamelen, zeldzaamheid en mutaties (30 december 2026)
**Subagents.** Verzamelboek (Sonnet), winkel en kaart (Sonnet), quests/dagelijks/toernooi op de server (Opus), de schermen daarvoor (Sonnet), aquarium (Sonnet). Het aquarium zit al in deze fase, omdat het scherm ervan in dezelfde branch zat en anders een fout gaf.

**Keuzes**
- 60 soorten, 12 per zone: 3 common, 3 uncommon, 2 rare, 2 epic, 1 legendary, 1 secret. Sommige bijten alleen 's nachts, in de regen of bij volle maan.
- GAME.md geeft Albino en Golden samen 1 op 200. Verdeeld als 60/40.
- Zelf gekozen prijzen: rugzakken 150 / 900 / 5.000 / 25.000, Shrimp 120 voor 10, Lucky Bait 1.500 voor 5. Radiant Bait is sterker dan Lucky Bait en alleen gratis te verdienen.
- Hengels veranderen de kansen nooit, alleen beetsnelheid, balk en maximaal gewicht. Dat staat ook zo in de winkel.
- 26 verhaalquests en 3 jachtquests. Een jachtquest kun je om de 5 minuten ruilen, zodat een zeldzame soort of volle maan nooit een plek dagen blokkeert.
- Een nieuwe soort geeft 3x ervaring. Een volle pagina geeft de beloning uit GAME.md plus 5 Radiant Bait en een titel.

**Wat stuk ging en is opgelost**
- Een afgeronde dagquest die je niet voor middernacht (UTC) ophaalde was verloren. Die wordt nu alsnog uitbetaald.
- Een mislukte toernooiscore werd na de weekwissel nooit meer verstuurd. Nu wel, bij de volgende keer inloggen.
- Verkopen met een NaN als vis-id gaf een fout op de server. Gevonden door een unittest.

**Getest**
- 86 unittests geslaagd.
- Playtest: quests ophalen, verkopen, hengel kopen, dagbeloning (tweede keer geweigerd), quest ruilen (tweede keer geweigerd), boek met mutaties en records. Geen fouten.
- Opslag na vertrek en opnieuw openen: zie de multiplayertest bij fase 3. Een niet-gepubliceerde place heeft geen DataStore; ProfileStore bewaart daar in het geheugen via dezelfde code. Echt opslaan over herstarts heen moet de eigenaar controleren na publicatie.

### Fase 3: diepere zones, boten en samen spelen (30 december 2026)
**Subagents.** Coral Reef en Kelp Forest (Sonnet), Midnight Trench en Crystal Abyss (Sonnet), co-op boten (Opus, effort high). De multiplayertests schreef en draaide ik zelf.

**Keuzes**
- De zones liggen achter elkaar in zee, met een vrije vaarroute. Trench en Abyss hebben ook een diep gebied, bereikbaar met een duikklok.
- Reizen kan met de kaart (direct) of met de boot. Een boot is wel nodig om Coral Reef te ontgrendelen. Bootprijzen: 500 / 5.000 / 40.000 / 200.000.
- De boot heeft 4 stoelen. Elke extra bemanningslid geeft iedereen 5% extra ervaring; solo geeft geen nadeel.
- Boten varen door elkaar heen, zodat niemand een steiger kan blokkeren. Een lege boot verdwijnt na 60 seconden.
- Vertrekt de schipper, dan neemt een passagier het stuur over.
- Een server begint op een willekeurige nacht van de maancyclus, zodat ook korte sessies soms volle maan zien.

**Wat stuk ging en is opgelost**
- Witte onderdelen in de zon gloeiden te fel. De drempel voor gloed is verhoogd.
- De aankondiging van je eigen zeldzame vis viel over je vangstkaart. Anderen zien hem, jij niet.
- Knoppen in de wereld en werpen zaten op een controller op dezelfde toets. De wereldknoppen zitten nu op Y.

**Getest**
- 109 unittests geslaagd.
- Alle vijf zones en beide diepe gebieden bezocht en er echt gevist. Regen, nacht, Giant Shadow en Glow Tide bekeken.
- Multiplayertest met 3 echte clients (`tools/studio`, argument "coop"; gedraaid op de samengevoegde versie van fase 4): 32 vervalste verzoeken geweigerd, verzoekenstroom begrensd, twee spelers vissen tegelijk, zelfde event voor iedereen, aankondiging komt aan, boot met 3 man vaart, werpen vanaf de boot, passagier vertrekt met de lijn uit, reizen vanaf de boot, vertrek midden in een gevecht, save opnieuw te openen, nieuwe speler joint. 0 fouten.
- Balans met de rekenbot (20 gemiddelde spelers): Coral Reef na 14 min, Kelp Forest 43 min, Midnight Trench 124 min, Crystal Abyss 236 min, beste hengel 245 min, 48 van 60 soorten na 10 uur.

### Fase 4: aquarium, dagelijkse terugkeer en afwerking (30 december 2026)
**Subagents.** Aquarium (Sonnet, gestart in fase 2), Robux-winkel (Opus, effort high), quests, dagbeloning en toernooi (Opus) met de schermen (Sonnet). Twee reviewagents (Opus) lazen server en client na op fouten en vervalsing. De multiplayertest, de cheattest en de automatische eerste sessie schreef en draaide ik zelf.

**Keuzes**
- Het aquarium is een aparte zaal met een tank per speler. Anderen kunnen binnenlopen en zien de eigenaar en de zeldzaamste vis. Een geplaatste vis kun je niet verkopen.
- Alles uit de Robux-winkel is ook met munten te krijgen, alleen trager: 2x verkoop 750.000, VIP 500.000, Grand Aquarium 250.000, skins vanaf 15.000.
- Lucky Bait verbetert kansen en telt daarom als betaald willekeurig item. De winkel toont de kansen en het item verdwijnt voor spelers bij wie Roblox dat niet toestaat.
- Alle product-ID's staan op 0. Zolang dat zo is, kan niemand ze met Robux kopen.
- Een tweede aankoop van iets eenmaligs wordt omgezet in aas, zodat niemand voor niets betaalt.

**Wat stuk ging en is opgelost**
- Een nieuwe bootkleur was pas te zien na opnieuw uitvaren. De boot wordt nu meteen overgeschilderd.
- Na reizen keek de camera soms naar een muur. Hij draait nu naar het water.
- Quests werden op een klein scherm afgekapt. De tekst wordt nu kleiner tot hij past.
- De gloed in de diepe zones was te fel.

**Getest**
- 131 unittests geslaagd, 0 mislukt.
- Testaankopen in Studio (via dezelfde verwerking als een echte aankoop): 2x verkoop, VIP, Grand Aquarium, hengel- en bootskin. Lucky Bait geweigerd bij een speler met beperking.
- Automatische eerste sessie van 14 minuten: eerste vis na 0,1 min, verkoop 0,6, Coral Rod 1,1, boot 1,5, Tidecaller 3,7, Coral Reef 7,3, eindniveau 12, 116 vissen. Geen fouten.
- Cheattest met 3 clients: 32 vervalste verzoeken geweigerd (vangst, zeldzaamheid, mutatie, gewicht, verkoop, quests, toernooi, aankopen).
- iPhone 7-simulator: winkel, premium, aquarium, boek, quests, kaart, dagbeloning, toernooi, markt en HUD passen op het scherm.
- 60 beelden per seconde op de test-pc in alle zones. Niet gemeten op een echte telefoon.

**Open**
- De eigenaar vroeg om graphics en geluid die serieus ogen, niet als een kindergame. De graphics-ronde van deze fase is daarmee een eerste versie. De volledige vernieuwing gebeurt in fase 5 volgens `docs/STYLE.md`.
- Echte aankopen, PolicyService en DataStore zijn pas te testen na publicatie.

### Geluid opnieuw ontworpen (30 december 2026, branch art/sound)
**Keuzes**
- 112 opnames, alleen van ProSoundEffects, APMOfficial en Roblox. Gekozen op titel, beschrijving, duur en gemeten golfvorm: niemand heeft ze beluisterd.
- De sterkte van elke opname is gemeten met GetWaveformAsync. De config zegt hoe hard een geluid moet klinken, de versterking volgt daaruit.
- Het spel kent geen storm. Regen 's nachts, of regen op de Trench, klinkt als storm met onweer.
- Muziek speelt een stuk en zwijgt dan 50 tot 120 seconden. Bij het vallen van de nacht loopt het stuk uit; reizen breekt het af.
- De vangstmotieven komen allemaal uit een catalogus (Juice Music van APM): strijkers, harp en piano.
- Rimpels rond de dobber komen steeds sneller. Dat is sfeer: de client weet niet wanneer de beet komt.

**Getest**
- Unittests voor lagen, weer, muziek, limiet en visgeluiden (`tests/Sound_Test.luau`).
- In Edit, zonder playtest: alle 112 id's laden, met de juiste uitgever en duur. Mix gemeten met AudioAnalyzer: alle zones, dag, nacht en regen; met alles tegelijk blijft de piek op -1 dB.
- Nog niet getest: een echte speelronde, telefoon, en het oor.
### Nieuwe stijl: interface (30 december 2026)
**Subagent.** Interface en borden, branch `art/ui`.

**Keuzes**
- Donker glas, haarlijnen, Oswald en Montserrat, een accentkleur per scherm. Alle iconen zijn lijntekeningen in code.
- Munten, level en rugzak staan in een strook. Van de ervaring blijft alleen de balk over, zonder getallen, zodat de HUD rustig blijft.
- Geluid en uitnodigen staan in de menustrook en verdwijnen tijdens een gevecht.
- In het visboek toont een maan of bui wanneer een vis bijt. Het woord viel over de vis; de detailpagina zegt het voluit.

**Geleerd**
- `UITextSizeConstraint` en lijndiktes tellen in echte pixels en schalen niet mee met `UIScale`. Zie `Kit.fit` en `Kit.line`.

**Getest**
- Schermen in de bewerkmodus bekeken met een nagemaakt profiel, op pc-formaat en op 667 x 375. Nog geen playtest en niet op een echte telefoon.

### Fase 5: lanceerbaar, met een volledig nieuwe stijl (30 december 2026)
De eigenaar vroeg tijdens de bouw: serieuze focus op graphics en geluid, geen kindergame. Daarom is de hele game opnieuw aangekleed in gestileerd realisme. De spelregels bleven gelijk.

**Subagents** (allemaal Opus voor de art-ronde, elk op een eigen branch `art/<naam>`)

| Subagent | Opdracht | Resultaat |
|---|---|---|
| shallows | haven en aquariumhal, in twee rondes | kalkstenen rotsen en bogen, marktkraam met echte vissen op ijs, zuilenhal |
| reef, kelp, trench, abyss | de andere vier zones, elk ook het diepe deel | wrak en paalwaterdorp, mistig kelpbos, roestige boorplaats, kristalgrot met fossiel |
| fish | alle 60 vissen als mesh | plus vier mutaties, zwembeweging en silhouetten |
| boats | 4 boten, 6 hengels | echt schrijnwerk, stoelen, kielzog |
| ui | interface en borden | donker glas, messing, eigen lijniconen |
| sound | al het geluid | 112 opnames, zie de sectie hierboven |
| publish (Sonnet) | `docs/PUBLISH.md` | stappenplan, teksten, vragenlijst, producten, checklists |
| review (Opus) | alle nieuwe code nalezen | 1 echte fout en 4 kleine, allemaal opgelost |

Licht, lucht, weer, wateropspatten, eventbeelden, samenvoegen en testen deed ik zelf.

**Keuzes**
- Realistisch licht staat in `default.project.json` (`LightingStyle` Realistic). Een script mag dat niet zetten. Een vers gebouwd bestand opent er goed mee.
- Een nieuwe server blijft vijf minuten droog. Eerst de zee in de zon laten zien.
- De volgende zone laadt pas op 560 studs in plaats van 768. Dat halveerde het aantal driehoeken in de haven.
- De meshes zijn met de generator van Studio gemaakt en staan prive op het account van de eigenaar. Zie `docs/PUBLISH.md`, deel 8.
- Vissen zwemmen door het hele model te bewegen, niet met botten. Botten vragen het recht `asset:write`, dat alleen de eigenaar kan geven.

**Wat stuk ging en is opgelost**
- `.gitignore` hield de meshbibliotheken buiten git. Er is nu een uitzondering voor `src/`.
- Een draaiende lichtkrans achter elke bijzondere vangst werd nooit opgeruimd.
- Aftellers in schermen konden zich opstapelen als je een scherm snel sloot en opende.
- Een bemanningslid kon bij een trage verbinding loskomen bij het overnemen van het stuur. De server probeert het nu opnieuw.
- De eventbalk stond tijdens een gevecht achter de vangstmeter. Hij verdwijnt nu zolang het gevecht duurt.
- Mijn testplace lekte tot 21 GB geheugen door alle voorvertoningen. Ik werk nu met een los testbestand dat ik steeds vers bouw.
- Eerder die dag stopte ik met een te brede opdracht alle lune-processen op de pc, ook die van andere sessies. Sindsdien stop ik alleen wat ik zelf startte.

**Getest**
- 148 unittests geslaagd, 0 mislukt. `selene` 0 fouten, `stylua` schoon.
- Multiplayer met 3 clients: 69 controles, 0 mislukt. Hierin 32 vervalste verzoeken geweigerd, co-op boot, vertrek midden in een gevecht, save opnieuw openen, laat joinen.
- Volle server van 8 met event, volle boot en twee spelers die vertrekken en twee die joinen: iedereen vangt vis, geen client- of serverfouten. Een controle haalde de norm niet: de server draaide op 30 beelden per seconde. Tien Studio-vensters deelden toen een pc zonder vrij geheugen. Met 3 clients haalde de server 55, met 1 client 60. Op een echte Roblox-server moet dit nog blijken.
- Automatische eerste sessie van 10 minuten als nieuwe speler, zonder fouten: eerste vis 0,1 min, verkoop 0,5, Coral Rod 1,3, Tidecaller 3,3, boot 4,9, Coral Reef 8,7, eindniveau 9, 80 vissen.
- Met echte klikken: werpen, boek, winkel, quests, kaart, dagbeloning, aquarium met vissen erin. Daarna dezelfde schermen op een nagebootste iPhone 7: alles past.
- Alle vijf zones en beide diepe gebieden bezocht, boot gevaren met het toetsenbord, vanaf de boot gevist, avond, nacht en regen gezien.
- Zwaarte per beeld op de hoogste stand: 150.000 tot 375.000 driehoeken, 250 tot 620 tekenopdrachten, ongeveer 58 beelden per seconde op deze pc.
- Het bestand uit `rojo build`, zonder testhulpmiddelen, geopend en gespeeld: 0 fouten en 0 waarschuwingen op client en server, belichting Realistic.
- Beelden van het eindresultaat staan in `screenshots/`.

**Niet getest**
- Een echte telefoon of tablet, een controller en R6-avatars.
- Echte aankopen, PolicyService, analytics en opslaan in de echte DataStore. Dat kan pas na publicatie; de checklist staat in `docs/PUBLISH.md`.
- Het geluid is gemeten, maar door niemand beluisterd. Luister voor de lancering zelf een kwartier.

**Bekende zwakke plekken**
- De haven en Coral Reef zijn het zwaarst (rond 350.000 driehoeken). Haperen oude telefoons, haal daar eerst bomen en koralen weg.
- Texturen van modellen verschijnen soms een paar seconden na aankomst.
- Party Puffer en Bubble Puff ogen het minst echt. Opgerolde slangen zwemmen als krul.
- Alle aassoorten hebben hetzelfde haakicoon.
- Een script kan het haalgevecht winnen, want de client kent het patroon van de vis. De server begrenst wel het tempo en beslist wat je vangt.
- Een toernooiprijs vervalt als je hem niet in de week erna ophaalt.

**Balans** (rekenbot, 20 gemiddelde spelers): Coral Reef na 14 minuten, Kelp Forest 43, Midnight Trench 124, Crystal Abyss 236, beste hengel na 245 minuten, 48 van de 60 soorten na 10 uur.

**Advies voor de eerste update**
1. Kijk eerst een week naar de eerste minuut en naar dag 1. Los op waar nieuwe spelers afhaken.
2. Breng daarna een seizoenssoort per zone uit, die twee weken te vangen is. Dat is weinig werk en geeft een reden om terug te komen.
3. Een zesde zone pas als genoeg spelers de Crystal Abyss halen. Bij een gemiddeld tempo is dat na vier uur spelen.

**Privé-testversie op Roblox (31 december 2026, op vraag van de eigenaar, om op de gsm te testen)**
- Fish the Deep staat als nieuwe, privé experience op Roblox: universe 10797956697, place 83119481530422. De bouw komt van main (570d7cb), zonder testhulp. Er is niets openbaar gezet, geen vragenlijst ingevuld en geen product aangemaakt.
- Gepubliceerd via File > Publish in Studio, met Team Create uit. Zichtbaarheid nagekeken: PRIVATE, telefoon, tablet en computer staan aan.
- Daarna in Studio gestart in die place: geen scriptfouten op de client. De server meldt alleen dat Studio niet bij de opslag mag; dat is een instelling die in de echte game niet speelt. Echte opslag is nog niet getest.
- Nog te doen door de eigenaar: het maximum aantal spelers staat op 50 en moet 8 worden (Creator Dashboard, Places). De toestemming om dat vanuit Claude te doen staat uit.

## 31 december 2026: fase 6, zeemonsters
Vraag van de eigenaar: "Kan je ook iets toevoegen dat je bv een zeemonster vangt en dan moet vechten om te overleven?"

**Gemaakt**
- Vijf zeemonsters, een per zone. Bijt er een, dan heb je drie harten: opzij springen als het uitvalt, harpoenen als het openligt. Regels en cijfers staan in GAME.md en `src/shared/config/Monsters.luau`.
- Eigen camera, gevechtsmuziek, trofeekaart, titels en een monsterpagina in het boek.
- De server kiest wanneer een monster komt en speelt het gevecht na uit de ingedrukte knoppen (`MonsterSim`), net als bij het inhalen van een vis.

**Keuzes**
- De monsters gebruiken bestaande vismodellen in andere kleuren en veel groter. Er is niets nieuws gegenereerd of geupload.
- Verliezen kost alleen de trofee. Een monster verbruikt geen aas, want aas kan met Robux gekocht zijn.
- Aas en aankopen maken de kans op een monster niet groter.
- Balans volgens een rekenbot met een gemiddelde speler: 97 procent winst in Sunny Shallows tot 88 procent in Crystal Abyss, in 28 tot 35 seconden. Een slordige speler wint 33 tot 3 procent. Echte spelers kunnen anders uitvallen.

**Wat stuk ging**
- Grote koppen kwamen bij een uitval door de camera of over de speler. Elk monster heeft nu een eigen afstand (`gap`, `bow`).
- De waarschuwing en de harten stonden voor de kop van het monster en staan nu onderaan.
- Een monster gebruikte in de eerste versie wel aas; gevonden bij het nalezen.

**Getest in Studio**
- 158 unittests slagen. Alle vijf zones, de duikzone, steiger en boot; winnen, verliezen, doorknippen en resetten tijdens een gevecht. Toetsen, en tikken op een nagebootste iPhone 7. Geen scriptfouten.
- Drie spelers tegelijk: twee gevechten naast elkaar, een derde ziet beide, een verzonnen winst wordt geweigerd en levert niets op, vertrekken tijdens een gevecht laat niets achter. 0 fouten. Deze test liep voor de aas-correctie; daarna is alleen nog solo getest.

**Niet getest**: een echte telefoon, een controller, het geluid door een mens beluisterd, en de eerste ontmoeting na 8 vangsten in een lopende game (wel in een unittest).

**Let op bij publiceren**: in de vragenlijst is Geweld nu "Yes, mild en niet-realistisch" (docs/PUBLISH.md). De privé-testversie op Roblox heeft de monsters nog niet.

## 31 december 2026: fase 7, veel skins
Vraag van de eigenaar: "Steek in alle games veel skins. (...) Geen pay 2 win maar veel skins". De vraag is ook doorgestuurd naar de vensters van de andere games; die doen hun eigen game.

**Gemaakt**
- Van 8 naar 87 skins: 27 hengels, 23 boten, 24 dobbers en 13 bootsporen. 54 voor munten, 33 alleen te verdienen door te spelen.
- Skins kunnen nu meer dan kleur: materiaal, glans, kleuren die bewegen, deeltjes, licht en voor dobbers een eigen vorm.
- Een kleedkamer-scherm achter het tabblad Skins in de winkel: groot draaiend voorbeeld, voortgang per verdiende skin, kopen, dragen en uitdoen.
- Verdiende skins komen vanzelf binnen met een melding, ook met terugwerkende kracht voor bestaande spelers.

**Keuzes**
- Geen nieuwe Robux-producten. De acht bestaande skins blijven voor Robux of munten; de rest is er alleen voor munten of prestaties.
- Geen kisten of loting: dat zijn betaalde kansen en die horen hier niet.
- Alles is gebouwd met bestaande modellen, Roblox-materialen en eenvoudige vormen. Er is niets gegenereerd of geupload.
- Een verdiende skin wordt niet vanzelf aangetrokken, een gekochte wel.

**Wat stuk ging**
- Een knop die net veranderde, bleef soms goud staan doordat een oude overgang erover schilderde (opgelost in Kit, dus voor alle schermen).
- Neonrelingen op boten waren te fel en zijn vervangen door lava en metaal.
- Lichtgevende sporen werden wit op blauw water; ze tellen nu bijna geen licht meer op.

**Getest in Studio**
- 166 unittests slagen, waaronder: elke skin is compleet, heeft precies een gratis weg en verandert niets anders in de save.
- Muis, en tikken op een nagebootste iPhone 7: kopen, dragen, uitdoen, alle vier de tabbladen. Een skin echt verdiend door de vijftigste vis te vangen. Geen scriptfouten.
- Drie spelers tegelijk, 0 fouten: de ander ziet hengel, dobber, boot en spoor; dragen wat een ander kocht, dubbel kopen en verdiende skins kopen wordt geweigerd. Deze test bevat ook de zeemonsters, nu met de aas-correctie van fase 6. Daarna is alleen de tint van het bootspoor nog veranderd.

**Niet getest**: een echte telefoon, en hoe vlot het blijft met een volle server waarin iedereen bewegende skins draagt.

**Privé-testversie bijgewerkt (31 december 2026, na een ja van de eigenaar)**
- De zeemonsters en de 87 skins staan nu in de privé experience Fish the Deep (place 83119481530422), over de oude testversie heen. De bouw komt van main (377c23f), zonder testhulp.
- Nagekeken door de online versie opnieuw te openen: 87 skins, monsters aanwezig, geen testhulp, zichtbaarheid PRIVATE. Alle 184 modellen en texturen in de game laden.
- Bij het publiceren vroeg Roblox toestemming om onze eigen modellen en texturen in deze experience te laden; die is gegeven. Ze staan op het account van de eigenaar.
- Roblox weigerde een deel van de versiegeschiedenis per script ("Too Many Requests"). Dat raakt de game niet; onze geschiedenis staat in git.
- Leerpunt: Studio heeft een maximum aantal vensters. Tests met meerdere spelers van andere games tellen mee, en een venster dat tijdens het laden al een klik krijgt, mist het publiceermenu.
- Echte opslag en een echte telefoon zijn nog niet getest. Het maximum aantal spelers staat nog op 50 en moet 8 worden; dat doet de eigenaar.

## 31 december 2026, avond: laatste controle voor de lancering
- Geen nieuwe onderdelen. 166 unittests slagen, selene 0 fouten, stylua schoon.
- Winkel nagelezen: product-id 0 toont in de echte game "Soon", niet te kopen; `devPurchase` werkt alleen in Studio. Alles met een muntprijs blijft met munten te koop.
- Winkeltekst aangevuld met zeemonsters en 87 skins. Korte lijst voor de eigenaar bovenaan `docs/PUBLISH.md`.
- Nog altijd niet getest: echt opslaan op Roblox en een echte gsm. Dat is stap 1 voor de eigenaar en bepaalt of er gelanceerd kan worden.

## 31 december 2026, avond: winkelplaatjes
- Twee iconen en twee thumbnails in `assets/store`, van echte beelden uit de game (Stormneck bij zonsondergang, Crown Wyrm in de Crystal Abyss). De eigenaar uploadt ze zelf. Er is niets aan de game veranderd.
