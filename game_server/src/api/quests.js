// ============================================================================
// QUESTS API - Quest management
// ============================================================================

const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

// Quest definitions
const QUEST_DATA = {
  q_001: { name: 'Uccidi 10 Goblin', description: 'I goblin infestano la foresta...', exp_reward: 1000, gold_reward: 500, progress_max: 10 },
  q_002: { name: 'Raccogli Cristalli', description: '5 cristalli magici', exp_reward: 2000, gold_reward: 1000, progress_max: 5 },
  q_003: { name: 'Sconfiggi il Boss', description: 'Il Signore Oscuro', exp_reward: 5000, gold_reward: 2000, progress_max: 1 },
  q_004: { name: 'Esplora le Rovine', description: 'Trova l\'artefatto', exp_reward: 3000, gold_reward: 1500, progress_max: 3 },
  q_005: { name: 'Aiuta il Villaggio', description: 'Parla con 5 NPC', exp_reward: 500, gold_reward: 200, progress_max: 5 },
};

// GET /api/quests/:characterId
router.get('/:characterId', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM quests WHERE character_id = $1 ORDER BY accepted_at DESC',
      [req.params.characterId]
    );
    
    // Enrich with quest data
    const enriched = result.rows.map(q => ({
      ...q,
      name: QUEST_DATA[q.quest_id]?.name || 'Unknown Quest',
      description: QUEST_DATA[q.quest_id]?.description || '',
      exp_reward: QUEST_DATA[q.quest_id]?.exp_reward || 0,
      gold_reward: QUEST_DATA[q.quest_id]?.gold_reward || 0,
    }));
    
    res.json(enriched);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get quests' });
  }
});

// POST /api/quests/:characterId/accept
router.post('/:characterId/accept', authenticateToken, async (req, res) => {
  try {
    const { quest_id } = req.body;
    const questData = QUEST_DATA[quest_id];
    
    if (!questData) {
      return res.status(404).json({ error: 'Quest not found' });
    }
    
    await pool.query(
      `INSERT INTO quests (id, character_id, quest_id, status, progress, progress_max)
       VALUES ($1, $2, $3, 'active', 0, $4)`,
      [uuidv4(), req.params.characterId, quest_id, questData.progress_max]
    );
    
    res.status(201).json({ quest_id, name: questData.name, progress_max: questData.progress_max });
  } catch (error) {
    res.status(500).json({ error: 'Failed to accept quest' });
  }
});

// PUT /api/quests/:characterId/progress
router.put('/:characterId/progress', authenticateToken, async (req, res) => {
  try {
    const { quest_id, amount = 1 } = req.body;
    
    const result = await pool.query(
      `UPDATE quests SET progress = progress + $1 
       WHERE quest_id = $2 AND character_id = $3 AND status = 'active' AND progress < progress_max
       RETURNING *`,
      [amount, quest_id, req.params.characterId]
    );
    
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Quest not found or already completed' });
    }
    
    const quest = result.rows[0];
    const completed = quest.progress >= quest.progress_max;
    
    if (completed) {
      await pool.query(
        `UPDATE quests SET status = 'completed', completed_at = NOW() WHERE id = $1`,
        [quest.id]
      );
      
      // Give rewards
      const questData = QUEST_DATA[quest_id];
      if (questData) {
        await pool.query(
          `UPDATE characters SET gold = gold + $1, experience = experience + $2
           WHERE id = $3`,
          [questData.gold_reward, questData.exp_reward, req.params.characterId]
        );
      }
    }
    
    res.json({ ...quest, completed });
  } catch (error) {
    res.status(500).json({ error: 'Failed to update quest progress' });
  }
});

// GET /api/quests/available/:level
router.get('/available/:level', authenticateToken, async (req, res) => {
  const level = parseInt(req.params.level);
  const available = Object.entries(QUEST_DATA)
    .filter(([_, q]) => {
      const questLevel = Math.floor(q.exp_reward / 1000);
      return Math.abs(questLevel - level) <= 10;
    })
    .map(([id, data]) => ({ id, ...data }));
  
  res.json(available);
});

module.exports = router;