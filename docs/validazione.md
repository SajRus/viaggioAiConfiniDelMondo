# Validazione e QA

Fase 4 del piano in [analisi-progettazione.md](analisi-progettazione.md). Gate 4: zero bug bloccanti e RNF rispettati.

**Gate 4 approvato da Sajmir il 15 novembre 2026**, dopo il playtest completo sul Mac. RNF-04 è accettato sulla mediana; i massimi oltre 16 ms restano un limite noto.

## Verifiche automatiche

| Verifica | Come si esegue | Esito |
| --- | --- | --- |
| Unit test e integrazione | CI a ogni push e PR, oppure il comando in `CLAUDE.md` | 154 test verdi |
| Prova di resistenza | `play_soak.tscn` (sotto) | Vedi sotto |

La prova di resistenza gioca da sola nel gioco finale: un bot cammina e salta mentre piazza e rompe blocchi attorno al giocatore, e a ogni tick controlla sulla griglia che il giocatore non sia dentro un blocco. Alla fine confronta le facce costruite con un conteggio indipendente.

| Seed | Tempo simulato | Piazzati | Rotti | Dentro un blocco | Fuori dal mondo | Facce costruite e attese |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 30 min | 499 | 3.568 | 0 | 0 | Uguali |
| 2 | 30 min | 510 | 3.611 | 0 | 0 | Uguali |
| 1, con meshing in parallelo | 30 min | 499 | 3.568 | 0 | 0 | Uguali |
| 2, con scansione divisa in fasce | 30 min | 510 | 3.611 | 0 | 0 | Uguali |

Prima della correzione del piazzamento, il seed 1 dava 40 tick con il giocatore dentro un blocco.

## Misura delle prestazioni

Da eseguire **con il gioco e l'editor chiusi e il Mac collegato alla corrente**. Ogni esecuzione aggiunge una riga a `user://perf_log.csv`.

```sh
export GODOT_BIN="/Applications/Godot 2.app/Contents/MacOS/Godot"
"$GODOT_BIN" --path . res://tools/qa/perf_run.tscn --resolution 1920x1080
```

Il percorso dura 30 secondi, sorvola il mondo a 1080p con il vsync attivo e modifica un blocco ogni 45 frame.

### Ottimizzazione della ricostruzione

La misura pulita di Sajmir ha dato una modifica mediana di 24,75 ms, oltre RNF-04. Misurando le fasi una per una, dopo qualche minuto di carico tutte rallentavano insieme di circa 2,3 volte, anche il codice nativo: il Mac scende di frequenza. Il costo maggiore era il mesher in GDScript.

- Il mesher annota le facce visibili e le scrive poi in array dimensionati una volta sola. Su 256 chunk con 233.730 facce il risultato è identico al precedente e il tempo scende del 18%.
- Quando una modifica tocca più chunk, il loro meshing gira in parallelo sul WorkerThreadPool, in media su 1,3–1,6 chunk per modifica.
- Dopo una seconda misura di Sajmir (mediana 18,20 ms), anche la scansione del singolo chunk si divide in 4 fasce di altezza su thread diversi. Le fasce unite in ordine danno la stessa lista di facce di una scansione unica, come verificano i test.

| Condizione, 1080p con vsync, Mac a batteria | Modifica, mediana | Modifica, massimo |
| --- | --- | --- |
| Prima, a Mac caldo | 24,8–28,4 ms | 31,8–32,9 ms |
| Dopo, 2 esecuzioni a 60 FPS | 7,6–8,2 ms | 15,8–16,4 ms |
| Dopo, 1 esecuzione a 118 FPS | 20,4 ms | 38,1 ms |
| Misura di Sajmir dopo il meshing in parallelo, 60 FPS | 18,2 ms | 26,1 ms |
| Con scansione divisa, 4 esecuzioni a 117–144 FPS, collegato alla corrente | 7,5–12,7 ms | 20,9–35,5 ms |
| Misura di Sajmir con scansione divisa, 60 FPS a 1080p | 15,98 ms | 24,75 ms |
| Misura di Sajmir con scansione divisa, 59–60 FPS, finestra a 2880 × 1800 | 11,8–12,0 ms | 16,8–20,2 ms |
| 5a con alberi, prima di togliere le facce tra foglie, 2 esecuzioni a 60 FPS | 11,7–13,7 ms | 19,8–31,9 ms |
| 5a con alberi e senza facce tra foglie, 2 esecuzioni a 60 FPS | 8,8–10,2 ms | 15,9–17,0 ms |

