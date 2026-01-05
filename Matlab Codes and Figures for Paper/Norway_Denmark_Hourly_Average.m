clear all
close all
clc



%% Plot_Hourly_Averages_AllCountries.m
% Reads country subfolders, aggregates hourly loads (Timestamp + Load),
% computes hour-of-day averages across a chosen year range, and plots one
% combined figure (one line per country).
%
% Assumptions:
%  - Root folder contains subfolders named exactly as country names.
%  - CSV file names start with the country name and contain the 4-digit year,
%    e.g., "Norway_ENTSO-E_2015.csv", "France_2019.csv", etc.
%  - CSV format: Column 1 = Timestamp (e.g., "yyyy-MM-dd HH:mm:ss"),
%                Column 2 = Hourly Load (numeric; MW).
%  - Years available: 2015..2025 (you can set your own range).

%% ---------------------- USER SETTINGS ----------------------
rootDir      = "C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Europe\Eu";
startYear    = 2015;   % inclusive
endYear      = 2025;   % inclusive
timeZone     = 'UTC';  % or 'local' if you prefer; affects DST handling only for timestamps
saveFigure   = false;  % set true to save the figure as PNG in rootDir
pngDPI       = 250;
exportCSV    = true;   % set true to export per-country hourly averages to CSV
outCSVName   = "Hourly_Averages_ByCountry.csv";
figureTitle  = sprintf('Hourly Average Load by Country (%d–%d)', startYear, endYear);
yLabelText   = 'Load (MW)';
% ------------------------------------------------------------

% Find country subfolders
d = dir(rootDir);
isCountry = [d.isdir] & ~ismember({d.name},{'.','..'});
countryFolders = d(isCountry);

if isempty(countryFolders)
    error('No country subfolders found in: %s', rootDir);
end

% Prepare storage for plotting and export
countryNames = strings(0,1);
profiles     = [];      % 24 x Ncountries matrix (hour-of-day mean)

for ci = 1:numel(countryFolders)
    country = string(countryFolders(ci).name);
    countryDir = fullfile(countryFolders(ci).folder, countryFolders(ci).name);

    % Accumulators for hour-of-day across multiple years/files
    sumByHour   = zeros(24,1);
    countByHour = zeros(24,1);

    % Loop over years in requested range
    for y = startYear:endYear
        % Pattern: file name starts with country and contains year
        files = dir(fullfile(countryDir, sprintf('%s*%d*.csv', country, y)));
        if isempty(files)
            % No file for this year in this country; skip
            continue
        end

        % If multiple matches, read all of them
        for f = 1:numel(files)
            filePath = fullfile(files(f).folder, files(f).name);
            fprintf('Reading %s\n', filePath);

            % Detect options and read robustly
            opts = detectImportOptions(filePath, 'Delimiter', ',');
            % Keep original variable names, then trim spaces
            opts.VariableNames = strtrim(opts.VariableNames);

            % Force first column as string (Timestamp), second as double (Load)
            if numel(opts.VariableNames) < 2
                warning('File %s has fewer than 2 columns. Skipping.', filePath);
                continue
            end
            tsVar   = opts.VariableNames{1};
            loadVar = opts.VariableNames{2};

            opts = setvartype(opts, tsVar, 'string');
            opts = setvartype(opts, loadVar, 'double');
            opts = setvaropts(opts, loadVar, 'TreatAsMissing', {'', 'NA', 'NaN', 'nan'});

            % Read
            T = readtable(filePath, opts);

            % Parse timestamp (trim then datetime)
            dtStr = strtrim(string(T.(tsVar)));
            % Try strict format, then fallback
            try
                dt = datetime(dtStr, 'InputFormat','yyyy-MM-dd HH:mm:ss', 'TimeZone', timeZone);
            catch
                dt = datetime(dtStr, 'TimeZone', timeZone);  % let MATLAB infer format
            end

            % Coerce load to double and clean
            x = double(T.(loadVar));
            good = isfinite(x) & ~isnat(dt);
            dt = dt(good);  x = x(good);

            if isempty(x)
                continue
            end

            % Hour-of-day index (0..23) -> MATLAB uses 0..23 from hour(dt)
            h = hour(dt);  % returns 0..23
            % Accumulate sums and counts per hour
            for k = 0:23
                idx = (h == k);
                if any(idx)
                    sumByHour(k+1)   = sumByHour(k+1)   + sum(x(idx));
                    countByHour(k+1) = countByHour(k+1) + nnz(idx);
                end
            end
        end
    end

    % Compute mean profile for this country (24x1)
    meanProfile = sumByHour ./ max(countByHour,1);  % avoid divide-by-zero
    if all(countByHour == 0)
        % No data for this country in the requested range; skip adding
        fprintf('No data for %s in [%d–%d]. Skipping.\n', country, startYear, endYear);
        continue
    end

    % Append to storage
    countryNames(end+1,1) = country;
    profiles = [profiles, meanProfile]; %#ok<AGROW>
end

% Plot combined figure (one line per country)
if isempty(profiles)
    error('No data found for any country in [%d–%d]. Check folder structure and file names.', startYear, endYear);
end

figure('Color','w');
plot(0:23, profiles, 'LineWidth', 1.6); grid on; box on;
xlabel('Hour of Day (0–23)', 'FontSize', 12);
ylabel(yLabelText, 'FontSize', 12);
title(figureTitle, 'FontSize', 14, 'Interpreter', 'none');
legend(cellstr(countryNames), 'Location', 'eastoutside');
set(gca, 'FontSize', 11);
xlim([0 23]); xticks(0:23); xtickangle(0);

% Optional save
if saveFigure
    outPng = fullfile(rootDir, sprintf('Hourly_Avg_ByCountry_%d_%d.png', startYear, endYear));
    exportgraphics(gcf, outPng, 'Resolution', pngDPI);
    fprintf('Saved figure: %s\n', outPng);
end

% Optional export CSV (hourly averages per country)
if exportCSV
    H = (0:23).';
    tbl = table();
    tbl.Hour = H;
    for i = 1:numel(countryNames)
        tbl.(matlab.lang.makeValidName(countryNames(i))) = profiles(:, i);
    end
    outCsv = fullfile(rootDir, outCSVName);
    writetable(tbl, outCsv);
    fprintf('Saved hourly averages CSV: %s\n', outCsv);
end

%% ---------------------- Notes / Tips ----------------------
% 1) If your timestamps use a different format, update the 'InputFormat'
%    in the datetime(...) call. Examples:
%    - 'dd/MM/yyyy HH:mm'   (European day-first)
%    - 'MM/dd/yyyy HH:mm:ss' (US month-first)
%
% 2) If some files contain header rows like 'Timestamp,Norway', the script
%    uses detectImportOptions + setvartype to read column 1 as text and
%    column 2 as double—non-numeric tokens become NaN and are ignored.
%
% 3) DST gaps/repeats (if timeZone='local') are naturally handled when
%    aggregating by hour-of-day; counts per hour may differ slightly.
%
% 4) To limit the plot to a few specific countries, replace the auto-
%    detection with a manual list:
%        countryFolders = dir(fullfile(rootDir, 'Norway'));
%        countryFolders(end+1) = dir(fullfile(rootDir, 'Sweden'));
%    etc.
%
% 5) Accessibility: the script exports a CSV of the plotted data and uses
%    clear labels/legend. If you need alt-text or quantiles per country,
%    I can add an additional export block with min/Q1/median/Q3/max.
