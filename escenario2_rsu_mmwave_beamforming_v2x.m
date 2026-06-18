%% ============================================================
%  GRUPO 3 - V2X EN 5G
%  ESCENARIO 2: RSU 5G mmWave CON BEAMFORMING
%
%  Objetivo:
%  Comparar cobertura V2X/V2I en 28 GHz sin beamforming y
%  con beamforming. Se recalca una tecnologia clave 5G:
%  mmWave + Massive MIMO/beamforming.
%
%  Que valida:
%  1) 28 GHz tiene mayor perdida que sub-6 GHz
%  2) Beamforming mejora la potencia recibida
%  3) Beamforming incrementa el radio de cobertura
%  4) Si existe Phased Array System Toolbox, dibuja patron de haz
%% ============================================================

clear; clc; close all;

%% 1. PARAMETROS GENERALES
f_sub6_MHz = 3500;       % 3.5 GHz sub-6 para referencia
f_mmW_MHz  = 28000;      % 28 GHz mmWave 5G
Pt_dBm = 23;             % Potencia RSU
Gt_dBi = 8;              % Ganancia antena RSU base
Gr_dBi = 3;              % Ganancia antena vehiculo
Pr_min_dBm = -90;        % Umbral de cobertura
B = 100e6;               % 100 MHz, representativo de mayor ancho de banda en 5G mmWave
NF_dB = 7;

d_m = 10:10:1000;
d_km = d_m/1000;

%% 2. BEAMFORMING
N_antenas = 16;                         % Arreglo de 16 elementos
G_bf_dB = 10*log10(N_antenas);          % Ganancia ideal aproximada

%% 3. PERDIDA DE TRAYECTORIA
FSPL_sub6_dB = 20*log10(d_km) + 20*log10(f_sub6_MHz) + 32.44;
FSPL_mmW_dB  = 20*log10(d_km) + 20*log10(f_mmW_MHz)  + 32.44;

%% 4. POTENCIA RECIBIDA
Pr_sub6_dBm = Pt_dBm + Gt_dBi + Gr_dBi - FSPL_sub6_dB;
Pr_mmW_dBm  = Pt_dBm + Gt_dBi + Gr_dBi - FSPL_mmW_dB;
Pr_mmW_BF_dBm = Pt_dBm + Gt_dBi + Gr_dBi + G_bf_dB - FSPL_mmW_dB;

%% 5. SNR
N_dBm = -174 + 10*log10(B) + NF_dB;
SNR_sub6_dB = Pr_sub6_dBm - N_dBm;
SNR_mmW_dB = Pr_mmW_dBm - N_dBm;
SNR_mmW_BF_dB = Pr_mmW_BF_dBm - N_dBm;

%% 6. COBERTURA
cov_sub6 = Pr_sub6_dBm >= Pr_min_dBm;
cov_mmW = Pr_mmW_dBm >= Pr_min_dBm;
cov_mmW_BF = Pr_mmW_BF_dBm >= Pr_min_dBm;

radio_sub6 = 0; radio_mmW = 0; radio_mmW_BF = 0;
if any(cov_sub6), radio_sub6 = max(d_m(cov_sub6)); end
if any(cov_mmW), radio_mmW = max(d_m(cov_mmW)); end
if any(cov_mmW_BF), radio_mmW_BF = max(d_m(cov_mmW_BF)); end

%% 7. TABLA DE VALIDACION
vehiculos_m = [50 100 200 400 600 800 1000];
Pr_sub6_v = interp1(d_m, Pr_sub6_dBm, vehiculos_m);
Pr_mmW_v = interp1(d_m, Pr_mmW_dBm, vehiculos_m);
Pr_mmW_BF_v = interp1(d_m, Pr_mmW_BF_dBm, vehiculos_m);

Estado_sub6 = strings(numel(vehiculos_m),1);
Estado_mmW = strings(numel(vehiculos_m),1);
Estado_mmW_BF = strings(numel(vehiculos_m),1);
Estado_sub6(Pr_sub6_v >= Pr_min_dBm) = "Cubierto";
Estado_sub6(Pr_sub6_v < Pr_min_dBm) = "No cubierto";
Estado_mmW(Pr_mmW_v >= Pr_min_dBm) = "Cubierto";
Estado_mmW(Pr_mmW_v < Pr_min_dBm) = "No cubierto";
Estado_mmW_BF(Pr_mmW_BF_v >= Pr_min_dBm) = "Cubierto";
Estado_mmW_BF(Pr_mmW_BF_v < Pr_min_dBm) = "No cubierto";

