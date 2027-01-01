# Reference

&nbsp; [日本語](ja/reference.ja.md)

This document summarizes the main user-facing functions, helper functions, and smoke tests of the current workflows.

It does not replace the help text in the MATLAB files (`help <function>`).

## Core Entry Points

### `main_run_pipeline.m`
- Single-search front end
- Holds user-editable parameters only
- Calls `run_pipeline(...)`

### `main_run_batch.m`
- Multi-institution batch front end
- Supports reviewed institution CSV execution
- Can prepare candidate CSVs via `prepareList=true`

### `src/pipeline/run_pipeline.m`
- Main pipeline orchestrator
- Handles:
  - OpenAlex fetch
  - optional arXiv merge
  - optional PDF processing
  - final table integration
  - JSONL / CSV / XLSX / MAT output
  - optional candidate-ledger append/update outputs
- Supports:
  - `citedByMin`, `citedByMax`
  - `seedId`, `snowballMode`
  - `useArxiv`
  - `saveRawResponses`
  - `appendToCandidates`

### `src/pipeline/run_batch_from_institutions_list.m`
- Runs `run_pipeline` for every institution in a reviewed list and merges the results
- Writes `batch_meta.json`, `institutions_used.csv`, `batch_summary.csv`, `batch_search_results.jsonl` / `.xlsx` and `batch_comparison.xlsx`; supports `dryRun`

### `src/pipeline/build_first_author_affiliations.m`
- Counts the first-author affiliations among the output works, for the Summary sheet

### `src/pipeline/load_run_conditions.m`
- Reads the conditions recorded in a run or batch folder, ready to pass back to `run_pipeline` or `run_batch_from_institutions_list`

### `src/pipeline/export_run_code.m`
- Writes a script that repeats a recorded run or batch

### `src/pipeline/preview_search_count.m`
- Returns the OpenAlex match count without creating run outputs

## Utility Functions

### `src/util/resolve_project_path.m`
- Resolves relative paths against the project root, not the current folder

### `src/util/search_results_csv_table.m`
- Column selection and order of `search_results.csv`

### `src/util/check_python_env.m`
- Reports whether MATLAB is using the repository `venv/`

## Candidate Ledger Functions

### `src/util/append_to_candidates.m`
- Appends one run's final result set into `result/candidates/candidates.jsonl`
- Deduplicates by `doi_normalized`, or by `openalex_id` when DOI is missing
- Preserves human-maintained `status` and `note`
- Updates `last_seen_run_id` when an existing row is observed again

### `src/util/update_candidates_ledger.m`
- Updates `status` and/or `note` for selected ledger rows
- Accepts normalized DOI, DOI URL, `doi:...`, or OpenAlex ID selectors
- Validates allowed statuses:
  - `new`
  - `reviewed`
  - `rejected`
  - `registered_RPxx`

### `src/util/normalize_candidate_doi.m`
- Normalizes DOI-like strings for ledger matching
- Strips `https://doi.org/` or `doi:` prefixes and lowercases the DOI body

## OpenAlex Functions

### `src/openalex/fetch_openalex_works.m`
- Fetches OpenAlex works with filtering, sorting, pagination, and raw-response capture
- Returns a typed MATLAB table plus metadata
- Includes 429/503 retry behavior

### `src/openalex/get_openalex_rate_limit_status.m`
- Queries OpenAlex `/rate-limit`
- Used by network smoke tests and retry decisions
- Reports whether enough budget remains to continue safely

### `src/openalex/build_openalex_filter.m`
- Builds server-side OpenAlex filter strings
- Includes support for:
  - language
  - open access
  - abstract requirement
  - retraction exclusion
  - institution IDs
  - publication dates, country codes, and document types
  - `cited_by_count` min/max

### `src/openalex/fetch_citing_works.m`
- Resolves a seed DOI or OpenAlex Work ID
- Fetches works that cite the seed work

### `src/openalex/fetch_referenced_works.m`
- Resolves a seed DOI or OpenAlex Work ID
- Fetches one-hop referenced works from the seed work

### `src/openalex/prepare_institutions_csv.m`
- Generates reviewed-v2 institution candidate CSVs
- Supports merge-preserving refresh with `mergeWith`

### `src/openalex/load_institutions_list.m`
- Validates and groups institution CSV input
- Returns one row per target account, not one row per CSV line

### `src/openalex/lookup_institution_id.m`
- Searches OpenAlex institutions by name and lists their IDs

