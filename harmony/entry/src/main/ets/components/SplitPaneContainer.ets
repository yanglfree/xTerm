import { SplitNode, TerminalSession, ThemeConfig } from '../models/TerminalModels';
import { TerminalPaneView } from './TerminalPaneView';

@Component
export struct SplitPaneContainer {
  @Prop node: SplitNode = new SplitNode('root');
  @Prop activeSessionId: string = '';
  @Prop theme: ThemeConfig = {
    name: 'One Dark',
    background: '#1E1E24',
    foreground: '#ABB2BF',
    cursorColor: '#528BFF',
    accent: '#61AFEF',
    black: '#1E1E24',
    red: '#E06C75',
    green: '#98C379',
    yellow: '#E5C07B',
    blue: '#61AFEF',
    magenta: '#C678DD',
    cyan: '#56B6C2',
    white: '#ABB2BF',
    isDark: true
  };
  @Prop fontSize: number = 14;
  @Prop isBroadcast: boolean = false;
  @Prop sessionMap: Map<string, TerminalSession> = new Map<string, TerminalSession>();
  onExecute: (command: string) => void = () => {};
  onFocusSession: (sessionId: string) => void = () => {};
  onClosePane: () => void = () => {};
  onSplitVertical: () => void = () => {};
  onSplitHorizontal: () => void = () => {};
  onNewTab: () => void = () => {};
  onToggleBroadcast: () => void = () => {};
  onToggleSearch: () => void = () => {};
  onOpenSnippets: () => void = () => {};

  private getSession(sessionId?: string): TerminalSession | undefined {
    if (!sessionId) {
      return undefined;
    }
    return this.sessionMap.get(sessionId);
  }

  build() {
    Column() {
      if (this.node.isLeaf()) {
        if (this.getSession(this.node.sessionId)) {
          TerminalPaneView({
            sessionId: this.node.sessionId,
            isActive: this.activeSessionId === this.node.sessionId,
            cwd: this.getSession(this.node.sessionId)?.cwd || '/workspace',
            lines: this.getSession(this.node.sessionId)?.lines || [],
            history: this.getSession(this.node.sessionId)?.history || [],
            theme: this.theme,
            fontSize: this.fontSize,
            canClose: true,
            isBroadcast: this.isBroadcast,
            onExecute: (cmd: string) => {
              this.onExecute(cmd);
            },
            onPaneFocus: () => {
              if (this.node.sessionId) {
                this.onFocusSession(this.node.sessionId);
              }
            },
            onClose: () => {
              this.onClosePane();
            },
            onSplitVertical: () => {
              this.onSplitVertical();
            },
            onSplitHorizontal: () => {
              this.onSplitHorizontal();
            },
            onNewTab: () => {
              this.onNewTab();
            },
            onToggleBroadcast: () => {
              this.onToggleBroadcast();
            },
            onToggleSearch: () => {
              this.onToggleSearch();
            },
            onOpenSnippets: () => {
              this.onOpenSnippets();
            }
          })
        }
      } else {
        if (this.node.direction === 'vertical') {
          Row() {
            if (this.node.first) {
              Column() {
                SplitPaneContainer({
                  node: this.node.first,
                  activeSessionId: this.activeSessionId,
                  theme: this.theme,
                  fontSize: this.fontSize,
                  isBroadcast: this.isBroadcast,
                  sessionMap: this.sessionMap,
                  onExecute: this.onExecute,
                  onFocusSession: this.onFocusSession,
                  onClosePane: this.onClosePane,
                  onSplitVertical: this.onSplitVertical,
                  onSplitHorizontal: this.onSplitHorizontal,
                  onNewTab: this.onNewTab,
                  onToggleBroadcast: this.onToggleBroadcast,
                  onToggleSearch: this.onToggleSearch,
                  onOpenSnippets: this.onOpenSnippets
                })
              }
              .layoutWeight(this.node.ratio)
              .height('100%')
            }

            // Divider Line
            Divider()
              .vertical(true)
              .strokeWidth(2)
              .color(this.theme.black)

            if (this.node.second) {
              Column() {
                SplitPaneContainer({
                  node: this.node.second,
                  activeSessionId: this.activeSessionId,
                  theme: this.theme,
                  fontSize: this.fontSize,
                  isBroadcast: this.isBroadcast,
                  sessionMap: this.sessionMap,
                  onExecute: this.onExecute,
                  onFocusSession: this.onFocusSession,
                  onClosePane: this.onClosePane,
                  onSplitVertical: this.onSplitVertical,
                  onSplitHorizontal: this.onSplitHorizontal,
                  onNewTab: this.onNewTab,
                  onToggleBroadcast: this.onToggleBroadcast,
                  onToggleSearch: this.onToggleSearch,
                  onOpenSnippets: this.onOpenSnippets
                })
              }
              .layoutWeight(1.0 - this.node.ratio)
              .height('100%')
            }
          }
          .width('100%')
          .height('100%')
        } else {
          // Horizontal split
          Column() {
            if (this.node.first) {
              Column() {
                SplitPaneContainer({
                  node: this.node.first,
                  activeSessionId: this.activeSessionId,
                  theme: this.theme,
                  fontSize: this.fontSize,
                  isBroadcast: this.isBroadcast,
                  sessionMap: this.sessionMap,
                  onExecute: this.onExecute,
                  onFocusSession: this.onFocusSession,
                  onClosePane: this.onClosePane,
                  onSplitVertical: this.onSplitVertical,
                  onSplitHorizontal: this.onSplitHorizontal,
                  onNewTab: this.onNewTab,
                  onToggleBroadcast: this.onToggleBroadcast,
                  onToggleSearch: this.onToggleSearch,
                  onOpenSnippets: this.onOpenSnippets
                })
              }
              .layoutWeight(this.node.ratio)
              .width('100%')
            }

            // Divider Line
            Divider()
              .vertical(false)
              .strokeWidth(2)
              .color(this.theme.black)

            if (this.node.second) {
              Column() {
                SplitPaneContainer({
                  node: this.node.second,
                  activeSessionId: this.activeSessionId,
                  theme: this.theme,
                  fontSize: this.fontSize,
                  isBroadcast: this.isBroadcast,
                  sessionMap: this.sessionMap,
                  onExecute: this.onExecute,
                  onFocusSession: this.onFocusSession,
                  onClosePane: this.onClosePane,
                  onSplitVertical: this.onSplitVertical,
                  onSplitHorizontal: this.onSplitHorizontal,
                  onNewTab: this.onNewTab,
                  onToggleBroadcast: this.onToggleBroadcast,
                  onToggleSearch: this.onToggleSearch,
                  onOpenSnippets: this.onOpenSnippets
                })
              }
              .layoutWeight(1.0 - this.node.ratio)
              .width('100%')
            }
          }
          .width('100%')
          .height('100%')
        }
      }
    }
    .width('100%')
    .height('100%')
  }
}
