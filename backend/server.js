const http = require('node:http');

/**
 * In-memory family state store keyed by 6-digit familyCode.
 * Stores location, geofences, SOS alerts, check-in requests, and audit logs
 * for multi-device synchronization between Parent and Child apps.
 */
function createSafeNestServer() {
  const families = new Map();

  const sendJson = (res, statusCode, payload) => {
    res.writeHead(statusCode, {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET,PUT,POST,OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
    });
    res.end(JSON.stringify(payload));
  };

  const readBody = (req) =>
    new Promise((resolve, reject) => {
      let raw = '';
      req.on('data', (chunk) => {
        raw += chunk;
        if (raw.length > 1024 * 1024) {
          reject(new Error('Payload too large'));
        }
      });
      req.on('end', () => {
        try {
          resolve(raw ? JSON.parse(raw) : {});
        } catch (err) {
          reject(err);
        }
      });
      req.on('error', reject);
    });

  return http.createServer(async (req, res) => {
    if (req.method === 'OPTIONS') {
      return sendJson(res, 204, {});
    }

    const url = new URL(req.url || '/', 'http://localhost');
    const path = url.pathname;

    if (req.method === 'GET' && path === '/api/health') {
      return sendJson(res, 200, {
        status: 'ok',
        service: 'safenest-sync-backend',
        familiesActive: families.size,
      });
    }

    const familyMatch = path.match(/^\/api\/family\/([A-Za-z0-9_-]{4,16})$/);
    if (familyMatch) {
      const code = familyMatch[1];

      if (req.method === 'GET') {
        const existing = families.get(code);
        if (!existing) {
          return sendJson(res, 404, { error: 'Family code not synced yet' });
        }
        return sendJson(res, 200, existing);
      }

      if (req.method === 'PUT') {
        try {
          const data = await readBody(req);
          data.familyCode = code;
          data.serverUpdatedAt = new Date().toISOString();
          families.set(code, data);
          return sendJson(res, 200, { ok: true, familyCode: code });
        } catch (err) {
          return sendJson(res, 400, { error: err.message });
        }
      }
    }

    return sendJson(res, 404, { error: 'Route not found' });
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT || 8787);
  const server = createSafeNestServer();
  server.listen(port, () => {
    console.log(`SafeNest Sync Backend listening on http://0.0.0.0:${port}`);
  });
}

module.exports = { createSafeNestServer };
