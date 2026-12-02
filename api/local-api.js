const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const SEED_DB_PATH = path.join(process.cwd(), 'data', 'db.json');
const TMP_DB_PATH = path.join('/tmp', 'website-berita-db.json');

const ADMIN_EMAIL = process.env.ADMIN_EMAIL || 'admin@mediarakyatbersuara.my.id';
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'admin123';
const TOKEN_SECRET = process.env.ADMIN_TOKEN_SECRET || 'tamplet-web-berita-secret-2026';

function signToken(email) {
  const exp = Date.now() + 7 * 24 * 60 * 60 * 1000;
  const payload = Buffer.from(JSON.stringify({ email, exp })).toString('base64url');
  const sig = crypto.createHmac('sha256', TOKEN_SECRET).update(payload).digest('base64url');
  return `${payload}.${sig}`;
}

function verifyToken(token) {
  try {
    const [payload, sig] = String(token || '').split('.');
    if (!payload || !sig) return null;
    const expected = crypto.createHmac('sha256', TOKEN_SECRET).update(payload).digest('base64url');
    if (sig !== expected) return null;
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    if (!data || !data.exp || Date.now() > data.exp) return null;
    return data;
  } catch {
    return null;
  }
}

function getBearerToken(req) {
  const auth = req.headers.authorization || '';
  if (auth.toLowerCase().startsWith('bearer ')) return auth.slice(7).trim();
  return '';
}

function readDb() {
  const p = fs.existsSync(TMP_DB_PATH) ? TMP_DB_PATH : SEED_DB_PATH;
  try {
    const parsed = JSON.parse(fs.readFileSync(p, 'utf8'));
    return {
      articles: Array.isArray(parsed.articles) ? parsed.articles : [],
      redaksi: Array.isArray(parsed.redaksi) ? parsed.redaksi : [],
      site_settings: Array.isArray(parsed.site_settings) ? parsed.site_settings : []
    };
  } catch {
    return { articles: [], redaksi: [], site_settings: [] };
  }
}

function writeDb(db) {
  try {
    fs.writeFileSync(SEED_DB_PATH, JSON.stringify(db, null, 2), 'utf8');
  } catch {
    fs.writeFileSync(TMP_DB_PATH, JSON.stringify(db, null, 2), 'utf8');
  }
}

function sendJson(res, statusCode, payload) {
  res.statusCode = statusCode;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(payload));
}

