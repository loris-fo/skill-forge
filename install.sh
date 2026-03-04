#!/usr/bin/env bash
set -euo pipefail

# skill-forge installer
# Usage: bash install.sh            (Claude Code default)
#        bash install.sh --universal (multi-agent setup)

BOLD='\033[1m'
DIM='\033[2m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SKILL_FORGE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Parse flags ---
UNIVERSAL=false
for arg in "$@"; do
    case $arg in
        --universal) UNIVERSAL=true ;;
    esac
done

if [ "$UNIVERSAL" = true ]; then
    SKILLS_DIR="$HOME/.agent/skills"
    INSTALL_LABEL="universal (.agent/skills/)"
else
    SKILLS_DIR="$HOME/.claude/skills"
    INSTALL_LABEL="Claude Code (~/.claude/skills/)"
fi

HOOKS_DIR="$HOME/.claude/hooks"
SETTINGS_FILE="$HOME/.claude/settings.json"
CLAUDE_MD="$HOME/.claude/CLAUDE.md"

echo -e "${BOLD}${CYAN}"
echo "  ╔═══════════════════════════════════╗"
echo "  ║         ⚒️  skill-forge            ║"
echo "  ║   Dynamic skill management for    ║"
echo "  ║       AI coding agents            ║"
echo "  ╚═══════════════════════════════════╝"
echo -e "${NC}"
echo -e "  Installing to: ${CYAN}${INSTALL_LABEL}${NC}\n"

# --- Install skills ---

echo -e "${BOLD}Installing skills...${NC}"

mkdir -p "$SKILLS_DIR"

# Copy skill-factory
if [ -d "$SKILLS_DIR/skill-factory" ]; then
    echo -e "  ${YELLOW}↻${NC} skill-factory (updating existing)"
    rm -rf "$SKILLS_DIR/skill-factory"
else
    echo -e "  ${GREEN}+${NC} skill-factory"
fi
cp -r "$SKILL_FORGE_DIR/skill-factory" "$SKILLS_DIR/skill-factory"

# Copy skill-audit
if [ -d "$SKILLS_DIR/skill-audit" ]; then
    echo -e "  ${YELLOW}↻${NC} skill-audit (updating existing)"
    rm -rf "$SKILLS_DIR/skill-audit"
else
    echo -e "  ${GREEN}+${NC} skill-audit"
fi
cp -r "$SKILL_FORGE_DIR/skill-audit" "$SKILLS_DIR/skill-audit"

# --- Install hook (Claude Code only) ---

if [ "$UNIVERSAL" = false ]; then
    echo -e "\n${BOLD}Installing session hook (Claude Code)...${NC}"

    mkdir -p "$HOOKS_DIR"
    cp "$SKILL_FORGE_DIR/hooks/skill-audit-session.py" "$HOOKS_DIR/skill-audit-session.py"
    chmod +x "$HOOKS_DIR/skill-audit-session.py"
    echo -e "  ${GREEN}+${NC} skill-audit-session.py → $HOOKS_DIR/"

    # --- Configure settings.json hook ---

    echo -e "\n${BOLD}Configuring session hook...${NC}"

    if [ -f "$SETTINGS_FILE" ]; then
        if grep -q "skill-audit-session" "$SETTINGS_FILE" 2>/dev/null; then
            echo -e "  ${DIM}Session hook already configured, skipping${NC}"
        else
            echo -e "  ${YELLOW}⚠${NC}  Your settings.json already exists."
            echo -e "  Add this hook manually to ${CYAN}$SETTINGS_FILE${NC}:"
            echo ""
            echo '  "hooks": {'
            echo '    "SessionStart": ['
            echo '      {'
            echo '        "matcher": "",'
            echo '        "hooks": ['
            echo '          {'
            echo '            "type": "command",'
            echo "            \"command\": \"python3 $HOOKS_DIR/skill-audit-session.py\""
            echo '          }'
            echo '        ]'
            echo '      }'
            echo '    ]'
            echo '  }'
            echo ""
            echo -e "  ${DIM}(Merge with any existing hooks in your settings)${NC}"
        fi
    else
        cat > "$SETTINGS_FILE" << EOF
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "python3 $HOOKS_DIR/skill-audit-session.py"
          }
        ]
      }
    ]
  }
}
EOF
        echo -e "  ${GREEN}+${NC} Created $SETTINGS_FILE with session hook"
    fi

    # --- Append instruction snippet ---

    echo -e "\n${BOLD}Configuring CLAUDE.md...${NC}"

    SNIPPET_MARKER="## Skill awareness"

    if [ -f "$CLAUDE_MD" ]; then
        if grep -q "$SNIPPET_MARKER" "$CLAUDE_MD" 2>/dev/null; then
            echo -e "  ${DIM}CLAUDE.md already contains skill-forge snippet, skipping${NC}"
        else
            echo "" >> "$CLAUDE_MD"
            sed -n '/^---$/,$ p' "$SKILL_FORGE_DIR/instructions/snippet.md" | tail -n +2 >> "$CLAUDE_MD"
            echo -e "  ${GREEN}+${NC} Appended skill-forge snippet to $CLAUDE_MD"
        fi
    else
        mkdir -p "$(dirname "$CLAUDE_MD")"
        sed -n '/^---$/,$ p' "$SKILL_FORGE_DIR/instructions/snippet.md" | tail -n +2 > "$CLAUDE_MD"
        echo -e "  ${GREEN}+${NC} Created $CLAUDE_MD with skill-forge snippet"
    fi
else
    echo -e "\n${DIM}Skipping hook and instruction file setup (universal mode)."
    echo -e "Add the contents of instructions/snippet.md to your agent's instruction file"
    echo -e "(CLAUDE.md, .cursorrules, .windsurfrules, AGENTS.md, etc.)${NC}"
fi

# --- Done ---

echo -e "\n${BOLD}${GREEN}✓ skill-forge installed successfully!${NC}\n"
echo -e "${BOLD}What's included:${NC}"
echo -e "  ${CYAN}skill-factory${NC}  — Agent auto-creates skills when tasks would benefit"
echo -e "  ${CYAN}skill-audit${NC}  — Reviews skill health on session start + via /skill-audit"
if [ "$UNIVERSAL" = false ]; then
    echo -e "  ${CYAN}session hook${NC}   — Triggers lightweight audit on each new session"
    echo -e "  ${CYAN}CLAUDE.md${NC}      — Meta-heuristic for proactive skill creation"
fi
echo ""
echo -e "${DIM}To uninstall:"
echo -e "  rm -rf $SKILLS_DIR/skill-factory $SKILLS_DIR/skill-audit"
if [ "$UNIVERSAL" = false ]; then
    echo -e "  rm -f $HOOKS_DIR/skill-audit-session.py"
    echo -e "  Remove the 'Skill awareness' section from $CLAUDE_MD"
    echo -e "  Remove the SessionStart hook from $SETTINGS_FILE"
fi
echo -e "${NC}"