### `src/openalex/resolve_institution_ids.m` / `require_institution_ids.m`
- Turns an institution name into IDs: whole-name matches only; stops with a candidate list when none matches or several share the name

### `src/openalex/normalize_institution_name.m` / `match_first_author.m`
- Compares institution names as whole names and judges the first author's affiliation

### `src/openalex/check_institution_ids.m`
- Looks up listed institution IDs and reports names that do not fit their account

### `src/openalex/promote_reviewed_institutions_csv.m`
- Copies the reviewed candidate CSV to the batch input, keeping a backup

### `src/openalex/fetch_arxiv_works.m` / `build_arxiv_query.m`
- Fetches arXiv preprints with the same query syntax

## Adapter Functions

### `src/adapters/openalex_to_normalized_works.m`
- Converts OpenAlex raw rows into normalized AnyResearch works table
- Adds:
  - normalized DOI
  - dataset/library/code/metric signals
  - `repro_signal_score`

### `src/adapters/arxiv_to_normalized_works.m`
- Converts arXiv rows into the same normalized schema used for OpenAlex

### `src/adapters/detect_repro_signals.m`
- Dictionary-matches title + abstract
- Produces:
  - `mentions_dataset`
  - `mentions_code`
  - `mentions_library`
  - `mentions_metrics`
  - `repro_signal_score`
  - `matlab_mentioned`

## Analytics Functions

### `src/analytics/citation_velocity.m`
- Computes per-paper citation velocity
- Prefers `counts_by_year` measured values
- Falls back to age-based approximation when needed

### `src/analytics/topic_growth_rate.m`
- Aggregates paper counts by year
- Computes year-over-year growth

### `src/analytics/institution_dominance.m`
- Aggregates first-author institution share and citation share

### `src/analytics/compute_analytics.m`
- Unified analytics entry point for table / JSONL / CSV inputs

## Export Functions

### `src/export/excel_write_overview.m`
- Overview sheet builder
- Includes the first author and affiliation, `fwci`, `citation_percentile`, and `repro_signal_score`

### `src/export/excel_write_detail.m`
- Detail sheet builder
- Includes repro-signal breakdown columns, `funders` and `awards`

### `src/export/export_excel_workbook.m`
- Top-level Excel export entry point

### `src/export/export_candidates_xlsx.m`
- Exports the candidate ledger to `candidates.xlsx`
- Reorders columns for practical filtering (`status`, `note`, `repro_signal_score`, `fwci`, etc.)
- Supports COM write with fallback mode

### `src/export/export_candidates_md.m`
- Exports `status="reviewed"` rows to EasyMolKit-ready Markdown
- Generates DOI links and initial Tier values from `repro_signal_score`

### `src/export/excel_limit_column_widths.m`
- Caps Excel column widths (`title` 60, `abstract` 80, others 40) without wrapping

### `src/export/write_batch_comparison_xlsx.m`
- Per-institution, per-year comparison workbook of a batch

## Topicmap Example Functions

These functions live under `examples/+topicmap/`. They are intentionally outside `src/` because they are post-pipeline examples, not product runtime logic.

### `examples/+topicmap/setup.m`
- Resolves the repository root and latest `search_results.jsonl`
- Builds example-local output directories under `result/examples/topicmap/`
- Centralizes standalone pipeline configuration

### `examples/+topicmap/env_check.m`
- Detects required toolboxes and BERT/UMAP prerequisites
- Produces pipeline readiness flags and actionable warnings

### `examples/+topicmap/read_search_results.m`
- Reads AnyResearch `search_results.jsonl`
- Normalizes rows into the example schema used by the topic-map pipeline
- Tolerates missing abstracts and keeps title-only rows usable

### `examples/+topicmap/extract_text.m`
- Builds pipeline input text from normalized title/abstract fields
- Avoids any legacy dependency on OpenAlex `abstract_inverted_index`

### `examples/+topicmap/clean_text.m`
- Applies lightweight text cleanup for tokenization and vectorization stages

### `examples/+topicmap/build_term_matrix.m`
- Builds bag-of-words style term matrices for cluster summaries
- Supports stopword filtering and light plural normalization for `top_terms`

### `examples/+topicmap/default_stopwords.m`
- Returns the built-in English and academic stopword list used for cluster labels

### `examples/+topicmap/compute_tfidf.m`
- Computes TF-IDF weights for cluster-label scoring

### `examples/+topicmap/embed_documents.m`
- Creates BERT-Base embedding vectors for the topic-map pipeline
- Handles support-package and GPU availability checks through the shared config path

