# Versione 10 — UI, acqua riservata, cura sul campo

Estrarre in una nuova cartella e aprire card-game/project.godot con Godot 4.7. La cartella originale e le versioni precedenti sono conservate.

## Correzioni
- Barra HP: cornice Tiny Swords e riempimento disegnati in rettangoli separati. Il rosso rimane all'interno del bordo, a vita piena, parziale e vuota.
- Acqua: solo carte con movimento Volante, Anfibio o Barca possono entrare nella lane acquatica. Controllo applicato a giocatore, AI, anteprima, slot FRONT/BACK, spawn e spostamenti fra slot. Un tentativo non valido non consuma energia o carta. Strutture ancora vietate in acqua.
- Il catalogo attuale non contiene creature volanti, anfibie o barche: le truppe esistenti non vengono rinominate o rese acquatiche arbitrariamente. Per ora nella mappa Cascata si combatte sulle tre lane di terra. I tipi di movimento sono pronti per le future unità dedicate.
- Monaco e Sciamano curano dalla posizione sulla board: nessun cambio di camera, occultamento degli altri attori o riposizionamento. Animazione Heal del pack, effetto verde e indicazione degli HP sul destinatario che recupera effettivamente vita.
- Rimosso lo sbuffo/esplosione animato aggiunto sopra il fuoco del camino. Conservata la grafica del camino. Gli effetti sulle strutture danneggiate e alla loro distruzione restano distinti e invariati.
- Eliminata la porta sul fondo della taverna.
- Impatti sulle creature: Dust_01 originale del pack, piccolo e veloce, anche sui colpi letali. Nessun effetto su danno nullo; rimozione automatica. Danno, difesa e timing invariati.

## Nuova mappa
AUTUNNO è selezionabile insieme a Prateria e Cascata. Usa Tilemap_color4, Tree4 e Bushe4 del pack fornito: terreno più spento, alberi dorati animati e nuova vegetazione. Tutte le lane sono terrestri; coordinate, dimensioni e regole sono le stesse della Prateria.

## Analisi del pack
Le famiglie di truppe disponibili sono già rappresentate nel catalogo. Non ho trovato sprite di volanti, anfibi o barche nel Free Pack consegnato. Aggiungere una carta acquatica richiede quindi un asset dedicato coerente con il suo movimento.

Altri materiali presenti che si prestano a sviluppi successivi: animazioni Pawn con piccone e risorsa oro per una carta Minatore; animazioni con martello per un costruttore; pecore per fauna ambientale ai margini; altri tileset per varianti stagionali. Queste sono possibilità individuate, non nuove carte già introdotte. In questa versione il catalogo rimane di 47 carte e i mazzi di 30, conservando il bilanciamento precedente.

## Verifiche
Test dedicati v10, regressione combattimento e audit UI delle 47 carte: zero fallimenti. Verificati vincoli per entrambi i lati, i tre tipi di movimento con carte di prova, mancato consumo su azione illegale, assenza di ghost illegali, camera e posizioni ferme per tutta la cura, effetto sul curato, impatto e pulizia, nuova selezione Autunno e limiti interni delle barre HP. Controllati render reali.

Anteprima contiene scene preparate per i controlli, non partite naturali. Verifiche contiene log e script. I log possono riportare avvisi locali su cache/certificati, risorse alla chiusura e i timeout provocati intenzionalmente dalla regressione del combattimento.
