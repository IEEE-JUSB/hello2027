import { z } from "zod";
// import { DEPARTMENT_GROUPS, OTHER, YEARS } from "@/utils/constants"; // used by signUpSchema

export const loginSchema = z.object({
  email: z
    .string({ error: "Email is required" })
    .trim()
    .toLowerCase()
    .pipe(z.email({ error: "Please enter a valid email address" })),

  password: z
    .string({ error: "Password is required" })
    .min(1, "Password is required")
    .max(72),
});

export type LoginInput = z.infer<typeof loginSchema>;