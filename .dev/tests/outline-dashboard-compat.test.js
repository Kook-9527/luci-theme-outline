import assert from "node:assert/strict";
import { readFileSync, existsSync, statSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";
const root = resolve(import.meta.dirname, "../..");
test("ported dashboard and Nikki compatibility CSS remains active during SPA navigation", () => {
  const asset = resolve(
    root,
    "htdocs/luci-static/outline/dashboard-compat.css",
  );
  const css = readFileSync(asset, "utf8");
  const header = readFileSync(
    resolve(root, "ucode/template/themes/outline/header.ut"),
    "utf8",
  );
  assert.ok(css.includes("min-height:78px!important"));
  assert.ok(css.includes("#cbi-nikki-status"));
  assert.ok(css.includes("grid-template-columns:repeat(2,minmax(0,1fr))"));
  assert.ok(
    header.includes('dashboard-compat.css?v={{ compat_v }}" data-luci-shell'),
  );
  assert.ok(
    !existsSync(
      resolve(
        root,
        "htdocs/luci-static/outline/patches/admin-outline-dashboard.css",
      ),
    ),
  );
  assert.ok(
    !existsSync(
      resolve(
        root,
        "htdocs/luci-static/outline/patches/admin-services-nikki-config.css",
      ),
    ),
  );
  assert.ok(statSync(asset).size < 25000);
});
