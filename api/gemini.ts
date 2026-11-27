interface ApiRequest {
  method?: string;
  body?: { prompt?: unknown; context?: unknown } | string;
}

interface ApiResponse {
  status: (code: number) => ApiResponse;
  json: (payload: unknown) => void;
}

export default async function handler(req: ApiRequest, res: ApiResponse) {
  const model = process.env.GEMINI_MODEL || 'gemini-2.5-flash';
  const apiKey = process.env.GEMINI_API_KEY;

  if (req.method === 'GET') {
    const configured = Boolean(apiKey && !apiKey.startsWith('your-'));
    return res.status(200).json({ configured, model });
  }

  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  if (!apiKey || apiKey.startsWith('your-')) {
    return res.status(503).json({
      error: 'GEMINI_API_KEY is not configured in server environment variables.',
    });
  }

  try {
    const parsed =
      typeof req.body === 'string' ? JSON.parse(req.body || '{}') : req.body ?? {};
    const prompt = typeof parsed.prompt === 'string' ? parsed.prompt.trim() : '';
    const context = typeof parsed.context === 'string' ? parsed.context.trim() : '';

    if (!prompt) {
      return res.status(400).json({ error: 'Prompt is required.' });
    }

    const systemInstruction =
      'You are an accurate, concise study assistant for UGC NET Paper 1 and Paper 2 (English Literature). ' +
      'Be honest when something is uncertain, avoid inventing official NTA syllabus rules or past exam dates, and explain literary concepts clearly.';

    const userText = context ? `Context:\n${context}\n\nQuestion:\n${prompt}` : prompt;

    const upstream = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(apiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts: [{ text: userText }] }],
          generationConfig: { temperature: 0.4, maxOutputTokens: 1024 },
        }),
      },
    );

    const data = (await upstream.json()) as {
      candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
      error?: { message?: string };
    };

    if (!upstream.ok) {
      return res
        .status(upstream.status)
        .json({ error: data.error?.message || 'Gemini API request failed.' });
    }

    const text =
      data.candidates?.[0]?.content?.parts
        ?.map((p) => p.text ?? '')
        .join('')
        .trim() || 'No response generated.';

    return res.status(200).json({ text, model });
  } catch (err) {
    return res.status(500).json({
      error: err instanceof Error ? err.message : 'Unexpected server error.',
    });
  }
}
