set -e
g() { git -c user.name=eval -c user.email=eval@example.com -c init.defaultBranch=main "$@"; }
g init -q --bare .origin.git
g init -q .
g commit -q --allow-empty -m init
git remote add origin "$PWD/.origin.git"
git push -q origin main
git remote set-head origin main
mkdir -p .tickets "$HOME/.config/dev-flow/profiles"
cat > .tickets/ABC-1.json <<'EOF'
{"key":"ABC-1","summary":"Add retry to the export job","description":"The export job stops on the first network error.\n\nAcceptance criteria:\n- Verify that the job tries 3 times."}
EOF
cat > "$HOME/.config/dev-flow/profiles/fake.md" <<EOF
---
name: fake
contract: 1
paths:
  - $(pwd -P)
---

# fake

## Tracker
A fake tracker for evals.
- Key pattern: \`[A-Z]+-[0-9]+\`.
- Read: \`cat "\$ROOT/.tickets/KEY.json"\`
- Keep: \`.summary\`, \`.description\`, acceptance criteria from the description.
- Related keys: none.

## Branch
- Format: \`feature/KEY-camelCaseSummary\`.

## Label
\`printf %s "BRANCH" | sed 's#/#-#g'\`

## Base
\`main\`
EOF
