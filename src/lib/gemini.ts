export interface GeminiStatus {
  configured: boolean;
  model: string;
}

export interface GeminiResponse {
  text: string;
  model: string;
}

export async function checkGeminiStatus(): Promise<GeminiStatus> {
  try {
    const res = await fetch('/api/gemini', { method: 'GET' });
    if (!res.ok) return { configured: false, model: 'gemini-2.5-flash' };
    return (await res.json()) as GeminiStatus;
  } catch {
    return { configured: false, model: 'gemini-2.5-flash' };
  }
}

export async function askGemini(
  prompt: string,
  context?: string,
): Promise<GeminiResponse> {
  const res = await fetch('/api/gemini', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ prompt, context }),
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
    model: data.model || 'gemini-2.5-flash',
  };
}
