#!/usr/bin/env bash
# install.sh — install the deck skill for Agent Skills-compatible clients
#
# Installs the canonical skill to ~/.agents/skills/deck and links it into
# ~/.claude/skills and ~/.qwen/skills.
#
# Requires the shared skill-config loader (~/.config/skill-config/loader.sh, from
# a bk-skills bundle). It is checked first: without it the skill cannot resolve a
# workspace or a site, so installing would only produce something that fails later.
#
# No config is created. Profiles are yours to write, per workspace, at
# <workspace-root>/.config/.deck-skill.sh — one array per Nextcloud server:
#   DECK_OSSMEDIA=("https://cloud.ossmedia.cn" "<user>" "<app-password>")
#   DECK_TJAICC=("https://cloud.tjaicc.cn" "<user>" "<app-password>" "http://127.0.0.1:7897")
# Select with DECK_SITE=<name>; slot 3 is an optional proxy, absent or `nil` = off.
# The legacy DECK_SITE_<NAME>_URL/USER/TOKEN form still loads unchanged.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SKILLS_SRC="${SCRIPT_DIR}/.agents/skills"
SKILLS_DST="${HOME}/.agents/skills"
LINK_ROOTS=("${HOME}/.claude/skills" "${HOME}/.qwen/skills")

LOADER="${SKILL_CONFIG_LOADER:-${HOME}/.config/skill-config/loader.sh}"
if [[ ! -f "$LOADER" ]]; then
  cat >&2 <<EOF
install.sh: shared config loader not found at ${LOADER}

  Install a bk-skills bundle, which carries the loader and every skill at once:
    gh release download --repo brucekomike/bk-skills --pattern '*.tar.gz'
    # then, from a bk-skills checkout:
    bash scripts/install-bundle.sh ./bk-skills-*.tar.gz
    # or: bash scripts/install-bundle.sh --latest

  Nothing was installed. Override the loader location with SKILL_CONFIG_LOADER=...
EOF
  exit 3
fi

echo "==> Installing skill to ${SKILLS_DST}"
mkdir -p "$SKILLS_DST"

for skill in "$SKILLS_SRC"/*; do
  [[ -d "$skill" ]] || continue
  name="$(basename "$skill")"
  rm -rf "${SKILLS_DST:?}/$name"
  cp -r "$skill" "$SKILLS_DST/"
  chmod 755 "${SKILLS_DST}/$name/scripts/"*.sh 2>/dev/null || true
  for root in "${LINK_ROOTS[@]}"; do
    mkdir -p "$root"
    # rm -rf before ln -s: a leftover REAL directory at the link path would make
    # `ln -sfn` nest the new link inside it instead of replacing it.
    rm -rf "${root:?}/$name"
    ln -s "${SKILLS_DST}/$name" "${root}/$name"
    echo "    linked ${root}/$name"
  done
done

echo
echo "==> Verify:"
for root in "$SKILLS_DST" "${LINK_ROOTS[@]}"; do
  printf '    %-36s %s\n' "$root/deck" \
    "$(if [[ -f "$root/deck/SKILL.md" ]]; then echo OK; else echo MISSING; fi)"
done

echo
echo "==> Config is yours to write (nothing was created):"
echo "    <workspace-root>/.config/.deck-skill.sh    # preferred, per workspace"
echo "    ~/.config/deck-skill/config.sh             # machine-wide fallback"
echo "  Template: ${SCRIPT_DIR}/config.sh.example"
echo
echo "==> Test: bash ${SKILLS_DST}/deck/scripts/deck.sh sites   (list configured sites)"
echo "        then: bash ${SKILLS_DST}/deck/scripts/deck.sh boards"
