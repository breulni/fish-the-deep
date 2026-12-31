# Taken — sprintmodus, werk van boven naar beneden

Geen dagindeling. De eigenaar zit niet voor zijn pc: werk volledig zelfstandig door alle fases heen tot de game lanceerbaar is. Stop niet voor een playtest of goedkeuring. Test alles zelf met unittests en playtests via Studio MCP, muis en touch, multiplayer waar relevant. Keuzes zelf maken volgens GAME.md en noteren in LOG.md. Taken met [parallel] delegeer je aan subagents die tegelijk werken, elk op een eigen branch of worktree. Commit na elke taak, push na elke fase op de fase-branch, merge naar main zodra je eigen tests geslaagd zijn, vink af, schrijf in LOG.md. Main blijft speelbaar zonder errors. Stop alleen bij een login, betaling of toestemming die alleen de eigenaar kan geven; noteer dat in LOG.md en ga door met ongeblokkeerd werk als dat er is.

## Fase 1: vissen dat meteen leuk is
- [x] [model: sonnet, effort: low] Controleer dat de Roblox Studio MCP-verbinding werkt: lees de open place en rapporteer wat erin staat in LOG.md. Dit is een eigen place, los van Grow a Moon Farm, Last Train Through the Fog en Tiny Heroes, Big Waves.
- [x] [model: opusplan, effort: medium] Zet de projectstructuur op: src/server, src/client, src/shared, tests/, met Rojo-projectbestand dat naar Studio synct. Server is baas over alle spelstaat.
- [x] [model: sonnet, effort: medium] [parallel] Bouw in Studio Sunny Shallows: steiger, winkels voor verkopen en upgrades, spawn, ondiep turquoise water en een zichtbare diepere zone aan de horizon. Herkenbaar en kleurrijk op een screenshot.
- [x] [model: opus, effort: high] Vangstlogica op de server: werpen valideren, beet-timing, soort en zeldzaamheid trekken volgens de kansentabel uit GAME.md, gewicht en waarde bepalen. Client kan uitkomst, kansen of waarde niet beïnvloeden.
- [x] [model: opusplan, effort: medium] Inhaal-minigame: bewegende zone op een balk, moeilijkheid per zeldzaamheid, slagen en ontsnappen voelen eerlijk. Werkt met muis en touch, server valideert de uitkomst binnen redelijke grenzen.
- [x] [model: sonnet, effort: medium] [parallel] Basis-HUD en vangstscherm: munten, niveau, rugzak, grote werpknop onder de duim, vangstkaart met soort, zeldzaamheid, gewicht en waarde. Leesbaar op klein scherm.
- [x] [model: opusplan, effort: medium] Verkopen en eerste upgrades: verkoop alle gewone vissen in één tik, koop de eerste betere hengel en groter rugzak met munten, server valideert prijzen en bezit.
- [x] [model: sonnet, effort: medium] Zelftest fase 1: nieuwe speler vangt binnen 30 seconden een eerste vis, verkoopt binnen 2 minuten en koopt binnen 5 minuten een upgrade. Muis en touch, geen errors. Commit, push fase-branch, merge naar main na geslaagde tests, LOG.md.

## Fase 2: verzamelen, zeldzaamheid en mutaties
- [x] [model: sonnet, effort: medium] [parallel] Datatabel met 60 originele soorten, 12 per zone, met zeldzaamheid, gewichtbereik, waarde en lage poly modelrichting. Namen in het Engels, geen bestaande franchise of kopie van een andere visgame.
- [x] [model: opus, effort: high] Zeldzaamheid, mutaties en records op de server: kansentabellen per zone, Albino, Golden, Crystal en Abyssal mutaties, beste gewicht per soort, zichtbare kansen voor de speler.
- [x] [model: opusplan, effort: medium] Verzamelboek: per zone silhouetten en gevonden soorten, mutaties, records, voortgang en beloning voor een volledige zone-pagina.
- [x] [model: sonnet, effort: medium] [parallel] Hengels, aas en rugzakken als shop met munten: vijf hengels uit GAME.md, geluksaas met zichtbaar effect en gratis verkrijgbaarheid, server valideert aankopen.
- [x] [model: opus, effort: high] Opslag met DataStore en sessie-locking: munten, niveau, uitrusting, inventaris, verzamelboek, quests en statistieken. Nooit opslaan zonder lock.
- [x] [model: opusplan, effort: medium] Quests die de eerste sessies sturen en daarna de jacht op ontbrekende soorten, met beloningen en server-side voortgang.
- [x] [model: sonnet, effort: medium] Zelftest fase 2: boek vult zichtbaar, mutatie en record werken, opslag blijft na herstart, vervalste vangst en aankoop worden geweigerd. Commit, push, merge na geslaagde tests, LOG.md.

