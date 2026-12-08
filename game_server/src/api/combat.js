// ============================================================================
// COMBAT API - Real combat with damage calculation
// ============================================================================

const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { pool } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

// Element system
const ELEMENT_MULTIPLIERS = {
  fire: { fire: 0.5, water: 0.5, earth: 2.0, wind: 1.5, light: 1.0, dark: 1.0 },
  water: { fire: 2.0, water: 0.5, earth: 0.5, wind: 1.5, light: 1.0, dark: 1.0 },
  earth: { fire: 0.5, water: 2.0, earth: 0.5, wind: 0.5, light: 1.0, dark: 1.0 },
  wind: { fire: 1.5, water: 1.5, earth: 2.0, wind: 0.5, light: 1.0, dark: 1.0 },
  light: { dark: 2.0, fire: 1.0, water: 1.0, earth: 1.0, wind: 1.0, light: 0.5 },
  dark: { light: 0.5, fire: 1.0, water: 1.0, earth: 1.0, wind: 1.0, dark: 2.0 },
};

// Mob templates
const MOB_TEMPLATES = {
  goblin: { name: 'Goblin', level: 5, hp: 500, attack: 15, defense: 5, exp: 50, gold: 25, element: 'none', drops: [{ item: 'potion_hp', chance: 0.3 }] },
  skeleton: { name: 'Scheletro', level: 15, hp: 2000, attack: 40, defense: 15, exp: 200, gold: 100, element: 'dark', drops: [{ item: 'potion_mp', chance: 0.3 }] },
  wolf: { name: 'Lupo', level: 25, hp: 4000, attack: 60, defense: 20, exp: 500, gold: 250, element: 'none', drops: [{ item: 'potion_hp', chance: 0.4 }] },
  werewolf: { name: 'Lupo Mannaro', level: 30, hp: 10000, attack: 100, defense: 30, exp: 1500, gold: 750, element: 'dark', drops: [{ item: 'potion_big_hp', chance: 0.3 }] },
  dark_knight: { name: 'Cavaliere Oscuro', level: 45, hp: 50000, attack: 200, defense: 80, exp: 10000, gold: 5000, element: 'dark', drops: [{ item: 'crystal_gold', chance: 1.0 }], is_boss: true },
  dragon: { name: 'Drago Oscuro', level: 60, hp: 500000, attack: 500, defense: 150, exp: 50000, gold: 100000, element: 'fire', drops: [{ item: 'armor_dragon', chance: 0.5 }], is_boss: true, is_raid: true },
};

// Active mobs in memory (server-managed)
let activeMobs = {};
let mobIdCounter = 0;

// GET /api/combat/mobs - Get all active mobs
router.get('/mobs', authenticateToken, async (req, res) => {
  const zone = req.query.zone || 'all';
  let mobs = Object.values(activeMobs);
  
  if (zone !== 'all') {
    mobs = mobs.filter(m => m.zone === zone);
  }
  
  // Return simplified mob data (no HP details for clients)
  res.json(mobs.map(m => ({
    id: m.id,
    type: m.type,
    name: m.name,
    level: m.level,
    position: m.position,
    zone: m.zone,
    hp_percent: m.hp / m.max_hp,
    is_boss: m.is_boss || false,
    is_alive: !m.is_dead
  })));
});

// POST /api/combat/spawn - Spawn mob (admin/gm)
router.post('/spawn', authenticateToken, async (req, res) => {
  const { mob_type, zone = 'forest', position = { x: 0, y: 0, z: 0 } } = req.body;
  const template = MOB_TEMPLATES[mob_type];
  
  if (!template) {
    return res.status(404).json({ error: 'Mob type not found' });
  }
  
  const mobId = `mob_${++mobIdCounter}`;
  const mob = {
    id: mobId,
    type: mob_type,
    ...template,
    max_hp: template.hp,
    current_hp: template.hp,
    position,
    zone,
    is_dead: false,
    spawned_at: Date.now(),
    aggro_list: []
  };
  
  activeMobs[mobId] = mob;
  
  res.status(201).json({ id: mobId, mob });
});

