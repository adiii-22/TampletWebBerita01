const fs = require('fs');
const path = require('path');

const DEFAULT_ORIGIN = 'http://localhost:8001';
const DB_PATH = path.join(process.cwd(), 'data', 'db.json');

function readLocalDb() {
  try {
    if (!fs.existsSync(DB_PATH)) return { articles: [], site_settings: [] };
    return JSON.parse(fs.readFileSync(DB_PATH, 'utf8'));
  } catch (_) {
    return { articles: [], site_settings: [] };
  }
}

let cachedHtml = null;

function getTemplateHtml() {
  if (cachedHtml && process.env.NODE_ENV === 'production') return cachedHtml;
  const htmlPath = path.join(process.cwd(), 'templates', 'index.html');
  cachedHtml = fs.readFileSync(htmlPath, 'utf8');
  return cachedHtml;
}

function escapeHtmlAttr(str) {
  return String(str || '')
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function buildSnippet(content, maxLen = 160) {
  const clean = String(content || '')
    .replace(/<[^>]*>/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  if (!clean) return 'Portal Berita & Informasi Terkini';
  return clean.length > maxLen ? clean.slice(0, maxLen - 3).trimEnd() + '...' : clean;
}

function extractArticleSlug(reqUrl) {
  try {
    const parsed = new URL(reqUrl || '/', DEFAULT_ORIGIN);
    const beritaParam = (parsed.searchParams.get('berita') || '').trim();
    if (beritaParam) return beritaParam.replace(/^\/+|\/+$/g, '');

    const pParam = (parsed.searchParams.get('p') || '').trim();
    if (pParam && pParam !== '/' && !pParam.startsWith('/category/') && !pParam.startsWith('/publikasi')) {
      return pParam.replace(/^\/+|\/+$/g, '');
    }

    const pathname = parsed.pathname.replace(/^\/+|\/+$/g, '');
    if (
      pathname &&
      pathname !== 'index.html' &&
      !pathname.startsWith('category/') &&
      !pathname.startsWith('publikasi') &&
      !pathname.startsWith('admin') &&
      !pathname.startsWith('api/') &&
      !pathname.includes('.')
    ) {
      const cleanSlug = pathname.startsWith('berita/') ? pathname.slice(7) : pathname;
      return decodeURIComponent(cleanSlug.replace(/^\/+|\/+$/g, ''));
    }
  } catch (_) {}
  return '';
}

async function fetchArticleBySlug(slug) {
  if (!slug) return null;
  const db = readLocalDb();
  const rows = Array.isArray(db.articles) ? db.articles : [];
  return rows.find((a) => a && a.slug === slug) || null;
}

async function fetchSiteSettings() {
  const db = readLocalDb();
  const rows = Array.isArray(db.site_settings) ? db.site_settings : [];
  return rows.find((s) => s && s.id === 'default') || rows[0] || null;
}

function sanitizeHexColor(hex, fallback) {
  return /^#[0-9a-f]{6}$/i.test(String(hex || '').trim()) ? String(hex).trim() : fallback;
}

function injectMetaTags(html, meta) {
  const titleEsc = escapeHtmlAttr(meta.title);
  const descEsc = escapeHtmlAttr(meta.description);
  const imageEsc = escapeHtmlAttr(meta.image);
  const urlEsc = escapeHtmlAttr(meta.url);
  const typeEsc = escapeHtmlAttr(meta.type);
  const siteNameEsc = escapeHtmlAttr(meta.siteName || 'Media Info Publik');
  const imgType = /\.png(\?|$)/i.test(meta.image) ? 'image/png' : (/\.webp(\?|$)/i.test(meta.image) ? 'image/webp' : 'image/jpeg');

  const ogBlock = [
    `<title>${titleEsc}</title>`,
    `<link rel="canonical" href="${urlEsc}" />`,
    `<meta property="og:locale" content="id_ID" />`,
    `<meta property="og:type" content="${typeEsc}" />`,
    `<meta property="og:title" content="${titleEsc}" />`,
    `<meta property="og:description" content="${descEsc}" />`,
    `<meta property="og:url" content="${urlEsc}" />`,
    `<meta property="og:site_name" content="${siteNameEsc}" />`,
    `<meta property="og:image" content="${imageEsc}" />`,
    `<meta property="og:image:secure_url" content="${imageEsc}" />`,
    `<meta property="og:image:type" content="${imgType}" />`,
    `<meta property="og:image:width" content="1200" />`,
    `<meta property="og:image:height" content="630" />`,
    `<meta name="twitter:card" content="summary_large_image" />`,
    `<meta name="twitter:title" content="${titleEsc}" />`,
    `<meta name="twitter:description" content="${descEsc}" />`,
    `<meta name="twitter:image" content="${imageEsc}" />`,
  ].join('\n\t');

  return html.replace(/<title>[\s\S]*?<meta name="twitter:card"[^>]*>/i, ogBlock);
}

module.exports = async function handler(req, res) {
  try {
    let html = getTemplateHtml();
    const proto = (req.headers['x-forwarded-proto'] || 'https').split(',')[0].trim();
    const host = (req.headers['x-forwarded-host'] || req.headers.host || '').split(',')[0].trim();
    const origin = host ? `${proto}://${host}` : DEFAULT_ORIGIN;

    const slug = extractArticleSlug(req.url);
    const [article, settings] = await Promise.all([
      slug ? fetchArticleBySlug(slug).catch(() => null) : Promise.resolve(null),
      fetchSiteSettings().catch(() => null),
    ]);

    const mediaName = ((settings && settings.media_name && settings.media_name.trim()) || 'Media Info Publik').slice(0, 20);
    let defaultLogo = (settings && settings.logo_url && settings.logo_url.trim()) || '/assets/logo-mip.jpg?v=2';
    if (defaultLogo.startsWith('/')) defaultLogo = `${origin}${defaultLogo}`;
    if (!/^https?:\/\//i.test(defaultLogo)) defaultLogo = `${origin}/assets/logo-mip.jpg?v=2`;

    if (settings) {
      const pColor = sanitizeHexColor(settings.primary_color, '#780000');
      const aColor = sanitizeHexColor(settings.accent_color, '#C00000');
      const themeOverride = `<style id="sr-ssr-theme">:root{--sr-primary:${pColor};--sr-accent:${aColor};}</style>`;
      html = html.replace('</head>', `${themeOverride}\n</head>`);
    }

    if (article) {
      let imgUrl = String(article.image_url || '').trim();
      if (imgUrl.startsWith('/')) imgUrl = `${origin}${imgUrl}`;
      if (!/^https?:\/\//i.test(imgUrl)) imgUrl = defaultLogo;

      html = injectMetaTags(html, {
        type: 'article',
        siteName: mediaName,
        title: `${article.title || 'Berita'} — ${mediaName}`,
        description: buildSnippet(article.content),
        image: imgUrl,
        url: `${origin}/berita/${encodeURIComponent(article.slug || slug)}`,
      });
    } else {
      html = injectMetaTags(html, {
        type: 'website',
        siteName: mediaName,
        title: mediaName,
        description: 'Portal Berita & Informasi Terkini — Aktual & Berimbang',
        image: defaultLogo,
        url: `${origin}/`,
      });
    }

    const activeLogoRel = (settings && typeof settings.logo_url === 'string' && settings.logo_url.trim())
      ? settings.logo_url.trim()
      : '/assets/logo-mip.jpg?v=2';
    if (activeLogoRel !== '/assets/logo-mip.jpg?v=2') {
      html = html.split('/assets/logo-mip.jpg?v=2').join(escapeHtmlAttr(activeLogoRel));
    }

    res.statusCode = 200;
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Cache-Control', 'no-cache, no-store, must-revalidate');
    res.end(html);
  } catch (err) {
    res.statusCode = 500;
    res.setHeader('Content-Type', 'text/plain; charset=utf-8');
    res.end('Internal Server Error');
  }
};
