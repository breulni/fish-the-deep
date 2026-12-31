# Publicatiegids Fish the Deep

Voor de eigenaar. Je hoeft niet te kunnen programmeren. Volg de stappen van boven naar beneden.

## 0. Kort: alleen dit moet jij doen om te lanceren
De nieuwste versie staat al in je prive-game Fish the Deep.
1. **Op je gsm:** speel tien minuten, sluit af, open opnieuw. Munten, vissen en skins moeten er nog zijn. Zo niet: niet lanceren, meld het aan Claude.
2. **Max spelers** van 50 naar **8** (deel 1, stap 4).
3. **Titel, beschrijving, genre** plakken (deel 2), **icoon en thumbnail** toevoegen (deel 5). De plaatjes staan klaar in `assets/store`.
4. **Vragenlijst** invullen (deel 3).
5. **Openbaar** zetten (deel 1, stap 8). Welke leeftijden mee mogen, hangt af van je account (deel 1, "Wat Roblox van je account vraagt").

Producten voor Robux kunnen later: zolang een id 0 is, toont de winkel "Soon" en kan niemand iets kopen.

**Claude publiceert nooit.** Alles hieronder doe je zelf. Alle product-id's in `src/shared/config/Products.luau` staan op 0, tot jij ze invult. Zolang een id 0 is, is dat item niet met Robux te koop.

