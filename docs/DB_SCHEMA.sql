-- Database Schema for Metin Clone (Vertical Slice)
-- PostgreSQL & SQLite compatible DDL

CREATE TABLE IF NOT EXISTS accounts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username VARCHAR(64) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(128),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP
);

CREATE TABLE IF NOT EXISTS characters (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    account_id INTEGER NOT NULL,
    name VARCHAR(32) UNIQUE NOT NULL,
    class_type VARCHAR(16) DEFAULT 'WARRIOR',
    level INTEGER DEFAULT 1,
    exp INTEGER DEFAULT 0,
    yang INTEGER DEFAULT 500,
    stat_str INTEGER DEFAULT 15,
    stat_dex INTEGER DEFAULT 10,
    stat_int INTEGER DEFAULT 5,
    stat_con INTEGER DEFAULT 15,
    current_hp INTEGER DEFAULT 750,
    max_hp INTEGER DEFAULT 750,
    current_mp INTEGER DEFAULT 250,
    max_mp INTEGER DEFAULT 250,
    pos_x REAL DEFAULT 0.0,
    pos_y REAL DEFAULT 0.0,
    pos_z REAL DEFAULT 0.0,
    rotation_y REAL DEFAULT 0.0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(account_id) REFERENCES accounts(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS item_templates (
    id INTEGER PRIMARY KEY,
    name VARCHAR(64) NOT NULL,
    type VARCHAR(32) NOT NULL, -- weapon, armor, consumable, material, currency
    subtype VARCHAR(32),       -- sword, two_handed, potion, metin_chest
    min_attack INTEGER DEFAULT 0,
    max_attack INTEGER DEFAULT 0,
    defense INTEGER DEFAULT 0,
    health_restore INTEGER DEFAULT 0,
    mana_restore INTEGER DEFAULT 0,
    icon_file VARCHAR(128),
    model_file VARCHAR(128),
    buy_price INTEGER DEFAULT 0,
    sell_price INTEGER DEFAULT 0,
    upgrade_level INTEGER DEFAULT 0
);

CREATE TABLE IF NOT EXISTS inventories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    slot_index INTEGER NOT NULL,
    item_id INTEGER NOT NULL,
    count INTEGER DEFAULT 1,
    FOREIGN KEY(character_id) REFERENCES characters(id) ON DELETE CASCADE,
    FOREIGN KEY(item_id) REFERENCES item_templates(id),
    UNIQUE(character_id, slot_index)
);

CREATE TABLE IF NOT EXISTS mob_templates (
    id INTEGER PRIMARY KEY,
    name VARCHAR(64) NOT NULL,
    mob_type VARCHAR(32) NOT NULL, -- monster, boss, metin_stone, npc
    level INTEGER DEFAULT 1,
    max_hp INTEGER NOT NULL,
    attack_power INTEGER DEFAULT 10,
    defense_power INTEGER DEFAULT 5,
    exp_reward INTEGER DEFAULT 20,
    min_yang_drop INTEGER DEFAULT 10,
    max_yang_drop INTEGER DEFAULT 50,
    model_file VARCHAR(128)
);

CREATE TABLE IF NOT EXISTS drop_tables (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    mob_template_id INTEGER NOT NULL,
    item_template_id INTEGER NOT NULL,
    drop_chance_percent REAL NOT NULL, -- e.g. 5.0 for 5%
    min_count INTEGER DEFAULT 1,
    max_count INTEGER DEFAULT 1,
    FOREIGN KEY(mob_template_id) REFERENCES mob_templates(id),
    FOREIGN KEY(item_template_id) REFERENCES item_templates(id)
);

-- Seed Initial Game Data
INSERT OR IGNORE INTO item_templates (id, name, type, subtype, min_attack, max_attack, defense, health_restore, mana_restore, icon_file, model_file, buy_price, sell_price, upgrade_level)
VALUES
(1, 'Yang', 'currency', 'gold', 0, 0, 0, 0, 0, 'icon_1.png', 'yang_pile.glb', 1, 1, 0),
(10, 'Pozione Rossa (P)', 'consumable', 'potion', 0, 0, 0, 300, 0, 'icon_10.png', 'red_potion.glb', 120, 60, 0),
(20, 'Pozione Blu (P)', 'consumable', 'potion', 0, 0, 0, 0, 150, 'icon_20.png', 'blue_potion.glb', 240, 120, 0),
(101, 'Spada +0', 'weapon', 'sword', 15, 22, 0, 0, 0, 'icon_101.png', 'sword_base.glb', 500, 250, 0),
(105, 'Spada della Luna Piena', 'weapon', 'sword', 85, 110, 0, 0, 0, 'icon_105.png', 'weapon_105.glb', 15000, 7500, 0),
(201, 'Forziere Metin del Dolore', 'consumable', 'metin_chest', 0, 0, 0, 0, 0, 'icon_201.png', 'chest_metin.glb', 0, 5000, 0);

INSERT OR IGNORE INTO mob_templates (id, name, mob_type, level, max_hp, attack_power, defense_power, exp_reward, min_yang_drop, max_yang_drop, model_file)
VALUES
(101, 'Cane Selvaggio', 'monster', 1, 240, 22, 6, 35, 15, 45, 'mob_wild_dog.glb'),
(102, 'Lupo Alfa', 'monster', 3, 450, 38, 12, 75, 30, 90, 'mob_alpha_wolf.glb'),
(8001, 'Roccia Metin del Dolore', 'metin_stone', 5, 10000, 0, 20, 650, 200, 800, 'metin_stone_8001.glb');

INSERT OR IGNORE INTO drop_tables (mob_template_id, item_template_id, drop_chance_percent, min_count, max_count)
VALUES
(101, 10, 35.0, 1, 2),   -- Cane Selvaggio -> Pozione Rossa 35%
(101, 101, 12.0, 1, 1),  -- Cane Selvaggio -> Spada +0 12%
(102, 10, 45.0, 1, 3),   -- Lupo Alfa -> Pozione Rossa 45%
(102, 20, 30.0, 1, 2),   -- Lupo Alfa -> Pozione Blu 30%
(8001, 105, 15.0, 1, 1), -- Roccia Metin -> Spada della Luna Piena 15%
(8001, 201, 100.0, 1, 1),-- Roccia Metin -> Forziere Metin del Dolore 100%
(8001, 10, 90.0, 5, 10); -- Roccia Metin -> Pozioni Rosse 90% (5-10 pile)


-- Schema Migration for [7.1] Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)
CREATE TABLE IF NOT EXISTS feature_7_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_7_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [7.2] Combattimento e Cleave da Sella con Portata Aumentata
CREATE TABLE IF NOT EXISTS feature_7_2_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, character_id INTEGER NOT NULL, target_id INTEGER NOT NULL, executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, bonus_applied INTEGER);


