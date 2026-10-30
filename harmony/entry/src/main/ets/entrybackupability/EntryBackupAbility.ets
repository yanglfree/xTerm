import BackupExtensionAbility, { BundleVersion } from '@ohos.application.BackupExtensionAbility';
import { Logger } from '../utils/Logger';

export default class EntryBackupAbility extends BackupExtensionAbility {
  async onBackup(): Promise<void> {
    Logger.info('xTerm onBackup');
  }

  async onRestore(bundleVersion: BundleVersion): Promise<void> {
    Logger.info(`xTerm onRestore version: ${bundleVersion.name}`);
  }
}
