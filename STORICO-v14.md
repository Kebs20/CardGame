# Card Game — dadi rifiniti, v14

Aprire `card-game/project.godot` con Godot 4.7 e avviare con F5. Estrarre lo ZIP in una cartella nuova; attendere la prima importazione. Blender non serve per giocare.

## Cosa cambia

- Sei modelli realizzati in Blender: monete per 1d1 (0/1) e 1d2 (1/2), tetraedro 1d4, cubo 1d6, ottaedro 1d8 e trapezoedro pentagonale 1d10. Bordi smussati in ottone, facce smaltate e numeri applicati alle facce.
- Shader con illuminazione a gradini e grana discreta, coerente con la resa pixel art. Attacco rosso, difesa azzurra; la faccia risultante rimane evidenziata.
- Lancio con rotazione continua, tre rimbalzi decrescenti, ombre di contatto e suoni sincronizzati agli appoggi. Il movimento converge alla faccia corretta senza uno scatto finale. Durata del lancio 1,12 secondi; risultato fermo per 0,90 secondi.
- Pannello dedicato: attaccante e bersaglio, tipo di dado, risultato di ciascun tiro, bonus separati e sottrazione completa. A danno zero compare «Parata completa».
- Primo lancio preriscaldato durante la selezione della mappa, per ridurre gli scatti di compilazione dei materiali.

Restano al massimo due dadi: uno di attacco e uno di difesa. Regole, probabilità, statistiche delle carte e bilanciamento della v13 sono invariati. L'animazione rappresenta il risultato già calcolato dal combattimento e non genera nuovi tiri. I bonus restano valori fissi. `Carte-v13.md` descrive ancora il catalogo corrente.

## Controlli

132 verifiche di combattimento e 210 verifiche della presentazione superate. Controllate tutte le 32 facce dei sei tipi, appoggio durante il movimento, continuità dell'arresto, corrispondenza dei risultati, bonus, pulizia del pannello e assenza di consumo aggiuntivo del generatore casuale. Verifica visiva con Compatibility/OpenGL e Direct3D 12; catture a 1280×720 e 960×540 per leggibilità, bonus e parate.

`Verifiche/` contiene prove e log; `Anteprima/` contiene le catture dal gioco. I log possono includere avvisi della macchina di prova su cache/certificati, risorse in chiusura e interruzioni simulate: i riepiloghi delle prove riportano zero fallimenti.

## Modelli modificabili

`SourceBlender/crafted_dice.blend`, accanto alla cartella del gioco, contiene i sei modelli. Nel gioco vengono usati i GLB già esportati in `Game/Dice/Models/`: nessuna dipendenza dall'installazione di Blender. Numeri, cornici delle facce e materiali finali vengono applicati da Godot; `faces.json` ne definisce gli ancoraggi.

Le note delle versioni precedenti sono conservate come storico.
