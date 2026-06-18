%% ============================================================
%  GRUPO 3 - V2X EN 5G
%  ESCENARIO 1: COBERTURA V2I CON RSU 5G SUB-6 GHz
%
%  Objetivo:
%  Validar la cobertura de una RSU 5G operando en 3.5 GHz
%  para comunicacion V2X/V2I en carretera.
%
%  Que valida:
%  1) Perdida de trayectoria vs distancia
%  2) Potencia recibida vs distancia
%  3) SNR vs distancia
%  4) Zona cubierta/no cubierta
%  5) Radio maximo de cobertura
%
%  No requiere toolboxes especiales.
%% ============================================================

clear; clc; close all;

%% 1. PARAMETROS DEL ESCENARIO 5G SUB-6
f_MHz = 3500;            % Frecuencia 5G sub-6 GHz: 3.5 GHz
Pt_dBm = 23;             % Potencia de transmision RSU en dBm
Gt_dBi = 8;              % Ganancia antena RSU
Gr_dBi = 3;              % Ganancia antena vehiculo
Pr_min_dBm = -90;        % Umbral minimo para considerar cobertura
B = 20e6;                % Ancho de banda 20 MHz
NF_dB = 7;               % Figura de ruido aproximada del receptor

d_m = 10:10:1000;        % Distancia RSU-vehiculo en metros
d_km = d_m/1000;         % Distancia en kilometros

%% 2. CALCULO DE PERDIDA DE ESPACIO LIBRE
% FSPL(dB) = 20log10(d_km) + 20log10(f_MHz) + 32.44
FSPL_dB = 20*log10(d_km) + 20*log10(f_MHz) + 32.44;

%% 3. POTENCIA RECIBIDA
Pr_dBm = Pt_dBm + Gt_dBi + Gr_dBi - FSPL_dB;

%% 4. RUIDO Y SNR
% Ruido termico: -174 dBm/Hz + 10log10(B) + NF
N_dBm = -174 + 10*log10(B) + NF_dB;
SNR_dB = Pr_dBm - N_dBm;

%% 5. COBERTURA
cubierto = Pr_dBm >= Pr_min_dBm;
if any(cubierto)
    radio_cobertura_m = max(d_m(cubierto));
else
    radio_cobertura_m = 0;
end

%% 6. VALIDACION CON VEHICULOS PUNTUALES
vehiculos_m = [50 100 200 400 600 800 1000];
Pr_v = interp1(d_m, Pr_dBm, vehiculos_m);
SNR_v = interp1(d_m, SNR_dB, vehiculos_m);
FSPL_v = interp1(d_m, FSPL_dB, vehiculos_m);
Estado = strings(numel(vehiculos_m),1);
Estado(Pr_v >= Pr_min_dBm) = "Cubierto";
Estado(Pr_v <  Pr_min_dBm) = "No cubierto";

TablaValidacion = table(vehiculos_m', FSPL_v', Pr_v', SNR_v', Estado, ...
    'VariableNames', {'Distancia_m','FSPL_dB','Pr_dBm','SNR_dB','Estado'});

disp('============================================================');
disp('ESCENARIO 1: RSU 5G SUB-6 GHz PARA V2X/V2I');
disp('============================================================');
fprintf('Frecuencia: %.1f GHz\n', f_MHz/1000);
fprintf('Potencia RSU: %.1f dBm\n', Pt_dBm);
fprintf('Ganancias: Gt = %.1f dBi, Gr = %.1f dBi\n', Gt_dBi, Gr_dBi);
fprintf('Ruido receptor: %.2f dBm\n', N_dBm);
fprintf('Umbral cobertura: %.1f dBm\n', Pr_min_dBm);
fprintf('Radio maximo de cobertura: %.0f m\n', radio_cobertura_m);
disp(TablaValidacion);

%% 7. GRAFICA 1: PERDIDA DE TRAYECTORIA
figure('Name','Escenario 1 - FSPL sub-6');
plot(d_m, FSPL_dB, 'LineWidth', 2);
grid on;
xlabel('Distancia RSU - vehiculo (m)');
ylabel('Perdida de trayectoria FSPL (dB)');
title('Escenario 1: perdida de propagacion RSU 5G sub-6 GHz');

%% 8. GRAFICA 2: POTENCIA RECIBIDA
figure('Name','Escenario 1 - Potencia recibida sub-6');
plot(d_m, Pr_dBm, 'LineWidth', 2); hold on;
yline(Pr_min_dBm, '--', 'Umbral de cobertura', 'LineWidth', 1.5);
grid on;
xlabel('Distancia RSU - vehiculo (m)');
ylabel('Potencia recibida Pr (dBm)');
title('Escenario 1: potencia recibida en V2X con RSU 5G sub-6 GHz');
legend('Pr 3.5 GHz','Umbral','Location','best');

%% 9. GRAFICA 3: SNR
figure('Name','Escenario 1 - SNR sub-6');
plot(d_m, SNR_dB, 'LineWidth', 2);
grid on;
xlabel('Distancia RSU - vehiculo (m)');
ylabel('SNR (dB)');
title('Escenario 1: calidad del enlace V2X sub-6 GHz');

%% 10. GRAFICA 4: CARRETERA CON VEHICULOS
figure('Name','Escenario 1 - Carretera V2X');
hold on; grid on;
plot([0 1000], [0 0], 'k', 'LineWidth', 4);
plot(0, 0, 'p', 'MarkerSize', 18, 'MarkerFaceColor', 'y');
text(10, 0.10, 'RSU 5G 3.5 GHz', 'FontWeight', 'bold');

for i = 1:numel(vehiculos_m)
    if Pr_v(i) >= Pr_min_dBm
        plot(vehiculos_m(i), 0, 'o', 'MarkerSize', 10, 'MarkerFaceColor', 'g');
        text(vehiculos_m(i), 0.10, 'Cubierto');
    else
        plot(vehiculos_m(i), 0, 'o', 'MarkerSize', 10, 'MarkerFaceColor', 'r');
        text(vehiculos_m(i), 0.10, 'No cubierto');
    end
end
xlim([0 1000]); ylim([-0.5 0.5]);
xlabel('Distancia sobre carretera (m)');
ylabel('Representacion de carretera');
title('Escenario 1: zona cubierta/no cubierta por RSU 5G sub-6 GHz');

%% 11. EXPORTAR RESULTADOS
writetable(TablaValidacion, 'escenario1_validacion_sub6.csv');
