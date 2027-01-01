function T = search_results_csv_table(T)
%SEARCH_RESULTS_CSV_TABLE  The columns of search_results.csv, short identifying items first.
%
%   T = search_results_csv_table(T)
%
%   Removes the columns that repeat another one and moves long text to the right.
%   Columns that are absent are skipped; unknown columns stay at the end (ADR-007).

duplicated = ["author", "institution", "first_author_institution", "last_author_institution"];
front = ["title", "publication_year", "first_author_name", "first_author_institutions", ...
    "last_author_name", "last_author_institutions", "type", "source_name", "cited_by_count", ...
    "doi", "openalex_id", "open_access_url", "is_oa"];
back = ["doi_normalized", "counts_by_year", "funders", "awards", "topics", "abstract", "record_id"];
% Columns of the pipeline table that sit between the two, in their current order.
middle = ["publication_date", "fwci", "citation_percentile", "is_retracted", "best_oa_pdf_url", ...
    "license", "referenced_works_count", "source_dataset", "mentions_dataset", "mentions_code", ...
    "mentions_library", "mentions_metrics", "repro_signal_score", "matlab_mentioned", "language", "pdf_status"];

vars = string(T.Properties.VariableNames);
vars = vars(~ismember(vars, duplicated));
unknown = vars(~ismember(vars, [front, middle, back]));
ordered = [front(ismember(front, vars)), vars(ismember(vars, middle)), back(ismember(back, vars)), unknown];
T = T(:, cellstr(ordered));
end
