/**
 * Gemini Local (Ollama + Internet Access) - Zero-Dependency Node.js Server
 * Serves `gemini_ollama.html`, proxies streaming requests to local Ollama (no CORS),
 * and provides real-time Internet Search (DuckDuckGo Instant, Wikipedia IT/EN, Google News RSS,
 * and direct public URL reader).
 *
 * Usage:
 *   node gemini_ui_server.js
 *   Open http://localhost:3000 in your browser
 */

const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const tls = require('node:tls');

// Trust Windows/OS system CA certificates so HTTPS web searches work seamlessly on Node 24+
if (typeof tls.getCACertificates === 'function' && typeof tls.setDefaultCACertificates === 'function') {
  try {
    tls.setDefaultCACertificates([
      ...tls.getCACertificates('default'),
      ...tls.getCACertificates('system')
    ]);
  } catch (err) {
    console.warn('[TLS] Warning loading system CA certificates:', err.message);
  }
}

const PORT = Number(process.env.GEMINI_UI_PORT || 3000);
const HOST = process.env.GEMINI_UI_HOST || '127.0.0.1';
const DEFAULT_OLLAMA_URL = (process.env.OLLAMA_BASE_URL || 'http://127.0.0.1:11434').replace(/\/+$/, '');
const HTML_PATH = path.join(__dirname, 'gemini_ollama.html');
const USER_AGENT = 'GeminiLocalOllama/1.0 (+https://localhost)';

function sendJson(res, statusCode, data) {
  const payload = JSON.stringify(data);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, X-Ollama-Url'
  });
  res.end(payload);
}

