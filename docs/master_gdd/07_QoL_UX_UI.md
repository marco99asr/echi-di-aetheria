# 07 — Quality of Life (QoL) e UX/UI

---

## 1. Filosofia

> **Il grind è il gioco. La frustrazione no.**

Una QoL è buona se **toglie attrito senza togliere decisioni**. Esempio: la raccolta automatica del loot toglie attrito (cliccare 200 volte), mentre un "auto-hunt" che combatte da solo toglie il gioco stesso → **escluso**.

Priorità: **P0** = al lancio dell'alpha · **P1** = al lancio · **P2** = post-lancio.

---

## 2. Layout dell'HUD

Basato sulle reference (1, 10, 11, 13, 14) e sul prototipo già esistente (`MetinHUD.gd`).

```
┌──────────────────────────────────────────────────────────────────────────┐
│ [Ritratto+HP/MP]  [Buff/Debuff]      [TARGET FRAME + ToT]     [Minimappa]│
│ [Party frames 1-8]                   [Barra boss raid]        [Zona/Ora] │
│                                                               [Tracker   │
│                                                                missioni] │
│                                                                (max 5)   │
│                                                                          │
│ [Notifiche: max 3]                [Contatore MASSACRO]                   │
│ [Chat (tab: Generale/Regno/Clan/Party/Sistema/Bottino)]                  │
│          [Sfera HP] [Skill 1-8] [F1-F4] [Cavalcatura] [Sfera MP]  [Menu] │
│          [=========== Barra EXP a 4 sfere / % ===========]  [Yang]       │
└──────────────────────────────────────────────────────────────────────────┘
```

- **Tutti gli elementi spostabili e scalabili** (modalità modifica HUD, P1).
- **Preset:** "Classico" (stile met1n2, barra in basso compatta) e "Moderno" (ritratto in alto a sinistra, hotbar a 2 righe).
- **Minimappa in alto a destra** (ref. 1, 6, 10, 14) con zoom, filtri (mob, Monoliti, NPC, risorse, compagni), pulsante mappa del mondo `[M]`.
- **Tracker missioni a destra** con distanza e freccia direzionale; massimo 5 voci visibili, collassabile.

---

## 3. Finestre principali

| Tasto | Finestra | Contenuto |
|---|---|---|
| `C` | Personaggio | Statistiche, punti, paperdoll, confronto, preset equip |
| `I` | Inventario | 5×9 per pagina (fino a 4 pagine), Borsa Materiali, Borsa Libri, Borsa Missioni |
| `K` | Abilità | Albero spec, gradi, libri letti, pity, preset skill |
| `L` | Diario | Missioni, catene, missioni di caccia |
| `M` | Mappa | Mondo, zone, stato delle zone (Corruzione), eventi attivi, Fenditura |
| `G` | Clan | Membri, edifici, guerre, calendario |
| `P` | Party / Cerca gruppo | LFG con ruoli e attività |
| `H` | Collezioni | Cavalcature, costumi, pet, titoli, achievement, Pagine del Faro |
| `B` | Guardaroba | Transmog, tinture, preset estetici |
| `J` | Agenda dell'Avventuriero | Riepilogo giornaliero/settimanale: cosa ho fatto, cosa resta, eventi in arrivo |
| `Y` | Mercato | Casa d'aste (solo nelle città o con Patto/oggetto) |
| `O` | Opzioni | Grafica, audio, comandi, accessibilità, interfaccia |
| `Esc` | Menu | Tutto il resto |

---

## 4. Catalogo QoL

### 4.1 Loot e inventario

| Feature | Descrizione | Priorità |
|---|---|---|
| **Auto-loot ad area** | Raccoglie automaticamente il loot proprio entro 6 m (gratuito per tutti) | P0 |
| **Filtri del loot** | Regole configurabili: ignora oggetti bianchi sotto il tier X, ignora pozioni piccole, prendi sempre libri/perle | P0 |
| **Borsa Materiali illimitata** | Materiali con stack 9.999 in una borsa separata | P0 |
| **Ordina inventario** | Un click; regole personalizzabili | P0 |
| **Unisci stack** | Automatico | P0 |
| **Vendita rapida della spazzatura** | "Vendi tutti i grigi/bianchi" dal vendor con conferma | P0 |
| **Blocco oggetto** | Lucchetto: oggetto non vendibile/distruttibile per errore | P0 |
| **Confronto nel tooltip** | Confronto con l'equip attuale (verde/rosso) | P0 |
| **Notifica di miglioramento** | "Questo oggetto è migliore: equipaggia?" (fino al 50) | P1 |
| **Deposito condiviso dell'account** | 2 pagine gratuite, espandibili | P1 |
| **Smantellamento** | Scomponi equip in materiali | P1 |
| **Ricerca nell'inventario** | Barra di ricerca e filtri per tipo | P1 |

### 4.2 Movimento e viaggio

| Feature | Descrizione | Priorità |
|---|---|---|
| **Evocazione cavalcatura istantanea** | Fuori combattimento, 0 s | P0 |
| **Auto-run e click-to-move** | Con priorità WASD (già implementata) | P0 |
| **Pietre di viaggio** | 3–5 per zona, si sbloccano una volta e restano | P0 |
| **Pergamena del Ritorno** | Teletrasporto alla città (CD 15 min, gratuito) | P0 |
| **Anello del Teletrasporto** | Menu teletrasporto a tutte le pietre sbloccate da ovunque (fuori combattimento), costo in Yang | P1 |
| **Percorso guidato** | Click su una missione → linea di percorso a terra fino all'obiettivo (disattivabile) | P1 |
| **Taxi su rotte fisse** | Draghi su binario tra capitali e hub (non controllabili, niente volo libero) | P1 |
| **Teletrasporto ai compagni di party** | Una volta ogni 30 min verso il leader | P2 |

