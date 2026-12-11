import { redactGeminiSecrets, maskCredentialHint } from '../../utils/byokRedact';

describe('byokRedact', () => {
  it('redige padrões de chave Gemini em strings', () => {
    const raw = 'erro AIzaSyAbcdefghijklmnopqrstuvwxyz123456';
    expect(redactGeminiSecrets(raw)).not.toContain('AIzaSyAbc');
    expect(redactGeminiSecrets(raw)).toContain('[REDACTED_API_KEY]');
  });

  it('mascara hint sem expor chave completa', () => {
    expect(maskCredentialHint('…X7F9')).toBe('Chave Gemini ••••X7F9');
    expect(maskCredentialHint(null)).toBe('Não configurada');
  });
});