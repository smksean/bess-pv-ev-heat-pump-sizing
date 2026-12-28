%% Battery sizing study: Dingle household id01
% University of Vaasa, Battery Energy Storages in Smart Grids
% The script replaces the recorded battery operation with one common
% PV-surplus dispatch rule at five nominal capacities.

clearvars;
close all;
clc;

%% Import and screen the measured data
repoRoot = fileparts(mfilename('fullpath'));
repoRoot = fileparts(repoRoot);
dataDir = fullfile(repoRoot, 'data');
resultDir = fullfile(repoRoot, 'results');
if ~isfolder(resultDir), mkdir(resultDir); end
energyFile = fullfile(dataDir, 'id01_energy_Aug_Dec_2021_MATLAB.csv');
evFile = fullfile(dataDir, 'id01_EV_events_Aug_Dec_2021_MATLAB.csv');

E = readtable(energyFile, TextType="string");
V = readtable(evFile, TextType="string");

coreComplete = strcmpi(string(E.core_complete), "True");
physicalFlowOK = strcmpi(string(E.physical_flow_ok), "True");
validDemand = strcmpi(string(E.valid_demand), "True");
selected = coreComplete & physicalFlowOK & validDemand;

T = E(selected, :);
time = datetime(T.timestamp, ...
    InputFormat="yyyy-MM-dd'T'HH:mm:ss'Z'", TimeZone="UTC");
demand = T.reconstructed_demand_kWh;
pv = T.solar_kWh;

gapStart = [true; minutes(diff(time)) ~= 30];

quality = table(height(E), sum(coreComplete), sum(selected), height(V), ...
    sum(V.event_type == "charging"), ...
    sum(T.heatpump_kWh > T.reconstructed_demand_kWh), ...
    sum(gapStart), ...
    'VariableNames', {'EnergyRows','CompleteStreams','SelectedIntervals', ...
    'EVEvents','ChargingSessions','HeatPumpInconsistencies','ContinuousRuns'});

assert(height(E) == 7344, "Unexpected number of half-hour rows.");
assert(sum(coreComplete) == 7114, "Unexpected complete-stream count.");
assert(sum(selected) == 6955, "Unexpected selected-interval count.");
assert(sum(V.event_type == "charging") == 93, ...
    "Unexpected EV charging-session count.");
assert(all(demand >= 0), "Selected demand contains negative values.");
assert(all(pv >= 0), "Selected PV generation contains negative values.");

disp(quality)

%% Common battery assumptions
capacities_kWh = [0; 2.5; 5; 7.5; 10];
dt_h = 0.5;
powerLimit_kW = 2.5;
socMinFraction = 0.15;
socMaxFraction = 0.95;
roundTripEfficiency = 0.90;
etaCharge = sqrt(roundTripEfficiency);
etaDischarge = sqrt(roundTripEfficiency);

n = height(T);
nCases = numel(capacities_kWh);

gridImport = zeros(n, nCases);
gridExport = zeros(n, nCases);
batteryCharge = zeros(n, nCases);
batteryDischarge = zeros(n, nCases);
storedEnergy = zeros(n, nCases);

%% Simulate each nominal capacity
for c = 1:nCases
    capacity = capacities_kWh(c);

    if capacity == 0
        gridImport(:, c) = max(demand - pv, 0);
        gridExport(:, c) = max(pv - demand, 0);
        continue
    end

    energyMin = socMinFraction * capacity;
    energyMax = socMaxFraction * capacity;
    energyNow = energyMin;

    for k = 1:n
        if gapStart(k)
            energyNow = energyMin;
        end

        netLoad = demand(k) - pv(k);

        if netLoad >= 0
            availableAC = (energyNow - energyMin) * etaDischarge;
            dischargeAC = min([netLoad, powerLimit_kW * dt_h, availableAC]);
            batteryDischarge(k, c) = dischargeAC;
            gridImport(k, c) = netLoad - dischargeAC;
            energyNow = energyNow - dischargeAC / etaDischarge;
        else
            surplusPV = -netLoad;
            roomAC = (energyMax - energyNow) / etaCharge;
            chargeAC = min([surplusPV, powerLimit_kW * dt_h, roomAC]);
            batteryCharge(k, c) = chargeAC;
            gridExport(k, c) = surplusPV - chargeAC;
            energyNow = energyNow + chargeAC * etaCharge;
        end

        storedEnergy(k, c) = energyNow;
    end
end

%% Calculate performance metrics
totalGridImport_kWh = sum(gridImport, 1)';
totalGridExport_kWh = sum(gridExport, 1)';
peakGridImport_kW = max(gridImport / dt_h, [], 1)';
pvSelfConsumption_pct = 100 * (1 - totalGridExport_kWh / sum(pv));
gridImportReduction_pct = 100 * ...
    (totalGridImport_kWh(1) - totalGridImport_kWh) / totalGridImport_kWh(1);
