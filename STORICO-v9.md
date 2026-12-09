# Versione 9 — acqua continua e nuova taverna

Estrarre lo ZIP in una cartella nuova e aprire card-game/project.godot con Godot 4.7. Progetto completo. Originale dell'utente e consegne precedenti conservati.

## Acqua e cascata
- Una lane esterna interamente acquatica, dal lato nemico al lato giocatore fino al bordo. Nessuna piattaforma di sassi o striscia di terra esterna.
- Superficie e cascata seguono lo stesso contorno ritagliato della mappa. Il labbro curvo si sovrappone alla superficie alla stessa quota e prosegue nella caduta: raccordo verificato geometricamente a sinistra e a destra.
- Acqua calma sopra, strisce animate in caduta e spruzzi Tiny Swords alla base. Texture delle rocce conservata alla stessa densità anche sul bordo suddiviso.
- Rimosso l'alone d'acqua sotto il resto del prato; rimossi alberi, cespugli e relative ombre dal lato acquatico.
- Tavolo abbassato sotto il diorama, così la caduta e lo spessore del terreno sono visibili.
- Nessuna nuova regola per unità anfibie. Restano le regole esistenti della lane acquatica e il divieto delle strutture in acqua.

## Taverna
- Eliminati i Pawn di Tiny Swords usati come clienti. Sei disegni civili originali: barista, cameriera e quattro avventori, riutilizzati in una popolazione di dieci persone.
- Piccoli movimenti del busto, oscillazioni e spostamento della cameriera; non sono nuove animazioni a fotogrammi di conversazione o dialoghi sonori.
- Sala più profonda: parete di fondo arretrata, colonne su piani diversi, bancone a L, mensole di bottiglie e botti, tavoli laterali e arretrati, camino, porta e insegna del boccale.
- Arredi e figure separati nello spazio della scena; la stanza non è un'immagine fissa. La grafica dell'avversaria centrale è conservata.
- Legno e intonaco a pochi colori, ombre di contatto, contrasto fra facce degli arredi e calore vicino al camino. Nuove immagini di arredi e personaggi con pixel semplificati in rendering.

## Lavoro precedente incluso
Strutture ingrandite e arretrate rispetto alle truppe, Castello su due lane con 5 HP condivisi e aura +1 HP, Assedio 1, fuoco a vita bassa ed esplosioni. Santuario senza cura periodica: crea uno Sciamano alla distruzione, da pagare normalmente.

Healer BACK: cura senza attacco; FRONT con 0 ATK: nessuna animazione offensiva. Cinematica con healer e destinatario separati, effetto sul curato e HP recuperati visibili. Testi UI adattati, nuvole con dissolvenza anticipata.

Energia base 1, 2, 3… per round, senza accumulo di quella avanzata; bonus delle carte conservati. Catalogo di 47 carte e mazzi di 30. Bilanciamento dettagliato in Bilanciamento-v8.csv e nello storico precedente: serve ancora prova in partite reali per valutarne l'equilibrio competitivo.

## Verifica
Cinque suite, tutte con zero fallimenti: scena v9, combattimento, presentazione, UI delle 47 carte e geometria della mappa sui due lati. Controllati render reali e corretti raccordi, ombre residue e bordo sotto la cascata.

Anteprima contiene catture di scene preparate per verifica, non partite naturali: energia, mani e truppe sono impostate per mostrare le funzioni. I log mantengono gli avvisi locali su cache/certificati e risorse alla chiusura; i timeout provocati dal test combat sono intenzionali.

## Asset nuovi
Creati con lo strumento imagegen integrato e salvati nel progetto:
- Game/Tavern/InnAssets/civilians.png
- Game/Tavern/InnAssets/inn_props.png
I prompt usati sono in Game/Tavern/InnAssets/PROMPTS.md. Nessuna chiamata di generazione avviene durante il gioco. Gli effetti di cura, fuoco e schiuma restano quelli del pack Tiny Swords fornito dall'utente.
