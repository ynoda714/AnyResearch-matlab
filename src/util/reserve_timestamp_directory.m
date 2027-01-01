function [id, dirPath] = reserve_timestamp_directory(rootDir)
%RESERVE_TIMESTAMP_DIRECTORY  Makes a new folder named by the current second.
%
%   ID is yyyyMMdd_HHmmss, followed by _02, _03, ... when that name is taken,
%   so two runs never share a folder.
if ~isfolder(rootDir)
    [ok, msg] = mkdir(rootDir);
    if ~ok
        error('reserve_timestamp_directory:CreateRootFailed', '%s', msg);
    end
end
baseId = string(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
index = 1;
while true
    id = baseId;
    if index > 1
        id = baseId + sprintf('_%02d', index);
    end
    dirPath = string(fullfile(rootDir, id));
    [ok, msg, msgId] = mkdir(dirPath);
    if ok && isempty(msgId)
        break;
    end
    if ok && isfolder(dirPath)
        index = index + 1;
    else
        error('reserve_timestamp_directory:CreateRunFailed', '%s', msg);
    end
end
end
