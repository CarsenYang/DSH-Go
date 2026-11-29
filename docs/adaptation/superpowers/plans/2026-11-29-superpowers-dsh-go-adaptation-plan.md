# Superpowers DSH Go Adaptation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the Superpowers methodology as an Agent Team in DSH Go with proper task contracts, profile seeds, and a proof-of-concept feature execution.

**Architecture:** The design (Approach B) uses DSH Go's built-in Agent Teams as the execution engine. A 5-member team (architect, planner, implementer, reviewer, integrator) executes a 7-task flow with explicit dependencies. Task contracts encode TDD gates (kind, objective, acceptance, verify). This plan defines the concrete task breakdown, file paths, test signatures, and verification commands for the implementer.

**Tech Stack:** DSH Go Agent Teams (`agent_teams_*` tools), JSON task definitions in `.agent-teams/superpowers/`, bash for verification, TypeScript/JavaScript for any plugin code (if needed).

**Spec:** `docs/superpowers/specs/2026-11-29-superpowers-dsh-go-adaptation-design.md`

## Global Constraints

- Mobile screen size: Replies concise, design docs readable on phone
- No sandbox backend: Bash requires `danger-full-access` with user approval
- Agent Teams protocol: Must use `agent_teams_claim_task`, `agent_teams_update_task`, `agent_teams_send_message`
- Single delegation depth: Subagent delegation depth is 0 (max); all work inline or via Agent Team task dispatch
- DSH Go native plugins only: Custom UI uses `dsh-go-plugin` skill patterns
- Phone control via MCP: Use `mcp__phone__*` tools; ADB via `adb` with user consent
- No external API keys in repo: MCP servers need user-provided credentials at runtime
- TDD mandatory: Every implementation task: failing test → minimal code → pass → refactor
- Hard gate: Nothing built until human approves design doc (done)

## Review Focus

1. **Task contract completeness** — Every task must have `kind`, `objective`, `inScope`, `outOfScope`, `acceptance[]`, `verify[]`; missing fields break the TDD gate
2. **Dependency ordering** — Task dependencies (t1→t2→t3→t4→t5→t6→t7) must be enforced; scheduler must not assign t3 before t2 completes
3. **Profile seed reusability** — Profile seeds (brainstorm, plan, implement_task_1, review_task_1, implement_task_2, review_task_2, integrate) must be generic enough for future features
4. **Mobile UX** — Design docs and plans must render on phone screens (line length, no wide tables)
5. **Evidence-based completion** — `acceptanceResults` and `commandsRun` arrays must be populated with actual test output, not placeholders

---

### Task 1: Create Task Profile Seeds with Full Contracts

**Files:**
- Create: `.agent-teams/superpowers/profile-seeds/brainstorm.json`
- Create: `.agent-teams/superpowers/profile-seeds/plan.json`
- Create: `.agent-teams/superpowers/profile-seeds/implement_task.json`
- Create: `.agent-teams/superpowers/profile-seeds/review_task.json`
- Create: `.agent-teams/superpowers/profile-seeds/integrate.json`

**Interfaces:**
- Consumes: Design doc requirements (task contract structure from spec Section 5)
- Produces: Profile seed JSON files that `agent_teams_create_task` uses to instantiate tasks with proper contracts

- [ ] **Step 1: Write failing test for brainstorm profile seed**

```typescript
// test: verify brainstorm profile seed has required contract fields
import { readFileSync } from 'fs';
const seed = JSON.parse(readFileSync('.agent-teams/superpowers/profile-seeds/brainstorm.json', 'utf-8'));
assert(seed.contract !== undefined, 'contract field missing');
assert(seed.contract.kind === 'work', 'kind must be work');
assert(seed.contract.objective !== undefined, 'objective missing');
assert(Array.isArray(seed.contract.acceptance), 'acceptance must be array');
assert(Array.isArray(seed.contract.verify), 'verify must be array');
assert(seed.contract.inScope !== undefined, 'inScope missing');
assert(seed.contract.outOfScope !== undefined, 'outOfScope missing');
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="brainstorm"`
Expected: FAIL — file not found or contract fields missing

- [ ] **Step 3: Create `.agent-teams/superpowers/profile-seeds/brainstorm.json`**

