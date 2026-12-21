#include <stdio.h>

int main(){
	int bob_1=0, bob_2=0, tim; //nome das variaveis eh so pra dar uma personalidade pro codigo
	
	if((int)&bob_1>(int)&bob_2) //taquei tanto cast porque fiquei com medo de algo dar errado. Ele estava rodando sem nenhum cast, mas a IDE mandava um warning
		tim=(int)&bob_1;
	else
		tim=(int)&bob_2;
	
	printf("O maior endereco entre as duas variaveis presentes no codigo eh %d\n", tim);
	
	return 0;
}