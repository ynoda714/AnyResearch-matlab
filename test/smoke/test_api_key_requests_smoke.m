function test_api_key_requests_smoke()
%TEST_API_KEY_REQUESTS_SMOKE  Every OpenAlex request carries the API key, and the key never leaks (offline).
%
%   webread and websave are shadowed by stubs that record every requested URL, so
%   no network access and no API credits are used. Covers institution name
%   resolution and the open-access PDF lookup.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(thisDir));
for d = ["util", "config", "openalex", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

workDir = string(tempname);
stubDir = fullfile(workDir, 'stub');
mkdir(stubDir);
local_write_stubs(stubDir);

secret = "OFFLINE_STUB_KEY_0123456789";
previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, workDir)); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');
assert(startsWith(string(which('websave')), stubDir), 'websave stub is not active; refusing to call the network.');
setenv('ANYRESEARCH_OPENALEX_API_KEY', char(secret));

inputCsv = fullfile(workDir, 'works.csv');
writelines(["openalex_id"; "https://openalex.org/W1"], inputCsv);

fprintf('\n=== test_api_key_requests_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'institution lookup sends the key with every name', @() t_lookup_key(secret); ...
    'institution lookup failure does not show the key', @() t_lookup_masked(secret); ...
    'PDF lookup sends the key',                         @() t_pdf_key(workDir, inputCsv, secret, ""); ...
    'PDF lookup sends the key together with mailto',    @() t_pdf_key(workDir, inputCsv, secret, "someone@example.org"); ...
    'PDF lookup failure keeps the key out of reports',  @() t_pdf_masked(workDir, inputCsv, secret); ...
    'no key configured means no api_key parameter',     @() t_no_key(projectRoot, workDir, inputCsv)};

for i = 1:size(cases, 1)
    local_reset_stub();
    try
        feval(cases{i, 2});
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, mask_api_key(string(ex.message)));
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_api_key_requests_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_api_key_requests_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_lookup_key(secret)
evalc('resolve_institution_ids("Nagoya University", "", "Meidai", 5);');
urls = local_urls();
assert(numel(urls) == 2, 'expected 2 requests, got %d', numel(urls));
assert(all(contains(urls, "&api_key=" + secret)), 'a lookup was sent without the key');
end

function t_lookup_masked(secret)
setappdata(0, 'apiKeyStubFail', true);
output = string(evalc('resolve_institution_ids("Nagoya University", "", strings(0, 1), 5);'));
assert(contains(output, "lookup failed"), 'the failure must still be reported');
assert(~contains(output, secret), 'the warning shows the key');
end

function t_pdf_key(workDir, inputCsv, secret, mailto)
evalc('download_openaccess_pdfs(inputCsv, fullfile(workDir, "cache"), mailto=mailto);');
urls = local_urls();
api = urls(startsWith(urls, "https://api.openalex.org/"));
assert(isscalar(api), 'expected 1 API request, got %d', numel(api));
assert(contains(api, "api_key=" + secret), 'the lookup was sent without the key');
assert(count(api, "?") == 1, 'the query string is malformed');
if mailto ~= ""
    assert(contains(api, "mailto=someone%40example.org"), 'mailto was lost');
end
other = urls(~startsWith(urls, "https://api.openalex.org/"));
assert(isscalar(other), 'expected 1 PDF download, got %d', numel(other));
assert(~contains(other, secret), 'the key was sent to the PDF host');
end

function t_pdf_masked(workDir, inputCsv, secret)
setappdata(0, 'apiKeyStubFail', true);
output = string(evalc('report = download_openaccess_pdfs(inputCsv, fullfile(workDir, "cache_fail"));'));
csvText = string(fileread(report.report_csv));
jsonlText = string(fileread(report.report_jsonl));
assert(contains(csvText, "stub failure"), 'the failure reason must still be recorded');
assert(~contains(csvText, secret), 'the CSV report holds the key');
assert(~contains(jsonlText, secret), 'the JSONL report holds the key');
assert(~contains(output, secret), 'the log shows the key');
end

function t_no_key(projectRoot, workDir, inputCsv)
setenv('ANYRESEARCH_OPENALEX_API_KEY', '');
restore = onCleanup(@() setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY_0123456789'));
if load_openalex_api_key(fullfile(projectRoot, 'config', 'settings.json'), false) ~= ""
    fprintf('  skip  config/settings.json holds a key on this machine\n');
    return;
end
evalc('resolve_institution_ids("Nagoya University", "", strings(0, 1), 5);');
evalc('download_openaccess_pdfs(inputCsv, fullfile(workDir, "cache_nokey"));');
urls = local_urls();
assert(numel(urls) == 3, 'expected 3 requests, got %d', numel(urls));
assert(~any(contains(urls, "api_key")), 'an empty api_key was sent');
end

% ── Helpers ──────────────────────────────────────────────────────────────

function local_reset_stub()
setappdata(0, 'apiKeyStubUrls', strings(0, 1));
setappdata(0, 'apiKeyStubFail', false);
end

function urls = local_urls()
urls = getappdata(0, 'apiKeyStubUrls');
end

function local_cleanup(previousPath, previousKey, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
for name = ["apiKeyStubUrls", "apiKeyStubFail"]
    if isappdata(0, char(name))
        rmappdata(0, char(name));
    end
end
if isfolder(workDir)
    rmdir(workDir, 's');
end
end

function local_write_stubs(stubDir)
readLines = [ ...
    "function out = webread(url, varargin)"
    "setappdata(0, 'apiKeyStubUrls', [getappdata(0, 'apiKeyStubUrls'); string(url)]);"
    "if getappdata(0, 'apiKeyStubFail')"
    "    error('stub:HttpError', 'stub failure for URL %s', char(url));"
    "end"
    "if contains(string(url), '/works/')"
    "    out = struct('primary_location', struct('pdf_url', 'https://example.org/paper.pdf'));"
    "else"
    "    out = struct('results', []);"
    "end"
    "end"];
writelines(readLines, fullfile(stubDir, 'webread.m'));
saveLines = [ ...
    "function out = websave(filename, url, varargin)"
    "setappdata(0, 'apiKeyStubUrls', [getappdata(0, 'apiKeyStubUrls'); string(url)]);"
    "writelines(""stub"", filename);"
    "out = char(filename);"
    "end"];
writelines(saveLines, fullfile(stubDir, 'websave.m'));
end
