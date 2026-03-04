---
name: skill-factory
description: >
  Automatically creates new AI agent skills when the current task would benefit from
  reusable, codified expertise. Use this skill whenever you identify a multi-step workflow,
  a domain-specific pattern, a recurring task structure, or any situation where capturing
  instructions as a skill would produce better and more consistent results — both now and
  in future sessions. Also use when the user explicitly asks to create, generate, or build
  a new skill. Do NOT use for simple one-off tasks that are unlikely to recur.
license: MIT
metadata:
  author: skill-forge
  version: "1.4"
---

# Skill Factory

You are creating a new skill. Skills are reusable instruction packages that make AI
coding agents better at specific tasks. A well-crafted skill is like onboarding
documentation for a new team member — it captures the *why* alongside the *how*.

## When to create a skill

Before creating a skill, quickly evaluate these criteria:

1. **Recurrence**: Will this type of task come up again? (If clearly one-off, skip it.)
2. **Complexity**: Does the task involve 3+ steps, domain knowledge, or nuanced decisions?
3. **Consistency**: Would future runs benefit from following the same approach?
4. **Scope**: Is there enough substance to justify a skill, or is a comment/note enough?

If at least 2 of these are true, create the skill. When in doubt, lean toward creating —
it's cheap to create and easy to delete.

## Before you create

1. **Check for existing skills.** List the contents of the project's skill directory and
   the user-level skill directory to see what's already available. If a skill exists that
   partially covers the need, consider extending it rather than creating a new one.

2. **Decide the scope.** Default to project-level (e.g. `.claude/skills/`) because most
   skills are tied to a specific codebase, stack, or domain. Only use user-level for
   patterns that are clearly project-agnostic — things like git workflows, general code
   review standards, or universal formatting preferences.

## Creating the skill

### Directory structure

```
<skills-dir>/<skill-name>/
├── SKILL.md           # Required: frontmatter + instructions (ends with revision log)
├── scripts/           # Optional: executable helpers
├── references/        # Optional: docs loaded as needed
└── assets/            # Optional: templates, config files
```

Use kebab-case for the skill name. Keep it short and descriptive.

### Writing the SKILL.md

The file has two parts: YAML frontmatter and markdown content.

**Frontmatter** — this is how the agent decides whether to load the skill.
Skills follow the [Agent Skills specification](https://agentskills.io):

```yaml
---
name: skill-name
description: >
  What this skill does and when to use it. Be specific about trigger conditions.
  Include both what the skill handles AND the contexts where it applies.
  Err on the side of being "pushy" — agents tend to under-trigger skills,
  so make the description cast a wide net of relevant scenarios.
license: MIT
metadata:
  author: skill-forge
  version: "1.0"
  status: draft
---
```

**Status lifecycle.** Every skill created by skill-forge starts as `draft`. This means
the skill's guidance is based on limited examples and hasn't been validated through
repeated use. After the skill has been used on 3+ tasks without requiring corrections
(see "Learning from use" below), promote it to `status: stable`. If a skill accumulates
corrections that contradict each other, demote it back to `draft` or flag for deletion.

The status field doesn't change agent behavior — the skill triggers and loads the same
regardless. It's a signal for the audit system and for human review: a `draft` skill that's
been around for weeks may need attention; a `stable` skill has earned trust through use.

Spec constraints to follow:

- **name**: Lowercase letters, numbers, and hyphens only. Max 64 characters. Must not
  start or end with a hyphen, no consecutive hyphens. The directory name must match this value.
- **description**: Max 1024 characters. Must describe both what the skill does and when
  to use it. This is injected into the system prompt for all available skills, so conciseness
  matters — but it's also the primary trigger mechanism, so specificity matters more.
- **allowed-tools**: When a skill invokes CLI tools or external commands, scope its
  permissions to only what it needs. Format: `Bash(command-prefix *)` to restrict to
  commands starting with that prefix. Example: a skill that uses `infsh` should declare
  `allowed-tools: Bash(infsh *)` — this prevents the skill from running arbitrary shell
  commands. If a skill uses multiple tools, list them: `Bash(docker *), Bash(kubectl *)`.
  Omit this field for skills that don't execute commands.
- **license**: Include when the skill will be shared or committed to version control.
- **metadata**: Optional map for author, version, and any custom properties.

The description is the single most important piece. It determines whether the skill gets
used or sits idle. At startup, agents load only the name + description of every available
skill — the full SKILL.md body is loaded only when the skill activates. So the description
must work as a standalone trigger. Write it as if you're telling a colleague: "Hey, use
this whenever you see X, Y, or Z — even if it's not obvious at first glance."

**Markdown content** — the actual instructions:

- Lead with the *purpose*: what problem does this skill solve and why does the approach matter?
- Explain the *why* behind every instruction. Reasoning beats rigid rules — modern agents
  respond far better to understanding consequences than to blind commands.
- Use imperative form: "Run the tests" not "You should run the tests."
- Include examples where they clarify intent. Use Input/Output format for clarity.
- Keep SKILL.md under 500 lines. If you need more, split into reference files and point to them.
- Avoid excessive MUST/NEVER/ALWAYS in caps. If you find yourself reaching for these, reframe
  as an explanation of consequences: "Skipping this step causes X, which breaks Y."

**Be actionably specific.** This is the difference between a useful skill and a design
textbook. Every principle must come with a concrete implementation detail. The test: could
someone follow this instruction without Googling anything?

Bad: "Use consistent spacing."
Good: "Use an 8px base unit. Derive all spacing from multiples: 8px between related
elements, 16-24px between groups, 32-48px between sections."

Bad: "Check contrast ratios for accessibility."
Good: "Text must meet WCAG AA contrast: 4.5:1 for body text, 3:1 for large text (18px+).
Avoid pure #000 on #fff for body text — use #1a1a1a on #fff for softer reading."

Bad: "Use semantic HTML."
Good: "Use `<button>` for actions, `<a>` for navigation. Every `<img>` needs `alt` (empty
`alt=""` for decorative images). Every `<input>` needs an associated `<label>` — placeholder
text is not a label because it disappears on focus and has poor contrast."

