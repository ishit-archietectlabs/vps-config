const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const { Pool } = require('pg');
const { v4: uuidv4 } = require('uuid');

const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
});

const SECRET_KEY = process.env.JWT_SECRET || 'your-secret-key-change-in-production';
const TOKEN_EXPIRATION = '24h';

/**
 * Generate JWT token
 */
function generateToken(user) {
  return jwt.sign(
    {
      id: user.id,
      username: user.username,
      email: user.email,
      type: user.type,
    },
    SECRET_KEY,
    { expiresIn: TOKEN_EXPIRATION }
  );
}

/**
 * Verify JWT token
 */
function verifyToken(token) {
  try {
    return jwt.verify(token, SECRET_KEY);
  } catch (err) {
    return null;
  }
}

/**
 * Hash password
 */
async function hashPassword(password) {
  return bcrypt.hash(password, 10);
}

/**
 * Compare password
 */
async function comparePassword(password, hash) {
  return bcrypt.compare(password, hash);
}

/**
 * Register new user
 */
async function registerUser(username, email, password, type = 'user') {
  const client = await pool.connect();
  try {
    const hashedPass = await hashPassword(password);
    const userId = uuidv4();

    const result = await client.query(
      `INSERT INTO users (id, username, email, password_hash, type, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, NOW(), NOW())
       RETURNING id, username, email, type`,
      [userId, username, email, hashedPass, type]
    );

    return result.rows[0];
  } catch (err) {
    if (err.code === '23505') { // Unique constraint violation
      throw new Error('Username or email already exists');
    }
    throw err;
  } finally {
    client.release();
  }
}

/**
 * Login user
 */
async function loginUser(username, password) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      'SELECT * FROM users WHERE username = $1 OR email = $1',
      [username]
    );

    if (result.rows.length === 0) {
      throw new Error('Invalid credentials');
    }

    const user = result.rows[0];
    const isValid = await comparePassword(password, user.password_hash);

    if (!isValid) {
      throw new Error('Invalid credentials');
    }

    // Update last_login
    await client.query(
      'UPDATE users SET last_login = NOW() WHERE id = $1',
      [user.id]
    );

    const token = generateToken(user);
    return {
      token,
      user: {
        id: user.id,
        username: user.username,
        email: user.email,
        type: user.type,
      },
    };
  } finally {
    client.release();
  }
}

/**
 * Get user by ID
 */
async function getUserById(userId) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      'SELECT id, username, email, type, created_at, last_login FROM users WHERE id = $1',
      [userId]
    );
    return result.rows[0] || null;
  } finally {
    client.release();
  }
}

/**
 * Generate SIP credentials for WebRTC client
 */
async function generateSIPCredentials(userId, deviceName) {
  const client = await pool.connect();
  try {
    const credId = uuidv4();
    const sipPassword = uuidv4();

    const result = await client.query(
      `INSERT INTO sip_credentials (id, user_id, device_name, sip_username, sip_password, created_at)
       VALUES ($1, $2, $3, $4, $5, NOW())
       RETURNING id, sip_username, sip_password, created_at`,
      [credId, userId, deviceName, `${userId}@${process.env.DOMAIN}`, sipPassword]
    );

    return result.rows[0];
  } finally {
    client.release();
  }
}

/**
 * Get SIP credentials for user
 */
async function getSIPCredentials(userId) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      'SELECT id, device_name, sip_username, created_at FROM sip_credentials WHERE user_id = $1 ORDER BY created_at DESC',
      [userId]
    );
    return result.rows;
  } finally {
    client.release();
  }
}

/**
 * Revoke SIP credentials
 */
async function revokeSIPCredentials(credentialId) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      'DELETE FROM sip_credentials WHERE id = $1 RETURNING id',
      [credentialId]
    );
    return result.rows[0] !== undefined;
  } finally {
    client.release();
  }
}

/**
 * Verify SIP credentials
 */
async function verifySIPCredentials(sipUsername, sipPassword) {
  const client = await pool.connect();
  try {
    const result = await client.query(
      'SELECT user_id, sip_username FROM sip_credentials WHERE sip_username = $1 AND sip_password = $2',
      [sipUsername, sipPassword]
    );
    return result.rows[0] || null;
  } finally {
    client.release();
  }
}

module.exports = {
  generateToken,
  verifyToken,
  hashPassword,
  comparePassword,
  registerUser,
  loginUser,
  getUserById,
  generateSIPCredentials,
  getSIPCredentials,
  revokeSIPCredentials,
  verifySIPCredentials,
};
