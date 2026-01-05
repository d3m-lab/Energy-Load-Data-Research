clear all
close all
clc


% MATLAB script to read Excel data and plot for a given time range with markers every 8 hours
clear; clc;

% ---- USER INPUT ----
filename = 'Day_Ahead_Comparison.xlsx';  % 'Hour_Ahead_Comparison.xlsx' or 'Day_Ahead_Comparison.xlsx'
startDate = datetime(2025,01,01);         % Change to your start date
endDate   = startDate + days(7);          % Plot for 2 days (change as needed)

% ---- READ DATA ----
data = readtable(filename);

% Convert timestamp to datetime
if isnumeric(data.timestamp)
    data.timestamp = datetime(data.timestamp, 'ConvertFrom', 'excel');
else
    data.timestamp = datetime(data.timestamp, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
end

% ---- FILTER DATA FOR TIME RANGE ----
idx = (data.timestamp >= startDate) & (data.timestamp <= endDate);
filteredData = data(idx, :);

% ---- Define marker positions every 8 hours ----
markerTimes = startDate:hours(12):endDate;

% Find indices closest to marker times
markerIdx = arrayfun(@(t) find(abs(filteredData.timestamp - t) == min(abs(filteredData.timestamp - t)), 1), markerTimes);

% ---- PLOT ----
figure;
h1 = plot(filteredData.timestamp, filteredData.y_true, '-ok', 'LineWidth', 1, ...
    'MarkerIndices', markerIdx); hold on;
h2 = plot(filteredData.timestamp, filteredData.y_pred_BiLSTM, '-r*', 'LineWidth', 1, ...
    'MarkerIndices', markerIdx);
h3 = plot(filteredData.timestamp, filteredData.y_pred_GRU, '-bs', 'LineWidth', 1, ...
    'MarkerIndices', markerIdx);
h4 = plot(filteredData.timestamp, filteredData.y_pred_LSTM, '-gd', 'LineWidth', 1, ...
    'MarkerIndices', markerIdx);
h5 = plot(filteredData.timestamp, filteredData.y_pred_RNN, '-m^', 'LineWidth', 1, ...
    'MarkerIndices', markerIdx);
h6 = plot(filteredData.timestamp, filteredData.y_pred_XGBoost, '-cp', 'LineWidth', 1, ...
    'MarkerIndices', markerIdx);

% ---- FORMAT ----
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12, 'TickLabelInterpreter', 'latex')
xlabel('Time', 'Interpreter','latex');
ylabel('Load [MW]', 'Interpreter','latex');
title(sprintf('Load and Predictions (%s to %s)', datestr(startDate), datestr(endDate)), 'Interpreter','latex');
legend({'Actual','BiLSTM','GRU','LSTM','RNN','XGBoost','Market Interval'}, ...
    'Location', 'best', 'NumColumns', 3);
grid on;
datetick('x','keeplimits');


% % Format X-axis ticks in ISO format
% ax = gca;
% ax.XTickLabel = cellstr(datestr(ax.XTick, 'yyyy-mm-ddTHH:MM'));

