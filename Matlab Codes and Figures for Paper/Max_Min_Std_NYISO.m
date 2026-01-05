clear all
close all
clc


% Define folder path
folderPath = 'C:\Users\Admin\Dropbox\My Laptop\Md Habib Ullah\Penn State Harrisburg\Research\Research Paper Writings\Data\Load Data\Processed Data\USA\NYISO'; % <-- Change this to your folder path


% Define years
startYear = 2006;
endYear = 2024;

% Initialize arrays
years = startYear:endYear;
yearlyMax = zeros(length(years), 1);
yearlyMin = zeros(length(years), 1);
yearlyAvg = zeros(length(years), 1);
yearlyStd = zeros(length(years), 1);

for i = 1:length(years)
    year = years(i);
    fileName = sprintf('USA_NYISO_%d.csv', year);
    filePath = fullfile(folderPath, fileName);
    
    % Check if file exists
    if ~isfile(filePath)
        warning('File %s not found. Skipping...', fileName);
        continue;
    end
    
    % Read CSV file as table
    dataTable = readtable(filePath);
    
    % Remove timestamp column (first column)
    data = dataTable{:, 2:end};  % Convert remaining columns to numeric matrix
    
    % Remove rows with any NaN values
    data(any(isnan(data), 2), :) = [];
    
    % Compute total load for each timestamp
    totalLoad = sum(data, 2);
    
    % Remove rows where total load = 0
    totalLoad(totalLoad == 0) = [];
    
    % Skip if no valid data remains
    if isempty(totalLoad)
        warning('No valid data for year %d after filtering. Skipping...', year);
        continue;
    end
    
    % Compute yearly statistics
    yearlyMax(i) = max(totalLoad);
    yearlyMin(i) = min(totalLoad);
    yearlyAvg(i) = mean(totalLoad);
    yearlyStd(i) = std(totalLoad);
end

% Display results in a table
disp('Yearly Load Statistics (Zero Rows Removed):');
disp(table(years', yearlyMax, yearlyMin, yearlyStd, ...
    'VariableNames', {'Year', 'MaxLoad', 'MinLoad', 'StdDeviation'}));

% Plot the statistics
figure;
plot(years, yearlyMax, '-o', 'LineWidth', 1); hold on;
plot(years, yearlyMin, '-s', 'LineWidth', 1);
plot(years, yearlyAvg, '-*', 'LineWidth', 1);
plot(years, yearlyStd, '-^', 'LineWidth', 1);
set(gca,'FontName','Times New Roman','FontSize',12 ,'TickLabelInterpreter','latex')
xlabel('Year', 'Interpreter','latex');
ylabel('Load [MW]', 'Interpreter','latex');
title('Yearly Statistics', 'Interpreter','latex');
legend('Maximum', 'Minmum', 'Average', 'Standard Deviation', 'Interpreter','latex');
grid on;
box on;
