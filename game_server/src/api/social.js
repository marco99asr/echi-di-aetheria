const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

// POST /api/social/message
router.post('/message', authenticateToken, async (req, res) => {
  try {
    const { channel, message, recipient_id } = req.body;
    
    await pool.query(
      `INSERT INTO chat_messages (id, sender_id, channel, message, recipient_id)
       VALUES ($1, $2, $3, $4, $5)`,
      [uuidv4(), req.userId, channel, message, recipient_id || null]
    );
    
    res.status(201).json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to send message' });
  }
});

// GET /api/social/messages/:channel
router.get('/messages/:channel', authenticateToken, async (req, res) => {
  try {
    let query = 'SELECT cm.*, c.name as sender_name FROM chat_messages cm JOIN characters c ON c.id = cm.sender_id WHERE cm.channel = $1';
    const params = [req.params.channel];
    
    if (req.params.channel === 'whisper') {
      query += ' AND (cm.recipient_id = $2 OR cm.sender_id = $2)';
      params.push(req.userId);
    }
    
    query += ' ORDER BY cm.created_at DESC LIMIT 50';
    
    const result = await pool.query(query, params);
    res.json(result.rows.reverse());
  } catch (error) {
    res.status(500).json({ error: 'Failed to get messages' });
  }
});

// GET /api/social/players
router.get('/players', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name, level, class, race FROM characters ORDER BY last_saved DESC LIMIT 100'
    );
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get players' });
  }
});

module.exports = router;