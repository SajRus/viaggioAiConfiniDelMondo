# PoC 7: blocchi con forma e luci

Dimostra i primi blocchi che non sono cubi, torce e staccionate, dentro il meshing del gioco, e le luci delle torce. Criteri di successo:

- un chunk pieno di torce e staccionate si ricostruisce entro RNF-04;
- il mondo intero con 200 torce e 200 staccionate sparse si genera entro RNF-03;
- con 16 luci accese a 1080p il frame resta sotto i 16,7 ms.

Il mondo è quello del gioco: terreno, 16 × 16 chunk, mesher, chunk manager e collisione copiati da `src/world/`. I test del mesher e della collisione del gioco sono copiati anche loro e restano verdi: i cubi non cambiano.

- `BlockTable` ha i blocchi della 5d: torcia in piedi 18, torce a parete 19–22, staccionata 23, con un nuovo array `shape`. Sono trasparenti e non nascondono le facce dei vicini.
- `ChunkMesher` registra un blocco con forma come una sola voce, con la variante della sua forma: 5 torce e 64 staccionate, secondo i lati con un'asse e le facce di collisione coperte. Le forme sono quad precalcolati in `_init`, copiati e spostati nella cella, e vanno nella superficie trasparente dopo le facce dei cubi.
- La collisione prende solo le facce dei cubi, più una scatola alta 1,5 per ogni staccionata. La scatola perde le facce coperte da un'altra staccionata o da un blocco pieno, come le facce dei cubi. Le torce non hanno collisione.
- `ChunkManager.flush` costruisce i blocchi con forma in 4 parti in parallelo, divise per numero e non per strato, perché le staccionate stanno quasi tutte negli stessi strati. Gli indici dei triangoli si copiano da una lista fatta una volta, per i cubi come per le forme.
- `TorchLights` trova le torce con la ricerca nei byte dei chunk, poi accende le 16 più vicine al giocatore quando cambia blocco: luci puntiformi calde, raggio 8, senza ombre.

La notte è quella del gioco: sole e luce ambiente a un decimo, con una tinta blu. La texture della torcia è provvisoria, disegnata nella casella 36 dell'atlante del PoC.

Fuori da questo PoC: piazzare e rompere torce e staccionate, la caduta della torcia, le ricette, il salvataggio.

## Come provarlo sul Mac

Da questa cartella:

```sh
export GODOT_BIN="/Applications/Godot 2.app/Contents/MacOS/Godot"
"$GODOT_BIN" --headless --path . --import
"$GODOT_BIN" --path . --resolution 1920x1080                            # di notte: clic, WASD, Spazio, Esc; N passa dalla notte al giorno
"$GODOT_BIN" --path . --resolution 1920x1080 -- --rebuild               # ricostruzione di chunk pieni di forme
"$GODOT_BIN" --path . --resolution 1920x1080 -- --generate              # mondo con 200 torce e 200 staccionate; --plain senza
"$GODOT_BIN" --path . --resolution 1920x1080 -- --lights --no-vsync     # 30 s di frame con 16 luci; --lit=0 senza luci
```

Si parte davanti a una casa di mattoni con una torcia su ogni parete interna. Accanto c'è un recinto di staccionate con una torcia su ogni angolo, e intorno, entro 24 blocchi, sono sparse 200 torce e 200 staccionate. La collisione alta 1,5 si prova saltando contro il recinto: il salto arriva a 1,47 blocchi.

Altri argomenti: `--world-seed=N`; `--shot-dir=<cartella>` salva un'immagine ogni 5 secondi durante `--lights`. Ogni misura esce con codice 1 se non rispetta il suo criterio. Con `--no-vsync`, dopo il report, la finestra a volte non si chiude: va chiusa a mano.

## Misure

Apple M1, Godot 4.7 stable, build di debug dell'editor, finestra 1920 × 1080, seed 1.

### Ricostruzione di un chunk pieno

Il chunk si riempie sopra il terreno di ogni colonna, poi si toglie e si rimette 50 volte il blocco in cima alla colonna centrale. Ogni modifica avviene in un frame diverso, con il chunk inquadrato, e ricostruisce solo quel chunk. Le file sono staccionate lungo x, con torce in piedi nelle file tra l'una e l'altra.

