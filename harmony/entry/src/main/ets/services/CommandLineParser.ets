import { ParsedCommandLine } from '../models/CommandModels';

export class CommandLineParser {
  parse(rawInput: string): ParsedCommandLine {
    const raw: string = rawInput.trim();
    if (raw.length === 0) {
      return { command: '', args: [], raw: '' };
    }

    const tokens: string[] = [];
    let currentToken: string = '';
    let inSingleQuote: boolean = false;
    let inDoubleQuote: boolean = false;
    let isEscaped: boolean = false;

    for (let i = 0; i < raw.length; i++) {
      const char: string = raw[i];

      if (isEscaped) {
        currentToken += char;
        isEscaped = false;
        continue;
      }

      if (char === '\\' && !inSingleQuote) {
        isEscaped = true;
        continue;
      }

      if (char === '\'' && !inDoubleQuote) {
        inSingleQuote = !inSingleQuote;
        continue;
      }

      if (char === '"' && !inSingleQuote) {
        inDoubleQuote = !inDoubleQuote;
        continue;
      }

      if ((char === ' ' || char === '\t') && !inSingleQuote && !inDoubleQuote) {
        if (currentToken.length > 0) {
          tokens.push(currentToken);
          currentToken = '';
        }
        continue;
      }

      currentToken += char;
    }

    if (currentToken.length > 0) {
      tokens.push(currentToken);
    }

    if (tokens.length === 0) {
      return { command: '', args: [], raw };
    }

    const command: string = tokens[0];
    const args: string[] = tokens.slice(1);
    return { command, args, raw };
  }
}
