export interface SSHHostProfile {
  id: string;
  name: string;
  host: string;
  port: number;
  username: string;
  authType: 'password' | 'key';
  keyPath?: string;
  group?: string;
  notes?: string;
  lastConnected?: number;
}

export interface SSHConnectionHistory {
  id: string;
  profileId?: string;
  host: string;
  port: number;
  username: string;
  timestamp: number;
  success: boolean;
  message?: string;
}
