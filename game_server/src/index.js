// ============================================================================
// AETHERIA GAME SERVER - Entry Point
// ============================================================================
// Backend: Node.js + Express + PostgreSQL + WebSocket
// ============================================================================

require('dotenv').config();
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const http = require('http');
const { WebSocketServer } = require('ws');

const { connectDB, pool } = require('./database/db');
const apiRouter = require('./api/router');
const { setupWebSocket } = require('./websocket/handler');
const { errorHandler } = require('./middleware/errorHandler');

const app = express();
const server = http.createServer(app);
const wss = new WebSocketServer({ server });

// ==================== MIDDLEWARE ====================

app.use(helmet());
app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Rate limiting
const limiter = rateLimit({
  windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS) || 60000,
  max: parseInt(process.env.RATE_LIMIT_MAX_REQUESTS) || 100,
  message: { error: 'Too many requests, please try again later.' }
});
app.use('/api/', limiter);

// ==================== ROUTES ====================

app.use('/api', apiRouter);

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: Date.now(), uptime: process.uptime() });
});

// ==================== ERROR HANDLING ====================

app.use(errorHandler);

// ==================== START ====================

const PORT = process.env.SERVER_PORT || 3000;
const WS_PORT = process.env.WS_PORT || 3001;

async function startServer() {
  try {
    await connectDB();
    console.log('✅ Database connected');
    
    setupWebSocket(wss);
    console.log('✅ WebSocket server ready');
    
    server.listen(PORT, () => {
      console.log(`
╔══════════════════════════════════════════╗
║       AETHERIA GAME SERVER v1.0         ║
╠══════════════════════════════════════════╣
║  HTTP API:     http://localhost:${PORT}/api  ║
║  WebSocket:    ws://localhost:${PORT}        ║
║  Health:       http://localhost:${PORT}/health║
║  Status:       ✅ RUNNING                    ║
╚══════════════════════════════════════════╝
      `);
    });
  } catch (error) {
    console.error('❌ Failed to start server:', error);
    process.exit(1);
  }
}

startServer();

module.exports = { app, server, wss };