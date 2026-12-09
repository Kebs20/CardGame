# Taverna — revisione 21

Progetto completo per Godot 4.7.2. Estrai il pacchetto, importa `card-game/project.godot` e avvia il gioco. Include taverna, avversari, animazioni, 68 carte, font DungeonFont, suoni e sorgenti Blender delle revisioni precedenti.

## Dado in mano e inerzia

Prendi il dado illuminato e descrivi cerchi con il mouse attorno al punto della presa. Il dado ruota più energicamente, con un asse inclinato che rende visibile il cambio delle facce. Quando fermi il mouse continua a girare: lo slancio diminuisce gradualmente, con circa metà della velocità persa ogni 0,66 secondi. La risposta resta coerente anche con frequenze di aggiornamento diverse.

Circa due cerchi raggiungono la carica massima. La carica aumenta la forza del tiro; il senso dei cerchi determina la breve curva in aria; il gesto finale determina la direzione. Rilascia per lanciare, Spazio per un tiro semplice, Esc per annullare la presa. Parte della rotazione conservata viene trasferita al corpo fisico, senza cambiare la posa al rilascio. I suoni del pack accompagnano presa, giri, lancio e urti.

Il risultato continua a dipendere dalla faccia su cui il corpo Jolt si ferma naturalmente. Nessuna rotazione finale forza una cifra. I dadi sono 1d1 (0/1), 1d2, 1d4, 1d6, 1d8 e 1d10; sul d4 si legge la faccia frontale. Sono ammessi un dado di attacco e uno di difesa. Restano la simulazione a 240 Hz, i rimbalzi, la protezione dei bordi e la pausa per leggere il risultato. La superficie di collisione segue più precisamente i rilievi del campo.

## Spell pixel art

Tutte le 11 spell hanno effetti del pack fornito, a risoluzione originale, senza filtri sfocati. Gli effetti sono riprodotti una sola volta a 15 fotogrammi al secondo, secondo le indicazioni dell'autore, e si dissolvono al termine dell'animazione. Una luce breve e contenuta li lega al campo.

| Carta | Effetto |
|---|---|
| Acid Splash | Schizzo acido verde sul nemico |
| Spore Cloud | Nubi velenose sui nemici nella lane e nelle lane adiacenti |
| Raise Dead | Portale verde di rinascita sul lato dell'eroe |
| Wither | Teschio e fumo violaceo sul bersaglio |
| Soul Drain | Assorbimento viola sul nemico e cuore di cura sul proprio lato |
| Fireball | Esplosione su entrambi i lati, coerente con il danno ai due eroi |
| Battle Fury | Spada e simbolo di potenziamento sull'alleato |
| Wild Growth | Scintille verdi sull'alleato |
| Crystal Surge | Impulso luminoso di energia sul proprio lato |
| Crystal Bolt | Fulmine sul nemico |
| Crystal Insight | Scintille azzurre di conoscenza sul proprio lato |

Gli effetti funzionano anche per l'avversario. Cure, energia, pesca e rinascita restano visibili senza creature alleate sul campo. Le azioni verso un eroe illuminano anche il suo pannello. Le spell rifiutate per turno, energia o bersaglio non producono effetti. Danni, costi, durata dei bonus, pesca e regole restano invariati; la presentazione non usa il generatore dei dadi.

## Contenuto e verifiche

992 controlli superati: inerzia a 30/60/144 fps, giri in entrambe le direzioni, conservazione della posa al lancio, lanci fisici delle sei forme, lettura reale delle facce, tutti gli effetti spell per entrambi i lati, bersagli multipli, colpi letali, rifiuti e pulizia delle animazioni. Inclusi anche i controlli su combattimento completo, carte, audio, mani, appoggio delle unità, avversari e telecamere. I test e i risultati sono in `card-game/Verifiche`.

Le anteprime sono catture di questa versione nel motore. I 191 fotogrammi dei 13 atlanti selezionati sono stati confrontati pixel per pixel con i PNG originali del pack. Le forme Blender modificabili sono in `SourceBlender`; l'importazione degli effetti è riproducibile con il sorgente in `SourceAssets` e lo ZIP originale fornito dall'utente.

## Crediti degli effetti

**Super Pixel Effects Gigapack (Free Version) v2.9.0 — Will Tice / unTied Games.**

Gli asset sono inclusi come parte di questo gioco. La licenza e i crediti originali sono conservati in `Game/Effects/PixelSpells`. Non redistribuire questa cartella come un pack di asset autonomo. Gli atlanti selezionati sono copie inalterate dei file forniti.
