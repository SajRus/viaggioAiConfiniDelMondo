# Viaggio ai confini del mondo — Analisi e progettazione

Versione del 1° dicembre 2026 · fonte di verità del progetto

L'MVP ha chiuso il gate 4 il 15 novembre 2026 e la sottofase 5a il gate 5a il 21 novembre 2026. La sottofase 5b, il viaggio verso il finale, ha chiuso il gate 5b il 30 novembre 2026. La sottofase 5c, fame, notte e nemici, ha superato il gate di analisi il 1° dicembre 2026 e ha chiuso il gate 5c il 3 dicembre 2026. La sottofase 5d, costruire e addomesticare, ha chiuso il gate 5d il 7 dicembre 2026. Il volo in creativa (RF-10) ha chiuso il suo gate l'11 dicembre 2026. La sottofase 5e, l'acqua, ha chiuso il gate 5e il 24 dicembre 2026.

## Visione e scope

Viaggio ai confini del mondo è un sandbox voxel 3D in prima persona, piccolo e finito: un mondo generato proceduralmente in cui si rompono e piazzano blocchi. Prima un MVP creativo che valida il motore voxel, poi una fase 2 di sopravvivenza base.

| Tema | Scelta | Perché |
| --- | --- | --- |
| Nome | Viaggio ai confini del mondo | Richiama il mondo finito con bordi invalicabili (RF-02) |
| Visuale | 3D voxel, prima persona | È il cuore dell'idea |
| Modalità | Creativa nell'MVP, sopravvivenza in fase 2 | Il motore voxel è il rischio principale: va validato prima del gameplay |
| Linguaggio | GDScript con tipizzazione statica | Nativo in Godot, iterazione rapida, errori intercettati prima |
| Piattaforma | Desktop, solo uso locale sul Mac; nessuna pubblicazione | Niente build web né store: cade il vincolo del renderer Compatibility |
| Motore | Godot 4.7, installato sul Mac | Ramo stabile corrente; nessuna migrazione fino a fine MVP |
| Texture | Pixel art 16 × 16, generata con ChatGPT o cercata online | Quelle prese online solo con licenza d'uso, per esempio CC0 |
| Team | Sajmir e il sistema multi-agent | Gli agenti sviluppano, Sajmir approva ogni gate e prova sul Mac |
| Mondo | Finito, non infinito | Elimina streaming dei chunk e gestione della memoria a runtime |

Fuori scope per ora: multiplayer, mondo infinito, logica tipo redstone, biomi multipli, acqua fluida, illuminazione per singolo blocco, supporto mod, controlli touch, build web e pubblicazione.

Le meccaniche voxel sono libere da usare, il marchio e gli asset di Minecraft no: le texture si generano con ChatGPT o si prendono online solo con una licenza che lo consenta.

## Requisiti funzionali

L'MVP ha 6 requisiti Must, tutti al servizio di un solo ciclo di gioco: muoversi, mirare, rompere, piazzare. La fase 2 parte solo dopo che l'MVP ha superato validazione e QA.

### MVP: modalità creativa

| ID | Requisito | Priorità |
| --- | --- | --- |
| RF-01 | Generazione del terreno da rumore con seed configurabile: colline, erba in superficie, terra sotto, pietra in profondità | Must |
| RF-02 | Mondo finito con bordi invalicabili | Must |
| RF-03 | Movimento in prima persona: WASD, mouse look, salto, gravità, collisione con i blocchi | Must |
| RF-04 | Rompere il blocco mirato (click sinistro), con evidenziazione del blocco sotto il mirino | Must |
| RF-05 | Piazzare un blocco sulla faccia mirata (click destro), vietato se occupa lo spazio del giocatore | Must |
| RF-06 | Hotbar con 6–8 tipi di blocco, selezione con tasti numerici o rotella | Must |
| RF-07 | Salvataggio e caricamento del mondo | Should |
| RF-08 | Menu principale e menu di pausa: nuovo mondo, carica, esci | Should |
| RF-09 | Alberi semplici generati sul terreno | Could, anticipato nella 5a: il crafting ha bisogno di legno |
| RF-10 | Volo in modalità creativa | Could, dopo la 5d: vedi "Volo in creativa" |
| RF-11 | Ciclo giorno/notte visivo | Could, anticipato nella 5c: decide la forma dei cinghiali |

### Fase 2: sopravvivenza base

La fase 2 si divide in due sottofasi, ognuna con il proprio gate. La 5a porta la sopravvivenza senza combattimento; la 5b il viaggio verso il finale, con un'analisi propria che parte solo dopo il gate 5a.

| ID | Requisito | Priorità | Sottofase |
| --- | --- | --- | --- |
| RF-20 | Salute, danno da caduta e respawn | Must | 5a |
| RF-21 | Inventario con quantità: i blocchi rotti entrano in inventario, piazzarli li consuma | Must | 5a |
| RF-22 | Sconfiggere il Drago dei Confini | Must | 5b, vedi "Progettazione della sottofase 5b" |
| RF-23 | Trovare tutte e 7 le gemme madre | Must | 5b |
| RF-24 | Sconfiggere il portatore di mondi | Must | 5b |
| RF-25 | Tempo di rottura diverso per tipo di blocco | Should | 5a |
| RF-26 | Crafting minimo: 3–5 ricette | Should | 5a |
| RF-27 | Fame | Could | 5c, vedi "Progettazione della sottofase 5c" |
| RF-28 | Nemici comuni con IA semplice | Could | 5c |

Il Drago dei Confini è un boss originale: sostituisce il nome della prima stesura, che apparteneva a Minecraft.

### Dopo la fase 2: comodità

Richieste dal playtest della 5b, dove trovare l'altare e ingrandire la finestra non era facile. Vedi "Comodità dopo la fase 2".

| ID | Requisito | Priorità |
| --- | --- | --- |
| RF-31 | La finestra si apre ingrandita; F11 passa al tutto schermo e torna indietro | Could |
| RF-32 | Indicatore della direzione e della posizione del giocatore | Could |

### Sottofase 5d: costruire e addomesticare

Richieste da Sajmir dopo il gate 5c. Valgono in sopravvivenza; torce e staccionate anche in creativa. Vedi "Progettazione della sottofase 5d".

| ID | Requisito | Priorità |
| --- | --- | --- |
| RF-33 | Cinque ricette nuove: torcia, mattoni di pietra, ciotola, zuppa di mele, staccionata | Should |
| RF-34 | Torce che si piazzano e illuminano intorno | Should |
| RF-35 | Staccionate che si uniscono e che i cinghiali non scavalcano | Should |
| RF-36 | Cinghiali addomesticati con la zuppa di mele, che seguono e difendono il giocatore | Could |
| RF-37 | Alla vittoria il giocatore riceve le 7 gemme e le può piazzare come blocchi | Should |

### Sottofase 5e: l'acqua

Richieste da Sajmir dopo il gate del volo. Vedi "Progettazione della sottofase 5e".

| ID | Requisito | Priorità |
| --- | --- | --- |
| RF-38 | Blocco d'acqua fermo e semitrasparente | Should |
| RF-39 | Laghi generati nelle valli dei mondi nuovi | Should |
| RF-40 | Secchio: si fabbrica, raccoglie l'acqua e la versa | Should |
| RF-41 | Nuotare nell'acqua | Should |
| RF-42 | Barra d'aria e annegamento, in sopravvivenza | Could |

## Requisiti non funzionali

Il gioco deve girare a 60 FPS sul Mac di sviluppo. Senza build web cade il vincolo del renderer Compatibility: si parte con il renderer predefinito (Forward+) e lo si conferma nel PoC 2. I target sotto sono ipotesi di progetto: i PoC li confermano o li correggono.

| ID | Requisito | Target | Come si misura |
| --- | --- | --- | --- |
| RNF-01 | Frame rate | ≥ 60 FPS a 1080p sul Mac di sviluppo | Monitor prestazioni di Godot su un percorso di prova fisso |
| RNF-02 | Dimensione del mondo | 16 × 16 chunk da 16 × 16 × 64 blocchi: 256 × 256 × 64, circa 4,2 milioni di blocchi | Parametro configurabile, valore finale fissato dai PoC |
| RNF-03 | Tempo di generazione del mondo | ≤ 5 s | Timer nel codice |
| RNF-04 | Reattività alla modifica di un blocco | Ricostruzione del chunk entro un frame (≤ 16 ms) | Profiler di Godot |
| RNF-05 | Memoria dei dati blocco | Circa 4 MB (1 byte per blocco) | Calcolo e monitor memoria |
| RNF-06 | Qualità del codice | GDScript con tipi statici, warning trattati come errori, test automatici sui moduli logici | Pipeline di CI su GitHub Actions |
| RNF-07 | Versione del motore | Godot 4.7, installato sul Mac | Fissata nel progetto |

