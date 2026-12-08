const express = require('express');
const router = express.Router();
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const RAID_DATA = {
  raid_001: { name: 'Covo del Drago', boss: 'Drago Oscuro', level: 50, hp: 500000, min_players: 6, max_players: 12, rewards: { gold: 100000, exp: 50000, items: ['crystal_gold', 'armor_dragon'] } },
  raid_002: { name: 'Torre del Mago', boss: 'Mago Supremo', level: 40, hp: 300000, min_players: 4, max_players: 8, rewards: { gold: 50000, exp: 25000, items: ['staff_magic', 'crystal_blue'] } },
  raid_003: { name: 'Fortezza Abbandonata', boss: 'Re dei Non-Morti', level: 30, hp: 200000, min_players: 4, max_players: 6, rewards: { gold: 30000, exp: 15000, items: ['sword_dark', 'shield_bone'] } },
};

router.get('/', authenticateToken, async (req, res) => {
  const available = Object.entries(RAID_DATA).map(([id, data]) => ({ id, ...data }));
  res.json(available);
});

router.get('/:id', authenticateToken, async (req, res) => {
  const raid = RAID_DATA[req.params.id];
  if (!raid) return res.status(404).json({ error: 'Raid not found' });
  res.json({ id: req.params.id, ...raid });
});

module.exports = router;