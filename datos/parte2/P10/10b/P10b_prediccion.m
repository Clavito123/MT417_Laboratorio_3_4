function T = P10b_prediccion(wav, intervalos, etiquetas)
% P10b_prediccion('P10A00.WAV',[0 60;10 30;30 50], ...
%    {'Grabacion completa','Intervalo 10-30 s','Intervalo 30-50 s'})
% Etiquetar voz/musica solo tras escuchar y confirmar los intervalos.
if nargin<1
    [f,p]=uigetfile({'*.wav;*.WAV','Audio WAV'});
    if isequal(f,0), T=table(); return; end
    wav=fullfile(p,f);
end
[x,fs]=audioread(wav); x=mean(x,2);
if nargin<2, intervalos=[0 numel(x)/fs]; end
if nargin<3, etiquetas=compose('Intervalo %d',(1:size(intervalos,1))'); end
etiquetas=string(etiquetas(:));
assert(size(intervalos,2)==2 && numel(etiquetas)==size(intervalos,1));
assert(all(intervalos(:,1)>=0 & intervalos(:,2)>intervalos(:,1) & intervalos(:,2)<=numel(x)/fs));
rho=zeros(size(intervalos,1),1);
for k=1:numel(rho)
    i=round(intervalos(k,1)*fs)+1; j=round(intervalos(k,2)*fs);
    z=x(i:j); z=z-mean(z); E=sum(z.^2);
    assert(numel(z)>1 && E>0,'Intervalo sin varianza o demasiado corto.');
    rho(k)=sum(z(1:end-1).*z(2:end))/E;
end
Gpopt=1./(1-rho.^2); Gpima=1./(2*(1-rho));
T=table(etiquetas,intervalos(:,1),intervalos(:,2),rho,Gpopt,Gpima,10*log10(Gpopt),10*log10(Gpima), ...
 'VariableNames',{'Senal','Inicio_s','Fin_s','rho1','Gp_opt','Gp_IMA','Gp_opt_dB','Gp_IMA_dB'});
disp(T); [p,n]=fileparts(wav); writetable(T,fullfile(p,[n '_P10b_prediccion.csv']));
end