Nelle esecuzioni a più di 60 FPS la finestra non era sincronizzata con lo schermo a 60 Hz, quindi il carico di disegno è più alto del normale. Il dato per il gate è una misura a 60 FPS.

### Misure registrate

Apple M1, Metal, build di debug dell'editor, 1920 × 1080, con vsync.

| Condizione | FPS medio | 1% più lento | Modifica, mediana | Caricamento |
| --- | --- | --- | --- | --- |
| 5 esecuzioni, Mac a batteria con un'altra istanza del gioco aperta | 59,9–60,0 | 17,5–28,6 ms | 12,5–27,1 ms | Non rilevato |
| 3 esecuzioni precedenti, stesse condizioni non controllate | 65,7–144,2 | 10,6–18,9 ms | 8,8–9,8 ms | 1,85–2,92 s |
| 3 esecuzioni, Mac a batteria con un altro processo Godot aperto | 59,9–105,1 | 17,8–26,7 ms | 8,0–23,7 ms | 1,80–1,84 s |
| 1 esecuzione a 2880 × 1800, non a 1080p | 61,2 | 32,3 ms | 24,0 ms | 1,81 s |

Queste misure non sono pulite: la riga da usare per il gate è quella che si ottiene con il comando sopra, verificando che il viewport stampato sia 1920 × 1080. La build di release, ancora da provare, è di norma più veloce.

Un singolo blocco di circa 1 s è comparso in più esecuzioni, sempre in punti diversi del percorso. È capitato quasi sempre quando il frame rate superava i 60 FPS nonostante il vsync, segno che la finestra non veniva presentata normalmente. Il renderer non c'entra: 0 blocchi in 8 esecuzioni tra Metal e Vulkan. La causa non è confermata. Se compare con tutto chiuso, va trattato come un bug da risolvere prima del gate. Lo strumento stampa quando avviene ogni blocco oltre 500 ms.

Nella misura di Sajmir con la scansione divisa il blocco è ricomparso una volta (1.008 ms a 5,4 s), in un'esecuzione a 59 FPS in cui macOS aveva portato la finestra a tutto schermo. Durare quasi esattamente 1 s fa pensare a un'attesa con timeout nella presentazione della finestra, non al codice del gioco, ma resta un'ipotesi.

Lo strumento ora disegna la scena sempre a 1920 × 1080, anche se macOS ridimensiona la finestra, e stampa sia la risoluzione di disegno sia quella della finestra. Con il vsync ogni frame dura circa 16,67 ms con qualche oscillazione, quindi al posto dei frame oltre 16,67 ms conta i frame saltati, cioè quelli oltre 25 ms.

## Requisiti non funzionali

| ID | Target | Stato |
| --- | --- | --- |
| RNF-01 | ≥ 60 FPS a 1080p | Misura pulita di Sajmir: 60 FPS medi, nessun blocco. Cali isolati nell'1% più lento (fino a 30 ms) |
| RNF-02 | 16 × 16 chunk da 16 × 16 × 64 | Rispettato |
| RNF-03 | Generazione ≤ 5 s | Rispettato: 1,7–2,9 s |
| RNF-04 | Ricostruzione del chunk entro un frame (≤ 16 ms) | Misure di Sajmir: mediana 11,8–15,98 ms, massimo fino a 24,75 ms. La mediana rientra, al limite a 1080p. Ogni modifica ricostruisce fino a 3 chunk |
| RNF-05 | Circa 4 MB di dati blocco | Rispettato: 4.194.304 byte |
| RNF-06 | Tipi statici, warning come errori, test | Rispettato |
| RNF-07 | Godot 4.7 | Rispettato |

## Playtest sul Mac

- [x] Nuovo mondo senza seed: il terreno è diverso a ogni partita
- [x] Nuovo mondo con un seed: ripetendo lo stesso seed il terreno è identico
- [x] Camminare, saltare, guardarsi attorno con il mouse
- [x] Rompere e piazzare con tutti gli 8 blocchi, scelti con i tasti 1–8 e con la rotella
- [x] Il piazzamento addosso al giocatore viene rifiutato
- [x] Raggiungere ogni bordo del mondo: non si può uscire
- [x] Scavare fino in fondo: non si cade fuori dal mondo
- [x] Modificare blocchi ai bordi tra chunk: nessun buco né scatto evidente
- [x] Costruire una casetta, Esc, Salva, Menu principale, Carica: la casetta è identica
- [x] Salvare, chiudere il gioco, riaprirlo, Carica: la casetta è identica
- [x] Riprendi, Menu principale ed Esci funzionano dalla pausa