-- Schema Migration for [9.1] Sistema Party con Condivisione Esperienza e Barre Vita Alleati
CREATE TABLE IF NOT EXISTS feature_9_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_9_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [9.2] Fondazione Gilde e Battaglie ad Arena
CREATE TABLE IF NOT EXISTS feature_9_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_9_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [10.1] Negozio Privato a Banchetto (Fagotto) con Prezzi in Yang
CREATE TABLE IF NOT EXISTS feature_10_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_10_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [10.2] Scambio Diretto 1v1 tra Giocatori con Conferma a Due Fasi
CREATE TABLE IF NOT EXISTS feature_10_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_10_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [11.1] Implementazione del Sistema di Alchimia delle Pietre del Drago
CREATE TABLE IF NOT EXISTS feature_11_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_11_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [11.2] Aggiunta della Ruota Alchemica e delle sue funzionalità
CREATE TABLE IF NOT EXISTS feature_11_2_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  character_id INTEGER NOT NULL,
  target_id INTEGER NOT NULL,
  parameter INTEGER NOT NULL,
  executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [11.3] Aggiornamento delle Formule di Danno per includere l'effetto delle Pietre del Drago
CREATE TABLE IF NOT EXISTS feature_11_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_11_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [12.1] La Chiamata del Biologo: Incontra il Biologo Chaegirab nel villaggio di Atheria e inizia la tua ricerca botanica.
CREATE TABLE IF NOT EXISTS feature_12_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_12_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [12.2] Raccolta di Campioni:  Elimina i mostri indicati da Chaegirab per raccogliere i campioni botanici necessari (es. Fiore di Luna Oscura, Radice di Ghiaccio, Foglia di Fuoco). Ogni campione ha un tasso di drop specifico.
CREATE TABLE IF NOT EXISTS feature_12_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_12_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [12.3] La Ricerca Completata: Presenta i campioni raccolti al Biologo Chaegirab per ricevere ricompense permanenti alle statistiche base (Forza, Destrezza, Intelligenza, Vigore) in base al tipo di campione fornito.
CREATE TABLE IF NOT EXISTS feature_12_3_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    sample_types TEXT NOT NULL
);


