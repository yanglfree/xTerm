import { ThemeConfig } from '../models/TerminalModels';

@Component
export struct FindBarView {
  @Prop query: string = '';
  @Prop matchCount: number = 0;
  @Prop currentMatchIndex: number = -1;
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
  onQueryChange: (text: string) => void = () => {};
  onNext: () => void = () => {};
  onPrev: () => void = () => {};
  onClose: () => void = () => {};

  build() {
    Row({ space: 8 }) {
      TextInput({ text: this.query, placeholder: 'Find in buffer...' })
        .fontSize(12)
        .fontColor(this.theme.foreground)
        .placeholderColor(this.theme.white)
        .backgroundColor(this.theme.background)
        .border({ width: 1, color: this.theme.accent })
        .borderRadius(4)
        .height(30)
        .layoutWeight(1)
        .onChange((value: string) => {
          this.onQueryChange(value);
        })

      Text(
        this.matchCount > 0
          ? `${this.currentMatchIndex + 1} of ${this.matchCount}`
          : (this.query.length > 0 ? 'No matches' : '')
      )
        .fontSize(12)
        .fontColor(this.matchCount > 0 ? this.theme.yellow : this.theme.red)

      Button('▲')
        .fontSize(11)
        .height(28)
        .width(28)
        .backgroundColor(this.theme.background)
        .fontColor(this.theme.foreground)
        .borderRadius(4)
        .onClick(() => {
          this.onPrev();
        })

      Button('▼')
        .fontSize(11)
        .height(28)
        .width(28)
        .backgroundColor(this.theme.background)
        .fontColor(this.theme.foreground)
        .borderRadius(4)
        .onClick(() => {
          this.onNext();
        })

      Button('✕')
        .fontSize(12)
        .height(28)
        .width(28)
        .backgroundColor(this.theme.background)
        .fontColor(this.theme.red)
        .borderRadius(4)
        .onClick(() => {
          this.onClose();
        })
    }
    .padding({ left: 12, right: 12, top: 4, bottom: 4 })
    .backgroundColor(this.theme.black)
    .borderRadius(6)
    .shadow({ radius: 8, color: '#00000088' })
    .width('70%')
    .alignSelf(ItemAlign.End)
    .margin({ top: 4, right: 12 })
  }
}
