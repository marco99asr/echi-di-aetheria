// ============================================================================
// API ROUTER - All endpoints
// ============================================================================

const express = require('express');
const router = express.Router();

const authRoutes = require('./auth');
const characterRoutes = require('./characters');
const questRoutes = require('./quests');
const inventoryRoutes = require('./inventory');
const guildRoutes = require('./guild');
const marketRoutes = require('./market');
const achievementRoutes = require('./achievements');
const leaderboardRoutes = require('./leaderboard');
const raidRoutes = require('./raid');
const dailyRoutes = require('./daily');
const socialRoutes = require('./social');
const shopRoutes = require('./shop');
const combatRoutes = require('./combat');

// Auth
router.use('/auth', authRoutes);

// Game Systems
router.use('/characters', characterRoutes);
router.use('/quests', questRoutes);
router.use('/inventory', inventoryRoutes);
router.use('/guilds', guildRoutes);
router.use('/market', marketRoutes);
router.use('/achievements', achievementRoutes);
router.use('/leaderboard', leaderboardRoutes);
router.use('/raid', raidRoutes);
router.use('/daily', dailyRoutes);
router.use('/social', socialRoutes);
router.use('/shop', shopRoutes);
router.use('/combat', combatRoutes);

module.exports = router;