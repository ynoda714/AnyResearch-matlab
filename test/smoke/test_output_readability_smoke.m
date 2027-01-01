function test_output_readability_smoke()
%TEST_OUTPUT_READABILITY_SMOKE  Column order and widths of the outputs, and funding items (ADR-007).
%
%   webread is shadowed by a stub, so no network access and no API credits are used.
%
%   Interface:
%     T = search_results_csv_table(T)   the columns written to search_results.csv
%     excel_limit_column_widths(ws, headers)   caps the widths of a COM worksheet

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

tmp = string(tempname);
stubDir = fullfile(tmp, "stub");
mkdir(stubDir);
local_write_stub(stubDir);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, tmp)); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

front = ["title", "publication_year", "first_author_name", "first_author_institutions", ...
    "last_author_name", "last_author_institutions", "type", "source_name", "cited_by_count", ...
    "doi", "openalex_id", "open_access_url", "is_oa"];
back = ["doi_normalized", "counts_by_year", "funders", "awards", "topics", "abstract", "record_id"];
dropped = ["author", "institution", "first_author_institution", "last_author_institution"];

%% Case 1: CSV column order; missing columns are skipped, unknown ones stay at the end
names = ["record_id", "title", "abstract", "openalex_id", "doi", "language", "publication_year", ...
    "author", "institution", "first_author_institution", "last_author_institution", "my_extra"];
T = array2table(repmat("x", 1, numel(names)), VariableNames=names);
out = string(search_results_csv_table(T).Properties.VariableNames);
assert(isequal(out, ["title", "publication_year", "doi", "openalex_id", "language", "abstract", ...
    "record_id", "my_extra"]), "Case1: order was %s", strjoin(out, ", "));
empty = search_results_csv_table(table(strings(0, 1), strings(0, 1), VariableNames=["abstract", "title"]));
assert(height(empty) == 0 && isequal(string(empty.Properties.VariableNames), ["title", "abstract"]), ...
    "Case1: empty table");
fprintf("[PASS] Case1: CSV column order\n");

%% Case 2: fetched works carry funders and awards, and the request asks for them
W = fetch_openalex_works(searchQuery="control", apiKey="OFFLINE_STUB_KEY");
assert(isequal(string(W.funders), ["Alpha Agency; Beta Fund"; ""; "Gamma Trust"]), ...
    "Case2: funders were %s", strjoin(string(W.funders), " / "));
assert(isequal(string(W.awards), ["Alpha Agency: A-1; Beta Fund: Robot study"; ""; "Gamma Trust"]), ...
    "Case2: awards were %s", strjoin(string(W.awards), " / "));
requested = string(fileread(fullfile(stubDir, 'last_url.txt')));
assert(contains(requested, "funders") && contains(requested, "awards"), "Case2: select lacks funding fields");
N = openalex_to_normalized_works(W, StrictValidation=false);
assert(isequal(string(N.funders), string(W.funders)) && isequal(string(N.awards), string(W.awards)), ...
    "Case2: normalization lost the funding items");
emptyN = openalex_to_normalized_works(table(strings(0, 1), strings(0, 1), VariableNames=["title", "abstract"]), ...
    StrictValidation=false);
assert(all(ismember(["funders", "awards"], string(emptyN.Properties.VariableNames))), "Case2: empty schema");
fprintf("[PASS] Case2: funding items are fetched\n");

%% Case 3: a run writes the reordered CSV; JSONL keeps every column
evalc(['r = run_pipeline("control", "2025-01-01", "2025-12-31", runRootDir=fullfile(tmp, "runs"), ' ...
    'showCountPreview=false);']);
