function test_project_paths_smoke()
%TEST_PROJECT_PATHS_SMOKE  Relative paths resolve against the project root, not the current folder.
%   Copies the project into a folder whose name has spaces and non-ASCII text,
%   runs the main entry points from an unrelated current folder, and checks
%   where the files land. No network: fetch_openalex_works is stubbed in the copy.

thisDir  = fileparts(mfilename('fullpath'));
realRoot = fileparts(fileparts(thisDir));

[~, uid] = fileparts(tempname);
base      = fullfile(tempdir, ['AnyResearch paths ' char([12486 12473 12488]) ' ' uid]);
copyRoot  = fullfile(base, 'repo');
elsewhere = fullfile(base, 'elsewhere');
mkdir(copyRoot);
mkdir(elsewhere);

oldPath = path;
oldDir  = pwd;
envNames  = ["ANYRESEARCH_OPENALEX_API_KEY", "ANYRESEARCH_OPENALEX_PER_PAGE"];
envValues = arrayfun(@(n) string(getenv(n)), envNames);
cleanup = onCleanup(@() local_restore(oldPath, oldDir, envNames, envValues, base)); %#ok<NASGU>

copyfile(fullfile(realRoot, 'src'), fullfile(copyRoot, 'src'));
copyfile(fullfile(realRoot, 'data', 'sample'), fullfile(copyRoot, 'data', 'sample'));
mkdir(fullfile(copyRoot, 'config'));
local_write_text(fullfile(copyRoot, 'config', 'settings.json'), ...
    '{"openalex":{"api_key":"dummy_key","per_page":7}}');
local_write_text(fullfile(copyRoot, 'src', 'openalex', 'fetch_openalex_works.m'), strjoin([ ...
    "function [T, meta] = fetch_openalex_works(varargin)"
    "T = table();"
    "meta = struct('pages', int32(1), 'requests', int32(1), 'rows', int32(0), 'total_count', int32(0), ..."
    "    'dropped_first_author_institution_mismatch_rows', int32(0));"
    "end"], newline));

% Use only the copy.
entries = split(string(oldPath), pathsep);
fromRealSrc = entries(startsWith(entries, fullfile(realRoot, 'src')));
if ~isempty(fromRealSrc)
    rmpath(char(strjoin(fromRealSrc, pathsep)));
end
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(fullfile(copyRoot, 'src', char(d)));
end
setenv('ANYRESEARCH_OPENALEX_API_KEY', '');
setenv('ANYRESEARCH_OPENALEX_PER_PAGE', '');
cd(elsewhere);

% Case1: the resolver itself
assert(exist('resolve_project_path', 'file') == 2, 'Case1: resolve_project_path is missing');
assert(local_norm(resolve_project_path("result/x")) == local_norm(fullfile(copyRoot, 'result', 'x')), ...
    'Case1: a relative path must resolve against the project root');
assert(local_norm(resolve_project_path(elsewhere)) == local_norm(elsewhere), ...
    'Case1: an absolute path must stay as it is');
assert(resolve_project_path("") == "", 'Case1: an empty path must stay empty');
fprintf('[PASS] Case1: resolve_project_path\n');

% Case2: the settings file is found from any current folder
cfg = load_runtime_config();
assert(cfg.openalex.per_page == 7, 'Case2: config/settings.json was not found from another folder');
fprintf('[PASS] Case2: settings auto-detection\n');

% Case3: relative inputs and outputs
T = load_institutions_list("data/sample/institutions_sample.csv");
assert(height(T) >= 1, 'Case3: sample institutions list not loaded');
ctx = create_run_context();
assert(local_under(ctx.run_dir, copyRoot), 'Case3: run directory must be under the project root');
try
    load_latest_run();
catch ex
    assert(~any(string(ex.identifier) == ["load_latest_run:RunRootNotFound", "load_latest_run:NoRunsFound"]), ...
        'Case3: load_latest_run did not look under the project root');
end
works = table("W1", "Title A", "10.1000/abc", 'VariableNames', {'openalex_id', 'title', 'doi'});
append_to_candidates(works);
assert(isfile(fullfile(copyRoot, 'result', 'candidates', 'candidates.jsonl')), ...
    'Case3: the candidate ledger must be under the project root');
