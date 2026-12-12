import type { ErrorRequestHandler } from "express";
import { ZodError } from "zod";
import { AppError } from "../utils/app-error.js";
export const handleError: ErrorRequestHandler = (err, req, res, next) => {
  if (err instanceof ZodError) {
    const fields: Record<string, string> = {};
    for (const issue of err.issues)
      fields[String(issue.path[0] ?? "body")] ??= issue.message;
    res
      .status(400)
      .json({
        error: {
          code: "VALIDATION_ERROR",
          message: "Please check the highlighted fields",
          fields,
        },
      });
    return;
  }
  if (err instanceof AppError) {
    res
      .status(err.status)
      .json({
        error: { code: err.code, message: err.message, fields: err.fields },
      });
    return;
  }
  if (err.type === "entity.parse.failed" || err.type === "entity.too.large") {
    res
      .status(400)
      .json({
        error: {
          code: "VALIDATION_ERROR",
          message: "Invalid request body",
          fields: {},
        },
      });
    return;
  }
  res
    .status(500)
    .json({
      error: {
        code: "INTERNAL_ERROR",
        message: "Something went wrong. Please try again.",
      },
    });
};
