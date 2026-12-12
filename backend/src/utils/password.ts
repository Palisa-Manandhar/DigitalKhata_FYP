import bcrypt from "bcryptjs";
import { createHash } from "node:crypto";
// Keep multibyte passwords below bcrypt's 72-byte input limit.
const digest = (value: string) =>
  createHash("sha256").update(value).digest("base64");
export const hashPassword = (value: string) => bcrypt.hash(digest(value), 12);
export const matches = (value: string, hash: string) =>
  bcrypt.compare(digest(value), hash);
