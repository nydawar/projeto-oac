///Código funcional da urna em C Puro.
#include <stdio.h>
#include <string.h>

typedef struct Candidato {
    char Nome[30];
    int Numero;
    int Votos;
    char Partido[30];
} Candidato;

/* Adiciona voto, durante a execução da votação.
 * Procura o candidato pelo código; se encontrar, incrementa os votos e
 * retorna o índice dele na lista. Se não encontrar, retorna -1 (voto nulo). */
int addVoto(int codigo, Candidato List[], int qtd) {
    for (int i = 0; i < qtd; i++) {
        if (List[i].Numero == codigo) {
            List[i].Votos++;
            return i;
        }
    }
    return -1;
}

/* Salva os candidatos no arquivo boletim.txt.
 * É executada a cada voto registrado, para evitar perda de votos.
 * Grava o boletim com o número de votos atualizado, além dos totais de
 * votos BRANCOS e NULOS (duas últimas linhas do arquivo). */
void salvarBoletim(Candidato List[], int qtd, int brancos, int nulos) {
    FILE *arq = fopen("boletim.txt", "w");
    if (arq == NULL) {
        printf("Erro ao abrir boletim.txt\n");
        return;
    }

    for (int i = 0; i < qtd; i++) {
        fprintf(arq, "%d;%s;%s;%d\n", List[i].Numero, List[i].Nome, List[i].Partido, List[i].Votos);
    }

    fprintf(arq, "BRANCOS;%d\n", brancos);
    fprintf(arq, "NULOS;%d\n", nulos);

    fclose(arq);
}

int main() {
    Candidato lista[100];
    int qtd = 0;
    int brancos = 0;
    int nulos = 0;

    /* Carrega os candidatos do boletim.txt gerado pelo cadastro */
    FILE *arq = fopen("boletim.txt", "r");
    if (arq == NULL) {
        printf("Erro: boletim.txt nao encontrado. Execute primeiro o cadastro de candidatos.\n");
        return 1;
    }

    char linha[100];
    while (fgets(linha, sizeof(linha), arq) != NULL) {
        linha[strcspn(linha, "\n")] = '\0';     /* remove o '\n' do fim */

        if (strncmp(linha, "BRANCOS;", 8) == 0) {
            sscanf(linha + 8, "%d", &brancos);
        } else if (strncmp(linha, "NULOS;", 6) == 0) {
            sscanf(linha + 6, "%d", &nulos);
        } else {
            int num, votos;
            char nome[30], partido[30];
            if (sscanf(linha, "%d;%29[^;];%29[^;];%d", &num, nome, partido, &votos) == 4) {
                lista[qtd].Numero = num;
                lista[qtd].Votos = votos;
                strcpy(lista[qtd].Nome, nome);
                strcpy(lista[qtd].Partido, partido);
                qtd++;
            }
        }
    }
    fclose(arq);
    printf("Urna inicializada com %d candidato(s). Brancos: %d | Nulos: %d\n", qtd, brancos, nulos);

    /* Inicialização da urna: todos os votos começam zerados */
    for (int i = 0; i < qtd; i++) {
        lista[i].Votos = 0;
    }
    brancos = 0;
    nulos = 0;
    salvarBoletim(lista, qtd, brancos, nulos);

    /* Processo de votação:
     * codigo >= 1  -> voto no candidato com esse código
     * codigo == 0  -> voto em branco
     * codigo < 0 (qualquer outro) -> voto nulo
     * codigo == -1 -> encerra a votação */
    printf("\n===== VOTACAO =====\n");
    printf("Digite o codigo do candidato (0 = branco, -1 = encerrar).\n");

    int codigo;
    do {
        printf("\nVoto: ");
        scanf("%d", &codigo);

        if (codigo == -1) {
            printf("Votacao encerrada.\n");
        } else if (codigo == 0) {
            brancos++;
            printf("Voto BRANCO registrado.\n");
            salvarBoletim(lista, qtd, brancos, nulos);
        } else {
            int idx = addVoto(codigo, lista, qtd);
            if (idx >= 0) {
                printf("Voto para %s (%s).\n", lista[idx].Nome, lista[idx].Partido);
            } else {
                nulos++;
                printf("Voto NULO registrado.\n");
            }
            salvarBoletim(lista, qtd, brancos, nulos);
        }
    } while (codigo != -1);

    /* Resultado final na tela */
    printf("\n===== RESULTADO =====\n");
    printf("%-8s %-30s %-30s %s\n", "Numero", "Nome", "Partido", "Votos");
    for (int i = 0; i < qtd; i++) {
        printf("%-8d %-30s %-30s %d\n", lista[i].Numero, lista[i].Nome, lista[i].Partido, lista[i].Votos);
    }
    printf("Brancos: %d | Nulos: %d\n", brancos, nulos);

    return 0;
}