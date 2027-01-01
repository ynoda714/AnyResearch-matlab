# Changelog

&nbsp; [日本語](docs/ja/CHANGELOG.ja.md)

All notable changes to this project are documented in this file.

This changelog is the high-level release-oriented record.

The format is loosely based on Keep a Changelog.

## [2.0.0] - 2027-01-01

### Added
- **Load past conditions...** in the app and `load_run_conditions` in code fill in the
  conditions of an earlier search or batch run. Runs made before this release have no
  recorded conditions.
- **Export code** in the app and `export_run_code` in code write a script that repeats a
  recorded run or batch.
- `run_meta.json` records search conditions, effective settings, and available counts,
  including for failed runs. Batch runs record conditions and results in `batch_meta.json`
  and copy the institution list to `institutions_used.csv`.
- Funding information: `funders` and `awards` in the JSONL, CSV and Detail sheet
  (empty for arXiv rows).
- When an institution name matches nothing, or several institutions, the app lists the
  candidates to select from.
- With an institution condition, the Summary sheet lists the first-author affiliations of
  the results and whether each matched.
- Batch tab: country, language, Open Access and sort order for the run; **Run with this
  list** to skip candidate generation; the run step shows the institutions and list used.
- Search tab: **Also search arXiv (preprints)**, off by default.
- `run_batch_from_institutions_list` accepts `requireAbstract` and `maxRecords`, and returns
  `institution_id_check`, `institution_id_mismatches` and `accounts_without_targets`.
- The app shows whether an API key is set, and says at startup when it is missing.

### Changed
These change **which works or institutions you get** compared with 1.15.0:
- Institution names must match as a whole (case, punctuation, a leading "The" and `&` / `and`
  are ignored). Partial matches, university hospitals, former names and abbreviations are no
  longer added automatically; a search whose name matches nothing now stops with a list of
  candidates.
- An institution ID is no longer widened by a name given with it.
- When several institutions share a name, an ID or a single country filter is required.
- arXiv results are not added when an institution, country, document type or citation
  condition, or a seed work, is set.
- `main_run_pipeline.m` now has `useArxiv = false`.
- Seed (citation traversal) searches now apply the first-author institution condition.
- Candidate lists pre-select (`include=1`) whole-name matches only. Regenerating with
  `mergeWith` sets `include=0` on listed IDs that belong to another institution, and a batch
  run warns about them.
- **Include all** selects only rows whose name matches the account.

Other behavior changes:
- `search_results.csv` no longer has `author`, `institution`, `first_author_institution` or
  `last_author_institution`. Use `first_author_name`, `first_author_institutions` (for both
  `institution` and `first_author_institution`) and `last_author_institutions`. JSONL is
  unchanged in this respect.
- `run_pipeline`, the app, and batch runs now use their search arguments instead of
  `ANYRESEARCH_OPENALEX_*` search-setting environment variables (such as `FILTER`, `SORT`,
  and `MAX_PAGES`). The API key still prefers the environment over `config/settings.json`;
  `mailto` uses the argument if supplied, otherwise the environment. Direct calls to
  `fetch_and_normalize_works` with a settings file retain environment overrides.
- Relative paths are now resolved against the project root, not the current folder, so output
  may land in a different place than before when you run from another folder.
- `run_meta.json` records paths relative to the project root.
- Runs started in the same second now receive separate, numbered output folders.
- Python package versions in `src/python/requirements.txt` are pinned.
- The graphical interface moved to `mlapp/AnyResearchApp.mlapp`.
- `config/settings.example.json` lists only the API key; its other entries were not used.

### Fixed
- Output files are easier to read: CSV and Detail put short identifying columns first and long
  text last, Excel column widths are capped, and Overview shows the first author and
  affiliation.
- arXiv queries now follow the Query syntax (parentheses, `AND` / `OR`), and the date range
  applies to every branch of an OR.
