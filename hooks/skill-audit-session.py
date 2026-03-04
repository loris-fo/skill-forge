#!/usr/bin/env python3
"""
skill-forge: Session start hook for lightweight skill auditing.

NOTE: This hook uses Claude Code's hook system (SessionStart event).
Other agents have their own automation mechanisms — the skill-factory
and skill-audit skills work with any agent that supports SKILL.md.

This hook runs on every session start. It performs a quick check of
installed skills and injects a summary into the conversation context if
issues are found. Designed to be fast (<500ms) and non-intrusive.

Install via skill-forge's install.sh, or manually add to your settings.json:

{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "python3 $CLAUDE_PROJECT_DIR/.claude/hooks/skill-audit-session.py"
          }
        ]
      }
    ]
  }
}
"""

import json
import os
import sys
from pathlib import Path
from datetime import datetime, timedelta

# --- Configuration ---
# Only run a full scan every N hours to avoid slowing down every session
AUDIT_COOLDOWN_HOURS = 24
STATE_FILE = Path.home() / ".claude" / ".skill-forge-state.json"


def load_state():
    """Load the last audit timestamp."""
    try:
        with open(STATE_FILE, "r") as f:
            return json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        return {}


def save_state(state):
    """Save audit state."""
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(STATE_FILE, "w") as f:
        json.dump(state, f)


def should_run_audit(state):
    """Check if enough time has passed since the last audit."""
    last_audit = state.get("last_audit")
    if not last_audit:
        return True
    last_time = datetime.fromisoformat(last_audit)
    return datetime.now() - last_time > timedelta(hours=AUDIT_COOLDOWN_HOURS)


def scan_skills_directory(skills_dir):
    """Scan a skills directory and return a list of issues."""
    issues = []
    skills = []

    if not skills_dir.exists():
        return skills, issues

    for item in skills_dir.iterdir():
        if not item.is_dir():
            continue
        if item.name.startswith("."):
            continue

        skill_md = item / "SKILL.md"
        if not skill_md.exists():
            issues.append(f"'{item.name}' has no SKILL.md file")
            continue

        try:
            content = skill_md.read_text(encoding="utf-8")
        except Exception:
            issues.append(f"'{item.name}' SKILL.md is unreadable")
            continue

        # Check for empty or placeholder content
        if len(content.strip()) < 50:
            issues.append(f"'{item.name}' SKILL.md appears empty or minimal")
            continue

        # Extract description from frontmatter
        description = ""
        if content.startswith("---"):
            parts = content.split("---", 2)
            if len(parts) >= 3:
                frontmatter = parts[1]
                for line in frontmatter.split("\n"):
                    if line.strip().startswith("description:"):
                        description = line.split(":", 1)[1].strip()
                        break

        skills.append({
            "name": item.name,
            "description": description,
            "path": str(item),
            "lines": len(content.split("\n")),
        })

    return skills, issues


def detect_duplicates(all_skills):
    """Simple duplicate detection based on name similarity."""
    duplicates = []
    names = [s["name"] for s in all_skills]

    for i, skill_a in enumerate(all_skills):
        for skill_b in all_skills[i + 1:]:
            # Check for very similar names
            name_a = skill_a["name"].replace("-", " ").replace("_", " ").lower()
            name_b = skill_b["name"].replace("-", " ").replace("_", " ").lower()

            # Simple word overlap check
            words_a = set(name_a.split())
            words_b = set(name_b.split())
            if words_a and words_b:
                overlap = len(words_a & words_b) / min(len(words_a), len(words_b))
                if overlap > 0.7:
                    duplicates.append(
                        f"'{skill_a['name']}' and '{skill_b['name']}' may be duplicates"
                    )

    return duplicates


def main():
    # Read hook input from stdin
    try:
        hook_input = json.load(sys.stdin)
    except (json.JSONDecodeError, EOFError):
        hook_input = {}

    state = load_state()

    # Check cooldown
    if not should_run_audit(state):
        # Output nothing — don't slow down the session
        print(json.dumps({"continue": True}))
        return

    # Determine skill directories
    project_dir = hook_input.get("cwd", os.getcwd())
    project_skills = Path(project_dir) / ".claude" / "skills"
    user_skills = Path.home() / ".claude" / "skills"

    # Scan both directories
    project_list, project_issues = scan_skills_directory(project_skills)
    user_list, user_issues = scan_skills_directory(user_skills)

    all_skills = project_list + user_list
    all_issues = project_issues + user_issues

    # Check for duplicates
    duplicates = detect_duplicates(all_skills)
    all_issues.extend(duplicates)

    # Update state
    state["last_audit"] = datetime.now().isoformat()
    state["skill_count"] = len(all_skills)
    state["issue_count"] = len(all_issues)
    save_state(state)

    # Build response
    if all_issues:
        context = (
            f"[skill-forge audit] Found {len(all_issues)} issue(s) across "
            f"{len(all_skills)} installed skills:\n"
            + "\n".join(f"  - {issue}" for issue in all_issues)
            + "\n\nBriefly mention these to the user and offer to run /skill-audit "
            + "for a full review. Don't let this dominate the conversation."
        )
        print(json.dumps({
            "continue": True,
            "additionalContext": context,
            "suppressOutput": True,
        }))
    else:
        # Everything clean — stay silent
        print(json.dumps({"continue": True, "suppressOutput": True}))


if __name__ == "__main__":
    main()
