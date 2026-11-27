# Spec: HF_claude_steering parent repo

Status: agreed 2026-11-27 (grilling session, Q1–Q19). Not yet implemented.

## Problem Statement

The way Yanick and Claude work on the SAII project took a lot of work to set up: Tag folders built from the lecturer's slides, Aufträge and Abgaben extracted from course material, grilling before acting, tracking in STATUS/LEARNINGS/GLOSSARY/ADRs, English tracking and German Abgaben. All of it lives inside the SAII project repo, mixed with SAII-specific content (Zeiterfassung, LM1/LM2, team naming). The next HF Module (e.g. OOP) would have to copy and re-adapt it by hand, and improvements made in one Module wouldn't reach the others.

## Solution

A new private parent repo `HF_claude_steering` (`~/projects/HF_claude_steering`, GitHub `kcinay055679/HF_claude_steering`). It holds the generic way of working: a working agreement, a study-process glossary, cross-Module ADRs, a Module template and Claude skills. Each Module (one course) is a git submodule under `modules/<code>`. SAII becomes the first one, `modules/saii`, still pointing at its existing public repo `HF_SAII_f-ju-gothe`, with the app repo `zeiterfassung/` nested inside as before. Claude is always started from the parent, so the skills and the generic agreement are always loaded, and the Module's own `CLAUDE.md` loads once Claude works in it.

## User Stories

