close all
clear all
thetai=sym('thetai'); % Rotación alrededor del eje Z
ci=cos(thetai);
si=sin(thetai);
ai=sym('ai');  % Desplazamiento en X
di=sym('di');  % Desplazamiento en Z
alphai=sym('alphai'); % Rotación en X
ca=cos(alphai);
sa=sin(alphai);
Tzdi=[1 0 0 0;
         0 1 0 0;
         0 0 1 di;
         0 0 0 1];
Rz=[ci -si 0  0;
       si  ci 0 0;
       0   0 1 0;
       0   0 0 1];  
Txai=[1 0 0 ai;
         0 1 0 0;
         0 0 1 0;
         0 0 0 1];  
Rx=[ 1  0    0  0;
        0 ca -sa 0;
        0 sa  ca 0;
        0  0   0 1];
 dh=Tzdi*Rz*Txai*Rx;
 %%
% Plotea el sistema de Origen
lg=100;
figure, hold on, view([145,20]),grid on, 
axis([-800 800 -800 800 0 900]);
v0x=[lg; 0; 0; 1];
v0y=[0; lg; 0; 1];
v0z=[0; 0; lg; 1];
plot3([ 0 v0x(1)],[0 v0x(2)],[0 v0x(3)],'r') % plotea eje X
plot3([ 0 v0y(1)],[0 v0y(2)],[0 v0y(3)],'g') % plotea eje Y
plot3([ 0 v0z(1)],[0 v0z(2)],[0 v0z(3)],'b') % plotea eje Z
%%
% define parametros para primer sistema de referencia 0 a 1
thetai=0;
di=340;
alphai=-pi/2;
ai=16;
% evalua parametros par esta definición
dh01=eval(dh)
% Grafica primera transformacion base al hombro
v1x=dh01*v0x;
v1y=dh01*v0y;
v1z=dh01*v0z;
plot3([ dh01(1,4) v1x(1)],[dh01(2,4) v1x(2)],[dh01(3,4) v1x(3)],'r') % plotea eje X
plot3([ dh01(1,4) v1y(1)],[dh01(2,4) v1y(2)],[dh01(3,4) v1y(3)],'g') % plotea eje Y
plot3([ dh01(1,4) v1z(1)],[dh01(2,4) v1z(2)],[dh01(3,4) v1z(3)],'b') % plotea eje Z
%%
% Grafica segunda transformacion hombro al codo
thetai=0;     
di=0;
alphai=0;
ai=220;
dh02=dh01*eval(dh) % Multiplica 0A1 y 1A2
v2x=dh02*v0x;
v2y=dh02*v0y;
v2z=dh02*v0z;
plot3([ dh02(1,4) v2x(1)],[dh02(2,4) v2x(2)],[dh02(3,4) v2x(3)],'r') % plotea eje X
plot3([ dh02(1,4) v2y(1)],[dh02(2,4) v2y(2)],[dh02(3,4) v2y(3)],'g') % plotea eje Y
plot3([ dh02(1,4) v2z(1)],[dh02(2,4) v2z(2)],[dh02(3,4) v2z(3)],'b') % plotea eje Z
%%
% Grafica 3 transformacion codo a la muñeca (pitch)
thetai=0;     
di=0;
alphai=0;
ai=220;
dh03=dh02*eval(dh) % Multiplica 0A1, 1A2 y 2A3
v3x=dh03*v0x;
v3y=dh03*v0y;
v3z=dh03*v0z;
plot3([ dh03(1,4) v3x(1)],[dh03(2,4) v3x(2)],[dh03(3,4) v3x(3)],'r') % plotea eje X
plot3([ dh03(1,4) v3y(1)],[dh03(2,4) v3y(2)],[dh03(3,4) v3y(3)],'g') % plotea eje Y
plot3([ dh03(1,4) v3z(1)],[dh03(2,4) v3z(2)],[dh03(3,4) v3z(3)],'b') % plotea eje Z
%%
% Grafico 4 transformación Roll
% 
thetai=0;     
di=0;
alphai=-pi/2;
ai=0;
dh04=dh03*eval(dh) % Multiplica 0A1, 1A2 y 2A3
v4x=dh04*v0x;
v4y=dh04*v0y;
v4z=dh04*v0z;
plot3([ dh04(1,4) v4x(1)],[dh04(2,4) v4x(2)],[dh04(3,4) v4x(3)],'r') % plotea eje X
plot3([ dh04(1,4) v4y(1)],[dh04(2,4) v4y(2)],[dh04(3,4) v4y(3)],'g') % plotea eje Y
plot3([ dh04(1,4) v4z(1)],[dh04(2,4) v4z(2)],[dh04(3,4) v4z(3)],'b') % plotea eje Z
%%
% Grafico 5 transformación Roll a gripper
% 
thetai=0;     
di=151;
alphai=0;
ai=0;
dh05=dh04*eval(dh) % Multiplica 0A1, 1A2 y 2A3
v5x=dh05*v0x;
v5y=dh05*v0y;
v5z=dh05*v0z;
plot3([ dh05(1,4) v5x(1)],[dh05(2,4) v5x(2)],[dh05(3,4) v5x(3)],'r') % plotea eje X
plot3([ dh05(1,4) v5y(1)],[dh05(2,4) v5y(2)],[dh05(3,4) v5y(3)],'g') % plotea eje Y
plot3([ dh05(1,4) v5z(1)],[dh05(2,4) v5z(2)],[dh05(3,4) v5z(3)],'b') % plotea eje Z

