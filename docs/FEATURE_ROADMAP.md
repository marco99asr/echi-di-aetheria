# Feature Implementation Roadmap & Studio Backlog - "Echi di Aetheria"

Questo documento rappresenta la matrice di implementazione ufficiale del team di sviluppo multi-agente.
Ogni ciclo dell'**Autonomous Studio Engine** preleva il task successivo ad alta priorità, lo specifica, lo programma nel backend Node.js e nel client Godot, lo collauda con i test automatici e ne aggiorna lo stato.

---

## Stato Epiche & Funzionalità

### Epic 1: Combat Core, Tab-Targeting & Cleave
- [x] **1.1 Movimento Autoritativo & Sync WebSocket (20 Hz)** - `[VERIFIED]`
- [x] **1.2 Selezione Bersaglio con Tab-Targeting in Godot 4** - `[VERIFIED]`
- [x] **1.3 Calcolo Autoritativo del Danno (ATK vs DEF, Critici 2x, Trafiggenti)** - `[VERIFIED]`
- [x] **1.4 Fendente ad Area Frontale (Cleave Melee su Mob Aggruppati)** - `[VERIFIED]`
- [x] **1.5 Generazione Drop Fisico a Terra & Raccolta con Tasto Z** - `[VERIFIED]`

### Epic 2: Sistema Abilità Attive & Consumo MP (Active Skill Engine)
- [x] **2.1 Motore di Cast Abilità Lato Server Node.js (Cooldown, Costo MP, Durata Buff)** - `[VERIFIED]`
- [x] **2.2 Abilità Guerriero Corporale: Taglio a Tre Vie & Vortice della Spada** - `[VERIFIED]`
- [x] **2.3 Buff Persistenti: Aura della Spada & Estasi da Combattimento** - `[VERIFIED]`
- [x] **2.4 Pacchetti di Rete C2S_USE_SKILL, S2C_SKILL_CAST, S2C_BUFF_UPDATE** - `[VERIFIED]`
- [x] **2.5 Interfaccia Barra Rapida (Tasti 1, 2, 3, 4) in Godot 4** - `[VERIFIED]`

### Epic 3: Assedio ai Monoliti della Calamità & Bestiario Esteso
- [x] **3.1 Monolito del Dolore (Lv. 5) con Ondate al 75%, 50%, 25%** - `[VERIFIED]`
- [x] **3.2 Catalogo Mostri Completo (Segugi, Lupi, Orsi Bruni, Tigri delle Nevi, Orchi Guerrieri, Boss Re Demone)** - `[VERIFIED]`
- [x] **3.3 Monoliti Avanzati (Monolito della Battaglia Lv. 15, Monolito della Fede Lv. 25)** - `[VERIFIED]`
- [x] **3.4 Tabelle di Drop Dinamiche per Ciascun Tier di Monolito (Yang, Elisir, Pietre Spirituali)** - `[VERIFIED]`

### Epic 4: Mastro Forgiatore (Upgrade +0 -> +9)
- [x] **4.1 Logica di Upgrade Autoritativa nel Backend Node.js** - `[VERIFIED]`
- [x] **4.2 Percentuali di Successo, Costi in Yang e Consumo Materiali** - `[VERIFIED]`
- [x] **4.3 Rischio di Rottura dell'Oggetto & Protezione con Papiro Consacrato** - `[VERIFIED]`
- [x] **4.4 Pacchetti C2S_UPGRADE_ITEM e S2C_UPGRADE_RESULT** - `[VERIFIED]`

### Epic 5: Incastonamento Pietre Spirituali (Socketing System)
- [x] **5.1 Fino a 3 Slot Pietre per Armi e Corazze** - `[VERIFIED]`
- [x] **5.2 Pietra del Colpo Mortale (+Critico), Perforazione (+Pierce), Frettolosità (+Speed), Difesa (+Defense)** - `[VERIFIED]`
- [x] **5.3 Meccanica di Scheggiatura (Scheggia di Pietra) e Pulizia con Papiro Spettrale** - `[VERIFIED]`
- [x] **5.4 Pacchetti C2S_INSERT_STONE e S2C_STONE_RESULT** - `[VERIFIED]`

### Epic 6: Slot Equipaggiamento Estesi
- [x] **6.1 Griglia Equipaggiamento (Arma, Corazza, Elmo, Scudo, Stivali)** - `[VERIFIED]`
- [x] **6.2 Ricalcolo Automatico Statistiche (HP Max, Difesa Totale, Attacco Totale, Velocità, Critico)** - `[VERIFIED]`
- [x] **6.3 Pacchetti C2S_EQUIP_ITEM, C2S_UNEQUIP_ITEM e S2C_EQUIPMENT_UPDATE** - `[VERIFIED]`

