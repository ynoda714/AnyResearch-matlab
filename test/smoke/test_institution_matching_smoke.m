function test_institution_matching_smoke()
%TEST_INSTITUTION_MATCHING_SMOKE  Institution names and IDs must not be confused (offline).
%
%   webread is shadowed by a stub that returns fixed OpenAlex responses and records
%   every requested URL, so no network access and no API credits are used.
%   All institutions below are fictional except the renamed-university example.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(thisDir));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

workDir = string(tempname);
stubDir = fullfile(workDir, 'stub');
mkdir(stubDir);
local_write_stub(stubDir);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

fprintf('\n=== test_institution_matching_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'names are compared after normalizing case, &, The and symbols', @() t_normalize(); ...
    'search resolves a spelling variant',                  @() t_resolve_variant(); ...
    'the candidate list pre-includes a spelling variant',  @() t_prepare_variant(workDir); ...
    'the name post-filter accepts a spelling variant',     @() t_post_filter(); ...
    'a child organization is a candidate, not selected',   @() t_resolve_child(); ...
    'a child organization is listed with include=0',       @() t_prepare_child(workDir); ...
    'a related hospital is a child organization',          @() t_resolve_hospital(); ...
    'a related hospital is listed with include=0',         @() t_prepare_hospital(workDir); ...
    'a related hospital in the list is not a mismatch',    @() t_check_hospital(workDir); ...
    'a name shared by two institutions stops the search',  @() t_resolve_twins(); ...
    'the country filter picks one of them',                @() t_resolve_twins_country(); ...
    'neither of two same-named institutions is pre-included', @() t_prepare_twins(workDir); ...
    'an other-name match stops the search and is shown',   @() t_resolve_alternative(); ...
    'an other-name match is listed with include=0',        @() t_prepare_alternative(workDir); ...
    'list rows whose ID is another institution are excluded', @() t_check_existing(workDir); ...
    'a row the reviewer switched back on stays on',        @() t_check_reenabled(workDir); ...
    'a failed ID lookup changes nothing',                  @() t_check_offline(workDir); ...
    'IDs are looked up 50 at a time',                      @() t_lookup_chunks(); ...
    'the batch warns about mismatches and continues',      @() t_batch_warns(workDir); ...
    'the batch continues when the lookup fails',           @() t_batch_offline(workDir)};

for i = 1:size(cases, 1)
    local_reset_fixture();
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_institution_matching_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_institution_matching_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_normalize()
a = normalize_institution_name(["The Northfield Institute of Arts & Science", "Saint Mary's-College, Northfield"]);
b = normalize_institution_name(["northfield institute of arts and science", "saint mary s college northfield"]);
assert(isequal(a, b), 'got %s', strjoin(a, ' / '));
assert(normalize_institution_name("架空大学") == "架空大学", 'non-Latin letters must be kept');
assert(normalize_institution_name("Over The Hill College") == "over the hill college", 'only a leading "the" is dropped');
assert(normalize_institution_name("") == "", 'blank stays blank');
end

function t_resolve_variant()
local_set_search({local_inst("I10", "The Northfield Institute of Arts and Science")});
[~, ids] = resolve_institution_ids("Northfield Institute of Arts & Science", "", strings(0, 1), 5);
assert(isequal(ids(:), "I10"), 'got %s', strjoin(ids, ','));
end

function t_prepare_variant(workDir)
local_set_search({local_inst("I10", "The Northfield Institute of Arts and Science")});
T = local_prepare(workDir, "Northfield Institute of Arts & Science");
assert(isequal(T.openalex_institution_id(T.include == 1), "I10"), 'the variant must be pre-included');
end

function t_post_filter()
tf = match_first_author(["I1"; "I2"], ["The Northfield University"; "Northfield University Hospital"], ...
    strings(0, 1), "northfield university");
assert(isequal(tf(:), [true; false]), 'only the same institution matches');
end

function t_resolve_child()
local_set_search(local_family());
[~, ids, candidates] = resolve_institution_ids("Northfield University", "", strings(0, 1), 5);
assert(isequal(ids(:), "I20"), 'the parent only, got %s', strjoin(ids, ','));
assert(candidates.relation(candidates.id == "I21") == "child", 'the hospital must be marked as a child');
assert(any(contains(local_log(), "lineage")), 'lineage must be requested');
end

