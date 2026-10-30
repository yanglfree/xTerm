export type LineKind = 'prompt' | 'stdout' | 'stderr' | 'system';
export type SplitDirection = 'vertical' | 'horizontal';
export type CursorStyle = 'block' | 'underline' | 'bar';

export interface ThemeConfig {
  name: string;
  background: string;
  foreground: string;
  cursorColor: string;
  accent: string;
  black: string;
  red: string;
  green: string;
  yellow: string;
  blue: string;
  magenta: string;
  cyan: string;
  white: string;
  isDark: boolean;
}

export interface TerminalLine {
  id: string;
  kind: LineKind;
  text: string;
  timestamp: number;
}

export class TerminalSession {
  id: string;
  title: string;
  cwd: string;
  lines: TerminalLine[];
  history: string[];
  historyIndex: number;
  activeProcess: string;
  gitBranch: string;

  constructor(id: string, cwd: string = '/workspace') {
    this.id = id;
    this.title = 'xTerm';
    this.cwd = cwd;
    this.lines = [];
    this.history = [];
    this.historyIndex = -1;
    this.activeProcess = 'sh';
    this.gitBranch = '';
  }
}

export class SplitNode {
  id: string;
  direction?: SplitDirection;
  ratio: number;
  first?: SplitNode;
  second?: SplitNode;
  sessionId?: string;

  constructor(id: string, sessionId?: string) {
    this.id = id;
    this.ratio = 0.5;
    this.sessionId = sessionId;
  }

  isLeaf(): boolean {
    return this.sessionId !== undefined && this.sessionId.length > 0;
  }
}

export class TerminalTab {
  id: string;
  title: string;
  rootNode: SplitNode;
  activeSessionId: string;

  constructor(id: string, initialSession: TerminalSession) {
    this.id = id;
    this.title = 'Tab 1';
    this.activeSessionId = initialSession.id;
    this.rootNode = new SplitNode(`node_${initialSession.id}`, initialSession.id);
  }
}

export interface TerminalPreferences {
  fontSize: number;
  themeName: string;
  cursorStyle: CursorStyle;
  opacity: number;
  soundEnabled: boolean;
}
