function out=link1(T)
% define parametros del codo
a=220; % largo del segmento
b=35;  % ancho
c=100; % desface del segmento
% dibuja segmento 
w(1,:)=[ -a  0  0  -a]; % datos para x
w(2,:)=[ -b -b  b   b]; % datos para y
w(3,:)=[ -c -c -c  -c]; % datos para z
w(4,:)=[ 1  1  1  1]; % 
w1=T*w;
fill3(w1(1,1:4),w1(2,1:4),w1(3,1:4),'y');
w(1,:)=[ -a  0  0  -a]; % datos para x
w(2,:)=[ -b -b  b   b]; % datos para y
w(3,:)=[  c  c  c   c]; % datos para z
w(4,:)=[  1  1  1   1]; % 
w2=T*w;
fill3(w2(1,1:4),w2(2,1:4),w2(3,1:4),'y');