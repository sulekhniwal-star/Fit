import { handleHealthCheck } from "./handler.ts";

Deno.serve((req: Request) => handleHealthCheck(req));