try
    update_candidates_ledger();
catch ex
    assert(string(ex.identifier) == "update_candidates_ledger:MissingSelector", ...
        'Case3: update_candidates_ledger did not find the ledger: %s', ex.message);
end
export_excel_workbook("result/candidates/candidates.jsonl", "result/tmp/paths.xlsx", ...
    struct('run_id', 'x', 'query', 'x', 'rows_fetched', int32(1)));
assert(isfile(fullfile(copyRoot, 'result', 'tmp', 'paths.xlsx')), ...
    'Case3: the Excel file must be under the project root');
fprintf('[PASS] Case3: relative inputs and outputs\n');

% Case4: a batch keeps all of its output in one place
r = run_batch_from_institutions_list("data/sample/institutions_sample.csv", "x", ...
    "2025-01-01", "2025-01-31", dryRun=true);
assert(local_under(r.batch_dir, fullfile(copyRoot, 'result', 'batch')), ...
    'Case4: batch directory must be under <root>/result/batch');
assert(r.failed_count == 0, 'Case4: dry run failed');
fprintf('[PASS] Case4: batch output location\n');

% Case5: run_meta.json records paths relative to the root (no user name)
run = run_pipeline("x", "2025-01-01", "2025-01-31", showCountPreview=false);
metaPath = fullfile(run.run_dir, 'logs', 'run_meta.json');
text = fileread(metaPath);
assert(~contains(text, uid), 'Case5: run_meta.json still contains the absolute project path');
meta = jsondecode(text);
assert(startsWith(string(meta.outputs.search_results_xlsx), "result/runs/"), ...
    'Case5: outputs must be relative, with forward slashes: %s', string(meta.outputs.search_results_xlsx));
assert(isfile(resolve_project_path(meta.outputs.search_results_csv)), ...
    'Case5: a recorded path must resolve back to the file');
fprintf('[PASS] Case5: run_meta.json paths\n');

% Case6: nothing was written next to the current folder
left = dir(elsewhere);
left = setdiff({left.name}, {'.', '..'});
assert(isempty(left), 'Case6: files were written into the current folder: %s', strjoin(string(left), ', '));
fprintf('[PASS] Case6: current folder stays clean\n');

% Case7: the Python module folder does not depend on the current folder
for name = ["extract_pdf_text_engine.m", "extract_pdf_text_python.m"]
    code = fileread(fullfile(copyRoot, 'src', 'pdf', char(name)));
    assert(~contains(code, "'src/python'"), 'Case7: %s still uses a current-folder relative path', name);
end
fprintf('[PASS] Case7: Python module path\n');

% Case8: a repo venv that MATLAB is not using is reported
assert(exist('check_python_env', 'file') == 2, 'Case8: check_python_env is missing');
info = check_python_env();
assert(info.status == "no_venv", 'Case8: expected no_venv, got %s', info.status);
mkdir(fullfile(copyRoot, 'venv', 'Scripts'));
local_write_text(fullfile(copyRoot, 'venv', 'Scripts', 'python.exe'), 'not a real interpreter');
info = check_python_env();
assert(info.status == "mismatch", 'Case8: expected mismatch, got %s', info.status);
assert(contains(info.message, "venv"), 'Case8: the message must mention the venv');
fprintf('[PASS] Case8: unused venv is reported\n');

fprintf('Smoke test passed: project-root relative paths\n');
end

function local_restore(oldPath, oldDir, envNames, envValues, base)
cd(oldDir);
path(oldPath);
for i = 1:numel(envNames)
    setenv(envNames(i), envValues(i));
end
if isfolder(base)
    rmdir(base, 's');
end
end

function local_write_text(filePath, text)
fid = fopen(filePath, 'w', 'n', 'UTF-8');
assert(fid > 0, 'cannot write %s', filePath);
closer = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid, '%s', text);
end

function p = local_norm(p)
p = lower(replace(string(p), "\", "/"));
p = regexprep(p, "/+$", "");
end

function tf = local_under(p, root)
tf = startsWith(local_norm(p), local_norm(root) + "/");
end
