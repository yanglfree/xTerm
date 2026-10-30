import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0x585445; // XTE (xTerm)
const TAG: string = 'xTerm';

export class Logger {
  static info(message: string): void {
    hilog.info(DOMAIN, TAG, '%{public}s', Logger.redact(message));
  }

  static warn(message: string): void {
    hilog.warn(DOMAIN, TAG, '%{public}s', Logger.redact(message));
  }

  static error(message: string): void {
    hilog.error(DOMAIN, TAG, '%{public}s', Logger.redact(message));
  }

  static redact(input: string): string {
    let result: string = input;
    const sensitiveKeys: string[] = ['token', 'password', 'authorization', 'privatekey', 'private_key'];
    for (let i = 0; i < sensitiveKeys.length; i++) {
      const key: string = sensitiveKeys[i];
      const pattern: RegExp = new RegExp(`${key}[^\\s]*\\s+[^\\s]+`, 'ig');
      result = result.replace(pattern, `${key}=<redacted>`);
    }
    return result;
  }
}
