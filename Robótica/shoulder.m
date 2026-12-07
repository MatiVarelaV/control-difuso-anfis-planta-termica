function out=shoulder(T)
% define parametros del hombro
% define base del hombro
a=101.0;
b=340-193;
c=102.0;
% dibuja base
w(1,:)=[ a -a -a  a]; % datos para x
w(2,:)=[ b  b  b  b]; % datos para y
w(3,:)=[ c  c -c -c]; % datos para z
w(4,:)=[ 1  1  1  1]; % 
w1=T*w;
fill3(w1(1,1:4),w1(2,1:4),w1(3,1:4),'y');
% dibuja tapa izquierda
a=101.0;
b=340-193;
c=102.0;
d=55;
e=162;
% dibuja lado izquierdo
wl(1,:)=[ a  a   d   -a   -a ]; % datos para x
wl(2,:)=[ b  b-d b-e  b-e  b ]; % datos para y
wl(3,:)=[ c  c   c    c    c ]; % datos para z
wl(4,:)=[ 1  1   1    1    1 ]; % 
w2=T*wl;
fill3(w2(1,1:5),w2(2,1:5),w2(3,1:5),'y');
% dibuja lado derecho
wl(1,:)=[  a  a   d   -a   -a ]; % datos para x
wl(2,:)=[  b  b-d b-e  b-e  b ]; % datos para y
wl(3,:)=[ -c -c  -c   -c   -c ]; % datos para z
wl(4,:)=[  1  1   1    1    1 ]; % 
w3=T*wl;
fill3(w3(1,1:5),w3(2,1:5),w3(3,1:5),'y');
