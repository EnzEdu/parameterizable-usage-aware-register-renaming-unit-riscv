#include <stdio.h>

int main(void){
int i = 0, j = 0, temp = 0, verif;
int vetor[1000];

for(i = 0; i < 1000; i+=1){
    vetor[i] = 1000 - i;
}

for(i = 0; i < 1000; i+=1){
	verif = 0;
    for(j = 999; j >= i ; j-=1){
        if(vetor[j] < vetor[j-1]){
            temp = vetor[j];
            vetor[j] = vetor[j-1];
            vetor[j-1] = temp;
            verif+=1;
        }
    }
    if(verif == 0){
        break;
    }
}
    return 0;
}