## Fase 3: diepere zones, boten en samen spelen
- [x] [model: sonnet, effort: medium] [parallel] Bouw Coral Reef en Kelp Forest in Studio: eigen kleuren, licht, vangplekken en herkenbare silhouetten op screenshots.
- [x] [model: sonnet, effort: medium] [parallel] Bouw Midnight Trench en Crystal Abyss: donkere kloof en kristalgrot met lichtgevende wezens, duikplatforms en grote roofvissen als decor en vangst.
- [x] [model: opusplan, effort: medium] Zone-ontgrendeling met munten en niveau uit GAME.md, reizen tussen zones, kansen en waardevermenigvuldigers per zone op de server.
- [x] [model: opus, effort: high] Co-op boot tot 4 spelers: samen varen naar zones en events, groepsbonus op ervaring, joinen en vertrekken tijdens het varen en vissen zonder vastlopende staat. Solo blijft volledig speelbaar.
- [x] [model: opusplan, effort: medium] Weer, dag en nacht en server-events: regen, volle maan en migratie veranderen actieve soorten en kansen, zichtbaar aangekondigd in de game.
- [x] [model: opus, effort: high] Multiplayer-test fase 3: meerdere spelers vissen tegelijk, gedeeld event, speler vertrekt midden in een vangst, speler joint op een varende boot, aankondiging bij epic of beter klopt.
- [x] [model: sonnet, effort: medium] Zelftest fase 3: alle vijf zones solo bereikbaar en speelbaar, dieper voelt beter en vreemder, muis en touch, geen errors. Commit, push, merge na geslaagde tests, LOG.md.

## Fase 4: aquarium, dagelijkse terugkeer en afwerking
- [x] [model: sonnet, effort: medium] [parallel] Aquarium: mooiste vissen plaatsen, andere spelers kunnen kijken, extra ruimte met munten en Robux, server valideert bezit en plaatsing.
- [x] [model: opusplan, effort: medium] Dagelijkse beloning tot dag 7, dagelijkse vangst-quest en wekelijks zwaarste-vis-toernooi met leaderboard. Server bepaalt dag, voortgang en ranglijst.
- [x] [model: opus, effort: high] Robux-shop uit GAME.md: geluksaas-pakketten, 2x verkoop, boot- en hengel-skins, extra aquarium, VIP-titel, private server. Server-side verwerkt, test-aankopen werken, alles ook gratis haalbaar, geen pay-to-win.
- [x] [model: sonnet, effort: medium] [parallel] Graphics-ronde: vismodellen en mutatie-gloed, water en licht per zone, vangst-effecten en geluid. Vlot houden op een gsm.
- [x] [model: sonnet, effort: medium] [parallel] Mobiele UI-controle: werpen, inhalen, verkopen, boek en shop met touch, alles leesbaar op klein scherm, geen knoppen onder Roblox-UI.
- [x] [model: opus, effort: high] Anti-cheat-ronde: vervalste verzoeken testen voor vangst, zeldzaamheid, mutatie, gewicht, verkoop, quests, toernooi en aankopen. Server weigert alles wat niet klopt.
- [x] [model: sonnet, effort: medium] Volledige zelftest fase 4: eerste minuut begrijpelijk, sessie van 15 minuten met quest en upgrade-doel, shop eerlijk, geen errors. Commit, push, merge na geslaagde tests, LOG.md.

## Fase 5: lanceerbaar
- [x] [model: sonnet, effort: medium] Lobby en samen spelen afwerken: vrienden joinen, private servers werken, lege servers sluiten netjes, nieuwe speler landt altijd in Sunny Shallows met een duidelijke eerste opdracht.
- [x] [model: sonnet, effort: low] [parallel] Klaarzetten voor publicatie: titel, beschrijving, icoon en thumbnail volgens THUMBNAIL.md in een PUBLISH.md in de repo. Publiceren doet de eigenaar zelf.
- [x] [model: opus, effort: high] Laatste multiplayer-stresstest: volle server van 8, co-op boot vol, event actief, spelers die joinen en vertrekken op de slechtste momenten, geen vastlopende staat of errors.
- [x] [model: sonnet, effort: medium] Eindzelftest en LOG.md: wat getest is, wat nog niet, bekende zwakke plekken, balanscijfers uit tests, advies voor de eerste update na launch, bijvoorbeeld een nieuwe zone of seizoenssoort.

## Fase 6: zeemonsters (vraag van de eigenaar, 31 december 2026)
- [x] Soms bijt een zeemonster en moet je vechten om te overleven: vijf monsters, springen en harpoenen, server speelt het gevecht na.
- [x] Scherm, camera, geluid en monsterpagina in het boek, met muis, toetsen en touch.
- [x] Zelftest: alle vijf zones, steiger en boot, winnen, verliezen en doorknippen, drie spelers tegelijk, vervalste gevechten geweigerd.

## Fase 7: veel skins (vraag van de eigenaar, 31 december 2026)
- [x] Van 8 naar 87 skins: hengels, boten, dobbers en bootsporen. Met munten te koop of te verdienen, alleen uiterlijk, server beslist over bezit.
- [x] Kleedkamer-scherm met groot voorbeeld, voortgang en kopen of dragen, met muis en touch.
- [x] Zelftest: kopen, dragen, uitdoen, verdienen door te vissen, varen met elke soort effect, drie spelers tegelijk, vervalste aanvragen geweigerd.
