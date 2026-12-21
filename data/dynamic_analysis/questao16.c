#include <stdio.h>

#define NUM_PARCELAS 10

double calcular_termo_na_parcela(int parcela) {
    return (double) (parcela) / (parcela * parcela);
}

double calcular_expressao() {
    double expressao = 0.0, termo;
    int sinal = 1, parcela;

    for (parcela = 1; parcela <= NUM_PARCELAS; parcela++) {
        termo = calcular_termo_na_parcela(parcela);
        expressao += sinal * termo;
        sinal *= -1; // Inverte o sinal
    }

    return expressao;
}

int main() {
    double expressao;

    expressao = calcular_expressao();

    printf("H = %.4lf\n", expressao);

    return 0;
}