-- Schema Migration for [13.1] Progettazione delle Catacombe dell'Aether Oscuro
CREATE TABLE IF NOT EXISTS feature_13_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_13_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [13.2] Sviluppo del Boss Azrael e delle sue abilità
CREATE TABLE IF NOT EXISTS feature_13_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_13_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [13.3] Integrazione del Totem della Tortura e meccaniche di Aether Oscuro
CREATE TABLE IF NOT EXISTS feature_13_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_13_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [14.1] Implementazione del Sistema di Pesca
CREATE TABLE IF NOT EXISTS feature_14_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_14_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [14.2] Creazione di Giacimenti Minerari e Modalità di Estrazione
CREATE TABLE IF NOT EXISTS feature_14_2_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    target_id INTEGER NOT NULL,
    parameter INTEGER NOT NULL,
    executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [14.3] Sviluppo del Sistema di Raffinazione e Materiali Rari
CREATE TABLE IF NOT EXISTS feature_14_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_14_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [15.1] Sviluppo del sistema di evoluzione dei pet
CREATE TABLE IF NOT EXISTS feature_15_1_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    pet_id INTEGER NOT NULL,
    parameter INTEGER NOT NULL,
    executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [15.2] Definizione delle statistiche, abilità e design dei cuccioli di boss
CREATE TABLE IF NOT EXISTS feature_15_2_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  character_id INTEGER NOT NULL,
  target_id INTEGER NOT NULL,
  parameter INTEGER NOT NULL,
  executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [15.3] Integrazione dei cuccioli di boss nel sistema di combattimento e gestione del personaggio
CREATE TABLE IF NOT EXISTS feature_15_3_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  character_id INTEGER NOT NULL,
  target_id INTEGER NOT NULL,
  parameter INTEGER NOT NULL,
  executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [15.4] Sviluppo delle cavalcature eroiche e delle loro abilità speciali
CREATE TABLE IF NOT EXISTS feature_15_4_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_15_4',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [15.5] Implementazione di eventi e sfide per ottenere cuccioli di boss e cavalcature eroiche
CREATE TABLE IF NOT EXISTS feature_15_5_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_15_5',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [15.6] Bilanciamento dei cuccioli di boss e cavalcature eroiche per garantire un gameplay equilibrato
CREATE TABLE IF NOT EXISTS feature_15_6_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  character_id INTEGER NOT NULL,
  target_id INTEGER NOT NULL,
  parameter INTEGER NOT NULL,
  executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [16.1] Implementazione dei Santuari di Confine
CREATE TABLE IF NOT EXISTS feature_16_1_sanctuaries (id INTEGER PRIMARY KEY AUTOINCREMENT, name VARCHAR(255) NOT NULL, location_x REAL NOT NULL, location_y REAL NOT NULL, radius REAL NOT NULL, faction_id INTEGER NOT NULL, UNIQUE (name));


-- Schema Migration for [16.2] Sviluppo del sistema di bonus regno
CREATE TABLE IF NOT EXISTS feature_16_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_16_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [16.3] Creazione del meccanismo dell'Assedio al Castello Imperiale
CREATE TABLE IF NOT EXISTS feature_16_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_16_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [17.1] Implementazione Sistema Stole del Maestro
CREATE TABLE IF NOT EXISTS feature_17_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_17_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [17.2] Creazione Talismani Elementali
CREATE TABLE IF NOT EXISTS feature_17_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_17_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [17.3] Aggiunta Costumi con Bonus Statistici e Estetici
CREATE TABLE IF NOT EXISTS feature_17_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_17_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [18.1] Implementazione del Sistema delle 8 Dottrine
CREATE TABLE IF NOT EXISTS feature_18_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_18_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [18.2] Sviluppo delle Abilità Sesto Senso
CREATE TABLE IF NOT EXISTS feature_18_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_18_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [18.3] Aggiornamento del Sistema di Livelli (90-120)
CREATE TABLE IF NOT EXISTS feature_18_3_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  character_id INTEGER NOT NULL,
  executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  parameter INTEGER NOT NULL,
  bonus_applied INTEGER NOT NULL
);


