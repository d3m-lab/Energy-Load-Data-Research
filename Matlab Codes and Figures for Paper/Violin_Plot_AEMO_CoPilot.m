clear all
close all
clc
%% Violin_Plot_AEMO_SingleFigure.m
% Create ONE violin plot for a selected range of years, showing all 5 zones.
% Tested on MATLAB R2024a/R2024b (built-in violinplot).
%
% The script:
%  - Scans your directory for files whose names contain each year.
%  - Reads the five zone columns, coercing them to double.
%  - Assembles all data into a single figure with one violin per Zone–Year.
%  - Handles missing/NA values (treated as NaN and ignored in plotting).

%% ------------------ USER SETTINGS ------------------
baseDir      = "C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Australia";
startYear    = 2010;   % <-- change start year
endYear      = 2024;   % <-- change end year
filePattern  = "*%d*.csv";     % files that contain the year number
expectedZonesPrimary   = {'NSW1','QLD1','SA1','TAS1','VIC1'}; % common AEMO headers
expectedZonesSecondary = {'NSW','QLD','SA','TAS','VIC'};      % fallback header names
savePng      = false;  % set true to export PNG
pngDPI       = 200;    % PNG resolution
yLabelText   = 'Load (MW)';    % Y-axis label
plotTitle    = 'Australia Hourly Load Distribution – Violin Plot';  % Figure title
%% ---------------------------------------------------

% Storage for single combined figure
allValues = [];           % numeric vector of all values
allGroups = strings(0,1); % matching labels "Zone (Year)"

% Loop through the requested year range
for y = startYear:endYear
    % Find CSV(s) matching this year
    files = dir(fullfile(baseDir, sprintf(filePattern, y)));
    if isempty(files)
        warning('No CSV found for year %d in %s. Skipping.', y, baseDir);
        continue
    end

    % If multiple matches exist, read & combine them for the year
    yearValues = [];  % per year accumulation
    yearGroups = strings(0,1);

    for f = 1:numel(files)
        filePath = fullfile(files(f).folder, files(f).name);
        fprintf('Reading: %s\n', filePath);

        % ---- Detect import options and coerce desired columns to double ----
        opts = detectImportOptions(filePath, 'Delimiter', ',');
        % Trim header names to avoid leading/trailing spaces
        opts.VariableNames = strtrim(opts.VariableNames);

        % Choose zone columns: prefer primary set, else secondary set, else fallback numeric
        zoneCols = expectedZonesPrimary(ismember(expectedZonesPrimary, opts.VariableNames));
        if numel(zoneCols) ~= 5
            cand = expectedZonesSecondary(ismember(expectedZonesSecondary, opts.VariableNames));
            if numel(cand) == 5
                zoneCols = cand;
            end
        end
        if numel(zoneCols) ~= 5
            % Fallback: take first five NON-timestamp columns and coerce to double
            tsCol = '';
            if any(strcmpi(opts.VariableNames, 'Timestamp'))
                tsCol = opts.VariableNames{strcmpi(opts.VariableNames, 'Timestamp')};
                opts = setvartype(opts, tsCol, 'string'); % keep as text; we don't need it to plot
            end
            cand = setdiff(opts.VariableNames, tsCol, 'stable');
            if numel(cand) < 5
                warning('File %s: fewer than 5 usable columns. Skipping this file.', filePath);
                continue
            end
            zoneCols = cand(1:5);
            warning('File %s: using fallback zone columns: %s', filePath, strjoin(zoneCols, ', '));
        end

        % Force zone columns to double and treat missing tokens as NaN
        for k = 1:numel(zoneCols)
            opts = setvartype(opts, zoneCols{k}, 'double');
            opts = setvaropts(opts, zoneCols{k}, 'TreatAsMissing', {'', 'NA', 'NaN', 'nan'});
        end

        % Read table
        T = readtable(filePath, opts);
        T.Properties.VariableNames = strtrim(T.Properties.VariableNames); % clean again

        % Build numeric matrix Z (rows x zones), dropping rows that are all-NaN
        Z = table2array(T(:, zoneCols));
        Z = double(Z);
        Z(all(~isfinite(Z),2), :) = [];  % remove rows where all five zones are NaN

        % Append to year accumulation (values + labels like "NSW1 (2010)")
        zoneNames = zoneCols; % labels to use for this file
        for zc = 1:size(Z, 2)
            zi = Z(:, zc);
            good = isfinite(zi);
            yearValues = [yearValues; zi(good)]; %#ok<AGROW>
            yearGroups = [yearGroups; repmat(string(zoneNames{zc}) + " (" + string(y) + ")", nnz(good), 1)]; %#ok<AGROW>
        end
    end

    % If we gathered any data for the year, append to global arrays
    if ~isempty(yearValues)
        allValues = [allValues; yearValues]; %#ok<AGROW>
        allGroups = [allGroups; yearGroups]; %#ok<AGROW>
    end
end

% ------------------ Make the single combined violin plot ------------------
if isempty(allValues)
    error('No data collected for the specified years [%d..%d]. Check file names and folder.', startYear, endYear);
end

figure('Color','w');
% Pass numeric values and categorical group labels: one violin per group
violinplot(allValues, categorical(allGroups));
grid on; box on;
title(sprintf('%s (%d–%d)', plotTitle, startYear, endYear), 'FontSize', 14, 'Interpreter','none');
ylabel(yLabelText, 'FontSize', 12);
set(gca, 'FontSize', 11);
xtickangle(45);

% Optional save
if savePng
    outName = fullfile(baseDir, sprintf('violin_Australia_%d_%d.png', startYear, endYear));
    exportgraphics(gcf, outName, 'Resolution', pngDPI);
    fprintf('Saved: %s\n', outName);
end
