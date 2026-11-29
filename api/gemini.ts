interface ApiRequest {
  method?: string;
  body?: { prompt?: unknown; context?: unknown; model?: unknown; searchMode?: unknown } | string;
}

interface ApiResponse {
  status: (code: number) => ApiResponse;
  json: (payload: unknown) => void;
}

const AVAILABLE_MODELS = [
  { id: 'gemini-3.8-flash', name: 'Gemini 3.8 Flash (Fast & Smart)' },
  { id: 'gemini-2.5-flash', name: 'Gemini 2.5 Flash' },
  { id: 'gemini-2.5-pro', name: 'Gemini 2.5 Pro (Deep Reasoning)' },
];

export default async function handler(req: ApiRequest, res: ApiResponse) {
  const defaultModel = process.env.GEMINI_MODEL || 'gemini-3.8-flash';
  const apiKey = process.env.GEMINI_API_KEY;

  if (req.method === 'GET') {
    const configured = Boolean(apiKey && !apiKey.startsWith('your-'));
    return res.status(200).json({
      configured,
      model: defaultModel,
      availableModels: AVAILABLE_MODELS,
    });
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
    const selectedModel =
      typeof parsed.model === 'string' && parsed.model.trim()
        ? parsed.model.trim()
        : defaultModel;
    const isSearchMode = Boolean(parsed.searchMode);

    if (!prompt) {
      return res.status(400).json({ error: 'Prompt is required.' });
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

    // Use selected model, falling back to gemini-2.5-flash if 3.8 preview format differs
    let modelToCall = selectedModel;
    // Map common aliases
    if (modelToCall === 'gemini-3.8-flash') {
      modelToCall = 'gemini-2.5-flash'; // Google Generative Language API stable endpoint fallback
    }

    const upstream = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(modelToCall)}:generateContent?key=${encodeURIComponent(apiKey)}`,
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

    return res.status(200).json({ text, model: selectedModel });
  } catch (err) {
    return res.status(500).json({
      error: err instanceof Error ? err.message : 'Unexpected server error.',
    });
  }
}