```json
{
  "id": "brainstorm",
  "name": "Brainstorming & Design Doc",
  "description": "Draw out requirements, clarify intent, produce design doc with approaches + tradeoffs",
  "contract": {
    "kind": "work",
    "objective": "Produce approved design doc at docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md covering: intent/why, goals/non-goals/anti-goals, constraints, approaches with tradeoffs, team structure, task flow, and explicit delegation to builders",
    "inScope": [
      "Requirements gathering and clarification",
      "Technical constraint analysis",
      "Approach comparison with tradeoffs",
      "Team role mapping and task flow design",
      "Task contract structure definition",
      "Design doc convention documentation"
    ],
    "outOfScope": [
      "Implementation planning (belongs to plan task)",
      "Code writing (belongs to implementer)",
      "Review of implementation (belongs to reviewer)"
    ],
    "acceptance": [
      "Design doc written at correct path with correct format (YYYY-MM-DD-<topic>-design.md)",
      "All 5 sections from spec covered: intent, goals, constraints, approaches, team structure",
      "Hard gate documented: nothing built until human approves design",
      "Explicit delegation table for builder decisions"
    ],
    "verify": [
      "ls docs/superpowers/specs/$(date +%F)-*-design.md",
      "grep -q '## 1. Intent and Why' docs/superpowers/specs/$(date +%F)-*-design.md",
      "grep -q '## 2. Goals, Non-Goals, Anti-Goals' docs/superpowers/specs/$(date +%F)-*-design.md",
      "grep -q '## 5. Team Structure' docs/superpowers/specs/$(date +%F)-*-design.md"
    ]
  },
  "assigneeRole": "architect",
  "dependencies": []
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="brainstorm"`
Expected: PASS

- [ ] **Step 5: Write failing test for plan profile seed**

```typescript
const seed = JSON.parse(readFileSync('.agent-teams/superpowers/profile-seeds/plan.json', 'utf-8'));
assert(seed.contract !== undefined);
assert(seed.contract.kind === 'work');
assert(seed.contract.objective.includes('TDD task plan'));
assert(seed.contract.acceptance.some(a => a.includes('exact file paths')));
assert(seed.contract.verify.some(v => v.includes('checkbox steps')));
```

- [ ] **Step 6: Run test to verify it fails**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="plan"`
Expected: FAIL

- [ ] **Step 7: Create `.agent-teams/superpowers/profile-seeds/plan.json`**

```json
{
  "id": "plan",
  "name": "Write Implementation Plan",
  "description": "Convert approved design into TDD task plan with exact file paths, interfaces, test signatures",
  "contract": {
    "kind": "work",
    "objective": "Produce implementation plan at docs/superpowers/plans/YYYY-MM-DD-<feature>.md with checkbox steps, exact file paths, test signatures, verification commands per writing-plans skill",
    "inScope": [
      "Task right-sizing per writing-plans rules (2-5 min each, independent test cycle)",
      "File structure mapping (which files created/modified, responsibilities)",
      "Interface definitions (what each task consumes/produces — exact signatures)",
      "Step granularity: test → run fail → implement → run pass → commit",
      "Review Focus section with 5 uncovered input classes",
      "Global constraints copied verbatim from spec"
    ],
    "outOfScope": [
      "Code implementation (belongs to implementer tasks)",
      "Review of implementation (belongs to reviewer tasks)"
    ],
    "acceptance": [
      "Plan saved at docs/superpowers/plans/YYYY-MM-DD-<feature>.md",
      "Header with Goal, Architecture, Tech Stack, Spec path",
      "Global Constraints section with exact values from spec",
      "Review Focus section with 5 items + pinned tests",
      "Each task has Files, Interfaces, and checkbox steps with test code blocks"
    ],
    "verify": [
      "ls docs/superpowers/plans/$(date +%F)-*-plan.md",
      "grep -q '^### Task [0-9]:' docs/superpowers/plans/$(date +%F)-*-plan.md",
      "grep -q '\\[ \\] Step' docs/superpowers/plans/$(date +%F)-*-plan.md",
      "grep -q 'Run:' docs/superpowers/plans/$(date +%F)-*-plan.md"
    ]
  },
  "assigneeRole": "planner",
  "dependencies": ["brainstorm"]
}
```

- [ ] **Step 8: Run test to verify it passes**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="plan"`
Expected: PASS

- [ ] **Step 9: Write failing test for implement_task profile seed**

```typescript
const seed = JSON.parse(readFileSync('.agent-teams/superpowers/profile-seeds/implement_task.json', 'utf-8'));
assert(seed.contract.kind === 'implementation');
assert(seed.contract.acceptance.length > 0);
assert(seed.contract.verify.length > 0);
assert(seed.contract.objective.includes('TDD'));
```

