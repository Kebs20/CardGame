# v13 — Dadi di attacco e difesa

Progetto Godot completo basato sulla v12. Estrarre lo ZIP in una nuova cartella, importare `card-game/project.godot` con Godot 4.7 e avviare con F5. Nessun file della cartella originale è stato sovrascritto.

## Come funziona

- Un dado di attacco e un dado di difesa, al massimo due sul campo. Tipi: 1d1, 1d2, 1d4, 1d6, 1d8, 1d10.
- 1d1 è la regola speciale richiesta: 0 o 1 con uguale probabilità. 1d2 dà 1 o 2; gli altri dadi danno da 1 al numero indicato.
- Danno finale = massimo tra 0 e tiro di attacco meno tiro di difesa. Esempio: 5 − 2 = 3 danni. Una parata completa non infligge il vecchio minimo di 1 danno.
- I dadi ruotano e rimbalzano sulla fascia anteriore del campo, liberata temporaneamente dalle carte in mano. Poi si legge il risultato e parte l'animazione dell'unità. Numeri, ombre e colori distinguono attacco e difesa.
- D1/D2 sono monete a due facce, D4 tetraedro, D6 cubo, D8 ottaedro, D10 trapezoedro pentagonale con dieci facce a forma di aquilone. Modelli costruiti nel progetto, senza dipendenze Blender.
- Il vecchio minigioco di timing è sostituito dal lancio automatico. Non serve premere un tasto per fermare il dado.
- Un risultato viene estratto una volta e consumato una volta: non viene ricalcolato durante l'animazione o all'arrivo del proiettile. Suoni e presentazione usano casualità separata.

## Carte e bilanciamento iniziale

Sono presenti tutte le 68 carte della v12, con Concordia e Selvaggi e i due mazzi da 30. Costo, vita e abilità restano quelli della v12; cambia il sistema degli attacchi. Le statistiche aggiornate sono in `Carte-v13.md`.

| Vecchio attacco base | Nuovo attacco |
|---:|---|
| 0 | Nessun attacco |
| 1 | 1d4 |
| 2 | 1d6 |
| 3 | 1d8 |
| 4 | 1d10 |
| 5 e oltre | 1d10 con bonus fisso +1, +2… |

I modificatori di attacco si sommano al risultato del dado, senza aggiungere altri dadi. La difesa normale è 1d2; alcuni difensori corazzati hanno 1d4. Monaco, Sciamano, Mago d'Ossa e Imp hanno 1d1. Gli Hero difendono con 1d2; le strutture hanno anch'esse difesa.

La conversione mantiene approssimativamente il danno medio precedente contro una difesa normale: 1d6 contro 1d2 infligge circa 2,08 danni medi. Introduce però parate e picchi di danno: serve ancora provarla in partite complete per rifinire l'equilibrio competitivo.

Le cure, il veleno, i danni diretti indicati nelle abilità e l'Assedio conservano i loro valori fissi. Gli effetti “quando attacca” si attivano anche se il colpo base viene parato. I guaritori con 0 attacco non lanciano dadi offensivi. L'AI considera il danno medio dei dadi senza conoscere il risultato futuro.

## Audio

60 WAV originali selezionati dal `400 Sounds Pack.zip` fornito: presa/scuotimento/lancio/rimbalzo dei dadi, pesca e movimento delle carte, piazzamento, pulsanti, cambio turno, vittoria e sconfitta, armi differenti, impatti, cura e potenziamenti. I suoni magici già presenti restano per gli effetti appropriati.

Variazioni di pitch contenute (±6%, ±1% per gli eventi musicali), varianti senza ripetizione immediata, limite di voci simultanee e intervallo minimo per evitare sovrapposizioni eccessive. Vento leggero, acqua soltanto sulle mappe acquatiche, legno e bicchieri occasionali nella taverna. Il fondo si abbassa durante il combattimento. Mappatura e provenienza sono in `Game/Sounds/BoardPack/`.

## Verifiche

- 132 controlli sulle regole dei dadi, 12.000 tiri per limiti e media, d1 0/1, bonus, forme, un solo dado per ruolo, audio indipendente.
- Danno reale verificato per entrambe le parti: corpo a corpo, proiettili, Hero, strutture e torre. Verificati parata completa, consumo unico, bersagli rimossi/spostati, cambio fase, animazione bloccata, pausa e ripristino della camera.
- Controlli sulle abilità preesistenti e sulle restrizioni d'acqua; controllo di testi, statistiche e finestre sulle 68 carte.
- Pass visivo nel motore: dadi appoggiati al terreno, numeri sulle facce, fascia libera dalle truppe, risultato leggibile. Screenshot nella cartella `Anteprima`, test e log in `Verifiche`.

Il motore in questo ambiente segnala limitazioni di accesso alla cache/certificati e alcuni avvisi di risorse alla chiusura dei test. Nessun errore di script o controllo fallito nelle verifiche finali. Gli avvisi di timeout nel test del combattimento sono provocati intenzionalmente dai casi con animazioni ferme e pausa.

La taverna conserva la versione precedente. Traduzione inglese, selezione della lingua e multiplayer 1v1 rimangono interventi successivi.
