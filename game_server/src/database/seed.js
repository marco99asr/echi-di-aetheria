// ============================================================================
// DATABASE SEEDER - Popola dati di test
// ============================================================================
// Esegui: node src/database/seed.js
// ============================================================================

require('dotenv').config({ path: '../../.env' });
const { pool } = require('./db');
const bcrypt = require('bcryptjs');
const { v4: uuidv4 } = require('uuid');

async function seed() {
  const client = await pool.connect();
  
  try {
    console.log('🌱 Seeding database...');
    
    // 1. Create test users
    const hashedPassword = await bcrypt.hash('test1234', 10);
    
    const users = [];
    for (let i = 1; i <= 5; i++) {
      const userId = uuidv4();
      users.push(userId);
      await client.query(
        `INSERT INTO users (id, username, email, password_hash) VALUES ($1, $2, $3, $4)`,
        [userId, `player${i}`, `player${i}@aetheria.com`, hashedPassword]
      );
    }
    console.log('✅ 5 test users created');
    
    // 2. Create test characters
    const races = ['human', 'elf', 'orc', 'dwarf'];
    const classes = ['warrior', 'mage', 'archer', 'priest'];
    const genders = ['male', 'female'];
    
    const characters = [];
    const sampleNames = ['ShadowKing', 'PhoenixRise', 'IceQueen', 'DarkLord', 'GoldenDragon'];
    
    for (let i = 0; i < 5; i++) {
      const charId = uuidv4();
      characters.push(charId);
      await client.query(
        `INSERT INTO characters (id, user_id, name, race, class, gender, level, gold)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)`,
        [
          charId, users[i], sampleNames[i],
          races[i % 4], classes[i % 4], genders[i % 2],
          10 + i * 20, 10000 + i * 50000
        ]
      );
    }
    console.log('✅ 5 test characters created');
    
    // 3. Create items for first character
    const items = [
      { item_id: 'sword_01', quantity: 1, rarity: 'epic', equipped: true },
      { item_id: 'shield_01', quantity: 1, rarity: 'rare', equipped: true },
      { item_id: 'helm_01', quantity: 1, rarity: 'rare', equipped: true },
      { item_id: 'armor_01', quantity: 1, rarity: 'epic', equipped: true },
      { item_id: 'potion_hp', quantity: 20, rarity: 'common' },
      { item_id: 'potion_mp', quantity: 15, rarity: 'common' },
      { item_id: 'crystal_blue', quantity: 5, rarity: 'rare' },
      { item_id: 'crystal_gold', quantity: 2, rarity: 'legendary' },
    ];
    
    for (const item of items) {
      await client.query(
        `INSERT INTO items (id, item_id, owner_id, quantity, rarity, equipped)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        [uuidv4(), item.item_id, characters[0], item.quantity, item.rarity, item.equipped || false]
      );
    }
    console.log('✅ Test items created');
    
    // 4. Create a guild
    const guildId = uuidv4();
    await client.query(
      `INSERT INTO guilds (id, name, leader_id, member_count)
       VALUES ($1, $2, $3, $4)`,
      [guildId, 'DragonSlayers', characters[0], 5]
    );
    
    for (let i = 0; i < 5; i++) {
      await client.query(
        `INSERT INTO guild_members (id, guild_id, character_id, role)
         VALUES ($1, $2, $3, $4)`,
        [uuidv4(), guildId, characters[i], i === 0 ? 'leader' : 'member']
      );
    }
    console.log('✅ Guild created with 5 members');
    
    // 5. Create sample quests
    const quests = [
      { quest_id: 'q_001', status: 'active', progress: 5, progress_max: 10 },
      { quest_id: 'q_002', status: 'active', progress: 1, progress_max: 3 },
      { quest_id: 'q_003', status: 'completed', progress: 1, progress_max: 1, completed_at: new Date() },
    ];
    
    for (const quest of quests) {
      await client.query(
        `INSERT INTO quests (id, character_id, quest_id, status, progress, progress_max, completed_at)
         VALUES ($1, $2, $3, $4, $5, $6, $7)`,
        [uuidv4(), characters[0], quest.quest_id, quest.status, quest.progress, quest.progress_max, quest.completed_at || null]
      );
    }
    console.log('✅ Sample quests created');
    
    // 6. Create market listings
    await client.query(
      `INSERT INTO market_listings (id, seller_id, item_id, price, quantity)
       VALUES ($1, $2, $3, $4, $5)`,
      [uuidv4(), characters[1], uuidv4(), 50000, 1]
    );
    console.log('✅ Market listings created');
    
    // 7. Create sample achievements
    const achievements = ['first_kill', 'level_10', 'quest_master', 'gold_collector'];
    for (const ach of achievements) {
      await client.query(
        `INSERT INTO achievements (id, character_id, achievement_id)
         VALUES ($1, $2, $3)`,
        [uuidv4(), characters[0], ach]
      );
    }
    console.log('✅ Achievements created');
    
    // 8. Create sample chat history
    const chats = [
      { sender: characters[0], channel: 'global', message: 'Welcome to AETHERIA!' },
      { sender: characters[1], channel: 'global', message: 'Ready for the raid tonight?' },
      { sender: characters[2], channel: 'guild', message: 'Anyone need help with quests?' },
    ];
    
    for (const chat of chats) {
      await client.query(
        `INSERT INTO chat_messages (id, sender_id, channel, message)
         VALUES ($1, $2, $3, $4)`,
        [uuidv4(), chat.sender, chat.channel, chat.message]
      );
    }
    console.log('✅ Chat history created');
    
    console.log('\n🎉 Database seeded successfully!');
    console.log('\nTest Accounts:');
    console.log('  Username: player1, player2, player3, player4, player5');
    console.log('  Password: test1234');
    
  } catch (error) {
    console.error('❌ Seed error:', error);
    throw error;
  } finally {
    client.release();
    await pool.end();
  }
}

seed();