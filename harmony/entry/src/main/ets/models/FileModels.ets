export interface FileEntry {
  name: string;
  path: string;
  isDirectory: boolean;
  size: number;
  updatedAt: number;
}

export interface FileStat {
  path: string;
  isDirectory: boolean;
  size: number;
  updatedAt: number;
}

export interface AppFileSystem {
  readText(path: string): Promise<string>;
  writeText(path: string, content: string): Promise<void>;
  list(path: string): Promise<FileEntry[]>;
  exists(path: string): Promise<boolean>;
  mkdir(path: string): Promise<void>;
  remove(path: string, recursive?: boolean): Promise<void>;
  copy(src: string, dest: string): Promise<void>;
  move(src: string, dest: string): Promise<void>;
  stat(path: string): Promise<FileStat>;
  normalize(path: string, cwd?: string): string;
  toRealPath(path: string, cwd?: string): string;
}