function t_prepare_child(workDir)
% Two unrelated search hits come before the child: the candidate limit must not drop it.
family = local_family();
local_set_search([family(1), {local_inst("I22", "Northfield College"), local_inst("I23", "Northfield Academy")}, family(2)]);
T = local_prepare(workDir, "Northfield University", maxCandidates=1);
row = T(T.openalex_institution_id == "I21", :);
assert(height(row) == 1, 'the child must be listed');
assert(row.include == 0, 'the child must not be pre-included');
assert(contains(row.note, "Northfield University"), 'the note names the parent, got "%s"', row.note);
assert(T.include(T.openalex_institution_id == "I20") == 1, 'the parent stays pre-included');
end

% OpenAlex does not put a university hospital in the lineage of its university:
% the two are only "related" (seen in live data).
function t_resolve_hospital()
local_set_search(local_hospitals());
[~, ids, candidates] = resolve_institution_ids("Westfield Medical University", "", strings(0, 1), 5);
assert(isequal(ids(:), "I50"), 'the university only, got %s', strjoin(ids, ','));
assert(candidates.relation(candidates.id == "I51") == "child", 'the related hospital is a child');
assert(candidates.relation(candidates.id == "I52") == "other", 'a related non-healthcare organization is not');
assert(candidates.relation(candidates.id == "I53") == "other", 'an unrelated hospital is not');
assert(any(contains(local_log(), "associated_institutions")), 'the relations must be requested');
end

function t_prepare_hospital(workDir)
family = local_hospitals();
local_set_search([family(1), {local_inst("I22", "Northfield College")}, family(2)]);
T = local_prepare(workDir, "Westfield Medical University", maxCandidates=1);
row = T(T.openalex_institution_id == "I51", :);
assert(height(row) == 1, 'the hospital must be listed beyond the limit');
assert(row.include == 0 && contains(row.note, "Westfield Medical University"), 'got "%s"', row.note);
end

function t_check_hospital(workDir)
local_set_search(local_hospitals());
local_set_by_id(local_hospitals());
listPath = local_write_list(workDir, "hospital.csv", ["Account,openalex_institution_id"; ...
    "Westfield Medical University,I51"; "Westfield Medical University,I52"; "Westfield Medical University,I53"]);
T = local_prepare(workDir, "Westfield Medical University", mergeWith=listPath);
include = @(id) T.include(T.openalex_institution_id == id);
assert(include("I51") == 1, 'the related hospital stays included');
assert(include("I52") == 0, 'a related non-healthcare organization is excluded');
assert(include("I53") == 0, 'an unrelated hospital is excluded');
end

function t_resolve_twins()
local_set_search(local_twins());
[~, ids] = resolve_institution_ids("Twin College", "", strings(0, 1), 5);
assert(isempty(ids), 'neither may be selected, got %s', strjoin(ids, ','));
try
    require_institution_ids("Twin College", "", strings(0, 1), 5);
    error('test:NoError', 'must stop');
catch ex
    assert(strcmp(ex.identifier, 'run_pipeline:InstitutionNotResolved'), 'got %s', ex.identifier);
    assert(contains(ex.message, "Several institutions") && contains(ex.message, "I60") ...
        && contains(ex.message, "I61"), 'got %s', ex.message);
end
end

function t_resolve_twins_country()
local_set_search(local_twins());
[~, ids] = require_institution_ids("Twin College", "", strings(0, 1), 5, "us");
assert(isequal(ids(:), "I61"), 'got %s', strjoin(ids, ','));
[~, ids] = resolve_institution_ids("Twin College", "", strings(0, 1), 5, "GB");
assert(isempty(ids), 'a country with neither must not pick one');
preview = preview_search_count("x", "", "", firstAuthorInstitution="Twin College", filterCountryCode="US");
assert(contains(preview.filter, "I61") && ~contains(preview.filter, "I60"), 'got %s', preview.filter);
end

function t_prepare_twins(workDir)
local_set_search(local_twins());
T = local_prepare(workDir, "Twin College");
assert(height(T) == 2 && ~any(T.include), 'the reviewer has to choose');
assert(all(contains(T.note, "several institutions")), 'the note says why');
T = local_prepare(workDir, "Twin College", "countryFilter", "US");
assert(isequal(T.openalex_institution_id(T.include == 1), "I61"), 'the country leaves one');
end

function t_resolve_alternative()
local_set_search({local_inst("I30", "The University of Osaka", "I30", "Osaka University")});
[~, ids, candidates] = resolve_institution_ids("Osaka University", "", strings(0, 1), 5);
assert(isempty(ids), 'an other name must not be selected automatically');
assert(candidates.relation(candidates.id == "I30") == "alternative", 'marked as another name');
try
    require_institution_ids("Osaka University", "", strings(0, 1), 5);
    error('test:NoError', 'must stop');
