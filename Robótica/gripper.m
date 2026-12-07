function out=Gripper(T,o)
% define parametros del codo
a=151;   % largo del segmento
b=75.5;  % comienzo base gripper
c=20.0;  % ancho de la base gripper
d=15.0;	% ancho del gripper
sw=0;
% dibuja segmento fondo
w(1,:)=[  c -c -c  c]; % datos para x
w(2,:)=[ -c -c  c  c]; % datos para y
w(3,:)=[ -a -a -a -a]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w1=T*w;
fill3(w1(1,1:4),w1(2,1:4),w1(3,1:4),'g');

% dibuja segmento origen del gripper
w(1,:)=[ -c   -c     c     c  ]; % datos para x
w(2,:)=[  c   -c    -c     c  ]; % datos para y
w(3,:)=[ -a+b -a+b  -a+b  -a+b]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w2=T*w;
fill3(w2(1,1:4),w2(2,1:4),w2(3,1:4),'g');
% dibuja segmento tapa superior
w(1,:)=[ -c -c  c  c]; % datos para x
w(2,:)=[  c  c  c  c]; % datos para y
w(3,:)=[ -a  -a+b  -a+b  -a]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w3=T*w;
fill3(w3(1,1:4),w3(2,1:4),w3(3,1:4),'g');
% dibuja segmento tapa inferior
w(1,:)=[ -c -c  c  c]; % datos para x
w(2,:)=[ -c -c -c -c]; % datos para y
w(3,:)=[  -a  -a+b  -a+b  -a]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w4=T*w;
fill3(w4(1,1:4),w4(2,1:4),w4(3,1:4),'g');
% dibuja segmento tapa lateral izquierda
w(1,:)=[  c c  c c]; % datos para x
w(2,:)=[  -c  -c  c c]; % datos para y
w(3,:)=[ -a  -a+b -a+b  -a]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w5=T*w;
fill3(w5(1,1:4),w5(2,1:4),w5(3,1:4),'g');
% dibuja segmento tapa lateral derecha
w(1,:)=[  -c  -c  -c  -c]; % datos para x
w(2,:)=[ -c  -c c c]; % datos para y
w(3,:)=[  -a  -a+b  -a+b  -a]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w5=T*w;
fill3(w5(1,1:4),w5(2,1:4),w5(3,1:4),'g');

% dibuja plano del fondo del gripper
w(1,:)=[ -o -o  o  o]; % datos para x
w(2,:)=[  d -d -d  d]; % datos para y
w(3,:)=[ -a+b  -a+b  -a+b  -a+b]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w6=T*w;
fill3(w6(1,1:4),w6(2,1:4),w6(3,1:4),'g');

% dibuja plano izquierdo del gripper
w(1,:)=[ -o -o -o -o]; % datos para x
w(2,:)=[  d d -d -d]; % datos para y
w(3,:)=[  -a+b  0  0  -a+b]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w7=T*w;
fill3(w7(1,1:4),w7(2,1:4),w7(3,1:4),'g');
% dibuja plano derecho del gripper
w(1,:)=[  o  o  o  o]; % datos para x
w(2,:)=[  d d -d -d]; % datos para y
w(3,:)=[  -a+b  0  0  -a+b]; % datos para z
w(4,:)=[  1  1  1  1]; % 
w8=T*w;
fill3(w8(1,1:4),w8(2,1:4),w8(3,1:4),'g');

