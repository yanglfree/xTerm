export class PathResolver {
  static normalize(inputPath: string, cwd: string = '/workspace'): string {
    let resolved: string = inputPath.trim();
    if (resolved.length === 0) {
      return cwd;
    }

    if (resolved === '~' || resolved.startsWith('~/')) {
      resolved = '/workspace' + resolved.substring(1);
    } else if (!resolved.startsWith('/')) {
      resolved = `${cwd}/${resolved}`;
    }

    const segments: string[] = resolved.split('/');
    const stack: string[] = [];

    for (let i = 0; i < segments.length; i++) {
      const segment: string = segments[i];
      if (segment.length === 0 || segment === '.') {
        continue;
      }
      if (segment === '..') {
        if (stack.length > 0) {
          stack.pop();
        }
      } else {
        stack.push(segment);
      }
    }

    const normalized: string = '/' + stack.join('/');
    if (!normalized.startsWith('/workspace')) {
      return '/workspace';
    }
    return normalized;
  }

  static basename(path: string): string {
    const segments: string[] = path.split('/').filter((s: string) => s.length > 0);
    if (segments.length === 0) {
      return 'workspace';
    }
    return segments[segments.length - 1];
  }

  static abbreviate(path: string): string {
    if (path === '/workspace') {
      return '~';
    }
    if (path.startsWith('/workspace/')) {
      return '~/' + path.substring('/workspace/'.length);
    }
    return path;
  }
}
