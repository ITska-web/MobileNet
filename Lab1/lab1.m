% y(t) = 2*sin(2*pi*f*t + pi/6), f = 5 Гц
clear; clc; close all;

%% Генерация и визуализация непрерывного сигнала
A   = 2;
f   = 5;
phi = pi/6;

t_cont = linspace(0, 1, 10000);
y_cont = A*sin(2*pi*f*t_cont + phi);

figure('Name','Непрерывный сигнал');
plot(t_cont, y_cont, 'b-', 'LineWidth', 1.2);
xlabel('t, с'); ylabel('y(t)'); grid on;
title('y(t) = 2 sin(2\pi\cdot 5 t + \pi/6)');
legend('y(t)');

%% Максимальная частота в спектре
f_max = f;
fprintf('f_max = %.2f Гц\n', f_max);

%% Минимальная частота дискретизации
fs_min = 2*f_max;
fprintf('f_s,min = %.2f Гц\n', fs_min);

%% Оцифровка с fs = 10 Гц
fs = 10;
T_total = 1.0;
N = round(fs*T_total);
n = 0:N-1;
t_samp = n/fs;
y_samp = A*sin(2*pi*f*t_samp + phi);

fprintf('N = %d отсчетов\n', N);
disp('t_samp ='); disp(t_samp);
disp('y_samp ='); disp(y_samp);

%% Прямое ДПФ и объём памяти
Y = fft(y_samp);
freqs = (0:N-1)*(fs/N);
Y_amp = abs(Y)/N;

figure('Name','Спектр при fs=10 Гц');
stem(freqs, Y_amp, 'filled');
xlabel('f, Гц'); ylabel('|Y|/N'); grid on;
title('Амплитудный спектр (ДПФ, f_s = 10 Гц)');

mem_float64 = N*8;
mem_float32 = N*4;
mem_int16   = N*2;
fprintf('память float64 = %d байт, float32 = %d байт, int16 = %d байт\n', ...
        mem_float64, mem_float32, mem_int16);

[pk, idx] = max(Y_amp);
width_3dB = 0;
fprintf('Пункт 5: пик на %.2f Гц, ширина спектра ~ %.2f Гц\n', freqs(idx), width_3dB);

%% Восстановление сигнала
figure('Name','Восстановление при fs=10 Гц');
plot(t_cont, y_cont, 'b-', 'LineWidth', 1.2); hold on;
plot(t_samp, y_samp, 'ro-', 'LineWidth', 1.2, 'MarkerFaceColor','r');
xlabel('t, с'); ylabel('y(t)'); grid on;
title('Оригинал и отсчеты (f_s = 2f = 10 Гц)');
legend('Оригинал','Отсчеты (fs=10 Гц)');

%% Увеличение fs в 4 раза
fs4 = 4*fs;
N4 = round(fs4*T_total);
n4 = 0:N4-1;
t4 = n4/fs4;
y4 = A*sin(2*pi*f*t4 + phi);

Y4 = fft(y4);
freqs4 = (0:N4-1)*(fs4/N4);
Y4_amp = abs(Y4)/N4;

figure('Name','Сигнал при fs=40 Гц');
plot(t_cont, y_cont, 'b-', 'LineWidth', 1.2); hold on;
plot(t4, y4, 'ro-', 'LineWidth', 1.0, 'MarkerFaceColor','r');
xlabel('t, с'); ylabel('y(t)'); grid on;
title('Оригинал и отсчеты (f_s = 40 Гц)');
legend('Оригинал','Отсчеты (fs=40 Гц)');

figure('Name','Спектр при fs=40 Гц');
stem(freqs4, Y4_amp, 'filled');
xlabel('f, Гц'); ylabel('|Y|/N'); grid on;
title('Амплитудный спектр (f_s = 40 Гц)');

fprintf('N = %d, память float64 = %d байт\n', N4, N4*8);

%% Чтение аудиофайла
if isfile('Recording.wav')
    [y, Fs] = audioread('Recording.wav');
    y = y(:,1);
    fprintf('Fs = %d Гц, длина = %d отсчетов\n', Fs, length(y));

    %% Определение частоты дискретизации
    N_samples = length(y);
    duration  = N_samples / Fs;
    Fs_calc   = N_samples / duration;
    fprintf('длительность = %.3f с, Fs_calc = %.1f Гц (Fs из файла = %d Гц)\n', ...
            duration, Fs_calc, Fs);

    %% Прореживание и воспроизведение
    y1 = downsample(y, 10);
    zvuk = audioplayer(y1, Fs/10);
    play(zvuk);
    figure('Name','Прореженный сигнал');
    plot(y1); xlabel('n'); ylabel('y_1[n]'); grid on;
    title('Прореженный сигнал');
    % stop(zvuk) — в командной строке для остановки

    %% ДПФ оригинала и прореженного
    Y_orig = fft(y);
    Y_dec  = fft(y1);

    f_orig = (0:length(y)-1)*(Fs/length(y));
    f_dec  = (0:length(y1)-1)*((Fs/10)/length(y1));

    figure('Name','Спектры оригинала и прореженного');
    subplot(2,1,1);
    plot(f_orig, abs(Y_orig)/length(y)); grid on;
    xlabel('f, Гц'); ylabel('|Y|/N');
    title('Спектр оригинала');
    subplot(2,1,2);
    plot(f_dec, abs(Y_dec)/length(y1)); grid on;
    xlabel('f, Гц'); ylabel('|Y|/N');
    title('Спектр после прореживания x10');
else
    warning('Файл voice.wav не найден');
end

%% Влияние разрядности АЦП

quantize = @(sig, bits) ...
    ( round( (sig - min(sig)) / (max(sig)-min(sig)) * (2^bits-1) ) ...
      / (2^bits-1) * (max(sig)-min(sig)) + min(sig) );

bits_list = [3 4 5 6];
fprintf('\n влияние разрядности АЦП\n');
fprintf('bits |  MAE      |  MSE      | SQNR, дБ\n');
fprintf('-----+-----------+-----------+----------\n');

for b = bits_list
    yq = quantize(y_cont, b);
    mae = mean(abs(y_cont - yq));
    mse = mean((y_cont - yq).^2);
    sqnr = 10*log10(mean(y_cont.^2)/mse);
    fprintf('%4d | %9.5f | %9.5f | %8.2f\n', b, mae, mse, sqnr);
end

yq3 = quantize(y_samp, 3);
Yq3 = fft(yq3);
figure('Name','Спектр квантованного сигнала');
stem(freqs, abs(Yq3)/N, 'filled'); grid on;
xlabel('f, Гц'); ylabel('|Y|/N');
title('Спектр квантованного сигнала');