### 4.3 Missioni e progressione

| Feature | Descrizione | Priorità |
|---|---|---|
| **Tracker con distanza/direzione** | Ref. 10, 14 | P0 |
| **Consegna automatica** | Missioni di zona semplici si consegnano da remoto | P1 |
| **Accetta tutte** | Negli hub di missione, un click accetta tutte le missioni disponibili | P1 |
| **Agenda dell'Avventuriero** | Lista di giornaliere/settimanali con stato e ricompense, cooldown dungeon e raid | P1 |
| **Preset equip e skill** | Fino a 4 configurazioni (PvE solo / PvE gruppo / PvP / mestieri) | P1 |
| **Simulatore di statistiche** | Anteprima dei punti prima di confermarli | P1 |
| **Lettura libri in coda** | Il gioco ricorda quale libro leggere quando il CD finisce (richiede click di conferma) | P2 |

### 4.4 Sociale ed economia

| Feature | Descrizione | Priorità |
|---|---|---|
| **Cerca gruppo (LFG)** | Per attività, ruolo, livello; cross-canale | P1 |
| **Cambio canale rapido** | Con indicatore di popolazione e stato zona | P0 |
| **Posta** | Invio oggetti/Yang tra personaggi (con CD anti-RMT per nuovi account) | P1 |
| **Mercato con storico prezzi** | Grafico 30 giorni, ordini d'acquisto, ricerca per bonus | P1 |
| **Bancarelle offline** | Cap. 03 | P1 |
| **Notifica vendite** | "Hai venduto X per Y Yang" anche offline (alla riconnessione) | P1 |
| **Ricompense "insegnante"** | Bonus a chi aiuta i nuovi nei dungeon | P2 |
| **Calendario del clan** | Assedi, raid, eventi con RSVP | P2 |

### 4.5 Combattimento e informazioni

| Feature | Descrizione | Priorità |
|---|---|---|
| **Frame del bersaglio con ToT** | Bersaglio del bersaglio | P0 |
| **Nameplate configurabili** | Mostra solo nemici / alleati / party; cap visibili | P0 |
| **Timer dei buff con avviso** | Avviso 10 s prima della scadenza di un buff importante | P1 |
| **Riepilogo di fine dungeon** | Danni, cure, grado, tempo | P1 |
| **Registro di combattimento** | Per chi vuole ottimizzare | P2 |
| **Allarme Monolito** | Notifica quando un Monolito cade entro 300 m | P0 |
| **Stato zona sulla mappa** | Corruzione, eventi, boss | P1 |

### 4.6 Account e comodità generali

| Feature | Descrizione | Priorità |
|---|---|---|
| **Collezioni account-wide** | Cavalcature, costumi, pet, tinture, titoli | P1 |
| **Riconnessione rapida** | Se la connessione cade, il personaggio resta 30 s nel mondo e si riconnette nello stesso punto | P0 |
| **Salvataggio impostazioni sul server** | UI, tasti, filtri loot seguono l'account | P1 |
| **Copia impostazioni tra personaggi** | — | P1 |
| **Modalità foto** | Camera libera, nascondi UI, filtri | P2 |

---

## 5. Accessibilità

| Feature | Priorità |
|---|---|
| Scala UI 75–150%, dimensione testo indipendente | P0 |
| Modalità daltonismo (protanopia, deuteranopia, tritanopia) per telegrafi e rarità | P1 |
| Riduzione di shake, flash e hitstop | P0 |
| Rimappatura completa dei tasti, supporto controller (Steam Deck) | P1 / P2 |
| Sottotitoli per tutte le linee parlate | P1 |
| Opacità VFX altrui | P0 |
| Testo-a-voce per la chat (opzionale) | P2 |

---

## 6. Onboarding (primi 60 minuti)

| Minuto | Esperienza |
|---|---|
| 0–2 | Creazione personaggio (razza, genere, aspetto, Regno, classe) con anteprima delle armature T6 e T15 ("ecco chi diventerai") |
| 2–8 | Cutscene breve: un Monolito cade sul villaggio; tutorial di movimento e attacco base sul campo |
| 8–15 | Primo Tab-target, prime 3 skill, prima pozione; livello 5 |
| 15–25 | Primo "pull" guidato di 6 mob con AoE (il momento "vov" del grind) |
| 25–35 | Primo Monolito guidato (ondate) → libro abilità garantito |
| 35–45 | Fabbro: primo upgrade sicuro +0 → +3 |
| 45–60 | Scelta specializzazione al 10, primo dungeon guidato (Grotta dei Lupi in versione tutorial) |

- **Suggerimenti contestuali** (una volta sola, disattivabili), mai popup bloccanti a schermo intero.
- **"Codex" del nuovo giocatore:** 15 pagine illustrate consultabili.

---

## 7. Regole UI per il LLM che implementa
1. Ogni finestra interattiva usa `MOUSE_FILTER_STOP` e appartiene al gruppo `ui_panels`; le finestre modali al gruppo `blocking_modals` (già in uso nel prototipo).
2. Nessun click sulla UI deve passare al mondo 3D (`_is_pointer_over_ui()` del `PlayerController3D`).
3. Tutti gli stili passano da `MetinUITheme.gd` (nessun pulsante grigio di default).
4. Ogni testo visibile passa da chiavi di localizzazione (`tr("ui.inventory.title")`), file `locale/it.csv` e `locale/en.csv`.
5. Ogni nuova finestra ha un test statico che ne verifica l'esistenza e il filtro del mouse.
