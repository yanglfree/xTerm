import fs from '@ohos.file.fs';
import { DEFAULT_DIRECTORIES, WORKSPACE_ROOT } from '../constants/AppConstants';
import { AppFileSystem, FileEntry, FileStat } from '../models/FileModels';
import { AppContext } from '../utils/AppContext';
import { Logger } from '../utils/Logger';
import { PathResolver } from '../utils/PathResolver';

export class AppFileSystemRepository implements AppFileSystem {
  private readonly sandboxRoot: string;

  constructor() {
    this.sandboxRoot = AppContext.getContext().filesDir;
  }

  async initialize(): Promise<void> {
    await this.ensureDirectory(WORKSPACE_ROOT);
    for (let index = 0; index < DEFAULT_DIRECTORIES.length; index++) {
      await this.ensureDirectory(DEFAULT_DIRECTORIES[index]);
    }
    await this.ensureDefaultFiles();
  }

  async readText(path: string): Promise<string> {
    try {
      return await fs.readText(this.toRealPath(path));
    } catch (err) {
      Logger.error(`readText failed for ${path}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  async writeText(path: string, content: string): Promise<void> {
    const realPath: string = this.toRealPath(path);
    await this.ensureDirectory(this.parentPath(this.normalize(path)));
    try {
      const file: fs.File = await fs.open(realPath, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      try {
        await fs.write(file.fd, content);
      } finally {
        await fs.close(file);
      }
    } catch (err) {
      Logger.error(`writeText failed for ${path}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  async list(path: string): Promise<FileEntry[]> {
    const normalized: string = this.normalize(path);
    try {
      const names: string[] = await fs.listFile(this.toRealPath(normalized));
      const entries: FileEntry[] = [];
      for (let index = 0; index < names.length; index++) {
        const childPath: string = `${normalized === '/' ? '' : normalized}/${names[index]}`;
        const statValue: FileStat = await this.stat(childPath);
        entries.push({
          name: names[index],
          path: childPath,
          isDirectory: statValue.isDirectory,
          size: statValue.size,
          updatedAt: statValue.updatedAt
        });
      }
      return entries.sort((left: FileEntry, right: FileEntry) => {
        if (left.isDirectory !== right.isDirectory) {
          return left.isDirectory ? -1 : 1;
        }
        return left.name.localeCompare(right.name);
      });
    } catch (err) {
      Logger.error(`list failed for ${path}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  async exists(path: string): Promise<boolean> {
    try {
      return fs.accessSync(this.toRealPath(path));
    } catch (err) {
      return false;
    }
  }

  async mkdir(path: string): Promise<void> {
    await this.ensureDirectory(path);
  }

  async remove(path: string, recursive: boolean = false): Promise<void> {
    const normalized: string = this.normalize(path);
    if (normalized === WORKSPACE_ROOT) {
      throw new Error('Refuse to remove workspace root');
    }
    try {
      const statValue: FileStat = await this.stat(normalized);
      if (!statValue.isDirectory) {
        await fs.unlink(this.toRealPath(normalized));
        return;
      }
      if (recursive) {
        const children: FileEntry[] = await this.list(normalized);
        for (let index = 0; index < children.length; index++) {
          await this.remove(children[index].path, true);
        }
      }
      await fs.rmdir(this.toRealPath(normalized));
    } catch (err) {
      Logger.error(`remove failed for ${path}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  async copy(src: string, dest: string): Promise<void> {
    try {
      const srcStat: FileStat = await this.stat(src);
      if (srcStat.isDirectory) {
        await fs.copyDir(this.toRealPath(src), this.toRealPath(dest), 1);
      } else {
        await fs.copyFile(this.toRealPath(src), this.toRealPath(dest));
      }
    } catch (err) {
      Logger.error(`copy failed from ${src} to ${dest}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  async move(src: string, dest: string): Promise<void> {
    try {
      const srcStat: FileStat = await this.stat(src);
      if (srcStat.isDirectory) {
        await fs.moveDir(this.toRealPath(src), this.toRealPath(dest), 1);
      } else {
        await fs.moveFile(this.toRealPath(src), this.toRealPath(dest), 1);
      }
    } catch (err) {
      Logger.error(`move failed from ${src} to ${dest}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  async stat(path: string): Promise<FileStat> {
    const normalized: string = this.normalize(path);
    try {
      const statObj: fs.Stat = await fs.stat(this.toRealPath(normalized));
      return {
        path: normalized,
        isDirectory: statObj.isDirectory(),
        size: statObj.size,
        updatedAt: statObj.mtime
      };
    } catch (err) {
      Logger.error(`stat failed for ${path}: ${(err as Error).message}`);
      throw err as Error;
    }
  }

  normalize(path: string, cwd: string = WORKSPACE_ROOT): string {
    return PathResolver.normalize(path, cwd);
  }

  toRealPath(path: string, cwd: string = WORKSPACE_ROOT): string {
    const normalized: string = this.normalize(path, cwd);
    const suffix: string = normalized.substring(WORKSPACE_ROOT.length);
    return `${this.sandboxRoot}/workspace${suffix}`;
  }

  private async ensureDirectory(path: string): Promise<void> {
    const realPath: string = this.toRealPath(path);
    try {
      if (fs.accessSync(realPath)) {
        return;
      }
    } catch (err) {
      Logger.info(`Directory does not exist yet: ${path}`);
    }
    await fs.mkdir(realPath, true);
  }

  private parentPath(path: string): string {
    const normalized: string = this.normalize(path);
    const index: number = normalized.lastIndexOf('/');
    if (index <= WORKSPACE_ROOT.length) {
      return WORKSPACE_ROOT;
    }
    return normalized.substring(0, index);
  }

  private async ensureDefaultFiles(): Promise<void> {
    const welcomePath: string = '/workspace/docs/welcome.txt';
    if (!(await this.exists(welcomePath))) {
      await this.writeText(welcomePath, '========================================\n' +
        '  Welcome to xTerm for HarmonyOS Pad & 2in1!\n' +
        '========================================\n\n' +
        'Features:\n' +
        ' - Unlimited binary-tree split panes (Horizontal / Vertical)\n' +
        ' - Simultaneous broadcast input across panes & tabs\n' +
        ' - Full-featured developer command line (ls, cd, curl, grep...)\n' +
        ' - Floating in-buffer search with match navigation\n' +
        ' - Built-in Snippets Library for fast execution\n' +
        ' - 7 high-contrast color themes matching macOS xTerm\n\n' +
        'Type "help" to list all available commands.\n');
    }

    const scriptPath: string = '/workspace/scripts/demo.sh';
    if (!(await this.exists(scriptPath))) {
      await this.writeText(scriptPath, '#!/bin/sh\n' +
        'echo "Running system diagnostics..."\n' +
        'uname -a\n' +
        'uptime\n' +
        'echo "Diagnostics completed successfully!"\n');
    }
  }
}
