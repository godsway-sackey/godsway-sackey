import { handleGsApiRequest } from "./app.js";
import type { GsApiEnv } from "./types.js";

export type { GsApiEnv } from "./types.js";
export { handleGsApiRequest } from "./app.js";

export default {
  async fetch(request: Request, env: GsApiEnv): Promise<Response> {
    return handleGsApiRequest(request, env);
  },
};

