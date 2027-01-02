# AnyResearch

🇯🇵 [日本語はこちら](docs/ja/README.ja.md)

**Search scholarly literature from MATLAB and get review-ready Excel files.**

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=ynoda714/AnyResearch-matlab)

> *A personal side project, not affiliated with MathWorks. Please verify the results yourself.*

## What this is

AnyResearch is a MATLAB pipeline for keyword-based literature collection, research-trend review, and multi-institution benchmarking. It fetches scholarly metadata from [OpenAlex](https://openalex.org/) (and optionally [arXiv](https://arxiv.org/)) and writes it to Excel, CSV, and JSONL.

It is meant for university faculty, staff, and graduate students. AnyResearch prepares the material; the interpretation is yours.

| Scenario | Question | What to use |
|---|---|---|
| Research theme selection | Which topics are growing fastest? | Keyword search + Summary sheet |
| Literature review | Which reviews exist in this field? | `filterType="review"` |
| Competitive survey | What are other institutions publishing? | Institution batch |
| University IR / planning | How do we compare with benchmark universities? | Institution batch + analytics |
| Reproduction candidates | Which cheminformatics papers can be reproduced? | Search + candidate ledger |

AnyResearch is built in four layers. **Layer 0 alone covers the primary use case.**

| Layer | Additional requirements | What you get |
|---|---|---|
| **0 (Core)** | none | Keyword search, Excel workbook (4 sheets), JSONL / CSV |
| **1 (Batch)** | Institution-list CSV | Multi-institution processing and `batch_comparison.xlsx` |
| **2 (Analytics)** | none | Citation velocity, topic growth rate, institution dominance |
| **3 (PDF)** | Text Analytics Toolbox or Python | Open-access PDF download, text extraction, keyword evidence |

## Requirements

| Item | Needed for |
|---|---|
| MATLAB R2026b or later | Everything |
| OpenAlex API key (free account) | Everything |
| Text Analytics Toolbox | PDF text extraction (optional) |
| Python with a repository `venv/` | PDF fallback engine (optional, see [Quick start](docs/quickstart.md)) |

Older releases are not tested. Excel formatting (styles, column widths) needs Windows with Excel; without it the workbook is written as plain data.

## Getting started

### MATLAB Online

1. Click **Open in MATLAB Online** above. It opens a copy of this repository.
2. Set your API key, then run the app or the script below. **Open output folder** shows the folder path instead of opening it.

### Desktop

1. Clone the repository: `git clone https://github.com/ynoda714/AnyResearch-matlab.git`
2. In MATLAB, make the repository root the current folder.
3. Set your API key, then run the app or the script below.

### API key

Create a free account at [openalex.org](https://openalex.org/) and copy the key from [openalex.org/settings/api](https://openalex.org/settings/api). Then either enter it on the app's **Settings** tab, or create `config/settings.json` from `config/settings.example.json`:

```json
{
  "openalex": {
    "api_key": "YOUR_API_KEY_HERE"
  }
}
```

### App

```matlab
addpath("mlapp")
AnyResearchApp
```

Run it from the repository root. The app can also load the conditions of an earlier run (**Load past conditions...**) and write a script that repeats the last one (**Export code**). See the [GUI guide](docs/quickstart.md#optional-graphical-interface-anyresearchappmlapp).

### Code

Edit Section 0 of `main_run_pipeline.m`:

```matlab
query      = "renewable energy forecasting";
fromDate   = "2023-01-01";
toDate     = "2025-12-31";
sortBy     = "cited_by_count:desc";
filterType = "";
```

Run Section 0 and then Section 1 with **Run Section** (`Ctrl+Enter`).

The rest of Section 0 starts with `language = "en"`, `requireOpenAccess = true`, `requireAbstract = true` and `filterCountryCode = "JP"` (works with an author at an institution in Japan). Change them as needed.

Search syntax:
- AND: separate with spaces
- OR: use `|`
- Phrase: wrap in quotes
- Grouping: `( )`. Mix AND and OR only with parentheses, e.g. `MATLAB (Simulink | Octave)`

See [Quick start](docs/quickstart.md) for the Country filter (`JP|US`, `JP+US`), for searching titles and abstracts only, and for how institution names are matched.

## Outputs

```
result/runs/<YYYYMMDD_HHMMSS>/
  search_results.xlsx
  search_results.jsonl
  search_results.csv
  logs/run_meta.json
```

| Sheet | Contents |
|---|---|
| **Overview** | Title, DOI, publication year, first author and affiliation, citation counts, OA flag, journal, type, abstract |
| **Detail** | Authors, affiliations, funders and awards, PDF status, topics, and other detailed fields |
| **Summary** | Yearly paper counts, average citations, citation velocity, growth rate; with an institution condition, the first-author affiliations of the results |
| **Config** | Search conditions and run metadata |

**About result counts**
- With a first-author institution condition, the affiliation is checked after fetching, so only the fetched works are checked (at most Max records). The count shown before the search is the count before this check.
- The Search tab's **Max records** field defaults to **1,000 works**. It checks the matching count first and, only when the count exceeds that limit, asks whether to fetch the first N works, all matches, or cancel. Script users can pass `maxRecords` to `run_pipeline`.
- OpenAlex updates its index continuously. While the pages of one search are being retrieved, its total can change slightly, so the number of saved rows can differ from the initial hit count by a few percent. The saved rows are exactly what OpenAlex returned, and running the same search again later may give a slightly different set.

## Features

### Institution batch (Layer 1)

Process several universities or organizations in one run and compare them.

**Step 1: Build an institution list**

```matlab
addpath("src/openalex")
prepare_institutions_csv(["Example Research University", "Example Technical University", "Example Metropolitan University"], ...
    countryFilter="JP", maxCandidates=3)
% -> writes candidates to data/list/institutions_candidate.csv
% -> review include / role / note and save it as an institution-list CSV

lookup_institution_id("Example Research University")
```

`institutions_candidate.csv` already uses the batch format; no column renaming is needed. Only institutions whose name matches yours as a whole get `include=1`; hospitals, other names and similar names are listed with `include=0` for you to decide.

In the app's Batch tab, Step 1 selects the starting list (**Load institutions CSV...**) or starts without one (**Start new list**); **Run with this list** goes straight to the run step with the selected list. In the Step 2 review table, highlighted rows are not the named institution (the `match` column says why), and grey rows were carried over from the current list because the latest search did not return them. **Include all** selects the rows whose name matches the institution you entered; **Include none** clears the selection. Promote then lets you choose a date-stamped destination, and the saved list becomes the input for the batch run. An existing destination requires confirmation and is kept as a `.bak` backup.

**Step 2: Run the batch**

In `main_run_batch.m`:
- set `prepareList=true` to refresh the candidate CSV via Section 0.5
- set `dryRun=true` to preview filters and hit counts only
- run normally to write outputs under `result/batch/<YYYYMMDD_HHMMSS>/`

See [Benchmark Institutions Workflow](docs/workflows/benchmark_institutions.md).

### Analytics (Layer 2)

Added automatically to the Summary sheet and `batch_comparison.xlsx`.

| Metric | Meaning |
|---|---|
| `avg_citation_velocity` | Average annual citation rate per paper |
| `growth_rate_pct` | Year-over-year paper-count growth |
| `institution_dominance` | Composite score based on paper share and citation share |

### PDF extension (Layer 3)

| Feature | Parameter | Description |
|---|---|---|
| PDF download and extraction | `enablePdfDownload` | Download open-access PDFs and extract text |
| Keyword evidence | `enableKeywordEvidence` | Extract keyword hit snippets from PDF text |

Engine 1 is `extractFileText()` (Text Analytics Toolbox). Engine 2 is a Python pdfminer fallback. In the app, the PDF options apply to Search only.

### arXiv preprints

Set `useArxiv = true` to add arXiv results (`source_dataset = "arxiv"`); DOI duplicates are removed. It is off by default. arXiv results are not added when an institution, country, document type, or citation condition, or a seed work, is set, because arXiv records cannot be checked against them.

### Candidate ledger

Collect candidates across runs instead of copying spreadsheets.

- `appendToCandidates=true` appends the final result table to `result/candidates/candidates.jsonl`
- `candidates.xlsx` is a review view sorted for triage
- `update_candidates_ledger(...)` marks rows as `reviewed`, `rejected`, or `registered_RPxx`
- `repro_candidates.md` exports only the `reviewed` rows

See [Repro Discovery Workflow](docs/workflows/repro_discovery.md). Standalone examples built on `search_results.jsonl` are in [Examples](docs/examples.md); they are not part of the core pipeline.

## Directory structure

```
main_run_pipeline.m     Single search, run section by section
main_run_batch.m        Institution batch
mlapp/                  Graphical interface (AnyResearchApp.mlapp)
src/                    Pipeline, OpenAlex access, export, analytics, PDF, app
config/                 Example settings file
data/list/              Your institution lists (not tracked by Git)
examples/               Standalone examples
test/                   Smoke tests
docs/                   Documents (Japanese in docs/ja/)
result/                 Output of each run (not tracked by Git)
```

## Other projects

By the same author: [EasyMolKit](https://github.com/ynoda714/EasyMolKit-matlab) (chemoinformatics paper reproductions) · [AnyNMR](https://github.com/ynoda714/AnyNMR-matlab) (NMR data processing) · [ElabftwKit](https://github.com/ynoda714/ElabftwKit-matlab) (eLabFTW records, unofficial)

## Limitations, data, license

**Limitations**

- A first-author institution condition is checked only on the fetched works.
- arXiv results are not added when a condition that arXiv records cannot be checked against is set.
- Excel formatting needs Windows with Excel.

**Data.** Metadata comes from OpenAlex and arXiv. Your search conditions are sent to these services, and the API key only to OpenAlex.

**License.** [MIT License](LICENSE). Third-party services and libraries are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

**Contributing.** Bug reports and requests are welcome as Issues. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Documents

| To do this | English | 日本語 |
|---|---|---|
| Follow the steps, read the FAQ | [Quick start](docs/quickstart.md) | [クイックスタート](docs/ja/quickstart.ja.md) |
| Compare institutions | [Benchmark institutions](docs/workflows/benchmark_institutions.md) | [機関バッチ運用](docs/ja/workflows/benchmark_institutions.ja.md) |
| Find reproduction candidates | [Repro discovery](docs/workflows/repro_discovery.md) | [再現候補の探索](docs/ja/workflows/repro_discovery.ja.md) |
| Look up functions and tests | [Reference](docs/reference.md) | [リファレンス](docs/ja/reference.ja.md) |
| Try the examples | [Examples](docs/examples.md) | [Examples](docs/ja/examples.ja.md) |
| See what changed | [Changelog](CHANGELOG.md) | [変更履歴](docs/ja/CHANGELOG.ja.md) |
