% Solución Problema Directo Modelo Cinematico
% parámetros del brazo robótico
clear all; % limpia en are de trabajo (workspace)
close all;

t1			=input(' ingrese base  (theta1[grad]) =');
t2			=input(' ingrese hombro(theta2[grad]) =');
t3			=input(' ingrese codo  (theta3[grad]) =');

% traspasa angulo a radianes
theta1	=t1*pi/180; 
theta2	=t2*pi/180;
theta3	=t3*pi/180;

% parametros del modelo
l1			=220;
l2			=180;
l3			=120;

% matriz del hombro respecto a base
rotz  =  [ cos(theta1) -sin(theta1) 0 0;
           sin(theta1)  cos(theta1) 0 0;
             0           0          1 0;
             0           0          0 1];
        
trasz=  [ 1  0 0 0;
          0  1 0 0;
          0  0 1 l1;
          0  0 0 1];       

T1=rotz*trasz;

% Matriz del codo respecto a hombro
roty  =  [ cos(theta2)  0  sin(theta2) 0;
                0       1       0      0;
          -sin(theta2)  0  cos(theta2) 0;            
                0       0       0      1];        
 trasx=  [ 1  0 0 l2;
           0  1 0 0;
           0  0 1 0;
           0  0 0 1];       

T2=roty*trasx;

% Matriz muñeca respecto al codo
roty  =  [ cos(theta3)  0  sin(theta3) 0;
                0       1       0      0;
          -sin(theta3)  0  cos(theta3) 0;            
                0       0       0      1];        
trasx=  [ 1  0 0 l3;
          0  1 0 0;
          0  0 1 0;
          0  0 0 1];       

T3=roty*trasx;

% Calculo de vector de posicion. 
P3=T1*T2*T3;
P2=T1*T2;
P1=T1;

 x=[ 0 P1(1,4) P2(1,4) P3(1,4) ];  
 y=[ 0 P1(2,4) P2(2,4) P3(2,4) ];
 z=[ 0 P1(3,4) P2(3,4) P3(3,4) ];
 
 axis on
 axis([ -300 300 -300 300 0 300]);
 view([112.5,30]), hold
 plot3(x,y,z),
 % plot del eje x1,y1,z1
 x1=P1*[ 0.1*l1;     0;      0; 1];
 y1=P1*[ 0;    0.1*l1;       0; 1];
 z1=P1*[ 0;          0; 0.1*l1; 1];
 plot3([P1(1,4) x1(1)],[P1(2,4) x1(2)],[P1(3,4) x1(3)],'r');
 plot3([P1(1,4) y1(1)],[P1(2,4) y1(2)],[P1(3,4) y1(3)],'g');
 plot3([P1(1,4) z1(1)],[P1(2,4) z1(2)],[P1(3,4) z1(3)],'b');
 
 % plot del eje x2,y2,z2
 x2=P2*[ 0.1*l2;     0;      0; 1];
 y2=P2*[ 0;    0.1*l2;       0; 1];
 z2=P2*[ 0;          0; 0.1*l2; 1];
 plot3([P2(1,4) x2(1)],[P2(2,4) x2(2)],[P2(3,4) x2(3)],'r');
 plot3([P2(1,4) y2(1)],[P2(2,4) y2(2)],[P2(3,4) y2(3)],'g');
 plot3([P2(1,4) z2(1)],[P2(2,4) z2(2)],[P2(3,4) z2(3)],'b');
 
 % plot del eje x3,y3,z3
 x3=P3*[ 0.1*l3;     0;      0; 1];
 y3=P3*[ 0;     0.1*l3;      0; 1];
 z3=P3*[ 0;          0; 0.1*l3; 1];
 plot3([P3(1,4) x3(1)],[P3(2,4) x3(2)],[P3(3,4) x3(3)],'r');
 plot3([P3(1,4) y3(1)],[P3(2,4) y3(2)],[P3(3,4) y3(3)],'g');
 plot3([P3(1,4) z3(1)],[P3(2,4) z3(2)],[P3(3,4) z3(3)],'b');
 grid on
 % 
 xlabel('X'), ylabel('Y'), zlabel('Z')
 