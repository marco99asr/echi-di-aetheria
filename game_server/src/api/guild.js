// ============================================================================
// GUILD API
// ============================================================================

const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

// POST /api/guilds
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { name, characterId } = req.body;
    
    const existing = await pool.query('SELECT id FROM guilds WHERE name = $1', [name]);
    if (existing.rows.length > 0) {
      return res.status(409).json({ error: 'Guild name already taken' });
    }
    
    const guildId = uuidv4();
    await pool.query(
      'INSERT INTO guilds (id, name, leader_id, member_count) VALUES ($1, $2, $3, 1)',
      [guildId, name, characterId]
    );
    
    // Add leader as first member
    await pool.query(
      'INSERT INTO guild_members (id, guild_id, character_id, role) VALUES ($1, $2, $3, $4)',
      [uuidv4(), guildId, characterId, 'leader']
    );
    
    res.status(201).json({ id: guildId, name });
  } catch (error) {
    res.status(500).json({ error: 'Failed to create guild' });
  }
});

// GET /api/guilds/:id
router.get('/:id', authenticateToken, async (req, res) => {
  try {
    const guild = await pool.query(
      `SELECT g.*, 
        (SELECT json_agg(json_build_object('id', c.id, 'name', c.name, 'level', c.level, 'role', gm.role))
         FROM guild_members gm JOIN characters c ON c.id = gm.character_id WHERE gm.guild_id = g.id) as members
       FROM guilds g WHERE g.id = $1`,
      [req.params.id]
    );
    
    if (guild.rows.length === 0) {
      return res.status(404).json({ error: 'Guild not found' });
    }
    
    res.json(guild.rows[0]);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get guild' });
  }
});

// POST /api/guilds/:id/invite
router.post('/:id/invite', authenticateToken, async (req, res) => {
  try {
    const { characterId } = req.body;
    
    await pool.query(
      'INSERT INTO guild_members (id, guild_id, character_id, role) VALUES ($1, $2, $3, $4)',
      [uuidv4(), req.params.id, characterId, 'member']
    );
    
    await pool.query(
      'UPDATE guilds SET member_count = member_count + 1 WHERE id = $1',
      [req.params.id]
    );
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to invite member' });
  }
});

// DELETE /api/guilds/:id/kick/:characterId
router.delete('/:id/kick/:characterId', authenticateToken, async (req, res) => {
  try {
    await pool.query(
      'DELETE FROM guild_members WHERE guild_id = $1 AND character_id = $2',
      [req.params.id, req.params.characterId]
    );
    
    await pool.query(
      'UPDATE guilds SET member_count = member_count - 1 WHERE id = $1',
      [req.params.id]
    );
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to kick member' });
  }
});

// GET /api/guilds/search/:name
router.get('/search/:name', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name, level, member_count, max_members FROM guilds WHERE name ILIKE $1',
      [`%${req.params.name}%`]
    );
    
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: 'Failed to search guilds' });
  }
});

module.exports = router;