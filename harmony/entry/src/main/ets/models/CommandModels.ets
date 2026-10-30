import { AppFileSystem } from './FileModels';
import { TerminalSession } from './TerminalModels';

export interface CommandContext {
  cwd: string;
  fileSystem: AppFileSystem;
  session: TerminalSession;
  env: Map<string, string>;
}

export interface CommandResult {
  code: number;
  stdout?: string;
  stderr?: string;
  nextCwd?: string;
  clearScreen?: boolean;
  newBranch?: string;
}

export interface Command {
  name: string;
  description: string;
  usage: string;
  aliases?: string[];
  execute(context: CommandContext, args: string[]): Promise<CommandResult>;
}

export interface ParsedCommandLine {
  command: string;
  args: string[];
  raw: string;
}
