#include <stdio.h>

/*
Enunciado-
Faça um algoritmo para calcular e imprimir o valor de H. Obs.:
utilizar apenas 1 (um) Para.
H = 1/1 - 2/4 + 3/9 - 4/16 + 5/25 ....- 10/100
*/

int main(){
	int repet;
	double H=0;
	
	for(repet=1;repet<10;repet+=1){
		H+=(double)repet/(repet*repet);
		printf("%lf\n", H);
		
		repet+=1;
		H-=(double)repet/(repet*repet);
		printf("%lf\n", H);
	}
	printf("\nH = %f", H);
	
	return 0;
}