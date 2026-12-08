const express = require('express');
const router = express.Router();
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const SHOP_DATA = {
  weapons: [
    { id: 'shop_sword_01', name: 'Spada di Ferro', price: 5000, rarity: 'common', stats: { attack: 15 } },
    { id: 'shop_sword_02', name: 'Spada d\'Acciaio', price: 15000, rarity: 'uncommon', stats: { attack: 30 } },
    { id: 'shop_sword_03', name: 'Spada di Fiamma', price: 50000, rarity: 'rare', stats: { attack: 55 } },
  ],
  armor: [
    { id: 'shop_armor_01', name: 'Armatura di Cuoio', price: 3000, rarity: 'common', stats: { defense: 10 } },
    { id: 'shop_armor_02', name: 'Cotta di Maglia', price: 12000, rarity: 'uncommon', stats: { defense: 25 } },
  ],
  consumables: [
    { id: 'potion_hp', name: 'Pozione Rossa', price: 100, rarity: 'common', stats: { heal_hp: 1000 } },
    { id: 'potion_mp', name: 'Pozione Blu', price: 150, rarity: 'common', stats: { heal_mp: 500 } },
    { id: 'potion_big_hp', name: 'Mega Pozione Rossa', price: 500, rarity: 'uncommon', stats: { heal_hp: 5000 } },
  ],
  materials: [
    { id: 'crystal_blue', name: 'Cristallo Blu', price: 5000, rarity: 'rare' },
    { id: 'crystal_gold', name: 'Cristallo d\'Oro', price: 50000, rarity: 'legendary' },
  ],
};

router.get('/:category', authenticateToken, async (req, res) => {
  const items = SHOP_DATA[req.params.category];
  if (!items) return res.status(404).json({ error: 'Category not found' });
  res.json(items);
});

router.get('/', authenticateToken, async (req, res) => {
  res.json(SHOP_DATA);
});

module.exports = router;