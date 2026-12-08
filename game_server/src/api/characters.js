// ============================================================================
// CHARACTERS API - Create, Get, Update characters
// ============================================================================

const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const RACE_BASE_STATS = {
  human: { hp: 100, mp: 50, attack: 10, defense: 5, magic_attack: 5, magic_defense: 5, speed: 100 },
  elf: { hp: 80, mp: 70, attack: 8, defense: 3, magic_attack: 12, magic_defense: 8, speed: 110 },
  orc: { hp: 150, mp: 30, attack: 15, defense: 10, magic_attack: 2, magic_defense: 3, speed: 80 },
  dwarf: { hp: 120, mp: 40, attack: 12, defense: 12, magic_attack: 4, magic_defense: 6, speed: 90 },
};

// POST /api/characters
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { name, race, class: charClass, gender } = req.body;
    
    if (!name || !race || !charClass || !gender) {
      return res.status(400).json({ error: 'All fields required' });
    }
    
    // Check name availability
    const existing = await pool.query(
      'SELECT id FROM characters WHERE name = $1',
      [name]
    );
    if (existing.rows.length > 0) {
      return res.status(409).json({ error: 'Character name already taken' });
    }
    
    // Base stats from race
    const baseStats = RACE_BASE_STATS[race] || RACE_BASE_STATS.human;
    
    const charId = uuidv4();
    await pool.query(
      `INSERT INTO characters (id, user_id, name, race, class, gender, hp, mp, max_hp, max_mp, attack, defense, magic_attack, magic_defense, speed)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15)`,
      [
        charId, req.userId, name, race, charClass, gender,
        baseStats.hp, baseStats.mp, baseStats.hp, baseStats.mp,
        baseStats.attack, baseStats.defense, baseStats.magic_attack, baseStats.magic_defense,
        baseStats.speed
      ]
    );
    
    res.status(201).json({ id: charId, name, race, class: charClass, gender, ...baseStats });
  } catch (error) {
    console.error('Create character error:', error);
    res.status(500).json({ error: 'Failed to create character' });
  }
});

// GET /api/characters/:id
router.get('/:id', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT c.*, 
        (SELECT json_agg(json_build_object('id', i.id, 'item_id', i.item_id, 'rarity', i.rarity, 'equipped', i.equipped, 'quantity', i.quantity))
         FROM items i WHERE i.owner_id = c.id) as inventory,
        (SELECT json_agg(json_build_object('id', q.id, 'quest_id', q.quest_id, 'status', q.status, 'progress', q.progress, 'progress_max', q.progress_max))
         FROM quests q WHERE q.character_id = c.id) as quests,
        (SELECT json_agg(json_build_object('id', a.id, 'achievement_id', a.achievement_id))
         FROM achievements a WHERE a.character_id = c.id) as achievements
       FROM characters c WHERE c.id = $1 AND c.user_id = $2`,
      [req.params.id, req.userId]
    );
    
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Character not found' });
    }
    
    res.json(result.rows[0]);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get character' });
  }
});

// PUT /api/characters/:id/save
router.put('/:id/save', authenticateToken, async (req, res) => {
  try {
    const { hp, mp, gold, experience, level, attack, defense } = req.body;
    
    await pool.query(
      `UPDATE characters SET hp = $1, mp = $2, gold = $3, experience = $4, level = $5,
       attack = $6, defense = $7, last_saved = NOW()
       WHERE id = $8 AND user_id = $9`,
      [hp, mp, gold, experience, level, attack, defense, req.params.id, req.userId]
    );
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to save character' });
  }
});

// GET /api/characters/:id/inventory
router.get('/:id/inventory', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM items WHERE owner_id = $1 ORDER BY rarity, item_id',
      [req.params.id]
    );
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get inventory' });
  }
});

module.exports = router;