-- Schema Migration for [19.1] Sviluppo del sistema di Alchimia delle Pietre del Drago
CREATE TABLE IF NOT EXISTS feature_19_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_19_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [19.2] Implementazione della Ruota Alchemica e delle sue meccaniche
CREATE TABLE IF NOT EXISTS feature_19_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_19_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [19.3] Bilanciamento e aggiustamento dei bonus elementali passivi
CREATE TABLE IF NOT EXISTS feature_19_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_19_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [20.1] Il Chiamata del Biologo
CREATE TABLE IF NOT EXISTS feature_20_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_20_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [20.2] Campioni Rari
CREATE TABLE IF NOT EXISTS feature_20_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_20_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [20.3] La Ricerca Completata
CREATE TABLE IF NOT EXISTS feature_20_3_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, character_id INTEGER NOT NULL, target_id INTEGER NOT NULL, parameter INTEGER NOT NULL, executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP);


-- Schema Migration for [21.1] Sviluppo del dungeon Catacombe dell'Aether Oscuro (7 livelli)
CREATE TABLE IF NOT EXISTS feature_21_1_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, character_id INTEGER NOT NULL, level INTEGER NOT NULL, entered_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP);


-- Schema Migration for [21.2] Implementazione dei Totem della Tortura con effetti negativi diversi (es. riduzione ATK, Velocità, DEF)
CREATE TABLE IF NOT EXISTS feature_21_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_21_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [21.3] Definizione e implementazione del boss Azrael, Signore della Morte, con abilità uniche e fasi di combattimento
CREATE TABLE IF NOT EXISTS feature_21_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_21_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [21.4] Aggiunta di nuove ricompense leggendarie all'Epic 21 (armi, armature, accessori)
CREATE TABLE IF NOT EXISTS feature_21_4_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_21_4',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [21.5] Creazione del titolo 'Cacciatore di Azrael' per i giocatori che sconfiggono Azrael in una determinata quantità di tempo
CREATE TABLE IF NOT EXISTS feature_21_5_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, character_id INTEGER NOT NULL, executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, bonus_applied INTEGER);


-- Schema Migration for [22.1] Implementazione del sistema di pesca
CREATE TABLE IF NOT EXISTS feature_22_1_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, character_id INTEGER NOT NULL, target_id INTEGER NOT NULL, executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, fish_caught TEXT, bonus_applied INTEGER);


-- Schema Migration for [22.2] Implementazione del sistema di estrazione mineraria
CREATE TABLE IF NOT EXISTS feature_22_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_22_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [22.3] Implementazione del sistema di raffinamento
CREATE TABLE IF NOT EXISTS feature_22_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_22_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [23.1] Implementazione del sistema di crescita dei cuccioli di boss
CREATE TABLE IF NOT EXISTS feature_23_1_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_23_1',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [23.2] Definizione delle abilità passive dei cuccioli di boss per ogni tipo di boss
CREATE TABLE IF NOT EXISTS feature_23_2_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_23_2',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema Migration for [23.3] Creazione di nuovi dungeon e eventi per ottenere cuccioli di boss
CREATE TABLE IF NOT EXISTS feature_23_3_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) DEFAULT 'feature_23_3',
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema migration for [23.4] Implementazione del sistema di fusione per ottenere le Cavalcature Eroiche
CREATE TABLE IF NOT EXISTS feature_23_4_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) NOT NULL,
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema migration for [23.5] Definizione delle abilità speciali delle Cavalcature Eroiche
CREATE TABLE IF NOT EXISTS feature_23_5_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) NOT NULL,
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Schema migration for [23.6] Bilanciamento dei bonus statistici di cuccioli di boss e Cavalcature Eroiche
CREATE TABLE IF NOT EXISTS feature_23_6_state (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id INTEGER NOT NULL,
    feature_id VARCHAR(32) NOT NULL,
    power_value INTEGER DEFAULT 100,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