header = local_header(r.search_results_csv);
assert(isequal(header(1:numel(front)), front), "Case3: left columns were %s", strjoin(header(1:numel(front)), ", "));
assert(isequal(header(end - numel(back) + 1:end), back), "Case3: right columns were %s", strjoin(header, ", "));
assert(~any(ismember(dropped, header)), "Case3: duplicated columns are still in the CSV");
J = read_jsonl(r.search_results_jsonl);
all_ = string(J.Properties.VariableNames);
assert(all(ismember([header, dropped], all_)) && numel(all_) == numel(header) + numel(dropped), ...
    "Case3: JSONL must keep all columns");
assert(J.funders(1) == "Alpha Agency; Beta Fund", "Case3: JSONL funders");
fprintf("[PASS] Case3: CSV and JSONL of a run\n");

%% Case 4: the CSV alone still gives the ledger the affiliations, and rebuilds the workbook
ledger = fullfile(tmp, "ledger.jsonl");
res = append_to_candidates(r.search_results_csv, ledgerPath=ledger, runId="run_csv");
assert(height(res.T) == 3, "Case4: rows");
assert(all(res.T.first_author_institution == "Alpha University"), "Case4: first author affiliation is empty");
assert(all(res.T.last_author_institution == "Alpha University"), "Case4: last author affiliation is empty");
copyDir = fullfile(tmp, "csvonly");
mkdir(copyDir);
copyfile(r.search_results_csv, fullfile(copyDir, "search_results.csv"));
xlsx = fullfile(copyDir, "again.xlsx");
evalc('export_excel_workbook(fullfile(copyDir, "search_results.jsonl"), xlsx);');
cells = readcell(xlsx, Sheet="Detail");
col = find(string(cells(1, :)) == "first_author_institution");
assert(string(cells{2, col}) == "Alpha University", "Case4: Detail affiliation from CSV");
fprintf("[PASS] Case4: readers of the CSV\n");

%% Case 5: Overview and Detail columns
rows = read_jsonl(r.search_results_jsonl);
o = excel_write_overview(rows, struct());
assert(isequal(string(o.headers), ["title", "DOI", "publication_year", "first_author_name", ...
    "first_author_institution", "cited_by_count", "fwci", "citation_percentile", "repro_signal_score", ...
    "is_oa", "source_name", "type", "abstract"]), "Case5: Overview headers %s", strjoin(string(o.headers), ", "));
assert(string(o.data{1, 4}) == "A. Author" && string(o.data{1, 5}) == "Alpha University", "Case5: Overview authors");
d = excel_write_detail(rows, struct());
expected = ["title", "publication_year", "first_author_name", "first_author_institution", ...
    "last_author_name", "last_author_institution", "type", "source_name", "cited_by_count", "DOI", ...
    "openalex_id", "open_access_url", "is_oa", "publication_date", "fwci", "citation_percentile", ...
    "is_retracted", "best_oa_pdf_url", "license", "referenced_works_count", "pdf_status", ...
    "keyword_evidence", "language", "mentions_dataset", "mentions_code", "mentions_library", ...
    "mentions_metrics", "repro_signal_score", "matlab_mentioned", "doi_normalized", "counts_by_year", ...
    "funders", "awards", "topics", "abstract"];
assert(isequal(string(d.headers), expected), "Case5: Detail headers %s", strjoin(string(d.headers), ", "));
assert(string(d.data{1, 32}) == "Alpha Agency; Beta Fund", "Case5: Detail funders");
assert(numel(d.hyperlinks) == 3 && all([d.hyperlinks.col] == 10), "Case5: DOI links must follow the DOI column");
fprintf("[PASS] Case5: Excel columns\n");

%% Case 6: column widths are capped (needs Excel)
if excel_check_com_available()
    widths = local_widths(r.search_results_xlsx, "Overview");
    assert(widths("title") <= 60.5 && widths("abstract") <= 80.5, "Case6: Overview widths");
    widths = local_widths(r.search_results_xlsx, "Detail");
    assert(widths("abstract") <= 80.5 && widths("abstract") > 40.5, "Case6: Detail abstract width");
    for sheet = ["Overview", "Detail", "Summary", "Config"]
        widths = local_widths(r.search_results_xlsx, sheet);
        for key = reshape(string(keys(widths)), 1, [])
            limit = 40;
            if key == "title", limit = 60; elseif key == "abstract", limit = 80; end
            assert(widths(key) <= limit + 0.5, "Case6: %s/%s width %g", sheet, key, widths(key));
        end
    end
    fprintf("[PASS] Case6: column widths\n");