// POST /api/combat/attack - Attack a mob
router.post('/attack', authenticateToken, async (req, res) => {
  const { mob_id, character_id, skill = {} } = req.body;
  const mob = activeMobs[mob_id];
  
  if (!mob || mob.is_dead) {
    return res.status(404).json({ error: 'Mob not found or already dead' });
  }
  
  // Get character stats
  const charResult = await pool.query(
    'SELECT level, attack, defense, magic_attack, magic_defense, crit_rate FROM characters WHERE id = $1 AND user_id = $2',
    [character_id, req.userId]
  );
  
  if (charResult.rows.length === 0) {
    return res.status(404).json({ error: 'Character not found' });
  }
  
  const character = charResult.rows[0];
  
  // Calculate damage
  const skillMult = skill.damage_mult || 1.0;
  const skillFlat = skill.flat_damage || 0;
  const element = skill.element || 'none';
  
  const baseDamage = (character.attack + skillFlat) * skillMult;
  const elementMult = (ELEMENT_MULTIPLIERS[element] || {})[mob.element] || 1.0;
  const levelDiff = character.level - mob.level;
  const levelBonus = Math.max(0.5, Math.min(2.0, 1.0 + levelDiff * 0.05));
  const isCritical = Math.random() < (character.crit_rate || 5) / 100;
  const critMult = isCritical ? 1.5 : 1.0;
  
  let damage = Math.max(1, Math.round(baseDamage * elementMult * levelBonus * critMult));
  
  // Apply damage
  mob.current_hp -= damage;
  
  // Add to aggro
  if (!mob.aggro_list.includes(character_id)) {
    mob.aggro_list.push(character_id);
  }
  
  let killed = false;
  let expReward = 0;
  let goldReward = 0;
  let drops = [];
  
  if (mob.current_hp <= 0) {
    mob.is_dead = true;
    killed = true;
    
    // Calculate rewards
    expReward = mob.exp || 0;
    goldReward = mob.gold || 0;
    
    // Add EXP to character
    await pool.query(
      'UPDATE characters SET experience = experience + $1, gold = gold + $2 WHERE id = $3',
      [expReward, goldReward, character_id]
    );
    
    // Generate drops
    if (mob.drops) {
      for (const drop of mob.drops) {
        if (Math.random() < drop.chance) {
          drops.push({ item: drop.item, quantity: Math.floor(Math.random() * 3) + 1 });
        }
      }
    }
    
    // Add items to character inventory
    for (const drop of drops) {
      await pool.query(
        'INSERT INTO items (id, item_id, owner_id, quantity, rarity) VALUES ($1, $2, $3, $4, $5)',
        [uuidv4(), drop.item, character_id, drop.quantity, 'common']
      );
    }
    
    // Check level up
    const expResult = await pool.query('SELECT experience, level FROM characters WHERE id = $1', [character_id]);
    const charData = expResult.rows[0];
    
    let leveledUp = false;
    let newLevel = charData.level;
    const expForNextLevel = charData.level * 1000;
    
    if (charData.experience >= expForNextLevel) {
      newLevel = charData.level + 1;
      await pool.query(
        'UPDATE characters SET level = $1, experience = experience - $2 WHERE id = $3',
        [newLevel, expForNextLevel, character_id]
      );
      leveledUp = true;
    }
    
    // Remove mob after short delay
    setTimeout(() => {
      delete activeMobs[mob_id];
    }, 5000);
  }
  
  res.json({
    damage,
    is_critical: isCritical,
    element,
    mob_hp_remaining: mob.current_hp,
    mob_hp_max: mob.max_hp,
    killed,
    exp_reward: expReward,
    gold_reward: goldReward,
    drops,
    leveled_up: killed ? (newLevel > charData.level) : false,
    new_level: newLevel || character.level
  });
});

// GET /api/combat/mob-types - List all mob types
router.get('/mob-types', authenticateToken, async (req, res) => {
  const types = Object.entries(MOB_TEMPLATES).map(([id, data]) => ({
    id,
    ...data,
    drops: undefined // Remove detailed drops from public view
  }));
  res.json(types);
});

