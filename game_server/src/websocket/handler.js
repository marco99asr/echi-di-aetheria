// ============================================================================
// WEBSOCKET HANDLER - Real-time multiplayer communication
// ============================================================================

const { pool } = require('../database/db');
const jwt = require('jsonwebtoken');

// Active connections
const activeConnections = new Map(); // userId -> { ws, characterId }

function setupWebSocket(wss) {
  wss.on('connection', (ws, req) => {
    console.log('🔌 New WebSocket connection');
    
    let authenticated = false;
    let userId = null;
    let characterId = null;
    
    // Send welcome
    ws.send(JSON.stringify({ type: 'welcome', message: 'Connected to AETHERIA server' }));
    
    ws.on('message', async (data) => {
      try {
        const message = JSON.parse(data.toString());
        
        switch (message.type) {
          
          case 'auth':
            await handleAuth(ws, message, (id, charId) => {
              authenticated = true;
              userId = id;
              characterId = charId;
              activeConnections.set(userId, { ws, characterId });
              broadcastPlayers();
            });
            break;
            
          case 'chat':
            if (authenticated) await handleChat(ws, message, userId, characterId);
            break;
            
          case 'party_invite':
            if (authenticated) await handlePartyInvite(ws, message, userId);
            break;
            
          case 'party_join':
            if (authenticated) await handlePartyJoin(ws, message, userId);
            break;
            
          case 'party_leave':
            if (authenticated) await handlePartyLeave(ws, message, userId);
            break;
            
          case 'raid_join':
            if (authenticated) await handleRaidJoin(ws, message, userId);
            break;
            
          case 'raid_action':
            if (authenticated) await handleRaidAction(ws, message, userId);
            break;
            
          case 'trade_request':
            if (authenticated) await handleTradeRequest(ws, message, userId);
            break;
            
          case 'trade_accept':
            if (authenticated) await handleTradeAccept(ws, message, userId);
            break;
            
          case 'player_move':
            if (authenticated) broadcastToAll({ type: 'player_moved', userId, position: message.position });
            break;
            
          case 'position_update':
            if (authenticated) broadcastToAll({ 
              type: 'position_update', 
              userId, 
              characterId, 
              position: message.position,
              rotation: message.rotation,
              animation: message.animation
            });
            break;
            
          default:
            ws.send(JSON.stringify({ type: 'error', message: 'Unknown message type' }));
        }
      } catch (error) {
        console.error('WebSocket message error:', error);
        ws.send(JSON.stringify({ type: 'error', message: 'Invalid message format' }));
      }
    });
    
    ws.on('close', () => {
      console.log('🔌 WebSocket disconnected');
      if (userId) {
        activeConnections.delete(userId);
        broadcastPlayers();
      }
    });
    
    ws.on('error', (error) => {
      console.error('WebSocket error:', error);
    });
  });
}

// ==================== HANDLERS ====================

async function handleAuth(ws, message, callback) {
  try {
    const decoded = jwt.verify(message.token, process.env.JWT_SECRET || 'aetheria-secret');
    
    // Verify character belongs to user
    const result = await pool.query(
      'SELECT id, name FROM characters WHERE id = $1 AND user_id = $2',
      [message.characterId, decoded.userId]
    );
    
    if (result.rows.length === 0) {
      ws.send(JSON.stringify({ type: 'auth_error', message: 'Character not found' }));
      return;
    }
    
    ws.send(JSON.stringify({ type: 'auth_success', character: result.rows[0] }));
    callback(decoded.userId, message.characterId);
  } catch (error) {
    ws.send(JSON.stringify({ type: 'auth_error', message: 'Invalid token' }));
  }
}

async function handleChat(ws, message, senderId, characterId) {
  try {
    const { channel, content, recipientId } = message;
    
    // Save to database
    const { v4: uuidv4 } = require('uuid');
    await pool.query(
      `INSERT INTO chat_messages (id, sender_id, channel, message, recipient_id) VALUES ($1, $2, $3, $4, $5)`,
      [uuidv4(), characterId, channel, content, recipientId || null]
    );
    
    // Get sender name
    const sender = await pool.query('SELECT name FROM characters WHERE id = $1', [characterId]);
    const senderName = sender.rows[0]?.name || 'Unknown';
    
    const chatMessage = {
      type: 'chat',
      channel,
      senderId: characterId,
      senderName,
      content,
      timestamp: Date.now()
    };
    
    if (channel === 'whisper' && recipientId) {
      // Send to specific player
      sendToPlayer(recipientId, chatMessage);
      ws.send(chatMessage); // Echo to sender
    } else {
      // Broadcast to all (global, guild, party)
      broadcastToAll(chatMessage);
    }
  } catch (error) {
    console.error('Chat error:', error);
  }
}

async function handlePartyInvite(ws, message, userId) {
  const targetPlayer = activeConnections.get(message.targetUserId);
  if (targetPlayer) {
    targetPlayer.ws.send(JSON.stringify({
      type: 'party_invite',
      fromUserId: userId,
      partyId: message.partyId
    }));
  }
}

function handlePartyJoin(ws, message, userId) {
  broadcastToParty(message.partyId, {
    type: 'party_joined',
    userId,
    partyId: message.partyId
  });
}

function handlePartyLeave(ws, message, userId) {
  broadcastToParty(message.partyId, {
    type: 'party_left',
    userId,
    partyId: message.partyId
  });
}

function handleRaidJoin(ws, message, userId) {
  broadcastToRaid(message.raidId, {
    type: 'raid_joined',
    userId,
    raidId: message.raidId
  });
}

function handleRaidAction(ws, message, userId) {
  broadcastToRaid(message.raidId, {
    type: 'raid_action',
    userId,
    raidId: message.raidId,
    action: message.action,
    data: message.data
  });
}

function handleTradeRequest(ws, message, userId) {
  const targetPlayer = activeConnections.get(message.targetUserId);
  if (targetPlayer) {
    targetPlayer.ws.send(JSON.stringify({
      type: 'trade_request',
      fromUserId: userId
    }));
  }
}

function handleTradeAccept(ws, message, userId) {
  const targetPlayer = activeConnections.get(message.targetUserId);
  if (targetPlayer) {
    targetPlayer.ws.send(JSON.stringify({
      type: 'trade_accepted',
      fromUserId: userId
    }));
  }
}

// ==================== BROADCAST ====================

function broadcastToAll(message) {
  const data = JSON.stringify(message);
  activeConnections.forEach((conn) => {
    if (conn.ws.readyState === 1) {
      conn.ws.send(data);
    }
  });
}

function broadcastToParty(partyId, message) {
  const data = JSON.stringify(message);
  activeConnections.forEach((conn) => {
    if (conn.ws.readyState === 1) {
      conn.ws.send(data);
    }
  });
}

function broadcastToRaid(raidId, message) {
  const data = JSON.stringify(message);
  activeConnections.forEach((conn) => {
    if (conn.ws.readyState === 1) {
      conn.ws.send(data);
    }
  });
}

function sendToPlayer(userId, message) {
  const player = activeConnections.get(userId);
  if (player && player.ws.readyState === 1) {
    player.ws.send(JSON.stringify(message));
  }
}

function broadcastPlayers() {
  const players = [];
  activeConnections.forEach((conn, userId) => {
    players.push({ userId, characterId: conn.characterId });
  });
  
  broadcastToAll({
    type: 'players_online',
    count: players.length,
    players
  });
}

module.exports = { setupWebSocket };