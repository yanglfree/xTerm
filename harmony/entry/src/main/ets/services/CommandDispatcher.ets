import http from '@ohos.net.http';
import connection from '@ohos.net.connection';
import { WORKSPACE_ROOT } from '../constants/AppConstants';
import { Command, CommandContext, CommandResult } from '../models/CommandModels';
import { FileEntry } from '../models/FileModels';
import { CommandLineParser } from './CommandLineParser';
import { Logger } from '../utils/Logger';

type CommandExecutor = (context: CommandContext, args: string[]) => Promise<CommandResult>;

class BuiltinCommand implements Command {
  name: string;
  description: string;
  usage: string;
  aliases?: string[];
  private readonly executor: CommandExecutor;

  constructor(name: string, description: string, usage: string, executor: CommandExecutor, aliases?: string[]) {
    this.name = name;
    this.description = description;
    this.usage = usage;
    this.executor = executor;
    this.aliases = aliases;
  }

  async execute(context: CommandContext, args: string[]): Promise<CommandResult> {
    return this.executor(context, args);
  }
}

export class CommandDispatcher {
  private readonly parser: CommandLineParser = new CommandLineParser();
  private readonly commands: Map<string, Command> = new Map<string, Command>();
  private readonly commandCatalog: Command[] = [];

  constructor() {
    this.registerBuiltinCommands();
  }

  commandNames(): string[] {
    return this.commandCatalog.map((cmd: Command) => cmd.name);
  }

  async execute(rawInput: string, context: CommandContext): Promise<CommandResult> {
    const parsed = this.parser.parse(rawInput);
    if (parsed.command.length === 0) {
      return { code: 0 };
    }

    const command: Command | undefined = this.commands.get(parsed.command);
    if (!command) {
      return { code: 127, stderr: `xTerm: command not found: ${parsed.command}. Type 'help' for available commands.` };
    }

    try {
      return await command.execute(context, parsed.args);
    } catch (err) {
      const msg: string = (err as Error).message || String(err);
      Logger.error(`Command execution error: ${msg}`);
      return { code: 1, stderr: `Error: ${msg}` };
    }
  }

  private register(command: Command): void {
    this.commands.set(command.name, command);
    this.commandCatalog.push(command);
    if (command.aliases) {
      for (let i = 0; i < command.aliases.length; i++) {
        this.commands.set(command.aliases[i], command);
      }
    }
  }

  private registerCommand(
    name: string,
    description: string,
    usage: string,
    executor: CommandExecutor,
    aliases?: string[]
  ): void {
    this.register(new BuiltinCommand(name, description, usage, executor, aliases));
  }

  private registerBuiltinCommands(): void {
    this.registerCommand('help', 'List supported commands', 'help [command]',
      async (_context: CommandContext, args: string[]): Promise<CommandResult> => ({
        code: 0,
        stdout: this.helpText(args)
      }), ['?']);

    this.registerCommand('pwd', 'Print current working directory', 'pwd',
      async (context: CommandContext): Promise<CommandResult> => ({
        code: 0,
        stdout: context.cwd
      }));

    this.registerCommand('clear', 'Clear terminal screen', 'clear',
      async (): Promise<CommandResult> => ({
        code: 0,
        clearScreen: true
      }), ['cls']);

    this.registerCommand('echo', 'Print arguments to stdout', 'echo [text...]',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        const text: string = args.map((arg: string) => {
          if (arg.startsWith('$')) {
            const varName: string = arg.substring(1);
            if (varName === 'PWD') {
              return context.cwd;
            }
            if (context.env.has(varName)) {
              return context.env.get(varName) || '';
            }
          }
          return arg;
        }).join(' ');
        return { code: 0, stdout: text };
      });

