clear all
close all
clc


% Load the data
data = readtable('data_points_summary_df_country.csv');

% Sort data by Total_Data_Points
[sorted_values, sort_idx] = sort(data.Total_Data_Points);
sorted_countries = data.Country(sort_idx);

% Create the horizontal bar plot
figure;
barh(sorted_values, 'FaceColor', [0.3 0.7 0.9]);
set(gca,'FontName','Times New Roman','FontSize',13,'TickLabelInterpreter','latex')
set(gca, 'YTick', 1:length(sorted_countries), 'YTickLabel', sorted_countries);
set(gca, 'XScale', 'log'); % Logarithmic scale for x-axis
xlim([1e2 1e8])
xlabel('Total Data Points (Log Scale)','Interpreter','latex');
ylabel('Country','Interpreter','latex');
title('Total Price Data Points by Country', 'Interpreter','latex');
grid on;
plotedit('on')  