function readBody(req, maxBytes = 20 * 1024 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > maxBytes) {
        reject(new Error('Request body too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

function decodeHtmlEntities(str = '') {
  return String(str)
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&apos;/g, "'")
    .replace(/&nbsp;/g, ' ')
    .replace(/&#(\d+);/g, (_, n) => String.fromCharCode(Number(n)))
    .replace(/<[^>]+>/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function isSafePublicUrl(rawUrl) {
  try {
    const u = new URL(rawUrl);
    if (u.protocol !== 'http:' && u.protocol !== 'https:') return false;
    const host = u.hostname.toLowerCase();
    if (
      host === 'localhost' ||
      host === '0.0.0.0' ||
      host === '::1' ||
      host.endsWith('.local') ||
      /^127\./.test(host) ||
      /^10\./.test(host) ||
      /^192\.168\./.test(host) ||
      /^169\.254\./.test(host) ||
      /^172\.(1[6-9]|2\d|3[0-1])\./.test(host)
    ) {
      return false;
    }
    return true;
  } catch {
    return false;
  }
}

function sanitizeOllamaBaseUrl(headerUrl) {
  if (!headerUrl) return DEFAULT_OLLAMA_URL;
  try {
    const u = new URL(headerUrl.trim());
    if (u.protocol !== 'http:' && u.protocol !== 'https:') return DEFAULT_OLLAMA_URL;
    return u.origin;
  } catch {
    return DEFAULT_OLLAMA_URL;
  }
}

// ---------------------------------------------------------------------------
// INTERNET SEARCH PROVIDERS (Real-time, no API key required)
// ---------------------------------------------------------------------------

async function searchDuckDuckGoInstant(query) {
  const results = [];
  try {
    const url = `https://api.duckduckgo.com/?q=${encodeURIComponent(query)}&format=json&no_html=1&skip_disambig=1`;
    const res = await fetch(url, {
      headers: { 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(5000)
    });
    if (!res.ok) return results;
    const data = await res.json();

    if (data.AbstractText) {
      results.push({
        title: data.Heading || query,
        url: data.AbstractURL || `https://duckduckgo.com/?q=${encodeURIComponent(query)}`,
        snippet: data.AbstractText.slice(0, 600),
        provider: data.AbstractSource || 'DuckDuckGo',
        date: ''
      });
    }
    if (data.Answer) {
      results.push({
        title: `Risposta rapida: ${query}`,
        url: `https://duckduckgo.com/?q=${encodeURIComponent(query)}`,
        snippet: String(data.Answer).slice(0, 400),
        provider: 'DuckDuckGo Answer',
        date: ''
      });
    }
    if (Array.isArray(data.RelatedTopics)) {
      for (const topic of data.RelatedTopics.slice(0, 3)) {
        if (topic && topic.Text && topic.FirstURL) {
          results.push({
            title: topic.Text.split(' - ')[0].slice(0, 90),
            url: topic.FirstURL,
            snippet: topic.Text.slice(0, 350),
            provider: 'DuckDuckGo',
            date: ''
          });
        }
      }
    }
  } catch (err) {
    console.warn('[WebSearch/DDG]', err.message);
  }
  return results;
}

async function searchWikipedia(query, lang = 'it', limit = 3) {
  const results = [];
  try {
    const searchUrl =
      `https://${lang}.wikipedia.org/w/api.php?action=query&list=search` +
      `&srsearch=${encodeURIComponent(query)}&format=json&srlimit=${limit}&utf8=1`;
    const res = await fetch(searchUrl, {
      headers: { 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(5000)
    });
    if (!res.ok) return results;
    const data = await res.json();
    const hits = data?.query?.search || [];
    if (hits.length === 0) return results;

    // Fetch clean intro extracts for top hits
    const titles = hits.map((h) => h.title).join('|');
    const extractUrl =
      `https://${lang}.wikipedia.org/w/api.php?action=query&prop=extracts&exintro=1&explaintext=1` +
      `&exchars=600&titles=${encodeURIComponent(titles)}&format=json&utf8=1`;
    const extRes = await fetch(extractUrl, {
      headers: { 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(5000)
    });
    const extPages = extRes.ok ? Object.values((await extRes.json())?.query?.pages || {}) : [];
    const extractMap = new Map(extPages.map((p) => [p.title, p.extract || '']));

    for (const hit of hits) {
      const extract = (extractMap.get(hit.title) || decodeHtmlEntities(hit.snippet || '')).trim();
      results.push({
        title: `${hit.title} (Wikipedia ${lang.toUpperCase()})`,
        url: `https://${lang}.wikipedia.org/wiki/${encodeURIComponent(hit.title.replace(/ /g, '_'))}`,
        snippet: extract.slice(0, 650),
        provider: `Wikipedia ${lang.toUpperCase()}`,
        date: hit.timestamp ? hit.timestamp.slice(0, 10) : ''
      });
    }
  } catch (err) {
    console.warn(`[WebSearch/Wiki-${lang}]`, err.message);
  }
  return results;
}

async function searchGoogleNewsRss(query, lang = 'it', limit = 5) {
  const results = [];
  try {
    const hl = lang === 'en' ? 'en-US' : 'it';
    const gl = lang === 'en' ? 'US' : 'IT';
    const ceid = lang === 'en' ? 'US:en' : 'IT:it';
    const url = `https://news.google.com/rss/search?q=${encodeURIComponent(query)}&hl=${hl}&gl=${gl}&ceid=${ceid}`;
    const res = await fetch(url, {
      headers: { 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(6000)
    });
    if (!res.ok) return results;
    const xml = await res.text();
    const itemRegex = /<item>([\s\S]*?)<\/item>/g;
    let match;
    while ((match = itemRegex.exec(xml)) !== null && results.length < limit) {
      const block = match[1];
      const title = decodeHtmlEntities((block.match(/<title>([\s\S]*?)<\/title>/) || [])[1] || '');
      const link = decodeHtmlEntities((block.match(/<link>([\s\S]*?)<\/link>/) || [])[1] || '');
      const pubDate = decodeHtmlEntities((block.match(/<pubDate>([\s\S]*?)<\/pubDate>/) || [])[1] || '');
      const source = decodeHtmlEntities((block.match(/<source[^>]*>([\s\S]*?)<\/source>/) || [])[1] || 'Google News');
      const desc = decodeHtmlEntities((block.match(/<description>([\s\S]*?)<\/description>/) || [])[1] || '');
      if (title && link) {
        results.push({
          title,
          url: link,
          snippet: desc && desc !== title ? desc.slice(0, 350) : `${title} — Fonte: ${source}`,
          provider: source,
          date: pubDate
        });
      }
    }
  } catch (err) {
    console.warn('[WebSearch/GoogleNews]', err.message);
  }
  return results;
}

async function searchBraveApi(query, apiKey, limit = 5) {
  const results = [];
  if (!apiKey) return results;
  try {
    const url = `https://api.search.brave.com/res/v1/web/search?q=${encodeURIComponent(query)}&count=${limit}`;
    const res = await fetch(url, {
      headers: {
        'Accept': 'application/json',
        'X-Subscription-Token': apiKey.trim(),
        'User-Agent': USER_AGENT
      },
      signal: AbortSignal.timeout(6000)
    });
    if (!res.ok) return results;
    const data = await res.json();
    for (const item of (data?.web?.results || []).slice(0, limit)) {
      results.push({
        title: item.title || item.url,
        url: item.url,
        snippet: decodeHtmlEntities(item.description || '').slice(0, 500),
        provider: 'Brave Search',
        date: item.age || ''
      });
    }
  } catch (err) {
    console.warn('[WebSearch/Brave]', err.message);
  }
  return results;
}

async function fetchPublicWebPage(targetUrl) {
  if (!isSafePublicUrl(targetUrl)) return null;
  try {
    const res = await fetch(targetUrl, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,text/plain;q=0.9,*/*;q=0.8'
      },
      redirect: 'follow',
      signal: AbortSignal.timeout(7000)
    });
    if (!res.ok) return null;
    const ctype = (res.headers.get('content-type') || '').toLowerCase();
    if (!ctype.includes('text/') && !ctype.includes('json') && !ctype.includes('xml')) return null;

    const raw = (await res.text()).slice(0, 120000);
    const titleMatch = raw.match(/<title[^>]*>([\s\S]*?)<\/title>/i);
    const title = titleMatch ? decodeHtmlEntities(titleMatch[1]) : targetUrl;

    const cleaned = raw
      .replace(/<script[\s\S]*?<\/script>/gi, ' ')
      .replace(/<style[\s\S]*?<\/style>/gi, ' ')
      .replace(/<noscript[\s\S]*?<\/noscript>/gi, ' ')
      .replace(/<svg[\s\S]*?<\/svg>/gi, ' ');
    const text = decodeHtmlEntities(cleaned).slice(0, 2200);

    if (!text) return null;
    return {
      title: `Pagina Web: ${title}`,
      url: targetUrl,
      snippet: text,
      provider: new URL(targetUrl).hostname,
      date: new Date().toISOString().slice(0, 10)
    };
  } catch (err) {
    console.warn(`[FetchURL] ${targetUrl}:`, err.message);
    return null;
  }
}

async function runAggregatedWebSearch({ query, lang = 'it', maxResults = 6, braveApiKey = '' }) {
  const cleanQuery = String(query || '').trim();
  if (!cleanQuery) return { query: '', timestamp: new Date().toISOString(), sources: [] };

  // Extract any URLs explicitly pasted by the user
  const urlMatches = cleanQuery.match(/https?:\/\/[^\s"'<>)]+/gi) || [];
  const searchQuery = cleanQuery.replace(/https?:\/\/[^\s"'<>)]+/gi, '').trim() || cleanQuery;

  const tasks = [];
  for (const u of urlMatches.slice(0, 2)) {
    tasks.push(fetchPublicWebPage(u).then((r) => (r ? [r] : [])));
  }

  if (braveApiKey) {
    tasks.push(searchBraveApi(searchQuery, braveApiKey, maxResults));
  }

  tasks.push(
    searchGoogleNewsRss(searchQuery, lang, 4),
    searchWikipedia(searchQuery, lang, 2),
    searchDuckDuckGoInstant(searchQuery)
  );

  // Add English Wikipedia as extra coverage if Italian query has technical/English terms
  if (lang === 'it') {
    tasks.push(searchWikipedia(searchQuery, 'en', 2));
  }

  const settled = await Promise.allSettled(tasks);
  const combined = [];
  const seenUrls = new Set();

  for (const entry of settled) {
    if (entry.status !== 'fulfilled' || !Array.isArray(entry.value)) continue;
    for (const item of entry.value) {
      if (!item || !item.snippet) continue;
      const key = item.url || item.title;
      if (seenUrls.has(key)) continue;
      seenUrls.add(key);
      combined.push(item);
      if (combined.length >= maxResults + urlMatches.length) break;
    }
  }

  return {
    query: cleanQuery,
    timestamp: new Date().toISOString(),
    sources: combined.slice(0, Math.max(maxResults, 8))
  };
}

async function buildProjectContextSnapshot() {
  const docsDir = path.join(__dirname, 'docs');
  const safeReadJson = (filename, fallback) => {
    try {
      return JSON.parse(fs.readFileSync(path.join(docsDir, filename), 'utf8'));
    } catch {
      return fallback;
    }
  };

  const items = safeReadJson('items.json', []);
  const mobs = safeReadJson('mobs.json', []);
  const skills = safeReadJson('skills.json', []);
  const netSpec = safeReadJson('NETWORK_SPEC.json', {});
  const worldZones = safeReadJson('world_zones.json', {});

  let roadmapDone = 0;
  let roadmapTodo = 0;
  let nextTasks = [];
  try {
    const rm = fs.readFileSync(path.join(docsDir, 'FEATURE_ROADMAP.md'), 'utf8');
    for (const line of rm.split('\n')) {
      const t = line.trim();
      if (t.startsWith('- [x]') || t.startsWith('- [X]')) roadmapDone++;
      else if (t.startsWith('- [ ]')) {
        roadmapTodo++;
        if (nextTasks.length < 5) nextTasks.push(t.replace(/^-\s*\[\s*\]\s*/, ''));
      }
    }
  } catch {
    // ignore
  }

  let featureCount = 0;
  try {
    const featDir = path.join(__dirname, 'game_server', 'src', 'features');
    featureCount = fs.readdirSync(featDir).filter(f => f.startsWith('feature_') && f.endsWith('.js')).length;
  } catch {
    // ignore
  }

  let gameServerHealth = { status: 'offline' };
  try {
    const r = await fetch('http://127.0.0.1:8080/health', { signal: AbortSignal.timeout(1200) });
    if (r.ok) gameServerHealth = await r.json();
  } catch {
    // game server not running right now
  }

  const zonesSummary = (worldZones.zones || []).map(
    z => `${z.name} [${z.sector}, Lv.${z.min_level}-${z.max_level}]`
  );
  const opcodesList = Object.entries(netSpec.opcodes || {}).map(([k, v]) => `${v}:${k}`);

  const summaryText = [
    '[CONTESTO PROGETTO LIVE: Echi di Aetheria / TeamAgent]',
    `- Stack: Backend autoritativo Node.js (WebSocket RFC 6455, 20 Hz) + Client Godot Engine 4 (GDScript) + Autonomous Multi-Agent Studio (Ollama).`,
    `- Stato Game Server (:8080): ${gameServerHealth.status}${gameServerHealth.players_online !== undefined ? ` (${gameServerHealth.players_online} player online, ${gameServerHealth.mobs_alive}/${gameServerHealth.mobs_total} mob vivi, ${gameServerHealth.monoliths_alive} monoliti)` : ''}.`,
    `- Cataloghi dati: ${items.length} oggetti (docs/items.json), ${mobs.length} entita bestiario (docs/mobs.json), ${skills.length} skill attive (docs/skills.json), ${featureCount} moduli dinamici server (game_server/src/features/).`,
    `- Roadmap: ${roadmapDone} task completati [x], ${roadmapTodo} aperti [ ].`,
    nextTasks.length ? `- Prossimi task aperti: ${nextTasks.join(' | ')}` : '',
    zonesSummary.length ? `- Zone Mappa 3D (5 Biomi): ${zonesSummary.join('; ')}.` : '',
    opcodesList.length ? `- Protocollo Rete (${opcodesList.length} opcode): ${opcodesList.join(', ')}.` : ''
  ].filter(Boolean).join('\n');

  return {
    summaryText,
    stats: {
      items: items.length,
      mobs: mobs.length,
      skills: skills.length,
      features: featureCount,
      roadmapDone,
      roadmapTodo,
      gameServerStatus: gameServerHealth.status
    }
  };
}

// ---------------------------------------------------------------------------
// HTTP SERVER & ROUTES
// ---------------------------------------------------------------------------

const server = http.createServer(async (req, res) => {
  const urlObj = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  const pathname = urlObj.pathname;

  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, X-Ollama-Url'
    });
    res.end();
    return;
  }

  // 1. Serve Gemini HTML Page
  if (req.method === 'GET' && (pathname === '/' || pathname === '/gemini_ollama.html')) {
    try {
      const html = fs.readFileSync(HTML_PATH, 'utf8');
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
      res.end(html);
    } catch (err) {
      res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end(`Impossibile leggere gemini_ollama.html: ${err.message}`);
    }
    return;
  }

  // 2. Health Check
  if (req.method === 'GET' && pathname === '/api/health') {
    const ollamaBase = sanitizeOllamaBaseUrl(req.headers['x-ollama-url']);
    let ollamaOnline = false;
    let modelCount = 0;
    try {
      const r = await fetch(`${ollamaBase}/api/tags`, { signal: AbortSignal.timeout(2500) });
      if (r.ok) {
        const d = await r.json();
        ollamaOnline = true;
        modelCount = Array.isArray(d.models) ? d.models.length : 0;
      }
    } catch {
      ollamaOnline = false;
    }
    sendJson(res, 200, {
      proxy: true,
      ollamaOnline,
      ollamaUrl: ollamaBase,
      modelCount,
      timestamp: new Date().toISOString()
    });
    return;
  }

  // 3. Proxy Ollama /api/tags (list models)
  if (req.method === 'GET' && pathname === '/api/ollama/tags') {
    const ollamaBase = sanitizeOllamaBaseUrl(req.headers['x-ollama-url']);
    try {
      const upstream = await fetch(`${ollamaBase}/api/tags`, { signal: AbortSignal.timeout(5000) });
      const data = await upstream.json();
      sendJson(res, upstream.status, data);
    } catch (err) {
      sendJson(res, 502, { error: `Ollama non raggiungibile su ${ollamaBase}: ${err.message}`, models: [] });
    }
    return;
  }

  // 3b. Proxy Ollama /api/show (model capabilities: vision, tools, thinking, context)
  if (req.method === 'POST' && pathname === '/api/ollama/show') {
    const ollamaBase = sanitizeOllamaBaseUrl(req.headers['x-ollama-url']);
    try {
      const bodyStr = await readBody(req, 64 * 1024);
      const upstream = await fetch(`${ollamaBase}/api/show`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: bodyStr,
        signal: AbortSignal.timeout(5000)
      });
      const data = await upstream.json();
      sendJson(res, upstream.status, {
        capabilities: Array.isArray(data.capabilities) ? data.capabilities : [],
        details: data.details || {},
        model_info: {
          context_length:
            data.model_info?.['gemma4.context_length'] ||
            data.model_info?.['gemma2.context_length'] ||
            data.model_info?.['llama.context_length'] ||
            data.model_info?.['qwen2.context_length'] ||
            null
        }
      });
    } catch (err) {
      sendJson(res, 502, { error: err.message, capabilities: [] });
    }
    return;
  }

  // 3c. Live Project Context Snapshot (Echi di Aetheria / TeamAgent)
  if (req.method === 'GET' && pathname === '/api/project-context') {
    try {
      const snapshot = await buildProjectContextSnapshot();
      sendJson(res, 200, snapshot);
    } catch (err) {
      sendJson(res, 500, { error: err.message, summaryText: '' });
    }
    return;
  }

  // 4. Proxy Ollama /api/chat (full streaming NDJSON)
  if (req.method === 'POST' && pathname === '/api/ollama/chat') {
    const ollamaBase = sanitizeOllamaBaseUrl(req.headers['x-ollama-url']);
    try {
      const bodyStr = await readBody(req);
      const controller = new AbortController();
      req.on('close', () => {
        if (!res.writableEnded) controller.abort();
      });

      const upstream = await fetch(`${ollamaBase}/api/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: bodyStr,
        signal: controller.signal
      });

      res.writeHead(upstream.status, {
        'Content-Type': upstream.headers.get('content-type') || 'application/x-ndjson',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-cache',
        'Connection': 'keep-alive'
      });

      if (!upstream.body) {
        res.end();
        return;
      }

      const reader = upstream.body.getReader();
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        if (!res.writableEnded) {
          res.write(Buffer.from(value));
        }
      }
      if (!res.writableEnded) res.end();
    } catch (err) {
      if (err.name === 'AbortError') {
        if (!res.writableEnded) res.end();
        return;
      }
      if (!res.headersSent) {
        sendJson(res, 502, { error: `Errore comunicazione Ollama (${ollamaBase}): ${err.message}` });
      } else if (!res.writableEnded) {
        res.end();
      }
    }
    return;
  }

  // 5. Real-time Internet Search Endpoint
  if (req.method === 'POST' && pathname === '/api/websearch') {
    try {
      const bodyStr = await readBody(req);
      const parsed = JSON.parse(bodyStr || '{}');
      const result = await runAggregatedWebSearch({
        query: parsed.query || '',
        lang: parsed.lang || 'it',
        maxResults: Math.min(10, Math.max(1, Number(parsed.maxResults || 6))),
        braveApiKey: parsed.braveApiKey || process.env.BRAVE_API_KEY || ''
      });
      sendJson(res, 200, result);
    } catch (err) {
      sendJson(res, 500, { error: err.message, sources: [] });
    }
    return;
  }

  sendJson(res, 404, { error: 'Not Found' });
});

server.listen(PORT, HOST, () => {
  console.log('\n==============================================================');
  console.log('  Gemini Local (Ollama + Internet Access + Persistent Context)');
  console.log('==============================================================');
  console.log(`  Web UI:     http://${HOST}:${PORT}`);
  console.log(`  Ollama API: ${DEFAULT_OLLAMA_URL}`);
  console.log('  Premi CTRL+C per arrestare il server.');
  console.log('==============================================================\n');
});