### Epic 7: Sistema di Cavalcature & Combattimento a Cavallo
- [x] **7.1 Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)** - `[VERIFIED - Sprint #1]`
- [x] **7.2 Combattimento e Cleave da Sella con Portata Aumentata** - `[VERIFIED - Sprint #1]`

### Epic 8: Dungeon a Piani: La Torre dei Demoni
- [x] **8.1 Motore Dungeon a Istanze nel Server Node.js (DemonTowerInstance)** - `[VERIFIED]`
- [x] **8.2 Gestione 4 Piani, Obiettivi Ondate, Boss Re Demone e Fabbro di Torre (Upgrade 100% Gratuito)** - `[VERIFIED]`
- [x] **8.3 Pacchetti C2S_ENTER_DUNGEON e S2C_DUNGEON_EVENT** - `[VERIFIED]`

### Epic 9: Gruppi & Guerre tra Gilde
- [x] **9.1 Sistema Party con Condivisione Esperienza e Barre Vita Alleati** - `[VERIFIED - Sprint #2]`
- [x] **9.2 Fondazione Gilde e Battaglie ad Arena** - `[VERIFIED - Sprint #3]`

### Epic 10: Mercatini Privati & Commercio
- [x] **10.1 Negozio Privato a Banchetto (Fagotto) con Prezzi in Yang** - `[VERIFIED - Sprint #4]`
- [x] **10.2 Scambio Diretto 1v1 tra Giocatori con Conferma a Due Fasi** - `[VERIFIED - Sprint #5]`

### Epic 11: Alchimia delle Pietre del Drago & Ruota Alchemica
- [x] **11.1 Implementazione del Sistema di Alchimia delle Pietre del Drago** - `[VERIFIED - Sprint #6]`
- [x] **11.2 Aggiunta della Ruota Alchemica e delle sue funzionalità** - `[VERIFIED - Sprint #7]`
- [x] **11.3 Aggiornamento delle Formule di Danno per includere l'effetto delle Pietre del Drago** - `[VERIFIED - Sprint #8]`

### Epic 12: Missioni del Biologo Chaegirab & Ricerca Botanica
- [x] **12.1 La Chiamata del Biologo: Incontra il Biologo Chaegirab nel villaggio di Atheria e inizia la tua ricerca botanica.** - `[VERIFIED - Sprint #9]`
- [x] **12.2 Raccolta di Campioni:  Elimina i mostri indicati da Chaegirab per raccogliere i campioni botanici necessari (es. Fiore di Luna Oscura, Radice di Ghiaccio, Foglia di Fuoco). Ogni campione ha un tasso di drop specifico.** - `[VERIFIED - Sprint #10]`
- [x] **12.3 La Ricerca Completata: Presenta i campioni raccolti al Biologo Chaegirab per ricevere ricompense permanenti alle statistiche base (Forza, Destrezza, Intelligenza, Vigore) in base al tipo di campione fornito.** - `[VERIFIED - Sprint #11]`

### Epic 13: Catacombe dell'Aether Oscuro & Boss Azrael
- [x] **13.1 Progettazione delle Catacombe dell'Aether Oscuro** - `[VERIFIED - Sprint #12]`
- [x] **13.2 Sviluppo del Boss Azrael e delle sue abilità** - `[VERIFIED - Sprint #13]`
- [x] **13.3 Integrazione del Totem della Tortura e meccaniche di Aether Oscuro** - `[VERIFIED - Sprint #14]`

### Epic 14: Sistema Pesca, Giacimenti Minerari & Raffinazione
- [x] **14.1 Implementazione del Sistema di Pesca** - `[VERIFIED - Sprint #15]`
- [x] **14.2 Creazione di Giacimenti Minerari e Modalità di Estrazione** - `[VERIFIED - Sprint #16]`
- [x] **14.3 Sviluppo del Sistema di Raffinazione e Materiali Rari** - `[VERIFIED - Sprint #17]`

### Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- [x] **15.1 Sviluppo del sistema di evoluzione dei pet** - `[VERIFIED - Sprint #18]`
- [x] **15.2 Definizione delle statistiche, abilità e design dei cuccioli di boss** - `[VERIFIED - Sprint #19]`
- [x] **15.3 Integrazione dei cuccioli di boss nel sistema di combattimento e gestione del personaggio** - `[VERIFIED - Sprint #20]`
- [x] **15.4 Sviluppo delle cavalcature eroiche e delle loro abilità speciali** - `[VERIFIED - Sprint #21]`
- [x] **15.5 Implementazione di eventi e sfide per ottenere cuccioli di boss e cavalcature eroiche** - `[VERIFIED - Sprint #22]`
- [x] **15.6 Bilanciamento dei cuccioli di boss e cavalcature eroiche per garantire un gameplay equilibrato** - `[VERIFIED - Sprint #23]`

