function appPath = release_app_path(projectRoot)
%RELEASE_APP_PATH  Path of the published AnyResearchApp.mlapp (mlapp/).

arguments
    projectRoot (1,1) string
end

appPath = fullfile(projectRoot, "mlapp", "AnyResearchApp.mlapp");
end
