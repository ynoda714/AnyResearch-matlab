function scriptPath = export_run_code(path)
%EXPORT_RUN_CODE Write a script that repeats a recorded pipeline or batch run.
%
%   scriptPath = export_run_code(path)
%
%   path is a run folder, a batch folder, or its run_meta.json / batch_meta.json.
%   The script is written into the folder of the record; an existing file is not
%   overwritten. Every recorded argument is written, except output settings and
%   mailto. The API key is never part of a record.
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
    error('export_run_code:NotFound', 'Conditions record not found: %s', source);
end
meta = jsondecode(fileread(source, Encoding="UTF-8"));
if ~isfield(meta, 'conditions') || ~isstruct(meta.conditions)
    error('export_run_code:NoConditions', 'No conditions were recorded in %s.', source);
end
c = meta.conditions;

[folder, name] = fileparts(source);
folder = string(folder);
isBatch = strcmp(name, 'batch_meta');
if isBatch
    kind = "batch";
    id = string(meta.batch_id);
    if ~isfile(fullfile(folder, 'institutions_used.csv'))
        error('export_run_code:NoInstitutionsList', 'Institutions list not found: %s', ...
            fullfile(folder, 'institutions_used.csv'));
    end
else
    kind = "pipeline";
    id = string(meta.run_id);
    [parent, leaf] = fileparts(folder);
    if strcmp(leaf, 'logs')
        folder = string(parent);
    end
    if isfield(meta, 'resolved') && isfield(meta.resolved, 'institutionIds')
        c.firstAuthorInstitutionId = meta.resolved.institutionIds;
    end
end
id = regexprep(id, '[^A-Za-z0-9_]', '_');

lines = [header(kind, id, c); ""; locateProject(); ""; runCall(isBatch, folder, c)];

stem = "rerun_" + kind + "_" + id;
scriptPath = fullfile(folder, stem + ".m");
index = 1;
while isfile(scriptPath)
    index = index + 1;
    scriptPath = fullfile(folder, stem + "_" + index + ".m");
end
writelines(lines, scriptPath, Encoding="UTF-8");
end

function lines = header(kind, id, c)
lines = ["% Repeats the " + kind + " run " + id + ". Written by export_run_code."; ...
    "% The API key is read from the environment or config/settings.json as usual."; ...
    "% Results can differ, because the data behind the API is updated."];
outputs = struct('runRootDir', "result/runs", 'batchRootDir', "result/batch", ...
    'ledgerPath', "result/candidates/candidates.jsonl", 'resumePdfReportCsv', "", ...
    'appendToCandidates', false);
changed = strings(0, 1);
for n = string(fieldnames(outputs))'
    if ~isfield(c, n), continue; end
    value = c.(n);
    if isstring(outputs.(n)), value = string(value); end
    if ~isequaln(value, outputs.(n)), changed(end+1, 1) = n; end %#ok<AGROW>
end
if ~isempty(changed)
    lines = [lines; "% Output settings of that run are not repeated (defaults are used): " ...
        + strjoin(changed, ", ")];
end
end

function lines = locateProject()
lines = [ ...
    "% Find the AnyResearch folder: above this script, otherwise the current folder."
    "projectRoot = fileparts(mfilename('fullpath'));"
    "while ~isfolder(fullfile(projectRoot, 'src', 'pipeline'))"
    "    parentFolder = fileparts(projectRoot);"
    "    if strcmp(parentFolder, projectRoot)"
    "        projectRoot = pwd;"
    "        break;"
    "    end"
    "    projectRoot = parentFolder;"
    "end"
    "assert(isfolder(fullfile(projectRoot, 'src', 'pipeline')), 'AnyResearch:BadRoot', ..."
    "    'Set the MATLAB Current Folder to the AnyResearch folder, then run again.');"
    "addpath(fullfile(projectRoot, 'src', 'pipeline'));"
    "addpath(fullfile(projectRoot, 'src', 'util'));"];
end

function lines = runCall(isBatch, folder, c)
positional = [literal(c.query); literal(c.fromDate); literal(c.toDate)];
if isBatch
    lines = "result = run_batch_from_institutions_list( ...";
    positional = [listPath(folder); positional];
else
    lines = "result = run_pipeline( ...";
end

skipped = ["query", "fromDate", "toDate", "institutionsCsv", "mailto", "runRootDir", ...
    "batchRootDir", "ledgerPath", "resumePdfReportCsv", "appendToCandidates"];
listNames = ["firstAuthorInstitutionId", "firstAuthorInstitutionAliases"];
nameValues = strings(0, 1);
for n = string(fieldnames(c))'
    if ismember(n, skipped), continue; end
    value = c.(n);
    if ismember(n, listNames)
        nameValues(end+1, 1) = n + "=" + listLiteral(value); %#ok<AGROW>
    elseif ischar(value) || ~isempty(value)
        % An empty number is an argument that was not given (maxRecords).
        nameValues(end+1, 1) = n + "=" + literal(value); %#ok<AGROW>
    end
end
parts = [positional; nameValues];
separators = [repmat(", ...", numel(parts) - 1, 1); ");"];
lines = [lines; "    " + parts + separators; "disp(result);"];
end

function text = listPath(folder)
% The copy of the institutions list, without writing the user's folders into the code.
file = fullfile(folder, 'institutions_used.csv');
relative = to_project_relative_path(file);
if relative ~= file
    text = "fullfile(projectRoot, " + literal(relative) + ")";
else
    text = "fullfile(fileparts(mfilename('fullpath')), 'institutions_used.csv')";
end
end

function text = listLiteral(value)
value = string(value);
if isempty(value)
    text = "strings(0,1)";
    return;
end
items = strings(numel(value), 1);
for i = 1:numel(value)
    items(i) = literal(value(i));
end
text = "[" + strjoin(items, "; ") + "]";
end

function text = literal(value)
% A value of the record as MATLAB source. The record is data: text is always quoted.
if ischar(value) || isstring(value)
    % Control characters cannot sit inside a string literal.
    value = replace(string(value), """", """""");
    value = replace(value, string(newline), """ + newline + """);
    value = replace(value, string(char(13)), """ + char(13) + """);
    text = """" + value + """";
elseif islogical(value) && isscalar(value)
    words = ["false", "true"];
    text = words(value + 1);
elseif isnumeric(value) && isscalar(value)
    text = string(sprintf('%.15g', value));
else
    error('export_run_code:UnsupportedValue', 'A recorded value cannot be written as code.');
end
end
