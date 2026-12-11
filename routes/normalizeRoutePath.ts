export function normalizeRoutePath(path: string): string {
  if (!path || path === '' || path === '#') {
    return '/';
  }
  const withoutHash = path.startsWith('#') ? path.slice(1) : path;
  const withoutQuery = withoutHash.split('?')[0];
  if (!withoutQuery || withoutQuery === '/') {
    return '/';
  }
  return withoutQuery.startsWith('/') ? withoutQuery : `/${withoutQuery}`;
}