const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

// GET /api/market
router.get('/', authenticateToken, async (req, res) => {
  try {
    const { category, min_price, max_price, rarity } = req.query;
    let query = `SELECT ml.*, c.name as seller_name
                 FROM market_listings ml
                 JOIN characters c ON c.id = ml.seller_id
                 WHERE ml.status = 'active' AND ml.expires_at > NOW()`;
    const params = [];
    
    if (category) {
      params.push(category);
      query += ` AND ml.item_id IN (SELECT item_id FROM items WHERE type = $${params.length})`;
    }
    if (min_price) {
      params.push(min_price);
      query += ` AND ml.price >= $${params.length}`;
    }
    if (max_price) {
      params.push(max_price);
      query += ` AND ml.price <= $${params.length}`;
    }
    
    query += ' ORDER BY ml.price ASC LIMIT 50';
    
    const result = await pool.query(query, params);
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get market listings' });
  }
});

// POST /api/market
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { item_id, price, quantity = 1 } = req.body;
    
    await pool.query(
      `INSERT INTO market_listings (id, seller_id, item_id, price, quantity, expires_at)
       VALUES ($1, $2, $3, $4, $5, NOW() + INTERVAL '14 days')`,
      [uuidv4(), req.userId, item_id, price, quantity]
    );
    
    res.status(201).json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to create listing' });
  }
});

// POST /api/market/:id/buy
router.post('/:id/buy', authenticateToken, async (req, res) => {
  try {
    const listing = await pool.query('SELECT * FROM market_listings WHERE id = $1 AND status = $2', [req.params.id, 'active']);
    if (listing.rows.length === 0) return res.status(404).json({ error: 'Listing not found' });
    
    await pool.query('UPDATE market_listings SET status = $1 WHERE id = $2', ['sold', req.params.id]);
    await pool.query('UPDATE characters SET gold = gold - $1 WHERE id = $2', [listing.rows[0].price, req.body.buyer_id]);
    await pool.query('UPDATE characters SET gold = gold + $1 WHERE id = $2', [listing.rows[0].price, listing.rows[0].seller_id]);
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to buy item' });
  }
});

module.exports = router;