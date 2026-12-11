/** Arquivo ainda não materializado pelo Git LFS (só o ponteiro de ~130 bytes). */
export function isGitLfsPointerContent(data: string | Uint8Array): boolean {
  const head =
    typeof data === 'string'
      ? data.slice(0, 80)
      : new TextDecoder().decode(data.slice(0, 80));
  return head.startsWith('version https://git-lfs.github.com/spec/v1');
}