## Playtest della sottofase 5a

**Gate 5a approvato da Sajmir il 21 novembre 2026.**

Sulla build esportata, con un nuovo mondo in sopravvivenza.

- [x] Il menu propone Creativa e Sopravvivenza; un mondo creativo funziona come prima
- [x] All'inizio la salute è 20/20 e l'inventario è vuoto
- [x] Rompere tenendo premuto il clic sinistro: l'incrinatura cresce in 4 stadi, rilasciare o cambiare blocco azzera
- [x] Il blocco rotto entra nell'inventario; l'erba dà terra, foglie e vetro non danno nulla
- [x] Piazzare consuma un blocco dalla hotbar; con il posto vuoto o un piccone non si piazza nulla
- [x] E apre e chiude l'inventario; un clic prende una pila, un secondo clic la posa, la unisce o la scambia
- [x] Un mondo nuovo ha alberi sulle colline e sabbia nelle valli; un tronco rotto dà un tronco
- [x] Le 4 ricette si attivano solo con gli ingredienti e producono il risultato
- [x] La pietra a mani nude richiede circa 4 s, con il piccone di legno 1,5 s e con quello di pietra meno di 1 s
- [x] Un salto sul piano non toglie salute; una caduta da 6 blocchi toglie 3 punti
- [x] La salute risale di un punto ogni 4 secondi
- [x] A salute zero compare "Sei caduto"; Rinasci riporta al punto di partenza con salute piena e lo stesso inventario
- [x] Esc, Salva, Menu principale, Carica: salute e inventario sono quelli salvati
- [x] Il salvataggio di prima della 5a si carica ancora, come mondo creativo

## PoC della sottofase 5b

**Gate dei PoC della 5b approvato da Sajmir il 25 novembre 2026.** Misure su Apple M1, build di debug dell'editor; tabelle e comandi nei README dei PoC.

| PoC | Criterio | Esito |
| --- | --- | --- |
| PoC 5: drago in volo | 50 cicli di fila senza blocchi | 50 cicli su 10 seed, nessun blocco |
| | Il drago si sconfigge in un combattimento di prova | 20,9 s con la spada di pietra, 113,1 s a mani nude |
| | 60 FPS | Con vsync, 60 FPS; senza vsync mediana 3,2 ms e 95° percentile 8,1 ms |
| PoC 6: gigante tra i blocchi | Raggiunge il giocatore da 100 blocchi su 10 seed senza bloccarsi | 20 percorsi su 20: 10 in campo aperto, 10 con il giocatore dentro un recinto di pietra |
| | Ogni blocco rotto entro RNF-04 | In finestra a 1080p mediana 13–16,4 ms, massimo 25 ms e una volta 34 ms. Accettato sulla mediana, come al gate 4 |

## Playtest della sottofase 5b

**Gate 5b approvato da Sajmir il 30 novembre 2026.**

Sul Mac, con il gioco avviato dal progetto e un mondo nuovo in sopravvivenza.

- [x] Salendo sulla pietra dell'arena, sul bordo est, il drago si leva in volo. Le picchiate tolgono salute e spingono indietro; a terra si colpisce; sconfitto, lascia la Gemma del Confine
- [x] Il clic destro sull'altare, sul bordo ovest, non piazza blocchi; senza tutte le gemme elenca quelle che mancano
- [x] Posate le 7 gemme, il portatore di mondi appare accanto all'altare, cammina, rompe ciò che lo ferma, colpisce a terra e scaglia blocchi
- [x] Il portatore di mondi si sconfigge. Con 120 punti salute non ci si riusciva: ora ne ha 80 e colpisce più lentamente
- [x] Sconfitto il portatore di mondi, compare la schermata di vittoria con il tempo di gioco; Continua riporta nel mondo
- [x] Viaggio completo con salvataggi a metà: dopo il ricaricamento, un drago sconfitto non torna, il gigante riappare vicino all'altare e la vittoria non si riapre

La misura dei 60 FPS durante i due combattimenti, prevista nei test della 5b, è stata fatta dopo il gate: vedi la sezione seguente.

## Prestazioni dei combattimenti della 5b

