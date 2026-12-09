# Card Game — Taverna e lancio manuale v16

Progetto completo per Godot 4.7. Apri `card-game/project.godot`, attendi l'importazione e premi F5. Non occorre sovrascrivere il progetto precedente.

## Come lanciare

Durante il combattimento, il gioco aspetta il lancio del tuo dado:

1. Premi il pulsante sinistro sul dado indicato come **TU**.
2. Tieni premuto e muovi il mouse per sollevarlo, spostarlo e girarlo.
3. Rilascia per lanciarlo sul campo.

Tiri il dado di attacco quando attacchi, quello di difesa quando difendi. L'altro viene lanciato dall'avversario. SPAZIO è l'alternativa da tastiera; ESC annulla la presa e rimette il dado sul campo, senza cambiare il risultato. Uscire dalla finestra annulla soltanto la presa.

Il gesto modifica movimento e punto di arrivo, non il risultato casuale. Non si possono ottenere nuovi risultati annullando la presa. Il danno viene assegnato solo dopo il lancio e la pausa di lettura. Le traiettorie sono contenute entro il campo: restano al massimo due dadi e le forme d1, d2, d4, d6, d8, d10 della versione precedente.

## Taverna

- Pianta allargata e allungata del 35%. Tavoli degli avventori portati a un'altezza di circa 2,5 unità dal pavimento, confrontabile con il tavolo principale, con sedie e personaggi ridimensionati insieme.
- Tre tavoli per gli avventori: due nella sala e uno nella zona del camino. Eliminati il tavolo e i due avventori dietro il bancone. Alle spalle del barista restano scaffali, botti e spazio di servizio; nessuna porta.
- Percorsi separati per sala, servizio al bancone e scala verso il soppalco.
- Avversario posizionato tramite un punto di riferimento esportato insieme alla sua sedia da Blender.
- Carte tra corpo e dita: un livello delle mani copre la parte inferiore dei dorsi, anche durante la pesca. Il conteggio continua a corrispondere alla mano reale.
- Legno più caldo e differenziato, venature a pixel, illuminazione dinamica con ombre, occlusione ambientale, riflessi sui materiali e bagliore delle lanterne. Si tratta dell'illuminazione raster di Godot, non di ray tracing RTX.

## Sprite

Seconda pulizia mirata delle sagome estratte dalle GIF: rimossi 385 pixel esterni residui, tra frammenti scuri isolati e prolungamenti del bordo della pergamena. Protetti piedi e frammenti colorati delle animazioni. Confrontate 44 immagini: dimensioni e tutti i pixel ancora visibili sono identici agli originali della v15; nessun ricampionamento.

## Verifiche

- 132 controlli di combattimento.
- 210 controlli della presentazione dei dadi.
- 85 controlli del lancio manuale: tutte le forme in attacco e difesa, presa, rotazione, annullamento, continuità del rilascio, vertici entro il campo e risultato invariato.
- 68 controlli di piedi, ombre, conteggio delle carte e pescate.
- 11 controlli d'integrazione: attesa del gesto, assegnazione del danno, annullamento al cambio fase, ancoraggio alla sedia e gruppi di avventori.

Totale: **506 controlli superati**, oltre al confronto dei pixel e all'ispezione delle scene renderizzate. Le verifiche automatiche senza finestra mantengono il lancio automatico per poter completare i test; nel gioco aperto il lancio manuale è attivo per impostazione predefinita.

Il pacchetto include `SourceBlender` con i modelli modificabili, `Anteprime` con le catture dal gioco e `Verifiche` con prove e risultati. Le texture e gli asset rimangono modificabili nel progetto. Bilanciamento, coordinate delle lane, mazzi e regole del combattimento non sono stati cambiati.
