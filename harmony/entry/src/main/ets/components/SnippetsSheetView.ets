import { SnippetCategory, SnippetItem } from '../models/SnippetModels';
import { ThemeConfig } from '../models/TerminalModels';

@Component
export struct SnippetsSheetView {
  @Prop categories: SnippetCategory[] = [];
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
  @State selectedCategoryId: string = 'git';
  onRunSnippet: (command: string) => void = () => {};
  onClose: () => void = () => {};

  private getSelectedCategory(): SnippetCategory | undefined {
    return this.categories.find((c: SnippetCategory) => c.id === this.selectedCategoryId) || this.categories[0];
  }

  build() {
    Column() {
      // Header
      Row() {
        Row({ space: 8 }) {
          Text('⚡')
            .fontSize(16)
          Text('Command Snippets Library')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.theme.foreground)
        }

        Blank()

        Button('✕')
          .fontSize(14)
          .height(28)
          .width(28)
          .backgroundColor(this.theme.black)
          .fontColor(this.theme.red)
          .borderRadius(4)
          .onClick(() => {
            this.onClose();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor(this.theme.black)

      // Content (Categories on left, Items on right)
      Row() {
        // Left category list
        Column({ space: 6 }) {
          ForEach(this.categories, (cat: SnippetCategory) => {
            Row() {
              Text(cat.name)
                .fontSize(13)
                .fontColor(this.selectedCategoryId === cat.id ? this.theme.accent : this.theme.foreground)
                .fontWeight(this.selectedCategoryId === cat.id ? FontWeight.Bold : FontWeight.Normal)
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .borderRadius(6)
            .backgroundColor(this.selectedCategoryId === cat.id ? this.theme.background : 'transparent')
            .onClick(() => {
              this.selectedCategoryId = cat.id;
            })
          }, (item: SnippetCategory) => item.id)
        }
        .width(180)
        .height('100%')
        .padding(8)
        .backgroundColor(this.theme.black)

        Divider()
          .vertical(true)
          .strokeWidth(1)
          .color(this.theme.background)

        // Right items list
        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.getSelectedCategory()?.items || [], (item: SnippetItem) => {
              Row() {
                Column({ space: 4 }) {
                  Text(item.title)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.theme.foreground)

                  Text(item.description)
                    .fontSize(12)
                    .fontColor(this.theme.white)

                  Text(item.command)
                    .fontSize(12)
                    .fontFamily('monospace')
                    .fontColor(this.theme.cyan)
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor(this.theme.black)
                    .borderRadius(3)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button('Run')
                  .fontSize(12)
                  .height(30)
                  .padding({ left: 12, right: 12 })
                  .backgroundColor(this.theme.accent)
                  .fontColor('#FFFFFF')
                  .borderRadius(4)
                  .onClick(() => {
                    this.onRunSnippet(item.command);
                    this.onClose();
                  })
              }
              .width('100%')
              .padding(12)
              .borderRadius(6)
              .backgroundColor(this.theme.black)
              .border({ width: 1, color: this.theme.background })
            }, (snippet: SnippetItem) => snippet.id)
          }
          .padding(12)
          .width('100%')
        }
        .layoutWeight(1)
        .height('100%')
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.theme.background)
  }
}