function readBodyBuffer(req, maxBytes = 8 * 1024 * 1024) {
  return new Promise((resolve, reject) => {
    if (req.body && Buffer.isBuffer(req.body)) return resolve(req.body);
    if (req.body && typeof req.body === 'object') return resolve(Buffer.from(JSON.stringify(req.body), 'utf8'));
    if (typeof req.body === 'string') return resolve(Buffer.from(req.body, 'utf8'));
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > maxBytes) {
        reject(new Error('Payload too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

function applyFilters(rows, filters) {
  if (!Array.isArray(filters) || filters.length === 0) return rows.slice();
  return rows.filter((row) => filters.every((f) => {
    if (!f || !f.col) return true;
    const val = row[f.col];
    if (f.op === 'eq') return val === f.val;
    if (f.op === 'neq') return val !== f.val;
    return true;
  }));
}

function applyOrders(rows, orders) {
  if (!Array.isArray(orders) || orders.length === 0) return rows;
  return rows.slice().sort((a, b) => {
    for (const o of orders) {
      const av = a[o.col];
      const bv = b[o.col];
      if (av === bv) continue;
      if (av === undefined || av === null) return 1;
      if (bv === undefined || bv === null) return -1;
      const cmp = av < bv ? -1 : 1;
      return o.ascending === false ? -cmp : cmp;
    }
    return 0;
  });
}

function pickCols(row, selectCols) {
  if (!selectCols || selectCols === '*') return Object.assign({}, row);
  const cols = String(selectCols).split(',').map((s) => s.trim()).filter(Boolean);
  const out = {};
  for (const c of cols) {
    if (Object.prototype.hasOwnProperty.call(row, c)) out[c] = row[c];
  }
  return out;
}

module.exports = async function handler(req, res) {
  const urlObj = new URL(req.url || '/', 'http://localhost');
  const pathname = urlObj.pathname;

  if (pathname === '/local-api/auth/login' && req.method === 'POST') {
    try {
      const buf = await readBodyBuffer(req, 64 * 1024);
      const body = JSON.parse(buf.toString('utf8') || '{}');
      const email = String(body.email || '').trim().toLowerCase();
      const password = String(body.password || '');
      if (email !== ADMIN_EMAIL || password !== ADMIN_PASSWORD) {
        return sendJson(res, 401, { error: { message: 'Username atau password salah.' } });
      }
      const token = signToken(ADMIN_EMAIL);
      return sendJson(res, 200, {
        session: {
          access_token: token,
          user: { id: 'local-admin', email: ADMIN_EMAIL }
        }
      });
    } catch (e) {
      return sendJson(res, 400, { error: { message: e.message } });
    }
  }

  if (pathname === '/local-api/auth/session' && req.method === 'GET') {
    const token = getBearerToken(req);
    const verified = verifyToken(token);
    if (!verified) return sendJson(res, 200, { session: null });
    return sendJson(res, 200, {
      session: {
        access_token: token,
        user: { id: 'local-admin', email: verified.email }
      }
    });
  }

  if (pathname === '/local-api/auth/logout' && req.method === 'POST') {
    return sendJson(res, 200, { ok: true });
  }

  if (pathname === '/local-api/storage/upload' && req.method === 'POST') {
    if (!verifyToken(getBearerToken(req))) {
      return sendJson(res, 401, { error: { message: 'Unauthorized' } });
    }
    try {
      const buf = await readBodyBuffer(req);
      const mime = req.headers['content-type'] || 'image/jpeg';
      const dataUrl = `data:${mime};base64,${buf.toString('base64')}`;
      return sendJson(res, 200, { path: 'inline', publicUrl: dataUrl });
    } catch (e) {
      return sendJson(res, 500, { error: { message: e.message } });
    }
  }

  if (pathname === '/local-api/db' && req.method === 'POST') {
    try {
      const buf = await readBodyBuffer(req, 4 * 1024 * 1024);
      const q = JSON.parse(buf.toString('utf8') || '{}');
      const table = String(q.table || '');
      if (!['articles', 'redaksi', 'site_settings'].includes(table)) {
        return sendJson(res, 400, { data: null, error: { message: 'Tabel tidak dikenal: ' + table } });
      }
      const action = q.action || 'select';
      if (action !== 'select' && !verifyToken(getBearerToken(req))) {
        return sendJson(res, 401, { data: null, error: { message: 'Silakan login admin terlebih dahulu.' } });
      }
      const db = readDb();
      const rows = db[table];

      if (action === 'select') {
        let out = applyFilters(rows, q.filters);
        out = applyOrders(out, q.orders);
        if (typeof q.limitVal === 'number' && q.limitVal > 0) out = out.slice(0, q.limitVal);
        out = out.map((r) => pickCols(r, q.selectCols));
        return sendJson(res, 200, { data: out, error: null });
      }

      if (action === 'insert') {
        const items = Array.isArray(q.payload) ? q.payload : [q.payload];
        const inserted = items.map((item) => {
          const record = Object.assign(
            { id: item.id || crypto.randomUUID(), created_at: item.created_at || new Date().toISOString() },
            item
          );
          rows.push(record);
          return record;
        });
        writeDb(db);
        return sendJson(res, 200, { data: inserted, error: null });
      }

      if (action === 'update') {
        const matched = applyFilters(rows, q.filters);
        const updated = [];
        for (const row of matched) {
          Object.assign(row, q.payload || {});
          updated.push(row);
        }
        writeDb(db);
        return sendJson(res, 200, { data: updated, error: null });
      }

      if (action === 'upsert') {
        const items = Array.isArray(q.payload) ? q.payload : [q.payload];
        const result = [];
        for (const item of items) {
          const keyId = item.id || 'default';
          const idx = rows.findIndex((r) => r.id === keyId);
          if (idx >= 0) {
            rows[idx] = Object.assign({}, rows[idx], item, { id: keyId });
            result.push(rows[idx]);
          } else {
            const record = Object.assign({ id: keyId }, item);
            rows.push(record);
            result.push(record);
          }
        }
        writeDb(db);
        return sendJson(res, 200, { data: result, error: null });
      }

      if (action === 'delete') {
        const matchedIds = new Set(applyFilters(rows, q.filters).map((r) => r.id));
        db[table] = rows.filter((r) => !matchedIds.has(r.id));
        writeDb(db);
        return sendJson(res, 200, { data: [], error: null });
      }

      return sendJson(res, 400, { data: null, error: { message: 'Unsupported action: ' + action } });
    } catch (e) {
      return sendJson(res, 500, { data: null, error: { message: e.message } });
    }
  }

  return sendJson(res, 404, { error: { message: 'Not Found' } });
};
