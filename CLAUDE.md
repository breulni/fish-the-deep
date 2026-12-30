# Fish the Deep — regels voor Claude Code

## Project
Roblox verzamel-simulator in een lichtgevende diepzee. Spelers vissen solo of samen, verkopen vangsten, kopen betere hengels, aas en boten, ontgrendelen steeds diepere zones en vullen een verzamelboek met zeldzame vissen en mutaties. Internationale game, alle teksten in de game in het Engels. Documentatie en logboek in het Nederlands.

Lees bij elke sessie eerst GAME.md (ontwerp en balans), TASKS.md (taken in volgorde) en LOG.md (wat er al gebeurde).

Dit is de vierde game van de studio. Grow a Moon Farm, Last Train Through the Fog en Tiny Heroes, Big Waves lopen parallel in eigen repo's en eigen Studio-places. Raak die repo's en places nooit aan vanuit deze sessie.

## Zelfstandig doorwerken, eigenaar is niet aanwezig
De eigenaar zit niet voor zijn pc. Werk daarom volledig zelfstandig door alle fases heen tot de game lanceerbaar is.
- Stop niet voor een playtest door de eigenaar en wacht niet op goedkeuring, antwoorden of keuzes.
- Test alles zelf: unittests voor serverlogica, playtests via Roblox Studio MCP met muisbesturing en touch-emulatie, en multiplayer-scenario's waar relevant.
- Los fouten zelf op en hertest tot de output schoon is en de functie aantoonbaar werkt.
- Keuzes die niet in GAME.md staan maak je zelf. Kies de eenvoudigste optie die past bij het ontwerp, de balans en de harde regels hieronder, en noteer de keuze en reden in LOG.md in dezelfde commit als het werk.
- Merge een fase naar main zodra je eigen tests en playtest geslaagd zijn. Wacht niet op akkoord van de eigenaar.
- Stop alleen als je echt vastloopt op iets dat alleen de eigenaar kan oplossen, zoals een login, betaling, ontbrekende toestemming of een accountinstelling. Noteer dan in LOG.md exact wat er nodig is, commit en push al het werk dat wel af is, en ga door met taken die niet geblokkeerd zijn als die er zijn.

## Modelkeuze (Muse delegeert, jij voert uit)
Muse bepaalt per taak welk model en welke effort nodig zijn en schrijft dat in TASKS.md bij de taak, bijvoorbeeld [model: sonnet, effort: low]. Volg die aanduiding:
- Standaardmodus is opusplan: Opus plant, Sonnet bouwt.
- Zware taken (architectuur, vangst- en zeldzaamheidslogica op de server, co-op state, opslag, hardnekkige bugs): Opus 5.6, effort medium of high.
- Routinetaken (vissen en zones toevoegen, UI, geluid, kleine fixes): Sonnet 5.6, effort low of medium.
- Staat er geen aanduiding bij een taak, gebruik dan opusplan met effort medium.
- Werk in korte sessies per taak. Begin elke sessie met CLAUDE.md, GAME.md, TASKS.md en LOG.md lezen in plaats van een lange oude sessie voort te zetten; dat spaart limiet.
- Loop je vast op een taak met Sonnet, escaleer dan naar Opus voor die taak en noteer dat in LOG.md.

## Werkwijze
- Sprintmodus, geen dagindeling. Werk TASKS.md af van boven naar beneden, fase per fase, tot de game lanceerbaar is.
- Gebruik de Roblox Studio MCP-server om de open place te lezen, scripts te schrijven en playtests te starten.
- Code leeft als bestanden in src/ en synct via Rojo naar Studio. De wereld en modellen bouw je in Studio via MCP.
- Commit na elke afgeronde taak met een korte Engelse commitboodschap. Werk per fase op een eigen fase-branch, bijvoorbeeld fase-1-vissen, nooit rechtstreeks op main tijdens het bouwen.
- Push naar GitHub na elke afgeronde fase, zodat Muse de voortgang, LOG.md en je keuzes kan meelezen en het dashboard kan bijwerken.
- Main blijft altijd de versie die speelt zonder errors. Een fase-branch gaat naar main zodra je eigen unittests, MCP-playtest met muis en touch en relevante multiplayer-tests geslaagd zijn.
- Vink de taak af in TASKS.md en schrijf in LOG.md wat je deed, wat er stuk ging, welke keuzes je maakte, wat je testte, wat je niet kon testen en wat je leerde. Keuzes en aannames horen in dezelfde commit als het werk waar ze bij horen.
- Publiceer nooit naar de live game. Werk in de test-place. Publiceren doet de eigenaar zelf.

