% MT417 P10(a) - Select the ORIGINAL CSV from one completed ESP32 test.
% WAV and TXT must have the same basename and be in the same folder.
clear; clc;
[f,p]=uigetfile('*.CSV','Selecciona P10Axx.CSV');
if isequal(f,0), return; end
[~,base]=fileparts(f);
T=readtable(fullfile(p,f));
meta=fileread(fullfile(p,[base '.TXT']));
get=@(k) str2double(regexp(meta,['(?m)^' k '=([^\r\n]+)'],'tokens','once'));
fs=get('fs'); B=get('block_bytes'); pool=get('pool_blocks');
assert(get('valid')==1 && get('csv_ok')==1,'Prueba no valida: revisar TXT.');
assert(fs==44100 && B==4096 && get('seconds')==60,'Configuracion distinta a la prevista.');
assert(get('read_errors')==0 && get('dma_overflows')==0 && get('pool_full')==0,'Perdida de datos.');
R=2*fs; N=60*fs; K=ceil(2*N/B);
assert(height(T)==K && all(T.block==(1:K)'),'Faltan bloques o hay duplicados.');
assert(sum(T.pcm_bytes)==2*N && all(T.pcm_bytes(1:end-1)==B) && T.pcm_bytes(end)==4064,'Numero de muestras incorrecto.');
assert(all(T.total_us==T.write_us+T.flush_us),'Tiempos inconsistentes.');
assert(get('captured_samples')==N && get('written_pcm_bytes')==2*N && get('blocks')==K,'Resumen inconsistente.');
wav=fullfile(p,[base '.WAV']); info=audioinfo(wav);
assert(info.SampleRate==fs && info.NumChannels==1 && info.BitsPerSample==16 && info.TotalSamples==N,'Formato WAV incorrecto.');
finfo=dir(wav); assert(finfo.bytes==512+K*B,'Tamano WAV incorrecto.');
[x,~]=audioread(wav); assert(numel(x)==N && all(isfinite(x)),'WAV no decodificable.');
L=T.total_us/1000; maxms=max(L); sorted=sort(L); p95=sorted(ceil(.95*K)); p99=sorted(ceil(.99*K));
assert(abs(maxms-get('max_total_us')/1000)<1e-9,'Maximo inconsistente.');
assert(get('max_pool_used')>=max(T.pool_used) && get('max_pool_used')<=pool,'Ocupacion inconsistente.');
ideal=ceil(R*maxms/1000); nLatency=ceil(1.5*R*maxms/1000/B)+2;
nRec=max(nLatency,get('max_pool_used')+1); rec=nRec*B;
% This is a conservative estimate, not a guarantee against repeated stalls.
% Validate with another run and no overflows, after selecting an actual pool.
meanms=mean(L); serviceRate=K*B/(sum(L)/1000); blockms=1000*B/R;
S=table(fs,N,N/fs,finfo.bytes,K,meanms,median(L),p95,p99,maxms,blockms,serviceRate,ideal,get('max_pool_used'),pool,nRec,rec,get('clips'),get('capture_wall_us')/1e6, ...
 'VariableNames',{'fs_Hz','samples','duration_s','file_bytes','blocks','mean_ms','median_ms','p95_ms','p99_ms','max_ms','block_period_ms','service_bytes_s','min_stall_bytes','peak_pool_used','pool_blocks','recommended_blocks','recommended_bytes','clips','capture_wall_s'});
disp(S); if rec>pool*B, warning('Recomendacion mayor al pool usado: revisar SRAM y repetir.'); end
out=fullfile(p,'procesados'); if ~exist(out,'dir'),mkdir(out);end
writetable(S,fullfile(out,'P10a_resumen.csv'));
figure('Color','w'); plot(T.t_us/1e6,L,'LineWidth',0.8); hold on; yline(blockms,'--','Periodo del bloque'); grid on; xlabel('Tiempo desde inicio (s)'); ylabel('Latencia write + flush (ms)'); title('P10(a) - Latencia de escritura microSD');
exportgraphics(gcf,fullfile(out,'P10a_latencia_matlab.pdf'),'ContentType','vector');
figure('Color','w'); stairs(T.t_us/1e6,T.pool_used); hold on; yline(pool,'--','Capacidad'); grid on; xlabel('Tiempo desde inicio (s)'); ylabel('Bloques ocupados'); title('P10(a) - Ocupacion del buffer al escribir');
exportgraphics(gcf,fullfile(out,'P10a_ocupacion_matlab.pdf'),'ContentType','vector');
fprintf('\nWAV validado. RMS normalizado=%.6g, pico=%.6g\n',sqrt(mean(x.^2)),max(abs(x)));
fprintf('Buffer recomendado preliminar: %d bloques, %d bytes. Validar en ESP32.\n',nRec,rec);
% Optional: use soundsc(x,fs) for listening (does not change the saved WAV).