- A failed arXiv fetch is reported, and arXiv rows are counted apart from the fetch limit.
- An institution ID no longer matches a longer ID that starts with it.
- The count shown before a search now reflects the first-author institution name.
- Search terms containing `&`, `#`, `%` or `+` no longer break the request.
- Institution lists with many spaces in names are read correctly.
- Giving only a CSV no longer fails when appending to the candidate ledger or rebuilding Excel.
- The Excel Config sheet fills `total_hits` and records a relative run folder.
- Institution-name and PDF lookups now send the API key.
- `mailto` is no longer written to run-folder records.
- The app fits a narrow window, shows save failures in Batch Steps 2 and 3, names accounts
  that a batch would leave out, and shows the output folder path where folders cannot be
  opened (MATLAB Online).
- The app and log say when MATLAB is not using the repository `venv/`.
- The tooltips of **First-author institution** and **Institution ID** describe how the two
  fields are matched now.

## [1.15.0] - 2026-10-05

### Added
- In Batch Step 1, choose the institution-list CSV that candidates start from with
  **Load institutions CSV...**, or select **Start new list** to start without one.
  The selected list's full path is shown in the app.

### Changed
- Promoting reviewed candidates now asks where to save the list, with a new
  date-stamped name suggested by default. The saved list becomes the input for
  subsequent batch runs. Saving over an existing file requires confirmation and
  retains the old file as a `.bak` backup. If no different list is selected,
  `data/list/institutions.csv` remains the default starting list.

## [1.14.0] - 2026-10-02

### Added
- One search syntax for **Query**, **Country code** and the PDF keyword evidence:
  space = AND, `|` = OR, `"..."` = exact phrase, `( )` = grouping.
  Uppercase `AND` / `OR` are accepted as the same operations.
- **Country code** accepts several countries: `JP|US` (any of them) and `JP+US`
  (works with authors from every listed country, e.g. international
  co-authorship). `,` and `;` also work as OR separators, and codes are
  upper-cased automatically.
- A **Search in** choice on the Search tab (`searchField` in scripts):
  `all` (default, as before) searches title, abstract and full text;
  `title_and_abstract` searches only the title and abstract, which is what the
  results table shows. The choice is recorded in `run_meta.json`.
- Tooltips for Query, Country code and Search in explain the syntax.

### Changed
- Query and Country code are now validated before a search starts. Invalid
  input stops the run with "Check your input" and a message that says how to fix
  it, instead of failing at OpenAlex or returning unexpected results. The Batch
  query is validated the same way.
- AND and OR can no longer be mixed in one Query without parentheses:
  `a b | c` is rejected; write `a (b | c)` or `(a b) | c`.
- Keyword evidence in downloaded PDFs (Layer 3) now follows the Query syntax.
  A PDF matches when its text satisfies the whole expression, so
  `MATLAB Simulink` and `a | b` are found. Previously the whole query was
  searched as one continuous phrase.

### Fixed
- `JP,US` in Country code used to fail with an OpenAlex HTTP 400 error. It is now
  treated as `JP|US`.

## [1.13.0] - 2026-10-02

### Added
- The Search tab now has a **Max records** field (default: 1,000). Before a
  keyword search, it checks the match count once and asks whether to fetch the
  first N works, all matches for that run, or cancel only when the limit is
  exceeded. Completion messages show the retrieved and matching counts when
  the limit is reached, and explain that first-author institution searches are
  counted before that additional filter. Fetching all does not change the
  field value, scripts can set the per-search limit, and snowball searches skip
  this check.
- An **Open output folder** button at the bottom of the window becomes
  available after a successful Search or Batch run.
- When a DOI or OpenAlex Work ID is entered as the Search query while Seed is
  empty, the app offers to move it to Seed, search it as a keyword, or cancel.
- In Batch Step 2, rows carried over from the previous institution list are
  shown in grey. **Include all** selects only rows with an institution ID, and
  **Include none** clears every selection.
