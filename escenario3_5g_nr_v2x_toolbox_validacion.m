%% ============================================================
%  GRUPO 3 - V2X EN 5G
%  ESCENARIO 3: VALIDACION DE ENLACE 5G NR PARA V2X
%
%  Objetivo:
%  Validar un enlace digital tipo RSU 5G -> vehiculo con ruido AWGN,
%  movilidad aproximada y metricas BER/throughput vs SNR.
%
%  Enfoque 5G:
%  - Usa parametros NR: numerologia, subcarrier spacing y modulaciones.
%  - Si existe 5G Toolbox, genera una waveform NR OFDM simple.
%  - Si no existe 5G Toolbox, ejecuta una validacion equivalente con
%    Communications Toolbox/base MATLAB usando QPSK/16QAM/64QAM.
%
%  Toolboxes usados si estan disponibles:
%  - 5G Toolbox: nrCarrierConfig, nrOFDMInfo, nrResourceGrid, nrOFDMModulate
%  - Communications Toolbox: qammod, qamdemod, awgn
%% ============================================================

clear; clc; close all;
rng(7);

%% 1. PARAMETROS V2X/5G NR
SNR_dB = -5:2:30;          % Barrido de SNR
vel_kmh = [30 60 90 120];  % Velocidades vehiculares
fc_Hz = 3.5e9;             % Portadora 5G sub-6 para V2X
c = 299792458;
lambda = c/fc_Hz;

% Parametros de trafico V2X de seguridad
payload_bits = 300*8;      % Mensaje de seguridad de 300 bytes
msg_rate_Hz = 10;          % 10 mensajes/s, tipico para alertas periodicas
traffic_bps = payload_bits * msg_rate_Hz;

% Parametros de simulacion digital
Nbits = 120000;            % Bits por punto de SNR
mods = {'QPSK','16QAM','64QAM'};
Mlist = [4 16 64];

%% 2. INFORMACION DE TOOLBOXES
has5G = license('test','5G_Toolbox');
hasComm = license('test','Communication_Toolbox') || license('test','Communications_Toolbox');

disp('============================================================');
disp('ESCENARIO 3: ENLACE 5G NR V2X - VALIDACION DIGITAL');
disp('============================================================');
fprintf('Frecuencia portadora: %.1f GHz\n', fc_Hz/1e9);
fprintf('Payload V2X: %.0f bytes\n', payload_bits/8);
fprintf('Tasa mensajes: %.0f mensajes/s\n', msg_rate_Hz);
fprintf('Trafico V2X generado: %.2f kbps\n', traffic_bps/1e3);
fprintf('5G Toolbox disponible: %d\n', has5G);
fprintf('Communications Toolbox disponible: %d\n', hasComm);

%% 3. DOPPLER POR MOVILIDAD VEHICULAR
vel_ms = vel_kmh/3.6;
fd_Hz = vel_ms/lambda;
TablaDoppler = table(vel_kmh', fd_Hz', 'VariableNames', {'Velocidad_kmh','Doppler_Hz'});
disp('Doppler aproximado por velocidad vehicular:');
disp(TablaDoppler);

%% 4. GENERACION OPCIONAL DE WAVEFORM 5G NR CON 5G TOOLBOX
% Esta seccion valida que se pueden usar herramientas reales de 5G Toolbox.
try
    if has5G
        carrier = nrCarrierConfig;
        carrier.SubcarrierSpacing = 30;   % 30 kHz, numerologia 5G NR comun
        carrier.NSizeGrid = 52;           % Aproximadamente 20 MHz a 30 kHz SCS
        carrier.NCellID = 1;

        grid = nrResourceGrid(carrier, 1);
        info = nrOFDMInfo(carrier);

        % Rellenar una parte del grid con simbolos QPSK aleatorios para visualizar espectro
        numRE = numel(grid);
        qpskSym = (2*randi([0 1],numRE,1)-1 + 1j*(2*randi([0 1],numRE,1)-1))/sqrt(2);
        grid(:) = qpskSym;
        txWaveform = nrOFDMModulate(carrier, grid);

        figure('Name','Escenario 3 - Waveform 5G NR');
        plot(real(txWaveform(1:min(2000,end))), 'LineWidth', 1);
        grid on;
        xlabel('Muestras');
        ylabel('Amplitud real');
        title('Escenario 3: forma de onda OFDM 5G NR generada con 5G Toolbox');

        figure('Name','Escenario 3 - Espectro 5G NR');
        pwelch(txWaveform, [], [], [], info.SampleRate, 'centered');
        title('Escenario 3: espectro de waveform 5G NR');
    else
        disp('5G Toolbox no disponible: se omite generacion NR OFDM y se continua con validacion BER/throughput.');
    end
catch ME
    disp('Error en seccion 5G Toolbox. Se continua con simulacion digital base.');
    disp(ME.message);
end

%% 5. SIMULACION BER Y THROUGHPUT VS SNR
BER = zeros(numel(mods), numel(SNR_dB));
Throughput_norm = zeros(numel(mods), numel(SNR_dB));

