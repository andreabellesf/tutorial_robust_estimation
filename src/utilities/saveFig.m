function saveFig(f, varargin)
%--------------------------------------------------------------------------
% saveFig:              Saves figure.
%
%   Inputs:
%       f               - Figure handle
%
% Name-value options:
%   'filepath'          - File parth to save the figure        
%   'filename'          - File name to save the figure
%   'printPlotProgress' - true or false
%   'keepFiguresOpen'   - true or false
%   'exportPDF'         - true or false
%   'saveSVG'           - true or false
%   'BackgroundColor'   - 'none' if background transparent
%
%--------------------------------------------------------------------------

    parser = inputParser;
    parser.FunctionName = mfilename;
    myFolder = fileparts(which(mfilename));
    addParameter(parser, 'filepath', myFolder);
    addParameter(parser, 'filename', 'Figure_1');
    addParameter(parser, 'printPlotProgress', true, @(x) islogical(x));
    addParameter(parser, 'keepFiguresOpen', true, @(x) islogical(x));
    addParameter(parser, 'exportPDF', true, @(x) islogical(x));
    addParameter(parser, 'saveSVG', true, @(x) islogical(x));
    parse(parser, varargin{:});
    opts = parser.Results;

    if ~exist(opts.filepath,'dir'), mkdir(opts.filepath); end

    if opts.printPlotProgress
        fprintf('[FIGURE] Exporting %s (keep open: %d)\n',opts.filename,opts.keepFiguresOpen);
    end
    path=fullfile(opts.filepath,opts.filename);
    try
        saveas(f,[path '.fig']);
        if opts.saveSVG,saveas(f,[path '.svg']);end
        if opts.exportPDF,exportgraphics(f,[path '.pdf'],'ContentType','vector','BackgroundColor','none');end
    catch ME
        warning('Figure export issue (%s): %s',opts.filename,ME.message);
        saveas(f,[path '.fig']);
    end
    if ~opts.keepFiguresOpen
        close(f);
    end
end