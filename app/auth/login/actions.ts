'use server';

import { createClient } from '@/lib/supabase/server';
import { loginSchema } from '@/lib/schema/login-schema';

export async function loginAction(input: unknown) {
	const parsed = loginSchema.safeParse(input);
	if (!parsed.success) {
		throw new Error(parsed.error.issues[0]?.message ?? 'Invalid input');
	}

	const supabase = await createClient();
	const result = await supabase.auth.signInWithPassword(parsed.data);

	if (result.error) throw new Error(result.error.message);

	return { data: result.data, error: null };
}