- Batch Step 2 now reports newly found and carried-over rows and confirms when
  a review is saved. Replacing an existing reviewed list requires confirmation
  with the old and new included-row counts; the old list is backed up.
- Batch summaries now include a dedicated filter column.
- Added tooltips for Country, Language, Minimum citations, Sort, Top N,
  First-author institution, Institution ID, and Seed.

### Changed
- Default dates in both Search and Batch are now the year ending today instead
  of fixed calendar dates.
- In the Batch review table, newly found rows appear first and the status
  column is beside the account. The Institution ID field is wider, and Step 3
  explains that only included rows are searched and that replacing an existing
  list requires confirmation and retains a backup.
- While an operation is running, Search, Generate, Save review, Promote, Run
  batch, Save API key, and Back are disabled until it finishes.
- Alerts and status messages now distinguish input problems from run failures,
  such as by using the title **Check your input**.

### Fixed
- Legacy two-column institution lists no longer become silently excluded when
  merged with newly generated candidates; their rows remain included.
- Batch dry-run filters are no longer displayed as errors; they are recorded
  separately in the batch summary.
- Searches with no matches now create the same set of result artifacts as
  other searches, including a header-only CSV and an empty results file.
- Pipeline warning messages no longer display garbled arrow characters.

### Security
- OpenAlex request errors from candidate generation, institution lookup, Seed
  resolution, reference resolution, and API usage checks now also remove the
  API key before they are shown.

### Documentation
- README and Quickstart FAQs (English and Japanese) now document Max records
  and its count check, the output-folder button, and the grey carried-over
  Batch rows with **Include all** / **Include none**.

## [1.12.4] - 2026-10-02

### Fixed
- Searches sorted by relevance no longer fail with an OpenAlex HTTP 400 error.
- Minimum and maximum citation filters now include their boundary values: a
  minimum of 5 returns works with 5 or more citations, and a maximum of 5
  returns works with 5 or fewer citations.
- Starting a search without an OpenAlex API key now shows the intended
  "API Key is not configured" message instead of an unrelated array-size error.

### Security
- The OpenAlex API key is no longer written to run-folder logs or shown in
  OpenAlex request error messages in alerts and logs. Run folders created by
  earlier versions still contain the key in `logs/settings_front_override.json`;
  delete that file before sharing such a folder.

### Documentation
- README and Quickstart FAQ: one search retrieves up to 1,000 works by default;
  pass `maxPages` to `run_pipeline` to retrieve more. As OpenAlex may update a
  total while a search's pages are being retrieved, the saved row count can
  differ slightly from the initial hit count.

## [1.12.3] - 2026-09-30

### Changed
- Short inputs (dates, citation counts, language, country code, Top N, PDF limit,
  snowball mode) are now compact and left-aligned instead of stretching across
  half the window, so the eye no longer sweeps between a label and a far-right
  value. Long free-text inputs (query, seed ID, institution names) keep the
  full width. In Batch, the action buttons sit under their inputs.

## [1.12.2] - 2026-09-30

### Changed
- The status bar no longer says "Configure Search and select Run Search." when
  the app starts; it shows a neutral "Ready." because the bar is shared by all tabs.

### Documentation
- Quickstart: documented that the Settings tab shows the API Key while it is
  typed (a standard text field, no masking), that it is stored in plain text in
  the Git-ignored `config/settings.json`, and that `ANYRESEARCH_OPENALEX_API_KEY`
  avoids showing it in the app.

### Accessibility
- Each input is now associated with its visible label, so screen readers can
  announce the label text (no visual change).

## [1.12.1] - 2026-09-30

### Changed
- Batch: the example defaults (target institution names, query) are now
  placeholders, as in Search, so they are not mistaken for entered values.
- The PDF limit label now reads "PDF check limit (first N results)", which is
  what the option does (it limits how many of the first results are checked).

### Fixed
- **Batch: the Step 1 -> Step 2 transition failed.** The candidate table rejected
  the candidate CSV (text cells, and a `works_count` column the table does not
  show). Candidates now load, and saving the review keeps every CSV column
  (including `works_count`) and blank cells blank.
