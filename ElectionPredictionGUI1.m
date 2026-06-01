function ElectionPredictionGUI()
%% =====================================================================
%  ELECTION RESULT PREDICTION
%  Using Graph Theory & Combinatorics
%  ---------------------------------------------------------------------
%  Professional MATLAB GUI  |  Single .m File  |  Fully Runnable
%  Requires: MATLAB R2016b or later
%  ---------------------------------------------------------------------
%  FEATURES:
%   [1] Voter Graph  – Erdos-Renyi G(n,p): nodes = voters, edges = links
%   [2] Permutation  – P(n) = n!  (total voting arrangements)
%   [3] Combination  – C(n,k) with user-specified k
%   [4] Inference    – score = 0.6 × influence + 0.4 × bias
%   [5] Relationship – degree, density, connectivity analysis
%   [6] Competition  – realistic A vs B with Monte Carlo prediction
%   [7] Accuracy     – win-probability via repeated MC simulation
%   [8] Dashboard    – bar chart, pie chart, stats panel, winner board
%% =====================================================================

rng('shuffle');   % fresh randomness each run

%% ── SHARED SIMULATION STATE (accessible by all nested functions) ────
N             = 0;          % number of voters
adjMat        = [];         % adjacency matrix (N × N)
deg           = [];         % degree vector   (N × 1)
inf_score     = [];         % normalised degree centrality
bias_score    = [];         % voter inherent bias  [0,1]
final_score   = [];         % 0.6*inf + 0.4*bias
votes         = [];         % 1 = Candidate A  |  2 = Candidate B
cntA_s        = 0;          % votes for A
cntB_s        = 0;          % votes for B
mc_prob_s     = [0.5 0.5];  % Monte-Carlo win probabilities
pred_s        = 1;          % predicted winner index
accuracy_s    = 0;          % model accuracy  (%)
nEdges_s      = 0;
avgDeg_s      = 0;
density_s     = 0;
perm_str_s    = '';
comb_str_s    = '';
p_s           = 0.25;
k_s           = 5;
mc_s          = 1000;

%% ── COLOUR PALETTE ──────────────────────────────────────────────────
CLR_BG    = [0.93 0.95 0.97];   % figure background
CLR_PANEL = [0.98 0.99 1.00];   % panel fill
CLR_HDR   = [0.07 0.11 0.27];   % dark navy (header / text)
CLR_A     = [0.85 0.15 0.15];   % Candidate A  → red
CLR_B     = [0.13 0.35 0.83];   % Candidate B  → blue
CLR_EDGE  = [0.71 0.74 0.85];   % graph-edge colour
CLR_RUN   = [0.09 0.52 0.21];   % RUN button  (green)
CLR_RST   = [0.52 0.17 0.13];   % RESET button (dark red)
CLR_FORM  = [0.86 0.91 0.99];   % formula-box fill

%% ════════════════════════════════════════════════════════════════════
%  MAIN FIGURE
%% ════════════════════════════════════════════════════════════════════
fig = figure( ...
    'Name'   , ' Election Result Prediction  |  Graph Theory & Combinatorics', ...
    'NumberTitle', 'off', ...
    'Position'   , [14 16 1380 840], ...
    'Color'      , CLR_BG, ...
    'MenuBar'    , 'none', ...
    'ToolBar'    , 'none', ...
    'Resize'     , 'off');

%% ── TITLE BAR ───────────────────────────────────────────────────────
uicontrol(fig, 'Style','text', ...
    'String','  ELECTION RESULT PREDICTION  —  Graph Theory & Combinatorics  ', ...
    'FontSize',14, 'FontWeight','bold', ...
    'ForegroundColor','white', 'BackgroundColor',CLR_HDR, ...
    'Units','normalized', 'Position',[0 0.953 1 0.047], ...
    'HorizontalAlignment','center');

%% ════════════════════════════════════════════════════════════════════
%  PANEL A  –  INPUT PARAMETERS  (far-left column)
%% ════════════════════════════════════════════════════════════════════
pIN = uipanel(fig, ...
    'Title'         , ' ⚙  INPUT PARAMETERS ', ...
    'TitlePosition' , 'centertop', ...
    'FontSize'      , 11, 'FontWeight','bold', ...
    'ForegroundColor', CLR_HDR, 'BackgroundColor', CLR_PANEL, ...
    'Units','normalized', 'Position',[0.005 0.380 0.176 0.568]);

