import connection from '@ohos.net.connection';
import { AppFileSystem } from '../models/FileModels';
import { SSHConnectionHistory, SSHHostProfile } from '../models/SshModels';
import { Logger } from '../utils/Logger';

const SSH_CONFIG_PATH: string = '/workspace/.ssh_profiles.json';
const SSH_HISTORY_PATH: string = '/workspace/.ssh_history.json';

export class SshService {
  private fileSystem: AppFileSystem;

  constructor(fileSystem: AppFileSystem) {
    this.fileSystem = fileSystem;
  }

  async loadProfiles(): Promise<SSHHostProfile[]> {
    try {
      if (await this.fileSystem.exists(SSH_CONFIG_PATH)) {
        const text: string = await this.fileSystem.readText(SSH_CONFIG_PATH);
        const parsed: SSHHostProfile[] = JSON.parse(text) as SSHHostProfile[];
        if (Array.isArray(parsed)) {
          return parsed;
        }
      }
    } catch (err) {
      Logger.warn('Failed to load SSH profiles');
    }
    return [
      {
        id: 'default_server',
        name: 'Production Gateway',
        host: 'gateway.internal.net',
        port: 22,
        username: 'admin',
        authType: 'key',
        group: 'Infrastructure',
        notes: 'Primary bastion host'
      },
      {
        id: 'staging_server',
        name: 'Staging Cluster',
        host: 'staging.company.org',
        port: 2222,
        username: 'developer',
        authType: 'password',
        group: 'Development',
        notes: 'Testing environment'
      }
    ];
  }

  async saveProfiles(profiles: SSHHostProfile[]): Promise<void> {
    try {
      await this.fileSystem.writeText(SSH_CONFIG_PATH, JSON.stringify(profiles, null, 2));
    } catch (err) {
      Logger.error('Failed to save SSH profiles');
    }
  }

  async loadHistory(): Promise<SSHConnectionHistory[]> {
    try {
      if (await this.fileSystem.exists(SSH_HISTORY_PATH)) {
        const text: string = await this.fileSystem.readText(SSH_HISTORY_PATH);
        const parsed: SSHConnectionHistory[] = JSON.parse(text) as SSHConnectionHistory[];
        if (Array.isArray(parsed)) {
          return parsed;
        }
      }
    } catch (err) {
      Logger.warn('Failed to load SSH history');
    }
    return [];
  }

  async recordHistory(record: SSHConnectionHistory): Promise<void> {
    const list: SSHConnectionHistory[] = await this.loadHistory();
    list.unshift(record);
    if (list.length > 20) {
      list.pop();
    }
    try {
      await this.fileSystem.writeText(SSH_HISTORY_PATH, JSON.stringify(list, null, 2));
    } catch (err) {
      Logger.error('Failed to write SSH history');
    }
  }

  async testReachability(host: string, port: number): Promise<boolean> {
    try {
      const netHandle = await connection.getDefaultNet();
      if (!netHandle) {
        return false;
      }
      const addresses = await connection.getAddressesByName(host);
      return addresses !== undefined && addresses.length > 0;
    } catch (err) {
      Logger.warn(`Reachability check failed for ${host}:${port}`);
      return false;
    }
  }
}