- Saving the API key no longer raises a raw error when `config/settings.json`
  is unreadable or its folder is missing; the status bar and an alert explain
  the failure and the typed key is kept.
- Contradictory inputs are rejected with a clear message: From date after To
  date (Search and Batch) and Minimum citations above Maximum citations.
  Unset Batch dates now mean "unrestricted", as in Search.
- A Batch dry run is reported as a dry run instead of "0/N institutions succeeded".
- **Search: a seed DOI / OpenAlex work ID alone now starts a snowball search.**
  The Run Search guard required a query even when a seed ID was given, although
  the pipeline accepts that combination.
- **Batch no longer depends on MATLAB's current folder.** The candidate and
  reviewed institution lists and the batch results are resolved against the
  project root; previously results could end up under the current folder
  (for example `src/app/result/`) when it was not the project root.

## [1.12.0] - 2026-09-29

### Changed
- **GUI layout readability (all four tabs).** Labels now sit directly above
  their input fields instead of to the left, so the eye no longer travels
  sideways between a label and its field.
  - **Search:** the 16 parameters are grouped into **Basic**, **Filters**
    and **Advanced** panels. From/To dates and Minimum/Maximum citations sit
    side by side. The form scrolls vertically on small windows while
    **Run Search** stays visible.
  - **Batch:** Step 1 and Step 4 use the same label-above layout.
  - **Analytics & PDF:** PDF options are stacked in one column, and the
    Analytics panel no longer leaves a large empty area.
  - **Settings:** the API key field and its **Save API key** button share one row.
- Format examples are now shown as placeholder text (for example the Search
  query) so they are no longer mistaken for entered values. Practical defaults
  such as language `en` and country code `JP` are unchanged.
- Added tooltips for options that were hard to interpret: seed ID, snowball
  mode, maximum citations, document type, country filter, dry run, and the PDF
  options (text and keyword extraction only run when PDF download is on).

### Fixed
- Running a batch with an empty query now stops with a clear message instead
  of failing once per institution.

Breaking Changes: none
Migration: not required

## [1.11.1] - 2026-09-29

### Fixed
- **The Settings tab's API key save failed when run from `AnyResearchApp.mlapp`.**
  Project-root resolution relied on `mfilename('fullpath')`, which does not
  resolve to the repository when the class is loaded from the packaged
  `.mlapp` (only from `src/app/AnyResearchApp.m` directly), so the save
  attempted to write outside the project and errored. Project-root
  resolution now goes through `which('AnyResearchApp')`, which resolves
  correctly for both forms. The same fix applies to Search and Batch, which
  used the identical pattern and were at risk of the same failure.
- Corrected the save-confirmation message, which showed "isolated test
  settings file" even for a normal save to `config/settings.json`.

## [1.11.0] - 2026-09-29

