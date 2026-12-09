# Taverna — revisione 18

Progetto completo per Godot 4.7.2. Estrai lo ZIP, importa `card-game/project.godot` e avvia il progetto. Il primo avvio importa le risorse.

## Novità

- Avversari seduti usando la loro illustrazione originale: il bordo del busto è allineato ai braccioli e coperto dal tavolo. Nessuna estensione illustrata del corpo sovrapposta.
- Ventuno abitanti diversi: diciotto clienti seduti a nove tavoli, un barista e due camerieri. Le identità non vengono ripetute; restano conversazioni, respiro e movimento dei camerieri.
- Recinzione del tavolo rimossa, passaggi aperti. Gradini e alzate orientati correttamente, corrimano e pianerottolo allineati; camino contenuto sotto la galleria e focolare annerito.
- Il dado del giocatore pulsa con una luce calda e un anello dorato. Trascinalo per sollevarlo e girarlo: movimenti ripetuti accumulano carica, indicata in percentuale. Rilascia per lanciarlo. Spazio esegue un lancio semplice; Esc annulla la presa.
- Gravità, attrito, urti, contatto con i vertici delle forme e contenimento del tavolo sostituiscono i rimbalzi sinusoidali. Una carica maggiore aumenta spinta, rotazione e durata del lancio.
- Il gesto influenza la traiettoria visiva. Il risultato del combattimento resta quello estratto dalle regole: la carica non aumenta il danno né altera la casualità del gioco.
- Piazzamento dell'avversario più lento, con preparazione, rilascio dalla mano, arco basso e recupero. La carta mantiene le dimensioni; la truppa compare quando arriva sul campo.

## Verifiche

692 controlli superati su combattimento, forme e numeri dei dadi, lancio caricato, input di attacco/difesa, eventi di pesca/piazzamento/danno, contatto delle unità con il terreno, ispezione delle carte e telecamere. Risultati e prove ripetibili in `card-game/Verifiche`.

Controllo visivo in gioco dei quattro avversari con una, cinque e sette carte, delle pose di pesca, del camino, della scala, del lancio caricato e del piazzamento. Le anteprime del pacchetto provengono dalla revisione finale.

La verifica automatica include anche attacchi artificialmente interrotti: il relativo avviso di timeout è previsto dalla prova. Gli avvisi locali su cartelle cache/certificati dipendono dall'ambiente di esecuzione delle verifiche.

## Sorgenti

I modelli Blender modificabili e gli script di costruzione sono in `SourceBlender`. La nuova illustrazione dei clienti è stata creata con lo strumento immagini integrato; le specifiche del prompt sono in `SourceBlender/asset-prompts-v18.md`. Pixel e ritagli del nuovo atlas non vengono ricampionati.

La versione precedente non è stata sovrascritta. Il pacchetto non contiene cache di Godot né le varianti scartate del corpo dell'avversario.