### Epic 16: Guerra dei Tre Regni & Assedio al Castello Imperiale
- [x] **16.1 Implementazione dei Santuari di Confine** - `[VERIFIED - Sprint #24]`
- [x] **16.2 Sviluppo del sistema di bonus regno** - `[VERIFIED - Sprint #1]`
- [x] **16.3 Creazione del meccanismo dell'Assedio al Castello Imperiale** - `[VERIFIED - Sprint #1]`

### Epic 17: Sistema Stole del Maestro, Talismani Elementali & Costumi
- [x] **17.1 Implementazione Sistema Stole del Maestro** - `[VERIFIED - Sprint #2]`
- [x] **17.2 Creazione Talismani Elementali** - `[VERIFIED - Sprint #3]`
- [x] **17.3 Aggiunta Costumi con Bonus Statistici e Estetici** - `[VERIFIED - Sprint #4]`

### Epic 18: Risveglio delle 8 Dottrine & Abilità Sesto Senso (Lv. 90-120)
- [x] **18.1 Implementazione del Sistema delle 8 Dottrine** - `[VERIFIED - Sprint #5]`
- [x] **18.2 Sviluppo delle Abilità Sesto Senso** - `[VERIFIED - Sprint #6]`
- [x] **18.3 Aggiornamento del Sistema di Livelli (90-120)** - `[VERIFIED - Sprint #7]`

### Epic 19: Alchimia delle Pietre del Drago & Ruota Alchemica
- [x] **19.1 Sviluppo del sistema di Alchimia delle Pietre del Drago** - `[VERIFIED - Sprint #8]`
- [x] **19.2 Implementazione della Ruota Alchemica e delle sue meccaniche** - `[VERIFIED - Sprint #9]`
- [x] **19.3 Bilanciamento e aggiustamento dei bonus elementali passivi** - `[VERIFIED - Sprint #10]`

### Epic 20: Missioni del Biologo Chaegirab & Ricerca Botanica
- [x] **20.1 Il Chiamata del Biologo** - `[VERIFIED - Sprint #11]`
- [x] **20.2 Campioni Rari** - `[VERIFIED - Sprint #12]`
- [x] **20.3 La Ricerca Completata** - `[VERIFIED - Sprint #13]`

### Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- [x] **21.1 Sviluppo del dungeon Catacombe dell'Aether Oscuro (7 livelli)** - `[VERIFIED - Sprint #14]`
- [x] **21.2 Implementazione dei Totem della Tortura con effetti negativi diversi (es. riduzione ATK, Velocità, DEF)** - `[VERIFIED - Sprint #15]`
- [x] **21.3 Definizione e implementazione del boss Azrael, Signore della Morte, con abilità uniche e fasi di combattimento** - `[VERIFIED - Sprint #16]`
- [x] **21.4 Aggiunta di nuove ricompense leggendarie all'Epic 21 (armi, armature, accessori)** - `[VERIFIED - Sprint #17]`
- [x] **21.5 Creazione del titolo 'Cacciatore di Azrael' per i giocatori che sconfiggono Azrael in una determinata quantità di tempo** - `[VERIFIED - Sprint #19]`

### Epic 22: Sistema Pesca, Giacimenti Minerari & Raffinazione
- [x] **22.1 Implementazione del sistema di pesca** - `[VERIFIED - Sprint #20]`
- [x] **22.2 Implementazione del sistema di estrazione mineraria** - `[VERIFIED - Sprint #21]`
- [x] **22.3 Implementazione del sistema di raffinamento** - `[VERIFIED - Sprint #22]`

### Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- [x] **23.1 Implementazione del sistema di crescita dei cuccioli di boss** - `[VERIFIED - Sprint #1]`
- [x] **23.2 Definizione delle abilità passive dei cuccioli di boss per ogni tipo di boss** - `[VERIFIED - Sprint #2]`
- [x] **23.3 Creazione di nuovi dungeon e eventi per ottenere cuccioli di boss** - `[VERIFIED - Sprint #3]`
- [x] **23.4 Implementazione del sistema di fusione per ottenere le Cavalcature Eroiche** - `[VERIFIED - Sprint #1 | score 100]`
- [x] **23.5 Definizione delle abilità speciali delle Cavalcature Eroiche** - `[VERIFIED - Sprint #1 | score 100]`
- [x] **23.6 Bilanciamento dei bonus statistici di cuccioli di boss e Cavalcature Eroiche** - `[VERIFIED - Sprint #2 | score 100]`