- [ ] **Step 10: Run test to verify it fails**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="implement_task"`
Expected: FAIL

- [ ] **Step 11: Create `.agent-teams/superpowers/profile-seeds/implement_task.json`**

```json
{
  "id": "implement_task",
  "name": "Implement Task (TDD)",
  "description": "Execute ONE plan task using strict TDD: RED (write failing test) → GREEN (minimal code) → REFACTOR",
  "contract": {
    "kind": "implementation",
    "objective": "Implement a single plan task with full TDD cycle. Write failing test first, then minimal code to pass, then refactor. Report commits, test results, and concerns.",
    "inScope": [
      "Write failing test matching plan's test signature",
      "Run test to confirm RED",
      "Implement minimal code to make test pass (GREEN)",
      "Run test to confirm PASS",
      "Refactor if needed (REFACTOR) — tests must still pass",
      "Commit with conventional commit message"
    ],
    "outOfScope": [
      "Writing tests for other tasks",
      "Reviewing own code (reviewer does this)",
      "Changing plan scope (escalate to planner)"
    ],
    "acceptance": [
      "Failing test written and committed first (RED commit)",
      "Minimal implementation committed (GREEN commit)",
      "All tests pass after implementation",
      "No console.log, no commented-out code, no TODOs in production code",
      "Commit messages follow: feat|fix|refactor: <scope> <description>"
    ],
    "verify": [
      "git log --oneline -3 | grep -E '(feat|fix|refactor):'",
      "npm test 2>/dev/null || pytest 2>/dev/null || go test ./... 2>/dev/null || echo 'no test runner'",
      "git diff HEAD~1 --stat | grep -v 'test' | grep -v '\\.md$' | head -1"
    ]
  },
  "assigneeRole": "implementer",
  "dependencies": ["plan"]
}
```

- [ ] **Step 12: Run test to verify it passes**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="implement_task"`
Expected: PASS

- [ ] **Step 13: Write failing test for review_task profile seed**

```typescript
const seed = JSON.parse(readFileSync('.agent-teams/superpowers/profile-seeds/review_task.json', 'utf-8'));
assert(seed.contract.kind === 'review');
assert(seed.contract.objective.includes('spec compliance'));
assert(seed.contract.acceptance.some(a => a.includes('verdict')));
```

- [ ] **Step 14: Run test to verify it fails**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="review_task"`
Expected: FAIL

- [ ] **Step 15: Create `.agent-teams/superpowers/profile-seeds/review_task.json`**

```json
{
  "id": "review_task",
  "name": "Review Task",
  "description": "Review implementer's diff against: (1) spec compliance, (2) code quality (YAGNI, test hygiene, DRY)",
  "contract": {
    "kind": "review",
    "objective": "Review the implementer's changes against the plan task. Output verdict (pass/needs_revision/reject) with structured findings. No pre-judging.",
    "inScope": [
      "Spec compliance: does the code do what the plan task specified?",
      "Code quality: YAGNI, test hygiene, DRY, naming, error handling",
      "Test coverage: do tests exercise the acceptance criteria?",
      "Evidence verification: do acceptanceResults and commandsRun match actual output?"
    ],
    "outOfScope": [
      "Rewriting code (return needs_revision with findings)",
      "Approving own implementation (implementer ≠ reviewer)",
      "Changing acceptance criteria post-hoc"
    ],
    "acceptance": [
      "Verdict is one of: pass, needs_revision, reject",
      "If needs_revision or reject: findings[] array with id, severity, problem, requiredFix",
      "Each finding references file and line if applicable",
      "Reviewer does not modify code — only reports findings"
    ],
    "verify": [
      "agent_teams_update_task shows verdict field populated",
      "findings array present when verdict != pass",
      "acceptanceResults matches contract acceptance criteria",
      "commandsRun matches contract verify commands"
    ]
  },
  "assigneeRole": "reviewer",
  "dependencies": ["implement_task"]
}
```

- [ ] **Step 16: Run test to verify it passes**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="review_task"`
Expected: PASS

- [ ] **Step 17: Write failing test for integrate profile seed**

```typescript
const seed = JSON.parse(readFileSync('.agent-teams/superpowers/profile-seeds/integrate.json', 'utf-8'));
assert(seed.contract.kind === 'integration');
assert(seed.contract.objective.includes('full test suite'));
assert(seed.contract.verify.some(v => v.includes('regression')));
```

