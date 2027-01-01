function info = check_python_env()
%CHECK_PYTHON_ENV Check whether MATLAB uses the repository virtual environment.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
venv = string(fullfile(root, 'venv'));
if ~isfolder(venv)
    info = struct('status', "no_venv", 'message', "No repository venv exists: " + venv);
    return;
end
env = pyenv;
exe = string(env.Executable);
prefix = venv + string(filesep);
if ispc
    inside = startsWith(lower(exe), lower(prefix));
    target = fullfile(venv, 'Scripts', 'python.exe');
else
    inside = startsWith(exe, prefix);
    target = fullfile(venv, 'bin', 'python');
end
if inside
    info = struct('status', "ok", 'message', "Python executable: " + exe);
else
    msg = "MATLAB uses " + exe + "; repository venv: " + venv + ...
        ". Create it with python -m venv venv (MATLAB does not recognise uv venv), " + ...
        "then select " + target + " using pyenv(Version=...) before Python starts.";
    info = struct('status', "mismatch", 'message', msg);
end
end
