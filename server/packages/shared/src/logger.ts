import pino, { type Logger } from "pino";

export type AppLogger = Logger;

export function createLogger(service: string, level: string = "info"): AppLogger {
  return pino({
    name: service,
    level: process.env.NODE_ENV === "test" ? "silent" : level,
  });
}
