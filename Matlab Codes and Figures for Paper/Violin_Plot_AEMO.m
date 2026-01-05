clear all
close all
clc


%% Violin_Plot_AEMO.m
% Robust violin plots for AEMO Australia CSVs (five zones)
% Tested in MATLAB R2024a/R2024b
%
% This script:
%  - Finds year-specific CSVs in your folder.
%  - Forces zone columns to numeric (double) via detectImportOptions.
%  - Optionally resamples half-hourly data to hourly mean.
%  - Plots either one figure per year or one combined figure.
%  - Prints diagnostics if input types are not numeric.

%% ------------------ USER SETTINGS ------------------
baseDir = "C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Australia";
% yearsToPlot = [2006 2010 2015 2020 2024];   % adjust as needed
yearsToPlot = [2022];   % adjust as needed
filePattern = "*%d*.csv";                   % pattern to find files by year
expectedZones = {'NSW1','QLD1','SA1','TAS1','VIC1'};
resampleToHourly = false;                   % set true to average to hourly
makeSeparateFigures = true;                 % true: one figure per year
savePng = false;                            % set true to save figures
pngDPI = 200;                               % PNG resolution
yLabelText = 'Load [MW]';
%% ---------------------------------------------------

% Combined figure storage
allValues = [];           % numeric vector
allGroups = strings(0,1); % labels "Zone (Year)"

for y = yearsToPlot
    % --- Locate file ---
    files = dir(fullfile(baseDir, sprintf(filePattern, y)));
    if isempty(files)
        warning('No CSV found for year %d in %s. Skipping.', y, baseDir);
        continue
    end
    filePath = fullfile(files(1).folder, files(1).name);
    fprintf('\nReading: %s\n', filePath);

    % --- Detect import options and force numeric types on zones ---
    opts = detectImportOptions(filePath, 'Delimiter', ',');
    % Preserve original header names, then trim stray spaces
    opts.VariableNames = strtrim(opts.VariableNames);

    % Prefer a column named 'Timestamp' if present
    tsCol = '';
    if any(strcmpi(opts.VariableNames, 'Timestamp'))
        tsCol = opts.VariableNames{strcmpi(opts.VariableNames, 'Timestamp')};
        % Set timestamp as text so we can parse manually and handle spaces
        idxTS = strcmp(opts.VariableNames, tsCol);
        opts = setvartype(opts, tsCol, 'string');
    end

    % Ensure all expected zones exist; otherwise fallback to first numeric columns
    zoneCols = expectedZones(ismember(expectedZones, opts.VariableNames));
    if numel(zoneCols) ~= 5
        % Fallback: choose first 5 non-timestamp columns; we will coerce to double
        cand = setdiff(opts.VariableNames, tsCol, 'stable');
        zoneCols = cand(1:min(5, numel(cand)));
        warning('Year %d: Using fallback zone columns: %s', y, strjoin(zoneCols, ', '));
    end

    % Force chosen zone columns to double
    for k = 1:numel(zoneCols)
        opts = setvartype(opts, zoneCols{k}, 'double');
        % Treat common empties as NaN
        opts = setvaropts(opts, zoneCols{k}, 'TreatAsMissing', {'', 'NA', 'NaN', 'nan'});
    end

    % Read table with these options
    T = readtable(filePath, opts);
    T.Properties.VariableNames = strtrim(T.Properties.VariableNames); % keep clean

    % --- Build numeric matrix Z (guaranteed double) ---
    Z = table2array(T(:, zoneCols));
    Z = double(Z); % paranoia: force to double even if already numeric
    zoneNames = zoneCols;

    % --- Optional hourly resampling (requires timestamp) ---
    if ~isempty(tsCol) && resampleToHourly
        dtStr = string(T.(tsCol));
        dtStr = strtrim(dtStr);  % remove leading spaces
        % Try strict format first, then fallback
        try
            dt = datetime(dtStr, 'InputFormat','yyyy-MM-dd HH:mm:ss', 'TimeZone','local');
        catch
            dt = datetime(dtStr, 'TimeZone','local');
        end

        % Create timetable with zone variables
        TT = timetable(dt, Z);
        TT.Properties.VariableNames = zoneCols;

        % Hourly mean
        TTh = retime(TT, 'hourly', 'mean');

        % Extract back to double matrix
        Z = TTh{:, :};
        Z = double(Z);
        zoneNames = TTh.Properties.VariableNames;
    end

    % --- Drop rows where all zones are NaN ---
    allNaNRows = all(~isfinite(Z), 2);
    if any(allNaNRows)
        Z(allNaNRows, :) = [];
    end
    % 

    % --- Plot per-year figure ---
        violinplot(Z);  % Z is guaranteed double
        grid on; box on;
        title('Australia Load Distribution in 2022', 'Interpreter','latex')
        ylabel(yLabelText, 'FontSize', 12, 'Interpreter','latex');
        xlabel('Zone', 'FontSize', 12, 'Interpreter','latex');
        set(gca, 'FontSize', 11);
        xticklabels({'NSW1','QLD1','SA1','TAS1','VIC1'});
        set(gca,'TickLabelInterpreter','latex');
end

