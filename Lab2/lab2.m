clear; clc; close all;

TxPowerBS   = 46;
TxPowerUE   = 24;
AntGainBS   = 21;
PenetrationM= 15;
IM          = 1;
f_GHz       = 1.8;
f_MHz       = 1800;
BW_UL       = 10e6;
BW_DL       = 20e6;
NF_BS       = 2.4;
NF_UE       = 6;
SINR_DL     = 2;
SINR_UL     = 4;
MIMOGain    = 3;
FeederLoss  = 2.0 + 0.4 + 0.5;
h_BS        = 30;
h_ms        = 1.5;
S_macro     = 100;
S_micro     = 4;
sectors     = 3;

%% Чувствительность
ThermalNoise_UL = -174 + 10*log10(BW_UL);
ThermalNoise_DL = -174 + 10*log10(BW_DL);
RxSens_BS = NF_BS + ThermalNoise_UL + SINR_UL;
RxSens_UE = NF_UE + ThermalNoise_DL + SINR_DL;

fprintf('ThermalNoise UL = %.2f дБм, DL = %.2f дБм\n', ThermalNoise_UL, ThermalNoise_DL);
fprintf('RxSens BS = %.2f дБм, RxSens UE = %.2f дБм\n', RxSens_BS, RxSens_UE);

%% Бюджеты каналов
MAPL_UL = TxPowerUE - FeederLoss + AntGainBS + MIMOGain - IM - PenetrationM - RxSens_BS;
MAPL_DL = TxPowerBS - FeederLoss + AntGainBS + MIMOGain - IM - PenetrationM - RxSens_UE;
fprintf('MAPL_UL = %.2f дБ, MAPL_DL = %.2f дБ\n', MAPL_UL, MAPL_DL);

%% Модели распространения
A = 46.3; B = 33.9;
a_hms = (1.1*log10(f_MHz))*h_ms - (1.56*log10(f_MHz) - 0.8);
Lclutter = 0;
s_far  = 44.9 - 6.55*log10(f_MHz);                      % d >= 1 км
s_near = (47.88 + 13.9*log10(f_MHz) - 13.9*log10(h_BS))/log10(50); % d < 1 км

PL_hata = @(d_km) A + B*log10(f_MHz) - 13.82*log10(h_BS) - a_hms + ...
                  Lclutter + ( (d_km>=1)*s_far + (d_km<1)*s_near )*log10(d_km);


PL_umi = @(d_m) 26*log10(f_GHz) + 22.7 + 36.7*log10(d_m);


PL_fspm = @(d_km) 32.44 + 20*log10(f_MHz) + 20*log10(d_km);


d_km = logspace(-2, 2, 500);
d_m  = d_km*1000;
figure('Name','fig1_models');
semilogx(d_km, arrayfun(PL_hata, d_km), 'r-', 'LineWidth', 1.5); hold on;
semilogx(d_km, PL_umi(d_m), 'b--', 'LineWidth', 1.5);
semilogx(d_km, PL_fspm(d_km), 'g:', 'LineWidth', 1.5);
yline(MAPL_UL, 'k--', 'MAPL_{UL}');
yline(MAPL_DL, 'k:',  'MAPL_{DL}');
xlabel('d, км'); ylabel('PL, дБ'); grid on;
legend('COST 231 Hata','UMiNLOS','FSPM','MAPL_{UL}','MAPL_{DL}');
title('Потери радиосигнала от расстояния');
saveas(gcf,'fig1_models.png');

%% Радиусы
find_d = @(PLfun, MAPL, dmin, dmax) ...
    fzero(@(d) PLfun(d) - MAPL, [dmin dmax]);

d_UL_macro = find_d(@(d) PL_hata(d), MAPL_UL, 0.01, 20);
d_DL_macro = find_d(@(d) PL_hata(d), MAPL_DL, 0.01, 20);
d_UL_micro = find_d(@(d_m) PL_umi(d_m), MAPL_UL, 1, 5000)/1000;
d_DL_micro = find_d(@(d_m) PL_umi(d_m), MAPL_DL, 1, 5000)/1000;

fprintf('Макро: d_UL = %.3f км, d_DL = %.3f км\n', d_UL_macro, d_DL_macro);
fprintf('Микро: d_UL = %.3f км, d_DL = %.3f км\n', d_UL_micro, d_DL_micro);

R_macro = min(d_UL_macro, d_DL_macro);
R_micro = min(d_UL_micro, d_DL_micro);
fprintf('R_macro = %.3f км, R_micro = %.3f км\n', R_macro, R_micro);

%% Площадь и число сайтов
S_site_macro = 1.95 * R_macro^2;
S_site_micro = 1.95 * R_micro^2;
N_macro = ceil(S_macro / S_site_macro);
N_micro = ceil(S_micro / S_site_micro);

fprintf('S_site_macro = %.3f км^2 -> N_macro = %d\n', S_site_macro, N_macro);
fprintf('S_site_micro = %.3f км^2 -> N_micro = %d\n', S_site_micro, N_micro);

%% График определения радиусов
figure('Name','fig2_radius');
d_m = linspace(1, 2000, 2000);
plot(d_m, PL_umi(d_m), 'r-', 'LineWidth', 1.5); hold on;
yline(MAPL_UL, 'b-', 'MAPL_{UL}');
yline(MAPL_DL, 'g--', 'MAPL_{DL}');
xline(d_UL_micro*1000, 'b--', sprintf('d_{UL}=%.0f м', d_UL_micro*1000));
xline(d_DL_micro*1000, 'g--', sprintf('d_{DL}=%.0f м', d_DL_micro*1000));
xlabel('d, м'); ylabel('PL, дБ'); grid on;
title('Определение радиуса соты (UMiNLOS)');
saveas(gcf,'fig2_radius.png');