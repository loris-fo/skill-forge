# Skill Forge — Instruction Snippet

> Add the following to your agent's instruction file:
> - Claude Code → `CLAUDE.md`
> - Cursor → `.cursorrules`
> - Windsurf → `.windsurfrules`
> - Codex / generic → `AGENTS.md`
>
> Can be added at project level or user level (e.g. `~/.claude/CLAUDE.md`).

---

## Skill awareness

This project uses **skill-forge** for just-in-time skill management. The **skill-factory**
skill can create new skills when you encounter a recurring pattern or multi-step workflow
worth codifying. The **skill-audit** skill reviews skill health and can be invoked with
`/skill-audit`. Skill descriptions handle triggering — no need to evaluate every task
against skill creation criteria.
