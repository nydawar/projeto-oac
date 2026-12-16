# 🗳️ Sistema de Votação em Assembly MIPS

## 📌 Sobre o projeto

Este projeto consiste em um sistema de votação desenvolvido em **Assembly MIPS**, capaz de simular uma eleição por meio de um terminal.

O programa realiza a leitura dos dados dos candidatos e da quantidade de eleitores a partir de um arquivo externo (`candidatos.txt`). Em seguida, permite que cada eleitor registre seu voto, contabilizando votos válidos, brancos e nulos.

Ao término da votação, os resultados são armazenados no próprio arquivo de entrada.

## ⚙️ Funcionalidades

- Leitura dos candidatos e eleitores a partir de um arquivo externo.
- Exibição dos candidatos disponíveis antes de cada votação.
- Registro de votos válidos.
- Contabilização de votos brancos.
- Contabilização de votos nulos.
- Atualização automática da quantidade de votos de cada candidato.
- Salvamento dos resultados no arquivo `candidatos.txt`.
- Tratamento de erros relacionados à abertura, leitura e escrita de arquivos.

## 🛠️ Tecnologias utilizadas

- **Linguagem:** Assembly MIPS.
- **Simulador:** MARS ou SPIM (com suporte às syscalls utilizadas).
- **Manipulação de arquivos:** Syscalls MIPS para abertura, leitura, escrita e fechamento de arquivos.

## 📁 Estrutura dos arquivos

```text
.
├── urna_.asm
└── candidatos.txt
```

- `urna_.asm`: código-fonte responsável por toda a lógica do sistema de votação.
- `candidatos.txt`: arquivo de entrada e saída que armazena os dados dos candidatos, a quantidade de eleitores e os resultados da votação.

## 📄 Formato do arquivo candidatos.txt

O arquivo deve seguir uma estrutura específica:

```text
3
5
10;Joao Silva;ABC;0
20;Maria Souza;XYZ;0
30;Pedro Santos;DEF;0
```

A organização dos dados é a seguinte:

1. Primeira linha: quantidade de candidatos.
2. Segunda linha: quantidade de eleitores.
3. Linhas seguintes: informações dos candidatos, separadas por ponto e vírgula (`;`).

Cada candidato possui os seguintes campos:

| Campo | Descrição |
|---|---|
| Número | Identificador utilizado na votação. |
| Nome | Nome do candidato. |
| Partido | Sigla ou identificação do partido. |
| Votos | Quantidade de votos registrada. |

**Observações:**
- O programa suporta até 10 candidatos.
- O nome pode ocupar até 49 caracteres.
- O partido pode ocupar até 29 caracteres.
- A quantidade de candidatos deve ser maior que zero.

## 🚀 Como executar

1. Instale um simulador compatível com Assembly MIPS, como o [MARS](https://computerscience.missouristate.edu/mars-mips-simulator.htm).
2. Coloque os arquivos `urna_.asm` e `candidatos.txt` no mesmo diretório.
3. Abra o arquivo `urna_.asm` no simulador.
4. Monte e execute o programa.
5. Acompanhe a exibição dos candidatos e registre os votos pelo terminal.

## 🗳️ Como funciona a votação

Durante a execução, o programa solicita o número do candidato para cada eleitor.

Existem três possibilidades:

- **Voto válido:** o número digitado corresponde a um candidato cadastrado.
- **Voto branco:** o eleitor digita `0`.
- **Voto nulo:** o número digitado não corresponde a nenhum candidato.

Após cada voto, o sistema atualiza os contadores e apresenta novamente a lista de candidatos com suas respectivas quantidades de votos.

Quando todos os eleitores registram seus votos, a votação é encerrada e os resultados são salvos.

## 📊 Formato dos resultados

Ao finalizar a votação, o arquivo `candidatos.txt` é atualizado com os resultados, incluindo os votos brancos e nulos.

Exemplo:

```text
3
5
10;Joao Silva;ABC;2
20;Maria Souza;XYZ;1
30;Pedro Santos;DEF;0
00;BRANCOS;2
NULOS;0
```

**Importante:** a cada nova execução, a contagem de votos começa zerada, mesmo que o arquivo contenha resultados de uma votação anterior.

## 📚 Conceitos de Assembly aplicados

O desenvolvimento do projeto envolve diversos conceitos fundamentais de programação em Assembly MIPS:

- Manipulação de registradores.
- Endereçamento e acesso à memória.
- Vetores e estruturas de dados.
- Aritmética e operações lógicas.
- Desvios condicionais e estruturas de repetição.
- Sub-rotinas e utilização da pilha.
- Manipulação de strings.
- Conversão entre números inteiros e caracteres ASCII.
- Entrada e saída de arquivos por meio de syscalls.

## 👨‍💻 Autor

Projeto desenvolvido como exercício prático de programação em Assembly MIPS, com foco na manipulação de arquivos, estruturas de dados e implementação de um sistema de votação.
