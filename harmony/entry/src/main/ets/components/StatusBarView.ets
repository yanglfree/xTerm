import { ThemeConfig } from '../models/TerminalModels';
import { PathResolver } from '../utils/PathResolver';

@Component
export struct StatusBarView {
  @Prop cwd: string = '/workspace';
  @Prop gitBranch: string = '';
  @Prop activeProcess: string = 'sh';
  @Prop isBroadcast: boolean = false;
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

  build() {
    Row() {
      // Left: CWD and Git branch
      Row({ space: 10 }) {
        Row({ space: 4 }) {
          Text('📁')
            .fontSize(11)
          Text(PathResolver.abbreviate(this.cwd))
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(this.theme.blue)
        }

        if (this.gitBranch.length > 0) {
          Row({ space: 4 }) {
            Text('')
              .fontSize(12)
              .fontColor(this.theme.green)
            Text(this.gitBranch)
              .fontSize(12)
              .fontFamily('monospace')
              .fontColor(this.theme.green)
          }
        }

        Row({ space: 4 }) {
          Text('⚙')
            .fontSize(11)
          Text(this.activeProcess)
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(this.theme.yellow)
        }
      }

      Blank()

      // Right: Broadcast status, dimensions, device mode
      Row({ space: 12 }) {
        if (this.isBroadcast) {
          Text('● BROADCAST ACTIVE')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.theme.red)
            .borderRadius(3)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
        }

        Text('Cols: 120  Rows: 36')
          .fontSize(11)
          .fontFamily('monospace')
          .fontColor(this.theme.white)

        Text('Pad/2in1')
          .fontSize(11)
          .fontFamily('monospace')
          .fontColor(this.theme.accent)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(3)
          .border({ width: 1, color: this.theme.accent })
      }
    }
    .width('100%')
    .height(26)
    .backgroundColor(this.theme.black)
    .padding({ left: 12, right: 12 })
    .alignItems(VerticalAlign.Center)
    .border({
      width: { top: 1 },
      color: this.theme.black
    })
  }
}