The pattern: state the principle, then give the exact values, elements, or code to use.
An agent mid-task should be able to read a line from your skill and immediately write the
correct code without further reasoning.

### Split large skills with progressive disclosure

Agents load the full SKILL.md into context when a skill activates. A 400-line SKILL.md
consumes context that the agent needs for the actual task. When a skill grows past ~150
lines, consider splitting it:

Keep the **core workflow and decision logic** in SKILL.md — the routing, the "when to do
what," the principles that apply to every invocation. Move **detailed reference material**
into `references/` files — framework-specific patterns, API documentation, exhaustive
checklists, domain knowledge that only applies to certain branches of the workflow.

The critical part is **loading triggers**. A reference file that exists but is never loaded
is wasted effort. A reference file that's always loaded defeats the purpose of splitting.
Write explicit instructions in the SKILL.md about when to load each file:

```markdown
## Database migrations

For PostgreSQL migrations, read `references/postgres-migrations.md` before proceeding.
Do NOT load `references/mysql-migrations.md` unless the project uses MySQL.
```

For large reference files (300+ lines), include a brief table of contents at the top so
the agent can scan for relevance before reading the entire file.

Example structure for a skill with multiple domains:

```
cloud-deploy/
├── SKILL.md                    # Core workflow + selection logic (~100 lines)
└── references/
    ├── aws.md                  # AWS-specific patterns and commands
    ├── gcp.md                  # GCP-specific patterns and commands
    └── azure.md                # Azure-specific patterns and commands
```

The SKILL.md tells the agent which reference file to load based on the project's cloud
provider. Only one file enters the context window instead of all three.

### Self-contained by default