### `examples/+topicmap/reduce_layout.m`
- Applies dimensionality reduction for both 5-D clustering space and 2-D plotting space

### `examples/+topicmap/make_run_dir.m`
- Creates bounded output directories under `result/examples/topicmap/`

### `examples/+topicmap/summarize_clusters.m`
- Builds cluster-level `top_terms` and `representative_titles`
- Keeps stopword cleanup limited to label generation, not embeddings

### `examples/+topicmap/plot_topic_map.m`
- Draws a 2-D topic map PNG from reduced coordinates and cluster IDs

### `examples/+topicmap/write_utf8_csv.m`
- Writes UTF-8 BOM CSV files for Excel-safe output

## Topicmap Example Entry Point

### `examples/topic_map_pipeline.m`
- Runs the topic-map flow end to end
- Executes:
  - `search_results.jsonl` ingestion
  - BERT-Base embedding
  - UMAP reduction to 5-D
  - `kmeans` clustering on the 5-D coordinates
  - UMAP reduction to 2-D
  - CSV / PNG / run-meta output

## Runtime Artifact Model

The pipeline works on MATLAB tables internally:

1. API responses are normalized into typed MATLAB tables
2. The final in-memory result is returned as `run_pipeline(...).T`
3. `search_results.jsonl` is the machine-readable canonical artifact; `logs/run_meta.json` records the conditions of the run
4. `search_results.csv` and `search_results.xlsx` are derived views
5. `search_results.mat` preserves the MATLAB table directly

## Smoke Tests

Run a test by name from the project root:

```matlab
addpath("test/smoke");
test_analytics_smoke
```

Tests that call OpenAlex (for example `test_snowball_smoke` and parts of `test_run_batch_smoke`) use your API quota.

### `test_phase6a_params_smoke.m`
- Search parameter handling
- retry implementation checks
- OR-search regression
- `citedByMin` / `citedByMax`

### `test_repro_signals_smoke.m`
- Default repro-signal dictionary
- Custom JSON override
- Adapter propagation

### `test_analytics_smoke.m`
- `citation_velocity`
- `topic_growth_rate`
- `institution_dominance`
- `compute_analytics`

### `test_snowball_smoke.m`
- `fetch_citing_works`
- `fetch_referenced_works`
- `run_pipeline` seed mode end-to-end

### `test_load_institutions_list_smoke.m`
- Legacy and reviewed-v2 institution CSV parsing
- invalid ID detection
- duplicate handling

### `test_run_batch_smoke.m`
- Batch input loading
- multi-ID grouping
- joined-ID propagation
- dry-run behavior

### `test_candidates_ledger_smoke.m`
- Candidate-ledger append deduplication
- Preservation of `status` / `note`
- Markdown / XLSX candidate export
- DOI / OpenAlex ID normalization
- `update_candidates_ledger` status validation

### `test_topicmap_p0_smoke.m`
- Covers direct JSONL ingestion and legacy-reference removal checks

### `test_topicmap_p2_smoke.m`
- Covers standalone config, dependency detection, and output-path confinement

### `test_topicmap_helpers_smoke.m`
- Covers helper-level text extraction, cleanup, and matrix-building paths
- Covers stopword filtering and plural normalization for `top_terms`

### `test_topicmap_p3_smoke.m`
- Covers the topic-map script and its prerequisite check
- Covers the cluster summary CSV and the map PNG

### More tests

- Search conditions and institution matching: `test_search_correctness_smoke.m`, `test_institution_matching_smoke.m`, `test_first_author_affiliations_smoke.m`
- Run records, loading and exporting: `test_run_meta_conditions_smoke.m`, `test_batch_meta_smoke.m`, `test_load_run_conditions_smoke.m`, `test_export_run_code_smoke.m`
- Outputs: `test_excel_export_smoke.m`, `test_output_readability_smoke.m`, `test_excel_config_run_info_smoke.m`
- Documents (links, English/Japanese structure, version, code names): `test_doc_links.m`, `test_doc_pairs.m`, `test_doc_version.m`, `test_doc_code.m` in `test/unit/`
- Paths and settings: `test_project_paths_smoke.m`, `test_config_precedence_smoke.m`, `test_run_args_over_env_smoke.m`

## Related Docs

- [Quick Start](quickstart.md)
- [Examples](examples.md)
- [Benchmark Institutions Workflow](workflows/benchmark_institutions.md)
- [Repro Discovery Workflow](workflows/repro_discovery.md)
- [Changelog](../CHANGELOG.md)
