import { defineConfig, loadEnv, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';

const AVAILABLE_MODELS = [
  { id: 'gemini-3.8-flash', name: 'Gemini 3.8 Flash (Smart & Comprehensive)' },
  { id: 'gemini-3.5-flash', name: 'Gemini 3.5 Flash (Fast & Capable)' },
  { id: 'gemini-3.5-flash-lite', name: 'Gemini 3.5 Flash Lite (Ultra Fast)' },
  { id: 'gemini-2.5-pro', name: 'Gemini 2.5 Pro (Deep Reasoning)' },
];

function geminiDevApiPlugin(env: Record<string, string>): Plugin {
  return {
    name: 'gemini-dev-api',
    configureServer(server) {
      server.middlewares.use('/api/gemini', async (req, res, next) => {
        const defaultModel = env.GEMINI_MODEL || 'gemini-3.8-flash';
        if (req.method === 'GET') {
          const configured = Boolean(
            env.GEMINI_API_KEY && !env.GEMINI_API_KEY.startsWith('your-'),
          );
          res.setHeader('Content-Type', 'application/json');
          res.end(
            JSON.stringify({
              configured,
              model: defaultModel,
              availableModels: AVAILABLE_MODELS,
            }),
          );
          return;
        }

        if (req.method !== 'POST') {
          next();
          return;
        }

        const apiKey = env.GEMINI_API_KEY;
        if (!apiKey || apiKey.startsWith('your-')) {
          res.statusCode = 503;
          res.setHeader('Content-Type', 'application/json');
          res.end(
            JSON.stringify({
              error:
                'GEMINI_API_KEY is not configured in .env.local. Add it on the server side (without VITE_ prefix) and restart Vite.',
            }),
          );
          return;
        }

        try {
          const chunks: Buffer[] = [];
          for await (const chunk of req) {
            chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
          }
          const body = JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
          const prompt = typeof body.prompt === 'string' ? body.prompt.trim() : '';
          const context = typeof body.context === 'string' ? body.context.trim() : '';
          const selectedModel =
            typeof body.model === 'string' && body.model.trim()
              ? body.model.trim()
              : defaultModel;
          const isSearchMode = Boolean(body.searchMode);

          if (!prompt) {
            res.statusCode = 400;
            res.setHeader('Content-Type', 'application/json');
            res.end(JSON.stringify({ error: 'Prompt is required.' }));
            return;
          }

          const systemInstruction = isSearchMode
            ? 'You are an expert UGC NET Paper 1 and English Literature search & answer engine. ' +
              'When the user searches for any syllabus topic, author, literary work, theory, or exam question, provide a well-structured, authoritative answer with: ' +
              '1. Quick Summary & Definition, 2. Key Concepts & Chronology, 3. UGC NET Exam Importance & Frequent PYQ angles, 4. 2-3 Practice MCQs with answers.'
            : 'You are an accurate, concise study assistant for UGC NET Paper 1 and Paper 2 (English Literature). ' +
              'Be honest when something is uncertain, avoid inventing official NTA syllabus rules or past exam dates, and explain literary concepts clearly.';

          const userText = context
            ? `Context:\n${context}\n\nUser Search/Query:\n${prompt}`
            : prompt;

          const candidateModels = [
            selectedModel,
            'gemini-3.5-flash',
            'gemini-3.5-flash-lite',
          ].filter((m, i, arr) => arr.indexOf(m) === i);

          let lastError = 'Gemini API request failed.';
          let actualModelUsed = selectedModel;
          let generatedText = '';

          for (const modelToTry of candidateModels) {
            try {
              const upstream = await fetch(
                `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(modelToTry)}:generateContent?key=${encodeURIComponent(apiKey)}`,
                {
                  method: 'POST',
                  headers: { 'Content-Type': 'application/json' },
                  body: JSON.stringify({
                    system_instruction: { parts: [{ text: systemInstruction }] },
                    contents: [{ role: 'user', parts: [{ text: userText }] }],
                    generationConfig: {
                      temperature: isSearchMode ? 0.3 : 0.4,
                      maxOutputTokens: 2048,
                    },
                  }),
                },
              );

              const data = (await upstream.json()) as {
                candidates?: Array<{
                  content?: { parts?: Array<{ text?: string }> };
                }>;
                error?: { message?: string; code?: number };
              };

              if (upstream.ok && data.candidates?.[0]?.content?.parts?.length) {
                generatedText = data.candidates[0].content.parts
                  .map((p) => p.text ?? '')
                  .join('')
                  .trim();
                actualModelUsed = modelToTry;
                break;
              }

              lastError =
                data.error?.message || `HTTP ${upstream.status} from ${modelToTry}`;
              if (upstream.status !== 503 && upstream.status !== 404) {
                break;
              }
            } catch (networkErr) {
              lastError = networkErr instanceof Error ? networkErr.message : 'Network error';
            }
          }

          if (!generatedText) {
            res.statusCode = 503;
            res.setHeader('Content-Type', 'application/json');
            res.end(JSON.stringify({ error: lastError }));
            return;
          }

          res.setHeader('Content-Type', 'application/json');
          res.end(JSON.stringify({ text: generatedText, model: actualModelUsed }));
        } catch (err) {
          res.statusCode = 500;
          res.setHeader('Content-Type', 'application/json');
          res.end(
            JSON.stringify({
              error: err instanceof Error ? err.message : 'Unexpected server error.',
            }),
          );
        }
      });
    },
  };
}

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');
  return {
    plugins: [react(), geminiDevApiPlugin(env)],
    server: {
      port: 5173,
      strictPort: false,
    },
  };
});
