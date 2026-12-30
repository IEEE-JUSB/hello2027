// app/auth/sign-up/actions.ts
"use server";

import { createClient } from "@/lib/supabase/server";
import { signUpSchema } from "@/lib/schema/sign-up-schema";

export async function signUpAction(input: unknown) {
  const parsed = signUpSchema.safeParse(input);
  if (!parsed.success) {
    throw new Error(parsed.error.issues[0]?.message ?? "Invalid input");
  }

  const { email, password, options } = parsed.data;
  const { full_name, roll_number, department, year_of_study, phone } = options.data;

  const supabase = await createClient();
  const result = await supabase.auth.signUp({
    email,
    password,
    options: {
      emailRedirectTo:
        options.emailRedirectTo ?? `${process.env.NEXT_PUBLIC_SITE_URL}/protected`,
      data: {
        full_name,
        roll_number,
        department,
        year_of_study,
        phone,
      },
    },
  });

  if (result.error) throw new Error(result.error.message);
  if (result.data.user?.identities?.length === 0) {
    throw new Error("An account with this email already exists.");
  }

  return { data: result.data, error: null };
}