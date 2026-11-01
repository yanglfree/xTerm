import { pasteboard } from '@kit.BasicServicesKit';
import { LineKind, TerminalLine, ThemeConfig } from '../models/TerminalModels';
import { Logger } from '../utils/Logger';
import { PathResolver } from '../utils/PathResolver';

@Component
export struct TerminalPaneView {
  @Prop sessionId: string = '';
  @Prop isActive: boolean = false;
  @Prop cwd: string = '/workspace';
  @Prop lines: TerminalLine[] = [];
  @Prop history: string[] = [];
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
  @Prop canClose: boolean = false;
  @Prop isBroadcast: boolean = false;
  @State inputCommand: string = '';
  @State historyPointer: number = -1;
  private static internalClipboard: string = '';
  private scroller: Scroller = new Scroller();
  onExecute: (command: string) => void = () => {};
  onPaneFocus: () => void = () => {};
  onClose: () => void = () => {};
  onSplitVertical: () => void = () => {};
  onSplitHorizontal: () => void = () => {};
  onNewTab: () => void = () => {};
  onToggleBroadcast: () => void = () => {};
  onToggleSearch: () => void = () => {};
  onOpenSnippets: () => void = () => {};

  aboutToAppear(): void {
    this.historyPointer = this.history.length;
  }