catch ex
    assert(strcmp(ex.identifier, 'run_pipeline:InstitutionNotResolved'), 'got %s', ex.identifier);
    assert(contains(ex.message, "I30") && contains(ex.message, "other name"), 'got %s', ex.message);
end
end

function t_prepare_alternative(workDir)
local_set_search({local_inst("I31", "Osaka College"), local_inst("I32", "Osaka Academy"), ...
    local_inst("I30", "The University of Osaka", "I30", "Osaka University")});
T = local_prepare(workDir, "Osaka University", maxCandidates=1);
row = T(T.openalex_institution_id == "I30", :);
assert(height(row) == 1, 'the renamed institution must be listed');
assert(row.include == 0, 'it must not be pre-included');
assert(contains(row.note, "other name"), 'got "%s"', row.note);
end

function t_check_existing(workDir)
local_set_search(local_family());
local_set_by_id(local_directory());
listPath = local_write_list(workDir, "legacy.csv", ["Account,openalex_institution_id"; ...
    "Northfield University,I20"; ...
    "Northfield University,I21"; ...
    "Northfield University,I40"; ...
    "Southfield University,I41"]);
T = local_prepare(workDir, ["Northfield University", "Southfield University"], mergeWith=listPath);
row = @(id) T(T.openalex_institution_id == id & T.account == local_owner(id), :);
assert(row("I20").include == 1, 'the official name stays included');
assert(row("I21").include == 1, 'a child organization stays included');
assert(row("I41").include == 1, 'another name of the institution stays included');
assert(row("I40").include == 0, 'another institution must be excluded');
assert(contains(row("I40").note, "name mismatch") && contains(row("I40").note, "Eastfield Institute of Marine Science"), ...
    'the note explains why, got "%s"', row("I40").note);
assert(row("I41").display_name == "Southfield State University", 'blank display_name must be filled');
assert(row("I41").country_code == "JP", 'blank country_code must be filled');
end

function t_check_reenabled(workDir)
local_set_search(local_family());
local_set_by_id(local_directory());
listPath = local_write_list(workDir, "legacy2.csv", ["Account,openalex_institution_id"; ...
    "Northfield University,I40"]);
T = local_prepare(workDir, "Northfield University", mergeWith=listPath);
assert(T.include(T.openalex_institution_id == "I40") == 0, 'first run excludes it');
T.include(T.openalex_institution_id == "I40") = 1;
reviewedPath = fullfile(workDir, "reviewed.csv");
writetable(T, reviewedPath);
T = local_prepare(workDir, "Northfield University", mergeWith=reviewedPath);
assert(T.include(T.openalex_institution_id == "I40") == 1, 'the reviewer decision must be kept');
end

function t_check_offline(workDir)
local_set_search(local_family());
setappdata(0, 'ar_stub_fail_lookup', true);
listPath = local_write_list(workDir, "legacy3.csv", ["Account,openalex_institution_id"; ...
    "Northfield University,I40"]);
T = local_prepare(workDir, "Northfield University", mergeWith=listPath);
row = T(T.openalex_institution_id == "I40", :);
assert(row.include == 1 && ~contains(row.note, "name mismatch"), 'nothing may change without the lookup');
end

function t_lookup_chunks()
ids = "I" + string(1000 + (1:60))';
fetch_institutions_by_ids(ids, "k", 5);
assert(nnz(contains(local_log(), "filter=openalex:")) == 2, 'expected 2 requests');
end

function t_batch_warns(workDir)
local_set_by_id(local_directory());
listPath = local_write_list(workDir, "batch.csv", ["account,openalex_institution_id,include"; ...
    "Northfield University,I20,1"; ...
    "Northfield University,I40,1"; ...
    "Northfield University,I41,0"]);
before = fileread(listPath);
r = run_batch_from_institutions_list(listPath, "control", "", "", dryRun=true, batchRootDir=fullfile(workDir, 'batch1'));
assert(r.dry_run_count == 1, 'the batch must go on');
assert(isequal(r.institution_id_mismatches.id, "I40"), 'only the included wrong ID is reported, got "%s" (%s)', ...
    strjoin(r.institution_id_mismatches.id, ','), r.institution_id_check);
assert(strcmp(fileread(listPath), before), 'the list must not be rewritten');
end

