const express = require('express');
const router = express.Router();
const auth = require('../auth');
const { verifyToken } = require('../middleware/auth');

/**
 * POST /api/auth/register
 * Register a new user
 */
router.post('/register', async (req, res) => {
  try {
    const { username, email, password, fullName } = req.body;

    if (!username || !email || !password) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    const user = await auth.registerUser(username, email, password, 'user');
    
    const token = auth.generateToken(user);

    res.status(201).json({
      success: true,
      token,
      user: {
        id: user.id,
        username: user.username,
        email: user.email,
      },
    });
  } catch (err) {
    if (err.message.includes('already exists')) {
      return res.status(409).json({ error: err.message });
    }
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/auth/login
 * Login user and return JWT token
 */
router.post('/login', async (req, res) => {
  try {
    const { username, password } = req.body;

    if (!username || !password) {
      return res.status(400).json({ error: 'Missing credentials' });
    }

    const result = await auth.loginUser(username, password);

    res.json({
      success: true,
      token: result.token,
      user: result.user,
    });
  } catch (err) {
    res.status(401).json({ error: 'Invalid credentials' });
  }
});

/**
 * POST /api/auth/verify
 * Verify JWT token
 */
router.post('/verify', (req, res) => {
  try {
    const token = req.headers.authorization?.split(' ')[1];

    if (!token) {
      return res.status(400).json({ error: 'No token provided' });
    }

    const decoded = auth.verifyToken(token);

    if (!decoded) {
      return res.status(401).json({ error: 'Invalid token' });
    }

    res.json({
      success: true,
      valid: true,
      user: decoded,
    });
  } catch (err) {
    res.status(401).json({ error: 'Token verification failed' });
  }
});

/**
 * POST /api/auth/refresh
 * Refresh JWT token
 */
router.post('/refresh', verifyToken, async (req, res) => {
  try {
    const user = await auth.getUserById(req.user.id);

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    const newToken = auth.generateToken(user);

    res.json({
      success: true,
      token: newToken,
      user,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/auth/me
 * Get current user profile
 */
router.get('/me', verifyToken, async (req, res) => {
  try {
    const user = await auth.getUserById(req.user.id);

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    res.json({
      success: true,
      user,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/auth/logout
 * Logout user (invalidate token on client side)
 */
router.post('/logout', verifyToken, (req, res) => {
  // In production, you'd want to add token to a blacklist
  res.json({
    success: true,
    message: 'Logged out successfully',
  });
});

module.exports = router;
