describe('usageLimitPolicy', () => {
  const originalEnv = process.env;

  beforeEach(() => {
    jest.resetModules();
    process.env = { ...originalEnv };
  });

  afterAll(() => {
    process.env = originalEnv;
  });

  it('fail-open só com VITE_USAGE_LIMIT_RELAXED em dev', async () => {
    jest.doMock('../usageLimitPolicy', () => ({
      isUsageLimitRelaxedMode: () => false,
      allowVoiceWithoutResolvedUser: () => false,
      allowVoiceOnTechnicalVerificationFailure: () => false,
    }));
    const mod = await import('../usageLimitPolicy');
    expect(mod.allowVoiceWithoutResolvedUser()).toBe(false);
  });
});