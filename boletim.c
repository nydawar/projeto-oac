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
 * Como o boletim é gerado vazio, votos BRANCOS e NULOS entram no arquivo
 * apenas como campos, também com 0. */
void salvarBoletim(Candidato List[], int qtd) {
    FILE *arq = fopen("boletim.txt", "w");
    if (arq == NULL) {
        printf("Erro ao abrir boletim.txt\n");
        return;
    }

    for (int i = 0; i < qtd; i++) {
        fprintf(arq, "%d;%s;%s;%d\n", List[i].Numero, List[i].Nome, List[i].Partido, List[i].Votos);
    }

    fprintf(arq, "BRANCOS;0\n");
    fprintf(arq, "NULOS;0\n");

    fclose(arq);
    printf("Boletim de urna salvo com %d candidato(s). Brancos: 0 | Nulos: 0\n", qtd);
}

int main() {
    Candidato lista[100];
    int qtd = 0;            /* quantidade de candidatos já cadastrados */
    int opcao;

    do {
        printf("\n===== URNA - CADASTRO DE CANDIDATOS =====\n");
        printf("1 - Inserir candidato\n");
        printf("2 - Salvar boletim de urna (votos zerados)\n");
        printf("0 - Sair\n");
        printf("Opcao: ");
        scanf("%d", &opcao);

        if (opcao == 1) {
            if (qtd >= 100) {
                printf("Lista cheia!\n");
            } else {
                int num;
                char nome[30];
                char partido[30];

                printf("Codigo (numero) do candidato: ");
                scanf("%d", &num);
                printf("Nome do candidato: ");
                scanf("%s", nome);
                printf("Partido do candidato: ");
                scanf("%s", partido);

                addCandidato(num, nome, partido, lista, qtd);
                qtd++;
                printf("Candidato cadastrado! Total: %d\n", qtd);
            }
        } else if (opcao == 2) {
            salvarBoletim(lista, qtd);
        } else if (opcao != 0) {
            printf("Opcao invalida!\n");
        }
    } while (opcao != 0);

    return 0;
}