function loaded = load_run_conditions(path)
%LOAD_RUN_CONDITIONS Read recorded pipeline or batch conditions.
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'util'));
source = resolve_project_path(string(path));
if isfolder(source)
    if isfile(fullfile(source, 'batch_meta.json'))
        source = fullfile(source, 'batch_meta.json');
    else
        source = fullfile(source, 'logs', 'run_meta.json');
    end
end
if ~isfile(source)
    error('load_run_conditions:NotFound', 'Conditions record not found: %s', source);
end
meta = jsondecode(fileread(source));
if ~isfield(meta, 'conditions') || ~isstruct(meta.conditions)
    error('load_run_conditions:NoConditions', 'No conditions were recorded in %s.', source);
end
c = meta.conditions;
[folder, name] = fileparts(source);
isBatch = strcmp(name, 'batch_meta');
loaded = struct('kind', "pipeline", 'source', source, 'query', string(c.query), ...
    'fromDate', string(c.fromDate), 'toDate', string(c.toDate), ...
    'institutionsCsv', "", 'options', struct(), 'args', {{}}, ...
    'resolved', struct(), 'nonDefault', strings(0,1), 'notRestored', strings(0,1));
if isBatch
    loaded.kind = "batch";
    loaded.institutionsCsv = fullfile(folder, 'institutions_used.csv');
    if ~isfile(loaded.institutionsCsv)
        error('load_run_conditions:NoInstitutionsList', 'Institutions list not found: %s', loaded.institutionsCsv);
    end
elseif isfield(meta, 'resolved')
    loaded.resolved = meta.resolved;
end
defaults = struct('language', "en", 'requireOpenAccess', true, 'requireAbstract', true, ...
    'filterCountryCode', "", 'sortBy', "", 'searchField', "all", 'filterType', "", ...
    'citedByMin', 0, 'citedByMax', 0, 'topN', 10, 'maxPages', 10, ...
    'maxRecords', NaN, 'candidateMaxPages', 10, 'firstAuthorFilterMode', "two_stage", ...
    'enablePdfDownload', false, 'pdfMaxRows', 20, 'useArxiv', false);
if isBatch
    defaults.dryRun = false;
else
    defaults.firstAuthorInstitution = "";
    defaults.firstAuthorInstitutionId = strings(0,1);
    defaults.firstAuthorInstitutionAliases = strings(0,1);
    defaults.excludeRetracted = true;
    defaults.seedId = "";
    defaults.snowballMode = "citing";
    defaults.enableBibtex = false;
    defaults.maxRowsForValidation = 0;
    defaults.samplingMode = "head";
    defaults.resolveInstitutionIds = true;
    defaults.autoResolveInstitutionIds = false;
    defaults.institutionResolveTimeoutSec = 30;
    defaults.showCountPreview = true;
    defaults.saveRawResponses = true;
    defaults.enableKeywordEvidence = true;
    defaults.pdfTimeoutSec = 60;
    defaults.retryPendingPdf = true;
    defaults.enablePdfTextExtraction = true;
    defaults.pdfTextMaxRows = 200;
    defaults.pdfTextMaxBodyChars = 100000;
    defaults.maxEvidencePerRow = 3;
    defaults.arxivMaxResults = 0;
end
names = string(fieldnames(defaults));
for i = 1:numel(names)
    n = names(i);
    if ~isfield(c, n), continue; end
    v = c.(n);
    if n == "maxRecords" && isempty(v), continue; end
    if n == "firstAuthorInstitutionId" && isfield(loaded.resolved, 'institutionIds')
        v = loaded.resolved.institutionIds;
    end
    d = defaults.(n);
    if isstring(d)
        v = string(v);
        if n == "firstAuthorInstitutionId" || n == "firstAuthorInstitutionAliases"
            v = reshape(v, [], 1);
        end
    elseif islogical(d)
        v = logical(v);
    end
    loaded.options.(n) = v;
    if n == "maxRecords" || ~isequaln(v, d)
        loaded.nonDefault(end+1,1) = n;
    end
end
outDefaults = struct('runRootDir', "result/runs", 'batchRootDir', "result/batch", ...
    'ledgerPath', "result/candidates/candidates.jsonl", 'resumePdfReportCsv', "", ...
    'appendToCandidates', false);
for n = string(fieldnames(outDefaults))'
    if isfield(c, n)
        v = c.(n); d = outDefaults.(n);
        if isstring(d), v = string(v); end
        if ~isequaln(v, d), loaded.notRestored(end+1,1) = n; end
    end
end
loaded.args = namedargs2cell(loaded.options);
end