for m = 1:numel(Mlist)
    M = Mlist(m);
    k = log2(M);
    bitsTx = randi([0 1], Nbits, 1);
    bitsTx = bitsTx(1:floor(numel(bitsTx)/k)*k);

    % Modulacion
    if hasComm
        symTx = qammod(bitsTx, M, 'InputType','bit', 'UnitAveragePower', true);
    else
        % Fallback solo para QPSK si no hay Communications Toolbox
        if M ~= 4
            BER(m,:) = NaN;
            Throughput_norm(m,:) = NaN;
            continue;
        end
        b = reshape(bitsTx, 2, []).';
        symTx = ((2*b(:,1)-1) + 1j*(2*b(:,2)-1))/sqrt(2);
    end

    for s = 1:numel(SNR_dB)
        snrLin = 10^(SNR_dB(s)/10);
        noiseVar = 1/snrLin;
        noise = sqrt(noiseVar/2)*(randn(size(symTx)) + 1j*randn(size(symTx)));
        symRx = symTx + noise;

        % Demodulacion
        if hasComm
            bitsRx = qamdemod(symRx, M, 'OutputType','bit', 'UnitAveragePower', true);
        else
            bitsRxMat = [real(symRx)>0, imag(symRx)>0];
            bitsRx = reshape(bitsRxMat.', [], 1);
        end

        nErr = sum(bitsTx ~= bitsRx(1:numel(bitsTx)));
        BER(m,s) = nErr/numel(bitsTx);

        % Throughput normalizado: bits correctos por simbolo relativo a modulacion
        Throughput_norm(m,s) = k*(1 - BER(m,s));
    end
end

%% 6. LATENCIA DE TRANSMISION DE MENSAJE V2X SEGUN THROUGHPUT
% Modelo simplificado: tiempo_tx = payload / capacidad_efectiva.
% Para escala practica se asume un recurso asignado equivalente de 1 Mbps por bit/s/Hz normalizado.
baseRate_per_efficiency = 1e6; % bps por unidad de throughput normalizado
Latency_ms = zeros(size(Throughput_norm));
for m = 1:numel(Mlist)
    for s = 1:numel(SNR_dB)
        effectiveRate = Throughput_norm(m,s) * baseRate_per_efficiency;
        if effectiveRate > 0
            Latency_ms(m,s) = (payload_bits/effectiveRate)*1000;
        else
            Latency_ms(m,s) = Inf;
        end
    end
end

%% 7. TABLA DE VALIDACION EN SNR CLAVE
snr_eval = [0 10 20 30];
rows = [];
mod_col = strings(0,1); snr_col = []; ber_col = []; thr_col = []; lat_col = [];
for m = 1:numel(mods)
    for s = 1:numel(snr_eval)
        idx = find(SNR_dB == snr_eval(s), 1);
        if isempty(idx), continue; end
        mod_col(end+1,1) = string(mods{m}); %#ok<SAGROW>
        snr_col(end+1,1) = SNR_dB(idx); %#ok<SAGROW>
        ber_col(end+1,1) = BER(m,idx); %#ok<SAGROW>
        thr_col(end+1,1) = Throughput_norm(m,idx); %#ok<SAGROW>
        lat_col(end+1,1) = Latency_ms(m,idx); %#ok<SAGROW>
    end
end
TablaValidacion = table(mod_col, snr_col, ber_col, thr_col, lat_col, ...
    'VariableNames', {'Modulacion','SNR_dB','BER','Throughput_Normalizado_bitsPorSimbolo','Latencia_Tx_ms'});

disp('Tabla de validacion BER/throughput/latencia:');
disp(TablaValidacion);

%% 8. GRAFICAS
figure('Name','Escenario 3 - BER vs SNR');
semilogy(SNR_dB, BER(1,:), '-o', 'LineWidth', 2); hold on;
semilogy(SNR_dB, BER(2,:), '-s', 'LineWidth', 2);
semilogy(SNR_dB, BER(3,:), '-^', 'LineWidth', 2);
grid on;
xlabel('SNR (dB)');
ylabel('BER');
title('Escenario 3: BER vs SNR en enlace digital 5G NR V2X');
legend(mods, 'Location','southwest');

figure('Name','Escenario 3 - Throughput normalizado vs SNR');
plot(SNR_dB, Throughput_norm(1,:), '-o', 'LineWidth', 2); hold on;
plot(SNR_dB, Throughput_norm(2,:), '-s', 'LineWidth', 2);
plot(SNR_dB, Throughput_norm(3,:), '-^', 'LineWidth', 2);
grid on;
xlabel('SNR (dB)');
ylabel('Throughput normalizado (bits/simbolo)');
title('Escenario 3: throughput normalizado vs SNR para V2X 5G');
legend(mods, 'Location','best');

figure('Name','Escenario 3 - Latencia de transmision vs SNR');
plot(SNR_dB, Latency_ms(1,:), '-o', 'LineWidth', 2); hold on;
plot(SNR_dB, Latency_ms(2,:), '-s', 'LineWidth', 2);
plot(SNR_dB, Latency_ms(3,:), '-^', 'LineWidth', 2);
grid on;
xlabel('SNR (dB)');
ylabel('Latencia estimada de transmision (ms)');
title('Escenario 3: latencia estimada para mensaje V2X de seguridad');
legend(mods, 'Location','best');

figure('Name','Escenario 3 - Doppler vs velocidad');
plot(vel_kmh, fd_Hz, '-o', 'LineWidth', 2);
grid on;
xlabel('Velocidad del vehiculo (km/h)');
ylabel('Desplazamiento Doppler aproximado (Hz)');
title('Escenario 3: efecto de movilidad vehicular en enlace 5G V2X');

%% 9. EXPORTAR RESULTADOS
writetable(TablaValidacion, 'escenario3_validacion_5g_nr_v2x.csv');
writetable(TablaDoppler, 'escenario3_doppler_movilidad_v2x.csv');
