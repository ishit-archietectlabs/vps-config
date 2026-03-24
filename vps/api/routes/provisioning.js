const express = require('express');
const router = express.Router();
const auth = require('../auth');
const { verifyToken } = require('../middleware/auth');

/**
 * POST /api/provision/credentials
 * Generate new SIP credentials for a device
 */
router.post('/credentials', verifyToken, async (req, res) => {
  try {
    const { deviceName } = req.body;

    if (!deviceName) {
      return res.status(400).json({ error: 'Device name required' });
    }

    const credentials = await auth.generateSIPCredentials(req.user.id, deviceName);

    res.status(201).json({
      success: true,
      credentials: {
        sipUsername: credentials.sip_username,
        sipPassword: credentials.sip_password,
        deviceName: deviceName,
        domain: process.env.DOMAIN,
        wsServer: `wss://${process.env.DOMAIN}/ws`,
        createdAt: credentials.created_at,
      },
    });
  } catch (err) {
    console.error('Error generating credentials:', err);
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/provision/credentials
 * List all SIP credentials for current user
 */
router.get('/credentials', verifyToken, async (req, res) => {
  try {
    const credentials = await auth.getSIPCredentials(req.user.id);

    res.json({
      success: true,
      credentials: credentials.map(cred => ({
        id: cred.id,
        deviceName: cred.device_name,
        sipUsername: cred.sip_username,
        createdAt: cred.created_at,
      })),
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * DELETE /api/provision/credentials/:credentialId
 * Revoke a SIP credential
 */
router.delete('/credentials/:credentialId', verifyToken, async (req, res) => {
  try {
    const { credentialId } = req.params;

    const success = await auth.revokeSIPCredentials(credentialId);

    if (!success) {
      return res.status(404).json({ error: 'Credential not found' });
    }

    res.json({
      success: true,
      message: 'Credential revoked successfully',
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * POST /api/provision/sip-verify
 * Verify SIP credentials (used by Asterisk)
 * This endpoint should be protected by API key in production
 */
router.post('/sip-verify', async (req, res) => {
  try {
    const { sipUsername, sipPassword } = req.body;

    if (!sipUsername || !sipPassword) {
      return res.status(400).json({ error: 'Missing credentials' });
    }

    const credential = await auth.verifySIPCredentials(sipUsername, sipPassword);

    if (!credential) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    res.json({
      success: true,
      verified: true,
      userId: credential.user_id,
      sipUsername: credential.sip_username,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/provision/config
 * Get provisioning configuration for client setup
 */
router.get('/config', (req, res) => {
  res.json({
    success: true,
    config: {
      domain: process.env.DOMAIN,
      wsServer: `wss://${process.env.DOMAIN}/ws`,
      signalServer: `wss://${process.env.DOMAIN}/ws`,
      iceServers: [
        {
          urls: ['stun:stun.l.google.com:19302'],
        },
      ],
      mediaConstraints: {
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true,
        },
        video: {
          width: 1280,
          height: 720,
        },
      },
      sipOptions: {
        userAgentString: 'VPS-Call-Client/1.0',
        sessionTimersExpires: 600,
        dtmfMode: 'rfc4733',
      },
    },
  });
});

module.exports = router;
