#include <stdio.h>

// Usa somatorio de PA. Nao imprime os pares da sequencia
int somar_pares(int inicio_sequencia, int final_sequencia) {
    int soma, quantidade_termos;

    // Transforma os extremos da sequencia em pares

    if (inicio_sequencia % 2 != 0) {
        inicio_sequencia++;
    }

    if (final_sequencia % 2 != 0) {
        final_sequencia--;
    }

    quantidade_termos = ((final_sequencia - inicio_sequencia) / 2) + 1; // A adição com 1 arredonda pra cima e/ou inclui um dos termos ignorados na subtração
    soma = (inicio_sequencia + final_sequencia) * quantidade_termos / 2;

    return soma;
}

int main() {
    int soma, inicio_sequencia = 85, final_sequencia = 907;

    soma = somar_pares(inicio_sequencia, final_sequencia);

    printf("Soma dos pares: %d\n", soma);

    return 0;
}