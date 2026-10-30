import { FileEntry } from '../models/FileModels';
import { ThemeConfig } from '../models/TerminalModels';
import { AppFileSystemRepository } from '../repositories/AppFileSystemRepository';
import { PathResolver } from '../utils/PathResolver';

@Component
export struct FileBrowserView {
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
  fileSystem: AppFileSystemRepository = new AppFileSystemRepository();
  @State currentPath: string = '/workspace';
  @State entries: FileEntry[] = [];
  @State selectedFile?: FileEntry = undefined;
  @State previewContent: string = '';
  @State newFileName: string = '';
  @State isCreatingFile: boolean = false;
  onOpenFileInTerminal: (path: string) => void = () => {};

  async aboutToAppear(): Promise<void> {
    await this.refreshEntries();
  }

  async refreshEntries(): Promise<void> {
    try {
      this.entries = await this.fileSystem.list(this.currentPath);
    } catch (err) {
      this.entries = [];
    }
  }

  async navigateTo(path: string): Promise<void> {
    this.currentPath = this.fileSystem.normalize(path);
    this.selectedFile = undefined;
    this.previewContent = '';
    await this.refreshEntries();
  }

  async openEntry(entry: FileEntry): Promise<void> {
    if (entry.isDirectory) {
      await this.navigateTo(entry.path);
    } else {
      this.selectedFile = entry;
      try {
        this.previewContent = await this.fileSystem.readText(entry.path);
      } catch (err) {
        this.previewContent = `[Failed to read file: ${(err as Error).message}]`;
      }
    }
  }

  async createNewFile(): Promise<void> {
    if (this.newFileName.trim().length === 0) {
      return;
    }
    const targetPath: string = `${this.currentPath}/${this.newFileName.trim()}`;
    await this.fileSystem.writeText(targetPath, '');
    this.newFileName = '';
    this.isCreatingFile = false;
    await this.refreshEntries();
  }

  async deleteEntry(entry: FileEntry): Promise<void> {
    await this.fileSystem.remove(entry.path, true);
    if (this.selectedFile?.path === entry.path) {
      this.selectedFile = undefined;
      this.previewContent = '';
    }
    await this.refreshEntries();
  }

  build() {
    Row() {
      // Left side: File Explorer List
      Column() {
        // Path toolbar
        Row({ space: 8 }) {
          Button('⬆ Up')
            .fontSize(12)
            .height(28)
            .padding({ left: 8, right: 8 })
            .backgroundColor(this.theme.black)
            .fontColor(this.theme.foreground)
            .borderRadius(4)
            .enabled(this.currentPath !== '/workspace')
            .onClick(() => {
              const idx: number = this.currentPath.lastIndexOf('/');
              if (idx > 0) {
                this.navigateTo(this.currentPath.substring(0, idx));
              }
            })

          Text(PathResolver.abbreviate(this.currentPath))
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(this.theme.blue)
            .layoutWeight(1)
            .maxLines(1)

          Button('+ File')
            .fontSize(12)
            .height(28)
            .padding({ left: 8, right: 8 })
            .backgroundColor(this.theme.black)
            .fontColor(this.theme.green)
            .borderRadius(4)
            .onClick(() => {
              this.isCreatingFile = !this.isCreatingFile;
            })

          Button('↻')
            .fontSize(14)
            .height(28)
            .width(28)
            .backgroundColor(this.theme.black)
            .fontColor(this.theme.foreground)
            .borderRadius(4)
            .onClick(() => {
              this.refreshEntries();
            })
        }
        .width('100%')
        .padding(8)
        .backgroundColor(this.theme.black)

        if (this.isCreatingFile) {
          Row({ space: 6 }) {
            TextInput({ placeholder: 'file.txt', text: this.newFileName })
              .fontSize(12)
              .height(28)
              .layoutWeight(1)
              .backgroundColor(this.theme.background)
              .fontColor(this.theme.foreground)
              .onChange((v: string) => {
                this.newFileName = v;
              })
              .onSubmit(() => {
                this.createNewFile();
              })

            Button('Create')
              .fontSize(12)
              .height(28)
              .backgroundColor(this.theme.accent)
              .fontColor('#FFFFFF')
              .onClick(() => {
                this.createNewFile();
              })
          }
          .padding(8)
          .width('100%')
          .backgroundColor(this.theme.black)
        }

        // List of entries
        List({ space: 4 }) {
          ForEach(this.entries, (entry: FileEntry) => {
            ListItem() {
              Row() {
                Row({ space: 8 }) {
                  Text(entry.isDirectory ? '📁' : '📄')
                    .fontSize(14)
                  Text(entry.name)
                    .fontSize(13)
                    .fontFamily('monospace')
                    .fontColor(entry.isDirectory ? this.theme.cyan : this.theme.foreground)
                    .fontWeight(entry.isDirectory ? FontWeight.Bold : FontWeight.Normal)
                }
                .layoutWeight(1)

                if (!entry.isDirectory) {
                  Text(`${entry.size}B`)
                    .fontSize(11)
                    .fontFamily('monospace')
                    .fontColor(this.theme.white)
                    .margin({ right: 8 })
                }

                Button('🗑')
                  .fontSize(11)
                  .height(22)
                  .width(22)
                  .backgroundColor('transparent')
                  .fontColor(this.theme.red)
                  .onClick(() => {
                    this.deleteEntry(entry);
                  })
              }
              .width('100%')
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .borderRadius(4)
              .backgroundColor(this.selectedFile?.path === entry.path ? this.theme.black : 'transparent')
              .onClick(() => {
                this.openEntry(entry);
              })
            }
          }, (item: FileEntry) => item.path)
        }
        .layoutWeight(1)
        .width('100%')
        .padding(6)
      }
      .width(360)
      .height('100%')
      .backgroundColor(this.theme.background)

      Divider()
        .vertical(true)
        .strokeWidth(1)
        .color(this.theme.black)

      // Right side: File Preview & Action
      Column() {
        if (this.selectedFile) {
          Row() {
            Column({ space: 2 }) {
              Text(this.selectedFile.name)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.foreground)
              Text(`${PathResolver.abbreviate(this.selectedFile.path)} (${this.selectedFile.size} bytes)`)
                .fontSize(11)
                .fontColor(this.theme.white)
            }
            .alignItems(HorizontalAlign.Start)

            Blank()

            Button('Run in Terminal')
              .fontSize(12)
              .height(28)
              .padding({ left: 10, right: 10 })
              .backgroundColor(this.theme.accent)
              .fontColor('#FFFFFF')
              .borderRadius(4)
              .onClick(() => {
                if (this.selectedFile) {
                  this.onOpenFileInTerminal(this.selectedFile.path);
                }
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor(this.theme.black)

          Scroll() {
            Text(this.previewContent)
              .fontSize(13)
              .fontFamily('monospace')
              .fontColor(this.theme.foreground)
              .padding(12)
              .copyOption(CopyOptions.LocalDevice)
          }
          .layoutWeight(1)
          .width('100%')
          .align(Alignment.TopStart)
        } else {
          Column({ space: 8 }) {
            Text('📄')
              .fontSize(36)
            Text('Select a file to preview its contents')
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
