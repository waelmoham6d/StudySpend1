import http from 'node:http';
import { categoryNames, maxTransactions, parseTransactionBatch } from './transaction_batch.js';

const PORT = Number(process.env.PORT || 8787);
const MODEL = process.env.GEMINI_MODEL || 'gemini-2.5-flash';
const API_KEY = process.env.GEMINI_API_KEY;
const MAX_BODY = 12 * 1024 * 1024;

const categories = 'food, transport, shopping, bills, health, education, entertainment, rent, salary, freelance, gift, other';

function send(res, status, body) {
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'access-control-allow-origin': process.env.ALLOWED_ORIGIN || '*',
    'access-control-allow-methods': 'POST, OPTIONS, GET',
    'access-control-allow-headers': 'content-type',
    'x-content-type-options': 'nosniff',
  });
  res.end(JSON.stringify(body));
}

async function readJson(req) {
  let size = 0;
  const chunks = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_BODY) throw Object.assign(new Error('Request is too large.'), { status: 413 });
    chunks.push(chunk);
  }
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8')); }
  catch { throw Object.assign(new Error('Request body must be valid JSON.'), { status: 400 }); }
}

function extractJson(text) {
  const cleaned = text.trim().replace(/^```(?:json)?\s*/i, '').replace(/\s*```$/, '');
  const value = JSON.parse(cleaned);
  const amount = Number(value.amount);
  if (!Number.isFinite(amount) || amount <= 0) throw new Error('The model could not find a valid transaction amount.');
  const category = String(value.category || 'other').toLowerCase();
  if (!categories.split(', ').includes(category)) value.category = 'other';
  if (!['expense', 'income'].includes(value.type)) throw new Error('The model did not return a valid transaction type.');
  value.date = /^\d{4}-\d{2}-\d{2}$/.test(value.date || '') ? value.date : new Date().toISOString().slice(0, 10);
  value.description = String(value.description || '').slice(0, 180);
  return value;
}

function requestedCurrentDate(body) {
  const value = String(body.current_date || '');
  return /^\d{4}-\d{2}-\d{2}$/.test(value) ? value : new Date().toISOString().slice(0, 10);
}

async function generate(parts, { json = true } = {}) {
  if (!API_KEY) throw Object.assign(new Error('Server is missing GEMINI_API_KEY.'), { status: 503 });
  const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-goog-api-key': API_KEY },
    body: JSON.stringify({
      contents: [{ role: 'user', parts }],
      generationConfig: { temperature: 0.1, ...(json ? { responseMimeType: 'application/json' } : {}) },
    }),
    signal: AbortSignal.timeout(45000),
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message = payload?.error?.message || `Gemini request failed (${response.status}).`;
    const status = response.status === 429 ? 429 : response.status >= 500 ? 502 : 400;
    throw Object.assign(new Error(message), { status });
  }
  const text = payload?.candidates?.[0]?.content?.parts?.map((part) => part.text || '').join('').trim();
  if (!text) throw Object.assign(new Error('Gemini returned an empty response.'), { status: 502 });
  return text;
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') return send(res, 204, {});
  if (req.method === 'GET' && req.url === '/health') return send(res, 200, { ok: true, model: MODEL });
  if (req.method !== 'POST') return send(res, 404, { error: 'Route not found.' });
  try {
    const body = await readJson(req);
    if (req.url === '/api/extract-batch') {
      const text = typeof body?.text === 'string' ? body.text.trim() : '';
      if (!text || text.length > 3000) return send(res, 400, { error: 'Provide transaction text (up to 3000 characters).' });
      const today = requestedCurrentDate(body);
      const prompt = `Extract every distinct personal finance transaction explicitly described in the user's text. Understand Egyptian Arabic and English, and use EGP. Current date: ${today}. Resolve relative dates individually. Return JSON {"transactions":[{"amount":150,"type":"expense","category":"transport","date":"YYYY-MM-DD","description":"short text"}]}. Use type expense or income and category from ${categoryNames}, compatible with the type. Keep separate purchases or income entries separate even when they share a date or type. A stated total of the listed items is not another transaction. Do not add amounts, invent entries, or guess missing amounts. If an entry has no clear amount return {"error":"missing_amount"}. If there are more than ${maxTransactions} entries return {"error":"too_many"}. Text: ${text}`;
      const raw = await generate([{ text: prompt }]);
      const transactions = parseTransactionBatch(raw, today);
      return send(res, 200, { transactions });
    }
    if (req.url === '/api/extract') {
      const text = String(body.text || '').trim();
      if (!text || text.length > 3000) return send(res, 400, { error: 'Provide transaction text (up to 3000 characters).' });
      const prompt = `Extract ONE personal finance transaction from the user's text. Current date: ${requestedCurrentDate(body)}. Understand Egyptian Arabic and EGP. Return only JSON with keys: amount (number in major currency units), type (expense or income), category (one of ${categories}), date (YYYY-MM-DD), description (short text). For relative dates use current date. Never invent a missing amount; if no amount is present, return {"error":"missing_amount"}. Text: ${text}`;
      const raw = await generate([{ text: prompt }]);
      let transaction;
      try { transaction = extractJson(raw); }
      catch (error) { if (raw.includes('missing_amount')) return send(res, 422, { error: 'No transaction amount was found.' }); throw error; }
      return send(res, 200, { transaction });
    }
    if (req.url === '/api/extract-receipt') {
      const image = String(body.image_base64 || '').replace(/^data:[^,]+,/, '');
      const mime = String(body.mime_type || 'image/jpeg');
      if (!['image/jpeg', 'image/png', 'image/webp'].includes(mime) || !image || image.length > 10 * 1024 * 1024) {
        return send(res, 400, { error: 'Provide a JPEG, PNG, or WebP receipt image up to 7 MB.' });
      }
      const prompt = `Read this receipt and extract one transaction. Current date: ${requestedCurrentDate(body)}. Use the final amount paid, not subtotal. Return only JSON with keys: amount (major currency units), type (expense or income), category (one of ${categories}), date (YYYY-MM-DD), description (merchant or short purchase description). Do not guess a missing total; use {"error":"missing_amount"}.`;
      const raw = await generate([{ text: prompt }, { inline_data: { mime_type: mime, data: image } }]);
      let transaction;
      try { transaction = extractJson(raw); }
      catch (error) { if (raw.includes('missing_amount')) return send(res, 422, { error: 'No receipt total was found.' }); throw error; }
      return send(res, 200, { transaction });
    }
    if (req.url === '/api/explain') {
      const summary = JSON.stringify(body.summary || {}).slice(0, 5000);
      const prompt = `Explain these already-calculated personal finance statistics in at most 3 short, useful sentences. Use Egyptian Arabic if the data contains locale ar, otherwise English. Do not recalculate, alter, or invent any values. Statistics: ${summary}`;
      return send(res, 200, { explanation: await generate([{ text: prompt }], { json: false }) });
    }
    return send(res, 404, { error: 'Route not found.' });
  } catch (error) {
    console.error(error.message);
    return send(res, error.status || 502, { error: error.message || 'AI request failed.' });
  }
});

server.listen(PORT, process.env.HOST || '0.0.0.0', () => console.log(`SmartSpend AI proxy listening on ${PORT} (${MODEL})`));
