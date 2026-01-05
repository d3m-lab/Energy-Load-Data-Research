clear; clc; close all;

%% ------------------------------------------------------
% 1. Set the data directory (YOUR DIRECTORY)
% ------------------------------------------------------
dataFolder = "C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Matlab Code and Figures";

years = 2006:2024;   % Adjust as needed

allZoneNames = [];   % cell array
allZoneLoads = [];   % numeric array

%% ------------------------------------------------------
% 2. Load all files safely
% ------------------------------------------------------
for y = years
    fileName = sprintf("Australia_AEMO_%d.csv", y);
    filePath = fullfile(dataFolder, fileName);

    % Check if file exists
    if ~isfile(filePath)
        fprintf("WARNING: File not found → %s\n", filePath);
        continue;
    end

    % Read file
    T = readtable(filePath);

    % Convert Load to numeric safely
    if iscell(T.Load)
        T.Load = str2double(T.Load);
    end
    T.Load = double(T.Load);

    % Remove NaN values
    validIdx = ~isnan(T.Load);
    T = T(validIdx, :);

    % Collect values
    allZoneNames = [allZoneNames; T.Zone];
    allZoneLoads = [allZoneLoads; T.Load];
end

%% ------------------------------------------------------
% 3. Convert Zone → categorical
% ------------------------------------------------------
allZoneNames = categorical(allZoneNames);

%% ------------------------------------------------------
% 4. Create violin plot (SAFE CALL)
% ------------------------------------------------------
figure;
violinplot(allZoneLoads);

xlabel("AEMO Region");
ylabel("Load (MW)");
title("AEMO Load Distribution by Region (2006–2024)");

grid on;
