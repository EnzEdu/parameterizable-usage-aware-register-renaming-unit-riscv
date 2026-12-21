#include <stdio.h>

int main() {
    int vetor[11], indice, numero;

    for (numero = 10; numero <= 20; numero++) {
        indice = numero - 10;
        vetor[indice] = numero;
    }

    for (numero = 20; numero >= 10; numero -= 2) {
        indice = numero - 10;
        printf("%d\n", vetor[indice]);
    }

    return 0;
}