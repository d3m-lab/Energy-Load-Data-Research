clear all
close all
clc

% ---- File Names ----
fileLoad = 'Finland_ENTSO-E_2020_Load.csv';   % Replace with actual file path
filePrice = 'Finland_ENTSO-E_2020_Price.csv'; % Replace with actual file path

% ---- Read Data ----
loadData = readtable(fileLoad);
priceData = readtable(filePrice);

% ---- Select first two columns ----
loadData = loadData(:,1:2);
priceData = priceData(:,1:2);

% ---- Convert timestamps to datetime ----
loadData.Timestamp = datetime(loadData.Timestamp,'InputFormat','yyyy-MM-dd''T''HH:mm:ss');
priceData.Timestamp = datetime(priceData.Timestamp,'InputFormat','yyyy-MM-dd HH:mm:ss');

% ---- Filter only full hours ----
loadData = loadData(minute(loadData.Timestamp)==0 & second(loadData.Timestamp)==0,:);
priceData = priceData(minute(priceData.Timestamp)==0 & second(priceData.Timestamp)==0,:);

% ---- Merge datasets on Timestamp ----
mergedData = innerjoin(loadData, priceData,'Keys','Timestamp');
mergedData.Properties.VariableNames = {'Timestamp','Load','Price'};


% ---- Remove NaN rows ----
mergedData = rmmissing(mergedData);

% ---- Prepare data for regression ----
X = mergedData.Load;
Y = mergedData.Price;

% Fit linear regression
p = polyfit(X,Y,1); % p(1)=slope, p(2)=intercept
Yfit = polyval(p,X);

% Compute R^2 and correlation
SSres = sum((Y - Yfit).^2);
SStot = sum((Y - mean(Y)).^2);
R2 = 1 - SSres/SStot;
corrVal = corr(X,Y);

% ---- Plot ----
figure('Color','w');
scatter(X,Y,'b','filled'); hold on;
plot(X,Yfit,'r','LineWidth',2);
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12, 'TickLabelInterpreter', 'latex')
xlabel('Load [MW]', 'Interpreter','latex');
ylabel('Price [\$/MWh]', 'Interpreter','latex');
title('Load vs Price with Regression Line', 'Interpreter','latex');

% ---- Display regression equation, R^2, and correlation using LaTeX ----
eqnText = sprintf('$y = %.4f\\,x + %.4f$', p(1), p(2));
r2Text = sprintf('$R^2 = %.4f$', R2);
corrText = sprintf('Corelation Coefficient = %.4f', corrVal);

text(min(X)+0.05*(max(X)-min(X)), max(Y)-0.05*(max(Y)-min(Y)), ...
    {eqnText, r2Text, corrText}, 'FontSize',12,'Color','k','BackgroundColor','w', ...
    'Interpreter','latex');

legend('Data Points','Regression Line','Location','best', 'Interpreter','latex');

grid on; box on