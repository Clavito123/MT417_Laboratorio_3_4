function [pcm_out, st] = polyphase_synthesis(S, st, cfg)
% POLYPHASE_SYNTHESIS Reconstruye 576 muestras PCM a partir de S (18x32)
    pcm_out = zeros(576, 1);
    V = st.fifo_syn;          % 1024x1
    D = 32 * cfg.C;           % Ventana de sintesis (512x1)
    for step = 1:18
        % Desplazar FIFO V 64 posiciones e insertar N_syn * S(step,:)'
        V = [cfg.N_syn * S(step, :).'; V(1:960)];
        % Construir vector U (512x1) alternando bloques de 32 de V
        U = zeros(512, 1);
        for i = 0:7
            U(64*i + (1:32))  = V(128*i + (1:32));
            U(64*i + (33:64)) = V(128*i + (97:128));
        end
        W = U .* D;
        pcm_out((step-1)*32 + (1:32)) = sum(reshape(W, 32, 16), 2);
    end
    st.fifo_syn = V;
end