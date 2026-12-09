# Versione 8 — taverna, cascata e bilanciamento

Estrarre in una nuova cartella e aprire card-game/project.godot in Godot 4.7. Progetto completo: la cartella originale dell'utente e le consegne precedenti non sono state modificate.

## Campo e atmosfera
La variante acquatica sceglie una delle due lane esterne. Acqua con rive irregolari, senza piattaforme di sassi; scorre sul bordo e cade in una cascata animata, con spruzzi Tiny Swords. Gli oggetti decorativi sono rimossi dalla zona acquatica. Le strutture restano vietate in acqua. Non è stata introdotta una nuova categoria di unità anfibie: l'accessibilità delle truppe mantiene le regole esistenti.

Nuvole sospese, movimento e oscillazione: iniziano a dissolversi prima e diventano invisibili prima di uscire dal campo. Restano escluse dalle cinematiche.

Taverna con bancone, barista e quattro avventori animati dal pack Tiny Swords, tavoli laterali, sedute e boccali. I puntini intermittenti suggeriscono conversazioni; non sono dialoghi o nuovo audio. Materiali dell'ambiente semplificati con griglia di pixel più larga e palette ridotta. L'avversaria centrale conserva la sua grafica precedente.

## Strutture e interfaccia
Edifici generici più grandi, distanziati dalle truppe verso il bordo della propria metà del campo, centrati sulla silhouette. Castello centrato tra due lane. Trasparenza in caso di sovrapposizione; arciere ancora ancorato al tetto della torre. Gli slot logici delle truppe non cambiano.

Testi di feedback su due righe, pulsanti ridimensionati, descrizioni dei ruoli a capo, titoli delle evocazioni adattati allo spazio disponibile. Controllati catalogo di 47 carte, schermata ruoli, selezione mappa, mazzo/scarti, esito e pannelli di evocazione.

## Cura
La cinematica mostra separatamente healer e destinatario. Animazione Heal originale, effetto verde sul personaggio effettivamente curato e numero degli HP recuperati. Le posizioni temporanee vengono ripristinate dopo l'inquadratura. Nessun attacco per Monaco/Sciamano BACK; FRONT con 0 ATK non esegue attacchi. Nessun effetto di recupero su unità già a vita piena.

## Energia e bilanciamento
Energia base all'inizio del round: 1, 2, 3, 4… per entrambi. L'energia inutilizzata non si accumula. Rimane disponibile attraverso le fasi dello stesso round. I bonus permanenti delle carte si sommano; quelli temporanei vengono consumati una sola volta. Il comportamento precedente era già vicino a questo schema: ora è esplicito e coperto da verifiche.

Pass di bilanciamento su tutte le 47 carte, con questi aggiustamenti:

| Carta (ID) | Modifica |
| --- | --- |
| warrior | HP 4 → 3 |
| raider, revenant | HP 3 → 2 |
| keeper | costo 3 → 4 |
| blackguard | HP 5 → 4 |
| lancer | costo 2 → 3 |
| sentinel | costo 3 → 4 |
| slime | HP 3 → 2 |
| berserker | HP 2 → 1 |
| study | costo 2 → 3 |
| tower, spore_tower | costo 2 → 3 |
| archery_school | costo 4 → 5; HP 3 → 2 |
| well, monster_well | HP 3 → 2 |
| monk, shaman | HP 4 → 3 |
| castle | aura +2 HP → +1 HP sulle due lane |
| cottage | cura 2 all'ingresso; eliminata la cura ricorrente |

Santuario Oscuro: nessuna cura periodica. Alla distruzione aggiunge uno Sciamano alla mano, da giocare pagando il costo normale. Castello: costo 5, vita condivisa 5, occupa due slot Structure adiacenti liberi e asciutti. Assedio 1 conservato: il primo danno a una truppa difensiva danneggia di 1 la struttura nella stessa lane, una volta per lane per combattimento. Fiamme a metà vita ed esplosione alla distruzione conservate.

Mazzi ancora da 30 carte. Mazzo umano con quattro Boscaioli da costo 1, una Torre e una Growth in meno per agevolare le aperture. Catalogo completo in Bilanciamento-v8.csv. Questo è un pass ragionato iniziale, non una garanzia di equilibrio competitivo: servono partite reali.

## Verifiche e anteprime
Cinque suite completate con zero fallimenti: comportamento v8, combattimento, presentazione, UI e mappa. Log e script in Verifiche; render reali in Anteprima. Le scene di verifica usano mani, energia e personaggi preparati per mostrare le funzionalità: non rappresentano una partita naturale. Alcuni log includono avvisi locali di cache/certificati e risorse alla chiusura; i timeout del test di combattimento sono intenzionali.

Riferimenti: Tiny Swords di Pixel Frog, https://pixelfrog-assets.itch.io/tiny-swords e relativo aggiornamento Particle FX. Schema energia PvZ Heroes verificato su https://plantsvszombies.wiki.gg/wiki/Brain . Font Monogram fornito dall'utente. Asset originali conservati con le relative licenze presenti nel progetto.