function t_batch_offline(workDir)
setappdata(0, 'ar_stub_fail_lookup', true);
listPath = local_write_list(workDir, "batch2.csv", ["account,openalex_institution_id,include"; ...
    "Northfield University,I40,1"]);
r = run_batch_from_institutions_list(listPath, "control", "", "", dryRun=true, batchRootDir=fullfile(workDir, 'batch2'));
assert(r.dry_run_count == 1, 'the batch must go on');
assert(r.institution_id_check == "failed", 'the result must say the check did not run');
end

% ── Fixtures ─────────────────────────────────────────────────────────────

function account = local_owner(id)
account = "Northfield University";
if id == "I41", account = "Southfield University"; end
end

function family = local_family()
family = {local_inst("I20", "Northfield University"), ...
    local_inst("I21", "Northfield University Hospital", ["I21", "I20"])};
end

function twins = local_twins()
twins = {local_inst("I60", "Twin College"), local_inst("I61", "Twin College")};
twins{2}.country_code = "US";
end

function all = local_hospitals()
all = {local_inst("I50", "Westfield Medical University"), ...
    local_inst("I51", "Westfield Medical University Hospital", "I51", strings(1, 0), "healthcare", "I50"), ...
    local_inst("I52", "Westfield Science Museum", "I52", strings(1, 0), "archive", "I50"), ...
    local_inst("I53", "Eastfield General Hospital", "I53", strings(1, 0), "healthcare")};
end

function all = local_directory()
all = [local_family(), {local_inst("I40", "Eastfield Institute of Marine Science"), ...
    local_inst("I41", "Southfield State University", "I41", "Southfield University")}];
end

function s = local_inst(id, name, lineage, alternatives, type, relatedIds)
if nargin < 3, lineage = id; end
if nargin < 4, alternatives = strings(1, 0); end
if nargin < 5, type = "education"; end
if nargin < 6, relatedIds = strings(1, 0); end
associated = arrayfun(@(r) struct('id', "https://openalex.org/" + r, 'relationship', "related"), ...
    relatedIds, 'UniformOutput', false);
s = struct('id', "https://openalex.org/" + id, 'display_name', name, 'country_code', "JP", 'works_count', 10, ...
    'lineage', {cellstr("https://openalex.org/" + lineage)}, ...
    'display_name_alternatives', {cellstr(alternatives)}, 'type', type, 'associated_institutions', {associated});
end

function T = local_prepare(workDir, names, varargin)
[~, T] = prepare_institutions_csv(names, "outputPath", fullfile(workDir, "candidate.csv"), varargin{:});
end

function listPath = local_write_list(workDir, name, lines)
listPath = fullfile(workDir, name);
writelines(lines, listPath);
end

function local_reset_fixture()
setappdata(0, 'ar_stub_search', {});
setappdata(0, 'ar_stub_by_id', {});
setappdata(0, 'ar_stub_fail_lookup', false);
setappdata(0, 'ar_stub_log', strings(0, 1));
end

function local_set_search(institutions)
setappdata(0, 'ar_stub_search', institutions);
end

function local_set_by_id(institutions)
setappdata(0, 'ar_stub_by_id', institutions);
end

function log = local_log()
log = getappdata(0, 'ar_stub_log');
end

function local_cleanup(previousPath, previousKey, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
for name = ["ar_stub_search", "ar_stub_by_id", "ar_stub_fail_lookup", "ar_stub_log"]
    if isappdata(0, char(name)), rmappdata(0, char(name)); end
end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_institution_matching_smoke."
    "url = string(url);"
    "setappdata(0, 'ar_stub_log', [getappdata(0, 'ar_stub_log'); url]);"
    "if contains(url, ""filter=openalex:"")"
    "    if getappdata(0, 'ar_stub_fail_lookup'), error('stub:offline', 'no network'); end"
    "    wanted = split(extractBefore(extractAfter(url, ""filter=openalex:"") + ""&"", ""&""), ""|"");"
    "    known = getappdata(0, 'ar_stub_by_id');"
    "    keep = cellfun(@(s) any(""https://openalex.org/"" + wanted == s.id), known);"
    "    payload = struct('results', {known(keep)});"
    "elseif contains(url, ""/institutions?"")"
    "    payload = struct('results', {getappdata(0, 'ar_stub_search')});"
    "else"
    "    payload = struct('meta', struct('count', 0, 'next_cursor', []), 'results', {{}});"
    "end"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
