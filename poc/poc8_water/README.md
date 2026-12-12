# PoC 8: l'acqua

Dimostra l'acqua ferma e semitrasparente dentro il meshing del gioco, e i laghi del terreno versione 4. Criteri di successo:

- il mondo con i laghi si genera entro RNF-03;
- un chunk di lago si ricostruisce entro RNF-04;
- guardando un lago grande a 1080p il frame resta sotto i 16,7 ms;
- acqua, vetro e foglie insieme non mostrano artefatti visibili, verificato da Sajmir.

Il mondo è quello del gioco: terreno, 16 × 16 chunk, mesher con torce e staccionate, chunk manager e collisione copiati da `src/world/`. I test del mesher, della collisione e dei blocchi con forma del gioco sono copiati anche loro e restano verdi.

- `BlockTable` ha l'acqua, blocco 25: trasparente, non nasconde le facce dei vicini, non si urta, e un nuovo array `liquid`.
- `ChunkMesher` segna le facce dell'acqua con un bit in più e le mette in una terza superficie, dopo l'opaca e la trasparente. Tra due blocchi d'acqua non c'è faccia; un blocco pieno nasconde la faccia dell'acqua che tocca. Le facce dell'acqua non entrano nella collisione.
- `ChunkNode` dà a ogni superficie il suo materiale. L'acqua ha un materiale con trasparenza vera e senza culling delle facce, così la superficie si vede anche da sotto.
- `TerrainGenerator` versione 4 riempie d'acqua ogni cella d'aria sopra il terreno fino a y = 24, l'altezza sotto la quale il terreno è di sabbia. Le colonne dei santuari e delle piattaforme di arena e altare restano asciutte.

La texture dell'acqua è provvisoria, nella casella 40 dell'atlante del PoC: azzurra, con trasparenza 170 su 255.

Fuori da questo PoC: il secchio, il nuoto, l'aria, la tinta sott'acqua, il mirino che attraversa l'acqua, il punto di partenza sulla terraferma.

## Come provarlo sul Mac

Da questa cartella:

```sh
export GODOT_BIN="/Applications/Godot 2.app/Contents/MacOS/Godot"
"$GODOT_BIN" --headless --path . --import
"$GODOT_BIN" --path . --resolution 1920x1080                          # sulla riva del lago più grande: clic, WASD, Spazio, F vola, Maiuscole scende, Esc
"$GODOT_BIN" --path . --resolution 1920x1080 -- --sea                 # lo stesso, con il mare di prova
"$GODOT_BIN" --path . --resolution 1920x1080 -- --generate            # tempo del mondo con i laghi; --no-lakes con il terreno 3
"$GODOT_BIN" --path . --resolution 1920x1080 -- --rebuild             # ricostruzione del chunk del lago; --sea nel mare
"$GODOT_BIN" --path . --resolution 1920x1080 -- --lake --no-vsync     # 30 s di frame girando sopra il lago; --sea sopra il mare
```

Si parte sulla riva del lago più grande. Accanto, dalla riva verso il largo, una parete di vetro e una siepe di foglie stanno metà dentro e metà fuori dall'acqua: servono a cercare difetti di disegno tra acqua, vetro e foglie.

Il mare di prova (`--sea`) riempie d'acqua ogni cella d'aria fino a y = 40 in un quadrato di 64 × 64 blocchi al centro del mondo: 16 chunk, profondi fino a 39 blocchi. I laghi del terreno sono molto più piccoli, quindi il mare è il caso peggiore.

Altri argomenti: `--world-seed=N`; `--shot-dir=<cartella>` salva un'immagine ogni 5 secondi durante `--lake`. Ogni misura esce con codice 1 se non rispetta il suo criterio. Con `--no-vsync` la finestra a volte non si chiude da sola dopo il report.

## Misure

Apple M1, Godot 4.7 stable, build di debug dell'editor, finestra 1920 × 1080, 11 dicembre 2026.

### Mondo con i laghi

| Seed | Mondo pronto | Blocchi d'acqua | Facce d'acqua | Facce dei blocchi |
| --- | --- | --- | --- | --- |
| 1, terreno 3 senza laghi | 1,77 s | 0 | 0 | 296.190 |
| 1, terreno 4 | 1,82 s | 23.920 | 9.070 | 296.190 |
| 2–8, terreno 4 | 1,81–1,91 s | 15.974–29.788 | 6.568–10.819 | 295.077–300.034 |

Headless. I laghi aggiungono circa 0,05 s e restano a meno della metà di RNF-03. Le facce dei blocchi non cambiano: il fondo dei laghi era già visibile, perché l'acqua prende il posto dell'aria.

### Ricostruzione di un chunk di lago

Si toglie e si rimette 50 volte il blocco del fondo al centro del chunk, una volta per frame: sotto l'acqua il blocco tolto diventa acqua.

| Chunk | Facce | Di cui d'acqua | Mediana | 95° percentile | Massimo |
| --- | --- | --- | --- | --- | --- |
| Lago più grande del seed 1, in finestra | 1.268 | 370 | 5,3 ms | 5,7 ms | 8,0 ms |
| Senza acqua, seed 1, in finestra | 2.088 | 0 | 7,9 ms | 8,2 ms | 8,6 ms |
| Lago più grande del seed 8, headless | 1.317 | 264 | 4,5 ms | 4,9 ms | 7,4 ms |
| Mare di prova, headless | 2.231 | 1.077 | 6,7 ms | 7,3 ms | 7,4 ms |

Tutte entro RNF-04: un chunk d'acqua costa come un chunk di terra con lo stesso numero di facce.

### Frame guardando l'acqua

Una telecamera gira per 30 s intorno al lago più grande, a 20 blocchi di distanza e 12 sopra l'acqua.

| Prova | FPS medio | Mediana | 95° percentile | Massimo |
| --- | --- | --- | --- | --- |
| Lago del seed 1, vsync | 55,9 | 16,68 ms | 17,78 ms | 425,51 ms |
| Lago del seed 1, senza vsync, due prove | 146,1–146,2 | 6,44–6,51 ms | 9,20–9,44 ms | 14,85–18,43 ms |
| Lago del seed 8, senza vsync | 146,7 | 6,87 ms | 8,96 ms | 57,67 ms |
| Mare di prova, senza vsync | 117,8 | 8,76 ms | 10,51 ms | 42,10 ms |
| Mare di prova, vsync | 55,1 | 16,67 ms | 17,45 ms | 477,59 ms |

I laghi del terreno quasi non costano: 6,5 ms, come il mondo senza luci del PoC 7. Il mare di prova, che copre metà dello schermo con acqua profonda, aggiunge circa 2,3 ms e resta a metà dei 16,7 ms. Con il vsync i 60 FPS tengono. I massimi di 425–478 ms con il vsync cadono nelle prove che salvavano un'immagine ogni 5 secondi.

### Aspetto

Nelle immagini delle prove l'acqua è azzurra e trasparente: si vedono il fondo di sabbia, le ombre e gli alberi sommersi. La parete di vetro e la siepe di foglie dentro l'acqua non mostrano difetti evidenti. Il lago più grande del seed 1 tocca il bordo del mondo, dove si vede la parete laterale dell'acqua, come quella dei blocchi di terra sul bordo. Il controllo degli artefatti spetta a Sajmir.
