const express = require('express');
const router = express.Router();
const { Pool } = require('pg');

const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
});

/**
 * GET /health
 * Simple health check
 */
router.get('/', (req, res) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
  });
});

/**
 * GET /health/detailed
 * Detailed health check with all services
 */
router.get('/detailed', async (req, res) => {
  const health = {
    status: 'ok',
    timestamp: new Date().toISOString(),
    services: {},
  };

  // Check API
  health.services.api = {
    status: 'healthy',
    version: process.env.npm_package_version || '1.0.0',
  };

  // Check Database
  try {
    const client = await pool.connect();
    const result = await client.query('SELECT NOW()');
    client.release();
    health.services.database = {
      status: 'healthy',
      response_time: 'ok',
    };
  } catch (err) {
    health.services.database = {
      status: 'unhealthy',
      error: err.message,
    };
    health.status = 'degraded';
  }

  // Overall status
  const unhealthyServices = Object.values(health.services)
    .filter(s => s.status === 'unhealthy').length;

  if (unhealthyServices > 0) {
    health.status = unhealthyServices > 1 ? 'unhealthy' : 'degraded';
  }

  const statusCode = health.status === 'healthy' ? 200 : 503;
  res.status(statusCode).json(health);
});

module.exports = router;
