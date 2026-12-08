// ============================================================================
// DATABASE CONNECTION - PostgreSQL
// ============================================================================

const { Pool } = require('pg');

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT) || 5432,
  database: process.env.DB_NAME || 'aetheria',
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'aetheria2024',
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 2000,
});

async function connectDB() {
  try {
    const client = await pool.connect();
    console.log('✅ PostgreSQL connected');
    client.release();
    
    // Run migrations on startup
    await runMigrations();
    
    return pool;
  } catch (error) {
    console.error('❌ Database connection failed:', error.message);
    console.log('⚠️  Server will run with in-memory fallback');
    return null;
  }
}

async function runMigrations() {
  const migrations = [
    `CREATE TABLE IF NOT EXISTS users (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      username VARCHAR(50) UNIQUE NOT NULL,
      email VARCHAR(255) UNIQUE NOT NULL,
      password_hash VARCHAR(255) NOT NULL,
      created_at TIMESTAMP DEFAULT NOW(),
      last_login TIMESTAMP,
      is_banned BOOLEAN DEFAULT false
    )`,
    
    `CREATE TABLE IF NOT EXISTS characters (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      name VARCHAR(50) UNIQUE NOT NULL,
      race VARCHAR(20) NOT NULL,
      class VARCHAR(20) NOT NULL,
      gender VARCHAR(10) NOT NULL,
      level INTEGER DEFAULT 1,
      experience BIGINT DEFAULT 0,
      gold BIGINT DEFAULT 1000,
      hp INTEGER DEFAULT 100,
      mp INTEGER DEFAULT 50,
      max_hp INTEGER DEFAULT 100,
      max_mp INTEGER DEFAULT 50,
      attack INTEGER DEFAULT 10,
      defense INTEGER DEFAULT 5,
      magic_attack INTEGER DEFAULT 5,
      magic_defense INTEGER DEFAULT 5,
      speed INTEGER DEFAULT 100,
      crit_rate REAL DEFAULT 5.0,
      created_at TIMESTAMP DEFAULT NOW(),
      last_saved TIMESTAMP DEFAULT NOW()
    )`,
    
    `CREATE TABLE IF NOT EXISTS items (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      item_id VARCHAR(50) NOT NULL,
      owner_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      quantity INTEGER DEFAULT 1,
      slot INTEGER DEFAULT -1,
      equipped BOOLEAN DEFAULT false,
      rarity VARCHAR(20) DEFAULT 'common',
      created_at TIMESTAMP DEFAULT NOW()
    )`,
    
    `CREATE TABLE IF NOT EXISTS quests (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      character_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      quest_id VARCHAR(50) NOT NULL,
      status VARCHAR(20) DEFAULT 'active',
      progress INTEGER DEFAULT 0,
      progress_max INTEGER DEFAULT 1,
      accepted_at TIMESTAMP DEFAULT NOW(),
      completed_at TIMESTAMP
    )`,
    
    `CREATE TABLE IF NOT EXISTS guilds (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      name VARCHAR(50) UNIQUE NOT NULL,
      leader_id UUID REFERENCES characters(id),
      level INTEGER DEFAULT 1,
      experience BIGINT DEFAULT 0,
      member_count INTEGER DEFAULT 1,
      max_members INTEGER DEFAULT 50,
      created_at TIMESTAMP DEFAULT NOW()
    )`,
    
    `CREATE TABLE IF NOT EXISTS guild_members (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      guild_id UUID REFERENCES guilds(id) ON DELETE CASCADE,
      character_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      role VARCHAR(20) DEFAULT 'member',
      joined_at TIMESTAMP DEFAULT NOW(),
      UNIQUE(guild_id, character_id)
    )`,
    
    `CREATE TABLE IF NOT EXISTS market_listings (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      seller_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      item_id UUID REFERENCES items(id) ON DELETE CASCADE,
      price BIGINT NOT NULL,
      quantity INTEGER DEFAULT 1,
      status VARCHAR(20) DEFAULT 'active',
      created_at TIMESTAMP DEFAULT NOW(),
      expires_at TIMESTAMP
    )`,
    
    `CREATE TABLE IF NOT EXISTS party_members (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      party_id UUID NOT NULL,
      character_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      role VARCHAR(20) DEFAULT 'member',
      joined_at TIMESTAMP DEFAULT NOW()
    )`,
    
    `CREATE TABLE IF NOT EXISTS achievements (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      character_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      achievement_id VARCHAR(50) NOT NULL,
      unlocked_at TIMESTAMP DEFAULT NOW()
    )`,
    
    `CREATE TABLE IF NOT EXISTS chat_messages (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      sender_id UUID REFERENCES characters(id),
      channel VARCHAR(20) NOT NULL,
      message TEXT NOT NULL,
      recipient_id UUID REFERENCES characters(id),
      created_at TIMESTAMP DEFAULT NOW()
    )`,
    
    `CREATE TABLE IF NOT EXISTS daily_orders (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      character_id UUID REFERENCES characters(id) ON DELETE CASCADE,
      order_id VARCHAR(50) NOT NULL,
      progress INTEGER DEFAULT 0,
      progress_max INTEGER NOT NULL,
      completed BOOLEAN DEFAULT false,
      reset_at TIMESTAMP NOT NULL
    )`
  ];
  
  for (const migration of migrations) {
    try {
      await pool.query(migration);
    } catch (error) {
      console.error('Migration error:', error.message);
    }
  }
  
  console.log('✅ Database migrations completed');
}

module.exports = { pool, connectDB };