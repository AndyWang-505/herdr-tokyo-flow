import { agentName, shortDuration, worktreeParents, arrange, moves, children } from "../mods/tokyo-sidebar/logic.js";

let pass = 0, fail = 0;
const check = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  ok ? pass++ : fail++;
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}${ok ? "" : `\n      got  ${JSON.stringify(got)}\n      want ${JSON.stringify(want)}`}`);
};

const claude = { name: "Claude Code" };
check("pane name wins", agentName({ pane_name: "PROJ-1", title: "Fix login", tab_name: "1", address: "t1", program: claude }), "PROJ-1");
check("telling title", agentName({ title: "✳ Fix login", tab_name: "1", address: "t1", program: claude }), "Fix login");
check("title is the address", agentName({ title: "t48", tab_name: "PROJ-50", address: "t48", program: claude }), "PROJ-50");
check("title is the program", agentName({ title: "Claude Code", tab_name: "2", address: "t2", program: claude }), "2");
check("title is a path", agentName({ title: "~/dotfiles", tab_name: "3", address: "t3", program: claude }), "3");

check("under a minute", shortDuration(30000), "<1m");
check("minutes", shortDuration(5 * 60000), "5m");
check("hours", shortDuration(125 * 60000), "2h");
check("days", shortDuration(50 * 3600000), "2d");

const sp = (id) => ({ id });
const repos = new Map([
  ["app", { top: "/w", common: "/w/.git" }],
  ["wt1", { top: "/wt/PROJ-1", common: "/w/.git" }],
  ["wt2", { top: "/wt/PROJ-2", common: "/w/.git" }],
  ["dot", { top: "/d", common: "/d/.git" }],
]);
const all = ["home", "wt1", "app", "dot", "wt2"].map(sp);
const parent = worktreeParents(all, repos);
check("worktrees hang under the main checkout", [...parent], [["wt1", "app"], ["wt2", "app"]]);
check("a worktree without its main stays top-level", [...worktreeParents([sp("wt1")], repos)], []);

const ids = (groups) => groups.map((g) => [g.space.id, ...g.worktrees.map((w) => w.id), g.pinned]);
check("Herdr order without pins", ids(arrange(all, parent, [])), [["home", false], ["app", "wt1", "wt2", false], ["dot", false]]);
check("pins first, in pin order", ids(arrange(all, parent, ["dot", "app"])), [["dot", true], ["app", "wt1", "wt2", true], ["home", false]]);
check("a pinned id that is gone is skipped", ids(arrange(all, parent, ["gone"])).length, 3);

check("no moves when in order", moves(["a", "b", "c"], ["a", "b", "c"]), []);
check("moves bring each to its place", moves(["a", "b", "c"], ["c", "a", "b"]), [{ id: "c", index: 1 }]);
check("several moves", moves(["a", "b", "c", "d"], ["d", "c", "a", "b"]), [{ id: "d", index: 1 }, { id: "c", index: 2 }]);

const space = { tabs: [{ id: "x" }, { id: "y" }, { id: "z", settled: true }] };
const rows = children(space, [{ tab: "x", address: "t1" }, { tab: "x", address: "t2" }]);
check("agents, tabs without agents, settled hidden", rows.map((r) => r.kind + (r.agent?.address ?? r.tab.id)), ["agentt1", "agentt2", "taby"]);

console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
