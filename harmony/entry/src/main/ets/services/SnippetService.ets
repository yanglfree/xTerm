import { SnippetCategory } from '../models/SnippetModels';

export class SnippetService {
  private categories: SnippetCategory[] = [];

  constructor() {
    this.initDefaultSnippets();
  }

  getCategories(): SnippetCategory[] {
    return this.categories;
  }

  private initDefaultSnippets(): void {
    this.categories = [
      {
        id: 'git',
        name: 'Git Version Control',
        items: [
          {
            id: 'git_status',
            title: 'Git Status',
            command: 'git status',
            description: 'Show working tree status and branch'
          },
          {
            id: 'git_log',
            title: 'Git Log One-line',
            command: 'git log --oneline -n 10',
            description: 'View recent commits in compact format'
          },
          {
            id: 'git_branch',
            title: 'List Branches',
            command: 'git branch -a',
            description: 'Show all local and remote branches'
          },
          {
            id: 'git_diff',
            title: 'Git Diff',
            command: 'git diff',
            description: 'Show unstaged changes'
          },
          {
            id: 'git_pull',
            title: 'Pull & Rebase',
            command: 'git pull --rebase origin main',
            description: 'Fetch and rebase on upstream main'
          }
        ]
      },
      {
        id: 'docker',
        name: 'Docker & Containers',
        items: [
          {
            id: 'docker_ps',
            title: 'List Containers',
            command: 'docker ps -a',
            description: 'List all running and exited containers'
          },
          {
            id: 'docker_up',
            title: 'Compose Up',
            command: 'docker compose up -d',
            description: 'Start services in background daemon mode'
          },
          {
            id: 'docker_logs',
            title: 'Follow Logs',
            command: 'docker logs -f --tail 100 app_service',
            description: 'Stream live container logs'
          },
          {
            id: 'docker_df',
            title: 'Disk Usage',
            command: 'docker system df',
            description: 'Show docker disk usage across images/volumes'
          }
        ]
      },
      {
        id: 'system',
        name: 'System Diagnostics',
        items: [
          {
            id: 'sys_uname',
            title: 'System Information',
            command: 'uname -a',
            description: 'Display kernel and architecture info'
          },
          {
            id: 'sys_uptime',
            title: 'Uptime & Load',
            command: 'uptime',
            description: 'Show system uptime and load average'
          },
          {
            id: 'sys_env',
            title: 'Environment Variables',
            command: 'env',
            description: 'Dump all active environment variables'
          },
          {
            id: 'sys_whoami',
            title: 'Current User',
            command: 'whoami',
            description: 'Print current effective user id'
          }
        ]
      },
      {
        id: 'network',
        name: 'Network & API Tools',
        items: [
          {
            id: 'net_curl_head',
            title: 'HTTP Headers (curl -I)',
            command: 'curl -I https://api.github.com',
            description: 'Fetch HTTP response status and headers only'
          },
          {
            id: 'net_ipinfo',
            title: 'Public IP Info',
            command: 'curl https://ipinfo.io/json',
            description: 'Query IP geolocation and ASN data'
          },
          {
            id: 'net_ping',
            title: 'DNS / Ping Test',
            command: 'ping 8.8.8.8',
            description: 'Test network reachability to Google DNS'
          }
        ]
      },
      {
        id: 'harmony',
        name: 'HarmonyOS Development',
        items: [
          {
            id: 'hdc_targets',
            title: 'List Connected Targets',
            command: 'hdc list targets',
            description: 'Show active HarmonyOS devices and emulators'
          },
          {
            id: 'bm_dump',
            title: 'Dump Installed Bundles',
            command: 'bm dump -a',
            description: 'Inspect installed package bundle metadata'
          },
          {
            id: 'param_get',
            title: 'System Parameter Query',
            command: 'param get const.product.name',
            description: 'Query device model and hardware product name'
          }
        ]
      }
    ];
  }
}
