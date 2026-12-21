#include <stdio.h>

/*
Enunciado-
Construa um algoritmo que imprima todos os números pares
compreendidos entre 85 e 907. O algoritmo deve também calcular e imprimir
a soma destes valores.
*/

int main(){
	int repet, soma=0;
	
	for(repet=86;repet<907;repet+=2){
		if(repet%2==0){
			printf("%d\n", repet);
			soma+=repet;
		}
	}
	printf("\nSoma de todos os valores: %d\n", soma);
	
	return 0;
}