`tools/qa/fight_perf.tscn` carica il seed 1234 in sopravvivenza e misura 30 secondi di combattimento con il drago, poi 30 secondi con il portatore di mondi. Per il drago il giocatore sta al centro dell'arena; per il gigante, posate le 7 gemme, aspetta 12 blocchi a sud dell'altare. Il giocatore resta fermo e non muore, e la telecamera segue il boss. Ogni esecuzione aggiungeva due righe a `user://fight_perf_log.csv`; dalla 5c lo strumento misura anche i cinghiali e ne aggiunge tre, vedi la sezione seguente.

```sh
"$GODOT_BIN" --path . res://tools/qa/fight_perf.tscn --resolution 1920x1080
```

Apple M1, Metal, build di debug dell'editor, 1920 × 1080, con vsync, alimentazione non controllata. Il boss era in campo in tutti i frame misurati.

| Esecuzione | Combattimento | FPS medio | Mediana | 1% più lento | Massimo | Frame saltati |
| --- | --- | --- | --- | --- | --- | --- |
| 1, a 60 FPS | Drago | 60,0 | 16,75 ms | 19,17 ms | 33,57 ms | 1 |
| 2, 3 e 5, finestra non sincronizzata | Drago | 144,9 | 6,90 ms | 7,66–7,74 ms | 8,39–12,90 ms | 0 |
| 4, finestra non sincronizzata | Drago | 91,1 | 7,03 ms | 18,70 ms | 1.015,34 ms | 8 |
| 2–5, finestra non sincronizzata | Portatore di mondi | 144,9 | 6,92–6,93 ms | 7,79–7,93 ms | 8,25–12,93 ms | 0 |

Nella prima esecuzione la fase del gigante non è arrivata in fondo per un errore dello strumento, poi corretto: il giocatore cadeva dalla posizione di attesa e moriva, e la schermata di morte metteva in pausa la misura.

Un frame costa circa 7 ms durante entrambi i combattimenti, meno della metà dei 16,7 ms di un frame a 60 FPS. Il criterio dei 60 FPS a 1080p è rispettato. Nella quarta esecuzione è ricomparso una volta il blocco di circa 1 s già descritto per la misura dell'MVP, con la finestra che non era sincronizzata: non dipende dai combattimenti.

## Prestazioni dei cinghiali della 5c

Dalla 5c `tools/qa/fight_perf.tscn` misura, dopo i due boss, altri 30 secondi con 8 cinghiali in campo. Il gigante sparisce, il giocatore torna al centro del mondo e i cinghiali compaiono a 10 blocchi da lui, così lo caricano subito; uno su due è notturno. La telecamera segue il cinghiale più vicino. Il comando è lo stesso.

Criterio: 60 FPS a 1080p.

Apple M1, Metal, build di debug dell'editor, 1920 × 1080, alimentazione non controllata, 3 dicembre 2026. Il boss o i cinghiali erano in campo in tutti i frame misurati. La seconda esecuzione, senza vsync (`-- --no-vsync` in fondo al comando), mostra quanto costa davvero un frame.

| Esecuzione | Combattimento | FPS medio | Mediana | 1% più lento | Massimo | Frame saltati |
| --- | --- | --- | --- | --- | --- | --- |
| 1, con vsync | Drago | 59,9 | 16,67 ms | 17,84 ms | 48,88 ms | 1 |
| 1, con vsync | Portatore di mondi | 60,0 | 16,68 ms | 19,05 ms | 30,69 ms | 2 |
| 1, con vsync | 8 cinghiali | 59,9 | 16,67 ms | 19,55 ms | 46,25 ms | 3 |
| 2, senza vsync | Drago | 239,0 | 3,85 ms | 11,52 ms | 44,00 ms | 1 |
| 2, senza vsync | Portatore di mondi | 154,1 | 6,36 ms | 10,75 ms | 15,81 ms | 0 |
| 2, senza vsync | 8 cinghiali | 177,3 | 5,44 ms | 12,50 ms | 27,04 ms | 1 |

Con 8 cinghiali in campo un frame costa circa 5,4 ms, un terzo dei 16,7 ms di un frame a 60 FPS, e meno che con il portatore di mondi. Con il vsync la partita resta a 60 FPS: in 30 secondi saltano al massimo 3 frame, isolati, come nei combattimenti dei boss. Il criterio dei 60 FPS a 1080p è rispettato.

## Prestazioni della 5d

