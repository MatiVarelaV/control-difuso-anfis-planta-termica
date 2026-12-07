close all
axis([-700 700 -700 700 0 700 ]),
xlabel('Eje X');
ylabel('Eje Y');
zlabel('Eje Z');
hold;
%define la plano base
a=150;
b=350;
c=0;
x0=[ a -a -a  a];
y0=[ b  b -b -b];
z0=[ c  c  c  c];
w0=[ 1  1  1  1];
fill3(x0,y0,z0,'k');
% define circunferencia de la base
ndiv=4;
radio1=90.90;
radio2=86.26;
offset=193;
x1=radio1*cos(0:(2*pi/ndiv):2*pi);
y1=radio1*sin(0:(2*pi/ndiv):2*pi);
z1=radio1*zeros(ndiv+1,1)';
x2=radio2*cos(0:(2*pi/ndiv):2*pi);
y2=radio2*sin(0:(2*pi/ndiv):2*pi);
z2=offset*ones(ndiv+1,1)';
for i=1:ndiv,
   fill3([x1(i) x2(i) x2(i+1) x1(i+1)],[y1(i) y2(i) y2(i+1) y1(i+1)],[z1(i) z2(i) z2(i+1) z1(i+1)],'c');
end  
view([112.5,30]);