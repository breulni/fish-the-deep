# Werkafspraken voor de beeldronde (agents)

Lees eerst CLAUDE.md, docs/STYLE.md en docs/ARCHITECTURE.md (Wereld, Schermindeling). STYLE.md is de opdracht: het moet er indrukwekkend uitzien, niet kinderlijk. Je mag bestaande vormgeving helemaal vervangen; spelregels, tags, attributen, namen van functies en posities waar de server op rekent blijven gelijk.

**Studio.** Er is een venster: het venster FishTheDeep-dev.rbxl (gebouwd met Rojo), studio_id `eca6d880-656f-45e1-a3c8-b6266fa227a7`. Iedereen werkt er tegelijk in, in de Edit-modus.
- Start nooit een playtest en roep nooit iets aan dat de place opslaat, sluit of publiceert. Andere vensters blijven dicht: die zijn van een andere game.
- Raak alleen je eigen spullen aan: modellen waarvan de naam met jouw voorvoegsel begint, `workspace.Preview.<jouw zone>`, `ServerStorage.Preview_<jouw poort>` en het terrein van je eigen zone. Nooit `Terrain:Clear()`. Zet de belichting alleen via de optie `look` van de preview.
- Toont een opname de belichting of het scherm van een collega, wacht dan even en maak hem opnieuw. Zet je eigen look in dezelfde beurt vlak voor de opname.
- Bekijk alles met `screen_capture` (Edit, met camera_position en look_at_position): vanaf ooghoogte bij de aankomst, bij de markt en vanaf het water. Kijk kritisch en verbeter meer dan een keer.
- Zware bouwstappen: elke paar honderd parts `task.wait()`.

**Modellen.** `generate_mesh` met `async = true` en segmentation "none", meerdere tegelijk; daarna `wait_job_finished`. Ze verschijnen in workspace. Zet ze meteen op een vrije plek boven je eigen zone, bekijk ze, bewaar ze met `tools/studio/export.luau` (uitleg bovenin het bestand) en ruim ze op in workspace. Texturen laden pas na enkele seconden. Mislukt een model of is er een limiet: meld het, wacht en ga verder met iets anders.
`src/server/assets/Common.rbxm` heeft FisherHut en Rowboat; die mag je gebruiken, niet wijzigen. Gebruik geen modellen uit de Creator Store.

**Code.** Werk alleen in je eigen worktree en in de bestanden van je opdracht. In elke Bash-aanroep: `export PATH=$PATH:~/.rokit/bin`. Server: `lune run tools/serve <jouw poort>` als achtergrondtaak; preview: zie bovenin tools/studio/preview.luau. Stop aan het eind alleen je eigen server, via het taak-id. Nooit `git stash`, nooit processen op naam stoppen.
Klaar betekent: `lune run tools/test` slaagt, `selene src` geeft 0 fouten, `stylua --check src` is schoon, alles gecommit op je eigen branch met een korte Engelse boodschap (laatste regel `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`). Niet pushen, niet mergen.

**Verslag** (kort): wat je maakte, keuzes, wat nog niet mooi is, aantal parts, lampen en driehoeken, en de camerastanden van je drie mooiste beelden.
