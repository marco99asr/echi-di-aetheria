// ============================================================================
// INVENTORY API
// ============================================================================

const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const ITEM_DATA = {
  potion_hp: { name: 'Pozione Rossa', type: 'consumable', base_price: 100 },
  potion_mp: { name: 'Pozione Blu', type: 'consumable', base_price: 150 },
  sword_01: { name: 'Spada di Fuoco', type: 'weapon', base_price: 50000 },
  shield_01: { name: 'Scudo di Ferro', type: 'shield', base_price: 30000 },
  helm_01: { name: 'Elmo Acciaio', type: 'armor', base_price: 25000 },
  armor_01: { name: 'Armatura Drago', type: 'armor', base_price: 100000 },
  crystal_blue: { name: 'Cristallo Blu', type: 'material', base_price: 5000 },
  crystal_gold: { name: 'Cristallo d\'Oro', type: 'material', base_price: 50000 },
};

// GET /api/inventory/:characterId
router.get('/:characterId', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM items WHERE owner_id = $1 ORDER BY equipped DESC, rarity, item_id',
      [req.params.characterId]
    );
    
    const enriched = result.rows.map(item => ({
      ...item,
      ...(ITEM_DATA[item.item_id] || { name: item.item_id, type: 'unknown', base_price: 0 })
    }));
    
    res.json(enriched);
  } catch (error) {
    res.status(500).json({ error: 'Failed to get inventory' });
  }
});

// POST /api/inventory/:characterId/add
router.post('/:characterId/add', authenticateToken, async (req, res) => {
  try {
    const { item_id, quantity = 1, rarity = 'common' } = req.body;
    
    await pool.query(
      `INSERT INTO items (id, item_id, owner_id, quantity, rarity) VALUES ($1, $2, $3, $4, $5)`,
      [uuidv4(), item_id, req.params.characterId, quantity, rarity]
    );
    
    res.status(201).json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to add item' });
  }
});

// DELETE /api/inventory/:characterId/remove/:itemId
router.delete('/:characterId/remove/:itemId', authenticateToken, async (req, res) => {
  try {
    await pool.query(
      'DELETE FROM items WHERE id = $1 AND owner_id = $2',
      [req.params.itemId, req.params.characterId]
    );
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to remove item' });
  }
});

// PUT /api/inventory/:characterId/equip
router.put('/:characterId/equip', authenticateToken, async (req, res) => {
  try {
    const { item_id, slot } = req.body;
    
    // Unequip current item in slot
    await pool.query(
      'UPDATE items SET equipped = false, slot = -1 WHERE owner_id = $1 AND slot = $2',
      [req.params.characterId, slot]
    );
    
    // Equip new item
    await pool.query(
      'UPDATE items SET equipped = true, slot = $1 WHERE id = $2 AND owner_id = $3',
      [slot, item_id, req.params.characterId]
    );
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to equip item' });
  }
});

// POST /api/inventory/:characterId/use/:itemId
router.post('/:characterId/use/:itemId', authenticateToken, async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM items WHERE id = $1 AND owner_id = $2',
      [req.params.itemId, req.params.characterId]
    );
    
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    
    const item = result.rows[0];
    const itemData = ITEM_DATA[item.item_id];
    
    if (itemData?.type === 'consumable') {
      // Heal HP or MP
      if (item.item_id === 'potion_hp') {
        await pool.query(
          'UPDATE characters SET hp = LEAST(hp + 1000, max_hp) WHERE id = $1',
          [req.params.characterId]
        );
      } else if (item.item_id === 'potion_mp') {
        await pool.query(
          'UPDATE characters SET mp = LEAST(mp + 500, max_mp) WHERE id = $1',
          [req.params.characterId]
        );
      }
      
      // Remove consumed item
      if (item.quantity <= 1) {
        await pool.query('DELETE FROM items WHERE id = $1', [item.id]);
      } else {
        await pool.query('UPDATE items SET quantity = quantity - 1 WHERE id = $1', [item.id]);
      }
      
      res.json({ success: true, used: true });
    } else {
      res.json({ success: false, message: 'Item cannot be used' });
    }
  } catch (error) {
    res.status(500).json({ error: 'Failed to use item' });
  }
});

module.exports = router;