% ── shorthand constructors ──────────────────────────────────────────
mkL = @(s,y) uicontrol(pIN, 'Style','text', 'String',s, ...
    'FontSize',9.5, 'FontWeight','bold', ...
    'BackgroundColor',CLR_PANEL, 'ForegroundColor',[0.14 0.18 0.35], ...
    'Units','normalized', 'Position',[0.06 y 0.88 0.052], ...
    'HorizontalAlignment','left');

mkE = @(v,y) uicontrol(pIN, 'Style','edit', 'String',v, ...
    'FontSize',10, 'BackgroundColor','white', 'ForegroundColor',CLR_HDR, ...
    'Units','normalized', 'Position',[0.06 y 0.88 0.058]);

% ── input fields ────────────────────────────────────────────────────
mkL('Number of Voters   (n) :', 0.882);   hN  = mkE('30',   0.820);
mkL('Graph Connectivity (p) :', 0.756);   hP  = mkE('0.25', 0.694);
mkL('Combination Input  (k) :', 0.630);   hK  = mkE('5',    0.568);
mkL('Bias Spread  (0 < b < 1):', 0.504);  hBs = mkE('0.55', 0.442);
mkL('Monte Carlo Trials :'     , 0.378);  hMC = mkE('1000', 0.316);

% ── separator ───────────────────────────────────────────────────────
uicontrol(pIN, 'Style','text', 'String','', ...
    'BackgroundColor',[0.60 0.67 0.82], ...
    'Units','normalized', 'Position',[0.04 0.300 0.92 0.004]);

% ── RUN button ───────────────────────────────────────────────────────
uicontrol(pIN, 'Style','pushbutton', 'String','  ▶   RUN SIMULATION  ', ...
    'FontSize',11, 'FontWeight','bold', ...
    'ForegroundColor','white', 'BackgroundColor',CLR_RUN, ...
    'Units','normalized', 'Position',[0.06 0.212 0.88 0.080], ...
    'Callback', @cbRun);

% ── RESET button ─────────────────────────────────────────────────────
uicontrol(pIN, 'Style','pushbutton', 'String','  ↺   RESET  ', ...
    'FontSize',10, 'FontWeight','bold', ...
    'ForegroundColor','white', 'BackgroundColor',CLR_RST, ...
    'Units','normalized', 'Position',[0.06 0.120 0.88 0.076], ...
    'Callback', @cbReset);

% ── formula info box ─────────────────────────────────────────────────
uicontrol(pIN, 'Style','text', ...
    'String', sprintf('Inference Formula\n\nscore = 0.6 × influence\n           + 0.4 × bias\n\nA if score >= 0.5\nB if score  <  0.5'), ...
    'FontSize',8.5, 'BackgroundColor',CLR_FORM, 'ForegroundColor',[0.09 0.18 0.52], ...
    'Units','normalized', 'Position',[0.05 0.008 0.90 0.100], ...
    'HorizontalAlignment','center');

%% ════════════════════════════════════════════════════════════════════
%  PANEL B  –  VOTER INFLUENCE GRAPH  (centre)
%% ════════════════════════════════════════════════════════════════════
pGR = uipanel(fig, ...
    'Title'         , ' ⬡  VOTER INFLUENCE GRAPH ', ...
    'TitlePosition' , 'centertop', ...
    'FontSize'      , 11, 'FontWeight','bold', ...
    'ForegroundColor', CLR_HDR, 'BackgroundColor','white', ...
    'Units','normalized', 'Position',[0.186 0.380 0.475 0.568]);

axG = axes('Parent',pGR, 'Units','normalized', 'Position',[0.03 0.06 0.94 0.87]);
set(axG,'Color','white','XColor','none','YColor','none','Box','off');
title(axG, 'Configure parameters and press  ▶ RUN  to display the voter graph', ...
    'FontSize',9.5, 'Color',[0.52 0.55 0.68]);

