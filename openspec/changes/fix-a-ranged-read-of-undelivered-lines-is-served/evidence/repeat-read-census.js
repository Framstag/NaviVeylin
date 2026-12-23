// Census of repeat-read refusals over the item event streams: every `tool_execution_end` of a read tool whose
// result carries `[LOOP-REPEAT-READ:`, joined to its `tool_execution_start` `args.mode` (issue #1478).
// Usage: node repeat-read-census.js [max-item-id]
const fs = require("fs");
const path = require("path");
const root = "/home/tim/projects/NaviVeylin/.pi/issue-loop/items";
const maxId = Number.parseInt(process.argv[2] || "999999", 10);
let refusals = 0, ranged = 0, streams = 0, items = 0;
for (const dir of fs.readdirSync(root)) {
  if (!/^\d+$/.test(dir) || Number.parseInt(dir, 10) > maxId) continue;
  const file = path.join(root, dir, "events.jsonl");
  if (!fs.existsSync(file)) continue;
  items++;
  const lines = fs.readFileSync(file, "utf8").split("\n");
  const starts = new Map();
  let itemRef = 0;
  let itemRanged = 0;
  for (const line of lines) {
    if (!line) continue;
    let e;
    try { e = JSON.parse(line); } catch { continue; }
    if (e.type === "tool_execution_start" && e.toolCallId) {
      starts.set(e.toolCallId, { args: e.args || {}, tool: e.toolName || "" });
    } else if (e.type === "tool_execution_end" && e.toolCallId) {
      const start = starts.get(e.toolCallId) || {};
      if (!["ctx_read", "read"].includes(start.tool)) continue;
      const text = JSON.stringify(e.result ?? "");
      if (!text.includes("[LOOP-REPEAT-READ:")) continue;
      itemRef++;
      if (typeof start.args.mode === "string" && start.args.mode.startsWith("lines:")) itemRanged++;
    }
  }
  if (itemRef) {
    streams++;
    refusals += itemRef;
    ranged += itemRanged;
  }
}
console.log(`maxId=${maxId} items=${items} streams=${streams} refusals=${refusals} ranged=${ranged}`);