### Added
- Graphical interface: `AnyResearchApp.mlapp`, an alternative front end to
  `main_run_pipeline.m` / `main_run_batch.m` for users who prefer not to edit
  `.m` files. Four tabs — Search, Batch, Analytics & PDF, Settings — cover
  Layer 0 through Layer 3. Requires MATLAB R2026b or later. See the
  [Quick Start guide](docs/quickstart.md#optional-graphical-interface-anyresearchappmlapp)
  for launch instructions.

## [1.10.1] - 2026-07-21

### Fixed
- **Section 1 crashed on a promoted `institutions.csv` that still contained
  not_found rows.** When `prepare_institutions_csv` cannot match an institution
  it writes a row with an empty `openalex_institution_id`. Empty CSV fields read
  back as `<missing>`, and `"<missing>" ~= ""` is true, so those rows survived
  the row filter and reached ID validation — which failed on the missing value
  with a confusing "`<missing>` string element" error, before the include filter
  ran. `load_institutions_list` now normalizes missing values, validates IDs
  only for the rows that will actually be used (include=1), and no longer aborts
  a run because of unmatched or excluded rows.

## [1.10.0] - 2026-07-21

### Added
- Section 0.6 in `main_run_batch.m` for promoting a reviewed
  `data/list/institutions_candidate.csv` to `data/list/institutions.csv`.
  Existing production lists are backed up as
  `institutions.csv.bak.<timestamp>` before overwrite.
- `promote_reviewed_institutions_csv.m` and offline smoke coverage for the
  missing-source, new-target, backup (including an empty existing target), and
  same-path cases.

### Changed
- `prepare_institutions_csv` now points users to the Section 0.6 promotion
  flow after candidate review.
- The benchmark-institutions workflow docs now describe the
  candidate-review-promotion-run sequence and warn about secondary institution
  name matches.

## [1.9.2] - 2026-07-21

### Fixed
- **Candidate generation hard-failed on the `mergeWith` file.**
  `main_run_batch` passes `data/list/institutions.csv` to
  `prepare_institutions_csv` as a "merge prior review decisions" input. On a
  fresh setup that file is absent, and a hand-made list may not yet have the
  review columns — both raised a hard error (`MergeInputNotFound` /
  `MergeMissingColumn`) and blocked the whole run. The merge is now best-effort:
  a missing or malformed `mergeWith` file logs a note/warning and the tool
  generates fresh candidates instead of stopping.

## [1.9.1] - 2026-07-21

### Fixed
- **API key not loading from `settings.json` created from the example.**
  `jsondecode` renames leading-underscore JSON keys (e.g. `_comment` →
  `x_comment`), and the config loader only skipped `_`-prefixed keys, so the
  meta-keys shipped in `settings.example.json` leaked into the config and
  crashed the environment-override step. The API key then looked "not
  configured" even when it was present. The loader now skips the renamed
  meta-keys and defensively ignores any non-struct section. Anyone who created
  `config/settings.json` by copying `config/settings.example.json` was affected.
- **`main_run_batch` / `main_run_pipeline` failing under "Run Section".**
  Running a single section (Ctrl+Enter) or an unsaved buffer makes
  `mfilename('fullpath')` point to a temp folder, so `src/` and
  `config/settings.json` could not be found. The scripts now fall back to the
  MATLAB Current Folder and raise a clear message if it is not the repo root.

## [1.9.0] - 2026-07-21

### Added
- `data/sample/institutions_sample.csv` — a copy-ready Layer 1 batch input with
  fictional placeholder institutions. It is the single intentional CSV exception
  to the "CSV is not tracked" policy (see `.gitignore`).

### Changed
- Institution examples in public docs now use fictional placeholder names
  consistently instead of real universities.
- Front-end default target list and smoke-test fixtures now use placeholder
  institutions and IDs instead of a real institution, so no real target appears
  in the published sources.

## [1.8.0] - 2026-07-21

### Fixed
- Documentation cross-links. Added the missing EN↔JP header links between
  every published English page and its Japanese mirror (reference, examples,
  changelog, both workflow guides, and the v0.1.0 / v1.0.0 release notes);
  only README and quickstart had them before.
- Corrected broken `LICENSE` links in `README.md`, `docs/jp/README.md`, and
  `docs/quickstart.md` (they pointed above the repository root).

## [1.7.0] - 2026-07-20

### Fixed
- OpenAlex abstract reconstruction could attach the wrong paper's abstract.
  The raw abstract extractor used a regular expression that broke on abstracts
  containing LaTeX (e.g. `\frac{1}{2}`), and because results were matched by
  position, a single failure shifted every following record onto the previous
  paper's abstract. Extraction is now brace-depth aware and keyed by OpenAlex
  work id, so one failure no longer cascades.
  - **Action recommended:** re-run past queries. Existing
    `search_results.jsonl` produced before this fix may contain mismatched or
    underscore-mangled abstracts and should be regenerated.

### Added
- Topic-map pipeline entry point:
  - `examples/topic_map_pipeline.m`
- Cluster-summary and plotting helpers:
  - `examples/+topicmap/summarize_clusters.m`
  - `examples/+topicmap/plot_topic_map.m`
  - `examples/+topicmap/write_utf8_csv.m`
- Topic-map run metadata output:
  - `topic_map_run_meta.json`

### Changed
- Replaced the chapter-based topic-map examples with a single pipeline:
  - `search_results.jsonl`
  - `BERT-Base 768-D embeddings`
  - `UMAP -> 5D`
  - `k-means on the 5-D coordinates`
  - `UMAP -> 2D`
  - `PNG map + cluster summary CSV`
- `examples/+topicmap/embed_documents.m` now uses `bert(Model="base")` instead of `documentEmbedding`
- `examples/+topicmap/reduce_layout.m` now supports explicit target dimensions for both 5-D and 2-D outputs
- `docs/examples.md` and `examples/README.md` now document the single-pipeline flow instead of the deleted chapter layout
- Topic-map smoke tests now validate the pipeline surface and synthetic cluster outputs instead of chapter scripts

### Removed
- Legacy chapter scripts:
  - `examples/topic_map_ch00.m`
  - `examples/topic_map_ch01.m`
  - `examples/topic_map_ch02.m`
  - `examples/topic_map_ch03.m`
  - `examples/topic_map_ch04.m`
  - `examples/topic_map_ch05.m`
- Legacy example-only helpers tied to the old chapter model:
  - `examples/+topicmap/project_map.m`
  - `examples/+topicmap/require_chapter.m`
  - `examples/+topicmap/run_hdbscan_cluster.m`
  - `examples/+topicmap/select_methods.m`

## [1.6.0] - 2026-07-20

### Added
- Public `examples/` topic-map sample area built on `search_results.jsonl`
  - `examples/+topicmap/` helper functions for standalone ingestion, text preparation, layout, embedding, and clustering
  - `examples/topic_map_ch00.m` through `examples/topic_map_ch05.m`
  - `examples/README.md`
- Topic-map smoke coverage:
  - `test_topicmap_p0_smoke.m`
  - `test_topicmap_p2_smoke.m`
  - `test_topicmap_helpers_smoke.m`
  - `test_topicmap_p3_smoke.m`
- `docs/examples.md` and `docs/jp/examples.md` for example usage boundary, toolbox requirements, and sample JSONL generation

### Changed
- `THIRD_PARTY_NOTICES.md` now documents example-only dependencies such as UMAP and HDBSCAN add-ons
- README and quickstart docs now link to the examples guide while keeping examples clearly outside the core product pipeline

### Fixed
- Public link containment for the new Japanese examples page

## [1.5.0] - 2026-07-18

### Added
- Cross-run candidate ledger: collect, deduplicate, and track papers across runs
  - `src/util/append_to_candidates.m` — merges a run (or table) into the ledger,
    deduplicating on `doi_normalized`, falling back to `openalex_id`
  - `src/util/update_candidates_ledger.m` — updates `status` / `note` for selected rows
  - `src/export/export_candidates_xlsx.m` — spreadsheet view of the ledger
  - `src/export/export_candidates_md.m` — Markdown table of `status="reviewed"` rows
  - `test/smoke/test_candidates_ledger_smoke.m`
- `appendToCandidates` option in `main_run_pipeline.m` and `main_run_batch.m`
- `ledgerPath` option in `main_run_batch.m`, so a batch can accumulate into a
  dedicated ledger file instead of the default one
- DOI and OpenAlex ID normalization so that DOI URLs, `doi:` prefixes, plain DOIs,
  and short/URL forms of OpenAlex IDs all resolve to the same ledger row

### Changed
- The ledger append engine is schema-agnostic: any column already present on a
  matched row is preserved across re-appends, and only overwritten when the
  incoming row supplies a non-empty value. Adding your own review columns to the
  ledger is therefore safe — a later run will not erase them.
- Documentation layout: English is now the source of truth and lives at the
  default path (`README.md`, `docs/quickstart.md`, `docs/reference.md`,
  `docs/workflows/`), with Japanese mirroring the same tree under `docs/jp/`.
  This replaces the previous `docs/en/` directory and `.ja.md` suffix scheme.
- `docs/workflows/repro_discovery.md` now describes the candidate-ledger workflow

### Removed
- Legacy pipeline code, helper scripts, and ad-hoc development files that were
  not part of the product

### Docs
- Standardized changelog tracking in `CHANGELOG.md`
- Added Japanese support page at `docs/jp/CHANGELOG.md`
- Added function/test reference docs in `docs/reference.md` and `docs/jp/reference.md`
- Audited and corrected key markdown links across README, quickstart, and workflow docs

## [1.4.0] - 2026-07-17

### Added
- Server-side `citedByMin` / `citedByMax` filtering for OpenAlex queries
- `fwci` and `citation_percentile` surfaced in Overview output
- Reproducibility signal detection:
  - `mentions_dataset`
  - `mentions_code`
  - `mentions_library`
  - `mentions_metrics`
  - `repro_signal_score`
- Configurable repro signal dictionaries via `config/repro_signals.example.json`
- One-hop snowball retrieval from a seed DOI or OpenAlex Work ID:
  - `fetch_citing_works.m`
  - `fetch_referenced_works.m`
  - `seedId` / `snowballMode` support in `run_pipeline`
- OpenAlex rate-limit inspection helper:
  - `src/openalex/get_openalex_rate_limit_status.m`

### Changed
- `citation_velocity.m` now prefers measured `counts_by_year` values over age-based approximation
- Network smoke tests now degrade to `SKIP` / `WARN` more consistently under OpenAlex `429` / `503`
- EasyMolKit reproduction-discovery workflow updated to use `fwci` and `repro_signal_score`

### Fixed
- Retry behavior for OpenAlex requests now uses better 429-aware waiting logic
- Pipeline OpenAlex requests now propagate the API key more consistently through generated settings

## [1.3.0] - 2026-07-07

### Added
- Table-first pipeline return value via `run_pipeline(...).T`
- `search_results.mat`
- `load_run.m`
- `load_latest_run.m`
- Raw OpenAlex page capture under `runDir/raw/`

### Changed
- Refactored the data path from CSV relay to in-memory MATLAB tables
- JSONL became the canonical machine-readable master artifact
- CSV and XLSX became derived views rather than the internal source of truth

## [1.2.1] - 2026-07-17

### Fixed
- Correct OR query semantics for OpenAlex search
- Default exclusion of retracted papers
- Prevented reviewed institution IDs from being re-resolved at batch runtime
- Repaired Excel COM write path and added regression coverage

## [1.2.0] - 2026-06-21

### Added
- EasyMolKit integration workflow docs
- Cheminformatics discovery examples in quickstart and README
- Cross-repository workflow guidance for RP candidate discovery

## [1.1.1] - 2026-04-03

### Fixed
- `maxRowsForValidation` default corrected to unlimited
- PDF downstream steps now skip correctly when PDF download is disabled
- Zero-result queries now produce empty outputs gracefully
- Escaped OR query handling corrected for OpenAlex requests

## [1.1.0] - 2026-04

### Added
- arXiv supplemental fetch and DOI-based deduplication
- `source_dataset` support in merged outputs
- `test_arxiv_smoke.m`

## [1.0.0] - 2026-04

### Added
- Analytics layer:
  - citation velocity
  - topic growth rate
  - institution dominance
- Summary and batch comparison output expansion
- Public-repository preparation docs and cleanup

## [0.1.0] - 2026-03

### Added
- Front-end split into `main_run_pipeline.m` and `main_run_batch.m`
- Central orchestration via `src/pipeline/run_pipeline.m`
- Excel export module split by sheet responsibility
- Smoke test suite consolidation
- Logging helpers and unified `run_meta.json`