## Definitie van klaar
Een taak is pas klaar als:
1. De playtest in Studio start zonder errors in de output.
2. De serverlogica unittests heeft die slagen, inclusief randgevallen.
3. De functie werkt op pc én met mobiele besturing (touch-knoppen waar nodig).
4. De functie werkt met meerdere spelers tegelijk waar dat relevant is: samen vissen, een gedeeld event, joinen en vertrekken tijdens een vangst, op dezelfde boot staan en een zone verlaten terwijl anderen blijven.
5. Er geen manier is voor de client om munten, vissen, zeldzaamheid, mutaties, gewicht, vangstkansen, quests, aankopen of opslag te vervalsen. Probeer in gedachten wat een cheater zou sturen en zorg dat de server het afwijst.
6. De wijziging gecommit is en LOG.md bijgewerkt.

## Harde regels
- De server is altijd de baas: of er beet is, welke vis, zeldzaamheid, mutatie, gewicht, verkoopprijs, ervaring, questvoortgang, events en opslag worden alleen op de server beslist. De client stuurt alleen intenties ("werp hier", "haal in", "verkoop deze vis"), nooit bedragen of uitkomsten.
- Opslag via DataStore met sessie-locking (ProfileStore of gelijkwaardig). Nooit opslaan zonder lock. Bewaar munten, niveau, hengels, aas, boten, inventaris, verzamelboek, aquarium, quests, dagelijkse beloning en statistieken.
- Geen pay-to-win. Alles wat te koop is, is ook gratis haalbaar, alleen trager. Betaald geluksaas heeft een gratis tegenhanger met hetzelfde maximum, kansen en effecten zijn zichtbaar in de game, en geen enkele vis of zone is alleen met Robux bereikbaar.
- Solo moet volledig speelbaar zijn. Samen spelen geeft gezelligheid, gedeelde events en kleine groepsbonussen, maar geen verplichte groep en geen solo-straf.
- Sessies van minstens 10 minuten moeten natuurlijk ontstaan uit doelen zoals een quest, een nieuwe zone of een zeldzame vangst najagen. Forceer spelers nooit met timers die alleen wachten belonen.
- Geen bestaande franchises, personages of logo's. Alle vissen, zones en namen origineel. Geen kopie van Fisch of een andere bestaande visgame: eigen diepzee-biotoop, eigen soorten, eigen UI en eigen voortgang.
- Geen wachtwoorden, sleutels of tokens in de repo.
- Kleine, leesbare modules. Eén systeem per bestand. Namen in het Engels, commentaar alleen waar het waarom niet uit de code blijkt.
- Bij twijfel over ontwerp of balans: volg GAME.md. Staat het er niet in, kies de simpelste optie en noteer de keuze in LOG.md.

## Subagents en parallel werken
Je mag en moet subagents ruim inzetten om sneller te werken. De eigenaar wil tempo, zeker tijdens de dubbele-usage-periode tot 4 januari 2027, en heeft expliciet gevraagd om meer subagents.
- Taken in TASKS.md met [parallel] delegeer je aan subagents die tegelijk werken, elk op een eigen branch of worktree, zodat ze elkaar niet overschrijven.
- Gebruik subagents ook voor onderzoek, code-review en het schrijven van tests terwijl jij doorbouwt aan de hoofdtaak.
- Geef elke subagent een afgebakende taak met een duidelijke definitie van klaar, het model en de effort uit TASKS.md, en de relevante regels uit dit bestand, inclusief zelfstandig doorwerken zonder op de eigenaar te wachten.
- Jij blijft verantwoordelijk voor het geheel: voeg het werk samen, draai de playtest, los conflicten op en commit pas als alles samen werkt zonder errors.
- Rapporteer in LOG.md welke subagents je hebt ingezet, waarvoor, en wat het opleverde.
- Zet geen subagents in op dezelfde bestanden tegelijk. Splits het werk op bestanden of systemen, niet op dezelfde code.
