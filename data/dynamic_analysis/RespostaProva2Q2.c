#include <stdio.h>
#define M 2
#define N 5

int ehNula(int mat[M][N]){
	int repetL, repetC;
	
	for(repetL=0;repetL<M;repetL+=1){
		for(repetC=0;repetC<N;repetC+=1){
			if(mat[repetL][repetC]!=0)
				return 0;
		}
	}
	
	return 1;
}

int main(){
	int mat[M][N] = {{0,0,1,0,0},{0,0,0,3,0}};
	if (ehNula(mat)==1) //chamada de ehNula
		printf("MATRIZ NULA\n");
	else
		printf("MATRIZ NAO NULA\n");
	return 0;
}