export interface ModelOption {
  id: string;
  name: string;
}

export interface GeminiStatus {
  configured: boolean;
  model: string;
  availableModels?: ModelOption[];
}

export interface GeminiResponse {
  text: string;
  model: string;
}

export async function checkGeminiStatus(): Promise<GeminiStatus> {
  try {
    const res = await fetch('/api/gemini', { method: 'GET' });
    if (!res.ok) {
      return {
        configured: false,
        model: 'gemini-3.8-flash',
        availableModels: [
          { id: 'gemini-3.8-flash', name: 'Gemini 3.8 Flash (Fast & Smart)' },
          { id: 'gemini-2.5-flash', name: 'Gemini 2.5 Flash' },
          { id: 'gemini-2.5-pro', name: 'Gemini 2.5 Pro (Deep Reasoning)' },
        ],
      };
    }
    return (await res.json()) as GeminiStatus;
  } catch {
    return {
      configured: false,
      model: 'gemini-3.8-flash',
      availableModels: [
        { id: 'gemini-3.8-flash', name: 'Gemini 3.8 Flash (Fast & Smart)' },
        { id: 'gemini-2.5-flash', name: 'Gemini 2.5 Flash' },
      ],
    };
  }
}

export async function askGemini(
  prompt: string,
  context?: string,
  model?: string,
  searchMode?: boolean,
): Promise<GeminiResponse> {
  const res = await fetch('/api/gemini', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ prompt, context, model, searchMode }),
  });

  const data = (await res.json()) as {
    text?: string;
    model?: string;
    error?: string;
  };

  if (!res.ok) {
    throw new Error(data.error || 'Failed to get response from Gemini API.');
  }

  return {
    text: data.text || '',
    model: data.model || model || 'gemini-3.8-flash',
  };
}
