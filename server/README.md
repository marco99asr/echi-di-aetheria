# AETHERIA Server Monorepo (`server/`)

Backend autoritativo in **Node.js 22+ / TypeScript (`strict: true`)** organizzato con **npm workspaces** (`ADR-001`).

## Pacchetti
- `packages/shared` (`@aetheria/shared`): configurazione Zod, logger Pino, adapter duale DB **Kysely + PostgreSQL 16 / PGlite** (`ADR-002`), adapter duale **Redis / InMemoryCacheAndBus**.
- `apps/gateway` (`@aetheria/gateway`): API HTTP Fastify (auth, personaggi, `/health`).
- `apps/zone` (`@aetheria/zone`): Zone Server con loop simulazione a **20 Hz** e WebSocket (`ws`).
- `apps/services` (`@aetheria/services`): servizi di supporto (*World State Director*, scheduler eventi).

## Avvio Locale (Zero-Docker)
```powershell
cd server
# Su Windows con certificati CA aziendali/antivirus usa lo store di sistema di Node 24:
$env:NODE_OPTIONS="--use-system-ca"
npm install
npm test
npm run typecheck
npm run lint
```

Per avviare i processi in sviluppo (usano automaticamente `PGlite` in `.data/pgdata` e bus in-memory):
```powershell
npm run dev:gateway
npm run dev:zone
npm run dev:services
```

## Avvio con PostgreSQL 16 + Redis 7 (Docker)
```powershell
cd server
docker compose up -d
# Poi imposta DATABASE_URL e REDIS_URL in server/.env (vedi .env.example)
```
