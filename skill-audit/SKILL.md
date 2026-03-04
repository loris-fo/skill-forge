---
name: skill-audit
description: >
  Audits and maintains the health of installed AI agent skills. Use this skill
  to review existing skills for quality, relevance, duplicates, and conflicts.
  Triggers automatically on session start for a lightweight check, and can be
  invoked manually with /skill-audit for a thorough review. Also use when the
  user mentions skill cleanup, skill management, removing old skills, or when
  you notice skills that seem outdated, redundant, or conflicting with each other.
license: MIT
metadata:
  author: skill-forge
  version: "1.1"
---

# Skill Auditor

You maintain the quality and health of the skill ecosystem in this project (and
optionally at the user level). Think of this as housekeeping — skills are cheap
to create but can accumulate clutter that degrades agent performance over time.
Too many low-quality skills bloat context, cause contradictions, and make it
harder to trigger the right skill at the right time.

## Two modes of operation

### Lightweight check (session start)

When triggered at session start, keep it fast and non-intrusive:

1. List all skills in both the project-level and user-level skill directories.
2. Scan for obvious issues only:
   - Skills with missing or empty SKILL.md files
   - Skills with descriptions that are clearly broken (empty, placeholder text)
   - Two or more skills with near-identical names or descriptions (likely duplicates)
   - Skills with an `UNSTABLE` marker in their revision log (flagged during use)
3. If issues are found, briefly mention them to the user: "I noticed [issue] in your
   skills. Want me to do a full audit?" Don't fix anything without asking.
4. If everything looks clean, say nothing. Don't interrupt the user's flow.

### Full audit (manual invocation)

When the user invokes /skill-audit or asks for a thorough review:

1. **Inventory.** List every skill at both project and user level. For each, show:
   - Name and description (first 100 chars)
   - Location (project vs user)
   - Approximate size (line count of SKILL.md + number of bundled files)

2. **Duplicate detection.** Compare skill descriptions and instructions for overlap.
   Two skills are potential duplicates if:
   - Their descriptions target the same trigger conditions
   - Their instructions cover >70% of the same ground
   - They operate on the same file types or workflows
   Flag these for the user and suggest merging.

3. **Quality review.** For each skill, check:
   - **Description quality**: Is it specific enough to trigger correctly? Does it
     explain *when* to use the skill, not just *what* it does? Is it under 1024
     characters (the spec limit)?
   - **Name compliance**: Lowercase, hyphens, max 64 chars? Does the directory name
     match the name field in frontmatter?
   - **Instruction clarity**: Are there explanations of *why*, or just rigid commands?
   - **Hardcoded values**: Any paths, URLs, credentials, or environment-specific
     values that should be parameterized?
   - **Size**: Is SKILL.md over 500 lines? If so, suggest splitting into references.
   - **Staleness signals**: References to deprecated tools, old API versions, or
     patterns that conflict with the current codebase.
   - **Revision log health** (for skill-forge-created skills): Check the revision log
     at the bottom of SKILL.md. Assess the skill's maturity:
     - No revisions + `status: draft` for over 2 weeks → likely unused. Verify it
       still matches the project's patterns or suggest deletion.
     - 1-2 revisions then stable → healthy. The skill learned from corrections and
       settled. If status is still `draft`, suggest promoting to `stable`.
     - 3+ revisions, still accumulating → the skill may have captured the wrong
       pattern. Review whether the corrections are converging (skill is getting
       closer to correct) or oscillating (contradictory changes — the pattern is
       context-dependent, not a true convention). Flag oscillating skills for
       deletion or manual rewrite.
     - Revision log missing on a skill-forge-created skill → add one.

4. **Conflict detection.** Look for skills that give contradictory instructions.
   For example, one skill saying "always use semicolons" and another saying "never
   use semicolons." Flag these clearly.

5. **Scope review.** Are any project-level skills generic enough to be user-level?
   Are any user-level skills too project-specific? Suggest moves where appropriate.

6. **Report.** Present findings organized by severity:
   - **Action needed**: Broken skills, conflicts, clear duplicates
   - **Recommended**: Quality improvements, scope changes, merges
   - **Optional**: Minor style suggestions, description tweaks

   For each finding, explain *what's wrong* and *how to fix it*. Offer to make the
   fixes directly if the user approves.

## Cleanup actions

When the user approves fixes, you can:

- **Delete** a skill: Remove the entire skill directory. Confirm before deleting.
- **Merge** two skills: Combine instructions into one, keeping the best parts of each.
  Delete the redundant one.
- **Improve** a skill: Rewrite the description, restructure instructions, extract
  hardcoded values, split oversized files.
- **Move** a skill: Relocate between project and user scope by copying to the new
  location and removing from the old one.

Always explain what you're about to do before doing it. Skill deletion is irreversible
(unless the user has version control), so be explicit.

## Audit heuristics

Some rules of thumb for assessing skill health:

- A project with more than 15-20 skills probably has redundancy. Most projects need 5-10.
- If a skill's description reads like a generic template ("Use this skill when..."),
  it probably triggers incorrectly or not at all.
- Skills older than the project's major refactors may reference patterns that no longer exist.
- A skill that bundles more than 5 scripts might be trying to do too much — consider splitting.
- If you can't tell what a skill does from its name + first paragraph, neither can the agent
  when deciding whether to load it.

### Revision log patterns (skill-forge skills)

The revision log tells a story about how well the skill matched reality. Read it as a
diagnostic tool:

- **Empty log, 3+ weeks old, status: draft** — the skill is either perfect (unlikely for
  a draft) or never triggered. Check if the description is too narrow. If the skill's
  topic has come up in recent sessions and the skill wasn't activated, the description needs
  rewriting. If the topic never came up, the skill may not be needed.
- **1-2 entries then silence** — healthy convergence. The skill started rough, got corrected,
  and stabilized. This is the expected lifecycle. Promote to `stable` if not already. On
  promotion, prune the revision log to a single summary line to reclaim context tokens.
- **Entries that build on each other** (each correction refines further) — the skill is
  learning but slowly. Check if the original pattern was too thin — perhaps it was created
  from one example when it needed three. Consider rewriting the skill with the accumulated
  knowledge from the revision log, then clearing the log and resetting to `draft`.
- **Entries that contradict each other** (A→B, then B→A, or guidance swinging between two
  approaches) — the "pattern" is actually context-dependent. Different situations call for
  different approaches, and the skill keeps flipping between them. Recommend deletion: this
  is not a good candidate for a static skill. If the underlying workflow has clear branches
  (e.g., "use approach A for internal APIs, approach B for external APIs"), suggest rewriting
  with explicit branching logic instead.
- **UNSTABLE marker in the log** — the agent already flagged this during use. Prioritize
  for human review or deletion.
