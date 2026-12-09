# Taverna — revisione 19

Progetto completo per Godot 4.7.2. Estrai il pacchetto, importa `card-game/project.godot` e avvia il gioco. Le versioni precedenti sono conservate.

## Correzioni visibili

- Nella scelta della mappa, la sedia è accostata al tavolo e il bordo del busto originale finisce sotto il piano. La posizione è verificata per tutti i quattro avversari. Quando compare il campo, il personaggio si sporge leggermente per guardarlo; le mani e la quantità reale di carte restano visibili.
- La lanterna vicina al camino poggia sul tavolo, con base e maniglia. Le altre lanterne sono appese a catene complete, con supporti collegati alle travi. Anche il mazzo dell'avversario appoggia sul feltro.
- L'avversario prepara la carta, allunga la mano e piazza direttamente sulla lane: la truppa compare durante il gesto, poi la mano torna indietro. Nessuna carta viene trascinata o fatta volare durante il piazzamento. La pesca conserva la propria animazione.

## Dadi

Prendi il tuo dado, indicato dalla luce e dall'anello dorato. Fai giri circolari attorno al punto in cui lo hai preso per accumulare carica; circa due giri raggiungono il massimo. Muovere il mouse in linea retta non carica il tiro. Il senso dei giri determina la curva; il gesto finale dà la direzione del lancio. Rilascia per tirare. Spazio esegue un lancio semplice; Esc annulla la presa.

Piccole scintille pixelate accompagnano la carica, con una scia breve durante il tiro. La fisica visiva usa inerzia, impulsi sul punto di contatto della forma, attrito e urti tra dadi. Le forme rimangono interamente sul tavolo e si fermano mostrando il risultato assegnato dalle regole. Una correzione finale continua assicura una faccia leggibile: questo è un sistema di presentazione, non una simulazione Jolt che decide il danno. La forza e la curva non alterano il risultato del combattimento.

## Materiali e illuminazione

Nuovo shader della taverna con venature e nodi del legno, rilievo, usura, patina metallica, pietra irregolare e trama del tessuto. Ogni materiale ha una propria ruvidità e risposta alla luce; il pavimento resta più opaco dei tavoli.

Il rendering usa materiali PBR, riflessi SSR e una sonda della stanza, luce indiretta SSIL, ombre morbide e luce locale da camino, lanterna e candele. Sono effetti del renderer Forward+ di Godot; le illustrazioni e le texture restano pixelate. Riferimenti: [renderer di Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [shader spaziali](https://docs.godotengine.org/en/4.6/tutorials/shaders/shader_reference/spatial_shader.html).

## Verifica e sorgenti

726 controlli superati. Risultati e prove ripetibili in `card-game/Verifiche`, inclusi i nuovi controlli sul tavolo vuoto, l'appoggio della lanterna, i giri circolari e il piazzamento diretto. Anteprime catturate dalla versione finale in `Anteprime`.

Modello Blender modificabile e script di costruzione in `SourceBlender`. In questa revisione i materiali sono costruiti nello shader, senza nuove immagini generate. Sono mantenuti gli atlas di personaggi e truppe della versione precedente.
