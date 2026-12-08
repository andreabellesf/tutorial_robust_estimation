%% Gloabl figure setting
% Set the default plotting options

% LaTeX interpreter
set(groot,'DefaultTextInterpreter','latex');
set(groot,'DefaultAxesTickLabelInterpreter','latex');
set(groot,'DefaultLegendInterpreter','latex');
set(groot,'DefaultColorbarTickLabelInterpreter','latex');

% Font sizes
set(groot,'DefaultAxesFontSize',15);
set(groot,'DefaultTextFontSize',15);
set(groot,'DefaultLegendFontSize',15);
set(groot,'DefaultColorbarFontSize',15);

% Keep titles and axis labels at the same font size
set(groot,'DefaultAxesTitleFontSizeMultiplier',1);
set(groot,'DefaultAxesLabelFontSizeMultiplier',1);

% Font weight
set(groot,'DefaultAxesFontWeight','normal');
set(groot,'DefaultAxesTitleFontWeight','normal');
set(groot,'DefaultTextFontWeight','normal');

% Line and marker properties
set(groot,'DefaultLineLineWidth',3);
set(groot,'DefaultLineMarkerSize',6);
set(groot,'DefaultAxesLineWidth',1);
Markers = {'s','o','<','x','v','d','^','s','>','<'};
Lines = {'-','--',':','-.','-','--',':','-.'};

% Figure size and background
set(groot,'DefaultFigureUnits','pixels');
set(groot,'DefaultFigurePosition',[100 100 1200 800]);
set(groot,'DefaultFigureColor','w');

% Legend properties
set(groot,'DefaultLegendBox','on');
set(groot,'DefaultLegendLocation','best');

set(groot,'DefaultAxesFontUnits','points');
set(groot,'DefaultTextFontUnits','points');