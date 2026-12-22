import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { handleTutorChat } from "./handler.ts";

Deno.serve((req: Request) => {
  return handleTutorChat(req, {
    env: {
      GEMINI_API_KEY: Deno.env.get("GEMINI_API_KEY"),
      GEMINI_MODEL: Deno.env.get("GEMINI_MODEL"),
      SUPABASE_URL: Deno.env.get("SUPABASE_URL"),
      SUPABASE_ANON_KEY: Deno.env.get("SUPABASE_ANON_KEY"),
    },
  });
});
