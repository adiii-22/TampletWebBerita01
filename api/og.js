const fs = require('fs');
const path = require('path');

const SUPABASE_URL = process.env.SUPABASE_URL || 'https://xeyxjyfaafontcudxebo.supabase.co';
const SUPABASE_ANON_KEY = process.env.SUPABASE_ANON_KEY || 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhleXhqeWZhYWZvbnRjdWR4ZWJvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU4Nzc1NDEsImV4cCI6MjExMTQ1MzU0MX0.fWCHN9WRmtTuhhhpHP8yINIFV5CkaY7hRJ3ukcM-A0k';
const DEFAULT_ORIGIN = 'http://localhost:8001';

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
  if (!clean) return 'Portal Berita & Informasi Terkini — Aktual & Berimbang';
  return clean.length > maxLen ? `${clean.slice(0, maxLen - 3)}...` : clean;
}

async function fetchSupabase(table, query) {
  try {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/${table}?${query}`, {
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${SUPABASE_ANON_KEY}`
      },
      signal: AbortSignal.timeout(5000)
    });
    if (!res.ok) return [];
    const data = await res.json();
    return Array.isArray(data) ? data : [];
  } catch {
    return [];
  }
}

async function fetchArticleBySlug(slug) {
  const rows = await fetchSupabase(
    'twb01_articles',
    `slug=eq.${encodeURIComponent(slug)}&published=eq.true&select=title,slug,excerpt,content,image_url,category&limit=1`
  );
  return rows[0] || null;
}

async function fetchSiteSettings() {
  const rows = await fetchSupabase(
    'twb01_site_settings',
    'id=eq.default&select=media_name,logo_url,primary_color,accent_color&limit=1'
  );
  return rows[0] || null;
}

function injectMetaTags(html, meta) {
  const title = escapeHtmlAttr(meta.title);
  const desc = escapeHtmlAttr(meta.description);
  const image = escapeHtmlAttr(meta.image);
  const url = escapeHtmlAttr(meta.url);
  const siteName = escapeHtmlAttr(meta.siteName);
  const type = escapeHtmlAttr(meta.type || 'website');

  html = html.replace(/<title>[\s\S]*?<\/title>/i, `<title>${title}</title>`);
  html = html.replace(/<meta\s+name="description"[^>]*>/i, `<meta name="description" content="${desc}" />`);
  html = html.replace(/<meta\s+property="og:type"[^>]*>/i, `<meta property="og:type" content="${type}" />`);
  html = html.replace(/<meta\s+property="og:title"[^>]*>/i, `<meta property="og:title" content="${title}" />`);
  html = html.replace(/<meta\s+property="og:description"[^>]*>/i, `<meta property="og:description" content="${desc}" />`);
  html = html.replace(/<meta\s+property="og:url"[^>]*>/i, `<meta property="og:url" content="${url}" />`);
  html = html.replace(/<meta\s+property="og:site_name"[^>]*>/i, `<meta property="og:site_name" content="${siteName}" />`);
  html = html.replace(/<meta\s+property="og:image"[^>]*>/i, `<meta property="og:image" content="${image}" />\n\t<meta property="og:image:secure_url" content="${image}" />`);
  const imgType = /\.png(\?|$)/i.test(meta.image) ? 'image/png' : (/\.webp(\?|$)/i.test(meta.image) ? 'image/webp' : 'image/jpeg');
  html = html.replace(/<meta\s+property="og:image:type"[^>]*>/i, `<meta property="og:image:type" content="${imgType}" />`);
  if (type === 'article') {
    html = html.replace(/<meta\s+property="og:image:width"[^>]*>\r?\n?/i, '');
    html = html.replace(/<meta\s+property="og:image:height"[^>]*>\r?\n?/i, '');
  }
  html = html.replace(/<link\s+rel="canonical"[^>]*>/i, `<link rel="canonical" href="${url}" />`);

  if (!/name="twitter:image"/i.test(html)) {
    const twitterMeta = [
      `<meta name="twitter:title" content="${title}" />`,
      `<meta name="twitter:description" content="${desc}" />`,
      `<meta name="twitter:image" content="${image}" />`,
    ].join('\n\t');
    html = html.replace(/<meta\s+name="twitter:card"[^>]*>/i, (m) => `${m}\n\t${twitterMeta}`);
  }
  return html;
}

module.exports = async function handler(req, res) {
  try {
    const host = (req.headers && (req.headers['x-forwarded-host'] || req.headers.host)) || '';
    const proto = (req.headers && req.headers['x-forwarded-proto']) || (host.includes('localhost') ? 'http' : 'https');
    const origin = host ? `${proto}://${host}` : DEFAULT_ORIGIN;
    const reqUrl = new URL(req.url || '/', origin);
    const pParam = (reqUrl.searchParams.get('p') || '').trim();
    let beritaSlug = (reqUrl.searchParams.get('berita') || '').trim();
    if (!beritaSlug && reqUrl.pathname.indexOf('/berita/') === 0) {
      beritaSlug = decodeURIComponent(reqUrl.pathname.slice(8).replace(/^\/+|\/+$/g, ''));
    }
    if (!beritaSlug && pParam.indexOf('/berita/') === 0) {
      beritaSlug = decodeURIComponent(pParam.slice(8).replace(/^\/+|\/+$/g, ''));
    }

    let html = getTemplateHtml();
    const settings = await fetchSiteSettings();
    const mediaName = (settings && settings.media_name && settings.media_name.trim()) || 'Media Info Publik';
    let defaultLogo = (settings && settings.logo_url && settings.logo_url.trim()) || '/assets/logo-mip.jpg?v=2';
    if (defaultLogo.startsWith('/')) defaultLogo = `${origin}${defaultLogo}`;
    if (!/^https?:\/\//i.test(defaultLogo)) defaultLogo = `${origin}/assets/logo-mip.jpg?v=2`;

    if (beritaSlug) {
      const article = await fetchArticleBySlug(beritaSlug);
      if (article) {
        let imgUrl = (article.image_url || '').trim();
        if (imgUrl.startsWith('/')) imgUrl = `${origin}${imgUrl}`;
        if (!/^https?:\/\//i.test(imgUrl)) imgUrl = defaultLogo;

        const snippet = buildSnippet(article.excerpt || article.content, 160);
        html = injectMetaTags(html, {
          type: 'article',
          siteName: mediaName,
          title: `${article.title} — ${mediaName}`,
          description: snippet,
          image: imgUrl,
          url: `${origin}/berita/${encodeURIComponent(article.slug)}`,
        });
      }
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

    if (settings && /^#[0-9a-fA-F]{6}$/.test(String(settings.primary_color || '').trim()) && /^#[0-9a-fA-F]{6}$/.test(String(settings.accent_color || '').trim())) {
      const pCol = settings.primary_color.trim();
      const aCol = settings.accent_color.trim();
      html = html.replace(
        '</head>',
        `<style id="sr-ssr-theme">:root{--sr-primary:${pCol};--sr-accent:${aCol};}</style>\n</head>`
      );
    }
    if (settings && typeof settings.media_name === 'string' && settings.media_name.trim()) {
      html = html.split('<span class="sr-dynamic-media-name">Media Info Publik</span>')
        .join(`<span class="sr-dynamic-media-name">${escapeHtmlAttr(settings.media_name.trim())}</span>`);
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
