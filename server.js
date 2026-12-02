const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const ogHandler = require('./api/og');

const PORT = Number(process.env.PORT) || 4000;
const PUBLIC_DIR = path.join(__dirname, 'public');
const DATA_DIR = path.join(__dirname, 'data');
const DB_PATH = path.join(DATA_DIR, 'db.json');
const LOCAL_UPLOADS_DIR = path.join(PUBLIC_DIR, 'uploads', 'local');

const ADMIN_EMAIL = 'admin@mediarakyatbersuara.my.id';
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'media123';
const activeTokens = new Set();

const DEFAULT_DB = {
  articles: [],
  redaksi: [],
  site_settings: [
    {
      id: 'default',
      media_name: 'Media Info Publik',
      logo_url: '/assets/logo-mip.jpg?v=2',
      primary_color: '#780000',
      accent_color: '#C00000',
      about_who: '',
      kode_etik: '',
      pedoman_media_siber: '',
      redaksi_content: '',
      kontak_pengaduan: '',
      promo_ad_image: '',
      certificate_image: '',
      top_ads: [],
      updated_at: new Date().toISOString()
    }
  ]
};

function ensureLocalStorage() {
  if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
  if (!fs.existsSync(LOCAL_UPLOADS_DIR)) fs.mkdirSync(LOCAL_UPLOADS_DIR, { recursive: true });
  if (!fs.existsSync(DB_PATH)) {
    fs.writeFileSync(DB_PATH, JSON.stringify(DEFAULT_DB, null, 2), 'utf8');
  }
}

function readDb() {
  ensureLocalStorage();
  try {
    const raw = fs.readFileSync(DB_PATH, 'utf8').replace(/^\uFEFF/, '');
    const parsed = JSON.parse(raw);
    return {
      articles: Array.isArray(parsed.articles) ? parsed.articles : [],
      redaksi: Array.isArray(parsed.redaksi) ? parsed.redaksi : [],
      site_settings: Array.isArray(parsed.site_settings) && parsed.site_settings.length > 0
        ? parsed.site_settings
        : DEFAULT_DB.site_settings.slice()
    };
  } catch (e) {
    return JSON.parse(JSON.stringify(DEFAULT_DB));
  }
}

function writeDb(db) {
  ensureLocalStorage();
  fs.writeFileSync(DB_PATH, JSON.stringify(db, null, 2), 'utf8');
}

function sendJson(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store'
  });
  res.end(JSON.stringify(data));
}

