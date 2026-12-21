#include <stdio.h>
#include <math.h>

#define PI 3.1415

double converter_graus_para_radianos(int angulo_graus) {
    return (angulo_graus % 360) * PI / 180;
}

int main() {
    double angulo_radianos;
    int angulo_graus;
    double seno;
    
    for (angulo_graus = 0; angulo_graus <= 360; angulo_graus += 5) {
        angulo_radianos = converter_graus_para_radianos(angulo_graus);
        seno = sin(angulo_radianos);

        printf("seno de %d grau(s) = %.4lf\n", angulo_graus, seno);
    }
    

    return 0;
}