Dalla 5d `tools/qa/fight_perf.tscn` misura, dopo i cinghiali, altri 30 secondi di notte in un accampamento al centro del mondo. Ci sono 24 torce su un anello di 9 blocchi intorno al giocatore, con le 16 più vicine accese, un recinto quadrato di staccionate a 5 blocchi e 4 cinghiali addomesticati dentro il recinto, due per forma. La telecamera fa un giro intorno all'accampamento. Il comando è lo stesso; ogni esecuzione aggiungeva quattro righe a `user://fight_perf_log.csv`; dalla 5e lo strumento misura anche il lago e ne aggiunge sei, vedi la sezione seguente.

Criterio: 60 FPS a 1080p con 16 torce accese e 4 cinghiali addomesticati.

Apple M1, Metal, build di debug dell'editor, disegno a 1920 × 1080 in una finestra di 2880 × 1800, senza vsync (`-- --no-vsync` in fondo al comando), 7 dicembre 2026. Il boss, i cinghiali o l'accampamento erano in campo in tutti i frame misurati.

| Esecuzione | Fase | FPS medio | Mediana | 1% più lento | Massimo | Frame saltati |
| --- | --- | --- | --- | --- | --- | --- |
| 1, senza vsync | Drago | 185,3 | 5,25 ms | 9,46 ms | 148,75 ms | 4 |
| 1, senza vsync | Portatore di mondi | 120,2 | 8,31 ms | 10,90 ms | 24,79 ms | 0 |
| 1, senza vsync | 8 cinghiali | 167,9 | 5,92 ms | 10,65 ms | 20,55 ms | 0 |
| 1, senza vsync | Accampamento di notte | 89,3 | 11,20 ms | 14,59 ms | 22,30 ms | 0 |

Nell'accampamento un frame costa circa 11 ms: anche l'1% più lento, 14,6 ms, resta sotto i 16,7 ms di un frame a 60 FPS. Rispetto agli 8 cinghiali selvatici costano circa 5 ms in più le 16 luci delle torce, come nel PoC 7, che ne aveva misurati 4. Il criterio dei 60 FPS a 1080p è rispettato. All'avvio macOS stampa una traccia della barra dei menu (`HIToolbox`, `SetMenuBarObscured`): non è un errore del gioco e non ferma la misura.

## Prestazioni della 5e

Dalla 5e `tools/qa/fight_perf.tscn` misura, dopo l'accampamento, altri 30 secondi di giorno sulla riva di un lago, poi 30 secondi sott'acqua. Le torce dell'accampamento vengono tolte e i cinghiali addomesticati restano fermi lì, lontani. Il lago è quello del chunk con più facce d'acqua, che nel seed 1234 è il chunk (12, 10), e il giocatore sta sulla riva a est del suo centro. La telecamera passa su un anello della superficie largo 8 blocchi intorno al centro. Sott'acqua il giocatore sta sul fondo della colonna più profonda dello stesso chunk, con 10 blocchi d'acqua sopra. La vista è tinta d'azzurro e la telecamera gira guardando un po' in basso. Lo strumento stampa il chunk scelto e la profondità. Per la fase sott'acqua conta come "in campo" solo un frame con la testa sott'acqua. Il comando è lo stesso; ogni esecuzione aggiunge sei righe a `user://fight_perf_log.csv`.

Criterio: 60 FPS a 1080p guardando un lago.

Apple M1, Metal, build di debug dell'editor, disegno a 1920 × 1080 in una finestra di 2880 × 1800, 19 dicembre 2026: prima senza vsync (`-- --no-vsync` in fondo al comando), poi con il vsync. Nella fase sott'acqua la testa era sott'acqua in tutti i frame misurati.

