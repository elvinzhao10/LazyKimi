import { lstatSync, realpathSync } from 'fs';
import path from 'path';
import { parseArgs } from 'node:util';
import { spawnSync } from 'child_process';
import { getPluginRoot } from '../lib/paths';
import { isObject } from '../lib/json';
import { DEFAULT_MCP_MODE, MCP_MODES, MCP_TOOL_SURFACE, EXPECTED_MCP_TOOLS, readMcpTemplate } from '../lib/mcp-validation';

const DASHBOARD_SERVER = 'lazykimi-status-dashboard';

export function run(args: string[]): number {
  if (args.includes('--help') || args.includes('-h')) {
    console.log(`Usage: lazykimi mcp [options]

Print the packaged MCP template or export a configuration for a selected project.

Options:
  --help, -h            Show this help message
  --json                Output JSON
  --project-root <dir>  Bind the JSON export to an absolute project directory
  --dashboard-only      Export a server limited to the dashboard lifecycle tool
  --eager-dashboard     Load that tool at session start (requires --dashboard-only)
  --mcp-mode <mode>     Profile mode for a bound export (default: orchestrated)`);
    return 0;
  }

  let data: unknown;
  let asJson: boolean;
  let dashboardOnly: boolean;
  let eagerDashboard: boolean;
  let python: string | undefined;
  try {
    const { values } = parseArgs({ args, options: {
      json: { type: 'boolean' }, 'project-root': { type: 'string' }, 'mcp-mode': { type: 'string' },
      'dashboard-only': { type: 'boolean' },
      'eager-dashboard': { type: 'boolean' },
    } });
    const project = values['project-root'];
    const mode = values['mcp-mode'] ?? DEFAULT_MCP_MODE;
    dashboardOnly = values['dashboard-only'] === true;
    eagerDashboard = values['eager-dashboard'] === true;
    if (eagerDashboard && !dashboardOnly) {
      console.error('lazykimi mcp: --eager-dashboard requires --dashboard-only.');
      return 1;
    }
    asJson = values.json === true || project !== undefined;
    let root: string | undefined;
    if (project !== undefined) {
      if (!path.isAbsolute(project) || !lstatSync(project).isDirectory()) {
        throw new Error('--project-root must be an absolute directory, not a symlink.');
      }
      root = realpathSync(project);
      const plugin = realpathSync(getPluginRoot());
      if (root === plugin || root.startsWith(plugin + path.sep)) {
        throw new Error('--project-root must identify a workspace outside the plugin.');
      }
    } else {
      if (dashboardOnly) throw new Error('--dashboard-only requires --project-root.');
      if (values['mcp-mode'] !== undefined) throw new Error('--mcp-mode requires --project-root.');
    }
    if (!MCP_MODES.includes(mode)) throw new Error(`Unsupported --mcp-mode: ${mode}`);
    data = readMcpTemplate(root, mode);
    if (root !== undefined) {
      const resolved = spawnSync('bash', ['-c',
        'source "$1"; [ -n "$LAZYKIMI_PYTHON_RESOLVED" ] && exec "$LAZYKIMI_PYTHON_RESOLVED" -c "$2"',
        'lazykimi-export', path.join(getPluginRoot(), 'scripts/lazykimi-python-resolver.sh'),
        'import os, sys; sys.exit("Python 3.10+ required") if sys.version_info < (3, 10) else print(os.path.abspath(sys.executable))',
      ], { encoding: 'utf8', timeout: 10000 });
      if (resolved.status !== 0 || !path.isAbsolute(resolved.stdout.trim())) {
        throw new Error('Project MCP export requires Python 3.10+; set LAZYKIMI_PYTHON to a compatible interpreter.');
      }
      python = resolved.stdout.trim();
    }
  } catch (error) {
    console.error(`lazykimi mcp: ${error instanceof Error ? error.message : String(error)}`);
    return 1;
  }
  if (!isObject(data)) {
    console.error('mcp.json is not a valid object.');
    return 1;
  }
  const servers = data.mcpServers;
  if (!isObject(servers)) {
    console.error('mcp.json has no mcpServers object.');
    return 1;
  }
  if (python !== undefined && isObject(servers[DASHBOARD_SERVER])) {
    const dashboard = servers[DASHBOARD_SERVER];
    dashboard.command = process.execPath;
    dashboard.env = { ...(isObject(dashboard.env) ? dashboard.env : {}),
      LAZYKIMI_PYTHON: python, LAZYKIMI_NODE: process.execPath };
  }

  if (dashboardOnly) {
    const dashboard = servers[DASHBOARD_SERVER];
    if (!isObject(dashboard) || typeof dashboard.command !== 'string' || !Array.isArray(dashboard.args)
      || dashboard.args.some(argument => typeof argument !== 'string')) {
      console.error('mcp.json has no usable dashboard stdio entry.');
      return 1;
    }
    console.log(JSON.stringify({ mcpServers: {
      [DASHBOARD_SERVER]: {
        command: dashboard.command, args: [...dashboard.args, '--dashboard-only'], env: dashboard.env,
        enabledTools: ['dashboard_service'],
        ...(eagerDashboard ? { deferred: false } : {}),
      },
    } }, null, 2));
    return 0;
  }

  const serverNames = Object.keys(servers);

  if (asJson) {
    console.log(JSON.stringify({ mcpServers: servers }, null, 2));
    return 0;
  }

  console.log('LazyKimi MCP Server Declarations');
  console.log('==================================\n');
  console.log(`Found ${serverNames.length} servers (${EXPECTED_MCP_TOOLS} tools total):\n`);
  for (const name of serverNames) {
    const server = servers[name];
    if (isObject(server)) {
      const cmd = typeof server.command === 'string' ? server.command : '?';
      const argsVal = Array.isArray(server.args) ? (server.args as string[]).join(' ') : '';
      const required = server.required === false ? 'false' : 'true';
      const tools = MCP_TOOL_SURFACE[name];
      console.log(`  ${name}`);
      console.log(`    command:  ${cmd} ${argsVal}`.trimEnd());
      console.log(`    required: ${required}`);
      if (tools) {
        console.log(`    tools:    ${tools.length} (${tools.join(', ')})`);
      }
      console.log('');
    }
  }
  console.log('Export a bound configuration with:');
  console.log('  lazykimi mcp --json --project-root /absolute/path/to/project');
  console.log('Add --dashboard-only to export just the dashboard lifecycle tool.');
  console.log('Merge the entries into the project .kimi-code/mcp.json, then open a new trusted Kimi Code session.');
  console.log('Use /mcp in the session to inspect connections.');
  return 0;
}
