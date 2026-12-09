# Taverna — revisione 24

Progetto completo per Godot 4.7.2, basato sulla revisione 23. Estrai il pacchetto, importa `card-game/project.godot` e avvia il gioco.

Le statistiche delle unità sono disposte su due righe: cuore e vita centrati sopra, spada e attacco a sinistra sotto, scudo e difesa a destra sotto. Lo sfondo resta completamente trasparente, senza bordi o riquadri. I numeri hanno un contorno scuro per rimanere leggibili. Attacco e difesa mostrano i dadi reali, compresi i bonus. Le informazioni rimangono sempre visibili senza passare con il mouse.

La disposizione è stata controllata nel motore con sedici truppe e a due dimensioni della finestra. Le righe si spostano per evitare sovrapposizioni. Tutto il resto del gioco conserva il comportamento della revisione precedente, inclusi fisica dei dadi, rotazione con il mouse, animazioni, suoni ed effetti spell.

I risultati di questa revisione sono in `card-game/Verifiche/v24-results.json`; i risultati precedenti sono conservati con la propria versione. Le anteprime sono catture reali della revisione 24. I modelli modificabili restano in `SourceBlender`.

Pixelify Sans: Copyright 2021 The Pixelify Sans Project Authors, SIL Open Font License 1.1. Licenza in `Game/UI/Fonts/PixelifySans-OFL.txt`. Super Pixel Effects Gigapack (Free Version) v2.9.0: Will Tice / unTied Games, licenza e crediti in `Game/Effects/PixelSpells`. Sono conservate le altre licenze. I simboli sono originali su una griglia di 16 pixel.
