import { AUXILIARY_KEYS } from '../constants/AppConstants';
import { ThemeConfig } from '../models/TerminalModels';

@Component
export struct AccessoryBar {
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
  onKeyPress: (key: string) => void = () => {};

  build() {
    Row() {
      Scroll() {
        Row({ space: 6 }) {
          ForEach(AUXILIARY_KEYS, (key: string) => {
            Button(key)
              .fontSize(12)
              .fontFamily('monospace')
              .height(30)
              .padding({ left: 10, right: 10 })
              .backgroundColor(this.theme.black)
              .fontColor(this.theme.foreground)
              .borderRadius(4)
              .border({
                width: 1,
                color: this.theme.accent
              })
              .onClick(() => {
                this.onKeyPress(key);
              })
          }, (item: string) => item)
        }
        .padding({ left: 8, right: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .height(38)
    .width('100%')
    .backgroundColor(this.theme.background)
    .alignItems(VerticalAlign.Center)
    .border({
      width: { top: 1 },
      color: this.theme.black
    })
  }
}