%% ════════════════════════════════════════════════════════════════════
%  PANEL C  –  SIMULATION LOG  (right column)
%% ════════════════════════════════════════════════════════════════════
pLG = uipanel(fig, ...
    'Title'         , ' ▤  SIMULATION LOG ', ...
    'TitlePosition' , 'centertop', ...
    'FontSize'      , 11, 'FontWeight','bold', ...
    'ForegroundColor', CLR_HDR, 'BackgroundColor',CLR_PANEL, ...
    'Units','normalized', 'Position',[0.666 0.380 0.329 0.568]);

hLog = uicontrol(pLG, 'Style','listbox', ...
    'FontSize',8.5, 'FontName','Courier New', ...
    'BackgroundColor',[0.97 0.98 1.00], 'ForegroundColor',CLR_HDR, ...
    'Units','normalized', 'Position',[0.02 0.02 0.96 0.96], ...
    'String', {'[INFO]  System initialized.', ...
               '[INFO]  Configure inputs and press  RUN.'});

%% ════════════════════════════════════════════════════════════════════
%  BOTTOM ROW  –  4 result panels
%  FIX: axes and controls are CHILDREN of their own panel (not fig)
%  so panels never obscure the chart content.
%% ════════════════════════════════════════════════════════════════════

%  B1  ─  Bar chart ────────────────────────────────────────────────
pBAR = uipanel(fig, 'Title',' ▐  Vote Count ', ...
    'FontSize',10,'FontWeight','bold', ...
    'ForegroundColor',CLR_HDR,'BackgroundColor','white', ...
    'Units','normalized','Position',[0.005 0.010 0.240 0.362]);
% axes INSIDE pBAR → position is relative to the panel
axBar = axes('Parent',pBAR,'Units','normalized', ...
    'Position',[0.13 0.16 0.82 0.72], ...
    'Color','white','Box','off');

%  B2  ─  Pie chart ───────────────────────────────────────────────
pPIE = uipanel(fig, 'Title',' ◕  Vote Share ', ...
    'FontSize',10,'FontWeight','bold', ...
    'ForegroundColor',CLR_HDR,'BackgroundColor','white', ...
    'Units','normalized','Position',[0.250 0.010 0.234 0.362]);
% axes INSIDE pPIE
axPie = axes('Parent',pPIE,'Units','normalized', ...
    'Position',[0.07 0.07 0.86 0.83]);

%  B3  ─  Analysis statistics ─────────────────────────────────────
pST = uipanel(fig, 'Title',' Σ  Analysis Statistics ', ...
    'FontSize',10,'FontWeight','bold', ...
    'ForegroundColor',CLR_HDR,'BackgroundColor',CLR_PANEL, ...
    'Units','normalized','Position',[0.489 0.010 0.250 0.362]);
% hStat INSIDE pST
hStat = uicontrol(pST, 'Style','text', ...
    'FontSize',8.5, 'FontName','Courier New', ...
    'BackgroundColor',CLR_PANEL, 'ForegroundColor',CLR_HDR, ...
    'Units','normalized', 'Position',[0.04 0.03 0.92 0.93], ...
    'HorizontalAlignment','left', ...
    'String','Run simulation to view statistics.');

%  B4  ─  Prediction dashboard ────────────────────────────────────
pDASH = uipanel(fig, 'Title',' ★  Prediction Dashboard ', ...
    'FontSize',10,'FontWeight','bold', ...
    'ForegroundColor',CLR_HDR,'BackgroundColor',CLR_PANEL, ...
    'Units','normalized','Position',[0.744 0.010 0.251 0.362]);
% hDash INSIDE pDASH
hDash = uicontrol(pDASH, 'Style','text', ...
    'FontSize',9, 'FontWeight','bold', ...
    'BackgroundColor',CLR_PANEL, 'ForegroundColor',CLR_HDR, ...
    'Units','normalized', 'Position',[0.04 0.03 0.92 0.93], ...
    'HorizontalAlignment','center', ...
    'String','Prediction will appear here.');