TablaValidacion = table(vehiculos_m', Pr_sub6_v', Estado_sub6, Pr_mmW_v', Estado_mmW, Pr_mmW_BF_v', Estado_mmW_BF, ...
    'VariableNames', {'Distancia_m','Pr_3_5GHz_dBm','Estado_3_5GHz','Pr_28GHz_dBm','Estado_28GHz','Pr_28GHz_BF_dBm','Estado_28GHz_BF'});

disp('============================================================');
disp('ESCENARIO 2: RSU 5G mmWave CON BEAMFORMING PARA V2X');
disp('============================================================');
fprintf('Frecuencia mmWave: %.1f GHz\n', f_mmW_MHz/1000);
fprintf('Numero de antenas para beamforming: %d\n', N_antenas);
fprintf('Ganancia ideal por beamforming: %.2f dB\n', G_bf_dB);
fprintf('Ruido receptor para 100 MHz: %.2f dBm\n', N_dBm);
fprintf('Radio cobertura 3.5 GHz referencia: %.0f m\n', radio_sub6);
fprintf('Radio cobertura 28 GHz sin BF: %.0f m\n', radio_mmW);
fprintf('Radio cobertura 28 GHz con BF: %.0f m\n', radio_mmW_BF);
disp(TablaValidacion);

%% 8. GRAFICA 1: COMPARACION DE PERDIDAS
figure('Name','Escenario 2 - Perdidas 3.5 vs 28 GHz');
plot(d_m, FSPL_sub6_dB, 'LineWidth', 2); hold on;
plot(d_m, FSPL_mmW_dB, 'LineWidth', 2);
grid on;
xlabel('Distancia RSU - vehiculo (m)');
ylabel('FSPL (dB)');
title('Escenario 2: perdida de propagacion sub-6 vs mmWave');
legend('3.5 GHz sub-6','28 GHz mmWave','Location','best');

%% 9. GRAFICA 2: POTENCIA RECIBIDA
figure('Name','Escenario 2 - Potencia recibida con/sin BF');
plot(d_m, Pr_sub6_dBm, 'LineWidth', 2); hold on;
plot(d_m, Pr_mmW_dBm, 'LineWidth', 2);
plot(d_m, Pr_mmW_BF_dBm, 'LineWidth', 2);
yline(Pr_min_dBm, '--', 'Umbral -90 dBm', 'LineWidth', 1.5);
grid on;
xlabel('Distancia RSU - vehiculo (m)');
ylabel('Potencia recibida Pr (dBm)');
title('Escenario 2: impacto de beamforming en RSU 5G mmWave');
legend('3.5 GHz referencia','28 GHz sin BF','28 GHz con BF','Umbral','Location','best');

%% 10. GRAFICA 3: SNR
figure('Name','Escenario 2 - SNR');
plot(d_m, SNR_sub6_dB, 'LineWidth', 2); hold on;
plot(d_m, SNR_mmW_dB, 'LineWidth', 2);
plot(d_m, SNR_mmW_BF_dB, 'LineWidth', 2);
grid on;
xlabel('Distancia RSU - vehiculo (m)');
ylabel('SNR (dB)');
title('Escenario 2: SNR en V2X para sub-6, mmWave y mmWave con BF');
legend('3.5 GHz','28 GHz sin BF','28 GHz con BF','Location','best');

%% 11. GRAFICA 4: RADIOS DE COBERTURA
figure('Name','Escenario 2 - Radio de cobertura');
casos = categorical({'3.5 GHz','28 GHz','28 GHz + BF'});
radios = [radio_sub6 radio_mmW radio_mmW_BF];
bar(casos, radios);
grid on;
ylabel('Radio maximo de cobertura (m)');
title('Escenario 2: comparacion de radio de cobertura RSU 5G');

%% 12. GRAFICA 5 OPCIONAL: PATRON DE BEAMFORMING CON PHASED ARRAY SYSTEM TOOLBOX
% Esta parte se ejecuta solo si el toolbox esta instalado.
try
    if license('test','Phased_Array_System_Toolbox')
        c = physconst('LightSpeed');
        fc = f_mmW_MHz*1e6;
        lambda = c/fc;
        array = phased.ULA('NumElements', N_antenas, 'ElementSpacing', lambda/2);
        ang = -90:0.5:90;
        figure('Name','Escenario 2 - Patron de beamforming');
        pattern(array, fc, ang, 0, 'Type', 'directivity');
        title('Escenario 2: patron de radiacion ULA 5G mmWave con beamforming');
    else
        disp('Phased Array System Toolbox no disponible: se omite patron de beamforming.');
    end
catch ME
    disp('No se pudo graficar patron con Phased Array System Toolbox.');
    disp(ME.message);
end

%% 13. EXPORTAR RESULTADOS
writetable(TablaValidacion, 'escenario2_validacion_mmwave_beamforming.csv');
