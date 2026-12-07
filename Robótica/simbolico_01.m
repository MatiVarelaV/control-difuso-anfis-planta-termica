% Obtencion de parametros sistema 1º orden en forma simbolica
clear all;
close all;
%============================================
%Definicion de matrices y estructura del test
%============================================
% matriz de Cero a Uno
c1 = sym('c1','real');       
s1 = sym('s1','real');
d1 = sym('d1','real');
a1 = sym('a1','real');

A01= [ c1   0 -s1  a1*c1;
       s1   0  c1  a1*s1;
        0  -1  0   d1;
        0   0  0   1];
% matriz de Uno a dos
c2 = sym('c2','real');       
s2 = sym('s2','real');
a2 = sym('a2','real');

A12= [ c2 -s2  0 a2*c2;
       s2  c2  0 a2*s2;
       0   0   1   0;
       0   0   0   1];
% matriz de dos a tres
c3 = sym('c3','real');       
s3 = sym('s3','real');
a3 = sym('a3','real');

A23= [ c3 -s3  0 a3*c3;
       s3  c3  0 a3*s3;
       0   0   1   0;
       0   0   0   1];   

% matriz de tres a cuatro
c4 = sym('c4','real');       
s4 = sym('s4','real');
a4 = sym('a4','real');

A34= [ c4  0  -s4  0;
       s3  0   c4  0;
       0   -1   0  0;
       0   0    0  1]; 
   
% matriz de cutro a cinco
c5 = sym('c5','real');       
s5 = sym('s5','real');
d5 = sym('d5','real');
a5 = sym('a5','real');

A45= [ c5 -s5  0   0;
       s5  c5  0   0;
       0   0   1   d5;
       0   0   0   1];   

A05=A01*A12*A23*A34*A45;

t1			=input(' ingrese base  (theta1[grad]) =');
t2			=input(' ingrese hombro(theta2[grad]) =');
t3			=input(' ingrese codo  (theta3[grad]) =');
t3			=t3-t2;
t4			=input(' ingrese pitch (theta4[grad]) =');
t4			=t4-t3-t2;
t5		    =input(' ingrese roll  (theta5[grad]) =');

theta1	=t1*pi/180;
theta2	=t2*pi/180;
theta3	=t3*pi/180;
theta4	=t4*pi/180;
theta5	=t5*pi/180;

a1	=16;
a2	=220;
a3	=220;
d1  =340 ;
d5  =151;

% evalua expresion

c1=cos(theta1); s1=sin(theta1);
c2=cos(theta2); s2=sin(theta2);
c3=cos(theta3); s3=sin(theta3);
c4=cos(theta4); s4=sin(theta4);
c5=cos(theta5); s5=sin(theta5);

T05=eval(A05);


