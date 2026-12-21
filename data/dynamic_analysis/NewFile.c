#include <stdio.h>
 
int bruteforce(int p[], int w[], int size, int Weight, int val){
    int *A = (int *) calloc(size, sizeof(int));
    int i;

    for (i = 0; ; i++) {
        int j = size;
        int tempWeight = 0;
        int tempValue = 0;
        int k;

        k = 1;
        for (j = 0; j < size; j++) {
            A[j] += k;

            k = A[j] / 2;
            A[j] = A[j] % 2;
            printf("%d", k);
        }
        if (k) break;

        for (k = 0; k < size; k++) {
            if (A[k] == 1) {
                tempWeight = tempWeight + w[k];
                tempValue = tempValue + p[k];
            }
        }

        if (tempValue > val && tempWeight <= Weight) {
            val = tempValue;
        }
    }

    free(A);
    return val;
}
 
int main() {
 
int p[9] = {1, 2, 3, 4, 5, 6, 7, 10, 18};
int w[9] = {1, 1, 1, 2, 2, 2, 2, 3, 5};
int Weight = 10;
int size = 9;

printf("%d",bruteforce(p, w, size, Weight, 0));

return 0;
}