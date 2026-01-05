clear all
close all
clc

% Folder path
folderPath = 'C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Canada\Ontario';

% Define years
startYear = 2006;
endYear = 2024;

% Seasons and months
seasons = {'Winter', 'Spring', 'Summer', 'Fall'};
seasonMonths = {[12, 1, 2], [3, 4, 5], [6, 7, 8], [9, 10, 11]};

% Initialize storage
seasonalStats = [];

for year = startYear:endYear
    fileName = sprintf('CANADA_IESO_%d.csv', year);
    filePath = fullfile(folderPath, fileName);
    
    if ~isfile(filePath)
        warning('File %s not found. Skipping...', fileName);
        continue;
    end
    
    % Read file
    dataTable = readtable(filePath);
    
    % Extract timestamp and total load (second column)
    timestamps = datetime(dataTable.Timestamp, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
    totalLoad = dataTable{:, 2};  % Ontario Demand
    
    % Remove NaN and zero values
    validRows = ~isnan(totalLoad) & totalLoad > 0;
    timestamps = timestamps(validRows);
    totalLoad = totalLoad(validRows);
    
    % Compute seasonal stats
    for s = 1:length(seasons)
        months = seasonMonths{s};
        seasonMask = ismember(month(timestamps), months);
        seasonLoad = totalLoad(seasonMask);
        
        if ~isempty(seasonLoad)
            seasonalStats = [seasonalStats; {year, seasons{s}, ...
                max(seasonLoad), min(seasonLoad), mean(seasonLoad)}];
        end
    end
end

% Convert to table
seasonalTable = cell2table(seasonalStats, ...
    'VariableNames', {'Year', 'Season', 'MaxLoad', 'MinLoad', 'AvgLoad'});

% Display results
disp('Seasonal Load Statistics:');
disp(seasonalTable);

% Plot seasonal average load per year
figure;
hold on;
for s = 1:length(seasons)
    mask = strcmp(seasonalTable.Season, seasons{s});
    plot(seasonalTable.Year(mask), seasonalTable.AvgLoad(mask), '-o', 'LineWidth', 2);
end
xlabel('Year', 'Interpreter', 'latex');
ylabel('Average Load [MW]', 'Interpreter', 'latex');
title('Seasonal Average Load per Year', 'Interpreter', 'latex');
legend(seasons, 'Interpreter', 'latex');
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12, 'TickLabelInterpreter', 'latex')
grid on;
box on;

