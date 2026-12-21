#include <stdio.h>
#include <string.h>

int main(){
	char nome[10];
	int repetext, repetint;
	
	strcpy(nome, "socorro");
	printf("cumprimento da string %s - %d\n", nome, strlen(nome));
	
	for(repetext=0;repetext<strlen(nome);repetext+=1){
		if(nome[repetext]=='o'){
			for(repetint=repetext;repetint<strlen(nome);repetint+=1){
				if(repetint<strlen(nome)-1)
					nome[repetint]=nome[repetint+1];
				else
					nome[repetint]='\0';
			}
				
		}
	}
	printf("\ncumprimento da string %s - %d", nome, strlen(nome));
	
	return 0;
}