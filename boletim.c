//Código usado para gerar boletim zerado (Apenas para facilitar o uso)

#include <stdio.h>

typedef struct Candidato {
    char Nome[30];
    int Numero;
    int Votos;
    char Partido[30];
} Candidato;

/* Adiciona um candidato à lista, com votos zerados.
 * Função utilizada apenas para criar o boletim de urna com votos zerados. */
void addCandidato(int num, char nome[], char partido[], Candidato List[], int pos) {
    List[pos].Numero = num;
    List[pos].Votos = 0;                /* boletim de urna sempre começa zerado */

    /* copia caractere por caractere (mesmo estilo que será usado no MIPS) */
    int i = 0;
    while (nome[i] != '\0' && i < 29) {
        List[pos].Nome[i] = nome[i];
        i++;
    }
    List[pos].Nome[i] = '\0';

    i = 0;
    while (partido[i] != '\0' && i < 29) {
        List[pos].Partido[i] = partido[i];
        i++;
    }
    List[pos].Partido[i] = '\0';
}

/* Salva os candidatos no arquivo boletim.txt, quando a urna é inicializada.
 * O número de votos começa como 0.
 * Recebe a lista inteira e a quantidade de candidatos já cadastrados. */
void salvarBoletim(Candidato List[], int qtd) {
    FILE *arq = fopen("boletim.txt", "w");
    if (arq == NULL) {
        printf("Erro ao abrir boletim.txt\n");
        return;
    }

    for (int i = 0; i < qtd; i++) {
        fprintf(arq, "%d;%s;%s;%d\n", List[i].Numero, List[i].Nome, List[i].Partido, List[i].Votos);
    }

    fclose(arq);
    printf("Boletim de urna salvo com %d candidato(s).\n", qtd);
}

int main() {
    Candidato lista[100];

    /* Código de teste: cadastra candidatos e gera o boletim de urna vazio */
    addCandidato(17, "Joao",       "Partido Verde",    lista, 0);
    addCandidato(13, "Maria",      "Partido Azul",     lista, 1);
    addCandidato(22, "Pedro",      "Partido Amarelo",  lista, 2);
    addCandidato(40, "Ana",        "Partido Vermelho", lista, 3);

    salvarBoletim(lista, 4);

    /* Mostra na tela o que foi gravado, para conferência */
    printf("\n%-8s %-30s %-30s %s\n", "Numero", "Nome", "Partido", "Votos");
    for (int i = 0; i < 4; i++) {
        printf("%-8d %-30s %-30s %d\n", lista[i].Numero, lista[i].Nome, lista[i].Partido, lista[i].Votos);
    }

    return 0;
}