Roblox-regels nagekeken in de Creator Hub-documentatie (pagina's van 18 december 2026, gelezen op 30 december 2026). Waar "controleer in het dashboard" staat, kon het niet uit de documentatie worden bevestigd. Menunamen kunnen veranderen.

## 1. Volgorde van stappen

1. **Bouw het bestand.** Open PowerShell in de map `fish-the-deep` en typ:
   `rojo build -o FishTheDeep.rbxl`
   Lukt `rojo` niet: `& "$env:USERPROFILE\.rokit\bin\rojo.exe" build -o FishTheDeep.rbxl`
2. **Open** `FishTheDeep.rbxl` in Roblox Studio (dubbelklik). De wereld wordt door de code gebouwd, dus in de bewerkmodus lijkt de plaats bijna leeg. Druk op Play om te controleren.
3. **Publiceer naar een NIEUWE experience:** File > Publish to Roblox (As) > nieuwe experience maken. Kies **nooit** een bestaande experience van een andere game (Grow a Moon Farm, Last Train Through the Fog, Tiny Heroes): die zou je overschrijven. Nieuwe games zijn standaard privé.
4. **Instellingen** (Creator Dashboard, https://create.roblox.com/dashboard/creations, tenzij anders vermeld):
   - Publish settings > Game details: naam, beschrijving, genre (deel 2).
   - Max spelers per server: **8**. Te vinden bij de startplaats onder Configurations > Places (controleer in het dashboard).
   - Studio: File > Experience Settings > Security > **Enable Studio Access to API Services** aan, anders werkt opslaan niet in Studio. Let op: Studio gebruikt dan dezelfde opslag als de echte game. Zet het na het testen weer uit.
   - Apparaten: computer, telefoon en tablet aan. Console en VR uit (niet getest). Controleer in het dashboard waar deze keuze staat.
5. **Producten maken** (deel 4), id's invullen, opnieuw bouwen. Publiceer daarna **over je eigen Fish the Deep-experience** (File > Publish to Roblox As > Fish the Deep > de bestaande plaats overschrijven).
6. **Vragenlijst** invullen (deel 3).
7. **Privé testen** (deel 6). Vrienden uitnodigen kan met File > Invite early testers (maximaal 10, met leeftijdsregels).
8. **Openbaar maken** via Publish settings > Manage Audience > Manage access > Public.
9. **Private servers** aanzetten: Audience > Advanced Settings > Allow private servers > Requires Robux > **99**. Dit kan pas als de game openbaar is. Latere prijswijzigingen zeggen alle lopende abonnementen op.

### Wat Roblox van je account vraagt
- **Voor 16+ en trusted friends:** account in goede staat, minstens 2 dagen oud, leeftijdscontrole gedaan.
- **Voor jongere spelers (Roblox Kids 5-8 en Select 9-15), en dat is de doelgroep van deze game:** ook identiteitsverificatie, 2-stapsverificatie, de volledige vragenlijst met uitkomst Minimal, Mild of Moderate, en óf 2 maanden Roblox Plus/Premium óf een eenmalige, terug te betalen bijdrage van 1.000 Robux. Daarna beoordeelt Roblox de game: die is eerst alleen voor 16+, tot 100 unieke plays van "highly engaged" spelers binnen 60 dagen. De betaling is alleen jouw beslissing.
- Bronnen: https://create.roblox.com/docs/production/publishing/publish-games-and-places en https://create.roblox.com/docs/production/publishing/kids-and-select

## 2. Titel, beschrijving, genre

**Titel (maximaal 50 tekens):** `Fish the Deep`
Alternatieven: `Fish the Deep: Glowing Sea Creatures` of `Fish the Deep - Collect 60 Fish`

**Description** (kopiëren; als het dashboard zegt dat het te lang is, haal dan de regel over updates weg):

```
Cast into glowing deep water and catch creatures nobody has seen!

Fill your Fish Book with 60 original species across 5 zones, from the Sunny Shallows to the Crystal Abyss.

- Simple one-tap fishing with a skill-based reel game
- Rare catches and mutations: Albino, Golden, Crystal and Abyssal
- Sea monsters: sometimes the bite bites back. Leap aside and throw your harpoon!
- Better rods, bait, bags and boats, and 87 looks for your gear
- Dive deep, sail together (up to 4 on a boat) and show off your aquarium
- Quests, daily gifts, weather, server events and a weekly tournament
- Fully playable solo. Up to 8 players per server.

Fair play: catches are random and the odds are shown in the game. Optional Robux purchases include Lucky Bait (improves your odds), 2x fish value, a VIP title, an aquarium and cosmetic skins. Everything that helps you progress can also be earned for free.

We plan small updates every week and bigger ones every month.
```

Beloof geen update die je niet uitbrengt. Zet bij een update eventueel `[UPDATE]` in de titel, maar niet te vaak de naam wijzigen.

**Genre:** `Simulation`, subgenre `Incremental Simulator` (herhalen, verdienen, nieuwe mogelijkheden vrijspelen). Alternatief: `Adventure` > `Exploration`. Je kunt het genre maar **eens per 30 dagen** wijzigen.
Bron: https://create.roblox.com/docs/production/publishing/experience-genres

**Ondersteunde apparaten:** computer, telefoon, tablet (liggend scherm). **Max spelers:** 8. **Private server:** 99 Robux.

## 3. Vragenlijst (content maturity) en regels

Dashboard: Publish settings > Content ratings. Antwoord op basis van het heftigste dat een speler kan tegenkomen. Bij de eerste publicatie vraagt Roblox alleen of er leeftijdsbeperkte inhoud is. Antwoord **No**. Dat geeft "Content May Vary" (alleen 16+). **Vul daarna de volledige vragenlijst in**, anders bereik je jonge spelers niet. De exacte formulering en volgorde kunnen afwijken.

| Vraag / onderwerp | Antwoord | Waarom |
|---|---|---|
| Soort app | **Game** | |
| Age-restricted content | **No** | Niets daarvan in de game |
| Geweld | **Yes, mild en niet-realistisch.** Realistisch of hevig: **No** | De speler gooit harpoenen naar fantasie-zeemonsters. Geen bloed, geen verwondingen; het monster zinkt, de speler spoelt aan |
| Bloed, gore | **No** | Niet aanwezig |
| Angstaanjagende elementen | **Yes, scary, not often.** Horrifying: **No** | Fantasie-zeemonsters die uit het water rijzen en uitvallen, en een donkere kloof. Het monster kondigt zich aan, geen verwondingen |
| Seksualiteit, dating | **No** | |
| Gokken (speelbaar of afgebeeld) | **No** | Geen inzetten, geen casino. Betaalde willekeur valt hier niet onder |
| Taalgebruik, drugs/alcohol, grove humor | **No** | |
| Digitale aankopen | **Yes** | Developer products en passes |
| **Betaalde willekeurige items** (ook: iets dat de kansen verbetert) | **Yes** | Lucky Bait, gekocht met Robux, verandert de kansen van willekeurige vangsten |
| Spelers kunnen met elkaar communiceren | **Yes** | Standaard Roblox-chat |
| Blokkeren, melden, chatmoderatie | **Yes** | Ingebouwd in Roblox |
| Contact beperken tot uitgenodigde vrienden | **Yes** (als private servers aan staan) | |
| Locatie delen, extremisme, misdaadtechnieken en dergelijke | **No** | |
| Social hangout | **No** | Het draait om vissen. Gebruik het woord "hangout" niet in titel of beschrijving |
| Vrije creatie door spelers (tekenen, tekst) | **No** | Spelers maken geen tekst of afbeeldingen |
| Gevoelige onderwerpen | **No** | |
| Inhoud uit andere games, media delen, generatieve AI | **No** | Niet in de game (AI gebruikt bij het bouwen telt niet) |
| Social media-links | Niets instellen | De game heeft er geen |

De verwachte uitkomst is Minimal of Mild, maar Roblox bepaalt dat. Verandert een update een antwoord, dan moet je de vragenlijst opnieuw invullen.

### Regels voor betaalde willekeurige items
Nagekeken in https://create.roblox.com/docs/production/monetization/paid-random-items :
- Kansverbeteraars (zoals "lucky" items) tellen als betaalde willekeurige items.
- Het effect moet **vóór de aankoop met cijfers** uitgelegd zijn (Lucky Bait: +50% geluk op rare of beter, 2x mutatiekans).
- Kansen als percentages, samen 100% (of met een afrondingsnotitie), en **bijgewerkt terwijl het aas actief is**.
- Waar `PolicyService` zegt `ArePaidRandomItemsRestricted`, mag de speler ze niet kopen. De game verbergt producten met `random = true` voor hen. Het gratis aas blijft werken.
- Ruilen van gekochte items is niet van toepassing: de game heeft geen trading.

Controleer in de game zelf (deel 6) dat shop en boek dit echt zo tonen. Wordt een nieuwe Robux-aankoop ooit willekeurig of kansverbeterend, zet dan `random = true`.

Vragenlijst-bron: https://create.roblox.com/docs/production/promotion/content-ratings

## 4. Producten

Eerst moet de game gepubliceerd zijn. Daarna:
- **Developer product:** Monetization > Developer Products > Create developer product. Naam, beschrijving, prijs, afbeelding (maximaal 512x512, alles belangrijk binnen de cirkel).
- **Game pass:** Monetization > Passes > Create pass. Stel daarna de prijs in en zet de pas te koop (controleer in het dashboard).
- **Id kopiëren:** bij een product in de lijst; bij een pass via de drie puntjes > Copy Asset ID.
- **Id invullen:** open `src/shared/config/Products.luau`, zoek de `key` en vervang `id = 0` door het nummer (alleen cijfers, de komma laten staan). Een developer product-id bij een `product`, een pass-id bij een `pass`. Daarna opnieuw bouwen en publiceren (stap 5). Of geef de id's aan Claude om in te vullen.

De prijs in het dashboard moet gelijk zijn aan de tabel. Elk item hieronder komt in `Products.luau`, onder de key met dezelfde naam.

| Key | Naam | Type | Robux | Beschrijving (plakken) |
|---|---|---|---|---|
| LuckySmall | 10 Lucky Bait | developer product | 79 | 10 Lucky Bait: +50% luck on rare or better and 2x mutation chance while used. Also earnable with coins. |
| LuckyMedium | 30 Lucky Bait | developer product | 199 | 30 Lucky Bait: +50% luck on rare or better and 2x mutation chance while used. Also earnable with coins. |
| LuckyLarge | 90 Lucky Bait | developer product | 499 | 90 Lucky Bait: +50% luck on rare or better and 2x mutation chance while used. Also earnable with coins. |
| DoubleSell | 2x Fish Value | game pass | 299 | Your fish sell for twice as many coins. Permanent. Also buyable with 750,000 coins. |
| Vip | VIP Title and Gold Name | game pass | 399 | A VIP title and gold name. Looks only. Also buyable with 500,000 coins. |
| GrandAquarium | Grand Aquarium | developer product (eenmalig) | 499 | 8 extra aquarium spots and the Palace theme. Also buyable with 250,000 coins. |
| RodCoralCandy | Coral Candy Rod | developer product (eenmalig) | 199 | Rod skin. Looks only. Also buyable with 15,000 coins. |
| RodMoonSilver | Moon Silver Rod | developer product (eenmalig) | 299 | Rod skin. Looks only. Also buyable with 45,000 coins. |
| RodLavaVein | Lava Vein Rod | developer product (eenmalig) | 499 | Rod skin. Looks only. Also buyable with 120,000 coins. |
| RodStarlight | Starlight Rod | developer product (eenmalig) | 799 | Rod skin. Looks only. Also buyable with 300,000 coins. |
| BoatSunsetStripe | Sunset Stripe Boat | developer product (eenmalig) | 199 | Boat skin. Looks only. Also buyable with 20,000 coins. |
| BoatPirateNight | Pirate Night Boat | developer product (eenmalig) | 299 | Boat skin. Looks only. Also buyable with 60,000 coins. |
| BoatGlowWhale | Glow Whale Boat | developer product (eenmalig) | 499 | Boat skin. Looks only. Also buyable with 150,000 coins. |
| BoatRoyalPearl | Royal Pearl Boat | developer product (eenmalig) | 799 | Boat skin. Looks only. Also buyable with 350,000 coins. |
| (geen) | Private server | instelling (stap 9) | 99 per maand | Niet in Products.luau |

"Eenmalig" betekent: het is bij Roblox een developer product, maar de game verkoopt het maar één keer per speler. Laat "external sales / Listed" uit, zodat alles alleen in de game verkocht wordt.

## 5. Icoon en thumbnails

**Klaar om te uploaden** in `assets/store`, gemaakt van echte beelden uit de game: `icon.png` (Crown Wyrm), `icon-2.png` (Stormneck, om later te vergelijken), `thumb-1.jpg` en `thumb-2.jpg`. Monster en licht zijn voor de foto neergezet; de modellen zijn die uit de game. Opnieuw maken kan met `tools/store/compose.ps1`. De prompts hieronder zijn alleen nodig als je toch een getekend beeld wilt.

Maten (Creator Hub): **icoon** vierkant 512x512; **thumbnail** 16:9, liefst 1920x1080 (maximaal 10; voor de homepagina onder 3 MB). Zet niets belangrijks onderaan. Geen gruwelijke wezens. Controleer op een klein scherm of het icoon leesbaar blijft. Upload: Configurations > Places > startplaats > Icon / Thumbnails.
Bronnen: https://create.roblox.com/docs/production/publishing/experience-icons en https://create.roblox.com/docs/production/publishing/thumbnails

Prompts voor een beeldgenerator (de drie varianten uit THUMBNAIL.md):

1. `Cinematic realistic 3D game key art, stylised realism, natural proportions, moody volumetric light, wet surfaces, rich detail. A small fisher in a weathered wooden boat with a warm lantern on dark ocean water, pulling up a gigantic glowing fantasy deep-sea fish ten times their size, bursting out of the water with splashes. One clear focal point, high contrast, big bold text "SECRET FISH?!" at the top. 16:9, original characters, no logos, awe instead of fear.`
2. `Cinematic realistic 3D game key art, stylised realism, natural proportions, moody volumetric light, wet surfaces, rich detail. An enormous glowing purple fantasy fish with crystal fins in a dark underwater crystal cave, intense glow, high contrast, a tiny fisher for scale. Big bold text "1 IN 5000!" at the top. 16:9, original design, no logos.`
3. `Cinematic realistic 3D game key art, stylised realism, natural proportions, moody volumetric light, wet surfaces, rich detail. A small diver with a flashlight facing a row of mysterious glowing eyes in the deep sea, near-black blue background, cyan and violet bioluminescence. Big bold text "FISH THE DEEP!" at the top. 16:9, original characters, no logos, curious mood, not horror.`
- **Icoon:** `Cinematic realistic 3D game key art, stylised realism, natural proportions, moody volumetric light, wet surfaces, rich detail. Square. Close-up of one giant glowing deep-sea fish with a tiny fisher in a boat below, dark deep blue background, very high contrast, no text.`

Let op bij variant 2: 1 op 5.000 is de **Abyssal** mutatie (paars, alleen in de twee diepste zones). De vis moet dus paars zijn, anders klopt de tekst niet.

THUMBNAIL.md wil elke variant een week testen. Roblox kan ook 2 tot 5 thumbnails tegelijk actief houden en zelf verdelen ("thumbnail personalization"), met cijfers per afbeelding. Dat is het makkelijkst.

**Extra afbeeldingen uit de map `screenshots/`:** de sterkste zijn `05-aquarium`, `07-diepste-zone`, `09-kelp-forest`, `10-midnight-trench-diep` en `12-varen-bij-nacht`. Ze zijn 1452 pixels breed en tonen de knoppen; maak voor een scherpe thumbnail zelf een beeld op 1920x1080 zonder knoppen. Gebruik `06-winkel` liever niet als reclame. Alleen beelden die echt uit de game komen.

## 6. Checklists

### Vóór openbaar maken
- [ ] Game start zonder rode fouten (View > Output).
- [ ] **Opslaan:** verdien munten, vang een vis, verlaat de game, kom terug: alles is er nog. Wacht even tussen verlaten en terugkomen.
- [ ] API-instelling in Studio weer uit na het testen.
- [ ] **Testaankoop in Studio** van een product én een pass, na het invullen van de id's. Studio meldt dat het een testaankoop is (controleer die melding).
- [ ] **Eén echte aankoop** in de gepubliceerde privégame (kost echte Robux): item komt aan, en blijft na opnieuw joinen.
- [ ] Shop: uitleg +50% geluk staat vóór de koopknop; boek toont percentages, ook met Lucky Bait actief.
- [ ] **Telefoon:** werpen, inhalen, verkopen, boek, shop; knoppen niet onder de duimstick of Roblox-knoppen.
- [ ] Twee accounts samen: boot, vangstmelding in de chat.
- [ ] Vragenlijst ingevuld, titel, beschrijving, genre, icoon, thumbnails, 8 spelers.
- [ ] Data-verwijdering ingesteld (deel 7).
- [ ] Na openbaar maken: private server van 99 Robux aanzetten en controleren.
- [ ] Optioneel: badges (de game heeft er nu geen ingebouwd) en de toernooiranglijst controleren.

### Eerste dag
- [ ] Zelf spelen als nieuwe speler (of met een tweede account).
- [ ] Dashboard: foutmeldingen/logs van servers bekijken (Analytics; controleer in het dashboard).
- [ ] Aankopen komen aan; meldingen van spelers over verdwenen voortgang meteen onderzoeken.
- [ ] Niets groots wijzigen tenzij iets kapot is.

### Eerste week
Volg de cijfers uit [ANALYTICS.md](../ANALYTICS.md):
- [ ] Spelers tegelijk (CCU) en per dag (DAU).
- [ ] Retentie dag 1 (mediaan ongeveer 10%, sterk vanaf 15%) en dag 7.
- [ ] Sessieduur (doel 12 tot 25 minuten) en bounce (boven 50% betekent eerst de eerste minuut fixen).
- [ ] Welke shopitems verkopen; welke zones spelers bereiken.
- [ ] Dag 7, 14 en 30: beslis volgens de stopcriteria in ANALYTICS.md.

### Terugdraaien (als een update iets kapot maakt)
1. Dashboard > game > Configurations > Places > de plaats > **Version History** > **Restore** bij de laatste goede versie.
2. Terugzetten publiceert niet vanzelf: open de plaats in Studio en **publiceer** haar.
3. Configurations > Server management > **Restart Servers** (alleen verouderde servers, eventueel met uitstel).
4. Echt dringend en niet te repareren: zet de game via Manage Audience weer op niet-openbaar.

Spelersdata gaat hierbij niet terug. Draai niet terug naar een versie die nieuwere opslag niet begrijpt zonder dit eerst aan Claude te vragen.
Bronnen: https://create.roblox.com/docs/projects/version-history en https://create.roblox.com/docs/projects/update-games

## 7. Verzoeken tot verwijdering van gegevens (right to be forgotten)

Als een speler vraagt zijn account te wissen, stuurt Roblox je een bericht. Jij blijft verantwoordelijk en moet de gegevens binnen de termijn (de documentatie noemt controle binnen 30 dagen) verwijderen.

| Wat | Waar |
|---|---|
| Voortgang (munten, vissen, uitrusting, aankopen) | DataStore `PlayerData_v1`, sleutel `User_<userid>` |
| Wekelijkse toernooiscore | OrderedDataStore `Tournament_v1_<weeknummer>`, één per week, sleutel is de userid als tekst |

**Automatisch (aanbevolen):** Dashboard > game > Configurations > **Data stores manager** > tabblad **RTBF Deletion** > Create Template.
- Type *Standard Key*, data store `PlayerData_v1`, patroon `User_{UserId}` (scope `global`). `{UserId}` precies zo schrijven.
- Voor het toernooi: type *Ordered Key* per weekstore (`Tournament_v1_<weeknummer>`), sleutelpatroon `{UserId}`. Controleer of een vaste naam per week nodig is; dan moet je sjablonen bijwerken of de oude weken met de hand wissen (maximaal 100 sjablonen).

Kijk daarna bij elk RTBF-bericht of de gegevens echt weg zijn, ook die buiten de sjablonen vallen.
Bronnen: https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten en https://create.roblox.com/docs/production/publishing/RTBF-and-creators

## 8. 3D-modellen en eigendom

De modellen in de nieuwe stijl zijn gemaakt met de modelgenerator van Roblox Studio. Studio heeft ze daarbij **privé op jouw account** opgeslagen (Creator Dashboard > Development Items). Ze zijn niet openbaar en kosten niets.

- **Publiceer je op je eigen account:** niets doen.
- **Publiceer je onder een groep:** de groep heeft dan toestemming nodig voor die modellen. Studio vraagt daar bij het publiceren om; kies "Grant" of "Allow". Controleer daarna in de gepubliceerde privégame of alle vissen, boten en gebouwen zichtbaar zijn. Een onzichtbaar model betekent dat de toestemming ontbreekt.
- Verwijder of archiveer deze modellen niet, dan verdwijnen ze uit de game.