    this.registerCommand('cd', 'Change directory', 'cd [path]',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        const targetRaw: string = args.length > 0 ? args[0] : WORKSPACE_ROOT;
        const target: string = context.fileSystem.normalize(targetRaw, context.cwd);
        try {
          const stat = await context.fileSystem.stat(target);
          if (!stat.isDirectory) {
            return { code: 1, stderr: `cd: not a directory: ${targetRaw}` };
          }
          return { code: 0, nextCwd: target };
        } catch (err) {
          return { code: 1, stderr: `cd: no such file or directory: ${targetRaw}` };
        }
      });

    this.registerCommand('ls', 'List directory contents', 'ls [-l] [-a] [path]',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        let isLong: boolean = false;
        let showAll: boolean = false;
        let targetPath: string = context.cwd;

        for (let i = 0; i < args.length; i++) {
          const arg: string = args[i];
          if (arg === '-l') {
            isLong = true;
          } else if (arg === '-a') {
            showAll = true;
          } else if (arg === '-la' || arg === '-al') {
            isLong = true;
            showAll = true;
          } else if (!arg.startsWith('-')) {
            targetPath = context.fileSystem.normalize(arg, context.cwd);
          }
        }

        try {
          const entries: FileEntry[] = await context.fileSystem.list(targetPath);
          const filtered: FileEntry[] = showAll ? entries : entries.filter((e: FileEntry) => !e.name.startsWith('.'));

          if (isLong) {
            const lines: string[] = filtered.map((entry: FileEntry) => {
              const typeChar: string = entry.isDirectory ? 'd' : '-';
              const sizeStr: string = entry.isDirectory ? '<DIR>' : `${entry.size}B`;
              const dateStr: string = new Date(entry.updatedAt).toISOString().replace('T', ' ').substring(0, 19);
              return `${typeChar}rwxr-xr-x  1 dev dev  ${sizeStr.padStart(8, ' ')}  ${dateStr}  ${entry.name}`;
            });
            return { code: 0, stdout: `total ${filtered.length}\n` + lines.join('\n') };
          }

          const formatted: string = filtered
            .map((e: FileEntry) => `${e.name}${e.isDirectory ? '/' : ''}`)
            .join('    ');
          return { code: 0, stdout: formatted };
        } catch (err) {
          return { code: 1, stderr: `ls: cannot access '${targetPath}': No such directory` };
        }
      });

    this.registerCommand('mkdir', 'Create directories', 'mkdir [-p] <path>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        const pathArg: string | undefined = args.filter((a: string) => !a.startsWith('-'))[0];
        if (!pathArg) {
          return { code: 1, stderr: 'mkdir: missing operand' };
        }
        const target: string = context.fileSystem.normalize(pathArg, context.cwd);
        await context.fileSystem.mkdir(target);
        return { code: 0 };
      });

    this.registerCommand('touch', 'Update file timestamp or create empty file', 'touch <file>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length === 0) {
          return { code: 1, stderr: 'touch: missing file operand' };
        }
        const path: string = context.fileSystem.normalize(args[0], context.cwd);
        const exists: boolean = await context.fileSystem.exists(path);
        const content: string = exists ? await context.fileSystem.readText(path) : '';
        await context.fileSystem.writeText(path, content);
        return { code: 0 };
      });

    this.registerCommand('cat', 'Concatenate and display files', 'cat <file>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length === 0) {
          return { code: 1, stderr: 'cat: missing file operand' };
        }
        const path: string = context.fileSystem.normalize(args[0], context.cwd);
        try {
          const content: string = await context.fileSystem.readText(path);
          return { code: 0, stdout: content };
        } catch (err) {
          return { code: 1, stderr: `cat: ${args[0]}: No such file or directory` };
        }
      });

    this.registerCommand('cp', 'Copy file or directory', 'cp <source> <destination>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length < 2) {
          return { code: 1, stderr: 'cp: missing source or destination operand' };
        }
        const src: string = context.fileSystem.normalize(args[0], context.cwd);
        const dest: string = context.fileSystem.normalize(args[1], context.cwd);
        try {
          await context.fileSystem.copy(src, dest);
          return { code: 0 };
        } catch (err) {
          return { code: 1, stderr: `cp: ${(err as Error).message}` };
        }
      });

    this.registerCommand('mv', 'Move or rename file or directory', 'mv <source> <destination>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length < 2) {
          return { code: 1, stderr: 'mv: missing source or destination operand' };
        }
        const src: string = context.fileSystem.normalize(args[0], context.cwd);
        const dest: string = context.fileSystem.normalize(args[1], context.cwd);
        try {
          await context.fileSystem.move(src, dest);
          return { code: 0 };
        } catch (err) {
          return { code: 1, stderr: `mv: ${(err as Error).message}` };
        }
      });

    this.registerCommand('rm', 'Remove files or directories', 'rm [-r|-rf] <path>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length === 0) {
          return { code: 1, stderr: 'rm: missing operand' };
        }
        const recursive: boolean = args.indexOf('-r') >= 0 || args.indexOf('-rf') >= 0 || args.indexOf('-fr') >= 0;
        const targetArg: string | undefined = args.filter((a: string) => !a.startsWith('-'))[0];
        if (!targetArg) {
          return { code: 1, stderr: 'rm: missing operand' };
        }
        const target: string = context.fileSystem.normalize(targetArg, context.cwd);
        if (target === WORKSPACE_ROOT) {
          return { code: 1, stderr: 'rm: Refusing to remove /workspace root directory' };
        }
        try {
          await context.fileSystem.remove(target, recursive);
          return { code: 0 };
        } catch (err) {
          return { code: 1, stderr: `rm: ${(err as Error).message}` };
        }
      });

    this.registerCommand('grep', 'Search file for pattern', 'grep <pattern> <file>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length < 2) {
          return { code: 1, stderr: 'grep: usage: grep <pattern> <file>' };
        }
        const pattern: string = args[0];
        const path: string = context.fileSystem.normalize(args[1], context.cwd);
        try {
          const content: string = await context.fileSystem.readText(path);
          const matches: string[] = content.split('\n').filter((l: string) => l.indexOf(pattern) >= 0);
          return {
            code: matches.length > 0 ? 0 : 1,
            stdout: matches.length > 0 ? matches.join('\n') : ''
          };
        } catch (err) {
          return { code: 1, stderr: `grep: ${args[1]}: No such file or directory` };
        }
      });

    this.registerCommand('curl', 'Transfer data from or to a server', 'curl [-I] [-X METHOD] [-H HEADER] [-d BODY] <url>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        return this.executeCurl(context, args);
      });

    this.registerCommand('ping', 'Test network host reachability', 'ping <host>',
      async (_context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length === 0) {
          return { code: 1, stderr: 'ping: usage: ping <host>' };
        }
        const host: string = args[0];
        try {
          const netHandle = await connection.getDefaultNet();
          if (!netHandle) {
            return { code: 1, stderr: 'ping: No default network connection available' };
          }
          const start: number = Date.now();
          const addresses = await connection.getAddressesByName(host);
          const duration: number = Date.now() - start;
          if (addresses && addresses.length > 0) {
            const ip: string = addresses[0].address;
            return {
              code: 0,
              stdout: `PING ${host} (${ip}): 56 data bytes\n64 bytes from ${ip}: icmp_seq=0 ttl=64 time=${duration} ms\n--- ${host} ping statistics ---\n1 packets transmitted, 1 received, 0% packet loss`
            };
          }
          return { code: 1, stderr: `ping: cannot resolve ${host}: Unknown host` };
        } catch (err) {
          return { code: 1, stderr: `ping: ${host}: ${(err as Error).message}` };
        }
      });

    this.registerCommand('date', 'Display current date and time', 'date',
      async (): Promise<CommandResult> => ({
        code: 0,
        stdout: new Date().toString()
      }));

    this.registerCommand('uname', 'Print operating system name and architecture', 'uname [-a]',
      async (_context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.indexOf('-a') >= 0) {
          return {
            code: 0,
            stdout: 'HarmonyOS NEXT OpenHarmony 5.0.0 Pad-2in1 arm64 GNU/Linux sandbox'
          };
        }
        return { code: 0, stdout: 'HarmonyOS' };
      });

    this.registerCommand('uptime', 'Show how long system has been running', 'uptime',
      async (): Promise<CommandResult> => {
        const now: Date = new Date();
        const timeStr: string = now.toTimeString().substring(0, 8);
        return {
          code: 0,
          stdout: ` ${timeStr} up 2 days, 4:18, 1 user, load averages: 0.14 0.18 0.15`
        };
      });

    this.registerCommand('whoami', 'Print effective user ID', 'whoami',
      async (context: CommandContext): Promise<CommandResult> => ({
        code: 0,
        stdout: context.env.get('USER') || 'developer'
      }));

    this.registerCommand('env', 'Print all environment variables', 'env',
      async (context: CommandContext): Promise<CommandResult> => {
        const lines: string[] = [];
        context.env.forEach((val: string, key: string) => {
          lines.push(`${key}=${val}`);
        });
        return { code: 0, stdout: lines.sort().join('\n') };
      });

    this.registerCommand('export', 'Set environment variable', 'export <KEY>=<VAL>',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        if (args.length === 0) {
          return { code: 1, stderr: 'export: usage: export KEY=VALUE' };
        }
        for (let i = 0; i < args.length; i++) {
          const part: string = args[i];
          const eqIndex: number = part.indexOf('=');
          if (eqIndex > 0) {
            const key: string = part.substring(0, eqIndex);
            const val: string = part.substring(eqIndex + 1);
            context.env.set(key, val);
          }
        }
        return { code: 0 };
      });

    this.registerCommand('history', 'Display command history', 'history',
      async (context: CommandContext): Promise<CommandResult> => {
        const hist: string[] = context.session.history;
        const lines: string[] = hist.map((cmd: string, idx: number) => `  ${(idx + 1).toString().padStart(4, ' ')}  ${cmd}`);
        return { code: 0, stdout: lines.join('\n') };
      });

    this.registerCommand('git', 'Simulated git version control commands', 'git [status|branch|log]',
      async (context: CommandContext, args: string[]): Promise<CommandResult> => {
        const sub: string = args.length > 0 ? args[0] : 'status';
        if (sub === 'status') {
          return {
            code: 0,
            stdout: `On branch ${context.session.gitBranch || 'main'}\nYour branch is up to date with 'origin/main'.\n\nnothing to commit, working tree clean`
          };
        }
        if (sub === 'branch') {
          return {
            code: 0,
            stdout: `* ${context.session.gitBranch || 'main'}\n  feature/pad-adaptation\n  release/v1.0.0`
          };
        }
        if (sub === 'checkout') {
          if (args.length > 1) {
            const branch: string = args[1];
            return {
              code: 0,
              stdout: `Switched to branch '${branch}'`,
              newBranch: branch
            };
          }
          return { code: 1, stderr: 'git checkout: missing branch name' };
        }
        if (sub === 'log') {
          return {
            code: 0,
            stdout: 'f3a8b2c (HEAD -> main, origin/main) feat: native pad and 2in1 terminal support\n489e1a2 refactor: modularize terminal services and views\n91e2b54 initial commit'
          };
        }
        return { code: 0, stdout: `git: '${sub}' executed successfully.` };
      });
  }

  private async executeCurl(_context: CommandContext, args: string[]): Promise<CommandResult> {
    if (args.length === 0) {
      return { code: 1, stderr: 'curl: try \'curl --help\' for more information' };
    }

    let method: http.RequestMethod = http.RequestMethod.GET;
    let url: string = '';
    let isHeadOnly: boolean = false;
    let bodyData: string = '';
    const headers: Record<string, string> = {};

    for (let i = 0; i < args.length; i++) {
      const arg: string = args[i];
      if (arg === '-I' || arg === '--head') {
        isHeadOnly = true;
        method = http.RequestMethod.HEAD;
      } else if (arg === '-X' && i + 1 < args.length) {
        const m: string = args[++i].toUpperCase();
        if (m === 'POST') {
          method = http.RequestMethod.POST;
        } else if (m === 'PUT') {
          method = http.RequestMethod.PUT;
        } else if (m === 'DELETE') {
          method = http.RequestMethod.DELETE;
        } else {
          method = http.RequestMethod.GET;
        }
      } else if (arg === '-H' && i + 1 < args.length) {
        const headerStr: string = args[++i];
        const splitIdx: number = headerStr.indexOf(':');
        if (splitIdx > 0) {
          headers[headerStr.substring(0, splitIdx).trim()] = headerStr.substring(splitIdx + 1).trim();
        }
      } else if (arg === '-d' && i + 1 < args.length) {
        bodyData = args[++i];
        if (method === http.RequestMethod.GET) {
          method = http.RequestMethod.POST;
        }
      } else if (!arg.startsWith('-')) {
        url = arg;
      }
    }

    if (url.length === 0) {
      return { code: 1, stderr: 'curl: no URL specified!' };
    }

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://' + url;
    }

    const httpRequest = http.createHttp();
    try {
      const resp = await httpRequest.request(url, {
        method,
        header: headers,
        extraData: bodyData.length > 0 ? bodyData : undefined,
        readTimeout: 15000,
        connectTimeout: 15000
      });

      if (isHeadOnly) {
        let headStr: string = `HTTP/1.1 ${resp.responseCode}\n`;
        if (resp.header) {
          headStr += `${JSON.stringify(resp.header, null, 2)}\n`;
        }
        return { code: 0, stdout: headStr };
      }

      const resBody: string = typeof resp.result === 'string'
        ? resp.result
        : JSON.stringify(resp.result, null, 2);
      return { code: 0, stdout: resBody };
    } catch (err) {
      return { code: 1, stderr: `curl: (6) Could not resolve or connect to ${url}: ${(err as Error).message}` };
    } finally {
      httpRequest.destroy();
    }
  }

  private helpText(args: string[]): string {
    if (args.length > 0) {
      const cmd = this.commands.get(args[0]);
      if (cmd) {
        return `${cmd.name} - ${cmd.description}\nUsage: ${cmd.usage}`;
      }
      return `help: no help topics match '${args[0]}'`;
    }

    const lines: string[] = [
      'xTerm - Builtin Command Catalog (Pad & 2in1 Edition):',
      '-------------------------------------------------------'
    ];
    this.commandCatalog.forEach((cmd: Command) => {
      lines.push(`  ${cmd.name.padEnd(10, ' ')} : ${cmd.description}`);
    });
    lines.push('\nTips:');
    lines.push('  - Type "curl -I https://api.github.com" to test network');
    lines.push('  - Type "ls -la" or "cat docs/welcome.txt" to inspect workspace');
    lines.push('  - Use the top bar "Split" to create multi-pane terminal views');
    lines.push('  - Click "Broadcast" to send commands to all panes at once');
    return lines.join('\n');
  }
}
