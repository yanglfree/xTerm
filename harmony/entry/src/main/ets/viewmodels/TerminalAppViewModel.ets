import { THEMES, WORKSPACE_ROOT } from '../constants/AppConstants';
import { CommandContext, CommandResult } from '../models/CommandModels';
import { AppFileSystem } from '../models/FileModels';
import {
  CursorStyle,
  SplitDirection,
  SplitNode,
  TerminalLine,
  TerminalPreferences,
  TerminalSession,
  TerminalTab,
  ThemeConfig
} from '../models/TerminalModels';
import { AppFileSystemRepository } from '../repositories/AppFileSystemRepository';
import { BroadcastDispatcher } from '../services/BroadcastDispatcher';
import { CommandDispatcher } from '../services/CommandDispatcher';
import { SnippetService } from '../services/SnippetService';
import { SshService } from '../services/SshService';
import { Logger } from '../utils/Logger';
import { PathResolver } from '../utils/PathResolver';

export class TerminalAppViewModel {
  readonly fileSystem: AppFileSystemRepository;
  readonly commandDispatcher: CommandDispatcher;
  readonly broadcastDispatcher: BroadcastDispatcher;
  readonly snippetService: SnippetService;
  readonly sshService: SshService;

  tabs: TerminalTab[] = [];
  activeTabId: string = '';
  sessions: Map<string, TerminalSession> = new Map<string, TerminalSession>();
  activeSessionId: string = '';

  preferences: TerminalPreferences = {
    fontSize: 14,
    themeName: 'One Dark',
    cursorStyle: 'block',
    opacity: 0.98,
    soundEnabled: true
  };

  activeTheme: ThemeConfig = THEMES[0];
  isSearching: boolean = false;
  searchQuery: string = '';
  searchMatches: number[] = [];
  searchMatchIndex: number = -1;
  env: Map<string, string> = new Map<string, string>();

  private sessionCounter: number = 0;
  private tabCounter: number = 0;

  constructor() {
    this.fileSystem = new AppFileSystemRepository();
    this.commandDispatcher = new CommandDispatcher();
    this.broadcastDispatcher = new BroadcastDispatcher();
    this.snippetService = new SnippetService();
    this.sshService = new SshService(this.fileSystem);

    this.initDefaultEnv();
  }

  async initialize(): Promise<void> {
    await this.fileSystem.initialize();
    this.createInitialTab();
    this.applyTheme(this.preferences.themeName);
    Logger.info('TerminalAppViewModel initialized successfully.');
  }

  private initDefaultEnv(): void {
    this.env.set('USER', 'developer');
    this.env.set('SHELL', '/bin/sh');
    this.env.set('TERM', 'xterm-256color');
    this.env.set('HOME', WORKSPACE_ROOT);
    this.env.set('WORKSPACE', WORKSPACE_ROOT);
    this.env.set('OS', 'HarmonyOS NEXT Pad/2in1');
  }

  // MARK: - Tab & Split Pane Management

  createInitialTab(): void {
    this.createNewTab();
  }

  createNewTab(): TerminalTab {
    this.tabCounter++;
    this.sessionCounter++;
    const sessionId: string = `sess_${this.sessionCounter}`;
    const initialSession = new TerminalSession(sessionId, WORKSPACE_ROOT);
    initialSession.lines.push({
      id: `line_init_${this.sessionCounter}`,
      kind: 'system',
      text: 'xTerm [HarmonyOS Pad/2in1 Edition] - Session started. Type "help" for commands.',
      timestamp: Date.now()
    });

    this.sessions.set(sessionId, initialSession);

    const tabId: string = `tab_${this.tabCounter}`;
    const tab = new TerminalTab(tabId, initialSession);
    tab.title = `Tab ${this.tabCounter}`;

    this.tabs.push(tab);
    this.activeTabId = tab.id;
    this.activeSessionId = sessionId;

    return tab;
  }

  closeTab(tabId: string): void {
    const idx: number = this.tabs.findIndex((t: TerminalTab) => t.id === tabId);
    if (idx < 0) {
      return;
    }

    const tabToClose: TerminalTab = this.tabs[idx];
    this.cleanupTabSessions(tabToClose.rootNode);

    this.tabs.splice(idx, 1);
    if (this.tabs.length === 0) {
      this.createNewTab();
    } else {
      const nextIdx: number = Math.min(idx, this.tabs.length - 1);
      this.activeTabId = this.tabs[nextIdx].id;
      this.activeSessionId = this.tabs[nextIdx].activeSessionId;
    }
  }

  selectTab(tabId: string): void {
    const tab: TerminalTab | undefined = this.tabs.find((t: TerminalTab) => t.id === tabId);
    if (tab) {
      this.activeTabId = tab.id;
      this.activeSessionId = tab.activeSessionId;
    }
  }

