import { AI_PROXY_MAX_CONCURRENT_PER_USER, AI_PROXY_RATE_LIMITS_PER_MINUTE } from '../aiProxyRateLimits';

describe('aiProxyRateLimits', () => {
  it('define limites por operação e teto global', () => {
    expect(AI_PROXY_RATE_LIMITS_PER_MINUTE.text).toBe(60);
    expect(AI_PROXY_RATE_LIMITS_PER_MINUTE.grounded).toBe(15);
    expect(AI_PROXY_RATE_LIMITS_PER_MINUTE.__global__).toBe(120);
    expect(AI_PROXY_MAX_CONCURRENT_PER_USER).toBe(3);
  });
});