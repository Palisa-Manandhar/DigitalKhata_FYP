import type { RequestHandler } from "express";
import * as service from "../services/shop.service.js";
import * as v from "../validators/shop.validator.js";
export const getProfile: RequestHandler = async (req, res) => {
  res.json({ store: await service.profile(res.locals.user.id) });
};
export const save =
  (complete: boolean): RequestHandler =>
  async (req, res) => {
    const data = (complete ? v.shop : v.editShop).parse(req.body);
    res.json({
      store: await service.saveProfile(res.locals.user.id, data, complete),
    });
  };
export const list: RequestHandler = async (req, res) => {
  res.json({ categories: await service.list(res.locals.user.id) });
};
export const defaults: RequestHandler = async (req, res) => {
  res.json(await service.defaultsFor(res.locals.user.id));
};
export const create: RequestHandler = async (req, res) => {
  const { name } = v.category.parse(req.body);
  res
    .status(201)
    .json({
      category: await service.change(res.locals.user.id, {
        action: "CREATE",
        name,
      }),
    });
};
export const rename: RequestHandler = async (req, res) => {
  const { id } = v.categoryId.parse(req.params);
  const { name } = v.category.parse(req.body);
  res.json({
    category: await service.change(res.locals.user.id, {
      action: "UPDATE",
      id,
      name,
    }),
  });
};
export const remove: RequestHandler = async (req, res) => {
  const { id } = v.categoryId.parse(req.params);
  await service.change(res.locals.user.id, { action: "DELETE", id });
  res.status(204).end();
};
