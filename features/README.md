# Feature modules

Feature-specific runtime logic should live in a focused header or source file and be imported by `Tweak.xm` only after its shared helpers are declared. Every feature should document its supported TikTok build, local data footprint, discovery/eligibility rules, reset behavior, known limitations, and exact-device acceptance checks.

Current module:

- [Comment wallpaper](comment-wallpaper/README.md) — local image behind an eligible, comment-named panel view; no changes to child controls or network behavior.

Do not add empty feature folders as placeholders. Add a folder when it contains implementation notes, a verification checklist, or reusable tests.
