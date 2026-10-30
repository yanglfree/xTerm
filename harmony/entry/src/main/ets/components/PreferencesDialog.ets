import { THEMES } from '../constants/AppConstants';
import { CursorStyle, TerminalPreferences, ThemeConfig } from '../models/TerminalModels';

@Component
export struct PreferencesDialog {
  @Prop preferences: TerminalPreferences = {
    fontSize: 14,
    themeName: 'One Dark',
    cursorStyle: 'block',
    opacity: 0.98,
    soundEnabled: true
  };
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
  onThemeChange: (name: string) => void = () => {};
  onFontSizeChange: (size: number) => void = () => {};
  onCursorStyleChange: (style: CursorStyle) => void = () => {};
  onOpacityChange: (opacity: number) => void = () => {};
  onClose: () => void = () => {};

  build() {
    Column({ space: 16 }) {
      // Header
      Row() {
        Row({ space: 8 }) {
          Text('⚙')
            .fontSize(18)
          Text('xTerm Preferences')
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

      Divider()
        .color(this.theme.black)

      Scroll() {
        Column({ space: 16 }) {
          // 1. Theme selection
          Column({ space: 8 }) {
            Text('Color Palette & Theme')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.foreground)

            Grid() {
              ForEach(THEMES, (t: ThemeConfig) => {
                GridItem() {
                  Row({ space: 8 }) {
                    Circle({ width: 14, height: 14 })
                      .fill(t.accent)
                    Text(t.name)
                      .fontSize(12)
                      .fontColor(t.foreground)
                      .fontWeight(this.preferences.themeName === t.name ? FontWeight.Bold : FontWeight.Normal)
                  }
                  .width('100%')
                  .padding(8)
                  .borderRadius(6)
                  .backgroundColor(t.background)
                  .border({
                    width: 1.5,
                    color: this.preferences.themeName === t.name ? this.theme.accent : this.theme.black
                  })
                  .onClick(() => {
                    this.onThemeChange(t.name);
                  })
                }
              }, (item: ThemeConfig) => item.name)
            }
            .columnsTemplate('1fr 1fr 1fr')
            .rowsGap(8)
            .columnsGap(8)
            .height(130)
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          // 2. Font Size
          Column({ space: 8 }) {
            Text(`Font Size: ${this.preferences.fontSize} vp`)
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.foreground)

            Row({ space: 12 }) {
              Button('- Decrease')
                .fontSize(12)
                .height(30)
                .padding({ left: 12, right: 12 })
                .backgroundColor(this.theme.black)
                .fontColor(this.theme.foreground)
                .borderRadius(4)
                .onClick(() => {
                  this.onFontSizeChange(this.preferences.fontSize - 1);
                })

              Text(`${this.preferences.fontSize}`)
                .fontSize(14)
                .fontFamily('monospace')
                .fontColor(this.theme.accent)
                .fontWeight(FontWeight.Bold)

              Button('+ Increase')
                .fontSize(12)
                .height(30)
                .padding({ left: 12, right: 12 })
                .backgroundColor(this.theme.black)
                .fontColor(this.theme.foreground)
                .borderRadius(4)
                .onClick(() => {
                  this.onFontSizeChange(this.preferences.fontSize + 1);
                })
            }
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          // 3. Cursor Style
          Column({ space: 8 }) {
            Text('Cursor Style')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.foreground)

            Row({ space: 10 }) {
              Button('Block █')
                .fontSize(12)
                .height(30)
                .backgroundColor(this.preferences.cursorStyle === 'block' ? this.theme.accent : this.theme.black)
                .fontColor(this.preferences.cursorStyle === 'block' ? '#FFFFFF' : this.theme.foreground)
                .borderRadius(4)
                .onClick(() => {
                  this.onCursorStyleChange('block');
                })

              Button('Underline _')
                .fontSize(12)
                .height(30)
                .backgroundColor(this.preferences.cursorStyle === 'underline' ? this.theme.accent : this.theme.black)
                .fontColor(this.preferences.cursorStyle === 'underline' ? '#FFFFFF' : this.theme.foreground)
                .borderRadius(4)
                .onClick(() => {
                  this.onCursorStyleChange('underline');
                })

              Button('Bar |')
                .fontSize(12)
                .height(30)
                .backgroundColor(this.preferences.cursorStyle === 'bar' ? this.theme.accent : this.theme.black)
                .fontColor(this.preferences.cursorStyle === 'bar' ? '#FFFFFF' : this.theme.foreground)
                .borderRadius(4)
                .onClick(() => {
                  this.onCursorStyleChange('bar');
                })
            }
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          // 4. Live Terminal Preview
          Column({ space: 6 }) {
            Text('Preview')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.foreground)

            Column({ space: 4 }) {
              Text('~/workspace $ uname -a')
                .fontSize(this.preferences.fontSize)
                .fontFamily('monospace')
                .fontColor(this.theme.cyan)
              Text('HarmonyOS NEXT Pad/2in1 terminal active')
                .fontSize(this.preferences.fontSize)
                .fontFamily('monospace')
                .fontColor(this.theme.foreground)
              Text('~/workspace $ █')
                .fontSize(this.preferences.fontSize)
                .fontFamily('monospace')
                .fontColor(this.theme.green)
            }
            .width('100%')
            .padding(12)
            .borderRadius(6)
            .backgroundColor(this.theme.background)
            .border({ width: 1, color: this.theme.accent })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding(20)
    .backgroundColor(this.theme.background)
  }
}