peakReduction_pct = 100 * ...
    (peakGridImport_kW(1) - peakGridImport_kW) / peakGridImport_kW(1);
batteryThroughput_kWh = sum(batteryCharge + batteryDischarge, 1)';

results = table(capacities_kWh, totalGridImport_kWh, ...
    gridImportReduction_pct, peakGridImport_kW, peakReduction_pct, ...
    pvSelfConsumption_pct, totalGridExport_kWh, batteryThroughput_kWh, ...
    'VariableNames', {'Capacity_kWh','GridImport_kWh', ...
    'GridImportReduction_pct','PeakGridImport_kW','PeakReduction_pct', ...
    'PVSelfConsumption_pct','GridExport_kWh','BatteryThroughput_kWh'});

assert(all(gridImport(:) >= -1e-10), "Negative grid import was produced.");
assert(all(gridExport(:) >= -1e-10), "Negative grid export was produced.");
assert(all(diff(totalGridImport_kWh) <= 1e-8), ...
    "Grid imports should not increase with capacity under this dispatch rule.");
assert(all(diff(pvSelfConsumption_pct) >= -1e-8), ...
    "PV self-consumption should not decrease with capacity.");

disp(results)
writetable(results, fullfile(resultDir, "BESS_sizing_results.csv"));

qualityFile = fopen(fullfile(resultDir, "BESS_quality_check.txt"), "w");
fprintf(qualityFile, "Energy rows: %d\n", quality.EnergyRows);
fprintf(qualityFile, "Complete streams: %d\n", quality.CompleteStreams);
fprintf(qualityFile, "Selected intervals: %d\n", quality.SelectedIntervals);
fprintf(qualityFile, "EV events: %d\n", quality.EVEvents);
fprintf(qualityFile, "Charging sessions: %d\n", quality.ChargingSessions);
fprintf(qualityFile, "Heat-pump inconsistencies: %d\n", ...
    quality.HeatPumpInconsistencies);
fprintf(qualityFile, "Continuous runs: %d\n", quality.ContinuousRuns);
fclose(qualityFile);

%% Figure 1: capacity comparison
figure('Color', 'w', 'Position', [100 100 1050 780]);
tiledlayout(3, 1, TileSpacing='compact', Padding='compact');

nexttile
plot(capacities_kWh, totalGridImport_kWh, '-o', LineWidth=1.5, ...
    MarkerFaceColor='k', Color='k');
xlabel('Nominal battery capacity (kWh)');
ylabel('Grid import (kWh)');
grid on

nexttile
plot(capacities_kWh, peakGridImport_kW, '-s', LineWidth=1.5, ...
    MarkerFaceColor='k', Color='k');
xlabel('Nominal battery capacity (kWh)');
ylabel('Peak half-hour power (kW)');
grid on

nexttile
plot(capacities_kWh, pvSelfConsumption_pct, '-^', LineWidth=1.5, ...
    MarkerFaceColor='k', Color='k');
xlabel('Nominal battery capacity (kWh)');
ylabel('PV self-consumption (%)');
grid on

exportgraphics(gcf, fullfile(resultDir, "BESS_sizing_comparison.png"), Resolution=300);

%% Figure 2: one continuous week for the 5 kWh case
runNumber = cumsum(gapStart);
runCounts = accumarray(runNumber, 1);
[~, longestRun] = max(runCounts);
runRows = find(runNumber == longestRun);
weekRows = runRows(1:min(336, numel(runRows)));
case5 = find(capacities_kWh == 5, 1);

figure('Color', 'w', 'Position', [100 100 1150 760]);
tiledlayout(2, 1, TileSpacing='compact', Padding='compact');

nexttile
plot(time(weekRows), demand(weekRows) / dt_h, 'k-', LineWidth=1.1);
hold on
plot(time(weekRows), pv(weekRows) / dt_h, 'k--', LineWidth=1.1);
plot(time(weekRows), gridImport(weekRows, case5) / dt_h, ...
    'k:', LineWidth=1.5);
hold off
ylabel('Average power (kW)');
legend('Demand', 'PV', 'Grid import', Location='best');
grid on

nexttile
plot(time(weekRows), 100 * storedEnergy(weekRows, case5) / 5, ...
    'k-', LineWidth=1.2);
ylabel('Battery state of charge (%)');
xlabel('Time (UTC)');
ylim([0 100]);
grid on

exportgraphics(gcf, fullfile(resultDir, "BESS_5kWh_example_week.png"), Resolution=300);

save(fullfile(resultDir, "BESS_sizing_workspace.mat"), "results", "quality", "time", ...
    "demand", "pv", "gridImport", "gridExport", "batteryCharge", ...
    "batteryDischarge", "storedEnergy", "selected", "gapStart");

disp("Battery sizing simulation completed successfully.")
