const express = require('express');
const router = express.Router();
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const ACHIEVEMENT_DATA = {
  first_kill: { name: 'Primo Sangue', description: 'Uccidi il tuo primo nemico', icon: '⚔️' },
  level_10: { name: 'Principiante', description: 'Raggiungi il livello 10', icon: '⭐' },
  level_50: { name: 'Guerriero', description: 'Raggiungi il livello 50', icon: '🔥' },
  quest_master: { name: 'Maestro delle Missioni', description: 'Completa 10 quest', icon: '📜' },
  gold_collector: { name: 'Collezionista', description: 'Accumula 100.000 Gold', icon: '💰' },
  pvp_winner: { name: 'Campione PvP', description: 'Vinci 10 duelli PvP', icon: '🏆' },
};

router.get('/:characterId', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM achievements WHERE character_id = $1 ORDER BY unlocked_at DESC',
      [req.params.characterId]
    );
    
    const enriched = result.rows.map(a => ({
      ...a,
      ...(ACHIEVEMENT_DATA[a.achievement_id] || { name: a.achievement_id, description: '' })
    }));
    
    res.json({
      unlocked: enriched,
      all: ACHIEVEMENT_DATA
    });
  } catch (error) {
    res.status(500).json({ error: 'Failed to get achievements' });
  }
});

router.post('/:characterId/unlock', authenticateToken, async (req, res) => {
  try {
    const { achievement_id } = req.body;
    const { v4: uuidv4 } = require('uuid');
    
    await pool.query(
      'INSERT INTO achievements (id, character_id, achievement_id) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING',
      [uuidv4(), req.params.characterId, achievement_id]
    );
    
    res.json({ success: true, achievement: ACHIEVEMENT_DATA[achievement_id] });
  } catch (error) {
    res.status(500).json({ error: 'Failed to unlock achievement' });
  }
});

module.exports = router;