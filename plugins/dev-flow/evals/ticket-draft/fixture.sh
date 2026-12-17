set -e
g() { git -c user.name=eval -c user.email=eval@example.com -c init.defaultBranch=main "$@"; }
g init -q --bare .origin.git
g init -q .
g commit -q --allow-empty -m init
git remote add origin "$PWD/.origin.git"
git push -q origin main
git remote set-head origin main
