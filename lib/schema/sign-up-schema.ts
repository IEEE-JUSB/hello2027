import { z } from "zod";
import { DEPARTMENT_GROUPS, YEARS, OTHER } from "@/utils/constants";

export type Department =
  | (typeof DEPARTMENT_GROUPS)[number]["options"][number]
  | typeof OTHER;

export const DEPARTMENTS: Department[] = [
  ...DEPARTMENT_GROUPS.flatMap((group) => group.options),
  OTHER,
];
export type YearOfStudy = (typeof YEARS)[number];

export const signUpSchema = z.object({
  email: z.string().trim().toLowerCase().pipe(z.email()),
  password: z.string().min(8).max(72),
  options: z.object({
    emailRedirectTo: z.string().url().optional(),
    data: z.object({
      full_name: z.string().trim().min(2).max(100),
      roll_number: z
        .string()
        .trim()
        .min(1)
        .max(30)
        .regex(/^[A-Za-z0-9/-]+$/)
        .transform((value) => value.toUpperCase()),
      department: z.enum(DEPARTMENTS),
      year_of_study: z.enum(YEARS),
      phone: z
        .string()
        .nullish()
        .transform((value) => value?.trim().replace(/[\s-]/g, "") || null)
        .refine((value) => value === null || /^(\+91)?[6-9]\d{9}$/.test(value)),
    }),
  }),
});