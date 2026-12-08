const express = require('express');
const router = express.Router();
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

router.get('/:type', authenticateToken, async (req, res) => {
  try {
    const type = req.params.type;
    let query = 'SELECT name, level, experience, gold FROM characters ORDER BY ';
    
    switch (type) {
      case 'level':
        query += 'level DESC, experience DESC';
        break;
      case 'exp':
        query += 'experience DESC';
        break;
      case 'wealth':
        query += 'gold DESC';
        break;
      default:
        query += 'level DESC, experience DESC';
    }
    
    query += ' LIMIT 100';
    
    const result = await pool.query(query);
    const ranked = result.rows.map((row, index) => ({ rank: index + 1, ...row }));
    
    res.json(ranked);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get leaderboard' });
  }
});

module.exports = router;