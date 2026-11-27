# Working agreement: SAII

Only what is specific to SAII. The process (roles, grilling, Tag folders, drafts vs Abgaben, language, rules before deleting or moving) is in the parent [`HF_claude_steering/WORKING-AGREEMENT.md`](../../../WORKING-AGREEMENT.md). Repo layout and commands are in the root `CLAUDE.md`.

## Team and roles

- **Team:** f_you_goethe, Klasse 26a, SAII HS2026. Yanick hands in Abgaben via Teams.
- Places only Yanick reaches: Smartlearn, Teams, the VMs LM1/LM2/KL1/KL2/LF1.

## Conventions

- **Start Tag:** Tag folders from Tag 08 (project start) on.
- **File names for Abgaben:** `f_you_goethe_26a_SAII.<ext>`, `f_you_goethe_26a_SAII_AblaufProjekt.<ext>`, and `f_you_goethe_26a_SAII_<Thema>.<ext>` for the rest.
- **Ownership of status:** `STATUS.md` owns the 13 work packages from the team's Ablaufplan and only links to day items.
- **Specs:** product-wide in `spec/zeiterfassung-spec.md`, per Tag in `spec/tagNN_…/spec.md`.
- **The app** (`zeiterfassung/`) is the baseline, the product spec is the target. Gaps are listed in the spec's "Baseline" section.
- **Domain terms:** from `GLOSSARY.md` (Person, Stamp, Admin, …), not Benutzer/Buchung.
- **Diagrams:** living `.drawio` sources go in `spec/diagrams/`, every Abgabe is a PDF exported from them with "include a copy of my diagram". A lost source gets regenerated from the PDF and committed unchanged first, then edited in a separate commit.

## Git

- Project repo `HF_SAII_f-ju-gothe` (this one, mounted as `modules/saii` in the parent) + app repo `SAII_Zeiterfassung` as submodule `zeiterfassung/` (ADR-0007), both public, both on `main`.
- Commit chain: `zeiterfassung/` first, then the pointer here, then the parent lazily (parent `CLAUDE.md`).
- `docs/` (course material) is not committed. `CLAUDE.md` is committed via a per-repo override of the global gitignore.
