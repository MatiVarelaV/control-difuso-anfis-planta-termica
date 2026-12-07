function [st]=sendmov(nm,np,ptr)
% ajusta el numero de pasos al entero más cercano
	np=round(np);
	nm=round(nm);
	if sign(np) == 1,
		signo = '+';
	else
		signo = '-';
	end
% Genera el String de comando
	np=abs(np);
	n4=fix(np./1000);
	np=rem(np,1000);
	n3=fix(np./100);
	np=rem(np,100);
	n2=fix(np./10);
   np=rem(np,10);
   
msg=[ int2str(abs(int2str(nm))) ',' int2str(abs('M')) ',' int2str(abs(signo)) ',' int2str(abs(int2str(n4))) ',' int2str(abs(int2str(n3))) ',' int2str(abs(int2str(n2))) ',' int2str(abs(int2str(np))) ',13' '' ];
msgt=[ '' '[SENDOUT(' msg ')]' '' ];
msgt = mat2str(msgt);	

% Inicializa comunicación con Winwedge
	chn = ddeinit('winwedge',ptr);
% Envia mensaje a puerta serial
	rc = ddeexec(chn,msgt);
% Termina comunicacion dde
	rc = ddeterm(chn);
% fin
	st  = rc;
