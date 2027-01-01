# DeepL translation proxy

MyReader never ships a DeepL API key. The Translate action in the reader calls
a small HTTPS endpoint that you control. That endpoint adds your DeepL key.

## Cloudflare Worker steps

1. Create a free Cloudflare account and open **Workers & Pages**.
2. Create a new Worker.
3. Paste the code from `server/deepl_proxy.js` and deploy it.
4. In the Worker **Settings > Variables and Secrets**, add a **Secret** named
   `DEEPL_AUTH_KEY` with your DeepL API key. Get the key from
   <https://www.deepl.com/your-account>.
5. Free DeepL keys use `https://api-free.deepl.com/v2/translate`. For DeepL Pro,
   add a plain variable `DEEPL_API_URL` with `https://api.deepl.com/v2/translate`.
6. Copy the Worker URL, for example `https://myreader-deepl.example.workers.dev`.
7. In MyReader open **Settings > DeepL translation proxy** and paste that URL.

## Request format

The app sends:

```json
{ "text": "selected words", "target_lang": "EN" }
```

The Worker forwards the text to DeepL and returns DeepL's JSON answer, for
example `{"translations":[{"text":"..."}]}`. The app shows the translated text.

## Notes

- The Worker is public. Anyone with its URL can use your DeepL quota. Add rate
  limits or an allow-list in Cloudflare if you need it.
- This proxy translates to English (`EN`) by default. Change `target_lang` in
  `lib/features/reader/data/deepl_service.dart` or add a target picker in a
  future release.
- Never place the DeepL key in the app, in `pubspec.yaml` or in the repository.
