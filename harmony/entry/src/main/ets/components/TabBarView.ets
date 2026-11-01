import { ThemeConfig } from '../models/TerminalModels';

@Component
export struct TabBarView {
  @Prop activeTabId: string = '';
  @Prop tabTitles: string[] = [];
  @Prop tabIds: string[] = [];
  @Prop isBroadcast: boolean = false;
  @Prop isSearching: boolean = false;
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
  onSelectTab: (tabId: string) => void = () => {};
  onCloseTab: (tabId: string) => void = () => {};
  onNewTab: () => void = () => {};
  onSplitVertical: () => void = () => {};
  onSplitHorizontal: () => void = () => {};
  onToggleBroadcast: () => void = () => {};
  onToggleSearch: () => void = () => {};

  @Builder
  TabContextMenu(tabId: string) {
    Menu() {
      MenuItem({ content: 'New Tab', labelInfo: '⌘T' })
        .contentFontColor(this.theme.foreground)
        .onClick(() => {
          this.onNewTab();
        })

      MenuItem({ content: 'Split Vertically', labelInfo: '⌘D' })
        .contentFontColor(this.theme.cyan)
        .onClick(() => {
          this.onSelectTab(tabId);
          this.onSplitVertical();
        })

      MenuItem({ content: 'Split Horizontally', labelInfo: '⇧⌘D' })
        .contentFontColor(this.theme.green)
        .onClick(() => {
          this.onSelectTab(tabId);
          this.onSplitHorizontal();
        })

      if (this.tabIds.length > 1) {
        MenuItem({ content: 'Close Tab', labelInfo: '⇧⌘W' })
          .contentFontColor(this.theme.red)
          .onClick(() => {
            this.onCloseTab(tabId);
          })
      }
    }
    .backgroundColor(this.theme.black)
  }

  build() {
    Row() {
      // Left side: Tabs list with horizontal scroll
      Scroll() {
        Row({ space: 4 }) {
          ForEach(this.tabIds, (tabId: string, index: number) => {
            Row({ space: 6 }) {
              Text(this.tabTitles[index] || `Tab ${index + 1}`)
                .fontSize(13)
                .fontColor(this.activeTabId === tabId ? this.theme.foreground : this.theme.white)
                .fontWeight(this.activeTabId === tabId ? FontWeight.Bold : FontWeight.Normal)
                .maxLines(1)

              if (this.tabIds.length > 1) {
                Text('×')
                  .fontSize(14)
                  .fontColor(this.theme.red)
                  .padding({ left: 4, right: 4 })
                  .onClick(() => {
                    this.onCloseTab(tabId);
                  })
              }
            }
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(6)
            .backgroundColor(this.activeTabId === tabId ? this.theme.background : 'transparent')
            .border({
              width: 1,
              color: this.activeTabId === tabId ? this.theme.accent : this.theme.black
            })
            .bindContextMenu(this.TabContextMenu(tabId), ResponseType.RightClick)
            .onClick(() => {
              this.onSelectTab(tabId);
            })
          }, (item: string) => item)

          // Add Tab Button
          Button('+')
            .fontSize(16)
            .height(28)
            .width(28)
            .backgroundColor(this.theme.black)
            .fontColor(this.theme.accent)
            .borderRadius(4)
            .onClick(() => {
              this.onNewTab();
            })
        }
        .padding({ left: 8, right: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .layoutWeight(1)

      // Right side: Quick split & broadcast controls
      Row({ space: 6 }) {
        // Broadcast input toggle
        Button(this.isBroadcast ? '● BROADCAST' : '○ Broadcast')
          .fontSize(12)
          .height(28)
          .padding({ left: 8, right: 8 })
          .backgroundColor(this.isBroadcast ? this.theme.red : this.theme.black)
          .fontColor(this.isBroadcast ? '#FFFFFF' : this.theme.foreground)
          .borderRadius(4)
          .onClick(() => {
            this.onToggleBroadcast();
          })

        // Split Vertical Button
        Button('◫ Split V')
          .fontSize(12)
          .height(28)
          .padding({ left: 8, right: 8 })
          .backgroundColor(this.theme.black)
          .fontColor(this.theme.cyan)
          .borderRadius(4)
          .onClick(() => {
            this.onSplitVertical();
          })

        // Split Horizontal Button
        Button('⊟ Split H')
          .fontSize(12)
          .height(28)
          .padding({ left: 8, right: 8 })
          .backgroundColor(this.theme.black)
          .fontColor(this.theme.green)
          .borderRadius(4)
          .onClick(() => {
            this.onSplitHorizontal();
          })

        // Search Toggle Button
        Button('🔍')
          .fontSize(12)
          .height(28)
          .width(28)
          .backgroundColor(this.isSearching ? this.theme.accent : this.theme.black)
          .fontColor(this.isSearching ? '#FFFFFF' : this.theme.foreground)
          .borderRadius(4)
          .onClick(() => {
            this.onToggleSearch();
          })
      }
      .padding({ right: 8 })
    }
    .width('100%')
    .height(38)
    .backgroundColor(this.theme.black)
    .alignItems(VerticalAlign.Center)
    .border({
      width: { bottom: 1 },
      color: this.theme.black
    })
  }
}
