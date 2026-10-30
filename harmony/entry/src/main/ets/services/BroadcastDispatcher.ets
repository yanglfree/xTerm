import { Logger } from '../utils/Logger';

export class BroadcastDispatcher {
  private isEnabled: boolean = false;

  isBroadcastActive(): boolean {
    return this.isEnabled;
  }

  toggle(): boolean {
    this.isEnabled = !this.isEnabled;
    Logger.info(`Broadcast mode toggled: ${this.isEnabled}`);
    return this.isEnabled;
  }

  setBroadcast(enabled: boolean): void {
    this.isEnabled = enabled;
  }
}
