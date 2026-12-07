function [st]=sendm45(np4,np5,ptr)
% ajusta el numero de pasos al entero más cercano
	np4=round(np4);
	nm4=round(4);
	if sign(np4) == 1,
		signo4 = '+';
	else
		signo4 = '-';
   end
   
	np5=round(np5);
	nm5=round(5);
	if sign(np5) == 1,
		signo5 = '+';
	else
		signo5 = '-';
	end
   
% Genera el String de comando Motor 4
	np4=abs(np4);
	n4=fix(np4./1000);
	np4=rem(np4,1000);
	n3=fix(np4./100);
	np4=rem(np4,100);
	n2=fix(np4./10);
	np=rem(np4,10);

msg4=[ int2str(abs(int2str(nm4))) ',' int2str(abs('M')) ',' int2str(abs(signo4)) ',' int2str(abs(int2str(n4))) ',' int2str(abs(int2str(n3))) ',' int2str(abs(int2str(n2))) ',' int2str(abs(int2str(np))) ',13' ];

% Genera el String de comando Motor 5
	np5=abs(np5);
	n4=fix(np5./1000);
	np5=rem(np5,1000);
	n3=fix(np5./100);
	np5=rem(np5,100);
	n2=fix(np5./10);
	np=rem(np5,10);

msg5=[ int2str(abs(int2str(nm5))) ',' int2str(abs('M')) ',' int2str(abs(signo5)) ',' int2str(abs(int2str(n4))) ',' int2str(abs(int2str(n3))) ',' int2str(abs(int2str(n2))) ',' int2str(abs(int2str(np))) ',13' '' ];

msgt=[ '' '[SENDOUT(' msg4 ',' msg5 ')]' '' ];
msgt = mat2str(msgt);	

% Inicializa comunicación con Winwedge
	chn = ddeinit('winwedge',ptr);
% Envia mensaje a puerta serial
	rc = ddeexec(chn,msgt);
% Termina comunicacion dde
	rc = ddeterm(chn);
% fin
	st  = rc;
