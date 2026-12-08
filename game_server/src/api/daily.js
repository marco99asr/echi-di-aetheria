const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const DAILY_ORDERS = new Array(8).fill(null).map((_, i) => ({
  id: `daily_${String(i + 1).padStart(3, '0')}`,
  name: `Ordine Giornaliero #${i + 1}`,
  description: i % 2 === 0 ? 'Uccidi nemici' : 'Raccogli materiali',
  difficulty: ['facile', 'facile', 'medio', 'medio', 'medio', 'difficile', 'difficile', 'epico'][i],
  progress_max: [5, 10, 15, 20, 25, 30, 40, 50][i],
  exp_reward: [1000, 2000, 3000, 4000, 5000, 7500, 10000, 20000][i],
  gold_reward: [500, 1000, 2000, 3000, 4000, 5000, 7500, 15000][i],
}));

router.get('/:characterId', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM daily_orders WHERE character_id = $1 AND reset_at > NOW() ORDER BY order_id',
      [req.params.characterId]
    );
    
    res.json({
      orders: result.rows.length > 0 ? result.rows.map(o => ({
        ...o,
        ...DAILY_ORDERS.find(d => d.id === o.order_id)
      })) : DAILY_ORDERS,
      all_orders: DAILY_ORDERS
    });
  } catch (error) {
    res.status(500).json({ error: 'Failed to get daily orders' });
  }
});

router.post('/:characterId/accept', authenticateToken, async (req, res) => {
  try {
    const { order_id } = req.body;
    const orderData = DAILY_ORDERS.find(d => d.id === order_id);
    if (!orderData) return res.status(404).json({ error: 'Order not found' });
    
    await pool.query(
      `INSERT INTO daily_orders (id, character_id, order_id, progress_max, reset_at)
       VALUES ($1, $2, $3, $4, NOW() + INTERVAL '24 hours')`,
      [uuidv4(), req.params.characterId, order_id, orderData.progress_max]
    );
    
    res.status(201).json({ order_id, ...orderData });
  } catch (error) {
    res.status(500).json({ error: 'Failed to accept order' });
  }
});

module.exports = router;