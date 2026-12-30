import type { RequestHandler } from "express";
import * as service from "../services/customer.service.js";
import * as v from "../validators/customer.validator.js";

export const list: RequestHandler = async (req, res) => {
  res.json(await service.list(res.locals.user.id, v.query.parse(req.query)));
};
export const detail: RequestHandler = async (req, res) => {
  const { id } = v.params.parse(req.params);
  res.json({ customer: await service.detail(res.locals.user.id, id) });
};
export const create: RequestHandler = async (req, res) => {
  const customer = await service.change(res.locals.user.id, {
    kind: "CREATE",
    data: v.create.parse(req.body),
  });
  res.status(201).json({ customer });
};
export const update: RequestHandler = async (req, res) => {
  const { id } = v.params.parse(req.params);
  const customer = await service.change(res.locals.user.id, {
    kind: "UPDATE",
    id,
    data: v.edit.parse(req.body),
  });
  res.json({ customer });
};
export const status =
  (kind: "ARCHIVE" | "RESTORE"): RequestHandler =>
  async (req, res) => {
    const { id } = v.params.parse(req.params);
    v.empty.parse(req.body ?? {});
    res.json({
      customer: await service.change(res.locals.user.id, { kind, id }),
    });
  };
