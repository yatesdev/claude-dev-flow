# Profile pack example

A profile pack is a plugin that gives dev-flow profiles to a team. It has no skills.

- `.claude-plugin/plugin.json`: `dependencies` gives `dev-flow@dev-flow`.
- `dev-flow/profiles/*.md`: the profiles. Each one has `contract: 1`.
- `dev-flow/ticket-styles/`: ticket style guides. A profile selects one with `ticket-style:`, relative to the profile file.
- `dev-flow/dictionaries/`: STE term files with the header row `word pos status use_instead note`, with tabs between. A profile selects one with `dictionary:`.

dev-flow finds a pack when the pack plugin is on for the user or for the project.
To turn it on for one repo, add it to `enabledPlugins` in the repo `.claude/settings.json`.
Your own profile with the same name replaces the pack profile.
