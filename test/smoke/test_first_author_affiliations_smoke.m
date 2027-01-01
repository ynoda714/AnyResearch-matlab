function test_first_author_affiliations_smoke()
%TEST_FIRST_AUTHOR_AFFILIATIONS_SMOKE  The output tells which first-author affiliations matched.
%
%   With an institution condition, nothing in the output said which affiliations the
%   works were matched on, so another institution could slip in unnoticed.
%   (docs/dev/v2_plan.md, B3.) webread is shadowed by a stub, so no network access and
%   no API credits are used.
%
%   Interface:
%     result.first_author_affiliations  table, only when an institution condition is set:
%         institution (string), paper_count (double), matched (logical)
%       One row per affiliation name and matched value. A work counts once in each row
%       it belongs to, so the counts can add up to more than the number of works.
%       Sorted by matched (true first), paper_count (descending), institution.
%     The Summary sheet ends with the same table ("First-Author Affiliations", matched
%     written as yes / no).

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

runsRoot = fullfile(tmp, "runs");

%% Case 1: the result lists the matched affiliation first, co-affiliations as not matched
r = local_run(runsRoot, "I1");
assert(r.rows_fetched == 3, "Case1: expected 3 works, got %d", r.rows_fetched);
assert(isfield(r, 'first_author_affiliations'), "Case1: result has no first_author_affiliations");
A = r.first_author_affiliations;
assert(isequal(string(A.Properties.VariableNames), ["institution", "paper_count", "matched"]), ...
    "Case1: columns were %s", strjoin(string(A.Properties.VariableNames), ", "));
assert(isequal(string(A.institution), ["Alpha University"; "Nameless Lab"; "RIKEN"]), ...
    "Case1: institutions were %s", strjoin(string(A.institution), " / "));
assert(isequal(double(A.paper_count), [3; 1; 1]), "Case1: counts were %s", mat2str(double(A.paper_count)));
assert(isequal(logical(A.matched), [true; false; false]), "Case1: matched was %s", mat2str(logical(A.matched)));
fprintf("[PASS] Case1: affiliations of the first authors, matched by ID\n");

%% Case 2: the Summary sheet ends with the same table
cells = readcell(r.search_results_xlsx, Sheet="Summary");
start = find(local_text(cells(:, 1)) == "First-Author Affiliations");
assert(isscalar(start), "Case2: the section is missing");
block = local_text(cells(start + 1:start + 4, 1:3));
expected = ["institution", "paper_count", "matched"; "Alpha University", "3", "yes"; ...
    "Nameless Lab", "1", "no"; "RIKEN", "1", "no"];
assert(isequal(block, expected), "Case2: section was\n%s", strjoin(join(block, " | ", 2), newline));
fprintf("[PASS] Case2: Summary shows the affiliations\n");

%% Case 3: no institution condition -> no table and no section; same data columns
plain = local_run(runsRoot, strings(0, 1));
assert(~isfield(plain, 'first_author_affiliations'), "Case3: the field must be absent");
cells = readcell(plain.search_results_xlsx, Sheet="Summary");
assert(~any(local_text(cells(:, 1)) == "First-Author Affiliations"), "Case3: the section must be absent");
assert(isequal(local_header(r.search_results_csv), local_header(plain.search_results_csv)), ...
    "Case3: the columns of search_results.csv must not change");
fprintf("[PASS] Case3: nothing is added without a condition\n");

%% Case 4: nothing matches -> the run still completes
none = local_run(runsRoot, "I404");
assert(none.rows_fetched == 0, "Case4: expected no works, got %d", none.rows_fetched);
assert(isfield(none, 'first_author_affiliations') && height(none.first_author_affiliations) == 0, ...
    "Case4: expected an empty table");
fprintf("[PASS] Case4: empty result\n");

%% Case 5: seed (citation traversal) gives the same table
for mode = ["citing", "referenced"]
    pause(1.05);
    evalc(['s = run_pipeline("", "2025-01-01", "2025-12-31", runRootDir=runsRoot, seedId="W100", ' ...
        'snowballMode=mode, firstAuthorInstitutionId="I1", showCountPreview=false);']);
    B = s.first_author_affiliations;
    assert(isequal(string(B.institution), ["Alpha University"; "Nameless Lab"; "RIKEN"]) ...
        && isequal(double(B.paper_count), [3; 1; 1]), "Case5 (%s): got %s", mode, strjoin(string(B.institution), " / "));
end
fprintf("[PASS] Case5: seed search\n");

fprintf("Smoke test passed: first-author affiliations\n");
end

function result = local_run(runsRoot, institutionId)
pause(1.05);   % run folders are named by the second
evalc(['result = run_pipeline("control", "2025-01-01", "2025-12-31", runRootDir=runsRoot, ' ...
    'firstAuthorInstitutionId=institutionId, showCountPreview=false);']);
end

function text = local_text(cells)
text = strings(size(cells));
for i = 1:numel(cells)
    value = cells{i};
    if ~(isa(value, 'missing') || (isnumeric(value) && isempty(value)))
        text(i) = string(value);
    end
end
end

function header = local_header(csvPath)
lines = readlines(csvPath);
header = erase(lines(1), char(65279));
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
    "% Offline stand-in used only by test_first_author_affiliations_smoke."
    "alpha = struct('id', ""https://openalex.org/I1"", 'display_name', ""Alpha University"", 'country_code', ""JP"");"
    "beta = struct('id', ""https://openalex.org/I2"", 'display_name', ""Beta College"", 'country_code', ""JP"");"
    "riken = struct('id', ""https://openalex.org/I9"", 'display_name', ""RIKEN"", 'country_code', ""JP"");"
    "nameless = struct('id', [], 'display_name', ""Nameless Lab"", 'country_code', ""JP"");"
    "firsts = {{alpha, riken}, {alpha}, {nameless, alpha}, {beta}};"
    "works = cell(1, numel(firsts));"
    "for k = 1:numel(firsts)"
    "    first = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "        'institutions', {firsts{k}});"
    "    last = struct('author_position', ""last"", 'author', struct('display_name', ""Z. Author""), ..."
    "        'institutions', {{alpha}});"
    "    works{k} = struct('id', ""https://openalex.org/W"" + k, 'display_name', ""Work "" + k, ..."
    "        'publication_year', 2025, 'publication_date', ""2025-01-15"", 'cited_by_count', k, ..."
    "        'authorships', {{first, last}});"
    "end"
    "payload = struct('meta', struct('count', numel(firsts), 'next_cursor', []), 'results', {works});"
    "if contains(string(url), ""/works/W100"")"
    "    payload = struct('id', ""https://openalex.org/W100"", 'referenced_works', ..."
    "        {cellstr(""https://openalex.org/W"" + (1:4))});"
    "end"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
