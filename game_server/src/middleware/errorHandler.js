// ============================================================================
// ERROR HANDLER MIDDLEWARE
// ============================================================================

function errorHandler(err, req, res, next) {
  console.error('❌ Server Error:', err.stack || err.message || err);
  
  const statusCode = err.statusCode || 500;
  const message = err.statusCode ? err.message : 'Internal server error';
  
  res.status(statusCode).json({
    error: message,
    ...(process.env.NODE_ENV === 'development' && { details: err.stack })
  });
}

// Custom error class
class AppError extends Error {
  constructor(message, statusCode) {
    super(message);
    this.statusCode = statusCode;
  }
}

module.exports = { errorHandler, AppError };