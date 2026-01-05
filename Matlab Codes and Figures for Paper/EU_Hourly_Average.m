clear all
close all
clc
%% Plot_Hourly_Averages_Normalized.m
% Read country subfolders (2015..2025 CSVs), normalize loads FIRST,
% then compute hour-of-day (0..23) averages across a selected year range,
% and plot one combined figure (one line per country).
%
% File assumptions per country subfolder:
%   - Filenames start with the country name and end with a 4-digit year.
%     e.g., "Norway_ENTSO-E_2015.csv", "France_2019.csv"
%   - Column 1: Timestamp (e.g., 'yyyy-MM-dd HH:mm:ss')
%   - Column 2: Hourly Load (numeric)
%
% Robust to missing values and stray spaces in headers.

%% ---------------------- USER SETTINGS ----------------------
rootDir      = "C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Europe\Eu";
startYear    = 2015;    % inclusive
endYear      = 2025;    % inclusive
timeZone     = 'UTC';   % or 'local' if you prefer
fileGlob     = '%s*%d*.csv';  % pattern: country + year inside file name

% --- Normalization configuration ---
% method: 'max' (divide by max), 'minmax' (scale to [0,1]), 'zscore' (mean=0,std=1)
normalizationMethod = 'minmax';
% scope: 'file' (each CSV normalized by its own stats),
%        'country' (use stats from all years/files for that country)
normalizationScope  = 'country';

% --- Output options ---
saveFigure   = false;   % save PNG in rootDir
pngDPI       = 250;
exportCSV    = true;    % export the normalized hourly averages per country
outCSVName   = "Hourly_Averages_ByCountry_Normalized.csv";

% Axis labels/titles (auto-set based on normalization method if empty)
plotTitle    = "Hourly Average Load from Year 2015-2025";      % leave empty to auto-generate
yLabelText   = "Normalized Load";      % leave empty to auto-generate
% ------------------------------------------------------------

%% --------- Auto-labels based on normalization method ----------
if isempty(plotTitle)
    plotTitle = sprintf('Hourly Average (Normalized) Load by Country (%d–%d)', startYear, endYear);
end
if isempty(yLabelText)
    switch lower(normalizationMethod)
        case 'zscore'
            yLabelText = 'Standardized Load (z-score)';
        case {'max','minmax'}
            yLabelText = 'Normalized Load (unitless)';
        otherwise
            yLabelText = 'Normalized Load';
    end
end

%% --------- Find country subfolders ----------
d = dir(rootDir);
isCountry = [d.isdir] & ~ismember({d.name},{'.','..'});
countryFolders = d(isCountry);
if isempty(countryFolders)
    error('No country subfolders found in: %s', rootDir);
end

%% --------- (Optional) First pass for country-level stats ----------
% If normalizationScope == 'country', we need global stats per country
% across the selected years to normalize all their files consistently.
countryStats = containers.Map('KeyType','char','ValueType','any');

if strcmpi(normalizationScope, 'country')
    for ci = 1:numel(countryFolders)
        country = string(countryFolders(ci).name);
        countryDir = fullfile(countryFolders(ci).folder, countryFolders(ci).name);

        % Initialize stats (min, max, sum, sumsq, count)
        stats = struct('min', inf, 'max', -inf, 'sum', 0.0, 'sumsq', 0.0, 'count', 0);

        for y = startYear:endYear
            files = dir(fullfile(countryDir, sprintf(fileGlob, country, y)));
            for f = 1:numel(files)
                filePath = fullfile(files(f).folder, files(f).name);
                opts = detectImportOptions(filePath, 'Delimiter', ',');
                opts.VariableNames = strtrim(opts.VariableNames);

                if numel(opts.VariableNames) < 2
                    continue
                end
                tsVar   = opts.VariableNames{1};
                loadVar = opts.VariableNames{2};

                opts = setvartype(opts, tsVar,   'string');
                opts = setvartype(opts, loadVar, 'double');
                opts = setvaropts(opts, loadVar, 'TreatAsMissing', {'','NA','NaN','nan'});

                T = readtable(filePath, opts);
                x = double(T.(loadVar));
                good = isfinite(x);
                x = x(good);
                if isempty(x), continue; end

                stats.min   = min(stats.min, min(x));
                stats.max   = max(stats.max, max(x));
                stats.sum   = stats.sum   + sum(x);
                stats.sumsq = stats.sumsq + sum(x.^2);
                stats.count = stats.count + numel(x);
            end
        end

        % Finalize mean/std for z-score
        if stats.count > 0
            stats.mean = stats.sum / stats.count;
            % variance = E[x^2] - (E[x])^2
            v = stats.sumsq / stats.count - stats.mean^2;
            stats.std  = sqrt(max(v, 0));
        else
            stats.mean = 0;
            stats.std  = 0;
        end

        countryStats(char(country)) = stats;
    end
end

%% --------- Second pass: normalize, aggregate by hour-of-day ----------
countryNames = strings(0,1);
profiles     = [];  % 24 x Ncountries normalized hourly averages

