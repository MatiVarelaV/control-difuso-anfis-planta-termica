clear all
close all
% Funciones para X1 (0-100%)
% Ejemplo Funcion sigmoidal A11
x1=0:1:100;% Rango X1
c11=0;     % Centro del sigmoide
s11=33.33; % Varianza
A11= exp(-(x1-c11).^2/(2*s11^2));
subplot(221),plot(x1,A11,'r'),hold
title('funcion Ua(x1)'),ylabel('Ua1'),xlabel('Yk1[%]')
% Ejemplo Funcion sigmoidal A12
c12=100;   % Centro del sigmoide
s12=33.33; % Varianza
A12= exp(-(x1-c12).^2/(2*s12^2));
plot(x1,A12,'g')
%%
% Funciones para X2 (0-100%)
% Ejemplo Funcion sigmoidal A21
x2=0:1:100; % Rango X2
c21=0;      % Centro del sigmoide
s21=33.33;  % Varianza
A21= exp(-(x2-c21).^2/(2*s21^2));
subplot(222),plot(x2,A21,'r'),hold
title('funcion Ua(x2)'),ylabel('Ua2'),xlabel('Uk1[%]')
% %
% Ejemplo Funcion sigmoidal A22
c22=100;    % Centro del sigmoide
s22=33.33;  % Varianza
A22= exp(-(x2-c22).^2/(2*s22^2));
plot(x2,A22,'g')
%%
% parametros del proceso
tau=5.0; % constante de tiempo
k=1.2;   % Ganancia del sistema
t0=1;    % tiempo de muestreo
a1=exp(-t0/tau); % A(z-1) polinomio autoregresivo
b1=k*(1-a1);     % B(z-1) polinomio media movil
y(1)=1; 
% u(1:9)=1;
% u(10:100)=55;
% inicializa prbs : pseudo random bits sequence
for  i=1:7,
	sh(i)=1.0;		% inicializa palabra prbs
end
umax = 55;		% Salida máxima para prbs
umin =    0;	% Salida mínima para prbs
tf	= 128;			% tiempo final de simulación
act_prbs=1;	% carga periodo de actualización de prbs
delta=1;
t=0:1:tf;
stp=0;
for i=1:tf
    stp = stp + 1;				% incrementa puntero cálculo
	act_prbs= act_prbs-1;   % decrementar contador de periodo
    % Genera PRBS
	if act_prbs <=0
		act_prbs =delta; % carga valor de periodo de prbs
		s=sh(7)+sh(6);
		if s >=1.5 s=0; end
		for j=2:7,
			jm=8-j;
			sh(jm+1)=sh(jm);
		end
		sh(1)=s;
		u(stp)=s*(umax-umin)+umin; % genera salida prbs
    else
        u(stp)=uvar(stp-1);
    end
end
%%
%loop
for i=2:tf
    % Genera datos del proceso (mediciones)
    y(i)=a1*y(i-1)+b1*u(i-1)+5*randn;
    % Layer 1 y 2: Fuzificación de la variables de entrada
    % Calcula grado pertenencia a Aij para x1
    x1e=y(i-1);
    A11e= exp(-(x1e-c11).^2/(2*s11^2));
    subplot(221),plot(x1e,A11e,'*r');
    A12e= exp(-(x1e-c12).^2/(2*s12^2));
    subplot(221),plot(x1e,A12e,'*g');
    % Calcula grado pertenencia a Aij para x2
    x2e=u(i-1);  
    A21e= exp(-(x2e-c21).^2/(2*s21^2));
    subplot(222),plot(x2e,A21e,'*r');
    A22e= exp(-(x2e-c22).^2/(2*s22^2));
    subplot(222),plot(x2e,A22e,'*g');
    %Layer 3: Calculo de U1 y U2
    U1=A11e*A21e;
    U2=A12e*A22e;

    % Layer 4: Normalización
    Un1=U1/(U1+U2);
    Un2=U2/(U1+U2);

    % Layer 5: Calculo de valores consecuentes ponderados
    %
    % Layer 6: calculo del valor inferido final
    % ye= Un1*f1+Un2*f2;

    % guardar valores
    w1(i,1)=x1e;
    w2(i,1)=x2e;
    w3(i,1)=y(i);
    u1t(i,1)=Un1;
    u2t(i,1)=Un2; 
    u1tx1(i,1)=Un1*x1e;
    u1tx2(i,1)=Un1*x2e;
    u2tx1(i,1)=Un2*x1e;
    u2tx2(i,1)=Un2*x2e;    
end
%%
figure(1)
subplot(234),plot(w1),ylabel('x1e')
subplot(235),plot(w2),ylabel('x2e')
subplot(236),plot(w3),ylabel('y')
figure(2), plot(y,'b'),hold
%% Entrenamiento: Obtención de parametros a partir de data simulada
ti=5;
tf=length(u);
M=[u1t(ti:tf,1) u1tx1(ti:tf,1) u1tx2(ti:tf,1) u2t(ti:tf,1) u2tx1(ti:tf,1) u2tx2(ti:tf,1)];
%A=inv(M'*M)*M'*w3(ti:tf,1); % Minimos cuadrados Batch [a01 a11 a21 a02 a12 a22]
A=(M'*M)\M'*w3(ti:tf,1); % Minimos cuadrados Batch [a01 a11 a21 a02 a12 a22]
% Graficamos la función
M=[u1t u1tx1 u1tx2 u2t u2tx1 u2tx2];
ye=M*A;
plot(ye,'r'),legend('ym','ye')

