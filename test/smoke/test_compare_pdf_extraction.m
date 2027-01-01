function test_compare_pdf_extraction()
%TEST_COMPARE_PDF_EXTRACTION  Both PDF engines read the bundled sample PDF.
%   Engine 1 is extractFileText() (Text Analytics Toolbox); engine 2 is the
%   Python fallback (needs pyenv with src/python/requirements.txt installed).
%   The current folder is moved away on purpose: neither engine may depend on it.

thisDir     = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(thisDir));
addpath(fullfile(projectRoot, 'src', 'pdf'));
samplePdf = string(fullfile(projectRoot, 'test', 'fixtures', 'pdf', 'sample_text.pdf'));
assert(isfile(samplePdf), 'Bundled sample PDF not found: %s', samplePdf);

workDir = tempname;
mkdir(workDir);
oldDir = cd(workDir);
cleanup = onCleanup(@() local_restore(oldDir, workDir)); %#ok<NASGU>

% Case1: the two-stage engine
[text, status, message] = extract_pdf_text_engine(samplePdf);
assert(status == "ok", 'Case1: engine status %s (%s)', status, message);
assert(contains(text, "MATLAB"), 'Case1: expected text is missing');
fprintf('[PASS] Case1: two-stage engine\n');

% Case2: the Python fallback on its own
pyText = extract_pdf_text_python(samplePdf);
assert(contains(pyText, "MATLAB"), 'Case2: the Python engine did not return the expected text');
fprintf('[PASS] Case2: Python engine\n');

% Case3: a broken file is reported as an error, not as text
brokenPdf = fullfile(workDir, 'broken.pdf');
fid = fopen(brokenPdf, 'w');
fwrite(fid, 'this is not a pdf');
fclose(fid);
[text, status] = extract_pdf_text_engine(string(brokenPdf));
assert(any(status == ["error", "empty"]) && strlength(strtrim(text)) == 0, ...
    'Case3: broken PDF must give no text (status %s)', status);
fprintf('[PASS] Case3: broken PDF\n');
end

function local_restore(oldDir, workDir)
cd(oldDir);
if isfolder(workDir)
    rmdir(workDir, 's');
end
end