for ci = 1:numel(countryFolders)
    country = string(countryFolders(ci).name);
    countryDir = fullfile(countryFolders(ci).folder, countryFolders(ci).name);

    sumByHour   = zeros(24,1);
    countByHour = zeros(24,1);

    for y = startYear:endYear
        files = dir(fullfile(countryDir, sprintf(fileGlob, country, y)));
        if isempty(files), continue; end

        for f = 1:numel(files)
            filePath = fullfile(files(f).folder, files(f).name);
            fprintf('Reading %s\n', filePath);

            opts = detectImportOptions(filePath, 'Delimiter', ',');
            opts.VariableNames = strtrim(opts.VariableNames);

            if numel(opts.VariableNames) < 2
                warning('File %s has fewer than 2 columns. Skipping.', filePath);
                continue
            end
            tsVar   = opts.VariableNames{1};
            loadVar = opts.VariableNames{2};

            opts = setvartype(opts, tsVar,   'string');
            opts = setvartype(opts, loadVar, 'double');
            opts = setvaropts(opts, loadVar, 'TreatAsMissing', {'','NA','NaN','nan'});

            T = readtable(filePath, opts);
            dtStr = strtrim(string(T.(tsVar)));
            % Parse timestamp (try strict format first)
            try
                dt = datetime(dtStr, 'InputFormat','yyyy-MM-dd HH:mm:ss', 'TimeZone', timeZone);
            catch
                dt = datetime(dtStr, 'TimeZone', timeZone);  % auto-infer format if needed
            end

            x = double(T.(loadVar));
            good = isfinite(x) & ~isnat(dt);
            dt = dt(good);  x = x(good);
            if isempty(x), continue; end

            % --- Determine stats for normalization ---
            switch lower(normalizationScope)
                case 'country'
                    stats = countryStats(char(country));
                case 'file'
                    stats = struct();
                    stats.min  = min(x);
                    stats.max  = max(x);
                    stats.mean = mean(x);
                    stats.std  = std(x, 0);  % population/std default
                otherwise
                    error('Unknown normalizationScope: %s', normalizationScope);
            end

            % --- Apply normalization BEFORE averaging by hour ---
            xNorm = applyNormalization(x, normalizationMethod, stats);

            % --- Accumulate hour-of-day sums/counts ---
            h = hour(dt);  % 0..23
            for k = 0:23
                idx = (h == k) & isfinite(xNorm);
                if any(idx)
                    sumByHour(k+1)   = sumByHour(k+1)   + sum(xNorm(idx));
                    countByHour(k+1) = countByHour(k+1) + nnz(idx);
                end
            end
        end
    end

    if all(countByHour == 0)
        fprintf('No data for %s in [%d–%d]. Skipping.\n', country, startYear, endYear);
        continue
    end

    meanProfile = sumByHour ./ max(countByHour, 1);  % normalized hourly average (0..23)
    countryNames(end+1,1) = country;
    profiles = [profiles, meanProfile]; %#ok<AGROW>
end

%% --------- Plot combined figure (one line per country) ----------
if isempty(profiles)
    error('No data found for any country in [%d–%d]. Check folder structure and file names.', startYear, endYear);
end

figure('Color','w');
plot(0:23, profiles, 'LineWidth', 1.6);
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12, 'TickLabelInterpreter', 'latex')
xlabel('Hour of Day', 'Interpreter', 'latex');
ylabel(yLabelText, 'Interpreter', 'latex');
title(plotTitle, 'FontSize', 12, 'Interpreter', 'latex');
legend(cellstr(countryNames), 'Location', 'eastoutside');
set(gca, 'FontSize', 11);
xlim([0 23]); xticks(0:23); xtickangle(0);
grid on; box on;


% Optional save
if saveFigure
    outPng = fullfile(rootDir, sprintf('Hourly_Avg_ByCountry_Normalized_%d_%d.png', startYear, endYear));
    exportgraphics(gcf, outPng, 'Resolution', pngDPI);
    fprintf('Saved figure: %s\n', outPng);
end

% Optional export CSV (normalized hourly averages per country)
if exportCSV
    H = (0:23).';
    tbl = table(); tbl.Hour = H;
    for i = 1:numel(countryNames)
        cname = matlab.lang.makeValidName(countryNames(i));
        tbl.(cname) = profiles(:, i);
    end
    outCsv = fullfile(rootDir, outCSVName);
    writetable(tbl, outCsv);
    fprintf('Saved hourly averages CSV: %s\n', outCsv);
end

%% ---------------------- Helper Function ----------------------
function xn = applyNormalization(x, method, stats)
% Normalize vector x based on the chosen method and provided stats.
% stats fields used:
%   - max, min (for 'max'/'minmax'); mean, std (for 'zscore')

    switch lower(method)
        case 'max'
            M = stats.max;
            if ~isfinite(M) || M == 0
                xn = zeros(size(x));
            else
                xn = x ./ M;
            end

        case 'minmax'
            m = stats.min; M = stats.max;
            denom = M - m;
            if ~isfinite(denom) || denom <= 0
                xn = zeros(size(x));
            else
                xn = (x - m) ./ denom;
            end

        case 'zscore'
            mu = stats.mean; sigma = stats.std;
            if ~isfinite(sigma) || sigma == 0
                xn = zeros(size(x));
            else
                xn = (x - mu) ./ sigma;
            end

        otherwise
            error('Unknown normalizationMethod: %s', method);
    end
end
