import { Hono, type MiddlewareHandler } from 'hono';
import { cors } from 'hono/cors';
import { handleAppVersion } from './app/version';
import { handleSyncPull } from './sync/pull';
import { handleSyncPush } from './sync/push';
import { sha256Hex, timingSafeEqualHex } from './utils/crypto';

export interface Bindings {
  DB: D1Database;
}

export interface Variables {
  deviceId: string;
  deviceName: string;
}

export interface AppEnv {
  Bindings: Bindings;
  Variables: Variables;
}

interface SyncDeviceRow {
  device_id: string;
  device_name: string;
  token_hash: string;
  is_active: number;
}

const app = new Hono<AppEnv>();

app.use('*', cors());

// Public health check endpoint
app.get('/health', (c) => {
  return c.json({
    ok: true,
    time: Date.now(),
  });
});

// Per-device Bearer token authentication middleware for /sync/* and /app/version
const requireSyncDeviceAuth: MiddlewareHandler<AppEnv> = async (c, next) => {
  const authHeader = c.req.header('Authorization') ?? '';
  const deviceIdHeader = (c.req.header('X-Device-Id') ?? '').trim();

  const bearerMatch = /^Bearer\s+(.+)$/i.exec(authHeader.trim());
  const rawToken = bearerMatch?.[1]?.trim() ?? '';

  if (rawToken.length === 0 || deviceIdHeader.length === 0) {
    return c.json(
      {
        error:
          'Unauthorized: missing Authorization Bearer token or X-Device-Id header',
      },
      401,
    );
  }

  const incomingTokenHash = await sha256Hex(rawToken);

  const device = await c.env.DB.prepare(
    'SELECT device_id, device_name, token_hash, is_active FROM sync_devices WHERE device_id = ? AND is_active = 1 LIMIT 1',
  )
    .bind(deviceIdHeader)
    .first<SyncDeviceRow>();

  if (
    !device ||
    !timingSafeEqualHex(device.token_hash, incomingTokenHash)
  ) {
    return c.json({ error: 'Unauthorized: invalid device credentials' }, 401);
  }

  c.set('deviceId', device.device_id);
  c.set('deviceName', device.device_name);

  await next();
};

app.use('/sync/*', requireSyncDeviceAuth);
app.use('/app/version', requireSyncDeviceAuth);

app.post('/sync/push', handleSyncPush);
app.get('/sync/pull', handleSyncPull);
app.get('/app/version', handleAppVersion);

export default app;