| Esecuzione | Fase | FPS medio | Mediana | 1% più lento | Massimo | Frame saltati |
| --- | --- | --- | --- | --- | --- | --- |
| 1, senza vsync | Drago | 201,4 | 4,71 ms | 8,07 ms | 38,25 ms | 4 |
| 1, senza vsync | Portatore di mondi | 130,6 | 7,68 ms | 9,53 ms | 13,41 ms | 0 |
| 1, senza vsync | 8 cinghiali | 176,9 | 5,64 ms | 9,39 ms | 12,55 ms | 0 |
| 1, senza vsync | Accampamento di notte | 91,9 | 10,90 ms | 13,11 ms | 14,37 ms | 0 |
| 1, senza vsync | Lago | 99,1 | 10,07 ms | 11,84 ms | 13,08 ms | 0 |
| 1, senza vsync | Sott'acqua | 112,5 | 8,89 ms | 10,91 ms | 16,25 ms | 0 |
| 2, con vsync | Drago | 58,0 | 16,67 ms | 18,19 ms | 1011,48 ms | 4 |
| 2, con vsync | Portatore di mondi | 60,0 | 16,65 ms | 17,52 ms | 18,52 ms | 0 |
| 2, con vsync | 8 cinghiali | 60,0 | 16,65 ms | 18,17 ms | 21,19 ms | 0 |
| 2, con vsync | Accampamento di notte | 60,0 | 16,66 ms | 17,95 ms | 23,09 ms | 0 |
| 2, con vsync | Lago | 60,0 | 16,67 ms | 17,89 ms | 18,45 ms | 0 |
| 2, con vsync | Sott'acqua | 60,0 | 16,67 ms | 17,67 ms | 20,22 ms | 0 |

Guardando il lago un frame costa circa 10 ms, e anche l'1% più lento, 11,8 ms, resta sotto i 16,7 ms di un frame a 60 FPS; sott'acqua costa meno, 8,9 ms. Il lago costa circa 3,5 ms più dei 6,5 ms del PoC 8, che misurava un mondo senza cinghiali, boss e accampamento: qui i 4 cinghiali addomesticati restano nella scena, fermi nell'accampamento. Con il vsync il lago e la vista sott'acqua restano a 60 FPS senza frame saltati. Il criterio dei 60 FPS a 1080p è rispettato. Le fasi delle sottofasi precedenti danno valori vicini a quelli del 7 dicembre. Con il vsync il drago ha un frame di 1,01 s e 4 frame saltati: un'interruzione isolata, di cui lo strumento non registra il momento; nelle altre fasi nessun frame supera i 23 ms.

## Playtest della sottofase 5c

**Gate 5c approvato da Sajmir il 3 dicembre 2026.**

Sul Mac, con il gioco avviato dal progetto e un mondo in sopravvivenza, per almeno un giorno completo di 20 minuti. Sajmir ha riportato il 3 dicembre 2026 che funziona tutto.

- [x] Il giorno passa all'alba, al tramonto e alla notte; di notte si vede a stento (RF-11)
- [x] La fame cala con il tempo, le foglie danno qualche mela e mangiare con il clic destro la fa risalire (RF-27)
- [x] I cinghiali compaiono di giorno e di notte, nelle due forme, caricano e colpiscono; sconfitti, lasciano la carne, che si mangia (RF-28)

## PoC della sottofase 5d

**Gate del PoC 7 approvato da Sajmir il 4 dicembre 2026.** Misure su Apple M1, build di debug dell'editor, finestra 1920 × 1080; tabelle e comandi nel README di `poc/poc7_shapes`.

| PoC | Criterio | Esito |
| --- | --- | --- |
| PoC 7: blocchi con forma e luci | Un chunk pieno di torce e staccionate si ricostruisce entro RNF-04 | Uno strato di staccionate unite: mediana 8,2 ms. 4 strati di file di staccionate e torce: 12,9 ms. 1.024 staccionate unite, 16 × 16 × 4: 18,7 ms, caso estremo accettato |
| | Il mondo con 200 torce e 200 staccionate si genera entro RNF-03 | 2,20 s, contro 2,16 s senza forme |
| | Con 16 luci a 1080p il frame resta sotto i 16,7 ms | Senza vsync mediana 10,5 ms e 95° percentile 12,1 ms; senza luci 6,4 ms. Con vsync, 60 FPS |

## Playtest della sottofase 5d

**Gate 5d approvato da Sajmir il 7 dicembre 2026.**

Sul Mac, con il gioco avviato dal progetto e un mondo in sopravvivenza. Sajmir ha riportato il 7 dicembre 2026 che funziona tutto. Il playtest dei cinghiali addomesticati aveva trovato un bug: tornati tutti nello stesso punto dopo una caduta, venivano scagliati via e spingevano il giocatore sotto il mondo. È corretto dalla PR #34, con i cinghiali su un livello di collisione loro.

