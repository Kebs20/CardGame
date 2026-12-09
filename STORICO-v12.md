# Versione 12 — Concordia e Selvaggi

Progetto Godot completo, basato sulla v11. Estrarre in una nuova cartella e aprire card-game/project.godot con Godot 4.7. Il progetto originale e gli ZIP precedenti non sono stati sovrascritti.

## Novità
- 19 nuove unità estratte dalle GIF fornite. La GIF temporanea duplicava YioUL8.gif pixel per pixel: esclusa, come confermato. Le fazioni seguono l'ordine delle 19 unità uniche.
- Umani diventa Concordia; Mostri diventa Selvaggi. Nomi aggiornati sulle carte, sull'HUD, sulla ruota iniziale e nei messaggi delle fasi. Gli identificatori interni restano compatibili con le risorse precedenti.
- Catalogo di 68 carte. Due mazzi da 30 includono tutte le nuove unità; le vecchie carte restano nel catalogo. Due Rogue e due Cinghiali Alati rimangono nei rispettivi mazzi.
- Ruoli differenziati: veleno, indebolimento temporaneo, bonus di attacco, rigenerazione personale limitata alla vita massima, danno alle strutture, attacco rapido e unità robuste ma lente.
- Volanti e anfibi possono occupare l'acqua; le unità terrestri restano escluse. Supporto mantiene le regole esistenti: da BACK protetto, gli attaccanti a distanza scelgono un nemico casuale; da soli o in FRONT combattono nella propria lane.
- Animazioni sincronizzate con un solo evento di danno per attacco. Proiettili originali separati per magia, fiamma, tridente, bomba, frombola e arma del Duellante. Suoni del progetto selezionati per arma/materiale, con volumi moderati. Le creature non ricevono un suono metallico di spada.
- Dimensioni regolate per corpo: piccoli combattenti, volanti sollevati e unità pesanti più grandi. Ombra di contatto comune, senza l'ombra e la pergamena incorporate nelle GIF.
- Titoli e parole chiave si adattano allo spazio delle carte; verificati insieme alle descrizioni.

## Pixel e animazioni
Nessun ridimensionamento o ridisegno dei pixel sorgenti. Estrazione tramite ritaglio, trasparenza e spostamenti interi in celle 320×320; il padding trasparente non modifica la risoluzione dell'illustrazione. Verificata la corrispondenza RGB di ogni pixel visibile con il frame originale. Ogni frame dura 100 ms. Le ripetizioni della GIF sono ridotte a un ciclo quando possibile; per l'Ogre viene selezionata una sequenza d'attacco e compensato lo spostamento orizzontale della dimostrazione. Frame, coordinate e tempi sono documentati nei file extraction.json accanto agli sprite.

## Bilanciamento iniziale
Energia, timing, combattimento e regole delle strutture mantengono il sistema precedente. I mazzi hanno costo medio 2,53 (Concordia) e 2,67 (Selvaggi). Le carte pesanti costano 5–6; i velenosi hanno statistiche basse e il veleno dura un numero finito di round. Questo è un bilanciamento iniziale da rifinire con partite complete, non una garanzia di equilibrio competitivo.

L'attacco rapido anticipa le truppe normali nel proprio combattimento, senza aggiungere un attacco nel turno avversario. Le descrizioni del veleno si riferiscono alla prima creatura nemica della lane. La rigenerazione del Maestro cura soltanto sé stesso. Il Fabbro può potenziare sé stesso quando è l'unica creatura nella lane.

## Lingue e multiplayer
Questa versione mantiene l'italiano per le nuove carte e le fazioni, come concordato. Inglese principale e selezione della lingua saranno un intervento successivo; alcuni termini preesistenti sono ancora in inglese. Il multiplayer 1 contro 1 è fattibile ma non incluso: occorreranno autorità sulle regole, sincronizzazione degli eventi casuali e dei timing, gestione delle disconnessioni e lobby.

## Verifiche
Zero controlli falliti su: catalogo/fazioni/mazzi, 19 animazioni e singolo impatto, durata dei frame, ritorno all'idle, effetti e scadenze, limiti di cura, proiettili verso creature e Hero, restrizioni dell'acqua, regressione del combattimento, testi e pannelli delle 68 carte. Controllo visivo di tutte le unità sul campo e delle nuove carte. Anteprime reali in Anteprima; log e verifiche in Verifiche. Gli avvisi di cache/certificati sono dell'ambiente di prova; i timeout nel test di regressione sono indotti intenzionalmente. Alcuni log segnalano risorse ancora in uso alla chiusura del test.

Le note STORICO e il vecchio CSV sono riferimenti alle versioni precedenti. Per i nuovi valori consultare Carte-v12.md.