  getActiveTab(): TerminalTab | undefined {
    return this.tabs.find((t: TerminalTab) => t.id === this.activeTabId) || this.tabs[0];
  }

  getActiveSession(): TerminalSession | undefined {
    return this.sessions.get(this.activeSessionId);
  }

  setActiveSession(sessionId: string): void {
    if (this.sessions.has(sessionId)) {
      this.activeSessionId = sessionId;
      const tab = this.getActiveTab();
      if (tab) {
        tab.activeSessionId = sessionId;
      }
    }
  }

  splitActivePane(direction: SplitDirection): void {
    const activeTab = this.getActiveTab();
    if (!activeTab) {
      return;
    }

    const currentSession = this.getActiveSession();
    const currentCwd: string = currentSession ? currentSession.cwd : WORKSPACE_ROOT;

    this.sessionCounter++;
    const newSessionId: string = `sess_${this.sessionCounter}`;
    const newSession = new TerminalSession(newSessionId, currentCwd);
    newSession.lines.push({
      id: `line_${newSessionId}_init`,
      kind: 'system',
      text: `Split pane active (${direction}). Current directory: ${PathResolver.abbreviate(currentCwd)}`,
      timestamp: Date.now()
    });

    this.sessions.set(newSessionId, newSession);

    const targetSessionId = this.activeSessionId;
    const success = this.splitNode(activeTab.rootNode, targetSessionId, direction, newSessionId);
    if (success) {
      this.activeSessionId = newSessionId;
      activeTab.activeSessionId = newSessionId;
      Logger.info(`Split active pane ${targetSessionId} into ${newSessionId} (${direction})`);
    }
  }

  closeActivePane(): void {
    const activeTab = this.getActiveTab();
    if (!activeTab) {
      return;
    }

    if (activeTab.rootNode.isLeaf()) {
      if (this.tabs.length > 1) {
        this.closeTab(activeTab.id);
      } else {
        const session = this.getActiveSession();
        if (session) {
          session.lines = [{
            id: `line_${Date.now()}`,
            kind: 'system',
            text: 'Terminal reset. Type "help" for commands.',
            timestamp: Date.now()
          }];
        }
      }
      return;
    }

    const sessionToCloseId = this.activeSessionId;
    const success = this.removeNode(activeTab.rootNode, sessionToCloseId);
    if (success) {
      this.sessions.delete(sessionToCloseId);
      const remainingSessionId = this.findFirstLeafSessionId(activeTab.rootNode);
      if (remainingSessionId) {
        this.activeSessionId = remainingSessionId;
        activeTab.activeSessionId = remainingSessionId;
      }
      Logger.info(`Closed split pane ${sessionToCloseId}`);
    }
  }

  private splitNode(node: SplitNode, targetSessionId: string, direction: SplitDirection, newSessionId: string): boolean {
    if (node.isLeaf()) {
      if (node.sessionId === targetSessionId) {
        const originalSessionId: string = node.sessionId;
        node.sessionId = undefined;
        node.direction = direction;
        node.ratio = 0.5;
        node.first = new SplitNode(`node_${originalSessionId}`, originalSessionId);
        node.second = new SplitNode(`node_${newSessionId}`, newSessionId);
        return true;
      }
      return false;
    }

    if (node.first && this.splitNode(node.first, targetSessionId, direction, newSessionId)) {
      return true;
    }
    if (node.second && this.splitNode(node.second, targetSessionId, direction, newSessionId)) {
      return true;
    }
    return false;
  }

  private removeNode(parent: SplitNode, targetSessionId: string): boolean {
    if (!parent.first || !parent.second) {
      return false;
    }

    if (parent.first.isLeaf() && parent.first.sessionId === targetSessionId) {
      const remaining: SplitNode = parent.second;
      this.copyNode(remaining, parent);
      return true;
    }

    if (parent.second.isLeaf() && parent.second.sessionId === targetSessionId) {
      const remaining: SplitNode = parent.first;
      this.copyNode(remaining, parent);
      return true;
    }

    if (this.removeNode(parent.first, targetSessionId)) {
      return true;
    }
    if (this.removeNode(parent.second, targetSessionId)) {
      return true;
    }
    return false;
  }

  private copyNode(source: SplitNode, target: SplitNode): void {
    target.sessionId = source.sessionId;
    target.direction = source.direction;
    target.ratio = source.ratio;
    target.first = source.first;
    target.second = source.second;
  }

  private findFirstLeafSessionId(node: SplitNode): string | undefined {
    if (node.isLeaf()) {
      return node.sessionId;
    }
    if (node.first) {
      const firstId = this.findFirstLeafSessionId(node.first);
      if (firstId) {
        return firstId;
      }
    }
    if (node.second) {
      return this.findFirstLeafSessionId(node.second);
    }
    return undefined;
  }