function readBodyBuffer(req, maxBytes = 25 * 1024 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > maxBytes) {
        reject(new Error('Payload terlalu besar'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

function getBearerToken(req) {
  const auth = String(req.headers.authorization || '');
  if (auth.toLowerCase().startsWith('bearer ')) return auth.slice(7).trim();
  return '';
}

function isAuthorized(req) {
  const token = getBearerToken(req);
  return Boolean(token && activeTokens.has(token));
}

function applyFilters(rows, filters) {
  if (!Array.isArray(filters) || filters.length === 0) return rows;
  return rows.filter((row) =>
    filters.every((f) => {
      if (f.op === 'eq') return row[f.col] === f.val;
      return true;
    })
  );
}

function applyOrders(rows, orders) {
  if (!Array.isArray(orders) || orders.length === 0) return rows;
  return rows.slice().sort((a, b) => {
    for (const ord of orders) {
      const av = a[ord.col];
      const bv = b[ord.col];
      if (av === bv) continue;
      if (av === undefined || av === null) return ord.ascending ? -1 : 1;
      if (bv === undefined || bv === null) return ord.ascending ? 1 : -1;
      if (typeof av === 'number' && typeof bv === 'number') {
        return ord.ascending ? av - bv : bv - av;
      }
      const cmp = String(av).localeCompare(String(bv));
      if (cmp !== 0) return ord.ascending ? cmp : -cmp;
    }
    return 0;
  });
}

function pickCols(row, selectCols) {
  if (!selectCols || selectCols === '*') return row;
  const cols = String(selectCols).split(',').map((c) => c.trim()).filter(Boolean);
  if (cols.length === 0) return row;
  const out = {};
  for (const c of cols) {
    if (c in row) out[c] = row[c];
  }
  return out;
}

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.ttf': 'font/ttf',
  '.eot': 'application/vnd.ms-fontobject',
};

async function handleLocalApi(req, res, parsedUrl) {
  const pathname = parsedUrl.pathname;

  if (pathname === '/local-api/auth/login' && req.method === 'POST') {
    try {
      const buf = await readBodyBuffer(req, 64 * 1024);
      const body = JSON.parse(buf.toString('utf8') || '{}');
      const email = String(body.email || '').trim().toLowerCase();
      const password = String(body.password || '');
      if (email !== ADMIN_EMAIL || password !== ADMIN_PASSWORD) {
        return sendJson(res, 401, { error: { message: 'Username atau password salah.' } });
      }
      const token = crypto.randomBytes(24).toString('hex');
      activeTokens.add(token);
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
    if (!token || !activeTokens.has(token)) {
      return sendJson(res, 200, { session: null });
    }
    return sendJson(res, 200, {
      session: {
        access_token: token,
        user: { id: 'local-admin', email: ADMIN_EMAIL }
      }
    });
  }

  if (pathname === '/local-api/auth/logout' && req.method === 'POST') {
    const token = getBearerToken(req);
    if (token) activeTokens.delete(token);
    return sendJson(res, 200, { ok: true });
  }

  if (pathname === '/local-api/storage/upload' && req.method === 'POST') {
    if (!isAuthorized(req)) {
      return sendJson(res, 401, { error: { message: 'Unauthorized' } });
    }
    try {
      const relPath = String(parsedUrl.searchParams.get('path') || ('file-' + Date.now() + '.bin'))
        .replace(/^(\.\.[\/\\])+/, '')
        .replace(/^\/+/, '');
      const destPath = path.join(LOCAL_UPLOADS_DIR, relPath);
      if (!destPath.startsWith(LOCAL_UPLOADS_DIR)) {
        return sendJson(res, 403, { error: { message: 'Forbidden path' } });
      }
      fs.mkdirSync(path.dirname(destPath), { recursive: true });
      const buf = await readBodyBuffer(req);
      fs.writeFileSync(destPath, buf);
      return sendJson(res, 200, { path: relPath, publicUrl: '/uploads/local/' + relPath.replace(/\\/g, '/') });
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
      if (action !== 'select' && !isAuthorized(req)) {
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
        const toDelete = new Set(applyFilters(rows, q.filters));
        const deleted = Array.from(toDelete);
        db[table] = rows.filter((r) => !toDelete.has(r));
        writeDb(db);
        return sendJson(res, 200, { data: deleted, error: null });
      }

      return sendJson(res, 400, { data: null, error: { message: 'Aksi tidak valid' } });
    } catch (e) {
      return sendJson(res, 500, { data: null, error: { message: e.message } });
    }
  }

  return sendJson(res, 404, { error: { message: 'Not Found' } });
}

ensureLocalStorage();

const server = http.createServer((req, res) => {
  const parsedUrl = new URL(req.url || '/', `http://localhost:${PORT}`);
  const urlPath = parsedUrl.pathname;

  if (urlPath.startsWith('/local-api/')) {
    return handleLocalApi(req, res, parsedUrl);
  }

  if (urlPath === '/' || urlPath === '/index.html') {
    return ogHandler(req, res);
  }
  let safePath = path.normalize(decodeURIComponent(urlPath)).replace(/^(\.\.[\/\\])+/, '');

  let filePath = path.join(PUBLIC_DIR, safePath);
  if (!filePath.startsWith(PUBLIC_DIR)) {
    res.writeHead(403);
    return res.end('Forbidden');
  }

  fs.stat(filePath, (err, stats) => {
    if (!err && stats.isDirectory()) {
      filePath = path.join(filePath, 'index.html');
    }

    fs.readFile(filePath, (readErr, data) => {
      if (readErr) {
        if (path.extname(filePath) === '' || path.extname(filePath) === '.html') {
          return ogHandler(req, res);
        }
        res.writeHead(404);
        return res.end('Not Found');
      }

      const ext = path.extname(filePath).toLowerCase();
      res.writeHead(200, { 'Content-Type': MIME_TYPES[ext] || 'application/octet-stream' });
      res.end(data);
    });
  });
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`Server running at http://localhost:${PORT}/ (Local DB: ${DB_PATH})`);
});