Sul Mac è installato Godot 4.7, il ramo stabile corrente, la cui patch più recente è la 4.7.2 del 16 agosto 2026 ([endoflife.date](https://endoflife.date/godot)). La 4.8 è in beta dal 15 ottobre 2026 ([annuncio](https://godotengine.org/article/dev-snapshot-godot-4-8-beta-1/)) e si valuta solo dopo l'MVP.

## Architettura

L'architettura separa i dati dalla loro rappresentazione: i chunk tengono i byte, il ChunkMesher ne ricava grafica e collisioni, e il giocatore agisce solo attraverso il ChunkManager.

```text
Giocatore (CharacterBody3D, camera FPS)  ──>  Interazione blocchi (selezione DDA, 5 blocchi)  <──  HUD (mirino, hotbar)
      ▲                                                  │
      │ collisioni dei chunk                             │ get_block / set_block
      │                                                  ▼
World (scena del mondo)
├── ChunkManager       scrive i byte del blocco, marca i chunk modificati ──> ChunkMesher
├── TerrainGenerator   FastNoiseLite + seed, riempie i chunk all'avvio
├── ChunkMesher        face culling + atlante, rifà solo i chunk marcati ──> mesh e collisione dei chunk
└── Chunk × 256        16 × 16 × 64 byte di dati, mesh e collisione propri

Autoload
├── SaveSystem         mondo compresso e giocatore in user://   <──>  World
└── BlockRegistry      tipi di blocco, flag, coordinate nell'atlante  ──>  ChunkMesher
```

Rompere o piazzare un blocco cambia un solo byte; i chunk marcati vengono ricostruiti a fine frame. BlockRegistry e SaveSystem sono autoload, cioè singleton globali di Godot.

## Modello dati e algoritmi chiave

Il mondo è una griglia di byte divisa in chunk: mesh, collisioni e salvataggi si ricavano tutti da quella griglia, che resta l'unica fonte di verità.

### Blocchi

- ID a 8 bit: 0 è l'aria, fino a 255 tipi.
- Il registro dei blocchi definisce per ogni tipo: nome, coordinate nell'atlante delle texture per faccia (sopra, lato, sotto), solido sì/no, trasparente sì/no.
- Set iniziale: erba, terra, pietra, sabbia, tronco, foglie, assi, vetro. Ogni texture è un PNG di 16 × 16 pixel esatti; l'atlante si importa Lossless e il materiale usa il filtro Nearest, così i pixel restano netti.

### Chunk

Ogni chunk misura 16 × 16 × 64 blocchi e tiene i dati in un PackedByteArray da 16.384 byte. L'indice di un blocco nelle coordinate locali del chunk è:

```latex
i = x + 16\,z + 256\,y
```

Ogni chunk ha un flag "da ricostruire" e conosce i quattro chunk vicini sul piano orizzontale.

### Generazione del terreno

- FastNoiseLite, integrato in Godot, produce una mappa delle altezze 2D a partire dal seed del mondo.
- Per ogni colonna: pietra in profondità, 3 blocchi di terra, erba in superficie.
- La generazione è deterministica: stesso seed, stesso mondo.
- Il terreno ha una versione. La versione 1 è quello dell'MVP, solo erba, terra e pietra, e non cambia mai: serve a ricostruire i salvataggi di versione 1. I mondi nuovi usano l'ultima versione.
- Versione 2, introdotta nella 5a perché senza legno e sabbia le ricette sono impossibili:
  - le colonne alte 24 blocchi o meno hanno sabbia al posto di erba e terra, circa il 15–18% della superficie;
  - gli alberi nascono su una griglia di celle da 6 × 6 colonne, al massimo uno per cella con probabilità del 45%, mai sulla sabbia: circa 750 alberi per mondo. Tronco di 4–6 tronchi su un blocco di terra, chioma di foglie larga 5 blocchi;
  - ogni chunk disegna anche le parti degli alberi vicini che lo toccano, così una chioma a cavallo di due chunk resta intera;
  - la generazione del mondo intero passa da circa 140 ms a 220–470 ms.

### Meshing

- Face culling: per ogni blocco solido si emette una faccia solo se il vicino in quella direzione è aria o trasparente, anche oltre il bordo del chunk. Tra due blocchi trasparenti dello stesso tipo, come due foglie o due vetri, non c'è faccia: con gli alberi della 5a le facce tra foglie erano due terzi delle facce trasparenti.
- Output: una ArrayMesh costruita da array impacchettati (vertici, normali, UV, indici), con un solo materiale, atlante delle texture e filtro nearest.
- I blocchi trasparenti (vetro, foglie) finiscono in una seconda superficie della mesh.
- Il greedy meshing, che unisce le facce complanari, entra solo se i PoC mostrano troppi vertici.

### Collisioni

Ogni chunk ha una ConcavePolygonShape3D generata dalle stesse facce della mesh; il giocatore è un CharacterBody3D. Se il PoC 3 mostra ricostruzioni troppo lente, il ripiego è una collisione AABB scritta a mano contro la griglia, senza motore fisico.

### Selezione del blocco

Il mirino usa un attraversamento della griglia voxel per voxel (algoritmo DDA di Amanatides e Woo) con portata di 5 blocchi. Restituisce il blocco colpito e la normale della faccia: rompere scrive 0 in quel blocco, piazzare scrive nel blocco adiacente lungo la normale. Non dipende dalla fisica, quindi si testa con unit test puri.

### Modifica di un blocco

1. `set_block(posizione, id)` aggiorna il byte nel chunk.
2. Il chunk viene segnato da ricostruire; se il blocco è sul bordo, anche il chunk vicino.
3. A fine frame si ricostruiscono mesh e collisione dei soli chunk segnati. Il piazzamento ricostruisce subito, prima della fisica, altrimenti il giocatore può entrare nella cella appena occupata.
4. Il salvataggio legge i blocchi direttamente dai chunk, quindi la modifica non va registrata altrove.

### Salvataggio

Un salvataggio deve sopravvivere a ogni aggiornamento del gioco. Per questo il file contiene il mondo intero e non dipende dal generatore del terreno, che cambierà con la 5b, né dal rumore di Godot, che può cambiare con la 4.8.

- Il file è `user://world.sav`, cioè `~/Library/Application Support/Godot/app_userdata/Viaggio ai confini del mondo/world.sav`. La cartella dipende dal nome del progetto, che quindi non si cambia.
- Formato binario: numero di versione u32 in testa, poi sezioni. Ogni sezione ha un'etichetta di 4 caratteri, la lunghezza in byte e il contenuto.
- Versione 2, quella attuale:
  - sezione `WRLD`: seed, chunk per lato e i 4 MB di blocchi compressi con Zstandard, circa 108 KB (3–4 ms per comprimere, 2 ms per decomprimere);
  - sezione `PLYR`: posizione del giocatore. Se al caricamento quella posizione è sotto il mondo, con i piedi sotto y = 0, o il corpo del giocatore occupa un blocco che si urta, il giocatore riparte dal punto di partenza e un messaggio lo dice. Così un salvataggio fatto dopo essere finiti dentro il terreno, come con il bug dei cinghiali corretto nella PR #34, resta giocabile.
- Una nuova sezione si aggiunge senza cambiare versione: chi legge salta le sezioni che non conosce, e una sezione mancante vale come valore di partenza. Cambiare il contenuto di una sezione esistente richiede una nuova versione.
- Ogni versione nuova continua a leggere tutte le precedenti. Un file di versione vecchia si converte al primo caricamento: si copia accanto come `world.sav.v<N>.bak` e si riscrive subito nella versione attuale.
- La versione 1 dell'MVP conteneva seed, posizione e solo i blocchi modificati. Si legge rigenerando la versione 1 del terreno, quella dell'MVP: un test ne fissa l'output.
- Gli ID dei blocchi sono scritti nel file e non si rinumerano mai: un blocco nuovo prende un ID libero.
- Per ogni versione c'è un file d'esempio in `test/save/fixtures/`, che i test caricano a ogni esecuzione della CI.
- La scrittura passa da un file temporaneo, così un salvataggio fallito lascia intatto il precedente.

Questa garanzia copre gli aggiornamenti del gioco, non la cancellazione della cartella né il passaggio a un altro Mac.

### Thread

La generazione avviene sul main thread dietro una schermata di caricamento, distribuita su più frame. La schermata mostra l'immagine con il nome del gioco, `assets/sfondo_iniziale.jpg`, su fondo nero, con l'avanzamento in basso. Quando una modifica tocca più chunk, il loro meshing gira in parallelo sul WorkerThreadPool di Godot e il main thread lo attende nello stesso frame; mesh e collisione si creano poi sul main thread. La validazione ha mostrato che, dopo qualche minuto di carico, il Mac scende di frequenza e la sola ricostruzione sul main thread superava RNF-04.

## Progettazione della sottofase 5a: sopravvivenza

La 5a aggiunge una modalità sopravvivenza accanto a quella creativa, senza toccare il motore voxel: salute, inventario, tempi di rottura e crafting sono logica di gioco sopra il ChunkManager.

### Modalità di gioco

- Il menu "Nuovo mondo" chiede la modalità: creativa, la scelta di partenza, o sopravvivenza. La modalità si salva con il mondo e non si cambia dopo.
- In creativa tutto resta com'è nell'MVP: hotbar fissa con 8 blocchi infiniti, rottura istantanea, nessun danno.
- In sopravvivenza valgono RF-20, RF-21, RF-25 e RF-26.

### Salute e respawn (RF-20)

- Il giocatore ha 20 punti salute, mostrati nell'HUD come una barra sopra la hotbar.
- Danno da caduta: il giocatore registra la quota più alta raggiunta da quando ha lasciato il terreno. All'atterraggio perde 1 punto per ogni blocco di caduta oltre i 3. È una funzione pura dell'altezza, quindi si testa senza fisica.
- A 0 punti compare una schermata "Sei caduto" con il pulsante Rinasci. Il giocatore rinasce al punto di partenza del mondo con la salute piena e tiene l'inventario.
- La salute si ricarica di 1 punto ogni 4 secondi. Senza fame (RF-27, Could) non c'è un altro modo per recuperarla. Con la 5c la ricarica dipende dalla fame.

### Inventario (RF-21)

- 8 posti nella hotbar e 24 nello zaino. Ogni posto tiene un solo tipo di oggetto: fino a 64 blocchi, oppure un solo strumento.
- Un oggetto è un blocco o uno strumento. I blocchi tengono il loro ID da 1 a 255; gli strumenti hanno ID propri in un registro degli oggetti separato, così i byte del mondo non cambiano.
- Un blocco rotto entra nel primo posto con lo stesso tipo e spazio libero, altrimenti nel primo posto vuoto. Se l'inventario è pieno il blocco va perso. L'erba rotta dà terra; le foglie e il vetro non danno nulla.
- Piazzare consuma un blocco dal posto selezionato nella hotbar. Se il posto è vuoto, il clic destro non fa nulla.
- Il tasto E apre l'inventario: libera il mouse e mette in pausa le azioni del giocatore. Un clic prende una pila e un secondo clic la posa, la scambia o la unisce.
- All'inizio di un mondo in sopravvivenza l'inventario è vuoto.

### Tempi di rottura (RF-25)

- In sopravvivenza si rompe tenendo premuto il clic sinistro. Se il mirino cambia blocco o il tasto si rilascia, il progresso si azzera.
- Il registro dei blocchi aggiunge la durezza di ogni tipo, in secondi a mani nude:

| Blocco | Mani nude | Piccone di legno | Piccone di pietra |
| --- | --- | --- | --- |
| Foglie, vetro | 0,3 s | 0,3 s | 0,3 s |
| Erba, terra, sabbia | 0,6 s | 0,6 s | 0,6 s |
| Tronco, assi | 1,5 s | 1,5 s | 1,5 s |
| Pietra | 4,0 s | 1,5 s | 0,8 s |

- Il blocco mirato mostra un'incrinatura in 4 stadi, disegnata come sovrapposizione sul blocco e non nella mesh del chunk: rompere non ricostruisce nulla finché il blocco non sparisce.

### Crafting (RF-26)

Le ricette sono una lista fissa nella schermata dell'inventario, senza griglia. Una ricetta si attiva se l'inventario contiene gli ingredienti; un clic la esegue, togliendo gli ingredienti e aggiungendo il risultato.

| Ricetta | Ingredienti | Risultato |
| --- | --- | --- |
| Assi | 1 tronco | 4 assi |
| Vetro | 4 sabbia | 1 vetro |
| Piccone di legno | 5 assi | 1 piccone di legno |
| Piccone di pietra | 2 assi e 3 pietra | 1 piccone di pietra |

I picconi non si consumano. Sono oggetti dell'inventario e agiscono solo quando sono selezionati nella hotbar.

### Salvataggio

La 5a aggiunge al formato una sezione `SURV` con la modalità, la salute e i 32 posti dell'inventario, ognuno come ID oggetto u16 e quantità u8. È una sezione nuova, quindi il formato resta alla versione 2: un file senza `SURV`, compresi quelli di versione 1, si carica come mondo creativo. Gli ID degli strumenti, come quelli dei blocchi, non si rinumerano mai.

### Materie prime

Le ricette usano tronchi e sabbia, quindi la 5a porta anche la versione 2 del terreno con alberi e sabbia (vedi "Generazione del terreno"). Senza, nessuna ricetta si può fare: il primo playtest della 5a lo ha mostrato.

### Texture

L'atlante 4 × 4 ha 6 caselle libere, quante ne servono: i 4 stadi dell'incrinatura e le icone dei due picconi. Sajmir le genera o le trova come le altre; fino ad allora si usano segnaposto.

### Rischi della 5a

Nessuno dei requisiti della 5a introduce un rischio tecnico nuovo: mesh, collisioni e dati del mondo non cambiano. Per questo la 5a non ha PoC e passa da questa analisi allo sviluppo.

| Rischio | Impatto | Mitigazione |
| --- | --- | --- |
| Danno da caduta sbagliato su scale, bordi o salti ripetuti | Medio | Funzione pura dell'altezza con unit test; scenari di caduta nel playtest |
| Interfaccia dell'inventario fragile con il mouse catturato | Medio | Stessa regola dell'HUD sul `mouse_filter`; test di integrazione con lo scene runner |
| Salvataggi precedenti non più leggibili | Medio | Sezione nuova nel formato, con i file d'esempio di ogni versione caricati dai test |

### Test e gate 5a

- Unit test: danno da caduta, inventario (aggiunta, consumo, pile piene, inventario pieno), ricette, tempi di rottura per blocco e strumento, sezione `SURV` salvata e ricaricata, file d'esempio senza `SURV` caricati come creativi.
- Test di integrazione: rompere un blocco in sopravvivenza lo mette nell'inventario, piazzarlo lo toglie.
- La prova di resistenza e la misura delle prestazioni restano valide e si ripetono: RNF-01 e RNF-04 non devono peggiorare.
- Playtest sul Mac con una checklist di sopravvivenza in `docs/validazione.md`.
- Gate 5a: RF-20 e RF-21 completi, RF-25 e RF-26 completi o rinviati da Sajmir, test verdi, playtest superato.

## Progettazione della sottofase 5b: il viaggio

La 5b dà al gioco un finale: trovare 6 gemme madre nei santuari sotterranei, strappare la settima al Drago dei Confini, posarle tutte sull'altare al bordo del mondo e sconfiggere il portatore di mondi che ne esce.

### Requisiti della 5b

| ID | Requisito | Priorità |
| --- | --- | --- |
| RF-22 | Sconfiggere il Drago dei Confini, che custodisce la settima gemma | Must |
| RF-23 | Trovare tutte e 7 le gemme madre | Must |
| RF-24 | Sconfiggere il portatore di mondi | Must |
| RF-29 | Combattimento corpo a corpo, con spada di legno e spada di pietra | Must |
| RF-30 | Schermata di vittoria; il salvataggio ricorda il progresso del viaggio | Should |

Il viaggio esiste solo nei mondi creati dopo la 5b: i mondi salvati prima contengono già tutto il terreno e non hanno santuari né altare. Per giocarlo serve un mondo nuovo.

### Il percorso

1. Il mondo ha 6 santuari, disposti in cerchio attorno al centro, a metà strada tra il centro e il bordo e a 60° l'uno dall'altro. Sopra ognuno, in superficie, c'è un obelisco di mattoni di pietra alto 5 blocchi, visibile da lontano; sotto, una scala scende fino a una stanza di 7 × 4 × 7 blocchi, 10–15 blocchi sotto la superficie. Al centro della stanza c'è un blocco gemma: rompendolo si ottiene la gemma.
2. Lungo un bordo del mondo c'è l'arena del drago: una piattaforma di pietra di 15 × 15 blocchi. Quando il giocatore ci sale, il Drago dei Confini si leva in volo. Sconfitto, lascia la Gemma del Confine.
3. Lungo il bordo opposto c'è l'Altare dei Confini, con 7 incavi. Clic destro sull'altare con tutte e 7 le gemme nell'inventario: le gemme si posano e il portatore di mondi appare accanto all'altare.
4. Sconfitto il portatore di mondi, compare la schermata di vittoria con il tempo di gioco. Con Continua si torna nel mondo e si può continuare a costruire.

| Gemma | Colore | Dove |
| --- | --- | --- |
| Rubino | Rosso | Santuario a nord |
| Smeraldo | Verde | Santuario a nord-est |
| Ossidiana | Nera | Santuario a sud-est |
| Oro | Giallo | Santuario a sud |
| Diamante | Azzurro | Santuario a sud-ovest |
| Ametista | Viola | Santuario a nord-ovest |
| Gemma del Confine | Argento | Lasciata dal Drago dei Confini |

### Combattimento (RF-29)

- Il clic sinistro su un boss entro 3,5 blocchi lo colpisce invece di rompere blocchi. Un colpo ogni 0,5 s: tenendo premuto il tasto si continua a colpire. Se il mirino prende anche un blocco, il boss ha la precedenza quando è più vicino del blocco.
- Danno per colpo: mano 1, piccone 2, spada di legno 3, spada di pietra 5. Un blocco o una gemma in mano colpisce come la mano.
- Nuove ricette: spada di legno da 3 assi, spada di pietra da 1 asse e 2 pietra.
- Le spade sono strumenti con ID 265 (legno) e 266 (pietra): non si impilano e non si piazzano. Per rompere i blocchi valgono come la mano.
- Un boss è un nodo che dichiara la sua scatola da colpire, se in quel momento si può colpire e quanti danni subisce. Il drago e il portatore di mondi lo estendono.
- I boss colpiscono il giocatore e lo spingono indietro: picchiata del drago 4 punti, carica del gigante 5, blocco scagliato 3. Se il giocatore muore rinasce al punto di partenza e il boss torna a piena salute; la Gemma del Confine e le gemme posate non si perdono.
- In creativa i boss non compaiono: il viaggio è della sopravvivenza.

### Drago dei Confini (RF-22)

- 60 punti salute. È fatto di cubi colorati, in attesa di un modello vero.
- Ciclo: vola in cerchio sopra l'arena, scende in picchiata verso il giocatore, resta a terra 3 secondi e riprende il volo. Si può colpire solo mentre è a terra.
- Vola solo sopra l'arena, che è aperta: non deve evitare blocchi. I blocchi che il giocatore costruisce sull'arena non lo fermano.
- Si sveglia, in sopravvivenza, quando il giocatore sta su un blocco di pietra dell'arena dentro il quadrato dell'arena. Nei mondi senza arena non compare mai. Sveglio, resta finché non è sconfitto: se il giocatore esce dall'arena, il drago continua il ciclo e atterra nel punto dell'arena più vicino a lui.
- Vola in cerchio con raggio 6 a 12 blocchi sopra l'arena per 6 secondi, scende in picchiata a 16 blocchi al secondo e risale a 8. La picchiata punta i piedi del giocatore, tenuti ad almeno 2 blocchi dal bordo dell'arena, e lo colpisce al massimo una volta: 4 danni e una spinta di 9 blocchi al secondo in orizzontale e 6 verso l'alto. Da terra si colpisce una scatola di 3,6 × 2,2 × 3,6 blocchi.
- Se il giocatore muore, il drago sparisce: risalendo sull'arena si sveglia di nuovo a piena salute.
- Sconfitto, il drago non ricompare e la Gemma del Confine entra nell'inventario. Se l'inventario è pieno, la gemma aspetta ed entra appena si libera un posto.

### Altare dei Confini (RF-23)

- In sopravvivenza il clic destro sull'altare usa l'altare e non piazza mai un blocco, qualunque cosa si abbia in mano.
- Con almeno una gemma di ogni tipo nell'inventario, il clic toglie una gemma per tipo: le 7 gemme sono posate, e il portatore di mondi appare. Le gemme si posano tutte insieme, non una alla volta.
- Senza tutte le gemme non succede nulla, e un messaggio per 3 secondi in alto sullo schermo elenca quelle che mancano. Con le gemme già posate, il messaggio lo dice.
- In creativa l'altare è un blocco come gli altri.

### Portatore di mondi (RF-24)

- Un gigante di blocchi alto 4 blocchi, con 80 punti salute: con la spada di pietra bastano 16 colpi. Nella prima prova, con 120 punti, non si riusciva a sconfiggerlo.
- Cammina sul terreno verso il giocatore con la stessa fisica del giocatore. Sale gradini di un blocco; se un muro lo ferma, lo rompe. Così non serve un pathfinding: il portatore di mondi si apre la strada.
- Vicino al giocatore colpisce a terra. Ogni 6 secondi strappa un blocco dal terreno accanto a sé e lo scaglia verso il giocatore.
- Rompe al massimo un blocco ogni 0,5 s, per restare entro RNF-04.
- Appare sulla piattaforma dell'altare, 1,5 blocchi a nord dell'altare, appena le gemme sono posate. Il corpo è largo 1,8 blocchi, e si colpisce sempre.
- Cammina a 3,5 blocchi al secondo. Quando il giocatore è a 2,5 blocchi o meno in orizzontale, e a meno di 3 in altezza, si ferma e alza il braccio. Dopo 1,2 s colpisce, se il giocatore è ancora a portata: 5 danni e una spinta di 10 blocchi al secondo in orizzontale e 5 verso l'alto. Il colpo successivo arriva almeno 3,5 s dopo il primo. Allontanandosi mentre alza il braccio, lo si evita.
- Ogni 6 secondi, se il giocatore non è a portata, toglie il blocco in cima alla colonna 2 blocchi dietro di sé e lo scaglia in linea retta, a 15 blocchi al secondo, dalla propria testa verso il centro del giocatore in quel momento. Il blocco è un cubo di 0,8 blocchi. Se tocca il giocatore fa 3 danni e una spinta di 6 blocchi al secondo in orizzontale e 4 verso l'alto. Sparisce quando colpisce il giocatore, entra in un blocco pieno o ha percorso 40 blocchi. Lo strappo conta come blocco rotto per il limite di 0,5 s, e l'altare non si strappa mai.
- I blocchi che rompe o scaglia sono persi: non lasciano nulla.
- Se il giocatore muore, il portatore di mondi sparisce. Le gemme restano posate. Quando il giocatore torna a 16 blocchi dall'altare o meno, in orizzontale, il portatore di mondi riappare al suo posto, a piena salute.
- Sconfitto, non ricompare e si apre la schermata di vittoria.

### Mondo: terreno versione 3

- I santuari, l'arena e l'altare sono una terza versione del terreno, generata dal seed. Le versioni 1 e 2 restano come sono.
- Come per gli alberi, ogni chunk disegna le parti delle costruzioni che lo toccano. Le costruzioni si disegnano dopo gli alberi e li sostituiscono dove si sovrappongono. Le posizioni dipendono dalla dimensione del mondo; il nord è −Z e l'est è +X.
- Santuario: la stanza ha pareti, pavimento e soffitto di mattoni di pietra. Il pavimento sta 10–15 blocchi sotto la superficie al centro del santuario, secondo il seed, e mai sotto lo strato 2. Il blocco gemma è al centro, sul pavimento. Una porta nella parete est apre una scala larga 1 e alta 4 che sale verso est di un blocco per colonna, finché sbuca in superficie. I gradini sono di mattoni di pietra, come le pareti e il soffitto della scala dove sono sotto terra. L'obelisco sta sulla superficie, sopra il centro della stanza.
- L'arena del drago sta sul bordo est, centrata sull'asse nord-sud, a 4 blocchi dal bordo. L'altare sta sul bordo ovest, nella stessa posizione. Est e ovest sono le due direzioni senza santuario.
- La piattaforma dell'arena è di pietra dell'arena, all'altezza media del terreno su cui poggia, e sopra l'aria è libera fino al cielo, alberi compresi. Nei 10 blocchi attorno il terreno sale o scende gradualmente fino all'altezza della piattaforma, così ci si arriva a piedi: senza raccordo, su 20 seed, il dislivello al bordo arrivava a 11 blocchi.
- L'altare è una piattaforma di mattoni di pietra di 7 × 7 blocchi, costruita come l'arena e con lo stesso raccordo, con il blocco altare al centro.
- Blocchi nuovi, con ID liberi: mattoni di pietra, pietra dell'arena, altare e i 6 blocchi gemma dei santuari. I mattoni di pietra non si rompono a mani nude: chi cerca un santuario scende dalle scale.
- Le gemme sono oggetti, non blocchi: non si piazzano. Hanno ID dopo quelli degli strumenti.

| Blocco | ID | Mani nude | Piccone di legno | Piccone di pietra | Dà |
| --- | --- | --- | --- | --- | --- |
| Mattoni di pietra | 9 | Non si rompe | 1,5 s | 0,8 s | Mattoni di pietra |
| Pietra dell'arena | 10 | 4,0 s | 1,5 s | 0,8 s | Pietra dell'arena |
| Altare | 11 | Non si rompe | Non si rompe | Non si rompe | Nulla |
| Blocchi gemma, dal rubino all'ametista | 12–17 | 1,5 s | 1,5 s | 1,5 s | La gemma |

- In sopravvivenza l'altare non si rompe, così il viaggio non si perde. In creativa si rompe come ogni blocco.
- Gemme: Rubino 258, Smeraldo 259, Ossidiana 260, Oro 261, Diamante 262, Ametista 263, Gemma del Confine 264. Si impilano come i blocchi.
- La hotbar della creativa resta con gli 8 blocchi dell'MVP.

### Salvataggio

Una nuova sezione `TRIP` registra il viaggio: drago sconfitto, gemme posate sull'altare, portatore di mondi sconfitto e tempo di gioco. Le gemme raccolte sono nell'inventario. Lo stato di un combattimento in corso non si salva: ricaricando, il boss ricomincia da capo. Come per `SURV`, il formato resta alla versione 2 e si aggiunge un file d'esempio nei test.

- `TRIP` si scrive solo in sopravvivenza, dopo `SURV` e prima di `WRLD`. Sono 5 byte: un u8 di indicatori e il tempo di gioco in secondi interi, u32.
- Indicatori: bit 0 drago sconfitto, bit 1 Gemma del Confine in attesa di un posto nell'inventario, bit 2 gemme posate, bit 3 portatore di mondi sconfitto. Gli altri bit sono 0.
- Un file con una sezione `TRIP` incoerente si rifiuta, come per `SURV`: un bit sconosciuto, la gemma in attesa o le gemme posate senza drago sconfitto, il portatore di mondi sconfitto senza gemme posate, una lunghezza diversa da 5.
- Un salvataggio senza `TRIP` comincia il viaggio da capo, con il tempo a zero.
- Ricaricando con le gemme posate e il portatore di mondi non sconfitto, il gigante riappare a piena salute quando il giocatore torna a 16 blocchi dall'altare, come dopo una morte.

### Schermata di vittoria (RF-30)

- Il tempo di gioco conta, in sopravvivenza, solo mentre si gioca: non durante il caricamento, la pausa, l'inventario aperto e le schermate di morte e di vittoria.
- Sconfitto il portatore di mondi, il gioco si ferma e la schermata mostra "Hai raggiunto i confini del mondo", il tempo di gioco e il pulsante Continua. Il tempo si scrive "12 min 05 s", oppure "1 h 02 min 05 s" da un'ora in su.
- Continua chiude la schermata e si torna a giocare nello stesso mondo. Il tempo continua a contare. La schermata non si riapre più, nemmeno ricaricando.

### Texture

Servono i mattoni di pietra, la pietra dell'arena, l'altare, i 6 blocchi gemma, le 7 icone delle gemme e le 2 spade: 18 caselle. L'atlante passa da 4 × 4 a 8 × 8 caselle, cioè 128 × 128 pixel; fino alle immagini di Sajmir si usano segnaposto. Le 16 caselle esistenti tengono il loro numero e occupano le prime due righe; seguono mattoni di pietra (16), pietra dell'arena (17), altare (18), i 6 blocchi gemma (19–24), le 7 gemme (25–31), spada di legno (32) e spada di pietra (33). I boss sono cubi colorati.

### Rischi e PoC della 5b

| Rischio | Impatto | Mitigazione |
| --- | --- | --- |
| Il volo del drago non è giocabile: picchiate che mancano il giocatore, drago che resta incastrato o non torna in volo | Alto | PoC 5 |
| Il portatore di mondi si blocca tra colline e alberi, o rompendo blocchi supera RNF-04 | Alto | PoC 6 |
| Santuari, arena e altare rallentano la generazione oltre RNF-03 | Basso | Stessa tecnica degli alberi; misura nei test |
| Colpire un boss e rompere un blocco con lo stesso clic si confondono | Medio | Il boss ha la precedenza se è più vicino del blocco mirato; test di integrazione |

| PoC | Cosa dimostra | Criterio di successo | Esito |
| --- | --- | --- | --- |
| PoC 5: drago in volo | Ciclo volo, picchiata, atterraggio e decollo sopra un'arena; colpi del giocatore solo a terra | 50 cicli di fila senza blocchi; il drago si sconfigge in un combattimento di prova; 60 FPS | Superato |
| PoC 6: gigante tra i blocchi | Inseguimento sul terreno con alberi, salita dei gradini, muri rotti | Raggiunge il giocatore da 100 blocchi di distanza su 10 seed senza bloccarsi; ogni blocco rotto entro RNF-04 | Superato; RNF-04 sulla mediana, come al gate 4 |

**Gate dei PoC della 5b approvato da Sajmir il 25 novembre 2026.** I due PoC non cambiano il design. Misure e comandi sono nei README di `poc/poc5_dragon` e `poc/poc6_giant` e in [validazione.md](validazione.md).

### Test e gate 5b

- Unit test: danni e ricette delle spade, stati del drago e del gigante, generazione di santuari, arena e altare, sezione `TRIP`.
- Test di integrazione: un colpo al boss non rompe blocchi; posare le 7 gemme evoca il portatore di mondi; la vittoria si salva.
- Misura delle prestazioni durante i due combattimenti: 60 FPS a 1080p.
- Playtest sul Mac: il viaggio completo, dalle gemme alla vittoria, con salvataggi a metà.
- Gate 5b: RF-22, RF-23, RF-24 e RF-29 completi, test verdi, viaggio completo nel playtest.

**Gate 5b approvato da Sajmir il 30 novembre 2026.** RF-22, RF-23, RF-24, RF-29 e RF-30 sono completi, con 349 test verdi. Il playtest è in [validazione.md](validazione.md). La misura dei 60 FPS durante i due combattimenti, fatta dopo il gate con `tools/qa/fight_perf.tscn`, dà un frame mediano di 6,9 ms: il dettaglio è in [validazione.md](validazione.md).

## Progettazione della sottofase 5c: fame, notte e nemici

La 5c rende la sopravvivenza più viva: bisogna mangiare, il giorno si alterna alla notte e nel mondo si incontrano animali ostili, più forti di notte. Fame e cinghiali valgono solo in sopravvivenza; il ciclo giorno/notte anche in creativa.

**Gate di analisi della 5c approvato da Sajmir il 1° dicembre 2026.**

### Fame (RF-27)

- Il giocatore ha 20 punti fame, mostrati come una barra accanto a quella della salute. Un mondo nuovo, e ogni rinascita, parte con la fame piena.
- Si perde 1 punto fame ogni 30 secondi di gioco: da pieno a vuoto servono 10 minuti. Il tempo conta come il tempo di gioco della 5b, quindi non in pausa né con l'inventario aperto.
- La salute si ricarica di 1 punto ogni 4 secondi solo con la fame a 10 o più.
- A fame 0 si perde 1 punto salute ogni 8 secondi, fino a 1 punto: la fame indebolisce ma non uccide.
- Si mangia con il clic destro, tenendo il cibo selezionato nella hotbar, se la fame non è piena: si consuma un cibo e la fame sale, al massimo fino a 20. Mangiare è istantaneo.

| Cibo | ID | Fame | Dove si trova |
| --- | --- | --- | --- |
| Mela | 267 | +4 | Rompendo le foglie, 1 volta su 8; prima le foglie non davano nulla |
| Carne di cinghiale | 268 | +8 | Lasciata dai cinghiali selvatici, di giorno e di notte |

- Il cibo è un oggetto, non un blocco: non si piazza e si impila fino a 64.

### Ciclo giorno/notte (RF-11)

- Un giorno completo dura 20 minuti di gioco: 13 di giorno e 7 di notte. Alba e tramonto durano 1 minuto ciascuno, e in quel minuto la luce passa gradualmente da un livello all'altro.
- Il sole si muove da est a ovest durante il giorno. Di notte la luce del sole e quella ambientale scendono al 10% di quelle del giorno, con una tinta blu, e il cielo si scurisce: si vede a stento. Il gioco non ha torce né luce per singolo blocco.
- Il ciclo vale in creativa e in sopravvivenza. Il tempo scorre solo mentre si gioca, come il tempo di gioco della 5b. Un mondo nuovo comincia al mattino, 1 minuto dopo l'alba.
- Il giorno comincia con l'alba, al secondo 0: alba 0–60 s, pieno giorno 60–720 s, tramonto 720–780 s, notte 780–1200 s. È notte quando la luce è sotto la metà, cioè dalla metà del tramonto alla metà dell'alba successiva: da 750 s a 30 s.
- Di giorno il sole sale da est, passa alto verso sud e tramonta a ovest. Di notte la stessa luce, fioca e blu, fa lo stesso giro come una luna.

### Nemici: i cinghiali selvatici (RF-28)

- Animali ostili originali, fatti di cubi colorati come i boss: larghi 0,9 blocchi, alti 1. Si colpiscono come i boss, con le stesse armi e gli stessi danni: mano 1, piccone 2, spada di legno 3, spada di pietra 5. Sconfitti, lasciano 1 carne di cinghiale nell'inventario, che si perde se l'inventario è pieno.
- Esistono in due forme:

| Forma | Quando compare | Salute | Danno | Colpi di spada di pietra per sconfiggerlo |
| --- | --- | --- | --- | --- |
| Cinghiale diurno | Di giorno | 10 | 2 | 2 |
| Cinghiale notturno | Di notte | 30 | 3 | 6 |

- **Comportamento:** vaga a caso, a 2 blocchi al secondo, finché il giocatore è oltre 12 blocchi. Entro 12 blocchi lo carica, a 4,5 blocchi al secondo. Toccando il giocatore gli fa il danno della sua forma e lo spinge indietro, poi aspetta 1,5 s prima di poter colpire ancora.
- **Movimento:** usa la fisica del giocatore e salta i gradini di un blocco. A differenza del portatore di mondi non rompe blocchi: un muro di due blocchi lo ferma. Così il giocatore si può proteggere costruendo.
- **Comparsa:** in sopravvivenza ci sono al massimo 8 cinghiali. Ogni 10 secondi, se sono meno di 8, ne compare uno su un blocco d'erba tra 24 e 40 blocchi dal giocatore, mai sulle piattaforme dell'arena e dell'altare. Non compaiono durante uno scontro con un boss. La forma dipende dall'ora in cui compare: all'alba e al tramonto un cinghiale già in campo non cambia forma.
- **Scomparsa:** un cinghiale oltre 64 blocchi dal giocatore sparisce. I cinghiali non si salvano: ricaricando, il mondo si ripopola da capo. Alla rinascita, come i boss, i cinghiali in campo spariscono.
- Le distanze di comparsa, carica e scomparsa si misurano in orizzontale. Vagando, un cinghiale cambia direzione a caso ogni 2–5 secondi.

### Salvataggio

Due sezioni nuove, prima di `WRLD`. Il formato resta alla versione 2 e si aggiunge un file d'esempio nei test.

- `FOOD`, solo in sopravvivenza, dopo `TRIP`: 1 byte con i punti fame. Un file con un valore oltre 20 si rifiuta. Senza `FOOD` la fame è piena.
- `TIME`, in entrambe le modalità: i secondi trascorsi nel giorno corrente, u16 da 0 a 1199. Un valore oltre si rifiuta. Senza `TIME` il mondo riparte al mattino.

### Texture

Servono le icone della mela (casella 34) e della carne (35); fino alle immagini di Sajmir si usano segnaposto. I cinghiali sono fatti di cubi colorati: bruno quello diurno, grigio scuro con gli occhi rossi quello notturno, che si distingue anche nel buio.

### Rischi della 5c

| Rischio | Impatto | Mitigazione |
| --- | --- | --- |
| Un cinghiale resta incastrato tra gli alberi o in una buca | Basso | Il movimento è quello del portatore di mondi, già provato dal PoC 6, ma senza rompere blocchi. Un cinghiale bloccato non rompe il gioco: sparisce quando ci si allontana |
| Otto corpi fisici in più abbassano il frame rate | Basso | Misura con `tools/qa/fight_perf` esteso ai cinghiali |
| La notte è così scura che non si gioca | Medio | Il 10% di luce si regola nel playtest; le torce restano fuori scope |
| La fame rende troppo difficile la lotta con il portatore di mondi | Medio | Le mele si trovano dappertutto; numeri da regolare nel playtest, come per il gigante |

Non serve un PoC: nessuno dei rischi tecnici è nuovo, e il ciclo giorno/notte cambia solo la luce della scena.

### Test e gate 5c

- Unit test: calo della fame, ricarica della salute legata alla fame, fame a zero che non uccide, cibo e mele dalle foglie, ore e luce del ciclo giorno/notte, stati e attacco dei cinghiali, forma secondo l'ora, regole di comparsa e scomparsa, sezioni `FOOD` e `TIME` e file d'esempio.
- Test di integrazione: mangiare con il clic destro; un cinghiale sconfitto lascia la carne; in creativa non compaiono cinghiali.
- Misura delle prestazioni con 8 cinghiali in campo: 60 FPS a 1080p.
- Playtest sul Mac: una partita di almeno un giorno completo, 20 minuti, in sopravvivenza, mangiando e combattendo i cinghiali di giorno e di notte.
- Gate 5c: RF-11, RF-27 e RF-28 completi, test verdi, playtest superato.

**Gate 5c approvato da Sajmir il 3 dicembre 2026.** RF-11, RF-27 e RF-28 sono completi, con 430 test verdi. Con 8 cinghiali in campo un frame mediano costa 5,4 ms a 1080p. Il playtest e le misure sono in [validazione.md](validazione.md).

### Decisioni di Sajmir

- [x] Il nemico è il cinghiale selvatico, in due forme: diurna con 10 punti salute e 2 danni, notturna con 30 punti salute e 3 danni
- [x] I cinghiali subiscono i danni delle armi come i boss
- [x] Al massimo 8 cinghiali
- [x] La fame non uccide: si ferma a 1 punto salute
- [x] Il ciclo giorno/notte (RF-11) entra nella 5c: 20 minuti, notte molto scura
- [x] I cinghiali compaiono sempre, di giorno e di notte, nella forma dell'ora

## Progettazione della sottofase 5d: costruire e addomesticare

La 5d dà al giocatore di che costruire una casa, illuminarla di notte e recintare un cinghiale amico; alla fine del viaggio le gemme tornano a lui. Parte dopo il gate 5c. **Gate di analisi della 5d approvato da Sajmir il 5 dicembre 2026.**

### Ricette (RF-33)

Si aggiungono alla lista dell'inventario, dopo le spade, nell'ordine della tabella.

| Ricetta | Ingredienti | Risultato |
| --- | --- | --- |
| Torcia | 2 assi | 4 torce |
| Mattoni di pietra | 2 pietra e 1 sabbia | 5 mattoni di pietra |
| Ciotola | 3 tronchi | 1 ciotola |
| Zuppa di mele | 2 mele e 1 ciotola | 1 zuppa di mele |
| Staccionata | 5 assi | 10 staccionate |

- La ciotola e la zuppa sono oggetti, non blocchi: si impilano fino a 64 e non si piazzano.
- La zuppa serve solo ad addomesticare e non si mangia; la ciotola torna nell'inventario quando la zuppa si usa, e si perde se l'inventario è pieno.
- I mattoni di pietra sono il blocco già esistente: a mano non si rompono, con un piccone sì.

| Oggetto o blocco | ID |
| --- | --- |
| Torcia, in piedi | blocco 18 |
| Torcia, su una parete a nord, est, sud, ovest | blocchi 19–22 |
| Staccionata | blocco 23 |
| Blocco della Gemma del Confine | blocco 24 |
| Ciotola | oggetto 269 |
| Zuppa di mele | oggetto 270 |

Le quattro torce a parete sono blocchi distinti perché un blocco è un solo byte e non ha spazio per l'orientamento. Nell'inventario esiste solo la torcia: rotta, ogni torcia ridà una torcia.

### Torce (RF-34)

- Il clic destro con la torcia sulla faccia superiore di un blocco la piazza in piedi; su una faccia laterale la appoggia alla parete. Sotto un blocco non si piazza.
- La torcia non è solida: il giocatore e i cinghiali ci passano attraverso, e il mirino la seleziona per romperla. Si rompe subito, a mano, come le foglie.
- Se il giocatore rompe il blocco che la regge, la torcia cade e torna nel suo inventario. Se lo rompe il portatore di mondi, la torcia si perde, come i blocchi che lui rompe.
- Si vede come un bastoncino di legno largo 2/16 di blocco e alto 10/16, con la punta accesa, inclinato verso la parete se è appoggiato.
- Fa luce: una luce calda puntiforme con raggio di 8 blocchi, senza ombre. Per le prestazioni sono accese solo le 16 torce più vicine al giocatore, ricalcolate quando il giocatore cambia blocco o una torcia si piazza o si rompe. Di notte basta una torcia a illuminare una stanza.
- Torce e staccionate ci sono anche in creativa: la hotbar creativa passa da 8 a 10 blocchi, con la torcia e la staccionata dopo il vetro, e si sceglie con i tasti da 1 a 0 o con la rotella. La hotbar della sopravvivenza resta di 8 caselle, le prime dell'inventario.

### Staccionate (RF-35)

- Un paletto centrale largo 4/16 di blocco, alto un blocco, con due assi orizzontali verso ogni vicino che sia una staccionata o un blocco pieno. La forma si calcola dai vicini al momento del meshing, non si salva.
- Come collisione occupa l'intera cella ed è alta 1,5 blocchi. I cinghiali non la scavalcano, perché non provano a saltarla: un recinto chiuso tiene dentro un cinghiale. Il giocatore sì: con la fisica a 60 tick il suo salto arriva a circa 1,54 blocchi, non agli 1,47 del calcolo, e Sajmir ha scelto di lasciarglielo fare.
- Si rompe in 1,5 s a mano, come le assi, e ridà una staccionata. Il portatore di mondi la rompe come ogni blocco.
- La texture è quella delle assi.

### Cinghiali addomesticati (RF-36)

- Il clic destro con la zuppa di mele, mirando un cinghiale selvatico entro 3,5 blocchi come per colpirlo, lo addomestica: la zuppa si consuma, il cinghiale non attacca più il giocatore e mostra un collare rosso. Vale per entrambe le forme, che restano quelle della comparsa.
- **Segue** il giocatore: oltre 4 blocchi cammina verso di lui, alla velocità della carica; entro 3 si ferma. Salta i gradini come i selvatici e si ferma davanti alle staccionate e ai muri di due blocchi. Oltre 32 blocchi, per esempio dopo una rinascita, ricompare accanto al giocatore.
- **Difende**: quando un cinghiale selvatico è a 10 blocchi dal giocatore o meno, il cinghiale addomesticato più vicino lo carica e lo colpisce al contatto con il danno della sua forma, una volta ogni 1,5 s, finché è sconfitto. Un selvatico sconfitto così lascia comunque la carne al giocatore.
- I selvatici attaccano solo il giocatore, non i cinghiali addomesticati. I boss non li attaccano. Il giocatore non li può colpire: i suoi colpi li attraversano. Quindi un cinghiale addomesticato non muore.
- Al massimo 4 cinghiali addomesticati; oltre, la zuppa non ha effetto e un messaggio lo dice. Non contano negli 8 selvatici.
- Non spariscono oltre 64 blocchi né alla rinascita, e si salvano.

### Le gemme della vittoria (RF-37)

- Sconfitto il portatore di mondi, il giocatore riceve le 7 gemme, una per tipo. Se l'inventario non ha posto, le gemme che mancano arrivano appena si libera spazio, come la Gemma del Confine del drago.
- Da quel momento le gemme si piazzano con il clic destro come blocchi: ogni gemma madre come il suo blocco gemma, la Gemma del Confine come un blocco nuovo, il blocco della Gemma del Confine. Prima della vittoria le gemme non si piazzano.
- Un blocco gemma rotto ridà la sua gemma, in 1,5 s, come oggi. Il blocco della Gemma del Confine fa lo stesso.
- Sull'altare le gemme restano posate: il clic destro sull'altare continua a dire che lo sono, e non chiama un altro gigante.
- Un salvataggio in cui il portatore di mondi era già sconfitto prima della 5d riceve le 7 gemme al primo caricamento.

### Meshing e collisione

Torce e staccionate sono i primi blocchi che non sono cubi.

- Il registro dei blocchi distingue i blocchi a cubo dai blocchi con forma. Un blocco con forma non nasconde le facce dei vicini.
- Le forme si emettono come piccoli parallelepipedi nella superficie trasparente della mesh, con le stesse texture dell'atlante. Nessuna allocazione in più nel ciclo caldo: i parallelepipedi di ogni forma sono costanti.
- La collisione dei chunk oggi nasce dalle facce della mesh. Le facce delle torce si escludono; per ogni staccionata si aggiunge un parallelepipedo alto 1,5 blocchi. Il salto dei cinghiali e del portatore di mondi tiene conto dell'altezza delle staccionate.

### Salvataggio

Due sezioni nuove, solo in sopravvivenza, prima di `WRLD`. Il formato resta alla versione 2 e si aggiunge un file d'esempio. I blocchi nuovi entrano in `WRLD` con i loro ID, senza cambiarla.

- `PETS`: il numero dei cinghiali addomesticati, u8 da 0 a 4, poi per ognuno la forma u8 e la posizione dei piedi in tre float. Un numero oltre 4, una forma sconosciuta o una lunghezza che non torna si rifiutano. Senza `PETS` non ci sono cinghiali addomesticati.
- `GIFT`: 1 byte, un bit per ognuna delle 7 gemme della vittoria ancora da consegnare. Senza `GIFT`, se il portatore di mondi è sconfitto, le 7 gemme sono tutte da consegnare; altrimenti nessuna.

### Texture

Servono la torcia (casella 36), la ciotola (37), la zuppa di mele (38) e il blocco della Gemma del Confine (39). La staccionata usa le assi. Fino alle immagini di Sajmir si usano segnaposto. Il collare del cinghiale è un cubo colorato.

### Rischi e PoC della 5d

| Rischio | Impatto | Mitigazione |
| --- | --- | --- |
| I blocchi con forma rallentano il meshing, il rischio principale del progetto | Alto | PoC 7 prima dello sviluppo |
| 16 luci puntiformi abbassano il frame rate | Medio | PoC 7; luci senza ombre; il numero si abbassa se la misura lo chiede |
| La collisione alta 1,5 delle staccionate non combacia con la mesh o fa inciampare | Medio | Unit test sulla collisione, come per il giocatore nella fase 1 |
| Il cinghiale che segue resta incastrato | Basso | Oltre 32 blocchi ricompare accanto al giocatore |

**PoC 7: blocchi con forma e luci.** Un progetto Godot separato, sul mondo di 16 × 16 chunk:

- un chunk pieno di torce e staccionate si ricostruisce entro RNF-04;
- il mondo intero con 200 torce e 200 staccionate sparse si genera entro RNF-03;
- con 16 luci accese a 1080p il frame resta sotto i 16,7 ms.

Se il PoC fallisce cambia il design: per esempio torce senza luce vera, o staccionate a cubo.

**Gate del PoC 7 approvato da Sajmir il 4 dicembre 2026.** Il PoC non cambia il design; lo sviluppo riprende la sua soluzione:

- un blocco con forma è una sola voce del meshing, con la variante della sua forma: 5 torce e 64 staccionate, secondo i lati con un'asse e le facce di collisione coperte;
- la collisione prende le facce dei cubi e una scatola alta 1,5 per staccionata, senza le facce coperte da un'altra staccionata o da un blocco pieno; le torce non ne hanno;
- le forme si costruiscono in 4 parti in parallelo, divise per numero; gli indici dei triangoli si copiano da una lista fatta una volta.

Misure in finestra a 1080p: un chunk coperto di staccionate si ricostruisce in 8,2 ms di mediana, 4 strati di file di staccionate e torce in 12,9 ms; il mondo con le forme sparse è pronto in 2,20 s; con 16 luci il frame ha una mediana di 10,5 ms. Supera RNF-04 solo un blocco di 1.024 staccionate unite, 16 × 16 × 4: 18,7 ms di mediana, caso estremo accettato da Sajmir.

### Test e gate 5d

- Unit test: ricette nuove, piazzamento e caduta delle torce, scelta delle 16 torce accese, forma delle staccionate secondo i vicini, collisione alta 1,5, cinghiale addomesticato che segue e difende, gemme da consegnare, gemme piazzate e rotte, sezioni `PETS` e `GIFT` e file d'esempio, salvataggi vecchi con il gigante sconfitto.
- Test di integrazione: addomesticare con il clic destro; la hotbar creativa con 10 blocchi e i tasti da 1 a 0; un recinto di staccionate tiene dentro un cinghiale; alla vittoria arrivano le 7 gemme.
- Misura delle prestazioni con 16 torce accese e 4 cinghiali addomesticati: 60 FPS a 1080p.
- Playtest sul Mac: costruire una casa di mattoni con torce, passarci una notte, addomesticare un cinghiale e recintarlo, salvare e ricaricare; vincere e piazzare le 7 gemme.
- Gate di analisi della 5d, poi gate del PoC 7, poi gate 5d: RF-33–37 completi, test verdi, playtest superato.

**Gate 5d approvato da Sajmir il 7 dicembre 2026.** RF-33, RF-34, RF-35, RF-36 e RF-37 sono completi, con 504 test verdi. Di notte, con 16 torce accese e 4 cinghiali addomesticati, un frame mediano costa 11,2 ms a 1080p. Il playtest e le misure sono in [validazione.md](validazione.md).

### Decisioni di Sajmir

- [x] La torcia si piazza e fa luce
- [x] Il cinghiale addomesticato segue e difende il giocatore
- [x] La staccionata è fatta di paletti che si uniscono, alta 1,5 come collisione
- [x] Alla vittoria le 7 gemme si piazzano come blocchi gemma
- [x] La zuppa non si mangia e la ciotola torna indietro
- [x] Al massimo 4 cinghiali addomesticati
- [x] Torce e staccionate anche in creativa: la hotbar creativa passa a 10 blocchi
- [x] Il giocatore può scavalcare le staccionate con un salto; i cinghiali no

## Progettazione della sottofase 5e: l'acqua

La 5e porta l'acqua nel mondo: laghi nelle valli dei mondi nuovi, un secchio per spostarla e il nuoto. **Gate di analisi della 5e approvato da Sajmir l'11 dicembre 2026**, con le proposte dell'analisi.

### Il blocco d'acqua (RF-38)

- Blocco 25. L'acqua è ferma: non scorre e non si spande. Un lago scavato di lato non si svuota, e un blocco rotto accanto all'acqua lascia un buco asciutto.
- È semitrasparente, azzurra: attraverso si vede il fondo. Ha una casella propria dell'atlante e un materiale suo, con trasparenza vera, diverso da quello di vetro e foglie, che sono pieni o vuoti pixel per pixel.
- Tra due blocchi d'acqua non c'è faccia. Un blocco pieno nasconde la faccia dell'acqua che tocca; l'acqua non nasconde le facce dei blocchi accanto, così il fondo del lago si vede.
- Non si urta: il giocatore, i cinghiali e il portatore di mondi ci entrano. Il mirino la attraversa, così si rompe e si piazza sul fondo come all'asciutto; solo il secchio vuoto la prende di mira.
- Un blocco piazzato in una cella d'acqua la sostituisce. Una torcia non si piazza nell'acqua.
- Con la testa sott'acqua la vista si tinge d'azzurro.

### Laghi (RF-39)

- Nei mondi nuovi ogni cella d'aria fino al livello dell'acqua, sopra il terreno, è acqua. Il livello dell'acqua è y = 24, l'altezza sotto la quale il terreno è già di sabbia: i laghi hanno il fondo e la riva di sabbia.
- Santuari, arena e altare restano asciutti: le loro colonne non hanno acqua, e un lago accanto si ferma al loro bordo come un muro d'acqua.
- Il punto di partenza è sulla terraferma: se la colonna centrale è un lago, si parte dalla colonna asciutta più vicina.
- I cinghiali compaiono solo sull'erba, quindi mai nell'acqua.
- Il terreno passa alla versione 4. I mondi salvati non cambiano, perché il salvataggio contiene tutti i blocchi; i test fissano l'output della versione 4 come delle precedenti.

### Secchio (RF-40)

| Ricetta | Ingredienti | Risultato |
| --- | --- | --- |
| Secchio | 3 assi | 1 secchio vuoto |

- Il secchio vuoto (oggetto 271) e il secchio d'acqua (oggetto 272) non si impilano.
- Il clic destro con il secchio vuoto su un blocco d'acqua entro la portata lo raccoglie: la cella diventa aria e il secchio si riempie. Il clic destro con il secchio d'acqua su una faccia versa l'acqua nella cella accanto, se è aria, e il secchio torna vuoto.
- In creativa l'acqua è un blocco della hotbar: l'undicesima casella, dopo la staccionata, scelta con la rotella perché i tasti arrivano a 0.

### Nuotare (RF-41)

- Il giocatore è nell'acqua quando il suo corpo tocca un blocco d'acqua. Nell'acqua si muove a 3 blocchi al secondo invece di 5, affonda piano a 2 blocchi al secondo, e con Spazio risale a 4 blocchi al secondo. Appena fuori dall'acqua con Spazio premuto, contro il bordo, fa un salto normale: sale su una riva alta fino a un blocco sopra l'acqua.
- Cadere nell'acqua non fa danno: la caduta si misura dal punto in cui si esce dall'acqua.
- In volo, in creativa, l'acqua non cambia nulla.
- I cinghiali e il portatore di mondi non nuotano, camminano sul fondo e non annegano.

### Aria (RF-42)

Solo in sopravvivenza.

- L'aria vale 10 punti. Con la testa sott'acqua cala di 1 punto al secondo; a zero si perdono 2 punti salute al secondo, i primi dopo un secondo intero senz'aria, fino alla morte, poi si rinasce come per una caduta. Fuori dall'acqua l'aria torna piena in 2 secondi.
- Una barra d'aria compare sopra quelle di salute e fame solo quando l'aria non è piena.
- L'aria non si salva: al caricamento è piena.

### Meshing e salvataggio

- L'acqua è una terza superficie della mesh del chunk, dopo quella opaca e quella trasparente, con il suo materiale. Le sue facce non entrano nella collisione, come quelle delle torce.
- Nessuna sezione nuova del salvataggio: l'acqua è un blocco di `WRLD` e i secchi sono oggetti dell'inventario.

### Texture

Servono l'acqua (casella 40), il secchio vuoto (41) e il secchio d'acqua (42). Fino alle immagini di Sajmir si usano segnaposto.

### Rischi e PoC della 5e

| Rischio | Impatto | Mitigazione |
| --- | --- | --- |
| La trasparenza vera dell'acqua costa troppo a 1080p: grandi superfici d'acqua disegnate sopra il fondo | Alto | PoC 8 prima dello sviluppo |
| I laghi moltiplicano le facce del fondo e rallentano il meshing e la generazione | Medio | PoC 8; il fondo è di sabbia e le facce tra acqua e acqua non esistono |
| L'ordine di disegno della trasparenza mostra artefatti tra acqua, vetro e foglie | Medio | PoC 8 |
| Il nuoto fa incastrare il giocatore sulla riva | Basso | Test di integrazione e playtest |

**PoC 8: l'acqua.** Un progetto Godot separato, sul mondo di 16 × 16 chunk con i laghi:

- il mondo con i laghi si genera entro RNF-03;
- un chunk di lago si ricostruisce entro RNF-04;
- guardando un lago grande a 1080p il frame resta sotto i 16,7 ms;
- acqua, vetro e foglie insieme non mostrano artefatti visibili, verificato da Sajmir.

Se il PoC fallisce cambia il design: per esempio un'acqua opaca, o laghi più piccoli.

**Gate del PoC 8 approvato da Sajmir il 12 dicembre 2026.** Il PoC non cambia il design; lo sviluppo riprende la sua soluzione: l'acqua ha un bit proprio nelle voci del meshing e una terza superficie della mesh, con un materiale a trasparenza vera e senza culling delle facce, e fuori dalla collisione; ogni superficie del chunk ha il suo materiale. Misure in finestra a 1080p: il mondo con i laghi è pronto in 1,82 s; un chunk di lago si ricostruisce in 5,3 ms di mediana; guardando un lago il frame mediano è di 6,5 ms, e sopra un mare di prova di 64 × 64 blocchi profondo fino a y = 40 di 8,8 ms. Sajmir non ha visto artefatti tra acqua, vetro e foglie.

### Test e gate 5e

- Unit test: facce dell'acqua e superficie propria, collisione senza acqua, generazione dei laghi deterministica e lontana dai santuari, punto di partenza asciutto, ricetta e uso del secchio, velocità nell'acqua, aria e annegamento.
- Test di integrazione: raccogliere e versare con il secchio; nuotare e uscire sulla riva; annegare e rinascere; i mondi salvati prima della 5e non cambiano.
- Misura delle prestazioni guardando un lago: 60 FPS a 1080p.
- Playtest sul Mac: trovare un lago, nuotare, restare sott'acqua fino a perdere salute, raccogliere e versare l'acqua, salvare e ricaricare.
- Gate di analisi della 5e, poi gate del PoC 8, poi gate 5e: RF-38–42 completi, test verdi, playtest superato.

**Gate 5e approvato da Sajmir il 24 dicembre 2026.** RF-38, RF-39, RF-40, RF-41 e RF-42 sono completi, con 570 test verdi. Guardando un lago un frame mediano costa 10,1 ms a 1080p, e sott'acqua 8,9 ms. Il playtest e le misure sono in [validazione.md](validazione.md).

### Decisioni di Sajmir

- [x] Laghi generati nei mondi nuovi; l'acqua si può anche piazzare
- [x] L'acqua è ferma
- [x] In sopravvivenza l'acqua si prende e si versa con un secchio
- [x] Si nuota e si può annegare: barra d'aria in sopravvivenza
- [x] Livello dell'acqua a y = 24, con fondo e riva di sabbia
- [x] Secchio da 3 assi
- [x] Acqua all'undicesima casella della hotbar creativa, scelta con la rotella
- [x] Nell'acqua 3 blocchi al secondo, si affonda a 2 e si risale a 4
- [x] Cinghiali e portatore di mondi camminano sul fondo e non annegano
- [x] Aria di 10 secondi, poi 2 punti salute al secondo; torna piena in 2 secondi

## Comodità dopo la fase 2

### Finestra (RF-31)

- All'avvio la finestra è ingrandita a tutto lo schermo disponibile, con la barra del titolo.
- F11 passa al tutto schermo e, premuto di nuovo, torna alla finestra ingrandita. Funziona ovunque: menu, partita, pausa e schermate.
- Gli strumenti di `tools/qa/` impostano da soli la finestra a 1920 × 1080, come prima.

### Bussola (RF-32)

- In alto a sinistra, in creativa e in sopravvivenza, una riga mostra la direzione in cui guarda il giocatore e la posizione dei suoi piedi, per esempio "Nord-est · 140, 31, 98".
- La direzione è una delle 8 tra Nord, Nord-est, Est, Sud-est, Sud, Sud-ovest, Ovest e Nord-ovest. Il nord è −Z e l'est è +X, come per il terreno. Le coordinate sono x, y e z del blocco dei piedi.
- Con le coordinate si trovano l'arena, sul bordo est a metà dell'asse nord-sud, e l'altare, sul bordo ovest.

## Volo in creativa (RF-10)

Richiesto da Sajmir dopo il gate 5d. **Gate di analisi del volo approvato da Sajmir il 7 dicembre 2026.** Solo in creativa: in sopravvivenza il tasto non fa nulla.

- Il tasto F attiva il volo e, premuto di nuovo, lo spegne.
- In volo non c'è gravità. WASD muove a 10 blocchi al secondo, il doppio del passo. Spazio sale e Maiuscole, sinistro o destro, scende, a 6 blocchi al secondo; senza tasti si resta alla stessa quota.
- La collisione resta: in volo i blocchi non si attraversano, e i bordi del mondo fermano come a piedi. In alto si sale fino ad avere i piedi a y = 80, 16 blocchi sopra il blocco più alto che si può piazzare.
- Scendendo con Maiuscole e toccando terra, il volo finisce e si torna a camminare. Attivato da fermi a terra, il volo resta finché non si scende di nuovo a terra.
- La bussola aggiunge "in volo" alla sua riga, per esempio "Nord-est · 140, 31, 98 · in volo".
- Il volo non si salva: ricaricando si cammina. Un salvataggio fatto in aria fa cadere il giocatore, senza danno, perché in creativa non c'è danno.
- Rompere e piazzare in volo funziona come a terra.

Test: unit test della velocità in volo, della quota massima e della fine del volo toccando terra; test di integrazione: F in creativa vola e sale, in sopravvivenza no; la bussola. Playtest sul Mac. Non serve un PoC: il movimento e la collisione sono quelli del PoC 3.

Gate di analisi del volo, poi gate del volo: RF-10 completo, test verdi, playtest superato.

**Gate del volo approvato da Sajmir l'11 dicembre 2026.** RF-10 è completo, con 515 test verdi e il playtest sul Mac superato.

## Piano SDLC

Il lavoro procede in cinque fasi, l'ultima divisa in tre sottofasi, ognuna chiusa da un gate: nessuna fase parte finché la precedente non ha superato i suoi criteri.

| Fase | Contenuto | Gate di uscita |
| --- | --- | --- |
| 1. Analisi e progettazione | Requisiti e design (questo documento) | Gate 1: documento approvato, decisioni chiuse |
| 2. PoC tecnici | 4 spike isolati, sul Mac | Gate 2: criteri dei PoC superati sul Mac |
| 3. Sviluppo MVP | Requisiti Must e Should, con unit test | Gate 3: Must completati, test verdi |
| 4. Validazione e QA | Test, prestazioni, playtest, export | Gate 4: zero bug bloccanti, RNF rispettati |
| 5a. Sopravvivenza | Analisi, sviluppo, QA di RF-20, 21, 25 e 26 | Gate 5a: Must completati, test verdi, playtest superato |
| 5b. Il viaggio | Analisi, PoC 5 e 6, sviluppo, QA di RF-22, 23, 24, 29 e 30 | Gate 5b: RF-22, 23, 24 e 29 completi, test verdi, viaggio completo nel playtest |
| 5c. Fame, notte e nemici | Analisi, sviluppo, QA di RF-11, 27 e 28 | Gate di analisi approvato da Sajmir; gate 5c: RF-11, 27 e 28 completi, test verdi, playtest superato |
| 5d. Costruire e addomesticare | Analisi, PoC 7, sviluppo, QA di RF-33–37 | Gate di analisi e gate del PoC 7 approvati da Sajmir; gate 5d: RF-33–37 completi, test verdi, playtest superato |
| 5e. L'acqua | Analisi, PoC 8, sviluppo, QA di RF-38–42 | Gate di analisi e gate del PoC 8 approvati da Sajmir; gate 5e: RF-38–42 completi, test verdi, playtest superato |

Se un gate non passa si torna alla fase precedente: un PoC fallito cambia il design, non si aggira dentro l'MVP.

### Chi fa cosa

Il sistema multi-agent sviluppa e testa la logica; Sajmir approva ogni gate e verifica sul Mac tutto ciò che si vede o si misura, perché gli agenti lavorano in cloud e non vedono il gioco.

| Attività | Sistema multi-agent | Sajmir |
| --- | --- | --- |
| Analisi e design | Aggiorna questo documento e le specifiche | Rivede e approva il gate 1 |
| PoC e sviluppo | Scrive GDScript e unit test, apre PR su GitHub | Approva le PR a rischio medio, prova ogni build sul Mac |
| Texture | Script che porta le immagini a 16 × 16 e monta l'atlante | Genera le immagini con ChatGPT o le trova online |
| Validazione e QA | Esegue i test headless in CI | Playtest, misure di prestazione, approvazione dei gate |

Prima del PoC 1 il sistema va attrezzato per Godot: binario headless di Godot 4.7 in CI, gdUnit4 6.2.x e le convenzioni GDScript del progetto (tipi statici, warning come errori).

### PoC tecnici

Ogni PoC è un progetto Godot separato che isola un solo rischio. Il codice dei PoC entra nell'MVP solo dopo una revisione; altrimenti si riscrive pulito.

| PoC | Cosa dimostra | Criterio di successo |
| --- | --- | --- |
| PoC 1: chunk singolo | Dati del chunk, meshing con face culling, atlante delle texture | Chunk visivamente corretto; ricostruzione entro RNF-04 |
| PoC 2: mondo intero | 256 chunk generati e renderizzati sul Mac; conferma del renderer | RNF-01 e RNF-03 rispettati |
| PoC 3: movimento e collisione | CharacterBody3D sulle forme di collisione dei chunk | Nessun attraversamento dei blocchi in una sessione di test; collisione ricostruita entro un frame |
| PoC 4: modifica dei blocchi | Selezione DDA, rompi e piazza, ricostruzione del chunk e dei vicini | Modifica visibile al frame successivo; nessun buco ai bordi tra chunk |

### Validazione e quality assurance

- Unit test con [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4), versione 6.2.x, compatibile con Godot 4.7: indice del chunk, generazione deterministica, DDA, face culling, salvataggio e ricaricamento senza perdite.
- Test di integrazione con lo scene runner di gdUnit4: rompere o piazzare un blocco aggiorna mesh e collisione.
- Test di prestazione: un percorso di prova automatico registra FPS e tempi sul Mac a ogni release candidate.
- Playtest sul Mac con checklist di scenari: generare un mondo, costruire una casetta, salvare, ricaricare, ritrovarla identica.
- CI su GitHub Actions: Godot headless e gdUnit4 a ogni push; l'export macOS si fa sul Mac. Repository Git con la cartella `.godot/` esclusa.
- Definition of Done per ogni requisito: codice tipizzato, test verdi, revisione fatta, nessun warning.

## Rischi e decisioni aperte

Il rischio principale è la velocità di GDScript nel meshing: per questo i PoC 1 e 2 vengono prima di qualsiasi gameplay.

| Rischio | Impatto | Mitigazione |
| --- | --- | --- |
| GDScript troppo lento per generare e ricostruire le mesh di 256 chunk | Alto | Misura nei PoC 1 e 2; poi, in ordine: array impacchettati, lavoro spalmato su più frame o su thread (WorkerThreadPool), greedy meshing. Ultima risorsa: meshing in C++ con GDExtension |
| Scope creep verso un "Minecraft completo" | Alto | Backlog con priorità MoSCoW: ciò che non è Must aspetta la chiusura dell'MVP |
| Gli agenti lavorano in cloud e non vedono il gioco né le prestazioni sul Mac | Medio | Logica coperta da unit test in CI; verifica visiva e misure sul Mac prima di ogni gate |
| Le immagini generate con l'AI non sono vera pixel art 16 × 16: risoluzione alta, griglia irregolare, colori sfumati | Medio | Script degli agenti che ridimensiona a 16 × 16 con nearest neighbor e riduce la palette; ritocco a mano dove serve |
| Collisione per chunk lenta da ricostruire o instabile sugli spigoli | Medio | PoC 3; ripiego su collisione AABB scritta a mano contro la griglia |
| Cambiamenti incompatibili passando da Godot 4.7 a 4.8 | Basso | Versione fissata nel progetto; migrazione valutata dopo l'MVP, mai a metà |
| Asset o nome troppo vicini a Minecraft | Basso | Uso privato, nessuna pubblicazione; texture generate o con licenza d'uso, nome originale |

### Decisioni aperte

- [x] Dimensione finale del mondo: 16 × 16 chunk, confermata dopo il PoC 2

## Fonti

- [Godot, cicli di supporto su endoflife.date](https://endoflife.date/godot)
- [Dev snapshot: Godot 4.8 beta 1](https://godotengine.org/article/dev-snapshot-godot-4-8-beta-1/)
- [gdUnit4 su GitHub](https://github.com/godot-gdunit-labs/gdUnit4)
