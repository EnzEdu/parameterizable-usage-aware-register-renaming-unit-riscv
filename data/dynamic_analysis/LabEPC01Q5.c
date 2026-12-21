#include <stdio.h>
#include <math.h>
#define PI 3.14159

/*
Enunciado-
Faça um algoritmo para tabelar todos os valores dos ângulos de 0° a
360° com intervalo de 5° e seus respectivos senos.
*/

int main(){
	int repet;
	
	for(repet=0;repet<=360;repet+=5){
		
		printf("Valor do angulo: %d\n", repet);
		printf("Valor do seno: %.4lf\n\n", (sin(((double)repet*PI)/180))); //por algum motivo o valor do seno de 360º tá retornando como -0, mas fora isso tá rodando o fino do fino
	}
	
	return 0;
}