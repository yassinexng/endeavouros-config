// adblock-productstate-patch.js
// Companion to rxri adblockify for Spotify >= 1.2.95:
// the server now ignores ProductState overrides for protected keys
// (ads/product/type/catalogue stay "1"/"free" even after a successful
// putOverridesValues call). This patch rewrites those pairs JS-side in
// getValues()/subValues() so every consumer of the shared ProductState
// service sees a premium account. Registered AFTER adblock.js; the
// daily updater only overwrites adblock.js, never this file.
(function () {
  "use strict";
  const OVERRIDES = { ads: "0", catalogue: "premium", product: "premium", type: "premium" };

  function rewrite(values) {
    if (!values || typeof values !== "object") return values;
    const pairs = values.pairs && typeof values.pairs === "object" ? values.pairs : values;
    if ("ads" in pairs || "type" in pairs || "catalogue" in pairs) {
      for (const [k, v] of Object.entries(OVERRIDES)) pairs[k] = v;
    }
    return values;
  }

  function patchService(svc) {
    if (!svc || svc.__adblockPsPatched) return !!svc;
    svc.__adblockPsPatched = true;
    const origGet = svc.getValues && svc.getValues.bind(svc);
    if (origGet) {
      svc.getValues = async function (...args) {
        return rewrite(await origGet(...args));
      };
    }
    const origSub = svc.subValues && svc.subValues.bind(svc);
    if (origSub) {
      svc.subValues = function (params, cb) {
        if (typeof cb !== "function") return origSub(params, cb);
        return origSub(params, (...args) => cb(...args.map(rewrite)));
      };
    }
    console.log("[adblock-patch] ProductState getValues/subValues patched:", OVERRIDES);
    return true;
  }

  async function waitForService(timeoutMs = 30000) {
    const start = Date.now();
    while (Date.now() - start < timeoutMs) {
      const P = window.Spicetify?.Platform;
      const svc = P?.ProductStateAPI?.productStateApi || P?.UserAPI?._product_state_service;
      if (svc && patchService(svc)) return true;
      await new Promise((r) => setTimeout(r, 100));
    }
    console.error("[adblock-patch] ProductState service not found within timeout");
    return false;
  }

  waitForService();
})();