  private cleanupTabSessions(node: SplitNode): void {
    if (node.isLeaf() && node.sessionId) {
      this.sessions.delete(node.sessionId);
      return;
    }
    if (node.first) {
      this.cleanupTabSessions(node.first);
    }
    if (node.second) {
      this.cleanupTabSessions(node.second);
    }
  }

  // MARK: - Command Execution & Broadcast

  async executeCommand(rawCommand: string): Promise<void> {
    const trimmed: string = rawCommand.trim();
    if (trimmed.length === 0) {
      return;
    }

    if (this.broadcastDispatcher.isBroadcastActive()) {
      const activeTab = this.getActiveTab();
      if (activeTab) {
        const sessionIds: string[] = this.collectSessionIds(activeTab.rootNode);
        for (let i = 0; i < sessionIds.length; i++) {
          const session = this.sessions.get(sessionIds[i]);
          if (session) {
            await this.executeInSession(session, trimmed);
          }
        }
        return;
      }
    }

    const currentSession = this.getActiveSession();
    if (currentSession) {
      await this.executeInSession(currentSession, trimmed);
    }
  }

  private collectSessionIds(node: SplitNode): string[] {
    const ids: string[] = [];
    if (node.isLeaf() && node.sessionId) {
      ids.push(node.sessionId);
      return ids;
    }
    if (node.first) {
      ids.push(...this.collectSessionIds(node.first));
    }
    if (node.second) {
      ids.push(...this.collectSessionIds(node.second));
    }
    return ids;
  }

  private async executeInSession(session: TerminalSession, rawCommand: string): Promise<void> {
    session.history.push(rawCommand);
    session.historyIndex = session.history.length;

    session.lines.push({
      id: `cmd_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
      kind: 'prompt',
      text: `${PathResolver.abbreviate(session.cwd)} $ ${rawCommand}`,
      timestamp: Date.now()
    });

    const context: CommandContext = {
      cwd: session.cwd,
      fileSystem: this.fileSystem,
      session,
      env: this.env
    };

    const firstWord: string = rawCommand.split(' ')[0];
    session.activeProcess = firstWord || 'sh';

    const result: CommandResult = await this.commandDispatcher.execute(rawCommand, context);

    session.activeProcess = 'sh';

    if (result.clearScreen) {
      session.lines = [];
      return;
    }

    if (result.stdout && result.stdout.length > 0) {
      session.lines.push({
        id: `out_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
        kind: 'stdout',
        text: result.stdout,
        timestamp: Date.now()
      });
    }

    if (result.stderr && result.stderr.length > 0) {
      session.lines.push({
        id: `err_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
        kind: 'stderr',
        text: result.stderr,
        timestamp: Date.now()
      });
    }

    if (result.nextCwd) {
      session.cwd = result.nextCwd;
    }

    if (result.newBranch) {
      session.gitBranch = result.newBranch;
    }

    this.updateTabTitle(session);
  }

  private updateTabTitle(session: TerminalSession): void {
    const activeTab = this.getActiveTab();
    if (activeTab && activeTab.activeSessionId === session.id) {
      activeTab.title = PathResolver.basename(session.cwd);
    }
  }

  // MARK: - In-Buffer Search

  setSearchQuery(query: string): void {
    this.searchQuery = query;
    this.updateSearchMatches();
  }

  updateSearchMatches(): void {
    const session = this.getActiveSession();
    if (!session || this.searchQuery.trim().length === 0) {
      this.searchMatches = [];
      this.searchMatchIndex = -1;
      return;
    }

    const q: string = this.searchQuery.toLowerCase();
    const matches: number[] = [];
    for (let i = 0; i < session.lines.length; i++) {
      if (session.lines[i].text.toLowerCase().indexOf(q) >= 0) {
        matches.push(i);
      }
    }
    this.searchMatches = matches;
    this.searchMatchIndex = matches.length > 0 ? 0 : -1;
  }

  nextSearchMatch(): void {
    if (this.searchMatches.length === 0) {
      return;
    }
    this.searchMatchIndex = (this.searchMatchIndex + 1) % this.searchMatches.length;
  }

  prevSearchMatch(): void {
    if (this.searchMatches.length === 0) {
      return;
    }
    this.searchMatchIndex = (this.searchMatchIndex - 1 + this.searchMatches.length) % this.searchMatches.length;
  }

  // MARK: - Themes & Preferences

  applyTheme(themeName: string): void {
    const found: ThemeConfig | undefined = THEMES.find((t: ThemeConfig) => t.name === themeName);
    if (found) {
      this.activeTheme = found;
      this.preferences.themeName = themeName;
    }
  }

  setFontSize(size: number): void {
    this.preferences.fontSize = Math.max(10, Math.min(26, size));
  }

  setCursorStyle(style: CursorStyle): void {
    this.preferences.cursorStyle = style;
  }

  setOpacity(opacity: number): void {
    this.preferences.opacity = Math.max(0.7, Math.min(1.0, opacity));
  }
}