else
    fprintf("[SKIP] Case6: Excel is not available\n");
end

fprintf("Smoke test passed: output readability\n");
end

function widths = local_widths(xlsxPath, sheetName)
excel = actxserver('Excel.Application');
closeExcel = onCleanup(@() local_quit(excel)); %#ok<NASGU>
excel.Visible = false;
excel.DisplayAlerts = false;
wb = excel.Workbooks.Open(char(xlsxPath));
ws = wb.Worksheets.Item(char(sheetName));
widths = dictionary(string.empty, double.empty);
for c = 1:ws.UsedRange.Columns.Count
    cell1 = ws.Range(char(excel_a1_range(1, c)));
    name = "column" + c;
    if ischar(cell1.Value) && ~isempty(cell1.Value)
        name = string(cell1.Value);
    end
    widths(name) = cell1.ColumnWidth;
end
wb.Close(false);
% Excel only exits once no reference to its objects is left.
clear cell1 ws wb
end

function local_quit(excel)
excel.Quit;
excel.delete;
end

function header = local_header(csvPath)
lines = readlines(csvPath);
header = erase(split(erase(lines(1), char(65279)), ","), """")';
end

function local_cleanup(previousPath, previousKey, warningState, tmp)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
if isfolder(tmp), rmdir(tmp, 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_output_readability_smoke."
    "writelines(string(url), fullfile(fileparts(mfilename('fullpath')), 'last_url.txt'));"
    "alpha = struct('id', ""https://openalex.org/I1"", 'display_name', ""Alpha University"", 'country_code', ""JP"");"
    "fa = struct('id', ""https://openalex.org/F1"", 'display_name', ""Alpha Agency"");"
    "fb = struct('id', ""https://openalex.org/F2"", 'display_name', ""Beta Fund"");"
    "fc = struct('id', ""https://openalex.org/F3"", 'display_name', ""Gamma Trust"");"
    "a1 = struct('id', ""https://openalex.org/G1"", 'display_name', ""Vision study"", 'funder_award_id', ""A-1"", 'funder_display_name', ""Alpha Agency"");"
    "a2 = struct('id', ""https://openalex.org/G2"", 'display_name', ""Robot study"", 'funder_award_id', [], 'funder_display_name', ""Beta Fund"");"
    "a3 = struct('id', ""https://openalex.org/G3"", 'display_name', [], 'funder_award_id', [], 'funder_display_name', ""Gamma Trust"");"
    "funders = {{fa, fb}, {}, {fc}};"
    "awards = {{a1, a2}, {}, {a3}};"
    "works = cell(1, 3);"
    "for k = 1:3"
    "    first = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "        'institutions', {{alpha}});"
    "    last = struct('author_position', ""last"", 'author', struct('display_name', ""Z. Author""), ..."
    "        'institutions', {{alpha}});"
    "    works{k} = struct('id', ""https://openalex.org/W"" + k, 'display_name', ""Work "" + k + "" "" + string(repmat('long title ', 1, 12)), ..."
    "        'doi', ""https://doi.org/10.1000/w"" + k, 'publication_year', 2025, 'publication_date', ""2025-01-15"", ..."
    "        'cited_by_count', k, 'authorships', {{first, last}}, 'funders', {funders{k}}, 'awards', {awards{k}}, ..."
    "        'abstract_inverted_index', struct('control', 0:60));"
    "end"
    "payload = struct('meta', struct('count', 3, 'next_cursor', []), 'results', {works});"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
