const express = require('express');
const router = express.Router();
const { Pool } = require('pg');
const { verifyToken } = require('../middleware/auth');

const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
});

/**
 * GET /api/calls/cdr
 * Get call detail records for current user
 */
router.get('/cdr', verifyToken, async (req, res) => {
  try {
    const { limit = 50, offset = 0, status, direction } = req.query;
    const userId = req.user.id;

    let query = `
      SELECT 
        id, caller_id, callee_id, caller_sip, callee_sip,
        direction, start_time, end_time, duration_seconds,
        status, call_type, codec, media_quality
      FROM call_records
      WHERE caller_id = $1 OR callee_id = $1
    `;
    const params = [userId];

    if (status) {
      query += ` AND status = $${params.length + 1}`;
      params.push(status);
    }

    if (direction) {
      query += ` AND direction = $${params.length + 1}`;
      params.push(direction);
    }

    query += ` ORDER BY start_time DESC LIMIT $${params.length + 1} OFFSET $${params.length + 2}`;
    params.push(parseInt(limit), parseInt(offset));

    const client = await pool.connect();
    try {
      const result = await client.query(query, params);

      res.json({
        success: true,
        calls: result.rows,
        limit: parseInt(limit),
        offset: parseInt(offset),
        total: result.rows.length,
      });
    } finally {
      client.release();
    }
  } catch (err) {
    console.error('CDR query error:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/calls/cdr/:callId
 * Get details of a specific call
 */
router.get('/cdr/:callId', verifyToken, async (req, res) => {
  try {
    const { callId } = req.params;
    const userId = req.user.id;

    const client = await pool.connect();
    try {
      const result = await client.query(
        `SELECT * FROM call_records 
         WHERE id = $1 AND (caller_id = $2 OR callee_id = $2)`,
        [callId, userId]
      );

      if (result.rows.length === 0) {
        return res.status(404).json({ error: 'Call not found' });
      }

      res.json({
        success: true,
        call: result.rows[0],
      });
    } finally {
      client.release();
    }
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/calls/stats
 * Get call statistics for current user
 */
router.get('/stats', verifyToken, async (req, res) => {
  try {
    const userId = req.user.id;
    const client = await pool.connect();

    try {
      const result = await client.query(
        `SELECT 
          COUNT(*) as total_calls,
          COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_calls,
          COUNT(CASE WHEN status = 'missed' THEN 1 END) as missed_calls,
          COUNT(CASE WHEN direction = 'outbound' THEN 1 END) as outbound_calls,
          COUNT(CASE WHEN direction = 'inbound' THEN 1 END) as inbound_calls,
          COALESCE(SUM(duration_seconds), 0) as total_duration_seconds,
          AVG(duration_seconds) as average_duration_seconds
        FROM call_records
        WHERE caller_id = $1 OR callee_id = $1`,
        [userId]
      );

      res.json({
        success: true,
        stats: result.rows[0],
      });
    } finally {
      client.release();
    }
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/calls/record
 * Record a new call (called by Asterisk via webhook)
 * This should be protected by API key or Asterisk token
 */
router.post('/record', async (req, res) => {
  try {
    const {
      callerId,
      calleeId,
      callerSip,
      calleeSip,
      direction,
      startTime,
      endTime,
      durationSeconds,
      status,
      callType,
      codec,
      mediaQuality,
    } = req.body;

    const client = await pool.connect();
    try {
      const result = await client.query(
        `INSERT INTO call_records (
          id, caller_id, callee_id, caller_sip, callee_sip,
          direction, start_time, end_time, duration_seconds,
          status, call_type, codec, media_quality, created_at
        ) VALUES (
          gen_random_uuid(), $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, NOW()
        ) RETURNING id`,
        [
          callerId, calleeId, callerSip, calleeSip,
          direction, startTime, endTime, durationSeconds,
          status, callType, codec, mediaQuality,
        ]
      );

      res.status(201).json({
        success: true,
        callId: result.rows[0].id,
      });
    } finally {
      client.release();
    }
  } catch (err) {
    console.error('Error recording call:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/calls/missed
 * Get missed calls for current user
 */
router.get('/missed', verifyToken, async (req, res) => {
  try {
    const userId = req.user.id;
    const { limit = 10 } = req.query;

    const client = await pool.connect();
    try {
      const result = await client.query(
        `SELECT id, caller_id, caller_sip, start_time, status
         FROM call_records
         WHERE callee_id = $1 AND status = 'missed'
         ORDER BY start_time DESC
         LIMIT $2`,
        [userId, parseInt(limit)]
      );

      res.json({
        success: true,
        missedCalls: result.rows,
      });
    } finally {
      client.release();
    }
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