| Chunk | Quad | Mediana | 95° percentile | Massimo |
| --- | --- | --- | --- | --- |
| Naturale, senza forme | 1.334 | 6,2–6,3 ms | 6,6–6,7 ms | 6,8–8,3 ms |
| Staccionate, 1 strato: 256 staccionate unite | 8.127 | 8,1–8,3 ms | 8,5–8,6 ms | 8,5–8,7 ms |
| File di staccionate e torce, 1 strato | 3.771 | 8,1–8,2 ms | 8,5–14,5 ms | 8,6–20,0 ms |
| File di staccionate e torce, 4 strati | 12.559 | 12,8–12,9 ms | 13,3–13,8 ms | 13,5–15,0 ms |
| Staccionate, 4 strati: 1.024 staccionate unite | 31.865 | 18,5–18,8 ms | 21,7–24,3 ms | 26,2–26,5 ms |

Due prove per riga. Headless i tempi sono di circa 1 ms più bassi.

Un chunk coperto per intero di staccionate o di file di staccionate e torce rientra in RNF-04, anche con 4 strati di file. Lo supera solo un blocco pieno di 1.024 staccionate unite, 16 × 16 × 4: quasi 32.000 quad, 24 volte un chunk naturale.

Le correzioni fatte durante le prove hanno portato quel caso da 39 a 17 ms headless:

- Le assi non disegnano più le estremità, nascoste dal paletto e dal vicino: una staccionata unita su quattro lati passa da 46 a 38 quad. Gli indici dei triangoli si copiano invece di scriverli uno a uno. Le forme si costruiscono in parallelo: da 39 a 27 ms.
- La collisione era il costo maggiore: la scatola di ogni staccionata aveva tutte le sue 12 facce. Ora perde quelle coperte, come le facce dei cubi, e i paletti perdono le basi nascoste: da 27 a 17 ms.

### Mondo con 200 torce e 200 staccionate

Le torce sono sparse a caso su tutto il mondo; le staccionate in 40 file di 5. Il tempo va dall'inizio della generazione al mondo pronto, con la schermata di caricamento distribuita sui frame come nel gioco.

| Prova | Mondo pronto | Forme posate | Ricerca delle torce |
| --- | --- | --- | --- |
| Con 200 torce e 200 staccionate | 2,20 s | 11,9 ms | 200 in 7,6 ms |
| Senza forme | 2,16 s | — | 7,1 ms |

Headless: 1,79 e 1,76 s. Le forme sparse aggiungono 0,04 s, e il mondo resta a meno della metà di RNF-03.

### Frame con 16 luci

Una telecamera gira per 30 s intorno alla casa, a 14 blocchi e 6 di altezza, con 208 torce entro 24 blocchi: 200 sparse, 4 sulle pareti interne e 4 sugli angoli del recinto. Si accendono le 16 più vicine alla telecamera.

| Prova | FPS medio | Mediana | 95° percentile | Massimo |
| --- | --- | --- | --- | --- |
| 16 luci, vsync | 60,0 | 16,67 ms | 17,27 ms | 28,16 ms |
| 16 luci, senza vsync | 93,8–94,0 | 10,53–10,56 ms | 12,03–12,12 ms | 15,06–16,35 ms |
| 8 luci, senza vsync | 116,2 | 8,74 ms | 10,64 ms | 129,11 ms |
| Nessuna luce, senza vsync | 151,0 | 6,37 ms | 8,16 ms | 15,82 ms |

Le 16 luci costano circa 4 ms a frame, e il frame resta sotto i 16,7 ms anche al 95° percentile. Con il vsync il PoC tiene i 60 FPS.

Una prima prova senza vsync aveva dato 22 ms di mediana. È stata ripetuta: era partita subito dopo 40 minuti di un processo rimasto acceso a pieno carico, con il Mac già caldo, probabilmente sceso di frequenza. Il massimo di 129 ms con 8 luci è un solo frame isolato.
