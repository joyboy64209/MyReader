// Example Cloudflare Worker that keeps the DeepL API key off the phone.
// Deploy steps are in docs/DEEPL_PROXY.md. Replace ALLOWED_ORIGIN if you
// want to limit callers; the app sends no cookies or user data beyond text.
//
// Required Worker secret: DEEPL_AUTH_KEY (DeepL API key, Free or Pro).
// Optional Worker variable: DEEPL_API_URL (default: https://api-free.deepl.com/v2/translate).

export default {
  async fetch(request, env) {
    if (request.method !== 'POST') {
      return new Response('Method not allowed', { status: 405 });
    }
    let body;
    try {
      body = await request.json();
    } catch (error) {
      return new Response('Invalid JSON', { status: 400 });
    }
    const text = typeof body.text === 'string' ? body.text.trim() : '';
    const targetLang = typeof body.target_lang === 'string' ? body.target_lang : 'EN';
    if (!text) return new Response('Missing text', { status: 400 });
    const endpoint = env.DEEPL_API_URL || 'https://api-free.deepl.com/v2/translate';
    const upstream = await fetch(endpoint, {
      method: 'POST',
      headers: {
        Authorization: `DeepL-Auth-Key ${env.DEEPL_AUTH_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ text: [text], target_lang: targetLang }),
    });
    const answer = await upstream.text();
    return new Response(answer, {
      status: upstream.status,
      headers: { 'Content-Type': 'application/json' },
    });
  },
};
