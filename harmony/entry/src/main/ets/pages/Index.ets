import { KeyboardAvoidMode } from '@kit.ArkUI';
import { AccessoryBar } from '../components/AccessoryBar';
import { FileBrowserView } from '../components/FileBrowserView';
import { FindBarView } from '../components/FindBarView';
import { PreferencesDialog } from '../components/PreferencesDialog';
import { SnippetsSheetView } from '../components/SnippetsSheetView';
import { SplitPaneContainer } from '../components/SplitPaneContainer';
import { SshManagerView } from '../components/SshManagerView';
import { StatusBarView } from '../components/StatusBarView';
import { TabBarView } from '../components/TabBarView';
import {
  CursorStyle,
  SplitDirection,
  SplitNode,
  TerminalPreferences,
  TerminalSession,
  TerminalTab,
  ThemeConfig
} from '../models/TerminalModels';
import { TerminalAppViewModel } from '../viewmodels/TerminalAppViewModel';

type NavTab = 'Terminal' | 'Files' | 'SSH' | 'Snippets' | 'Settings';

@Entry
@Component
struct Index {
  private viewModel: TerminalAppViewModel = new TerminalAppViewModel();
  @State private isReady: boolean = false;
  @State private selectedNav: NavTab = 'Terminal';
  @State private activeTabId: string = '';
  @State private tabIds: string[] = [];
  @State private tabTitles: string[] = [];
  @State private rootSplitNode: SplitNode = new SplitNode('root');
  @State private activeSessionId: string = '';
  @State private isBroadcast: boolean = false;
  @State private isSearching: boolean = false;
  @State private searchQuery: string = '';
  @State private searchMatchCount: number = 0;
  @State private searchMatchIndex: number = -1;
  @State private activeTheme: ThemeConfig = this.viewModel.activeTheme;
  @State private preferences: TerminalPreferences = this.viewModel.preferences;
  @State private sessionVersion: number = 0;

  async aboutToAppear(): Promise<void> {
    try {
      this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    } catch (err) {
      // Graceful fallback on environments where getUIContext is not available
    }

    await this.viewModel.initialize();
    this.syncState();
    this.isReady = true;
  }

  private syncState(): void {
    this.activeTabId = this.viewModel.activeTabId;
    this.tabIds = this.viewModel.tabs.map((t: TerminalTab) => t.id);
    this.tabTitles = this.viewModel.tabs.map((t: TerminalTab) => t.title);

    const activeTab: TerminalTab | undefined = this.viewModel.getActiveTab();
    if (activeTab) {
      this.rootSplitNode = activeTab.rootNode;
    }

    this.activeSessionId = this.viewModel.activeSessionId;
    this.isBroadcast = this.viewModel.broadcastDispatcher.isBroadcastActive();
    this.isSearching = this.viewModel.isSearching;
    this.searchQuery = this.viewModel.searchQuery;
    this.searchMatchCount = this.viewModel.searchMatches.length;
    this.searchMatchIndex = this.viewModel.searchMatchIndex;
    this.activeTheme = this.viewModel.activeTheme;
    this.preferences = this.viewModel.preferences;
    this.sessionVersion++;
  }

  // MARK: - Actions

  private handleSelectTab(tabId: string): void {
    this.viewModel.selectTab(tabId);
    this.syncState();
  }

  private handleCloseTab(tabId: string): void {
    this.viewModel.closeTab(tabId);
    this.syncState();
  }

  private handleNewTab(): void {
    this.viewModel.createNewTab();
    this.syncState();
  }

  private handleSplit(direction: SplitDirection): void {
    this.viewModel.splitActivePane(direction);
    this.syncState();
  }

  private handleCloseActivePane(): void {
    this.viewModel.closeActivePane();
    this.syncState();
  }

  private handleToggleBroadcast(): void {
    this.viewModel.broadcastDispatcher.toggle();
    this.syncState();
  }

  private handleToggleSearch(): void {
    this.viewModel.isSearching = !this.viewModel.isSearching;
    this.syncState();
  }

  private async handleExecuteCommand(cmd: string): Promise<void> {
    await this.viewModel.executeCommand(cmd);
    this.syncState();
  }

