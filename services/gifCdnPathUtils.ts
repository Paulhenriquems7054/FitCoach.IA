/** Helpers puros para caminhos GIF → URL CDN (sem import.meta). */

export function stripGifPathPrefix(cdnPath: string): string {
  if (cdnPath.startsWith('GIFS/')) return cdnPath.replace(/^GIFS\//i, '');
  if (cdnPath.startsWith('gifs/')) return cdnPath.replace(/^gifs\//i, '');
  return cdnPath;
}

export function buildGifCdnUrlFromLocalPath(
  normalizedLocalPath: string,
  cdnBaseUrl: string,
): string {
  let cdnPath = normalizedLocalPath.startsWith('/')
    ? normalizedLocalPath.slice(1)
    : normalizedLocalPath;
  cdnPath = stripGifPathPrefix(cdnPath);

  const pathSegments = cdnPath.split('/').filter((segment) => segment.length > 0);
  const encodedSegments = pathSegments.map((segment) => {
    try {
      return encodeURIComponent(decodeURIComponent(segment));
    } catch {
      return encodeURIComponent(segment);
    }
  });
  const base = cdnBaseUrl.replace(/\/+$/, '');
  return `${base}/${encodedSegments.join('/')}`;
}

/** URL para atributo `src` de <img> (codifica segmentos, preserva `/GIFS/`). */
export function toRenderableGifSrc(url: string): string {
  if (!url) return url;
  if (/^https?:\/\//i.test(url)) return url;
  const parts = url.split('/');
  return parts
    .map((segment) => {
      if (!segment) return '';
      try {
        return encodeURIComponent(decodeURIComponent(segment));
      } catch {
        return encodeURIComponent(segment);
      }
    })
    .join('/');
}