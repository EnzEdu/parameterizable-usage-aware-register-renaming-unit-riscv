#include <stdio.h>

int main(){
	int repet, vetor[11];
	
	for(repet=0;repet<=10;repet+=1){
		vetor[repet] = repet+10;
		
		//printf("Valor inserido no indice %d do vetor - %d\n", repet, vetor[repet]); comando só pra testar se os números estavam sendo inseridos de maneira correta
	}
	
	for(repet=10;repet>=0;repet-=1){
		if(vetor[repet]%2==0){
			printf("Indice %d - Valor %d\n", repet, vetor[repet]);
		}
	}
	
	return 0;
}