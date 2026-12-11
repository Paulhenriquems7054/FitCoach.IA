import { describe, expect, it } from '@jest/globals';
import { buildGifCdnUrlFromLocalPath, toRenderableGifSrc } from '../gifCdnPathUtils';

describe('buildGifCdnUrlFromLocalPath', () => {
  const cdn = 'https://cdn.example.com';

  it('remove prefixo GIFS/', () => {
    const url = buildGifCdnUrlFromLocalPath('/GIFS/Abdomen/test.gif', cdn);
    expect(url).toBe('https://cdn.example.com/Abdomen/test.gif');
  });

  it('remove prefixo gifs/ minúsculo', () => {
    const url = buildGifCdnUrlFromLocalPath('/gifs/peito/supino.gif', cdn);
    expect(url).toBe('https://cdn.example.com/peito/supino.gif');
  });

  it('toRenderableGifSrc codifica nomes de arquivo', () => {
    const src = toRenderableGifSrc('/GIFS/Abdomen/Abdominais Oblíquos.gif');
    expect(src).toBe('/GIFS/Abdomen/Abdominais%20Obl%C3%ADquos.gif');
  });

  it('codifica espaços e acentos por segmento', () => {
    const url = buildGifCdnUrlFromLocalPath(
      '/GIFS/Abdomen/Abdominais Oblíquos.gif',
      cdn,
    );
    expect(url).toBe(
      'https://cdn.example.com/Abdomen/Abdominais%20Obl%C3%ADquos.gif',
    );
  });
});