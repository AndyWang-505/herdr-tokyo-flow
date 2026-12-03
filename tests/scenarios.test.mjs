import { nextStep, ci, TICKET, TRUNK } from "../mods/tokyo-next-step/logic.js";
import { buildQueue, pickNext, STUCK_AFTER } from "../mods/tokyo-queue/logic.js";

let pass = 0, fail = 0;
const check = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  ok ? pass++ : fail++;
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}${ok ? "" : `\n      got  ${JSON.stringify(got)}\n      want ${JSON.stringify(want)}`}`);
};
const step = (o) => { const s = nextStep(o); return `${s.yours ? "you" : "wait"}: ${s.text}`; };
const pr = (o) => ({ state: "OPEN", isDraft: false, reviewDecision: "", ci: "passed", ...o });

console.log("\n== 1. One ticket from start to merge");
check("agent starts in a fresh worktree", step({ agent: "working", pr: null }), "wait: Agent working");
check("agent asks a question", step({ agent: "blocked", pr: null }), "you: Answer the agent");
check("agent carries on after the answer", step({ agent: "working", pr: null }), "wait: Agent working");
check("agent finished, not looked at yet", step({ agent: "done", pr: null }), "you: Review, then open a PR");
check("looked at, no PR yet", step({ agent: "idle", pr: null }), "you: Open a PR");
check("draft PR", step({ agent: "idle", pr: pr({ isDraft: true }) }), "you: Mark ready for review");
check("ready, CI running", step({ agent: "idle", pr: pr({ ci: "running" }) }), "wait: Wait for CI");
check("CI failed", step({ agent: "idle", pr: pr({ ci: "failed" }) }), "you: Fix CI");
check("agent fixing CI", step({ agent: "working", pr: pr({ ci: "failed" }) }), "wait: Agent working");
check("CI passed, waiting for a reviewer", step({ agent: "idle", pr: pr({}) }), "wait: Waiting for review");
check("changes requested", step({ agent: "idle", pr: pr({ reviewDecision: "CHANGES_REQUESTED" }) }), "you: Address review");
check("approved", step({ agent: "idle", pr: pr({ reviewDecision: "APPROVED" }) }), "you: Merge");
check("merged, in a worktree", step({ agent: "idle", pr: pr({ state: "MERGED" }) }), "you: Remove the worktree");
check("merged, in the main checkout", step({ agent: "idle", pr: pr({ state: "MERGED" }), main: true }), "you: Merged: switch branch");
check("worktree folder removed", step({ agent: null, pr: null, gone: true }), "you: Worktree removed: close the space");

console.log("\n== 2. Which step wins when several apply");
check("a question beats failed CI", step({ agent: "blocked", pr: pr({ ci: "failed" }) }), "you: Answer the agent");
check("failed CI beats requested changes", step({ agent: "idle", pr: pr({ ci: "failed", reviewDecision: "CHANGES_REQUESTED" }) }), "you: Fix CI");
check("requested changes beat draft", step({ agent: "idle", pr: pr({ isDraft: true, reviewDecision: "CHANGES_REQUESTED" }) }), "you: Address review");
check("draft with CI running: mark ready first", step({ agent: "idle", pr: pr({ isDraft: true, ci: "running" }) }), "you: Mark ready for review");
check("approved, CI running: wait", step({ agent: "idle", pr: pr({ reviewDecision: "APPROVED", ci: "running" }) }), "wait: Wait for CI");
check("approved, CI failed: fix CI", step({ agent: "idle", pr: pr({ reviewDecision: "APPROVED", ci: "failed" }) }), "you: Fix CI");
check("PR not checked yet", step({ agent: "idle", pr: undefined }), "wait: Checking PR…");

console.log("\n== 3. CI state from gh statusCheckRollup");
check("no checks", ci([]), null);
check("success and skipped", ci([{ status: "COMPLETED", conclusion: "SUCCESS" }, { status: "COMPLETED", conclusion: "SKIPPED" }]), "passed");
check("in progress (empty conclusion)", ci([{ status: "IN_PROGRESS", conclusion: "" }, { conclusion: "SUCCESS" }]), "running");
check("queued", ci([{ status: "QUEUED", conclusion: "" }]), "running");
check("one failure fails", ci([{ conclusion: "SUCCESS" }, { status: "IN_PROGRESS", conclusion: "" }, { conclusion: "FAILURE" }]), "failed");
check("status context pending", ci([{ state: "PENDING" }]), "running");
check("status context error", ci([{ state: "ERROR" }]), "failed");
check("cancelled", ci([{ conclusion: "CANCELLED" }]), "failed");
check("neutral passes", ci([{ conclusion: "NEUTRAL" }]), "passed");

console.log("\n== 4. Branch names");
check("ticket after the prefix", "bugfix/PROJ-123-fix-login".match(TICKET)?.[0], "PROJ-123");
check("ticket at the end", "merge/search-into-alpha-PROJ-456".match(TICKET)?.[0], "PROJ-456");
check("no ticket", "chore/update-deps-1130".match(TICKET)?.[0] ?? null, null);
check("alpha is a trunk", TRUNK.test("alpha"), true);
check("release/* is a trunk", TRUNK.test("release/sprint2614"), true);
check("a feature branch is not", TRUNK.test("feature/PROJ-1-x"), false);
check("main inside a name is not a trunk", TRUNK.test("feature/main-menu"), false);

console.log("\n== 5. cmd-i order across agents");
const min = 60 * 1000;
const ag = (address, status, waitedMin) => ({ address, status, waited: waitedMin * min });
const order = (list) => { const q = buildQueue(list, (a) => a.waited); return [...q.waiting, ...q.stuck, ...q.finished].map((a) => a.address); };
check("questions first, longest waiting first", order([ag("api", "blocked", 2), ag("web", "blocked", 9), ag("lead", "done", 30)]), ["web", "api", "lead"]);
check("stuck after questions, before finished", order([ag("web", "done", 1), ag("api", "working", 25), ag("lib", "blocked", 1)]), ["lib", "api", "web"]);
check("19 minutes is not stuck", order([ag("api", "working", 19)]), []);
check("20 minutes is stuck", order([ag("api", "working", 20)]), ["api"]);
check("idle needs nothing", order([ag("a", "idle", 99), ag("b", "idle", 1)]), []);
check("nothing left", buildQueue([], () => 0).next, null);
const lead = [ag("lead", "working", 3), ag("api", "blocked", 1), ag("web", "working", 30), ag("ui", "done", 5), ag("db", "done", 12)];
check("a lead agent working normally is left alone", order(lead), ["api", "web", "db", "ui"]);

console.log("\n== 6. cmd-i presses in a row");
// Presses cmd-i n times from `start`; each step re-reads the queue from `at(step)`.
const presses = (at, start, n) => {
  const shown = new Set(), seen = [];
  let current = start;
  for (let i = 0; i < n; i++) {
    const { next, fresh } = pickNext(at(i), current, shown);
    if (!next) break;
    if (!fresh) shown.clear();
    shown.add(next.address);
    seen.push((current = next.address));
  }
  return seen;
};
const three = [ag("a", "blocked", 9), ag("b", "blocked", 5), ag("c", "blocked", 1), ag("d", "working", 30)];
check("questions in turn, then around", presses(() => three, "me", 6), ["a", "b", "c", "d", "a", "b"]);
check("a new question goes before what's left", presses((i) => (i < 2 ? three : [...three.slice(0, 3), ag("f", "blocked", 0), three[3]]), "me", 5), ["a", "b", "c", "f", "d"]);
check("a question while on a lower step comes next", presses((i) => (i < 4 ? three : [ag("f", "blocked", 0), ...three]), "me", 5), ["a", "b", "c", "d", "f"]);
check("never the agent you're on", presses(() => [ag("a", "blocked", 1)], "a", 2), []);
check("one other agent: back and forth", presses(() => [ag("a", "blocked", 2), ag("b", "blocked", 1)], "a", 3), ["b", "a", "b"]);

console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
