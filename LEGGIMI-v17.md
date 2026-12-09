# Card Game — Taverna e avversari v17

Progetto completo per **Godot 4.7.2**. Estrai lo ZIP in una nuova cartella, apri `card-game/project.godot`, attendi l'importazione degli asset e premi F5. Conserva la versione precedente in una cartella separata.

## Taverna

La sala è stata ridisposta su un unico pavimento, con una zona riservata al tavolo di gioco, sei tavoli per gli avventori e passaggi tra le sedute. Il bancone ha un'area di servizio alle spalle; la scala e il soppalco occupano una zona separata dai tavoli.

Ci sono dodici avventori seduti, un barista e due camerieri, oltre all'avversario della partita. I gruppi hanno movimenti alternati per conversazione e gesti; i camerieri seguono percorsi nella sala. Sedute, tavoli e personaggi sono stati riposizionati insieme. Legno, luci calde e ombre mantengono la resa a pixel della scena.

## Avversario

Le pose dei quattro avversari sono state separate e riallineate in celle con margine trasparente. Corpo, carte e dita condividono gli stessi riferimenti, e l'apertura delle braccia si adatta al numero di carte visibili. L'avversario mostra soltanto i dorsi e il conteggio pubblico della sua mano.

- **Pesca:** prende una carta dal mazzo e la porta alla mano. Le pescate consecutive sono presentate in ordine; una carta scartata perché la mano è piena non compare nella mano.
- **Piazzamento:** accompagna la carta verso il campo. Una nuova unità appare all'arrivo della carta, prima della sua presentazione; le unità già presenti conservano la propria posizione.
- **Danno:** reagisce quando l'Hero perde vita e torna alla posa normale. La cura e i danni pari a zero non attivano la reazione.

## Dadi e consultazione delle carte

Il lancio manuale della versione precedente è mantenuto. Premi sul dado indicato come **TU**, tieni premuto e muovi il mouse per girarlo, poi rilascia per lanciarlo. SPAZIO permette il lancio da tastiera; ESC annulla la presa. Il movimento modifica la traiettoria, senza cambiare il risultato casuale già determinato. Il danno viene applicato dopo il lancio e la pausa di lettura.

Clicca su un'unità già piazzata per leggere la sua carta. Lane, FRONT/BACK, slot Structure, mazzi e regole del combattimento restano quelli della versione precedente.

## Contenuto del pacchetto

- `card-game`: progetto Godot, asset, shader e sorgenti.
- `SourceBlender`: modelli modificabili della taverna e dei dadi, insieme agli script di preparazione disponibili.
- `card-game/Verifiche`: prove di combattimento, dadi, integrazione, appoggio delle unità ed eventi dell'avversario. `v17-results.json` riporta gli esiti effettivamente letti dai log selezionati durante il confezionamento.
- `Anteprime`, quando presente: soltanto le immagini o animazioni finali indicate per questa revisione.

Le cache di Godot, le catture intermedie e i log di tentativi precedenti sono esclusi. L'illuminazione usa il rendering di Godot con ombre e shader a pixel.
