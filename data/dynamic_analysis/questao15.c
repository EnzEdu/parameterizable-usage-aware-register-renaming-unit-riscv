#include <stdio.h>

int somar_pares(int inicio_sequencia, int final_sequencia) {
    int soma = 0, par;

     // Transforma o inicio_sequencia no primeiro par da sequencia
    if (inicio_sequencia % 2 != 0) {
        inicio_sequencia++;
    }

    // Percorre apenas os pares do intervalo
    for (par = inicio_sequencia; par <= final_sequencia; par += 2) {
        printf("Numero %d\n", par);
        soma += par;
    }

    return soma;
}

int main() {
    int soma, inicio_sequencia = 85, final_sequencia = 907;

    soma = somar_pares(inicio_sequencia, final_sequencia);

    printf("Soma dos pares: %d\n", soma);

    return 0;
}