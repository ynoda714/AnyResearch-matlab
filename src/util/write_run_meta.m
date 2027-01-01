function write_run_meta(filePath, meta)
%WRITE_RUN_META  Writes a unified run_meta.json file (M17).
%
%   write_run_meta(filePath, meta)
%
%   Outputs a run_meta.json shared by pipeline and batch runs.
%   Consolidates front_run_summary.json / run_manifest.json into a single metadata file.
%
%   The caller builds required/optional fields in the meta struct.
%   This function auto-adds schema_version and created_at, then writes PrettyPrint JSON.
%
%   Example:
%     meta = struct();
%     meta.run_id = ctx.run_id;
%     meta.run_dir = ctx.run_dir;
%     meta.mode = "pipeline";
%     meta.status = "completed";
%     write_run_meta(ctx.run_meta_json, meta);

arguments
    filePath (1,1) string
    meta (1,1) struct
end

meta.schema_version = "2.2";
if ~isfield(meta, 'created_at') || strlength(string(meta.created_at)) == 0
    meta.created_at = string(datetime('now', 'Format', 'yyyy-MM-dd''T''HH:mm:ss'));
end

outDir = fileparts(filePath);
if strlength(outDir) > 0 && ~isfolder(outDir)
    mkdir(outDir);
end

text = jsonencode(local_relative(meta), PrettyPrint=true);
fid = fopen(filePath, 'w');
if fid < 0
    error("write_run_meta:OpenFailed", "Failed to write run_meta.json: %s", filePath);
end
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
fwrite(fid, char(text), 'char');
end

function value = local_relative(value)
if isstruct(value)
    fields = fieldnames(value);
    for i = 1:numel(value)
        for j = 1:numel(fields)
            value(i).(fields{j}) = local_relative(value(i).(fields{j}));
        end
    end
elseif iscell(value)
    for i = 1:numel(value)
        value{i} = local_relative(value{i});
    end
else
    value = to_project_relative_path(value);
end
end
