const auth = require('../auth');

/**
 * Middleware to verify JWT token
 */
function verifyToken(req, res, next) {
  try {
    const authHeader = req.headers.authorization;

    if (!authHeader) {
      return res.status(401).json({ error: 'Authorization header missing' });
    }

    const parts = authHeader.split(' ');
    if (parts.length !== 2 || parts[0] !== 'Bearer') {
      return res.status(401).json({ error: 'Invalid authorization header format' });
    }

    const token = parts[1];
    const decoded = auth.verifyToken(token);

    if (!decoded) {
      return res.status(401).json({ error: 'Invalid or expired token' });
    }

    req.user = decoded;
    next();
  } catch (err) {
    res.status(401).json({ error: 'Token verification failed' });
  }
}

/**
 * Middleware to verify API key
 */
function verifyApiKey(req, res, next) {
  try {
    const apiKey = req.headers['x-api-key'];

    if (!apiKey) {
      return res.status(401).json({ error: 'API key missing' });
    }

    // In production, validate against stored API keys in database
    if (apiKey !== process.env.ASTERISK_API_KEY) {
      return res.status(401).json({ error: 'Invalid API key' });
    }

    next();
  } catch (err) {
    res.status(401).json({ error: 'API key verification failed' });
  }
}

/**
 * Middleware for admin-only routes
 */
function requireAdmin(req, res, next) {
  if (req.user.type !== 'admin') {
    return res.status(403).json({ error: 'Admin access required' });
  }
  next();
}

module.exports = {
  verifyToken,
  verifyApiKey,
  requireAdmin,
};