1. As Yanick, I want one parent repo for all my HF Modules, so that the way I work with Claude is defined once.
2. As Yanick, I want each Module to stay its own repo, so that team members and the lecturer can keep using the existing public links.
3. As Yanick, I want SAII's repo history and remote unchanged, so that nothing the team already has breaks.
4. As Yanick, I want the gitignored course material (`docs/`) of SAII preserved through the migration, so that I don't have to download it again.
5. As Yanick, I want Modules in `modules/<code>` with short lowercase codes, so that the parent root stays readable and the `HF_` prefix isn't repeated.
6. As Yanick, I want a skill that turns new course material in a Module's `docs/` into a Tag README (Ziel, Aufträge, Abgaben table, Status checklist), so that I don't repeat the manual reading and extraction each course day.
7. As Yanick, I want that skill to handle PDF, PPTX, HTML, ZIP (listed, not unpacked into git) and images, and to only list videos, so that every format the lecturers hand out is covered.
8. As Yanick, I want that skill to update STATUS (roadmap, open Abgaben) and log contradictions with the Modulplan in LEARNINGS, so that tracking stays current without a separate step.
9. As Yanick, I want material that isn't a Tag (Modulplan, timetable) noted in the Module README instead of producing a Tag folder, so that the Tag list only holds real course days.
10. As Yanick, I want that skill to never write Abgaben, so that I decide what gets handed in.
11. As Yanick, I want a skill that scaffolds a new Module from a template and adds it as a submodule, so that starting OOP takes minutes.
12. As Yanick, I want that skill to ask for code, full name, semester and team name, so that file naming for Abgaben (e.g. `f_you_goethe_26a_SAII`) is right from the start.
13. As Yanick, I want that skill to create a GitHub repo only after I confirm public or private, so that nothing gets published without my OK.
14. As Yanick, I want a skill that closes a Tag (day checklist, STATUS, LEARNINGS, commit), so that the end of a course day always leaves tracking consistent.
15. As Yanick, I want a generic working agreement in the parent (roles, grilling flow, Tag folders, drafts vs Abgaben, English tracking / German Abgaben, rules before deleting or moving), so that every Module follows the same process.
16. As Yanick, I want each Module to keep only its specific agreement parts (team, file naming, app repo, start Tag), so that there is no duplicated text drifting apart.
17. As Yanick, I want a parent glossary with the study-process terms (Module, Tag, Auftrag, Abgabe, Lecturer, Team), so that these terms mean the same in every Module.
18. As Yanick, I want each Module glossary to keep only its product terms and link to the parent, so that a term is defined in exactly one place.
19. As Yanick, I want cross-Module decisions as ADRs in the parent, so that decisions like "Modules as submodules" have one home.
20. As Yanick, I want Tag folders to work the same in every Module (`spec/tagNN_YYYY-MM-DD/` after the lecturer's slide numbering, mirrored in `abgaben/`, created only once slides exist), with the start Tag set per Module, so that a new Module can start at Tag 01 while SAII starts at Tag 08.
21. As Yanick, I want the parent's `CLAUDE.md` to list the Modules (code, path, repo, status), the skills and the commit chain, so that Claude knows the setup at the start of every session.
22. As Yanick, I want a README with clone instructions (`git clone --recurse-submodules`), so that I can set the repo up on another machine.
23. As Yanick, I want each Module's `CLAUDE.md` to say "start Claude in `HF_claude_steering/`", so that I don't end up in a session without the skills.
24. As Yanick, I want the commit chain to stay app → Module → parent, with the parent bumping Module pointers lazily (only when parent files change or at session end), so that the parent history isn't flooded with pointer bumps.
25. As Yanick, I want the parent repo private, so that personal notes about courses can go there later.
26. As Yanick, I want commits without any Claude/AI attribution, so that the history follows my global rule.

## Implementation Decisions

- **Repo:** new private repo `HF_claude_steering` at `~/projects/HF_claude_steering`, remote `kcinay055679/HF_claude_steering`, created with `gh repo create --private` as the last migration step.
- **Term "Module":** one course = one Module = one submodule. "Class", "lecture" and "Kurs" are avoided ("Klasse" is already 26a).
- **Layout:** parent root holds `CLAUDE.md`, `README.md`, `WORKING-AGREEMENT.md`, `GLOSSARY.md`, `adr/`, `.claude/skills/`, `templates/module/`, `modules/`.
- **Modules as submodules:** `modules/<code>` in lowercase (`modules/saii`). GitHub repo names stay unchanged. Nested submodules (SAII's `zeiterfassung/`) stay as they are.
- **Skill location:** plain project skills in the parent's `.claude/skills/`. Claude is always started from the parent. Reason: skill lookup stops at the repo root, so a session started inside a Module (its own `.git`) most likely wouldn't see parent skills, while the parent `CLAUDE.md` would still load. A plugin/marketplace would work from anywhere but needs a manifest and install step; revisit only if starting inside a Module becomes necessary.
- **Skills (first set):**
  - `ingest-course-material`: reads a Module's `docs/`, writes the Tag README, updates STATUS and LEARNINGS, notes non-Tag material in the Module README. Never writes Abgaben.
  - `new-module`: asks for code, full name, semester, team name, and whether to create a GitHub repo (public/private, only with OK). Copies `templates/module/`, adds the submodule. An app repo is added by hand later.
  - `close-tag`: ticks the day checklist, updates STATUS and LEARNINGS, commits.
- **Generic vs Module-specific split:** the parent owns the process (working agreement, study-process glossary, cross-Module ADRs, template, skills). The Module owns `CLAUDE.md`, product glossary, ADRs, STATUS, LEARNINGS, Tag folders, team name, file naming, app submodule. SAII's working agreement and glossary shrink to the SAII-only parts and link up.
- **Course material:** stays per Module in `docs/`, gitignored. No shared `docs/` in the parent.
- **First parent ADR:** "Modules as submodules under a steering repo".
- **Language:** tracking and steering files in plain English, Abgaben in German.
- **Migration order:**
  1. Create the parent with steering files, skills and template.
  2. `mv ~/projects/HF_SAII ~/projects/HF_claude_steering/modules/saii`, then `git submodule add git@github.com:kcinay055679/HF_SAII_f-ju-gothe.git modules/saii` to adopt the existing repo in place (keeps `docs/`).
  3. Trim SAII's `WORKING-AGREEMENT.md`, `GLOSSARY.md` and `CLAUDE.md`; commit and push in SAII.
  4. Bump the pointer and commit in the parent.
  5. `gh repo create --private` and push.
  The running Claude session uses the old path; afterwards Claude is restarted in the parent. Project memory under the old path is empty, so nothing needs carrying over.

## Testing Decisions

No code is tested; the checks verify the setup from the outside:

- **Migration integrity:** file count and checksums of SAII's `docs/` match before and after the move; `git -C modules/saii status` is clean and its remote and `HEAD` are unchanged; `git submodule status --recursive` lists `modules/saii` and `modules/saii/zeiterfassung` without a `-` or `+` prefix.
- **Fresh clone:** `git clone --recurse-submodules` of the parent into the scratchpad produces `modules/saii/zeiterfassung` with content.
- **Skill discovery:** `claude` started in the parent lists the three skills; working in `modules/saii` loads SAII's `CLAUDE.md`.
- **ingest-course-material:** run on the Tag 10 material (`docs/General/OneDrive_1_11-13-2026/`) and compare against the existing `spec/tag10_2026-11-13/README.md`: same Aufträge and Abgaben. Prior art: the hand-written Tag 08–10 READMEs.
- **new-module:** first real run is OOP (`~/projects/HF_OOP` material), outside this spec.

## Out of Scope

- Adding OOP or any other Module (done later with `new-module`).
- `gibb-hf` and `hf-shared-vault` (the class's shared Obsidian vault).
- An Abgabe-export skill (drawio → PDF, German naming); added once a second Module needs it.
- A plugin/marketplace for the skills.
- Any change to the Zeiterfassung app or its IaC.

## Further Notes

- This spec is stored in the SAII repo because the parent doesn't exist yet. Move it to the parent (e.g. `spec/` or alongside ADR-0001) during step 1 of the migration.
- The `HF_SAII` working copy moves, so any open editor or terminal pointing at `~/projects/HF_SAII` has to be reopened.