  private scrollToBottom(): void {
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 50);
  }

  private getLineColor(kind: LineKind): string {
    switch (kind) {
      case 'prompt':
        return this.theme.cyan;
      case 'stderr':
        return this.theme.red;
      case 'system':
        return this.theme.yellow;
      case 'stdout':
      default:
        return this.theme.foreground;
    }
  }

  private handleHistoryUp(): void {
    if (this.history.length === 0) {
      return;
    }
    if (this.historyPointer > 0) {
      this.historyPointer--;
      this.inputCommand = this.history[this.historyPointer];
    }
  }

  private handleHistoryDown(): void {
    if (this.history.length === 0) {
      return;
    }
    if (this.historyPointer < this.history.length - 1) {
      this.historyPointer++;
      this.inputCommand = this.history[this.historyPointer];
    } else {
      this.historyPointer = this.history.length;
      this.inputCommand = '';
    }
  }

  private handleCommandSubmit(): void {
    const cmd: string = this.inputCommand;
    if (cmd.trim().length === 0) {
      return;
    }
    this.inputCommand = '';
    this.historyPointer = this.history.length + 1;
    this.onExecute(cmd);
    this.scrollToBottom();
  }

  private copyToClipboard(text: string): void {
    if (!text) {
      return;
    }
    TerminalPaneView.internalClipboard = text;
    try {
      const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      const sysPasteboard = pasteboard.getSystemPasteboard();
      sysPasteboard.setData(pasteData);
    } catch (err) {
      Logger.warn('Fallback to internal clipboard buffer.');
    }
  }

  private copyBufferOutput(): void {
    const joined: string = this.lines.map((l: TerminalLine) => l.text).join('\n');
    this.copyToClipboard(joined);
  }

  private async pasteFromClipboard(): Promise<void> {
    this.onPaneFocus();
    try {
      const sysPasteboard = pasteboard.getSystemPasteboard();
      const data = await sysPasteboard.getData();
      const primaryText: string = data.getPrimaryText();
      if (primaryText && primaryText.length > 0) {
        this.inputCommand += primaryText;
        return;
      }
    } catch (err) {
      // Fallback to internal clipboard if system pasteboard read is restricted
    }
    if (TerminalPaneView.internalClipboard.length > 0) {
      this.inputCommand += TerminalPaneView.internalClipboard;
    }
  }

  @Builder
  PaneContextMenu() {
    Menu() {
      MenuItem({ content: 'Copy Buffer Output', labelInfo: '⌘C' })
        .contentFontColor(this.theme.foreground)
        .onClick(() => {
          this.onPaneFocus();
          this.copyBufferOutput();
        })

      MenuItem({ content: 'Paste into Input', labelInfo: '⌘V' })
        .contentFontColor(this.theme.foreground)
        .onClick(() => {
          this.pasteFromClipboard();
        })

      MenuItem({ content: 'Copy Working Directory Path' })
        .contentFontColor(this.theme.foreground)
        .onClick(() => {
          this.onPaneFocus();
          this.copyToClipboard(this.cwd);
        })

      MenuItemGroup() {
        MenuItem({ content: 'Split Pane Vertically', labelInfo: '⌘D' })
          .contentFontColor(this.theme.cyan)
          .onClick(() => {
            this.onPaneFocus();
            this.onSplitVertical();
          })

        MenuItem({ content: 'Split Pane Horizontally', labelInfo: '⇧⌘D' })
          .contentFontColor(this.theme.green)
          .onClick(() => {
            this.onPaneFocus();
            this.onSplitHorizontal();
          })

        MenuItem({ content: 'New Tab Here', labelInfo: '⌘T' })
          .contentFontColor(this.theme.foreground)
          .onClick(() => {
            this.onPaneFocus();
            this.onNewTab();
          })
      }

      MenuItemGroup() {
        MenuItem({ content: 'Find in Buffer...', labelInfo: '⌘F' })
          .contentFontColor(this.theme.foreground)
          .onClick(() => {
            this.onPaneFocus();
            this.onToggleSearch();
          })

        MenuItem({ content: 'Command Snippets...', labelInfo: '⇧⌘K' })
          .contentFontColor(this.theme.foreground)
          .onClick(() => {
            this.onPaneFocus();
            this.onOpenSnippets();
          })

        MenuItem({
          content: this.isBroadcast ? '✓ Broadcast Input Active' : 'Broadcast Input to All Panes',
          labelInfo: '⌥⌘B'
        })
          .contentFontColor(this.isBroadcast ? this.theme.yellow : this.theme.foreground)
          .onClick(() => {
            this.onPaneFocus();
            this.onToggleBroadcast();
          })
      }

      MenuItemGroup() {
        MenuItem({ content: 'Clear Buffer', labelInfo: '⌘K' })
          .contentFontColor(this.theme.foreground)
          .onClick(() => {
            this.onPaneFocus();
            this.onExecute('clear');
          })

        if (this.canClose) {
          MenuItem({ content: 'Close Pane', labelInfo: '⌘W' })
            .contentFontColor(this.theme.red)
            .onClick(() => {
              this.onPaneFocus();
              this.onClose();
            })
        }
      }
    }
    .backgroundColor(this.theme.black)
  }

  build() {
    Column() {
      // Top header of the pane if multiple panes exist
      Row() {
        Row({ space: 6 }) {
          Circle({ width: 8, height: 8 })
            .fill(this.isActive ? this.theme.green : this.theme.black)
          Text(`session: ${this.sessionId}`)
            .fontSize(11)
            .fontFamily('monospace')
            .fontColor(this.isActive ? this.theme.accent : this.theme.white)
          Text(`(${PathResolver.abbreviate(this.cwd)})`)
            .fontSize(11)
            .fontFamily('monospace')
            .fontColor(this.theme.blue)
        }

        Blank()

        Button('⋯')
          .fontSize(12)
          .height(20)
          .width(24)
          .backgroundColor('transparent')
          .fontColor(this.theme.foreground)
          .bindMenu(this.PaneContextMenu)

        if (this.canClose) {
          Button('×')
            .fontSize(14)
            .height(20)
            .width(20)
            .backgroundColor('transparent')
            .fontColor(this.theme.red)
            .onClick(() => {
              this.onClose();
            })
        }
      }
      .width('100%')
      .height(24)
      .padding({ left: 8, right: 8 })
      .backgroundColor(this.theme.black)

      // Terminal Buffer Output Scroll
      Scroll(this.scroller) {
        Column({ space: 4 }) {
          ForEach(this.lines, (line: TerminalLine) => {
            Row() {
              Text(line.text)
                .fontSize(this.fontSize)
                .fontFamily('monospace')
                .fontColor(this.getLineColor(line.kind))
                .copyOption(CopyOptions.LocalDevice)
                .textSelectable(TextSelectableMode.SELECTABLE_UNFOCUSABLE)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
          }, (line: TerminalLine) => line.id)

          // Input Row
          Row({ space: 6 }) {
            Text(`${PathResolver.abbreviate(this.cwd)} $ `)
              .fontSize(this.fontSize)
              .fontFamily('monospace')
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.green)

            TextInput({ text: this.inputCommand })
              .fontSize(this.fontSize)
              .fontFamily('monospace')
              .fontColor(this.theme.foreground)
              .backgroundColor('transparent')
              .layoutWeight(1)
              .height(32)
              .padding({ left: 0, right: 0, top: 0, bottom: 0 })
              .onChange((value: string) => {
                this.inputCommand = value;
              })
              .onSubmit(() => {
                this.handleCommandSubmit();
              })
              .onKeyEvent((event: KeyEvent) => {
                if (event.type === KeyType.Down) {
                  if (event.keyCode === 2017) { // KEYCODE_DPAD_UP
                    this.handleHistoryUp();
                  } else if (event.keyCode === 2018) { // KEYCODE_DPAD_DOWN
                    this.handleHistoryDown();
                  }
                }
              })

            Button('↵')
              .fontSize(12)
              .height(26)
              .width(26)
              .backgroundColor(this.theme.accent)
              .fontColor('#FFFFFF')
              .borderRadius(4)
              .onClick(() => {
                this.handleCommandSubmit();
              })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          .margin({ top: 4, bottom: 8 })
        }
        .width('100%')
        .padding(8)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)
      .align(Alignment.TopStart)
      .onClick(() => {
        this.onPaneFocus();
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.theme.background)
    .borderRadius(4)
    .border({
      width: 1.5,
      color: this.isActive ? this.theme.accent : this.theme.black
    })
    .bindContextMenu(this.PaneContextMenu, ResponseType.RightClick)
    .onClick(() => {
      this.onPaneFocus();
    })
  }
}
