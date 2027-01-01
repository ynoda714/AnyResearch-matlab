# Quick Start Guide — AnyResearch

&nbsp; [日本語](ja/quickstart.ja.md)

> Updated: 2027-01-01

---

## Prerequisites

Optional standalone examples that consume `search_results.jsonl` are documented in [examples.md](examples.md). They are not part of the supported core pipeline.

Layer 0 (Core) alone covers the primary use case. Add Layer 1, 2 or 3 only when needed.

| Item | Layer | Required/Optional | Notes |
|---|---|---|---|
| MATLAB R2026b or later | 0 | Required | Required to run the core pipeline and `AnyResearchApp.mlapp` |
| OpenAlex API Key | 0 | Required | Free — get it at [openalex.org/settings/api](https://openalex.org/settings/api) |
| Institution-list CSV | 1 | Optional | CSV with institution IDs for batch runs |
| Text Analytics Toolbox | 3 | Optional | Used for PDF text extraction |
| Python + `venv/` (tested with 3.12) | 3 | Optional | PDF fallback engine only |

---

## Setup

### 1. Configure your API Key

```
Copy config/settings.example.json → config/settings.json
```

```json
{
  "openalex": {
    "api_key": "YOUR_OPENALEX_API_KEY"
  }
}
```

Or use an environment variable:
```
ANYRESEARCH_OPENALEX_API_KEY=YOUR_KEY
```

The environment variable takes precedence over `config/settings.json`. Search conditions come from the script or app settings, not from the settings file or `ANYRESEARCH_OPENALEX_*` search variables.

### 2. Python environment (Layer 3: PDF processing only)

```powershell
python -m venv venv
venv\Scripts\activate
pip install -r src/python/requirements.txt
```

Create the environment with `python -m venv venv`, not `uv venv` (MATLAB does not recognise it).
Select it before Python starts in the MATLAB session:
`pyenv(Version="venv\Scripts\python.exe")`, run from the project root. If MATLAB uses another Python, the app and the log say so.

**MATLAB Online:** the Python libraries of the fallback engine are not preinstalled, so plan on PDF text extraction with `extractFileText` (Text Analytics Toolbox) only.

## Basic Usage: Keyword Search (Layer 0 only)

### Step 1. Edit Section 0 of `main_run_pipeline.m`

```matlab
query    = "renewable energy forecasting";   % search keywords
fromDate = "2023-01-01";                     % start date
toDate   = "2025-12-31";                     % end date
sortBy   = "cited_by_count:desc";             % sort order
filterType = "";                              % document type filter

% Layer 3 options (default: false — Layer 0/1/2 do not require PDF)
enablePdfDownload   = false;    % Layer 3: PDF download
```

**Search syntax:**
| Operation | Syntax | Example |
|---|---|---|
| AND | Separate with spaces | `"renewable energy forecasting"` |
| OR | Use `|` | `"solar|wind energy"` |
| Phrase | Wrap in quotes | `'"deep learning"'` |
| Grouping | Use parentheses | `"MATLAB (Simulink\|Octave)"` |

AND and OR cannot be mixed without parentheses: `"a b|c"` is rejected, write `"a (b|c)"` (or `"(a b)|c"`). Uppercase `AND` / `OR` are accepted as words for the same operations; lowercase `and` / `or` are ordinary search words.

**First-author institution (`firstAuthorInstitution` / `firstAuthorInstitutionId`):** see [How institution names are matched](#how-institution-names-are-matched).

**Country filter (`filterCountryCode`):** 2-letter codes, matched against the institutions of **any** author (not only the first author).
| Operation | Syntax | Example |
|---|---|---|
| One country | Code | `"JP"` |
| OR | Use `\|` (`,` and `;` also work) | `"JP\|US"` |
| AND (international co-authorship) | Use `+` | `"JP+US"` |

Codes are upper-cased automatically. Do not mix `|` and `+`, and do not separate codes with spaces.

**Where the query is searched (`searchField`, GUI: *Search in*):** `"all"` (default) searches the title, abstract and full text, so some results do not show the query words in the title or abstract. `"title_and_abstract"` restricts the search to the title and abstract. Pass it to `run_pipeline(..., searchField="title_and_abstract")`; the GUI has the same choice under *Search in*.

The same query syntax is used to find keyword evidence in downloaded PDFs (Layer 3): the PDF text satisfies the query when all AND terms appear anywhere in it.

**`sortBy` options:**
| Value | Description |
|---|---|
| `"cited_by_count:desc"` | Most cited first (prioritizes impactful papers) |
| `"publication_date:desc"` | Most recent first (for tracking latest trends) |
| `"relevance_score"` | Relevance order (OpenAlex default) |

**`filterType` options:**
| Value | Target |
|---|---|
| `""` | All types (default) |
| `"article"` | Original research articles only |
| `"review"` | Review articles only (ideal for literature reviews) |
| `"article,review"` | Articles + reviews |

Retracted papers are excluded by default (`is_retracted:false`).

### How institution names are matched

- **An ID wins.** If you give an institution ID, the name and aliases are not used to add other institutions.
- **A name must match as a whole.** Case, punctuation, extra spaces and a leading "The" are ignored, and `&` equals `and`. A name that is only part of another institution's name does not match.
- **Related organizations are not added automatically**: university hospitals, institutes, former names and abbreviations. Add their IDs if you want them.
- **If no institution matches, the search stops** and lists candidates with their IDs. OpenAlex uses current official names; for example, `Osaka University` is registered as `The University of Osaka`. The app shows the candidates in a list you can select from.
- **If several institutions share the name**, give an ID. A single two-letter country filter that leaves one of them is also enough.
- **The first author's affiliation is checked after fetching.** OpenAlex can only filter by any author's institution, so AnyResearch checks the first author itself, within the fetched works (at most `maxRecords`, 1,000 by default). Works beyond the limit are not checked, and the log says how many were.

The Summary sheet lists the first-author affiliations found in the results and whether each one matched, so you can see what was counted.

### Step 2. Run the Sections

Run both Sections in order using **Run Section** (Ctrl+Enter).

| Section | What it does | When to run |
|---|---|---|
| **0** | Set parameters | Required (enter query, date range, options) |
| **1** | Execute pipeline | Required (API fetch → transform → Excel output) |

Section 0 also sets `language = "en"`, `requireOpenAccess = true`, `requireAbstract = true` and `filterCountryCode = "JP"`, so the search starts limited to Japan. Set `filterCountryCode = ""` for all countries.

Section 1 calls `run_pipeline(...)`, which automatically handles all Layer 0–2 processing.

### Step 3. Check outputs

```
result/runs/<YYYYMMDD_HHMMSS>/
  ├─ search_results.xlsx    ← Main output (4-sheet Excel workbook)
  ├─ search_results.jsonl   ← All data (machine-readable master)
  ├─ search_results.csv     ← CSV-compatible output
  └─ logs/run_meta.json     ← Conditions, settings used, and counts
```

`search_results.csv` puts the short identifying columns first and long text last. Funding is in `funders` and `awards` (JSONL, CSV and the Detail sheet; empty for arXiv rows). The CSV does not repeat columns: use `first_author_name`, `first_author_institutions` and `last_author_institutions`.

---

## Optional: Graphical Interface (`AnyResearchApp.mlapp`)

`AnyResearchApp.mlapp` is an alternative front end for users who prefer not to edit `.m` files. The script entry points, `main_run_pipeline.m` and `main_run_batch.m`, remain available.

MATLAB R2026b or later is required to use the graphical interface, as listed in [Prerequisites](#prerequisites).

### Launch the app

Run the following commands in MATLAB from the repository root:

```matlab
addpath("mlapp")
AnyResearchApp
```

### Tabs

| Tab | Purpose |
|---|---|
| **Search** | Run a Layer 0 keyword search with date, sort, and filter options. |
| **Batch** | Complete the Layer 1 four-step workflow: choose a starting list and generate institution candidates, review them, promote the reviewed list, and run the batch. |
| **Analytics & PDF** | Layer 2 citation velocity, topic growth rate, and institution dominance are automatically included in search and batch results. Configure Layer 3 PDF download, text extraction, and keyword evidence options. |
| **Settings** | Enter and save the OpenAlex API Key in `config/settings.json`. |

On the Search tab, **Also search arXiv (preprints)** is off by default. If the institution name you typed matches no institution (or several), a list of candidates opens; select the ones to search.

### Load past conditions and export code

- **Load past conditions...** (Search tab and Batch Step 1) reads `logs/run_meta.json` of a run or `batch_meta.json` of a batch and fills in the screen. Recorded settings that have no field on the screen are carried over and shown; **Clear carried settings** drops them. Output settings are not restored. Runs made before v2.0.0 have no recorded conditions and cannot be loaded.
- **Export code** (next to **Open output folder**) writes a script that repeats the last successful search or batch run, into its output folder.

The same is available from code:

```matlab
addpath("src/pipeline")
c = load_run_conditions("result/runs/<timestamp>");
result = run_pipeline(c.query, c.fromDate, c.toDate, c.args{:});
% for a batch record:
% result = run_batch_from_institutions_list(c.institutionsCsv, c.query, c.fromDate, c.toDate, c.args{:});

scriptPath = export_run_code("result/runs/<timestamp>");
```

Repeating a run repeats its conditions, not necessarily its results, because OpenAlex is updated continuously.

The Search tab writes the same `result/runs/<timestamp>/` outputs as `main_run_pipeline.m`; the Batch tab writes the same `result/batch/<timestamp>/` outputs as `main_run_batch.m`. See [Step 3. Check outputs](#step-3-check-outputs) and the batch [Step 3. Check outputs](#step-3-check-outputs-1) for the output contents.

In Batch Step 1, use **Load institutions CSV...** to choose the list that candidate generation merges with, or **Start new list** to begin without a list. The app displays the selected full path. **Run with this list** skips candidate generation and goes to Step 4. Step 4 shows the institutions and list that will be used, and has its own Country code (blank by default), Language, Open Access and Sort order fields. In Step 3, Promote asks where to save the reviewed list and suggests a date-stamped name; that saved file becomes the input for Step 4. Saving over an existing file requires confirmation and keeps its previous contents as a `.bak` backup. At launch, `data/list/institutions.csv` remains the default starting list when it exists and no different list is selected.

### API Key handling

The Settings tab uses a standard text field, so your API Key is visible while you enter it. Keep it out of screen sharing, recordings, and screenshots.
After saving, the field is cleared, and the tab shows whether a key is set (never its value). The key is stored in plain text in `config/settings.json`, which is ignored by Git; do not commit this file.
To avoid displaying the key in the app, set `ANYRESEARCH_OPENALEX_API_KEY` instead. The environment variable takes precedence over `config/settings.json`.

---

## Advanced: Multi-Institution Batch

For the script workflow, prepare an institution list in `data/list/institutions.csv` for batch processing.
See also: [Benchmark Institutions Workflow](workflows/benchmark_institutions.md)

### `institutions.csv` schema

The batch loader accepts both of the following formats.

1. Legacy 2-column format

```csv
Account,openalex_institution_id
Example Research University,I1234567890
Example Medical University,I100000001
Example Medical University,I100000002
```

2. Reviewed v2 format (recommended)

```csv
account,openalex_institution_id,display_name,include,role,note
Example Medical University,I100000001,Example Medical University,1,main,
Example Medical University,I100000002,Example Medical University Hospital,1,hospital,
Example Medical University,I9999999999,Old Candidate,0,other,excluded after review
```

Rules:
- Multiple rows with the same `account` are treated as one target institution
- Only rows with `include=1` are executed
- Rows with `include=0` can remain in the CSV as an audit trail
- For multi-ID targets, `openalex_institution_id` is recorded as `I1|I2|...` in batch outputs

### Step 1. Edit Section 0 of `main_run_batch.m`

```matlab
query             = "renewable energy forecasting";
fromDate          = "2023-01-01";
toDate            = "2025-12-31";
institutionsCsv   = "data/list/institutions.csv";
maxRecords        = 1000;    % per institution
```

Note that `main_run_batch.m` sets `filterCountryCode = "JP"`; set it to `""` for no country filter. A dry run (`dryRun = true`) reports OpenAlex's match counts, which are **before** the first-author check.

Before execution, `run_batch_from_institutions_list` calls `load_institutions_list.m` and validates:

- required columns (`Account/account`, `openalex_institution_id`)
- OpenAlex institution ID format (`I` + digits)
- warning and skip when an account has zero `include=1` rows
- warning when the same ID is assigned to multiple accounts

It also looks up each included ID and warns when its name does not fit the account (the CSV is not changed). Accounts with no included row are reported and not searched.

### Step 2. Run Section 0 (parameters) → Section 1 (execute)

### Step 3. Check outputs

```
result/batch/<YYYYMMDD_HHMMSS>/
  ├─ runs/<YYYYMMDD_HHMMSS>/       ← One run folder per institution
  ├─ batch_meta.json               ← Batch conditions, status, and results
  ├─ institutions_used.csv          ← Copy of the institution list
  ├─ batch_summary.csv              ← Summary across all institutions (status, row counts)
  ├─ batch_search_results.jsonl     ← Merged data across all institutions
  ├─ batch_search_results.xlsx      ← Merged Excel across all institutions (4 sheets)
  └─ batch_comparison.xlsx          ← Cross-institution comparison sheet
```

---

## Option: arXiv Integration (useArxiv=true)

You can also fetch preprints from arXiv in addition to OpenAlex — useful for papers not yet indexed by OpenAlex. To turn it on, set this in Section 0 of `main_run_pipeline.m`:

```matlab
useArxiv = true;   % Fetch preprints from arXiv in addition to OpenAlex (default: false)
```

**How it works:**
- AnyResearch calls the arXiv API after OpenAlex and adds the results.
- Papers with matching DOIs are deduplicated (OpenAlex-indexed version takes precedence).
- arXiv-sourced papers are identified in the `source_dataset` column.

**Using the `source_dataset` filter:**

| source_dataset | Meaning |
|---|---|
| `"openalex"` | Indexed by OpenAlex (journals, conference proceedings, etc.) |
| `"arxiv"` | Preprint from arXiv |

> **Note:** arXiv results are not added when an institution, country, document type or citation condition, or a seed work, is set, because arXiv records cannot be checked against them. The log and `run_meta.json` record why. The language and Open Access filters do not apply to arXiv. `main_run_pipeline.m` sets `filterCountryCode = "JP"`, so set it to `""` to use arXiv.

---

## Testing

Use the following to verify the batch input workflow:

```matlab
addpath("test/smoke");
test_load_institutions_list_smoke
test_run_batch_smoke          % some cases call OpenAlex and use your quota
```

Relevant tests:
- `test_load_institutions_list_smoke()` validates `load_institutions_list.m` in isolation: legacy 2-column CSV, reviewed v2, `include`, duplicate IDs, invalid IDs
- `test_run_batch_smoke()` validates the batch entry point: loading via `load_institutions_list`, `resolveInstitutionIds=false`, and `|`-joined IDs for multi-ID targets

`test_load_institutions_list_smoke()` is network-free. `test_run_batch_smoke()` is partially network-free; only some later cases require OpenAlex API access.

## EasyMolKit Candidate Discovery

For cheminformatics reproduction-candidate discovery, use the following pattern:

```matlab
query             = "Morgan fingerprint ECFP cheminformatics QSAR";
fromDate          = "2018-01-01";
toDate            = "2025-12-31";
sortBy            = "cited_by_count:desc";
filterType        = "article";
requireOpenAccess = true;
citedByMin        = 20;
filterCountryCode = "";
seedId            = "";
```

How to triage results:

- In `Overview`, sort by `repro_signal_score` descending, then `fwci` descending, then `cited_by_count` descending.
- Use `fwci` and `citation_percentile` to surface newer papers that are strong relative to their field/age, not only old classics.
- Use `repro_signal_score` as the first-pass reproducibility proxy.
- In `Detail`, check `mentions_dataset`, `mentions_code`, `mentions_library`, and `mentions_metrics` to see why the score is high.

One-hop snowball search from a known paper is also supported:

```matlab
query         = "";
seedId        = "10.1021/ci034243x";
snowballMode  = "citing";      % or "referenced"
sortBy        = "cited_by_count:desc";
citedByMin    = 5;
```

This generates the same `search_results.xlsx / .jsonl / .csv` artifact set as keyword search.

### Candidate Ledger

If you want to accumulate candidates across runs:

```matlab
appendToCandidates = true;
```

This updates:

```text
result/candidates/candidates.jsonl
result/candidates/candidates.xlsx
result/candidates/repro_candidates.md
```

To mark reviewed rows programmatically:

```matlab
addpath("src/util")
update_candidates_ledger( ...
    ledgerPath="result/candidates/candidates.jsonl", ...
    doiNormalized="10.1000/example", ...
    status="reviewed", ...
    note="Tier A candidate");
```

## Reading the Excel Output

### Overview Sheet
A quick-scan view of all papers. Click any DOI to open the paper's landing page.

### Detail Sheet
Full information: authors, affiliations, funding, PDF status, abstract, etc. Use filters and sorting for literature review work.

### Summary Sheet
Year-by-year paper count, average citation count, citation velocity (avg citations per paper per year), and growth rate (% year-over-year change). Useful for research trend analysis and grant proposal evidence.

### Config Sheet
Records search conditions and run metadata for reproducibility.

---

## Use-Case Guides

### (a) Literature Review (Faculty / Graduate Students)

For prior research surveys for theses or dissertations, and evidence collection for grant proposals.

1. To collect review articles: `filterType = "review"`
2. To prioritize highly cited papers: `sortBy = "cited_by_count:desc"`
3. Check titles and citation counts in the Overview sheet; follow DOI links
4. Check year-by-year trends in the Summary sheet

### (b) Institutional Benchmarking (IR / Library)

Compare your institution's research output against peer institutions.

1. Prepare an institution list in `data/list/institutions.csv`
2. Set `filterCountryCode = "JP"` in `main_run_batch.m`
3. Compare paper counts and citation counts using per-institution Excel files and `batch_summary.csv`

### (c) Technology Trend Analysis (Industry Engineers / IP Departments)

Survey technology trends and prior art using an existing MATLAB environment, without an additional paid database.

1. Search with technology keywords (e.g. `query = "LiDAR autonomous driving"`)
2. Use `sortBy = "publication_date:desc"` to surface the latest work
3. Identify key players in the author/affiliation columns of the Detail sheet
4. Assess technology maturity from the year-by-year paper count trend in the Summary sheet

### (d) Cheminformatics Reproduction Paper Discovery (EasyMolKit Integration)

Find published cheminformatics papers that are strong candidates for reproducible experiments with EasyMolKit.

**Example queries by research target:**

| Research target | Example query |
|---|---|
| Aqueous solubility (ESOL) | `"ESOL aqueous solubility prediction"` |
| Blood-brain barrier (BBBP) | `"BBBP blood brain barrier permeability"` |
| Molecular fingerprints | `"Morgan fingerprint ECFP cheminformatics QSAR"` |
| Graph neural networks | `"graph neural network molecular property prediction"` |
| Molecular language models | `"SMILES transformer cheminformatics"` |
| Explainability | `"SHAP feature importance molecular descriptor"` |

**Recommended settings:**

```matlab
query      = "Morgan fingerprint ECFP cheminformatics QSAR";
fromDate   = "2018-01-01";
toDate     = "2025-12-31";
sortBy     = "cited_by_count:desc";   % prioritize high-impact, well-validated papers
filterType = "article";               % original research only
requireOpenAccess = true;             % PDF-accessible papers only
filterCountryCode = "";               % no country filter (cheminformatics is international)
```

**Reading results for reproducibility potential:**

| Column | What to look for |
|---|---|
| `is_oa` | `true` = PDF is accessible; prerequisite for reproduction |
| `cited_by_count` | Higher = more validated; correct values are easier to verify |
| `abstract` | Public datasets (ESOL, BBBP, MoleculeNet, FreeSolv) or GitHub links |
| `source_name` | Core venues: J. Chem. Inf. Model., J. Cheminform., ACS J. Chem. Theory Comput. |

For the full workflow — from AnyResearch search results to EasyMolKit RP registration — see [Repro Discovery Workflow](workflows/repro_discovery.md).

---

## FAQ

**Q. Is an OpenAI API Key required?**  
A. No. AnyResearch does not use OpenAI. Layer 2 provides built-in analytics (citation velocity, topic growth rate, institution dominance) without any external AI service.

**Q. Does it work without an API Key at all?**  
A. Since February 2026, OpenAlex requires an API Key. It is free to obtain.

**Q. How large is the free tier?**  
A. The free tier covers approximately $1/day of usage: ~10,000 List+Filter calls, ~1,000 Search calls, and ~100 PDF calls per day.

**Q. My search has more results than Max records. What happens?**
A. Run Search first checks the matching count. If it exceeds Max records (1,000 by default), choose to fetch the first N works, fetch all matches for that run, or cancel. The field value is unchanged when you fetch all. OpenAlex also updates its index continuously, so the saved rows can differ slightly from the initial count.

**Q. How do I open the output folder in the graphical interface?**
A. After a successful Search or Batch run, select **Open output folder** at the bottom of the window.

**Q. How do I review a long institution-candidate list in the Batch tab?**
A. In Step 2, highlighted rows are not the named institution (see the `match` column), and grey rows were carried over from the current list because the latest search did not return them. **Include all** includes only the rows whose name matches the account; tick hospitals or other rows yourself. **Include none** clears every row. Then save the review.

**Q. Is an institution filter required?**  
A. No. The tool works with just a `query=` keyword. Institution filtering is optional.

**Q. PDF processing is slow / I don't need it**  
A. Set `enablePdfDownload=false` to skip PDF processing entirely.

---

## Troubleshooting

### API Key Issues

**`run_pipeline:NoApiKey` error**  
`openalex.api_key` is not set in `config/settings.json`.
1. Copy `config/settings.example.json` to `config/settings.json`
2. Fill in `api_key` (get a free key at [openalex.org/settings/api](https://openalex.org/settings/api))
3. Or set the environment variable `ANYRESEARCH_OPENALEX_API_KEY=YOUR_KEY`

**Key is set but getting 401 / 403 errors**
- Check that the API Key was copied correctly (watch for leading/trailing spaces)
- Verify the API Key is active on your OpenAlex account page

---

### Zero Results

**`rows_fetched=0` — the output files are written, but contain no rows**  
Check the following in order:
1. With an institution condition, check the candidates in the error message or the Summary sheet, and whether the fetch limit was reached
2. Verify the spelling in `query` (e.g. `"machine leraning"` → `"machine learning"`)
3. Check that `fromDate` / `toDate` is not too narrow (try widening the range)
4. Try `requireOpenAccess=false` if you have OA-only filtering enabled
5. Try `requireAbstract=false` to include recent papers that lack an abstract
6. If `filterCountryCode` is set, try clearing it to `""` temporarily. Note that `"JP+US"` (AND) only keeps works with authors from both countries

---

### Network / Timeout

**`webread` error / timeout**
- A VPN or institutional firewall may be blocking external API calls
- Run the search again later; rate-limit responses (429 / 503) are retried automatically

---

### Excel Output Issues

**Save error when Excel is open**  
Close the target `search_results.xlsx` file before re-running.

**Non-Windows environment / no Excel installed**  
COM mode is unavailable, but the pipeline automatically switches to fallback mode (`writecell`-based). Japanese text is preserved; header styles, column widths and the column-width limit are not applied in fallback mode.

---

## Related Documents

| File | Contents |
|---|---|
| [README.md](../README.md) | Feature overview, quick start, architecture |
| [docs/workflows/repro_discovery.md](workflows/repro_discovery.md) | Candidate-ledger workflow for EasyMolKit |
| [CHANGELOG.md](../CHANGELOG.md) | High-level release history |
| [docs/reference.md](reference.md) | Function and smoke-test reference |
| [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md) | Data sources and library attribution |
| [CONTRIBUTING.md](../CONTRIBUTING.md) | Bug reports, feature requests, pull requests |
| [LICENSE](../LICENSE) | MIT License |
