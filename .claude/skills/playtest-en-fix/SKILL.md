# Playtest en fix

Gebruik dit recept na elke taak en bij elke bugmelding. De eigenaar zit niet voor zijn pc: test zelf, wacht niet op goedkeuring.

1. Start een playtest in Studio via MCP.
2. Lees de output. Noteer elke error en warning met script en regelnummer.
3. Los errors één voor één op, kleinste fix eerst. Geen grote herschrijvingen om één error te fixen.
4. Test opnieuw tot de output schoon is.
5. Controleer de functie met muisbesturing en met touch-besturing of touch-emulatie.
6. Controleer met meerdere spelers tegelijk waar relevant: samen vissen, gedeeld event, joinen en vertrekken midden in een vangst, op een varende co-op boot stappen en eraf vallen, een zone verlaten terwijl anderen blijven.
7. Test randgevallen: werpen zonder water onder je, inhalen zonder beet, verkopen met lege rugzak, volle rugzak bij een zeldzame vangst, zone ontgrendelen zonder genoeg munten of niveau, quest twee keer inleveren, aankoop twee keer inleveren.
8. Controleer dat de client niets kan vervalsen: probeer in gedachten wat een cheater zou sturen voor vangst, zeldzaamheid, mutatie, gewicht, verkoopprijs, quests, toernooi en upgrades, en zorg dat de server het afwijst.
9. Commit, vink de taak af in TASKS.md, schrijf in LOG.md wat er stuk was, wat er getest is, wat niet getest kon worden en hoe het opgelost is.
