import { ThemeConfig } from '../models/TerminalModels';

export const WORKSPACE_ROOT: string = '/workspace';

export const DEFAULT_DIRECTORIES: string[] = [
  '/workspace/projects',
  '/workspace/docs',
  '/workspace/scripts',
  '/workspace/downloads'
];

export const AUXILIARY_KEYS: string[] = [
  'ESC', 'TAB', 'CTRL', 'ALT', '|', '~', '/', '-', '<', '>', '↑', '↓', 'CLEAR'
];

export const THEMES: ThemeConfig[] = [
  {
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
  },
  {
    name: 'Dracula',
    background: '#282A36',
    foreground: '#F8F8F2',
    cursorColor: '#BD93F9',
    accent: '#BD93F9',
    black: '#21222C',
    red: '#FF5555',
    green: '#50FA7B',
    yellow: '#F1FA8C',
    blue: '#BD93F9',
    magenta: '#FF79C6',
    cyan: '#8BE9FD',
    white: '#F8F8F2',
    isDark: true
  },
  {
    name: 'Solarized Dark',
    background: '#002B36',
    foreground: '#839496',
    cursorColor: '#268BD2',
    accent: '#2AA198',
    black: '#073642',
    red: '#DC322F',
    green: '#859900',
    yellow: '#B58900',
    blue: '#268BD2',
    magenta: '#D33682',
    cyan: '#2AA198',
    white: '#EEE8D5',
    isDark: true
  },
  {
    name: 'Solarized Light',
    background: '#FDF6E3',
    foreground: '#657B83',
    cursorColor: '#268BD2',
    accent: '#268BD2',
    black: '#073642',
    red: '#DC322F',
    green: '#859900',
    yellow: '#B58900',
    blue: '#268BD2',
    magenta: '#D33682',
    cyan: '#2AA198',
    white: '#FDF6E3',
    isDark: false
  },
  {
    name: 'Monokai Pro',
    background: '#2D2A2E',
    foreground: '#FCFCFA',
    cursorColor: '#FFD866',
    accent: '#FF6188',
    black: '#19181A',
    red: '#FF6188',
    green: '#A9DC76',
    yellow: '#FFD866',
    blue: '#78DCE8',
    magenta: '#AB9DF2',
    cyan: '#78DCE8',
    white: '#FCFCFA',
    isDark: true
  },
  {
    name: 'Retro CRT Green',
    background: '#0D1117',
    foreground: '#39FF14',
    cursorColor: '#39FF14',
    accent: '#39FF14',
    black: '#000000',
    red: '#FF3333',
    green: '#39FF14',
    yellow: '#CCFF00',
    blue: '#00E5FF',
    magenta: '#FF00FF',
    cyan: '#39FF14',
    white: '#D4FFD4',
    isDark: true
  },
  {
    name: 'xTerm Dark',
    background: '#121317',
    foreground: '#D7DAE0',
    cursorColor: '#4D78CC',
    accent: '#4D78CC',
    black: '#000000',
    red: '#CD3131',
    green: '#0DBC79',
    yellow: '#E5E510',
    blue: '#2472C8',
    magenta: '#BC3FBC',
    cyan: '#11A8CD',
    white: '#E5E5E5',
    isDark: true
  }
];