%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  cbRUN  (main simulation callback)
%% ════════════════════════════════════════════════════════════════════
    function cbRun(~,~)
        try
            %% ── Read & validate parameters ──────────────────────
            N_in  = round(str2double(get(hN,  'String')));
            p_in  = str2double(      get(hP,  'String'));
            k_in  = round(str2double(get(hK,  'String')));
            bs_in = str2double(      get(hBs, 'String'));
            mc_in = round(str2double(get(hMC, 'String')));

            if isnan(N_in)  || N_in  <  5 || N_in  > 150
                error('Voters n must be an integer in [5, 150].');
            end
            if isnan(p_in)  || p_in  <= 0 || p_in  >= 1
                error('Connectivity p must be strictly in (0, 1).');
            end
            if isnan(k_in)  || k_in  <  1 || k_in  >= N_in
                error('k must satisfy  1 <= k < n.');
            end
            if isnan(bs_in) || bs_in <= 0 || bs_in >= 1
                error('Bias spread b must be strictly in (0, 1).');
            end
            if isnan(mc_in) || mc_in < 100 || mc_in > 5000
                error('MC trials must be in [100, 5000].');
            end

            %% ── Assign to shared variables ──────────────────────
            N    = N_in;
            p_s  = p_in;
            k_s  = k_in;
            mc_s = mc_in;

            addLog('═══════════════════════════════════════');
            addLog(sprintf('[RUN]  n=%d | p=%.2f | k=%d | b=%.2f | MC=%d', ...
                N, p_in, k_in, bs_in, mc_in));

            %% ── Build Voter Graph  Erdős–Rényi G(n, p) ──────────
            addLog('[STEP 1]  Building voter graph ...');
            adjMat    = triu(rand(N) < p_in, 1);
            adjMat    = adjMat + adjMat';           % symmetric
            deg       = sum(adjMat, 2);             % degree of each voter
            nEdges_s  = sum(deg) / 2;
            avgDeg_s  = mean(deg);
            density_s = 2*nEdges_s / max(N*(N-1), 1);
            maxDeg    = max(deg);

            addLog(sprintf('         Edges=%d | AvgDeg=%.3f | Density=%.4f', ...
                nEdges_s, avgDeg_s, density_s));

            %% ── Influence = normalised degree centrality ─────────
            addLog('[STEP 2]  Computing influence scores ...');
            inf_score = deg / (maxDeg + eps);   % range [0, 1]

            %% ── Voter bias (logistic-polarised around 0.5) ───────
            addLog('[STEP 3]  Generating voter biases ...');
            raw_z      = randn(N, 1);
            sigma      = 1.0 + 2.5 * bs_in;        % spread controlled by bs_in
            bias_score = 1 ./ (1 + exp(-raw_z * sigma));   % sigmoid → [0,1]
            % Slight stretch to increase polarisation
            bias_score = (bias_score - 0.5) * 1.15 + 0.5;
            bias_score = max(0, min(1, bias_score));        % clamp

            %% ── Logical Inference Model ──────────────────────────
            %    score = 0.6 × influence + 0.4 × bias
            addLog('[STEP 4]  Applying inference model ...');
            addLog('         score = 0.6 x influence + 0.4 x bias');
            final_score = 0.6 * inf_score + 0.4 * bias_score;

            votes = ones(N, 1);                % default vote: A
            votes(final_score < 0.5) = 2;      % below threshold → B
            cntA_s = sum(votes == 1);
            cntB_s = sum(votes == 2);

            addLog(sprintf('         A=%d (%.1f%%) | B=%d (%.1f%%)', ...
                cntA_s, 100*cntA_s/N, cntB_s, 100*cntB_s/N));

            %% ── Permutation P(n) = n! ────────────────────────────
            addLog('[STEP 5]  Computing combinatorics ...');
            if N > 170
                perm_str_s = 'Inf (> 1e308)';
            elseif N > 20
                perm_str_s = sprintf('%.5e', factorial(N));
            else
                perm_str_s = sprintf('%d', factorial(N));
            end

            %% ── Combination C(n,k) ───────────────────────────────
            warning('off','MATLAB:nchoosek:LargeCoefficient');
            cv = nchoosek(N, k_in);
            warning('on','MATLAB:nchoosek:LargeCoefficient');
            if cv > 1e14
                comb_str_s = sprintf('%.5e', cv);
            else
                comb_str_s = sprintf('%d', round(cv));
            end
            addLog(sprintf('         P(%d)=%s  |  C(%d,%d)=%s', ...
                N, perm_str_s, N, k_in, comb_str_s));

            %% ── Monte Carlo Win-Probability ──────────────────────
            addLog(sprintf('[STEP 6]  Running %d Monte Carlo trials ...', mc_in));
            mc_wins   = zeros(1, 2);
            noise_std = 0.08;   % small perturbation to model uncertainty
            for mc = 1:mc_in
                noise  = noise_std * randn(N, 1);
                sc_mc  = 0.6 * inf_score + ...
                    0.4 * max(0, min(1, bias_score + noise));
                v_mc   = ones(N, 1);
                v_mc(sc_mc < 0.5) = 2;
                [~, w] = max([sum(v_mc==1), sum(v_mc==2)]);
                mc_wins(w) = mc_wins(w) + 1;
            end
            mc_prob_s  = mc_wins / mc_in;
            [~, pred_s] = max(mc_prob_s);
            accuracy_s  = mc_prob_s(pred_s) * 100;

            addLog(sprintf('         P(A wins)=%.1f%% | P(B wins)=%.1f%%', ...
                mc_prob_s(1)*100, mc_prob_s(2)*100));
            addLog(sprintf('[PRED]   ★  Candidate %s  |  Accuracy = %.1f %%', ...
                char('A' + pred_s - 1), accuracy_s));

            %% ── Update all visualisation panels ──────────────────
            addLog('[DRAW]   Updating all panels ...');
            updateGraph();
            updateBar();
            updatePie();
            updateStats();
            updateDashboard();

            addLog('[DONE]   Simulation complete.');
            addLog('═══════════════════════════════════════');

        catch ME
            addLog(sprintf('[ERROR]  %s', ME.message));
            errordlg(ME.message, 'Simulation Error', 'modal');
        end
    end   % cbRun


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  updateGraph
%% ════════════════════════════════════════════════════════════════════
    function updateGraph()
        cla(axG);
        hold(axG, 'on');
        set(axG, 'Color','white','XColor','none','YColor','none','Box','off');

        % ── circular layout ─────────────────────────────────────
        th = linspace(0, 2*pi*(1 - 1/N), N)';
        xP = cos(th);
        yP = sin(th);

        % ── draw edges (vectorised) ──────────────────────────────
        [ri, ci] = find(triu(adjMat, 1));
        if ~isempty(ri)
            nan_col = NaN(numel(ri), 1);
            xe = [xP(ri), xP(ci), nan_col]';
            ye = [yP(ri), yP(ci), nan_col]';
            plot(axG, xe(:), ye(:), '-', ...
                'Color',CLR_EDGE, 'LineWidth',0.55);
        end

        % ── node sizes ∝ degree ──────────────────────────────────
        normD  = deg / (max(deg) + eps);
        szAll  = 55 + 145 * normD;

        idxA = (votes == 1);
        idxB = (votes == 2);

        if any(idxA)
            hA = scatter(axG, xP(idxA), yP(idxA), szAll(idxA), CLR_A, 'filled');
            hA.MarkerEdgeColor = 'white';
            hA.LineWidth       = 0.9;
            hA.DisplayName     = sprintf('Candidate A  (%d voters)', cntA_s);
        end
        if any(idxB)
            hB = scatter(axG, xP(idxB), yP(idxB), szAll(idxB), CLR_B, 'filled');
            hB.MarkerEdgeColor = 'white';
            hB.LineWidth       = 0.9;
            hB.DisplayName     = sprintf('Candidate B  (%d voters)', cntB_s);
        end

        % ── axes decoration ──────────────────────────────────────
        legend(axG, 'Location','southoutside', 'Orientation','horizontal', ...
            'FontSize',9, 'Box','off', 'TextColor',CLR_HDR);
        xlim(axG, [-1.32 1.32]);
        ylim(axG, [-1.32 1.32]);
        title(axG, sprintf( ...
            'Voter Graph  |  n=%d nodes  |  %d edges  |  Avg Degree = %.2f  |  Node size ∝ degree', ...
            N, nEdges_s, avgDeg_s), ...
            'FontSize',9.5, 'FontWeight','bold', 'Color',CLR_HDR);
        hold(axG, 'off');
        drawnow;
    end   % updateGraph


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  updateBar
%% ════════════════════════════════════════════════════════════════════
    function updateBar()
        axes(axBar);          % explicitly activate axBar first
        cla(axBar);
        set(axBar,'Color','white');
        b = bar(axBar, [cntA_s, cntB_s], ...
            'FaceColor','flat', 'EdgeColor','none', 'BarWidth',0.60);
        b.CData = [CLR_A; CLR_B];
        set(axBar, ...
            'XTick'      , [1, 2], ...
            'XTickLabel' , {'Candidate A','Candidate B'}, ...
            'FontSize'   , 9, ...
            'YGrid'      , 'on', ...
            'Box'        , 'off', ...
            'GridAlpha'  , 0.55, ...
            'GridColor'  , [0.75 0.78 0.90], ...
            'TickDir'    , 'out');
        ylabel(axBar, 'Number of Votes', 'FontSize',9);
        title(axBar, sprintf('Vote Count  (Total = %d)', N), ...
            'FontSize',10,'FontWeight','bold','Color',CLR_HDR);
        topV = max(cntA_s, cntB_s) + 1;
        ylim(axBar, [0, topV * 1.25]);
        text(axBar, 1, cntA_s + topV*0.05, sprintf('%d', cntA_s), ...
            'HorizontalAlignment','center','FontWeight','bold', ...
            'Color',CLR_A,'FontSize',12);
        text(axBar, 2, cntB_s + topV*0.05, sprintf('%d', cntB_s), ...
            'HorizontalAlignment','center','FontWeight','bold', ...
            'Color',CLR_B,'FontSize',12);
        drawnow;
    end   % updateBar


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  updatePie
%% ════════════════════════════════════════════════════════════════════
    function updatePie()
        axes(axPie);          % explicitly activate axPie first
        cla(axPie);
        if cntA_s == 0 || cntB_s == 0
            clr = CLR_A;  lbl = 'All votes -> A';
            if cntA_s == 0, clr = CLR_B;  lbl = 'All votes -> B'; end
            fill(axPie, [0 1 1 0 0],[0 0 1 1 0], clr);
            text(axPie, 0.5, 0.5, lbl, ...
                'HorizontalAlignment','center','FontSize',10, ...
                'FontWeight','bold','Color','white');
            axis(axPie, 'off');
            return;
        end
        h = pie(axPie, [cntA_s, cntB_s]);
        set(h(1), 'FaceColor',CLR_A, 'EdgeColor','white', 'LineWidth',1.5);
        set(h(2), 'FontSize',9,'FontWeight','bold', ...
            'String', sprintf('A: %d\n(%.1f%%)', cntA_s, 100*cntA_s/N));
        set(h(3), 'FaceColor',CLR_B, 'EdgeColor','white', 'LineWidth',1.5);
        set(h(4), 'FontSize',9,'FontWeight','bold', ...
            'String', sprintf('B: %d\n(%.1f%%)', cntB_s, 100*cntB_s/N));
        title(axPie, 'Vote Share', 'FontSize',10,'FontWeight','bold', ...
            'Color',CLR_HDR);
        drawnow;
    end   % updatePie


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  updateStats
%% ════════════════════════════════════════════════════════════════════
    function updateStats()
        avgInf    = mean(inf_score);
        avgBias   = mean(bias_score);
        avgSc     = mean(final_score);
        pctConn   = 100 * sum(deg > 0) / N;
        isolNodes = sum(deg == 0);

        set(hStat, 'String', { ...
            '── GRAPH ANALYSIS ─────────────────', ...
            sprintf('  Voters (n)         = %d',       N), ...
            sprintf('  Connectivity (p)   = %.3f',     p_s), ...
            sprintf('  Total Edges        = %d',       nEdges_s), ...
            sprintf('  Average Degree     = %.4f',     avgDeg_s), ...
            sprintf('  Graph Density      = %.4f',     density_s), ...
            sprintf('  Max Connections    = %d',       max(deg)), ...
            sprintf('  Min Connections    = %d',       min(deg)), ...
            sprintf('  Connected Voters   = %.1f %%',  pctConn), ...
            sprintf('  Isolated Nodes     = %d',       isolNodes), ...
            '── COMBINATORICS ──────────────────', ...
            sprintf('  P(n) = n!'), ...
            sprintf('  n! (%d)  = %s',                 N, perm_str_s), ...
            sprintf('  C(%d,%d) = %s',                 N, k_s, comb_str_s), ...
            '── INFERENCE SCORES ───────────────', ...
            sprintf('  formula = 0.6*inf + 0.4*bias'), ...
            sprintf('  Avg Influence      = %.5f',     avgInf), ...
            sprintf('  Avg Bias           = %.5f',     avgBias), ...
            sprintf('  Avg Final Score    = %.5f',     avgSc), ...
        });
        drawnow;
    end   % updateStats


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  updateDashboard
%% ════════════════════════════════════════════════════════════════════
    function updateDashboard()
        wLetter = char('A' + pred_s - 1);
        if pred_s == 1
            wColor  = CLR_A;
            wVotes  = cntA_s;
            lVotes  = cntB_s;
        else
            wColor  = CLR_B;
            wVotes  = cntB_s;
            lVotes  = cntA_s;
        end
        margin    = abs(cntA_s - cntB_s);
        marginPct = 100 * margin / N;

        set(hDash, ...
            'String', { ...
                '─────────────────────────────────', ...
                '          PREDICTION              ', ...
                '─────────────────────────────────', ...
                sprintf('  ★  CANDIDATE  %s  WINS  ★',  wLetter), ...
                '', ...
                sprintf('  Winning Votes  :  %d / %d',  wVotes, N), ...
                sprintf('  Losing  Votes  :  %d / %d',  lVotes, N), ...
                sprintf('  Vote Margin    :  %d  (%.1f%%)', margin, marginPct), ...
                '', ...
                sprintf('  P(A wins)  :  %6.2f %%',     mc_prob_s(1)*100), ...
                sprintf('  P(B wins)  :  %6.2f %%',     mc_prob_s(2)*100), ...
                '', ...
                sprintf('  Model Accuracy :  %.1f %%',  accuracy_s), ...
                '', ...
                '─────────────────────────────────', ...
                '  Method : Monte Carlo Inference  ', ...
                sprintf('  Trials : %d              ',  mc_s), ...
                '  score  = 0.6×inf + 0.4×bias    ', ...
            }, ...
            'ForegroundColor', wColor);
        drawnow;
    end   % updateDashboard


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  cbReset
%% ════════════════════════════════════════════════════════════════════
    function cbReset(~,~)
        % Clear shared state
        N = 0;  adjMat = [];  deg = [];  votes = [];
        inf_score = [];  bias_score = [];  final_score = [];
        cntA_s = 0;  cntB_s = 0;  accuracy_s = 0;
        mc_prob_s = [0.5 0.5];  pred_s = 1;
        nEdges_s = 0;  avgDeg_s = 0;  density_s = 0;
        perm_str_s = '';  comb_str_s = '';

        % Clear all visualisation panels
        cla(axG);
        set(axG,'Color','white','XColor','none','YColor','none','Box','off');
        title(axG, 'Configure parameters and press  ▶ RUN  to display the voter graph', ...
            'FontSize',9.5,'Color',[0.52 0.55 0.68]);

        cla(axBar);
        cla(axPie);
        set(hStat, 'String','Run simulation to view statistics.', ...
            'ForegroundColor',CLR_HDR);
        set(hDash, 'String','Prediction will appear here.', ...
            'ForegroundColor',CLR_HDR);
        set(hLog,  'String', { ...
            '[INFO]  Reset complete.', ...
            '[INFO]  Configure inputs and press  RUN.'});
        drawnow;
    end   % cbReset


%% ════════════════════════════════════════════════════════════════════
%  NESTED  ─  addLog
%% ════════════════════════════════════════════════════════════════════
    function addLog(msg)
        cur = get(hLog, 'String');
        if ischar(cur), cur = {cur}; end
        cur{end+1} = msg;
        set(hLog, 'String', cur, 'Value', numel(cur));
        drawnow;
    end   % addLog

end   %% ElectionPredictionGUI