  private handleFocusSession(sessionId: string): void {
    this.viewModel.setActiveSession(sessionId);
    this.syncState();
  }

  private handleAccessoryKey(key: string): void {
    if (key === 'CLEAR') {
      this.handleExecuteCommand('clear');
    } else if (key === 'TAB') {
      // Auto-complete or tab indentation
      this.handleExecuteCommand('ls');
    } else if (key === 'ESC') {
      this.viewModel.isSearching = false;
      this.syncState();
    } else if (key === '↑' || key === '↓') {
      this.handleExecuteCommand('history');
    } else {
      // Type special characters into the active session
      this.handleExecuteCommand(`echo "${key}"`);
    }
  }

  // MARK: - UI Builders

  @Builder
  Sidebar() {
    Column({ space: 8 }) {
      // Logo and Branding
      Row({ space: 8 }) {
        Text('⚡')
          .fontSize(20)
        Text('xTerm')
          .fontSize(18)
          .fontWeight(FontWeight.Bolder)
          .fontColor(this.activeTheme.accent)
          .fontFamily('monospace')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 12 })

      Divider()
        .color(this.activeTheme.black)

      // Navigation Items
      this.NavItem('Terminal', '⌨', 'Terminal')
      this.NavItem('Files', '📁', 'Files')
      this.NavItem('SSH', '🖥', 'SSH')
      this.NavItem('Snippets', '⚡', 'Snippets')
      this.NavItem('Settings', '⚙', 'Settings')

      Blank()

      // Device & Build Mode Indicator
      Column({ space: 4 }) {
        Text('HarmonyOS NEXT')
          .fontSize(10)
          .fontColor(this.activeTheme.white)
        Text('Pad & 2in1 Edition')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.activeTheme.green)
      }
      .width('100%')
      .padding({ left: 16, bottom: 16 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(180)
    .height('100%')
    .backgroundColor(this.activeTheme.black)
    .border({
      width: { right: 1 },
      color: this.activeTheme.black
    })
  }

  @Builder
  NavItem(id: NavTab, icon: string, title: string) {
    Row({ space: 10 }) {
      Text(icon)
        .fontSize(16)
      Text(title)
        .fontSize(13)
        .fontColor(this.selectedNav === id ? this.activeTheme.accent : this.activeTheme.foreground)
        .fontWeight(this.selectedNav === id ? FontWeight.Bold : FontWeight.Normal)
    }
    .width('90%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .borderRadius(6)
    .backgroundColor(this.selectedNav === id ? this.activeTheme.background : 'transparent')
    .onClick(() => {
      this.selectedNav = id;
    })
  }

  @Builder
  TerminalContent() {
    Column() {
      // Top Tab Bar
      TabBarView({
        activeTabId: this.activeTabId,
        tabIds: this.tabIds,
        tabTitles: this.tabTitles,
        isBroadcast: this.isBroadcast,
        isSearching: this.isSearching,
        theme: this.activeTheme,
        onSelectTab: (id: string) => { this.handleSelectTab(id); },
        onCloseTab: (id: string) => { this.handleCloseTab(id); },
        onNewTab: () => { this.handleNewTab(); },
        onSplitVertical: () => { this.handleSplit('vertical'); },
        onSplitHorizontal: () => { this.handleSplit('horizontal'); },
        onToggleBroadcast: () => { this.handleToggleBroadcast(); },
        onToggleSearch: () => { this.handleToggleSearch(); }
      })

      // In-Buffer Search Bar Overlay
      if (this.isSearching) {
        FindBarView({
          query: this.searchQuery,
          matchCount: this.searchMatchCount,
          currentMatchIndex: this.searchMatchIndex,
          theme: this.activeTheme,
          onQueryChange: (q: string) => {
            this.viewModel.setSearchQuery(q);
            this.syncState();
          },
          onNext: () => {
            this.viewModel.nextSearchMatch();
            this.syncState();
          },
          onPrev: () => {
            this.viewModel.prevSearchMatch();
            this.syncState();
          },
          onClose: () => {
            this.viewModel.isSearching = false;
            this.syncState();
          }
        })
      }

      // Split Panes Container
      Column() {
        SplitPaneContainer({
          node: this.rootSplitNode,
          activeSessionId: this.activeSessionId,
          theme: this.activeTheme,
          fontSize: this.preferences.fontSize,
          isBroadcast: this.isBroadcast,
          sessionMap: this.viewModel.sessions,
          onExecute: (cmd: string) => {
            this.handleExecuteCommand(cmd);
          },
          onFocusSession: (sessId: string) => {
            this.handleFocusSession(sessId);
          },
          onClosePane: () => {
            this.handleCloseActivePane();
          },
          onSplitVertical: () => {
            this.handleSplit('vertical');
          },
          onSplitHorizontal: () => {
            this.handleSplit('horizontal');
          },
          onNewTab: () => {
            this.handleNewTab();
          },
          onToggleBroadcast: () => {
            this.handleToggleBroadcast();
          },
          onToggleSearch: () => {
            this.handleToggleSearch();
          },
          onOpenSnippets: () => {
            this.selectedNav = 'Snippets';
          }
        })
      }
      .layoutWeight(1)
      .width('100%')

      // Accessory Virtual Keyboard for Pad
      AccessoryBar({
        theme: this.activeTheme,
        onKeyPress: (key: string) => {
          this.handleAccessoryKey(key);
        }
      })

      // Status Bar
      StatusBarView({
        cwd: this.viewModel.getActiveSession()?.cwd || '/workspace',
        gitBranch: this.viewModel.getActiveSession()?.gitBranch || '',
        activeProcess: this.viewModel.getActiveSession()?.activeProcess || 'sh',
        isBroadcast: this.isBroadcast,
        theme: this.activeTheme
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.activeTheme.background)
  }

  build() {
    Row() {
      if (this.isReady) {
        // Tablet & 2in1 Wide Layout: Permanent Sidebar + Active View
        this.Sidebar()

        Column() {
          if (this.selectedNav === 'Terminal') {
            this.TerminalContent()
          } else if (this.selectedNav === 'Files') {
            FileBrowserView({
              theme: this.activeTheme,
              fileSystem: this.viewModel.fileSystem,
              onOpenFileInTerminal: (path: string) => {
                this.selectedNav = 'Terminal';
                this.handleExecuteCommand(`cat "${path}"`);
              }
            })
          } else if (this.selectedNav === 'SSH') {
            SshManagerView({
              theme: this.activeTheme,
              sshService: this.viewModel.sshService,
              onConnect: (cmd: string) => {
                this.selectedNav = 'Terminal';
                this.handleExecuteCommand(cmd);
              }
            })
          } else if (this.selectedNav === 'Snippets') {
            SnippetsSheetView({
              categories: this.viewModel.snippetService.getCategories(),
              theme: this.activeTheme,
              onRunSnippet: (cmd: string) => {
                this.selectedNav = 'Terminal';
                this.handleExecuteCommand(cmd);
              },
              onClose: () => {
                this.selectedNav = 'Terminal';
              }
            })
          } else if (this.selectedNav === 'Settings') {
            PreferencesDialog({
              preferences: this.preferences,
              theme: this.activeTheme,
              onThemeChange: (name: string) => {
                this.viewModel.applyTheme(name);
                this.syncState();
              },
              onFontSizeChange: (size: number) => {
                this.viewModel.setFontSize(size);
                this.syncState();
              },
              onCursorStyleChange: (style: CursorStyle) => {
                this.viewModel.setCursorStyle(style);
                this.syncState();
              },
              onOpacityChange: (op: number) => {
                this.viewModel.setOpacity(op);
                this.syncState();
              },
              onClose: () => {
                this.selectedNav = 'Terminal';
              }
            })
          }
        }
        .layoutWeight(1)
        .height('100%')
      } else {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(48)
            .height(48)
            .color(this.activeTheme.accent)
          Text('Starting xTerm for Pad & 2in1...')
            .fontSize(14)
            .fontColor(this.activeTheme.foreground)
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .width('100%')
        .height('100%')
        .backgroundColor(this.activeTheme.background)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.activeTheme.background)
  }
}