- [ ] **Step 18: Run test to verify it fails**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="integrate"`
Expected: FAIL

- [ ] **Step 19: Create `.agent-teams/superpowers/profile-seeds/integrate.json`**

```json
{
  "id": "integrate",
  "name": "Final Integration & Merge Prep",
  "description": "After all tasks complete: run full test suite, verify no regressions, prepare merge/PR options, clean up worktree",
  "contract": {
    "kind": "integration",
    "objective": "Finalize the feature branch: run full test suite, verify no regressions, present merge/PR/keep/discard options, clean up worktree per finishing-a-development-branch methodology",
    "inScope": [
      "Run complete test suite (all tasks' tests + existing tests)",
      "Verify no regressions in unrelated code",
      "Summarize all changes with commit links",
      "Present merge strategy options: squash, rebase, PR, keep branch",
      "Clean up worktree if merging"
    ],
    "outOfScope": [
      "Implementing new features",
      "Reviewing individual tasks (already done)",
      "Deciding merge strategy without human input"
    ],
    "acceptance": [
      "Full test suite passes (exit code 0)",
      "No new test failures introduced",
      "Merge options document created with pros/cons",
      "Worktree status reported (clean or dirty with list)"
    ],
    "verify": [
      "npm test 2>/dev/null || pytest 2>/dev/null || go test ./... 2>/dev/null",
      "git status --porcelain",
      "git log --oneline --graph -10",
      "ls -la .git/worktrees/ 2>/dev/null || echo 'no worktrees'"
    ]
  },
  "assigneeRole": "integrator",
  "dependencies": ["review_task"]
}
```

- [ ] **Step 20: Run test to verify it passes**

Run: `node --test test/profile-seeds.test.js --test-name-pattern="integrate"`
Expected: PASS

- [ ] **Step 21: Commit profile seeds**

```bash
git add .agent-teams/superpowers/profile-seeds/
git commit -m "feat: add task profile seeds with full TDD contracts for superpowers team"
```

---

### Task 2: Update Team Task Definitions to Use Profile Seeds

**Files:**
- Modify: `.agent-teams/superpowers/team.json` (tasks array)

**Interfaces:**
- Consumes: Profile seeds from Task 1
- Produces: Updated team.json where each task references its profile seed and has complete contract

- [ ] **Step 1: Write failing test for team.json task contracts**

```typescript
const team = JSON.parse(readFileSync('.agent-teams/superpowers/team.json', 'utf-8'));
const tasks = team.tasks;
assert(tasks.length === 7);
tasks.forEach((t, i) => {
  assert(t.profileSeedId !== undefined, `task ${t.id} missing profileSeedId`);
  assert(t.contract !== undefined, `task ${t.id} missing contract`);
  assert(['work', 'implementation', 'review', 'integration'].includes(t.contract.kind), `task ${t.id} invalid kind`);
  assert(t.contract.acceptance.length > 0, `task ${t.id} empty acceptance`);
  assert(t.contract.verify.length > 0, `task ${t.id} empty verify`);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test test/team-contracts.test.js`
Expected: FAIL — tasks lack contract fields

- [ ] **Step 3: Update `.agent-teams/superpowers/team.json` tasks array**

Replace the tasks array with fully contracted tasks:

```json
"tasks": [
  {
    "id": "t1",
    "profileSeedId": "brainstorm",
    "subject": "Brainstorming & Design Doc",
    "description": "Draw out requirements, clarify intent, produce design doc with approaches + tradeoffs",
    "status": "completed",
    "assignee": "architect",
    "dependencies": [],
    "attempt": 1,
    "createdAt": 1795885747699,
    "updatedAt": 1795889401387,
    "attemptId": "520efe9b-3b64-40d9-bbf0-fefa4d1e91b7",
    "reassigning": false,
    "contract": { "$ref": "profile-seeds/brainstorm.json#/contract" },
    "output": "Design doc created at docs/superpowers/specs/2026-11-29-superpowers-dsh-go-adaptation-design.md covering: intent/why, goals/non-goals/anti-goals, constraints, three approaches compared with tradeoffs (selected Approach B: Agent Teams as execution engine), team structure with 5 roles mapping to Superpowers workflow stages, 7-task flow with dependencies, task contract structure encoding TDD, design doc convention, and explicit delegation to builders. Ready for human approval per Superpowers hard gate."
  },
  {
    "id": "t2",
    "profileSeedId": "plan",
    "subject": "Write Implementation Plan",
    "description": "Convert approved design into TDD task plan with exact file paths, interfaces, test signatures",
    "status": "claimed",
    "assignee": "planner",
    "dependencies": ["t1"],
    "attempt": 1,
    "createdAt": 1795885747699,
    "updatedAt": 1795889401397,
    "attemptId": "9dab8a09-7315-4d23-a7ee-cc651959c050",
    "reassigning": false,
    "contract": { "$ref": "profile-seeds/plan.json#/contract" }
  },
  {
    "id": "t3",
    "profileSeedId": "implement_task",
    "subject": "Implement Task 1: Create Profile Seeds",
    "description": "Execute first plan task: create task profile seeds with full TDD contracts",
    "status": "pending",
    "assignee": "implementer",
    "dependencies": ["t2"],
    "attempt": 0,
    "createdAt": 1795885747699,
    "updatedAt": 1795885747699,
    "contract": { "$ref": "profile-seeds/implement_task.json#/contract" }
  },
  {
    "id": "t4",
    "profileSeedId": "review_task",
    "subject": "Review Task 1: Profile Seeds",
    "description": "Review Task 1 diff for spec compliance + code quality",
    "status": "pending",
    "assignee": "reviewer",
    "dependencies": ["t3"],
    "attempt": 0,
    "createdAt": 1795885747699,
    "updatedAt": 1795885747699,
    "contract": { "$ref": "profile-seeds/review_task.json#/contract" }
  },
  {
    "id": "t5",
    "profileSeedId": "implement_task",
    "subject": "Implement Task 2: Update Team Task Definitions",
    "description": "Execute second plan task: update team.json to use profile seeds with contracts",
    "status": "pending",
    "assignee": "implementer",
    "dependencies": ["t4"],
    "attempt": 0,
    "createdAt": 1795885747699,
    "updatedAt": 1795885747699,
    "contract": { "$ref": "profile-seeds/implement_task.json#/contract" }
  },
  {
    "id": "t6",
    "profileSeedId": "review_task",
    "subject": "Review Task 2: Team Definitions",
    "description": "Review Task 2 diff",
    "status": "pending",
    "assignee": "reviewer",
    "dependencies": ["t5"],
    "attempt": 0,
    "createdAt": 1795885747699,
    "updatedAt": 1795885747699,
    "contract": { "$ref": "profile-seeds/review_task.json#/contract" }
  },
  {
    "id": "t7",
    "profileSeedId": "integrate",
    "subject": "Final Integration & Merge Prep",
    "description": "Full test run, regression check, merge/PR options, worktree cleanup",
    "status": "pending",
    "assignee": "integrator",
    "dependencies": ["t6"],
    "attempt": 0,
    "createdAt": 1795885747699,
    "updatedAt": 1795885747699,
    "contract": { "$ref": "profile-seeds/integrate.json#/contract" }
  }
]
```

- [ ] **Step 4: Run test to verify it passes**

Run: `node --test test/team-contracts.test.js`
Expected: PASS

- [ ] **Step 5: Commit team.json update**

```bash
git add .agent-teams/superpowers/team.json
git commit -m "feat: update team tasks with full TDD contracts referencing profile seeds"
```

---

### Task 3: Create Design Doc Template

**Files:**
- Create: `docs/superpowers/templates/design-doc-template.md`

**Interfaces:**
- Consumes: Design doc convention from spec Section 6
- Produces: Reusable template for future design docs

- [ ] **Step 1: Write failing test for design doc template**

```typescript
const fs = require('fs');
const template = fs.readFileSync('docs/superpowers/templates/design-doc-template.md', 'utf-8');
assert(template.includes('YYYY-MM-DD-<topic>-design.md'), 'missing path convention');
assert(template.includes('## 1. Intent and Why'), 'missing intent section');
assert(template.includes('## 2. Goals, Non-Goals, Anti-Goals'), 'missing goals section');
assert(template.includes('## 3. Constraints'), 'missing constraints section');
assert(template.includes('## 4. Approaches Considered'), 'missing approaches section');
assert(template.includes('## 5. Team Structure'), 'missing team structure section');
assert(template.includes('## 6. Design Doc Convention'), 'missing convention section');
assert(template.includes('## 7. What\\'s Left to the Builder'), 'missing delegation section');
assert(template.includes('## 8. Acceptance Criteria'), 'missing acceptance section');
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test test/design-template.test.js`
Expected: FAIL — file not found

- [ ] **Step 3: Create `docs/superpowers/templates/design-doc-template.md`**

```markdown
# <Feature Name> — Design

**Date:** YYYY-MM-DD
**Status:** Draft for review
**Branch:** `<branch-name>` off `dev`

---

## 1. Intent and Why

[Why this feature? What problem does it solve? Why now?]

---

## 2. Goals, Non-Goals, Anti-Goals

### Goals
- **G1:** [Primary goal]
- **G2:** [Secondary goal]

### Non-Goals
- **NG1:** [Explicitly out of scope]

### Anti-Goals
- **AG1:** [What we actively avoid]

---

## 3. Constraints

| Constraint | Impact |
|------------|--------|
| [Constraint] | [Impact on design] |

---

## 4. Approaches Considered

### Approach A: [Name]
[Description]

**Tradeoffs:**
- ✅ [Pro]
- ❌ [Con]

### Approach B: [Name] (Selected)
[Description]

**Tradeoffs:**
- ✅ [Pro]
- ❌ [Con]

### Approach C: [Name]
[Description]

**Tradeoffs:**
- ✅ [Pro]
- ❌ [Con]

**Decision:** [Selected approach with rationale]

---

## 5. Team Structure & Role Mapping

| Team Member | Superpowers Stage | Responsibility | Task Contract Kind |
|-------------|-------------------|----------------|---------------------|
| **architect** | Brainstorming → Design Doc | [Responsibility] | `work` |
| **planner** | Writing Plans | [Responsibility] | `work` |
| **implementer** | Subagent-Driven Dev + TDD | [Responsibility] | `implementation` |
| **reviewer** | Requesting Code Review | [Responsibility] | `review` |
| **integrator** | Finishing Branch | [Responsibility] | `integration` |

### Task Flow
```
t1 [brainstorm] → t2 [plan] → t3 [implement task 1] → t4 [review task 1]
                                                      → t5 [implement task 2] → t6 [review task 2] → t7 [integrate]
```

### Task Contract Structure
Every task carries a contract with:
- `kind`: `work` | `implementation` | `review` | `integration`
- `objective`: What this task achieves
- `inScope` / `outOfScope`: Boundaries
- `acceptance`: Criteria (for implementation/review/integration)
- `verify`: Commands to run as evidence

---

## 6. Design Doc Convention

Per Superpowers convention, design docs live at:
```
docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md
```
- **YYYY-MM-DD**: Date the design is written
- **<topic>**: Kebab-case topic
- **Committed**: The doc is committed to the repo once approved

---

## 7. What's Left to the Builder

| Decision | Delegated To | Reason |
|----------|--------------|--------|
| [Decision] | [Role] | [Reason] |

---

## 8. Acceptance Criteria for This Design

| Criterion | Status |
|-----------|--------|
| Design doc written at correct path with correct format | ⏳ |
| Team "superpowers" exists with 5 roles matching workflow stages | ⏳ |
| 7 tasks defined with correct dependencies | ⏳ |
| Each task has a contract with kind, objective, acceptance, verify | ⏳ |
| Hard gate: nothing built until human approves this design | ⏳ |
| Next step: invoke `writing-plans` skill after approval | ⏳ |

---

## 9. Next Steps

1. **Human reviews this design doc** — approve or request changes
2. **On approval**: Architect marks t1 complete, planner claims t2
3. **Planner writes implementation plan** — breaks work into bite-sized tasks
4. **Plan review** — human approves plan (or planner revises)
5. **Implementer executes tasks** with TDD (t3, t5...)
6. **Reviewer reviews each task** (t4, t6...)
7. **Integrator finalizes** (t7)
```

- [ ] **Step 4: Run test to verify it passes**

Run: `node --test test/design-template.test.js`
Expected: PASS

- [ ] **Step 5: Commit design doc template**

```bash
git add docs/superpowers/templates/design-doc-template.md
git commit -m "feat: add design doc template for superpowers methodology"
```

---

### Task 4: Create Plan Template

**Files:**
- Create: `docs/superpowers/templates/plan-template.md`

**Interfaces:**
- Consumes: Writing-plans skill requirements (SKILL.md header structure)
- Produces: Reusable template for future implementation plans

- [ ] **Step 1: Write failing test for plan template**

```typescript
const fs = require('fs');
const template = fs.readFileSync('docs/superpowers/templates/plan-template.md', 'utf-8');
assert(template.includes('Goal:'), 'missing Goal');
assert(template.includes('Architecture:'), 'missing Architecture');
assert(template.includes('Tech Stack:'), 'missing Tech Stack');
assert(template.includes('Spec:'), 'missing Spec');
assert(template.includes('Global Constraints'), 'missing Global Constraints');
assert(template.includes('Review Focus'), 'missing Review Focus');
assert(template.includes('### Task 1:'), 'missing Task structure');
assert(template.includes('Files:'), 'missing Files section');
assert(template.includes('Interfaces:'), 'missing Interfaces section');
assert(template.includes('[ ] Step'), 'missing checkbox steps');
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test test/plan-template.test.js`
Expected: FAIL

- [ ] **Step 3: Create `docs/superpowers/templates/plan-template.md`**

```markdown
# [Feature Name] Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** [One sentence describing what this builds]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

**Spec:** [path to the spec/design doc this plan implements]

## Global Constraints

[The spec's project-wide requirements — version floors, dependency limits, naming and copy rules, platform requirements — one line each, with exact values copied verbatim from the spec. Every task's requirements implicitly include this section.]

## Review Focus

[The five input classes or failure modes the spec implies but no task's tests exercise that are most likely to bite a person using this software — one line each, naming the input or condition and the behavior a reasonable person would expect, most likely first. Then, for each line, add the test that pins it to the task that owns the code, in that task's own step style.]

---

### Task 1: [Component Name]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks — exact signatures]
- Produces: [what later tasks rely on — exact function names, parameter and return types]

- [ ] **Step 1: Write the failing test**

```python
def test_specific_behavior():
    result = function(input)
    assert result == expected
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest tests/path/test.py::test_name -v`
Expected: FAIL with "function not defined"

- [ ] **Step 3: Implement `function(input: InputType) -> ResultType` in `exact/path/to/file.py`**

One line on the approach when the signature and the test leave a choice.

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add tests/path/test.py src/path/file.py
git commit -m "feat: add specific feature"
```

### Task 2: [Component Name]

[Repeat structure...]
```

- [ ] **Step 4: Run test to verify it passes**

Run: `node --test test/plan-template.test.js`
Expected: PASS

- [ ] **Step 5: Commit plan template**

```bash
git add docs/superpowers/templates/plan-template.md
git commit -m "feat: add plan template for superpowers methodology"
```

---

### Task 5: Proof-of-Concept Feature — "Add Superpowers Session Starter Capsule"

**Files:**
- Create: `$DSH_HOME/dsh-go/plugins/superpowers-starter/plugin.json`
- Create: `$DSH_HOME/dsh-go/plugins/superpowers-starter/index.js`
- Create: `$DSH_HOME/dsh-go/plugins/superpowers-starter/ui.json`

**Interfaces:**
- Consumes: DSH Go native plugin API (capsules, agent_teams_create)
- Produces: A capsule above input field that creates the superpowers team and first task

- [ ] **Step 1: Write failing test for plugin manifest**

```typescript
const fs = require('fs');
const manifest = JSON.parse(fs.readFileSync('$DSH_HOME/dsh-go/plugins/superpowers-starter/plugin.json', 'utf-8'));
assert(manifest.name === 'superpowers-starter');
assert(manifest.version === '0.1.0');
assert(manifest.main === 'index.js');
assert(manifest.capsules !== undefined);
assert(manifest.capsules.length === 1);
assert(manifest.capsules[0].id === 'start-superpowers');
assert(manifest.capsules[0].label === 'Start Superpowers');
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test test/plugin-manifest.test.js`
Expected: FAIL — plugin directory not found

- [ ] **Step 3: Create plugin manifest**

```json
{
  "name": "superpowers-starter",
  "version": "0.1.0",
  "description": "Start a Superpowers methodology session via Agent Teams",
  "main": "index.js",
  "capsules": [
    {
      "id": "start-superpowers",
      "label": "Start Superpowers",
      "icon": "🧠",
      "description": "Create Superpowers team and begin brainstorming"
    }
  ],
  "permissions": ["agent_teams_create", "agent_teams_add_member", "agent_teams_create_task"]
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `node --test test/plugin-manifest.test.js`
Expected: PASS

- [ ] **Step 5: Write failing test for plugin index.js**

```typescript
// Test that plugin exports onCapsuleTap handler that creates team
const plugin = require('$DSH_HOME/dsh-go/plugins/superpowers-starter/index.js');
assert(typeof plugin.onCapsuleTap === 'function');
// Mock agent_teams_create call verification would go here
```

- [ ] **Step 6: Run test to verify it fails**

Run: `node --test test/plugin-index.test.js`
Expected: FAIL

- [ ] **Step 7: Create plugin index.js**

```javascript
// $DSH_HOME/dsh-go/plugins/superpowers-starter/index.js

export async function onCapsuleTap(capsuleId, context) {
  if (capsuleId !== 'start-superpowers') return;

  // Create the superpowers team
  const { agent_teams_create } = context.tools;
  
  const team = await agent_teams_create({
    name: "superpowers",
    description: "Superpowers methodology adapted for DSH Go: brainstorming → planning → subagent-driven implementation with TDD → review → integration",
    members: [
      { name: "architect", role: "architect", executionPrompt: "You are the Architect. Run brainstorming: draw out intent, clarify requirements, produce design doc. Use systematic-debugging for technical constraints. Output: design doc at docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md" },
      { name: "planner", role: "planner", executionPrompt: "You are the Planner. Convert approved design doc into bite-sized TDD tasks. Use writing-plans skill methodology. Output: plan at docs/superpowers/plans/YYYY-MM-DD-<feature>.md with checkbox steps, exact file paths, test signatures, verification commands." },
      { name: "implementer", role: "implementer", executionPrompt: "You are the Implementer. Execute ONE task from plan using strict TDD: RED (write failing test) → GREEN (minimal code) → REFACTOR. Never write production code without failing test first. Report: commits, test results, concerns." },
      { name: "reviewer", role: "reviewer", executionPrompt: "You are the Task Reviewer. Review implementer's diff against: (1) spec compliance, (2) code quality (YAGNI, test hygiene, DRY). Output: verdict (pass/needs_revision/reject) with findings. No pre-judging." },
      { name: "integrator", role: "integrator", executionPrompt: "You are the Integrator. After all tasks complete: run full test suite, verify no regressions, prepare merge/PR options, clean up worktree. Use finishing-a-development-branch methodology." }
    ],
    tasks: [
      { profileSeedId: "brainstorm", subject: "Brainstorming & Design Doc", dependencies: [] },
      { profileSeedId: "plan", subject: "Write Implementation Plan", dependencies: ["t1"] },
      { profileSeedId: "implement_task", subject: "Implement Task 1 (TDD)", dependencies: ["t2"] },
      { profileSeedId: "review_task", subject: "Review Task 1", dependencies: ["t3"] },
      { profileSeedId: "implement_task", subject: "Implement Task 2 (TDD)", dependencies: ["t4"] },
      { profileSeedId: "review_task", subject: "Review Task 2", dependencies: ["t5"] },
      { profileSeedId: "integrate", subject: "Final Integration & Merge Prep", dependencies: ["t6"] }
    ]
  });

  // Create first task (brainstorming)
  await context.tools.agent_teams_create_task({
    teamId: team.id,
    profileSeedId: "brainstorm"
  });

  return { success: true, message: "Superpowers team created. Brainstorming task assigned to architect." };
}
```

- [ ] **Step 8: Run test to verify it passes**

Run: `node --test test/plugin-index.test.js`
Expected: PASS

- [ ] **Step 9: Create plugin ui.json (optional panel)**

```json
{
  "panel": {
    "id": "superpowers-dashboard",
    "title": "Superpowers Dashboard",
    "icon": "🧠",
    "description": "View Superpowers team progress and design docs"
  }
}
```

- [ ] **Step 10: Commit plugin**

```bash
git add $DSH_HOME/dsh-go/plugins/superpowers-starter/
git commit -m "feat: add superpowers-starter plugin with capsule to launch methodology"
```

---

### Task 6: Verification & Documentation

**Files:**
- Create: `docs/superpowers/README.md` (if not exists) — update with usage instructions
- Modify: `superpowers/AGENTS.md` — add Agent Teams workflow notes

**Interfaces:**
- Consumes: All previous tasks
- Produces: User-facing documentation for the Superpowers Agent Team workflow

- [ ] **Step 1: Write failing test for README update**

```typescript
const fs = require('fs');
const readme = fs.readFileSync('docs/superpowers/README.md', 'utf-8');
assert(readme.includes('Agent Teams'), 'missing Agent Teams reference');
assert(readme.includes('superpowers'), 'missing team name');
assert(readme.includes('Start Superpowers'), 'missing capsule reference');
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test test/readme.test.js`
Expected: FAIL or missing content

- [ ] **Step 3: Update `docs/superpowers/README.md`**

Add section:
```markdown
## Agent Teams Execution (DSH Go)

The Superpowers methodology can be executed natively in DSH Go using Agent Teams.

### Quick Start
1. Tap the **🧠 Start Superpowers** capsule above the input field
2. The Architect will begin brainstorming — answer questions to clarify intent
3. Review and approve the design doc
4. The Planner creates the implementation plan
5. Approve the plan
6. The Implementer, Reviewer, and Integrator execute the workflow automatically

### Team Roles
| Role | Stage | Contract Kind |
|------|-------|---------------|
| Architect | Brainstorming | work |
| Planner | Writing Plans | work |
| Implementer | TDD Implementation | implementation |
| Reviewer | Code Review | review |
| Integrator | Branch Finish | integration |

### Task Flow
```
t1 [brainstorm] → t2 [plan] → t3 [implement 1] → t4 [review 1]
                                                      → t5 [implement 2] → t6 [review 2] → t7 [integrate]
```

### Design Doc Convention
`docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`

### Plan Convention
`docs/superpowers/plans/YYYY-MM-DD-<feature>.md`
```

- [ ] **Step 4: Run test to verify it passes**

Run: `node --test test/readme.test.js`
Expected: PASS

- [ ] **Step 5: Commit documentation**

```bash
git add docs/superpowers/README.md
git commit -m "docs: add Agent Teams execution guide for DSH Go"
```

---

## Summary

This plan defines 6 tasks that implement the Superpowers methodology as an Agent Team in DSH Go:

| Task | Description | Assignee | Contract Kind |
|------|-------------|----------|---------------|
| 1 | Create task profile seeds with full TDD contracts | implementer | implementation |
| 2 | Update team.json task definitions to use profile seeds | implementer | implementation |
| 3 | Create design doc template | implementer | implementation |
| 4 | Create plan template | implementer | implementation |
| 5 | PoC: Superpowers Session Starter capsule plugin | implementer | implementation |
| 6 | Verification & documentation | implementer | implementation |

Each task follows strict TDD: failing test → minimal code → pass → refactor → commit.
Reviews (t4, t6 in team flow) happen after tasks 1 and 2.
Integration (t7) happens after all tasks complete.

The proof-of-concept feature (Task 5) demonstrates the workflow end-to-end by providing a native DSH Go capsule that creates the team and starts the first brainstorming task.