# Taverna — revisione 20

Progetto completo per Godot 4.7.2. Estrai il pacchetto, importa `card-game/project.godot` e avvia il gioco.

## Il tiro ora decide il risultato

I dadi rilasciati sono corpi fisici Jolt, con forme di collisione ricavate dai modelli Blender, inerzia, attrito, rimbalzi e urti fra dadi. La simulazione gira a 240 aggiornamenti al secondo, con rilevamento continuo delle collisioni. Pareti invisibili lungo il bordo del campo tengono le forme sul tavolo.

Il valore si legge quando entrambi i corpi sono andati naturalmente a riposo. Il gioco calcola quindi attacco, difesa e danno dalle facce effettive. La moneta che termina sull'1 mantiene l'1: la presentazione non ruota più il modello verso un risultato scelto prima del tiro. L'orientamento iniziale dei dadi automatici è casuale e indipendente dalle cifre incise. Sul d4 si legge la faccia rivolta alla telecamera; sulle altre forme, quella superiore. Se un dado resta di taglio, viene rilanciato con un piccolo impulso fisico, senza scegliere una faccia.

Le forme ammesse restano 1d1 (0/1), 1d2, 1d4, 1d6, 1d8 e 1d10. Si usa un solo dado di attacco e uno di difesa. I bonus si sommano dopo la lettura del tiro. Le regole e i valori delle 68 carte sono conservati.

## Giri del mouse e suoni

Prendi il dado illuminato e fai giri circolari attorno al punto della presa. Il dado gira realmente su sé stesso mentre lo muovi, con continuità tra un movimento del mouse e l'altro. Circa due giri raggiungono la carica massima. La rotazione rallenta quando smetti di girare; il lancio conserva parte dello slancio. La carica aumenta la forza, il senso dei giri determina la breve curva in aria e il gesto finale determina la direzione. Rilascia per tirare; Spazio esegue un lancio semplice ed Esc annulla la presa.

Durante i giri si sentono i tre suoni di scuotimento del pack fornito. Il lancio sceglie fra quattro suoni di dadi; gli impatti accompagnano i contatti fisici. Le varianti hanno piccole variazioni casuali di pitch. Lo scuotimento si interrompe al rilascio o quando annulli. Scintille e scia restano pixelate, così come modelli e font DungeonFont.

Il risultato resta visibile prima dell'applicazione del danno. Se il bersaglio viene rimosso o la fase cambia, il tiro viene annullato. Una pausa della fisica annulla il tiro senza inventare un risultato.

## Verifiche e contenuto

834 controlli superati, inclusi i lanci delle sei forme per entrambi i lati, carica e rotazione continua, suoni, contatti e arresto, regressione della moneta 1/2, corrispondenza tra facce e danno, annullamento e combattimento completo. I test e i risultati sono in `card-game/Verifiche`. Le anteprime provengono dalla versione finale.

Il pacchetto conserva la taverna, le animazioni e le carte della revisione 19, gli asset NPC, il pack audio e le texture pixelate. I sorgenti Blender modificabili sono in `SourceBlender`. Il comportamento fisico durante la partita è gestito dal gioco.

Documentazione del motore: [RigidBody3D](https://docs.godotengine.org/en/stable/classes/class_rigidbody3d.html) e [parametri della simulazione Jolt](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-physics-jolt-physics-3d-simulation-penetration-slop).
