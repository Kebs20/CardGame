# Card Game — Taverna v15

Apri `project.godot` con Godot 4.7 e avvia la scena principale (F6/F5 secondo la scena aperta; F5 avvia il gioco). Il pacchetto contiene il progetto completo, non un eseguibile Windows. La prima apertura importa gli asset.

## Presentazione

- Taverna ricostruita in Blender: pavimento a tavole, bancone, bottiglie, soppalco, scale, camino, tavoli, sedie e barili con volume. Shader a colori quantizzati, venature discrete, luce calda, lanterne e pulviscolo. Il campo resta un diorama Tiny Swords.
- Quattro avversari casuali: Brann, Ilyra, Rook e Orso. Ogni personaggio ha quattro pose: riposo, occhi chiusi, presa e ritorno. Il respiro e la sequenza di pesca completano la presentazione.
- La mano dell'avversario mostra da zero a sette dorsi, secondo il conteggio effettivo del gioco. Le identità delle carte restano nascoste. Una carta pescata viaggia dal mazzo alla mano; le pescate consecutive sono accodate. Mano piena e carte giocate non lasciano carte fantasma.
- Fiamme continue al camino e sulle strutture danneggiate, senza riutilizzare uno sbuffo di esplosione come incendio.

## Unità e carte

- Rifatta la separazione dello sfondo per le 19 unità estratte dalle GIF: recuperati contorni e armi, eliminate strisce e frammenti della pergamena. Conservati i colori originali, le celle da 320 × 320, il numero dei frame e i tempi. Nessun ricampionamento degli sprite originali.
- Appoggio dei piedi calcolato per ciascun frame di riposo. Il livello del terreno e il centro dell'ombra sono condivisi con la presentazione dell'unità. Stessa correzione per le anteprime. Il distacco previsto per le unità volanti rimane.
- Clic su una creatura o struttura già schierata, alleata o nemica: scheda con illustrazione animata, descrizione, costo, dadi e statistiche attuali. ESC, tasto destro o pulsante per chiudere. Durante le sequenze di combattimento resta il blocco degli input già previsto.

## Dadi, camera e interfaccia

- DungeonFont fornito dall'utente sui dadi, senza antialiasing.
- Lancio di 1,45 secondi; risultato visibile per 2,25 secondi prima dell'attacco e breve pausa dopo l'impatto. Danno e regole dei dadi invariati.
- Camera dei duelli contenuta nello spazio libero davanti al tavolo, evitando l'ingresso nei modelli della taverna.
- HUD più compatto, nomi e valori dentro le cornici, nuova ruota di fazione disegnata con forme e simboli pixel. Carte non giocabili attenuate ma opache e leggibili.

## Verifica

Godot 4.7.2: 132 controlli di combattimento, 210 sulla presentazione dei dadi, 70 su camera/interfaccia/ispezione, 68 su appoggio e mano avversaria: **480 controlli superati**. Controllati tutti i frame idle di 40 creature, i quattro avversari renderizzati, i tagli degli sprite, le pose di pesca e la finestra di ispezione a 960 × 540.

I test simulano i casi indicati; non sostituiscono una lunga sessione di gioco o una verifica su tutte le GPU. Gli avvisi di cache/certificati dell'ambiente di verifica e di risorse ancora vive alla chiusura non hanno impedito le prove. Non sono stati modificati bilanciamento, lane, regole, mazzi o casualità del combattimento in questa versione.

`SourceBlender` contiene taverna e dadi modificabili. `Anteprime` contiene immagini catturate dal gioco. `Verifiche` contiene i controlli e i relativi risultati. La cartella originale dell'utente non è stata sovrascritta.
