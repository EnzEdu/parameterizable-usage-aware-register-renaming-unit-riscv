#include <stdio.h>

int main() {
    int variavelA, variavelB;

    if (&variavelA > &variavelB) {
        printf("O endereco da variavel A eh maior! A(%p) > B(%p)", &variavelA, &variavelB);
    }

    else if (&variavelA < &variavelB) {
        printf("O endereco da variavel B eh maior! A(%p) < B(%p)", &variavelA, &variavelB);
    }

    else {
        printf("Os dois enderecos sao iguais! A(%p) = B(%p)", &variavelA, &variavelB);
    }

    return 0;
}