- [x] Le ricette nuove danno torce, mattoni di pietra, ciotola, zuppa di mele e staccionate (RF-33)
- [x] Una casa di mattoni con le torce: le torce si piazzano in piedi e sulle pareti, illuminano di notte e tornano nell'inventario se si rompe il blocco che le regge (RF-34)
- [x] Le staccionate si uniscono e un recinto tiene dentro un cinghiale (RF-35)
- [x] La zuppa di mele addomestica un cinghiale, che segue il giocatore, lo difende dai selvatici e resta dopo il salvataggio (RF-36)
- [x] Alla vittoria arrivano le 7 gemme, che si piazzano come blocchi e si rompono ridando la gemma (RF-37)
- [x] Torce e staccionate nella hotbar creativa di 10 blocchi

## PoC della sottofase 5e

**Gate del PoC 8 approvato da Sajmir il 12 dicembre 2026.** Misure su Apple M1, build di debug dell'editor, finestra 1920 × 1080; tabelle e comandi nel README di `poc/poc8_water`.

| PoC | Criterio | Esito |
| --- | --- | --- |
| PoC 8: l'acqua | Il mondo con i laghi si genera entro RNF-03 | 1,82 s, contro 1,77 s senza laghi; 1,81–1,91 s su 8 seed |
| | Un chunk di lago si ricostruisce entro RNF-04 | Mediana 5,3 ms; nel mare di prova 6,7 ms |
| | Guardando un lago grande a 1080p il frame resta sotto i 16,7 ms | Senza vsync: lago 6,5 ms di mediana; mare di prova 8,8 ms, 95° percentile 10,5 ms. Con vsync, 60 FPS |
| | Acqua, vetro e foglie insieme non mostrano artefatti | Verificato da Sajmir sul Mac |

## Playtest della sottofase 5e

**Gate 5e approvato da Sajmir il 24 dicembre 2026.**

Sul Mac, con il gioco avviato dal progetto: un mondo nuovo in sopravvivenza, poi uno in creativa. Sajmir ha riportato il 24 dicembre 2026 che funziona tutto.

- [x] Nel mondo nuovo c'è un lago con il fondo e la riva di sabbia; attraverso l'acqua si vede il fondo, e con la testa sott'acqua la vista si tinge d'azzurro (RF-38, RF-39)
- [x] Un blocco rotto accanto all'acqua lascia un buco asciutto: l'acqua non scorre (RF-38)
- [x] Il secchio si fabbrica con 3 assi, raccoglie l'acqua e la versa; il secchio vuoto non rompe l'acqua (RF-40)
- [x] Nell'acqua si nuota più piano, si affonda piano e con Spazio si risale; tenendo premuti Spazio e avanti si esce sulla riva senza incastrarsi (RF-41)
- [x] Un tuffo nel lago dall'alto non fa danno (RF-41)
- [x] Sott'acqua compare la barra dell'aria; dopo 10 secondi si perde salute fino alla morte, si rinasce e l'aria è piena; riemergendo la barra torna piena e sparisce (RF-42)
- [x] Dopo il salvataggio e il ricaricamento l'acqua versata e i secchi nell'inventario ci sono ancora
- [x] In creativa l'acqua è l'undicesima casella della hotbar, scelta con la rotella; in volo l'acqua non cambia nulla e non c'è la barra dell'aria
- [x] Un mondo salvato prima della 5e si apre uguale, senza laghi nuovi

## Export macOS

Il preset è in `export_presets.cfg`: versione 1.0.0, binario universale, firma ad-hoc, senza notarizzazione. L'icona dell'app è `assets/app_icon.png`, 1024 × 1024, ricavata da `assets/icon.png` di Sajmir con 20 pixel di nero sopra e sotto. Il preset esclude `tools/`, `test/`, `poc/`, `docs/`, `addons/`, l'originale dell'icona e le foto `assets/photo_*`, che non fanno parte del gioco. Servono i template di export della 4.7 (Editor → Manage Export Templates → Download and Install). Per esportare l'architettura arm64 la 4.7 richiede l'importazione delle texture ETC2/ASTC, attiva in `project.godot`.

```sh
"$GODOT_BIN" --headless --path . --export-release "macOS" "build/macos/Viaggio ai confini del mondo.app"
open "build/macos/Viaggio ai confini del mondo.app"
```

La build 1.0.0, esportata il 29 dicembre 2026, pesa 194 MB e si avvia senza errori. Non è notarizzata: su un altro Mac si apre la prima volta con clic destro → Apri. Gli strumenti di `tools/qa/` non sono inclusi, quindi la misura delle prestazioni resta sulla build dell'editor.
