import { SSHHostProfile } from '../models/SshModels';
import { ThemeConfig } from '../models/TerminalModels';
import { SshService } from '../services/SshService';

@Component
export struct SshManagerView {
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
  sshService?: SshService = undefined;
  @State profiles: SSHHostProfile[] = [];
  @State selectedProfile?: SSHHostProfile = undefined;
  @State isTesting: boolean = false;
  @State testResult: string = '';
  @State isAdding: boolean = false;
  @State formName: string = '';
  @State formHost: string = '';
  @State formPort: string = '22';
  @State formUser: string = 'root';
  onConnect: (command: string) => void = () => {};

  async aboutToAppear(): Promise<void> {
    if (this.sshService) {
      this.profiles = await this.sshService.loadProfiles();
    }
  }

  private async handleTestReachability(): Promise<void> {
    if (!this.selectedProfile || !this.sshService) {
      return;
    }
    this.isTesting = true;
    this.testResult = 'Checking DNS and network route...';
    const reachable: boolean = await this.sshService.testReachability(
      this.selectedProfile.host,
      this.selectedProfile.port
    );
    this.isTesting = false;
    this.testResult = reachable
      ? '✓ Host is reachable over current network connection.'
      : '✕ Host lookup or connection failed.';
  }

  private async handleSaveProfile(): Promise<void> {
    if (this.formName.trim().length === 0 || this.formHost.trim().length === 0) {
      return;
    }
    const newP: SSHHostProfile = {
      id: `prof_${Date.now()}`,
      name: this.formName.trim(),
      host: this.formHost.trim(),
      port: parseInt(this.formPort) || 22,
      username: this.formUser.trim() || 'root',
      authType: 'password'
    };
    this.profiles.push(newP);
    if (this.sshService) {
      await this.sshService.saveProfiles(this.profiles);
    }
    this.isAdding = false;
    this.formName = '';
    this.formHost = '';
  }

  private async handleDeleteProfile(p: SSHHostProfile): Promise<void> {
    const idx: number = this.profiles.findIndex((item: SSHHostProfile) => item.id === p.id);
    if (idx >= 0) {
      this.profiles.splice(idx, 1);
      if (this.selectedProfile?.id === p.id) {
        this.selectedProfile = undefined;
      }
      if (this.sshService) {
        await this.sshService.saveProfiles(this.profiles);
      }
    }
  }

  build() {
    Row() {
      // Left side: Profiles list
      Column() {
        Row() {
          Text('SSH Host Profiles')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.theme.foreground)

          Blank()

          Button('+ New Host')
            .fontSize(12)
            .height(28)
            .padding({ left: 8, right: 8 })
            .backgroundColor(this.theme.accent)
            .fontColor('#FFFFFF')
            .borderRadius(4)
            .onClick(() => {
              this.isAdding = !this.isAdding;
            })
        }
        .width('100%')
        .padding(12)
        .backgroundColor(this.theme.black)

        if (this.isAdding) {
          Column({ space: 6 }) {
            TextInput({ placeholder: 'Profile Name (e.g. Prod Server)', text: this.formName })
              .fontSize(12)
              .height(30)
              .onChange((v: string) => { this.formName = v; })
            TextInput({ placeholder: 'Host/IP (e.g. 192.168.1.100)', text: this.formHost })
              .fontSize(12)
              .height(30)
              .onChange((v: string) => { this.formHost = v; })
            Row({ space: 6 }) {
              TextInput({ placeholder: 'Port', text: this.formPort })
                .fontSize(12)
                .height(30)
                .width(80)
                .onChange((v: string) => { this.formPort = v; })
              TextInput({ placeholder: 'Username', text: this.formUser })
                .fontSize(12)
                .height(30)
                .layoutWeight(1)
                .onChange((v: string) => { this.formUser = v; })
            }
            Button('Save Profile')
              .fontSize(12)
              .height(28)
              .backgroundColor(this.theme.green)
              .fontColor('#FFFFFF')
              .onClick(() => {
                this.handleSaveProfile();
              })
          }
          .padding(8)
          .backgroundColor(this.theme.black)
        }

        List({ space: 6 }) {
          ForEach(this.profiles, (p: SSHHostProfile) => {
            ListItem() {
              Row() {
                Column({ space: 2 }) {
                  Text(p.name)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.theme.foreground)
                  Text(`${p.username}@${p.host}:${p.port}`)
                    .fontSize(11)
                    .fontFamily('monospace')
                    .fontColor(this.theme.cyan)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button('🗑')
                  .fontSize(11)
                  .height(22)
                  .width(22)
                  .backgroundColor('transparent')
                  .fontColor(this.theme.red)
                  .onClick(() => {
                    this.handleDeleteProfile(p);
                  })
              }
              .width('100%')
              .padding(10)
              .borderRadius(4)
              .backgroundColor(this.selectedProfile?.id === p.id ? this.theme.black : 'transparent')
              .onClick(() => {
                this.selectedProfile = p;
                this.testResult = '';
              })
            }
          }, (item: SSHHostProfile) => item.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding(8)
      }
      .width(360)
      .height('100%')
      .backgroundColor(this.theme.background)

      Divider()
        .vertical(true)
        .strokeWidth(1)
        .color(this.theme.black)

      // Right side: Detail & Actions
      Column() {
        if (this.selectedProfile) {
          Column({ space: 14 }) {
            Row() {
              Column({ space: 4 }) {
                Text(this.selectedProfile.name)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.theme.foreground)
                Text(`ssh ${this.selectedProfile.username}@${this.selectedProfile.host} -p ${this.selectedProfile.port}`)
                  .fontSize(12)
                  .fontFamily('monospace')
                  .fontColor(this.theme.blue)
              }
              .alignItems(HorizontalAlign.Start)

              Blank()

              Button('Connect in Terminal')
                .fontSize(13)
                .height(32)
                .padding({ left: 14, right: 14 })
                .backgroundColor(this.theme.accent)
                .fontColor('#FFFFFF')
                .borderRadius(4)
                .onClick(() => {
                  if (this.selectedProfile) {
                    this.onConnect(`ssh -p ${this.selectedProfile.port} ${this.selectedProfile.username}@${this.selectedProfile.host}`);
                  }
                })
            }
            .width('100%')

            Divider()
              .color(this.theme.black)

            Row({ space: 12 }) {
              Button(this.isTesting ? 'Testing...' : 'Test Reachability')
                .fontSize(12)
                .height(30)
                .backgroundColor(this.theme.black)
                .fontColor(this.theme.foreground)
                .borderRadius(4)
                .enabled(!this.isTesting)
                .onClick(() => {
                  this.handleTestReachability();
                })

              if (this.testResult.length > 0) {
                Text(this.testResult)
                  .fontSize(12)
                  .fontColor(this.testResult.startsWith('✓') ? this.theme.green : this.theme.red)
              }
            }
          }
          .width('100%')
          .padding(20)
          .alignItems(HorizontalAlign.Start)
        } else {
          Column({ space: 8 }) {
            Text('🖥')
              .fontSize(36)
            Text('Select an SSH profile to view details or connect')
              .fontSize(14)
              .fontColor(this.theme.white)
          }
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .width('100%')
          .height('100%')
        }
      }
      .layoutWeight(1)
      .height('100%')
      .backgroundColor(this.theme.background)
    }
    .width('100%')
    .height('100%')
  }
}
