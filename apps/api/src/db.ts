import { PrismaClient } from "./generated/prisma/client";
import { PrismaBunSqlite } from "prisma-adapter-bun-sqlite";

export const dbUrl = process.env.DATABASE_URL ?? "file:./data/installments.db";
export const db = new PrismaClient({
  adapter: new PrismaBunSqlite({ url: dbUrl, wal: true }),
});

// SQLite cannot autoincrement non-id columns; compute next sequence inside the same transaction.
export async function nextNumber(
  tx: any,
  model: "loan" | "payment" | "document",
): Promise<number> {
  const field = model === "payment" ? "receipt" : "number";
  const r = await tx[model].aggregate({ _max: { [field]: true } });
  return Number(r._max[field] ?? 0) + 1;
}
