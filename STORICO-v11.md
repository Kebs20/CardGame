# Versione 11 — Rogue e Cinghiale Alato

Estrarre lo ZIP in una nuova cartella e aprire card-game/project.godot con Godot 4.7. Progetto completo, basato sulla v10; non richiede le versioni precedenti.

## Carte
- Rogue, Umani: costo 2, ATK 2, HP 2. Attacco rapido: agisce prima delle truppe normali nel proprio combattimento. Non attacca durante il turno avversario. Due copie nel mazzo Umani.
- Cinghiale Alato, Mostri: costo 4, ATK 3, HP 3. Volante: può occupare la lane acquatica. Il soffio infligge il normale danno una volta per attacco. Due copie nel mazzo Mostri.
- Catalogo di 49 carte; entrambi i mazzi restano di 30 carte. Valori iniziali da rifinire con partite di bilanciamento.

## Animazioni e pixel
- Rogue: i due PNG forniti sono copiati identici, verificati tramite SHA-256. Idle di 5 frame e attacco di 6 frame; celle native 192×192. Danno sul terzo frame del fendente.
- Cinghiale: estratto dalla GIF fornita, senza ricampionamento o ridisegno. Idle di 4 frame e soffio di 24 frame, tutti da 100 ms. Disponibile anche la sequenza di volo di 8 frame come asset separato. Celle 192×192 ritagliate alla risoluzione sorgente; ogni pixel visibile mantiene il colore originale.
- Rimossi pergamena, sfondo e ombra incorporata della GIF tramite trasparenza. In campo viene usata la stessa ombra di contatto delle altre unità. Sul Rogue l'ombra semitrasparente incorporata viene esclusa dal materiale 3D senza modificare il PNG.
- Il cinghiale rimane sollevato sul terreno; anche l'anteprima riproduce questa altezza. Le dimensioni nel mondo sono adeguate alle altre truppe, senza alterare la risoluzione dei file.
- Corretto lo spazio riservato al titolo nel pannello di evocazione per evitare titoli mancanti.

## Verifiche
Controllo visivo della board, attacchi e pannelli di entrambe le carte. Controlli automatici superati su catalogo, mazzi, accesso all'acqua, priorità del Rogue, frame d'impatto, singolo evento di danno, ritorno all'idle, ombre e anteprime. Regressione combattimento e verifica UI delle 49 carte: zero controlli falliti.

I log completi sono in Verifiche; includono avvisi ambientali della sandbox relativi a cache/certificati e risorse liberate alla chiusura. La regressione verifica anche timeout di animazioni deliberatamente bloccate. Anteprime reali della scena in Anteprima.

Le note STORICO e il CSV Bilanciamento-v8 descrivono versioni precedenti, non il catalogo aggiornato. Conservate tutte le correzioni e le mappe della v10.
