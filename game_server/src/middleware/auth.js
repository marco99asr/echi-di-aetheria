// ============================================================================
// AUTH MIDDLEWARE - JWT Authentication
// ============================================================================

const jwt = require('jsonwebtoken');
const { pool } = require('../database/db');

function generateToken(userId) {
  return jwt.sign(
    { userId },
    process.env.JWT_SECRET || 'aetheria-secret',
    { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
  );
}

async function authenticateToken(req, res, next) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];
  
  if (!token) {
    return res.status(401).json({ error: 'Authentication required' });
  }
  
  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET || 'aetheria-secret');
    req.userId = decoded.userId;
    
    // Get user from database
    const result = await pool.query(
      'SELECT id, username, email, created_at, last_login FROM users WHERE id = $1',
      [decoded.userId]
    );
    
    if (result.rows.length === 0) {
      return res.status(401).json({ error: 'User not found' });
    }
    
    req.user = result.rows[0];
    next();
  } catch (error) {
    if (error.name === 'TokenExpiredError') {
      return res.status(401).json({ error: 'Token expired' });
    }
    return res.status(403).json({ error: 'Invalid token' });
  }
}

async function optionalAuth(req, res, next) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];
  
  if (!token) {
    req.userId = null;
    req.user = null;
    return next();
  }
  
  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET || 'aetheria-secret');
    req.userId = decoded.userId;
    const result = await pool.query(
      'SELECT id, username, email FROM users WHERE id = $1',
      [decoded.userId]
    );
    req.user = result.rows[0] || null;
  } catch {
    req.userId = null;
    req.user = null;
  }
  
  next();
}

module.exports = { generateToken, authenticateToken, optionalAuth };