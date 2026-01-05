clear all
close all
clc

% Define folder path
folderPath = 'C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\Canada\Ontario';


% % Define folder path
% folderPath = 'C:\Your\Folder\Path'; % <-- Change this to your folder path

% Define years
startYear = 2006;
endYear = 2024;

% Initialize arrays
totalLoadPerYear = zeros(endYear - startYear + 1, 1);
years = startYear:endYear;

for i = 1:length(years)
    year = years(i);
    fileName = sprintf('CANADA_IESO_%d.csv', year);
    filePath = fullfile(folderPath, fileName);
    
    % Check if file exists
    if ~isfile(filePath)
        warning('File %s not found. Skipping...', fileName);
        continue;
    end
    
    % % Read CSV file
    % data = readmatrix(filePath);
    % 
    % % Replace NaN values with zero
    % data(isnan(data)) = 0;
    % 
    % % Sum across all zone columns (excluding first column: timestamps)
    % yearlyLoad = sum(sum(data(:, 2:end)));
    % 
    % % Store total yearly load
    % totalLoadPerYear(i) = yearlyLoad;

    % Read file
    dataTable = readtable(filePath);
    
    % Extract timestamp and total load (second column)
    timestamps = datetime(dataTable.Timestamp, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
    totalLoad = dataTable{:, 2};  % Ontario Demand

    % Store total yearly load
    yearlyLoad = sum(totalLoad);
    totalLoadPerYear(i) = yearlyLoad;
end

% Plot total yearly load
figure;
plot(years, totalLoadPerYear, '-o', 'LineWidth', 2, 'MarkerSize', 6);
xlabel('Year');
ylabel('Total Yearly Load');
title('Total Yearly Load (2001-2024)');
grid on;

% Display results
disp('Yearly Total Load:');
disp(table(years', totalLoadPerYear, 'VariableNames', {'Year', 'TotalLoad'}));



% Calculate yearly growth percentage
growthPercent = zeros(length(years)-1, 1);
for i = 2:length(totalLoadPerYear)
    if totalLoadPerYear(i-1) > 0
        growthPercent(i-1) = ((totalLoadPerYear(i) - totalLoadPerYear(i-1)) / totalLoadPerYear(i-1)) * 100;
    else
        growthPercent(i-1) = NaN; % Handle division by zero
    end
end



disp('Yearly Growth Percentage:');
disp(table(years(2:end)', growthPercent, 'VariableNames', {'Year', 'GrowthPercent'}));

% Plot total yearly load
x = years;
x(1) = [];
figure;
plot(x, growthPercent, '-o', 'LineWidth', 2, 'MarkerSize', 6);
xlabel('Year');
ylabel('Total Yearly Load');
title('Growth Percentage (2006-2024)');
grid on;

