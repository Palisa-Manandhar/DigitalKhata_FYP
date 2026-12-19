import { z } from "zod";
import { ShopType } from "../generated/prisma/client.js";
const districts = [
  "Achham",
  "Arghakhanchi",
  "Baglung",
  "Baitadi",
  "Bajhang",
  "Bajura",
  "Banke",
  "Bara",
  "Bardiya",
  "Bhaktapur",
  "Bhojpur",
  "Chitwan",
  "Dadeldhura",
  "Dailekh",
  "Dang",
  "Darchula",
  "Dhading",
  "Dhankuta",
  "Dhanusha",
  "Dolakha",
  "Dolpa",
  "Doti",
  "Gorkha",
  "Gulmi",
  "Humla",
  "Ilam",
  "Jajarkot",
  "Jhapa",
  "Jumla",
  "Kailali",
  "Kalikot",
  "Kanchanpur",
  "Kapilvastu",
  "Kaski",
  "Kathmandu",
  "Kavrepalanchok",
  "Khotang",
  "Lalitpur",
  "Lamjung",
  "Mahottari",
  "Makwanpur",
  "Manang",
  "Morang",
  "Mugu",
  "Mustang",
  "Myagdi",
  "Nawalparasi East",
  "Nawalparasi West",
  "Nuwakot",
  "Okhaldhunga",
  "Palpa",
  "Panchthar",
  "Parbat",
  "Parsa",
  "Pyuthan",
  "Ramechhap",
  "Rasuwa",
  "Rautahat",
  "Rolpa",
  "Rukum East",
  "Rukum West",
  "Rupandehi",
  "Salyan",
  "Sankhuwasabha",
  "Saptari",
  "Sarlahi",
  "Sindhuli",
  "Sindhupalchok",
  "Siraha",
  "Solukhumbu",
  "Sunsari",
  "Surkhet",
  "Syangja",
  "Tanahun",
  "Taplejung",
  "Terhathum",
  "Udayapur",
] as const;
const time = z
  .string()
  .regex(/^([01]\d|2[0-3]):[0-5]\d$/, "Use HH:mm")
  .nullable()
  .optional();
const location = z.string().trim().min(1, "Required").max(200);
export const shop = z.strictObject({
  name: z.string().trim().min(2).max(100),
  shopType: z.enum(ShopType),
  phone: z
    .string()
    .trim()
    .regex(
      /^(?:9[78]\d{8}|0\d{8,9})$/,
      "Enter a Nepali mobile or landline number",
    ),
  email: z.string().trim().toLowerCase().pipe(z.email()).nullable().optional(),
  district: z.enum(districts),
  municipality: location,
  streetAddress: location,
  wardNo: z.number().int().min(1).max(35).nullable().optional(),
  panNumber: z
    .string()
    .trim()
    .regex(/^\d{9}$/, "Enter exactly 9 digits")
    .nullable()
    .optional(),
  openingTime: time,
  closingTime: time,
});
export const editShop = shop
  .partial()
  .refine((v) => Object.keys(v).length > 0, "Enter shop details");
export const hours = shop
  .pick({ openingTime: true, closingTime: true })
  .refine(
    (v) => !v.openingTime || !v.closingTime || v.closingTime > v.openingTime,
    {
      path: ["closingTime"],
      message: "Closing time must be after opening time",
    },
  );
export const category = z.strictObject({
  name: z.string().trim().min(2).max(40),
});
export const categoryId = z.object({ id: z.uuid() });
export const noInput = z.strictObject({});
export type ShopInput = z.infer<typeof shop>;