// GET /api/combat/skills/:class - Get skills for class
router.get('/skills/:class', authenticateToken, async (req, res) => {
  const classSkills = {
    warrior: [
      { id: 'slash', name: 'Colpo Poderoso', damage_mult: 2.0, flat_damage: 20, cooldown: 3.0, element: 'none', mp_cost: 10 },
      { id: 'shield_bash', name: 'Colpo di Scudo', damage_mult: 1.5, flat_damage: 10, cooldown: 5.0, element: 'earth', mp_cost: 15 },
      { id: 'war_cry', name: 'Grido di Guerra', damage_mult: 0, flat_damage: 0, cooldown: 30.0, element: 'none', mp_cost: 20, buff: 'attack_up' },
      { id: 'whirlwind', name: 'Mulinello', damage_mult: 3.0, flat_damage: 30, cooldown: 8.0, element: 'wind', mp_cost: 25 },
    ],
    mage: [
      { id: 'fireball', name: 'Palla di Fuoco', damage_mult: 2.5, flat_damage: 25, cooldown: 3.0, element: 'fire', mp_cost: 20 },
      { id: 'ice_bolt', name: 'Dardo di Ghiaccio', damage_mult: 2.0, flat_damage: 15, cooldown: 4.0, element: 'water', mp_cost: 15 },
      { id: 'thunder', name: 'Fulmine', damage_mult: 4.0, flat_damage: 40, cooldown: 10.0, element: 'wind', mp_cost: 30 },
      { id: 'heal', name: 'Guarigione', damage_mult: 0, flat_damage: 0, cooldown: 8.0, element: 'light', mp_cost: 25, heal: 500 },
    ],
    archer: [
      { id: 'rapid_shot', name: 'Tiro Rapido', damage_mult: 1.5, flat_damage: 10, cooldown: 2.0, element: 'none', mp_cost: 8 },
      { id: 'poison_arrow', name: 'Freccia Avvelenata', damage_mult: 2.0, flat_damage: 15, cooldown: 5.0, element: 'dark', mp_cost: 15 },
      { id: 'explosive_shot', name: 'Freccia Esplosiva', damage_mult: 3.5, flat_damage: 35, cooldown: 8.0, element: 'fire', mp_cost: 25 },
      { id: 'rain_of_arrows', name: 'Pioggia di Frecce', damage_mult: 5.0, flat_damage: 50, cooldown: 15.0, element: 'wind', mp_cost: 40 },
    ],
    priest: [
      { id: 'holy_burst', name: 'Esplosione Sacra', damage_mult: 2.0, flat_damage: 15, cooldown: 3.0, element: 'light', mp_cost: 12 },
      { id: 'big_heal', name: 'Guarigione Maggiore', damage_mult: 0, flat_damage: 0, cooldown: 5.0, element: 'light', mp_cost: 30, heal: 1500 },
      { id: 'blessing', name: 'Benedizione', damage_mult: 0, flat_damage: 0, cooldown: 25.0, element: 'light', mp_cost: 20, buff: 'defense_up' },
      { id: 'divine_wrath', name: 'Ira Divina', damage_mult: 4.5, flat_damage: 45, cooldown: 12.0, element: 'light', mp_cost: 35 },
    ],
  };
  
  const skills = classSkills[req.params.class] || classSkills.warrior;
  res.json(skills);
});

// POST /api/combat/damage-calc - Calculate damage (preview)
router.post('/damage-calc', authenticateToken, async (req, res) => {
  const { attacker_level, attacker_atk, defender_level, defender_def, defender_element, skill } = req.body;
  
  const skillMult = skill?.damage_mult || 1.0;
  const skillFlat = skill?.flat_damage || 0;
  const element = skill?.element || 'none';
  
  const baseDamage = (attacker_atk + skillFlat) * skillMult;
  const elementMult = (ELEMENT_MULTIPLIERS[element] || {})[defender_element || 'none'] || 1.0;
  const levelDiff = attacker_level - defender_level;
  const levelBonus = Math.max(0.5, Math.min(2.0, 1.0 + levelDiff * 0.05));
  
  const minDamage = Math.max(1, Math.round(baseDamage * elementMult * levelBonus * 0.8));
  const maxDamage = Math.max(1, Math.round(baseDamage * elementMult * levelBonus * 1.2));
  const avgDamage = Math.round((minDamage + maxDamage) / 2);
  
  res.json({ min_damage: minDamage, max_damage: maxDamage, avg_damage: avgDamage, element_mult: elementMult, level_bonus: levelBonus });
});

module.exports = router;