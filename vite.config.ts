import { defineConfig, loadEnv, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';

function geminiDevApiPlugin(env: Record<string, string>): Plugin {
  return {
    name: 'gemini-dev-api',
    configureServer(server) {
      server.middlewares.use('/api/gemini', async (req, res, next) => {
        if (req.method === 'GET') {
          const configured = Boolean(
            env.GEMINI_API_KEY && !env.GEMINI_API_KEY.startsWith('your-'),
          );
          res.setHeader('Content-Type', 'application/json');
          res.end(
            JSON.stringify({
              configured,
              model: env.GEMINI_MODEL || 'gemini-2.5-flash',
            }),
          );
          return;
        }

        if (req.method !== 'POST') {
          next();
          return;
        }

        const apiKey = env.GEMINI_API_KEY;
        const model = env.GEMINI_MODEL || 'gemini-2.5-flash';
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

          if (!prompt) {
            res.statusCode = 400;
            res.setHeader('Content-Type', 'application/json');
            res.end(JSON.stringify({ error: 'Prompt is required.' }));
            return;
          }

          const systemInstruction =
            'You are an accurate, concise study assistant for UGC NET Paper 1 and Paper 2 (English Literature). ' +
            'Be honest when something is uncertain, avoid inventing official NTA syllabus rules or past exam dates, and explain literary concepts clearly.';

          const userText = context
            ? `Context:\n${context}\n\nQuestion:\n${prompt}`
            : prompt;

          const upstream = await fetch(
            `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(apiKey)}`,
            {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({
                system_instruction: { parts: [{ text: systemInstruction }] },
                contents: [{ role: 'user', parts: [{ text: userText }] }],
                generationConfig: {
                  temperature: 0.4,
                  maxOutputTokens: 1024,
                },
              }),
            },
          );

          const data = (await upstream.json()) as {
            candidates?: Array<{
              content?: { parts?: Array<{ text?: string }> };
            }>;
            error?: { message?: string };
          };

          if (!upstream.ok) {
            res.statusCode = upstream.status;
            res.setHeader('Content-Type', 'application/json');
            res.end(
              JSON.stringify({
                error: data.error?.message || 'Gemini API request failed.',
              }),
            );
            return;
          }

          const text =
            data.candidates?.[0]?.content?.parts
              ?.map((p) => p.text ?? '')
              .join('')
              .trim() || 'No response generated.';

          res.setHeader('Content-Type', 'application/json');
          res.end(JSON.stringify({ text, model }));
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