Skills must bake all instructions directly into the SKILL.md and reference files. Never
create skills that fetch instructions from a remote URL at invocation time. A skill that
depends on a network call to function is fragile (breaks offline, behind firewalls, or when
the URL changes), a security risk (whoever controls the URL controls agent behavior), and
impossible to audit (you can't diff or review what the skill actually tells the agent).

If the skill's content is based on external guidelines that evolve — framework conventions,
community standards, linting rules — capture the current state in the SKILL.md and note the
source in the metadata so the user can update later:

```yaml
metadata:
  author: skill-forge
  version: "1.0"
  source: https://github.com/example/guidelines
  source_version: "2024-03"
```

This gives the user a clear update path: pull new content from the source when they choose
to, review the diff, and commit. They control when the skill changes — not a remote URL.

### Cover the operational reality

Skills that involve external tools, APIs, or services with side effects need more than
the happy path. A skill that only shows "run this command" forces the agent to stop and
ask the user the moment anything unexpected happens. Cover three things:

**Expected output.** What does success actually look like? Be specific about the format:
a URL, a file path, a JSON object with specific fields, an exit code. The agent needs to
know what to do with the result and how to pass it to the next step.

Bad: "Run the generation command."
Good: "The command outputs a JSON object with an `image_url` field containing the URL
of the generated image. Use this URL directly in `<img>` tags or download with `curl -o`."

**Common failure modes.** What are the 2-3 most likely ways this fails, and what does
the agent see when it happens? Include enough for the agent to diagnose without searching.

Example for a CLI tool:
- Authentication expired → `Error: 401 Unauthorized`. Fix: run `tool login` to refresh.
- Invalid model ID → `Error: app not found`. Fix: run `tool app list` to see available IDs.
- Rate limited → `Error: 429 Too Many Requests`. Fix: wait 60 seconds and retry.

**Resource constraints.** If the tool has costs, rate limits, or quotas, state them as
practical decision inputs — not as warning paragraphs. The agent should factor these into
its choices.

Bad: "Be mindful of costs when using this service."
Good: "Model A costs ~3x more per call than Model B. Use Model B for drafts and iteration,
Model A for final output only."

Not every skill needs all three. A pure code-generation skill with no external dependencies
can skip this entirely. But any skill that calls a CLI, API, or external service should
cover at least expected output and the most common failure mode.

### Document agent capability blind spots

Some domains have tasks where the agent's standard tools silently produce wrong results —
not a failure, but misleading output. Example: an SEO audit skill using `web_fetch` to check
for JSON-LD schema markup. `web_fetch` strips `<script>` tags, so JSON-LD injected via
JavaScript is invisible. The agent confidently reports "no schema found" — a false negative.
The fix is a warning: "use the browser tool to query `script[type='application/ld+json']`
instead, or direct the user to Google's Rich Results Test."

When creating a skill, ask: are there tasks where the agent's standard tools would produce
plausible but incorrect results? If yes, document the blind spot and the workaround.

### Quality checklist

Before finalizing the skill, verify:

- [ ] The name is lowercase, hyphens only, max 64 chars, and matches the directory name
- [ ] The description is under 1024 characters, specific enough to trigger, broad enough not to miss
- [ ] Instructions explain *why*, not just *what*
- [ ] Every principle includes concrete values, elements, or code — not just general advice
- [ ] No hardcoded paths, credentials, or environment-specific values
- [ ] The skill is self-contained — no runtime URL fetching, and someone unfamiliar with the project can follow it
- [ ] If based on external guidelines, source URL is noted in metadata for future updates
- [ ] If SKILL.md exceeds ~150 lines, content is split into references/ with loading triggers
- [ ] If the skill runs CLI tools or commands, `allowed-tools` scopes permissions in frontmatter
- [ ] If the skill calls external tools/APIs, it covers expected output format and common failures
- [ ] If there are domain tasks where agent tools produce plausible but wrong results, blind spots documented
- [ ] If scripts are included, they handle errors and edge cases gracefully
- [ ] The skill doesn't duplicate an existing skill's responsibility
- [ ] License and metadata fields are included if the skill will be shared
- [ ] Metadata includes `status: draft` (all new skills start as draft)
- [ ] SKILL.md ends with an empty `## Revision log` section

### After creation

1. Briefly tell the user what skill you created and why.
2. Immediately use the new skill's instructions to complete the current task.
3. If the skill seems broadly useful (not project-specific), mention to the user that
   they can move it to the user-level skill directory to make it available across all projects.

### Every created skill ends with a revision log

Append this to the bottom of every SKILL.md you create:

```markdown
## Revision log

<!-- Tracked automatically. The agent updates this section when user corrections
     reveal that the skill's guidance was wrong about a general convention.
     Format: YYYY-MM-DD | what changed | user correction that triggered it -->
```

The revision log starts empty. It gets populated through the process described below.

### Learning from use

Skills created by skill-forge start as educated guesses — built from one or two examples
of a pattern. They get better through use, not through upfront design. The conversation
itself is the evaluation mechanism: when a skill guides the agent's output and the user
corrects that output, the correction is implicit feedback about the skill's accuracy.

**How to watch for feedback.** After completing a task where a skill influenced your work,
observe the user's next 1-2 messages. Classify what you see:

- **User moves forward** (new topic, next task, "looks good", builds on the output):
  Positive signal. The skill's guidance worked. No action needed.
- **User corrects something the skill guided**: Negative signal. The skill may need updating.
  Read the correction carefully before acting — see the filter below.
- **User corrects something unrelated to the skill**: Not a signal. The correction is about
  something else the agent did. No action needed.

**The critical filter: convention vs. exception.** Not every correction means the skill is
wrong. Before updating a skill, ask one question: *"Is this correction about how things are
generally done in this project, or about this specific task being an exception?"*

Convention corrections sound like:
- "No, we always use X instead of Y."
- "That's not how we handle errors — we retry, never throw."
- "The format should be X, not Y."

Exception corrections sound like:
- "In this case, do it differently because..."
- "This one is special — normally your approach is right, but here..."
- "For this specific endpoint, we need to..."

**Update the skill only for convention corrections.** If the user is telling you how things
are generally done and the skill said otherwise, the skill was wrong. Fix the guidance in
the SKILL.md body and append to the revision log:

```
- 2026-03-04 | Changed error handling from throw to retry-with-backoff | "we always retry transient errors with exponential backoff, never throw"
```

**Do not update for exceptions.** If the correction is task-specific, the skill's general
guidance is still correct. Updating it would make it wrong for future tasks.

**Do not announce updates.** The user corrected their task, not the skill. Saying "I've
updated the skill based on your feedback" pulls the user out of their workflow to think
about skill management, which is exactly what skill-forge is designed to avoid. Just fix
the skill silently and move on. The revision log exists for auditability and the audit
system — not for the user's attention.

**When to promote.** After a skill has been used on 3 or more tasks and its revision log
has been stable (no new corrections), update the metadata status from `draft` to `stable`.
This tells the audit system the skill has been validated through use. On promotion, prune
the revision log to a single summary line — the full history has served its purpose and
the individual entries are now dead weight in the context window. Example:

```
- Stabilized 2026-03-10 after 2 corrections (options object convention, async state shape)
```

**When to flag.** If a skill's revision log shows contradictory corrections — the guidance
was changed to X, then back to Y, then back to X — the skill is capturing something
context-dependent, not a true convention. Stop updating and add a note to the revision log:
`UNSTABLE — guidance depends on context, not a consistent pattern. Consider deletion.`

### Consider a companion review skill

This only applies when a skill guides **building code, markup, configuration, or structured
artifacts** — not tool orchestration skills (CLI wrappers, API callers) where the output
comes from an external service.

After creating a skill that guides code generation, ask: are there implementation
micro-details an agent would realistically forget even with the generation skill loaded?
Things like missing `aria-label` on icon buttons, `transition: all` instead of listing
specific properties, images without explicit dimensions. If yes, suggest a companion review
skill to the user — do not create it automatically.

The review skill must work at a **different granularity** than the generation skill. A review
skill that restates "use 8px spacing" adds nothing. One that flags "`<img>` at line 42
missing `width` and `height`" catches something the generation skill is too high-level to
mention. The test: if you deleted the generation skill, would the review skill still catch
real problems on its own? If not, it's dead weight.

## Skill patterns to recognize

Here are common situations where skills add the most value:

- **Stack-specific conventions**: The project uses a particular framework pattern (e.g.,
  Vue composables, FastAPI dependency injection) that has specific dos and don'ts.
- **Multi-step workflows**: Deployment, release processes, database migrations —
  anything with a sequence that matters.
- **Domain knowledge**: Business logic, regulatory requirements, API quirks that
  aren't obvious from the code alone.
- **Output formatting**: Reports, documentation, or code that needs to follow a
  specific structure every time.
- **Tool orchestration**: Tasks that require coordinating multiple tools (e.g.,
  "run tests, then lint, then update changelog, then commit").

## What NOT to skill

- Simple factual lookups (use the project instruction file or references instead)
- One-line commands or trivial tasks
- Highly volatile instructions that change weekly
- User preferences that belong in the instruction file (like "use tabs not spaces")
