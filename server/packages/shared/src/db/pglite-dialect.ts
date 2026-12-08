import { PGlite } from "@electric-sql/pglite";
import {
  CompiledQuery,
  type DatabaseConnection,
  type DatabaseIntrospector,
  type Dialect,
  type DialectAdapter,
  type Driver,
  type Kysely,
  PostgresAdapter,
  PostgresIntrospector,
  PostgresQueryCompiler,
  type QueryCompiler,
  type QueryResult,
  type TransactionSettings,
} from "kysely";

class PGliteConnection implements DatabaseConnection {
  constructor(private readonly client: PGlite) {}

  async executeQuery<R>(compiledQuery: CompiledQuery): Promise<QueryResult<R>> {
    const res = await this.client.query<R>(compiledQuery.sql, [...compiledQuery.parameters]);
    return {
      rows: res.rows,
      numAffectedRows:
        typeof res.affectedRows === "number" ? BigInt(res.affectedRows) : undefined,
    };
  }

  async *streamQuery<R>(
    compiledQuery: CompiledQuery,
    _chunkSize?: number
  ): AsyncIterableIterator<QueryResult<R>> {
    yield await this.executeQuery<R>(compiledQuery);
  }
}

class PGliteDriver implements Driver {
  private client: PGlite | null = null;
  private connection: PGliteConnection | null = null;
  private lock: Promise<void> = Promise.resolve();

  constructor(private readonly dataDir?: string) {}

  async init(): Promise<void> {
    this.client = this.dataDir ? new PGlite(this.dataDir) : new PGlite();
    await this.client.waitReady;
    this.connection = new PGliteConnection(this.client);
  }

  async acquireConnection(): Promise<DatabaseConnection> {
    if (!this.connection) {
      throw new Error("PGliteDriver not initialized");
    }
    return this.connection;
  }

  async beginTransaction(
    connection: DatabaseConnection,
    settings: TransactionSettings
  ): Promise<void> {
    const prev = this.lock;
    let release!: () => void;
    this.lock = new Promise<void>((resolve) => {
      release = resolve;
    });
    await prev;
    (connection as PGliteConnection & { _release?: () => void })._release = release;

    if (settings.isolationLevel) {
      await connection.executeQuery(
        CompiledQuery.raw(`BEGIN TRANSACTION ISOLATION LEVEL ${settings.isolationLevel}`)
      );
    } else {
      await connection.executeQuery(CompiledQuery.raw("BEGIN"));
    }
  }

  async commitTransaction(connection: DatabaseConnection): Promise<void> {
    try {
      await connection.executeQuery(CompiledQuery.raw("COMMIT"));
    } finally {
      const release = (connection as PGliteConnection & { _release?: () => void })._release;
      delete (connection as PGliteConnection & { _release?: () => void })._release;
      release?.();
    }
  }

  async rollbackTransaction(connection: DatabaseConnection): Promise<void> {
    try {
      await connection.executeQuery(CompiledQuery.raw("ROLLBACK"));
    } finally {
      const release = (connection as PGliteConnection & { _release?: () => void })._release;
      delete (connection as PGliteConnection & { _release?: () => void })._release;
      release?.();
    }
  }

  async releaseConnection(_connection: DatabaseConnection): Promise<void> {
    // Single embedded connection; nothing to return to a pool.
  }

  async destroy(): Promise<void> {
    if (this.client) {
      await this.client.close();
      this.client = null;
      this.connection = null;
    }
  }
}

export class PGliteDialect implements Dialect {
  constructor(private readonly dataDir?: string) {}

  createAdapter(): DialectAdapter {
    return new PostgresAdapter();
  }

  createDriver(): Driver {
    return new PGliteDriver(this.dataDir);
  }

  createIntrospector(db: Kysely<unknown>): DatabaseIntrospector {
    return new PostgresIntrospector(db);
  }

  createQueryCompiler(): QueryCompiler {
    return new PostgresQueryCompiler();
  }
}
